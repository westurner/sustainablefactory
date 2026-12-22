"""Parametrized SymPy, Rust/PyO3, and live ngspice co-simulation tests for
the Apache-2.0 Hybrid Grassmannian Multi-Physics Circuit Simulator."""

from __future__ import annotations

import math
import shutil
from pathlib import Path

import pytest
import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.grassmannian_circuit_sim import (
    evaluate_reused_qci_grassmannian_blocks,
    run_ngspice_divider_dc,
    run_ngspice_rc_transient,
    run_rust_fast_circuit_hybrid_benchmarks,
    sympy_mna_divider_vout,
    sympy_mna_rc_backward_euler,
)


def test_sympy_mna_and_multiphysics_identities():
    v_in, r1, r2 = sp.symbols("v_in r1 r2", positive=True)
    assert sp.simplify(sympy_mna_divider_vout() - v_in * r2 / (r1 + r2)) == 0

    v_n, r, c, dt = sp.symbols("v_n r c dt", positive=True)
    expected_be = (v_n + (dt / (r * c)) * v_in) / (1 + dt / (r * c))
    assert sp.simplify(sympy_mna_rc_backward_euler() - expected_be) == 0


@pytest.mark.parametrize(
    "v_in,r1,r2",
    [
        (5.0, 1000.0, 1000.0),
        (3.3, 4700.0, 10000.0),
        (12.0, 2200.0, 680.0),
    ],
)
def test_rust_mna_divider_matches_exact_and_ngspice(v_in: float, r1: float, r2: float):
    rust_vout = sna.py_mna_solve_divider_dc(v_in, r1, r2)
    exact = v_in * r2 / (r1 + r2)
    assert abs(rust_vout - exact) < 1e-12
    if shutil.which("ngspice") is not None:
        ng_vout = run_ngspice_divider_dc(
            v_in, r1, r2, Path(".tmp/ngspice_hybrid_sim")
        )
        assert abs(rust_vout - ng_vout) < 1e-4


def test_rust_mna_rc_transient_matches_ngspice_and_analytic():
    v_in, r_ohm, c_farad, dt_s, steps = 5.0, 1000.0, 1e-6, 1e-5, 500
    t_stop = dt_s * steps
    _, volts = sna.py_mna_rc_transient_be(v_in, r_ohm, c_farad, dt_s, steps, 0.0)
    analytic = v_in * (1.0 - math.exp(-t_stop / (r_ohm * c_farad)))
    assert abs(volts[-1] - analytic) < 5e-3
    if shutil.which("ngspice") is not None:
        ng_final = run_ngspice_rc_transient(
            v_in, r_ohm, c_farad, dt_s, t_stop, Path(".tmp/ngspice_hybrid_sim")
        )
        assert abs(volts[-1] - ng_final) < 5e-3


def test_hybrid_grassmannian_circuit_sim_audit_pyo3():
    rep = sna.py_grassmannian_circuit_sim_audit()
    assert abs(rep["mna_divider_vout_v"] - 2.5) < 1e-12
    assert abs(rep["lhat_v5_readout_gain_balanced"] - 1.0) < 1e-12
    assert rep["lhat_v5_bitmap_capacity_tb"] > 82_200.0
    assert rep["fredkin_involution_ok"] is True
    assert rep["adder_all8_ok"] is True
    assert rep["all_optical_lif_spiked"] is True
    assert rep["qci_gxc_spin_pol_dim"] == 14
    assert abs(rep["cayley_norm_sq"] - 1.0) < 1e-12
    assert rep["qfim_3m_closure_err"] < 1e-12
    assert abs(rep["semi_dirac_klein_ratio"] - 101.0) < 1e-12
    assert abs(rep["semi_dirac_canal_tan_sq"] - 0.25) < 1e-12
    assert abs(rep["semi_dirac_thz_contrast"] - (9.0 / 11.0)) < 1e-12
    assert rep["qudit_dim_hierarchy_ok"] is True
    assert rep["qudit_10x100_gt_2p66"] is True
    assert abs(rep["ckw_ghz_tangle"] - 1.0) < 1e-12
    assert abs(rep["ckw_w_tangle"]) < 1e-12
    assert abs(rep["werner_p_star"] - 0.747_614) < 1e-4
    assert abs(rep["werner_f_star"] - 0.810_710) < 1e-4
    assert rep["dispersive_absorbed_j"] == 0.0

    # Cross-check directly against reused engines in sustainablefactory/qci_grassmannian_dft.py
    py_blocks = evaluate_reused_qci_grassmannian_blocks()
    assert py_blocks["vrc_valid"] is True
    assert float(py_blocks["vrc_plucker_residual"]) < 1e-12
    assert py_blocks["gxc_c_alpha_shape"] == (2, 4)
    assert py_blocks["gxc_c_beta_shape"] == (1, 4)
    for key in (
        "qci_gxc_spin_pol_dim",
        "qudit_dim_hierarchy_ok",
        "qudit_10x100_gt_2p66",
    ):
        assert rep[key] == py_blocks[key]
    for key in (
        "semi_dirac_klein_ratio",
        "semi_dirac_canal_tan_sq",
        "semi_dirac_thz_contrast",
        "semi_dirac_zt_aniso_gain",
        "semi_dirac_dit_coherence_gain",
        "spp_step_1550_nm",
        "cp_compression_ratio",
    ):
        assert abs(rep[key] - float(py_blocks[key])) < 1e-9

    assert rep["tequila_gr26_plucker_dim"] == 15
    assert rep["tequila_gr36_plucker_dim"] == 20
    assert abs(rep["tequila_gr26_compression_ratio"] - (64.0 / 15.0)) < 1e-12
    assert rep["tequila_bell_plucker_res"] < 1e-12
    assert rep["tequila_bell_vrc_res"] < 1e-12


def test_rust_fast_circuit_hybrid_soliton_rydberg_kerr_qfim():
    res = run_rust_fast_circuit_hybrid_benchmarks()
    assert res["fredkin_110_basis_idx"] == 0b101
    assert abs(float(res["rydberg_sat_phase_rad"]) - (2.0 * -0.35)) < 1e-12
    assert abs(float(res["rydberg_unsat_phase_rad"]) - (3.0 * -0.35)) < 1e-12
    assert abs(float(res["kerr_norm_sq"]) - 1.0) < 1e-12
    assert res["causal_do_basis_idx"] == 0b10
    assert res["ghz_sparse_support"] == 2
    assert res["ghz_basis_indices"] == [0b000, 0b111]
    assert abs(float(res["qng_qfim_over_g_fs"]) - 4.0) < 1e-9
    assert abs(float(res["qng_energy"]) - math.cos(0.6)) < 1e-9
