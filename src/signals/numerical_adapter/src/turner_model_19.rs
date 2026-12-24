//! Pure-Rust implementation of the scalar optical diffraction reference hierarchy
//! (`Fraunhofer`, `Fresnel-Kirchhoff`, `RS-I`, `RS-II`), canonical-angle
//! `tan^2(theta/2)` error law, chiral phase-slip table, Pythagorean 3-4-5 DDF
//! visibility, and integrated Turner Models 19a (locked Hermitian, RS-I) and
//! 19b (custodial DDF, tunable chiral slip ΔS).
//!
//! Vector Maxwell / Klein-quadric `Stratton-Chu` and Symplectic-Bateman Yee
//! `FDTD` live separately in `crate::stratton_chu_fdtd`.

use std::f64::consts::PI;

use crate::tangential_swirl::SwirlMode;
use crate::turner_model_18::{admissible_swirl, run_turner_model_18_audit, Model18Branch};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Model19Branch {
    Model19a,
    Model19b,
}

pub fn allows_chiral_slip(branch: Model19Branch) -> bool {
    matches!(branch, Model19Branch::Model19b)
}

pub fn model19_admissible_swirl(branch: Model19Branch, mode: SwirlMode) -> bool {
    match branch {
        Model19Branch::Model19a => admissible_swirl(Model18Branch::Model18a, mode),
        Model19Branch::Model19b => admissible_swirl(Model18Branch::Model18b, mode),
    }
}

pub fn fraunhofer_obliquity(_theta: f64) -> f64 {
    1.0
}

pub fn fk_obliquity(theta: f64) -> f64 {
    0.5 * (1.0 + theta.cos())
}

pub fn rs1_obliquity(theta: f64) -> f64 {
    theta.cos()
}

pub fn rs2_obliquity(_theta: f64) -> f64 {
    1.0
}

pub fn fk_vs_rs1_rel_error(theta: f64) -> f64 {
    let fk = fk_obliquity(theta);
    (fk - rs1_obliquity(theta)) / fk
}

pub fn chiral_slip_weight(delta_s: f64) -> f64 {
    (0.5 * delta_s).sin().powi(2)
}

pub fn ddf_visibility(beta: f64) -> f64 {
    (1.0 - beta * beta).max(0.0).sqrt()
}

#[derive(Debug, Clone)]
pub struct TurnerModel19Audit {
    pub fk_vs_rs_mean_err: f64,
    pub rs1_zero: f64,
    pub rs1_pi_div_6: f64,
    pub rs1_pi_div_4: f64,
    pub rs1_pi_div_3: f64,
    pub rs1_grazing_abs: f64,
    pub fk_pi_div_3: f64,
    pub fk_grazing: f64,
    pub fk_vs_rs1_rel_pi_div_6: f64,
    pub fk_vs_rs1_rel_pi_div_4: f64,
    pub fk_vs_rs1_rel_pi_div_3: f64,
    pub tan_sq_identity_max_err: f64,
    pub chiral_slip_0: f64,
    pub chiral_slip_pi_div_4: f64,
    pub chiral_slip_pi_div_2: f64,
    pub chiral_slip_3pi_div_4: f64,
    pub chiral_slip_pi: f64,
    pub chiral_complement_err: f64,
    pub ddf_visibility_0p6: f64,
    pub m19a_allows_chiral_slip: bool,
    pub m19b_allows_chiral_slip: bool,
    pub m19a_donoghue_slope: f64,
    pub m19a_uv_tight_vs_naive_ratio: f64,
    pub m19b_gw_g_over_c0_sq: f64,
    pub m19b_ppn_alpha1_bound: f64,
    pub m19b_ppn_alpha2_bound: f64,
}

pub fn run_turner_model_19_audit() -> TurnerModel19Audit {
    let m18 = run_turner_model_18_audit();
    let angles = [0.0, PI / 6.0, PI / 4.0, PI / 3.0, 0.63, 0.5 * PI];
    let fk_vs_rs_mean_err = angles
        .iter()
        .map(|&t| (fk_obliquity(t) - 0.5 * (rs1_obliquity(t) + rs2_obliquity(t))).abs())
        .fold(0.0_f64, f64::max);
    let tan_sq_identity_max_err = [0.0, PI / 6.0, PI / 4.0, PI / 3.0, 0.63, 1.2]
        .iter()
        .map(|&t| (fk_vs_rs1_rel_error(t) - (0.5 * t).tan().powi(2)).abs())
        .fold(0.0_f64, f64::max);
    let chiral_complement_err = [0.0, 0.37, PI / 4.0, PI / 2.0, 2.1]
        .iter()
        .map(|&s| (chiral_slip_weight(s) + chiral_slip_weight(PI - s) - 1.0).abs())
        .fold(0.0_f64, f64::max);

    TurnerModel19Audit {
        fk_vs_rs_mean_err,
        rs1_zero: rs1_obliquity(0.0),
        rs1_pi_div_6: rs1_obliquity(PI / 6.0),
        rs1_pi_div_4: rs1_obliquity(PI / 4.0),
        rs1_pi_div_3: rs1_obliquity(PI / 3.0),
        rs1_grazing_abs: rs1_obliquity(0.5 * PI).abs(),
        fk_pi_div_3: fk_obliquity(PI / 3.0),
        fk_grazing: fk_obliquity(0.5 * PI),
        fk_vs_rs1_rel_pi_div_6: fk_vs_rs1_rel_error(PI / 6.0),
        fk_vs_rs1_rel_pi_div_4: fk_vs_rs1_rel_error(PI / 4.0),
        fk_vs_rs1_rel_pi_div_3: fk_vs_rs1_rel_error(PI / 3.0),
        tan_sq_identity_max_err,
        chiral_slip_0: chiral_slip_weight(0.0),
        chiral_slip_pi_div_4: chiral_slip_weight(PI / 4.0),
        chiral_slip_pi_div_2: chiral_slip_weight(0.5 * PI),
        chiral_slip_3pi_div_4: chiral_slip_weight(0.75 * PI),
        chiral_slip_pi: chiral_slip_weight(PI),
        chiral_complement_err,
        ddf_visibility_0p6: ddf_visibility(0.6),
        m19a_allows_chiral_slip: allows_chiral_slip(Model19Branch::Model19a),
        m19b_allows_chiral_slip: allows_chiral_slip(Model19Branch::Model19b),
        m19a_donoghue_slope: m18.m18a_donoghue_slope,
        m19a_uv_tight_vs_naive_ratio: 27.0 / m18.m18a_uv_cubic_bound_gamma1,
        m19b_gw_g_over_c0_sq: 0.5 * m18.m18b_splitting_over_c0_sq,
        m19b_ppn_alpha1_bound: m18.m18b_ppn_alpha1_bound,
        m19b_ppn_alpha2_bound: m18.m18b_ppn_alpha2_bound,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn turner_model_19_scalar_optics_audit_passes() {
        let a = run_turner_model_19_audit();
        assert!(a.fk_vs_rs_mean_err < 1e-15);
        assert!(a.tan_sq_identity_max_err < 1e-14);
        assert!(a.chiral_complement_err < 1e-15);
        assert!((a.rs1_zero - 1.0).abs() < 1e-15);
        assert!((a.rs1_pi_div_3 - 0.5).abs() < 1e-15);
        assert!((a.fk_pi_div_3 - 0.75).abs() < 1e-15);
        assert!((a.fk_vs_rs1_rel_pi_div_3 - 1.0 / 3.0).abs() < 1e-14);
        assert!(a.rs1_grazing_abs < 1e-15);
        assert!((a.fk_grazing - 0.5).abs() < 1e-15);
        assert!(a.chiral_slip_0.abs() < 1e-15);
        assert!((a.chiral_slip_pi_div_4 - (2.0 - 2.0_f64.sqrt()) / 4.0).abs() < 1e-15);
        assert!((a.chiral_slip_pi_div_2 - 0.5).abs() < 1e-15);
        assert!((a.chiral_slip_3pi_div_4 - (2.0 + 2.0_f64.sqrt()) / 4.0).abs() < 1e-15);
        assert!((a.chiral_slip_pi - 1.0).abs() < 1e-15);
        assert!((a.ddf_visibility_0p6 - 0.8).abs() < 1e-15);
        assert!(!a.m19a_allows_chiral_slip);
        assert!(a.m19b_allows_chiral_slip);
        assert!(!model19_admissible_swirl(Model19Branch::Model19a, SwirlMode::PluckerVortex));
        assert!(model19_admissible_swirl(Model19Branch::Model19b, SwirlMode::PluckerVortex));
    }
}
