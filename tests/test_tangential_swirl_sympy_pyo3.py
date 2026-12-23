"""Parametrized SymPy, literature check-figure, and Rust/PyO3 parity tests for
the six real physical correlates of tangential swirl forces and flows.
"""

from __future__ import annotations

import math

import pytest

from sustainablefactory.tangential_swirl import (
    LITERATURE_CHECK_FIGURES,
    run_python_benchmark,
    verify_symbolic_identities,
)


@pytest.mark.parametrize(
    "identity_name",
    [
        "faraday_circulation",
        "betatron_two_to_one",
        "onsager_circulation",
        "gyroscopic_work_free",
        "oam_jz_over_e",
        "ss73_continuity",
    ],
)
def test_sympy_tangential_swirl_identity(identity_name: str) -> None:
    identities = verify_symbolic_identities()
    assert identities[identity_name] is True


@pytest.mark.parametrize(
    ("metric", "expected", "rel_tol"),
    [
        ("he4_kappa_m2_s", LITERATURE_CHECK_FIGURES["he4_circulation_quantum"]["value"], 1e-4),
        (
            "pr_lifetime_1au_beta1_yr",
            LITERATURE_CHECK_FIGURES["poynting_robertson_1au_beta1"]["value"],
            2e-2,
        ),
        (
            "gpb_lt_predicted_mas_yr",
            LITERATURE_CHECK_FIGURES["gpb_lense_thirring_gr"]["value"],
            0.05,
        ),
        (
            "coriolis_f_45n_s_inv",
            LITERATURE_CHECK_FIGURES["earth_coriolis_45n"]["value"],
            1e-4,
        ),
    ],
)
def test_python_literature_check_figures(
    metric: str, expected: float, rel_tol: float
) -> None:
    py_res = run_python_benchmark()
    assert math.isclose(py_res[metric], expected, rel_tol=rel_tol)


def test_gpb_within_measured_uncertainty() -> None:
    py_res = run_python_benchmark()
    cfg = LITERATURE_CHECK_FIGURES["gpb_lense_thirring_gr"]
    measured = float(cfg["measured"])
    sigma = float(cfg["sigma"])
    assert abs(py_res["gpb_lt_predicted_mas_yr"] - measured) < sigma


def test_rust_pyo3_parity_when_installed() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    if not hasattr(mod, "py_tangential_swirl_benchmark"):
        pytest.skip("signals_numerical_adapter built without py_tangential_swirl_benchmark")
    rust_res = mod.py_tangential_swirl_benchmark()
    py_res = run_python_benchmark()
    for key in [
        "he4_kappa_m2_s",
        "pr_lifetime_1au_beta1_yr",
        "gpb_lt_predicted_mas_yr",
        "coriolis_f_45n_s_inv",
    ]:
        assert math.isclose(rust_res[key], py_res[key], rel_tol=1e-12)
    assert abs(rust_res["lt_work_dot_product"]) < 1e-12
    assert math.isclose(rust_res["lt_double_radius_ratio"], 8.0, rel_tol=1e-12)
    assert abs(rust_res["coriolis_work_dot_product"]) < 1e-12
    assert rust_res["ss73_continuity_rel_err"] < 1e-12
