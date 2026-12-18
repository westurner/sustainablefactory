"""End-to-end SymPy and Rust/PyO3 verification for `Signals.ATSC` and `Signals.ATSC3`."""

from __future__ import annotations

import json
from datetime import datetime, timezone

import numpy as np
import pytest
import signals_numerical_adapter as sna

from sustainablefactory.atsc import verify_symbolic_atsc_identities

C_MPS = 299_792_458.0


def test_symbolic_atsc_identities():
    res = verify_symbolic_atsc_identities()
    assert len(res) == 13
    for name, ok in res.items():
        assert ok, f"Symbolic ATSC identity failed: {name}"


def test_pyo3_single_stick_aliased_capture():
    folded = sna.py_atsc_alias_fold_2x([[1.0, 0.5], [-0.5, 0.25], [0.25, -0.5], [1.5, 0.75]])
    assert len(folded) == 2
    assert np.allclose(folded[0], [1.25, 0.0], atol=1e-6)
    assert np.allclose(folded[1], [1.0, 1.0], atol=1e-6)

    raw_cu8 = [200] * (832 * 2)
    ts_out, r_before, r_after, _qci_asym, _erasures = sna.py_atsc_single_stick_decode_cu8(raw_cu8)
    assert len(ts_out) == 188
    assert ts_out[0] == 0x47
    assert r_after < r_before


@pytest.mark.parametrize("eps", [1e-1, 1e-2, 1e-3])
def test_mcweeny_quadratic_idempotency(eps: float):
    P0 = np.diag([1.0, 1.0, 0.0, 0.0])
    P_pert = np.diag([1.0 - eps, 1.0 - eps, eps, eps])
    P2 = P_pert @ P_pert
    P_restored = 3.0 * P2 - 2.0 * (P2 @ P_pert)
    err = np.linalg.norm(P_restored - P0, ord=np.inf)
    assert err <= 3.0 * (eps**2) + 1e-12


@pytest.mark.parametrize("lag", [1, 12, 64])
def test_pyo3_qci_asymmetry_flips_sign_under_alias_swap(lag: int):
    rng = np.random.default_rng(42)
    zp = [[float(r), float(i)] for r, i in zip(rng.standard_normal(832), rng.standard_normal(832))]
    zm = [[float(r), float(i)] for r, i in zip(rng.standard_normal(832), rng.standard_normal(832))]
    a_fwd = sna.py_atsc_qci_causal_asymmetry(zp, zm, lag)
    a_inv = sna.py_atsc_qci_causal_asymmetry(zm, zp, lag)
    assert np.isclose(a_fwd, -a_inv, atol=1e-10)


def test_pyo3_project_q4_and_bench_and_fec():
    coords = [[1.0, 0.0], [1.2, 0.3], [0.4, -0.2], [0.7, 0.1], [0.9, 0.5], [0.8, 0.2]]
    _, r_before, r_after = sna.py_atsc_project_q4(coords)
    assert r_after < r_before * 0.2

    ser_lms, ms_lms, ser_gshp, ms_gshp = sna.py_bench_atsc_gshp_vs_lms(50_000, 0.35, 0.20)
    assert np.isfinite(ser_lms) and np.isfinite(ser_gshp)
    assert ms_gshp < ms_lms

    fec = sna.AtscFecPipeline()
    fec.on_field_sync()
    ts_packet, _ = fec.process_segment([0] * 828)
    assert len(ts_packet) == 188
    assert ts_packet[0] == 0x47


@pytest.mark.parametrize(
    "true_pos,true_vel",
    [
        ([1500.0, 800.0, 650.0], [-45.0, 25.0, -2.0]),
        ([-2200.0, -1400.0, 1200.0], [60.0, -30.0, 5.0]),
    ],
)
def test_pyo3_solve_atsc_occlusion_3d_and_prov_o(true_pos: list[float], true_vel: list[float]):
    rx = np.array([0.0, 0.0, 10.0], dtype=np.float64)
    p = np.array(true_pos, dtype=np.float64)
    v = np.array(true_vel, dtype=np.float64)

    tx_specs = [
        ([12_000.0, 2_000.0, 350.0], 503e6),
        ([-8_000.0, 11_000.0, 280.0], 545e6),
        ([3_000.0, -14_000.0, 400.0], 587e6),
    ]
    txs = [sna.AtscTransmitterNode(pos, fc) for pos, fc in tx_specs]

    obs = []
    d_rx = p - rx
    r_rx = float(np.linalg.norm(d_rx))
    u_rx = d_rx / r_rx

    for idx, (tx_pos, fc) in enumerate(tx_specs):
        tx_arr = np.array(tx_pos, dtype=np.float64)
        d_tx = p - tx_arr
        r_tx = float(np.linalg.norm(d_tx))
        u_tx = d_tx / r_tx
        baseline = float(np.linalg.norm(tx_arr - rx))

        tau_s = (r_tx + r_rx - baseline) / C_MPS
        nu_hz = -(fc / C_MPS) * float(np.dot(u_tx + u_rx, v))
        obs.append(sna.AtscBistaticObservation(idx, tau_s, nu_hz, sigma_tau=5e-8, sigma_nu=0.5))

    init_pos = (p * 0.7).tolist()
    state = sna.py_solve_atsc_occlusion_3d(
        rx.tolist(), txs, obs, init_pos_m=init_pos, max_iters=25
    )
    assert state is not None
    assert float(np.linalg.norm(np.array(state.pos_m) - p)) < 1.0
    assert float(np.linalg.norm(np.array(state.vel_mps) - v)) < 0.2

    prov_record = {
        "@context": {
            "prov": "http://www.w3.org/ns/prov#",
            "qudt": "http://qudt.org/schema/qudt/",
            "pos_enu_m": "qudt:numericValue",
            "vel_enu_mps": "qudt:numericValue",
        },
        "@type": "prov:Entity",
        "prov:generatedAtTime": datetime.now(timezone.utc).isoformat(),
        "prov:wasGeneratedBy": "signals_numerical_adapter:py_solve_atsc_occlusion_3d",
        "pos_enu_m": list(state.pos_m),
        "vel_enu_mps": list(state.vel_mps),
        "residual_norm": float(state.residual_norm),
        "iterations": int(state.iterations),
    }
    doc = json.loads(json.dumps(prov_record))
    assert doc["@type"] == "prov:Entity"
    assert np.allclose(doc["pos_enu_m"], true_pos, atol=1.0)
    assert np.allclose(doc["vel_enu_mps"], true_vel, atol=0.2)
