"""PyO3 + live ngspice-42 co-simulation parity tests for Hybrid Circuit Simulator
Phase 2 (sparse CSC MNA, SPICE .subckt parser, adaptive BDF2 RC & RTD-NDR) and
Phase 3 (photonic Redheffer S-parameter cascade, batched 3m-Schubert-QFIM sweep).
"""

from __future__ import annotations

import math
import re
import shutil
import subprocess
from pathlib import Path

import pytest


def test_circuit_sim_phase23_audit_check_figures() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    a = mod.py_circuit_sim_phase23_audit()
    assert a["sparse_ladder_nodes"] == 1000
    assert a["sparse_ladder_density"] < 0.005
    assert a["sparse_ladder_max_err"] < 1e-8
    assert math.isclose(a["spice_subckt_vout_v"], 2.5, rel_tol=1e-12)
    assert a["spice_subckt_calls"] == 1
    assert a["spice_caps_seen"] == 1
    assert a["spice_inds_seen"] == 1
    assert a["bdf2_rc_rel_err"] < 1e-2
    assert a["bdf2_rtd_ndr_stable"] is True
    assert a["sparam_mzi_unitarity_err"] < 1e-13
    assert math.isclose(a["sparam_mzi_bar_t2"], 1.0, rel_tol=1e-14)
    assert a["sparam_mzi_cross_t2"] < 1e-14
    assert math.isclose(a["sparam_cnc_10m_net_t2"], 1.0, rel_tol=1e-13)
    assert a["batch_qfim_evals"] == 1024
    assert a["batch_qfim_max_residual"] < 1e-13


def test_rust_spice_subckt_parser_matches_live_ngspice_oracle() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    ngspice = shutil.which("ngspice")
    if not ngspice:
        pytest.skip("ngspice not installed")

    netlist = (
        "* Multi-node bridge with subcircuit\n"
        ".subckt div2 in out gnd\n"
        "R1 in out 1k\n"
        "R2 out gnd 2k\n"
        ".ends\n"
        "V1 n1 0 DC 9\n"
        "X1 n1 n2 0 div2\n"
        "R3 n2 0 2k\n"
        ".op\n"
        ".end\n"
    )
    rust = mod.py_solve_spice_dc_netlist(netlist)
    assert rust["subckt_calls"] == 1
    assert math.isclose(rust["nodes"]["n1"], 9.0, rel_tol=1e-12)
    # Parallel 2k || 2k = 1k, so divider 1k / (1k + 1k) * 9V = 4.5V
    assert math.isclose(rust["nodes"]["n2"], 4.5, rel_tol=1e-12)

    tmp_dir = Path(__file__).resolve().parent.parent / ".tmp"
    tmp_dir.mkdir(exist_ok=True)
    cir_path = tmp_dir / "phase23_ngspice_oracle.cir"
    cir_path.write_text(
        netlist.replace(".op\n.end", ".op\n.print op v(n1) v(n2)\n.end"),
        encoding="utf-8",
    )
    proc = subprocess.run(
        [ngspice, "-b", str(cir_path)],
        check=True,
        capture_output=True,
        text=True,
    )
    cir_path.unlink(missing_ok=True)
    match = re.search(r"^\s*n2\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)", proc.stdout, re.MULTILINE)
    assert match is not None, f"Could not parse v(n2) from ngspice output:\n{proc.stdout}"
    ng_n2 = float(match.group(1))
    assert math.isclose(rust["nodes"]["n2"], ng_n2, rel_tol=1e-9)


def test_phase4_accuracy_perf_and_live_ngspice_ac_parity() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    p4 = mod.py_phase4_accuracy_perf_audit()
    assert p4["tr_bdf2_step_speedup"] > 5.0
    assert p4["tr_bdf2_rel_err"] < 1e-4
    assert p4["rtd_ndr_newton_max_res"] < 1e-12
    assert p4["rtd_ndr_dc_settled_res"] < 1e-4
    assert p4["sparse_bridge_max_err"] < 1e-11
    assert math.isclose(p4["ac_rc_mag_db"], -10.0 * math.log10(2.0), rel_tol=1e-9)
    assert math.isclose(p4["ac_rc_phase_deg"], -45.0, rel_tol=1e-9)
    assert p4["spice_sci_suffix_ok"] is True

    ngspice = shutil.which("ngspice")
    if not ngspice:
        pytest.skip("ngspice not installed")

    fc = 1.0 / (2.0 * math.pi * 1000.0 * 1e-6)
    rust_ac = mod.py_solve_spice_ac_netlist("V1 in 0 AC 1\nR1 in out 1kΩ\nC1 out 0 1µF\n.end\n", fc)
    tmp_dir = Path(__file__).resolve().parent.parent / ".tmp"
    tmp_dir.mkdir(exist_ok=True)
    cir_path = tmp_dir / "phase4_ac_oracle.cir"
    cir_path.write_text(
        f"* AC RC oracle\nV1 in 0 AC 1\nR1 in out 1k\nC1 out 0 1u\n.ac lin 1 {fc:.10f} {fc:.10f}\n.print ac vm(out) vp(out)\n.end\n",
        encoding="utf-8",
    )
    proc = subprocess.run([ngspice, "-b", str(cir_path)], check=True, capture_output=True, text=True)
    cir_path.unlink(missing_ok=True)
    m = re.search(
        r"^\s*0\s+[-+]?\d*\.?\d+(?:[eE][-+]?\d+)?\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)",
        proc.stdout,
        re.MULTILINE,
    )
    assert m is not None, f"Could not parse AC output:\n{proc.stdout}"
    ng_mag = float(m.group(1))
    assert math.isclose(rust_ac["out"]["mag"], ng_mag, rel_tol=1e-5)
