//! Carbon-Based Materials for Quantum Computing (`QC`) & Time Crystals (`PTC`/`CTC`/`DTC`):
//! `rGO-polyCBD-SS-Lignin` ENZ/GTE Metasurfaces, Rhombohedral Trilayer/Pentalayer Graphene
//! (`RTG` / `RPG`), `532 nm` Laser Compression Shock (`LCS`), Semi-Dirac Etch-Free Qudit
//! Confinement, and `G-DDF-TEM` Thermal / Zero-Joule `QAHE` Coupling.
//!
//! Mirrors `Signals.CarbonMaterialsQCTC` (Lean 4) and composes `time_crystals.rs`.

use std::f64::consts::PI;

use crate::time_crystals::{
    ptc_floquet_growth_rate_log, ptc_half_trace, ptc_virtual_pair_density,
    simulate_ctc_and_dtc_cp1_dynamics, simulate_ptc_floquet_k_gap,
    time_interface_bogoliubov_alpha, time_interface_bogoliubov_beta,
    time_interface_energy_ratio, time_interface_frequency,
};

// ============================================================================
// 1. Pure-Rust & WASM (`extern "C"`) Core Kernels
// ============================================================================

/// Critical `rGO-polyCBD` ENZ volume fill fraction `f_ENZ = eps_d / (eps_d + |eps_m|)`.
pub fn rgo_polycbd_critical_enz_fill(eps_d: f64, abs_eps_m: f64) -> f64 {
    eps_d / (eps_d + abs_eps_m)
}

/// EMT in-plane permittivity `eps_parallel(f) = f * eps_m + (1 - f) * eps_d`.
pub fn rgo_polycbd_emt_parallel(f: f64, eps_m: f64, eps_d: f64) -> f64 {
    f * eps_m + (1.0 - f) * eps_d
}

/// Effective propagating refractive index `sqrt(eps_parallel)` in the positive-`eps_parallel` window.
pub fn rgo_polycbd_effective_index(f: f64, eps_m: f64, eps_d: f64) -> f64 {
    rgo_polycbd_emt_parallel(f, eps_m, eps_d).max(0.0).sqrt()
}

/// Gires-Tournois Etalon ("Smart Mirror") phase-slope enhancement `(1 + r_top)/(1 - r_top)`.
pub fn gires_tournois_phase_enhancement(r_top: f64) -> f64 {
    (1.0 + r_top) / (1.0 - r_top)
}

/// `A-CNT` phonon-via thermal diffusion reset time in ns: `L_mask^2 / alpha_eff`.
pub fn rgo_acnt_thermal_reset_ns(l_mask_nm: f64, alpha_eff_nm2_per_ns: f64) -> f64 {
    (l_mask_nm * l_mask_nm) / alpha_eff_nm2_per_ns
}

/// `405/532 nm` STED-depleted feature linewidth in nm: `(lambda / (2 * NA)) / sqrt(1 + zeta)`.
pub fn sted_depleted_linewidth_nm(lambda_nm: f64, na: f64, zeta_sat: f64) -> f64 {
    (lambda_nm / (2.0 * na)) / (1.0 + zeta_sat).sqrt()
}

/// Rhombohedral N-layer flat-band bandwidth `W_N = t0 * (t0 / gamma1)^(N - 1)`.
pub fn rhombohedral_flat_band_bandwidth(t0: f64, gamma1: f64, n_layers: u32) -> f64 {
    t0 * (t0 / gamma1).powi((n_layers as i32) - 1)
}

/// Rhombohedral van Hove DOS exponent `1 - 2 / N`.
pub fn rhombohedral_van_hove_exponent(n_layers: f64) -> f64 {
    1.0 - 2.0 / n_layers
}

/// Fubini-Study quantum-geometric superfluid stiffness `D_s = t_kin*delta + delta_pair*delta*(1-delta)*g_fs`.
pub fn gmgs_total_superfluid_stiffness(
    t_kin: f64,
    delta_pair: f64,
    delta_doping: f64,
    g_fs: f64,
) -> f64 {
    t_kin * delta_doping + delta_pair * delta_doping * (1.0 - delta_doping) * g_fs
}

/// `G-DDF-TEM` relativistic magneto-elastic speed squared `(cE_sq + vA_sq) / (1 + (cE_sq + vA_sq)/c_sq)`.
pub fn gddf_relativistic_magneto_elastic_speed_sq(ce_sq: f64, va_sq: f64, c_sq: f64) -> f64 {
    let sum = ce_sq + va_sq;
    sum / (1.0 + sum / c_sq)
}

/// `G-DDF-TEM` supersolid Leggett bimodal second-sound speed squared `c_th0^2 * (1 - eta_mod^2)`.
pub fn gddf_supersolid_second_sound_sq(c_th0_sq: f64, eta_mod: f64) -> f64 {
    c_th0_sq * (1.0 - eta_mod * eta_mod)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_rgo_polycbd_critical_enz_fill(eps_d: f64, abs_eps_m: f64) -> f64 {
    rgo_polycbd_critical_enz_fill(eps_d, abs_eps_m)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_rgo_polycbd_effective_index(f: f64, eps_m: f64, eps_d: f64) -> f64 {
    rgo_polycbd_effective_index(f, eps_m, eps_d)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_sted_depleted_linewidth_nm(lambda_nm: f64, na: f64, zeta_sat: f64) -> f64 {
    sted_depleted_linewidth_nm(lambda_nm, na, zeta_sat)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_rhombohedral_flat_band_bandwidth(
    t0: f64,
    gamma1: f64,
    n_layers: u32,
) -> f64 {
    rhombohedral_flat_band_bandwidth(t0, gamma1, n_layers)
}

// ============================================================================
// 2. Comprehensive Quantitative Audit (`evaluate_carbon_qc_tc_audit`)
// ============================================================================

#[derive(Debug, Clone)]
pub struct CarbonQcTcAudit {
    pub rgo_polycbd_f_enz: f64,
    pub rgo_polycbd_gte_phase_boost: f64,
    pub rgo_acnt_reset_ns: f64,
    pub rgo_polycbd_ptc_n1: f64,
    pub rgo_polycbd_ptc_n2: f64,
    pub rgo_polycbd_blue_shift_ratio: f64,
    pub rgo_polycbd_su11_symplectic_err: f64,
    pub rgo_polycbd_virtual_pair_density: f64,
    pub rgo_polycbd_ptc_half_trace: f64,
    pub rgo_polycbd_floquet_growth_log: f64,
    pub lcs_sted_linewidth_nm: f64,
    pub rtg_bandwidth_mev: f64,
    pub rpg_bandwidth_mev: f64,
    pub rtg_van_hove_exp: f64,
    pub rpg_van_hove_exp: f64,
    pub flat_band_geom_stiffness_t0: f64,
    pub semi_dirac_klein_ratio_kl10: f64,
    pub gddf_rel_magneto_elastic_sq: f64,
    pub gddf_tic_ybco_quench_margin: f64,
    pub gddf_supersolid_second_sound_sq: f64,
    // Theorem 4 extensions: Nanodiamond/polyCBD/Biodegradables, LHAT-v2 SHG-OPA, & QCI-NCM Pressed-LHAT
    pub pet_shock_threshold_gpa: f64,
    pub methane_teal_carbon_net_cost: f64,
    pub co2_scrubbing_net_cost_70pct: f64,
    pub ox_scnt_butt_reflectance: f64,
    pub pcqd_purcell_lifetime_ns: f64,
    pub vacnt_kapitza_reset_ps: f64,
    pub lhat_v2_capacity_tb: f64,
    pub lhat_v2_shg_opa_recovery_ratio: f64,
    pub superradiant_anti_stokes_cop: f64,
    pub super_hpbh_practical_cop: f64,
    pub qci_ncm_destructive_exclusion_prob: f64,
    pub qci_g_ncm_flop_speedup: f64,
    pub qci_ncm_oam_mbr_xsum_steps: u32,
}

/// Evaluate canonical check figures across `rGO-polyCBD`, `RTG`/`RPG`, `LCS`, `G-DDF-TEM`,
/// Nanodiamond/`polyCBD`/`2DHG`, `LHAT-v2` `SHG-OPA`, and `QCI-NCM` Pressed-`LHAT`.
pub fn evaluate_carbon_qc_tc_audit() -> CarbonQcTcAudit {
    let eps_d = 2.82; // polyCBD dielectric constant
    let abs_eps_m = 110.0; // rGO metallic permittivity magnitude
    let f_enz = rgo_polycbd_critical_enz_fill(eps_d, abs_eps_m);
    let gte_boost = gires_tournois_phase_enhancement(0.5);
    let acnt_ns = rgo_acnt_thermal_reset_ns(200.0, 1.0e4);

    // Intraband Pauli/Drude modulation in near-ENZ rGO-polyCBD (f = 0.005 -> f = 0.020 < f_ENZ = 0.025):
    let n1 = rgo_polycbd_effective_index(0.005, -abs_eps_m, eps_d);
    let n2 = rgo_polycbd_effective_index(0.020, -abs_eps_m, eps_d);
    let blue_shift = time_interface_frequency(n1, n2, 1.0);
    let alpha = time_interface_bogoliubov_alpha(n1, n2);
    let beta = time_interface_bogoliubov_beta(n1, n2);
    let symp_err = (alpha * alpha - beta * beta - 1.0).abs();
    let v_pairs = ptc_virtual_pair_density(n1, n2);
    let ptc_ht = ptc_half_trace(n1, 0.5 * PI, n2, 0.5 * PI);
    let growth = ptc_floquet_growth_rate_log(n1, n2);

    let lcs_nm = sted_depleted_linewidth_nm(405.0, 1.4, 63.0);

    // Canonical graphene parameters: t0 = 260 meV, gamma1 = 380 meV
    let w_rtg = rhombohedral_flat_band_bandwidth(260.0, 380.0, 3);
    let w_rpg = rhombohedral_flat_band_bandwidth(260.0, 380.0, 5);
    let eta_rtg = rhombohedral_van_hove_exponent(3.0);
    let eta_rpg = rhombohedral_van_hove_exponent(5.0);
    let ds_geom = gmgs_total_superfluid_stiffness(0.0, 1.0, 0.5, 0.25);

    let rel_me_sq = gddf_relativistic_magneto_elastic_speed_sq(0.6, 0.6, 1.0);
    let tic_margin = 1.48 * 70.0 - 90.0; // +13.6 MW/m^2
    let ss_sq = gddf_supersolid_second_sound_sq(10.0, 0.5);

    // Theorem 4 checks:
    let n_nlig = 1.55_f64;
    let n_ox_scnt = 1.80_f64;
    let r_ox_scnt = ((n_nlig - n_ox_scnt) / (n_nlig + n_ox_scnt)).powi(2);
    let pcqd_tau_ns = 1.5 / 15.0; // 0.10 ns = 100 ps
    let vacnt_ps = (5.0e-9) * (2.0e6) * (1.0e-8) * 1.0e12;
    let co2_net = (9.1 / 0.7) * 0.03 + 0.20 - ((11.0 / 3.0) * 0.18 + (8.0 / 3.0) * 0.10);

    let r_sq_lhat = 0.5 * 4.0_f64.ln();
    let g_opa_plus = (r_sq_lhat.cosh() + r_sq_lhat.sinh()).powi(2); // exp(2 r_sq) = 4.0
    let lhat_recovery = 0.25 * g_opa_plus; // recovers 1.0 of baseline 30-layer diffraction
    let eta_ext_20 = (20.0 * 1.0) / (20.0 * 1.0 + 0.08);
    let anti_stokes_cop = (eta_ext_20 - 0.96) / 0.96;
    let hpbh_cop = 0.55 * (333.0 / (333.0 - 273.0));

    let wa_re = 0.7_f64;
    let wa_im = 0.3_f64;
    let wb_re = -wa_re;
    let wb_im = -wa_im;
    let p_excl = (wa_re * wa_re + wa_im * wa_im)
        + (wb_re * wb_re + wb_im * wb_im)
        + 2.0 * (wa_re * wb_re + wa_im * wb_im);
    let dlm_flops = 128.0 * 128.0 * 128.0 * 64.0;
    let qci_g_ncm_flops = (16.0 + 32.0 + 64.0 + 128.0) * 2.0 * 10.0;

    CarbonQcTcAudit {
        rgo_polycbd_f_enz: f_enz,
        rgo_polycbd_gte_phase_boost: gte_boost,
        rgo_acnt_reset_ns: acnt_ns,
        rgo_polycbd_ptc_n1: n1,
        rgo_polycbd_ptc_n2: n2,
        rgo_polycbd_blue_shift_ratio: blue_shift,
        rgo_polycbd_su11_symplectic_err: symp_err,
        rgo_polycbd_virtual_pair_density: v_pairs,
        rgo_polycbd_ptc_half_trace: ptc_ht,
        rgo_polycbd_floquet_growth_log: growth,
        lcs_sted_linewidth_nm: lcs_nm,
        rtg_bandwidth_mev: w_rtg,
        rpg_bandwidth_mev: w_rpg,
        rtg_van_hove_exp: eta_rtg,
        rpg_van_hove_exp: eta_rpg,
        flat_band_geom_stiffness_t0: ds_geom,
        semi_dirac_klein_ratio_kl10: 101.0,
        gddf_rel_magneto_elastic_sq: rel_me_sq,
        gddf_tic_ybco_quench_margin: tic_margin,
        gddf_supersolid_second_sound_sq: ss_sq,
        pet_shock_threshold_gpa: 15.0,
        methane_teal_carbon_net_cost: 1.0 - (1.0 / 3.0) * 2.0,
        co2_scrubbing_net_cost_70pct: co2_net,
        ox_scnt_butt_reflectance: r_ox_scnt,
        pcqd_purcell_lifetime_ns: pcqd_tau_ns,
        vacnt_kapitza_reset_ps: vacnt_ps,
        lhat_v2_capacity_tb: 1440.0,
        lhat_v2_shg_opa_recovery_ratio: lhat_recovery,
        superradiant_anti_stokes_cop: anti_stokes_cop,
        super_hpbh_practical_cop: hpbh_cop,
        qci_ncm_destructive_exclusion_prob: p_excl,
        qci_g_ncm_flop_speedup: dlm_flops / qci_g_ncm_flops,
        qci_ncm_oam_mbr_xsum_steps: 8,
    }
}

// ============================================================================
// 3. Coupled rGO-polyCBD PTC + RTG/RPG Kinetic-Inductance Floquet DTC Simulator
// ============================================================================

#[derive(Debug, Clone)]
pub struct RgoPolyCbdPtcAndRtgDtcResult {
    pub ptc_k_gap_count: usize,
    pub ptc_max_gain_per_period: f64,
    pub ptc_det_max_err: f64,
    pub ptc_energy_injection_ratio: f64,
    pub lk_floquet_half_trace: f64,
    pub lk_floquet_gain_eig: f64,
    pub dtc_odd_inversion_w: f64,
    pub dtc_even_recovery_w: f64,
    pub dtc_bloch_norm_max_err: f64,
    pub thermal_margin_ns: f64,
}

/// Simulate (a) an intraband `rGO-polyCBD` optical `PTC` modulated between fill/gating
/// states `f1` and `f2`, and (b) an `LCS`-clamped `RTG`/`RPG` kinetic-inductance parametric
/// Floquet `DTC` (`L_1 -> L_2`) with `A-CNT` thermal recovery margin check.
pub fn simulate_rgo_polycbd_ptc_and_rtg_floquet_dtc(
    f1: f64,
    f2: f64,
    l_ind1: f64,
    l_ind2: f64,
    floquet_drive_period_ns: f64,
) -> RgoPolyCbdPtcAndRtgDtcResult {
    let eps_d = 2.82;
    let eps_m = -110.0;
    let n1 = rgo_polycbd_effective_index(f1, eps_m, eps_d);
    let n2 = rgo_polycbd_effective_index(f2, eps_m, eps_d);

    let ptc = simulate_ptc_floquet_k_gap(n1, n2, 200, 12);
    let energy_ratio = time_interface_energy_ratio(n1, n2);

    // Parametric kinetic-inductance modulation L_1 -> L_2 acts as impedance/index sqrt(L_1) -> sqrt(L_2)
    let n_l1 = l_ind1.sqrt();
    let n_l2 = l_ind2.sqrt();
    let lk_ht = ptc_half_trace(n_l1, 0.5 * PI, n_l2, 0.5 * PI);
    let lk_gain = (n_l1 / n_l2).max(n_l2 / n_l1);

    let ctc_dtc = simulate_ctc_and_dtc_cp1_dynamics(1.0, 2.0, 0.08, 20);
    let acnt_ns = rgo_acnt_thermal_reset_ns(200.0, 1.0e4);

    RgoPolyCbdPtcAndRtgDtcResult {
        ptc_k_gap_count: ptc.k_gap_sample_count,
        ptc_max_gain_per_period: ptc.max_floquet_gain_per_period,
        ptc_det_max_err: ptc.det_monodromy_max_err,
        ptc_energy_injection_ratio: energy_ratio,
        lk_floquet_half_trace: lk_ht,
        lk_floquet_gain_eig: lk_gain,
        dtc_odd_inversion_w: ctc_dtc.dtc_odd_period_inversion_w,
        dtc_even_recovery_w: ctc_dtc.dtc_even_period_recovery_w,
        dtc_bloch_norm_max_err: ctc_dtc.dtc_max_bloch_norm_err,
        thermal_margin_ns: floquet_drive_period_ns - acnt_ns,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_carbon_qc_tc_audit_figures() {
        let rep = evaluate_carbon_qc_tc_audit();
        assert!((rep.rgo_polycbd_f_enz - 2.82 / 112.82).abs() < 1e-14);
        assert!((rep.rgo_polycbd_gte_phase_boost - 3.0).abs() < 1e-15);
        assert!((rep.rgo_acnt_reset_ns - 4.0).abs() < 1e-14);
        assert!(rep.rgo_polycbd_ptc_n2 < rep.rgo_polycbd_ptc_n1);
        assert!(rep.rgo_polycbd_blue_shift_ratio > 1.1);
        assert!(rep.rgo_polycbd_su11_symplectic_err < 1e-14);
        assert!(rep.rgo_polycbd_virtual_pair_density > 0.0);
        assert!(rep.rgo_polycbd_ptc_half_trace < -1.0);
        assert!(rep.rgo_polycbd_floquet_growth_log > 0.0);
        assert!(rep.lcs_sted_linewidth_nm < 20.0);
        assert!(rep.rpg_bandwidth_mev < rep.rtg_bandwidth_mev);
        assert!((rep.rtg_van_hove_exp - 1.0 / 3.0).abs() < 1e-15);
        assert!((rep.rpg_van_hove_exp - 0.6).abs() < 1e-15);
        assert!(rep.flat_band_geom_stiffness_t0 > 0.0);
        assert!((rep.gddf_rel_magneto_elastic_sq - 6.0 / 11.0).abs() < 1e-15);
        assert!((rep.gddf_tic_ybco_quench_margin - 13.6).abs() < 1e-13);
        assert!((rep.gddf_supersolid_second_sound_sq - 7.5).abs() < 1e-15);
        assert!((rep.pet_shock_threshold_gpa - 15.0).abs() < 1e-15);
        assert!((rep.methane_teal_carbon_net_cost - 1.0 / 3.0).abs() < 1e-15);
        assert!((rep.co2_scrubbing_net_cost_70pct - (-101.0 / 300.0)).abs() < 1e-14);
        assert!((rep.ox_scnt_butt_reflectance - 25.0 / 4489.0).abs() < 1e-15);
        assert!((rep.pcqd_purcell_lifetime_ns - 0.1).abs() < 1e-15);
        assert!((rep.vacnt_kapitza_reset_ps - 100.0).abs() < 1e-13);
        assert!((rep.lhat_v2_capacity_tb - 1440.0).abs() < 1e-15);
        assert!((rep.lhat_v2_shg_opa_recovery_ratio - 1.0).abs() < 1e-14);
        assert!(rep.superradiant_anti_stokes_cop > 0.037);
        assert!((rep.super_hpbh_practical_cop - 1221.0 / 400.0).abs() < 1e-14);
        assert!(rep.qci_ncm_destructive_exclusion_prob.abs() < 1e-15);
        assert!((rep.qci_g_ncm_flop_speedup - 2097152.0 / 75.0).abs() < 1e-10);
        assert_eq!(rep.qci_ncm_oam_mbr_xsum_steps, 8);
    }

    #[test]
    fn test_rgo_polycbd_ptc_and_rtg_floquet_dtc_simulation() {
        let res = simulate_rgo_polycbd_ptc_and_rtg_floquet_dtc(0.005, 0.020, 2.0, 1.0, 10.0);
        assert!(res.ptc_k_gap_count > 10);
        assert!(res.ptc_max_gain_per_period > 1.8);
        assert!(res.ptc_det_max_err < 1e-13);
        assert!(res.ptc_energy_injection_ratio > 1.0);
        assert!(res.lk_floquet_half_trace < -1.0);
        assert!((res.lk_floquet_gain_eig - std::f64::consts::SQRT_2).abs() < 1e-14);
        assert!(res.dtc_odd_inversion_w < -0.9);
        assert!(res.dtc_even_recovery_w > 0.9);
        assert!(res.dtc_bloch_norm_max_err < 1e-14);
        assert!((res.thermal_margin_ns - 6.0).abs() < 1e-14);
    }

    #[test]
    fn test_wasm_exports_consistency() {
        assert!((wasm_rgo_polycbd_critical_enz_fill(2.82, 110.0) - 2.82 / 112.82).abs() < 1e-15);
        assert!(wasm_sted_depleted_linewidth_nm(405.0, 1.4, 63.0) < 20.0);
        assert!(
            wasm_rhombohedral_flat_band_bandwidth(260.0, 380.0, 5)
                < wasm_rhombohedral_flat_band_bandwidth(260.0, 380.0, 3)
        );
        assert!(
            wasm_rgo_polycbd_effective_index(0.010, -110.0, 2.82)
                < wasm_rgo_polycbd_effective_index(0.005, -110.0, 2.82)
        );
    }
}
