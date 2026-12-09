"""
Pytest verification suite for Carbon-Based Materials (`rGO-polyCBD`, `RTG`/`RPG`,
`LCS`, Semi-Dirac, and `G-DDF-TEM`) in Quantum Computing & Time Crystals.
"""

from sustainablefactory.carbon_qc_tc import (
    CARBON_QC_TC_CITATIONS,
    CARBON_QC_TC_LEAN_TARGETS,
    CARBON_QC_TC_PAPER_FILES,
    CARBON_QC_TC_RUST_FILTERS,
    build_validation_commands,
    run_pyo3_and_mpmath_carbon_qc_tc_audit,
    verify_symbolic_carbon_qc_tc_identities,
)


def test_symbolic_carbon_qc_tc_identities():
    results = verify_symbolic_carbon_qc_tc_identities()
    assert len(results) == 28
    for name, passed in results.items():
        assert passed is True, f"Symbolic carbon_qc_tc identity failed: {name}"


def test_pyo3_and_mpmath_carbon_qc_tc_audit():
    out = run_pyo3_and_mpmath_carbon_qc_tc_audit()
    audit = out["audit"]
    sim = out["sim"]
    lhat_sim = out["lhat_sim"]

    assert "segal_2026" in CARBON_QC_TC_CITATIONS
    assert "zhou_2021" in CARBON_QC_TC_CITATIONS
    assert "han_2025_chiral" in CARBON_QC_TC_CITATIONS
    assert "shao_2024" in CARBON_QC_TC_CITATIONS
    assert "nd35_walker_2026" in CARBON_QC_TC_CITATIONS
    assert "yang_2021" in CARBON_QC_TC_CITATIONS
    assert "kumbong_2026" in CARBON_QC_TC_CITATIONS

    assert abs(audit["rgo_polycbd_f_enz"] - 2.82 / 112.82) < 1e-14
    assert abs(audit["rgo_polycbd_gte_phase_boost"] - 3.0) < 1e-15
    assert abs(audit["rgo_acnt_reset_ns"] - 4.0) < 1e-14
    assert audit["rgo_polycbd_ptc_n2"] < audit["rgo_polycbd_ptc_n1"]
    assert audit["rgo_polycbd_ptc_half_trace"] < -1.0
    assert audit["lcs_sted_linewidth_nm"] < 20.0
    assert audit["rpg_bandwidth_mev"] < audit["rtg_bandwidth_mev"]
    assert abs(audit["gddf_rel_magneto_elastic_sq"] - 6.0 / 11.0) < 1e-15
    assert abs(audit["gddf_tic_ybco_quench_margin"] - 13.6) < 1e-13
    assert abs(audit["gddf_supersolid_second_sound_sq"] - 7.5) < 1e-15
    assert abs(audit["pet_shock_threshold_gpa"] - 15.0) < 1e-15
    assert abs(audit["co2_scrubbing_net_cost_70pct"] - (-101.0 / 300.0)) < 1e-14
    assert abs(audit["ox_scnt_butt_reflectance"] - 25.0 / 4489.0) < 1e-15
    assert abs(audit["pcqd_purcell_lifetime_ns"] - 0.1) < 1e-15
    assert abs(audit["vacnt_kapitza_reset_ps"] - 100.0) < 1e-13
    assert abs(audit["lhat_v2_capacity_tb"] - 1440.0) < 1e-15
    assert abs(audit["lhat_v2_shg_opa_recovery_ratio"] - 1.0) < 1e-14
    assert audit["superradiant_anti_stokes_cop"] > 0.037
    assert abs(audit["super_hpbh_practical_cop"] - 1221.0 / 400.0) < 1e-14
    assert abs(audit["qci_ncm_destructive_exclusion_prob"]) < 1e-15
    assert abs(audit["qci_g_ncm_flop_speedup"] - 2097152.0 / 75.0) < 1e-10
    assert audit["qci_ncm_oam_mbr_xsum_steps"] == 8

    assert sim["ptc_k_gap_count"] > 10
    assert sim["lk_floquet_half_trace"] < -1.0
    assert sim["dtc_odd_inversion_w"] < -0.9
    assert sim["dtc_even_recovery_w"] > 0.9
    assert sim["dtc_bloch_norm_max_err"] < 1e-14
    assert abs(sim["thermal_margin_ns"] - 6.0) < 1e-14
    assert abs(lhat_sim["lhat_v2_raw_tb"] - 1440.0) < 1e-12
    assert abs(lhat_sim["shg_opa_recovered_efficiency"] - 1.0) < 1e-14
    assert abs(lhat_sim["vrc_destructive_min_prob"]) < 1e-14
    assert abs(lhat_sim["xsum_mbr_speedup"] - 16.0) < 1e-15


def test_carbon_qc_tc_validation_command_plan():
    assert "Signals.CarbonMaterialsQCTC" in CARBON_QC_TC_LEAN_TARGETS
    assert CARBON_QC_TC_RUST_FILTERS == ("carbon_qc_tc", "time_crystals")
    assert len(CARBON_QC_TC_PAPER_FILES) == 1

    steps = build_validation_commands(include_maturin=True)
    names = [s["name"] for s in steps]
    assert "lean_signals_carbon_qc_tc" in names
    assert "rust_test_carbon_qc_tc" in names
    assert "maturin_pyo3_develop" in names
    assert "python_pytest_suite" in names
    assert "sphinx_docs_html" in names
    assert "git_diff_check" in names
