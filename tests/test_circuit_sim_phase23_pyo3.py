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
