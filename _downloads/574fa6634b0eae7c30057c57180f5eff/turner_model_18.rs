//! Pure-Rust numerical audit and check-figure benchmarks for integrated
//! Turner Models 18a (Covariant Nonlocal Twistor + Work-Free Geometric Swirl)
//! and 18b (Custodial Backreacted DDF Analog + Regularized Vortex & Dual-Schubert Exchange).

use std::f64::consts::PI;

use crate::tangential_swirl::{
    berry_gyro_accel, dual_schubert_sector_torque, gpb_lense_thirring_mas_per_yr,
    kahler_regularized_bohm_cushion, lamb_oseen_speed, pairwise_kerr_phase,
    run_tangential_swirl_benchmark, saturated_blockade_phase, SwirlMode, GPB_ORBIT_RADIUS_M,
};

pub const DONOGHUE_ONE_LOOP_SLOPE: f64 = 41.0 / (10.0 * PI);
pub const GW170817_CUSTODIAL_G_BOUND: f64 = 3.0e-15;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Model18Branch {
    Model18a,
    Model18b,
}

/// Mirror Lean 4 `admissibleSwirl`: 18a admits only strictly work-free `BerryGyro`.
pub fn admissible_swirl(branch: Model18Branch, mode: SwirlMode) -> bool {
    match (branch, mode) {
        (Model18Branch::Model18a, SwirlMode::BerryGyro) => true,
        (Model18Branch::Model18a, _) => false,
        (Model18Branch::Model18b, _) => true,
    }
}

/// Mirror Lean 4 `livDispersionSq` (`Model17bSuperfluidCustodial`).
pub fn liv_dispersion_sq(c0: f64, k_uv: f64, eta1: f64, eta2: f64, k: f64) -> f64 {
    c0 * c0 * k * k + eta1 * k * k * k / k_uv + eta2 * k * k * k * k / (k_uv * k_uv)
}

#[derive(Debug, Clone)]
pub struct TurnerModel18Audit {
    // Model 18a (Covariant nonlocal twistor + strictly work-free swirl)
    pub m18a_exp_form_factor_origin: f64,
    pub m18a_uv_cubic_peak_gamma1: f64,
    pub m18a_uv_cubic_bound_gamma1: f64,
    pub m18a_effective_weight_sample: f64,
    pub m18a_berry_gyro_work_dot: f64,
    pub m18a_gpb_lt_mas_yr: f64,
    pub m18a_gpb_rel_err_vs_gr: f64,
    pub m18a_donoghue_slope: f64,
    // Model 18b (Custodial DDF analog + Lamb-Oseen + Dual-Schubert + Drori)
    pub m18b_splitting_over_c0_sq: f64,
    pub m18b_ppn_alpha1_bound: f64,
    pub m18b_ppn_alpha2_bound: f64,
    pub m18b_eta1_parity_zero: bool,
    pub m18b_custodial_vortex_ratio: f64,
    pub m18b_kahler_cushion_node: f64,
    pub m18b_dual_schubert_torque_sum: f64,
    pub m18b_he4_kappa_m2_s: f64,
    pub m18b_pr_lifetime_1au_yr: f64,
    pub m18b_drori_kerr_rel_err: f64,
    pub m18b_drori_mcguire_rel_err: f64,
    pub m18b_drori_te_lambda_boost: f64,
    // Discriminator flags (computed via admissible_swirl)
    pub m18a_allows_plucker_vortex: bool,
    pub m18b_allows_plucker_vortex: bool,
}

pub fn model18a_uv_transfer(gamma: f64, x: f64) -> f64 {
    (-gamma * x).exp()
}

pub fn model18a_nodal_cushion(n_im: f64, rho0: f64) -> f64 {
    kahler_regularized_bohm_cushion(n_im, rho0)
}

pub fn ppn_alpha1_from_splitting(splitting: f64, c0_sq: f64) -> f64 {
    8.0 * splitting / c0_sq
}

pub fn ppn_alpha2_from_splitting(splitting: f64, c0_sq: f64) -> f64 {
    splitting / c0_sq
}

pub fn model18b_custodial_vortex_speed(
    gamma: f64,
    r: f64,
    four_nu_t: f64,
    c0_sq: f64,
    g_coupling: f64,
) -> f64 {
    let c_plus_sq = c0_sq + g_coupling.abs();
    lamb_oseen_speed(gamma, r, four_nu_t) * (c_plus_sq / c0_sq)
}

pub fn run_turner_model_18_audit() -> TurnerModel18Audit {
    let base = run_tangential_swirl_benchmark();
    let gamma = 1.0_f64;
    let x_peak = 3.0 / gamma;
    let m18a_exp_form_factor_origin = (gamma * 0.0_f64).exp();
    let m18a_uv_cubic_peak_gamma1 = x_peak.powi(3) * model18a_uv_transfer(gamma, x_peak);
    // Exact tight global supremum of x^3 e^(-gamma x) on x >= 0 is (3 / (gamma * e))^3
    let m18a_uv_cubic_bound_gamma1 = (3.0 / (gamma * 1.0_f64.exp())).powi(3);
    let m18a_effective_weight_sample = model18a_uv_transfer(gamma, 0.5);
    let v = [1.2, -0.7, 2.3];
    let a_bg = berry_gyro_accel([0.1, -0.3, 0.7], v);
    let m18a_berry_gyro_work_dot = v[0] * a_bg[0] + v[1] * a_bg[1] + v[2] * a_bg[2];
    let m18a_gpb_lt_mas_yr = gpb_lense_thirring_mas_per_yr(GPB_ORBIT_RADIUS_M);
    let m18a_gpb_rel_err_vs_gr = (m18a_gpb_lt_mas_yr - 39.2).abs() / 39.2;

    let c0_sq = 1.0_f64;
    let g_c = GW170817_CUSTODIAL_G_BOUND;
    let splitting = 2.0 * g_c;
    let m18b_splitting_over_c0_sq = splitting / c0_sq;
    let m18b_ppn_alpha1_bound = ppn_alpha1_from_splitting(splitting, c0_sq);
    let m18b_ppn_alpha2_bound = ppn_alpha2_from_splitting(splitting, c0_sq);
    let m18b_eta1_parity_zero =
        (liv_dispersion_sq(1.0, 10.0, 0.0, 1e-4, -3.0) - liv_dispersion_sq(1.0, 10.0, 0.0, 1e-4, 3.0))
            .abs()
            < 1e-12;
    let r_lo = 1.5e-3;
    let v_18b = model18b_custodial_vortex_speed(base.he4_kappa_m2_s, r_lo, 1.0e-6, c0_sq, g_c);
    let m18b_custodial_vortex_ratio = (2.0 * PI * r_lo * v_18b) / base.he4_kappa_m2_s;
    let (tp, tpd) = dual_schubert_sector_torque(0.42);
    let phi_sat3 = saturated_blockade_phase(3, -PI);
    let phi_kerr3 = pairwise_kerr_phase(3, -PI);

    TurnerModel18Audit {
        m18a_exp_form_factor_origin,
        m18a_uv_cubic_peak_gamma1,
        m18a_uv_cubic_bound_gamma1,
        m18a_effective_weight_sample,
        m18a_berry_gyro_work_dot,
        m18a_gpb_lt_mas_yr,
        m18a_gpb_rel_err_vs_gr,
        m18a_donoghue_slope: DONOGHUE_ONE_LOOP_SLOPE,
        m18b_splitting_over_c0_sq,
        m18b_ppn_alpha1_bound,
        m18b_ppn_alpha2_bound,
        m18b_eta1_parity_zero,
        m18b_custodial_vortex_ratio,
        m18b_kahler_cushion_node: model18a_nodal_cushion(2.5, 0.0),
        m18b_dual_schubert_torque_sum: tp + tpd,
        m18b_he4_kappa_m2_s: base.he4_kappa_m2_s,
        m18b_pr_lifetime_1au_yr: base.pr_lifetime_1au_beta1_yr,
        m18b_drori_kerr_rel_err: (phi_kerr3 - phi_sat3).abs() / phi_sat3.abs(),
        m18b_drori_mcguire_rel_err: base.drori_mcguire_three_body_rel_err,
        m18b_drori_te_lambda_boost: base.drori_te_lambda_boost_ratio,
        m18a_allows_plucker_vortex: admissible_swirl(Model18Branch::Model18a, SwirlMode::PluckerVortex),
        m18b_allows_plucker_vortex: admissible_swirl(Model18Branch::Model18b, SwirlMode::PluckerVortex),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn turner_model_18_audit_passes_all_check_figures() {
        let a = run_turner_model_18_audit();
        assert!((a.m18a_exp_form_factor_origin - 1.0).abs() < 1e-12);
        assert!((model18a_uv_transfer(1.0, 0.0) - 1.0).abs() < 1e-12);
        assert!((a.m18a_uv_cubic_peak_gamma1 - a.m18a_uv_cubic_bound_gamma1).abs() < 1e-12);
        assert!(a.m18a_effective_weight_sample > 0.0 && a.m18a_effective_weight_sample <= 1.0);
        assert!(a.m18a_berry_gyro_work_dot.abs() < 1e-12);
        assert!(a.m18a_gpb_rel_err_vs_gr < 0.05);
        assert!(a.m18b_splitting_over_c0_sq <= 6.0e-15 + 1e-30);
        assert!(a.m18b_ppn_alpha1_bound < 4.0e-5 && (a.m18b_ppn_alpha1_bound - 4.8e-14).abs() < 1e-24);
        assert!(a.m18b_ppn_alpha2_bound < 2.0e-9 && (a.m18b_ppn_alpha2_bound - 6.0e-15).abs() < 1e-24);
        assert!(a.m18b_eta1_parity_zero);
        assert!((liv_dispersion_sq(1.0, 10.0, 0.1, 0.0, -2.0) - liv_dispersion_sq(1.0, 10.0, 0.1, 0.0, 2.0)).abs() > 0.1);
        assert!(a.m18b_custodial_vortex_ratio > 0.0 && a.m18b_custodial_vortex_ratio < 1.0 + 3.0e-15);
        assert!((a.m18b_kahler_cushion_node - 2.5).abs() < 1e-12);
        assert!(a.m18b_dual_schubert_torque_sum.abs() < 1e-12);
        assert!((a.m18b_drori_kerr_rel_err - 0.5).abs() < 1e-12);
        assert!((a.m18b_drori_mcguire_rel_err - 1.0 / 3.0).abs() < 1e-12);
        assert!((a.m18b_drori_te_lambda_boost - 4.0).abs() < 1e-12);
        assert!(admissible_swirl(Model18Branch::Model18a, SwirlMode::BerryGyro));
        assert!(!admissible_swirl(Model18Branch::Model18a, SwirlMode::PluckerVortex));
        assert!(!admissible_swirl(Model18Branch::Model18a, SwirlMode::DualSchubertTorque));
        assert!(admissible_swirl(Model18Branch::Model18b, SwirlMode::BerryGyro));
        assert!(admissible_swirl(Model18Branch::Model18b, SwirlMode::PluckerVortex));
        assert!(admissible_swirl(Model18Branch::Model18b, SwirlMode::DualSchubertTorque));
    }
}
