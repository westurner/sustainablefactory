"""Parametrized SymPy, 45-digit mpmath, and live Rust/PyO3 parity tests for
all six phase-retrieval-from-intensity methods and the Blaschke ambiguity theorem.
"""

from __future__ import annotations

import math

import pytest

from sustainablefactory.phase_retrieval import (
    run_phase_retrieval_mpmath,
    verify_phase_retrieval_symbolic,
)


@pytest.mark.parametrize(
    "identity_name",
    [
        "gauge_phase_invariant",
        "rc_allpass_same_mag_sq",
        "tie_madelung_gaussian_chirp",
        "gs_projection_preserves_intensity",
        "spider_3phase_cos_exact",
        "spider_3phase_sin_exact",
        "homodyne_iq_norm_exact",
        "igpe_harmonic_oscillator_exact",
        "hj_potential_recovery",
    ],
)
def test_sympy_phase_retrieval_identities(identity_name: str) -> None:
    assert verify_phase_retrieval_symbolic()[identity_name] is True


def test_mpmath_and_rust_pyo3_phase_retrieval_audit() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    rust = mod.py_phase_retrieval_audit()
    py = run_phase_retrieval_mpmath()
    assert py["mp_dps"] == 45
    assert math.isclose(float(py["bode_at_cutoff"]), -math.pi / 4, rel_tol=1e-12)
    assert rust["blaschke_mag_diff"] < 1e-15
    assert math.isclose(rust["blaschke_phase_diff_rad"], math.pi / 2, rel_tol=1e-13)
    assert rust["kk_rc_phase_err_rad"] < 1e-3
    assert rust["tie_madelung_max_err"] < 1e-3
    assert rust["gs_time_mag_err"] < 1e-13
    assert rust["gs_freq_mag_err"] < 1e-3
    assert rust["gs_aligned_field_err"] < 1e-3
    assert rust["spider_max_phase_err_rad"] < 1e-13
    assert rust["homodyne_iq_max_phase_err_rad"] < 1e-14
    assert rust["homodyne_distinguishes_sign"] is True
    assert rust["igpe_potential_max_err"] < 1e-14


def test_oam_recovery_and_noisy_tie_igpe_osid_audit() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    o = mod.py_oam_and_noisy_osid_audit()
    assert o["noisy_tie_osid_gain"] > 5.0
    assert o["noisy_igpe_osid_gain"] > 5.0
    assert o["oam_tie_signed_err_pos2"] < 1e-6
    assert o["oam_tie_signed_err_neg2"] < 1e-6
    assert o["oam_holo_all_7_exact"] is True
    assert o["oam_holo_max_charge_err"] < 1e-3
    assert o["oam_mplc_max_modal_err"] < 1e-13
    assert o["oam_qfim_max_rel_err"] < 1e-6
    assert math.isclose(o["oam_qfim_l1"], 4.0, rel_tol=1e-6)
    assert math.isclose(o["oam_qfim_l3"], 36.0, rel_tol=1e-6)
    assert math.isclose(o["oam_qfim_l5"], 100.0, rel_tol=1e-6)
