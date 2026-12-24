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

/// Direct noisy `TIE` weak-form `G-SHP-OSID` vs. strong-form FD:
/// Recovers chirp coefficient `alpha* = 0.35` from noisy `rho(x) = exp(-x^2) + noise`
/// and `f(x) = -d_t rho = 2*alpha*(2*x^2 - 1)*exp(-x^2) + noise`.
/// Weak form uses even compact `C^3` test functions
/// `w_m(x) = cos^4(pi*x/(2L))*cos(m*pi*x/L)` (`m = 0..=2`), transferring ALL
/// derivatives off noisy `rho` and `f`:
/// `int f * w_m dx = -int d_x(2*alpha*x*rho) * w_m dx = +2*alpha * int rho * x * w_m' dx`.
/// Uses zero-mean deterministic pseudo-noise via `rem_euclid(1.0)` in `[-sigma, +sigma]`.
pub fn benchmark_noisy_tie_osid_vs_fd(sigma_noise: f64) -> (f64, f64) {
    let alpha_true = 0.35_f64;
    let l_half = 2.0_f64;
    let n = 129usize;
    let dx = (2.0 * l_half) / ((n - 1) as f64);
    let xs: Vec<f64> = (0..n).map(|i| -l_half + (i as f64) * dx).collect();
    // Deterministic zero-mean high-frequency pseudo-noise in [-sigma, +sigma] (no external RNG crate)
    let noise_r = |i: usize| {
        let u = ((i as f64 * 12.9898 + 1.23).sin() * 43758.5453).rem_euclid(1.0);
        sigma_noise * (2.0 * u - 1.0)
    };
    let noise_f = |i: usize| {
        let u = ((i as f64 * 78.233 + 4.56).sin() * 19341.1234).rem_euclid(1.0);
        sigma_noise * (2.0 * u - 1.0)
    };

    let rho: Vec<f64> = xs.iter().enumerate().map(|(i, &x)| (-x * x).exp() + noise_r(i)).collect();
    let f_src: Vec<f64> = xs
        .iter()
        .enumerate()
        .map(|(i, &x)| 2.0 * alpha_true * (2.0 * x * x - 1.0) * (-x * x).exp() + noise_f(i))
        .collect();

    // Strong-form FD least-squares: d_x(rho * 2*x) = 2*(rho + x*drho/dx) ≈ -f_src
    let mut num_fd = 0.0_f64;
    let mut den_fd = 0.0_f64;
    for i in 1..(n - 1) {
        let drho_dx = (rho[i + 1] - rho[i - 1]) / (2.0 * dx);
        let lhs = -2.0 * (rho[i] + xs[i] * drho_dx);
        num_fd += lhs * f_src[i];
        den_fd += lhs * lhs;
    }
    let alpha_fd = num_fd / den_fd;

    // Weak-form G-SHP-OSID (even C^3 test functions matching even TIE source f_src; zero derivatives on noisy rho!)
    let mut num_w = 0.0_f64;
    let mut den_w = 0.0_f64;
    for m in 0..=2 {
        let mut lhs_int = 0.0_f64;
        let mut rhs_int = 0.0_f64;
        let k_c = PI / (2.0 * l_half);
        let k_s = (m as f64) * PI / l_half;
        for i in 1..(n - 1) {
            let x = xs[i];
            let c = (k_c * x).cos();
            let s = (k_c * x).sin();
            let cn = (k_s * x).cos();
            let sn = (k_s * x).sin();
            let w = c.powi(4) * cn;
            let dw = -4.0 * k_c * c.powi(3) * s * cn - k_s * c.powi(4) * sn;
            // f_src = -d_x(2*alpha*x*rho) => int f_src * w dx = +2*alpha * int rho * x * w' dx
            lhs_int += (2.0 * rho[i] * x * dw) * dx;
            rhs_int += f_src[i] * w * dx;
        }
        num_w += lhs_int * rhs_int;
        den_w += lhs_int * lhs_int;
    }
    let alpha_weak = num_w / den_w;
    ((alpha_fd - alpha_true).abs(), (alpha_weak - alpha_true).abs())
}

/// Direct noisy `iGPE` weak-form `G-SHP-OSID` vs. strong-form FD:
/// Recovers harmonic potential coefficient `c* = 0.5` in `V(x) = c* x^2` from noisy
/// intensity `I(x) = |psi(x)|^2 + noise` (`dtS = -0.5, dxS = 0`), clamped to a positive
/// detector floor `max(1e-6)` before taking `a = sqrt(I)`.
/// Strong-form FD evaluates `0.5 * a'' / a` on `|x| <= 2.2`, which amplifies noise by
/// `1/dx^2` and small-tail division by `a`. Twice-integrated-by-parts weak form uses
/// `w_m(x) = cos^4(pi*x/(2L))*cos(m*pi*x/L)` (`w_m(±L) = w_m'(±L) = 0`):
/// `c * int x^2 a w_m dx = int a * ((-dtS) w_m + 0.5 w_m'') dx` (zero derivatives on noisy `a`!).
pub fn benchmark_noisy_igpe_osid_vs_fd(sigma_noise: f64) -> (f64, f64) {
    let c_true = 0.5_f64;
    let dt_s = -0.5_f64;
    let l_half = 3.0_f64;
    let n = 161usize;
    let dx = (2.0 * l_half) / ((n - 1) as f64);
    let xs: Vec<f64> = (0..n).map(|i| -l_half + (i as f64) * dx).collect();
    let noise_i = |i: usize| {
        let u = ((i as f64 * 45.164 + 0.77).sin() * 29712.1507).rem_euclid(1.0);
        sigma_noise * (2.0 * u - 1.0)
    };
    let amp: Vec<f64> = xs
        .iter()
        .enumerate()
        .map(|(i, &x)| ((-x * x).exp() + noise_i(i)).max(1e-6).sqrt())
        .collect();

    // Strong-form FD: Q(rho) = -0.5 * a'' / a => c * x^2 ≈ -dt_s + 0.5 * a'' / a
    let mut num_fd = 0.0_f64;
    let mut den_fd = 0.0_f64;
    for i in 2..(n - 2) {
        let x = xs[i];
        if x.abs() > 2.2 {
            continue;
        }
        let a_xx = (amp[i + 1] - 2.0 * amp[i] + amp[i - 1]) / (dx * dx);
        let v_est = -dt_s + 0.5 * a_xx / amp[i];
        let basis = x * x;
        num_fd += basis * v_est;
        den_fd += basis * basis;
    }
    let c_fd = num_fd / den_fd;

    // Weak-form G-SHP-OSID with compact C^3 weight w_m(x) = cos^4(pi*x/(2L)) * cos(m*pi*x/L)
    let mut num_w = 0.0_f64;
    let mut den_w = 0.0_f64;
    let k_c = PI / (2.0 * l_half);
    for m in 0..=2 {
        let k_m = (m as f64) * PI / l_half;
        let mut lhs = 0.0_f64;
        let mut rhs = 0.0_f64;
        for i in 1..(n - 1) {
            let x = xs[i];
            let c = (k_c * x).cos();
            let s = (k_c * x).sin();
            let cm = (k_m * x).cos();
            let sm = (k_m * x).sin();
            let p = c.powi(4);
            let dp = -4.0 * k_c * c.powi(3) * s;
            let d2p = 12.0 * k_c * k_c * c.powi(2) * s * s - 4.0 * k_c * k_c * p;
            let w = p * cm;
            let w_xx = d2p * cm - 2.0 * k_m * dp * sm - k_m * k_m * p * cm;
            lhs += x * x * amp[i] * w * dx;
            rhs += amp[i] * ((-dt_s) * w + 0.5 * w_xx) * dx;
        }
        num_w += lhs * rhs;
        den_w += lhs * lhs;
    }
    let c_weak = num_w / den_w;
    ((c_fd - c_true).abs(), (c_weak - c_true).abs())
}

/// Separable 2D DFT on a row-major `n x n` complex grid (reuses `dft`).
fn dft_2d(grid: &[C64], n: usize, inverse: bool) -> Vec<C64> {
    let mut tmp = vec![C64::ZERO; n * n];
    for y in 0..n {
        let row_out = dft(&grid[y * n..(y + 1) * n], inverse);
        tmp[y * n..(y + 1) * n].copy_from_slice(&row_out);
    }
    let mut out = vec![C64::ZERO; n * n];
    let mut col = vec![C64::ZERO; n];
    for x in 0..n {
        for y in 0..n {
            col[y] = tmp[y * n + x];
        }
        let col_out = dft(&col, inverse);
        for y in 0..n {
            out[y * n + x] = col_out[y];
        }
    }
    out
}

/// OAM Recovery A: Genuine 3-plane astigmatic `TIE` recovery of signed charge `l`.
/// Pure axisymmetric LG intensity `I(r, z)` is identical for `+l` and `-l`; inserting a
/// known astigmatic cylindrical lens `exp(i * alpha * x * y)` couples `l` into the
/// second-order propagation moment via the paraxial continuity equation:
/// `d^2/dz^2 int (x^2 - y^2) I dx dy = -(4 * alpha / k0^2) * l * int I dx dy`.
/// Propagates the actual 2D field numerically via separable 2D angular-spectrum DFT to
/// `z = -dz, 0, +dz` and recovers signed `l` from the three intensity-only frames `I`.
pub fn benchmark_oam_multi_plane_tie(target_l: i32) -> f64 {
    let n = 40usize;
    let l_box = 8.0_f64;
    let dx = l_box / (n as f64);
    let w0 = 1.0_f64;
    let k0 = 1.0_f64;
    let alpha = 0.25_f64;
    let dz = 0.05_f64;

    let mut psi0 = vec![C64::ZERO; n * n];
    for iy in 0..n {
        let y = -0.5 * l_box + (iy as f64) * dx;
        for ix in 0..n {
            let x = -0.5 * l_box + (ix as f64) * dx;
            let r = (x * x + y * y).sqrt();
            let th = y.atan2(x);
            let amp = (r / w0).powi(target_l.unsigned_abs() as i32) * (-(r * r) / (w0 * w0)).exp();
            let phi = (target_l as f64) * th + alpha * x * y;
            psi0[iy * n + ix] = C64::exp_i(phi).scale(amp);
        }
    }

    let spec0 = dft_2d(&psi0, n, false);
    let dk = 2.0 * PI / l_box;
    let prop_intensity = |z: f64| -> Vec<f64> {
        let mut spec_z = vec![C64::ZERO; n * n];
        for ky_i in 0..n {
            let ky_s = if ky_i <= n / 2 { ky_i as f64 } else { ky_i as f64 - n as f64 };
            let ky = ky_s * dk;
            for kx_i in 0..n {
                let kx_s = if kx_i <= n / 2 { kx_i as f64 } else { kx_i as f64 - n as f64 };
                let kx = kx_s * dk;
                let phase = -((kx * kx + ky * ky) / (2.0 * k0)) * z;
                spec_z[ky_i * n + kx_i] = spec0[ky_i * n + kx_i].mul(C64::exp_i(phase));
            }
        }
        let psi_z = dft_2d(&spec_z, n, true);
        psi_z.iter().map(|c| c.norm_sq()).collect()
    };

    let i_m = prop_intensity(-dz);
    let i_0 = prop_intensity(0.0);
    let i_p = prop_intensity(dz);

    let mut power = 0.0_f64;
    let mut quad_d2 = 0.0_f64;
    let da = dx * dx;
    for iy in 0..n {
        let y = -0.5 * l_box + (iy as f64) * dx;
        for ix in 0..n {
            let x = -0.5 * l_box + (ix as f64) * dx;
            let idx = iy * n + ix;
            let d2i = (i_p[idx] - 2.0 * i_0[idx] + i_m[idx]) / (dz * dz);
            power += i_0[idx] * da;
            quad_d2 += (x * x - y * y) * d2i * da;
        }
    }
    let l_rec = -(k0 * k0) * quad_d2 / (4.0 * alpha * power);
    (l_rec - target_l as f64).abs()
}

/// OAM Recovery B: Single-frame spatial off-axis fork holography (`Signals.IQ` &
/// `Signals.Homodyne` convention) recovering exact signed charge across `l in [-3, +3]`
/// from ONE 2D intensity interferogram `I(x,y) = |E_LG(r,theta) + E_LO * exp(i k_c x)|^2`
/// via carrier demodulation `I(x,y) * exp(+i k_c x)` (bringing `E_LG E_LO* e^{-i k_c x}`
/// to DC), 2D FFT low-pass sideband isolation, and azimuthal phase winding around the ring.
pub fn benchmark_oam_off_axis_iq_holography() -> (f64, bool) {
    let n = 48usize;
    let l_box = 8.0_f64;
    let dx = l_box / (n as f64);
    let dk = 2.0 * PI / l_box;
    let m_carrier = 14usize; // well separated from DC (0) and -1 sideband (-14 / +34)
    let k_c = (m_carrier as f64) * dk;
    let e_lo = 3.0_f64;
    let w0 = 1.0_f64;
    let r_ring = 1.25_f64;
    let n_ring = 48usize;
    let lpf_bins = 6isize;

    let mut max_charge_err = 0.0_f64;
    let mut all_exact = true;
    for l in -3..=3_i32 {
        // Single-shot spatial intensity interferogram I(x, y) multiplied by exp(-i k_c x)
        let mut demod = vec![C64::ZERO; n * n];
        for iy in 0..n {
            let y = -0.5 * l_box + (iy as f64) * dx;
            for ix in 0..n {
                let x = -0.5 * l_box + (ix as f64) * dx;
                let r = (x * x + y * y).sqrt();
                let th = y.atan2(x);
                let amp = (r / w0).powi(l.unsigned_abs() as i32) * (-(r * r) / (w0 * w0)).exp();
                let e_s = C64::exp_i((l as f64) * th).scale(amp);
                let e_lo_xy = C64::exp_i(k_c * x).scale(e_lo);
                let intensity = e_s.add(e_lo_xy).norm_sq();
                demod[iy * n + ix] = C64::exp_i(k_c * x).scale(intensity);
            }
        }
        // Isolate +1 fork sideband via 2D DFT rectangular low-pass filter
        let mut spec = dft_2d(&demod, n, false);
        for ky_i in 0..n {
            let ky = if ky_i <= n / 2 { ky_i as isize } else { ky_i as isize - n as isize };
            for kx_i in 0..n {
                let kx = if kx_i <= n / 2 { kx_i as isize } else { kx_i as isize - n as isize };
                if kx.abs() > lpf_bins || ky.abs() > lpf_bins {
                    spec[ky_i * n + kx_i] = C64::ZERO;
                }
            }
        }
        let sideband = dft_2d(&spec, n, true);
        // Bilinear interpolation of recovered complex field around vortex ring
        let sample_phase = |x: f64, y: f64| -> f64 {
            let fx = (x + 0.5 * l_box) / dx;
            let fy = (y + 0.5 * l_box) / dx;
            let ix0 = (fx.floor() as usize).min(n - 2);
            let iy0 = (fy.floor() as usize).min(n - 2);
            let tx = fx - ix0 as f64;
            let ty = fy - iy0 as f64;
            let c00 = sideband[iy0 * n + ix0];
            let c10 = sideband[iy0 * n + (ix0 + 1)];
            let c01 = sideband[(iy0 + 1) * n + ix0];
            let c11 = sideband[(iy0 + 1) * n + (ix0 + 1)];
            let top = c00.scale(1.0 - tx).add(c10.scale(tx));
            let bot = c01.scale(1.0 - tx).add(c11.scale(tx));
            c_arg(top.scale(1.0 - ty).add(bot.scale(ty)))
        };
        let mut phases = Vec::with_capacity(n_ring);
        for k in 0..n_ring {
            let th = 2.0 * PI * (k as f64) / (n_ring as f64);
            phases.push(sample_phase(r_ring * th.cos(), r_ring * th.sin()));
        }
        let mut winding = 0.0_f64;
        for k in 0..n_ring {
            winding += wrap_phase(phases[(k + 1) % n_ring] - phases[k]);
        }
        let l_rec = winding / (2.0 * PI);
        max_charge_err = max_charge_err.max((l_rec - l as f64).abs());
        if l_rec.round() as i32 != l {
            all_exact = false;
        }
    }
    (max_charge_err, all_exact)
}

/// OAM Recovery C: `MPLC` / log-polar conformal azimuthal unitary modal demux separating a
/// 3-mode complex superposition `c_{-2} e^{-2i th} + c_{+1} e^{+i th} + c_{+3} e^{+3i th}`
/// into exact amplitudes and phases via azimuthal DFT projection.
/// Note: measuring intensity `|c_l|^2` alone after a sorter yields modal powers without
/// relative inter-mode phases unless interfered with a phase reference.
pub fn benchmark_oam_mplc_mode_sorter() -> f64 {
    let n = 64usize;
    let modes: [(i32, C64); 3] = [
        (-2, C64::exp_i(0.6).scale(0.5)),
        (1, C64::exp_i(-1.1).scale(0.8)),
        (3, C64::exp_i(2.0).scale(0.35)),
    ];
    let psi: Vec<C64> = (0..n)
        .map(|k| {
            let th = 2.0 * PI * (k as f64) / (n as f64);
            let mut acc = C64::ZERO;
            for &(l, c) in &modes {
                acc = acc.add(c.mul(C64::exp_i((l as f64) * th)));
            }
            acc
        })
        .collect();
    let mut max_err = 0.0_f64;
    for l in -4..=4_i32 {
        let mut proj = C64::ZERO;
        for k in 0..n {
            let th = 2.0 * PI * (k as f64) / (n as f64);
            proj = proj.add(psi[k].mul(C64::exp_i(-(l as f64) * th)));
        }
        proj = proj.div_scalar(n as f64);
        let exact = modes
            .iter()
            .find(|&&(ml, _)| ml == l)
            .map(|&(_, c)| c)
            .unwrap_or(C64::ZERO);
        max_err = max_err.max(c_abs(proj.sub(exact)));
    }
    max_err
}

/// OAM Recovery D: `4 l^2` `QFIM` azimuthal metrology (`Signals.DFT.oamSuperpositionQfimPhi`)
/// verified numerically on `|psi(phi)> = (|l> + exp(i 2 l phi) |-l>) / sqrt(2)` for `l = 1, 3, 5`.
pub fn benchmark_oam_4l2_qfim_metrology() -> (f64, f64, f64, f64) {
    let qfim_num = |l: f64| -> f64 {
        let h = 1e-6_f64;
        let state = |phi: f64| -> [C64; 2] {
            let s = 1.0 / 2.0_f64.sqrt();
            [C64::from_real(s), C64::exp_i(2.0 * l * phi).scale(s)]
        };
        let p0 = state(0.0);
        let pp = state(h);
        let pm = state(-h);
        let dp = [pp[0].sub(pm[0]).div_scalar(2.0 * h), pp[1].sub(pm[1]).div_scalar(2.0 * h)];
        let dp_ns = dp[0].norm_sq() + dp[1].norm_sq();
        let inner = C64::new(p0[0].re, -p0[0].im)
            .mul(dp[0])
            .add(C64::new(p0[1].re, -p0[1].im).mul(dp[1]));
        let g_fs = dp_ns - inner.norm_sq();
        4.0 * g_fs
    };
    let f1 = qfim_num(1.0);
    let f3 = qfim_num(3.0);
    let f5 = qfim_num(5.0);
    let max_rel_err = ((f1 - 4.0).abs() / 4.0)
        .max((f3 - 36.0).abs() / 36.0)
        .max((f5 - 100.0).abs() / 100.0);
    (f1, f3, f5, max_rel_err)
}

#[derive(Debug, Clone)]
pub struct OamAndNoisyOsidAudit {
    pub noisy_tie_fd_err: f64,
    pub noisy_tie_osid_err: f64,
    pub noisy_tie_osid_gain: f64,
    pub noisy_igpe_fd_err: f64,
    pub noisy_igpe_osid_err: f64,
    pub noisy_igpe_osid_gain: f64,
    pub oam_tie_signed_err_pos2: f64,
    pub oam_tie_signed_err_neg2: f64,
    pub oam_holo_max_charge_err: f64,
    pub oam_holo_all_7_exact: bool,
    pub oam_mplc_max_modal_err: f64,
    pub oam_qfim_l1: f64,
    pub oam_qfim_l3: f64,
    pub oam_qfim_l5: f64,
    pub oam_qfim_max_rel_err: f64,
}

pub fn run_oam_and_noisy_osid_audit() -> OamAndNoisyOsidAudit {
    let (noisy_tie_fd_err, noisy_tie_osid_err) = benchmark_noisy_tie_osid_vs_fd(0.02);
    let (noisy_igpe_fd_err, noisy_igpe_osid_err) = benchmark_noisy_igpe_osid_vs_fd(0.005);
    let oam_tie_signed_err_pos2 = benchmark_oam_multi_plane_tie(2);
    let oam_tie_signed_err_neg2 = benchmark_oam_multi_plane_tie(-2);
    let (oam_holo_max_charge_err, oam_holo_all_7_exact) = benchmark_oam_off_axis_iq_holography();
    let oam_mplc_max_modal_err = benchmark_oam_mplc_mode_sorter();
    let (oam_qfim_l1, oam_qfim_l3, oam_qfim_l5, oam_qfim_max_rel_err) =
        benchmark_oam_4l2_qfim_metrology();
    OamAndNoisyOsidAudit {
        noisy_tie_fd_err,
        noisy_tie_osid_err,
        noisy_tie_osid_gain: noisy_tie_fd_err / noisy_tie_osid_err.max(1e-18),
        noisy_igpe_fd_err,
        noisy_igpe_osid_err,
        noisy_igpe_osid_gain: noisy_igpe_fd_err / noisy_igpe_osid_err.max(1e-18),
        oam_tie_signed_err_pos2,
        oam_tie_signed_err_neg2,
        oam_holo_max_charge_err,
        oam_holo_all_7_exact,
        oam_mplc_max_modal_err,
        oam_qfim_l1,
        oam_qfim_l3,
        oam_qfim_l5,
        oam_qfim_max_rel_err,
    }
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

    #[test]
    fn noisy_tie_igpe_osid_and_all_four_oam_recovery_methods_pass() {
        let o = run_oam_and_noisy_osid_audit();
        assert!(
            o.noisy_tie_osid_gain > 5.0,
            "tie fd={} osid={} gain={}",
            o.noisy_tie_fd_err,
            o.noisy_tie_osid_err,
            o.noisy_tie_osid_gain
        );
        assert!(
            o.noisy_igpe_osid_gain > 5.0,
            "igpe fd={} osid={} gain={}",
            o.noisy_igpe_fd_err,
            o.noisy_igpe_osid_err,
            o.noisy_igpe_osid_gain
        );
        assert!(o.oam_tie_signed_err_pos2 < 1e-6, "tie+2={}", o.oam_tie_signed_err_pos2);
        assert!(o.oam_tie_signed_err_neg2 < 1e-6, "tie-2={}", o.oam_tie_signed_err_neg2);
        assert!(o.oam_holo_all_7_exact);
        assert!(o.oam_holo_max_charge_err < 1e-3, "holo={}", o.oam_holo_max_charge_err);
        assert!(o.oam_mplc_max_modal_err < 1e-13);
        assert!(o.oam_qfim_max_rel_err < 1e-6, "qfim_err={}", o.oam_qfim_max_rel_err);
    }
}
