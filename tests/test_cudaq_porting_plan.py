"""End-to-end verification tests for the CUDA-Q (`cudaq-qec` & `cudaq-algorithms`) porting plan."""

from __future__ import annotations

import importlib
import json
import sys
from pathlib import Path

import numpy as np
import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]
CUDAQ_QEC_PLUGINS = REPO_ROOT / "src" / "cudaq-qec" / "libs" / "qec" / "python" / "cudaq_qec" / "plugins"
CUDAQ_ALG_PY = REPO_ROOT / "src" / "cudaq-algorithms" / "python"


def _cudaq_importable() -> bool:
    try:
        cudaq = importlib.import_module("cudaq")
        return all(hasattr(cudaq, name) for name in ("h", "mz", "qvector", "ry", "x", "z"))
    except ImportError:
        return False


pytestmark = pytest.mark.skipif(
    not _cudaq_importable(),
    reason="cudaq is not importable",
)

if str(CUDAQ_ALG_PY) not in sys.path:
    sys.path.insert(0, str(CUDAQ_ALG_PY))


def _load_module(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    sys.modules[name] = mod
    spec.loader.exec_module(mod)
    return mod


def _load_jsonc(path: Path) -> dict:
    """Strip single-line // comments (outside strings) before json.loads."""
    lines = []
    for line in path.read_text(encoding="utf-8").splitlines():
        stripped = line.lstrip()
        if stripped.startswith("//"):
            continue
        lines.append(line.split(" //", 1)[0])
    return json.loads("\n".join(lines))


def test_phase0_devcontainer_codespaces_safe_and_gpu_profile():
    default_cfg = _load_jsonc(REPO_ROOT / ".devcontainer" / "devcontainer.json")
    assert default_cfg["hostRequirements"]["gpu"] == "optional"
    run_args = default_cfg.get("runArgs", [])
    assert "--gpus=all" not in run_args
    assert "/dev/dri" not in run_args

    gpu_cfg = _load_jsonc(REPO_ROOT / ".devcontainer" / "gpu-podman" / "devcontainer.json")
    assert "--gpus=all" in gpu_cfg["runArgs"]
    assert "/dev/dri" in gpu_cfg["runArgs"]


def test_phase1_plabic_layer_code_css_and_cudaq_syndrome(monkeypatch):
    mod = _load_module("plabic_layer_code", CUDAQ_QEC_PLUGINS / "codes" / "plabic_layer_code.py")
    steane = mod.steane_plabic_layer_spec()
    surface = mod.surface_d3_plabic_layer_spec()
    assert mod.verify_css_orthogonality(steane.h_x, steane.h_z)
    assert mod.verify_css_orthogonality(surface.h_x, surface.h_z)
    assert steane.num_data_qubits == 7
    assert surface.num_data_qubits == 9
    assert len(steane.stabilizer_words()) == 6
    assert len(steane.observable_words()) == 2

    # Invalid CSS dimensions and non-orthogonal matrices raise ValueError
    with pytest.raises(ValueError):
        mod.verify_css_orthogonality(np.ones((2, 3), dtype=np.uint8), np.ones((2, 4), dtype=np.uint8))
    with pytest.raises(ValueError):
        mod.PlabicLayerCodeSpec(
            h_x=np.array([[1, 0]], dtype=np.uint8),
            h_z=np.array([[1, 0]], dtype=np.uint8),
            logical_x=np.array([[1, 0]], dtype=np.uint8),
            logical_z=np.array([[1, 0]], dtype=np.uint8),
        )

    # PlabicLayerCode wrapper methods
    code_default = mod.PlabicLayerCode()
    assert code_default.get_num_data_qubits() == 7
    assert code_default.get_num_ancilla_x_qubits() == 3
    assert code_default.get_num_ancilla_z_qubits() == 3
    assert code_default.get_num_ancilla_qubits() == 6
    assert code_default.get_num_x_stabilizers() == 3
    assert code_default.get_num_z_stabilizers() == 3
    code_surface = mod.PlabicLayerCode(spec=surface)
    assert code_surface.get_num_data_qubits() == 9
    with monkeypatch.context() as mp:
        mp.setattr(mod, "cudaq", None)
        code_no_cudaq = mod.PlabicLayerCode(spec=steane)
        assert not hasattr(code_no_cudaq, "stabilizers")

    pytest.importorskip("cudaq")
    counts = mod.sample_plabic_syndrome_cudaq(steane, x_error_qubits=[0], z_error_qubits=[], shots=32)
    # Single X error on data qubit 0 flips Z-stabilizer 0 (H_Z[:, 0] = [1, 0, 0])
    assert len(counts) >= 1
    assert any(bitstr[:3] == "100" for bitstr in counts)


def test_phase2_plabic_vrc_decoder_and_mcweeny():
    code_mod = _load_module("plabic_layer_code", CUDAQ_QEC_PLUGINS / "codes" / "plabic_layer_code.py")
    dec_mod = _load_module("plabic_vrc_decoder", CUDAQ_QEC_PLUGINS / "decoders" / "plabic_vrc_decoder.py")

    # Exact VRC orthogonality: V @ K.T == 0
    v = np.array([[1.0, 0.0, -1.0], [0.0, 1.0, -1.0]], dtype=np.complex128)
    k = np.array([[1.0, 1.0, 1.0]], dtype=np.complex128)
    assert dec_mod.vrc_relation_residual_norm_sq(v, k) < 1e-24

    steane = code_mod.steane_plabic_layer_spec()
    decoder = dec_mod.PlabicVRCDecoder(steane.h_z, vrc_vectors=v, vrc_relations=k)

    # Zero syndrome
    res0 = decoder.decode([0, 0, 0])
    assert res0.converged and res0.matched_weight == 0

    # Weight-1 syndrome
    syndrome_q2 = steane.h_z[:, 2]
    res = decoder.decode(syndrome_q2)
    assert res.converged
    assert res.matched_weight == 1
    assert res.result[2] == 1.0
    assert res.vrc_residual_norm_sq < 1e-24

    # Custom weights, tie-breaking, weight-2 syndrome, unmatched syndrome, and ValueError branches
    with pytest.raises(ValueError):
        dec_mod.PlabicVRCDecoder(steane.h_z, weights=[1.0, 2.0])
    with pytest.raises(ValueError):
        decoder.decode([0, 1])

    # Duplicate columns to cover weight-1 cost >= best_cost & weight-2 & unmatched
    h_small = np.array(
        [
            [1, 1, 0, 0],
            [0, 0, 1, 0],
            [0, 0, 0, 0],
        ],
        dtype=np.uint8,
    )
    dec_small = dec_mod.PlabicVRCDecoder(h_small, weights=[0.5, 1.0, 0.5, 0.5])
    assert dec_small.vrc_residual() == 0.0
    res_tie = dec_small.decode([1, 0, 0])
    assert res_tie.converged and res_tie.matched_weight == 1 and res_tie.result[0] == 1.0
    res_w2 = dec_small.decode([1, 1, 0])
    assert res_w2.converged and res_w2.matched_weight == 2
    res_fail = dec_small.decode([0, 0, 1])
    assert not res_fail.converged and res_fail.matched_weight == 0

    # McWeeny cubic purification: 3*(0.95)^2 - 2*(0.95)^3 = 3971/4000 = 0.99275
    rho = np.diag([0.95, 0.05]).astype(np.complex128)
    purified = dec_mod.mcweeny_purify(rho, passes=1)
    assert np.isclose(np.real(purified[0, 0]), 3971.0 / 4000.0, atol=1e-12)


def test_phase3_grassmann_gxc_and_spin_orbital_bridge():
    from cudaq_algorithms.grassmann_gxc import (
        optimize_grassmann_orbitals,
        rotate_integrals_to_spin_orbitals,
    )

    # 4-orbital Hermitian core Hamiltonian with known eigenvalues [-2, -1, 1, 2]
    eigs = np.array([-2.0, -1.0, 1.0, 2.0])
    h_core = np.diag(eigs).astype(np.complex128)
    res = optimize_grassmann_orbitals(h_core, n_alpha=2, n_beta=2, steps=120, lr=0.3)
    # Exact ground-state sum: 2 * (-2 + -1) = -6.0
    assert np.isclose(res.energy, -6.0, atol=1e-4)
    assert res.orthonormality_error < 1e-12

    eri = np.zeros((4, 4, 4, 4), dtype=np.complex128)
    h1_so, h2_so = rotate_integrals_to_spin_orbitals(h_core, eri, np.eye(4))
    assert h1_so.shape == (8, 8)
    assert h2_so.shape == (8, 8, 8, 8)


def test_phase4_hcb_spa_cudaq_vs_signals_and_qfim_qng(monkeypatch):
    cudaq = pytest.importorskip("cudaq")
    tq = pytest.importorskip("tequila")
    from cudaq_algorithms.stateprep.hcb_spa import (
        evaluate_hcb_spa_expectation,
        qfim_natural_gradient_step,
        select_best_cudaq_target,
    )

    # Cover prefer_fp64=True and CPU-fallback branch (Codespaces)
    assert select_best_cudaq_target(prefer_fp64=True) in ("nvidia", "qpp-cpu")
    with monkeypatch.context() as mp:
        mp.setattr(cudaq, "num_available_gpus", lambda: 0)
        assert select_best_cudaq_target(prefer_fp64=False) == "qpp-cpu"

    target = select_best_cudaq_target(prefer_fp64=False)
    assert target in ("nvidia", "qpp-cpu")

    theta = 0.7
    # H = Z_0 + 0.5 Z_1 Z_2
    h_cudaq = cudaq.spin.z(0) + 0.5 * cudaq.spin.z(1) * cudaq.spin.z(2)
    e_cudaq = evaluate_hcb_spa_expectation(n_occ=2, n_orb=4, thetas=[theta, 0.3], hamiltonian=h_cudaq)

    # Matching Tequila circuit on `signals` backend
    U = (
        tq.gates.X(0)
        + tq.gates.X(1)
        + tq.gates.Ry(angle=theta, target=2)
        + tq.gates.CNOT(control=2, target=0)
        + tq.gates.Ry(angle=0.3, target=3)
        + tq.gates.CNOT(control=3, target=1)
    )
    H_tq = tq.QubitHamiltonian("1.0*Z(0) + 0.5*Z(1)Z(2)")
    e_signals = float(tq.simulate(tq.ExpectationValue(H=H_tq, U=U), backend="signals"))
    assert np.isclose(e_cudaq, e_signals, atol=1e-5)

    # Exact 1/4 QFIM vs Fubini-Study step identity (kahler_reg=0)
    step_qfim = qfim_natural_gradient_step([1.0], [0.8], [0.5], lr=0.1, kahler_reg=0.0)
    # 1.0 - 0.1 * 0.8 / (4 * 0.5) = 1.0 - 0.04 = 0.96
    assert np.isclose(step_qfim[0], 0.96, atol=1e-12)
