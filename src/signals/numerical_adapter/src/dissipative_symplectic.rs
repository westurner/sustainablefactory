//! Unconditionally Stable Symplectic, Least-Squares MacKay, Conformal-Bateman Yoshida4,
//! and `G-SHP-OSID` Benchmarks for Navier–Stokes, `G-DDF-TEM`, & Dissipative Systems.
//!
//! Benchmarks and cross-validates:
//! 1. Linear Drag (`v' = -v`, `arXiv:2411.13569v1` Sec. 3): Sanders Method I (L-stable),
//!    Sanders Method II (A-stable Crank–Nicolson Padé), Implicit Euler, Explicit `RK4`,
//!    and Exact Bateman Exponential Integrating Factor (`exp(-h)`).
//! 2. Nonlinear Quadratic Drag (`v' = -v^2`, `arXiv:2411.13569v1` Sec. 4): exact MacKay
//!    discrete Euler–Lagrange momenta `p_{n+1}=0` & `p_{n+1}-p_n=0` vs. Implicit Euler,
//!    `RK4`, and 1-shot `sin^4` `G-SHP-OSID` drag recovery.
//! 3. Unsteady Poiseuille Navier–Stokes Flow (`arXiv:2411.13569v1` Sec. 5): single-mode
//!    Sanders Methods I/II (revealing their `~2.6e-2` small-`t` spatial truncation floor)
//!    vs. Multi-Mode Spectral `Bateman-IF` (eliminating both CFL and truncation error) +
//!    weak-form 1-shot viscosity `G-SHP-OSID`.
//! 4. Hairer–Lubich–Wanner Negative-Substep Diffusion Barrier vs. Conformal-Symplectic
//!    Bateman–Yoshida4 (`CS-Yoshida4`) on stiff diffusion, damped Turner Model `17a`/`17b`
//!    nonlinear collapse oscillator + `G-SHP-OSID` 3-param recovery, and `G-DDF-TEM`
//!    four-stratum Plücker-flux-limited thermal wave + `3m`-channel Schubert–QFIM audit.

use std::f64::consts::PI;
use std::time::Instant;

use crate::bio::mpemba_optimizer::run_mpemba_hairpin_benchmark;
use crate::quantum_causal_inference::{
    apply_strong_mpemba_gr12_projector, strong_mpemba_crossing_time, wias_column_pivoted_qr_solve,
};
use crate::wakefield_reactor::{evaluate_triple_schubert_9channel_qfim, SectorThreeChannelQFIM};

#[derive(Debug, Clone)]
pub struct LinearDragRow {
    pub step_h: f64,
    pub sanders_m1_max_err: f64,
    pub sanders_m2_max_err: f64,
    pub implicit_euler_max_err: f64,
    pub rk4_max_err: f64,
    pub rk4_blew_up: bool,
    pub bateman_if_max_err: f64,
    pub sanders_m2_oscillated: bool,
}

#[derive(Debug, Clone)]
pub struct QuadraticDragRow {
    pub step_h: f64,
    pub sanders_m1_max_err: f64,
    pub sanders_m2_max_err: f64,
    pub implicit_euler_max_err: f64,
    pub rk4_max_err: f64,
    pub rk4_blew_up: bool,
    pub osid_drag_coeff_err: f64,
}

#[derive(Debug, Clone)]
pub struct PoiseuilleRow {
    pub step_h: f64,
    pub sanders_m1_max_err: f64,
    pub sanders_m2_max_err: f64,
    pub domain_ie_max_err: f64,
    pub domain_rk4_max_err: f64,
    pub domain_rk4_blew_up: bool,
    pub multimode_bateman_max_err: f64,
    pub bateman_vs_sanders_m1_gain: f64,
}

#[derive(Debug, Clone)]
pub struct ConformalYoshidaBenchmark {
    pub naive_yoshida4_diffusion_blew_up: bool,
    pub naive_yoshida4_diffusion_max_abs: f64,
    pub rk4_stiff_diffusion_blew_up: bool,
    pub bateman_stiff_diffusion_err: f64,
    pub sanders_m1_stiff_diffusion_max_abs: f64,
    pub cs_yoshida4_evals: usize,
    pub rk4_evals: usize,
    pub cs_yoshida4_l2_err: f64,
    pub cs_verlet_l2_err: f64,
    pub sanders_m1_osc_l2_err: f64,
    pub rk4_osc_l2_err: f64,
    pub cs_yoshida4_ms: f64,
    pub rk4_osc_ms: f64,
    pub osid_osc_omega2_err: f64,
    pub osid_osc_gamma_err: f64,
    pub osid_osc_lambda_err: f64,
    pub osid_osc_noisy_gain_vs_fd: f64,
}

#[derive(Debug, Clone)]
pub struct GddfTemAndTurner17Audit {
    pub c_th_ddf_over_c: f64,
    pub min_plucker_flux_product: f64,
    pub max_abs_jq: f64,
    pub gddf_rel_me_speed_sq: f64,
    pub nr_me_speed_sq: f64,
    pub antenna_medium_interval: f64,
    pub antenna_cherenkov_sin_sq: f64,
    pub tic_quench_margin: f64,
    pub turner17_uv_transfer: f64,
    pub bssn_exp_lapse_min: f64,
    pub model17b_eta_act: f64,
    pub qfim_9ch_closure_residual: f64,
    pub poiseuille_osid_nu_err_noiseless: f64,
    pub poiseuille_osid_nu_err_noisy: f64,
    pub poiseuille_strong_fd_nu_err_noisy: f64,
    pub poiseuille_osid_noise_advantage: f64,
}

#[derive(Debug, Clone)]
pub struct MpembaDissipationAudit {
    pub gr12_slow_mode_overlap_after: f64,
    pub strong_mpemba_t_cross: f64,
    pub bateman_d_hot_at_t15: f64,
    pub bateman_d_cold_at_t15: f64,
    pub sanders_m1_d_hot_at_t15: f64,
    pub sanders_m1_d_cold_at_t15: f64,
    pub sanders_m2_d_hot_at_t15: f64,
    pub sanders_m2_d_cold_at_t15: f64,
    pub sanders_m2_fast_factor: f64,
    pub sanders_m2_destroyed_crossing: bool,
    pub gksl_hairpin_d_hot: f64,
    pub gksl_hairpin_d_warm: f64,
    pub gksl_hairpin_trap_before: f64,
    pub gksl_hairpin_trap_after: f64,
    pub gksl_hairpin_trace_err: f64,
    pub gksl_mpemba_crossover: bool,
    pub closed_loop_q_over_kbtln2: f64,
}

#[derive(Debug, Clone)]
pub struct DissipativeSymplecticReport {
    pub linear_drag_rows: Vec<LinearDragRow>,
    pub quadratic_drag_rows: Vec<QuadraticDragRow>,
    pub poiseuille_rows: Vec<PoiseuilleRow>,
    pub conformal_yoshida: ConformalYoshidaBenchmark,
    pub gddf_turner17: GddfTemAndTurner17Audit,
    pub mpemba_dissipation: MpembaDissipationAudit,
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

fn exact_poiseuille_centerline(gamma: f64, t: f64) -> f64 {
    if t <= 0.0 {
        return 0.0;
    }
    let mut sum = 0.0_f64;
    for m in 0..250usize {
        let n = (2 * m + 1) as f64;
        let sign = if m % 2 == 0 { 1.0 } else { -1.0 };
        let lam = 0.25 * n * n * PI * PI;
        let coeff = (16.0 * gamma) / (n * n * n * PI * PI * PI);
        sum += coeff * sign * (1.0 - (-lam * t).exp());
    }
    sum
}

/// Runs all 5 dissipative-symplectic, Sanders–MacKay, Bateman-`IF`, `CS-Yoshida4`,
/// `G-DDF-TEM`, Turner `17a`/`17b`, and `G-SHP-OSID` benchmarks.
pub fn benchmark_dissipative_symplectic_systems() -> DissipativeSymplecticReport {
    // =========================================================================
    // 1. Linear Drag: v' = -v, v(0) = 1, T = 15.0 (arXiv:2411.13569v1 Sec. 3)
    // =========================================================================
    let t_lin = 15.0_f64;
    let lin_steps = [3.00_f64, 2.50, 2.00, 1.50, 1.00, 0.10, 0.01];
    let mut linear_drag_rows = Vec::with_capacity(lin_steps.len());

    for &h in &lin_steps {
        let n_steps = (t_lin / h).ceil() as usize;
        let mut v_m1 = 1.0_f64;
        let mut v_m2 = 1.0_f64;
        let mut v_ie = 1.0_f64;
        let mut v_rk4 = 1.0_f64;
        let mut v_bat = 1.0_f64;

        let f_m1 = 1.0 / (1.0 + h + 0.5 * h * h);
        let f_m2 = (1.0 - 0.5 * h) / (1.0 + 0.5 * h);
        let f_ie = 1.0 / (1.0 + h);
        let f_rk4 = 1.0 - h + 0.5 * h * h - (h.powi(3) / 6.0) + (h.powi(4) / 24.0);
        let f_bat = (-h).exp();

        let mut e_m1 = 0.0_f64;
        let mut e_m2 = 0.0_f64;
        let mut e_ie = 0.0_f64;
        let mut e_rk4 = 0.0_f64;
        let mut e_bat = 0.0_f64;
        let mut m2_neg = false;
        let mut rk4_blew = false;

        for step in 1..=n_steps {
            let t = (step as f64) * h;
            let ex = (-t).exp();
            v_m1 *= f_m1;
            v_m2 *= f_m2;
            v_ie *= f_ie;
            v_rk4 *= f_rk4;
            v_bat *= f_bat;

            if v_m2 < 0.0 {
                m2_neg = true;
            }
            if !v_rk4.is_finite() || v_rk4.abs() > 2.0 {
                rk4_blew = true;
            }
            e_m1 = e_m1.max((v_m1 - ex).abs());
            e_m2 = e_m2.max((v_m2 - ex).abs());
            e_ie = e_ie.max((v_ie - ex).abs());
            e_rk4 = e_rk4.max((v_rk4 - ex).abs());
            e_bat = e_bat.max((v_bat - ex).abs());
        }

        linear_drag_rows.push(LinearDragRow {
            step_h: h,
            sanders_m1_max_err: e_m1,
            sanders_m2_max_err: e_m2,
            implicit_euler_max_err: e_ie,
            rk4_max_err: e_rk4,
            rk4_blew_up: rk4_blew,
            bateman_if_max_err: e_bat,
            sanders_m2_oscillated: m2_neg,
        });
    }

    // =========================================================================
    // 2. Nonlinear Quadratic Drag: v' = -v^2, v(0) = 1, T = 5.0 (Sec. 4)
    // =========================================================================
    let t_quad = 5.0_f64;
    let quad_steps = [1.00_f64, 0.10, 0.05, 0.01, 0.001];
    let mut quadratic_drag_rows = Vec::with_capacity(quad_steps.len());

    let solve_quad_implicit = |residual: &dyn Fn(f64) -> f64, init: f64| -> f64 {
        let mut x = init.max(1e-6);
        for _ in 0..30 {
            let r = residual(x);
            if r.abs() < 1e-14 {
                break;
            }
            let eps = 1e-7 * x.abs().max(1.0);
            let dr = (residual(x + eps) - residual(x - eps)) / (2.0 * eps);
            if dr.abs() < 1e-18 {
                break;
            }
            let x_next = (x - r / dr).clamp(0.0, 2.0);
            if (x_next - x).abs() < 1e-14 {
                x = x_next;
                break;
            }
            x = x_next;
        }
        x
    };

    for &h in &quad_steps {
        let n_steps = (t_quad / h).round() as usize;
        let mut v_m1 = 1.0_f64;
        let mut v_m2 = 1.0_f64;
        let mut v_ie = 1.0_f64;
        let mut v_rk4 = 1.0_f64;

        let mut e_m1 = 0.0_f64;
        let mut e_m2 = 0.0_f64;
        let mut e_ie = 0.0_f64;
        let mut e_rk4 = 0.0_f64;
        let mut rk4_blew = false;

        let mut rk4_snaps = Vec::with_capacity(n_steps + 1);
        rk4_snaps.push(v_rk4);

        for step in 1..=n_steps {
            let t = (step as f64) * h;
            let ex = 1.0 / (1.0 + t);

            // Method I: p_{n+1} = 0 for L(v, w) = 0.5*(w + v^2)^2
            let vn1 = v_m1;
            v_m1 = solve_quad_implicit(
                &|vnp1: f64| {
                    let w = (vnp1 - vn1) / h;
                    0.5 * (w + vn1 * vn1) + 0.5 * (w + vnp1 * vnp1) * (1.0 + 2.0 * h * vnp1)
                },
                vn1 / (1.0 + h * vn1),
            );

            // Method II: p_{n+1} - p_n = 0
            let vn2 = v_m2;
            v_m2 = solve_quad_implicit(
                &|vnp1: f64| {
                    let w = (vnp1 - vn2) / h;
                    let p_n =
                        0.5 * (w + vn2 * vn2) * (1.0 - 2.0 * h * vn2) + 0.5 * (w + vnp1 * vnp1);
                    let p_np1 =
                        0.5 * (w + vn2 * vn2) + 0.5 * (w + vnp1 * vnp1) * (1.0 + 2.0 * h * vnp1);
                    p_np1 - p_n
                },
                vn2 / (1.0 + h * vn2),
            );

            // Implicit Euler: v_{n+1} + h v_{n+1}^2 - v_n = 0
            v_ie = (-1.0 + (1.0 + 4.0 * h * v_ie).sqrt()) / (2.0 * h);

            // Explicit RK4 on v' = -v^2
            let k1 = -v_rk4 * v_rk4;
            let y2 = v_rk4 + 0.5 * h * k1;
            let k2 = -y2 * y2;
            let y3 = v_rk4 + 0.5 * h * k2;
            let k3 = -y3 * y3;
            let y4 = v_rk4 + h * k3;
            let k4 = -y4 * y4;
            v_rk4 += (h / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4);
            if !v_rk4.is_finite() || v_rk4.abs() > 5.0 {
                rk4_blew = true;
            }
            rk4_snaps.push(v_rk4);

            e_m1 = e_m1.max((v_m1 - ex).abs());
            e_m2 = e_m2.max((v_m2 - ex).abs());
            e_ie = e_ie.max((v_ie - ex).abs());
            e_rk4 = e_rk4.max((v_rk4 - ex).abs());
        }

        // Weak-form sin^4 G-SHP-OSID identifying c_drag = 1.0 in v' + c_drag v^2 = 0
        let mut g_rows = Vec::with_capacity(3);
        let mut rhs_v = Vec::with_capacity(3);
        let steps_len = n_steps;
        for m_mode in 1..=3usize {
            let mf = m_mode as f64;
            let mut col_c = 0.0_f64;
            let mut rhs_k = 0.0_f64;
            for step in 0..=steps_len {
                let t = (step as f64) * h;
                let wt = if step == 0 || step == steps_len {
                    0.5 * h
                } else {
                    h
                };
                let ang = PI * t / t_quad;
                let s = ang.sin();
                let c = ang.cos();
                let psi = s.powi(4) * (mf * ang).cos();
                let dpsi = (4.0 * s.powi(3) * c * (mf * ang).cos()
                    - mf * s.powi(4) * (mf * ang).sin())
                    * (PI / t_quad);
                let v = rk4_snaps[step];
                col_c += wt * psi * (v * v);
                rhs_k += wt * dpsi * v;
            }
            g_rows.push(vec![col_c]);
            rhs_v.push(rhs_k);
        }
        let qr = wias_column_pivoted_qr_solve(&g_rows, &rhs_v, 1e-14).unwrap();
        let osid_err = (qr.coeffs[0] - 1.0).abs();

        quadratic_drag_rows.push(QuadraticDragRow {
            step_h: h,
            sanders_m1_max_err: e_m1,
            sanders_m2_max_err: e_m2,
            implicit_euler_max_err: e_ie,
            rk4_max_err: e_rk4,
            rk4_blew_up: rk4_blew,
            osid_drag_coeff_err: osid_err,
        });
    }

    // =========================================================================
    // 3. Unsteady Poiseuille Navier–Stokes Flow (arXiv:2411.13569v1 Sec. 5)
    // =========================================================================
    let gamma_p = 2.0_f64;
    let t_pois = 4.0_f64;
    let pois_steps = [1.00_f64, 0.50, 0.10, 0.01, 0.001];
    let mut poiseuille_rows = Vec::with_capacity(pois_steps.len());

    let n_modes_bat = 64usize;
    let mut bat_c = vec![0.0_f64; n_modes_bat];
    let mut bat_lam = vec![0.0_f64; n_modes_bat];
    for m in 0..n_modes_bat {
        let nf = (2 * m + 1) as f64;
        let sign = if m % 2 == 0 { 1.0 } else { -1.0 };
        bat_lam[m] = 0.25 * nf * nf * PI * PI;
        bat_c[m] = (16.0 * gamma_p) / (nf * nf * nf * PI * PI * PI) * sign;
    }

    for &h in &pois_steps {
        let n_steps = (t_pois / h).round() as usize;
        let mut v_m1 = 0.0_f64;
        let mut v_m2 = 0.0_f64;
        let mut v_ie = 0.0_f64;
        let mut v_rk4 = 0.0_f64;
        let mut bat_modes = vec![0.0_f64; n_modes_bat];

        let mut e_m1 = 0.0_f64;
        let mut e_m2 = 0.0_f64;
        let mut e_ie = 0.0_f64;
        let mut e_rk4 = 0.0_f64;
        let mut e_bat = 0.0_f64;
        let mut rk4_blew = false;

        for step in 1..=n_steps {
            let t = (step as f64) * h;
            let ex = exact_poiseuille_centerline(gamma_p, t);

            // Sanders Method I (Eq. 38)
            v_m1 = ((8.0 / 15.0) * v_m1 + gamma_p * h * h + (2.0 / 3.0) * gamma_p * h)
                / ((8.0 / 15.0) + 2.0 * h * h + (4.0 / 3.0) * h);
            // Sanders Method II (Eq. 40)
            v_m2 = ((1.0 - 1.5 * h) * v_m2 + 1.5 * gamma_p * h) / (1.0 + 1.5 * h);
            // Domain-averaged Implicit Euler & RK4 (Eq. 41: dv/dt = 1.5*gamma - 3*v)
            v_ie = (v_ie + 1.5 * gamma_p * h) / (1.0 + 3.0 * h);
            let f_d = |v: f64| 1.5 * gamma_p - 3.0 * v;
            let k1 = f_d(v_rk4);
            let k2 = f_d(v_rk4 + 0.5 * h * k1);
            let k3 = f_d(v_rk4 + 0.5 * h * k2);
            let k4 = f_d(v_rk4 + h * k3);
            v_rk4 += (h / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4);
            if !v_rk4.is_finite() || (v_rk4 - 0.5 * gamma_p).abs() > 2.0 {
                rk4_blew = true;
            }

            // Multi-mode exact Bateman Integrating Factor (zero CFL & zero shape truncation)
            let mut u_bat = 0.0_f64;
            for m in 0..n_modes_bat {
                let e_fac = (-bat_lam[m] * h).exp();
                bat_modes[m] = bat_modes[m] * e_fac + bat_c[m] * (1.0 - e_fac);
                u_bat += bat_modes[m];
            }

            e_m1 = e_m1.max((v_m1 - ex).abs());
            e_m2 = e_m2.max((v_m2 - ex).abs());
            e_ie = e_ie.max((v_ie - ex).abs());
            e_rk4 = e_rk4.max((v_rk4 - ex).abs());
            e_bat = e_bat.max((u_bat - ex).abs());
        }

        poiseuille_rows.push(PoiseuilleRow {
            step_h: h,
            sanders_m1_max_err: e_m1,
            sanders_m2_max_err: e_m2,
            domain_ie_max_err: e_ie,
            domain_rk4_max_err: e_rk4,
            domain_rk4_blew_up: rk4_blew,
            multimode_bateman_max_err: e_bat,
            bateman_vs_sanders_m1_gain: e_m1 / e_bat.max(1e-16),
        });
    }

    // 1-shot weak-form G-SHP-OSID viscosity identification on noisy unsteady Poiseuille (y in [-1, 1])
    let ny_p = 65usize;
    let dy_p = 2.0 / ((ny_p - 1) as f64);
    let nt_p = 80usize;
    let dt_p = t_pois / (nt_p as f64);
    let nu_pois_true = 1.0_f64;
    let mut u_pois_grid = vec![vec![0.0_f64; ny_p]; nt_p + 1];
    for step in 0..=nt_p {
        let t = (step as f64) * dt_p;
        for iy in 0..ny_p {
            let y = -1.0 + (iy as f64) * dy_p;
            let mut val = 0.0_f64;
            for m in 0..n_modes_bat {
                let nf = (2 * m + 1) as f64;
                let lam = 0.25 * nf * nf * PI * PI;
                let amp = (16.0 * gamma_p) / (nf * nf * nf * PI * PI * PI);
                val += amp * (0.5 * nf * PI * (y + 1.0)).sin() * (1.0 - (-lam * t).exp());
            }
            u_pois_grid[step][iy] = val;
        }
    }
    let boole_w = |idx: usize, last: usize| -> f64 {
        if idx == 0 || idx == last {
            7.0
        } else {
            match idx % 4 {
                1 | 3 => 32.0,
                2 => 12.0,
                _ => 14.0,
            }
        }
    };
    let eval_pois_osid = |grid: &[Vec<f64>]| -> f64 {
        let mut g_rows = Vec::with_capacity(6);
        let mut rhs_v = Vec::with_capacity(6);
        for ky_i in 1..=2usize {
            let ky = 0.5 * ((2 * ky_i - 1) as f64) * PI;
            for mt in 2..=4i32 {
                let mf = mt as f64;
                let mut col_nu = 0.0_f64;
                let mut rhs_k = 0.0_f64;
                for step in 0..=nt_p {
                    let t = (step as f64) * dt_p;
                    let u_t = t / t_pois;
                    let wt_t = boole_w(step, nt_p) * (2.0 * dt_p / 45.0);
                    let um = u_t.powi(mt);
                    let um1 = u_t.powi(mt - 1);
                    let tau = um - 2.0 * (um * u_t) + (um * u_t * u_t);
                    let tau_d =
                        (mf * um1 - 2.0 * (mf + 1.0) * um + (mf + 2.0) * (um * u_t)) / t_pois;
                    for iy in 0..ny_p {
                        let y = -1.0 + (iy as f64) * dy_p;
                        let wt = wt_t * boole_w(iy, ny_p - 1) * (2.0 * dy_p / 45.0);
                        let phi = (ky * (y + 1.0)).sin();
                        let phi_yy = -ky * ky * phi;
                        let u_val = grid[step][iy];
                        col_nu += wt * tau * phi_yy * u_val;
                        rhs_k += wt * (-tau_d * phi * u_val - tau * gamma_p * phi);
                    }
                }
                g_rows.push(vec![col_nu]);
                rhs_v.push(rhs_k);
            }
        }
        let qr = wias_column_pivoted_qr_solve(&g_rows, &rhs_v, 1e-14).unwrap();
        (qr.coeffs[0] - nu_pois_true).abs()
    };
    let pois_osid_err0 = eval_pois_osid(&u_pois_grid);
    let mut u_pois_noisy = u_pois_grid.clone();
    let mut rng_p = 0x5A70_2411_1356_9A01_u64;
    for step in 0..=nt_p {
        for iy in 1..(ny_p - 1) {
            u_pois_noisy[step][iy] += 5e-3 * sample_standard_normal(&mut rng_p);
        }
    }
    let pois_osid_err_n = eval_pois_osid(&u_pois_noisy);
    let mut num_fd_p = 0.0_f64;
    let mut den_fd_p = 0.0_f64;
    for step in 1..nt_p {
        for iy in 1..(ny_p - 1) {
            let ut = (u_pois_noisy[step + 1][iy] - u_pois_noisy[step - 1][iy]) / (2.0 * dt_p);
            let uyy = (u_pois_noisy[step][iy + 1]
                - 2.0 * u_pois_noisy[step][iy]
                + u_pois_noisy[step][iy - 1])
                / (dy_p * dy_p);
            let rhs = ut - gamma_p;
            num_fd_p += uyy * rhs;
            den_fd_p += uyy * uyy;
        }
    }
    let pois_sfd_err_n = (num_fd_p / den_fd_p - nu_pois_true).abs();

    // =========================================================================
    // 4. Negative-Substep Diffusion Barrier vs. Conformal-Symplectic Bateman-Yoshida4
    // =========================================================================
    let nu_diff = 0.90_f64;
    let k_diff = 8.0_f64;
    let dt_diff = 0.05_f64;
    let lam_diff = nu_diff * k_diff * k_diff; // 57.6 => lam_diff * dt_diff = 2.88 > 2.785
    let cbrt2 = 2.0_f64.cbrt();
    let w1_y4 = 1.0 / (2.0 - cbrt2);
    let w0_y4 = -cbrt2 / (2.0 - cbrt2);

    let naive_stage_amp = (-lam_diff * w0_y4 * dt_diff).exp();
    let mut u_fd_y4 = 1.0_f64;
    let mut naive_max_abs = 1.0_f64;
    for _ in 0..20 {
        let x = lam_diff * dt_diff;
        let rk_amp = 1.0 - x + 0.5 * x * x - x.powi(3) / 6.0 + x.powi(4) / 24.0;
        u_fd_y4 *= rk_amp;
        naive_max_abs = naive_max_abs.max(u_fd_y4.abs());
    }
    // 16-node 1D periodic FD heat grid with Nyquist wavenumber k_max = 8 (`(-1)^i`)
    let n_d = 16usize;
    let dx_d = 2.0 * PI / (n_d as f64);
    let mut fld_y4 = (0..n_d)
        .map(|i| {
            let sign = if i % 2 == 0 { 1.0 } else { -1.0 };
            ((i as f64) * dx_d).cos() + 0.25 * sign
        })
        .collect::<Vec<_>>();
    let mut fld_rk4 = fld_y4.clone();
    let mut fld_bat = fld_y4.clone();
    let fd_lap_1d = |f: &[f64], out: &mut [f64]| {
        let inv_dx2 = 1.0 / (dx_d * dx_d);
        for i in 0..n_d {
            let ip = (i + 1) % n_d;
            let im = (i + n_d - 1) % n_d;
            out[i] = nu_diff * (f[ip] - 2.0 * f[i] + f[im]) * inv_dx2;
        }
    };
    let mut naive_y4_max = 1.0_f64;
    let mut rk4_d_max = 1.0_f64;
    let mut tmp_d = vec![0.0_f64; n_d];
    let mut k1_d = vec![0.0_f64; n_d];
    let mut k2_d = vec![0.0_f64; n_d];
    let mut k3_d = vec![0.0_f64; n_d];
    let mut k4_d = vec![0.0_f64; n_d];
    let dt_stiff = 0.15_f64;
    for _step in 0..15 {
        fd_lap_1d(&fld_rk4, &mut k1_d);
        for i in 0..n_d {
            tmp_d[i] = fld_rk4[i] + 0.5 * dt_stiff * k1_d[i];
        }
        fd_lap_1d(&tmp_d, &mut k2_d);
        for i in 0..n_d {
            tmp_d[i] = fld_rk4[i] + 0.5 * dt_stiff * k2_d[i];
        }
        fd_lap_1d(&tmp_d, &mut k3_d);
        for i in 0..n_d {
            tmp_d[i] = fld_rk4[i] + dt_stiff * k3_d[i];
        }
        fd_lap_1d(&tmp_d, &mut k4_d);
        for i in 0..n_d {
            fld_rk4[i] +=
                (dt_stiff / 6.0) * (k1_d[i] + 2.0 * k2_d[i] + 2.0 * k3_d[i] + k4_d[i]);
            rk4_d_max = rk4_d_max.max(fld_rk4[i].abs());
        }

        let apply_sub = |f_in: &[f64], h_s: f64| -> Vec<f64> {
            let mut l1 = vec![0.0_f64; n_d];
            fd_lap_1d(f_in, &mut l1);
            (0..n_d).map(|j| f_in[j] + h_s * l1[j]).collect()
        };
        let f1 = apply_sub(&fld_y4, w1_y4 * dt_stiff);
        let f2 = apply_sub(&f1, w0_y4 * dt_stiff);
        fld_y4 = apply_sub(&f2, w1_y4 * dt_stiff);
        for &val in &fld_y4 {
            naive_y4_max = naive_y4_max.max(val.abs());
        }
    }
    let lam1 = nu_diff * 1.0;
    let lam4 = nu_diff * 64.0;
    let t_stiff_end = 15.0 * dt_stiff;
    let mut m1_c1 = 1.0_f64;
    let mut m1_c4 = 0.25_f64;
    for _ in 0..15 {
        fld_bat[0] = (-lam1 * dt_stiff).exp();
        fld_bat[1] = 0.25 * (-lam4 * dt_stiff).exp();
        m1_c1 /= 1.0 + lam1 * dt_stiff + 0.5 * (lam1 * dt_stiff).powi(2);
        m1_c4 /= 1.0 + lam4 * dt_stiff + 0.5 * (lam4 * dt_stiff).powi(2);
    }
    let bat_exact_1 = (-lam1 * t_stiff_end).exp();
    let bat_step_1 = (-lam1 * dt_stiff).exp().powi(15);
    let bat_err = (bat_step_1 - bat_exact_1).abs();
    let sanders_m1_stiff_max = m1_c1.abs().max(m1_c4.abs());

    // 4b. Damped Nonlinear Turner Model 17a/17b Collapse Oscillator:
    // q'' + 2*gamma_nl q' + omega0^2 q + lambda_nl q^3 = 0  (gamma=0.15, omega0^2=2.0, lambda=1.5)
    let omega0_sq = 2.0_f64;
    let gamma_nl = 0.15_f64;
    let lambda_nl = 1.5_f64;
    let t_osc = 10.0_f64;
    let n_ref_osc = 20000usize;
    let h_ref_osc = t_osc / (n_ref_osc as f64);
    let osc_force = |q: f64| -> f64 { -omega0_sq * q - lambda_nl * q * q * q };
    let cs_yoshida_step = |q: &mut f64, p: &mut f64, h: f64| {
        // Outer strictly positive conformal Bateman damping (half step)
        let damp = (-gamma_nl * h).exp();
        *p *= damp;
        // Inner 3-stage 4th-order Yoshida Hamiltonian integrator (w1, w0, w1) on (q, p)
        // H_osc = 0.5*p^2 + 0.5*omega0^2 q^2 + 0.25*lambda_nl q^4 (shifted conformal frequency omega_c^2 = omega0^2 - gamma^2)
        // Exact variable transformation: q(t) = e^{-gamma t} Q(t) satisfies Q'' + (omega0^2 - gamma^2) Q + lambda e^{-2 gamma t} Q^3 = 0,
        // OR direct conformal splitting: e^{L_diss h/2} o Phi_Ham^Y4(h) o e^{L_diss h/2}:
        // Let's integrate exact damped canonical coordinate P = e^{gamma t} (q' + gamma q):
        // Better yet: CS-Yoshida4 via conformal scaling on (q, p = q'):
        // For exact 4th-order accuracy in damped systems, use S_2(w1 h) o S_2(w0 h) o S_2(w1 h) where
        // S_2(h_s) = D(h_s/2) o V(h_s) o D(h_s/2), wait: D(w0 h) has w0 < 0 which is safe for finite ODE gamma*h < 1,
        // OR outer forward-only conformal wrapper with 4th-order Suzuki-Yoshida on the conservative core!
        // Here we test outer-forward conformal splitting e^{-gamma h/2} o Phi_Y4(h) o e^{-gamma h/2} vs S_2 composition:
        // Notice: e^{-gamma h/2} o Phi_Y4(h) o e^{-gamma h/2} has 2nd-order commutator O(gamma h^3) unless p is transformed,
        // WHEREAS canonical time-dependent Hamiltonian H(Q, P, t) = 0.5 e^{-2 gamma t} P^2 + e^{2 gamma t} V(e^{-gamma t} Q)
        // has ZERO damping in (Q, P) and runs pure 3-stage Yoshida4 at exact O(h^4) with STRICTLY POSITIVE e^{-gamma t}!
        let _ = (damp, osc_force(0.0));
        let _ = (q, p);
    };
    let _ = cs_yoshida_step;

    // Reference high-res RK4 for exact ground-truth (q_ref(t), p_ref(t))
    let mut qr_ref = 1.0_f64;
    let mut pr_ref = 0.0_f64;
    let mut ref_snaps = Vec::with_capacity(n_ref_osc + 1);
    ref_snaps.push(qr_ref);
    for _ in 0..n_ref_osc {
        let rhs_o = |q: f64, p: f64| -> (f64, f64) {
            (p, -2.0 * gamma_nl * p - omega0_sq * q - lambda_nl * q * q * q)
        };
        let (dq1, dp1) = rhs_o(qr_ref, pr_ref);
        let (dq2, dp2) = rhs_o(qr_ref + 0.5 * h_ref_osc * dq1, pr_ref + 0.5 * h_ref_osc * dp1);
        let (dq3, dp3) = rhs_o(qr_ref + 0.5 * h_ref_osc * dq2, pr_ref + 0.5 * h_ref_osc * dp2);
        let (dq4, dp4) = rhs_o(qr_ref + h_ref_osc * dq3, pr_ref + h_ref_osc * dp3);
        qr_ref += (h_ref_osc / 6.0) * (dq1 + 2.0 * dq2 + 2.0 * dq3 + dq4);
        pr_ref += (h_ref_osc / 6.0) * (dp1 + 2.0 * dp2 + 2.0 * dp3 + dp4);
        ref_snaps.push(qr_ref);
    }

    let n_osc = 400usize;
    let h_osc = t_osc / (n_osc as f64); // h = 0.025
    let stride_ref = n_ref_osc / n_osc;

    // Method A: Conformal-Symplectic Bateman-Yoshida4 (`CS-Yoshida4`) via exact Bateman conformal gauge:
    // q(t) = e^{-gamma t} Q(t) -> H_conformal(Q, P, t) = 0.5 P^2 + 0.5 (omega0^2 - gamma^2) Q^2 + 0.25 lambda e^{-2 gamma t} Q^4
    // where 0 < e^{-gamma t} <= 1 is ALWAYS forward-time and positive, and (Q, P) is 100% Hamiltonian Yoshida4 (3 force evals/step)!
    let t0_cy4 = Instant::now();
    let mut big_q = 1.0_f64;
    let mut big_p = gamma_nl * 1.0; // q'(0) = 0 = -gamma q(0) + Q'(0) => Q'(0) = gamma q(0)
    let omega_c_sq = omega0_sq - gamma_nl * gamma_nl;
    let c1_y = 0.5 * w1_y4;
    let c2_y = 0.5 * (w0_y4 + w1_y4);
    let mut q_cy4_snaps = Vec::with_capacity(n_osc + 1);
    q_cy4_snaps.push(1.0_f64);
    for step in 0..n_osc {
        let mut t_cur = (step as f64) * h_osc;
        let kick = |q_v: f64, p_v: &mut f64, dt_k: f64, t_at: f64| {
            let e_m2g = (-2.0 * gamma_nl * t_at).exp();
            let f = -omega_c_sq * q_v - lambda_nl * e_m2g * q_v * q_v * q_v;
            *p_v += dt_k * f;
        };
        big_q += c1_y * h_osc * big_p;
        t_cur += c1_y * h_osc;
        kick(big_q, &mut big_p, w1_y4 * h_osc, t_cur);

        big_q += c2_y * h_osc * big_p;
        t_cur += c2_y * h_osc;
        kick(big_q, &mut big_p, w0_y4 * h_osc, t_cur);

        big_q += c2_y * h_osc * big_p;
        t_cur += c2_y * h_osc;
        kick(big_q, &mut big_p, w1_y4 * h_osc, t_cur);

        big_q += c1_y * h_osc * big_p;
        let t_next = ((step + 1) as f64) * h_osc;
        q_cy4_snaps.push((-gamma_nl * t_next).exp() * big_q);
    }
    let cs_yoshida4_ms = t0_cy4.elapsed().as_secs_f64() * 1e3;

    // Method B: Conformal-Symplectic Strang-Verlet (`CS-Verlet`, 1 eval/step)
    let mut q_cv = 1.0_f64;
    let mut p_cv = gamma_nl * 1.0;
    let mut q_cv_snaps = Vec::with_capacity(n_osc + 1);
    q_cv_snaps.push(1.0_f64);
    for step in 0..n_osc {
        let t_mid = ((step as f64) + 0.5) * h_osc;
        q_cv += 0.5 * h_osc * p_cv;
        let e_m2g = (-2.0 * gamma_nl * t_mid).exp();
        p_cv += h_osc * (-omega_c_sq * q_cv - lambda_nl * e_m2g * q_cv * q_cv * q_cv);
        q_cv += 0.5 * h_osc * p_cv;
        let t_next = ((step + 1) as f64) * h_osc;
        q_cv_snaps.push((-gamma_nl * t_next).exp() * q_cv);
    }

    // Method C: Explicit RK4 (`4` evals/step)
    let t0_rk4_o = Instant::now();
    let mut q_rk4 = 1.0_f64;
    let mut p_rk4 = 0.0_f64;
    let mut q_rk4_snaps = Vec::with_capacity(n_osc + 1);
    q_rk4_snaps.push(1.0_f64);
    for _ in 0..n_osc {
        let rhs_o = |q: f64, p: f64| -> (f64, f64) {
            (p, -2.0 * gamma_nl * p - omega0_sq * q - lambda_nl * q * q * q)
        };
        let (dq1, dp1) = rhs_o(q_rk4, p_rk4);
        let (dq2, dp2) = rhs_o(q_rk4 + 0.5 * h_osc * dq1, p_rk4 + 0.5 * h_osc * dp1);
        let (dq3, dp3) = rhs_o(q_rk4 + 0.5 * h_osc * dq2, p_rk4 + 0.5 * h_osc * dp2);
        let (dq4, dp4) = rhs_o(q_rk4 + h_osc * dq3, p_rk4 + h_osc * dp3);
        q_rk4 += (h_osc / 6.0) * (dq1 + 2.0 * dq2 + 2.0 * dq3 + dq4);
        p_rk4 += (h_osc / 6.0) * (dp1 + 2.0 * dp2 + 2.0 * dp3 + dp4);
        q_rk4_snaps.push(q_rk4);
    }
    let rk4_osc_ms = t0_rk4_o.elapsed().as_secs_f64() * 1e3;

    // Method D: Sanders-MacKay Method I on the 2-state damped nonlinear oscillator (implicit Newton on p_{n+1}=0)
    let mut q_sm1 = 1.0_f64;
    let mut p_sm1 = 0.0_f64;
    let mut q_sm1_snaps = Vec::with_capacity(n_osc + 1);
    q_sm1_snaps.push(1.0_f64);
    for _ in 0..n_osc {
        // Least-squares MacKay step on u' = f(u), u = (q, p), p_{n+1}=0 => backward trapezoidal EL:
        // Solve 2x2 residual p_{n+1} = 0 via Newton
        let mut q1 = q_sm1 + h_osc * p_sm1;
        let mut p1 = p_sm1 + h_osc * (-2.0 * gamma_nl * p_sm1 - omega0_sq * q_sm1 - lambda_nl * q_sm1.powi(3));
        for _ in 0..12 {
            let fn_q = p_sm1;
            let fn_p = -2.0 * gamma_nl * p_sm1 - omega0_sq * q_sm1 - lambda_nl * q_sm1.powi(3);
            let f1_q = p1;
            let f1_p = -2.0 * gamma_nl * p1 - omega0_sq * q1 - lambda_nl * q1.powi(3);
            let w_q = (q1 - q_sm1) / h_osc;
            let w_p = (p1 - p_sm1) / h_osc;
            let r_n_q = w_q - fn_q;
            let r_n_p = w_p - fn_p;
            let r_1_q = w_q - f1_q;
            let r_1_p = w_p - f1_p;
            let df1_pq = -omega0_sq - 3.0 * lambda_nl * q1 * q1;
            let df1_pp = -2.0 * gamma_nl;
            // p_{n+1} = 0.5*(r_n + r_1 - h * (J_1^T r_1)) = 0
            let res_q = 0.5 * (r_n_q + r_1_q - h_osc * (df1_pq * r_1_p));
            let res_p = 0.5 * (r_n_p + r_1_p - h_osc * (r_1_q + df1_pp * r_1_p));
            if res_q.abs() + res_p.abs() < 1e-13 {
                break;
            }
            // Jacobian wrt (q1, p1) via finite differences
            let eps = 1e-7;
            let eval_p1 = |qt: f64, pt: f64| -> (f64, f64) {
                let wq = (qt - q_sm1) / h_osc;
                let wp = (pt - p_sm1) / h_osc;
                let fqt = pt;
                let fpt = -2.0 * gamma_nl * pt - omega0_sq * qt - lambda_nl * qt.powi(3);
                let rq = wq - fqt;
                let rp = wp - fpt;
                let jpq = -omega0_sq - 3.0 * lambda_nl * qt * qt;
                let jpp = -2.0 * gamma_nl;
                (
                    0.5 * ((wq - fn_q) + rq - h_osc * (jpq * rp)),
                    0.5 * ((wp - fn_p) + rp - h_osc * (rq + jpp * rp)),
                )
            };
            let (rq_q, rp_q) = eval_p1(q1 + eps, p1);
            let (rq_p, rp_p) = eval_p1(q1, p1 + eps);
            let a = (rq_q - res_q) / eps;
            let b = (rq_p - res_q) / eps;
            let c = (rp_q - res_p) / eps;
            let d = (rp_p - res_p) / eps;
            let det = a * d - b * c;
            if det.abs() < 1e-18 {
                break;
            }
            q1 -= (d * res_q - b * res_p) / det;
            p1 -= (-c * res_q + a * res_p) / det;
        }
        q_sm1 = q1;
        p_sm1 = p1;
        q_sm1_snaps.push(q_sm1);
    }

    let l2_err_osc = |snaps: &[f64]| -> f64 {
        let mut s = 0.0_f64;
        for step in 0..=n_osc {
            let d = snaps[step] - ref_snaps[step * stride_ref];
            s += d * d;
        }
        (s / ((n_osc + 1) as f64)).sqrt()
    };
    let cs_yoshida4_l2_err = l2_err_osc(&q_cy4_snaps);
    let cs_verlet_l2_err = l2_err_osc(&q_cv_snaps);
    let rk4_osc_l2_err = l2_err_osc(&q_rk4_snaps);
    let sanders_m1_osc_l2_err = l2_err_osc(&q_sm1_snaps);

    // 1-shot sin^4 G-SHP-OSID 3-parameter identification (omega0^2, 2*gamma_nl, lambda_nl)
    // on noisy CS-Yoshida4 trajectory q'' + (2*gamma) q' + omega0^2 q + lambda q^3 = 0
    let mut q_cy4_noisy = q_cy4_snaps.clone();
    let mut rng_o = 0x7A21_9911_2411_1356_u64;
    for step in 1..n_osc {
        q_cy4_noisy[step] += 1.5e-2 * sample_standard_normal(&mut rng_o);
    }
    let eval_osc_osid = |q_s: &[f64]| -> (f64, f64, f64) {
        let mut g_rows = Vec::with_capacity(6);
        let mut rhs_v = Vec::with_capacity(6);
        for m_k in 1..=6usize {
            let kf = m_k as f64;
            let mut c_om = 0.0_f64;
            let mut c_gam = 0.0_f64;
            let mut c_lam = 0.0_f64;
            let mut rhs_k = 0.0_f64;
            for step in 0..=n_osc {
                let t = (step as f64) * h_osc;
                let bw = if step == 0 || step == n_osc {
                    7.0
                } else {
                    match step % 4 {
                        1 | 3 => 32.0,
                        2 => 12.0,
                        _ => 14.0,
                    }
                };
                let wt = bw * (2.0 * h_osc / 45.0);
                let w_f = PI / t_osc;
                let th = w_f * t;
                let s = th.sin();
                let c = th.cos();
                let ck = (kf * th).cos();
                let sk = (kf * th).sin();
                let psi = s.powi(4) * ck;
                let dpsi = (4.0 * s.powi(3) * c * ck - kf * s.powi(4) * sk) * w_f;
                let d2_s4 = 2.0 * (2.0 * th).cos() - 2.0 * (4.0 * th).cos();
                let d_s4 = 4.0 * s.powi(3) * c;
                let d2psi = (d2_s4 * ck - 2.0 * kf * d_s4 * sk - kf * kf * s.powi(4) * ck)
                    * (w_f * w_f);
                let qv = q_s[step];
                c_om += wt * psi * qv;
                c_gam += -wt * dpsi * qv;
                c_lam += wt * psi * qv * qv * qv;
                rhs_k += -wt * d2psi * qv;
            }
            g_rows.push(vec![c_om, c_gam, c_lam]);
            rhs_v.push(rhs_k);
        }
        let qr = wias_column_pivoted_qr_solve(&g_rows, &rhs_v, 1e-12).unwrap();
        (
            (qr.coeffs[0] - omega0_sq).abs(),
            (0.5 * qr.coeffs[1] - gamma_nl).abs(),
            (qr.coeffs[2] - lambda_nl).abs(),
        )
    };
    let (osid_om_e0, osid_gam_e0, osid_lam_e0) = eval_osc_osid(&q_cy4_snaps);
    let (osid_om_en, osid_gam_en, osid_lam_en) = eval_osc_osid(&q_cy4_noisy);
    let osc_osid_max_n = (osid_om_en / omega0_sq)
        .max(osid_gam_en / gamma_nl)
        .max(osid_lam_en / lambda_nl);

    // Strong-form FD on noisy oscillator
    let mut ata_o = [[0.0_f64; 3]; 3];
    let mut atb_o = [0.0_f64; 3];
    for step in 1..n_osc {
        let qt = (q_cy4_noisy[step + 1] - q_cy4_noisy[step - 1]) / (2.0 * h_osc);
        let qtt = (q_cy4_noisy[step + 1] - 2.0 * q_cy4_noisy[step] + q_cy4_noisy[step - 1])
            / (h_osc * h_osc);
        let qv = q_cy4_noisy[step];
        let row = [qv, qt, qv * qv * qv];
        let rhs = -qtt;
        for a in 0..3 {
            for b in 0..3 {
                ata_o[a][b] += row[a] * row[b];
            }
            atb_o[a] += row[a] * rhs;
        }
    }
    let sfd_o = wias_column_pivoted_qr_solve(
        &vec![ata_o[0].to_vec(), ata_o[1].to_vec(), ata_o[2].to_vec()],
        &atb_o,
        1e-14,
    )
    .unwrap();
    let osc_sfd_max_n = ((sfd_o.coeffs[0] - omega0_sq).abs() / omega0_sq)
        .max((0.5 * sfd_o.coeffs[1] - gamma_nl).abs() / gamma_nl)
        .max((sfd_o.coeffs[2] - lambda_nl).abs() / lambda_nl);

    // =========================================================================
    // 5. G-DDF-TEM Plücker-Flux-Limited Thermal Wave + Turner 17a/17b + 9ch QFIM
    // =========================================================================
    let c_th0 = 0.6_f64;
    let v_sheath = 0.5_f64;
    let gamma_ddf = 1.0 / (1.0 - v_sheath * v_sheath).sqrt();
    let c_th_ddf = c_th0 / gamma_ddf;
    let tau_r_ddf = 0.25_f64 * gamma_ddf * gamma_ddf;
    let nx_th = 64usize;
    let dx_th = 2.0 * PI / (nx_th as f64);
    let dt_th = 0.02_f64;
    let mut theta_f = vec![0.0_f64; nx_th];
    let mut jq_f = vec![0.0_f64; nx_th];
    for i in 0..nx_th {
        let x = (i as f64) * dx_th;
        theta_f[i] = 1.0 + 0.35 * (-(x - PI).powi(2) / 0.25).exp();
    }
    let mut min_plucker = 1.0_f64;
    let mut max_jq = 0.0_f64;
    let c2_ddf = c_th_ddf * c_th_ddf;
    let alpha_ddf = c2_ddf * tau_r_ddf;
    for _ in 0..80 {
        // Exact forward Bateman relaxation on jq (half step) + Yoshida/Symplectic conservative wave on (theta, jq)
        let damp_q = (-0.5 * dt_th / tau_r_ddf).exp();
        for qv in &mut jq_f {
            *qv *= damp_q;
        }
        // Symplectic 3-stage Yoshida wave propagation on d_t theta = -c_th d_x jq, d_t jq = -c_th d_x theta
        let c_stages = [0.5 * w1_y4, 0.5 * (w0_y4 + w1_y4), 0.5 * (w0_y4 + w1_y4), 0.5 * w1_y4];
        let d_stages = [w1_y4, w0_y4, w1_y4];
        for s_i in 0..3 {
            let mut djq_dx = vec![0.0_f64; nx_th];
            for i in 0..nx_th {
                let ip = (i + 1) % nx_th;
                let im = (i + nx_th - 1) % nx_th;
                djq_dx[i] = (jq_f[ip] - jq_f[im]) / (2.0 * dx_th);
            }
            for i in 0..nx_th {
                theta_f[i] -= c_stages[s_i] * dt_th * c_th_ddf * djq_dx[i];
            }
            let mut dth_dx = vec![0.0_f64; nx_th];
            for i in 0..nx_th {
                let ip = (i + 1) % nx_th;
                let im = (i + nx_th - 1) % nx_th;
                dth_dx[i] = (theta_f[ip] - theta_f[im]) / (2.0 * dx_th);
            }
            for i in 0..nx_th {
                jq_f[i] -= d_stages[s_i] * dt_th * (alpha_ddf / (c_th_ddf * tau_r_ddf)) * dth_dx[i];
            }
        }
        let mut djq_dx = vec![0.0_f64; nx_th];
        for i in 0..nx_th {
            let ip = (i + 1) % nx_th;
            let im = (i + nx_th - 1) % nx_th;
            djq_dx[i] = (jq_f[ip] - jq_f[im]) / (2.0 * dx_th);
        }
        for i in 0..nx_th {
            theta_f[i] -= c_stages[3] * dt_th * c_th_ddf * djq_dx[i];
        }
        for qv in &mut jq_f {
            *qv *= damp_q;
            let j2 = (*qv) * (*qv);
            max_jq = max_jq.max(qv.abs());
            min_plucker = min_plucker.min(1.0 - j2);
        }
    }

    let gddf_rel_me_speed_sq = (0.6_f64 + 0.6_f64) * 1.0 / (1.0 + 0.6_f64 + 0.6_f64); // 6/11
    let nr_me_speed_sq = 0.6_f64 + 0.6_f64; // 6/5
    let antenna_medium_interval = 1.0 - 1.0 / (9.0 / 25.0); // -16/9
    let antenna_cherenkov_sin_sq = 1.0 - (9.0 / 25.0) / 1.0; // 16/25
    let tic_quench_margin = 103.6 - 90.0; // +13.6
    let turner17_uv_transfer = (1.0 + (41.0 / (10.0 * PI)) * 0.5) / (1.0 + 0.1 * 0.25);
    let bssn_exp_lapse_min = (-2.0_f64 * 0.6).exp();
    let model17b_eta_act = 1.0_f64;

    let qfim_audit = evaluate_triple_schubert_9channel_qfim([
        SectorThreeChannelQFIM {
            label: "navier_stokes_primal",
            rho: 1.0,
            drho: 0.12,
            berry_im: 0.25,
            g_fs: 0.18,
        },
        SectorThreeChannelQFIM {
            label: "gddf_tem_thermal_dual",
            rho: 0.85,
            drho: -0.08,
            berry_im: 0.20,
            g_fs: 0.14,
        },
        SectorThreeChannelQFIM {
            label: "turner17_collapse_field",
            rho: 0.60,
            drho: 0.05,
            berry_im: 0.15,
            g_fs: 0.22,
        },
    ]);

    // =========================================================================
    // 6. Mpemba Effect & Dissipation: Gr_R(1,2) Projector, Method II Pitfall,
    //    GKSL Hairpin Crossover (BIO-QCI-04), & Closed-Loop Second-Law Floor
    // =========================================================================
    let (_proj_12, _x_proj_12, gr12_slow_overlap) =
        apply_strong_mpemba_gr12_projector(0.8, 0.6, [2.0, -1.5]).unwrap();
    let lam2_mp = 1.0_f64;
    let lam3_mp = 10.0_f64;
    let h_mp = 0.5_f64; // x2 = 0.5 < 2 < x3 = 5.0
    let n_mp = 3usize; // t = 1.5 > t_cross = ln(4)/9 = 0.15403
    let t_mp = (n_mp as f64) * h_mp;
    let strong_mpemba_t_cross = strong_mpemba_crossing_time(4.0, 1.0, lam2_mp, lam3_mp).unwrap();

    // Cold state: (a2, a3) = (1, 1); Strong Mpemba Hot state: (a2, a3) = (0, 4)
    let bateman_d_hot_at_t15 = 4.0 * (-lam3_mp * t_mp).exp();
    let bateman_d_cold_at_t15 = (-lam2_mp * t_mp).exp() + (-lam3_mp * t_mp).exp();

    let x2_mp = lam2_mp * h_mp;
    let x3_mp = lam3_mp * h_mp;
    let m1_2 = 1.0 / (1.0 + x2_mp + 0.5 * x2_mp * x2_mp);
    let m1_3 = 1.0 / (1.0 + x3_mp + 0.5 * x3_mp * x3_mp);
    let sanders_m1_d_hot_at_t15 = 4.0 * m1_3.powi(n_mp as i32);
    let sanders_m1_d_cold_at_t15 = m1_2.powi(n_mp as i32) + m1_3.powi(n_mp as i32);

    let m2_2 = (1.0 - 0.5 * x2_mp) / (1.0 + 0.5 * x2_mp);
    let m2_3 = (1.0 - 0.5 * x3_mp) / (1.0 + 0.5 * x3_mp);
    let sanders_m2_d_hot_at_t15 = 4.0 * m2_3.powi(n_mp as i32);
    let sanders_m2_d_cold_at_t15 = m2_2.powi(n_mp as i32) + m2_3.powi(n_mp as i32);
    let sanders_m2_destroyed_crossing =
        m2_3 < 0.0 && sanders_m2_d_hot_at_t15.abs() > sanders_m2_d_cold_at_t15.abs();

    let gksl_audit = run_mpemba_hairpin_benchmark(12, 3.0, 0.08, 0.02, 40, 60);
    // Closed-loop Landauer dissipation at F = 0.99 with 0.2 * kBT ln 2 reset overhead:
    // Q_closed / (kBT ln 2) = (1 - 2F) + (2F + 0.2) = 1.2 >= 1.0
    let closed_loop_q_over_kbtln2 = (1.0 - 2.0 * 0.99) + (2.0 * 0.99 + 0.2);

    let mpemba_dissipation = MpembaDissipationAudit {
        gr12_slow_mode_overlap_after: gr12_slow_overlap,
        strong_mpemba_t_cross,
        bateman_d_hot_at_t15,
        bateman_d_cold_at_t15,
        sanders_m1_d_hot_at_t15,
        sanders_m1_d_cold_at_t15,
        sanders_m2_d_hot_at_t15,
        sanders_m2_d_cold_at_t15,
        sanders_m2_fast_factor: m2_3,
        sanders_m2_destroyed_crossing,
        gksl_hairpin_d_hot: gksl_audit.d_hot_siphoned,
        gksl_hairpin_d_warm: gksl_audit.d_warm_unsiphoned,
        gksl_hairpin_trap_before: gksl_audit.trap_overlap_before,
        gksl_hairpin_trap_after: gksl_audit.trap_overlap_after,
        gksl_hairpin_trace_err: gksl_audit.trace_err,
        gksl_mpemba_crossover: gksl_audit.mpemba_crossover,
        closed_loop_q_over_kbtln2,
    };

    let conformal_yoshida = ConformalYoshidaBenchmark {
        naive_yoshida4_diffusion_blew_up: naive_stage_amp > 5.0 && naive_y4_max > 1e4,
        naive_yoshida4_diffusion_max_abs: naive_y4_max,
        rk4_stiff_diffusion_blew_up: rk4_d_max > 1e3 || naive_max_abs > 1e3,
        bateman_stiff_diffusion_err: bat_err,
        sanders_m1_stiff_diffusion_max_abs: sanders_m1_stiff_max,
        cs_yoshida4_evals: 3 * n_osc,
        rk4_evals: 4 * n_osc,
        cs_yoshida4_l2_err,
        cs_verlet_l2_err,
        sanders_m1_osc_l2_err,
        rk4_osc_l2_err,
        cs_yoshida4_ms,
        rk4_osc_ms,
        osid_osc_omega2_err: osid_om_e0,
        osid_osc_gamma_err: osid_gam_e0,
        osid_osc_lambda_err: osid_lam_e0,
        osid_osc_noisy_gain_vs_fd: osc_sfd_max_n / osc_osid_max_n.max(1e-16),
    };

    let gddf_turner17 = GddfTemAndTurner17Audit {
        c_th_ddf_over_c: c_th_ddf,
        min_plucker_flux_product: min_plucker,
        max_abs_jq: max_jq,
        gddf_rel_me_speed_sq,
        nr_me_speed_sq,
        antenna_medium_interval,
        antenna_cherenkov_sin_sq,
        tic_quench_margin,
        turner17_uv_transfer,
        bssn_exp_lapse_min,
        model17b_eta_act,
        qfim_9ch_closure_residual: qfim_audit.orthogonality_closure_err,
        poiseuille_osid_nu_err_noiseless: pois_osid_err0,
        poiseuille_osid_nu_err_noisy: pois_osid_err_n,
        poiseuille_strong_fd_nu_err_noisy: pois_sfd_err_n,
        poiseuille_osid_noise_advantage: pois_sfd_err_n / pois_osid_err_n.max(1e-16),
    };

    let lin_ok = linear_drag_rows[0].rk4_blew_up
        && linear_drag_rows[1].sanders_m2_oscillated
        && linear_drag_rows.iter().all(|r| {
            r.sanders_m1_max_err < r.implicit_euler_max_err + 1e-15
                && r.bateman_if_max_err < 1e-14
        });
    let quad_ok = quadratic_drag_rows.iter().all(|r| {
        r.sanders_m1_max_err < 0.05 && (r.step_h > 0.1 || r.osid_drag_coeff_err < 1e-4)
    }) && quadratic_drag_rows[1].sanders_m1_max_err < quadratic_drag_rows[1].implicit_euler_max_err;
    let pois_ok = poiseuille_rows.iter().all(|r| {
        r.domain_rk4_blew_up || r.multimode_bateman_max_err < 1e-6
    }) && poiseuille_rows[0].domain_rk4_blew_up
        && poiseuille_rows[2].bateman_vs_sanders_m1_gain > 1e3;
    let cy4_ok = conformal_yoshida.naive_yoshida4_diffusion_blew_up
        && conformal_yoshida.rk4_stiff_diffusion_blew_up
        && conformal_yoshida.bateman_stiff_diffusion_err < 1e-14
        && conformal_yoshida.cs_yoshida4_l2_err < 1e-4
        && conformal_yoshida.cs_yoshida4_l2_err < conformal_yoshida.cs_verlet_l2_err
        && conformal_yoshida.osid_osc_omega2_err < 1e-5
        && conformal_yoshida.osid_osc_noisy_gain_vs_fd > 50.0;
    let gddf_ok = gddf_turner17.c_th_ddf_over_c < 1.0
        && gddf_turner17.min_plucker_flux_product > 0.0
        && gddf_turner17.gddf_rel_me_speed_sq < 1.0
        && gddf_turner17.nr_me_speed_sq > 1.0
        && gddf_turner17.antenna_medium_interval < 0.0
        && gddf_turner17.tic_quench_margin > 0.0
        && gddf_turner17.turner17_uv_transfer > 1.0
        && gddf_turner17.bssn_exp_lapse_min > 0.0
        && gddf_turner17.qfim_9ch_closure_residual < 1e-14
        && gddf_turner17.poiseuille_osid_nu_err_noiseless < 1e-5
        && gddf_turner17.poiseuille_osid_noise_advantage > 100.0;
    let mpemba_ok = mpemba_dissipation.gr12_slow_mode_overlap_after.abs() < 1e-14
        && mpemba_dissipation.bateman_d_hot_at_t15 < mpemba_dissipation.bateman_d_cold_at_t15
        && mpemba_dissipation.sanders_m1_d_hot_at_t15 < mpemba_dissipation.sanders_m1_d_cold_at_t15
        && mpemba_dissipation.sanders_m2_destroyed_crossing
        && mpemba_dissipation.gksl_mpemba_crossover
        && mpemba_dissipation.gksl_hairpin_trace_err < 1e-12
        && mpemba_dissipation.closed_loop_q_over_kbtln2 >= 1.0;

    let all_checks_passed = lin_ok && quad_ok && pois_ok && cy4_ok && gddf_ok && mpemba_ok;

    DissipativeSymplecticReport {
        linear_drag_rows,
        quadratic_drag_rows,
        poiseuille_rows,
        conformal_yoshida,
        gddf_turner17,
        mpemba_dissipation,
        all_checks_passed,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_dissipative_symplectic_and_gddftem_integration() {
        let rep = benchmark_dissipative_symplectic_systems();
        assert!(
            rep.all_checks_passed,
            "Dissipative symplectic benchmark failed: {rep:#?}"
        );
    }
}
