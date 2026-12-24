"""Parametrized SymPy, 45-digit mpmath, and live Rust/PyO3 parity tests for
Turner Models 19a/19b, scalar optical diffraction references, chiral phase-slip
complementarity, and Pythagorean 3-4-5 DDF visibility.
"""

from __future__ import annotations

import math

import pytest

from sustainablefactory.turner_model_19 import (
    run_turner_model_19_mpmath,
    verify_model19_symbolic,
)


@pytest.mark.parametrize(
    "identity_name",
    [
        "fk_eq_avg_rs1_rs2",
        "fk_minus_rs1_rel_eq_tan_sq_half",
        "rs1_zero_eq_one",
        "rs1_pi_div_3_eq_half",
        "fk_pi_div_3_eq_three_quarters",
        "fk_vs_rs1_rel_pi_div_3_eq_third",
        "rs1_grazing_zero",
        "fk_grazing_half",
        "chiral_slip_zero",
        "chiral_slip_pi_div_4",
        "chiral_slip_pi_div_2",
        "chiral_slip_3pi_div_4",
        "chiral_slip_pi",
        "chiral_slip_complement",
        "ddf_visibility_three_fifths",
    ],
)
def test_sympy_turner_model_19_identities(identity_name: str) -> None:
    assert verify_model19_symbolic()[identity_name] is True


def test_mpmath_and_rust_pyo3_turner_model_19_parity() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    rust = mod.py_turner_model_19_audit()
    py = run_turner_model_19_mpmath()
    assert py["mp_dps"] == 45
    assert rust["fk_vs_rs_mean_err"] < 1e-15
    assert rust["tan_sq_identity_max_err"] < 1e-14
    assert rust["chiral_complement_err"] < 1e-15
    for key in (
        "rs1_zero",
        "rs1_pi_div_6",
        "rs1_pi_div_4",
        "rs1_pi_div_3",
        "fk_pi_div_3",
        "fk_grazing",
        "fk_vs_rs1_rel_pi_div_6",
        "fk_vs_rs1_rel_pi_div_4",
        "fk_vs_rs1_rel_pi_div_3",
        "chiral_slip_pi_div_4",
        "chiral_slip_pi_div_2",
        "chiral_slip_3pi_div_4",
        "chiral_slip_pi",
        "ddf_visibility_0p6",
        "m19a_donoghue_slope",
        "m19a_uv_tight_vs_naive_ratio",
        "m19b_gw_g_over_c0_sq",
        "m19b_ppn_alpha1_bound",
        "m19b_ppn_alpha2_bound",
    ):
        assert math.isclose(rust[key], float(py[key]), rel_tol=1e-12), f"mismatch on {key}"
    assert rust["rs1_grazing_abs"] < 1e-15
    assert rust["chiral_slip_0"] == 0.0
    assert rust["m19a_allows_chiral_slip"] is False
    assert rust["m19b_allows_chiral_slip"] is True


def test_allows_chiral_slip_unknown_branch_raises() -> None:
    from sustainablefactory.turner_model_19 import allows_chiral_slip

    with pytest.raises(ValueError, match="Unknown branch"):
        allows_chiral_slip("invalid")
