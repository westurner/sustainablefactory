"""Parametrized SymPy, 45-digit mpmath, and live Rust/PyO3 parity tests for
Klein-Quadric Vector Stratton–Chu diffraction and Symplectic–Bateman Yee FDTD.
"""

from __future__ import annotations

import math

import pytest

from sustainablefactory.stratton_chu_fdtd import (
    run_stratton_chu_fdtd_mpmath,
    verify_stratton_chu_fdtd_symbolic,
)


@pytest.mark.parametrize(
    "identity_name",
    [
        "stratton_chu_e_dot_s_zero",
        "stratton_chu_h_dot_s_zero",
        "stratton_chu_js_tangential",
        "stratton_chu_ms_tangential",
        "love_equivalence_recovery",
        "plane_wave_on_klein_quadric",
        "plane_wave_null_lorentz_invariant",
        "plane_wave_poynting_eq_e_sq_khat",
        "parallel_eb_leaves_klein_quadric",
        "dft_pontryagin_bridge_c_sq",
        "dft_lagrange_bridge_neg_c_sq",
        "helmholtz_green_grad_prime_x",
        "helmholtz_green_hess_xy",
        "helmholtz_green_hess_xx",
        "drude_enz_real_zero",
        "circular_wave_fminus_zero",
        "circular_wave_fplus_double",
        "riemann_silberstein_sq_eq_dft",
        "cayley_duality_unitary",
        "richardson_o2_cancellation",
        "hertzian_exact_ratio_diff",
        "bateman_yee_positive",
        "bateman_yee_lossless_unit",
        "bateman_yee_semigroup",
        "yee_3d_isotropic_cfl_sqrt3",
        "yee_magic_courant_zero_dispersion",
    ],
)
def test_sympy_stratton_chu_fdtd_identities(identity_name: str) -> None:
    assert verify_stratton_chu_fdtd_symbolic()[identity_name] is True


def test_mpmath_and_rust_pyo3_stratton_chu_fdtd_parity() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    rust = mod.py_stratton_chu_fdtd_audit()
    py = run_stratton_chu_fdtd_mpmath()
    assert py["mp_dps"] == 45
    assert abs(rust["stratton_chu_e_dot_s"]) < 1e-14
    assert abs(rust["stratton_chu_h_dot_s"]) < 1e-14
    assert abs(rust["stratton_chu_js_normal"]) < 1e-14
    assert abs(rust["stratton_chu_ms_normal"]) < 1e-14
    assert rust["love_equivalence_err"] < 1e-14
    assert abs(rust["rad_klein_quadric_c"]) < 1e-14
    assert abs(rust["rad_lorentz_i1"]) < 1e-14
    assert math.isclose(rust["rad_poynting_over_cu"], 1.0, rel_tol=1e-13)
    assert math.isclose(rust["parallel_eb_klein_quadric_c"], 0.6, rel_tol=1e-13)
    assert abs(rust["static_b_klein_quadric_c"]) < 1e-14
    assert math.isclose(rust["static_b_lorentz_i1"], 0.64, rel_tol=1e-13)
    assert abs(rust["static_e_klein_quadric_c"]) < 1e-14
    assert math.isclose(rust["static_e_lorentz_i1"], -0.81, rel_tol=1e-13)
    assert math.isclose(rust["si_z0_ohm"], float(py["si_z0_ohm"]), rel_tol=1e-13)
    assert math.isclose(rust["si_eps0"], float(py["si_eps0"]), rel_tol=1e-13)
    assert math.isclose(rust["si_h0_a_per_m"], float(py["si_h0_a_per_m"]), rel_tol=1e-13)
    assert rust["si_flux_speed_rel_err"] < 1e-14
    assert math.isclose(rust["fr4_bateman_damp_1ps"], float(py["fr4_bateman_damp_1ps"]), rel_tol=1e-13)
    assert rust["bateman_semigroup_err"] < 1e-15
    assert rust["bateman_lossless_err"] < 1e-15
    assert math.isclose(
        rust["fdtd_courant_3d_cubic_ratio"],
        float(py["fdtd_courant_3d_cubic_ratio"]),
        rel_tol=1e-13,
    )
    assert math.isclose(
        rust["yee_vp_err_ppw16"], float(py["yee_vp_err_ppw16"]), rel_tol=1e-12
    )
    assert math.isclose(
        rust["yee_dispersion_order_ratio"],
        float(py["yee_dispersion_order_ratio"]),
        rel_tol=1e-12,
    )
    assert rust["magic_courant_pulse_err"] < 1e-13
    assert rust["fdtd_energy_nonincreasing"] is True
    assert rust["lossless_energy_rel_drift"] < 0.02
    assert rust["hertzian_e_rel_err_n8"] < 0.02
    assert rust["hertzian_e_rel_err_n16"] < 0.005
    assert rust["hertzian_h_rel_err_n16"] < 0.005
    assert rust["hertzian_e_convergence_ratio"] > 3.5
    assert rust["hertzian_near_e_err_n16"] < 0.02
    assert rust["hertzian_far_klein_quadric_eq"] < 1e-14
    assert rust["nffft_3d_lossy_energy"] < rust["nffft_3d_lossless_energy"]
    assert rust["nffft_3d_far_ez_over_norm"] > 0.9
    assert rust["nffft_3d_far_axis_over_eq"] < 0.1
    assert rust["nffft_3d_far_klein_eq"] < 0.05


def test_e_rel_zero_ladder_convergence_and_qci_gxc_parity() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    lad = mod.py_e_rel_zero_ladder()
    assert lad["rs_mid_n16_rel_err"] < lad["rs_mid_n8_rel_err"]
    assert lad["rs_richardson_n8_n16_rel_err"] < lad["rs_mid_n16_rel_err"]
    assert lad["rs_gl8_sub2_rel_err"] < 1e-11
    assert lad["rs_gl8_sub2_field_err"] < 1e-9
    assert lad["rs_gl8_sub1_rel_err"] / lad["rs_gl8_sub2_rel_err"] > 1e6
    assert lad["qci_gxc_zero_residual_rel_err"] < 1e-15
    assert lad["qci_gxc_perturbed_residual_err"] < 1e-11
    assert lad["cayley_duality_norm_err"] < 1e-15


def test_kottler_franz_self_term_drude_enz_and_chiral_plus_parity() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    ext = mod.py_stratton_chu_extensions_audit()
    py = run_stratton_chu_fdtd_mpmath()
    assert ext["kottler_vs_franz_rel_err"] < 1e-6
    assert ext["sc_no_rim_vs_franz_rel_err"] > 0.05
    assert ext["franz_h_vs_kottler_rel_err"] < 1e-6
    assert math.isclose(ext["self_term_unit_square"], float(py["self_term_unit_square"]), rel_tol=1e-13)
    assert ext["smooth_rem_limit_err"] < 1e-7
    assert math.isclose(ext["drude_enz_omega"], float(py["drude_enz_omega"]), rel_tol=1e-13)
    assert abs(ext["drude_enz_real_part"]) < 1e-14
    assert math.isclose(ext["drude_enz_imag_part"], float(py["drude_enz_imag_part"]), rel_tol=1e-13)
    assert ext["drude_yee_passive"] is True
    assert ext["drude_yee_final_energy"] < ext["drude_yee_initial_energy"]
    assert ext["chiral_plus_fminus_residual"] < 1e-14
    assert ext["chiral_plus_plane_wave_err"] < 1e-13


def test_cpml_3d_reflection_and_16ppw_nffft_validation() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    b = mod.py_cpml_3d_benchmark()
    assert b["cpml_improvement_db"] > 35.0
    assert b["cpml_reflection_db"] < -50.0
    assert b["cpml_16ppw_far_klein"] < 1e-8
    assert b["cpml_16ppw_far_ez_over_norm"] > 0.999999
    assert b["cpml_16ppw_rel_err"] < 0.65
    assert b["cpml_16ppw_vs_mur_err_reduction"] > 1.5
