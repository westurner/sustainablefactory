//! Pure-Rust implementations and literature check-figure benchmarks for the six
//! physical correlates of synthetic tangential swirl forces/flows:
//! 1. Faraday / Widerøe betatron azimuthal electric field (Kerst 1941)
//! 2. Quantized superfluid vortex circulation (Onsager 1949; Vinen 1961 ⁴He)
//! 3. OAM optical-vortex torque & Poynting–Robertson drag (Allen 1992; Burns–Lamy–Soter 1979)
//! 4. 1.5PN Lense–Thirring / Kerr frame dragging (Gravity Probe B, Everitt et al. 2011)
//! 5. Coriolis force & Earth Rossby parameter (Coriolis 1835)
//! 6. Shakura–Sunyaev α-disk viscous shear torque (Shakura & Sunyaev 1973)

use std::f64::consts::PI;

pub const C_LIGHT_M_S: f64 = 299_792_458.0;
pub const H_PLANCK_J_S: f64 = 6.626_070_15e-34;
pub const G_NEWTON: f64 = 6.674_30e-11;
pub const M_HE4_KG: f64 = 6.646_476_4e-27;
pub const GM_SUN_M3_S2: f64 = 1.327_124_4e20;
pub const AU_M: f64 = 1.495_978_707e11;
pub const JULIAN_YEAR_S: f64 = 365.25 * 86_400.0;
pub const OMEGA_EARTH_RAD_S: f64 = 7.292_115e-5;
pub const J_EARTH_KG_M2_S: f64 = 5.86e33; // Earth spin angular momentum I_E * Omega_E (PREM I_E ≈ 0.3308 M_E R_E^2)
pub const GPB_ORBIT_RADIUS_M: f64 = 6_371_000.0 + 642_000.0; // Everitt et al. (2011) h = 642 km

/// 1. Faraday-induced azimuthal electric field `E_phi(r) = -phi_dot / (2 pi r)`.
pub fn faraday_azimuthal_e_v_per_m(phi_dot_wb_s: f64, radius_m: f64) -> f64 {
    -phi_dot_wb_s / (2.0 * PI * radius_m)
}

/// Widerøe betatron equilibrium residual `b_avg - 2 * b_orbit`.
pub fn betatron_flux_residual(b_avg_t: f64, b_orbit_t: f64) -> f64 {
    b_avg_t - 2.0 * b_orbit_t
}

/// 2. Quantized superfluid vortex speed `v_theta(r) = n * h / (2 * pi * m * r)` and circulation `n * h / m`.
pub fn superfluid_vortex_circulation(n_quanta: i64, particle_mass_kg: f64) -> f64 {
    (n_quanta as f64) * H_PLANCK_J_S / particle_mass_kg
}

pub fn superfluid_vortex_speed(n_quanta: i64, particle_mass_kg: f64, radius_m: f64) -> f64 {
    superfluid_vortex_circulation(n_quanta, particle_mass_kg) / (2.0 * PI * radius_m)
}

/// 3a. OAM optical-vortex angular momentum per photon energy `J_z / E = ell / omega`.
pub fn oam_jz_over_energy(ell: i64, omega_rad_s: f64) -> f64 {
    (ell as f64) / omega_rad_s
}

/// 3b. Poynting–Robertson circular-orbit solar inspiral lifetime in Julian years
/// `tau_PR = c * r0^2 / (4 * beta_rad * GM_sun)` (Burns, Lamy & Soter 1979, Eq. 51).
pub fn poynting_robertson_lifetime_yr(r0_au: f64, beta_rad: f64) -> f64 {
    let r0_m = r0_au * AU_M;
    let tau_s = (C_LIGHT_M_S * r0_m * r0_m) / (4.0 * beta_rad * GM_SUN_M3_S2);
    tau_s / JULIAN_YEAR_S
}

/// 4. 1.5PN Lense–Thirring gravitomagnetic acceleration
/// `a_LT = (2 G / (c^2 r^3)) * (3 (J . r_hat) r_hat - J) x v`.
pub fn lense_thirring_accel(
    r: [f64; 3],
    v: [f64; 3],
    j_vec: [f64; 3],
    g_const: f64,
    c_light: f64,
) -> [f64; 3] {
    let r_mag = (r[0] * r[0] + r[1] * r[1] + r[2] * r[2]).sqrt().max(1e-12);
    let r_hat = [r[0] / r_mag, r[1] / r_mag, r[2] / r_mag];
    let j_dot_r = j_vec[0] * r_hat[0] + j_vec[1] * r_hat[1] + j_vec[2] * r_hat[2];
    let pref = (2.0 * g_const) / (c_light * c_light * r_mag * r_mag * r_mag);
    let bg = [
        pref * (3.0 * j_dot_r * r_hat[0] - j_vec[0]),
        pref * (3.0 * j_dot_r * r_hat[1] - j_vec[1]),
        pref * (3.0 * j_dot_r * r_hat[2] - j_vec[2]),
    ];
    [
        bg[1] * v[2] - bg[2] * v[1],
        bg[2] * v[0] - bg[0] * v[2],
        bg[0] * v[1] - bg[1] * v[0],
    ]
}

/// Gravity Probe B orbit-averaged Lense–Thirring precession rate in mas/yr:
/// `Omega_LT = G * J_E / (2 * c^2 * r^3)` (polar orbit secular average; Everitt et al. 2011).
pub fn gpb_lense_thirring_mas_per_yr(orbit_radius_m: f64) -> f64 {
    let rad_per_s = (G_NEWTON * J_EARTH_KG_M2_S)
        / (2.0 * C_LIGHT_M_S * C_LIGHT_M_S * orbit_radius_m.powi(3));
    let mas_per_rad = (180.0 / PI) * 3_600.0 * 1_000.0;
    rad_per_s * JULIAN_YEAR_S * mas_per_rad
}

/// 5. Coriolis acceleration `-2 * Omega x v` and mid-latitude Coriolis parameter `f = 2 * Omega * sin(lat)`.
pub fn coriolis_accel(omega: [f64; 3], v: [f64; 3]) -> [f64; 3] {
    let cx = omega[1] * v[2] - omega[2] * v[1];
    let cy = omega[2] * v[0] - omega[0] * v[2];
    let cz = omega[0] * v[1] - omega[1] * v[0];
    [-2.0 * cx, -2.0 * cy, -2.0 * cz]
}

pub fn coriolis_parameter_f(omega_rad_s: f64, latitude_deg: f64) -> f64 {
    2.0 * omega_rad_s * (latitude_deg * PI / 180.0).sin()
}

/// 6. Shakura–Sunyaev α-disk kinematic viscosity, steady-state accretion rate, and inward drift.
pub fn shakura_sunyaev_viscosity(alpha_ss: f64, c_s: f64, h_scale: f64) -> f64 {
    alpha_ss * c_s * h_scale
}

pub fn shakura_sunyaev_mdot(nu: f64, sigma: f64) -> f64 {
    3.0 * PI * nu * sigma
}

pub fn shakura_sunyaev_radial_drift(nu: f64, r: f64) -> f64 {
    -(3.0 * nu) / (2.0 * r)
}

#[derive(Debug, Clone)]
pub struct TangentialSwirlBenchmark {
    pub faraday_circulation_err: f64,
    pub betatron_residual: f64,
    pub he4_kappa_m2_s: f64,
    pub he4_kappa_rel_err_vs_vinen1961: f64,
    pub oam_jz_over_e_ratio_err: f64,
    pub pr_lifetime_1au_beta1_yr: f64,
    pub gpb_lt_predicted_mas_yr: f64,
    pub gpb_lt_rel_err_vs_everitt2011: f64,
    pub lt_work_dot_product: f64,
    pub lt_double_radius_ratio: f64,
    pub coriolis_f_45n_s_inv: f64,
    pub coriolis_work_dot_product: f64,
    pub ss73_continuity_rel_err: f64,
}

/// Run the full literature check-figure benchmark across all 6 physical correlates.
pub fn run_tangential_swirl_benchmark() -> TangentialSwirlBenchmark {
    let phi_dot = 12.5;
    let r_b = 0.4;
    let e_phi = faraday_azimuthal_e_v_per_m(phi_dot, r_b);
    let faraday_circulation_err = (2.0 * PI * r_b * e_phi - (-phi_dot)).abs();
    let betatron_residual = betatron_flux_residual(1.6, 0.8);

    // Vinen (1961) / CODATA ⁴He circulation quantum κ_4 = 9.97e-8 m^2/s
    let he4_kappa_m2_s = superfluid_vortex_circulation(1, M_HE4_KG);
    let he4_kappa_rel_err_vs_vinen1961 = (he4_kappa_m2_s - 9.969_297e-8).abs() / 9.969_297e-8;

    let omega_opt = 2.0 * PI * C_LIGHT_M_S / 532e-9;
    let oam_jz_over_e_ratio_err = (oam_jz_over_energy(3, omega_opt) * omega_opt - 3.0).abs();

    // Burns, Lamy & Soter (1979): τ_PR ≈ 400 yr at r0 = 1 AU, β = 1
    let pr_lifetime_1au_beta1_yr = poynting_robertson_lifetime_yr(1.0, 1.0);

    // Everitt et al. (2011, PRL 106, 221101) GP-B GR prediction ≈ 39.2 mas/yr (measured 37.2 ± 7.2)
    let gpb_lt_predicted_mas_yr = gpb_lense_thirring_mas_per_yr(GPB_ORBIT_RADIUS_M);
    let gpb_lt_rel_err_vs_everitt2011 = (gpb_lt_predicted_mas_yr - 39.2).abs() / 39.2;

    let v = [1.2, -0.7, 2.3];
    let r1 = [1.0, 0.5, 0.25];
    let r2 = [2.0, 1.0, 0.5];
    let j = [0.0, 0.9, 0.0];
    let a1 = lense_thirring_accel(r1, v, j, 1.0, 20.0);
    let a2 = lense_thirring_accel(r2, v, j, 1.0, 20.0);
    let lt_work_dot_product = v[0] * a1[0] + v[1] * a1[1] + v[2] * a1[2];
    let m1 = (a1[0] * a1[0] + a1[1] * a1[1] + a1[2] * a1[2]).sqrt();
    let m2 = (a2[0] * a2[0] + a2[1] * a2[1] + a2[2] * a2[2]).sqrt();
    let lt_double_radius_ratio = m1 / m2;

    let omega_e = [0.0, 0.0, OMEGA_EARTH_RAD_S];
    let v_wind = [15.0, -8.0, 0.5];
    let a_cor = coriolis_accel(omega_e, v_wind);
    let coriolis_f_45n_s_inv = coriolis_parameter_f(OMEGA_EARTH_RAD_S, 45.0);
    let coriolis_work_dot_product =
        v_wind[0] * a_cor[0] + v_wind[1] * a_cor[1] + v_wind[2] * a_cor[2];

    let nu = shakura_sunyaev_viscosity(0.1, 1_200.0, 5.0e9);
    let sigma = 100.0;
    let r_disk = 1.0e11;
    let mdot_direct = shakura_sunyaev_mdot(nu, sigma);
    let vr = shakura_sunyaev_radial_drift(nu, r_disk);
    let mdot_cont = -(2.0 * PI * r_disk * sigma * vr);
    let ss73_continuity_rel_err = (mdot_cont - mdot_direct).abs() / mdot_direct;

    TangentialSwirlBenchmark {
        faraday_circulation_err,
        betatron_residual,
        he4_kappa_m2_s,
        he4_kappa_rel_err_vs_vinen1961,
        oam_jz_over_e_ratio_err,
        pr_lifetime_1au_beta1_yr,
        gpb_lt_predicted_mas_yr,
        gpb_lt_rel_err_vs_everitt2011,
        lt_work_dot_product,
        lt_double_radius_ratio,
        coriolis_f_45n_s_inv,
        coriolis_work_dot_product,
        ss73_continuity_rel_err,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tangential_swirl_six_correlates_benchmark_passes() {
        let b = run_tangential_swirl_benchmark();
        assert!(b.faraday_circulation_err < 1e-12);
        assert!(b.betatron_residual.abs() < 1e-12);
        assert!(b.he4_kappa_rel_err_vs_vinen1961 < 1e-4);
        assert!(b.oam_jz_over_e_ratio_err < 1e-12);
        assert!((b.pr_lifetime_1au_beta1_yr - 400.0).abs() < 5.0);
        assert!(b.gpb_lt_rel_err_vs_everitt2011 < 0.08);
        assert!(b.lt_work_dot_product.abs() < 1e-12);
        assert!((b.lt_double_radius_ratio - 8.0).abs() < 1e-12);
        assert!((b.coriolis_f_45n_s_inv - 1.03126e-4).abs() < 1e-7);
        assert!(b.coriolis_work_dot_product.abs() < 1e-12);
        assert!(b.ss73_continuity_rel_err < 1e-12);
    }
}
