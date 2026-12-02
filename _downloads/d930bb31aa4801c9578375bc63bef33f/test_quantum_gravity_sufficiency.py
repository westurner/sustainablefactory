"""
Pytest verification suite for Quantum Gravity Sufficiency Audit across all 21
referenced & tabled gravity models (`1`–`16b`) and candidate Turner Model `17a`/`17b`
engineering repairs (SymPy + 45-digit `mpmath` + Rust/PyO3).
"""

from sustainablefactory.quantum_gravity_sufficiency import (
    TEST_DATA_CITATIONS,
    run_pyo3_and_mpmath_qg_eng1_eng2_audit,
    run_pyo3_and_mpmath_qg_eng3_eng4_audit,
    run_pyo3_and_mpmath_qg_eng5_audit,
    run_pyo3_and_mpmath_qg_eng5_collapse_and_data_ingestion,
    run_pyo3_and_mpmath_qg_sections_10_to_13_audit,
    run_pyo3_and_mpmath_qg_sufficiency_audit,
    verify_symbolic_quantum_gravity_sufficiency_identities,
)


def test_symbolic_quantum_gravity_sufficiency_identities():
    results = verify_symbolic_quantum_gravity_sufficiency_identities()
    assert len(results) == 37
    for name, passed in results.items():
        assert passed is True, f"Symbolic QG sufficiency identity failed: {name}"


def test_pyo3_and_mpmath_quantum_gravity_sufficiency_audit():
    rep = run_pyo3_and_mpmath_qg_sufficiency_audit()

    # Every single one of the 21 currently referenced/tabled models fails 10/10 QG sufficiency
    assert rep["current_model_count"] == 21
    assert rep["current_sufficient_count"] == 0
    assert rep["max_current_score"] == 6

    scores_by_name = {row["model_name"]: row["score"] for row in rep["models"]}
    assert scores_by_name["Einstein GR + Donoghue Low-Energy QG EFT"] == 6
    assert scores_by_name["Einstein GR (Classical 1915)"] == 5
    assert scores_by_name["Cachazo-Skinner (2012) & CHY"] == 5
    assert scores_by_name["QED Scattering (BCJ / Partanen-Tulkki U(1)^4)"] == 5
    assert scores_by_name["Turner Model 16a (IR-Reg. Celestial, Massless Graviton Limit, No DDF)"] == 5
    assert scores_by_name["Turner Model 16b (UV-Core Celestial + DDF)"] == 3
    assert scores_by_name["Fedi DDF (2026) Positive-Inertia Sink"] == 3
    assert scores_by_name["Witten (2004) Twistor String (Scale-Free)"] == 0
    assert scores_by_name["DDF Speculative Anti-Sink (Falsified >8sigma)"] == 0

    # Conditional target Model 17 reaches 10/10 only when all 5 Pending gates are discharged
    assert rep["conditional_target_model17"]["score"] == 10
    assert rep["conditional_target_model17"]["is_sufficient"] is True

    # Verify check figures from the peer-reviewed literature
    assert 42.97 < rep["mercury_gr_precession_arcsec_per_cy"] < 42.99
    assert 1.749 < rep["solar_gr_deflection_arcsec"] < 1.752
    assert rep["graviton_compton_wavelength_lower_m"] > 9.7e16
    assert 10.44 < rep["donoghue_to_plancherel_ratio"] < 10.45
    assert rep["model15_envelope_near_pole_7_99"] > 799.0
    assert 0.0 < rep["model17_uv_at_8"] <= rep["model17_uv_uniform_ceiling_c2_1"]
    assert 0.537 < rep["page_fraction_photons_gravitons"] < 0.539
    assert 0.790 < rep["bmv_phase_rad"] < 0.792
    assert 0.384 < rep["bmv_concurrence_val"] < 0.386
    assert rep["sato_schwinger_cocycle_shift"] == -1.0
    assert rep["sato_invariant_dim"] == 4
    assert rep["sato_segal_wilson_det_vs_tau_err"] < 1e-14
    assert rep["sato_gr24_rank2_entropy_ceiling"] < rep["sato_page_threshold_2ln10"]
    assert rep["sato_page_threshold_2ln10"] < rep["sato_als_rank10_entropy_ceiling"]
    assert rep["sato_als_rank10_entropy_ceiling"] < rep["solar_bh_entropy_dimless"]
    assert "donoghue_bjerrum_bohr" in TEST_DATA_CITATIONS


def test_pyo3_and_mpmath_qg_eng1_eng2_audit():
    rep = run_pyo3_and_mpmath_qg_eng1_eng2_audit()
    assert 42.981 < rep["model17a_mercury_arcsec_per_cy"] < 42.983
    assert 0.493 < rep["model17_peak_alpha_c2_1"] < 0.494
    assert 1.322 < rep["model17_peak_value_c2_1"] < 1.323
    assert 0.819 < rep["reuter_g_star"] < 0.820
    assert rep["donoghue_to_1pn_ratio_at_mercury"] < 1e-80


def test_pyo3_and_mpmath_qg_eng3_eng4_audit():
    rep = run_pyo3_and_mpmath_qg_eng3_eng4_audit()
    assert 0.1273 < rep["gamma_bi_j_half_d2_meissner"] < 0.1275
    assert 0.1235 < rep["gamma_bi_j_one_d3"] < 0.1237
    assert rep["sato_fd_max_err"] < 1e-15
    assert -270.0 < rep["solar_bh_log_correction_nats"] < -265.0
    assert 0.597 < rep["page_entropy_at_u_turn"] < 0.598


def test_pyo3_and_mpmath_qg_eng5_audit():
    rep = run_pyo3_and_mpmath_qg_eng5_audit()
    assert 2.598 < rep["hayward_r_s_crit_lp"] < 2.599
    assert 1.732 < rep["hayward_r_ext_lp"] < 1.733
    assert rep["hayward_poisson_israel_kappa_ratio"] > 10.0
    assert 0.31 < rep["bmv_4branch_net_phase_rad"] < 0.32
    assert rep["bmv_witness_v0_9"] < 0.5
    assert rep["bohm_naive_scalar_nodal_blowup_rho1e6"] > 9.9e12
    assert abs(rep["bohm_kahler_regularized_at_node"] - 10.0) < 1e-14
    assert abs(rep["bohm_qfim_energy_at_zero_density"]) < 1e-15
    assert abs(rep["bohm_dual_schubert_saddle_cushion"] - 5.0) < 1e-14
    assert rep["bohm_sk_evanescent_speed_err"] < 1e-14
    assert rep["bohm_regularized_dwell_energy_v2"] <= 15.0 < rep["bohm_stalled_dwell_energy_v1e2"]


def test_pyo3_and_mpmath_qg_eng5_collapse_pde_and_real_data_ingestion():
    out = run_pyo3_and_mpmath_qg_eng5_collapse_and_data_ingestion()
    assert out["manifest_verified_files"] == 13
    pde = out["collapse_pde_and_operator_bmv"]
    ing = out["experimental_ingestion"]
    assert pde["hayward_poisson_israel_final_mass_ratio"] > 1e5
    assert abs(pde["inner_extremal_poisson_israel_final_mass_ratio"] - 1.0) < 1e-14
    assert abs(pde["inner_extremal_kappa_ratio"]) < 1e-15
    assert pde["bmv_op_4x4_von_neumann_entropy_bits"] > 0.0
    assert ing["alpha_g_table1_bias_points"] == 13
    assert ing["alpha_g_total_trials"] == 87
    assert ing["lvk_gwtc5_log10b_scalar_vs_tensor"] < -19.4
    assert ing["lvk_gwtc5_log10b_vector_vs_tensor"] < -6.3


def test_pyo3_and_mpmath_qg_sections_10_to_13_audit():
    rep = run_pyo3_and_mpmath_qg_sections_10_to_13_audit()
    assert rep["kerr_r_plus_a08_over_rs"] < 1.0
    assert rep["sato_4party_tripartite_info_i3"] < -0.109
    assert rep["superluminal_vg_sq_at_half"] > 1.0 > rep["subluminal_vg_sq_at_half"]
    assert abs(rep["subluminal_turning_point_vg_sq"]) < 1e-15
    assert rep["lhaaso_quadratic_liv_ep"] < 1.0 < rep["lhaaso_linear_liv_ep"]
    assert rep["slow_roll_ns_quasi_ds"] < 1.0
    assert rep["kantowski_sachs_interior_lapse"] < 0.0 < rep["local_ds_core_lapse"]
    assert rep["hayward_minus_local_ds_core"] > 0.0
