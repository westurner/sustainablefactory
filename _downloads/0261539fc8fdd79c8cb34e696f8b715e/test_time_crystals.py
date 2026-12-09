"""
Pytest verification suite for Time Crystals, Optical Time-Reflection (`arXiv:2605.15632`),
Fresnel–Kirchhoff Huygens–Steiner correction, and the factored validation runner.
"""

from sustainablefactory.time_crystals import (
    TIME_CRYSTALS_CITATIONS,
    TIME_CRYSTALS_LEAN_TARGETS,
    TIME_CRYSTALS_PAPER_FILES,
    TIME_CRYSTALS_RUST_FILTERS,
    build_validation_commands,
    run_pyo3_and_mpmath_time_crystals_audit,
    verify_symbolic_time_crystals_identities,
)


def test_symbolic_time_crystals_and_fresnel_kirchhoff_identities():
    results = verify_symbolic_time_crystals_identities()
    assert len(results) == 15
    for name, passed in results.items():
        assert passed is True, f"Symbolic identity failed: {name}"


def test_pyo3_and_mpmath_time_crystals_audit():
    out = run_pyo3_and_mpmath_time_crystals_audit()
    audit = out["audit"]
    fk = out["fresnel_kirchhoff"]
    fdtd_fast = out["fdtd_fast"]
    fdtd_slow = out["fdtd_slow"]
    pol = out["polarization"]
    ptc = out["ptc"]
    ctcdtc = out["ctc_dtc"]

    assert "segal_2026" in TIME_CRYSTALS_CITATIONS
    assert "wu_2026" in TIME_CRYSTALS_CITATIONS
    assert "qian_2023" in TIME_CRYSTALS_CITATIONS

    assert 13.33 < audit["segal_probe_cycle_fs"] < 13.35
    assert abs(audit["segal_blue_shift_freq_ratio"] - 1.70 / 1.05) < 1e-14
    assert audit["segal_su11_symplectic_err"] < 1e-14
    assert audit["ptc_quarter_wave_half_trace"] < -1.0
    assert abs(audit["vrc_band_edge_qfim_0_0"] - 2.0) < 1e-14
    assert abs(audit["euler_gimbal_lock_det_pi_div_2"]) < 1e-15
    assert abs(fk["k1"] - 0.75) < 1e-15
    assert abs(fk["k2"] - 1.0) < 1e-15
    assert fk["pythagorean_err"] < 1e-15

    assert fdtd_fast["momentum_conservation_rel_err"] < 1e-2
    assert fdtd_fast["tr_to_forward_energy_ratio"] > 5.0 * fdtd_slow["tr_to_forward_energy_ratio"]
    assert pol["temporal_retracted_handedness_preserved"] is True
    assert pol["spatial_reflected_helicity"] == -1.0
    assert pol["temporal_reflected_helicity"] == 1.0
    assert ptc["det_monodromy_max_err"] < 1e-13
    assert ptc["k_gap_sample_count"] > 10
    assert ctcdtc["ctc_radius_err"] < 1e-6
    assert ctcdtc["dtc_odd_period_inversion_w"] < -0.9
    assert ctcdtc["dtc_even_period_recovery_w"] > 0.9
    assert ctcdtc["dtc_max_bloch_norm_err"] < 1e-14


def test_factored_validation_command_plan():
    assert "Signals.TimeCrystals" in TIME_CRYSTALS_LEAN_TARGETS
    assert "Signals.Huygens" in TIME_CRYSTALS_LEAN_TARGETS
    assert TIME_CRYSTALS_RUST_FILTERS == ("time_crystals", "double_slit", "superradiance")
    assert len(TIME_CRYSTALS_PAPER_FILES) == 2

    steps = build_validation_commands(include_maturin=True)
    names = [s["name"] for s in steps]
    assert "lean_signals_time_crystals" in names
    assert "rust_test_time_crystals" in names
    assert "rust_test_double_slit" in names
    assert "maturin_pyo3_develop" in names
    assert "python_pytest_suite" in names
    assert "sphinx_docs_html" in names
    assert "git_diff_check" in names
