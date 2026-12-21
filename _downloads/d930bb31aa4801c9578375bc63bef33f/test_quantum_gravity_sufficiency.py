"""
Pytest verification suite for Quantum Gravity Sufficiency Audit across all 23
referenced & tabled gravity models (`1`–`17b`, pre-promotion) and candidate Turner Model `17a`/`17b`
engineering repairs (SymPy + 45-digit `mpmath` + Rust/PyO3).
"""

from sustainablefactory.quantum_gravity_sufficiency import (
    TEST_DATA_CITATIONS,
    run_pyo3_and_mpmath_qg_eng1_eng2_audit,
    run_pyo3_and_mpmath_qg_eng3_eng4_audit,
    run_pyo3_and_mpmath_qg_eng5_audit,
    run_pyo3_and_mpmath_qg_eng5_collapse_and_data_ingestion,
    run_pyo3_and_mpmath_qg_eng7_to_eng13_audit,
    run_pyo3_and_mpmath_qg_sections_10_to_13_audit,
    run_pyo3_and_mpmath_qg_sufficiency_audit,
    verify_symbolic_quantum_gravity_sufficiency_identities,
)


# Criteria: QGC-A01, QGC-A02, QGC-A03, QGC-A04, QGC-A05, QGC-A06, QGC-A07,
#           QGC-B01, QGC-B02, QGC-B03, QGC-C01, QGC-C02, QGC-C03, QGC-C04, QGC-C05
def test_symbolic_quantum_gravity_sufficiency_identities():
    results = verify_symbolic_quantum_gravity_sufficiency_identities()
    assert len(results) == 47
    for name, passed in results.items():
        assert passed is True, f"Symbolic QG sufficiency identity failed: {name}"


# Criteria: QGC-A01, QGC-A02, QGC-A03, QGC-A04, QGC-A05, QGC-A06, QGC-A07,
#           QGC-B01, QGC-B02, QGC-B03
def test_pyo3_and_mpmath_quantum_gravity_sufficiency_audit():
    rep = run_pyo3_and_mpmath_qg_sufficiency_audit()

    # Criteria: QGC-A01..A07, QGC-B01..B03 (23-model legacy sufficiency scorecard)
    # Every single one of the 23 currently referenced/tabled models fails 10/10 QG sufficiency
    assert rep["current_model_count"] == 23
    assert rep["current_sufficient_count"] == 0
    assert rep["max_current_score"] == 6

    scores_by_name = {row["model_name"]: row["score"] for row in rep["models"]}
    assert scores_by_name["Einstein GR + Donoghue Low-Energy QG EFT"] == 6
    assert scores_by_name["Einstein GR (Classical 1915)"] == 5
    assert scores_by_name["Cachazo-Skinner (2012) & CHY"] == 5
    assert scores_by_name["QED Scattering (BCJ / Partanen-Tulkki U(1)^4)"] == 5
    assert scores_by_name["Turner Model 16a (IR-Reg. Celestial, Massless Graviton Limit, No DDF)"] == 5
    assert scores_by_name["Turner Model 16b (UV-Core Celestial + DDF)"] == 3
    assert scores_by_name["Turner Model 17a (Nonlocal Covariant Twistor, Pre-Promotion, No DDF)"] == 6
    assert scores_by_name["Turner Model 17b (Backreacted Custodial DDF Analog, Pre-Promotion)"] == 5
    assert scores_by_name["Fedi DDF (2026) Positive-Inertia Sink"] == 3
    assert scores_by_name["Witten (2004) Twistor String (Scale-Free)"] == 0
    assert scores_by_name["DDF Speculative Anti-Sink (Falsified >8sigma)"] == 0

    # Conditional target Model 17 reaches 10/10 only when all 5 Pending gates are discharged
    assert rep["conditional_target_model17"]["score"] == 10
    assert rep["conditional_target_model17"]["is_sufficient"] is True

    # Verify check figures from the peer-reviewed literature
    # Criteria: QGC-A01 (Mercury precession & solar lensing), QGC-A06 (graviton Compton wavelength)
    assert 42.97 < rep["mercury_gr_precession_arcsec_per_cy"] < 42.99
    assert 1.749 < rep["solar_gr_deflection_arcsec"] < 1.752
    assert rep["graviton_compton_wavelength_lower_m"] > 9.7e16
    # Criteria: QGC-A04 (Donoghue 1-loop EFT), QGC-A05 (Model 15 pole vs Model 17 pole-free UV factor)
    assert 10.44 < rep["donoghue_to_plancherel_ratio"] < 10.45
    assert rep["model15_envelope_near_pole_7_99"] > 799.0
    assert 0.0 < rep["model17_uv_at_8"] <= rep["model17_uv_uniform_ceiling_c2_1"]
    # Criteria: QGC-B02 (Page-time fraction), QGC-A07 (BMV phase & concurrence)
    assert 0.537 < rep["page_fraction_photons_gravitons"] < 0.539
    assert 0.790 < rep["bmv_phase_rad"] < 0.792
    assert 0.384 < rep["bmv_concurrence_val"] < 0.386
    # Criteria: QGC-B02, QGC-C03 (Sato polarized Hilbert-space / Hawking microstate bridge)
    assert rep["sato_schwinger_cocycle_shift"] == -1.0
    assert rep["sato_invariant_dim"] == 4
    assert rep["sato_segal_wilson_det_vs_tau_err"] < 1e-14
    assert rep["sato_gr24_rank2_entropy_ceiling"] < rep["sato_page_threshold_2ln10"]
    assert rep["sato_page_threshold_2ln10"] < rep["sato_als_rank10_entropy_ceiling"]
    assert rep["sato_als_rank10_entropy_ceiling"] < rep["solar_bh_entropy_dimless"]
    assert "donoghue_bjerrum_bohr" in TEST_DATA_CITATIONS


# Criteria: QGC-A01, QGC-A04, QGC-A05
def test_pyo3_and_mpmath_qg_eng1_eng2_audit():
    rep = run_pyo3_and_mpmath_qg_eng1_eng2_audit()
    assert 42.981 < rep["model17a_mercury_arcsec_per_cy"] < 42.983
    assert 0.493 < rep["model17_peak_alpha_c2_1"] < 0.494
    assert 1.322 < rep["model17_peak_value_c2_1"] < 1.323
    assert 0.819 < rep["reuter_g_star"] < 0.820
    assert rep["donoghue_to_1pn_ratio_at_mercury"] < 1e-80


# Criteria: QGC-B01, QGC-B02, QGC-C02, QGC-C03
def test_pyo3_and_mpmath_qg_eng3_eng4_audit():
    rep = run_pyo3_and_mpmath_qg_eng3_eng4_audit()
    assert 0.1273 < rep["gamma_bi_j_half_d2_meissner"] < 0.1275
    assert 0.1235 < rep["gamma_bi_j_one_d3"] < 0.1237
    assert rep["sato_fd_max_err"] < 1e-15
    assert -270.0 < rep["solar_bh_log_correction_nats"] < -265.0
    assert 0.597 < rep["page_entropy_at_u_turn"] < 0.598


# Criteria: QGC-A07, QGC-B03, QGC-C04
def test_pyo3_and_mpmath_qg_eng5_audit():
    rep = run_pyo3_and_mpmath_qg_eng5_audit()
    # Criteria: QGC-B03, QGC-C04 (Hayward extremal & Cauchy-horizon instability)
    assert 2.598 < rep["hayward_r_s_crit_lp"] < 2.599
    assert 1.732 < rep["hayward_r_ext_lp"] < 1.733
    assert rep["hayward_poisson_israel_kappa_ratio"] > 10.0
    # Criteria: QGC-A07 (4-branch BMV interferometer witness)
    assert 0.31 < rep["bmv_4branch_net_phase_rad"] < 0.32
    assert rep["bmv_witness_v0_9"] < 0.5
    # Criteria: QGC-C04 (zero latent Bohmian nodal singularities via Kahler/QFIM cushion)
    assert rep["bohm_naive_scalar_nodal_blowup_rho1e6"] > 9.9e12
    assert abs(rep["bohm_kahler_regularized_at_node"] - 10.0) < 1e-14
    assert abs(rep["bohm_qfim_energy_at_zero_density"]) < 1e-15
    assert abs(rep["bohm_dual_schubert_saddle_cushion"] - 5.0) < 1e-14
    assert rep["bohm_sk_evanescent_speed_err"] < 1e-14
    assert rep["bohm_regularized_dwell_energy_v2"] <= 15.0 < rep["bohm_stalled_dwell_energy_v1e2"]


# Criteria: QGC-A02, QGC-A03, QGC-A07, QGC-B03, QGC-C04, QGC-C05
def test_pyo3_and_mpmath_qg_eng5_collapse_pde_and_real_data_ingestion():
    out = run_pyo3_and_mpmath_qg_eng5_collapse_and_data_ingestion()
    assert out["manifest_verified_files"] == 13
    pde = out["collapse_pde_and_operator_bmv"]
    ing = out["experimental_ingestion"]
    # Criteria: QGC-B03, QGC-C04 (Poisson-Israel mass inflation vs Inner-Extremal kappa_- = 0)
    assert pde["hayward_poisson_israel_final_mass_ratio"] > 1e5
    assert abs(pde["inner_extremal_poisson_israel_final_mass_ratio"] - 1.0) < 1e-14
    assert abs(pde["inner_extremal_kappa_ratio"]) < 1e-15
    # Criteria: QGC-A07 (4x4 operator BMV von Neumann entropy)
    assert pde["bmv_op_4x4_von_neumann_entropy_bits"] > 0.0
    # Criteria: QGC-A02 (ALPHA-g primary data), QGC-A03, QGC-C05 (LVK GWTC-5.0 tensor vs scalar/vector)
    assert ing["alpha_g_table1_bias_points"] == 13
    assert ing["alpha_g_total_trials"] == 87
    assert ing["lvk_gwtc5_log10b_scalar_vs_tensor"] < -19.4
    assert ing["lvk_gwtc5_log10b_vector_vs_tensor"] < -6.3


# Criteria: QGC-B01, QGC-C01, QGC-C02, QGC-C03, QGC-C04
def test_pyo3_and_mpmath_qg_sections_10_to_13_audit():
    import math

    rep = run_pyo3_and_mpmath_qg_sections_10_to_13_audit()
    # Criteria: QGC-C01 (Kerr r_+, Kottler-dS, EHT shadow, quasi-dS n_s, Laniakea H_loc)
    assert rep["kerr_r_plus_a08_over_rs"] < 1.0
    assert rep["kottler_sds_lapse_deficit"] > 0.0
    assert rep["slow_roll_ns_quasi_ds"] < 1.0
    assert rep["laniakea_h_loc_km_s_mpc"] > 67.4
    # Criteria: QGC-C02 (Hayward, Reuter RG, & Wald Gauss-Bonnet first-law entropies; Sakharov matching)
    assert rep["hayward_first_law_entropy_rp10"] > math.pi * 100.0
    assert rep["reuter_rg_entropy_rp10"] > math.pi * 100.0
    assert abs(rep["wald_gb_shift_chi2"] - 8.0 * math.pi) < 1e-13
    assert abs(rep["superfluid_sakharov_c_sf_match"] - 0.25) < 1e-14
    # Criteria: QGC-C03 (4-party Sato multipartite tripartite information I_3 < 0)
    assert rep["sato_4party_tripartite_info_i3"] < -0.109
    # Criteria: QGC-B01 (superluminal vs subluminal dispersion & LHAASO GRB 221009A LIV bounds)
    assert rep["superluminal_vg_sq_at_half"] > 1.0 > rep["subluminal_vg_sq_at_half"]
    assert abs(rep["subluminal_turning_point_vg_sq"]) < 1e-15
    assert rep["lhaaso_quadratic_liv_ep"] < 1.0 < rep["lhaaso_linear_liv_ep"]
    # Criteria: QGC-C04 (Kantowski-Sachs vs local dS BH interior & Hayward O(r^5) core)
    assert rep["kantowski_sachs_interior_lapse"] < 0.0 < rep["local_ds_core_lapse"]
    assert rep["hayward_minus_local_ds_core"] > 0.0


# Criteria: QGC-A05, QGC-B01, QGC-C03, QGC-C04
def test_qg_eng_phase2_superposition_aretakis_echo_and_2coupling_rg():
    import math

    import signals_numerical_adapter as sna
    import sympy as sp

    # 1. Criteria: QGC-C03 (legacy QG-NS3) multi-point Sato cat superposition vs single-point Gaussian anti-bunching
    r1 = sna.py_audit_sato_multipoint_nongaussian(1.0)
    assert abs(r1["overlap_det"]) < 1e-15
    assert abs(r1["cat_occupation"] - 0.5) < 1e-15
    assert abs(r1["cat_covariance"] - 0.25) < 1e-15
    assert r1["gaussian_ceiling_violated"] is True

    # 2. Criteria: QGC-C04 (legacy QG-NS4) triple-root Aretakis suppression & symbolic f'''(r_-) = -2214/131 at (1, 10)
    r = sp.Symbol("r")
    rm, rp = sp.Rational(1), sp.Rational(10)
    c_ie = rm * rp / (rm + 3 * rp)
    f_ie = (r - rm) ** 3 * (r - rp) * (r + c_ie) / (r**5 + c_ie * rm**3 * rp)
    assert sp.simplify(f_ie.subs(r, rm)) == 0
    assert sp.simplify(sp.diff(f_ie, r, 1).subs(r, rm)) == 0
    assert sp.simplify(sp.diff(f_ie, r, 2).subs(r, rm)) == 0
    f3_exact = sp.simplify(sp.diff(f_ie, r, 3).subs(r, rm))
    assert f3_exact == sp.Rational(-2214, 131)

    ra = sna.py_audit_inner_extremal_aretakis(1.0, 10.0, 0.2, 1.0, 10.0)
    assert abs(ra["f_at_rm"]) < 1e-15 and abs(ra["df_at_rm"]) < 1e-15
    assert abs(ra["f3_coeff_at_rm"] - float(f3_exact)) < 1e-12
    assert abs(ra["d2_phi_growth"]) < 1e-15
    assert ra["d3_phi_at_vmax"] > 0.0

    # 3. Criteria: QGC-C04 (legacy QG-NS4) horizonless Hayward light-ring & GW echo threshold
    re20 = sna.py_audit_horizonless_light_ring_echo(2.0, 1.0, 4000)
    assert re20["f_min"] > 0.16 and re20["light_ring_count"] == 0
    re25 = sna.py_audit_horizonless_light_ring_echo(2.5, 1.0, 4000)
    assert re25["f_min"] > 0.0 and re25["light_ring_count"] == 2 and re25["echo_delay_lcore"] > 60.0

    # 4. Criteria: QGC-A05 (QG-ENG-2) coupled 2-coupling (g, g_C3) Weinberg-Reuter + Goroff-Sagnotti RG audit
    b1 = 22.0 / (3.0 * math.pi)
    b2 = 1.0 / (6.0 * math.pi)
    rg = sna.py_audit_goroff_sagnotti_2coupling_rg(b1, b2, 0.5, 4000)
    assert abs(rg["g_star"] - 6.0 * math.pi / 23.0) < 1e-14
    assert 3.0e-7 < rg["g_c3_star"] < 3.4e-7
    assert rg["g_at_mp"] > 0.0 and rg["g_c3_at_mp"] > 0.0 and rg["stays_positive"] is True

    # 5. Criteria: QGC-B01 (QG-ENG-3) Collins radiative percolation bound: alpha/pi > 10^11 * 3e-15
    collins = (1.0 / 137.0) / math.pi
    assert collins > 1e11 * 3e-15
    assert 3e-15 / collins < 1.3e-12


# Criteria: QGC-A02, QGC-A05, QGC-A07, QGC-B01, QGC-C04, QGC-C05
def test_qg_open_1234_3coupling_nonspherical_custodial_and_lab_forecasts():
    import math

    import signals_numerical_adapter as sna

    r = sna.py_audit_qg_open_gates_3coupling_nonspherical_lab()
    assert abs(r["g_star_3"] - 0.7 * 6.0 * math.pi / 23.0) < 1e-14
    assert r["g_c3_star_3"] > 0.0
    assert 1.1e-6 < r["custodial_scale_max"] < 1.15e-6
    assert r["max_v_ell_at_rm"] < 1e-15
    assert 0.6 < r["bmv_phase_rad"] < 0.7
    assert 0.0 < r["laser_deflection_rad"] < 1e-25
    assert r["all_three_lab_gates_measured"] is False


# Criteria: QGC-A03, QGC-A05, QGC-B01, QGC-D04
def test_model17a_ghost_free_nonlocal_uv_and_dirac_closure():
    import signals_numerical_adapter as sna

    r = sna.py_audit_model17a_ghost_free_uv_and_dirac(1.5, 0.42)
    assert r["min_form_factor_norm"] > 0.0
    assert r["peak_x3_exp"] <= (3.0 / 1.5) ** 3
    assert r["uv_integral_err"] < 1e-7
    assert abs(r["dirac_beta_tot"] - 1.0) < 1e-15
    assert r["dirac_skew_err"] < 1e-15


# Criteria: QGC-A02, QGC-B01
def test_model17b_custodial_percolation_mechanisms():
    import signals_numerical_adapter as sna

    r = sna.py_audit_model17b_custodial_mechanisms()
    assert r["susy_shift_at_1e6"] <= 3e-15
    assert 0.53 < r["rg_gamma_crit"] < 0.54
    assert r["weak_qed_shift"] > 1e11 * 3e-15
    assert r["strong_rg_shift"] <= 3e-15
    assert abs(r["universal_birefringence"]) < 1e-15


# Criteria: QGC-A03, QGC-B01, QGC-D04
def test_model17a_brst_unitarity_and_optical_theorem():
    import signals_numerical_adapter as sna

    r = sna.py_audit_model17a_brst_unitarity_and_optical()
    assert r["q_sq_norm"] < 1e-15
    assert r["brst_gauge_inv_err"] < 1e-15
    assert r["s_unitarity_err"] < 1e-14
    assert r["optical_theorem_max_err"] < 1e-14
    assert r["min_im_t_diag"] > 0.0


# Criteria: QGC-A02, QGC-B01
def test_model17b_superfluid_custodial_substrate():
    import signals_numerical_adapter as sna

    r = sna.py_audit_model17b_superfluid_custodial_substrate(2e-15)
    assert abs(r["locked_split"]) < 1e-15
    assert abs(r["coupled_split"] - 4e-15) < 1e-25
    assert r["coupling_ratio"] <= 3e-15
    assert r["parity_asymmetry_err"] < 1e-15


# Criteria: QGC-B03, QGC-C04
def test_3p1d_nonlinear_collapse_backreaction_stability():
    import signals_numerical_adapter as sna

    r = sna.py_audit_3p1d_nonlinear_collapse_backreaction(10.0, 0.2, 2.5, 20.0)
    assert r["hayward_final_mass"] > 1e6
    assert 10.0 <= r["ie_final_mass"] <= r["ie_theoretical_ceiling"] + 1e-12
    assert 9.0 < r["bondi_final_mass"] < 10.0
    assert r["bondi_monotone"] is True


# Criteria: QGC-A05, QGC-D01
def test_4d_wetterich_litim_frg_audit():
    import signals_numerical_adapter as sna

    r = sna.py_audit_4d_wetterich_litim_frg(2.0, 0.15, 2.0)
    assert r["ir_gap_err"] < 1e-15
    assert abs(r["uv_decoupling_val"]) < 1e-15
    assert abs(r["threshold_ratio"] - 3.0) < 1e-14
    assert abs(r["uv_contraction_factor"] - 0.01) < 1e-15


# Criteria: QGC-D02, QGC-D03
def test_4d_os_reflection_and_continuum_limit_audit():
    import signals_numerical_adapter as sna

    r = sna.py_audit_4d_os_reflection_and_continuum_limit()
    assert r["os_norm_sq"] > 0.0
    assert 0.0 < r["g_tau_20"] < r["g_tau_05"]
    assert r["monotone_decay"] is True
    assert r["richardson_err"] < 1e-6


# Criteria: QGC-D01, QGC-D02
def test_4d_euclidean_measure_ghp_minlos_audit():
    import signals_numerical_adapter as sna

    r = sna.py_audit_4d_euclidean_measure_ghp_minlos()
    assert r["cyl_consistency_err"] < 1e-15
    assert abs(r["ghp_dewitt_eig"] - (-1.0)) < 1e-15
    assert 0.0 < r["ghp_stabilized_w"] <= 1.0
    assert 0.0 < r["minlos_z_j"] < 1.0
    assert r["minlos_even_err"] < 1e-15


# Criteria: QGC-D02, QGC-D03
def test_4d_nongaussian_os_measure_u4_audit():
    import signals_numerical_adapter as sna

    r = sna.py_audit_4d_nongaussian_os_measure_u4()
    assert abs(r["u4_gaussian"]) < 1e-12
    assert r["u4_interacting"] < -0.05
    assert abs(r["u4_3pt_zero"] - (-2.0 / 3.0)) < 1e-15
    assert r["os_interacting_norm_sq"] > 1.0


# Criteria: QGC-B01, QGC-D04
def test_4d_continuum_quantum_dirac_hh_audit():
    import signals_numerical_adapter as sna

    r = sna.py_audit_4d_continuum_quantum_dirac_hh()
    assert r["max_skew_err"] < 1e-15
    assert abs(r["const_lapse_val"]) < 1e-15
    assert r["max_jacobi_err"] < 1e-12
    assert r["sd_asd_anomaly_residual"] < 1e-15


# Criteria: QGC-A01..A07, QGC-B01..B03, QGC-C01..C05, QGC-D01..D04 (canonical group bijection)
def test_qg_criteria_canonical_bijection_and_groups():
    from sustainablefactory.quantum_gravity_sufficiency import (
        CANONICAL_QG_CRITERIA_GROUPS,
        LEGACY_QG_CRITERIA_MAP,
    )

    assert len(LEGACY_QG_CRITERIA_MAP) == 15
    assert len(set(LEGACY_QG_CRITERIA_MAP.values())) == 15
    abc = (
        CANONICAL_QG_CRITERIA_GROUPS["Group A"]
        + CANONICAL_QG_CRITERIA_GROUPS["Group B"]
        + CANONICAL_QG_CRITERIA_GROUPS["Group C"]
    )
    assert set(abc) == set(LEGACY_QG_CRITERIA_MAP.values())
    assert len(CANONICAL_QG_CRITERIA_GROUPS["Group A"]) == 7
    assert len(CANONICAL_QG_CRITERIA_GROUPS["Group B"]) == 3
    assert len(CANONICAL_QG_CRITERIA_GROUPS["Group C"]) == 5
    assert len(CANONICAL_QG_CRITERIA_GROUPS["Group D"]) == 4


# Criteria: QGC-A02, QGC-A03, QGC-A05, QGC-A07, QGC-B01, QGC-B02, QGC-B03,
#           QGC-C03, QGC-C04, QGC-C05, QGC-D01, QGC-D02, QGC-D03, QGC-D04
def test_qg_eng7_to_eng13_open_gate_closure_audits():
    rep = run_pyo3_and_mpmath_qg_eng7_to_eng13_audit()
    e7, e8, e9 = rep["eng7"], rep["eng8"], rep["eng9"]
    e10, e11, e12, e13 = rep["eng10"], rep["eng11"], rep["eng12"], rep["eng13"]

    # QG-ENG-7 — Criteria: QGC-A03, QGC-A05, QGC-D01, QGC-D02, QGC-D03
    assert e7["frg_drift_8"] < e7["frg_drift_6"]
    assert e7["os_cs_margin"] >= 0.0
    assert e7["u4_cont"] < -0.05
    assert e7["nonlocal_l3_err"] < 1e-6
    assert e7["stelle_ghost_res"] == -1.0

    # QG-ENG-8 — Criteria: QGC-A03, QGC-B01, QGC-D04
    assert e8["weyl_comm_err"] < 1e-15
    assert e8["trace_inv_err"] < 1e-14
    assert e8["dirac_reg_err_1e4"] < 1e-7
    assert e8["krein_phys_norm_err"] < 1e-15

    # QG-ENG-9 — Criteria: QGC-A02, QGC-B01 (analog custodial percolation & PPN bounds)
    assert e9["two_loop_weak_shift"] > 1e11 * 3e-15
    assert e9["two_loop_strong_shift"] <= 3e-15
    assert e9["ppn_alpha1"] < 4e-5 and e9["ppn_alpha2"] < 2e-9
    assert e9["nogo_splitting"] > 6e-15
    assert e9["model17a_independent_of_17b"] is True

    # QG-ENG-10 — Criteria: QGC-B02, QGC-C03
    assert e10["k4_nongaussian_cov"] > 0.0
    assert e10["otoc_tstar"] < e10["otoc_t0"]
    assert e10["bi_match_err"] < 1e-14
    assert e10["qes_peak_err"] < 1e-4
    assert e10["hs_det_exp_ratio"] <= 1.0

    # QG-ENG-11 — Criteria: QGC-B03, QGC-C04 (Live time-evolved 3+1D PDE + grid convergence + Aretakis + echoes + QFIM)
    assert 0.0 < e11["bssn_kret_max"] < 100.0
    assert 0.5 < e11["bssn_min_lapse"] <= 1.0
    assert e11["bssn_hamiltonian_l2"] < e11["bssn_hamiltonian_l2_coarse_13"]
    assert e11["bssn_hamiltonian_l2"] < 0.05
    assert e11["wave_pde_l2_err_17"] < e11["wave_pde_l2_err_13"]
    assert e11["wave_pde_l2_err_17"] < 0.01
    assert e11["triaxial_energy_final"] < e11["triaxial_energy_initial"]
    assert e11["live_3d_qfim_trace_max"] > 0.0
    assert e11["live_3d_qfim_fs_err"] < 1e-13
    assert e11["aretakis_d3_decay_ratio"] < 1e-2
    assert e11["kerr_echo_delay"] > 30.0
    assert e11["min_kahler_denom"] >= 1.0
    assert e11["min_qfim_cushion"] >= 5.0

    # QG-ENG-12 — Criteria: QGC-A02, QGC-A07, QGC-C05
    assert 1.0 < e12["alpha_g_chi2_1g"] < 2.0
    assert e12["bmv_mass_gap_ratio"] > 4.0e7
    assert 0.3 < e12["bmv_vis_threshold"] < 0.35
    assert e12["bec_th_invariant_err"] < 1e-30
    assert abs(e12["sbh_halving_ratio"] - 0.5) < 1e-15
    assert e12["all_three_lab_gates_measured"] is False

    # QG-ENG-13 — Criteria: QGC-A01..A07, QGC-B01..B03, QGC-C01..C05, QGC-D01..D04 (promotion governance)
    assert (e13["proto_17a_legacy_score"], e13["proto_17a_group_c"], e13["proto_17a_group_d"]) == (5, 3, 0)
    assert (e13["promoted_17a_legacy"], e13["promoted_17a_group_c"], e13["promoted_17a_group_d"]) == (10, 5, 4)
    assert (e13["conditional_17b_group_a"], e13["conditional_17b_legacy"]) == (7, 9)
    assert e13["bh_interior_gated_closed"] is False
