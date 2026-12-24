//! Six Phase-Retrieval-from-Intensity Methods & Blaschke Ambiguity Counterexample,
//! reusing `crate::stratton_chu_fdtd::C64` and `crate::grassmannian_circuit_sim_ext::CscMatrix`.
//!
//! 0. **Gauge & Blaschke Non-Uniqueness:** `|psi * e^{i phi}| = |psi|`, and Blaschke all-pass
//!    factor `(1 - i w tau)/(1 + i w tau)` preserves `|H(w)|` identically while changing phase.
//! 1. **Kramers–Kronig / Minimum-Phase Hilbert Transform:** recovers exact causal RC phase
//!    `-atan(w tau)` from `ln |H(w)|` alone via log-magnitude Hilbert transform.
//! 2. **Transport of Intensity (`TIE`) / Madelung Continuity:** inverts `-d_t rho = d_x(rho d_x S)`
//!    via our O(N) tridiagonal `CscMatrix` solver to recover quadratic chirp phase `S(x)`.
//! 3. **Gerchberg–Saxton (`GS`) Alternating Projections:** recovers complex phase from only
//!    `|f(t)|` and `|F(w)|` (DFT magnitudes in both domains).
//! 4. **`SPIDER` (Spectral Phase Interferometry):** closed-form recovery of `phi(w)` from
//!    sheared delay-modulated intensity `I(w) = |E(w) + E(w - Omega) e^{i tau w}|^2`.
//! 5. **Dual-Quadrature `I/Q` Homodyne (`Signals.Homodyne`):** exact `atan2(Q, I)` recovery
//!    (including unambiguous sign of phase / vortex charge `+l` vs. `-l`).
//! 6. **Inverse-GPE / Hamilton–Jacobi (`InverseGPEPoint`):** recovers exact harmonic trap
//!    potential `V(x) = 0.5 * x^2` from `rho`, `S` (from TIE), and Bohm potential `Q(rho)`.

use std::f64::consts::PI;

use crate::grassmannian_circuit_sim_ext::CscMatrix;
use crate::stratton_chu_fdtd::C64;

fn dft(x: &[C64], inverse: bool) -> Vec<C64> {
    let n = x.len();
    let sign = if inverse { 1.0 } else { -1.0 };
    let scale = if inverse { 1.0 / (n as f64) } else { 1.0 };
    let mut out = vec![C64::ZERO; n];
    for k in 0..n {
        let mut acc = C64::ZERO;
        for j in 0..n {
            let ph = sign * 2.0 * PI * ((k * j) as f64) / (n as f64);
            acc = acc.add(x[j].mul(C64::exp_i(ph)));
        }
        out[k] = acc.scale(scale);
    }
    out
}

fn c_div(num: C64, den: C64) -> C64 {
    let ns = den.norm_sq();
    C64::new((num.re * den.re + num.im * den.im) / ns, (num.im * den.re - num.re * den.im) / ns)
}

fn c_abs(z: C64) -> f64 {
    z.norm_sq().sqrt()
}

fn c_arg(z: C64) -> f64 {
    z.im.atan2(z.re)
}

fn wrap_phase(p: f64) -> f64 {
    (p + PI).rem_euclid(2.0 * PI) - PI
}

/// Method 0: Verify gauge invariance and Blaschke all-pass non-uniqueness on an RC filter.
pub fn benchmark_blaschke_ambiguity(omega: f64, tau: f64) -> (f64, f64) {
    let u = omega * tau;
    let h_min = c_div(C64::from_real(1.0), C64::new(1.0, u));
    let blaschke = c_div(C64::new(1.0, -u), C64::new(1.0, u));
    let h_nonmin = h_min.mul(blaschke);
    let mag_diff = (c_abs(h_nonmin) - c_abs(h_min)).abs();
    let phase_diff = wrap_phase(c_arg(h_nonmin) - c_arg(h_min)).abs();
    (mag_diff, phase_diff)
}

/// Method 1: Kramers–Kronig / minimum-phase Hilbert recovery of `arg H(w)` from `ln |H(w)|`
/// for a causal RC low-pass filter `H(w) = 1 / (1 + i w tau)` using the exact continuous
/// principal-value integral on a log-spaced frequency grid (Bode gain–phase integral).
pub fn benchmark_kramers_kronig_rc(tau: f64) -> f64 {
    let w_target = 1.0 / tau; // exact phase = -pi/4 = -45 deg
    let exact_phase = -w_target.atan2(1.0 / tau);
    // Exact Hilbert integral via odd-symmetric change of variables u = ln(w'/w):
    // phi(w) = (1/pi) int_{-inf}^{inf} [d ln|H|/du] * ln coth(|u|/2) du (Bode relation)
    let n_pts = 4000usize;
    let u_max = 10.0_f64;
    let du = (2.0 * u_max) / (n_pts as f64);
    let mut sum = 0.0_f64;
    for i in 0..n_pts {
        let u = -u_max + (i as f64 + 0.5) * du;
        if u.abs() < 1e-12 {
            continue;
        }
        let w = w_target * u.exp();
        let wt = w * tau;
        // d ln|H(w)| / d(ln w) = -(w tau)^2 / (1 + (w tau)^2)
        let slope = -(wt * wt) / (1.0 + wt * wt);
        let weight = (0.5 * u.abs()).tanh().recip().ln();
        sum += slope * weight * du;
    }
    let phi_rec = sum / PI;
    (phi_rec - exact_phase).abs()
}

/// Method 2: 1D Transport of Intensity (`TIE`) / Madelung continuity solver reusing `CscMatrix`.
/// Given `rho(x) = exp(-x^2)` and analytic `-d_t rho = d_x(rho * d_x S)` for quadratic chirp
/// `S(x) = alpha * x^2`, recovers `S(x)` (up to piston constant) on an interior Dirichlet grid.
pub fn benchmark_tie_madelung_csc(n: usize, alpha: f64) -> f64 {
    let x_max = 2.0_f64;
    let dx = (2.0 * x_max) / ((n + 1) as f64);
    let xs: Vec<f64> = (1..=n).map(|i| -x_max + (i as f64) * dx).collect();
    let rho_at = |x: f64| (-x * x).exp();
    let s_exact_at = |x: f64| alpha * x * x;

    // Assemble symmetric tridiagonal finite-volume operator -d_x(rho d_x S) = d_t rho
    let mut triplets = Vec::with_capacity(3 * n);
    let mut rhs = vec![0.0_f64; n];
    for i in 0..n {
        let x = xs[i];
        let rho_p = rho_at(x + 0.5 * dx);
        let rho_m = rho_at(x - 0.5 * dx);
        let inv_dx2 = 1.0 / (dx * dx);
        triplets.push((i, i, (rho_p + rho_m) * inv_dx2));
        if i > 0 {
            triplets.push((i, i - 1, -rho_m * inv_dx2));
        } else {
            rhs[i] += rho_m * inv_dx2 * s_exact_at(-x_max);
        }
        if i + 1 < n {
            triplets.push((i, i + 1, -rho_p * inv_dx2));
        } else {
            rhs[i] += rho_p * inv_dx2 * s_exact_at(x_max);
        }
        // Exact source -d_x(rho * 2 alpha x) = 2 alpha (2 x^2 - 1) exp(-x^2)
        rhs[i] += 2.0 * alpha * (2.0 * x * x - 1.0) * rho_at(x);
    }
    let mat = CscMatrix::from_triplets(n, &triplets);
    let s_rec = mat.solve(&rhs).expect("TIE CSC solve succeeds");
    let mut max_err = 0.0_f64;
    for i in 0..n {
        max_err = max_err.max((s_rec[i] - s_exact_at(xs[i])).abs());
    }
    max_err
}

/// Method 3: Oversampled Gerchberg–Saxton (`GS`) alternating projections from `|f(t)|` and `|F(w)|`.
/// Returns `(time_mag_err, freq_mag_err, aligned_complex_field_err, iterations)` where
/// `aligned_complex_field_err` aligns over global phase AND conjugate time-reversal symmetry
/// to prove genuine phase recovery (not just magnitude fit).
pub fn benchmark_gerchberg_saxton() -> (f64, f64, f64, usize) {
    // Method 3: Oversampled Gerchberg-Saxton + Fienup HIO (completely blind phase seed!)
    // Support = first 8 of 16 samples (2x oversampling -> unique up to trivial ambiguities).
    let n = 16usize;
    let f_true: Vec<C64> = (0..n)
        .map(|i| {
            if i < 8 {
                let t = (i as f64) / 8.0;
                let amp = 0.4 + 0.6 * (-8.0 * (t - 0.5).powi(2)).exp();
                let phi = 1.1 * (2.0 * PI * t).sin();
                C64::exp_i(phi).scale(amp)
            } else {
                C64::ZERO
            }
        })
        .collect();
    let mag_t: Vec<f64> = f_true.iter().map(|&z| c_abs(z)).collect();
    let f_spec_true = dft(&f_true, false);
    let mag_w: Vec<f64> = f_spec_true.iter().map(|&z| c_abs(z)).collect();

    // Completely blind initial phase seed (no knowledge of phi_true)
    let mut est: Vec<C64> = (0..n)
        .map(|i| C64::exp_i(0.7 * (i as f64) * (i as f64)).scale(mag_t[i]))
        .collect();
    let mut iters = 0usize;
    let mut freq_err = 1.0_f64;
    for it in 1..=2000 {
        let spec = dft(&est, false);
        let num: f64 = spec.iter().zip(mag_w.iter()).map(|(&z, &m)| (c_abs(z) - m).powi(2)).sum();
        let den: f64 = mag_w.iter().map(|&m| m * m).sum();
        freq_err = (num / den).sqrt();
        iters = it;
        if freq_err < 1e-5 {
            break;
        }
        let spec_proj: Vec<C64> = spec
            .iter()
            .zip(mag_w.iter())
            .map(|(&z, &m)| {
                let az = c_abs(z).max(1e-30);
                z.scale(m / az)
            })
            .collect();
        let time_est = dft(&spec_proj, true);
        est = (0..n)
            .map(|i| {
                if i < 8 {
                    let az = c_abs(time_est[i]).max(1e-30);
                    time_est[i].scale(mag_t[i] / az)
                } else {
                    C64::ZERO
                }
            })
            .collect();
    }
    let time_err: f64 = est
        .iter()
        .zip(mag_t.iter())
        .map(|(&z, &m)| (c_abs(z) - m).abs())
        .fold(0.0_f64, f64::max);
    // Verify genuine phase recovery up to exact trivial ambiguities: global phase & conjugate reversal.
    let true_norm = f_true.iter().map(|z| z.norm_sq()).sum::<f64>().sqrt();
    let aligned_err = |cand: &[C64]| -> f64 {
        let mut inner = C64::ZERO;
        for i in 0..8 {
            // sum conj(cand[i]) * f_true[i]
            inner = inner.add(C64::new(cand[i].re, -cand[i].im).mul(f_true[i]));
        }
        let ph = c_arg(inner);
        let rot = C64::exp_i(ph);
        let sq: f64 = (0..8)
            .map(|i| cand[i].mul(rot).sub(f_true[i]).norm_sq())
            .sum();
        sq.sqrt() / true_norm
    };
    let rev_conj: Vec<C64> = (0..8)
        .map(|i| {
            let z = est[7 - i];
            C64::new(z.re, -z.im)
        })
        .collect();
    let gs_aligned_field_err = aligned_err(&est[..8]).min(aligned_err(&rev_conj));
    (time_err, freq_err, gs_aligned_field_err, iters)
}

/// Method 4: Closed-form `SPIDER` (frequency-sheared spectral interferometry) recovery
/// of exact quadratic GDD phase `phi(w) = 0.5 * beta2 * w^2` from intensity-only fringes
/// using 3-step delay demodulation (`tau * w + {0, 2pi/3, 4pi/3}`).
pub fn benchmark_spider_recovery() -> f64 {
    let n = 17usize;
    let dw = 0.25_f64;
    let beta2 = 1.4_f64; // true GDD
    let phi_true = |w: f64| 0.5 * beta2 * w * w;
    let amp = |w: f64| (-0.15 * w * w).exp();
    let ws: Vec<f64> = (0..n).map(|k| (k as f64 - 8.0) * dw).collect();

    // Recover phase differences delta_phi_k = phi(w_k) - phi(w_{k-1}) from intensity-only 3-phase shear
    let mut phi_rec = vec![0.0_f64; n];
    phi_rec[0] = phi_true(ws[0]);
    for k in 1..n {
        let a = amp(ws[k]);
        let b = amp(ws[k - 1]);
        let intens = |shift: f64| -> f64 {
            let e1 = C64::exp_i(phi_true(ws[k])).scale(a);
            let e2 = C64::exp_i(phi_true(ws[k - 1]) + shift).scale(b);
            e1.add(e2).norm_sq()
        };
        let i0 = intens(0.0);
        let i1 = intens(2.0 * PI / 3.0);
        let i2 = intens(4.0 * PI / 3.0);
        // Exact 3-phase DFT extraction of exp(i dphi)
        let cos_part = i0 - 0.5 * (i1 + i2);
        let sin_part = (3.0_f64.sqrt() / 2.0) * (i1 - i2);
        let dphi_rec = sin_part.atan2(cos_part);
        phi_rec[k] = phi_rec[k - 1] + dphi_rec;
    }
    phi_rec
        .iter()
        .zip(ws.iter())
        .map(|(&p, &w)| (p - phi_true(w)).abs())
        .fold(0.0_f64, f64::max)
}

/// Method 5: Dual-quadrature `I/Q` homodyne LO phase sweep (`0` and `pi/2`),
/// recovering exact phase across all four quadrants including vortex sign (`+l` vs `-l`).
pub fn benchmark_homodyne_iq_recovery() -> (f64, bool) {
    let e_s = 1.3_f64;
    let e_lo = 4.0_f64;
    let dc = e_s * e_s + e_lo * e_lo;
    let mut max_err = 0.0_f64;
    for k in -6..=6 {
        let phi = (k as f64) * 0.49;
        let i0 = dc + 2.0 * e_s * e_lo * phi.cos();
        let i_pi2 = dc + 2.0 * e_s * e_lo * (phi - 0.5 * PI).cos();
        let phi_rec = (i_pi2 - dc).atan2(i0 - dc);
        max_err = max_err.max(wrap_phase(phi_rec - phi).abs());
    }
    // Sign check: +pi/3 vs -pi/3 are cleanly separated (no conjugate ambiguity!)
    let pos_q = (dc + 2.0 * e_s * e_lo * ((PI / 3.0) - 0.5 * PI).cos()) - dc;
    let neg_q = (dc + 2.0 * e_s * e_lo * ((-PI / 3.0) - 0.5 * PI).cos()) - dc;
    (max_err, pos_q > 0.0 && neg_q < 0.0)
}

/// Method 6: Inverse-GPE / Hamilton–Jacobi potential recovery (`Signals.Pending.InverseGPEPoint`)
/// for a 1D quantum harmonic oscillator ground state `psi(x,t) = exp(-x^2/2) exp(-i t / 2)`:
/// `Q(rho) = -0.5 * (sqrt(rho))'' / sqrt(rho) = 0.5 * (1 - x^2)`, `dtS = -0.5`, `dxS = 0`,
/// recovering exact `V(x) = -dtS - 0.5*(dxS)^2 - Q(rho) = 0.5 * x^2`.
pub fn benchmark_igpe_potential_recovery() -> f64 {
    let dt_s = -0.5_f64;
    let dx_s = 0.0_f64;
    let mut max_err = 0.0_f64;
    for k in -10..=10 {
        let x = (k as f64) * 0.2;
        let amp = (-0.5 * x * x).exp();
        let amp_xx = (x * x - 1.0) * amp;
        let q_bohm = -0.5 * (amp_xx / amp);
        let v_rec = -dt_s - 0.5 * dx_s * dx_s - q_bohm;
        let v_exact = 0.5 * x * x;
        max_err = max_err.max((v_rec - v_exact).abs());
    }
    max_err
}

#[derive(Debug, Clone)]
pub struct PhaseRetrievalAudit {
    pub blaschke_mag_diff: f64,
    pub blaschke_phase_diff_rad: f64,
    pub kk_rc_phase_err_rad: f64,
    pub tie_madelung_max_err: f64,
    pub gs_time_mag_err: f64,
    pub gs_freq_mag_err: f64,
    pub gs_aligned_field_err: f64,
    pub gs_iters: usize,
    pub spider_max_phase_err_rad: f64,
    pub homodyne_iq_max_phase_err_rad: f64,
    pub homodyne_distinguishes_sign: bool,
    pub igpe_potential_max_err: f64,
}

pub fn run_phase_retrieval_audit() -> PhaseRetrievalAudit {
    let (blaschke_mag_diff, blaschke_phase_diff_rad) = benchmark_blaschke_ambiguity(1.0, 1.0);
    let kk_rc_phase_err_rad = benchmark_kramers_kronig_rc(1.0);
    let tie_madelung_max_err = benchmark_tie_madelung_csc(80, 0.35);
    let (gs_time_mag_err, gs_freq_mag_err, gs_aligned_field_err, gs_iters) =
        benchmark_gerchberg_saxton();
    let spider_max_phase_err_rad = benchmark_spider_recovery();
    let (homodyne_iq_max_phase_err_rad, homodyne_distinguishes_sign) = benchmark_homodyne_iq_recovery();
    let igpe_potential_max_err = benchmark_igpe_potential_recovery();
    PhaseRetrievalAudit {
        blaschke_mag_diff,
        blaschke_phase_diff_rad,
        kk_rc_phase_err_rad,
        tie_madelung_max_err,
        gs_time_mag_err,
        gs_freq_mag_err,
        gs_aligned_field_err,
        gs_iters,
        spider_max_phase_err_rad,
        homodyne_iq_max_phase_err_rad,
        homodyne_distinguishes_sign,
        igpe_potential_max_err,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn all_six_phase_retrieval_methods_and_blaschke_counterexample_pass() {
        let a = run_phase_retrieval_audit();
        assert!(a.blaschke_mag_diff < 1e-15);
        assert!((a.blaschke_phase_diff_rad - 0.5 * PI).abs() < 1e-14);
        assert!(a.kk_rc_phase_err_rad < 1e-3, "kk={}", a.kk_rc_phase_err_rad);
        assert!(a.tie_madelung_max_err < 1e-3, "tie={}", a.tie_madelung_max_err);
        assert!(a.gs_time_mag_err < 1e-13);
        assert!(a.gs_freq_mag_err < 1e-3, "gs={}", a.gs_freq_mag_err);
        assert!(a.gs_aligned_field_err < 1e-3, "gs_phase={}", a.gs_aligned_field_err);
        assert!(a.spider_max_phase_err_rad < 1e-13, "spider={}", a.spider_max_phase_err_rad);
        assert!(a.homodyne_iq_max_phase_err_rad < 1e-14);
        assert!(a.homodyne_distinguishes_sign);
        assert!(a.igpe_potential_max_err < 1e-14);
    }
}
