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

// ============================================================================
// Options Pricing, Lord–Shulman, Burgers Gamma-Feedback, Mpemba, QHO-GPE & ICO
// Source provenance: `data/chats/Grassmannian-Nash-Equilibrium-applied.md`
// ============================================================================

#[derive(Debug, Clone, PartialEq)]
pub struct OptionPlucker2x2Result {
    pub is_interior: bool,
    pub p: [f64; 2],
    pub q: [f64; 2],
    pub value: f64,
    pub upper_val: f64,
    pub lower_val: f64,
    pub p_minors: [f64; 2],
    pub q_minors: [f64; 2],
    pub det: f64,
    pub denom: f64,
}

/// Solve a 2x2 zero-sum option hedging game via signed Plücker kernel minors.
pub fn option_plucker_zero_sum_2x2(a: [f64; 4]) -> OptionPlucker2x2Result {
    let (a00, a01, a10, a11) = (a[0], a[1], a[2], a[3]);
    let det = a00 * a11 - a01 * a10;
    let denom = a00 - a01 - a10 + a11;
    let p_minors = [a11 - a10, a00 - a01];
    let q_minors = [a11 - a01, a00 - a10];
    let same_p = p_minors[0] * p_minors[1] > 0.0;
    let same_q = q_minors[0] * q_minors[1] > 0.0;
    let upper_val = a00.max(a01).min(a10.max(a11));
    let lower_val = a00.min(a10).max(a01.min(a11));

    if denom.abs() > 1e-14 && same_p && same_q {
        let p = [p_minors[0] / denom, p_minors[1] / denom];
        let q = [q_minors[0] / denom, q_minors[1] / denom];
        let val = det / denom;
        OptionPlucker2x2Result {
            is_interior: true,
            p,
            q,
            value: val,
            upper_val,
            lower_val,
            p_minors,
            q_minors,
            det,
            denom,
        }
    } else {
        let p = if a00.max(a01) <= a10.max(a11) {
            [1.0, 0.0]
        } else {
            [0.0, 1.0]
        };
        let q = if a00.min(a10) >= a01.min(a11) {
            [1.0, 0.0]
        } else {
            [0.0, 1.0]
        };
        OptionPlucker2x2Result {
            is_interior: false,
            p,
            q,
            value: upper_val,
            upper_val,
            lower_val,
            p_minors,
            q_minors,
            det,
            denom,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct LordShulmanBsResult {
    pub x: Vec<f64>,
    pub u: Vec<f64>,
    pub wing_l2: f64,
    pub wave_speed: f64,
}

/// 1D hyperbolic Lord–Shulman (Cattaneo–Vernotte) Black–Scholes PDE solver.
/// When `tau_q == 0.0`, reduces to explicit parabolic diffusion.
pub fn solve_lord_shulman_bs(
    tau_q: f64,
    d: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
    wing_cutoff: f64,
) -> LordShulmanBsResult {
    let dx = (2.0 * l_half) / ((nx - 1) as f64);
    let mut x = Vec::with_capacity(nx);
    for i in 0..nx {
        x.push(-l_half + (i as f64) * dx);
    }

    let c = if tau_q > 0.0 { (d / tau_q).sqrt() } else { f64::INFINITY };
    let dt_raw = if tau_q > 0.0 {
        (0.4 * dx / c).min(0.4 * dx * dx / d)
    } else {
        0.4 * dx * dx / d
    };
    let nt = (t_horizon / dt_raw).ceil().max(1.0) as usize;
    let dt = t_horizon / (nt as f64);

    let mut u_prev: Vec<f64> = x
        .iter()
        .map(|&xi| (-xi * xi / (2.0 * 0.08 * 0.08)).exp())
        .collect();

    let laplacian = |arr: &[f64]| -> Vec<f64> {
        let mut out = vec![0.0; nx];
        for i in 0..nx {
            let left = if i == 0 { arr[nx - 1] } else { arr[i - 1] };
            let right = if i + 1 == nx { arr[0] } else { arr[i + 1] };
            out[i] = (right - 2.0 * arr[i] + left) / (dx * dx);
        }
        out
    };

    let u_final = if tau_q <= 0.0 {
        let mut u = u_prev;
        for _ in 0..nt {
            let u_xx = laplacian(&u);
            for i in 0..nx {
                u[i] += dt * d * u_xx[i];
            }
            u[0] = 0.0;
            u[nx - 1] = 0.0;
        }
        u
    } else {
        let u_xx0 = laplacian(&u_prev);
        let mut u_curr: Vec<f64> = (0..nx)
            .map(|i| u_prev[i] + 0.5 * dt * dt * (d / tau_q) * u_xx0[i])
            .collect();
        let a = tau_q / (dt * dt) + 1.0 / (2.0 * dt);
        let b = 2.0 * tau_q / (dt * dt);
        let g = tau_q / (dt * dt) - 1.0 / (2.0 * dt);
        for _ in 1..nt {
            let u_xx = laplacian(&u_curr);
            let mut u_next = vec![0.0; nx];
            for i in 0..nx {
                u_next[i] = (b * u_curr[i] - g * u_prev[i] + d * u_xx[i]) / a;
            }
            u_next[0] = 0.0;
            u_next[nx - 1] = 0.0;
            u_prev = u_curr;
            u_curr = u_next;
        }
        u_curr
    };

    let wing_sq: f64 = x
        .iter()
        .zip(u_final.iter())
        .filter(|(xi, _)| xi.abs() > wing_cutoff)
        .map(|(_, &ui)| ui * ui)
        .sum();
    LordShulmanBsResult {
        x,
        u: u_final,
        wing_l2: wing_sq.sqrt(),
        wave_speed: c,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct BurgersGammaResult {
    pub x: Vec<f64>,
    pub v: Vec<f64>,
    pub max_grad: f64,
}

/// 1D nonlinear viscous Burgers / Navier–Stokes gamma-feedback hedging PDE solver.
pub fn solve_burgers_gamma_feedback(
    lam: f64,
    nu: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> BurgersGammaResult {
    let dx = (2.0 * l_half) / ((nx - 1) as f64);
    let x: Vec<f64> = (0..nx).map(|i| -l_half + (i as f64) * dx).collect();
    let dt_raw = (0.25 * dx * dx / nu).min(0.25 * dx / lam.abs().max(1e-6));
    let nt = (t_horizon / dt_raw).ceil().max(1.0) as usize;
    let dt = t_horizon / (nt as f64);

    let mut v: Vec<f64> = x
        .iter()
        .map(|&xi| -0.8 * (std::f64::consts::PI * xi / l_half).sin() * (-xi * xi).exp())
        .collect();

    for _ in 0..nt {
        let mut v_next = vec![0.0; nx];
        for i in 0..nx {
            let left = if i == 0 { v[nx - 1] } else { v[i - 1] };
            let right = if i + 1 == nx { v[0] } else { v[i + 1] };
            let vxx = (right - 2.0 * v[i] + left) / (dx * dx);
            let vx_up = if v[i] >= 0.0 {
                (v[i] - left) / dx
            } else {
                (right - v[i]) / dx
            };
            v_next[i] = v[i] + dt * (-lam * v[i] * vx_up + nu * vxx);
        }
        v_next[0] = 0.0;
        v_next[nx - 1] = 0.0;
        v = v_next;
    }

    let mut max_grad = 0.0_f64;
    for i in 0..nx {
        let grad = if i == 0 {
            (v[1] - v[0]) / dx
        } else if i + 1 == nx {
            (v[nx - 1] - v[nx - 2]) / dx
        } else {
            (v[i + 1] - v[i - 1]) / (2.0 * dx)
        };
        max_grad = max_grad.max(grad.abs());
    }
    BurgersGammaResult { x, v, max_grad }
}

/// 1D Landau double-well free-energy relaxation (financial Mpemba effect).
pub fn landau_mpemba_relax(
    phi0: f64,
    a: f64,
    h: f64,
    gamma: f64,
    dt: f64,
    steps: usize,
    target_phi: f64,
    tol: f64,
) -> (f64, f64) {
    let mut phi = phi0;
    for n in 0..steps {
        let df = a * phi * (phi * phi - 1.0) - h;
        phi -= gamma * df * dt;
        if (phi - target_phi).abs() < tol {
            return ((n as f64) * dt, phi);
        }
    }
    ((steps as f64) * dt, phi)
}

/// In-place radix-2 Cooley–Tukey FFT (`n` must be a power of two).
fn fft_radix2(re: &mut [f64], im: &mut [f64], inverse: bool) {
    let n = re.len();
    debug_assert!(n.is_power_of_two() && im.len() == n);
    let mut j = 0usize;
    for i in 1..n {
        let mut bit = n >> 1;
        while j & bit != 0 {
            j ^= bit;
            bit >>= 1;
        }
        j ^= bit;
        if i < j {
            re.swap(i, j);
            im.swap(i, j);
        }
    }
    let sign = if inverse { 1.0 } else { -1.0 };
    let mut len = 2usize;
    while len <= n {
        let half = len >> 1;
        let ang = sign * 2.0 * std::f64::consts::PI / (len as f64);
        let wlen_re = ang.cos();
        let wlen_im = ang.sin();
        for i in (0..n).step_by(len) {
            let (mut w_re, mut w_im) = (1.0, 0.0);
            for k in 0..half {
                let u_re = re[i + k];
                let u_im = im[i + k];
                let v_re = re[i + k + half] * w_re - im[i + k + half] * w_im;
                let v_im = re[i + k + half] * w_im + im[i + k + half] * w_re;
                re[i + k] = u_re + v_re;
                im[i + k] = u_im + v_im;
                re[i + k + half] = u_re - v_re;
                im[i + k + half] = u_im - v_im;
                let next_w_re = w_re * wlen_re - w_im * wlen_im;
                w_im = w_re * wlen_im + w_im * wlen_re;
                w_re = next_w_re;
            }
        }
        len <<= 1;
    }
    if inverse {
        let inv_n = 1.0 / (n as f64);
        for (r, im_v) in re.iter_mut().zip(im.iter_mut()) {
            *r *= inv_n;
            *im_v *= inv_n;
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct QhoGpeMarketResult {
    pub peak_rho: f64,
    pub max_v: f64,
    pub e_hydro: f64,
    pub e_fisher: f64,
    pub e_impact: f64,
}

/// Split-step Fourier (Strang splitting) simulation of a 1D QHO with GPE market-impact nonlinearity.
#[allow(clippy::too_many_arguments)]
pub fn simulate_qho_gpe_market(
    g: f64,
    hbar: f64,
    m: f64,
    omega: f64,
    l_half: f64,
    n_grid: usize,
    t_horizon: f64,
    dt: f64,
) -> QhoGpeMarketResult {
    let n = n_grid.next_power_of_two();
    let dx = (2.0 * l_half) / (n as f64);
    let x: Vec<f64> = (0..n).map(|i| -l_half + (i as f64) * dx).collect();
    let dk = 2.0 * std::f64::consts::PI / (2.0 * l_half);
    let k_vec: Vec<f64> = (0..n)
        .map(|i| {
            let idx = if i < n / 2 { i as isize } else { (i as isize) - (n as isize) };
            (idx as f64) * dk
        })
        .collect();

    let v_trap: Vec<f64> = x.iter().map(|&xi| 0.5 * m * omega * omega * xi * xi).collect();
    let (x0, p0, w0) = (0.6, -0.4, 0.35);
    let mut psi_re = vec![0.0; n];
    let mut psi_im = vec![0.0; n];
    let mut norm_sq = 0.0;
    for i in 0..n {
        let env = (-(x[i] - x0).powi(2) / (2.0 * w0 * w0)).exp();
        let phase = p0 * x[i] / hbar;
        psi_re[i] = env * phase.cos();
        psi_im[i] = env * phase.sin();
        norm_sq += env * env;
    }
    let norm = (norm_sq * dx).sqrt();
    for i in 0..n {
        psi_re[i] /= norm;
        psi_im[i] /= norm;
    }

    let t_op_re: Vec<f64> = k_vec
        .iter()
        .map(|&ki| (-0.5 * hbar * ki * ki * dt / m).cos())
        .collect();
    let t_op_im: Vec<f64> = k_vec
        .iter()
        .map(|&ki| (-0.5 * hbar * ki * ki * dt / m).sin())
        .collect();

    let steps = (t_horizon / dt).round().max(1.0) as usize;
    let half_dt_hbar = 0.5 * dt / hbar;

    for _ in 0..steps {
        for i in 0..n {
            let rho = psi_re[i] * psi_re[i] + psi_im[i] * psi_im[i];
            let ang = -(v_trap[i] + g * rho) * half_dt_hbar;
            let (c, s) = (ang.cos(), ang.sin());
            let r = psi_re[i] * c - psi_im[i] * s;
            let im = psi_re[i] * s + psi_im[i] * c;
            psi_re[i] = r;
            psi_im[i] = im;
        }
        fft_radix2(&mut psi_re, &mut psi_im, false);
        for i in 0..n {
            let r = psi_re[i] * t_op_re[i] - psi_im[i] * t_op_im[i];
            let im = psi_re[i] * t_op_im[i] + psi_im[i] * t_op_re[i];
            psi_re[i] = r;
            psi_im[i] = im;
        }
        fft_radix2(&mut psi_re, &mut psi_im, true);
        for i in 0..n {
            let rho = psi_re[i] * psi_re[i] + psi_im[i] * psi_im[i];
            let ang = -(v_trap[i] + g * rho) * half_dt_hbar;
            let (c, s) = (ang.cos(), ang.sin());
            let r = psi_re[i] * c - psi_im[i] * s;
            let im = psi_re[i] * s + psi_im[i] * c;
            psi_re[i] = r;
            psi_im[i] = im;
        }
    }

    let mut spec_re = psi_re.clone();
    let mut spec_im = psi_im.clone();
    fft_radix2(&mut spec_re, &mut spec_im, false);
    let mut dpsi_re = vec![0.0; n];
    let mut dpsi_im = vec![0.0; n];
    for i in 0..n {
        // multiply by i * k_i
        dpsi_re[i] = -k_vec[i] * spec_im[i];
        dpsi_im[i] = k_vec[i] * spec_re[i];
    }
    fft_radix2(&mut dpsi_re, &mut dpsi_im, true);

    let eps = 1e-10;
    let mut rho = vec![0.0; n];
    let mut v = vec![0.0; n];
    let mut peak_rho = 0.0_f64;
    let mut max_v = 0.0_f64;
    let mut e_hydro = 0.0;
    let mut e_impact = 0.0;
    for i in 0..n {
        rho[i] = psi_re[i] * psi_re[i] + psi_im[i] * psi_im[i];
        let imag_conj_dpsi = psi_re[i] * dpsi_im[i] - psi_im[i] * dpsi_re[i];
        v[i] = (hbar / m) * imag_conj_dpsi / (rho[i] + eps);
        peak_rho = peak_rho.max(rho[i]);
        if rho[i] > 0.05 {
            max_v = max_v.max(v[i].abs());
        }
        e_hydro += 0.5 * m * rho[i] * v[i] * v[i] * dx;
        e_impact += 0.5 * g * rho[i] * rho[i] * dx;
    }
    let sqrt_rho: Vec<f64> = rho.iter().map(|&r| (r + eps).sqrt()).collect();
    let mut e_fisher = 0.0;
    for i in 0..n {
        let dr = if i == 0 {
            (sqrt_rho[1] - sqrt_rho[0]) / dx
        } else if i + 1 == n {
            (sqrt_rho[n - 1] - sqrt_rho[n - 2]) / dx
        } else {
            (sqrt_rho[i + 1] - sqrt_rho[i - 1]) / (2.0 * dx)
        };
        e_fisher += (hbar * hbar / (2.0 * m)) * dr * dr * dx;
    }

    QhoGpeMarketResult {
        peak_rho,
        max_v,
        e_hydro,
        e_fisher,
        e_impact,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct CoupledLordShulmanResult {
    pub c_minus: f64,
    pub c_plus: f64,
    pub max_leak_sigma: f64,
}

/// 2x2 matrix eigenvalues (real parts sorted) for `T_q^{-1} D`.
fn coupled_2x2_wave_speeds(tq: [f64; 4], d_mat: [f64; 4]) -> Option<(f64, f64)> {
    let det_t = tq[0] * tq[3] - tq[1] * tq[2];
    if det_t.abs() < 1e-15 {
        return None;
    }
    let t_inv = [
        tq[3] / det_t,
        -tq[1] / det_t,
        -tq[2] / det_t,
        tq[0] / det_t,
    ];
    let m00 = t_inv[0] * d_mat[0] + t_inv[1] * d_mat[2];
    let m01 = t_inv[0] * d_mat[1] + t_inv[1] * d_mat[3];
    let m10 = t_inv[2] * d_mat[0] + t_inv[3] * d_mat[2];
    let m11 = t_inv[2] * d_mat[1] + t_inv[3] * d_mat[3];

    let tr = m00 + m11;
    let det = m00 * m11 - m01 * m10;
    let disc = tr * tr - 4.0 * det;
    if disc < 0.0 {
        return None;
    }
    let s = disc.sqrt();
    let lam1 = 0.5 * (tr - s);
    let lam2 = 0.5 * (tr + s);
    if lam1 <= 0.0 || lam2 <= 0.0 {
        return None;
    }
    Some((lam1.sqrt(), lam2.sqrt()))
}

/// Coupled 2-field Lord–Shulman relaxation tensor PDE solver (price & implied volatility).
#[allow(clippy::too_many_arguments)]
pub fn solve_coupled_lord_shulman(
    tau_s: f64,
    tau_sig: f64,
    tau_coup: f64,
    d_s: f64,
    d_sig: f64,
    d_coup: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> Option<CoupledLordShulmanResult> {
    let tq = [tau_s, tau_coup, tau_coup, tau_sig];
    let d_mat = [d_s, d_coup, d_coup, d_sig];
    let (c_minus, c_plus) = coupled_2x2_wave_speeds(tq, d_mat)?;

    let dx = (2.0 * l_half) / ((nx - 1) as f64);
    let x: Vec<f64> = (0..nx).map(|i| -l_half + (i as f64) * dx).collect();
    let dt_raw = 0.35 * dx / c_plus;
    let nt = (t_horizon / dt_raw).ceil().max(1.0) as usize;
    let dt = t_horizon / (nt as f64);

    let mut u_prev0: Vec<f64> = x
        .iter()
        .map(|&xi| (-xi * xi / (2.0 * 0.08 * 0.08)).exp())
        .collect();
    let mut u_prev1 = vec![0.0; nx];

    let det_t = tq[0] * tq[3] - tq[1] * tq[2];
    let t_inv = [tq[3] / det_t, -tq[1] / det_t, -tq[2] / det_t, tq[0] / det_t];

    let lap = |arr: &[f64]| -> Vec<f64> {
        let mut out = vec![0.0; nx];
        for i in 0..nx {
            let left = if i == 0 { arr[nx - 1] } else { arr[i - 1] };
            let right = if i + 1 == nx { arr[0] } else { arr[i + 1] };
            out[i] = (right - 2.0 * arr[i] + left) / (dx * dx);
        }
        out
    };

    let xx0 = lap(&u_prev0);
    let xx1 = lap(&u_prev1);
    let mut u_curr0 = vec![0.0; nx];
    let mut u_curr1 = vec![0.0; nx];
    for i in 0..nx {
        let dxx0 = d_mat[0] * xx0[i] + d_mat[1] * xx1[i];
        let dxx1 = d_mat[2] * xx0[i] + d_mat[3] * xx1[i];
        u_curr0[i] = u_prev0[i] + 0.5 * dt * dt * (t_inv[0] * dxx0 + t_inv[1] * dxx1);
        u_curr1[i] = u_prev1[i] + 0.5 * dt * dt * (t_inv[2] * dxx0 + t_inv[3] * dxx1);
    }
    u_curr0[0] = 0.0;
    u_curr0[nx - 1] = 0.0;
    u_curr1[0] = 0.0;
    u_curr1[nx - 1] = 0.0;

    let inv_dt2 = 1.0 / (dt * dt);
    let inv_2dt = 1.0 / (2.0 * dt);
    let a_mat = [
        tq[0] * inv_dt2 + inv_2dt,
        tq[1] * inv_dt2,
        tq[2] * inv_dt2,
        tq[3] * inv_dt2 + inv_2dt,
    ];
    let det_a = a_mat[0] * a_mat[3] - a_mat[1] * a_mat[2];
    let a_inv = [
        a_mat[3] / det_a,
        -a_mat[1] / det_a,
        -a_mat[2] / det_a,
        a_mat[0] / det_a,
    ];
    let b_mat = [
        2.0 * tq[0] * inv_dt2,
        2.0 * tq[1] * inv_dt2,
        2.0 * tq[2] * inv_dt2,
        2.0 * tq[3] * inv_dt2,
    ];
    let g_mat = [
        tq[0] * inv_dt2 - inv_2dt,
        tq[1] * inv_dt2,
        tq[2] * inv_dt2,
        tq[3] * inv_dt2 - inv_2dt,
    ];

    for _ in 1..nt {
        let cxx0 = lap(&u_curr0);
        let cxx1 = lap(&u_curr1);
        let mut u_next0 = vec![0.0; nx];
        let mut u_next1 = vec![0.0; nx];
        for i in 0..nx {
            let rhs0 = (b_mat[0] * u_curr0[i] + b_mat[1] * u_curr1[i])
                - (g_mat[0] * u_prev0[i] + g_mat[1] * u_prev1[i])
                + (d_mat[0] * cxx0[i] + d_mat[1] * cxx1[i]);
            let rhs1 = (b_mat[2] * u_curr0[i] + b_mat[3] * u_curr1[i])
                - (g_mat[2] * u_prev0[i] + g_mat[3] * u_prev1[i])
                + (d_mat[2] * cxx0[i] + d_mat[3] * cxx1[i]);
            u_next0[i] = a_inv[0] * rhs0 + a_inv[1] * rhs1;
            u_next1[i] = a_inv[2] * rhs0 + a_inv[3] * rhs1;
        }
        u_next0[0] = 0.0;
        u_next0[nx - 1] = 0.0;
        u_next1[0] = 0.0;
        u_next1[nx - 1] = 0.0;
        u_prev0 = u_curr0;
        u_prev1 = u_curr1;
        u_curr0 = u_next0;
        u_curr1 = u_next1;
    }

    let max_leak_sigma = u_curr1.iter().map(|v| v.abs()).fold(0.0_f64, f64::max);
    Some(CoupledLordShulmanResult {
        c_minus,
        c_plus,
        max_leak_sigma,
    })
}

#[derive(Debug, Clone, PartialEq)]
pub struct IcoLordShulmanNashResult {
    pub hyperbolic: bool,
    pub c_minus: f64,
    pub c_plus: f64,
    pub det_tq: f64,
    pub k_eff: f64,
    pub p1_minor: f64,
    pub q1_minor: f64,
    pub interior_gr_pos: bool,
    pub p_star: [f64; 2],
    pub q_star: [f64; 2],
}

/// Evaluate ICO-coupled 2-field Lord–Shulman tensor and 2x2 bimatrix Nash equilibrium.
#[allow(clippy::too_many_arguments)]
pub fn ico_lord_shulman_and_nash(
    w: f64,
    eta: f64,
    tau_s: f64,
    tau_sig: f64,
    tau_c: f64,
    tau_int: f64,
    d_s: f64,
    d_sig: f64,
    d_c: f64,
    kappa0: f64,
    gamma: f64,
) -> IcoLordShulmanNashResult {
    let t01 = (1.0 - w) * tau_c + eta * tau_int;
    let t10 = w * tau_c + eta * tau_int;
    let tq = [tau_s, t01, t10, tau_sig];
    let det_tq = tau_s * tau_sig - t01 * t10;
    let d_mat = [d_s, (1.0 - w) * d_c, w * d_c, d_sig];

    let (hyperbolic, c_minus, c_plus) = match coupled_2x2_wave_speeds(tq, d_mat) {
        Some((cm, cp)) => (true, cm, cp),
        None => (false, f64::NAN, f64::NAN),
    };

    let k_eff = kappa0 * (4.0 * w * (1.0 - w) + gamma * eta);
    let p1_minor = 2.0 - k_eff;
    let p2_minor = 2.0;
    let q1_minor = 3.0 + k_eff;
    let q2_minor = 3.0;

    let (interior_gr_pos, p_star, q_star) = if p1_minor > 0.0 && q1_minor > 0.0 {
        (
            true,
            [p1_minor / (p1_minor + p2_minor), p2_minor / (p1_minor + p2_minor)],
            [q1_minor / (q1_minor + q2_minor), q2_minor / (q1_minor + q2_minor)],
        )
    } else {
        (false, [0.0, 1.0], [1.0, 0.0])
    };

    IcoLordShulmanNashResult {
        hyperbolic,
        c_minus,
        c_plus,
        det_tq,
        k_eff,
        p1_minor,
        q1_minor,
        interior_gr_pos,
        p_star,
        q_star,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct ColeHopfBurgersResult {
    pub x: Vec<f64>,
    pub v: Vec<f64>,
    pub tau_min: f64,
    pub max_grad: f64,
}

/// Exact CFL-free Cole–Hopf Sato multi-shock solver for λ-scaled viscous Burgers
/// gamma-feedback: `v(x, t) = -(2 ν / λ) (∂ₓ τ / τ)` with `τ = ∑ c_i exp(α_i x + ν α_i² t)`.
pub fn cole_hopf_burgers_multi_shock(
    c_weights: &[f64],
    alphas: &[f64],
    lam: f64,
    nu: f64,
    t: f64,
    nx: usize,
    l_half: f64,
) -> ColeHopfBurgersResult {
    let dx = (2.0 * l_half) / ((nx - 1) as f64);
    let x: Vec<f64> = (0..nx).map(|i| -l_half + (i as f64) * dx).collect();
    let mut v = vec![0.0; nx];
    let mut tau_min = f64::INFINITY;

    for (idx, &xi) in x.iter().enumerate() {
        let mut max_exp = f64::NEG_INFINITY;
        for (&ci, &ai) in c_weights.iter().zip(alphas.iter()) {
            if ci > 0.0 {
                max_exp = max_exp.max(ci.ln() + ai * xi + nu * ai * ai * t);
            }
        }
        let mut tau_scaled = 0.0;
        let mut tau_x_scaled = 0.0;
        for (&ci, &ai) in c_weights.iter().zip(alphas.iter()) {
            if ci > 0.0 {
                let term = (ci.ln() + ai * xi + nu * ai * ai * t - max_exp).exp();
                tau_scaled += term;
                tau_x_scaled += ai * term;
            }
        }
        let tau_val = tau_scaled * max_exp.exp();
        tau_min = tau_min.min(tau_val);
        v[idx] = -(2.0 * nu / lam) * (tau_x_scaled / tau_scaled);
    }

    let mut max_grad = 0.0_f64;
    for i in 0..nx {
        let grad = if i == 0 {
            (v[1] - v[0]) / dx
        } else if i + 1 == nx {
            (v[nx - 1] - v[nx - 2]) / dx
        } else {
            (v[i + 1] - v[i - 1]) / (2.0 * dx)
        };
        max_grad = max_grad.max(grad.abs());
    }
    ColeHopfBurgersResult {
        x,
        v,
        tau_min,
        max_grad,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct QhoGpeYoshida4Result {
    pub peak_rho: f64,
    pub max_v: f64,
    pub e_hydro: f64,
    pub e_fisher: f64,
    pub e_impact: f64,
    pub l2_norm: f64,
}

/// 4th-order Yoshida symplectic split-step Fourier solver for 1D QHO–GPE market impact.
#[allow(clippy::too_many_arguments)]
pub fn simulate_qho_gpe_yoshida4(
    g: f64,
    hbar: f64,
    m: f64,
    omega: f64,
    l_half: f64,
    n_grid: usize,
    t_horizon: f64,
    dt: f64,
) -> QhoGpeYoshida4Result {
    let n = n_grid.next_power_of_two();
    let dx = (2.0 * l_half) / (n as f64);
    let x: Vec<f64> = (0..n).map(|i| -l_half + (i as f64) * dx).collect();
    let dk = 2.0 * std::f64::consts::PI / (2.0 * l_half);
    let k_vec: Vec<f64> = (0..n)
        .map(|i| {
            let idx = if i < n / 2 { i as isize } else { (i as isize) - (n as isize) };
            (idx as f64) * dk
        })
        .collect();

    let v_trap: Vec<f64> = x.iter().map(|&xi| 0.5 * m * omega * omega * xi * xi).collect();
    let (x0, p0, w0) = (0.6, -0.4, 0.35);
    let mut psi_re = vec![0.0; n];
    let mut psi_im = vec![0.0; n];
    let mut norm_sq = 0.0;
    for i in 0..n {
        let env = (-(x[i] - x0).powi(2) / (2.0 * w0 * w0)).exp();
        let phase = p0 * x[i] / hbar;
        psi_re[i] = env * phase.cos();
        psi_im[i] = env * phase.sin();
        norm_sq += env * env;
    }
    let norm = (norm_sq * dx).sqrt();
    for i in 0..n {
        psi_re[i] /= norm;
        psi_im[i] /= norm;
    }

    let cbrt2 = 2.0_f64.cbrt();
    let w1 = 1.0 / (2.0 - cbrt2);
    let w0_y = -cbrt2 / (2.0 - cbrt2);
    let substeps = [w1 * dt, w0_y * dt, w1 * dt];

    let strang_step = |re: &mut [f64], im: &mut [f64], h: f64| {
        let half_h_hbar = 0.5 * h / hbar;
        for i in 0..n {
            let rho = re[i] * re[i] + im[i] * im[i];
            let ang = -(v_trap[i] + g * rho) * half_h_hbar;
            let (c, s) = (ang.cos(), ang.sin());
            let nr = re[i] * c - im[i] * s;
            let ni = re[i] * s + im[i] * c;
            re[i] = nr;
            im[i] = ni;
        }
        fft_radix2(re, im, false);
        for i in 0..n {
            let ang = -0.5 * hbar * k_vec[i] * k_vec[i] * h / m;
            let (c, s) = (ang.cos(), ang.sin());
            let nr = re[i] * c - im[i] * s;
            let ni = re[i] * s + im[i] * c;
            re[i] = nr;
            im[i] = ni;
        }
        fft_radix2(re, im, true);
        for i in 0..n {
            let rho = re[i] * re[i] + im[i] * im[i];
            let ang = -(v_trap[i] + g * rho) * half_h_hbar;
            let (c, s) = (ang.cos(), ang.sin());
            let nr = re[i] * c - im[i] * s;
            let ni = re[i] * s + im[i] * c;
            re[i] = nr;
            im[i] = ni;
        }
    };

    let steps = (t_horizon / dt).round().max(1.0) as usize;
    for _ in 0..steps {
        for &sub_h in &substeps {
            strang_step(&mut psi_re, &mut psi_im, sub_h);
        }
    }

    let mut spec_re = psi_re.clone();
    let mut spec_im = psi_im.clone();
    fft_radix2(&mut spec_re, &mut spec_im, false);
    let mut dpsi_re = vec![0.0; n];
    let mut dpsi_im = vec![0.0; n];
    for i in 0..n {
        dpsi_re[i] = -k_vec[i] * spec_im[i];
        dpsi_im[i] = k_vec[i] * spec_re[i];
    }
    fft_radix2(&mut dpsi_re, &mut dpsi_im, true);

    let eps = 1e-10;
    let mut rho = vec![0.0; n];
    let mut peak_rho = 0.0_f64;
    let mut max_v = 0.0_f64;
    let mut e_hydro = 0.0;
    let mut e_impact = 0.0;
    let mut l2_norm = 0.0;
    for i in 0..n {
        rho[i] = psi_re[i] * psi_re[i] + psi_im[i] * psi_im[i];
        l2_norm += rho[i] * dx;
        let imag_conj_dpsi = psi_re[i] * dpsi_im[i] - psi_im[i] * dpsi_re[i];
        let vi = (hbar / m) * imag_conj_dpsi / (rho[i] + eps);
        peak_rho = peak_rho.max(rho[i]);
        if rho[i] > 0.05 {
            max_v = max_v.max(vi.abs());
        }
        e_hydro += 0.5 * m * rho[i] * vi * vi * dx;
        e_impact += 0.5 * g * rho[i] * rho[i] * dx;
    }
    let sqrt_rho: Vec<f64> = rho.iter().map(|&r| (r + eps).sqrt()).collect();
    let mut e_fisher = 0.0;
    for i in 0..n {
        let dr = if i == 0 {
            (sqrt_rho[1] - sqrt_rho[0]) / dx
        } else if i + 1 == n {
            (sqrt_rho[n - 1] - sqrt_rho[n - 2]) / dx
        } else {
            (sqrt_rho[i + 1] - sqrt_rho[i - 1]) / (2.0 * dx)
        };
        e_fisher += (hbar * hbar / (2.0 * m)) * dr * dr * dx;
    }

    QhoGpeYoshida4Result {
        peak_rho,
        max_v,
        e_hydro,
        e_fisher,
        e_impact,
        l2_norm,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct BatemanSpectralLsResult {
    pub wing_l2: f64,
    pub l2_norm: f64,
    pub underdamped_modes: usize,
}

/// Exact CFL-free Conformal-Bateman spectral solver for 1D Lord–Shulman Black–Scholes.
pub fn solve_lord_shulman_bateman_spectral(
    tau_q: f64,
    d: f64,
    t_horizon: f64,
    n_grid: usize,
    l_half: f64,
    wing_cutoff: f64,
) -> BatemanSpectralLsResult {
    let n = n_grid.next_power_of_two();
    let dx = (2.0 * l_half) / (n as f64);
    let x: Vec<f64> = (0..n).map(|i| -l_half + (i as f64) * dx).collect();
    let dk = 2.0 * std::f64::consts::PI / (2.0 * l_half);

    let mut re: Vec<f64> = x
        .iter()
        .map(|&xi| (-xi * xi / (2.0 * 0.08 * 0.08)).exp())
        .collect();
    let mut im = vec![0.0; n];
    fft_radix2(&mut re, &mut im, false);

    let gamma = 1.0 / (2.0 * tau_q);
    let damp = (-gamma * t_horizon).exp();
    let mut underdamped_modes = 0usize;

    for i in 0..n {
        let idx = if i < n / 2 { i as isize } else { (i as isize) - (n as isize) };
        let k = (idx as f64) * dk;
        let disc = 4.0 * d * tau_q * k * k - 1.0;
        let factor = if disc > 1e-12 {
            underdamped_modes += 1;
            let omega = disc.sqrt() / (2.0 * tau_q);
            damp * ((omega * t_horizon).cos() + (gamma / omega) * (omega * t_horizon).sin())
        } else if disc < -1e-12 {
            let mu = (-disc).sqrt() / (2.0 * tau_q);
            damp * ((mu * t_horizon).cosh() + (gamma / mu) * (mu * t_horizon).sinh())
        } else {
            damp * (1.0 + gamma * t_horizon)
        };
        re[i] *= factor;
        im[i] *= factor;
    }

    fft_radix2(&mut re, &mut im, true);
    let mut wing_sq = 0.0;
    let mut l2_sq = 0.0;
    for (&xi, &ui) in x.iter().zip(re.iter()) {
        l2_sq += ui * ui * dx;
        if xi.abs() > wing_cutoff {
            wing_sq += ui * ui;
        }
    }
    BatemanSpectralLsResult {
        wing_l2: wing_sq.sqrt(),
        l2_norm: l2_sq.sqrt(),
        underdamped_modes,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct AknsNlsSolitonResult {
    pub peak_rho: f64,
    pub l2_norm: f64,
    pub velocity: f64,
}

/// Exact focusing (g = -1) AKNS / NLS 1-soliton benchmark on `[-L, L)`.
pub fn akns_nls_bright_soliton(
    amp: f64,
    vel: f64,
    t: f64,
    n_grid: usize,
    l_half: f64,
) -> AknsNlsSolitonResult {
    let dx = (2.0 * l_half) / (n_grid as f64);
    let mut peak_rho = 0.0_f64;
    let mut l2_norm = 0.0;
    for i in 0..n_grid {
        let xi = -l_half + (i as f64) * dx;
        let sech = 1.0 / (amp * (xi - 2.0 * vel * t)).cosh();
        let rho = 2.0 * amp * amp * sech * sech;
        peak_rho = peak_rho.max(rho);
        l2_norm += rho * dx;
    }
    AknsNlsSolitonResult {
        peak_rho,
        l2_norm,
        velocity: 2.0 * vel,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct UvmBsbButterflyResult {
    pub bid_price: f64,
    pub ask_price: f64,
    pub constant_vol_price: f64,
}

/// Pooley–Forsyth–Vetzal (2003) / Avellaneda–Levy–Parás (1995) 1D Black–Scholes–Barenblatt
/// HJB PDE solver for a butterfly spread (`K1=90, K2=100, K3=110`, `T=0.25`, `r=0.10`).
#[allow(clippy::too_many_arguments)]
pub fn solve_uvm_bsb_butterfly(
    s0: f64,
    k1: f64,
    k2: f64,
    k3: f64,
    r: f64,
    t_horizon: f64,
    sigma_min: f64,
    sigma_max: f64,
    ns: usize,
    s_max: f64,
) -> UvmBsbButterflyResult {
    let ds = s_max / ((ns - 1) as f64);
    let s: Vec<f64> = (0..ns).map(|i| (i as f64) * ds).collect();
    let payoff: Vec<f64> = s
        .iter()
        .map(|&si| (si - k1).max(0.0) - 2.0 * (si - k2).max(0.0) + (si - k3).max(0.0))
        .collect();

    let dt_max = 0.45 * ds * ds / (sigma_max * sigma_max * s_max * s_max);
    let nt = (t_horizon / dt_max).ceil().max(1.0) as usize;
    let dt = t_horizon / (nt as f64);

    let run_hjb = |mode: i8| -> f64 {
        // mode: -1 = bid (worst-long), 0 = constant mid, +1 = ask (best-long)
        let mut v = payoff.clone();
        let mut v_next = vec![0.0; ns];
        let sigma_mid = 0.5 * (sigma_min + sigma_max);
        for _ in 0..nt {
            v_next[0] = 0.0;
            v_next[ns - 1] = 0.0;
            for i in 1..(ns - 1) {
                let si = s[i];
                let delta = (v[i + 1] - v[i - 1]) / (2.0 * ds);
                let gamma = (v[i + 1] - 2.0 * v[i] + v[i - 1]) / (ds * ds);
                let sig = match mode {
                    -1 => if gamma >= 0.0 { sigma_min } else { sigma_max },
                    1 => if gamma >= 0.0 { sigma_max } else { sigma_min },
                    _ => sigma_mid,
                };
                let rhs = 0.5 * sig * sig * si * si * gamma + r * si * delta - r * v[i];
                v_next[i] = v[i] + dt * rhs;
            }
            v.copy_from_slice(&v_next);
        }
        let idx = ((s0 / ds).round() as usize).min(ns - 1);
        v[idx]
    };

    UvmBsbButterflyResult {
        bid_price: run_hjb(-1),
        ask_price: run_hjb(1),
        constant_vol_price: run_hjb(0),
    }
}

/// Unconditionally stable implicit Crank–Nicolson UVM Black–Scholes–Barenblatt HJB solver
/// using the Thomas tridiagonal algorithm (no O(dS^2) CFL restriction).
#[allow(clippy::too_many_arguments)]
pub fn solve_uvm_bsb_butterfly_cn(
    s0: f64,
    k1: f64,
    k2: f64,
    k3: f64,
    r: f64,
    t_horizon: f64,
    sigma_min: f64,
    sigma_max: f64,
    ns: usize,
    nt: usize,
    s_max: f64,
) -> UvmBsbButterflyResult {
    let ds = s_max / ((ns - 1) as f64);
    let s: Vec<f64> = (0..ns).map(|i| (i as f64) * ds).collect();
    let payoff: Vec<f64> = s
        .iter()
        .map(|&si| (si - k1).max(0.0) - 2.0 * (si - k2).max(0.0) + (si - k3).max(0.0))
        .collect();
    let dt = t_horizon / (nt as f64);
    let m = ns - 2; // interior nodes 1..=ns-2

    let run_cn = |mode: i8| -> f64 {
        let mut v = payoff.clone();
        let sigma_mid = 0.5 * (sigma_min + sigma_max);
        let mut a_diag = vec![0.0; m];
        let mut b_diag = vec![0.0; m];
        let mut c_diag = vec![0.0; m];
        let mut rhs = vec![0.0; m];

        // Pooley-Forsyth-Vetzal (2003) Rannacher smoothing: 4 implicit-Euler half-steps,
        // then Crank-Nicolson (theta = 0.5) for the remaining steps.
        let mut step_schedule = Vec::with_capacity(nt + 2);
        for _ in 0..4 {
            step_schedule.push((0.5 * dt, 1.0_f64));
        }
        for _ in 2..nt {
            step_schedule.push((dt, 0.5_f64));
        }

        for &(h_dt, theta) in &step_schedule {
            for k in 0..m {
                let i = k + 1;
                let si = s[i];
                let gamma = (v[i + 1] - 2.0 * v[i] + v[i - 1]) / (ds * ds);
                let sig = match mode {
                    -1 => if gamma >= 0.0 { sigma_min } else { sigma_max },
                    1 => if gamma >= 0.0 { sigma_max } else { sigma_min },
                    _ => sigma_mid,
                };
                let alpha = 0.5 * sig * sig * si * si / (ds * ds);
                let beta = r * si / (2.0 * ds);
                let l_sub = alpha - beta;
                let l_main = -2.0 * alpha - r;
                let l_sup = alpha + beta;

                a_diag[k] = -theta * h_dt * l_sub;
                b_diag[k] = 1.0 - theta * h_dt * l_main;
                c_diag[k] = -theta * h_dt * l_sup;

                let one_minus_theta = 1.0 - theta;
                rhs[k] = one_minus_theta * h_dt * l_sub * v[i - 1]
                    + (1.0 + one_minus_theta * h_dt * l_main) * v[i]
                    + one_minus_theta * h_dt * l_sup * v[i + 1];
            }

            // Thomas algorithm forward sweep
            for k in 1..m {
                let factor = a_diag[k] / b_diag[k - 1];
                b_diag[k] -= factor * c_diag[k - 1];
                rhs[k] -= factor * rhs[k - 1];
            }
            // Back substitution
            v[ns - 2] = rhs[m - 1] / b_diag[m - 1];
            for k in (0..(m - 1)).rev() {
                v[k + 1] = (rhs[k] - c_diag[k] * v[k + 2]) / b_diag[k];
            }
            v[0] = 0.0;
            v[ns - 1] = 0.0;
        }
        let idx = ((s0 / ds).round() as usize).min(ns - 1);
        v[idx]
    };

    UvmBsbButterflyResult {
        bid_price: run_cn(-1),
        ask_price: run_cn(1),
        constant_vol_price: run_cn(0),
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FreyStremmeCheckResult {
    pub rho_s_gamma: f64,
    pub sigma_eff: f64,
    pub f_prime: f64,
    pub is_elliptic: bool,
}

/// Frey–Stremme (1997) / Cruz–Ševčovič (2019) nonlinear gamma-feedback ellipticity check.
pub fn frey_stremme_ellipticity_check(
    sigma: f64,
    s: f64,
    rho: f64,
    gamma: f64,
) -> FreyStremmeCheckResult {
    let rsg = rho * s * gamma;
    let one_minus = 1.0 - rsg;
    let one_plus = 1.0 + rsg;
    let sigma_eff = sigma / one_minus.abs();
    let f_prime = 0.5 * sigma * sigma * s * s * one_plus / one_minus.powi(3);
    FreyStremmeCheckResult {
        rho_s_gamma: rsg,
        sigma_eff,
        f_prime,
        is_elliptic: one_plus > 0.0 && one_minus > 0.0,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct LuRazMpembaResult {
    pub lambda2: f64,
    pub lambda3: f64,
    pub abs_a2_hot: f64,
    pub abs_a2_cold: f64,
    pub mpemba_criteria_met: bool,
}

/// Lu & Raz (2017, PNAS 114, 5083) 3-state Arrhenius Markovian Mpemba benchmark:
/// `E = [0.0, 0.1, 0.7]`, `B = [(0,1):1.5, (0,2):0.8, (1,2):1.2]`, `T_b=0.1, T_c=0.42, T_h=1.3`.
pub fn lu_raz_2017_mpemba_check(t_b: f64, t_c: f64, t_h: f64) -> LuRazMpembaResult {
    let e = [0.0_f64, 0.1, 0.7];
    let b = [[0.0, 1.5, 0.8], [1.5, 0.0, 1.2], [0.8, 1.2, 0.0]];

    // Build Markov rate matrix W (columns sum to 0): W_{ij} = exp(-(B_{ij} - E_j)/T_b) for i != j
    let mut w = [[0.0_f64; 3]; 3];
    for j in 0..3 {
        let mut col_sum = 0.0;
        for i in 0..3 {
            if i != j {
                w[i][j] = (-(b[i][j] - e[j]) / t_b).exp();
                col_sum += w[i][j];
            }
        }
        w[j][j] = -col_sum;
    }

    // Symmetrize via detailed balance: S_{ij} = pi_i^{-1/2} W_{ij} pi_j^{1/2}
    let mut pi_b = [0.0_f64; 3];
    let mut z_b = 0.0;
    for i in 0..3 {
        pi_b[i] = (-e[i] / t_b).exp();
        z_b += pi_b[i];
    }
    for i in 0..3 {
        pi_b[i] /= z_b;
    }
    let mut s_mat = [[0.0_f64; 3]; 3];
    for i in 0..3 {
        for j in 0..3 {
            s_mat[i][j] = (pi_b[j] / pi_b[i]).sqrt() * w[i][j];
        }
    }

    // Jacobi eigenvalue iteration on symmetric 3x3 s_mat
    let mut v = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]];
    for _ in 0..40 {
        for p in 0..3 {
            for q in (p + 1)..3 {
                let apq = s_mat[p][q];
                if apq.abs() < 1e-15 {
                    continue;
                }
                let tau = (s_mat[q][q] - s_mat[p][p]) / (2.0 * apq);
                let t = if tau >= 0.0 {
                    1.0 / (tau + (1.0 + tau * tau).sqrt())
                } else {
                    -1.0 / (-tau + (1.0 + tau * tau).sqrt())
                };
                let c = 1.0 / (1.0 + t * t).sqrt();
                let s = t * c;
                let app = s_mat[p][p] - t * apq;
                let aqq = s_mat[q][q] + t * apq;
                s_mat[p][p] = app;
                s_mat[q][q] = aqq;
                s_mat[p][q] = 0.0;
                s_mat[q][p] = 0.0;
                for r in 0..3 {
                    if r != p && r != q {
                        let arp = s_mat[r][p];
                        let arq = s_mat[r][q];
                        s_mat[r][p] = c * arp - s * arq;
                        s_mat[p][r] = s_mat[r][p];
                        s_mat[r][q] = s * arp + c * arq;
                        s_mat[q][r] = s_mat[r][q];
                    }
                    let vrp = v[r][p];
                    let vrq = v[r][q];
                    v[r][p] = c * vrp - s * vrq;
                    v[r][q] = s * vrp + c * vrq;
                }
            }
        }
    }

    let mut idx = [0usize, 1, 2];
    idx.sort_by(|&i, &j| s_mat[j][j].partial_cmp(&s_mat[i][i]).unwrap());
    let lambda2 = s_mat[idx[1]][idx[1]];
    let lambda3 = s_mat[idx[2]][idx[2]];

    // Left eigenvector of W for mode 2 is l2_i = v[i][idx[1]] * pi_b[i]^{-1/2}
    let boltzmann = |temp: f64| -> [f64; 3] {
        let mut p = [0.0; 3];
        let mut z = 0.0;
        for i in 0..3 {
            p[i] = (-e[i] / temp).exp();
            z += p[i];
        }
        for i in 0..3 {
            p[i] /= z;
        }
        p
    };
    let p_c = boltzmann(t_c);
    let p_h = boltzmann(t_h);
    let mut a2_c = 0.0;
    let mut a2_h = 0.0;
    for i in 0..3 {
        let l2_i = v[i][idx[1]] / pi_b[i].sqrt();
        a2_c += l2_i * (p_c[i] - pi_b[i]);
        a2_h += l2_i * (p_h[i] - pi_b[i]);
    }
    let abs_a2_cold = a2_c.abs();
    let abs_a2_hot = a2_h.abs();

    LuRazMpembaResult {
        lambda2,
        lambda3,
        abs_a2_hot,
        abs_a2_cold,
        mpemba_criteria_met: abs_a2_hot < abs_a2_cold && lambda2 > lambda3,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct Ahn2018QhoMixtureResult {
    pub psi0_zero: f64,
    pub e0: f64,
    pub e1: f64,
    pub l2_norm: f64,
    pub second_moment: f64,
    pub excess_kurtosis: f64,
}

/// Ahn et al. (2018, EPL 120, 38003) QHO mixed-eigenstate (`n=0,1`) return distribution.
pub fn ahn2018_qho_return_mixture(
    hbar: f64,
    omega: f64,
    alpha: f64,
    w0: f64,
    n_grid: usize,
    r_half: f64,
) -> Ahn2018QhoMixtureResult {
    let dr = (2.0 * r_half) / (n_grid as f64);
    let inv_pi_4th = std::f64::consts::PI.powf(-0.25);
    let psi0_zero = alpha.sqrt() * inv_pi_4th;
    let mut l2_norm = 0.0;
    let mut m2 = 0.0;
    let mut m4 = 0.0;
    for i in 0..n_grid {
        let r = -r_half + (i as f64) * dr;
        let x = alpha * r;
        let gauss = (-x * x).exp();
        let rho0 = (alpha / std::f64::consts::PI.sqrt()) * gauss;
        let rho1 = (2.0 * alpha / std::f64::consts::PI.sqrt()) * x * x * gauss;
        let rho = w0 * rho0 + (1.0 - w0) * rho1;
        l2_norm += rho * dr;
        m2 += r * r * rho * dr;
        m4 += r.powi(4) * rho * dr;
    }
    let excess_kurtosis = m4 / (m2 * m2) - 3.0;
    Ahn2018QhoMixtureResult {
        psi0_zero,
        e0: 0.5 * hbar * omega,
        e1: 1.5 * hbar * omega,
        l2_norm,
        second_moment: m2,
        excess_kurtosis,
    }
}

/// Standard normal CDF approximation (Abramowitz & Stegun 7.1.26, max error < 1.5e-7).
fn norm_cdf(x: f64) -> f64 {
    let sign = if x < 0.0 { -1.0 } else { 1.0 };
    let z = x.abs() / std::f64::consts::SQRT_2;
    let t = 1.0 / (1.0 + 0.3275911 * z);
    let y = 1.0
        - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t
            + 0.254829592)
            * t
            * (-z * z).exp();
    0.5 * (1.0 + sign * y)
}

/// Exact analytical Black–Scholes European call price.
pub fn bs_call_exact(s0: f64, k: f64, r: f64, sigma: f64, t: f64) -> f64 {
    let sqrt_t = t.sqrt();
    let d1 = ((s0 / k).ln() + (r + 0.5 * sigma * sigma) * t) / (sigma * sqrt_t);
    let d2 = d1 - sigma * sqrt_t;
    s0 * norm_cdf(d1) - k * (-r * t).exp() * norm_cdf(d2)
}

#[derive(Debug, Clone, PartialEq)]
pub struct BlackScholesBenchmarkResult {
    pub bs_butterfly_sig_min: f64,
    pub bs_butterfly_sig_mid: f64,
    pub bs_butterfly_sig_max: f64,
    pub uvm_butterfly_bid: f64,
    pub uvm_butterfly_ask: f64,
    pub uvm_butterfly_ms: f64,
    pub bs_parabolic_wing_l2: f64,
    pub ls_hyperbolic_wing_l2: f64,
    pub ls_bateman_spectral_wing_l2: f64,
    pub ls_parabolic_ms: f64,
    pub ls_bateman_spectral_ms: f64,
    pub bs_call_sigma20: f64,
    pub bs_call_frey_stremme_sigma25: f64,
    pub burgers_linear_max_grad: f64,
    pub burgers_nonlinear_max_grad: f64,
    pub bs_gaussian_kurtosis: f64,
    pub ahn_qho_mixed_kurtosis: f64,
    pub yoshida4_qho_gpe_ms: f64,
}

/// Comprehensive benchmark comparing all Grassmannian / PDE / QHO methods against normal Black–Scholes.
pub fn benchmark_against_black_scholes() -> BlackScholesBenchmarkResult {
    use std::time::Instant;

    // 1. Analytical BS butterfly vs UVM BSB HJB butterfly (S0=100, K=90,100,110, r=0.10, T=0.25)
    let bs_b = |sig: f64| -> f64 {
        bs_call_exact(100.0, 90.0, 0.10, sig, 0.25)
            - 2.0 * bs_call_exact(100.0, 100.0, 0.10, sig, 0.25)
            + bs_call_exact(100.0, 110.0, 0.10, sig, 0.25)
    };
    let bs_butterfly_sig_min = bs_b(0.15);
    let bs_butterfly_sig_mid = bs_b(0.20);
    let bs_butterfly_sig_max = bs_b(0.25);

    let t0 = Instant::now();
    let uvm = solve_uvm_bsb_butterfly(100.0, 90.0, 100.0, 110.0, 0.10, 0.25, 0.15, 0.25, 241, 200.0);
    let uvm_butterfly_ms = t0.elapsed().as_secs_f64() * 1e3;

    // 2. Parabolic BS PDE (tau_q=0) vs Hyperbolic Lord-Shulman vs Conformal-Bateman Spectral
    let t1 = Instant::now();
    let par = solve_lord_shulman_bs(0.0, 0.04, 0.25, 201, 2.0, 0.45);
    let ls_parabolic_ms = t1.elapsed().as_secs_f64() * 1e3;
    let ls = solve_lord_shulman_bs(0.05, 0.04, 0.25, 201, 2.0, 0.45);
    let t2 = Instant::now();
    let ls_spec = solve_lord_shulman_bateman_spectral(0.05, 0.04, 0.25, 256, 2.0, 0.45);
    let ls_bateman_spectral_ms = t2.elapsed().as_secs_f64() * 1e3;

    // 3. Linear BS call (sigma=0.20) vs Frey-Stremme (sigma_eff=0.25) & Burgers gamma feedback
    let bs_call_sigma20 = bs_call_exact(100.0, 100.0, 0.0, 0.20, 1.0);
    let fs = frey_stremme_ellipticity_check(0.20, 100.0, 0.10, 0.02);
    let bs_call_frey_stremme_sigma25 = bs_call_exact(100.0, 100.0, 0.0, fs.sigma_eff, 1.0);
    let b_lin = solve_burgers_gamma_feedback(0.0, 0.015, 0.4, 201, 2.0);
    let b_nl = solve_burgers_gamma_feedback(2.0, 0.015, 0.4, 201, 2.0);

    // 4. Gaussian BS return (w0=1.0) vs Ahn et al. (2018) QHO mixture (w0=0.4) & Yoshida4 QHO-GPE
    let ahn_gauss = ahn2018_qho_return_mixture(1.0, 1.0, 1.0, 1.0, 2001, 10.0);
    let ahn_mix = ahn2018_qho_return_mixture(1.0, 1.0, 1.0, 0.4, 2001, 10.0);
    let t3 = Instant::now();
    let _y4 = simulate_qho_gpe_yoshida4(2.0, 0.1, 1.0, 1.0, 4.0, 512, 2.0, 0.01);
    let yoshida4_qho_gpe_ms = t3.elapsed().as_secs_f64() * 1e3;

    BlackScholesBenchmarkResult {
        bs_butterfly_sig_min,
        bs_butterfly_sig_mid,
        bs_butterfly_sig_max,
        uvm_butterfly_bid: uvm.bid_price,
        uvm_butterfly_ask: uvm.ask_price,
        uvm_butterfly_ms,
        bs_parabolic_wing_l2: par.wing_l2,
        ls_hyperbolic_wing_l2: ls.wing_l2,
        ls_bateman_spectral_wing_l2: ls_spec.wing_l2,
        ls_parabolic_ms,
        ls_bateman_spectral_ms,
        bs_call_sigma20,
        bs_call_frey_stremme_sigma25,
        burgers_linear_max_grad: b_lin.max_grad,
        burgers_nonlinear_max_grad: b_nl.max_grad,
        bs_gaussian_kurtosis: ahn_gauss.excess_kurtosis,
        ahn_qho_mixed_kurtosis: ahn_mix.excess_kurtosis,
        yoshida4_qho_gpe_ms,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct DualSchubertQhoFitResult {
    pub w0_fit: f64,
    pub w2_fit: f64,
    pub alpha_fit: f64,
    pub fit_l2_err: f64,
    pub excess_kurtosis: f64,
    pub min_excited_density: f64,
    pub min_dual_schubert_density: f64,
    pub qfim_channel_sum: f64,
}

fn eval_qho_02_mixture(r_grid: &[f64], w0: f64, alpha: f64) -> (Vec<f64>, f64, f64) {
    let inv_sqrt_pi = 1.0 / std::f64::consts::PI.sqrt();
    let mut rho = Vec::with_capacity(r_grid.len());
    let mut min_exc = f64::INFINITY;
    let mut min_ds = f64::INFINITY;
    for &r in r_grid {
        let x = alpha * r;
        let g = (-x * x).exp();
        let rho0 = alpha * inv_sqrt_pi * g;
        let h2 = 4.0 * x * x - 2.0;
        let rho2 = (alpha * inv_sqrt_pi / 8.0) * h2 * h2 * g;
        let val = w0 * rho0 + (1.0 - w0) * rho2;
        min_exc = min_exc.min(rho2);
        min_ds = min_ds.min(val);
        rho.push(val);
    }
    (rho, min_exc, min_ds)
}

/// Fit a nodal-singularity-free Dual-Schubert QHO `n ∈ {0, 2}` mixture (`w0, alpha`)
/// to reference stock-return density data `(r_grid, rho_ref)`.
pub fn fit_dual_schubert_qho_return_distribution(
    r_grid: &[f64],
    rho_ref: &[f64],
) -> DualSchubertQhoFitResult {
    let dr = if r_grid.len() > 1 {
        (r_grid[r_grid.len() - 1] - r_grid[0]) / ((r_grid.len() - 1) as f64)
    } else {
        1.0
    };
    let loss_fn = |w0: f64, alpha: f64| -> f64 {
        let (rho, _, _) = eval_qho_02_mixture(r_grid, w0, alpha);
        let sq: f64 = rho
            .iter()
            .zip(rho_ref.iter())
            .map(|(&a, &b)| (a - b) * (a - b) * dr)
            .sum();
        sq.sqrt()
    };

    // Coarse 2D grid search
    let mut best_w0 = 0.7;
    let mut best_alpha = 1.0;
    let mut best_loss = f64::INFINITY;
    for iw in 1..=19 {
        let w0 = (iw as f64) * 0.05;
        for ia in 5..=25 {
            let alpha = (ia as f64) * 0.1;
            let l = loss_fn(w0, alpha);
            if l < best_loss {
                best_loss = l;
                best_w0 = w0;
                best_alpha = alpha;
            }
        }
    }

    // Coordinate-descent refinement
    let mut step_w = 0.025;
    let mut step_a = 0.05;
    for _ in 0..30 {
        for &dw in &[-step_w, step_w] {
            let nw = (best_w0 + dw).clamp(0.05, 0.99);
            let l = loss_fn(nw, best_alpha);
            if l < best_loss {
                best_loss = l;
                best_w0 = nw;
            }
        }
        for &da in &[-step_a, step_a] {
            let na = (best_alpha + da).clamp(0.2, 5.0);
            let l = loss_fn(best_w0, na);
            if l < best_loss {
                best_loss = l;
                best_alpha = na;
            }
        }
        step_w *= 0.7;
        step_a *= 0.7;
    }

    let (rho_fit, min_excited_density, min_dual_schubert_density) =
        eval_qho_02_mixture(r_grid, best_w0, best_alpha);
    let mut m2 = 0.0;
    let mut m4 = 0.0;
    for (&r, &val) in r_grid.iter().zip(rho_fit.iter()) {
        m2 += r * r * val * dr;
        m4 += r.powi(4) * val * dr;
    }
    let excess_kurtosis = m4 / (m2 * m2) - 3.0;
    // Dual-Schubert 6-channel QFIM trace proxy: 4 * alpha^2 * (1 + 2*(1 - w0))
    let qfim_channel_sum = 4.0 * best_alpha * best_alpha * (1.0 + 2.0 * (1.0 - best_w0));

    DualSchubertQhoFitResult {
        w0_fit: best_w0,
        w2_fit: 1.0 - best_w0,
        alpha_fit: best_alpha,
        fit_l2_err: best_loss,
        excess_kurtosis,
        min_excited_density,
        min_dual_schubert_density,
        qfim_channel_sum,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct GddfVsLordShulmanFluxAudit {
    pub ls_max_flux_ratio: f64,
    pub gddf_max_flux_ratio: f64,
    pub min_plucker_channel_product: f64,
    pub ls_exceeds_ballistic_ceiling: bool,
    pub gddf_respects_ceiling: bool,
}

/// Compare unbounded linear Lord–Shulman flux ratio `j_LS = q / q_max` against
/// G-DDF-TEM Plücker-flux-limited `j_G-DDF = tanh(j_LS)` (`1 - j_q^2 > 0`).
pub fn gddf_tem_vs_lord_shulman_flux_audit(shock_amplitude: f64) -> GddfVsLordShulmanFluxAudit {
    let ls_max = shock_amplitude.abs();
    let gddf_max = ls_max.tanh();
    let min_prod = 1.0 - gddf_max * gddf_max;
    GddfVsLordShulmanFluxAudit {
        ls_max_flux_ratio: ls_max,
        gddf_max_flux_ratio: gddf_max,
        min_plucker_channel_product: min_prod,
        ls_exceeds_ballistic_ceiling: ls_max >= 1.0,
        gddf_respects_ceiling: gddf_max < 1.0 && min_prod > 0.0,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct GddfTemPdeResult {
    pub ls_max_flux_ratio: f64,
    pub gddf_max_flux_ratio: f64,
    pub min_plucker_product: f64,
    pub gddf_wing_l2: f64,
}

/// Full 1D G-DDF-TEM Plücker-flux-limited PDE solver:
/// `∂ₜ u = -∂ₓ q`, `τ_q ∂ₜ q + q = -D * (1 - (q/q_max)^2)_+ * ∂ₓ u`
/// compared against unbounded linear Lord–Shulman under an extreme price/heat shock.
pub fn solve_gddf_tem_plucker_market_pde(
    tau_q: f64,
    d: f64,
    q_max: f64,
    shock_amp: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> GddfTemPdeResult {
    let dx = (2.0 * l_half) / ((nx - 1) as f64);
    let x: Vec<f64> = (0..nx).map(|i| -l_half + (i as f64) * dx).collect();
    let c = (d / tau_q).sqrt();
    let dt_raw = 0.25 * dx / c;
    let nt = (t_horizon / dt_raw).ceil().max(1.0) as usize;
    let dt = t_horizon / (nt as f64);

    let init_u: Vec<f64> = x
        .iter()
        .map(|&xi| shock_amp * (-xi * xi / (2.0 * 0.06 * 0.06)).exp())
        .collect();

    let run_system = |flux_limited: bool| -> (Vec<f64>, f64, f64) {
        let mut u = init_u.clone();
        let mut q = vec![0.0; nx];
        let mut max_ratio = 0.0_f64;
        let mut min_prod = 1.0_f64;

        for _ in 0..nt {
            let mut u_next = u.clone();
            let mut q_next = q.clone();
            for i in 1..(nx - 1) {
                let dq_dx = (q[i + 1] - q[i - 1]) / (2.0 * dx);
                u_next[i] = u[i] - dt * dq_dx;

                let du_dx = (u[i + 1] - u[i - 1]) / (2.0 * dx);
                let jq = q[i] / q_max;
                let plucker_fac = if flux_limited {
                    (1.0 - jq * jq).max(0.0)
                } else {
                    1.0
                };
                let rhs_q = (-q[i] - d * plucker_fac * du_dx) / tau_q;
                q_next[i] = q[i] + dt * rhs_q;
                if flux_limited && q_next[i].abs() >= 0.999 * q_max {
                    q_next[i] = q_next[i].signum() * 0.999 * q_max;
                }
                let r = q_next[i].abs() / q_max;
                max_ratio = max_ratio.max(r);
                min_prod = min_prod.min(1.0 - r * r);
            }
            u_next[0] = 0.0;
            u_next[nx - 1] = 0.0;
            q_next[0] = 0.0;
            q_next[nx - 1] = 0.0;
            u = u_next;
            q = q_next;
        }
        (u, max_ratio, min_prod)
    };

    let (_, ls_max_flux_ratio, _) = run_system(false);
    let (u_gddf, gddf_max_flux_ratio, min_plucker_product) = run_system(true);
    let wing_sq: f64 = x
        .iter()
        .zip(u_gddf.iter())
        .filter(|(xi, _)| xi.abs() > 0.45)
        .map(|(_, &ui)| ui * ui)
        .sum();

    GddfTemPdeResult {
        ls_max_flux_ratio,
        gddf_max_flux_ratio,
        min_plucker_product,
        gddf_wing_l2: wing_sq.sqrt(),
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct GShpOsidMarketRecovery {
    pub tau_q_est: f64,
    pub d_est: f64,
    pub tau_q_rel_err: f64,
    pub d_rel_err: f64,
}

/// One-Shot System Identification (`G-SHP-OSID`) via weak-form Petrov–Galerkin test
/// functions `φ_m(x,t) = sin(m π (x + L) / (2L)) * sin²(π t / T)` on the hyperbolic
/// Lord–Shulman Black–Scholes PDE `τ_q u_tt + u_t - D u_xx = 0`.
pub fn g_shp_osid_market_pde_recovery(
    tau_q_true: f64,
    d_true: f64,
    t_horizon: f64,
    nx: usize,
    l_half: f64,
) -> GShpOsidMarketRecovery {
    let dx = (2.0 * l_half) / ((nx - 1) as f64);
    let x: Vec<f64> = (0..nx).map(|i| -l_half + (i as f64) * dx).collect();
    let c = (d_true / tau_q_true).sqrt();
    let dt_raw = (0.35 * dx / c).min(0.35 * dx * dx / d_true);
    let nt = (t_horizon / dt_raw).ceil().max(4.0) as usize;
    let dt = t_horizon / (nt as f64);

    let mut u_prev: Vec<f64> = x
        .iter()
        .map(|&xi| (-xi * xi / (2.0 * 0.12 * 0.12)).exp())
        .collect();
    u_prev[0] = 0.0;
    u_prev[nx - 1] = 0.0;

    let lap = |arr: &[f64]| -> Vec<f64> {
        let mut out = vec![0.0; nx];
        for i in 1..(nx - 1) {
            out[i] = (arr[i + 1] - 2.0 * arr[i] + arr[i - 1]) / (dx * dx);
        }
        out
    };

    let xx0 = lap(&u_prev);
    let mut u_curr: Vec<f64> = (0..nx)
        .map(|i| u_prev[i] + 0.5 * dt * dt * (d_true / tau_q_true) * xx0[i])
        .collect();
    u_curr[0] = 0.0;
    u_curr[nx - 1] = 0.0;

    let a_c = tau_q_true / (dt * dt) + 1.0 / (2.0 * dt);
    let b_c = 2.0 * tau_q_true / (dt * dt);
    let g_c = tau_q_true / (dt * dt) - 1.0 / (2.0 * dt);

    // Accumulate 4 weak-form equations across odd underdamped/transitional (spatial_m, temporal_n) modes
    let modes = [(7usize, 1usize), (13, 1), (19, 1), (13, 2)];
    let mut mat_m = [[0.0_f64; 2]; 4];
    let mut rhs_v = [0.0_f64; 4];

    let two_l = 2.0 * l_half;
    let pi = std::f64::consts::PI;

    let mut accum_step = |step_idx: usize, u_slice: &[f64]| {
        let t = (step_idx as f64) * dt;
        for (mi, &(m, nt_mode)) in modes.iter().enumerate() {
            let omega_t = (nt_mode as f64) * pi / t_horizon;
            let s_t = (omega_t * t).sin();
            let c_t = (omega_t * t).cos();
            let temporal = s_t * s_t * s_t;
            let temporal_t = 3.0 * omega_t * s_t * s_t * c_t;
            let temporal_tt = 3.0 * omega_t * omega_t * (2.0 * s_t * c_t * c_t - s_t * s_t * s_t);

            let km = (m as f64) * pi / two_l;
            let mut int_utt = 0.0;
            let mut int_uxx = 0.0;
            let mut int_ut = 0.0;
            for (i, &ui) in u_slice.iter().enumerate() {
                let sx = (km * (x[i] + l_half)).sin();
                let w = ui * sx * dx * dt;
                int_utt += w * temporal_tt;
                int_uxx += w * (-km * km) * temporal;
                int_ut += w * temporal_t;
            }
            mat_m[mi][0] += int_utt;
            mat_m[mi][1] += -int_uxx;
            rhs_v[mi] += int_ut;
        }
    };

    accum_step(0, &u_prev);
    accum_step(1, &u_curr);

    for step in 2..=nt {
        let u_xx = lap(&u_curr);
        let mut u_next = vec![0.0; nx];
        for i in 1..(nx - 1) {
            u_next[i] = (b_c * u_curr[i] - g_c * u_prev[i] + d_true * u_xx[i]) / a_c;
        }
        accum_step(step, &u_next);
        u_prev = u_curr;
        u_curr = u_next;
    }

    // Solve 4x2 normal equations (M^T M) theta = M^T rhs
    let mut ata = [[0.0_f64; 2]; 2];
    let mut atb = [0.0_f64; 2];
    for mi in 0..4 {
        ata[0][0] += mat_m[mi][0] * mat_m[mi][0];
        ata[0][1] += mat_m[mi][0] * mat_m[mi][1];
        ata[1][0] += mat_m[mi][1] * mat_m[mi][0];
        ata[1][1] += mat_m[mi][1] * mat_m[mi][1];
        atb[0] += mat_m[mi][0] * rhs_v[mi];
        atb[1] += mat_m[mi][1] * rhs_v[mi];
    }
    let det = ata[0][0] * ata[1][1] - ata[0][1] * ata[1][0];
    let tau_q_est = (ata[1][1] * atb[0] - ata[0][1] * atb[1]) / det;
    let d_est = (-ata[1][0] * atb[0] + ata[0][0] * atb[1]) / det;

    GShpOsidMarketRecovery {
        tau_q_est,
        d_est,
        tau_q_rel_err: (tau_q_est - tau_q_true).abs() / tau_q_true,
        d_rel_err: (d_est - d_true).abs() / d_true,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct AmericanPutUvmResult {
    pub bid_price: f64,
    pub ask_price: f64,
    pub constant_vol_price: f64,
    pub intrinsic_value: f64,
}

/// Rannacher-smoothed Crank–Nicolson American Put UVM solver with early-exercise projection.
#[allow(clippy::too_many_arguments)]
pub fn solve_american_put_uvm_cn(
    s0: f64,
    k_strike: f64,
    r: f64,
    t_horizon: f64,
    sigma_min: f64,
    sigma_max: f64,
    ns: usize,
    nt: usize,
    s_max: f64,
) -> AmericanPutUvmResult {
    let ds = s_max / ((ns - 1) as f64);
    let s: Vec<f64> = (0..ns).map(|i| (i as f64) * ds).collect();
    let payoff: Vec<f64> = s.iter().map(|&si| (k_strike - si).max(0.0)).collect();
    let dt = t_horizon / (nt as f64);
    let m = ns - 2;

    let run_am = |mode: i8| -> f64 {
        let mut v = payoff.clone();
        let sigma_mid = 0.5 * (sigma_min + sigma_max);
        let mut a_diag = vec![0.0; m];
        let mut b_diag = vec![0.0; m];
        let mut c_diag = vec![0.0; m];
        let mut rhs = vec![0.0; m];

        let mut step_schedule = Vec::with_capacity(nt + 2);
        for _ in 0..4 {
            step_schedule.push((0.5 * dt, 1.0_f64));
        }
        for _ in 2..nt {
            step_schedule.push((dt, 0.5_f64));
        }

        for &(h_dt, theta) in &step_schedule {
            for k in 0..m {
                let i = k + 1;
                let si = s[i];
                let gamma = (v[i + 1] - 2.0 * v[i] + v[i - 1]) / (ds * ds);
                let sig = match mode {
                    -1 => if gamma >= 0.0 { sigma_min } else { sigma_max },
                    1 => if gamma >= 0.0 { sigma_max } else { sigma_min },
                    _ => sigma_mid,
                };
                let alpha = 0.5 * sig * sig * si * si / (ds * ds);
                let beta = r * si / (2.0 * ds);
                let l_sub = alpha - beta;
                let l_main = -2.0 * alpha - r;
                let l_sup = alpha + beta;

                a_diag[k] = -theta * h_dt * l_sub;
                b_diag[k] = 1.0 - theta * h_dt * l_main;
                c_diag[k] = -theta * h_dt * l_sup;

                let omt = 1.0 - theta;
                rhs[k] = omt * h_dt * l_sub * v[i - 1]
                    + (1.0 + omt * h_dt * l_main) * v[i]
                    + omt * h_dt * l_sup * v[i + 1];
                if k == 0 {
                    rhs[k] += theta * h_dt * l_sub * k_strike;
                }
            }

            for k in 1..m {
                let factor = a_diag[k] / b_diag[k - 1];
                b_diag[k] -= factor * c_diag[k - 1];
                rhs[k] -= factor * rhs[k - 1];
            }
            v[ns - 2] = (rhs[m - 1] / b_diag[m - 1]).max(payoff[ns - 2]);
            for k in (0..(m - 1)).rev() {
                let val = (rhs[k] - c_diag[k] * v[k + 2]) / b_diag[k];
                v[k + 1] = val.max(payoff[k + 1]);
            }
            v[0] = k_strike;
            v[ns - 1] = 0.0;
        }
        let idx = ((s0 / ds).round() as usize).min(ns - 1);
        v[idx]
    };

    AmericanPutUvmResult {
        bid_price: run_am(-1),
        ask_price: run_am(1),
        constant_vol_price: run_am(0),
        intrinsic_value: (k_strike - s0).max(0.0),
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct Uvm2dSpreadResult {
    pub bid_price: f64,
    pub ask_price: f64,
    pub mid_corr_price: f64,
}

/// 2D Uncertain-Correlation Black–Scholes–Barenblatt HJB PDE for a spread option
/// `max(S1 - S2 - K, 0)` with `ρ ∈ [rho_min, rho_max]`.
#[allow(clippy::too_many_arguments)]
pub fn solve_uvm_2d_spread_option(
    s1_0: f64,
    s2_0: f64,
    k_strike: f64,
    r: f64,
    t_horizon: f64,
    sigma1: f64,
    sigma2: f64,
    rho_min: f64,
    rho_max: f64,
    n_grid: usize,
    s_max: f64,
) -> Uvm2dSpreadResult {
    let ds = s_max / ((n_grid - 1) as f64);
    let dt_max = 0.20 * ds * ds / ((sigma1 * sigma1 + sigma2 * sigma2) * s_max * s_max);
    let nt = (t_horizon / dt_max).ceil().max(1.0) as usize;
    let dt = t_horizon / (nt as f64);

    let mut init_v = vec![0.0; n_grid * n_grid];
    for i in 0..n_grid {
        let s1 = (i as f64) * ds;
        for j in 0..n_grid {
            let s2 = (j as f64) * ds;
            init_v[i * n_grid + j] = (s1 - s2 - k_strike).max(0.0);
        }
    }

    let run_2d = |mode: i8| -> f64 {
        let mut v = init_v.clone();
        let mut v_next = vec![0.0; n_grid * n_grid];
        let rho_mid = 0.5 * (rho_min + rho_max);
        for step in 0..nt {
            let tau = (step as f64) * dt;
            let disc_k = k_strike * (-r * tau).exp();
            v_next.copy_from_slice(&v);
            for i in 1..(n_grid - 1) {
                let s1 = (i as f64) * ds;
                for j in 1..(n_grid - 1) {
                    let s2 = (j as f64) * ds;
                    let idx = i * n_grid + j;
                    let d1 = (v[(i + 1) * n_grid + j] - v[(i - 1) * n_grid + j]) / (2.0 * ds);
                    let d2 = (v[i * n_grid + (j + 1)] - v[i * n_grid + (j - 1)]) / (2.0 * ds);
                    let g11 = (v[(i + 1) * n_grid + j] - 2.0 * v[idx] + v[(i - 1) * n_grid + j]) / (ds * ds);
                    let g22 = (v[i * n_grid + (j + 1)] - 2.0 * v[idx] + v[i * n_grid + (j - 1)]) / (ds * ds);
                    let g12 = (v[(i + 1) * n_grid + (j + 1)] - v[(i + 1) * n_grid + (j - 1)]
                        - v[(i - 1) * n_grid + (j + 1)] + v[(i - 1) * n_grid + (j - 1)])
                        / (4.0 * ds * ds);
                    let rho = match mode {
                        -1 => if g12 >= 0.0 { rho_min } else { rho_max },
                        1 => if g12 >= 0.0 { rho_max } else { rho_min },
                        _ => rho_mid,
                    };
                    let rhs = 0.5 * sigma1 * sigma1 * s1 * s1 * g11
                        + 0.5 * sigma2 * sigma2 * s2 * s2 * g22
                        + rho * sigma1 * sigma2 * s1 * s2 * g12
                        + r * s1 * d1
                        + r * s2 * d2
                        - r * v[idx];
                    v_next[idx] = v[idx] + dt * rhs;
                }
            }
            // Linear far-field / boundary conditions
            for i in 0..n_grid {
                let s1 = (i as f64) * ds;
                v_next[i * n_grid] = (s1 - disc_k).max(0.0);
                v_next[i * n_grid + (n_grid - 1)] = (s1 - s_max - disc_k).max(0.0);
            }
            for j in 0..n_grid {
                v_next[j] = 0.0;
                v_next[(n_grid - 1) * n_grid + j] = (s_max - (j as f64) * ds - disc_k).max(0.0);
            }
            v.copy_from_slice(&v_next);
        }
        let i0 = ((s1_0 / ds).round() as usize).min(n_grid - 1);
        let j0 = ((s2_0 / ds).round() as usize).min(n_grid - 1);
        v[i0 * n_grid + j0]
    };

    Uvm2dSpreadResult {
        bid_price: run_2d(-1),
        ask_price: run_2d(1),
        mid_corr_price: run_2d(0),
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct QhoSmileResult {
    pub strikes: Vec<f64>,
    pub call_prices: Vec<f64>,
    pub implied_vols: Vec<f64>,
}

/// Risk-neutralized Dual-Schubert QHO (`n ∈ {0, 2}`) option pricer and BS implied-volatility smile.
pub fn qho_implied_vol_smile(
    s0: f64,
    r_rate: f64,
    t_horizon: f64,
    w0: f64,
    alpha: f64,
    strikes: &[f64],
) -> QhoSmileResult {
    let n_pts = 1001usize;
    let r_half = 5.0_f64 / alpha.max(0.2);
    let dr = (2.0 * r_half) / ((n_pts - 1) as f64);
    let r_grid: Vec<f64> = (0..n_pts).map(|i| -r_half + (i as f64) * dr).collect();
    let (mut rho, _, _) = eval_qho_02_mixture(&r_grid, w0, alpha);
    let norm: f64 = rho.iter().sum::<f64>() * dr;
    for val in &mut rho {
        *val /= norm;
    }

    // Martingale shift mu0 so E[exp(r + mu0)] = exp(r_rate * T)
    let exp_mean: f64 = r_grid
        .iter()
        .zip(rho.iter())
        .map(|(&ri, &pi)| ri.exp() * pi * dr)
        .sum();
    let mu0 = r_rate * t_horizon - exp_mean.ln();
    let disc = (-r_rate * t_horizon).exp();

    let mut call_prices = Vec::with_capacity(strikes.len());
    let mut implied_vols = Vec::with_capacity(strikes.len());
    for &k in strikes {
        let price: f64 = r_grid
            .iter()
            .zip(rho.iter())
            .map(|(&ri, &pi)| disc * (s0 * (ri + mu0).exp() - k).max(0.0) * pi * dr)
            .sum();
        call_prices.push(price);

        // Bisection for BS implied volatility
        let mut lo = 0.01_f64;
        let mut hi = 3.0_f64;
        for _ in 0..60 {
            let mid = 0.5 * (lo + hi);
            let c_mid = bs_call_exact(s0, k, r_rate, mid, t_horizon);
            if c_mid < price {
                lo = mid;
            } else {
                hi = mid;
            }
        }
        implied_vols.push(0.5 * (lo + hi));
    }

    QhoSmileResult {
        strikes: strikes.to_vec(),
        call_prices,
        implied_vols,
    }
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
    fn test_option_plucker_call_spread_interior() {
        let res = option_plucker_zero_sum_2x2([2.0, 8.0, 6.0, 1.0]);
        assert!(res.is_interior);
        assert!((res.p[0] - 5.0 / 11.0).abs() < 1e-12);
        assert!((res.p[1] - 6.0 / 11.0).abs() < 1e-12);
        assert!((res.q[0] - 7.0 / 11.0).abs() < 1e-12);
        assert!((res.q[1] - 4.0 / 11.0).abs() < 1e-12);
        assert!((res.value - 46.0 / 11.0).abs() < 1e-12);
    }

    #[test]
    fn test_lord_shulman_bs_suppresses_wing_tail() {
        let parabolic = solve_lord_shulman_bs(0.0, 0.04, 0.25, 201, 2.0, 0.45);
        let ls = solve_lord_shulman_bs(0.05, 0.04, 0.25, 201, 2.0, 0.45);
        assert!(ls.wing_l2 < parabolic.wing_l2 * 0.5);
    }

    #[test]
    fn test_burgers_gamma_feedback_steepens_gradient() {
        let lin = solve_burgers_gamma_feedback(0.0, 0.015, 0.4, 201, 2.0);
        let nonlin = solve_burgers_gamma_feedback(2.0, 0.015, 0.4, 201, 2.0);
        assert!(nonlin.max_grad > lin.max_grad);
    }

    #[test]
    fn test_landau_mpemba_high_stress_beats_mild() {
        let (t_mild, _) = landau_mpemba_relax(-0.35, 1.0, 0.25, 1.0, 0.01, 600, 1.107, 0.02);
        let (t_shock, _) = landau_mpemba_relax(2.20, 1.0, 0.25, 1.0, 0.01, 600, 1.107, 0.02);
        assert!(t_shock < t_mild);
    }

    #[test]
    fn test_qho_gpe_market_channels() {
        let res_rep = simulate_qho_gpe_market(2.0, 0.1, 1.0, 1.0, 4.0, 512, 2.0, 0.005);
        let res_att = simulate_qho_gpe_market(-1.5, 0.1, 1.0, 1.0, 4.0, 512, 2.0, 0.005);
        assert!(res_att.peak_rho > res_rep.peak_rho);
        assert!(res_rep.e_hydro >= 0.0);
        assert!(res_rep.e_fisher >= 0.0);
        assert!(res_rep.e_impact > 0.0);
        assert!(res_att.e_impact < 0.0);
    }

    #[test]
    fn test_coupled_lord_shulman_and_ico_crossing() {
        let coupled = solve_coupled_lord_shulman(0.04, 0.16, 0.02, 0.04, 0.01, 0.014, 0.20, 201, 2.0).unwrap();
        assert!(coupled.c_plus > coupled.c_minus);
        assert!(coupled.max_leak_sigma > 0.0);

        let definite = ico_lord_shulman_and_nash(1.0, 0.0, 0.04, 0.16, 0.04, 0.02, 0.04, 0.01, 0.016, 1.6, 0.5);
        assert!(definite.hyperbolic);
        assert!(definite.interior_gr_pos);

        let ico_pos = ico_lord_shulman_and_nash(0.5, 0.6, 0.04, 0.16, 0.04, 0.02, 0.04, 0.01, 0.016, 1.6, 0.5);
        assert!(ico_pos.p1_minor < 0.0);
        assert!(!ico_pos.interior_gr_pos);
    }

    #[test]
    fn test_nonlinear_sato_and_conformal_bateman_pdes() {
        let ch = cole_hopf_burgers_multi_shock(&[1.0, 2.5, 0.8], &[-1.5, 0.5, 2.5], 2.0, 0.015, 0.4, 201, 2.0);
        assert!(ch.tau_min > 0.0);
        assert!(ch.max_grad > 0.0);

        let y4 = simulate_qho_gpe_yoshida4(2.0, 0.1, 1.0, 1.0, 4.0, 512, 2.0, 0.01);
        assert!((y4.l2_norm - 1.0).abs() < 1e-10);
        assert!(y4.e_hydro >= 0.0 && y4.e_fisher >= 0.0 && y4.e_impact > 0.0);

        let ls_spec = solve_lord_shulman_bateman_spectral(0.05, 0.04, 0.25, 256, 2.0, 0.45);
        assert!(ls_spec.underdamped_modes > 0);
        assert!(ls_spec.wing_l2 < 0.05);
        assert!(ls_spec.l2_norm > 0.0);

        let akns = akns_nls_bright_soliton(1.5, 0.5, 0.3, 1024, 12.0);
        assert!((akns.l2_norm - 4.0 * 1.5).abs() < 1e-6);
        assert!((akns.peak_rho - 2.0 * 1.5 * 1.5).abs() < 1e-3);
    }

    #[test]
    fn test_literature_check_figures_uvm_frey_lu_raz_ahn() {
        // Pooley-Forsyth-Vetzal (2003) / Le Floc'h (2021) butterfly worst-long ~ 2.29769
        let bsb = solve_uvm_bsb_butterfly(100.0, 90.0, 100.0, 110.0, 0.10, 0.25, 0.15, 0.25, 241, 200.0);
        assert!(bsb.bid_price <= bsb.constant_vol_price);
        assert!(bsb.constant_vol_price <= bsb.ask_price);
        assert!((bsb.bid_price - 2.29769).abs() < 0.05, "bid={}", bsb.bid_price);

        // Frey-Stremme (1997) / Cruz-Sevcovic (2019)
        let fs = frey_stremme_ellipticity_check(0.2, 100.0, 0.1, 0.02);
        assert!((fs.rho_s_gamma - 0.2).abs() < 1e-12);
        assert!((fs.sigma_eff - 0.25).abs() < 1e-12);
        assert!(fs.is_elliptic);
        let fs_bad = frey_stremme_ellipticity_check(0.2, 100.0, 0.1, -0.15);
        assert!(!fs_bad.is_elliptic);
        assert!(fs_bad.f_prime < 0.0);

        // Lu & Raz (2017) 3-state Arrhenius Mpemba
        let lr = lu_raz_2017_mpemba_check(0.1, 0.42, 1.3);
        assert!(lr.mpemba_criteria_met);

        // Ahn et al. (2018, EPL 120, 38003) QHO ground state & mixture
        let ahn = ahn2018_qho_return_mixture(1.0, 1.0, 1.0, 1.0, 2001, 10.0);
        assert!((ahn.psi0_zero - std::f64::consts::PI.powf(-0.25)).abs() < 1e-12);
        assert!((ahn.e0 - 0.5).abs() < 1e-12);
        assert!((ahn.l2_norm - 1.0).abs() < 1e-6);
        assert!((ahn.second_moment - 0.5).abs() < 1e-6);
        assert!(ahn.excess_kurtosis.abs() < 1e-6);
    }

    #[test]
    fn test_benchmark_against_black_scholes() {
        let bm = benchmark_against_black_scholes();
        assert!(bm.uvm_butterfly_bid < bm.bs_butterfly_sig_max);
        assert!(bm.bs_butterfly_sig_min < bm.uvm_butterfly_ask);
        assert!(bm.ls_hyperbolic_wing_l2 < bm.bs_parabolic_wing_l2);
        assert!(bm.bs_call_frey_stremme_sigma25 > bm.bs_call_sigma20);
        assert!(bm.burgers_nonlinear_max_grad > bm.burgers_linear_max_grad);
    }

    #[test]
    fn test_dual_schubert_qho_fit_and_gddf_flux_audit() {
        // Generate Ahn et al. (2018) leptokurtic n in {0, 2} reference data (w0=0.88, alpha=1.15)
        let n = 401usize;
        let r_half = 5.0_f64;
        let dr = (2.0 * r_half) / ((n - 1) as f64);
        let r_grid: Vec<f64> = (0..n).map(|i| -r_half + (i as f64) * dr).collect();
        let (rho_ref, _, _) = eval_qho_02_mixture(&r_grid, 0.88, 1.15);
        let fit = fit_dual_schubert_qho_return_distribution(&r_grid, &rho_ref);
        assert!(fit.fit_l2_err < 1e-3, "fit_l2_err={}", fit.fit_l2_err);
        assert!(fit.excess_kurtosis > 0.0, "kurt={}", fit.excess_kurtosis);
        assert!(fit.min_excited_density < 1e-3);
        assert!(fit.min_dual_schubert_density > 0.0);

        let flux = gddf_tem_vs_lord_shulman_flux_audit(1.8);
        assert!(flux.ls_exceeds_ballistic_ceiling);
        assert!(flux.gddf_respects_ceiling);

        let gddf_pde = solve_gddf_tem_plucker_market_pde(0.05, 0.04, 0.4, 2.0, 0.15, 201, 2.0);
        assert!(gddf_pde.ls_max_flux_ratio > 1.0);
        assert!(gddf_pde.gddf_max_flux_ratio < 1.0);
        assert!(gddf_pde.min_plucker_product > 0.0);

        let osid = g_shp_osid_market_pde_recovery(0.05, 0.04, 0.30, 161, 2.0);
        assert!(osid.tau_q_rel_err < 0.05, "tau_q_rel_err={}", osid.tau_q_rel_err);
        assert!(osid.d_rel_err < 0.02, "d_rel_err={}", osid.d_rel_err);

        // Phase B: Crank-Nicolson UVM BSB grid-refinement convergence toward 2.29769
        let cn_481 = solve_uvm_bsb_butterfly_cn(100.0, 90.0, 100.0, 110.0, 0.10, 0.25, 0.15, 0.25, 481, 200, 200.0);
        assert!(cn_481.bid_price <= cn_481.constant_vol_price);
        assert!(cn_481.constant_vol_price <= cn_481.ask_price);
        assert!((cn_481.bid_price - 2.29769).abs() < 0.015, "cn_481.bid={}", cn_481.bid_price);
    }

    #[test]
    fn test_american_put_2d_spread_and_qho_smile() {
        let am = solve_american_put_uvm_cn(100.0, 100.0, 0.05, 0.5, 0.15, 0.30, 201, 100, 200.0);
        assert!(am.intrinsic_value <= am.bid_price);
        assert!(am.bid_price <= am.constant_vol_price);
        assert!(am.constant_vol_price <= am.ask_price);

        let sp2d = solve_uvm_2d_spread_option(100.0, 100.0, 0.0, 0.04, 0.25, 0.20, 0.25, -0.5, 0.5, 31, 200.0);
        assert!(sp2d.bid_price <= sp2d.mid_corr_price);
        assert!(sp2d.mid_corr_price <= sp2d.ask_price);

        let smile = qho_implied_vol_smile(100.0, 0.04, 0.25, 0.85, 4.0, &[85.0, 100.0, 115.0]);
        assert!(smile.implied_vols[0] > smile.implied_vols[1], "left wing smile missing");
        assert!(smile.implied_vols[2] > smile.implied_vols[1], "right wing smile missing");
    }
}
