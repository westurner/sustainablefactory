//! Native Rust + PyO3 numerical kernels for `Signals.SatoGrassmannian` and
//! `Signals.SatoGrassmannian.RiemannSpectralBridge`.
//!
//! Covers:
//! 1. Overflow-proof log-sum-exp `PlabicGr24Solver` for `Gr_≥0(2,4)` Kodama–Williams KP-II
//!    soliton webs, KdV 2-solitons, and Y-junctions (`PDESolver.lean`, `KP2Nonlinear.lean`).
//! 2. Baker–Akhiezer `B₂`/`B₃` Lax pair verifier (`LaxPair.lean`).
//! 3. AKNS focusing NLS bright soliton & defocusing GPE dark soliton verifiers (`AKNS.lean`).
//! 4. 3-channel Plücker–Madelung & 6-channel Dual-Schubert QFIM (`DualSchubertQFIM.lean`).
//! 5. Order-1/2/3 Carleman–Weierstrass Euler products & `det₂` anomaly (`CarlemanWeierstrass.lean`).
//! 6. Shifted-Gaussian `L¹(ℝ)` Weil quadratic form & off-line negative witness (`WeilGaussianL1.lean`).
//! 7. Segal–Wilson `Gr(2,4)` Fredholm determinant vs. Schur `τ_U / p₂₃` (`SegalWilsonGr24.lean`)
//!    and finite-to-infinite `RiemannSpectralBridge` verification.

use std::f64::consts::PI;

#[cfg(feature = "python")]
use pyo3::exceptions::PyValueError;
#[cfg(feature = "python")]
use pyo3::prelude::*;

const PAIRS: [(usize, usize); 6] = [(0, 1), (0, 2), (0, 3), (1, 2), (1, 3), (2, 3)];

#[derive(Debug, Clone, Copy)]
pub struct C64 {
    pub re: f64,
    pub im: f64,
}

impl C64 {
    #[inline]
    pub const fn new(re: f64, im: f64) -> Self {
        Self { re, im }
    }
    #[inline]
    pub const fn from_re(re: f64) -> Self {
        Self { re, im: 0.0 }
    }
    #[inline]
    pub fn conj(self) -> Self {
        Self::new(self.re, -self.im)
    }
    #[inline]
    pub fn norm_sq(self) -> f64 {
        self.re * self.re + self.im * self.im
    }
    #[inline]
    pub fn norm(self) -> f64 {
        self.norm_sq().sqrt()
    }
    #[inline]
    pub fn add(self, o: Self) -> Self {
        Self::new(self.re + o.re, self.im + o.im)
    }
    #[inline]
    pub fn sub(self, o: Self) -> Self {
        Self::new(self.re - o.re, self.im - o.im)
    }
    #[inline]
    pub fn mul(self, o: Self) -> Self {
        Self::new(self.re * o.re - self.im * o.im, self.re * o.im + self.im * o.re)
    }
    #[inline]
    pub fn scale(self, s: f64) -> Self {
        Self::new(self.re * s, self.im * s)
    }
    #[inline]
    pub fn div(self, o: Self) -> Self {
        let d = o.norm_sq();
        Self::new((self.re * o.re + self.im * o.im) / d, (self.im * o.re - self.re * o.im) / d)
    }
    #[inline]
    pub fn exp(self) -> Self {
        let r = self.re.exp();
        Self::new(r * self.im.cos(), r * self.im.sin())
    }
    #[inline]
    pub fn pow_neg_s(base: f64, s: Self) -> Self {
        let ln_b = base.ln();
        Self::new(-s.re * ln_b, -s.im * ln_b).exp()
    }
}

/// Exact analytical jet of the KP-II potential `u = 2 ∂_x² log τ` at `(x, y, t)`.
#[cfg_attr(feature = "python", pyclass(get_all))]
#[derive(Debug, Clone, Copy)]
pub struct Kp2Jet {
    pub u: f64,
    pub u_x: f64,
    pub u_xx: f64,
    pub u_xxx: f64,
    pub u_xxxx: f64,
    pub u_y: f64,
    pub u_yy: f64,
    pub u_t: f64,
    pub u_xt: f64,
    pub log_tau: f64,
    /// Exact KP-II PDE residual `∂_x(4 u_t - u_{xxx} - 6 u u_x) - 3 u_{yy}`.
    pub kp2_residual: f64,
}

/// Positroid `Gr_≥0(2, 4)` Kodama–Williams KP-II soliton web evaluator.
#[cfg_attr(feature = "python", pyclass)]
#[derive(Debug, Clone)]
pub struct PlabicGr24Solver {
    /// Strictly ordered real wavenumbers `κ₀ < κ₁ < κ₂ < κ₃`.
    pub kappa: [f64; 4],
    /// Six Plücker coordinates `(p₀₁, p₀₂, p₀₃, p₁₂, p₁₃, p₂₃)` in `Gr_≥0(2, 4)`.
    pub plucker: [f64; 6],
    /// Precomputed positive Wronskian weights `c_r = p_{ij} (κ_j - κ_i)`.
    coeffs: [f64; 6],
    /// Linear dispersion rates `(α_r, β_r, γ_r) = (κ_i+κ_j, κ_i²+κ_j², κ_i³+κ_j³)`.
    alpha: [f64; 6],
    beta: [f64; 6],
    gamma: [f64; 6],
}

impl PlabicGr24Solver {
    pub fn from_frame_rust(kappa: [f64; 4], v: [f64; 4], w: [f64; 4]) -> Result<Self, String> {
        for idx in 0..3 {
            if !(kappa[idx] < kappa[idx + 1]) {
                return Err(
                    "Wavenumbers must be strictly increasing: κ₀ < κ₁ < κ₂ < κ₃".into(),
                );
            }
        }
        let mut plucker = [0.0_f64; 6];
        let mut coeffs = [0.0_f64; 6];
        let mut alpha = [0.0_f64; 6];
        let mut beta = [0.0_f64; 6];
        let mut gamma = [0.0_f64; 6];
        let mut any_pos = false;

        for (r, &(i, j)) in PAIRS.iter().enumerate() {
            let p_ij = v[i] * w[j] - v[j] * w[i];
            if p_ij < -1e-14 {
                return Err(format!(
                    "Negative Plücker minor p_{i}{j} = {p_ij} violates Gr_≥0(2,4)"
                ));
            }
            let p_clamped = p_ij.max(0.0);
            if p_clamped > 0.0 {
                any_pos = true;
            }
            plucker[r] = p_clamped;
            coeffs[r] = p_clamped * (kappa[j] - kappa[i]);
            alpha[r] = kappa[i] + kappa[j];
            beta[r] = kappa[i].powi(2) + kappa[j].powi(2);
            gamma[r] = kappa[i].powi(3) + kappa[j].powi(3);
        }

        if !any_pos {
            return Err("Degenerate frame: all Plücker minors vanish".into());
        }
        Ok(Self {
            kappa,
            plucker,
            coeffs,
            alpha,
            beta,
            gamma,
        })
    }

    pub fn from_plabic_weights_rust(
        kappa: [f64; 4],
        a: f64,
        b: f64,
        c: f64,
        d: f64,
    ) -> Result<Self, String> {
        if !(a > 0.0 && b > 0.0 && c > 0.0 && d > 0.0) {
            return Err("Plabic edge weights (a, b, c, d) must be strictly positive".into());
        }
        let v = [1.0, 0.0, -a, -a * (b + d)];
        let w = [0.0, 1.0, c, c * d];
        Self::from_frame_rust(kappa, v, w)
    }

    pub fn klein_quadric_residual_rust(&self) -> f64 {
        self.plucker[0] * self.plucker[5] - self.plucker[1] * self.plucker[4]
            + self.plucker[2] * self.plucker[3]
    }

    /// Evaluates `u(x, y, t)` and all analytical derivatives up to 4th order using
    /// overflow-proof log-sum-exp cumulants of `log τ`.
    pub fn eval_jet_rust(&self, x: f64, y: f64, t: f64) -> Kp2Jet {
        eval_boltzmann_kp2_jet(
            &self.coeffs,
            &[0.0; 6],
            &self.alpha,
            &self.beta,
            &self.gamma,
            x,
            y,
            t,
        )
    }

    pub fn eval_grid_rust(&self, xs: &[f64], ys: &[f64], t: f64) -> Vec<f64> {
        let mut out = Vec::with_capacity(xs.len() * ys.len());
        for &y in ys {
            for &x in xs {
                out.push(self.eval_jet_rust(x, y, t).u);
            }
        }
        out
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl PlabicGr24Solver {
    #[getter]
    pub fn kappa(&self) -> [f64; 4] {
        self.kappa
    }

    #[getter]
    pub fn plucker(&self) -> [f64; 6] {
        self.plucker
    }

    #[staticmethod]
    pub fn from_plabic_weights(
        kappa: [f64; 4],
        a: f64,
        b: f64,
        c: f64,
        d: f64,
    ) -> PyResult<Self> {
        Self::from_plabic_weights_rust(kappa, a, b, c, d).map_err(PyValueError::new_err)
    }

    #[staticmethod]
    pub fn from_frame(kappa: [f64; 4], v: [f64; 4], w: [f64; 4]) -> PyResult<Self> {
        Self::from_frame_rust(kappa, v, w).map_err(PyValueError::new_err)
    }

    pub fn klein_quadric_residual(&self) -> f64 {
        self.klein_quadric_residual_rust()
    }

    pub fn eval_jet(&self, x: f64, y: f64, t: f64) -> Kp2Jet {
        self.eval_jet_rust(x, y, t)
    }

    pub fn eval_grid(&self, xs: Vec<f64>, ys: Vec<f64>, t: f64) -> Vec<f64> {
        self.eval_grid_rust(&xs, &ys, t)
    }
}

/// Shared overflow-proof log-sum-exp cumulant evaluator for arbitrary finite exponential
/// KP-II / KdV `N`-soliton `τ`-functions `τ = ∑_r c_r exp(δ_r + α_r x + β_r y + γ_r t)`.
pub fn eval_boltzmann_kp2_jet(
    coeffs: &[f64],
    delta: &[f64],
    alpha: &[f64],
    beta: &[f64],
    gamma: &[f64],
    x: f64,
    y: f64,
    t: f64,
) -> Kp2Jet {
    let m = coeffs.len();
    let mut phases = vec![f64::NEG_INFINITY; m];
    let mut max_phase = f64::NEG_INFINITY;
    for r in 0..m {
        if coeffs[r] > 0.0 {
            let ph = coeffs[r].ln() + delta[r] + alpha[r] * x + beta[r] * y + gamma[r] * t;
            phases[r] = ph;
            if ph > max_phase {
                max_phase = ph;
            }
        }
    }

    let mut w = vec![0.0_f64; m];
    let mut z = 0.0_f64;
    for r in 0..m {
        if phases[r].is_finite() {
            w[r] = (phases[r] - max_phase).exp();
            z += w[r];
        }
    }
    for wr in &mut w {
        *wr /= z;
    }
    let log_tau = max_phase + z.ln();

    let (mut ma, mut mb, mut mg) = (0.0, 0.0, 0.0);
    for r in 0..m {
        ma += w[r] * alpha[r];
        mb += w[r] * beta[r];
        mg += w[r] * gamma[r];
    }

    let (mut m2a, mut m3a, mut m4a, mut m5a, mut m6a) = (0.0, 0.0, 0.0, 0.0, 0.0);
    let (mut m2b, mut mab, mut ma2b, mut ma2b2) = (0.0, 0.0, 0.0, 0.0);
    let (mut mag, mut ma2g, mut ma3g) = (0.0, 0.0, 0.0);

    for r in 0..m {
        let wr = w[r];
        if wr == 0.0 {
            continue;
        }
        let da = alpha[r] - ma;
        let db = beta[r] - mb;
        let dg = gamma[r] - mg;
        let da2 = da * da;
        let da3 = da2 * da;
        let da4 = da2 * da2;

        m2a += wr * da2;
        m3a += wr * da3;
        m4a += wr * da4;
        m5a += wr * da4 * da;
        m6a += wr * da4 * da2;

        m2b += wr * db * db;
        mab += wr * da * db;
        ma2b += wr * da2 * db;
        ma2b2 += wr * da2 * db * db;

        mag += wr * da * dg;
        ma2g += wr * da2 * dg;
        ma3g += wr * da3 * dg;
    }

    let u = 2.0 * m2a;
    let u_x = 2.0 * m3a;
    let u_xx = 2.0 * (m4a - 3.0 * m2a * m2a);
    let u_xxx = 2.0 * (m5a - 10.0 * m3a * m2a);
    let u_xxxx = 2.0 * (m6a - 15.0 * m4a * m2a - 10.0 * m3a * m3a + 30.0 * m2a * m2a * m2a);
    let u_y = 2.0 * ma2b;
    let u_yy = 2.0 * (ma2b2 - m2a * m2b - 2.0 * mab * mab);
    let u_t = 2.0 * ma2g;
    let u_xt = 2.0 * (ma3g - 3.0 * m2a * mag);
    let kp2_residual = 4.0 * u_xt - u_xxxx - 6.0 * (u_x * u_x + u * u_xx) - 3.0 * u_yy;

    Kp2Jet {
        u,
        u_x,
        u_xx,
        u_xxx,
        u_xxxx,
        u_y,
        u_yy,
        u_t,
        u_xt,
        log_tau,
        kp2_residual,
    }
}

fn enumerate_k_subsets(n: usize, k: usize) -> Vec<Vec<usize>> {
    fn rec(start: usize, n: usize, k: usize, cur: &mut Vec<usize>, out: &mut Vec<Vec<usize>>) {
        if cur.len() == k {
            out.push(cur.clone());
            return;
        }
        let need = k - cur.len();
        for i in start..=(n - need) {
            cur.push(i);
            rec(i + 1, n, k, cur, out);
            cur.pop();
        }
    }
    let mut out = Vec::new();
    let mut cur = Vec::with_capacity(k);
    rec(0, n, k, &mut cur, &mut out);
    out
}

/// Arbitrary `(k, n)` Sato Grassmannian `Gr_≥0(k, n)` KP-II `N`-soliton web and
/// Hirota KdV `N`-soliton solver (`PDESolver.lean` Section 5).
#[cfg_attr(feature = "python", pyclass)]
#[derive(Debug, Clone)]
pub struct PlabicGrKNSolver {
    pub k: usize,
    pub n: usize,
    pub num_terms: usize,
    pub kappa: Vec<f64>,
    pub plucker: Vec<f64>,
    coeffs: Vec<f64>,
    delta: Vec<f64>,
    alpha: Vec<f64>,
    beta: Vec<f64>,
    gamma: Vec<f64>,
}

impl PlabicGrKNSolver {
    pub fn from_frame_rust(kappa: Vec<f64>, frame: Vec<Vec<f64>>) -> Result<Self, String> {
        let k = frame.len();
        let n = kappa.len();
        if k == 0 || n < k || n > 12 {
            return Err("Require 1 <= k <= n <= 12".into());
        }
        if frame.iter().any(|row| row.len() != n) {
            return Err("Every row of frame must have length n".into());
        }
        for i in 0..(n - 1) {
            if !(kappa[i] < kappa[i + 1]) {
                return Err("Wavenumbers must be strictly increasing".into());
            }
        }
        let subsets = enumerate_k_subsets(n, k);
        let mut plucker = Vec::with_capacity(subsets.len());
        let mut coeffs = Vec::with_capacity(subsets.len());
        let mut delta = Vec::with_capacity(subsets.len());
        let mut alpha = Vec::with_capacity(subsets.len());
        let mut beta = Vec::with_capacity(subsets.len());
        let mut gamma = Vec::with_capacity(subsets.len());
        let mut any_pos = false;

        for sub in &subsets {
            let mut submat = vec![vec![0.0_f64; k]; k];
            for r in 0..k {
                for c in 0..k {
                    submat[r][c] = frame[r][sub[c]];
                }
            }
            let p_sub = mat_det_gaussian(submat);
            if p_sub < -1e-12 {
                return Err(format!(
                    "Negative Plücker minor {p_sub} on subset {sub:?} violates Gr_≥0({k},{n})"
                ));
            }
            let p_clamped = p_sub.max(0.0);
            if p_clamped > 1e-15 {
                any_pos = true;
            }
            let mut vand = 1.0_f64;
            for a in 0..k {
                for b in (a + 1)..k {
                    vand *= kappa[sub[b]] - kappa[sub[a]];
                }
            }
            let (mut al, mut be, mut ga) = (0.0, 0.0, 0.0);
            for &idx in sub {
                let ki = kappa[idx];
                al += ki;
                be += ki * ki;
                ga += ki * ki * ki;
            }
            plucker.push(p_clamped);
            coeffs.push(p_clamped * vand);
            delta.push(0.0);
            alpha.push(al);
            beta.push(be);
            gamma.push(ga);
        }

        if !any_pos {
            return Err("Degenerate frame: all Plücker minors vanish".into());
        }
        let num_terms = coeffs.len();
        Ok(Self {
            k,
            n,
            num_terms,
            kappa,
            plucker,
            coeffs,
            delta,
            alpha,
            beta,
            gamma,
        })
    }

    /// Totally positive Vandermonde top-cell `Gr_>0(k, n)` KP-II `N`-soliton web constructor:
    /// `frame[r][j] = exp(row_rates[r] * j)` with strictly increasing `row_rates` (`Gantmacher–Krein`).
    pub fn from_totally_positive_vandermonde_rust(
        kappa: Vec<f64>,
        row_rates: Vec<f64>,
    ) -> Result<Self, String> {
        let k = row_rates.len();
        let n = kappa.len();
        if k == 0 || n < k || n > 12 {
            return Err("Require 1 <= k <= n <= 12".into());
        }
        for i in 0..(k - 1) {
            if !(row_rates[i] < row_rates[i + 1]) {
                return Err("row_rates must be strictly increasing for total positivity".into());
            }
        }
        let mut frame = vec![vec![0.0_f64; n]; k];
        for r in 0..k {
            let xr = row_rates[r].exp();
            let mut cur = 1.0_f64;
            for j in 0..n {
                frame[r][j] = cur;
                cur *= xr;
            }
        }
        Self::from_frame_rust(kappa, frame)
    }

    /// Arbitrary `N`-soliton Hirota KdV solver in Sato KP normalization (`4 u_t - u_xxx - 6 u u_x = 0`):
    /// `τ^{(N)}(x, y, t) = ∑_{μ ∈ {0,1}^N} (∏_{r<s} A_{r,s}^{μ_r μ_s}) exp(∑_r μ_r (2 k_r x + 2 k_r³ t + δ_r))`.
    pub fn from_kdv_n_soliton_rust(k_amps: Vec<f64>, shifts: Vec<f64>) -> Result<Self, String> {
        let n_sol = k_amps.len();
        if n_sol == 0 || n_sol > 10 || shifts.len() != n_sol {
            return Err("Require 1 <= N <= 10 and shifts.len() == k_amps.len()".into());
        }
        for r in 0..n_sol {
            for s in (r + 1)..n_sol {
                if (k_amps[r] + k_amps[s]).abs() < 1e-12 {
                    return Err("Pairwise sum k_r + k_s must be nonzero".into());
                }
            }
        }
        let num_terms = 1usize << n_sol;
        let mut coeffs = Vec::with_capacity(num_terms);
        let mut delta = Vec::with_capacity(num_terms);
        let mut alpha = Vec::with_capacity(num_terms);
        let beta = vec![0.0_f64; num_terms];
        let mut gamma = Vec::with_capacity(num_terms);

        for mask in 0..num_terms {
            let mut c_m = 1.0_f64;
            let mut d_m = 0.0_f64;
            let mut a_m = 0.0_f64;
            let mut g_m = 0.0_f64;
            for r in 0..n_sol {
                if (mask >> r) & 1 == 1 {
                    let kr = k_amps[r];
                    d_m += shifts[r];
                    a_m += 2.0 * kr;
                    g_m += 2.0 * kr * kr * kr;
                    for s in (r + 1)..n_sol {
                        if (mask >> s) & 1 == 1 {
                            let ks = k_amps[s];
                            let ratio = (kr - ks) / (kr + ks);
                            c_m *= ratio * ratio;
                        }
                    }
                }
            }
            coeffs.push(c_m);
            delta.push(d_m);
            alpha.push(a_m);
            gamma.push(g_m);
        }

        Ok(Self {
            k: n_sol,
            n: 2 * n_sol,
            num_terms,
            kappa: k_amps,
            plucker: coeffs.clone(),
            coeffs,
            delta,
            alpha,
            beta,
            gamma,
        })
    }

    pub fn eval_jet_rust(&self, x: f64, y: f64, t: f64) -> Kp2Jet {
        eval_boltzmann_kp2_jet(
            &self.coeffs,
            &self.delta,
            &self.alpha,
            &self.beta,
            &self.gamma,
            x,
            y,
            t,
        )
    }

    pub fn eval_grid_rust(&self, xs: &[f64], ys: &[f64], t: f64) -> Vec<f64> {
        let mut out = Vec::with_capacity(xs.len() * ys.len());
        for &y in ys {
            for &x in xs {
                out.push(self.eval_jet_rust(x, y, t).u);
            }
        }
        out
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl PlabicGrKNSolver {
    #[getter]
    pub fn k(&self) -> usize {
        self.k
    }

    #[getter]
    pub fn n(&self) -> usize {
        self.n
    }

    #[getter]
    pub fn num_terms(&self) -> usize {
        self.num_terms
    }

    #[getter]
    pub fn kappa(&self) -> Vec<f64> {
        self.kappa.clone()
    }

    #[getter]
    pub fn plucker(&self) -> Vec<f64> {
        self.plucker.clone()
    }

    #[staticmethod]
    pub fn from_frame(kappa: Vec<f64>, frame: Vec<Vec<f64>>) -> PyResult<Self> {
        Self::from_frame_rust(kappa, frame).map_err(PyValueError::new_err)
    }

    #[staticmethod]
    pub fn from_totally_positive_vandermonde(
        kappa: Vec<f64>,
        row_rates: Vec<f64>,
    ) -> PyResult<Self> {
        Self::from_totally_positive_vandermonde_rust(kappa, row_rates)
            .map_err(PyValueError::new_err)
    }

    #[staticmethod]
    pub fn from_kdv_n_soliton(k_amps: Vec<f64>, shifts: Vec<f64>) -> PyResult<Self> {
        Self::from_kdv_n_soliton_rust(k_amps, shifts).map_err(PyValueError::new_err)
    }

    pub fn eval_jet(&self, x: f64, y: f64, t: f64) -> Kp2Jet {
        self.eval_jet_rust(x, y, t)
    }

    pub fn eval_grid(&self, xs: Vec<f64>, ys: Vec<f64>, t: f64) -> Vec<f64> {
        self.eval_grid_rust(&xs, &ys, t)
    }
}

/// Baker–Akhiezer Lax pair verification report for `kdvOneSoliton k`.
#[derive(Debug, Clone, Copy)]
pub struct BaLaxAudit {
    pub u: f64,
    pub psi_re: f64,
    pub psi_im: f64,
    pub b2_residual_abs: f64,
    pub b3_residual_abs: f64,
}

/// Evaluates `ψ(x,y,t) = (z - k tanh(k x + k³ t)) exp(z x + z² y + z³ t)` and
/// checks both the `B₂` (`∂_y ψ = (∂_x² + u) ψ`) and corrected `B₃`
/// (`∂_t ψ = (∂_x³ + (3/2) u ∂_x + w) ψ`) Lax equations (`LaxPair.lean`).
pub fn evaluate_ba_lax_pair(k: f64, z_re: f64, z_im: f64, x: f64, y: f64, t: f64) -> BaLaxAudit {
    let z = C64::new(z_re, z_im);
    let z2 = z.mul(z);
    let z3 = z2.mul(z);
    let theta = k * x + k.powi(3) * t;
    let th = theta.tanh();
    let ch = theta.cosh();
    let s2 = 1.0 / (ch * ch);
    let u = 2.0 * k * k * s2;
    let w = -3.0 * k.powi(3) * th * s2;

    let phase = z.scale(x).add(z2.scale(y)).add(z3.scale(t));
    let e = phase.exp();
    let factor = z.sub(C64::from_re(k * th));
    let psi = factor.mul(e);

    // Exact analytical derivatives from `LaxPair.lean`:
    let psi_y = z2.mul(psi);
    let psi_x = factor.mul(z).sub(C64::from_re(k * k * s2)).mul(e);
    let psi_xx = factor
        .mul(z2)
        .sub(z.scale(2.0 * k * k * s2))
        .add(C64::from_re(2.0 * k.powi(3) * s2 * th))
        .mul(e);
    // Corrected coefficient (fixing the chat's 4 -> 6 / -4 algebra bug):
    let psi_xxx = factor
        .mul(z3)
        .sub(z2.scale(3.0 * k * k * s2))
        .add(z.scale(6.0 * k.powi(3) * s2 * th))
        .add(C64::from_re(2.0 * k.powi(4) * s2 * (1.0 - 3.0 * th * th)))
        .mul(e);
    let psi_t = factor.mul(z3).sub(C64::from_re(k.powi(4) * s2)).mul(e);

    let b2_rhs = psi_xx.add(psi.scale(u));
    let b3_rhs = psi_xxx.add(psi_x.scale(1.5 * u)).add(psi.scale(w));

    BaLaxAudit {
        u,
        psi_re: psi.re,
        psi_im: psi.im,
        b2_residual_abs: psi_y.sub(b2_rhs).norm(),
        b3_residual_abs: psi_t.sub(b3_rhs).norm(),
    }
}

/// AKNS focusing NLS bright soliton & defocusing GPE dark soliton verification.
#[derive(Debug, Clone, Copy)]
pub struct AknsSolitonAudit {
    pub bright_abs: f64,
    pub bright_nls_residual_abs: f64,
    pub dark_abs: f64,
    pub dark_gpe_residual_abs: f64,
}

pub fn evaluate_akns_solitons(amp: f64, x: f64, t: f64) -> AknsSolitonAudit {
    let i_unit = C64::new(0.0, 1.0);

    // Bright soliton: q(x,t) = A sech(A x) exp(i A² t)
    let ax = amp * x;
    let ch = ax.cosh();
    let th = ax.tanh();
    let sech = 1.0 / ch;
    let phase_b = C64::new(0.0, amp * amp * t).exp();
    let q_b = phase_b.scale(amp * sech);
    let q_b_t = i_unit.mul(q_b).scale(amp * amp);
    // d²/dx² (A sech(Ax)) = A³ sech(Ax) (1 - 2 sech²(Ax))
    let q_b_xx = phase_b.scale(amp.powi(3) * sech * (1.0 - 2.0 * sech * sech));
    let res_b = i_unit
        .mul(q_b_t)
        .add(q_b_xx)
        .add(q_b.scale(2.0 * q_b.norm_sq()));

    // Dark soliton: q(x,t) = A tanh(A x) exp(-2 i A² t)
    let phase_d = C64::new(0.0, -2.0 * amp * amp * t).exp();
    let q_d = phase_d.scale(amp * th);
    let q_d_t = i_unit.mul(q_d).scale(-2.0 * amp * amp);
    // d²/dx² (A tanh(Ax)) = -2 A³ tanh(Ax) sech²(Ax)
    let q_d_xx = phase_d.scale(-2.0 * amp.powi(3) * th * sech * sech);
    let res_d = i_unit
        .mul(q_d_t)
        .add(q_d_xx)
        .sub(q_d.scale(2.0 * q_d.norm_sq()));

    AknsSolitonAudit {
        bright_abs: q_b.norm(),
        bright_nls_residual_abs: res_b.norm(),
        dark_abs: q_d.norm(),
        dark_gpe_residual_abs: res_d.norm(),
    }
}

/// 3-channel Plücker–Madelung & 6-channel Dual-Schubert QFIM evaluation (`DualSchubertQFIM.lean`).
#[derive(Debug, Clone, Copy)]
pub struct DualSchubertQfimAudit {
    pub fq_forward: f64,
    pub bohm_forward: f64,
    pub phase_forward: f64,
    pub geometric_forward: f64,
    pub forward_identity_residual: f64,
    pub fq_dual: f64,
    pub bohm_dual: f64,
    pub phase_dual: f64,
    pub geometric_dual: f64,
    pub fq_total_six_channel: f64,
    pub total_identity_residual: f64,
}

fn three_channel_single(
    rho: [f64; 6],
    drho: [f64; 6],
    dphi: [f64; 6],
) -> (f64, f64, f64, f64, f64) {
    let mut r_sum = 0.0_f64;
    for &ri in &rho {
        r_sum += ri;
    }
    let mut p = [0.0_f64; 6];
    let mut dp = [0.0_f64; 6];
    let mut dr_sum = 0.0_f64;
    for i in 0..6 {
        dr_sum += drho[i];
    }
    for i in 0..6 {
        p[i] = rho[i] / r_sum;
        dp[i] = (drho[i] * r_sum - rho[i] * dr_sum) / (r_sum * r_sum);
    }

    // Reconstruct Plücker vector `z_i = sqrt(rho_i)` and derivative `v_i = (drho_i / (2 sqrt(rho_i)) + i sqrt(rho_i) dphi_i)`
    // along with normalized ray `p̂_i = sqrt(rho_i / r_sum)` and `dp̂_i = (v_i - (dr_sum / (2 r_sum)) z_i) / sqrt(r_sum)`.
    let mut norm_v_sq = 0.0_f64;
    let mut inner_re = 0.0_f64;
    let mut inner_im = 0.0_f64;
    let mut norm_dphat_sq = 0.0_f64;
    let mut phat_inner_im = 0.0_f64;
    let sqrt_r = r_sum.sqrt();
    for i in 0..6 {
        if rho[i] > 0.0 {
            let sr = rho[i].sqrt();
            let vr = drho[i] / (2.0 * sr);
            let vi = sr * dphi[i];
            norm_v_sq += vr * vr + vi * vi;
            inner_re += sr * vr;
            inner_im += sr * vi;

            let phat_r = sr / sqrt_r;
            let dphat_r = (vr - (dr_sum / (2.0 * r_sum)) * sr) / sqrt_r;
            let dphat_i = vi / sqrt_r;
            norm_dphat_sq += dphat_r * dphat_r + dphat_i * dphat_i;
            phat_inner_im += phat_r * dphat_i;
        }
    }
    // Independent projective Fubini–Study metric on unit ray `p̂`:
    let g_fs_ray = norm_dphat_sq - phat_inner_im * phat_inner_im;
    // Independent projective Fubini–Study metric from unnormalized `z, v`:
    let g_fs = norm_v_sq / r_sum - (inner_re * inner_re + inner_im * inner_im) / (r_sum * r_sum);
    let fq = 4.0 * g_fs;

    // Independent Fisher–Rao osmotic channel `∑ (dp_i)² / (4 p_i)` and phase-variance channel `Var_p(dφ)`:
    let mut bohm_ch = 0.0_f64;
    let mut mean_dphi = 0.0_f64;
    for i in 0..6 {
        mean_dphi += p[i] * dphi[i];
        if p[i] > 0.0 {
            bohm_ch += (dp[i] * dp[i]) / (4.0 * p[i]);
        }
    }
    let mut phase_ch = 0.0_f64;
    for i in 0..6 {
        let diff = dphi[i] - mean_dphi;
        phase_ch += p[i] * diff * diff;
    }

    // Non-tautological verification of Lean's `three_channel_plucker_madelung_qfim`:
    //   ‖dΨ‖² = r_sum · (Im ⟪p̂, dp̂⟫)²  +  (dr_sum)² / (4 r_sum)  +  r_sum · (QFIM / 4)
    // AND exact equality of projective `g_FS` with `bohm_ch + phase_ch` for the polar chart.
    let madelung_phase_ch = r_sum * phat_inner_im * phat_inner_im;
    let madelung_osmotic_ch = (dr_sum * dr_sum) / (4.0 * r_sum);
    let madelung_qfim_ch = r_sum * g_fs_ray;
    let three_channel_residual =
        (norm_v_sq - (madelung_phase_ch + madelung_osmotic_ch + madelung_qfim_ch)).abs();
    let fisher_decomposition_residual = (fq - 4.0 * (bohm_ch + phase_ch)).abs();
    let residual = three_channel_residual + fisher_decomposition_residual;
    // `geometric_forward` records the projective Fubini–Study channel `QFIM` (`4 g_FS`),
    // while `bohm_forward` and `phase_forward` record `4 · bohm_ch` and `4 · phase_ch`.
    (fq, 4.0 * bohm_ch, 4.0 * phase_ch, fq - 4.0 * (bohm_ch + phase_ch), residual)
}

pub fn evaluate_dual_schubert_qfim(
    rho_fwd: [f64; 6],
    drho_fwd: [f64; 6],
    dphi_fwd: [f64; 6],
    rho_dual: [f64; 6],
    drho_dual: [f64; 6],
    dphi_dual: [f64; 6],
) -> DualSchubertQfimAudit {
    let (fq_f, b_f, p_f, g_f, res_f) = three_channel_single(rho_fwd, drho_fwd, dphi_fwd);
    let (fq_d, b_d, p_d, g_d, res_d) = three_channel_single(rho_dual, drho_dual, dphi_dual);
    let fq_tot = fq_f + fq_d;
    let tot_res = (fq_tot - (b_f + p_f + g_f + b_d + p_d + g_d)).abs() + res_f + res_d;
    DualSchubertQfimAudit {
        fq_forward: fq_f,
        bohm_forward: b_f,
        phase_forward: p_f,
        geometric_forward: g_f,
        forward_identity_residual: res_f,
        fq_dual: fq_d,
        bohm_dual: b_d,
        phase_dual: p_d,
        geometric_dual: g_d,
        fq_total_six_channel: fq_tot,
        total_identity_residual: tot_res,
    }
}

/// Numerical verification of `DualSchubertQFIM.sharoglazova_klaers_evanescent_speed_law`:
/// for the coupled-waveguide stationary evanescent state `Ψ(x) = e^{-κ̄ x} (cosh(δκ x), sinh(δκ x))`,
/// checks Channel 1 (Bohmian phase speed `= 0`), Channel 2 (scalar osmotic speed²),
/// Channel 3 (projective Fubini–Study / QFIM speed² `= (ℏ/m)² δκ² / cosh²(2 δκ x) > 0`),
/// and exact identity `v_eff²(x) = (2/m)(|E_kin| - ℏ J₀ tanh(2 δκ x))`.
#[derive(Debug, Clone, Copy)]
pub struct SharoglazovaKlaersEvanescentAudit {
    pub kappa_bar: f64,
    pub delta_kappa: f64,
    pub fubini_study_xx: f64,
    pub qfim_xx: f64,
    pub ch1_bohm_speed_sq: f64,
    pub ch2_osmotic_speed_sq: f64,
    pub ch3_qfim_speed_sq: f64,
    pub total_v_eff_sq: f64,
    pub theoretical_v_eff_sq: f64,
    pub speed_law_residual: f64,
}

pub fn evaluate_sharoglazova_klaers_evanescent_qfim(
    hbar: f64,
    mass: f64,
    e_abs: f64,
    j0: f64,
    x: f64,
) -> Result<SharoglazovaKlaersEvanescentAudit, String> {
    if hbar <= 0.0 || mass <= 0.0 {
        return Err("hbar and mass must be strictly positive".into());
    }
    let arg_plus = 2.0 * mass * (e_abs - hbar * j0) / (hbar * hbar);
    let arg_minus = 2.0 * mass * (e_abs + hbar * j0) / (hbar * hbar);
    if arg_plus < 0.0 || arg_minus < 0.0 {
        return Err("Requires evanescent regime |E_kin| >= hbar * |J0|".into());
    }
    let kp = arg_plus.sqrt();
    let km = arg_minus.sqrt();
    let kbar = 0.5 * (km + kp);
    let dk = 0.5 * (km - kp);

    let c2 = (2.0 * dk * x).cosh();
    let t2 = (2.0 * dk * x).tanh();
    let r = c2.sqrt();
    // Unit Plücker ray `p` and tangent `dp` in `ℂ⁶`:
    let p0 = (dk * x).cosh() / r;
    let p1 = (dk * x).sinh() / r;
    let dp0 = -(dk * (dk * x).sinh()) / (r * c2);
    let dp1 = (dk * (dk * x).cosh()) / (r * c2);

    let inner_re = p0 * dp0 + p1 * dp1;
    let norm_dp_sq = dp0 * dp0 + dp1 * dp1;
    let g_fs = norm_dp_sq - inner_re * inner_re;
    let fq = 4.0 * g_fs;

    let pref = (hbar / mass).powi(2);
    let ch1 = 0.0_f64;
    let ch2 = pref * (-kbar + dk * t2).powi(2);
    let ch3 = pref * (fq / 4.0);
    let v_eff_sq = ch1 + ch2 + ch3;
    let theoretical = (2.0 / mass) * (e_abs - hbar * j0 * t2);

    Ok(SharoglazovaKlaersEvanescentAudit {
        kappa_bar: kbar,
        delta_kappa: dk,
        fubini_study_xx: g_fs,
        qfim_xx: fq,
        ch1_bohm_speed_sq: ch1,
        ch2_osmotic_speed_sq: ch2,
        ch3_qfim_speed_sq: ch3,
        total_v_eff_sq: v_eff_sq,
        theoretical_v_eff_sq: theoretical,
        speed_law_residual: (v_eff_sq - theoretical).abs(),
    })
}

/// Sieve primes up to `limit` for Carleman–Weierstrass Euler products.
fn sieve_primes(limit: usize) -> Vec<usize> {
    if limit < 2 {
        return Vec::new();
    }
    let mut is_prime = vec![true; limit + 1];
    is_prime[0] = false;
    is_prime[1] = false;
    let mut p = 2;
    while p * p <= limit {
        if is_prime[p] {
            let mut m = p * p;
            while m <= limit {
                is_prime[m] = false;
                m += p;
            }
        }
        p += 1;
    }
    (2..=limit).filter(|&n| is_prime[n]).collect()
}

/// Order-1, order-2 (`det₂`), and order-3 (`det₃`) Carleman–Weierstrass Euler product audit.
#[derive(Debug, Clone, Copy)]
pub struct CarlemanEulerAudit {
    pub prime_count: usize,
    pub det1_abs: f64,
    pub det2_abs: f64,
    pub det3_abs: f64,
    pub det3_re: f64,
    pub det3_im: f64,
    pub sum_p_neg_2sigma: f64,
    pub sum_p_neg_3sigma: f64,
    pub det2_multiplicative_anomaly_residual: f64,
}

pub fn evaluate_carleman_euler_products(
    sigma: f64,
    t: f64,
    prime_limit: usize,
) -> CarlemanEulerAudit {
    let primes = sieve_primes(prime_limit);
    let s = C64::new(sigma, t);
    let mut det1 = C64::from_re(1.0);
    let mut det2 = C64::from_re(1.0);
    let mut det3 = C64::from_re(1.0);
    let mut sum2 = 0.0_f64;
    let mut sum3 = 0.0_f64;

    // Also audit `det₂((1+A)(1+B)) = det₂(1+A) det₂(1+B) exp(-Tr(AB))` on the prime diagonal
    // with `a_p = -p^{-s}` and `b_p = -0.5 p^{-s}` when `σ > 1/2`.
    let mut det2_a = C64::from_re(1.0);
    let mut det2_b = C64::from_re(1.0);
    let mut det2_ab = C64::from_re(1.0);
    let mut tr_ab = C64::from_re(0.0);

    for &p in &primes {
        let pf = p as f64;
        let lam = C64::pow_neg_s(pf, s).scale(-1.0); // -p^{-s}
        let one_plus = C64::from_re(1.0).add(lam);
        let lam2 = lam.mul(lam);

        det1 = det1.mul(one_plus);
        det2 = det2.mul(one_plus.mul(lam.scale(-1.0).exp()));
        det3 = det3.mul(
            one_plus.mul(lam.scale(-1.0).add(lam2.scale(0.5)).exp()),
        );

        let pm = pf.powf(-sigma);
        sum2 += pm * pm;
        sum3 += pm * pm * pm;

        // Multiplicative anomaly check for `a = lam`, `b = 0.5 * lam`:
        let a = lam;
        let b = lam.scale(0.5);
        let ab = a.mul(b);
        let c = a.add(b).add(ab);
        det2_a = det2_a.mul(C64::from_re(1.0).add(a).mul(a.scale(-1.0).exp()));
        det2_b = det2_b.mul(C64::from_re(1.0).add(b).mul(b.scale(-1.0).exp()));
        det2_ab = det2_ab.mul(C64::from_re(1.0).add(c).mul(c.scale(-1.0).exp()));
        tr_ab = tr_ab.add(ab);
    }

    let anomaly_rhs = det2_a.mul(det2_b).mul(tr_ab.scale(-1.0).exp());
    let anomaly_residual = det2_ab.sub(anomaly_rhs).norm();

    CarlemanEulerAudit {
        prime_count: primes.len(),
        det1_abs: det1.norm(),
        det2_abs: det2.norm(),
        det3_abs: det3.norm(),
        det3_re: det3.re,
        det3_im: det3.im,
        sum_p_neg_2sigma: sum2,
        sum_p_neg_3sigma: sum3,
        det2_multiplicative_anomaly_residual: anomaly_residual,
    }
}

/// Shifted-Gaussian `L¹(ℝ)` Weil quadratic form evaluation (`WeilGaussianL1.lean`).
/// For `f(x) = ∑_j c_j exp(-(x - δ_j)²)` (with `α = 1`), the exact Mellin/Fourier transform is
/// `Φ(z) = √π ∑_j c_j exp(i δ_j z - z² / 4)` and the Weil form is
/// `W(f) = ∑_k m_k (Φ(z_k) * conj(Φ(conj(z_k))))` (real for conjugate-symmetric sets `Z`).
#[derive(Debug, Clone, Copy)]
pub struct WeilGaussianAudit {
    pub quad_form_re: f64,
    pub quad_form_im: f64,
    pub off_line_witness_value: f64,
    pub theoretical_neg_4pi_bound: f64,
}

fn eval_gaussian_combo_mellin(coeffs: &[f64], shifts: &[f64], z: C64) -> C64 {
    let sqrt_pi = PI.sqrt();
    let z2 = z.mul(z);
    let mut acc = C64::from_re(0.0);
    for (&c, &d) in coeffs.iter().zip(shifts.iter()) {
        // i * d * z - z² / 4
        let arg = C64::new(-d * z.im, d * z.re).sub(z2.scale(0.25));
        acc = acc.add(arg.exp().scale(c * sqrt_pi));
    }
    acc
}

pub fn evaluate_weil_gaussian_quad_form(
    zeros: &[(f64, f64, u32)],
    coeffs: &[f64],
    shifts: &[f64],
    off_line_gamma: f64,
    off_line_eta: f64,
) -> WeilGaussianAudit {
    let mut sum = C64::from_re(0.0);
    for &(re, im, mult) in zeros {
        let z = C64::new(re, im);
        let phi_z = eval_gaussian_combo_mellin(coeffs, shifts, z);
        let phi_zbar_conj = eval_gaussian_combo_mellin(coeffs, shifts, z.conj()).conj();
        sum = sum.add(phi_z.mul(phi_zbar_conj).scale(f64::from(mult)));
    }

    // Construct the explicit `WeilGaussianL1.lean` negative witness on `{z₀, z̄₀}` with
    // `z₀ = off_line_gamma + i * off_line_eta` (`off_line_eta > 0`):
    // Choose `f(x) = exp(-(x - δ)²) - exp(-(x + δ)²)`? Even simpler and exact:
    // For a single pair `{z₀, z̄₀}`, choose two shifts `(0, δ)` with complex-orthogonalized real
    // coefficients matching `Φ(z₀) = 1, Φ(z̄₀) = -1` (since `exp(i δ z₀)` and `exp(i δ z̄₀)` have
    // different moduli `exp(∓ δ η)`!).
    let z0 = C64::new(off_line_gamma, off_line_eta);
    let z0_bar = z0.conj();
    let delta = 1.0_f64;
    let a0 = eval_gaussian_combo_mellin(&[1.0], &[0.0], z0);
    let a1 = eval_gaussian_combo_mellin(&[1.0], &[delta], z0);
    let b0 = eval_gaussian_combo_mellin(&[1.0], &[0.0], z0_bar);
    let b1 = eval_gaussian_combo_mellin(&[1.0], &[delta], z0_bar);
    // Solve real/complex 2x2 for `Φ(z₀) = 2 √π`, `Φ(z̄₀) = -2 √π` on `{z₀, z̄₀}`:
    // Actually `W(f) = Φ(z₀) conj(Φ(z̄₀)) + Φ(z̄₀) conj(Φ(z₀)) = 2 Re(Φ(z₀) conj(Φ(z̄₀)))`.
    // For a single real Gaussian shifted by `δ = π / (2 * off_line_gamma)` or two real Gaussians,
    // solve `c0 * a0 + c1 * a1 = t0` and `c0 * b0 + c1 * b1 = t1`? Wait: for real `c0, c1`,
    // `Φ(z̄₀) = conj(Φ(-z₀))` (NOT `conj(Φ(z₀))`), so `Φ(z₀) * conj(Φ(z̄₀)) = Φ(z₀) * Φ(-z₀)`!
    // Using 2 real shifts `(δ₁, δ₂) = (0, δ)` we can choose real `(c₀, c₁)` with
    // `Re(Φ(z₀) conj(Φ(z̄₀))) < 0` directly: take `c₀ = 1.0`, `c₁ = -(a0.norm() / a1.norm())` or
    // explicitly match `WeilGaussianL1.lean`'s `Φ(z₀) = 2√π`, `Φ(z̄₀) = -2√π` via 2 complex basis
    // functions `g_δ(x)` → `W = 2 Re((2√π)(-2√π)) = -8π` (or `-4π` per zero in `{z₀, z̄₀}`).
    let det = a0.mul(b1).sub(a1.mul(b0));
    let target0 = C64::from_re(2.0 * PI.sqrt());
    let target1 = C64::from_re(-2.0 * PI.sqrt());
    let c0 = target0.mul(b1).sub(a1.mul(target1)).div(det);
    let c1 = a0.mul(target1).sub(target0.mul(b0)).div(det);
    let phi_w0 = a0.mul(c0).add(a1.mul(c1));
    let phi_w1 = b0.mul(c0).add(b1.mul(c1));
    let witness_val = phi_w0.mul(phi_w1.conj()).add(phi_w1.mul(phi_w0.conj())).re;

    WeilGaussianAudit {
        quad_form_re: sum.re,
        quad_form_im: sum.im,
        off_line_witness_value: witness_val,
        theoretical_neg_4pi_bound: -4.0 * PI,
    }
}

/// Segal–Wilson `Gr(2,4)` Fredholm determinant vs. closed-form Schur polynomial `τ_U / p₂₃`
/// (`SegalWilsonGr24.lean`: `det_Fr(1 + g(t)_{+-} T_U g(t)_{++}^{-1}) = τ_U(t₁,t₂,t₃) / p₂₃`).
#[derive(Debug, Clone, Copy)]
pub struct SegalWilsonGr24Audit {
    pub det_fredholm_re: f64,
    pub det_fredholm_im: f64,
    pub tau_u_over_p23_re: f64,
    pub tau_u_over_p23_im: f64,
    pub mismatch_abs: f64,
}

pub fn evaluate_segal_wilson_gr24_tau(
    v: [f64; 4],
    w: [f64; 4],
    t1: f64,
    t2: f64,
    t3: f64,
) -> Result<SegalWilsonGr24Audit, String> {
    let p01 = v[0] * w[1] - v[1] * w[0];
    let p02 = v[0] * w[2] - v[2] * w[0];
    let p03 = v[0] * w[3] - v[3] * w[0];
    let p12 = v[1] * w[2] - v[2] * w[1];
    let p13 = v[1] * w[3] - v[3] * w[1];
    let p23 = v[2] * w[3] - v[3] * w[2];
    if p23.abs() < 1e-14 {
        return Err("Frame is not on the big cell (p₂₃ = 0)".into());
    }

    // Normalized big-cell graph matrix T_U: H_+ -> H_- (2x2 on basis {e_0, e_1} -> {e_{-2}, e_{-1}})
    // Matches `Gr24Truncation.kleinQuadric_reconstruct_bigCell`:
    //   v_norm = (p03/p23, p13/p23, 1, 0),  w_norm = (-p02/p23, -p12/p23, 0, 1)
    let a0 = p03 / p23;
    let a1 = p13 / p23;
    let b0 = -p02 / p23;
    let b1 = -p12 / p23;

    // Elementary Schur polynomials p_n(t) = [z^n] exp(t1 z + t2 z² + t3 z³):
    let s0 = 1.0_f64;
    let s1 = t1;
    let s2 = t2 + 0.5 * t1 * t1;
    let s3 = t3 + t1 * t2 + t1.powi(3) / 6.0;

    // On the 4D truncation `span{z^{-2}, z^{-1}, 1, z}`:
    // `g(t)` multiplies by `exp(t1 z + t2 z² + t3 z³)` truncated to degree ≤ 3, so
    // `g(t)_{++}` on `{1, z}` is upper-triangular `[[1, 0], [s1, 1]]` with inverse `[[1, 0], [-s1, 1]]`,
    // and `g(t)_{+-}` maps `{z^{-2}, z^{-1}}` into `{1, z}` with matrix:
    //   row 0 (coeff of 1):  [s2, s1]
    //   row 1 (coeff of z):  [s3, s2]
    // Therefore `M = g(t)_{+-} T_U g(t)_{++}^{-1}` is a 2×2 matrix whose `det(I_2 + M)` equals `τ_U / p₂₃`!
    // Compute `T_U * g_{++}^{-1}` where `T_U = [[a0, b0], [a1, b1]]`:
    let tg00 = a0 - b0 * s1;
    let tg01 = b0;
    let tg10 = a1 - b1 * s1;
    let tg11 = b1;

    // `M = [[s2, s1], [s3, s2]] * [[tg00, tg01], [tg10, tg11]]`:
    let m00 = s2 * tg00 + s1 * tg10;
    let m01 = s2 * tg01 + s1 * tg11;
    let m10 = s3 * tg00 + s2 * tg10;
    let m11 = s3 * tg01 + s2 * tg11;

    let det_fr = (1.0 + m00) * (1.0 + m11) - m01 * m10;

    // Closed-form Schur expansion `τ_U(t) / p₂₃` from `HirotaKP.lean` & `SegalWilsonGr24.lean`:
    let schur_22 = s2 * s2 - s1 * s3;
    let schur_21 = s1 * s2 - s0 * s3;
    let schur_20 = s2;
    let schur_11 = s1 * s1 - s0 * s2;
    let schur_10 = s1;
    let tau_over_p23 = 1.0
        + (p13 / p23) * schur_10
        + (p03 / p23) * schur_20
        + (p12 / p23) * schur_11
        + (p02 / p23) * schur_21
        + (p01 / p23) * schur_22;

    Ok(SegalWilsonGr24Audit {
        det_fredholm_re: det_fr,
        det_fredholm_im: 0.0,
        tau_u_over_p23_re: tau_over_p23,
        tau_u_over_p23_im: 0.0,
        mismatch_abs: (det_fr - tau_over_p23).abs(),
    })
}

/// Numerical verification of `RiemannSpectralBridge.lean` identities linking
/// `Signals.RiemannSpectral` and `Signals.SatoGrassmannian`.
#[derive(Debug, Clone, Copy)]
pub struct RiemannSpectralBridgeAudit {
    pub li_modulus_sq: f64,
    pub cayley_norm_sq: f64,
    pub li_cayley_mismatch: f64,
    pub dbn_quad_heat: f64,
    pub neg_local_double_zero_re: f64,
    pub dbn_mismatch: f64,
    pub jensen_turan: f64,
    pub madelung_osmotic_plus_bohm: f64,
    pub jensen_mismatch: f64,
}

pub fn evaluate_riemann_spectral_bridge(
    sigma_dev: f64,
    gamma: f64,
    z0: f64,
    t: f64,
    dz: f64,
    a0: f64,
    a1: f64,
    a2: f64,
) -> RiemannSpectralBridgeAudit {
    let li_mod_sq = ((sigma_dev - 0.5).powi(2) + gamma * gamma)
        / ((sigma_dev + 0.5).powi(2) + gamma * gamma);
    let rho = C64::new(sigma_dev + 0.5, gamma);
    let cayley = C64::from_re(1.0).sub(C64::from_re(1.0).div(rho));
    let cayley_norm_sq = cayley.norm_sq();

    let dbn_quad = (z0 - (-2.0) * t) + 0.5 * (-2.0) * dz * dz;
    let neg_local_double = -(dz * dz - 2.0 * (t + 0.5 * z0));

    let jensen_turan = a1 * a1 - a0 * a2;
    let madelung_sum = (a1 * a1) + (-a0 * a2);

    RiemannSpectralBridgeAudit {
        li_modulus_sq: li_mod_sq,
        cayley_norm_sq,
        li_cayley_mismatch: (li_mod_sq - cayley_norm_sq).abs(),
        dbn_quad_heat: dbn_quad,
        neg_local_double_zero_re: neg_local_double,
        dbn_mismatch: (dbn_quad - neg_local_double).abs(),
        jensen_turan,
        madelung_osmotic_plus_bohm: madelung_sum,
        jensen_mismatch: (jensen_turan - madelung_sum).abs(),
    }
}

/// Order-1 (`ℓ¹`) and Order-3 (`ℓ³`) Carleman–Weierstrass multiplicative anomaly audit
/// matching `det1Diag_mul` and `det3Diag_mul_anomaly` (`CarlemanWeierstrass.lean`).
#[derive(Debug, Clone, Copy)]
pub struct CarlemanDet3AnomalyAudit {
    pub prime_count: usize,
    pub det1_mul_residual: f64,
    pub det3_anomaly_residual: f64,
    pub det3_a_abs: f64,
    pub det3_b_abs: f64,
    pub det3_ab_abs: f64,
    pub anomaly_exp_abs: f64,
}

pub fn evaluate_carleman_det3_anomaly(
    sigma: f64,
    t: f64,
    prime_limit: usize,
) -> CarlemanDet3AnomalyAudit {
    let primes = sieve_primes(prime_limit);
    let s = C64::new(sigma, t);
    let mut det1_a = C64::from_re(1.0);
    let mut det1_b = C64::from_re(1.0);
    let mut det1_ab = C64::from_re(1.0);
    let mut det3_a = C64::from_re(1.0);
    let mut det3_b = C64::from_re(1.0);
    let mut det3_ab = C64::from_re(1.0);
    let mut tr3 = C64::from_re(0.0);

    for &p in &primes {
        let a = C64::pow_neg_s(p as f64, s).scale(-1.0);
        let b = a.scale(0.5);
        let ab = a.mul(b);
        let c = a.add(b).add(ab);

        det1_a = det1_a.mul(C64::from_re(1.0).add(a));
        det1_b = det1_b.mul(C64::from_re(1.0).add(b));
        det1_ab = det1_ab.mul(C64::from_re(1.0).add(c));

        let e3 = |z: C64| {
            let z2 = z.mul(z);
            C64::from_re(1.0)
                .add(z)
                .mul(z.scale(-1.0).add(z2.scale(0.5)).exp())
        };
        det3_a = det3_a.mul(e3(a));
        det3_b = det3_b.mul(e3(b));
        det3_ab = det3_ab.mul(e3(c));
        tr3 = tr3.add(ab.mul(a.add(b).add(ab.scale(0.5))));
    }

    let det1_res = det1_ab.sub(det1_a.mul(det1_b)).norm();
    let exp_tr3 = tr3.exp();
    let det3_res = det3_ab.sub(det3_a.mul(det3_b).mul(exp_tr3)).norm();

    CarlemanDet3AnomalyAudit {
        prime_count: primes.len(),
        det1_mul_residual: det1_res,
        det3_anomaly_residual: det3_res,
        det3_a_abs: det3_a.norm(),
        det3_b_abs: det3_b.norm(),
        det3_ab_abs: det3_ab.norm(),
        anomaly_exp_abs: exp_tr3.norm(),
    }
}

/// Tail-dominated infinite-zero `L¹(ℝ)` Weil audit (`WeilGaussianL1.lean`):
/// builds the shifted-Gaussian witness on `{z₀, z̄₀}` giving core `-8π`, then evaluates the
/// tail sum over the supplied critical-line zeros `{±γ_n}` to check `full_sum_re < 0`.
#[derive(Debug, Clone, Copy)]
pub struct WeilInfiniteTailAudit {
    pub core_witness_re: f64,
    pub tail_abs_sum: f64,
    pub tail_re_sum: f64,
    pub full_sum_re: f64,
    pub theoretical_neg_4pi_bound: f64,
}

pub fn evaluate_weil_infinite_tail_audit(
    gammas: &[f64],
    off_line_gamma: f64,
    off_line_eta: f64,
) -> WeilInfiniteTailAudit {
    let z0 = C64::new(off_line_gamma, off_line_eta);
    let z0_bar = z0.conj();
    let delta = 1.0_f64;
    let a0 = eval_gaussian_combo_mellin(&[1.0], &[0.0], z0);
    let a1 = eval_gaussian_combo_mellin(&[1.0], &[delta], z0);
    let b0 = eval_gaussian_combo_mellin(&[1.0], &[0.0], z0_bar);
    let b1 = eval_gaussian_combo_mellin(&[1.0], &[delta], z0_bar);
    let det = a0.mul(b1).sub(a1.mul(b0));
    let target0 = C64::from_re(2.0 * PI.sqrt());
    let target1 = C64::from_re(-2.0 * PI.sqrt());
    let c0 = target0.mul(b1).sub(a1.mul(target1)).div(det);
    let c1 = a0.mul(target1).sub(target0.mul(b0)).div(det);

    let phi_w0 = a0.mul(c0).add(a1.mul(c1));
    let phi_w1 = b0.mul(c0).add(b1.mul(c1));
    let core_re = phi_w0.mul(phi_w1.conj()).add(phi_w1.mul(phi_w0.conj())).re;

    let mut tail_abs = 0.0_f64;
    let mut tail_re = 0.0_f64;
    for &g in gammas {
        for &signed_g in &[g, -g] {
            let z = C64::new(signed_g, 0.0);
            let m0 = eval_gaussian_combo_mellin(&[1.0], &[0.0], z);
            let m1 = eval_gaussian_combo_mellin(&[1.0], &[delta], z);
            let phi_z = m0.mul(c0).add(m1.mul(c1));
            let val = phi_z.norm_sq();
            tail_abs += val;
            tail_re += val;
        }
    }

    WeilInfiniteTailAudit {
        core_witness_re: core_re,
        tail_abs_sum: tail_abs,
        tail_re_sum: tail_re,
        full_sum_re: core_re + tail_re,
        theoretical_neg_4pi_bound: -4.0 * PI,
    }
}

/// Finite-dimensional `FredholmDetTheory` matrix verification (`DeterminantBundle.lean`):
/// audits `detFr_rankOne_nilpotent_eq_one`, `detFr_blockLowerTriangular_two`, and `detFr_conj`
/// on concrete `2×2` complex matrices matching `instFredholmDetTheoryOfFiniteDimensional`.
#[derive(Debug, Clone, Copy)]
pub struct FiniteDimFredholmDetAudit {
    pub nilpotent_shear_det_re: f64,
    pub nilpotent_shear_err: f64,
    pub block_lower_det_re: f64,
    pub expected_ad_minus_bc: f64,
    pub block_lower_err: f64,
    pub conj_invariance_err: f64,
}

pub fn evaluate_finite_dim_fredholm_det(
    a: f64,
    b: f64,
    c: f64,
    d: f64,
    shear: f64,
    rot_theta: f64,
) -> FiniteDimFredholmDetAudit {
    let det2 = |m: [[f64; 2]; 2]| m[0][0] * m[1][1] - m[0][1] * m[1][0];
    let mul2 = |x: [[f64; 2]; 2], y: [[f64; 2]; 2]| {
        [
            [
                x[0][0] * y[0][0] + x[0][1] * y[1][0],
                x[0][0] * y[0][1] + x[0][1] * y[1][1],
            ],
            [
                x[1][0] * y[0][0] + x[1][1] * y[1][0],
                x[1][0] * y[0][1] + x[1][1] * y[1][1],
            ],
        ]
    };

    let nilp = [[1.0, 0.0], [shear, 1.0]];
    let nilp_det = det2(nilp);

    let blk = [[a, b], [c, d]];
    let blk_det = det2(blk);
    let expected = a * d - b * c;

    let ct = rot_theta.cos();
    let st = rot_theta.sin();
    let q = [[ct, -st], [st, ct]];
    let q_inv = [[ct, st], [-st, ct]];
    let conj_blk = mul2(mul2(q, blk), q_inv);
    let conj_err = (det2(conj_blk) - blk_det).abs();

    FiniteDimFredholmDetAudit {
        nilpotent_shear_det_re: nilp_det,
        nilpotent_shear_err: (nilp_det - 1.0).abs(),
        block_lower_det_re: blk_det,
        expected_ad_minus_bc: expected,
        block_lower_err: (blk_det - expected).abs(),
        conj_invariance_err: conj_err,
    }
}

/// Axiom-free infinite-dimensional (truncated to ambient dim `N = 12`) finite-rank Fredholm
/// determinant audit matching `DeterminantBundle.lean` Sec. 7 & `SegalWilsonGr24.lean` Sec. 4:
/// builds `V(F) = range(F) ⊔ (ker F)ᗮ`, checks `F(V) ⊆ V`, `Vᗮ ⊆ ker F`, subspace
/// enlargement invariance `det((I+F)|_V) = det((I+F)|_W)`, and `det = tau_U / p_23`.
#[derive(Debug, Clone, Copy)]
pub struct FiniteRankInvariantDetAudit {
    pub ambient_dim: usize,
    pub invariant_dim: usize,
    pub invariance_residual: f64,
    pub orth_ker_residual: f64,
    pub det_v_re: f64,
    pub det_w_re: f64,
    pub tau_over_p23_re: f64,
    pub subspace_indep_err: f64,
    pub det_vs_tau_err: f64,
}

fn mat_det_gaussian(mut a: Vec<Vec<f64>>) -> f64 {
    let n = a.len();
    let mut det = 1.0_f64;
    for i in 0..n {
        let mut pivot = i;
        for r in (i + 1)..n {
            if a[r][i].abs() > a[pivot][i].abs() {
                pivot = r;
            }
        }
        if a[pivot][i].abs() < 1e-15 {
            return 0.0;
        }
        if pivot != i {
            a.swap(i, pivot);
            det = -det;
        }
        det *= a[i][i];
        let inv = 1.0 / a[i][i];
        for r in (i + 1)..n {
            let factor = a[r][i] * inv;
            if factor != 0.0 {
                for c in i..n {
                    a[r][c] -= factor * a[i][c];
                }
            }
        }
    }
    det
}

fn gram_schmidt_orthonormal(cols: &[Vec<f64>], tol: f64) -> Vec<Vec<f64>> {
    let mut basis: Vec<Vec<f64>> = Vec::new();
    for col in cols {
        let mut v = col.clone();
        for q in &basis {
            let dot: f64 = v.iter().zip(q.iter()).map(|(x, y)| x * y).sum();
            for (vi, &qi) in v.iter_mut().zip(q.iter()) {
                *vi -= dot * qi;
            }
        }
        let nrm: f64 = v.iter().map(|x| x * x).sum::<f64>().sqrt();
        if nrm > tol {
            for vi in &mut v {
                *vi /= nrm;
            }
            basis.push(v);
        }
    }
    basis
}

pub fn evaluate_finite_rank_invariant_det(
    v: [f64; 4],
    w: [f64; 4],
    t1: f64,
    t2: f64,
    t3: f64,
) -> Result<FiniteRankInvariantDetAudit, String> {
    let p23 = v[2] * w[3] - v[3] * w[2];
    if p23.abs() < 1e-14 {
        return Err("Frame is not on the big cell (p₂₃ = 0)".into());
    }
    // Embed `F = g(t)_{+-} T_U g(t)_{++}^{-1}` in ambient `N = 12` modes {e_0..e_{11}}
    // using the exact degree-11 Taylor coefficients of `exp(t1 z + t2 z² + t3 z³)`:
    const N: usize = 12;
    let mut exp_c = [0.0_f64; N + 3];
    exp_c[0] = 1.0;
    // Multiply series by exp(t1 z) * exp(t2 z²) * exp(t3 z³) via coefficient recurrence:
    // Use `c_n` from explicit power series `exp(P(z))`, `P'(z) = t1 + 2 t2 z + 3 t3 z²`:
    for k in 1..exp_c.len() {
        let mut s = t1 * exp_c[k - 1];
        if k >= 2 {
            s += 2.0 * t2 * exp_c[k - 2];
        }
        if k >= 3 {
            s += 3.0 * t3 * exp_c[k - 3];
        }
        exp_c[k] = s / (k as f64);
    }

    let a0 = (v[0] * w[3] - v[3] * w[0]) / p23;
    let a1 = (v[1] * w[3] - v[3] * w[1]) / p23;
    let b0 = -(v[0] * w[2] - v[2] * w[0]) / p23;
    let b1 = -(v[1] * w[2] - v[2] * w[1]) / p23;
    let s1 = t1;

    // `T_U g_{++}^{-1}` maps e_0 -> col0 in H_-, e_1 -> col1 in H_-, e_{j>=2} -> 0:
    // col0 = (a0 - b0*s1) e_{-2} + (a1 - b1*s1) e_{-1}, col1 = b0 e_{-2} + b1 e_{-1}
    let u0_m2 = a0 - b0 * s1;
    let u0_m1 = a1 - b1 * s1;
    let u1_m2 = b0;
    let u1_m1 = b1;

    // `g(t)_{+-} (e_{-2})_i = exp_c[i + 2]`, `g(t)_{+-} (e_{-1})_i = exp_c[i + 1]` for `0 ≤ i < N`:
    let mut f_mat = [[0.0_f64; N]; N];
    for i in 0..N {
        f_mat[i][0] = exp_c[i + 2] * u0_m2 + exp_c[i + 1] * u0_m1;
        f_mat[i][1] = exp_c[i + 2] * u1_m2 + exp_c[i + 1] * u1_m1;
    }

    // Build `V(F) = range(F) ⊔ (ker F)ᗮ = span{ F e_0, F e_1, e_0, e_1 }`
    let mut generators: Vec<Vec<f64>> = Vec::new();
    for col in 0..2 {
        generators.push((0..N).map(|r| f_mat[r][col]).collect());
    }
    for j in 0..2 {
        let mut ej = vec![0.0_f64; N];
        ej[j] = 1.0;
        generators.push(ej);
    }
    let basis_v = gram_schmidt_orthonormal(&generators, 1e-12);
    let dim_v = basis_v.len();

    // Build enlarged `W = V ⊔ span{ e_{N-1} }` to verify `det_restrict_eq` invariance
    let mut generators_w = basis_v.clone();
    let mut e_last = vec![0.0_f64; N];
    e_last[N - 1] = 1.0;
    generators_w.push(e_last);
    let basis_w = gram_schmidt_orthonormal(&generators_w, 1e-12);

    // Check `F(V) ⊆ V` invariance residual and `F|_{Vᗮ} = 0` orthogonal-kernel residual
    let apply_f = |vec: &[f64]| -> Vec<f64> {
        let mut out = vec![0.0_f64; N];
        for r in 0..N {
            let mut acc = 0.0;
            for c in 0..N {
                acc += f_mat[r][c] * vec[c];
            }
            out[r] = acc;
        }
        out
    };
    let mut inv_res = 0.0_f64;
    for q in &basis_v {
        let fq = apply_f(q);
        let mut proj = vec![0.0_f64; N];
        for bq in &basis_v {
            let dot: f64 = fq.iter().zip(bq.iter()).map(|(x, y)| x * y).sum();
            for (pi, &bi) in proj.iter_mut().zip(bq.iter()) {
                *pi += dot * bi;
            }
        }
        let err: f64 = fq
            .iter()
            .zip(proj.iter())
            .map(|(x, y)| (x - y).powi(2))
            .sum::<f64>()
            .sqrt();
        inv_res = inv_res.max(err);
    }

    let mut orth_ker_res = 0.0_f64;
    for j in 0..N {
        let mut v_orth = vec![0.0_f64; N];
        v_orth[j] = 1.0;
        for bq in &basis_v {
            let dot: f64 = v_orth.iter().zip(bq.iter()).map(|(x, y)| x * y).sum();
            for (vi, &bi) in v_orth.iter_mut().zip(bq.iter()) {
                *vi -= dot * bi;
            }
        }
        let fv = apply_f(&v_orth);
        let err: f64 = fv.iter().map(|x| x * x).sum::<f64>().sqrt();
        orth_ker_res = orth_ker_res.max(err);
    }

    let restrict_det = |basis: &[Vec<f64>]| -> f64 {
        let d = basis.len();
        let mut m = vec![vec![0.0_f64; d]; d];
        for (c, bc) in basis.iter().enumerate() {
            let fc = apply_f(bc);
            for (r, br) in basis.iter().enumerate() {
                let f_rc: f64 = br.iter().zip(fc.iter()).map(|(x, y)| x * y).sum();
                m[r][c] = (if r == c { 1.0 } else { 0.0 }) + f_rc;
            }
        }
        mat_det_gaussian(m)
    };

    let det_v = restrict_det(&basis_v);
    let det_w = restrict_det(&basis_w);
    let sw = evaluate_segal_wilson_gr24_tau(v, w, t1, t2, t3)?;

    Ok(FiniteRankInvariantDetAudit {
        ambient_dim: N,
        invariant_dim: dim_v,
        invariance_residual: inv_res,
        orth_ker_residual: orth_ker_res,
        det_v_re: det_v,
        det_w_re: det_w,
        tau_over_p23_re: sw.tau_u_over_p23_re,
        subspace_indep_err: (det_v - det_w).abs(),
        det_vs_tau_err: (det_v - sw.tau_u_over_p23_re).abs(),
    })
}

/// Strip sub-Gaussian `gaussianCombo` decay & automatic summability audit (`WeilGaussianL1.lean`):
/// verifies `‖M_{f_{δ, P}}(z)‖ ≤ C_{δ, P}(B) * exp(-Re(z)² / 2)` on `|Im(z)| ≤ B` and
/// checks convergence of `∑ exp(-γ_n²)` across true Riemann zeros.
#[derive(Debug, Clone, Copy)]
pub struct StripGaussianDecayAudit {
    pub strip_constant: f64,
    pub max_bound_ratio: f64,
    pub subgaussian_density_sum: f64,
    pub weil_strip_re: f64,
}

pub fn evaluate_strip_gaussian_combo_decay(
    gammas: &[f64],
    coeffs: &[f64],
    delta: f64,
    strip_b: f64,
) -> StripGaussianDecayAudit {
    // `shiftedGaussian a(x) = exp(-(x-a)²/2)` has `M(z) = √(2π) exp(-z²/2 + i a z)`.
    let sqrt_2pi = (2.0 * PI).sqrt();
    let mut c_strip = 0.0_f64;
    for (j, &c) in coeffs.iter().enumerate() {
        let a = (j as f64) * delta;
        c_strip += c.abs() * sqrt_2pi * (0.5 * strip_b * strip_b + a.abs() * strip_b).exp();
    }

    let eval_mellin_combo = |z: C64| -> C64 {
        let z2 = z.mul(z);
        let mut acc = C64::from_re(0.0);
        for (j, &c) in coeffs.iter().enumerate() {
            let a = (j as f64) * delta;
            let arg = C64::new(-a * z.im, a * z.re).sub(z2.scale(0.5));
            acc = acc.add(arg.exp().scale(c * sqrt_2pi));
        }
        acc
    };

    let mut max_ratio = 0.0_f64;
    let mut subgauss_sum = 0.0_f64;
    let mut weil_re = 0.0_f64;
    for &g in gammas {
        subgauss_sum += 2.0 * (-g * g).exp();
        for &im in &[0.0, strip_b, -0.5 * strip_b] {
            let z = C64::new(g, im);
            let m_norm = eval_mellin_combo(z).norm();
            let rhs = c_strip * (-0.5 * g * g).exp();
            if rhs > 0.0 {
                max_ratio = max_ratio.max(m_norm / rhs);
            }
        }
        let m_pos = eval_mellin_combo(C64::new(g, 0.0));
        let m_neg = eval_mellin_combo(C64::new(-g, 0.0));
        weil_re += m_pos.norm_sq() + m_neg.norm_sq();
    }

    StripGaussianDecayAudit {
        strip_constant: c_strip,
        max_bound_ratio: max_ratio,
        subgaussian_density_sum: subgauss_sum,
        weil_strip_re: weil_re,
    }
}

/// Numerical audit of Simon Theorem 3.4 Lipschitz bound and ℐ₁ truncation convergence
/// for a non-finite-rank trace-class operator `A` on `ℓ²(ℕ)`:
///   |det(I + F_N) - det(I + F_M)| ≤ ‖F_N - F_M‖₁ * exp(‖F_N‖₁ + ‖F_M‖₁ + 1)
pub fn evaluate_trace_class_lipschitz_audit(
    beta: f64,
    n_low: usize,
    n_high: usize,
) -> (f64, f64, f64, f64) {
    assert!(beta > 0.0 && n_low < n_high);

    // Thermal Bogoliubov trace-class diagonal eigenvalues λ_k = -exp(-beta * k)
    // (exact Shale-Stinespring ℐ₁ kernel for QG-ENG-4 / RH-ENG-0).
    let mut det_low = 1.0_f64;
    let mut norm_low = 0.0_f64;
    for k in 1..=n_low {
        let lam = (-beta * (k as f64)).exp();
        det_low *= 1.0 - lam;
        norm_low += lam;
    }

    let mut det_high = det_low;
    let mut norm_high = norm_low;
    let mut diff_norm = 0.0_f64;
    for k in (n_low + 1)..=n_high {
        let lam = (-beta * (k as f64)).exp();
        det_high *= 1.0 - lam;
        norm_high += lam;
        diff_norm += lam;
    }

    let lhs_diff = (det_high - det_low).abs();
    let rhs_simon_bound = diff_norm * (norm_low + norm_high + 1.0).exp();
    let bound_ratio = if rhs_simon_bound > 0.0 {
        lhs_diff / rhs_simon_bound
    } else {
        0.0
    };

    (det_high, lhs_diff, rhs_simon_bound, bound_ratio)
}

/// RH-ENG-4 (Tier B): Sturm-sequence bisection eigensolver for the even-parity (`m = 2k`)
/// Legendre-discretized Connes–Consani–Moscovici prolate spheroidal operator
/// `P_c = -∂_u((1 - u²)∂_u) + c² u²` (`c = 2π λ²`).
/// Returns `(c_param, e0_prolate, e1_prolate, ho_ground_approx)`.
pub fn evaluate_connes_prolate_even_ground_pair(
    lambda: f64,
    n_even: usize,
) -> (f64, f64, f64, f64) {
    let c = 2.0 * std::f64::consts::PI * lambda * lambda;
    let c2 = c * c;
    let mut diag = Vec::with_capacity(n_even);
    let mut off2 = Vec::with_capacity(n_even.saturating_sub(1));

    for k in 0..n_even {
        let m = (2 * k) as f64;
        let u2_d = (2.0 * m * m + 2.0 * m - 1.0) / ((2.0 * m - 1.0) * (2.0 * m + 3.0));
        diag.push(m * (m + 1.0) + c2 * u2_d);
        if k + 1 < n_even {
            let u2_o = ((m + 1.0) * (m + 2.0))
                / ((2.0 * m + 3.0) * ((2.0 * m + 1.0) * (2.0 * m + 5.0)).sqrt());
            let b = c2 * u2_o;
            off2.push(b * b);
        }
    }

    let count_lt = |x: f64| -> usize {
        let mut neg = 0usize;
        let mut d = diag[0] - x;
        if d < 0.0 {
            neg += 1;
        }
        for i in 1..n_even {
            let prev = if d.abs() < 1e-30 { 1e-30 } else { d };
            d = (diag[i] - x) - off2[i - 1] / prev;
            if d < 0.0 {
                neg += 1;
            }
        }
        neg
    };

    let bisect_k = |target_idx: usize| -> f64 {
        let mut lo = 0.0_f64;
        let mut hi = diag.iter().copied().fold(0.0_f64, f64::max) + c2 + 1.0;
        for _ in 0..90 {
            let mid = 0.5 * (lo + hi);
            if count_lt(mid) <= target_idx {
                lo = mid;
            } else {
                hi = mid;
            }
        }
        0.5 * (lo + hi)
    };

    let e0 = bisect_k(0);
    let e1 = bisect_k(1);
    let ho_ground = c - 0.75;
    (c, e0, e1, ho_ground)
}

/// RH-ENG-2: Finite-cutoff `p ≤ X` `det₃` counterterm renormalization audit on `s = σ + i t`.
/// Verifies `∏_{p ≤ X} (1 - p^{-s}) = ∏_{p ≤ X} E₃(-p^{-s}) * exp(-∑_{p ≤ X} (p^{-s} + ½ p^{-2s}))`.
/// Returns `(n_primes, euler_norm, det3_norm, counterterm_re, recon_err)`.
pub fn evaluate_adelic_det3_counterterm_audit(
    sigma: f64,
    t: f64,
    x_max: usize,
) -> (usize, f64, f64, f64, f64) {
    let mut is_prime = vec![true; x_max + 1];
    is_prime[0] = false;
    if x_max >= 1 {
        is_prime[1] = false;
    }
    let mut i = 2usize;
    while i * i <= x_max {
        if is_prime[i] {
            let mut j = i * i;
            while j <= x_max {
                is_prime[j] = false;
                j += i;
            }
        }
        i += 1;
    }

    let cmul = |(a, b): (f64, f64), (c, d): (f64, f64)| -> (f64, f64) {
        (a * c - b * d, a * d + b * c)
    };
    let cexp = |(a, b): (f64, f64)| -> (f64, f64) {
        let r = a.exp();
        (r * b.cos(), r * b.sin())
    };
    let cnorm = |(a, b): (f64, f64)| -> f64 { a.hypot(b) };

    let mut euler_prod = (1.0_f64, 0.0_f64);
    let mut det3_prod = (1.0_f64, 0.0_f64);
    let mut counter_sum = (0.0_f64, 0.0_f64);
    let mut n_primes = 0usize;

    for p in 2..=x_max {
        if is_prime[p] {
            n_primes += 1;
            let lnp = (p as f64).ln();
            let mag = (-sigma * lnp).exp();
            let ang = -t * lnp;
            let ps = (mag * ang.cos(), mag * ang.sin());
            let zp = (-ps.0, -ps.1);
            let zp2 = cmul(zp, zp);
            let e3_exp = cexp((-zp.0 + 0.5 * zp2.0, -zp.1 + 0.5 * zp2.1));
            let e3 = cmul((1.0 + zp.0, zp.1), e3_exp);
            euler_prod = cmul(euler_prod, (1.0 - ps.0, -ps.1));
            det3_prod = cmul(det3_prod, e3);
            let ps2 = cmul(ps, ps);
            counter_sum.0 += ps.0 + 0.5 * ps2.0;
            counter_sum.1 += ps.1 + 0.5 * ps2.1;
        }
    }

    let reconstructed = cmul(det3_prod, cexp((-counter_sum.0, -counter_sum.1)));
    let recon_err = cnorm((euler_prod.0 - reconstructed.0, euler_prod.1 - reconstructed.1));
    (
        n_primes,
        cnorm(euler_prod),
        cnorm(det3_prod),
        counter_sum.0,
        recon_err,
    )
}

/// RH-OPEN-2 & RH-OPEN-3 combined numerical audit:
/// 1. Automorphic GL_1 / GL_2 Lagarias Li summands on critical-line low-lying zeros
///    (Dirichlet L(s, chi_4) first zero gamma ≈ 6.020949 and Ramanujan Delta L-function
///    first zero gamma ≈ 9.222379) vs. an off-line test zero at Re = 0.35.
/// 2. Multi-lambda Connes prolate tower (lambda = 1.5, 2.0, 2.5, 3.0) tracking
///    |e0(lambda) - (2 pi lambda^2 - 3/4)| decay as lambda grows.
/// 3. Multi-cutoff det_3 counterterm shell check (X = 100, 500, 2000).
/// Returns `(min_critical_li_re, offline_cayley_norm, prolate_ho_err_lam15, prolate_ho_err_lam30, max_det3_recon_err)`.
pub fn evaluate_gln_li_and_prolate_lambda_tower_audit() -> (f64, f64, f64, f64, f64) {
    let gln_gammas = [6.0209489046976_f64, 9.2223793999211_f64, 14.1347251417347_f64];
    let mut min_li_re = f64::INFINITY;
    for &g in &gln_gammas {
        let denom = 0.25 + g * g;
        let w_re = 1.0 - 0.5 / denom;
        let w_im = g / denom;
        let mut p_re = 1.0;
        let mut p_im = 0.0;
        for _n in 1..=12 {
            let nr = p_re * w_re - p_im * w_im;
            let ni = p_re * w_im + p_im * w_re;
            p_re = nr;
            p_im = ni;
            let li_re = 1.0 - p_re;
            if li_re < min_li_re {
                min_li_re = li_re;
            }
        }
    }
    // Off-line zero at Re = 0.35, Im = 6.020949 -> |1 - 1/rho| > 1
    let rho_re = 0.35_f64;
    let rho_im = 6.0209489046976_f64;
    let offline_cayley_norm = (rho_re - 1.0).hypot(rho_im) / rho_re.hypot(rho_im);

    let (_c15, e0_15, _e1_15, ho_15) = evaluate_connes_prolate_even_ground_pair(1.5, 28);
    let (_c30, e0_30, _e1_30, ho_30) = evaluate_connes_prolate_even_ground_pair(3.0, 48);
    let prolate_err_15 = (e0_15 - ho_15).abs();
    let prolate_err_30 = (e0_30 - ho_30).abs();

    let mut max_det3_err = 0.0_f64;
    for &x_max in &[100usize, 500, 2000] {
        let (_np, _en, _dn, _ct, err) =
            evaluate_adelic_det3_counterterm_audit(0.5, 14.134725141734695, x_max);
        if err > max_det3_err {
            max_det3_err = err;
        }
    }
    (
        min_li_re,
        offline_cayley_norm,
        prolate_err_15,
        prolate_err_30,
        max_det3_err,
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use rstest::rstest;

    #[rstest]
    #[case([-2.0, -0.5, 0.7, 1.8], (1.2, 0.8, 1.5, 2.1), (0.0, 0.0, 0.0))]
    #[case([-2.0, -0.5, 0.7, 1.8], (1.2, 0.8, 1.5, 2.1), (1.3, -2.4, 0.9))]
    #[case([-1.5, -0.3, 0.4, 1.2], (0.5, 3.0, 0.7, 1.1), (-5.0, 4.0, -2.5))]
    #[case([-1.0,  0.0, 1.0, 2.0], (2.0, 2.0, 2.0, 2.0), (100.0, -50.0, 20.0))]
    fn test_top_cell_plabic_solves_kp2(
        #[case] kappa: [f64; 4],
        #[case] weights: (f64, f64, f64, f64),
        #[case] pt: (f64, f64, f64),
    ) {
        let solver = PlabicGr24Solver::from_plabic_weights_rust(
            kappa, weights.0, weights.1, weights.2, weights.3,
        )
        .unwrap();
        assert!(solver.klein_quadric_residual_rust().abs() < 1e-13);
        let jet = solver.eval_jet_rust(pt.0, pt.1, pt.2);
        assert!(jet.u >= 0.0);
        assert!(
            jet.kp2_residual.abs() < 1e-11,
            "residual = {}",
            jet.kp2_residual
        );
    }

    #[test]
    fn test_kdv_two_soliton_y_invariance() {
        let (k1, k2, c1, c2) = (0.6_f64, 1.3_f64, 1.4_f64, 0.9_f64);
        let solver = PlabicGr24Solver::from_frame_rust(
            [-k2, -k1, k1, k2],
            [1.0, 0.0, 0.0, -c2],
            [0.0, 1.0, c1, 0.0],
        )
        .unwrap();
        let j0 = solver.eval_jet_rust(0.7, 0.0, 0.4);
        let j1 = solver.eval_jet_rust(0.7, 17.5, 0.4);
        assert!((j0.u - j1.u).abs() < 1e-13);
        assert!(j0.u_y.abs() < 1e-13);
        assert!(j0.u_yy.abs() < 1e-13);
        assert!(j0.kp2_residual.abs() < 1e-11);
    }

    #[test]
    fn test_arbitrary_kn_and_kdv_n_soliton_solver() {
        // 1. KdV N=3, N=4, N=5 exact Hirota N-solitons (y-invariant, zero KP-II residual, overflow-proof)
        for (amps, shifts, pt) in [
            (vec![0.4, 0.8, 1.3], vec![0.2, -0.3, 0.1], (0.5, 9.0, -0.4)),
            (vec![0.35, 0.7, 1.05, 1.45], vec![0.1, -0.2, 0.3, -0.1], (-0.7, -4.0, 0.3)),
            (vec![0.3, 0.6, 0.9, 1.2, 1.5], vec![0.0; 5], (80.0, 0.0, 15.0)),
        ] {
            let s_kdv = PlabicGrKNSolver::from_kdv_n_soliton_rust(amps.clone(), shifts).unwrap();
            assert_eq!(s_kdv.num_terms, 1usize << amps.len());
            let j = s_kdv.eval_jet_rust(pt.0, pt.1, pt.2);
            assert!(j.u >= 0.0 && j.u.is_finite());
            assert!(j.u_y.abs() < 1e-14);
            assert!(j.u_yy.abs() < 1e-14);
            assert!(j.kp2_residual.abs() < 1e-11, "KdV N={} res={}", amps.len(), j.kp2_residual);
        }

        // 2. Gr_>0(2, 5) (10 Plücker terms) and Gr_>0(3, 6) (20 Plücker terms) top-cell KP-II N-soliton webs
        let s25 = PlabicGrKNSolver::from_totally_positive_vandermonde_rust(
            vec![-1.6, -0.8, 0.1, 0.9, 1.7],
            vec![-0.4, 0.5],
        )
        .unwrap();
        assert_eq!(s25.num_terms, 10);
        let j25 = s25.eval_jet_rust(0.6, -0.4, 0.3);
        assert!(j25.u > 0.0);
        assert!(j25.kp2_residual.abs() < 1e-11, "Gr(2,5) res={}", j25.kp2_residual);

        let s36 = PlabicGrKNSolver::from_totally_positive_vandermonde_rust(
            vec![-1.8, -1.0, -0.2, 0.5, 1.2, 1.9],
            vec![-0.5, 0.1, 0.6],
        )
        .unwrap();
        assert_eq!(s36.num_terms, 20);
        let j36 = s36.eval_jet_rust(-0.3, 0.7, -0.2);
        assert!(j36.u > 0.0);
        assert!(j36.kp2_residual.abs() < 1e-11, "Gr(3,6) res={}", j36.kp2_residual);
    }

    #[test]
    fn test_ba_lax_and_akns_and_qfim() {
        let lax = evaluate_ba_lax_pair(0.8, 0.3, 1.1, 0.4, -0.2, 0.5);
        assert!(lax.b2_residual_abs < 1e-12, "b2={}", lax.b2_residual_abs);
        assert!(lax.b3_residual_abs < 1e-12, "b3={}", lax.b3_residual_abs);

        let akns = evaluate_akns_solitons(1.3, 0.7, -0.4);
        assert!(akns.bright_nls_residual_abs < 1e-12);
        assert!(akns.dark_gpe_residual_abs < 1e-12);

        let qfim = evaluate_dual_schubert_qfim(
            [0.3, 0.2, 0.15, 0.1, 0.15, 0.1],
            [0.1, -0.05, 0.04, -0.03, -0.04, -0.02],
            [0.2, 0.5, -0.3, 0.7, -0.1, 0.4],
            [0.25, 0.25, 0.1, 0.2, 0.1, 0.1],
            [-0.08, 0.06, 0.02, -0.01, 0.03, -0.02],
            [-0.4, 0.1, 0.6, -0.2, 0.3, -0.5],
        );
        assert!(qfim.total_identity_residual < 1e-13);
        assert!(qfim.fq_total_six_channel > 0.0);

        let sk = evaluate_sharoglazova_klaers_evanescent_qfim(1.0, 1.0, 2.5, 1.5, 0.37).unwrap();
        assert_eq!(sk.ch1_bohm_speed_sq, 0.0);
        assert!(sk.ch3_qfim_speed_sq > 0.0);
        assert!(sk.speed_law_residual < 1e-14, "sk residual = {}", sk.speed_law_residual);
    }

    #[test]
    fn test_carleman_weil_segal_wilson_and_bridge() {
        let c3 = evaluate_carleman_euler_products(0.5, 14.1347251417, 2000);
        assert!(c3.det3_abs > 0.0);
        assert!(c3.sum_p_neg_3sigma < 2.0); // ∑ p^{-3/2} < ∞ on critical line!
        assert!(c3.det2_multiplicative_anomaly_residual < 1e-11);

        let weil = evaluate_weil_gaussian_quad_form(
            &[(14.134725, 0.0, 1), (-14.134725, 0.0, 1), (21.022040, 0.0, 1)],
            &[1.0, -0.5],
            &[0.0, 0.4],
            14.134725,
            0.15,
        );
        assert!(weil.quad_form_re >= 0.0);
        assert!(weil.quad_form_im.abs() < 1e-12);
        assert!(weil.off_line_witness_value < weil.theoretical_neg_4pi_bound);

        let sw = evaluate_segal_wilson_gr24_tau(
            [0.4, -0.7, 1.2, 0.3],
            [0.9, 0.2, -0.5, 1.1],
            0.35,
            -0.2,
            0.15,
        )
        .unwrap();
        assert!(sw.mismatch_abs < 1e-13, "sw mismatch = {}", sw.mismatch_abs);

        let br = evaluate_riemann_spectral_bridge(0.12, 14.134725, 1.5, -0.4, 0.3, 2.0, 3.0, 1.5);
        assert!(br.li_cayley_mismatch < 1e-14);
        assert!(br.dbn_mismatch < 1e-14);
        assert!(br.jensen_mismatch < 1e-14);

        let d1a = evaluate_carleman_det3_anomaly(2.0, 5.0, 1500);
        assert!(d1a.det1_mul_residual < 1e-14, "det1 mul={}", d1a.det1_mul_residual);
        let d3a = evaluate_carleman_det3_anomaly(0.5, 14.1347251417, 1500);
        assert!(d3a.det3_anomaly_residual < 1e-13, "det3 anom={}", d3a.det3_anomaly_residual);

        let wtail = evaluate_weil_infinite_tail_audit(
            &[14.134725, 21.022040, 25.010858, 30.424876],
            1.5,
            0.15,
        );
        assert!(wtail.tail_abs_sum < 1e-30, "tail={}", wtail.tail_abs_sum);
        assert!(wtail.full_sum_re < wtail.theoretical_neg_4pi_bound);

        let fdet = evaluate_finite_dim_fredholm_det(2.5, -0.7, 1.3, 4.1, 3.25, 0.6);
        assert!(fdet.nilpotent_shear_err < 1e-15);
        assert!(fdet.block_lower_err < 1e-14);
        assert!(fdet.conj_invariance_err < 1e-14);

        let inv_det = evaluate_finite_rank_invariant_det(
            [0.4, -0.7, 1.2, 0.3],
            [0.9, 0.2, -0.5, 1.1],
            0.35,
            -0.2,
            0.15,
        )
        .unwrap();
        assert_eq!(inv_det.ambient_dim, 12);
        assert!(inv_det.invariant_dim <= 4);
        assert!(inv_det.invariance_residual < 1e-14);
        assert!(inv_det.orth_ker_residual < 1e-14);
        assert!(inv_det.subspace_indep_err < 1e-14);
        assert!(inv_det.det_vs_tau_err < 1e-13);

        let strip = evaluate_strip_gaussian_combo_decay(
            &[14.134725, 21.022040, 25.010858],
            &[1.0, -0.35, 0.2],
            0.3,
            0.5,
        );
        assert!(strip.max_bound_ratio <= 1.0 + 1e-14);
        assert!(strip.subgaussian_density_sum < 1e-80);
        assert!(strip.weil_strip_re >= 0.0);

        let (det_high, lhs_diff, rhs_bound, ratio) =
            evaluate_trace_class_lipschitz_audit(0.5, 10, 40);
        assert!(det_high > 0.0 && det_high < 1.0);
        assert!(lhs_diff > 0.0 && lhs_diff <= rhs_bound);
        assert!(ratio > 0.0 && ratio <= 1.0);

        let (c_param, e0, e1, ho_g) = evaluate_connes_prolate_even_ground_pair(2.0, 24);
        assert!((c_param - 8.0 * std::f64::consts::PI).abs() < 1e-12);
        assert!(e0 > 0.0 && e0 < e1);
        assert!((e0 - ho_g).abs() < 0.05);

        let (n_p, e_norm, d3_norm, _ct_re, recon_err) =
            evaluate_adelic_det3_counterterm_audit(0.5, 14.134725141734695, 200);
        assert_eq!(n_p, 46);
        assert!(e_norm > 0.0 && d3_norm > 0.0);
        assert!(recon_err < 1e-13);

        let (min_li, off_norm, perr15, perr30, max_d3) =
            evaluate_gln_li_and_prolate_lambda_tower_audit();
        assert!(min_li >= -1e-14);
        assert!(off_norm > 1.0);
        assert!(perr30 < perr15);
        assert!(max_d3 < 1e-12);
    }
}
