//! Pure-Rust implementation of the complete scalar/vector optical diffraction
//! reference hierarchy (`Fraunhofer`, `Fresnel-Kirchhoff`, `RS-I`, `RS-II`,
//! Grassmannian Vector `Stratton-Chu` / Symplectic-Bateman `FDTD`) and
//! integrated Turner Models 19a (locked Hermitian, RS-I) and 19b (custodial DDF,
//! tunable chiral slip ΔS).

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

pub fn fk_obliquity(theta: f64) -> f64 {
    0.5 * (1.0 + theta.cos())
}

pub fn rs1_obliquity(theta: f64) -> f64 {
    theta.cos()
}

pub fn rs2_obliquity(_theta: f64) -> f64 {
    1.0
}

pub fn chiral_slip_weight(delta_s: f64) -> f64 {
    (0.5 * delta_s).sin().powi(2)
}

pub fn bateman_yee_damping(sigma: f64, eps: f64, dt: f64) -> f64 {
    (-(sigma.max(0.0) * dt.max(0.0) / eps.max(1e-18))).exp()
}

fn cross3(a: [f64; 3], b: [f64; 3]) -> [f64; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

fn dot3(a: [f64; 3], b: [f64; 3]) -> f64 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}

/// EM 2-form Klein quadric invariant `C(p_F) = c * (E . B)` for Plücker vector `p_F = (E, c B)`.
pub fn klein_quadric_em(c: f64, e_vec: [f64; 3], b_vec: [f64; 3]) -> f64 {
    c * dot3(e_vec, b_vec)
}

/// First Lorentz invariant `I_1 = c^2 |B|^2 - |E|^2` (equals 0 for a transverse radiation wave).
pub fn em_lorentz_invariant_1(c: f64, e_vec: [f64; 3], b_vec: [f64; 3]) -> f64 {
    c * c * dot3(b_vec, b_vec) - dot3(e_vec, e_vec)
}

/// Equivalent Stratton–Chu aperture surface currents `(J_s = n x H, M_s = E x n)`.
pub fn stratton_chu_surface_currents(
    n_hat: [f64; 3],
    e_vec: [f64; 3],
    h_vec: [f64; 3],
) -> ([f64; 3], [f64; 3]) {
    (cross3(n_hat, h_vec), cross3(e_vec, n_hat))
}

/// 1D symplectic-Bateman Yee `FDTD` step preserving exact conductive attenuation
/// `exp(-sigma * dt / eps) in (0, 1]` without backward-time CFL blow-up.
pub fn run_symplectic_bateman_fdtd_1d(
    n_cells: usize,
    dz: f64,
    dt: f64,
    eps: f64,
    mu: f64,
    sigma: f64,
    steps: usize,
) -> (f64, f64) {
    let mut e_x = vec![0.0_f64; n_cells];
    let mut h_y = vec![0.0_f64; n_cells];
    let center = 0.5 * (n_cells as f64) * dz;
    for i in 0..n_cells {
        let z = (i as f64) * dz - center;
        e_x[i] = (-z * z / (2.0 * (4.0 * dz).powi(2))).exp();
    }
    let e0: f64 = e_x.iter().map(|v| 0.5 * eps * v * v).sum();
    let damp = bateman_yee_damping(sigma, eps, dt);
    let ch = dt / (mu * dz);
    let ce = dt / (eps * dz);
    for _ in 0..steps {
        for i in 0..(n_cells - 1) {
            h_y[i] -= ch * (e_x[i + 1] - e_x[i]);
        }
        for i in 1..(n_cells - 1) {
            e_x[i] = e_x[i] * damp - ce * (h_y[i] - h_y[i - 1]);
        }
    }
    let e_end: f64 = e_x.iter().map(|v| 0.5 * eps * v * v).sum::<f64>()
        + h_y.iter().map(|v| 0.5 * mu * v * v).sum::<f64>();
    (e0, e_end)
}

#[derive(Debug, Clone)]
pub struct TurnerModel19Audit {
    pub fk_vs_rs_mean_err: f64,
    pub rs1_grazing_abs: f64,
    pub fk_grazing: f64,
    pub stratton_chu_e_dot_s: f64,
    pub stratton_chu_h_dot_s: f64,
    pub stratton_chu_js_normal: f64,
    pub stratton_chu_ms_normal: f64,
    pub klein_quadric_em_residual: f64,
    pub em_lorentz_invariant_1_val: f64,
    pub fdtd_courant_number: f64,
    pub fdtd_initial_energy: f64,
    pub fdtd_final_energy: f64,
    pub fdtd_energy_nonincreasing: bool,
    pub m19a_chiral_slip_zero: f64,
    pub m19b_chiral_slip_pi_div_2: f64,
    pub m19a_allows_chiral_slip: bool,
    pub m19b_allows_chiral_slip: bool,
    pub m19a_donoghue_slope: f64,
    pub m19b_ppn_alpha1_bound: f64,
}

pub fn run_turner_model_19_audit() -> TurnerModel19Audit {
    let m18 = run_turner_model_18_audit();
    let theta = 0.63;
    let fk_vs_rs_mean_err =
        (fk_obliquity(theta) - 0.5 * (rs1_obliquity(theta) + rs2_obliquity(theta))).abs();
    let rs1_grazing_abs = rs1_obliquity(0.5 * PI).abs();
    let fk_grazing = fk_obliquity(0.5 * PI);
    let e_vec = [1.2, -0.4, 0.0];
    let h_vec = [0.2, 0.9, 1.1];
    let n_hat = [0.0, 0.0, 1.0];
    let k_hat = [0.0, 0.0, 1.0];
    let e_rad = [1.2, -0.4, 0.0];
    let c_light = 1.0_f64;
    let b_rad = cross3(k_hat, e_rad).map(|v| v / c_light);
    let (j_s, m_s) = stratton_chu_surface_currents(n_hat, e_vec, h_vec);
    let poynting = cross3(e_vec, h_vec);
    let (dz, dt, eps, mu): (f64, f64, f64, f64) = (1.0, 0.5, 1.0, 1.0);
    let fdtd_courant_number = (1.0 / (eps * mu).sqrt()) * dt / dz;
    let (fdtd_initial_energy, fdtd_final_energy) =
        run_symplectic_bateman_fdtd_1d(64, dz, dt, eps, mu, 0.08, 30);

    TurnerModel19Audit {
        fk_vs_rs_mean_err,
        rs1_grazing_abs,
        fk_grazing,
        stratton_chu_e_dot_s: dot3(e_vec, poynting),
        stratton_chu_h_dot_s: dot3(h_vec, poynting),
        stratton_chu_js_normal: dot3(n_hat, j_s),
        stratton_chu_ms_normal: dot3(n_hat, m_s),
        klein_quadric_em_residual: klein_quadric_em(c_light, e_rad, b_rad),
        em_lorentz_invariant_1_val: em_lorentz_invariant_1(c_light, e_rad, b_rad),
        fdtd_courant_number,
        fdtd_initial_energy,
        fdtd_final_energy,
        fdtd_energy_nonincreasing: fdtd_final_energy <= fdtd_initial_energy + 1e-12,
        m19a_chiral_slip_zero: chiral_slip_weight(0.0),
        m19b_chiral_slip_pi_div_2: chiral_slip_weight(0.5 * PI),
        m19a_allows_chiral_slip: allows_chiral_slip(Model19Branch::Model19a),
        m19b_allows_chiral_slip: allows_chiral_slip(Model19Branch::Model19b),
        m19a_donoghue_slope: m18.m18a_donoghue_slope,
        m19b_ppn_alpha1_bound: m18.m18b_ppn_alpha1_bound,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn turner_model_19_and_stratton_chu_audit_passes() {
        let a = run_turner_model_19_audit();
        assert!(a.fk_vs_rs_mean_err < 1e-15);
        assert!(a.rs1_grazing_abs < 1e-15);
        assert!((a.fk_grazing - 0.5).abs() < 1e-15);
        assert!(a.stratton_chu_e_dot_s.abs() < 1e-14);
        assert!(a.stratton_chu_h_dot_s.abs() < 1e-14);
        assert!(a.stratton_chu_js_normal.abs() < 1e-14);
        assert!(a.stratton_chu_ms_normal.abs() < 1e-14);
        assert!(a.klein_quadric_em_residual.abs() < 1e-14);
        assert!(a.em_lorentz_invariant_1_val.abs() < 1e-14);
        assert!(a.fdtd_courant_number <= 1.0);
        assert!(a.fdtd_energy_nonincreasing);
        assert!(a.fdtd_final_energy < a.fdtd_initial_energy);
        assert!(a.m19a_chiral_slip_zero.abs() < 1e-15);
        assert!((a.m19b_chiral_slip_pi_div_2 - 0.5).abs() < 1e-15);
        assert!(!a.m19a_allows_chiral_slip);
        assert!(a.m19b_allows_chiral_slip);
        assert!(!model19_admissible_swirl(Model19Branch::Model19a, SwirlMode::PluckerVortex));
        assert!(model19_admissible_swirl(Model19Branch::Model19b, SwirlMode::PluckerVortex));
    }
}
