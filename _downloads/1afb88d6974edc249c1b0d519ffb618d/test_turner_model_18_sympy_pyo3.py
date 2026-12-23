"""Parametrized SymPy, 45-digit mpmath, and Rust/PyO3 parity tests for
integrated Turner Models 18a and 18b with geometric tangential swirl.
"""

from __future__ import annotations

import math

import pytest

from sustainablefactory.turner_model_18 import (
    admissible_swirl,
    run_turner_model_18_mpmath,
    verify_model18_symbolic,
)


@pytest.mark.parametrize(
    ("branch", "mode", "expected"),
    [
        ("model18a", "berry-gyro", True),
        ("model18a", "plucker-vortex", False),
        ("model18a", "dual-schubert-torque", False),
        ("model18b", "berry-gyro", True),
        ("model18b", "plucker-vortex", True),
        ("model18b", "dual-schubert-torque", True),
    ],
)
def test_model18_admissible_swirl_matrix(branch: str, mode: str, expected: bool) -> None:
    assert admissible_swirl(branch, mode) is expected


@pytest.mark.parametrize(
    "identity_name",
    [
        "m18a_form_factor_origin",
        "m18a_ir_limit_density_independent",
        "m18a_berry_gyro_work_free",
        "m18b_z2_splitting_exact",
        "m18b_ppn_alpha1_formula",
        "m18b_parity_kills_eta1",
        "m18b_dual_schubert_conserved",
        "m18b_drori_kerr_error",
        "m18b_drori_mcguire_error",
    ],
)
def test_sympy_turner_model_18_identities(identity_name: str) -> None:
    assert verify_model18_symbolic()[identity_name] is True


def test_mpmath_turner_model_18_check_figures() -> None:
    res = run_turner_model_18_mpmath()
    assert res["mp_dps"] == 45
    assert math.isclose(
        float(res["m18a_uv_cubic_peak_gamma1"]),
        float(res["m18a_uv_cubic_bound_gamma1"]),
        rel_tol=1e-12,
    )
    assert 0.0 < float(res["m18a_effective_weight_sample"]) <= 1.0
    assert abs(float(res["m18a_gpb_lt_mas_yr"]) - 39.2) / 39.2 < 0.05
    assert float(res["m18b_splitting_over_c0_sq"]) <= 6.0e-15 + 1e-30
    assert float(res["m18b_ppn_alpha1_bound"]) < 4.0e-5
    assert float(res["m18b_ppn_alpha2_bound"]) < 2.0e-9
    assert 0.0 < float(res["m18b_custodial_vortex_ratio"]) < 1.0 + 3.0e-15
    assert res["m18a_allows_plucker_vortex"] is False
    assert res["m18b_allows_plucker_vortex"] is True


def test_rust_pyo3_turner_model_18_parity() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    rust = mod.py_turner_model_18_audit()
    py = run_turner_model_18_mpmath()
    for key in [
        "m18a_exp_form_factor_origin",
        "m18a_uv_cubic_peak_gamma1",
        "m18a_uv_cubic_bound_gamma1",
        "m18a_effective_weight_sample",
        "m18a_gpb_lt_mas_yr",
        "m18a_donoghue_slope",
        "m18b_splitting_over_c0_sq",
        "m18b_ppn_alpha1_bound",
        "m18b_ppn_alpha2_bound",
        "m18b_custodial_vortex_ratio",
        "m18b_kahler_cushion_node",
        "m18b_he4_kappa_m2_s",
        "m18b_pr_lifetime_1au_yr",
        "m18b_drori_kerr_rel_err",
        "m18b_drori_mcguire_rel_err",
        "m18b_drori_te_lambda_boost",
    ]:
        assert math.isclose(float(rust[key]), float(py[key]), rel_tol=1e-12)
    assert rust["m18b_eta1_parity_zero"] is True
    assert rust["m18a_allows_plucker_vortex"] is False
    assert rust["m18b_allows_plucker_vortex"] is True
