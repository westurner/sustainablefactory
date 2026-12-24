//! Pure-Rust implementation of Klein-Quadric Vector `Stratton-Chu` Diffraction
//! and Symplectic-Bateman Yee `FDTD` with SI vacuum plane-wave, 4-regime EM 2-form,
//! Love equivalence, magic Courant, O(dz^2) numerical dispersion convergence,
//! 3D isotropic CFL, and Bateman conductive attenuation/semigroup check figures.

use std::f64::consts::PI;

/// Exact 2019 SI speed of light in vacuum [m/s].
pub const C0_SI: f64 = 299_792_458.0;
/// Vacuum permeability mu_0 [H/m] (CODATA 2018/2022).
pub const MU0_SI: f64 = 1.256_637_062_12e-6;

pub fn cross3(a: [f64; 3], b: [f64; 3]) -> [f64; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

pub fn dot3(a: [f64; 3], b: [f64; 3]) -> f64 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}

pub fn norm3(a: [f64; 3]) -> f64 {
    dot3(a, a).sqrt()
}

/// EM 2-form Klein quadric invariant `C(p_F) = c * (E . B)` for Plücker vector `p_F = (E, c B)`.
pub fn klein_quadric_em(c: f64, e_vec: [f64; 3], b_vec: [f64; 3]) -> f64 {
    c * dot3(e_vec, b_vec)
}

/// First Lorentz invariant `I_1 = c^2 |B|^2 - |E|^2` (0 radiation, >0 magnetic, <0 electric).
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

/// Forward-only Bateman conductive attenuation factor `exp(-sigma * dt / eps) in (0, 1]`.
pub fn bateman_yee_damping(sigma: f64, eps: f64, dt: f64) -> f64 {
    (-(sigma.max(0.0) * dt.max(0.0) / eps.max(1e-30))).exp()
}

pub fn courant_number_1d(c: f64, dt: f64, dz: f64) -> f64 {
    c * dt / dz
}

pub fn courant_number_3d(c: f64, dt: f64, dx: f64, dy: f64, dz: f64) -> f64 {
    c * dt * (1.0 / (dx * dx) + 1.0 / (dy * dy) + 1.0 / (dz * dz)).sqrt()
}

/// Exact 1D Yee discrete phase velocity normalized by `c` from
/// `sin(omega dt / 2) = S sin(k dz / 2)` where `k dz = 2 pi / ppw`.
pub fn yee_1d_phase_velocity_ratio(courant: f64, ppw: f64) -> f64 {
    let k_dz = 2.0 * PI / ppw;
    let arg = (courant * (0.5 * k_dz).sin()).asin();
    (2.0 * arg) / (courant * k_dz)
}

/// 1D symplectic-Bateman Yee `FDTD` simulation returning `(initial_energy, final_energy, final_ex)`.
pub fn run_symplectic_bateman_fdtd_1d(
    n_cells: usize,
    dz: f64,
    dt: f64,
    eps: f64,
    mu: f64,
    sigma: f64,
    steps: usize,
) -> (f64, f64, Vec<f64>) {
    let mut e_x = vec![0.0_f64; n_cells];
    let mut h_y = vec![0.0_f64; n_cells];
    let center = 0.5 * (n_cells as f64) * dz;
    let width = 4.0 * dz;
    for i in 0..n_cells {
        let z = (i as f64) * dz - center;
        e_x[i] = (-z * z / (2.0 * width * width)).exp();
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
    (e0, e_end, e_x)
}

/// Magic Courant (`S = 1.0`) exact split-pulse check: a right-going Gaussian pulse
/// initialized with staggered `H_y(i+1/2, -dt/2)` translates by exactly `steps` cells.
pub fn run_magic_courant_pulse_error(n_cells: usize, steps: usize) -> f64 {
    let dz = 1.0_f64;
    let dt = 1.0_f64;
    let eps = 1.0_f64;
    let mu = 1.0_f64;
    let c = 1.0 / (eps * mu).sqrt();
    let eta = (mu / eps).sqrt();
    let center0 = 32.0_f64;
    let width = 4.0_f64;
    let gauss = |z: f64| (-(z - center0).powi(2) / (2.0 * width * width)).exp();

    let mut e_x: Vec<f64> = (0..n_cells).map(|i| gauss(i as f64 * dz)).collect();
    let mut h_y: Vec<f64> = (0..n_cells)
        .map(|i| gauss((i as f64 + 0.5) * dz + 0.5 * c * dt) / eta)
        .collect();
    for _ in 0..steps {
        for i in 0..(n_cells - 1) {
            h_y[i] -= (dt / (mu * dz)) * (e_x[i + 1] - e_x[i]);
        }
        for i in 1..(n_cells - 1) {
            e_x[i] -= (dt / (eps * dz)) * (h_y[i] - h_y[i - 1]);
        }
    }
    let shift = steps as f64 * dz;
    let mut max_err = 0.0_f64;
    for i in 10..(n_cells - 10) {
        let exact = gauss((i as f64) * dz - shift);
        max_err = max_err.max((e_x[i] - exact).abs());
    }
    max_err
}

#[derive(Debug, Clone)]
pub struct StrattonChuFdtdAudit {
    // Stratton-Chu vector surface currents & Love equivalence
    pub stratton_chu_e_dot_s: f64,
    pub stratton_chu_h_dot_s: f64,
    pub stratton_chu_js_normal: f64,
    pub stratton_chu_ms_normal: f64,
    pub love_equivalence_err: f64,
    // 4-regime EM 2-form Klein quadric classification
    pub rad_klein_quadric_c: f64,
    pub rad_lorentz_i1: f64,
    pub rad_poynting_over_cu: f64,
    pub parallel_eb_klein_quadric_c: f64,
    pub static_b_klein_quadric_c: f64,
    pub static_b_lorentz_i1: f64,
    pub static_e_klein_quadric_c: f64,
    pub static_e_lorentz_i1: f64,
    // SI vacuum plane wave (E0 = 1 V/m)
    pub si_eps0: f64,
    pub si_z0_ohm: f64,
    pub si_h0_a_per_m: f64,
    pub si_poynting_inst_w_m2: f64,
    pub si_energy_density_j_m3: f64,
    pub si_flux_speed_rel_err: f64,
    // Lossy dielectric Bateman damping check (FR-4, sigma=0.01 S/m, eps_r=4.4, dt=1 ps)
    pub fr4_bateman_damp_1ps: f64,
    pub bateman_semigroup_err: f64,
    pub bateman_lossless_err: f64,
    // FDTD energy, stability, magic timestep, dispersion convergence, 3D CFL
    pub fdtd_courant_1d: f64,
    pub fdtd_courant_3d_cubic_ratio: f64,
    pub fdtd_cfl_3d_max_s1d: f64,
    pub lossless_initial_energy: f64,
    pub lossless_final_energy: f64,
    pub lossless_energy_rel_drift: f64,
    pub lossy_initial_energy: f64,
    pub lossy_final_energy: f64,
    pub lossy_energy_ratio: f64,
    pub lossy_analytic_env_ratio: f64,
    pub fdtd_energy_nonincreasing: bool,
    pub magic_courant_pulse_err: f64,
    pub yee_vp_err_ppw16: f64,
    pub yee_vp_err_ppw32: f64,
    pub yee_dispersion_order_ratio: f64,
}

pub fn run_stratton_chu_fdtd_audit() -> StrattonChuFdtdAudit {
    let e_vec = [1.2_f64, -0.4, 0.0];
    let h_vec = [0.2_f64, 0.9, 1.1];
    let n_hat = [0.0_f64, 0.0, 1.0];
    let k_hat = [0.0_f64, 0.0, 1.0];
    let poynting = cross3(e_vec, h_vec);
    let (j_s, m_s) = stratton_chu_surface_currents(n_hat, e_vec, h_vec);
    let h_tan = [0.2_f64, 0.9, 0.0];
    let (j_tan, _) = stratton_chu_surface_currents(n_hat, e_vec, h_tan);
    let love_rec = cross3(n_hat, j_tan);
    let love_equivalence_err = norm3([
        love_rec[0] + h_tan[0],
        love_rec[1] + h_tan[1],
        love_rec[2] + h_tan[2],
    ]);

    // 4-regime EM 2-form classification (unit c = 1)
    let c = 1.0_f64;
    let b_rad = cross3(k_hat, e_vec).map(|v| v / c);
    let s_rad = cross3(e_vec, b_rad);
    let u_rad = 0.5 * (dot3(e_vec, e_vec) + c * c * dot3(b_rad, b_rad));
    let rad_poynting_over_cu = norm3(s_rad) / (u_rad / c); // c * |E x B| / u_rad == 1

    let e_par = [0.0, 0.0, 1.5];
    let b_par = [0.0, 0.0, 0.4];
    let b_stat = [0.0, 0.8, 0.0];
    let e_stat = [0.9, 0.0, 0.0];

    // SI vacuum plane wave check (E0 = 1 V/m)
    let eps0 = 1.0 / (MU0_SI * C0_SI * C0_SI);
    let z0 = MU0_SI * C0_SI;
    let h0 = 1.0 / z0;
    let s_inst = 1.0 * h0;
    let u_si = eps0 * 1.0; // 0.5 eps0 E^2 + 0.5 mu0 H^2 == eps0 E^2
    let si_flux_speed_rel_err = ((s_inst / u_si) - C0_SI).abs() / C0_SI;

    // Lossy dielectric & Bateman algebraic identities
    let fr4_bateman_damp_1ps = bateman_yee_damping(0.01, 4.4 * eps0, 1e-12);
    let bateman_semigroup_err = (bateman_yee_damping(0.08, 1.0, 0.3)
        * bateman_yee_damping(0.08, 1.0, 0.7)
        - bateman_yee_damping(0.08, 1.0, 1.0))
    .abs();
    let bateman_lossless_err = (bateman_yee_damping(0.0, 1.0, 0.5) - 1.0).abs();

    // FDTD simulations
    let (dz, dt, eps, mu): (f64, f64, f64, f64) = (1.0, 0.5, 1.0, 1.0);
    let fdtd_courant_1d = courant_number_1d(1.0 / (eps * mu).sqrt(), dt, dz);
    let fdtd_courant_3d_cubic_ratio =
        courant_number_3d(1.0, dt, dz, dz, dz) / courant_number_1d(1.0, dt, dz);
    let fdtd_cfl_3d_max_s1d = 1.0 / 3.0_f64.sqrt();

    let (lossless_initial_energy, lossless_final_energy, _) =
        run_symplectic_bateman_fdtd_1d(96, dz, dt, eps, mu, 0.0, 40);
    let lossless_energy_rel_drift =
        (lossless_final_energy - lossless_initial_energy).abs() / lossless_initial_energy;

    let sigma_loss = 0.08_f64;
    let steps = 30usize;
    let (lossy_initial_energy, lossy_final_energy, _) =
        run_symplectic_bateman_fdtd_1d(96, dz, dt, eps, mu, sigma_loss, steps);
    let lossy_energy_ratio = lossy_final_energy / lossy_initial_energy;
    // Half of the EM energy resides in E (directly damped by exp(-sigma T/eps));
    // by equipartition, total energy decays at rate ~ exp(-sigma T / eps).
    let lossy_analytic_env_ratio = (-sigma_loss * (steps as f64) * dt / eps).exp();

    let magic_courant_pulse_err = run_magic_courant_pulse_error(128, 40);

    let yee_vp_err_ppw16 = (1.0 - yee_1d_phase_velocity_ratio(0.5, 16.0)).abs();
    let yee_vp_err_ppw32 = (1.0 - yee_1d_phase_velocity_ratio(0.5, 32.0)).abs();
    let yee_dispersion_order_ratio = yee_vp_err_ppw16 / yee_vp_err_ppw32;

    StrattonChuFdtdAudit {
        stratton_chu_e_dot_s: dot3(e_vec, poynting),
        stratton_chu_h_dot_s: dot3(h_vec, poynting),
        stratton_chu_js_normal: dot3(n_hat, j_s),
        stratton_chu_ms_normal: dot3(n_hat, m_s),
        love_equivalence_err,
        rad_klein_quadric_c: klein_quadric_em(c, e_vec, b_rad),
        rad_lorentz_i1: em_lorentz_invariant_1(c, e_vec, b_rad),
        rad_poynting_over_cu,
        parallel_eb_klein_quadric_c: klein_quadric_em(c, e_par, b_par),
        static_b_klein_quadric_c: klein_quadric_em(c, [0.0, 0.0, 0.0], b_stat),
        static_b_lorentz_i1: em_lorentz_invariant_1(c, [0.0, 0.0, 0.0], b_stat),
        static_e_klein_quadric_c: klein_quadric_em(c, e_stat, [0.0, 0.0, 0.0]),
        static_e_lorentz_i1: em_lorentz_invariant_1(c, e_stat, [0.0, 0.0, 0.0]),
        si_eps0: eps0,
        si_z0_ohm: z0,
        si_h0_a_per_m: h0,
        si_poynting_inst_w_m2: s_inst,
        si_energy_density_j_m3: u_si,
        si_flux_speed_rel_err,
        fr4_bateman_damp_1ps,
        bateman_semigroup_err,
        bateman_lossless_err,
        fdtd_courant_1d,
        fdtd_courant_3d_cubic_ratio,
        fdtd_cfl_3d_max_s1d,
        lossless_initial_energy,
        lossless_final_energy,
        lossless_energy_rel_drift,
        lossy_initial_energy,
        lossy_final_energy,
        lossy_energy_ratio,
        lossy_analytic_env_ratio,
        fdtd_energy_nonincreasing: lossy_final_energy <= lossy_initial_energy + 1e-12,
        magic_courant_pulse_err,
        yee_vp_err_ppw16,
        yee_vp_err_ppw32,
        yee_dispersion_order_ratio,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stratton_chu_klein_quadric_and_bateman_fdtd_check_figures() {
        let a = run_stratton_chu_fdtd_audit();
        assert!(a.stratton_chu_e_dot_s.abs() < 1e-14);
        assert!(a.stratton_chu_h_dot_s.abs() < 1e-14);
        assert!(a.stratton_chu_js_normal.abs() < 1e-14);
        assert!(a.stratton_chu_ms_normal.abs() < 1e-14);
        assert!(a.love_equivalence_err < 1e-14);
        assert!(a.rad_klein_quadric_c.abs() < 1e-14);
        assert!(a.rad_lorentz_i1.abs() < 1e-14);
        assert!((a.rad_poynting_over_cu - 1.0).abs() < 1e-14);
        assert!((a.parallel_eb_klein_quadric_c - 0.6).abs() < 1e-14);
        assert!(a.static_b_klein_quadric_c.abs() < 1e-14);
        assert!((a.static_b_lorentz_i1 - 0.64).abs() < 1e-14);
        assert!(a.static_e_klein_quadric_c.abs() < 1e-14);
        assert!((a.static_e_lorentz_i1 + 0.81).abs() < 1e-14);
        assert!((a.si_z0_ohm - 376.730_313_668).abs() < 1e-6);
        assert!(a.si_flux_speed_rel_err < 1e-14);
        assert!(a.fr4_bateman_damp_1ps > 0.999 && a.fr4_bateman_damp_1ps < 1.0);
        assert!(a.bateman_semigroup_err < 1e-15);
        assert!(a.bateman_lossless_err < 1e-15);
        assert!(a.fdtd_courant_1d <= 1.0);
        assert!((a.fdtd_courant_3d_cubic_ratio - 3.0_f64.sqrt()).abs() < 1e-14);
        assert!(a.lossless_energy_rel_drift < 0.02);
        assert!(a.fdtd_energy_nonincreasing);
        assert!(a.lossy_energy_ratio < 0.5);
        assert!((a.lossy_energy_ratio / a.lossy_analytic_env_ratio - 1.0).abs() < 0.15);
        assert!(a.magic_courant_pulse_err < 1e-13);
        assert!((a.yee_dispersion_order_ratio - 4.0).abs() < 0.08);
    }
}
