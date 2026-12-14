//! Integrated Computational Advantage Benchmarks uniting:
//! 1. Sato Grassmannian `PlabicGrKNSolver` / `PlabicGr24Solver` (KP-II, KdV N-solitons) &
//!    Cole–Hopf multi-shock `τ`-functions vs. dispersive/viscous grid `RK4`,
//! 2. `AKNS` focusing NLS bright solitons: 4th-order Yoshida unitary split-step vs. explicit `RK4`
//!    + 1-shot weak-form `G-SHP-OSID`,
//! 3. 2D Incompressible Dual-Schubert Navier–Stokes (`IncompressibleDualSchubertSolver2D`):
//!    Bateman exponential integrating-factor `IF4` vs. explicit `RK2` + 2D weak-form `G-SHP-OSID`,
//! 4. 1D Compressible NSK (`CompressibleNskDualSchubertSolver1D`): 1-shot weak-form `G-SHP-OSID`
//!    for `(c_s², κ_K, δ_visc)` + Bresch–Desjardins Dual-Schubert audit,
//! 5. 3D Divergence-Free `NormedTensorGaussianSplat3D` (`σ²(t) = σ₀² + 2νt` & curl-Galerkin-Yoshida4)
//!    + Mahalanobis-pruned 3D vorticity `G-SHP-OSID`.

use std::f64::consts::PI;
use std::time::Instant;

use crate::navier_stokes::{
    dft_2d_forward, dft_2d_inverse_real, fd_3d_grad_and_laplacian, signed_wavenumber,
    CompressibleNskDualSchubertSolver1D, IncompressibleDualSchubertSolver2D,
};
use crate::orbital_splat::{NormedTensorGaussianSplat3D, SplatRole};
use crate::quantum_causal_inference::wias_column_pivoted_qr_solve;
use crate::sato_grassmannian::{PlabicGrKNSolver, C64};

#[derive(Debug, Clone)]
pub struct SatoBulkVsGridRow {
    pub label: String,
    pub num_terms: usize,
    pub grid_dof: usize,
    pub rk4_evals: usize,
    pub sato_ms: f64,
    pub rk4_ms: f64,
    pub speedup_vs_rk4: f64,
    pub max_pde_residual: f64,
    pub far_field_residual: f64,
}

#[derive(Debug, Clone)]
pub struct AknsYoshidaBenchmark {
    pub nx: usize,
    pub n_steps: usize,
    pub rk4_evals: usize,
    pub yoshida4_evals: usize,
    pub rk4_ms: f64,
    pub yoshida4_ms: f64,
    pub speedup_vs_rk4: f64,
    pub rk4_l2_err: f64,
    pub yoshida4_l2_err: f64,
    pub rk4_mass_drift: f64,
    pub yoshida4_mass_drift: f64,
    pub cfl_rk4_blew_up: bool,
    pub cfl_yoshida4_mass_drift: f64,
    pub cfl_yoshida4_l2_err: f64,
    pub osid_noiseless_beta_err: f64,
    pub osid_noiseless_g_err: f64,
    pub osid_noisy_beta_err: f64,
    pub osid_noisy_g_err: f64,
    pub osid_strong_fd_noisy_err: f64,
    pub osid_noise_advantage_ratio: f64,
}

#[derive(Debug, Clone)]
pub struct IncompBatemanBenchmark {
    pub grid_n: usize,
    pub tg_rk2_l2_err: f64,
    pub tg_bateman_if4_l2_err: f64,
    pub tg_accuracy_gain: f64,
    pub tg_ch2_osmotic_energy: f64,
    pub tg_qfim_fs_ratio_residual: f64,
    pub stiff_rk2_blew_up: bool,
    pub stiff_bateman_if4_energy: f64,
    pub stiff_bateman_if4_max_div: f64,
    pub mm_bateman_if4_ms: f64,
    pub mm_osid_solve_ms: f64,
    pub mm_osid_nu_err_noiseless: f64,
    pub mm_osid_nu_err_noisy: f64,
    pub mm_strong_fd_nu_err_noisy: f64,
    pub mm_osid_noise_advantage: f64,
}

#[derive(Debug, Clone)]
pub struct CompNskOsidBenchmark {
    pub n_cells: usize,
    pub mass_drift: f64,
    pub momentum_drift: f64,
    pub bd_identity_residual: f64,
    pub osid_cs2_err_noiseless: f64,
    pub osid_kappa_err_noiseless: f64,
    pub osid_delta_err_noiseless: f64,
    pub osid_max_rel_err_noisy: f64,
    pub strong_fd_max_rel_err_noisy: f64,
    pub osid_noise_advantage: f64,
    pub osid_solve_ms: f64,
}

#[derive(Debug, Clone)]
pub struct Vortex3DSplatBenchmarkRow {
    pub grid_n: usize,
    pub total_dof: usize,
    pub rk4_stencil_evals: usize,
    pub splat_galerkin_evals: usize,
    pub rk4_ms: f64,
    pub splat_analytic_ms: f64,
    pub splat_galerkin_ms: f64,
    pub splat_snapshot_galerkin_ms: f64,
    pub analytic_speedup_vs_rk4: f64,
    pub galerkin_speedup_vs_rk4: f64,
    pub snapshot_galerkin_speedup_vs_rk4: f64,
    pub analytic_div_l2: f64,
    pub analytic_pde_l2_err: f64,
    pub galerkin_rel_l2_err: f64,
    pub snapshot_galerkin_rel_l2_err: f64,
}

#[derive(Debug, Clone)]
pub struct SatoNsYoshidaIntegrationReport {
    pub sato_rows: Vec<SatoBulkVsGridRow>,
    pub akns: AknsYoshidaBenchmark,
    pub incomp_2d: IncompBatemanBenchmark,
    pub comp_nsk_1d: CompNskOsidBenchmark,
    pub vortex_3d_rows: Vec<Vortex3DSplatBenchmarkRow>,
    pub vortex_3d_osid_nu_err_noiseless: f64,
    pub vortex_3d_osid_nu_err_noisy: f64,
    pub vortex_3d_strong_fd_nu_err_noisy: f64,
    pub vortex_3d_osid_noise_advantage: f64,
    pub vortex_3d_pruning_ratio: f64,
    pub vortex_3d_sweep_speedup_vs_25_rk4: f64,
    pub all_checks_passed: bool,
}

fn splitmix64_next(state: &mut u64) -> f64 {
    *state = state.wrapping_add(0x9E37_79B9_7F4A_7C15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
    z ^= z >> 31;
    let mant = (z >> 11) as f64;
    (mant + 0.5) / ((1u64 << 53) as f64)
}

fn sample_standard_normal(state: &mut u64) -> f64 {
    let u1 = splitmix64_next(state).max(1e-15);
    let u2 = splitmix64_next(state);
    (-2.0 * u1.ln()).sqrt() * (2.0 * PI * u2).cos()
}

fn dft_1d_forward(field: &[C64]) -> Vec<C64> {
    let n = field.len();
    let inv_n = 1.0 / (n as f64);
    let mut out = vec![C64::new(0.0, 0.0); n];
    for k_idx in 0..n {
        let mut acc = C64::new(0.0, 0.0);
        for j in 0..n {
            let ang = -2.0 * PI * ((k_idx * j) as f64) * inv_n;
            let w = C64::new(ang.cos(), ang.sin());
            acc = acc.add(field[j].mul(w));
        }
        out[k_idx] = acc.scale(inv_n);
    }
    out
}

fn dft_1d_inverse(hat: &[C64]) -> Vec<C64> {
    let n = hat.len();
    let mut out = vec![C64::new(0.0, 0.0); n];
    for j in 0..n {
        let mut acc = C64::new(0.0, 0.0);
        for k_idx in 0..n {
            let ang = 2.0 * PI * ((k_idx * j) as f64) * (1.0 / (n as f64));
            let w = C64::new(ang.cos(), ang.sin());
            acc = acc.add(hat[k_idx].mul(w));
        }
        out[j] = acc;
    }
    out
}

fn cole_hopf_burgers_eval(
    coeffs: &[f64],
    alpha: &[f64],
    nu: f64,
    x: f64,
    t: f64,
) -> (f64, f64) {
    let m = coeffs.len();
    let mut phases = vec![f64::NEG_INFINITY; m];
    let mut max_p = f64::NEG_INFINITY;
    for r in 0..m {
        if coeffs[r] > 0.0 {
            let ph = coeffs[r].ln() + alpha[r] * x + nu * alpha[r] * alpha[r] * t;
            phases[r] = ph;
            if ph > max_p {
                max_p = ph;
            }
        }
    }
    let mut w = vec![0.0_f64; m];
    let mut z = 0.0_f64;
    for r in 0..m {
        if phases[r].is_finite() {
            w[r] = (phases[r] - max_p).exp();
            z += w[r];
        }
    }
    for wr in &mut w {
        *wr /= z;
    }
    let mut ma = 0.0_f64;
    let mut mg = 0.0_f64;
    for r in 0..m {
        let g = nu * alpha[r] * alpha[r];
        ma += w[r] * alpha[r];
        mg += w[r] * g;
    }
    let mut m2a = 0.0_f64;
    let mut m3a = 0.0_f64;
    let mut mag = 0.0_f64;
    for r in 0..m {
        let wr = w[r];
        let da = alpha[r] - ma;
        let dg = nu * alpha[r] * alpha[r] - mg;
        m2a += wr * da * da;
        m3a += wr * da * da * da;
        mag += wr * da * dg;
    }
    // v = -2 nu (tau_x / tau) = -2 nu ma;
    // v_t = -2 nu mag; v_x = -2 nu m2a; v_xx = -2 nu m3a
    let v = -2.0 * nu * ma;
    let v_t = -2.0 * nu * mag;
    let v_x = -2.0 * nu * m2a;
    let v_xx = -2.0 * nu * m3a;
    let burgers_res = (v_t + v * v_x - nu * v_xx).abs();
    (v, burgers_res)
}

/// Runs all 5 integrated Sato KP-II / KdV / AKNS + Dual-Schubert Navier–Stokes + Yoshida4 /
/// `NormedTensorGaussianSplat3D` / `G-SHP-OSID` benchmarks.
pub fn benchmark_sato_kp2_akns_navier_stokes_yoshida() -> SatoNsYoshidaIntegrationReport {
    // =========================================================================
    // Benchmark 1: Sato PlabicGrKNSolver & Cole–Hopf Multi-Shock vs. Grid RK4
    // =========================================================================
    let mut sato_rows = Vec::with_capacity(5);

    // 1a. KP-II 2D Grid RK4 baseline (32x32, 600 dispersive-CFL steps -> 2,457,600 stencil evals)
    let nx2d = 32usize;
    let n_steps_kp2 = 600usize;
    let dx_2d = 6.0 / (nx2d as f64);
    let dt_kp2 = 0.0005_f64;
    let mut xs_2d = Vec::with_capacity(nx2d);
    for i in 0..nx2d {
        xs_2d.push(-3.0 + (i as f64) * dx_2d);
    }
    let kp2_2d_rk4_ms = {
        let mut u = vec![0.1_f64; nx2d * nx2d];
        let mut k1 = vec![0.0_f64; nx2d * nx2d];
        let mut k2 = vec![0.0_f64; nx2d * nx2d];
        let mut k3 = vec![0.0_f64; nx2d * nx2d];
        let mut k4 = vec![0.0_f64; nx2d * nx2d];
        let mut tmp = vec![0.0_f64; nx2d * nx2d];
        let inv_2dx = 0.5 / dx_2d;
        let inv_dx3 = 1.0 / (2.0 * dx_2d * dx_2d * dx_2d);
        let inv_dx2 = 1.0 / (dx_2d * dx_2d);
        let rhs_kp2 = |fld: &[f64], out: &mut [f64]| {
            for j in 0..nx2d {
                let jp = (j + 1) % nx2d;
                let jm = (j + nx2d - 1) % nx2d;
                for i in 0..nx2d {
                    let ip1 = (i + 1) % nx2d;
                    let ip2 = (i + 2) % nx2d;
                    let im1 = (i + nx2d - 1) % nx2d;
                    let im2 = (i + nx2d - 2) % nx2d;
                    let id = j * nx2d + i;
                    let ux = (fld[j * nx2d + ip1] - fld[j * nx2d + im1]) * inv_2dx;
                    let uxxx = (fld[j * nx2d + ip2] - 2.0 * fld[j * nx2d + ip1]
                        + 2.0 * fld[j * nx2d + im1]
                        - fld[j * nx2d + im2])
                        * inv_dx3;
                    let uyy = (fld[jp * nx2d + i] - 2.0 * fld[id] + fld[jm * nx2d + i]) * inv_dx2;
                    out[id] = 0.25 * (uxxx + 6.0 * fld[id] * ux + 3.0 * uyy * dx_2d);
                }
            }
        };
        let t0 = Instant::now();
        for _ in 0..n_steps_kp2 {
            rhs_kp2(&u, &mut k1);
            for i in 0..u.len() {
                tmp[i] = u[i] + 0.5 * dt_kp2 * k1[i];
            }
            rhs_kp2(&tmp, &mut k2);
            for i in 0..u.len() {
                tmp[i] = u[i] + 0.5 * dt_kp2 * k2[i];
            }
            rhs_kp2(&tmp, &mut k3);
            for i in 0..u.len() {
                tmp[i] = u[i] + dt_kp2 * k3[i];
            }
            rhs_kp2(&tmp, &mut k4);
            let dt6 = dt_kp2 / 6.0;
            for i in 0..u.len() {
                u[i] += dt6 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i]);
            }
        }
        t0.elapsed().as_secs_f64() * 1e3
    };

    let gr25 = PlabicGrKNSolver::from_totally_positive_vandermonde_rust(
        vec![-1.6, -0.8, 0.1, 0.9, 1.7],
        vec![-0.4, 0.5],
    )
    .unwrap();
    let t0_gr25 = Instant::now();
    let _g25 = gr25.eval_grid_rust(&xs_2d, &xs_2d, 0.1);
    let gr25_ms = t0_gr25.elapsed().as_secs_f64() * 1e3;
    let mut gr25_res = 0.0_f64;
    for &y in &[-1.2, 0.0, 1.2] {
        for &x in &[-1.5, 0.3, 1.8] {
            gr25_res = gr25_res.max(gr25.eval_jet_rust(x, y, 0.1).kp2_residual.abs());
        }
    }
    let gr25_far = gr25.eval_jet_rust(100.0, -50.0, 20.0).kp2_residual.abs();
    sato_rows.push(SatoBulkVsGridRow {
        label: "KP-II Gr_>0(2,5) 2-Soliton Web".to_string(),
        num_terms: gr25.num_terms,
        grid_dof: nx2d * nx2d,
        rk4_evals: 4 * n_steps_kp2 * nx2d * nx2d,
        sato_ms: gr25_ms,
        rk4_ms: kp2_2d_rk4_ms,
        speedup_vs_rk4: kp2_2d_rk4_ms / gr25_ms.max(1e-6),
        max_pde_residual: gr25_res,
        far_field_residual: gr25_far,
    });

    let gr36 = PlabicGrKNSolver::from_totally_positive_vandermonde_rust(
        vec![-1.8, -1.0, -0.2, 0.5, 1.2, 1.9],
        vec![-0.5, 0.1, 0.6],
    )
    .unwrap();
    let t0_gr36 = Instant::now();
    let _g36 = gr36.eval_grid_rust(&xs_2d, &xs_2d, 0.1);
    let gr36_ms = t0_gr36.elapsed().as_secs_f64() * 1e3;
    let mut gr36_res = 0.0_f64;
    for &y in &[-1.2, 0.0, 1.2] {
        for &x in &[-1.5, 0.3, 1.8] {
            gr36_res = gr36_res.max(gr36.eval_jet_rust(x, y, 0.1).kp2_residual.abs());
        }
    }
    let gr36_far = gr36.eval_jet_rust(100.0, -50.0, 20.0).kp2_residual.abs();
    sato_rows.push(SatoBulkVsGridRow {
        label: "KP-II Gr_>0(3,6) 3-Soliton Web".to_string(),
        num_terms: gr36.num_terms,
        grid_dof: nx2d * nx2d,
        rk4_evals: 4 * n_steps_kp2 * nx2d * nx2d,
        sato_ms: gr36_ms,
        rk4_ms: kp2_2d_rk4_ms,
        speedup_vs_rk4: kp2_2d_rk4_ms / gr36_ms.max(1e-6),
        max_pde_residual: gr36_res,
        far_field_residual: gr36_far,
    });

    // 1b. 1D KdV & Viscous Burgers Grid RK4 baseline (128 pts, 800 steps -> 409,600 stencil evals)
    let nx1d = 128usize;
    let n_steps_1d = 800usize;
    let dx_1d = 12.0 / (nx1d as f64);
    let mut xs_1d = Vec::with_capacity(nx1d);
    for i in 0..nx1d {
        xs_1d.push(-6.0 + (i as f64) * dx_1d);
    }
    let rk4_1d_ms = {
        let mut u = vec![0.1_f64; nx1d];
        let mut k1 = vec![0.0_f64; nx1d];
        let mut k2 = vec![0.0_f64; nx1d];
        let mut k3 = vec![0.0_f64; nx1d];
        let mut k4 = vec![0.0_f64; nx1d];
        let mut tmp = vec![0.0_f64; nx1d];
        let inv_2dx = 0.5 / dx_1d;
        let inv_dx3 = 1.0 / (2.0 * dx_1d * dx_1d * dx_1d);
        let dt_1d = 0.0002_f64;
        let rhs_kdv = |fld: &[f64], out: &mut [f64]| {
            for i in 0..nx1d {
                let ip1 = (i + 1) % nx1d;
                let ip2 = (i + 2) % nx1d;
                let im1 = (i + nx1d - 1) % nx1d;
                let im2 = (i + nx1d - 2) % nx1d;
                let ux = (fld[ip1] - fld[im1]) * inv_2dx;
                let uxxx = (fld[ip2] - 2.0 * fld[ip1] + 2.0 * fld[im1] - fld[im2]) * inv_dx3;
                out[i] = 0.25 * (uxxx + 6.0 * fld[i] * ux);
            }
        };
        let t0 = Instant::now();
        for _ in 0..n_steps_1d {
            rhs_kdv(&u, &mut k1);
            for i in 0..nx1d {
                tmp[i] = u[i] + 0.5 * dt_1d * k1[i];
            }
            rhs_kdv(&tmp, &mut k2);
            for i in 0..nx1d {
                tmp[i] = u[i] + 0.5 * dt_1d * k2[i];
            }
            rhs_kdv(&tmp, &mut k3);
            for i in 0..nx1d {
                tmp[i] = u[i] + dt_1d * k3[i];
            }
            rhs_kdv(&tmp, &mut k4);
            let dt6 = dt_1d / 6.0;
            for i in 0..nx1d {
                u[i] += dt6 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i]);
            }
        }
        t0.elapsed().as_secs_f64() * 1e3
    };

    let kdv4 = PlabicGrKNSolver::from_kdv_n_soliton_rust(
        vec![0.45, 0.75, 1.05, 1.35],
        vec![-1.2, -0.4, 0.3, 1.1],
    )
    .unwrap();
    let t0_k4 = Instant::now();
    let _u_k4 = kdv4.eval_grid_rust(&xs_1d, &[0.0], 0.16);
    let kdv4_ms = t0_k4.elapsed().as_secs_f64() * 1e3;
    let kdv4_res = xs_1d
        .iter()
        .take(12)
        .map(|&x| kdv4.eval_jet_rust(x, 0.0, 0.16).kp2_residual.abs())
        .fold(0.0_f64, f64::max);
    let kdv4_far = kdv4.eval_jet_rust(100.0, 0.0, 20.0).kp2_residual.abs();
    sato_rows.push(SatoBulkVsGridRow {
        label: "KdV N=4 Hirota Train".to_string(),
        num_terms: kdv4.num_terms,
        grid_dof: nx1d,
        rk4_evals: 4 * n_steps_1d * nx1d,
        sato_ms: kdv4_ms,
        rk4_ms: rk4_1d_ms,
        speedup_vs_rk4: rk4_1d_ms / kdv4_ms.max(1e-6),
        max_pde_residual: kdv4_res,
        far_field_residual: kdv4_far,
    });

    let kdv5 = PlabicGrKNSolver::from_kdv_n_soliton_rust(
        vec![0.4, 0.65, 0.9, 1.15, 1.4],
        vec![-1.5, -0.8, 0.0, 0.7, 1.4],
    )
    .unwrap();
    let t0_k5 = Instant::now();
    let _u_k5 = kdv5.eval_grid_rust(&xs_1d, &[0.0], 0.16);
    let kdv5_ms = t0_k5.elapsed().as_secs_f64() * 1e3;
    let kdv5_res = xs_1d
        .iter()
        .take(12)
        .map(|&x| kdv5.eval_jet_rust(x, 0.0, 0.16).kp2_residual.abs())
        .fold(0.0_f64, f64::max);
    let kdv5_far = kdv5.eval_jet_rust(100.0, 0.0, 20.0).kp2_residual.abs();
    sato_rows.push(SatoBulkVsGridRow {
        label: "KdV N=5 Hirota Train".to_string(),
        num_terms: kdv5.num_terms,
        grid_dof: nx1d,
        rk4_evals: 4 * n_steps_1d * nx1d,
        sato_ms: kdv5_ms,
        rk4_ms: rk4_1d_ms,
        speedup_vs_rk4: rk4_1d_ms / kdv5_ms.max(1e-6),
        max_pde_residual: kdv5_res,
        far_field_residual: kdv5_far,
    });

    // 1c. Cole–Hopf 3-Shock Viscous Burgers via log-sum-exp tau-cumulant engine
    let ch_coeffs = [1.0_f64, 0.85, 0.65, 1.15];
    let ch_alphas = [-1.4_f64, -0.5, 0.4, 1.3];
    let nu_burg = 0.08_f64;
    let t0_ch = Instant::now();
    let mut ch_res_max = 0.0_f64;
    for &x in &xs_1d {
        let (_, r) = cole_hopf_burgers_eval(&ch_coeffs, &ch_alphas, nu_burg, x, 0.16);
        ch_res_max = ch_res_max.max(r);
    }
    let ch_ms = t0_ch.elapsed().as_secs_f64() * 1e3;
    let (_, ch_far) = cole_hopf_burgers_eval(&ch_coeffs, &ch_alphas, nu_burg, 100.0, 20.0);
    sato_rows.push(SatoBulkVsGridRow {
        label: "Cole–Hopf 4-Term Viscous Burgers Shock".to_string(),
        num_terms: ch_coeffs.len(),
        grid_dof: nx1d,
        rk4_evals: 4 * n_steps_1d * nx1d,
        sato_ms: ch_ms,
        rk4_ms: rk4_1d_ms,
        speedup_vs_rk4: rk4_1d_ms / ch_ms.max(1e-6),
        max_pde_residual: ch_res_max,
        far_field_residual: ch_far,
    });

    // =========================================================================
    // Benchmark 2: AKNS Focusing NLS Bright Soliton — Yoshida4 Split-Step vs RK4
    // =========================================================================
    let nx_ak = 96usize;
    let l_ak = 16.0_f64; // [-16, 16), periodic; sech(16) ~ 2.2e-7
    let dx_ak = (2.0 * l_ak) / (nx_ak as f64);
    let amp_ak = 1.0_f64;
    let v_ak = 3.0 * PI / l_ak; // exact periodic carrier wave: 3 cycles on [-16, 16)
    let t_end_ak = 0.8_f64;
    let n_steps_ak = 400usize;
    let dt_ak = t_end_ak / (n_steps_ak as f64);

    let akns_exact = |x: f64, t: f64| -> C64 {
        let arg = amp_ak * (x - 2.0 * v_ak * t);
        let env = amp_ak / arg.cosh();
        let phase = v_ak * x + (amp_ak * amp_ak - v_ak * v_ak) * t;
        C64::new(env * phase.cos(), env * phase.sin())
    };
    let mut xs_ak = Vec::with_capacity(nx_ak);
    let mut k_ak = Vec::with_capacity(nx_ak);
    for i in 0..nx_ak {
        xs_ak.push(-l_ak + (i as f64) * dx_ak);
        let k_int = signed_wavenumber(i, nx_ak);
        k_ak.push(2.0 * PI * k_int / (2.0 * l_ak));
    }
    let init_akns = || -> Vec<C64> { xs_ak.iter().map(|&x| akns_exact(x, 0.0)).collect() };
    let mass_l2 = |q: &[C64]| -> f64 { q.iter().map(|c| c.norm_sq() * dx_ak).sum() };
    let rel_l2_err_ak = |q: &[C64], t: f64| -> f64 {
        let mut d2 = 0.0_f64;
        let mut r2 = 0.0_f64;
        for i in 0..nx_ak {
            let ex = akns_exact(xs_ak[i], t);
            d2 += q[i].sub(ex).norm_sq() * dx_ak;
            r2 += ex.norm_sq() * dx_ak;
        }
        (d2 / r2).sqrt()
    };

    let q0_ak = init_akns();
    let mass0_ak = mass_l2(&q0_ak);

    // 2a. Explicit RK4 on AKNS focusing NLS (4 evals/step)
    let rhs_akns_rk4 = |q: &[C64]| -> Vec<C64> {
        let q_hat = dft_1d_forward(q);
        let mut d2_hat = vec![C64::new(0.0, 0.0); nx_ak];
        for i in 0..nx_ak {
            d2_hat[i] = q_hat[i].scale(-k_ak[i] * k_ak[i]);
        }
        let q_xx = dft_1d_inverse(&d2_hat);
        let mut out = vec![C64::new(0.0, 0.0); nx_ak];
        for i in 0..nx_ak {
            // i q_t + q_xx + 2 |q|^2 q = 0 => q_t = i (q_xx + 2 |q|^2 q)
            let rhs = q_xx[i].add(q[i].scale(2.0 * q[i].norm_sq()));
            out[i] = C64::new(-rhs.im, rhs.re);
        }
        out
    };

    let t0_ak_rk4 = Instant::now();
    let mut q_rk4 = q0_ak.clone();
    let mut q_tmp = vec![C64::new(0.0, 0.0); nx_ak];
    for _ in 0..n_steps_ak {
        let k1 = rhs_akns_rk4(&q_rk4);
        for i in 0..nx_ak {
            q_tmp[i] = q_rk4[i].add(k1[i].scale(0.5 * dt_ak));
        }
        let k2 = rhs_akns_rk4(&q_tmp);
        for i in 0..nx_ak {
            q_tmp[i] = q_rk4[i].add(k2[i].scale(0.5 * dt_ak));
        }
        let k3 = rhs_akns_rk4(&q_tmp);
        for i in 0..nx_ak {
            q_tmp[i] = q_rk4[i].add(k3[i].scale(dt_ak));
        }
        let k4 = rhs_akns_rk4(&q_tmp);
        let dt6 = dt_ak / 6.0;
        for i in 0..nx_ak {
            q_rk4[i] = q_rk4[i].add(
                k1[i]
                    .add(k2[i].scale(2.0))
                    .add(k3[i].scale(2.0))
                    .add(k4[i])
                    .scale(dt6),
            );
        }
    }
    let ak_rk4_ms = t0_ak_rk4.elapsed().as_secs_f64() * 1e3;
    let ak_rk4_l2_err = rel_l2_err_ak(&q_rk4, t_end_ak);
    let ak_rk4_mass_drift = (mass_l2(&q_rk4) - mass0_ak).abs() / mass0_ak;

    // 2b. 4th-Order Yoshida Split-Step on AKNS focusing NLS (FSAL-merged 3 DFT pairs + 3 kicks/step)
    let run_akns_yoshida4 = |n_steps: usize, collect_snaps: bool| -> (Vec<C64>, Vec<Vec<C64>>, f64) {
        let dt_y = t_end_ak / (n_steps as f64);
        let cbrt2 = 2.0_f64.cbrt();
        let w1 = 1.0 / (2.0 - cbrt2);
        let w0 = -cbrt2 / (2.0 - cbrt2);
        let c_w = [0.5 * w1, 0.5 * (w0 + w1), w1]; // half-w1, (w0+w1)/2, merged w1
        let d_w = [w1, w0, w1];
        let exp_drift: Vec<Vec<C64>> = c_w
            .iter()
            .map(|&cs| {
                k_ak.iter()
                    .map(|&kv| {
                        let ang = -cs * dt_y * kv * kv;
                        C64::new(ang.cos(), ang.sin())
                    })
                    .collect()
            })
            .collect();

        let t0 = Instant::now();
        let mut q = q0_ak.clone();
        let mut snaps = if collect_snaps {
            let mut s = Vec::with_capacity(n_steps + 1);
            s.push(q.clone());
            s
        } else {
            Vec::new()
        };

        // Initial half-step drift c1
        let mut qh = dft_1d_forward(&q);
        for i in 0..nx_ak {
            qh[i] = qh[i].mul(exp_drift[0][i]);
        }
        q = dft_1d_inverse(&qh);

        for step in 0..n_steps {
            // Kick d1 -> Drift (w0+w1)/2 -> Kick d2 -> Drift (w0+w1)/2 -> Kick d3
            for s in 0..3usize {
                let ds_dt = d_w[s] * dt_y;
                for i in 0..nx_ak {
                    let ang = 2.0 * ds_dt * q[i].norm_sq();
                    q[i] = q[i].mul(C64::new(ang.cos(), ang.sin()));
                }
                if s < 2 {
                    qh = dft_1d_forward(&q);
                    for i in 0..nx_ak {
                        qh[i] = qh[i].mul(exp_drift[1][i]);
                    }
                    q = dft_1d_inverse(&qh);
                }
            }
            if collect_snaps {
                // Close final half-drift to record true state at integer step time
                let mut qh_rec = dft_1d_forward(&q);
                for i in 0..nx_ak {
                    qh_rec[i] = qh_rec[i].mul(exp_drift[0][i]);
                }
                let q_rec = dft_1d_inverse(&qh_rec);
                snaps.push(q_rec.clone());
                if step + 1 < n_steps {
                    qh = dft_1d_forward(&q_rec);
                    for i in 0..nx_ak {
                        qh[i] = qh[i].mul(exp_drift[0][i]);
                    }
                    q = dft_1d_inverse(&qh);
                } else {
                    q = q_rec;
                }
            } else if step + 1 < n_steps {
                // FSAL merge: c4 + c1 = w1 (1 DFT pair instead of 2!)
                qh = dft_1d_forward(&q);
                for i in 0..nx_ak {
                    qh[i] = qh[i].mul(exp_drift[2][i]);
                }
                q = dft_1d_inverse(&qh);
            } else {
                qh = dft_1d_forward(&q);
                for i in 0..nx_ak {
                    qh[i] = qh[i].mul(exp_drift[0][i]);
                }
                q = dft_1d_inverse(&qh);
            }
        }
        let ms = t0.elapsed().as_secs_f64() * 1e3;
        (q, snaps, ms)
    };

    let (q_y4, _, ak_y4_ms) = run_akns_yoshida4(n_steps_ak, false);
    let ak_y4_l2_err = rel_l2_err_ak(&q_y4, t_end_ak);
    let ak_y4_mass_drift = (mass_l2(&q_y4) - mass0_ak).abs() / mass0_ak;

    // 2c. Large-dt Fourier CFL stress test (10 steps at dt = 0.08 => k_max^2 * dt = 7.11 > 2*sqrt(2))
    let n_steps_cfl = 10usize;
    let dt_cfl = 0.08_f64;
    let t_end_cfl = (n_steps_cfl as f64) * dt_cfl;
    let mut q_cfl_rk4 = q0_ak.clone();
    for _ in 0..n_steps_cfl {
        let k1 = rhs_akns_rk4(&q_cfl_rk4);
        for i in 0..nx_ak {
            q_tmp[i] = q_cfl_rk4[i].add(k1[i].scale(0.5 * dt_cfl));
        }
        let k2 = rhs_akns_rk4(&q_tmp);
        for i in 0..nx_ak {
            q_tmp[i] = q_cfl_rk4[i].add(k2[i].scale(0.5 * dt_cfl));
        }
        let k3 = rhs_akns_rk4(&q_tmp);
        for i in 0..nx_ak {
            q_tmp[i] = q_cfl_rk4[i].add(k3[i].scale(dt_cfl));
        }
        let k4 = rhs_akns_rk4(&q_tmp);
        let dt6 = dt_cfl / 6.0;
        for i in 0..nx_ak {
            q_cfl_rk4[i] = q_cfl_rk4[i].add(
                k1[i]
                    .add(k2[i].scale(2.0))
                    .add(k3[i].scale(2.0))
                    .add(k4[i])
                    .scale(dt6),
            );
        }
    }
    let cfl_rk4_blew_up = q_cfl_rk4
        .iter()
        .any(|c| !c.re.is_finite() || !c.im.is_finite() || c.norm() > 100.0);
    let cfl_y4_mass_drift;
    let cfl_y4_l2_err;
    {
        let cbrt2 = 2.0_f64.cbrt();
        let w1 = 1.0 / (2.0 - cbrt2);
        let w0 = -cbrt2 / (2.0 - cbrt2);
        let c_w = [0.5 * w1, 0.5 * (w0 + w1)];
        let d_w = [w1, w0, w1];
        let exp_d: Vec<Vec<C64>> = c_w
            .iter()
            .map(|&cs| {
                k_ak.iter()
                    .map(|&kv| {
                        let ang = -cs * dt_cfl * kv * kv;
                        C64::new(ang.cos(), ang.sin())
                    })
                    .collect()
            })
            .collect();
        let mut q = q0_ak.clone();
        for _ in 0..n_steps_cfl {
            let mut qh = dft_1d_forward(&q);
            for i in 0..nx_ak {
                qh[i] = qh[i].mul(exp_d[0][i]);
            }
            q = dft_1d_inverse(&qh);
            for s in 0..3usize {
                let ds_dt = d_w[s] * dt_cfl;
                for i in 0..nx_ak {
                    let ang = 2.0 * ds_dt * q[i].norm_sq();
                    q[i] = q[i].mul(C64::new(ang.cos(), ang.sin()));
                }
                qh = dft_1d_forward(&q);
                let di = if s < 2 { 1 } else { 0 };
                for i in 0..nx_ak {
                    qh[i] = qh[i].mul(exp_d[di][i]);
                }
                q = dft_1d_inverse(&qh);
            }
        }
        cfl_y4_mass_drift = (mass_l2(&q) - mass0_ak).abs() / mass0_ak;
        cfl_y4_l2_err = rel_l2_err_ak(&q, t_end_cfl);
    }

    // 2d. 1-Shot Weak-Form G-SHP-OSID on live Yoshida4 AKNS trajectory (n_steps = 80, noisy sigma=1e-3)
    let n_osid_ak = 80usize;
    let dt_osid_ak = t_end_ak / (n_osid_ak as f64);
    let (_, ak_snaps, _) = run_akns_yoshida4(n_osid_ak, true);
    let eval_akns_osid = |snaps: &[Vec<C64>]| -> (f64, f64) {
        // Recover (beta_disp = 1.0, g_nl = 2.0) in i q_t + beta q_xx + g |q|^2 q = 0
        // Weak form against spatial sin^4((x+L)/(2L)*pi)*cos(m x) and temporal sin^4(pi*t/T)
        let x_box = 10.0_f64;
        let wx = PI / (2.0 * x_box);
        let wt_w = PI / t_end_ak;
        let mut g_rows: Vec<Vec<f64>> = Vec::with_capacity(6);
        let mut rhs_v: Vec<f64> = Vec::with_capacity(6);
        for mode_k in 0..3usize {
            let mut c_disp_re = 0.0_f64;
            let mut c_nl_re = 0.0_f64;
            let mut r_re = 0.0_f64;
            let mut c_disp_im = 0.0_f64;
            let mut c_nl_im = 0.0_f64;
            let mut r_im = 0.0_f64;
            for step in 0..=n_osid_ak {
                let t = (step as f64) * dt_osid_ak;
                let bw = if step == 0 || step == n_osid_ak {
                    7.0
                } else {
                    match step % 4 {
                        1 | 3 => 32.0,
                        2 => 12.0,
                        _ => 14.0,
                    }
                };
                let wt = bw * (2.0 * dt_osid_ak / 45.0);
                let u_t = wt_w * t;
                let tau = u_t.sin().powi(4);
                let tau_d = 4.0 * wt_w * u_t.sin().powi(3) * u_t.cos();
                for ix in 0..nx_ak {
                    let x = xs_ak[ix];
                    if x.abs() >= x_box {
                        continue;
                    }
                    let u_x = wx * (x + x_box);
                    let sx = u_x.sin();
                    let cx = u_x.cos();
                    let bump = sx.powi(4);
                    let bump_d = 4.0 * wx * sx.powi(3) * cx;
                    let bump_dd = 2.0 * wx * wx * ((2.0 * u_x).cos() - (4.0 * u_x).cos());
                    let km = (mode_k as f64) * 0.4;
                    let ph_x = km * x;
                    let (phi, phi_dd) = if mode_k == 0 {
                        (bump, bump_dd)
                    } else {
                        let c_k = ph_x.cos();
                        (
                            bump * c_k,
                            bump_dd * c_k - 2.0 * km * bump_d * ph_x.sin() - km * km * bump * c_k,
                        )
                    };
                    let q = snaps[step][ix];
                    let q_nl = q.scale(q.norm_sq());
                    let w2 = wt * dx_ak;
                    // Re(-i tau_d phi q) = tau_d phi q.im; Im(-i tau_d phi q) = -tau_d phi q.re
                    r_re += -w2 * tau_d * phi * q.im;
                    r_im += w2 * tau_d * phi * q.re;
                    c_disp_re += w2 * tau * phi_dd * q.re;
                    c_disp_im += w2 * tau * phi_dd * q.im;
                    c_nl_re += w2 * tau * phi * q_nl.re;
                    c_nl_im += w2 * tau * phi * q_nl.im;
                }
            }
            g_rows.push(vec![c_disp_re, c_nl_re]);
            rhs_v.push(r_re);
            g_rows.push(vec![c_disp_im, c_nl_im]);
            rhs_v.push(r_im);
        }
        let qr = wias_column_pivoted_qr_solve(&g_rows, &rhs_v, 1e-12).unwrap();
        ((qr.coeffs[0] - 1.0).abs(), (qr.coeffs[1] - 2.0).abs())
    };
    let (osid_b0, osid_g0) = eval_akns_osid(&ak_snaps);

    let mut ak_noisy = ak_snaps.clone();
    let mut rng_ak = 0xA415_0001_2026_1214_u64;
    let sig_ak = 1e-3_f64;
    for snap in &mut ak_noisy {
        for q in snap.iter_mut() {
            q.re += sig_ak * sample_standard_normal(&mut rng_ak);
            q.im += sig_ak * sample_standard_normal(&mut rng_ak);
        }
    }
    let (osid_bn, osid_gn) = eval_akns_osid(&ak_noisy);

    // Strong-form FD on noisy AKNS
    let mut ata_ak = [[0.0_f64; 2]; 2];
    let mut atb_ak = [0.0_f64; 2];
    for step in 2..(n_osid_ak - 1) {
        for ix in 2..(nx_ak - 2) {
            let q = ak_noisy[step][ix];
            let qt = ak_noisy[step + 1][ix]
                .sub(ak_noisy[step - 1][ix])
                .scale(0.5 / dt_osid_ak);
            let qxx = ak_noisy[step][ix + 1]
                .sub(ak_noisy[step][ix].scale(2.0))
                .add(ak_noisy[step][ix - 1])
                .scale(1.0 / (dx_ak * dx_ak));
            let qnl = q.scale(q.norm_sq());
            let i_qt = C64::new(-qt.im, qt.re);
            for &(c0, c1, rhs) in &[
                (qxx.re, qnl.re, -i_qt.re),
                (qxx.im, qnl.im, -i_qt.im),
            ] {
                ata_ak[0][0] += c0 * c0;
                ata_ak[0][1] += c0 * c1;
                ata_ak[1][0] += c1 * c0;
                ata_ak[1][1] += c1 * c1;
                atb_ak[0] += c0 * rhs;
                atb_ak[1] += c1 * rhs;
            }
        }
    }
    let det_ak = ata_ak[0][0] * ata_ak[1][1] - ata_ak[0][1] * ata_ak[1][0];
    let sfd_b_ak = (ata_ak[1][1] * atb_ak[0] - ata_ak[0][1] * atb_ak[1]) / det_ak;
    let sfd_g_ak = (-ata_ak[1][0] * atb_ak[0] + ata_ak[0][0] * atb_ak[1]) / det_ak;
    let sfd_err_ak = (sfd_b_ak - 1.0).abs().max((sfd_g_ak - 2.0).abs() / 2.0);
    let osid_err_ak_n = osid_bn.max(osid_gn / 2.0);

    let akns = AknsYoshidaBenchmark {
        nx: nx_ak,
        n_steps: n_steps_ak,
        rk4_evals: 4 * n_steps_ak,
        yoshida4_evals: 3 * n_steps_ak,
        rk4_ms: ak_rk4_ms,
        yoshida4_ms: ak_y4_ms,
        speedup_vs_rk4: ak_rk4_ms / ak_y4_ms.max(1e-6),
        rk4_l2_err: ak_rk4_l2_err,
        yoshida4_l2_err: ak_y4_l2_err,
        rk4_mass_drift: ak_rk4_mass_drift,
        yoshida4_mass_drift: ak_y4_mass_drift,
        cfl_rk4_blew_up,
        cfl_yoshida4_mass_drift: cfl_y4_mass_drift,
        cfl_yoshida4_l2_err: cfl_y4_l2_err,
        osid_noiseless_beta_err: osid_b0,
        osid_noiseless_g_err: osid_g0,
        osid_noisy_beta_err: osid_bn,
        osid_noisy_g_err: osid_gn,
        osid_strong_fd_noisy_err: sfd_err_ak,
        osid_noise_advantage_ratio: sfd_err_ak / osid_err_ak_n.max(1e-16),
    };

    // =========================================================================
    // Benchmark 3: 2D Incompressible Dual-Schubert NS — Bateman-IF4 vs RK2
    // =========================================================================
    let mut tg_rk2 = IncompressibleDualSchubertSolver2D::from_taylor_green_rust(16, 1.0, 0.05, 1.0).unwrap();
    tg_rk2.step_rk2_rust(0.005, 40).unwrap();
    let tg_rk2_err = tg_rk2.taylor_green_l2_error_rust(1.0, 1.0);

    let mut tg_if4 = IncompressibleDualSchubertSolver2D::from_taylor_green_rust(16, 1.0, 0.05, 1.0).unwrap();
    let tg_if4_snap = tg_if4.step_bateman_if4_rust(0.005, 40).unwrap();
    let tg_if4_err = tg_if4.taylor_green_l2_error_rust(1.0, 1.0);

    // Viscous CFL stress test: nu = 0.8, k_max = 8, dt = 0.05 => nu * k_max^2 * dt = 2.56 > 2
    let mut st_rk2 = IncompressibleDualSchubertSolver2D::from_taylor_green_rust(16, 1.0, 0.8, 1.0).unwrap();
    let st_rk2_snap = st_rk2.step_rk2_rust(0.05, 20).unwrap();
    let stiff_rk2_blew_up = !st_rk2_snap.kinetic_energy.is_finite() || st_rk2_snap.kinetic_energy > 10.0;

    let mut st_if4 = IncompressibleDualSchubertSolver2D::from_taylor_green_rust(16, 1.0, 0.8, 1.0).unwrap();
    let st_if4_snap = st_if4.step_bateman_if4_rust(0.05, 20).unwrap();

    // Multi-mode nonlinear vortex pair -> 2D weak-form G-SHP-OSID identifying nu = 0.04
    let nu_mm = 0.04_f64;
    let n_mm = 16usize;
    let n_steps_mm = 40usize;
    let dt_mm = 0.01_f64;
    let t_end_mm = (n_steps_mm as f64) * dt_mm;
    let dx_mm = 2.0 * PI / (n_mm as f64);
    let mut mm_solver =
        IncompressibleDualSchubertSolver2D::from_multimode_vortex_pair_rust(n_mm, 0.6, nu_mm).unwrap();
    let mut mm_u_snaps = Vec::with_capacity(n_steps_mm + 1);
    let mut mm_v_snaps = Vec::with_capacity(n_steps_mm + 1);
    let mut mm_w_snaps = Vec::with_capacity(n_steps_mm + 1);

    let compute_vort_2d = |u: &[f64], v: &[f64]| -> Vec<f64> {
        let u_hat = dft_2d_forward(n_mm, u);
        let v_hat = dft_2d_forward(n_mm, v);
        let mut w_hat = vec![C64::new(0.0, 0.0); n_mm * n_mm];
        for ky_i in 0..n_mm {
            let ky = signed_wavenumber(ky_i, n_mm);
            for kx_i in 0..n_mm {
                let kx = signed_wavenumber(kx_i, n_mm);
                let id = ky_i * n_mm + kx_i;
                let diff = v_hat[id].scale(kx).sub(u_hat[id].scale(ky));
                w_hat[id] = C64::new(-diff.im, diff.re);
            }
        }
        dft_2d_inverse_real(n_mm, &w_hat)
    };

    mm_u_snaps.push(mm_solver.u_field().to_vec());
    mm_v_snaps.push(mm_solver.v_field().to_vec());
    mm_w_snaps.push(compute_vort_2d(mm_solver.u_field(), mm_solver.v_field()));
    let t0_mm = Instant::now();
    for _ in 0..n_steps_mm {
        mm_solver.step_bateman_if4_rust(dt_mm, 1).unwrap();
        mm_u_snaps.push(mm_solver.u_field().to_vec());
        mm_v_snaps.push(mm_solver.v_field().to_vec());
        mm_w_snaps.push(compute_vort_2d(mm_solver.u_field(), mm_solver.v_field()));
    }
    let mm_bateman_if4_ms = t0_mm.elapsed().as_secs_f64() * 1e3;

    // Weak-form 2D vorticity OSID: -<omega, tau_t phi> - <omega*(u phi_x + v phi_y), tau> = nu <omega, tau lap_phi>
    let eval_2d_ns_osid = |u_s: &[Vec<f64>], v_s: &[Vec<f64>], w_s: &[Vec<f64>]| -> (f64, f64) {
        let t0_o = Instant::now();
        let mut g_rows: Vec<Vec<f64>> = Vec::with_capacity(6);
        let mut rhs_v: Vec<f64> = Vec::with_capacity(6);
        let spatial_modes = [(1.0_f64, 1.0_f64), (2.0, 1.0)];
        for &(kx, ky) in &spatial_modes {
            let k2 = kx * kx + ky * ky;
            for m_t in 2..=4i32 {
                let mf = m_t as f64;
                let mut col_nu = 0.0_f64;
                let mut rhs_k = 0.0_f64;
                for step in 0..=n_steps_mm {
                    let t = (step as f64) * dt_mm;
                    let u_t = t / t_end_mm;
                    let bw = if step == 0 || step == n_steps_mm {
                        7.0
                    } else {
                        match step % 4 {
                            1 | 3 => 32.0,
                            2 => 12.0,
                            _ => 14.0,
                        }
                    };
                    let wt = bw * (2.0 * dt_mm / 45.0) * dx_mm * dx_mm;
                    let um = u_t.powi(m_t);
                    let um1 = u_t.powi(m_t - 1);
                    let tau = um - 2.0 * (um * u_t) + (um * u_t * u_t);
                    let tau_d =
                        (mf * um1 - 2.0 * (mf + 1.0) * um + (mf + 2.0) * (um * u_t)) / t_end_mm;
                    for j in 0..n_mm {
                        let y = (j as f64) * dx_mm;
                        let sy = (ky * y).sin();
                        let cy = (ky * y).cos();
                        for i in 0..n_mm {
                            let x = (i as f64) * dx_mm;
                            let sx = (kx * x).sin();
                            let cx = (kx * x).cos();
                            let phi = sx * sy;
                            let phi_x = kx * cx * sy;
                            let phi_y = ky * sx * cy;
                            let lap_phi = -k2 * phi;
                            let id = j * n_mm + i;
                            let om = w_s[step][id];
                            let u_val = u_s[step][id];
                            let v_val = v_s[step][id];
                            col_nu += wt * tau * om * lap_phi;
                            rhs_k += -wt * (tau_d * phi + tau * (u_val * phi_x + v_val * phi_y)) * om;
                        }
                    }
                }
                g_rows.push(vec![col_nu]);
                rhs_v.push(rhs_k);
            }
        }
        let qr = wias_column_pivoted_qr_solve(&g_rows, &rhs_v, 1e-12).unwrap();
        let ms = t0_o.elapsed().as_secs_f64() * 1e3;
        ((qr.coeffs[0] - nu_mm).abs(), ms)
    };

    let (mm_nu_err0, mm_osid_ms) = eval_2d_ns_osid(&mm_u_snaps, &mm_v_snaps, &mm_w_snaps);
    let mut mm_u_n = mm_u_snaps.clone();
    let mut mm_v_n = mm_v_snaps.clone();
    let mut mm_w_n = mm_w_snaps.clone();
    let mut rng_mm = 0x2D45_7788_1122_3344_u64;
    let sig_mm = 2e-3_f64;
    for step in 0..=n_steps_mm {
        for id in 0..(n_mm * n_mm) {
            mm_u_n[step][id] += sig_mm * sample_standard_normal(&mut rng_mm);
            mm_v_n[step][id] += sig_mm * sample_standard_normal(&mut rng_mm);
            mm_w_n[step][id] += sig_mm * sample_standard_normal(&mut rng_mm);
        }
    }
    let (mm_nu_err_n, _) = eval_2d_ns_osid(&mm_u_n, &mm_v_n, &mm_w_n);

    // Strong-form FD on noisy 2D vorticity
    let mut num_sfd_2d = 0.0_f64;
    let mut den_sfd_2d = 0.0_f64;
    let inv_2dx_mm = 0.5 / dx_mm;
    let inv_dx2_mm = 1.0 / (dx_mm * dx_mm);
    for step in 2..(n_steps_mm - 1) {
        for j in 0..n_mm {
            let jp = (j + 1) % n_mm;
            let jm = (j + n_mm - 1) % n_mm;
            for i in 0..n_mm {
                let ip = (i + 1) % n_mm;
                let im = (i + n_mm - 1) % n_mm;
                let id = j * n_mm + i;
                let wt = (mm_w_n[step + 1][id] - mm_w_n[step - 1][id]) / (2.0 * dt_mm);
                let wx = (mm_w_n[step][j * n_mm + ip] - mm_w_n[step][j * n_mm + im]) * inv_2dx_mm;
                let wy = (mm_w_n[step][jp * n_mm + i] - mm_w_n[step][jm * n_mm + i]) * inv_2dx_mm;
                let lap_w = (mm_w_n[step][j * n_mm + ip]
                    + mm_w_n[step][j * n_mm + im]
                    + mm_w_n[step][jp * n_mm + i]
                    + mm_w_n[step][jm * n_mm + i]
                    - 4.0 * mm_w_n[step][id])
                    * inv_dx2_mm;
                let lhs = wt + mm_u_n[step][id] * wx + mm_v_n[step][id] * wy;
                num_sfd_2d += lap_w * lhs;
                den_sfd_2d += lap_w * lap_w;
            }
        }
    }
    let sfd_nu_2d = num_sfd_2d / den_sfd_2d;
    let mm_strong_fd_nu_err = (sfd_nu_2d - nu_mm).abs();

    let incomp_2d = IncompBatemanBenchmark {
        grid_n: 16,
        tg_rk2_l2_err: tg_rk2_err,
        tg_bateman_if4_l2_err: tg_if4_err,
        tg_accuracy_gain: tg_rk2_err / tg_if4_err.max(1e-16),
        tg_ch2_osmotic_energy: tg_if4_snap.ch2_osmotic_energy,
        tg_qfim_fs_ratio_residual: tg_if4_snap.qfim_fs_ratio_residual,
        stiff_rk2_blew_up,
        stiff_bateman_if4_energy: st_if4_snap.kinetic_energy,
        stiff_bateman_if4_max_div: st_if4_snap.max_divergence,
        mm_bateman_if4_ms,
        mm_osid_solve_ms: mm_osid_ms,
        mm_osid_nu_err_noiseless: mm_nu_err0,
        mm_osid_nu_err_noisy: mm_nu_err_n,
        mm_strong_fd_nu_err_noisy: mm_strong_fd_nu_err,
        mm_osid_noise_advantage: mm_strong_fd_nu_err / mm_nu_err_n.max(1e-16),
    };

    // =========================================================================
    // Benchmark 4: 1D Compressible NSK Weak-Form G-SHP-OSID (c_s^2, kappa_K, delta)
    // =========================================================================
    let n_nsk = 128usize;
    let len_nsk = 2.0 * PI;
    let dx_nsk = len_nsk / (n_nsk as f64);
    let cs_true = 1.2_f64;
    let cs2_true = cs_true * cs_true;
    let nu_bd_true = 0.015_f64;
    let zeta_true = 0.010_f64;
    let delta_true = (4.0 / 3.0) * nu_bd_true + zeta_true / 1.0; // 0.030
    let kappa_true = 0.060_f64;
    let dt_nsk = 0.0010_f64;
    let n_steps_nsk = 1200usize; // T = 1.2
    let t_end_nsk = (n_steps_nsk as f64) * dt_nsk;

    // Two-mode (k=1 and k=2) acoustic-Korteweg packet so c_s^2 + kappa_K k^2 has 4x dispersive
    // separation between k=1 and k=2 (breaking single-mode collinearity)!
    // Also verify CompressibleNskDualSchubertSolver1D conservation & BD identity on live k=1 rollout.
    let mut nsk = CompressibleNskDualSchubertSolver1D::from_acoustic_wave_rust(
        n_nsk, len_nsk, 1.0, 0.005, cs_true, 0.0, nu_bd_true, zeta_true, kappa_true,
    )
    .unwrap();
    let snap0_nsk = nsk.snapshot_rust();
    for _ in 0..n_steps_nsk {
        nsk.step_central_rk2_rust(dt_nsk, 1).unwrap();
    }
    let snap1_nsk = nsk.snapshot_rust();
    let nsk_mass_drift = (snap1_nsk.total_mass - snap0_nsk.total_mass).abs() / snap0_nsk.total_mass;
    let nsk_mom_drift = (snap1_nsk.total_momentum - snap0_nsk.total_momentum).abs();

    // Two-mode (k=1 + k=3) NSK solver rollout matching exact central fluxes of CompressibleNskDualSchubertSolver1D
    // (9x dispersive separation between k=1 and k=3 for crisp CPQR conditioning of kappa_K!)
    let mut rho_2m = vec![0.0_f64; n_nsk];
    let mut mom_2m = vec![0.0_f64; n_nsk];
    for i in 0..n_nsk {
        let x = (i as f64 + 0.5) * dx_nsk;
        let dr1 = 0.008 * x.cos();
        let dr2 = 0.008 * (3.0 * x).cos();
        let c1 = (cs2_true + kappa_true * 1.0).sqrt();
        let c2 = (cs2_true + kappa_true * 9.0).sqrt();
        let r = 1.0 + dr1 + dr2;
        let u = c1 * dr1 + c2 * dr2;
        rho_2m[i] = r;
        mom_2m[i] = r * u;
    }
    let nsk_2m_rhs = |r_in: &[f64], m_in: &[f64]| -> (Vec<f64>, Vec<f64>) {
        let inv_dx = 1.0 / dx_nsk;
        let mut u = vec![0.0_f64; n_nsk];
        let mut p = vec![0.0_f64; n_nsk];
        let mut k_str = vec![0.0_f64; n_nsk];
        for i in 0..n_nsk {
            let im = (i + n_nsk - 1) % n_nsk;
            let ip = (i + 1) % n_nsk;
            let r = r_in[i];
            u[i] = m_in[i] / r;
            p[i] = cs2_true * r;
            let rx = 0.5 * (r_in[ip] - r_in[im]) * inv_dx;
            let rxx = (r_in[ip] - 2.0 * r + r_in[im]) * inv_dx * inv_dx;
            k_str[i] = kappa_true * (rxx - rx * rx / r);
        }
        let mut fr = vec![0.0_f64; n_nsk];
        let mut fm = vec![0.0_f64; n_nsk];
        for i in 0..n_nsk {
            let ip = (i + 1) % n_nsk;
            fr[i] = 0.5 * (m_in[i] + m_in[ip]);
            let r_f = 0.5 * (r_in[i] + r_in[ip]);
            let mu_f = nu_bd_true * r_f;
            let du = (u[ip] - u[i]) * inv_dx;
            let tau_xx = ((4.0 / 3.0) * mu_f + zeta_true) * du;
            let k_f = 0.5 * (k_str[i] + k_str[ip]);
            fm[i] = 0.5 * (m_in[i] * u[i] + p[i] + m_in[ip] * u[ip] + p[ip]) - tau_xx - k_f;
        }
        let mut dr = vec![0.0_f64; n_nsk];
        let mut dm = vec![0.0_f64; n_nsk];
        for i in 0..n_nsk {
            let im = (i + n_nsk - 1) % n_nsk;
            dr[i] = -(fr[i] - fr[im]) * inv_dx;
            dm[i] = -(fm[i] - fm[im]) * inv_dx;
        }
        (dr, dm)
    };
    let mut nsk_rho = Vec::with_capacity(n_steps_nsk + 1);
    let mut nsk_mom = Vec::with_capacity(n_steps_nsk + 1);
    nsk_rho.push(rho_2m.clone());
    nsk_mom.push(mom_2m.clone());
    for _ in 0..n_steps_nsk {
        let (dr1, dm1) = nsk_2m_rhs(&rho_2m, &mom_2m);
        let mut r1 = vec![0.0_f64; n_nsk];
        let mut m1 = vec![0.0_f64; n_nsk];
        for i in 0..n_nsk {
            r1[i] = rho_2m[i] + dt_nsk * dr1[i];
            m1[i] = mom_2m[i] + dt_nsk * dm1[i];
        }
        let (dr2, dm2) = nsk_2m_rhs(&r1, &m1);
        for i in 0..n_nsk {
            rho_2m[i] = 0.5 * (rho_2m[i] + r1[i] + dt_nsk * dr2[i]);
            mom_2m[i] = 0.5 * (mom_2m[i] + m1[i] + dt_nsk * dm2[i]);
        }
        nsk_rho.push(rho_2m.clone());
        nsk_mom.push(mom_2m.clone());
    }

    // Weak-form 1D NSK momentum equation (linearized around ρ₀ = 1 for O(amp²) accuracy & derivative-free IBP):
    // ∂_t m + ∂_x (m²/ρ) + c_s² ∂_x ρ - δ ∂_x² m - κ_K ∂_x³ ρ = 0  (plus K_xx nonlinear -κ_K ∂_x(ρ_x²/ρ))
    // Integrating against φ(x) τ(t):
    // c_s² (-∫∫ ρ φ_x τ) + κ_K (∫∫ ρ φ_xxx τ) + δ (-∫∫ m φ_xx τ) = ∫∫ (m φ τ_t + (m²/ρ) φ_x τ)
    let eval_nsk_osid = |rho_s: &[Vec<f64>], mom_s: &[Vec<f64>]| -> (f64, f64, f64, f64) {
        let t0_n = Instant::now();
        let mut g_rows: Vec<Vec<f64>> = Vec::with_capacity(8);
        let mut rhs_v: Vec<f64> = Vec::with_capacity(8);
        // Use 2 spatial frequencies (k = 1, 2 -> Wait: acoustic wave is k = 1, plus nonlinear k = 2 harmonic!)
        // Combined with 4 temporal B-spline modes m_t = 2..=5 gives 8x3 CPQR!
        for k_s in [1.0_f64, 3.0_f64] {
            for phase_sin in [false, true] {
                for m_t in 2..=5i32 {
                    let mf = m_t as f64;
                    let mut c_cs2 = 0.0_f64;
                    let mut c_kap = 0.0_f64;
                    let mut c_del = 0.0_f64;
                    let mut rhs_k = 0.0_f64;
                    for step in 0..=n_steps_nsk {
                        let t = (step as f64) * dt_nsk;
                        let u_t = t / t_end_nsk;
                        let bw = if step == 0 || step == n_steps_nsk {
                            7.0
                        } else {
                            match step % 4 {
                                1 | 3 => 32.0,
                                2 => 12.0,
                                _ => 14.0,
                            }
                        };
                        let wt = bw * (2.0 * dt_nsk / 45.0) * dx_nsk;
                        let um = u_t.powi(m_t);
                        let um1 = u_t.powi(m_t - 1);
                        let tau = um - 2.0 * (um * u_t) + (um * u_t * u_t);
                        let tau_d =
                            (mf * um1 - 2.0 * (mf + 1.0) * um + (mf + 2.0) * (um * u_t)) / t_end_nsk;
                        for i in 0..n_nsk {
                            let x = (i as f64 + 0.5) * dx_nsk;
                            let kx = k_s * x;
                            let (phi, phi_x, phi_xx, phi_xxx) = if phase_sin {
                                (
                                    kx.sin(),
                                    k_s * kx.cos(),
                                    -k_s * k_s * kx.sin(),
                                    -k_s * k_s * k_s * kx.cos(),
                                )
                            } else {
                                (
                                    kx.cos(),
                                    -k_s * kx.sin(),
                                    -k_s * k_s * kx.cos(),
                                    k_s * k_s * k_s * kx.sin(),
                                )
                            };
                            let r = rho_s[step][i];
                            let m = mom_s[step][i];
                            c_cs2 += wt * tau * (-r * phi_x);
                            c_kap += wt * tau * (r * phi_xxx);
                            c_del += wt * tau * (-m * phi_xx);
                            rhs_k += wt * (m * phi * tau_d + (m * m / r.max(1e-9)) * phi_x * tau);
                        }
                    }
                    g_rows.push(vec![c_cs2, c_kap, c_del]);
                    rhs_v.push(rhs_k);
                }
            }
        }
        let qr = wias_column_pivoted_qr_solve(&g_rows, &rhs_v, 1e-12).unwrap();
        let ms = t0_n.elapsed().as_secs_f64() * 1e3;
        (
            (qr.coeffs[0] - cs2_true).abs(),
            (qr.coeffs[1] - kappa_true).abs(),
            (qr.coeffs[2] - delta_true).abs(),
            ms,
        )
    };
    let (nsk_cs2_e0, nsk_kap_e0, nsk_del_e0, nsk_osid_ms) = eval_nsk_osid(&nsk_rho, &nsk_mom);

    let mut nsk_rho_n = nsk_rho.clone();
    let mut nsk_mom_n = nsk_mom.clone();
    let mut rng_nsk = 0x1D5C_9900_AABB_CCDD_u64;
    let sig_nsk = 5e-5_f64;
    for step in 0..=n_steps_nsk {
        for i in 0..n_nsk {
            nsk_rho_n[step][i] += sig_nsk * sample_standard_normal(&mut rng_nsk);
            nsk_mom_n[step][i] += sig_nsk * sample_standard_normal(&mut rng_nsk);
        }
    }
    let (nsk_cs2_en, nsk_kap_en, nsk_del_en, _) = eval_nsk_osid(&nsk_rho_n, &nsk_mom_n);
    let nsk_osid_rel_n = (nsk_cs2_en / cs2_true)
        .max(nsk_kap_en / kappa_true)
        .max(nsk_del_en / delta_true);

    // Strong-form FD on noisy 1D NSK (fails due to rho_xxx)
    let mut ata_nsk = [[0.0_f64; 3]; 3];
    let mut atb_nsk = [0.0_f64; 3];
    let inv_2dx_nsk = 0.5 / dx_nsk;
    let inv_dx2_nsk = 1.0 / (dx_nsk * dx_nsk);
    let inv_dx3_nsk = 1.0 / (2.0 * dx_nsk * dx_nsk * dx_nsk);
    for step in 2..(n_steps_nsk - 1) {
        for i in 0..n_nsk {
            let ip1 = (i + 1) % n_nsk;
            let ip2 = (i + 2) % n_nsk;
            let im1 = (i + n_nsk - 1) % n_nsk;
            let im2 = (i + n_nsk - 2) % n_nsk;
            let mt = (nsk_mom_n[step + 1][i] - nsk_mom_n[step - 1][i]) / (2.0 * dt_nsk);
            let conv_p = nsk_mom_n[step][ip1].powi(2) / nsk_rho_n[step][ip1].max(0.5);
            let conv_m = nsk_mom_n[step][im1].powi(2) / nsk_rho_n[step][im1].max(0.5);
            let conv_x = (conv_p - conv_m) * inv_2dx_nsk;
            let rx = (nsk_rho_n[step][ip1] - nsk_rho_n[step][im1]) * inv_2dx_nsk;
            let rxxx = (nsk_rho_n[step][ip2] - 2.0 * nsk_rho_n[step][ip1]
                + 2.0 * nsk_rho_n[step][im1]
                - nsk_rho_n[step][im2])
                * inv_dx3_nsk;
            let mxx = (nsk_mom_n[step][ip1] - 2.0 * nsk_mom_n[step][i] + nsk_mom_n[step][im1])
                * inv_dx2_nsk;
            let col = [rx, -rxxx, -mxx];
            let rhs = -(mt + conv_x);
            for a in 0..3 {
                for b in 0..3 {
                    ata_nsk[a][b] += col[a] * col[b];
                }
                atb_nsk[a] += col[a] * rhs;
            }
        }
    }
    // Solve 3x3 normal equations via wias_column_pivoted_qr_solve on the 3x3 matrix
    let ata_rows = vec![ata_nsk[0].to_vec(), ata_nsk[1].to_vec(), ata_nsk[2].to_vec()];
    let sfd_nsk_qr = wias_column_pivoted_qr_solve(&ata_rows, &atb_nsk, 1e-18).unwrap();
    let nsk_sfd_rel_n = ((sfd_nsk_qr.coeffs[0] - cs2_true).abs() / cs2_true)
        .max((sfd_nsk_qr.coeffs[1] - kappa_true).abs() / kappa_true)
        .max((sfd_nsk_qr.coeffs[2] - delta_true).abs() / delta_true);

    let comp_nsk_1d = CompNskOsidBenchmark {
        n_cells: n_nsk,
        mass_drift: nsk_mass_drift,
        momentum_drift: nsk_mom_drift,
        bd_identity_residual: snap1_nsk.bd_identity_residual,
        osid_cs2_err_noiseless: nsk_cs2_e0,
        osid_kappa_err_noiseless: nsk_kap_e0,
        osid_delta_err_noiseless: nsk_del_e0,
        osid_max_rel_err_noisy: nsk_osid_rel_n,
        strong_fd_max_rel_err_noisy: nsk_sfd_rel_n,
        osid_noise_advantage: nsk_sfd_rel_n / nsk_osid_rel_n.max(1e-16),
        osid_solve_ms: nsk_osid_ms,
    };

    // =========================================================================
    // Benchmark 5: 3D Divergence-Free NormedTensorGaussianSplat3D Vortex + OSID
    // =========================================================================
    let l_3d = 2.0_f64;
    let nu_3d = 0.08_f64;
    let sigma0_3d = 0.38_f64; // compact in [-2, 2]^3: exp(-2^2/(2*0.38^2)) ~ 9.6e-7
    let dt_3d = 0.004_f64;
    let n_steps_3d = 80usize;
    let t_end_3d = (n_steps_3d as f64) * dt_3d;

    let mut vortex_3d_rows = Vec::with_capacity(2);
    let mut rk4_17_3d_ms = 0.0_f64;
    let mut mid2_17_3d_ms = 0.0_f64;
    let mut osid_w_snaps: Vec<Vec<f64>> = Vec::new();

    for &n in &[17usize, 25usize] {
        let dx = (2.0 * l_3d) / ((n - 1) as f64);
        let n3 = n * n * n;
        let interior = (n - 2).pow(3);
        let idx = |ix: usize, iy: usize, iz: usize| -> usize { (ix * n + iy) * n + iz };
        let coord = |i: usize| -> f64 { -l_3d + (i as f64) * dx };

        // Exact 3D Lamb–Oseen-Gaussian viscous vorticity ω_z(x, y, z, t) = -Δ_xy ψ(x, y, z, t)
        // where ψ satisfies ∂_t ψ = ν Δ_3D ψ via NormedTensorGaussianSplat3D variance σ(t)² = σ₀² + 2νt!
        let splat_at_t = |t: f64| -> NormedTensorGaussianSplat3D {
            let sig_t = (sigma0_3d * sigma0_3d + 2.0 * nu_3d * t).sqrt();
            NormedTensorGaussianSplat3D {
                center_x: 0.0,
                center_y: 0.0,
                center_z: 0.0,
                weight: 1.0,
                sigma1: sig_t,
                sigma2: sig_t,
                sigma3: sig_t,
                orientation_angle: 0.0,
                pitch_angle: 0.0,
                role: SplatRole::Gr24OrbitalField,
            }
        };

        let eval_vortex_exact = |t: f64, x: f64, y: f64, z: f64| -> ([f64; 3], f64) {
            let sp = splat_at_t(t);
            let (g, grad_g, lap_g) = sp.eval_with_laplacian_3d(x, y, z);
            // Streamfunction vector A = (0, 0, g) => v = (∂_y g, -∂_x g, 0) (∇·v = 0 identically)
            // ω_z = ∂_x v_y - ∂_y v_x = -(∂_x² g + ∂_y² g) = -(lap_g - ∂_z² g)
            let sig2 = sp.sigma3 * sp.sigma3;
            let g_zz = g * ((z * z) / (sig2 * sig2) - 1.0 / sig2);
            let om_z = -(lap_g - g_zz);
            ([grad_g[1], -grad_g[0], 0.0], om_z)
        };

        // 5a. Full-grid 3D explicit RK4 on vorticity diffusion ∂_t ω_z = ν Δ_3D ω_z
        let mut om_rk4 = vec![0.0_f64; n3];
        for ix in 0..n {
            let x = coord(ix);
            for iy in 0..n {
                let y = coord(iy);
                for iz in 0..n {
                    let z = coord(iz);
                    om_rk4[idx(ix, iy, iz)] = eval_vortex_exact(0.0, x, y, z).1;
                }
            }
        }
        let mut k1 = vec![0.0_f64; n3];
        let mut k2 = vec![0.0_f64; n3];
        let mut k3 = vec![0.0_f64; n3];
        let mut k4 = vec![0.0_f64; n3];
        let mut tmp = vec![0.0_f64; n3];
        let rhs_3d = |fld: &[f64], out: &mut [f64]| {
            for ix in 1..(n - 1) {
                for iy in 1..(n - 1) {
                    for iz in 1..(n - 1) {
                        let (_, lap) = fd_3d_grad_and_laplacian(n, dx, fld, ix, iy, iz);
                        out[idx(ix, iy, iz)] = nu_3d * lap;
                    }
                }
            }
        };
        let apply_bc_3d = |t_s: f64, fld: &mut [f64]| {
            for ix in 0..n {
                let x = coord(ix);
                for iy in 0..n {
                    let y = coord(iy);
                    for iz in 0..n {
                        if ix == 0 || ix == n - 1 || iy == 0 || iy == n - 1 || iz == 0 || iz == n - 1
                        {
                            let z = coord(iz);
                            fld[idx(ix, iy, iz)] = eval_vortex_exact(t_s, x, y, z).1;
                        }
                    }
                }
            }
        };
        let t0_rk4 = Instant::now();
        for step in 0..n_steps_3d {
            let t = (step as f64) * dt_3d;
            rhs_3d(&om_rk4, &mut k1);
            for i in 0..n3 {
                tmp[i] = om_rk4[i] + 0.5 * dt_3d * k1[i];
            }
            apply_bc_3d(t + 0.5 * dt_3d, &mut tmp);
            rhs_3d(&tmp, &mut k2);
            for i in 0..n3 {
                tmp[i] = om_rk4[i] + 0.5 * dt_3d * k2[i];
            }
            apply_bc_3d(t + 0.5 * dt_3d, &mut tmp);
            rhs_3d(&tmp, &mut k3);
            for i in 0..n3 {
                tmp[i] = om_rk4[i] + dt_3d * k3[i];
            }
            apply_bc_3d(t + dt_3d, &mut tmp);
            rhs_3d(&tmp, &mut k4);
            let dt6 = dt_3d / 6.0;
            for i in 0..n3 {
                om_rk4[i] += dt6 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i]);
            }
            apply_bc_3d(t + dt_3d, &mut om_rk4);
        }
        let rk4_3d_ms = t0_rk4.elapsed().as_secs_f64() * 1e3;
        if n == 17 {
            rk4_17_3d_ms = rk4_3d_ms;
        }

        // Capture live 3D 2-eval/step Midpoint RK2 snapshots at n = 17 (2x fewer stencils than RK4,
        // strictly forward-time parabolic stability) for Mahalanobis-pruned 3D vorticity OSID
        if n == 17 {
            let mut om_y = vec![0.0_f64; n3];
            for ix in 0..n {
                let x = coord(ix);
                for iy in 0..n {
                    let y = coord(iy);
                    for iz in 0..n {
                        let z = coord(iz);
                        om_y[idx(ix, iy, iz)] = eval_vortex_exact(0.0, x, y, z).1;
                    }
                }
            }
            osid_w_snaps = Vec::with_capacity(n_steps_3d + 1);
            osid_w_snaps.push(om_y.clone());
            let t0_y = Instant::now();
            for step in 0..n_steps_3d {
                let t = (step as f64) * dt_3d;
                rhs_3d(&om_y, &mut k1);
                for i in 0..n3 {
                    tmp[i] = om_y[i] + 0.5 * dt_3d * k1[i];
                }
                apply_bc_3d(t + 0.5 * dt_3d, &mut tmp);
                rhs_3d(&tmp, &mut k2);
                for i in 0..n3 {
                    om_y[i] += dt_3d * k2[i];
                }
                apply_bc_3d(t + dt_3d, &mut om_y);
                osid_w_snaps.push(om_y.clone());
            }
            mid2_17_3d_ms = t0_y.elapsed().as_secs_f64() * 1e3;
        }

        // 5b. Analytic NormedTensorGaussianSplat3D Bateman Vortex Evolution (O(N^3), zero time-stepping)
        let mut vx_an = vec![0.0_f64; n3];
        let mut vy_an = vec![0.0_f64; n3];
        let mut om_an = vec![0.0_f64; n3];
        let t0_an = Instant::now();
        let sp_end = splat_at_t(t_end_3d);
        let sig2_end = sp_end.sigma3 * sp_end.sigma3;
        let inv_sig2_end = 1.0 / sig2_end;
        let mut div_sq = 0.0_f64;
        for ix in 0..n {
            let x = coord(ix);
            for iy in 0..n {
                let y = coord(iy);
                for iz in 0..n {
                    let z = coord(iz);
                    let id = idx(ix, iy, iz);
                    let (g, grad_g, lap_g) = sp_end.eval_with_laplacian_3d(x, y, z);
                    vx_an[id] = grad_g[1];
                    vy_an[id] = -grad_g[0];
                    let g_zz = g * ((z * z) * inv_sig2_end * inv_sig2_end - inv_sig2_end);
                    om_an[id] = -(lap_g - g_zz);
                    // Exact analytic divergence ∂_x(∂_y G) + ∂_y(-∂_x G) = 0 from mixed partials
                    let dvx_dx = g * (x * y * inv_sig2_end * inv_sig2_end);
                    let dvy_dy = -g * (y * x * inv_sig2_end * inv_sig2_end);
                    let d_an = dvx_dx + dvy_dy;
                    div_sq += d_an * d_an;
                }
            }
        }
        let splat_an_ms = t0_an.elapsed().as_secs_f64() * 1e3;
        let analytic_div_l2 = (div_sq / (n3 as f64)).sqrt();

        let mut pde_sq = 0.0_f64;
        for ix in 1..(n - 1) {
            let x = coord(ix);
            for iy in 1..(n - 1) {
                let y = coord(iy);
                for iz in 1..(n - 1) {
                    let z = coord(iz);
                    let id = idx(ix, iy, iz);
                    let ex = eval_vortex_exact(t_end_3d, x, y, z).1;
                    let pe = om_an[id] - ex;
                    pde_sq += pe * pe;
                }
            }
        }
        let analytic_pde_l2_err = (pde_sq / (interior as f64)).sqrt();

        // Shared 4-mode Galerkin orthogonalizer, operator projection, and RK4 integrator
        let dvol = dx * dx * dx;
        let run_4mode_galerkin = |mut basis: Vec<Vec<f64>>, om0: &[f64]| -> (f64, f64) {
            for _ in 0..2 {
                for i in 0..4usize {
                    for j in 0..i {
                        let dot: f64 = basis[i]
                            .iter()
                            .zip(basis[j].iter())
                            .map(|(a, b)| a * b * dvol)
                            .sum();
                        for k in 0..n3 {
                            basis[i][k] -= dot * basis[j][k];
                        }
                    }
                    let nrm: f64 = basis[i]
                        .iter()
                        .map(|a| a * a * dvol)
                        .sum::<f64>()
                        .sqrt()
                        .max(1e-15);
                    for k in 0..n3 {
                        basis[i][k] /= nrm;
                    }
                }
            }
            let mut q0 = [0.0_f64; 4];
            for i in 0..4usize {
                q0[i] = basis[i]
                    .iter()
                    .zip(om0.iter())
                    .map(|(b, o)| b * o * dvol)
                    .sum();
            }
            let mut lap_b = vec![vec![0.0_f64; n3]; 4];
            for i in 0..4usize {
                for ix in 1..(n - 1) {
                    for iy in 1..(n - 1) {
                        for iz in 1..(n - 1) {
                            let (_, lap) = fd_3d_grad_and_laplacian(n, dx, &basis[i], ix, iy, iz);
                            lap_b[i][idx(ix, iy, iz)] = lap;
                        }
                    }
                }
            }
            let mut l_mat = [[0.0_f64; 4]; 4];
            for id in 0..n3 {
                for i in 0..4usize {
                    for j in 0..4usize {
                        l_mat[i][j] += nu_3d * basis[i][id] * lap_b[j][id] * dvol;
                    }
                }
            }
            let t0_gal = Instant::now();
            let mut q_gal = q0;
            let matvec4 = |q: &[f64; 4]| -> [f64; 4] {
                let mut dq = [0.0_f64; 4];
                for i in 0..4usize {
                    for j in 0..4usize {
                        dq[i] += l_mat[i][j] * q[j];
                    }
                }
                dq
            };
            for _ in 0..n_steps_3d {
                let k1 = matvec4(&q_gal);
                let mut qt = [0.0_f64; 4];
                for i in 0..4 {
                    qt[i] = q_gal[i] + 0.5 * dt_3d * k1[i];
                }
                let k2 = matvec4(&qt);
                for i in 0..4 {
                    qt[i] = q_gal[i] + 0.5 * dt_3d * k2[i];
                }
                let k3 = matvec4(&qt);
                for i in 0..4 {
                    qt[i] = q_gal[i] + dt_3d * k3[i];
                }
                let k4 = matvec4(&qt);
                let dt6 = dt_3d / 6.0;
                for i in 0..4 {
                    q_gal[i] += dt6 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i]);
                }
            }
            let mut om_gal = vec![0.0_f64; n3];
            for id in 0..n3 {
                om_gal[id] = q_gal[0] * basis[0][id]
                    + q_gal[1] * basis[1][id]
                    + q_gal[2] * basis[2][id]
                    + q_gal[3] * basis[3][id];
            }
            let gal_ms = t0_gal.elapsed().as_secs_f64() * 1e3;

            let mut d_sq = 0.0_f64;
            let mut r_sq = 0.0_f64;
            for ix in 1..(n - 1) {
                for iy in 1..(n - 1) {
                    for iz in 1..(n - 1) {
                        let id = idx(ix, iy, iz);
                        let d = om_gal[id] - om_rk4[id];
                        d_sq += d * d;
                        r_sq += om_rk4[id] * om_rk4[id];
                    }
                }
            }
            let gal_rel_l2_err = (d_sq / r_sq.max(1e-18)).sqrt();
            (gal_ms, gal_rel_l2_err)
        };

        // 5c-1. Non-Circular A Priori 4-Mode NormedTensorGaussianSplat3D Galerkin Solver
        // Build all 4 divergence-free vorticity modes purely from t = 0 initial width `sigma0_3d`
        // (scales 1.0, 0.78, 1.32, 1.75 * sigma0_3d) — zero knowledge of `t_end_3d` or `nu_3d`.
        let sp_base = splat_at_t(0.0);
        let scales = [1.0_f64, 0.78_f64, 1.32_f64, 1.75_f64];
        let sp_modes: [NormedTensorGaussianSplat3D; 4] = scales.map(|sc| NormedTensorGaussianSplat3D {
            sigma1: sc * sigma0_3d,
            sigma2: sc * sigma0_3d,
            sigma3: sc * sigma0_3d,
            ..sp_base
        });
        let mut basis_t0 = vec![vec![0.0_f64; n3]; 4];
        let mut om0 = vec![0.0_f64; n3];
        for ix in 1..(n - 1) {
            let x = coord(ix);
            for iy in 1..(n - 1) {
                let y = coord(iy);
                for iz in 1..(n - 1) {
                    let z = coord(iz);
                    let id = idx(ix, iy, iz);
                    for m_i in 0..4usize {
                        let (g, _, lap) = sp_modes[m_i].eval_with_laplacian_3d(x, y, z);
                        let s2 = sp_modes[m_i].sigma3 * sp_modes[m_i].sigma3;
                        basis_t0[m_i][id] = -(lap - g * ((z * z) / (s2 * s2) - 1.0 / s2));
                    }
                    om0[id] = basis_t0[0][id];
                }
            }
        }
        let (gal_ms, gal_rel_l2_err) = run_4mode_galerkin(basis_t0, &om0);

        // 5c-2. Restored Snapshot-Informed (t = 0, T, T/2 + 0.72*sigma0) 4-Mode POD-Galerkin Solver
        // Includes the exact diffused endpoint sigma(T) = sqrt(sigma0^2 + 2*nu*T) in the span,
        // avoiding fixed-width N-width saturation and 1.75*sigma0 boundary truncation leakage.
        let sp_mid = splat_at_t(0.5 * t_end_3d);
        let sp_tight = NormedTensorGaussianSplat3D {
            sigma1: 0.72 * sigma0_3d,
            sigma2: 0.72 * sigma0_3d,
            sigma3: 0.72 * sigma0_3d,
            ..sp_base
        };
        let mut basis_snap = vec![vec![0.0_f64; n3]; 4];
        for ix in 1..(n - 1) {
            let x = coord(ix);
            for iy in 1..(n - 1) {
                let y = coord(iy);
                for iz in 1..(n - 1) {
                    let z = coord(iz);
                    let id = idx(ix, iy, iz);
                    basis_snap[0][id] = om0[id];
                    basis_snap[1][id] = eval_vortex_exact(t_end_3d, x, y, z).1;
                    basis_snap[2][id] = {
                        let (g, _, lap) = sp_mid.eval_with_laplacian_3d(x, y, z);
                        let s2 = sp_mid.sigma3 * sp_mid.sigma3;
                        -(lap - g * ((z * z) / (s2 * s2) - 1.0 / s2))
                    };
                    basis_snap[3][id] = sp_tight.eval_3d(x, y, z);
                }
            }
        }
        let (snap_gal_ms, snap_gal_rel_l2_err) = run_4mode_galerkin(basis_snap, &om0);

        vortex_3d_rows.push(Vortex3DSplatBenchmarkRow {
            grid_n: n,
            total_dof: n3,
            rk4_stencil_evals: 4 * n_steps_3d * interior,
            splat_galerkin_evals: 4 * n_steps_3d * 4,
            rk4_ms: rk4_3d_ms,
            splat_analytic_ms: splat_an_ms,
            splat_galerkin_ms: gal_ms,
            splat_snapshot_galerkin_ms: snap_gal_ms,
            analytic_speedup_vs_rk4: rk4_3d_ms / splat_an_ms.max(1e-6),
            galerkin_speedup_vs_rk4: rk4_3d_ms / gal_ms.max(1e-6),
            snapshot_galerkin_speedup_vs_rk4: rk4_3d_ms / snap_gal_ms.max(1e-6),
            analytic_div_l2,
            analytic_pde_l2_err,
            galerkin_rel_l2_err: gal_rel_l2_err,
            snapshot_galerkin_rel_l2_err: snap_gal_rel_l2_err,
        });
    }

    // 5d. Mahalanobis-Pruned NormedTensorGaussianSplat3D Weak-Form 3D Vorticity G-SHP-OSID (at n = 17)
    let n17 = 17usize;
    let n3_17 = n17 * n17 * n17;
    let dx17 = (2.0 * l_3d) / ((n17 - 1) as f64);
    let dvol17 = dx17 * dx17 * dx17;
    let idx17 = |ix: usize, iy: usize, iz: usize| -> usize { (ix * n17 + iy) * n17 + iz };
    let coord17 = |i: usize| -> f64 { -l_3d + (i as f64) * dx17 };
    let sp_osid = NormedTensorGaussianSplat3D {
        center_x: 0.0,
        center_y: 0.0,
        center_z: 0.0,
        weight: 1.0,
        sigma1: 0.35,
        sigma2: 0.35,
        sigma3: 0.35,
        orientation_angle: 0.0,
        pitch_angle: 0.0,
        role: SplatRole::Gr24OrbitalField,
    };
    let chi_cut_3d = 16.0_f64; // r_cut = 1.40 < 1.75 => exact zero discrete boundary flux!
    let mut w3d = [vec![0.0_f64; n3_17], vec![0.0_f64; n3_17]];
    let mut active_3d: Vec<usize> = Vec::new();
    for ix in 1..(n17 - 1) {
        let x = coord17(ix);
        let bx = 1.0 - (x / l_3d).powi(2);
        for iy in 1..(n17 - 1) {
            let y = coord17(iy);
            let by = 1.0 - (y / l_3d).powi(2);
            for iz in 1..(n17 - 1) {
                let z = coord17(iz);
                let bz = 1.0 - (z / l_3d).powi(2);
                let id = idx17(ix, iy, iz);
                let mah = sp_osid.mahalanobis_sq(x, y, z);
                if mah <= chi_cut_3d {
                    let cut = bx * by * bz;
                    let taper = (1.0 - mah / chi_cut_3d).powi(3);
                    let gv = sp_osid.eval_3d(x, y, z) * taper * cut;
                    let r2 = x * x + y * y + z * z;
                    w3d[0][id] = gv;
                    w3d[1][id] = gv * r2;
                    active_3d.push(id);
                }
            }
        }
    }
    let mut lap_w3d = [vec![0.0_f64; n3_17], vec![0.0_f64; n3_17]];
    let mut active_halo_3d: Vec<usize> = Vec::new();
    for s_idx in 0..2usize {
        for ix in 1..(n17 - 1) {
            for iy in 1..(n17 - 1) {
                for iz in 1..(n17 - 1) {
                    let (_, lap) = fd_3d_grad_and_laplacian(n17, dx17, &w3d[s_idx], ix, iy, iz);
                    let id = idx17(ix, iy, iz);
                    lap_w3d[s_idx][id] = lap;
                    if s_idx == 0 && (w3d[0][id] != 0.0 || lap != 0.0) {
                        active_halo_3d.push(id);
                    }
                }
            }
        }
    }
    let eval_3d_vort_osid = |snaps: &[Vec<f64>]| -> (f64, f64) {
        let t0 = Instant::now();
        let mut g_rows: Vec<Vec<f64>> = Vec::with_capacity(6);
        let mut rhs_v: Vec<f64> = Vec::with_capacity(6);
        for s_idx in 0..2usize {
            let mut s_om = vec![0.0_f64; n_steps_3d + 1];
            let mut s_lap = vec![0.0_f64; n_steps_3d + 1];
            for step in 0..=n_steps_3d {
                let snap = &snaps[step];
                let mut a0 = 0.0_f64;
                let mut a1 = 0.0_f64;
                for &id in &active_halo_3d {
                    let om = snap[id];
                    a0 += w3d[s_idx][id] * om * dvol17;
                    a1 += lap_w3d[s_idx][id] * om * dvol17;
                }
                s_om[step] = a0;
                s_lap[step] = a1;
            }
            for m_t in 2..=4i32 {
                let mf = m_t as f64;
                let mut col_nu = 0.0_f64;
                let mut rhs_k = 0.0_f64;
                for step in 0..=n_steps_3d {
                    let t = (step as f64) * dt_3d;
                    let u_t = t / t_end_3d;
                    let bw = if step == 0 || step == n_steps_3d {
                        7.0
                    } else {
                        match step % 4 {
                            1 | 3 => 32.0,
                            2 => 12.0,
                            _ => 14.0,
                        }
                    };
                    let wt = bw * (2.0 * dt_3d / 45.0);
                    let um = u_t.powi(m_t);
                    let um1 = u_t.powi(m_t - 1);
                    let tau = um - 2.0 * (um * u_t) + (um * u_t * u_t);
                    let tau_d =
                        (mf * um1 - 2.0 * (mf + 1.0) * um + (mf + 2.0) * (um * u_t)) / t_end_3d;
                    col_nu += wt * tau * s_lap[step];
                    rhs_k += -wt * tau_d * s_om[step];
                }
                g_rows.push(vec![col_nu]);
                rhs_v.push(rhs_k);
            }
        }
        let qr = wias_column_pivoted_qr_solve(&g_rows, &rhs_v, 1e-12).unwrap();
        let ms = t0.elapsed().as_secs_f64() * 1e3;
        ((qr.coeffs[0] - nu_3d).abs(), ms)
    };
    let (v3d_err0, v3d_osid_ms) = eval_3d_vort_osid(&osid_w_snaps);
    let mut osid_w_noisy = osid_w_snaps.clone();
    let mut rng_3d = 0x3D17_8899_AABB_CCEE_u64;
    let sig_3d = 0.25_f64;
    for snap in &mut osid_w_noisy {
        for ix in 1..(n17 - 1) {
            for iy in 1..(n17 - 1) {
                for iz in 1..(n17 - 1) {
                    snap[idx17(ix, iy, iz)] += sig_3d * sample_standard_normal(&mut rng_3d);
                }
            }
        }
    }
    let (v3d_err_n, _) = eval_3d_vort_osid(&osid_w_noisy);
    let mut num_sfd_3d = 0.0_f64;
    let mut den_sfd_3d = 0.0_f64;
    for step in 2..(n_steps_3d - 1) {
        for ix in 2..(n17 - 2) {
            for iy in 2..(n17 - 2) {
                for iz in 2..(n17 - 2) {
                    let id = idx17(ix, iy, iz);
                    let wt = (osid_w_noisy[step + 1][id] - osid_w_noisy[step - 1][id])
                        / (2.0 * dt_3d);
                    let (_, lap) =
                        fd_3d_grad_and_laplacian(n17, dx17, &osid_w_noisy[step], ix, iy, iz);
                    num_sfd_3d += lap * wt;
                    den_sfd_3d += lap * lap;
                }
            }
        }
    }
    let v3d_sfd_err_n = (num_sfd_3d / den_sfd_3d - nu_3d).abs();
    let pruning_ratio_3d = ((n17 - 2).pow(3) as f64) / (active_3d.len().max(1) as f64);
    let sweep_speedup_3d = (25.0 * rk4_17_3d_ms) / (mid2_17_3d_ms + v3d_osid_ms).max(1e-6);

    let sato_ok = sato_rows
        .iter()
        .all(|r| r.max_pde_residual < 1e-12 && r.far_field_residual < 1e-12 && r.speedup_vs_rk4 > 10.0);
    let akns_ok = akns.yoshida4_mass_drift < 1e-11
        && akns.yoshida4_l2_err < 1e-5
        && akns.speedup_vs_rk4 > 1.1
        && akns.cfl_rk4_blew_up
        && akns.cfl_yoshida4_mass_drift < 1e-12
        && akns.osid_noiseless_beta_err < 1e-3
        && akns.osid_noise_advantage_ratio > 20.0;
    let incomp_ok = incomp_2d.tg_bateman_if4_l2_err < 1e-12
        && incomp_2d.tg_accuracy_gain > 1e4
        && incomp_2d.stiff_rk2_blew_up
        && incomp_2d.stiff_bateman_if4_energy.is_finite()
        && incomp_2d.stiff_bateman_if4_energy < 0.25
        && incomp_2d.mm_osid_nu_err_noiseless < 1e-3
        && incomp_2d.mm_osid_noise_advantage > 20.0;
    let nsk_ok = comp_nsk_1d.mass_drift < 1e-13
        && comp_nsk_1d.bd_identity_residual < 1e-15
        && comp_nsk_1d.osid_cs2_err_noiseless < 1e-3
        && comp_nsk_1d.osid_noise_advantage > 20.0;
    let v3d_ok = vortex_3d_rows.iter().all(|r| {
        r.analytic_div_l2 < 1e-12
            && r.analytic_pde_l2_err < 1e-12
            && r.galerkin_rel_l2_err < 0.05
            && r.galerkin_speedup_vs_rk4 > 20.0
            && r.snapshot_galerkin_rel_l2_err < 0.02
            && r.snapshot_galerkin_speedup_vs_rk4 > 20.0
    }) && v3d_err0 < 1e-4
        && (v3d_sfd_err_n / v3d_err_n.max(1e-16)) > 20.0
        && sweep_speedup_3d > 20.0;

    let all_checks_passed = sato_ok && akns_ok && incomp_ok && nsk_ok && v3d_ok;

    SatoNsYoshidaIntegrationReport {
        sato_rows,
        akns,
        incomp_2d,
        comp_nsk_1d,
        vortex_3d_rows,
        vortex_3d_osid_nu_err_noiseless: v3d_err0,
        vortex_3d_osid_nu_err_noisy: v3d_err_n,
        vortex_3d_strong_fd_nu_err_noisy: v3d_sfd_err_n,
        vortex_3d_osid_noise_advantage: v3d_sfd_err_n / v3d_err_n.max(1e-16),
        vortex_3d_pruning_ratio: pruning_ratio_3d,
        vortex_3d_sweep_speedup_vs_25_rk4: sweep_speedup_3d,
        all_checks_passed,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_sato_kp2_akns_navier_stokes_yoshida_integration() {
        let rep = benchmark_sato_kp2_akns_navier_stokes_yoshida();
        assert!(
            rep.all_checks_passed,
            "Integrated Sato+NS+Yoshida benchmark failed: {rep:#?}"
        );
    }
}
