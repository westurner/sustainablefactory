"""Parametrized SymPy, Rust/PyO3, and live ngspice co-simulation tests for
the Apache-2.0 Hybrid Grassmannian Multi-Physics Circuit Simulator."""

from __future__ import annotations

import math
import shutil
from pathlib import Path

import pytest
import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.grassmannian_circuit_sim import (
    evaluate_reused_qci_grassmannian_blocks,
    run_ngspice_divider_dc,
    run_ngspice_rc_transient,
    run_rust_fast_circuit_hybrid_benchmarks,
    sympy_laser_holo_nanolith_identities,
    sympy_mna_divider_vout,
    sympy_mna_rc_backward_euler,
    sympy_optical_amplification_identities,
    sympy_qtt_ndm_jeffrey_identities,
)


def test_sympy_mna_and_multiphysics_identities():
    v_in, r1, r2 = sp.symbols("v_in r1 r2", positive=True)
    assert sp.simplify(sympy_mna_divider_vout() - v_in * r2 / (r1 + r2)) == 0

    v_n, r, c, dt = sp.symbols("v_n r c dt", positive=True)
    expected_be = (v_n + (dt / (r * c)) * v_in) / (1 + dt / (r * c))
    assert sp.simplify(sympy_mna_rc_backward_euler() - expected_be) == 0


@pytest.mark.parametrize(
    "v_in,r1,r2",
    [
        (5.0, 1000.0, 1000.0),
        (3.3, 4700.0, 10000.0),
        (12.0, 2200.0, 680.0),
    ],
)
def test_rust_mna_divider_matches_exact_and_ngspice(v_in: float, r1: float, r2: float):
    rust_vout = sna.py_mna_solve_divider_dc(v_in, r1, r2)
    exact = v_in * r2 / (r1 + r2)
    assert abs(rust_vout - exact) < 1e-12
    if shutil.which("ngspice") is not None:
        ng_vout = run_ngspice_divider_dc(
            v_in, r1, r2, Path(".tmp/ngspice_hybrid_sim")
        )
        assert abs(rust_vout - ng_vout) < 1e-4


def test_rust_mna_rc_transient_matches_ngspice_and_analytic():
    v_in, r_ohm, c_farad, dt_s, steps = 5.0, 1000.0, 1e-6, 1e-5, 500
    t_stop = dt_s * steps
    _, volts = sna.py_mna_rc_transient_be(v_in, r_ohm, c_farad, dt_s, steps, 0.0)
    analytic = v_in * (1.0 - math.exp(-t_stop / (r_ohm * c_farad)))
    assert abs(volts[-1] - analytic) < 5e-3
    if shutil.which("ngspice") is not None:
        ng_final = run_ngspice_rc_transient(
            v_in, r_ohm, c_farad, dt_s, t_stop, Path(".tmp/ngspice_hybrid_sim")
        )
        assert abs(volts[-1] - ng_final) < 5e-3


def test_hybrid_grassmannian_circuit_sim_audit_pyo3():
    rep = sna.py_grassmannian_circuit_sim_audit()
    assert abs(rep["mna_divider_vout_v"] - 2.5) < 1e-12
    assert abs(rep["lhat_v5_readout_gain_balanced"] - 1.0) < 1e-12
    assert rep["lhat_v5_bitmap_capacity_tb"] > 82_200.0
    assert rep["fredkin_involution_ok"] is True
    assert rep["adder_all8_ok"] is True
    assert rep["all_optical_lif_spiked"] is True
    assert rep["qci_gxc_spin_pol_dim"] == 14
    assert abs(rep["cayley_norm_sq"] - 1.0) < 1e-12
    assert rep["qfim_3m_closure_err"] < 1e-12
    assert abs(rep["semi_dirac_klein_ratio"] - 101.0) < 1e-12
    assert abs(rep["semi_dirac_canal_tan_sq"] - 0.25) < 1e-12
    assert abs(rep["semi_dirac_thz_contrast"] - (9.0 / 11.0)) < 1e-12
    assert rep["qudit_dim_hierarchy_ok"] is True
    assert rep["qudit_10x100_gt_2p66"] is True
    assert abs(rep["ckw_ghz_tangle"] - 1.0) < 1e-12
    assert abs(rep["ckw_w_tangle"]) < 1e-12
    assert abs(rep["werner_p_star"] - 0.747_614) < 1e-4
    assert abs(rep["werner_f_star"] - 0.810_710) < 1e-4
    assert rep["dispersive_absorbed_j"] == 0.0

    # Cross-check directly against reused engines in sustainablefactory/qci_grassmannian_dft.py
    py_blocks = evaluate_reused_qci_grassmannian_blocks()
    assert py_blocks["vrc_valid"] is True
    assert float(py_blocks["vrc_plucker_residual"]) < 1e-12
    assert py_blocks["gxc_c_alpha_shape"] == (2, 4)
    assert py_blocks["gxc_c_beta_shape"] == (1, 4)
    for key in (
        "qci_gxc_spin_pol_dim",
        "qudit_dim_hierarchy_ok",
        "qudit_10x100_gt_2p66",
    ):
        assert rep[key] == py_blocks[key]
    for key in (
        "semi_dirac_klein_ratio",
        "semi_dirac_canal_tan_sq",
        "semi_dirac_thz_contrast",
        "semi_dirac_zt_aniso_gain",
        "semi_dirac_dit_coherence_gain",
        "spp_step_1550_nm",
        "cp_compression_ratio",
    ):
        assert abs(rep[key] - float(py_blocks[key])) < 1e-9

    assert rep["tequila_gr26_plucker_dim"] == 15
    assert rep["tequila_gr36_plucker_dim"] == 20
    assert abs(rep["tequila_gr26_compression_ratio"] - (64.0 / 15.0)) < 1e-12
    assert rep["tequila_bell_plucker_res"] < 1e-12
    assert rep["tequila_bell_vrc_res"] < 1e-12


def test_rust_fast_circuit_hybrid_soliton_rydberg_kerr_qfim():
    res = run_rust_fast_circuit_hybrid_benchmarks()
    assert res["fredkin_110_basis_idx"] == 0b101
    assert abs(float(res["rydberg_sat_phase_rad"]) - (2.0 * -0.35)) < 1e-12
    assert abs(float(res["rydberg_unsat_phase_rad"]) - (3.0 * -0.35)) < 1e-12
    assert abs(float(res["kerr_norm_sq"]) - 1.0) < 1e-12
    assert res["causal_do_basis_idx"] == 0b10
    assert res["ghz_sparse_support"] == 2
    assert res["ghz_basis_indices"] == [0b000, 0b111]
    assert abs(float(res["qng_qfim_over_g_fs"]) - 4.0) < 1e-9
    assert abs(float(res["qng_energy"]) - math.cos(0.6)) < 1e-9


def test_optical_amplification_devices_audit_pyo3():
    ids = sympy_optical_amplification_identities()
    assert ids["hopfield_g2_residual"] == 0
    assert ids["spp_ratio_residual"] == 0
    assert ids["opa_gate_net_sq"] == 0
    assert ids["cbas_fresnel"] == sp.Rational(1089, 9025)

    a = sna.py_optical_amplification_devices_audit()
    assert 0.024 < a["rgo_polycbd_f_enz"] < 0.026
    assert a["rgo_polycbd_blue_shift_ratio"] > 1.99
    assert abs(a["rgo_acnt_reset_ns"] - 4.0) < 1e-12
    assert a["lcs_sted_linewidth_nm"] < 20.0
    assert a["rpg_bandwidth_mev"] < a["rtg_bandwidth_mev"]
    assert a["vortex_via_oam_out"] == 3
    assert a["vortex_via_arc_factor_sq"] > 1.0
    assert abs(a["aqm_kelvin_v_sq"] - 100.0) < 1e-12
    assert abs(a["aqm_cbf_safe_power"] - 2.0) < 1e-12
    assert abs(a["shg_opa_amp_gain"] - 4.0) < 1e-12
    assert abs(a["shg_opa_sq_gain"] - 0.25) < 1e-12
    assert abs(a["shg_opa_gate_net_sq"]) < 1e-12
    assert abs(a["rgo_nyquist_pitch_nm"] - 400.0) < 1e-12
    assert abs(a["rgo_pauli_blocked_alpha"]) < 1e-12
    assert abs(a["gte_phase_boost"] - 3.0) < 1e-12
    assert abs(a["gte_reflectance_sq"] - 1.0) < 1e-12
    assert abs(a["rgo_speckle_c2"] - 1e-6) < 1e-18
    assert abs(a["epaper_switch_ms"] - 25.0) < 1e-12
    assert abs(a["bio_tpu_clear_t"] - 0.92) < 1e-12
    assert abs(a["bio_tpu_blackout_t"]) < 1e-12
    assert abs(a["cnc_bragg_green_nm"] - 540.0) < 1e-12
    assert abs(a["nd_shg_amber_nm"] - 590.0) < 1e-12
    assert abs(a["nv_odmr_mhz"] - 280.0) < 1e-12
    assert abs(a["cnc_net_link_gain_db"]) < 1e-12
    assert abs(a["cbas_fresnel_reflectance"] - float(ids["cbas_fresnel"])) < 1e-12
    assert a["scarf_taper_loss"] < a["cbas_fresnel_reflectance"]
    q_cav, v_norm = sp.symbols("q_cav v_norm", positive=True)
    purcell_exact = float(ids["nv_purcell_expr"].subs({q_cav: 100, v_norm: sp.Rational(1, 10)}).evalf())
    assert abs(a["nv_purcell_factor"] - purcell_exact) < 1e-9
    assert 0.29 < a["penrose_max_eff"] < 0.30
    assert a["zeldovich_r2"] > 1.0
    assert a["yang_eod_ratio"] > 9.64
    assert abs(a["lhat_v2_raw_tb"] - 1440.0) < 1e-12
    assert abs(a["lhat_v2_usable_tb"] - 960.0) < 1e-12
    assert abs(a["lhat_v2_recovery_ratio"] - 1.0) < 1e-12
    assert a["iodine_shelved_retention"] > 0.85
    assert a["anti_stokes_cop_n20"] > 0.0
    assert a["super_hpbh_practical_cop"] < a["super_hpbh_carnot_cop"]
    assert a["lhat_v1_mux"] == 3000
    assert abs(a["lhat_v1_raw_tb"] - 720.0) < 1e-12
    assert abs(a["vacnt_quench_ps"] - 100.0) < 1e-12
    assert a["qft_rk_delta_t_c"] < 60.0
    assert abs(a["polariton_rabi_gap"] - 0.24) < 1e-12
    assert abs(a["polariton_reconstructed_g2"] - 0.0144) < 1e-12
    assert a["spp_n_eff_sq"] > 2.25
    assert abs(a["spp_skin_depth_ratio"] - a["spp_reconstructed_ratio"]) < 1e-12


@pytest.mark.parametrize(
    "total_len_m,alpha_db_per_m,gain_db,expected_spacing_m,expected_count",
    [
        (10_000.0, 0.005, 0.05, 10.0, 1000),
        (10_000.0, 0.005, 0.50, 100.0, 100),
        (10_000.0, 0.005, 12.0, 2400.0, 5),
        (1_000.0, 0.5, 12.0, 24.0, 42),
        (1_000.0, 0.5, 17.25, 34.5, 29),
    ],
)
def test_cnc_repeater_spacing_and_datacenter_hpc_bands(
    total_len_m, alpha_db_per_m, gain_db, expected_spacing_m, expected_count
):
    res = sna.py_plan_cnc_repeaters_and_bands(total_len_m, alpha_db_per_m, gain_db)
    assert abs(res["max_spacing_m"] - expected_spacing_m) < 1e-12
    assert res["station_count_ceil"] == expected_count
    assert res["per_station_required_db"] <= gain_db + 1e-12
    assert abs(res["net_link_gain_db"]) < 1e-10
    assert res["planck_suppression_sq_1550nm"] < 1e-55
    wls = [b[0] for b in res["bands"]]
    assert wls == sorted(wls)
    assert 850.0 in wls and 1310.0 in wls and 1550.0 in wls and 1590.0 in wls


def test_laser_holo_nanolith_devices_audit_pyo3():
    ids = sympy_laser_holo_nanolith_identities()
    assert ids["sigma3_sq_5"] == 5
    assert ids["zc_sq_6250"] == 6250
    assert ids["lora_residual"] == 0
    assert ids["sted_sq_405"] == sp.Rational(2025, 112) ** 2

    a = sna.py_laser_holo_nanolith_audit()
    assert abs(a["holo_recovered_sigma3_sq"] - 5.0) < 1e-12
    assert abs(a["holo_recovered_zc_sq"] - 6250.0) < 1e-12
    assert a["holo_crossed_axial_precision"] > 2.0 / 16.0
    assert abs(a["lhat_v1_raw_tb"] - 720.0) < 1e-12
    assert abs(a["lhat_v1_usable_tb"] - 480.0) < 1e-12
    assert a["qft_rk_delta_t_c"] < 60.0
    assert abs(a["vacnt_reset_ps"] - 100.0) < 1e-12
    assert abs(a["pressed_llm_lora_residual"] - 0.6) < 1e-12
    assert a["pressed_llm_1t_models_per_cartridge"] == 480
    assert abs(a["sted_linewidth_nm"] - float(sp.sqrt(ids["sted_sq_405"]).evalf())) < 1e-9
    assert abs(a["bragg_532_period_nm"] - (532.0 / 3.18)) < 1e-12
    assert a["single_flash_sp3_hazards"] == 3
    assert a["multi_flash_sp3_hazards"] == 0
    assert abs(a["rad_recomb_1cycle_kj"] - (-395.0)) < 1e-12
    assert abs(a["rad_recomb_10cycle_kj"] - 541.0) < 1e-12
    assert abs(a["vortex_via_oam_out"] - 3) < 1e-12
    assert abs(a["aqm_kelvin_v_sq"] - 100.0) < 1e-12
    assert abs(a["aqm_cbf_safe_power"] - 2.0) < 1e-12
    assert ids["lcs_strain_gap"] == 0
    assert ids["teal_carbon_cost"] == sp.Rational(1, 3)
    assert ids["pcqd_purcell_ns"] == sp.Rational(1, 10)
    assert abs(a["lcs_pet_shock_gpa"] - 15.0) < 1e-12
    assert abs(a["lcs_hydrocarbon_shock_gpa"] - 25.0) < 1e-12
    assert abs(a["h2_plasma_sp2_sp3_selectivity"] - 500.0) < 1e-12
    assert abs(a["teal_carbon_net_cost_usd_kg"] - float(ids["teal_carbon_cost"].evalf())) < 1e-12
    assert a["co2_scrub_net_cost_usd_kg"] < 0.0
    assert abs(a["lcs_critical_strain_gap"]) < 1e-12
    assert abs(a["rgo_polycbd_f_enz"] - float(ids["rgo_polycbd_f_enz"].evalf())) < 1e-12
    assert abs(a["pcqd_purcell_lifetime_ns"] - float(ids["pcqd_purcell_ns"].evalf())) < 1e-12


def test_qtt_ndm_jeffrey_audit_pyo3():
    ids = sympy_qtt_ndm_jeffrey_identities()
    q = sna.py_qtt_ndm_jeffrey_audit()
    assert abs(q["plucker_lindblad_comp_4_2"] - float(ids["plucker_lindblad_4_2"])) < 1e-12
    assert abs(q["homodyne_meridian_z_drift"] - float(ids["meridian_z_drift"])) < 1e-12
    assert abs(q["homodyne_equator_phi_kick"] - float(ids["equator_phi_kick"])) < 1e-12
    assert abs(q["bell_concurrence_sq"] - 1.0) < 1e-12
    assert q["evanescent_v_osm"] > 0.0
    assert abs(q["time_slit_fringe_thz"] - 31.0) < 1e-12
    assert q["kerr_3ph_phase_rad"] < q["blockade_3ph_phase_rad"]
    assert q["kahler_bohm_cushion"] > 0.0
    assert abs(q["skyrmion_charge"] - float(ids["skyrmion_charge"])) < 1e-12
    assert q["kitaev_topo_in_band"] is True
    assert q["kitaev_topo_out_band"] is False
    assert abs(q["mzm_parity_contrast"] - float(ids["mzm_parity_contrast"])) < 1e-12
    assert abs(q["jeffrey_posterior"] - float(ids["jeffrey_posterior"])) < 1e-12
    assert q["quantum_jeffrey_posterior"] > q["jeffrey_posterior"]


def test_mna_coupled_rtd_ndr_sa_stamp_pyo3():
    passive = sna.py_mna_solve_spiking_rtd_sa_node(
        1.0, 1.0, 0.3, 0.1, 1.0, 0.05, 0.2, 0.0, 1.0
    )
    ndr = sna.py_mna_solve_spiking_rtd_sa_node(
        1.0, 1.0, 0.1, 0.3, 1.0, 0.05, 0.2, 2.0, 1.0
    )
    assert passive["g_rtd_eff"] > 0.0 and ndr["g_rtd_eff"] < 0.0
    assert ndr["t_sa"] > passive["t_sa"]
    assert ndr["v_node2"] > passive["v_node2"]


def test_integrated_3d_and_multidomain_simulators_audit_pyo3():
    s = sna.py_integrated_3d_and_multidomain_simulators_audit()
    assert s["thermo_mag_max_temp_k"] > 300.0
    assert s["fusion_3d_steps"] >= 1 and s["fusion_3d_particles"] == 8
    assert s["wakefield_3d_particles"] == 8 and s["wakefield_3d_omega_p"] > 0.0
    assert s["fdtd_tr_to_forward_ratio"] > 0.0 and s["fdtd_momentum_rel_err"] < 1e-2
    assert s["mb_bloch_norm_max_err"] < 1e-8
    assert abs(s["mb_enz_rabi_boost"] - 10.0) < 1e-9
    assert s["ptc_k_gap_count"] > 0 and s["ptc_thermal_margin_ns"] > 0.0
    assert abs(s["lhat_v2_recovered_eff"] - 1.0) < 1e-9
    assert s["bio_repressilator_klein_res"] < 1e-9
    assert s["bio_repressilator_stiefel_err"] < 1e-9
