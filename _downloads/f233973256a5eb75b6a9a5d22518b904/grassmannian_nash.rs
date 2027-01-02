//! Grassmannian, Plücker-minor, QFIM–Mpemba, G-EBR/DPP, Ihara–Selberg cocycle,
//! QCI-GXC homotopy, and Complex Plabic VRC diagnostics for bimatrix Nash equilibria.
//!
//! Source provenance: `data/chats/Grassmannian-Nash-Equilibrium.md`.
//! All claims here are finite numerical/algebraic verifications; they do NOT establish
//! polynomial-time worst-case PPAD/factoring algorithms or unconditional quantum speedups.

use std::collections::HashSet;

#[derive(Debug, Clone, PartialEq)]
pub struct NashEquilibriumCert {
    pub s1: Vec<usize>,
    pub s2: Vec<usize>,
    pub x: Vec<f64>,
    pub y: Vec<f64>,
    pub u: f64,
    pub v: f64,
    pub orientation_sign: i8,
    pub max_dev_regret: f64,
    pub active_prob_margin: f64,
    pub inactive_br_slack: f64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct Spinor2x2Eval {
    pub pure_mask: u8,
    pub wy: [f64; 2],
    pub wx: [f64; 2],
    pub u_num: f64,
    pub v_num: f64,
    pub has_mixed: bool,
    pub segre_residual: f64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct PhaseDiagramSummary {
    pub grid: usize,
    pub total_games: usize,
    pub max_segre_residual: f64,
    pub regimes: Vec<(u8, bool, usize)>,
}

#[derive(Debug, Clone, PartialEq)]
pub struct WarmStartResult {
    pub x: Vec<f64>,
    pub y: Vec<f64>,
    pub nodes_checked: usize,
    pub s1: Vec<usize>,
    pub s2: Vec<usize>,
    pub u: f64,
    pub v: f64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct MultiNashResult {
    pub equilibria: Vec<NashEquilibriumCert>,
    pub iters_run: usize,
    pub final_logdet_g: f64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct IharaCocycleResult {
    pub bass_lhs: f64,
    pub bass_rhs: f64,
    pub bass_abs_diff: f64,
    pub spectral_radius_b: f64,
    pub holonomy_1_cocycle: i8,
    pub product_2_cocycle: i8,
}

#[derive(Debug, Clone, PartialEq)]
pub struct HomotopyResult {
    pub gxc_steps: usize,
    pub full_solves: usize,
    pub pivots: usize,
    pub end_s1: Vec<usize>,
    pub end_s2: Vec<usize>,
    pub end_x: Vec<f64>,
    pub end_y: Vec<f64>,
    pub end_u: f64,
    pub end_v: f64,
    pub drift_vs_cold: f64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct VrcProbeResult {
    pub real_shadow: Vec<f64>,
    pub max_imag_leakage: f64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct GroverQubitEstimate {
    pub support_qubits: usize,
    pub bit_width_b: usize,
    pub minor_ancillas: usize,
    pub flag_qubits: usize,
    pub scratch_qubits: usize,
    pub total_qubits: usize,
}

#[derive(Debug, Clone, PartialEq)]
pub struct ZampetakisCounts {
    pub n: i128,
    pub l_count: i128,
    pub h_count: i128,
    pub doubled_signed_excess: i128,
    pub matches_2n: bool,
}

#[derive(Debug, Clone, PartialEq)]
pub struct NashCheckFiguresAudit {
    pub bos_mixed_u: f64,
    pub bos_mixed_v: f64,
    pub bos_max_dev_regret: f64,
    pub rps_max_err: f64,
    pub gen_rps_15_err: f64,
    pub gen_rps_25_err: f64,
    pub phase_max_segre_residual: f64,
    pub ihara_bass_abs_diff: f64,
    pub ihara_holonomy_1: i8,
    pub ihara_product_2: i8,
    pub homotopy_pivots: usize,
    pub homotopy_drift: f64,
    pub vrc_max_imag_leakage: f64,
    pub zampetakis_15_matches: bool,
    pub bos_grover_total_qubits: usize,
    pub rps_grover_total_qubits: usize,
}

#[inline]
fn matvec(m: usize, n: usize, mat: &[f64], v: &[f64], out: &mut [f64]) {
    let v = &v[..n];
    for (i, o) in out[..m].iter_mut().enumerate() {
        let row = &mat[i * n..(i + 1) * n];
        let mut acc = 0.0_f64;
        for (&a, &b) in row.iter().zip(v.iter()) {
            acc = a.mul_add(b, acc);
        }
        *o = acc;
    }
}

#[inline]
fn softmax_rows(rows: usize, cols: usize, theta: &[f64], out: &mut [f64]) {
    for r in 0..rows {
        let off = r * cols;
        let t = &theta[off..off + cols];
        let o = &mut out[off..off + cols];
        let max_t = t.iter().copied().fold(f64::NEG_INFINITY, f64::max);
        let mut s = 0.0_f64;
        for (oi, &ti) in o.iter_mut().zip(t.iter()) {
            let e = (ti - max_t).exp();
            *oi = e;
            s += e;
        }
        let inv = 1.0 / s;
        for oi in o.iter_mut() {
            *oi *= inv;
        }
    }
}

/// Gaussian elimination with partial pivoting for determinant and orientation sign.
pub fn det_and_sign(k: usize, mat: &[f64], tol: f64) -> Option<(f64, i8)> {
    let mut a = mat.to_vec();
    let mut swaps = 0usize;
    let mut det = 1.0_f64;
    for col in 0..k {
        let mut piv = col;
        let mut max_v = a[col * k + col].abs();
        for r in (col + 1)..k {
            let v = a[r * k + col].abs();
            if v > max_v {
                max_v = v;
                piv = r;
            }
        }
        if max_v < tol {
            return None;
        }
        if piv != col {
            for j in col..k {
                a.swap(col * k + j, piv * k + j);
            }
            swaps += 1;
        }
        let diag = a[col * k + col];
        det *= diag;
        let inv = 1.0 / diag;
        for r in (col + 1)..k {
            let f = a[r * k + col] * inv;
            for j in (col + 1)..k {
                a[r * k + j] = (-f).mul_add(a[col * k + j], a[r * k + j]);
            }
        }
    }
    if swaps % 2 == 1 {
        det = -det;
    }
    let sign = if det.is_finite() && det != 0.0 {
        if det > 0.0 { 1 } else { -1 }
    } else {
        return None;
    };
    Some((det, sign))
}

/// Exact signed `k × k` maximal minors of the augmented matrix `[M | -1]`.
pub fn plucker_kernel_minors(m: &[f64], k: usize, tol: f64) -> (Vec<f64>, f64) {
    let cols = k + 1;
    let mut aug = vec![0.0_f64; k * cols];
    for r in 0..k {
        for c in 0..k {
            aug[r * cols + c] = m[r * k + c];
        }
        aug[r * cols + k] = -1.0;
    }
    let mut sub = vec![0.0_f64; k * k];
    let mut minors = vec![0.0_f64; cols];
    for drop_j in 0..cols {
        for r in 0..k {
            let mut dst = 0;
            for c in 0..cols {
                if c == drop_j {
                    continue;
                }
                sub[r * k + dst] = aug[r * cols + c];
                dst += 1;
            }
        }
        let det = det_and_sign(k, &sub, tol).map(|(d, _)| d).unwrap_or(0.0);
        let sign = if drop_j % 2 == 0 { 1.0 } else { -1.0 };
        minors[drop_j] = sign * det;
    }
    let u_minor = minors[k];
    minors.truncate(k);
    (minors, u_minor)
}

/// Invert a `k × k` matrix via Gauss-Jordan with partial pivoting; returns `(inv, det)`.
fn invert_matrix(k: usize, mat: &[f64], tol: f64) -> Option<(Vec<f64>, f64)> {
    let mut a = mat.to_vec();
    let mut inv = vec![0.0_f64; k * k];
    for i in 0..k {
        inv[i * k + i] = 1.0;
    }
    let mut det = 1.0_f64;
    for col in 0..k {
        let mut piv = col;
        let mut max_v = a[col * k + col].abs();
        for r in (col + 1)..k {
            let v = a[r * k + col].abs();
            if v > max_v {
                max_v = v;
                piv = r;
            }
        }
        if max_v < tol {
            return None;
        }
        if piv != col {
            for j in 0..k {
                a.swap(col * k + j, piv * k + j);
                inv.swap(col * k + j, piv * k + j);
            }
            det = -det;
        }
        let diag = a[col * k + col];
        det *= diag;
        let inv_diag = 1.0 / diag;
        for j in 0..k {
            a[col * k + j] *= inv_diag;
            inv[col * k + j] *= inv_diag;
        }
        for r in 0..k {
            if r == col {
                continue;
            }
            let f = a[r * k + col];
            if f == 0.0 {
                continue;
            }
            for j in 0..k {
                a[r * k + j] = (-f).mul_add(a[col * k + j], a[r * k + j]);
                inv[r * k + j] = (-f).mul_add(inv[col * k + j], inv[r * k + j]);
            }
        }
    }
    Some((inv, det))
}

fn invert_spd_logdet(k: usize, g: &mut [f64], inv: &mut [f64]) -> Option<f64> {
    inv[..k * k].fill(0.0);
    for i in 0..k {
        inv[i * k + i] = 1.0;
    }
    let mut logdet = 0.0_f64;
    for col in 0..k {
        let mut piv = col;
        let mut max_v = g[col * k + col].abs();
        for r in (col + 1)..k {
            let v = g[r * k + col].abs();
            if v > max_v {
                max_v = v;
                piv = r;
            }
        }
        if max_v < 1e-15 {
            return None;
        }
        if piv != col {
            for j in 0..k {
                g.swap(col * k + j, piv * k + j);
                inv.swap(col * k + j, piv * k + j);
            }
        }
        let diag = g[col * k + col];
        logdet += diag.abs().ln();
        let inv_diag = 1.0 / diag;
        for j in 0..k {
            g[col * k + j] *= inv_diag;
            inv[col * k + j] *= inv_diag;
        }
        for r in 0..k {
            if r == col {
                continue;
            }
            let f = g[r * k + col];
            if f == 0.0 {
                continue;
            }
            for j in 0..k {
                g[r * k + j] = (-f).mul_add(g[col * k + j], g[r * k + j]);
                inv[r * k + j] = (-f).mul_add(inv[col * k + j], inv[r * k + j]);
            }
        }
    }
    Some(logdet)
}

fn mul_inv_ones(k: usize, inv: &[f64]) -> Vec<f64> {
    let mut w = vec![0.0_f64; k];
    for r in 0..k {
        let mut acc = 0.0_f64;
        for c in 0..k {
            acc += inv[r * k + c];
        }
        w[r] = acc;
    }
    w
}

/// Shift payoffs so equilibrium value is bounded away from 0, certify support `(s1, s2)`,
/// and compute the QCI `do()`-regret audit tuple.
pub fn certify_support(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    s1: &[usize],
    s2: &[usize],
    tol: f64,
) -> Option<NashEquilibriumCert> {
    let k = s1.len();
    if k == 0 || k != s2.len() || m == 0 || n == 0 || a.len() != m * n || b.len() != m * n {
        return None;
    }
    if s1.iter().any(|&i| i >= m) || s2.iter().any(|&j| j >= n) {
        return None;
    }
    let mut s1_uniq = s1.to_vec();
    let mut s2_uniq = s2.to_vec();
    s1_uniq.sort_unstable();
    s1_uniq.dedup();
    s2_uniq.sort_unstable();
    s2_uniq.dedup();
    if s1_uniq.len() != k || s2_uniq.len() != k {
        return None;
    }
    let min_a = a.iter().copied().fold(f64::INFINITY, f64::min);
    let min_b = b.iter().copied().fold(f64::INFINITY, f64::min);
    let shift_a = if min_a <= 0.0 { 1.0 - min_a } else { 0.0 };
    let shift_b = if min_b <= 0.0 { 1.0 - min_b } else { 0.0 };

    let mut a_sub = vec![0.0_f64; k * k];
    let mut bt_sub = vec![0.0_f64; k * k];
    for (ii, &i) in s1.iter().enumerate() {
        for (jj, &j) in s2.iter().enumerate() {
            a_sub[ii * k + jj] = a[i * n + j] + shift_a;
            bt_sub[jj * k + ii] = b[i * n + j] + shift_b;
        }
    }

    let (a_inv, det_a) = invert_matrix(k, &a_sub, 1e-12)?;
    let (bt_inv, det_bt) = invert_matrix(k, &bt_sub, 1e-12)?;
    let wy = mul_inv_ones(k, &a_inv);
    let wx = mul_inv_ones(k, &bt_inv);

    let sy: f64 = wy.iter().sum();
    let sx: f64 = wx.iter().sum();
    if sy.abs() < 1e-12 || sx.abs() < 1e-12 {
        return None;
    }
    let y_sub: Vec<f64> = wy.iter().map(|&v| v / sy).collect();
    let x_sub: Vec<f64> = wx.iter().map(|&v| v / sx).collect();

    if y_sub.iter().any(|&v| v <= -tol) || x_sub.iter().any(|&v| v <= -tol) {
        return None;
    }
    let u = 1.0 / sy - shift_a;
    let v = 1.0 / sx - shift_b;

    let mut xf = vec![0.0_f64; m];
    let mut yf = vec![0.0_f64; n];
    for (&i, &xv) in s1.iter().zip(x_sub.iter()) {
        xf[i] = xv;
    }
    for (&j, &yv) in s2.iter().zip(y_sub.iter()) {
        yf[j] = yv;
    }

    let mut max_dev_regret = f64::NEG_INFINITY;
    let mut inactive_br_slack = f64::INFINITY;
    for i in 0..m {
        let mut val = 0.0_f64;
        for j in 0..n {
            val = a[i * n + j].mul_add(yf[j], val);
        }
        let reg = val - u;
        if reg > tol {
            return None;
        }
        max_dev_regret = max_dev_regret.max(reg);
        if !s1.contains(&i) {
            inactive_br_slack = inactive_br_slack.min(-reg);
        }
    }
    for j in 0..n {
        let mut val = 0.0_f64;
        for i in 0..m {
            val = b[i * n + j].mul_add(xf[i], val);
        }
        let reg = val - v;
        if reg > tol {
            return None;
        }
        max_dev_regret = max_dev_regret.max(reg);
        if !s2.contains(&j) {
            inactive_br_slack = inactive_br_slack.min(-reg);
        }
    }

    let active_min_x = x_sub.iter().copied().fold(f64::INFINITY, f64::min);
    let active_min_y = y_sub.iter().copied().fold(f64::INFINITY, f64::min);
    let orientation_sign = if det_a * det_bt >= 0.0 { 1 } else { -1 };

    Some(NashEquilibriumCert {
        s1: s1.to_vec(),
        s2: s2.to_vec(),
        x: xf,
        y: yf,
        u,
        v,
        orientation_sign,
        max_dev_regret,
        active_prob_margin: active_min_x.min(active_min_y),
        inactive_br_slack,
    })
}

/// Division-free 2×2 bimatrix spinor/Plücker evaluator matching the WGSL shader.
pub fn division_free_2x2_eval(a: [f64; 4], b: [f64; 4]) -> Spinor2x2Eval {
    let [a00, a01, a10, a11] = a;
    let [b00, b01, b10, b11] = b;

    let mut pure_mask = 0u8;
    if a00 >= a10 && b00 >= b01 {
        pure_mask |= 0b1000;
    }
    if a01 >= a11 && b01 >= b00 {
        pure_mask |= 0b0100;
    }
    if a10 >= a00 && b10 >= b11 {
        pure_mask |= 0b0010;
    }
    if a11 >= a01 && b11 >= b10 {
        pure_mask |= 0b0001;
    }

    let wy = [a11 - a01, a00 - a10];
    let wx = [b11 - b10, b00 - b01];
    let u_num = a00 * a11 - a01 * a10;
    let v_num = b00 * b11 - b01 * b10;

    let same_y = (wy[0] > 0.0 && wy[1] > 0.0) || (wy[0] < 0.0 && wy[1] < 0.0);
    let same_x = (wx[0] > 0.0 && wx[1] > 0.0) || (wx[0] < 0.0 && wx[1] < 0.0);
    let has_mixed = same_x && same_y;

    let p00 = wx[0] * wy[0];
    let p01 = wx[0] * wy[1];
    let p10 = wx[1] * wy[0];
    let p11 = wx[1] * wy[1];
    let segre_residual = (p00 * p11 - p01 * p10).abs();

    Spinor2x2Eval {
        pure_mask,
        wy,
        wx,
        u_num,
        v_num,
        has_mixed,
        segre_residual,
    }
}

/// Sweep `grid × grid` deformations `A=[[a00,0],[0,1]], B=[[1,0],[0,b11]]` on `[lo, hi]²`.
pub fn sweep_2x2_phase_diagram(grid: usize, lo: f64, hi: f64) -> PhaseDiagramSummary {
    let mut counts: std::collections::BTreeMap<(u8, bool), usize> = std::collections::BTreeMap::new();
    let mut max_segre = 0.0_f64;
    let denom = if grid > 1 { (grid - 1) as f64 } else { 1.0 };

    for ix in 0..grid {
        let a00 = lo + (hi - lo) * (ix as f64) / denom;
        for iy in 0..grid {
            let b11 = lo + (hi - lo) * (iy as f64) / denom;
            let ev = division_free_2x2_eval([a00, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, b11]);
            max_segre = max_segre.max(ev.segre_residual);
            *counts.entry((ev.pure_mask, ev.has_mixed)).or_insert(0) += 1;
        }
    }

    PhaseDiagramSummary {
        grid,
        total_games: grid * grid,
        max_segre_residual: max_segre,
        regimes: counts
            .into_iter()
            .map(|((mask, hm), c)| (mask, hm, c))
            .collect(),
    }
}

/// Build the generalized Rock–Paper–Scissors payoff matrix shifted by `shift`.
pub fn generalized_rps_matrices(n: usize, shift: f64) -> (Vec<f64>, Vec<f64>) {
    let half = (n - 1) / 2;
    let mut a = vec![0.0_f64; n * n];
    let mut b = vec![0.0_f64; n * n];
    for i in 0..n {
        for j in 0..n {
            let d = (i + n - j) % n;
            let val = if d == 0 {
                0.0
            } else if d <= half {
                1.0
            } else {
                -1.0
            };
            a[i * n + j] = val + shift;
            b[i * n + j] = -val + shift;
        }
    }
    (a, b)
}

/// Strong Mpemba + QFIM warm-start with immediate full-support certification.
pub fn qfim_mpemba_warm_start(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    steps: usize,
    lr: f64,
    beta: f64,
    tol: f64,
) -> Option<WarmStartResult> {
    let mut bt = vec![0.0_f64; n * m];
    for i in 0..m {
        for j in 0..n {
            bt[j * m + i] = b[i * n + j];
        }
    }
    let mut theta_x = vec![0.0_f64; m];
    let mut theta_y = vec![0.0_f64; n];
    for (i, t) in theta_x.iter_mut().enumerate() {
        *t = 0.05 * ((i as f64 + 1.0).sin());
    }
    for (j, t) in theta_y.iter_mut().enumerate() {
        *t = 0.05 * ((j as f64 + 1.0).cos());
    }
    let mut x = vec![0.0_f64; m];
    let mut y = vec![0.0_f64; n];
    softmax_rows(1, m, &theta_x, &mut x);
    softmax_rows(1, n, &theta_y, &mut y);

    let mut ema_x = x.clone();
    let mut ema_y = y.clone();
    let mut x_new = vec![0.0_f64; m];
    let mut y_new = vec![0.0_f64; n];
    let mut px = vec![0.0_f64; m];
    let mut py = vec![0.0_f64; n];

    for _ in 0..steps {
        matvec(m, n, a, &y, &mut px);
        matvec(n, m, &bt, &x, &mut py);
        let ux: f64 = x.iter().zip(px.iter()).map(|(a, b)| a * b).sum();
        let uy: f64 = y.iter().zip(py.iter()).map(|(a, b)| a * b).sum();
        for i in 0..m {
            theta_x[i] += lr * (px[i] - ux);
        }
        for j in 0..n {
            theta_y[j] += lr * (py[j] - uy);
        }
        softmax_rows(1, m, &theta_x, &mut x_new);
        softmax_rows(1, n, &theta_y, &mut y_new);

        let mut sx = 0.0;
        for i in 0..m {
            ema_x[i] = (1.0 - beta) * ema_x[i] + beta * x_new[i];
            x[i] = 0.5 * (x_new[i] + ema_x[i]);
            sx += x[i];
        }
        for xi in &mut x {
            *xi /= sx;
        }
        let mut sy = 0.0;
        for j in 0..n {
            ema_y[j] = (1.0 - beta) * ema_y[j] + beta * y_new[j];
            y[j] = 0.5 * (y_new[j] + ema_y[j]);
            sy += y[j];
        }
        for yj in &mut y {
            *yj /= sy;
        }
    }

    // Extract candidate support genuinely from warm-start weights (no hardcoded full-support bias)
    let mut nodes_checked = 0usize;
    let thresh_x = 1.0 / (4.0 * (m as f64));
    let thresh_y = 1.0 / (4.0 * (n as f64));
    let ws_s1: Vec<usize> = (0..m).filter(|&i| x[i] > thresh_x).collect();
    let ws_s2: Vec<usize> = (0..n).filter(|&j| y[j] > thresh_y).collect();
    if !ws_s1.is_empty() && ws_s1.len() == ws_s2.len() {
        nodes_checked += 1;
        if let Some(cert) = certify_support(a, b, m, n, &ws_s1, &ws_s2, tol) {
            return Some(WarmStartResult {
                x: cert.x,
                y: cert.y,
                nodes_checked,
                s1: cert.s1,
                s2: cert.s2,
                u: cert.u,
                v: cert.v,
            });
        }
    }

    let mut ix_ord: Vec<usize> = (0..m).collect();
    let mut iy_ord: Vec<usize> = (0..n).collect();
    ix_ord.sort_by(|&i, &j| x[j].partial_cmp(&x[i]).unwrap_or(std::cmp::Ordering::Equal));
    iy_ord.sort_by(|&i, &j| y[j].partial_cmp(&y[i]).unwrap_or(std::cmp::Ordering::Equal));
    for k in 1..=m.min(n) {
        let mut s1 = ix_ord[..k].to_vec();
        let mut s2 = iy_ord[..k].to_vec();
        s1.sort_unstable();
        s2.sort_unstable();
        if s1 == ws_s1 && s2 == ws_s2 {
            continue;
        }
        nodes_checked += 1;
        if let Some(cert) = certify_support(a, b, m, n, &s1, &s2, tol) {
            return Some(WarmStartResult {
                x: cert.x,
                y: cert.y,
                nodes_checked,
                s1: cert.s1,
                s2: cert.s2,
                u: cert.u,
                v: cert.v,
            });
        }
    }
    None
}

/// G-EBR + Slavnov–Gram DPP + NOCI multi-equilibrium solver with `do()`-regret auditing.
#[allow(clippy::too_many_arguments)]
pub fn gebr_dpp_multi_nash(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    k_ens: usize,
    steps: usize,
    lr: f64,
    dpp_weight: f64,
    eps_reg: f64,
    tol: f64,
) -> MultiNashResult {
    let mut theta_x = vec![0.0_f64; k_ens * m];
    let mut theta_y = vec![0.0_f64; k_ens * n];
    for r in 0..k_ens {
        for i in 0..m {
            theta_x[r * m + i] = 1.2 * (((r * 17 + i * 7 + 1) as f64).sin());
        }
        for j in 0..n {
            theta_y[r * n + j] = 1.2 * (((r * 13 + j * 11 + 2) as f64).cos());
        }
    }
    let mut x = vec![0.0_f64; k_ens * m];
    let mut y = vec![0.0_f64; k_ens * n];
    softmax_rows(k_ens, m, &theta_x, &mut x);
    softmax_rows(k_ens, n, &theta_y, &mut y);

    let dim_z = m + n;
    let mut z = vec![0.0_f64; k_ens * dim_z];
    let mut g = vec![0.0_f64; k_ens * k_ens];
    let mut g_inv = vec![0.0_f64; k_ens * k_ens];
    let mut dz = vec![0.0_f64; k_ens * dim_z];
    let mut px = vec![0.0_f64; m];
    let mut py = vec![0.0_f64; n];
    let mut sx = vec![0.0_f64; m];
    let mut sy = vec![0.0_f64; n];

    let mut seen: HashSet<(Vec<usize>, Vec<usize>)> = HashSet::new();
    let mut found: Vec<NashEquilibriumCert> = Vec::new();
    let inv_sqrt2 = std::f64::consts::FRAC_1_SQRT_2;
    let mut last_logdet = 0.0_f64;

    for step in 0..steps {
        let tau = (0.25 * 0.985_f64.powi(step as i32)).max(0.02);
        let lam = dpp_weight * 0.99_f64.powi(step as i32);

        for r in 0..k_ens {
            for i in 0..m {
                z[r * dim_z + i] = x[r * m + i].max(1e-12).sqrt() * inv_sqrt2;
            }
            for j in 0..n {
                z[r * dim_z + m + j] = y[r * n + j].max(1e-12).sqrt() * inv_sqrt2;
            }
        }
        for r in 0..k_ens {
            for s in 0..k_ens {
                let mut acc = if r == s { eps_reg } else { 0.0 };
                for t in 0..dim_z {
                    acc = z[r * dim_z + t].mul_add(z[s * dim_z + t], acc);
                }
                g[r * k_ens + s] = acc;
            }
        }
        last_logdet = invert_spd_logdet(k_ens, &mut g, &mut g_inv).unwrap_or(f64::NEG_INFINITY);

        for r in 0..k_ens {
            for t in 0..dim_z {
                let mut acc = 0.0_f64;
                for s in 0..k_ens {
                    acc = g_inv[r * k_ens + s].mul_add(z[s * dim_z + t], acc);
                }
                dz[r * dim_z + t] = -2.0 * acc;
            }
        }

        for r in 0..k_ens {
            let xr = &x[r * m..(r + 1) * m];
            let yr = &y[r * n..(r + 1) * n];
            for i in 0..m {
                let mut acc = 0.0;
                for j in 0..n {
                    acc = a[i * n + j].mul_add(yr[j], acc);
                }
                px[i] = acc;
            }
            for j in 0..n {
                let mut acc = 0.0;
                for i in 0..m {
                    acc = b[i * n + j].mul_add(xr[i], acc);
                }
                py[j] = acc;
            }
            let max_px = px.iter().copied().fold(f64::NEG_INFINITY, f64::max);
            let max_py = py.iter().copied().fold(f64::NEG_INFINITY, f64::max);
            let mut sum_ex = 0.0;
            for i in 0..m {
                let e = ((px[i] - max_px) / tau).exp();
                sx[i] = e;
                sum_ex += e;
            }
            for v in &mut sx {
                *v /= sum_ex;
            }
            let mut sum_ey = 0.0;
            for j in 0..n {
                let e = ((py[j] - max_py) / tau).exp();
                sy[j] = e;
                sum_ey += e;
            }
            for v in &mut sy {
                *v /= sum_ey;
            }
            let ux: f64 = xr.iter().zip(px.iter()).map(|(a, b)| a * b).sum();
            let uy: f64 = yr.iter().zip(py.iter()).map(|(a, b)| a * b).sum();

            for i in 0..m {
                let rep_grad = lam * dz[r * dim_z + i] * 0.5 / z[r * dim_z + i].max(1e-6);
                let step_i = (px[i] - ux) + (sx[i] - xr[i]) - rep_grad * 0.05;
                theta_x[r * m + i] += lr * step_i;
            }
            for j in 0..n {
                let rep_grad = lam * dz[r * dim_z + m + j] * 0.5 / z[r * dim_z + m + j].max(1e-6);
                let step_j = (py[j] - uy) + (sy[j] - yr[j]) - rep_grad * 0.05;
                theta_y[r * n + j] += lr * step_j;
            }
        }
        softmax_rows(k_ens, m, &theta_x, &mut x);
        softmax_rows(k_ens, n, &theta_y, &mut y);
    }

    // NOCI cross-pollination of active supports across ensemble members + exact certification
    let mut s1_cands: Vec<Vec<usize>> = Vec::new();
    let mut s2_cands: Vec<Vec<usize>> = Vec::new();
    for r in 0..k_ens {
        for thresh in [0.02_f64, 0.1, 0.25] {
            let s1: Vec<usize> = (0..m).filter(|&i| x[r * m + i] >= thresh).collect();
            let s2: Vec<usize> = (0..n).filter(|&j| y[r * n + j] >= thresh).collect();
            if !s1.is_empty() && !s1_cands.contains(&s1) {
                s1_cands.push(s1);
            }
            if !s2.is_empty() && !s2_cands.contains(&s2) {
                s2_cands.push(s2);
            }
        }
    }
    // Always include singletons & full support for small games
    if m <= 4 && n <= 4 {
        for i in 0..m {
            let s = vec![i];
            if !s1_cands.contains(&s) {
                s1_cands.push(s);
            }
        }
        for j in 0..n {
            let s = vec![j];
            if !s2_cands.contains(&s) {
                s2_cands.push(s);
            }
        }
        if m == n {
            let full: Vec<usize> = (0..m).collect();
            if !s1_cands.contains(&full) {
                s1_cands.push(full.clone());
            }
            if !s2_cands.contains(&full) {
                s2_cands.push(full);
            }
        }
    }

    for s1 in &s1_cands {
        for s2 in &s2_cands {
            if s1.len() != s2.len() {
                continue;
            }
            let key = (s1.clone(), s2.clone());
            if seen.contains(&key) {
                continue;
            }
            if let Some(cert) = certify_support(a, b, m, n, s1, s2, tol) {
                seen.insert(key);
                found.push(cert);
            }
        }
    }

    found.sort_by(|p, q| p.s1.cmp(&q.s1).then_with(|| p.s2.cmp(&q.s2)));
    MultiNashResult {
        equilibria: found,
        iters_run: steps,
        final_logdet_g: last_logdet,
    }
}

/// Finite orientation Schwinger 2-cocycle.
#[inline]
pub fn schwinger_2_cocycle(s_curr: i8, s_next: i8) -> i8 {
    if s_curr == -1 && s_next == -1 {
        -1
    } else {
        1
    }
}

/// Bass–Ihara determinant identity, Hashimoto spectral radius, and 1-/2-cocycle holonomy.
pub fn ihara_bass_and_cocycles(
    num_vertices: usize,
    edges: &[(usize, usize)],
    u: f64,
    cycle_signs: &[i8],
) -> IharaCocycleResult {
    let num_edges = edges.len();
    let num_dir = 2 * num_edges;
    let mut adj = vec![0.0_f64; num_vertices * num_vertices];
    let mut deg = vec![0.0_f64; num_vertices];
    let mut dir_edges: Vec<(usize, usize)> = Vec::with_capacity(num_dir);
    for &(a, b) in edges {
        adj[a * num_vertices + b] += 1.0;
        adj[b * num_vertices + a] += 1.0;
        deg[a] += 1.0;
        deg[b] += 1.0;
        dir_edges.push((a, b));
        dir_edges.push((b, a));
    }

    let mut b_mat = vec![0.0_f64; num_dir * num_dir];
    let mut i_minus_ub = vec![0.0_f64; num_dir * num_dir];
    for p in 0..num_dir {
        i_minus_ub[p * num_dir + p] = 1.0;
        let (u1, v1) = dir_edges[p];
        for q in 0..num_dir {
            let (u2, v2) = dir_edges[q];
            if v1 == u2 && v2 != u1 {
                b_mat[p * num_dir + q] = 1.0;
                i_minus_ub[p * num_dir + q] -= u;
            }
        }
    }
    let bass_lhs = det_and_sign(num_dir, &i_minus_ub, 1e-15)
        .map(|(d, _)| d)
        .unwrap_or(0.0);

    let mut poly = vec![0.0_f64; num_vertices * num_vertices];
    for i in 0..num_vertices {
        for j in 0..num_vertices {
            let id = if i == j { 1.0 } else { 0.0 };
            let dm1 = if i == j { deg[i] - 1.0 } else { 0.0 };
            poly[i * num_vertices + j] = id - u * adj[i * num_vertices + j] + u * u * dm1;
        }
    }
    let det_poly = det_and_sign(num_vertices, &poly, 1e-15)
        .map(|(d, _)| d)
        .unwrap_or(0.0);
    let exp = num_edges as i32 - num_vertices as i32;
    let bass_rhs = (1.0 - u * u).powi(exp) * det_poly;

    // Power iteration for dominant spectral radius of non-negative Hashimoto matrix B
    let mut vec_v = vec![1.0_f64 / (num_dir as f64).sqrt(); num_dir];
    let mut next_v = vec![0.0_f64; num_dir];
    let mut rho = 0.0_f64;
    for _ in 0..200 {
        matvec(num_dir, num_dir, &b_mat, &vec_v, &mut next_v);
        let norm = next_v.iter().map(|x| x * x).sum::<f64>().sqrt();
        if norm < 1e-15 {
            rho = 0.0;
            break;
        }
        rho = norm;
        for (o, &nv) in vec_v.iter_mut().zip(next_v.iter()) {
            *o = nv / norm;
        }
    }

    let mut hol1 = 1i8;
    let mut hol2 = 1i8;
    let len = cycle_signs.len();
    for i in 0..len {
        let s_curr = cycle_signs[i];
        let s_next = cycle_signs[(i + 1) % len];
        hol1 *= s_curr;
        hol2 *= schwinger_2_cocycle(s_curr, s_next);
    }

    IharaCocycleResult {
        bass_lhs,
        bass_rhs,
        bass_abs_diff: (bass_lhs - bass_rhs).abs(),
        spectral_radius_b: rho,
        holonomy_1_cocycle: hol1,
        product_2_cocycle: hol2,
    }
}

/// Complex Plabic VRC regularization probe for singular / degenerate payoff submatrices.
pub fn plabic_vrc_regularized_probe(a_sub: &[f64], k: usize, eps: f64) -> VrcProbeResult {
    // Solve (A + i*eps*I) * (xr + i*xi) = 1 via real 2k × 2k block system:
    // [ A     -eps I ] [ xr ] = [ 1 ]
    // [ eps I   A    ] [ xi ]   [ 0 ]
    let dim = 2 * k;
    let mut block = vec![0.0_f64; dim * dim];
    for r in 0..k {
        for c in 0..k {
            block[r * dim + c] = a_sub[r * k + c];
            block[(k + r) * dim + (k + c)] = a_sub[r * k + c];
        }
        block[r * dim + (k + r)] = -eps;
        block[(k + r) * dim + r] = eps;
    }
    let Some((inv, _)) = invert_matrix(dim, &block, 1e-18) else {
        return VrcProbeResult {
            real_shadow: vec![0.0; k],
            max_imag_leakage: f64::INFINITY,
        };
    };
    let mut wr = vec![0.0_f64; k];
    let mut wi = vec![0.0_f64; k];
    for r in 0..k {
        let mut ar = 0.0;
        let mut ai = 0.0;
        for c in 0..k {
            ar += inv[r * dim + c];
            ai += inv[(k + r) * dim + c];
        }
        wr[r] = ar;
        wi[r] = ai;
    }
    // Complex normalization y = w / sum(w)
    let sr: f64 = wr.iter().sum();
    let si: f64 = wi.iter().sum();
    let denom = sr * sr + si * si;
    if denom < 1e-30 {
        return VrcProbeResult {
            real_shadow: vec![0.0; k],
            max_imag_leakage: f64::INFINITY,
        };
    }
    let mut real_shadow = vec![0.0_f64; k];
    let mut max_imag = 0.0_f64;
    for r in 0..k {
        real_shadow[r] = (wr[r] * sr + wi[r] * si) / denom;
        let imag = (wi[r] * sr - wr[r] * si) / denom;
        max_imag = max_imag.max(imag.abs());
    }
    VrcProbeResult {
        real_shadow,
        max_imag_leakage: max_imag,
    }
}

struct CachedCert {
    s1: Vec<usize>,
    s2: Vec<usize>,
    a_inv: Vec<f64>,
    bt_inv: Vec<f64>,
    wy: Vec<f64>,
    wx: Vec<f64>,
    sy: f64,
    sx: f64,
    x: Vec<f64>,
    y: Vec<f64>,
    u: f64,
    v: f64,
}

fn build_cached_cert(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    s1: &[usize],
    s2: &[usize],
    tol: f64,
) -> Option<CachedCert> {
    let cert = certify_support(a, b, m, n, s1, s2, tol)?;
    let k = s1.len();
    let min_a = a.iter().copied().fold(f64::INFINITY, f64::min);
    let min_b = b.iter().copied().fold(f64::INFINITY, f64::min);
    let shift_a = if min_a <= 0.0 { 1.0 - min_a } else { 0.0 };
    let shift_b = if min_b <= 0.0 { 1.0 - min_b } else { 0.0 };
    let mut a_sub = vec![0.0_f64; k * k];
    let mut bt_sub = vec![0.0_f64; k * k];
    for (ii, &i) in s1.iter().enumerate() {
        for (jj, &j) in s2.iter().enumerate() {
            a_sub[ii * k + jj] = a[i * n + j] + shift_a;
            bt_sub[jj * k + ii] = b[i * n + j] + shift_b;
        }
    }
    let (a_inv, _) = invert_matrix(k, &a_sub, 1e-12)?;
    let (bt_inv, _) = invert_matrix(k, &bt_sub, 1e-12)?;
    let mut wy = vec![0.0_f64; k];
    let mut wx = vec![0.0_f64; k];
    for r in 0..k {
        for c in 0..k {
            wy[r] += a_inv[r * k + c];
            wx[r] += bt_inv[r * k + c];
        }
    }
    let sy: f64 = wy.iter().sum();
    let sx: f64 = wx.iter().sum();
    Some(CachedCert {
        s1: s1.to_vec(),
        s2: s2.to_vec(),
        a_inv,
        bt_inv,
        wy,
        wx,
        sy,
        sx,
        x: cert.x,
        y: cert.y,
        u: cert.u,
        v: cert.v,
    })
}

fn plabic_square_move_pivot(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    s1: &[usize],
    s2: &[usize],
    tol: f64,
) -> Option<CachedCert> {
    // 1. Try drop-1 square moves
    if s1.len() > 1 {
        for di in 0..s1.len() {
            for dj in 0..s2.len() {
                let mut ns1 = s1.to_vec();
                let mut ns2 = s2.to_vec();
                ns1.remove(di);
                ns2.remove(dj);
                if let Some(c) = build_cached_cert(a, b, m, n, &ns1, &ns2, tol) {
                    return Some(c);
                }
            }
        }
    }
    // 2. Try 1-for-1 swaps
    for di in 0..s1.len() {
        for ai in 0..m {
            if s1.contains(&ai) {
                continue;
            }
            for dj in 0..s2.len() {
                for aj in 0..n {
                    if s2.contains(&aj) {
                        continue;
                    }
                    let mut ns1 = s1.to_vec();
                    let mut ns2 = s2.to_vec();
                    ns1[di] = ai;
                    ns2[dj] = aj;
                    ns1.sort_unstable();
                    ns2.sort_unstable();
                    if let Some(c) = build_cached_cert(a, b, m, n, &ns1, &ns2, tol) {
                        return Some(c);
                    }
                }
            }
        }
    }
    // 3. Try add-1
    if s1.len() < m.min(n) {
        for ai in 0..m {
            if s1.contains(&ai) {
                continue;
            }
            for aj in 0..n {
                if s2.contains(&aj) {
                    continue;
                }
                let mut ns1 = s1.to_vec();
                let mut ns2 = s2.to_vec();
                ns1.push(ai);
                ns2.push(aj);
                ns1.sort_unstable();
                ns2.sort_unstable();
                if let Some(c) = build_cached_cert(a, b, m, n, &ns1, &ns2, tol) {
                    return Some(c);
                }
            }
        }
    }
    // 4. Fallback: pure singletons
    for i in 0..m {
        for j in 0..n {
            if let Some(c) = build_cached_cert(a, b, m, n, &[i], &[j], tol) {
                return Some(c);
            }
        }
    }
    None
}

/// Predictor–corrector `QCI-GXC` homotopy tracker with automatic Plabic square-move pivoting.
#[allow(clippy::too_many_arguments)]
pub fn gxc_homotopy_track(
    a0: &[f64],
    b0: &[f64],
    a1: &[f64],
    b1: &[f64],
    m: usize,
    n: usize,
    init_s1: &[usize],
    init_s2: &[usize],
    steps: usize,
    margin_tol: f64,
    tol: f64,
) -> Option<HomotopyResult> {
    if steps == 0
        || m == 0
        || n == 0
        || a0.len() != m * n
        || b0.len() != m * n
        || a1.len() != m * n
        || b1.len() != m * n
    {
        return None;
    }
    let mut cert = build_cached_cert(a0, b0, m, n, init_s1, init_s2, tol)?;
    let dt = 1.0 / (steps as f64);
    let da: Vec<f64> = a1.iter().zip(a0.iter()).map(|(x1, x0)| (x1 - x0) * dt).collect();
    let db: Vec<f64> = b1.iter().zip(b0.iter()).map(|(x1, x0)| (x1 - x0) * dt).collect();
    let mut a_cur = vec![0.0_f64; m * n];
    let mut b_cur = vec![0.0_f64; m * n];

    let mut gxc_steps = 0usize;
    let mut full_solves = 1usize;
    let mut pivots = 0usize;

    for step in 1..=steps {
        let t = (step as f64) * dt;
        for idx in 0..(m * n) {
            a_cur[idx] = a0[idx] + t * (a1[idx] - a0[idx]);
            b_cur[idx] = b0[idx] + t * (b1[idx] - b0[idx]);
        }

        let k = cert.s1.len();
        let mut da_wy = vec![0.0_f64; k];
        let mut dbt_wx = vec![0.0_f64; k];
        for ii in 0..k {
            let i = cert.s1[ii];
            let mut acc = 0.0;
            for jj in 0..k {
                let j = cert.s2[jj];
                acc = da[i * n + j].mul_add(cert.wy[jj], acc);
            }
            da_wy[ii] = acc;
        }
        for jj in 0..k {
            let j = cert.s2[jj];
            let mut acc = 0.0;
            for ii in 0..k {
                let i = cert.s1[ii];
                acc = db[i * n + j].mul_add(cert.wx[ii], acc);
            }
            dbt_wx[jj] = acc;
        }
        let mut dwy = vec![0.0_f64; k];
        let mut dwx = vec![0.0_f64; k];
        for r in 0..k {
            let mut ay = 0.0;
            let mut ax = 0.0;
            for c in 0..k {
                ay = cert.a_inv[r * k + c].mul_add(da_wy[c], ay);
                ax = cert.bt_inv[r * k + c].mul_add(dbt_wx[c], ax);
            }
            dwy[r] = -ay;
            dwx[r] = -ax;
        }
        let sum_dwy: f64 = dwy.iter().sum();
        let sum_dwx: f64 = dwx.iter().sum();

        let mut x_pred = cert.x.clone();
        let mut y_pred = cert.y.clone();
        let mut min_prob = f64::INFINITY;
        for (ii, &i) in cert.s1.iter().enumerate() {
            let dx = (dwx[ii] - cert.x[i] * sum_dwx) / cert.sx;
            x_pred[i] += dx;
            min_prob = min_prob.min(x_pred[i]);
        }
        for (jj, &j) in cert.s2.iter().enumerate() {
            let dy = (dwy[jj] - cert.y[j] * sum_dwy) / cert.sy;
            y_pred[j] += dy;
            min_prob = min_prob.min(y_pred[j]);
        }
        let u_pred = cert.u - sum_dwy / (cert.sy * cert.sy);
        let v_pred = cert.v - sum_dwx / (cert.sx * cert.sx);

        let mut max_reg = f64::NEG_INFINITY;
        let mut min_slack = f64::INFINITY;
        for i in 0..m {
            let mut val = 0.0;
            for j in 0..n {
                val = a_cur[i * n + j].mul_add(y_pred[j], val);
            }
            let reg = val - u_pred;
            max_reg = max_reg.max(reg);
            if !cert.s1.contains(&i) {
                min_slack = min_slack.min(-reg);
            }
        }
        for j in 0..n {
            let mut val = 0.0;
            for i in 0..m {
                val = b_cur[i * n + j].mul_add(x_pred[i], val);
            }
            let reg = val - v_pred;
            max_reg = max_reg.max(reg);
            if !cert.s2.contains(&j) {
                min_slack = min_slack.min(-reg);
            }
        }

        let reg_gate = margin_tol.max(1e-6);
        if step < steps && min_prob > margin_tol && min_slack > margin_tol && max_reg <= reg_gate {
            cert.x = x_pred;
            cert.y = y_pred;
            cert.u = u_pred;
            cert.v = v_pred;
            for ii in 0..k {
                cert.wy[ii] += dwy[ii];
                cert.wx[ii] += dwx[ii];
            }
            cert.sy += sum_dwy;
            cert.sx += sum_dwx;
            gxc_steps += 1;
        } else {
            full_solves += 1;
            if let Some(re) = build_cached_cert(&a_cur, &b_cur, m, n, &cert.s1, &cert.s2, tol) {
                cert = re;
            } else {
                pivots += 1;
                cert = plabic_square_move_pivot(&a_cur, &b_cur, m, n, &cert.s1, &cert.s2, tol)?;
            }
        }
    }

    let drift_vs_cold = match certify_support(a1, b1, m, n, &cert.s1, &cert.s2, tol) {
        Some(cold) => cert
            .x
            .iter()
            .zip(cold.x.iter())
            .chain(cert.y.iter().zip(cold.y.iter()))
            .map(|(p, c)| (p - c).abs())
            .fold(0.0_f64, f64::max),
        None => f64::INFINITY,
    };

    Some(HomotopyResult {
        gxc_steps,
        full_solves,
        pivots,
        end_s1: cert.s1,
        end_s2: cert.s2,
        end_x: cert.x,
        end_y: cert.y,
        end_u: cert.u,
        end_v: cert.v,
        drift_vs_cold,
    })
}

/// Hadamard-bounded bit-width and logical qubit count estimate for the division-free Grover oracle.
pub fn grover_oracle_qubit_estimate(m: usize, n: usize, max_abs_entry: u64) -> GroverQubitEstimate {
    let k_max = m.min(n);
    let support_qubits = m + n;
    let bound = (k_max as f64).powf(k_max as f64 / 2.0)
        * (max_abs_entry as f64).powi((k_max + 1) as i32)
        * ((k_max + 1) as f64)
        + 1.0;
    let bit_width_b = (bound.log2().ceil() as usize) + 2;
    let minor_ancillas = 2 * (k_max + 1) * bit_width_b;
    let flag_qubits = 5;
    let scratch_qubits = 2 * bit_width_b + m.max(n);
    GroverQubitEstimate {
        support_qubits,
        bit_width_b,
        minor_ancillas,
        flag_qubits,
        scratch_qubits,
        total_qubits: support_qubits + minor_ancillas + flag_qubits + scratch_qubits,
    }
}

/// Exact integer verification of Zampetakis (`2612.06298v1`) `lem:N-sources` counts.
pub fn zampetakis_n_sources_check(n: i128) -> ZampetakisCounts {
    let l_count = (n - 2) * (n + 1) * (n + 1) + 2 * (n + 1);
    let h_count = n * n * (n - 1) + n * (n + 1);
    let doubled_signed_excess =
        2 * n * n * n * (h_count - l_count) - (h_count * (h_count - 1) - l_count * (l_count - 1));
    ZampetakisCounts {
        n,
        l_count,
        h_count,
        doubled_signed_excess,
        matches_2n: l_count == n * n * n - n
            && h_count == n * n * n + n
            && doubled_signed_excess == 2 * n,
    }
}

/// Consolidated check-figure audit covering all validated results in `Grassmannian-Nash-Equilibrium.md`.
pub fn audit_nash_equilibrium_check_figures() -> NashCheckFiguresAudit {
    // Battle of the Sexes mixed NE
    let bos_a = [2.0, 0.0, 0.0, 1.0];
    let bos_b = [1.0, 0.0, 0.0, 2.0];
    let bos = certify_support(&bos_a, &bos_b, 2, 2, &[0, 1], &[0, 1], 1e-10)
        .expect("BoS mixed NE certifies");

    // 3x3 RPS
    let (rps_a, rps_b) = generalized_rps_matrices(3, 2.0);
    let rps = certify_support(&rps_a, &rps_b, 3, 3, &[0, 1, 2], &[0, 1, 2], 1e-10)
        .expect("RPS certifies");
    let rps_max_err = rps
        .x
        .iter()
        .chain(rps.y.iter())
        .map(|&v| (v - 1.0 / 3.0).abs())
        .fold(0.0_f64, f64::max);

    // Generalized RPS n=15, n=25
    let (g15_a, g15_b) = generalized_rps_matrices(15, 2.0);
    let g15 = qfim_mpemba_warm_start(&g15_a, &g15_b, 15, 15, 200, 0.08, 0.15, 1e-9)
        .expect("Gen RPS 15 certifies");
    let gen_rps_15_err = g15
        .x
        .iter()
        .map(|&v| (v - 1.0 / 15.0).abs())
        .fold(0.0_f64, f64::max);

    let (g25_a, g25_b) = generalized_rps_matrices(25, 2.0);
    let g25 = qfim_mpemba_warm_start(&g25_a, &g25_b, 25, 25, 200, 0.08, 0.15, 1e-9)
        .expect("Gen RPS 25 certifies");
    let gen_rps_25_err = g25
        .x
        .iter()
        .map(|&v| (v - 1.0 / 25.0).abs())
        .fold(0.0_f64, f64::max);

    let phase = sweep_2x2_phase_diagram(128, -2.0, 4.0);

    // K4 \ {e} Bass-Ihara & Schwinger 2-cocycle
    let k4_minus_e = [(0, 1), (1, 2), (2, 0), (0, 3), (2, 3)];
    let ihara = ihara_bass_and_cocycles(4, &k4_minus_e, 0.25, &[-1, -1, 1]);

    // 4x4 homotopy phase transition ((0,1,2),(0,1,2)) -> ((1,),(1,))
    let a0 = [
        3.0, 1.0, 0.5, 0.2,
        0.5, 2.5, 1.0, 0.3,
        1.0, 0.5, 2.2, 0.1,
        0.2, 0.2, 0.2, 0.5,
    ];
    let b0 = [
        2.5, 0.8, 0.4, 0.1,
        0.6, 3.0, 0.9, 0.2,
        0.9, 0.4, 2.4, 0.2,
        0.1, 0.1, 0.1, 0.4,
    ];
    let mut a1 = a0;
    let mut b1 = b0;
    for k in 0..4 {
        a1[2 * 4 + k] -= 1.8;
        b1[k * 4 + 2] -= 1.8;
    }
    let homo = gxc_homotopy_track(&a0, &b0, &a1, &b1, 4, 4, &[0, 1, 2], &[0, 1, 2], 400, 1e-6, 1e-8)
        .expect("Homotopy succeeds");

    let vrc = plabic_vrc_regularized_probe(&[1.0, 1.0, 1.0, 1.0], 2, 1e-6);
    let z15 = zampetakis_n_sources_check(15);
    let q_bos = grover_oracle_qubit_estimate(2, 2, 2);
    let q_rps = grover_oracle_qubit_estimate(3, 3, 1);

    NashCheckFiguresAudit {
        bos_mixed_u: bos.u,
        bos_mixed_v: bos.v,
        bos_max_dev_regret: bos.max_dev_regret,
        rps_max_err,
        gen_rps_15_err,
        gen_rps_25_err,
        phase_max_segre_residual: phase.max_segre_residual,
        ihara_bass_abs_diff: ihara.bass_abs_diff,
        ihara_holonomy_1: ihara.holonomy_1_cocycle,
        ihara_product_2: ihara.product_2_cocycle,
        homotopy_pivots: homo.pivots,
        homotopy_drift: homo.drift_vs_cold,
        vrc_max_imag_leakage: vrc.max_imag_leakage,
        zampetakis_15_matches: z15.matches_2n,
        bos_grover_total_qubits: q_bos.total_qubits,
        rps_grover_total_qubits: q_rps.total_qubits,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct PhaseDiagram1024DppReport {
    pub grid: usize,
    pub total_games: usize,
    pub sweep_ms: f64,
    pub max_segre_residual: f64,
    pub regimes: Vec<(u8, bool, usize)>,
    pub q1_dpp_equilibria: usize,
    pub q2_dpp_equilibria: usize,
    pub q3_dpp_equilibria: usize,
    pub q4_dpp_equilibria: usize,
    pub q1_dpp_logdet: f64,
}

/// Integrated `grid × grid` (e.g. `1024 × 1024 = 1,048,576` games) branchless spinor
/// phase-diagram sweep paired with Slavnov–Gram DPP (`gebr_dpp_multi_nash`) probes across
/// all four quadrants `(a00, b11) ∈ {(2,2), (-1,2), (-1,-1), (2,-1)}`.
pub fn sweep_2x2_phase_diagram_with_dpp(
    grid: usize,
    lo: f64,
    hi: f64,
) -> PhaseDiagram1024DppReport {
    let t0 = std::time::Instant::now();
    let summary = sweep_2x2_phase_diagram(grid, lo, hi);
    let sweep_ms = t0.elapsed().as_secs_f64() * 1e3;

    let probe_dpp = |a00: f64, b11: f64| -> MultiNashResult {
        gebr_dpp_multi_nash(
            &[a00, 0.0, 0.0, 1.0],
            &[1.0, 0.0, 0.0, b11],
            2,
            2,
            6,
            350,
            0.12,
            0.06,
            1e-3,
            1e-8,
        )
    };
    let q1 = probe_dpp(2.0, 2.0);
    let q2 = probe_dpp(-1.0, 2.0);
    let q3 = probe_dpp(-1.0, -1.0);
    let q4 = probe_dpp(2.0, -1.0);

    PhaseDiagram1024DppReport {
        grid: summary.grid,
        total_games: summary.total_games,
        sweep_ms,
        max_segre_residual: summary.max_segre_residual,
        regimes: summary.regimes,
        q1_dpp_equilibria: q1.equilibria.len(),
        q2_dpp_equilibria: q2.equilibria.len(),
        q3_dpp_equilibria: q3.equilibria.len(),
        q4_dpp_equilibria: q4.equilibria.len(),
        q1_dpp_logdet: q1.final_logdet_g,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct NashComponent2x2 {
    pub x0_lo: f64,
    pub x0_hi: f64,
    pub y0_lo: f64,
    pub y0_hi: f64,
    pub is_continuum: bool,
}

/// Solve linear inequality `slope * t + intercept >= -tol` on `t ∈ [0, 1]`.
fn interval_ge_zero(slope: f64, intercept: f64, tol: f64) -> Option<(f64, f64)> {
    if slope.abs() <= tol {
        if intercept >= -tol {
            Some((0.0, 1.0))
        } else {
            None
        }
    } else if slope > 0.0 {
        let lo = (-intercept / slope).clamp(0.0, 1.0);
        if lo <= 1.0 + tol && slope * 1.0 + intercept >= -tol {
            Some((lo, 1.0))
        } else {
            None
        }
    } else {
        let hi = (-intercept / slope).clamp(0.0, 1.0);
        if hi >= -tol && intercept >= -tol {
            Some((0.0, hi))
        } else {
            None
        }
    }
}

fn intersect_intervals(a: Option<(f64, f64)>, b: Option<(f64, f64)>, tol: f64) -> Option<(f64, f64)> {
    let (alo, ahi) = a?;
    let (blo, bhi) = b?;
    let lo = alo.max(blo);
    let hi = ahi.min(bhi);
    if lo <= hi + tol {
        Some((lo, hi.max(lo)))
    } else {
        None
    }
}

fn contains_pt(iv: Option<(f64, f64)>, pt: f64, tol: f64) -> bool {
    iv.is_some_and(|(lo, hi)| pt >= lo - tol && pt <= hi + tol)
}

/// Exact polyhedral best-response component decomposition for ANY `2 × 2` bimatrix game
/// (including degenerate games with 1D or 2D boundary mixed-equilibrium continua).
pub fn enumerate_2x2_nash_components(a: [f64; 4], b: [f64; 4], tol: f64) -> Vec<NashComponent2x2> {
    // Player 1 payoff diff g1(y0) = (a00 - a10 - a01 + a11) y0 + (a01 - a11)
    let s1 = a[0] - a[2] - a[1] + a[3];
    let c1 = a[1] - a[3];
    let i1_0 = interval_ge_zero(s1, c1, tol);
    let i1_1 = interval_ge_zero(-s1, -c1, tol);
    let i1_both = intersect_intervals(i1_0, i1_1, tol);

    // Player 2 payoff diff g2(x0) = (b00 - b01 - b10 + b11) x0 + (b10 - b11)
    let s2 = b[0] - b[1] - b[2] + b[3];
    let c2 = b[2] - b[3];
    let j2_0 = interval_ge_zero(s2, c2, tol);
    let j2_1 = interval_ge_zero(-s2, -c2, tol);
    let j2_both = intersect_intervals(j2_0, j2_1, tol);

    let mut comps = Vec::new();
    let mut push_comp = |xlo: f64, xhi: f64, ylo: f64, yhi: f64| {
        let is_cont = (xhi - xlo) > 1e-7 || (yhi - ylo) > 1e-7;
        // Deduplicate identical boxes
        let dup = comps.iter().any(|c: &NashComponent2x2| {
            (c.x0_lo - xlo).abs() < 1e-7
                && (c.x0_hi - xhi).abs() < 1e-7
                && (c.y0_lo - ylo).abs() < 1e-7
                && (c.y0_hi - yhi).abs() < 1e-7
        });
        if !dup {
            comps.push(NashComponent2x2 {
                x0_lo: xlo,
                x0_hi: xhi,
                y0_lo: ylo,
                y0_hi: yhi,
                is_continuum: is_cont,
            });
        }
    };

    // 1. x0 = 1 (pure row 0)
    if let Some((ylo, yhi)) = i1_0 {
        if contains_pt(j2_both, 1.0, tol) {
            push_comp(1.0, 1.0, ylo, yhi);
        } else {
            if contains_pt(j2_0, 1.0, tol) && contains_pt(i1_0, 1.0, tol) {
                push_comp(1.0, 1.0, 1.0, 1.0);
            }
            if contains_pt(j2_1, 1.0, tol) && contains_pt(i1_0, 0.0, tol) {
                push_comp(1.0, 1.0, 0.0, 0.0);
            }
        }
    }
    // 2. x0 = 0 (pure row 1)
    if let Some((ylo, yhi)) = i1_1 {
        if contains_pt(j2_both, 0.0, tol) {
            push_comp(0.0, 0.0, ylo, yhi);
        } else {
            if contains_pt(j2_0, 0.0, tol) && contains_pt(i1_1, 1.0, tol) {
                push_comp(0.0, 0.0, 1.0, 1.0);
            }
            if contains_pt(j2_1, 0.0, tol) && contains_pt(i1_1, 0.0, tol) {
                push_comp(0.0, 0.0, 0.0, 0.0);
            }
        }
    }
    // 3. y0 = 1 (pure col 0) with Player 1 indifferent
    if contains_pt(i1_both, 1.0, tol) {
        if let Some((xlo, xhi)) = j2_0 {
            push_comp(xlo, xhi, 1.0, 1.0);
        }
    }
    // 4. y0 = 0 (pure col 1) with Player 1 indifferent
    if contains_pt(i1_both, 0.0, tol) {
        if let Some((xlo, xhi)) = j2_1 {
            push_comp(xlo, xhi, 0.0, 0.0);
        }
    }
    // 5. Both indifferent
    if let (Some((xlo, xhi)), Some((ylo, yhi))) = (j2_both, i1_both) {
        push_comp(xlo, xhi, ylo, yhi);
    }

    comps
}

#[derive(Debug, Clone, PartialEq)]
pub struct NashComponentMxN {
    pub x_vertices: Vec<Vec<f64>>,
    pub y_vertices: Vec<Vec<f64>>,
    pub is_continuum: bool,
}

fn solve_linear_mxn(n: usize, mat: &[f64], rhs: &[f64], tol: f64) -> Option<Vec<f64>> {
    let mut a = vec![0.0_f64; n * (n + 1)];
    for r in 0..n {
        for c in 0..n {
            a[r * (n + 1) + c] = mat[r * n + c];
        }
        a[r * (n + 1) + n] = rhs[r];
    }
    for col in 0..n {
        let mut piv = col;
        let mut max_v = a[col * (n + 1) + col].abs();
        for r in (col + 1)..n {
            let v = a[r * (n + 1) + col].abs();
            if v > max_v {
                max_v = v;
                piv = r;
            }
        }
        if max_v < tol {
            return None;
        }
        if piv != col {
            for j in col..=n {
                a.swap(col * (n + 1) + j, piv * (n + 1) + j);
            }
        }
        let diag = a[col * (n + 1) + col];
        for r in (col + 1)..n {
            let f = a[r * (n + 1) + col] / diag;
            for j in col..=n {
                a[r * (n + 1) + j] -= f * a[col * (n + 1) + j];
            }
        }
    }
    let mut x = vec![0.0_f64; n];
    for r in (0..n).rev() {
        let mut s = a[r * (n + 1) + n];
        for c in (r + 1)..n {
            s -= a[r * (n + 1) + c] * x[c];
        }
        x[r] = s / a[r * (n + 1) + r];
    }
    Some(x)
}

fn combos_of(n: usize, k: usize) -> Vec<Vec<usize>> {
    let mut out = Vec::new();
    let mut cur = Vec::with_capacity(k);
    fn dfs(start: usize, n: usize, k: usize, cur: &mut Vec<usize>, out: &mut Vec<Vec<usize>>) {
        if cur.len() == k {
            out.push(cur.clone());
            return;
        }
        for i in start..=(n - (k - cur.len())) {
            cur.push(i);
            dfs(i + 1, n, k, cur, out);
            cur.pop();
        }
    }
    if k == 0 {
        out.push(Vec::new());
    } else if k <= n {
        dfs(0, n, k, &mut cur, &mut out);
    }
    out
}

/// Enumerate all extreme vertices `x ∈ Δ_{m-1}` where `(B^T x)_j = v` for `j ∈ J_active`
/// and `x_i = 0` for `i ∉ S_active` (with `|S_active| == |J_active|`), keeping all feasible
/// vertices where `∀ j, (B^T x)_j <= v`.
fn enumerate_extreme_br_vertices(
    payoff_t: &[f64], // dim_strat x dim_opp (row-major: opp j, strat i -> payoff_t[j * dim_strat + i])
    dim_strat: usize,
    dim_opp: usize,
    tol: f64,
) -> Vec<Vec<f64>> {
    let mut verts: Vec<Vec<f64>> = Vec::new();
    let max_k = dim_strat.min(dim_opp);
    for k in 1..=max_k {
        for s_act in combos_of(dim_strat, k) {
            for j_act in combos_of(dim_opp, k) {
                // Solve (k+1)x(k+1) system:
                //   sum_{i in s_act} M[j, i] x_i - v = 0  for j in j_act
                //   sum_{i in s_act} x_i             = 1
                let dim = k + 1;
                let mut mat = vec![0.0_f64; dim * dim];
                let mut rhs = vec![0.0_f64; dim];
                for (r, &j) in j_act.iter().enumerate() {
                    for (c, &i) in s_act.iter().enumerate() {
                        mat[r * dim + c] = payoff_t[j * dim_strat + i];
                    }
                    mat[r * dim + k] = -1.0;
                }
                for c in 0..k {
                    mat[k * dim + c] = 1.0;
                }
                rhs[k] = 1.0;

                let Some(sol) = solve_linear_mxn(dim, &mat, &rhs, 1e-12) else {
                    continue;
                };
                if sol[..k].iter().any(|&xi| xi < -tol) {
                    continue;
                }
                let v_val = sol[k];
                let mut x = vec![0.0_f64; dim_strat];
                for (&i, &xi) in s_act.iter().zip(sol[..k].iter()) {
                    x[i] = xi.max(0.0);
                }
                let sx: f64 = x.iter().sum();
                if (sx - 1.0).abs() > 1e-6 {
                    continue;
                }
                for xi in &mut x {
                    *xi /= sx;
                }
                // Feasibility: opponent's best response cannot exceed v_val
                let mut feasible = true;
                for j in 0..dim_opp {
                    let mut val = 0.0;
                    for i in 0..dim_strat {
                        val += payoff_t[j * dim_strat + i] * x[i];
                    }
                    if val > v_val + 1e-7 {
                        feasible = false;
                        break;
                    }
                }
                if feasible {
                    let dup = verts.iter().any(|existing| {
                        existing
                            .iter()
                            .zip(x.iter())
                            .all(|(&a, &b)| (a - b).abs() < 1e-7)
                    });
                    if !dup {
                        verts.push(x);
                    }
                }
            }
        }
    }
    verts
}

/// Exact polyhedral extreme-vertex + maximal-biclique decomposition for arbitrary
/// `m × n` / `N × N` bimatrix games `(A, B)`, capturing all isolated Nash equilibria
/// AND all convex polytope continua `conv(X_k) × conv(Y_k)`.
pub fn enumerate_mxn_nash_components(
    a: &[f64],
    b: &[f64],
    m: usize,
    n: usize,
    tol: f64,
) -> Vec<NashComponentMxN> {
    if m == 0 || n == 0 || a.len() != m * n || b.len() != m * n {
        return Vec::new();
    }
    // B^T is n x m: row j, col i -> b[i * n + j]
    let mut bt = vec![0.0_f64; n * m];
    for i in 0..m {
        for j in 0..n {
            bt[j * m + i] = b[i * n + j];
        }
    }
    let x_verts = enumerate_extreme_br_vertices(&bt, m, n, tol);
    let y_verts = enumerate_extreme_br_vertices(a, n, m, tol);
    let rx = x_verts.len();
    let cy = y_verts.len();
    if rx == 0 || cy == 0 {
        return Vec::new();
    }

    // Build bipartite Nash compatibility matrix adj[r][c]
    let mut adj = vec![vec![false; cy]; rx];
    for (r, x) in x_verts.iter().enumerate() {
        for (c, y) in y_verts.iter().enumerate() {
            let (_, _, reg) = crate::nash_equilibrium::std_nash_verify_regret(a, b, m, n, x, y);
            if reg <= 1e-7 {
                adj[r][c] = true;
            }
        }
    }

    // Enumerate maximal bicliques by recursive candidate intersection on X-subsets -> Y-common
    // (for each non-empty Y-subset induced by a maximal X-neighborhood, find maximal X and Y).
    let mut raw_bicliques: Vec<(Vec<usize>, Vec<usize>)> = Vec::new();
    let mut y_sets: Vec<Vec<usize>> = Vec::new();
    for r in 0..rx {
        let ys: Vec<usize> = (0..cy).filter(|&c| adj[r][c]).collect();
        if !ys.is_empty() {
            y_sets.push(ys);
        }
    }
    // Close y_sets under pairwise intersections (concept lattice / maximal bicliques)
    let mut i_idx = 0;
    while i_idx < y_sets.len() {
        let cur = y_sets[i_idx].clone();
        let snapshot_len = y_sets.len();
        for j_idx in 0..snapshot_len {
            let inter: Vec<usize> = cur
                .iter()
                .copied()
                .filter(|c| y_sets[j_idx].contains(c))
                .collect();
            if !inter.is_empty() && !y_sets.contains(&inter) {
                y_sets.push(inter);
            }
        }
        i_idx += 1;
    }

    for ys in &y_sets {
        let xs: Vec<usize> = (0..rx)
            .filter(|&r| ys.iter().all(|&c| adj[r][c]))
            .collect();
        if xs.is_empty() {
            continue;
        }
        // Maximal Y for this X
        let ys_max: Vec<usize> = (0..cy)
            .filter(|&c| xs.iter().all(|&r| adj[r][c]))
            .collect();
        if ys_max.is_empty() {
            continue;
        }
        let dup = raw_bicliques
            .iter()
            .any(|(ox, oy)| ox == &xs && oy == &ys_max);
        if !dup {
            raw_bicliques.push((xs, ys_max));
        }
    }

    // Keep only inclusion-maximal bicliques
    let mut comps = Vec::new();
    for (idx, (xs, ys)) in raw_bicliques.iter().enumerate() {
        let subsumed = raw_bicliques.iter().enumerate().any(|(jdx, (ox, oy))| {
            idx != jdx
                && xs.iter().all(|r| ox.contains(r))
                && ys.iter().all(|c| oy.contains(c))
        });
        if !subsumed {
            comps.push(NashComponentMxN {
                x_vertices: xs.iter().map(|&r| x_verts[r].clone()).collect(),
                y_vertices: ys.iter().map(|&c| y_verts[c].clone()).collect(),
                is_continuum: xs.len() > 1 || ys.len() > 1,
            });
        }
    }
    comps
}

#[cfg(test)]
mod tests {
    use super::*;
    use rstest::rstest;

    #[rstest]
    #[case(3)]
    #[case(5)]
    #[case(15)]
    #[case(21)]
    #[case(35)]
    fn test_zampetakis_n_sources_parametrized(#[case] n: i128) {
        let r = zampetakis_n_sources_check(n);
        assert!(r.matches_2n);
        assert_eq!(r.doubled_signed_excess, 2 * n);
    }

    #[rstest]
    #[case(3)]
    #[case(5)]
    #[case(7)]
    #[case(15)]
    #[case(25)]
    fn test_generalized_rps_hybrid_scaling(#[case] n: usize) {
        let (a, b) = generalized_rps_matrices(n, 2.0);
        let ws = qfim_mpemba_warm_start(&a, &b, n, n, 100, 0.08, 0.15, 1e-9).unwrap();
        assert_eq!(ws.nodes_checked, 1);
        let expected = 1.0 / (n as f64);
        for (&xi, &yi) in ws.x.iter().zip(ws.y.iter()) {
            assert!((xi - expected).abs() < 1e-13);
            assert!((yi - expected).abs() < 1e-13);
        }
    }

    #[rstest]
    #[case([2.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 2.0], 0b1001, true)]
    #[case([1.0, -1.0, -1.0, 1.0], [-1.0, 1.0, 1.0, -1.0], 0b0000, true)]
    #[case([-1.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 1.0], 0b0001, false)]
    fn test_division_free_2x2_eval_parametrized(
        #[case] a: [f64; 4],
        #[case] b: [f64; 4],
        #[case] expected_mask: u8,
        #[case] expected_mixed: bool,
    ) {
        let ev = division_free_2x2_eval(a, b);
        assert_eq!(ev.pure_mask, expected_mask);
        assert_eq!(ev.has_mixed, expected_mixed);
        assert!(ev.segre_residual < 1e-15);
    }

    #[test]
    fn test_check_figures_audit() {
        let a = audit_nash_equilibrium_check_figures();
        assert!((a.bos_mixed_u - 2.0 / 3.0).abs() < 1e-12);
        assert!((a.bos_mixed_v - 2.0 / 3.0).abs() < 1e-12);
        assert!(a.bos_max_dev_regret <= 1e-12);
        assert!(a.rps_max_err < 1e-14);
        assert!(a.gen_rps_15_err < 1e-13);
        assert!(a.gen_rps_25_err < 1e-13);
        assert!(a.phase_max_segre_residual < 1e-15);
        assert!(a.ihara_bass_abs_diff < 1e-12);
        assert_eq!(a.ihara_holonomy_1, 1);
        assert_eq!(a.ihara_product_2, -1);
        assert!(a.homotopy_pivots >= 1);
        assert!(a.homotopy_drift < 1e-10);
        assert!(a.vrc_max_imag_leakage < 1e-10);
        assert!(a.zampetakis_15_matches);
        assert_eq!(a.bos_grover_total_qubits, 75);
        assert_eq!(a.rps_grover_total_qubits, 84);
    }

    #[test]
    fn test_gebr_dpp_multi_nash_bos() {
        let a = [2.0, 0.0, 0.0, 1.0];
        let b = [1.0, 0.0, 0.0, 2.0];
        let res = gebr_dpp_multi_nash(&a, &b, 2, 2, 6, 350, 0.12, 0.06, 1e-3, 1e-8);
        assert_eq!(res.equilibria.len(), 3);
        for eq in &res.equilibria {
            assert!(eq.max_dev_regret <= 1e-8);
            assert!(eq.active_prob_margin > 0.0);
        }
    }

    #[rstest]
    #[case(2, vec![2.0, 0.0, 0.0, 1.0])]
    #[case(3, vec![0.0, -1.0, 1.0, 1.0, 0.0, -1.0, -1.0, 1.0, 0.0])]
    #[case(4, vec![
        3.0, 1.0, 0.5, 0.2,
        0.5, 2.5, 1.0, 0.3,
        1.0, 0.5, 2.2, 0.1,
        0.2, 0.2, 0.2, 0.5,
    ])]
    fn test_plucker_kernel_minors_annihilates_augmented(#[case] k: usize, #[case] m: Vec<f64>) {
        let (w, u_m) = plucker_kernel_minors(&m, k, 1e-12);
        assert_eq!(w.len(), k);
        for r in 0..k {
            let mut dot = -u_m;
            for c in 0..k {
                dot += m[r * k + c] * w[c];
            }
            assert!(dot.abs() < 1e-11, "row {r} residual = {dot}");
        }
    }

    #[test]
    fn test_sweep_1024x1024_phase_diagram_with_dpp() {
        let rep = sweep_2x2_phase_diagram_with_dpp(1024, -2.0, 4.0);
        assert_eq!(rep.total_games, 1_048_576);
        assert_eq!(rep.max_segre_residual, 0.0);
        // Quadrant I (a00=2, b11=2) has 3 equilibria (2 pure + 1 mixed); QII, QIII, QIV each have 1 pure NE
        assert_eq!(rep.q1_dpp_equilibria, 3);
        assert_eq!(rep.q2_dpp_equilibria, 1);
        assert_eq!(rep.q3_dpp_equilibria, 1);
        assert_eq!(rep.q4_dpp_equilibria, 1);
        assert!(rep.q1_dpp_logdet.is_finite());

        // Cross-check against standard support enumeration to confirm these are ALL non-degenerate NEs
        assert_eq!(crate::nash_equilibrium::std_nash_support_enumeration(&[2.0, 0.0, 0.0, 1.0], &[1.0, 0.0, 0.0, 2.0], 2, 2, 1e-9).len(), 3);
        assert_eq!(crate::nash_equilibrium::std_nash_support_enumeration(&[-1.0, 0.0, 0.0, 1.0], &[1.0, 0.0, 0.0, 2.0], 2, 2, 1e-9).len(), 1);
        assert_eq!(crate::nash_equilibrium::std_nash_support_enumeration(&[-1.0, 0.0, 0.0, 1.0], &[1.0, 0.0, 0.0, -1.0], 2, 2, 1e-9).len(), 1);
        assert_eq!(crate::nash_equilibrium::std_nash_support_enumeration(&[2.0, 0.0, 0.0, 1.0], &[1.0, 0.0, 0.0, -1.0], 2, 2, 1e-9).len(), 1);

        // Degenerate axis a00 = 0, b11 = 2: continuum x0 in [2/3, 1] x {y0=1} plus pure (0, 0)
        let comps = enumerate_2x2_nash_components([0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 2.0], 1e-9);
        assert!(comps.iter().any(|c| c.is_continuum && (c.x0_lo - 2.0 / 3.0).abs() < 1e-9 && (c.x0_hi - 1.0).abs() < 1e-9 && (c.y0_lo - 1.0).abs() < 1e-9));
        assert!(comps.iter().any(|c| !c.is_continuum && c.x0_lo == 0.0 && c.y0_lo == 0.0));

        // Arbitrary m x n / N x N maximal-biclique continuum solver on 3x3 & 4x4 degenerate games
        let a3 = [0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 2.0];
        let b3 = [1.0, 0.0, 0.0, 0.0, 2.0, 0.0, 0.0, 0.0, 3.0];
        let comps3 = enumerate_mxn_nash_components(&a3, &b3, 3, 3, 1e-9);
        assert!(comps3.iter().any(|c| c.is_continuum), "expected 3x3 continuum");
        for comp in &comps3 {
            for x in &comp.x_vertices {
                for y in &comp.y_vertices {
                    let (_, _, reg) = crate::nash_equilibrium::std_nash_verify_regret(&a3, &b3, 3, 3, x, y);
                    assert!(reg < 1e-7);
                }
            }
        }
    }
}
