"""Parametrized SymPy, 45-digit mpmath, and live Rust/PyO3 parity tests for
Turner Models 19a/19b, optical diffraction references, and Stratton–Chu / Bateman-Yee FDTD.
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
        "rs1_grazing_zero",
        "fk_grazing_half",
        "stratton_chu_e_dot_s_zero",
        "stratton_chu_h_dot_s_zero",
        "stratton_chu_js_tangential",
        "stratton_chu_ms_tangential",
        "plane_wave_on_klein_quadric",
        "plane_wave_null_lorentz_invariant",
        "chiral_slip_zero",
        "chiral_slip_pi_div_2",
        "bateman_yee_positive",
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
    assert rust["rs1_grazing_abs"] < 1e-15
    assert math.isclose(rust["fk_grazing"], 0.5, rel_tol=1e-12)
    assert abs(rust["stratton_chu_e_dot_s"]) < 1e-14
    assert abs(rust["stratton_chu_h_dot_s"]) < 1e-14
    assert abs(rust["stratton_chu_js_normal"]) < 1e-14
    assert abs(rust["stratton_chu_ms_normal"]) < 1e-14
    assert abs(rust["klein_quadric_em_residual"]) < 1e-14
    assert abs(rust["em_lorentz_invariant_1_val"]) < 1e-14
    assert rust["fdtd_courant_number"] <= 1.0
    assert rust["fdtd_energy_nonincreasing"] is True
    assert rust["fdtd_final_energy"] < rust["fdtd_initial_energy"]
    assert rust["m19a_allows_chiral_slip"] is False
    assert rust["m19b_allows_chiral_slip"] is True
    assert math.isclose(rust["m19a_donoghue_slope"], float(py["m19a_donoghue_slope"]), rel_tol=1e-12)
    assert math.isclose(rust["m19b_ppn_alpha1_bound"], float(py["m19b_ppn_alpha1_bound"]), rel_tol=1e-12)
