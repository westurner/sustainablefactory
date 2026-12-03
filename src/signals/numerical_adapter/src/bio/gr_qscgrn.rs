//! `BIO-QCI-07` & `BIO-QCI-08` Native Rust/PyO3 Port:
//! `GrQscGRN` (Grassmannian Quantum-Causal Single-Cell GRN) and
//! `EpigeneticGrQscGRN` (Boltzmann -> Hill -> Lüders–Jeffrey CpG methylation bridge).
//!
//! Computes exact `O(n^2 k)` Grassmannian subspace embedding `W in Gr_R(k, n)` via
//! covariance eigendecomposition (exact Jacobi for `n <= 64`, block Rayleigh–Ritz
//! subspace iteration for `n > 64`), `QCI-OSID` one-shot directed `c-Ry` initialization,
//! and 25-step QFIM (`4 * g^FS`) natural-gradient refinement.

use crate::bio::c64::{invert_real_matrix, jacobi_symmetric_eigen};
use std::collections::HashMap;
use std::fs::File;
use std::io::{BufRead, BufReader};
use std::path::Path;

#[cfg(feature = "python")]
use pyo3::prelude::*;

/// Gas constant in `kcal / (mol * K)`.
pub const R_KCAL_MOL_K: f64 = 1.987_204_258_640_83e-3;

/// Converts `QCI-GXC` binding free-energy shift `ddg_kcal_mol` (`kcal/mol`) into:
/// `(kd_ratio = Kd(5mC)/Kd(C), occupancy_ratio = f_occ(5mC)/f_occ(C))`.
pub fn ddg_to_occupancy_ratio(
    ddg_kcal_mol: f64,
    tf_conc_ratio: f64,
    hill_n: f64,
    temp_k: f64,
) -> (f64, f64) {
    let kd_ratio = (ddg_kcal_mol / (R_KCAL_MOL_K * temp_k)).exp();
    let c_n = tf_conc_ratio.powf(hill_n);
    let occ_ratio = (1.0 + c_n) / (kd_ratio.powf(hill_n) + c_n);
    (kd_ratio, occ_ratio)
}

/// Orthonormalizes `k` rows of length `n` in-place via twice-iterated Modified Gram–Schmidt
/// so that `||W W^T - I_k||_F < 1e-14`.
pub fn orthonormalize_rows(w: &mut [Vec<f64>]) {
    let k = w.len();
    if k == 0 {
        return;
    }
    let n = w[0].len();
    for i in 0..k {
        for _pass in 0..2 {
            for j in 0..i {
                let mut dot = 0.0;
                for c in 0..n {
                    dot += w[i][c] * w[j][c];
                }
                for c in 0..n {
                    let prev = w[j][c];
                    w[i][c] -= dot * prev;
                }
            }
        }
        let norm: f64 = w[i].iter().map(|v| v * v).sum::<f64>().sqrt();
        if norm > 1e-15 {
            for v in &mut w[i] {
                *v /= norm;
            }
        } else {
            // Fallback canonical unit vector orthogonal to previous rows
            for c in 0..n {
                w[i][c] = if c == (i % n) { 1.0 } else { 0.0 };
            }
            for j in 0..i {
                let mut dot = 0.0;
                for c in 0..n {
                    dot += w[i][c] * w[j][c];
                }
                for c in 0..n {
                    let prev = w[j][c];
                    w[i][c] -= dot * prev;
                }
            }
            let n2: f64 = w[i].iter().map(|v| v * v).sum::<f64>().sqrt().max(1e-15);
            for v in &mut w[i] {
                *v /= n2;
            }
        }
    }
}

/// Computes `||W W^T - I_k||_F` for a `k x n` row-major Stiefel frame.
pub fn stiefel_frobenius_error(w: &[Vec<f64>]) -> f64 {
    let k = w.len();
    if k == 0 {
        return 0.0;
    }
    let n = w[0].len();
    let mut err_sq = 0.0;
    for i in 0..k {
        for j in 0..k {
            let mut dot = 0.0;
            for c in 0..n {
                dot += w[i][c] * w[j][c];
            }
            let target = if i == j { 1.0 } else { 0.0 };
            let d = dot - target;
            err_sq += d * d;
        }
    }
    err_sq.sqrt()
}

/// Computes the top-`k` orthonormal eigenvectors of a symmetric `n x n` matrix `cov`.
/// Uses exact Jacobi for `n <= 64`, and deterministic block Rayleigh–Ritz subspace
/// iteration (`O(n^2 k)`) for `n > 64`.
fn top_k_symmetric_eigenvectors(n: usize, cov: &[f64], k: usize) -> Vec<Vec<f64>> {
    let k = k.min(n);
    if k == 0 {
        return Vec::new();
    }
    if n <= 64 {
        let (evals, evecs) = jacobi_symmetric_eigen(n, cov);
        let mut order: Vec<usize> = (0..n).collect();
        order.sort_by(|&a, &b| {
            evals[b]
                .partial_cmp(&evals[a])
                .unwrap_or(std::cmp::Ordering::Equal)
        });
        let mut w: Vec<Vec<f64>> = order.into_iter().take(k).map(|idx| evecs[idx].clone()).collect();
        orthonormalize_rows(&mut w);
        return w;
    }

    // Block subspace iteration with oversampling `p = min(n, k + 8)`
    let p = (k + 8).min(n);
    let mut q: Vec<Vec<f64>> = Vec::with_capacity(p);
    let mut state: u64 = 0x5EED_CAFE_BAAD_F00D;
    for r in 0..p {
        let mut row = vec![0.0; n];
        for c in 0..n {
            // Deterministic SplitMix64 PRNG in [-1, 1]
            state = state.wrapping_add(0x9E37_79B9_7F4A_7C15);
            let mut z = state;
            z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
            z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
            z ^= z >> 31;
            let u = (z as f64) / (u64::MAX as f64) * 2.0 - 1.0;
            row[c] = u + if c == r { 0.5 } else { 0.0 };
        }
        q.push(row);
    }
    orthonormalize_rows(&mut q);

    // 10 block power iterations: Y = Q * cov, Q = orth(Y)
    let mut y = vec![vec![0.0; n]; p];
    for _iter in 0..10 {
        for r in 0..p {
            let qr = &q[r];
            let yr = &mut y[r];
            for col in 0..n {
                let mut sum = 0.0;
                let row_off = col * n;
                for j in 0..n {
                    sum += cov[row_off + j] * qr[j];
                }
                yr[col] = sum;
            }
        }
        q.clone_from(&y);
        orthonormalize_rows(&mut q);
    }

    // Rayleigh–Ritz projection: B = Q * cov * Q^T (p x p)
    let mut cq = vec![vec![0.0; n]; p];
    for r in 0..p {
        for col in 0..n {
            let mut sum = 0.0;
            let row_off = col * n;
            for j in 0..n {
                sum += cov[row_off + j] * q[r][j];
            }
            cq[r][col] = sum;
        }
    }
    let mut b_mat = vec![0.0; p * p];
    for i in 0..p {
        for j in i..p {
            let mut dot = 0.0;
            for c in 0..n {
                dot += q[i][c] * cq[j][c];
            }
            b_mat[i * p + j] = dot;
            b_mat[j * p + i] = dot;
        }
    }
    let (evals, evecs) = jacobi_symmetric_eigen(p, &b_mat);
    let mut order: Vec<usize> = (0..p).collect();
    order.sort_by(|&a, &b| {
        evals[b]
            .partial_cmp(&evals[a])
            .unwrap_or(std::cmp::Ordering::Equal)
    });

    let mut w = Vec::with_capacity(k);
    for &idx in order.iter().take(k) {
        let mut row = vec![0.0; n];
        for r in 0..p {
            let coeff = evecs[idx][r];
            for c in 0..n {
                row[c] += coeff * q[r][c];
            }
        }
        w.push(row);
    }
    orthonormalize_rows(&mut w);
    w
}

/// Loads a `cailab-tamu/QuantumGRN` tab-delimited Pearson-residual file (`genes x cells`)
/// and returns `(gene_names, n_cells, cells_x_genes_row_major)`.
pub fn load_quantumgrn_tsv<P: AsRef<Path>>(
    path: P,
) -> std::io::Result<(Vec<String>, usize, Vec<f64>)> {
    let file = File::open(path)?;
    let reader = BufReader::new(file);
    let mut lines = reader.lines();

    let header = lines.next().ok_or_else(|| {
        std::io::Error::new(std::io::ErrorKind::InvalidData, "empty QuantumGRN TSV")
    })??;
    let header_cols: Vec<&str> = header.split('\t').collect();
    if header_cols.len() < 2 {
        return Err(std::io::Error::new(
            std::io::ErrorKind::InvalidData,
            "QuantumGRN TSV header has fewer than 2 columns",
        ));
    }
    let n_cells = header_cols.len() - 1;

    let mut genes = Vec::new();
    let mut rows_per_gene: Vec<Vec<f64>> = Vec::new();
    for line_res in lines {
        let line = line_res?;
        if line.trim().is_empty() {
            continue;
        }
        let mut parts = line.split('\t');
        let gene_name = parts.next().unwrap_or("").trim().to_string();
        let mut vals = Vec::with_capacity(n_cells);
        for tok in parts {
            let v: f64 = tok.trim().parse().unwrap_or(0.0);
            vals.push(v);
        }
        if vals.len() == n_cells {
            genes.push(gene_name);
            rows_per_gene.push(vals);
        }
    }

    let n_genes = genes.len();
    let mut cells_x_genes = vec![0.0; n_cells * n_genes];
    for (g, vals) in rows_per_gene.iter().enumerate() {
        for (c, &v) in vals.iter().enumerate() {
            cells_x_genes[c * n_genes + g] = v;
        }
    }
    Ok((genes, n_cells, cells_x_genes))
}

#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct EpigeneticPerturbationAudit {
    pub tf_gene: String,
    pub ddg_kcal_mol: f64,
    pub kd_ratio: f64,
    pub occupancy_ratio: f64,
    pub jeffrey_efficiency: f64,
    pub stiefel_error: f64,
    pub delta_expression: HashMap<String, f64>,
}

#[cfg(feature = "python")]
#[pymethods]
impl EpigeneticPerturbationAudit {
    #[getter]
    fn tf_gene(&self) -> String {
        self.tf_gene.clone()
    }
    #[getter]
    fn ddg_kcal_mol(&self) -> f64 {
        self.ddg_kcal_mol
    }
    #[getter]
    fn kd_ratio(&self) -> f64 {
        self.kd_ratio
    }
    #[getter]
    fn occupancy_ratio(&self) -> f64 {
        self.occupancy_ratio
    }
    #[getter]
    fn jeffrey_efficiency(&self) -> f64 {
        self.jeffrey_efficiency
    }
    #[getter]
    fn stiefel_error(&self) -> f64 {
        self.stiefel_error
    }
    #[getter]
    fn delta_expression(&self) -> HashMap<String, f64> {
        self.delta_expression.clone()
    }
}

/// Native Rust `Gr-qscGRN` + `EpigeneticGrQscGRN` engine (`BIO-QCI-07` & `BIO-QCI-08`).
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct RustGrQscGRN {
    pub rank_k: usize,
    pub l2_reg: f64,
    pub edge_threshold: f64,
    pub genes: Vec<String>,
    pub activation_ratios: Vec<f64>,
    pub frame_w: Vec<Vec<f64>>,
    pub theta: Vec<Vec<f64>>,
    pub n_active_cells: usize,
}

impl RustGrQscGRN {
    pub fn new(rank_k: usize, l2_reg: f64, edge_threshold: f64) -> Self {
        Self {
            rank_k,
            l2_reg,
            edge_threshold,
            genes: Vec::new(),
            activation_ratios: Vec::new(),
            frame_w: Vec::new(),
            theta: Vec::new(),
            n_active_cells: 0,
        }
    }

    /// Fits `Gr-qscGRN` on a row-major `(n_cells x n_genes)` Pearson-residual matrix.
    /// Returns the inferred `n_genes x n_genes` directed signed regulatory matrix `Theta`.
    pub fn fit_matrix(
        &mut self,
        gene_names: &[String],
        n_cells: usize,
        expr_row_major: &[f64],
        n_qfim_steps: usize,
        lr: f64,
    ) -> Result<Vec<Vec<f64>>, String> {
        let n_genes = gene_names.len();
        if n_genes < 2 {
            return Err("need at least 2 genes".into());
        }
        if expr_row_major.len() != n_cells * n_genes {
            return Err(format!(
                "expr_row_major length {} != n_cells ({}) * n_genes ({})",
                expr_row_major.len(),
                n_cells,
                n_genes
            ));
        }

        // 1. Binarize (> 0.0 -> 1.0) and drop all-zero dropout cells
        let mut active_cells: Vec<Vec<u8>> = Vec::with_capacity(n_cells);
        let mut sums = vec![0usize; n_genes];
        for c in 0..n_cells {
            let row = &expr_row_major[c * n_genes..(c + 1) * n_genes];
            let mut any_on = false;
            let mut bin = vec![0u8; n_genes];
            for g in 0..n_genes {
                if row[g] > 0.0 {
                    bin[g] = 1;
                    any_on = true;
                }
            }
            if any_on {
                for g in 0..n_genes {
                    sums[g] += bin[g] as usize;
                }
                active_cells.push(bin);
            }
        }
        let m = active_cells.len();
        if m == 0 {
            return Err("no non-dropout cells after binarization".into());
        }
        self.n_active_cells = m;

        // Sort genes descending by activation ratio (stable tie-break by original index)
        let mut order: Vec<usize> = (0..n_genes).collect();
        order.sort_by(|&a, &b| sums[b].cmp(&sums[a]).then_with(|| a.cmp(&b)));

        self.genes = order.iter().map(|&idx| gene_names[idx].clone()).collect();
        self.activation_ratios = order
            .iter()
            .map(|&idx| (sums[idx] as f64) / (m as f64))
            .collect();

        // Reordered binary matrix (m x n_genes) stored as compact u8 rows + joint counts
        let mut co_counts = vec![0usize; n_genes * n_genes];
        let mut on_counts = vec![0usize; n_genes];
        let mut on_idx_buf: Vec<usize> = Vec::with_capacity(n_genes);
        for cell in &active_cells {
            on_idx_buf.clear();
            for (new_g, &old_g) in order.iter().enumerate() {
                if cell[old_g] != 0 {
                    on_idx_buf.push(new_g);
                    on_counts[new_g] += 1;
                }
            }
            for &i in &on_idx_buf {
                let row_off = i * n_genes;
                for &j in &on_idx_buf {
                    co_counts[row_off + j] += 1;
                }
            }
        }

        // Empirical covariance cov_emp[i, j] = E[x_i x_j] - mu_i * mu_j
        let m_f = m as f64;
        let mut cov_emp = vec![0.0; n_genes * n_genes];
        for i in 0..n_genes {
            let mu_i = self.activation_ratios[i];
            for j in 0..n_genes {
                let mu_j = self.activation_ratios[j];
                cov_emp[i * n_genes + j] = (co_counts[i * n_genes + j] as f64) / m_f - mu_i * mu_j;
            }
        }

        // 2. Grassmannian Stiefel frame W (k x n_genes) via top-k eigenvectors of cov_emp
        let k = self.rank_k.min(n_genes - 1).max(1);
        self.frame_w = top_k_symmetric_eigenvectors(n_genes, &cov_emp, k);

        // 3. Diagonal initialization + QCI-OSID One-Shot Off-Diagonal Initialization
        // Using exact low-rank projection P_sub * v = W^T (W * v) in O(n k) per gene
        let mut theta = vec![0.0; n_genes * n_genes];
        for i in 0..n_genes {
            let p = self.activation_ratios[i].clamp(1e-6, 1.0 - 1e-6);
            theta[i * n_genes + i] = 2.0 * p.sqrt().asin();
        }

        let mut raw_shift = vec![0.0; n_genes];
        let mut w_shift = vec![0.0; k];
        for src in 0..n_genes {
            let n_on = on_counts[src];
            let n_off = m - n_on;
            if n_on < 2 || n_off < 2 {
                continue;
            }
            let n_on_f = n_on as f64;
            let n_off_f = n_off as f64;
            for tgt in 0..n_genes {
                let both = co_counts[src * n_genes + tgt];
                let p_on = ((both as f64) / n_on_f).clamp(1e-6, 1.0 - 1e-6);
                let p_off = (((on_counts[tgt] - both) as f64) / n_off_f).clamp(1e-6, 1.0 - 1e-6);
                raw_shift[tgt] = 2.0 * p_on.sqrt().asin() - 2.0 * p_off.sqrt().asin();
            }
            for r in 0..k {
                let wr = &self.frame_w[r];
                let mut dot = 0.0;
                for j in 0..n_genes {
                    dot += wr[j] * raw_shift[j];
                }
                w_shift[r] = dot;
            }
            for tgt in 0..n_genes {
                if tgt == src {
                    continue;
                }
                let mut acc = 0.0;
                for r in 0..k {
                    acc += self.frame_w[r][tgt] * w_shift[r];
                }
                theta[src * n_genes + tgt] = acc;
            }
        }

        // 4. QFIM Natural-Gradient Refinement using exact O(n^2 k) factored P_sub = W^T W
        let var_diag: Vec<f64> = self
            .activation_ratios
            .iter()
            .map(|&p| p * (1.0 - p))
            .collect();
        let qfim_diag: Vec<f64> = (0..n_genes)
            .map(|j| {
                let s: f64 = (0..k).map(|r| self.frame_w[r][j] * self.frame_w[r][j]).sum();
                (4.0 * s).max(1e-3)
            })
            .collect();

        // Precompute cov_w[i, r] = (cov_emp * W^T)[i, r] once (n x k)
        let mut cov_w = vec![0.0; n_genes * k];
        for i in 0..n_genes {
            let cov_row = &cov_emp[i * n_genes..(i + 1) * n_genes];
            for r in 0..k {
                let wr = &self.frame_w[r];
                let mut dot = 0.0;
                for c in 0..n_genes {
                    dot += cov_row[c] * wr[c];
                }
                cov_w[i * k + r] = dot;
            }
        }

        // Factored identity:
        //   (P_sub * mid - cov_emp) * P_sub
        //   = W^T * (W * mid * W^T) * W - (cov_emp * W^T) * W
        //   = (W^T * M_kk - cov_w) * W
        // Total cost per step: O(n^2 k) instead of O(n^3)!
        let mut mid_wt = vec![0.0; n_genes * k];
        let mut m_kk = vec![0.0; k * k];
        let mut diff_w = vec![0.0; n_genes * k];

        for _step in 0..n_qfim_steps {
            // mid_wt[i, r] = sum_j ((I + 0.5*J)[i, j] * var_diag[j]) * W[r][j]
            for i in 0..n_genes {
                let th_row = &theta[i * n_genes..(i + 1) * n_genes];
                for r in 0..k {
                    let wr = &self.frame_w[r];
                    let mut sum = var_diag[i] * wr[i];
                    for j in 0..n_genes {
                        if j != i {
                            sum += 0.5 * th_row[j] * var_diag[j] * wr[j];
                        }
                    }
                    mid_wt[i * k + r] = sum;
                }
            }
            // m_kk[a, b] = sum_i W[a][i] * mid_wt[i, b]  (k x k)
            for a in 0..k {
                let wa = &self.frame_w[a];
                for b in 0..k {
                    let mut sum = 0.0;
                    for i in 0..n_genes {
                        sum += wa[i] * mid_wt[i * k + b];
                    }
                    m_kk[a * k + b] = sum;
                }
            }
            // diff_w[i, b] = (W^T * m_kk)[i, b] - cov_w[i, b]  (n x k)
            for i in 0..n_genes {
                for b in 0..k {
                    let mut sum = 0.0;
                    for a in 0..k {
                        sum += self.frame_w[a][i] * m_kk[a * k + b];
                    }
                    diff_w[i * k + b] = sum - cov_w[i * k + b];
                }
            }
            // grad[i, j] = sum_b diff_w[i, b] * W[b][j] + l2_reg * theta[i, j]
            for i in 0..n_genes {
                let th_row = &mut theta[i * n_genes..(i + 1) * n_genes];
                let dw_row = &diff_w[i * k..(i + 1) * k];
                for j in 0..n_genes {
                    if i != j {
                        let mut g = self.l2_reg * th_row[j];
                        for b in 0..k {
                            g += dw_row[b] * self.frame_w[b][j];
                        }
                        th_row[j] -= lr * (g / qfim_diag[j]);
                    }
                }
            }
        }

        self.theta = (0..n_genes)
            .map(|i| theta[i * n_genes..(i + 1) * n_genes].to_vec())
            .collect();
        Ok(self.theta.clone())
    }

    pub fn fit_quantumgrn_tsv<P: AsRef<Path>>(
        &mut self,
        path: P,
        n_qfim_steps: usize,
        lr: f64,
    ) -> Result<Vec<Vec<f64>>, String> {
        let (genes, n_cells, data) =
            load_quantumgrn_tsv(path).map_err(|e| format!("failed to load TSV: {e}"))?;
        self.fit_matrix(&genes, n_cells, &data, n_qfim_steps, lr)
    }

    pub fn stiefel_error(&self) -> f64 {
        stiefel_frobenius_error(&self.frame_w)
    }
}

/// `DRM-LOOP-1`: Signed all-loop Dyson–Barzel resolvent silencing:
///   `G_dir = S_norm * (I + scale * S_norm)^{-1}`
/// preserving regulatory signs so incoherent feed-forward loops (`A -> B -| C`)
/// cancel with the correct sign.
pub fn signed_dyson_silencing(n: usize, s_signed: &[f64], alpha: f64) -> Vec<f64> {
    if n == 0 || s_signed.len() != n * n {
        return Vec::new();
    }
    let mut s = s_signed.to_vec();
    let mut max_abs = 0.0_f64;
    for i in 0..n {
        s[i * n + i] = 0.0;
        for j in 0..n {
            let v = s[i * n + j].abs();
            if v > max_abs {
                max_abs = v;
            }
        }
    }
    if max_abs < 1e-12 {
        return s;
    }
    // Spectral radius upper bound via max row-sum norm (Gershgorin) for guaranteed invertibility
    let mut max_row_sum = 0.0_f64;
    for i in 0..n {
        let mut rsum = 0.0;
        for j in 0..n {
            s[i * n + j] /= max_abs;
            rsum += s[i * n + j].abs();
        }
        if rsum > max_row_sum {
            max_row_sum = rsum;
        }
    }
    let scale = alpha / max_row_sum.max(1.0);
    let mut lhs = vec![0.0; n * n];
    for i in 0..n {
        for j in 0..n {
            lhs[i * n + j] = (if i == j { 1.0 } else { 0.0 }) + scale * s[i * n + j];
        }
    }
    let Some(inv) = invert_real_matrix(n, &lhs) else {
        return s;
    };
    let mut out = vec![0.0; n * n];
    for i in 0..n {
        for j in 0..n {
            if i == j {
                continue;
            }
            let mut sum = 0.0;
            for k in 0..n {
                sum += s[i * n + k] * inv[k * n + j];
            }
            out[i * n + j] = sum;
        }
    }
    out
}

/// `DRM-LOOP-1`: 1-Loop Plabic / LGV fan-out & cascade cut (`Plabic.lean` 2×2 minor).
/// For each directed edge `(i -> j)`, computes the strongest mediated 2-hop cascade
/// (`i -> k -> j`) and fan-out co-regulation (`k -> i` and `k -> j`) paths and
/// softly attenuates indirect/confounded edges while preserving direct edges.
pub fn plabic_1loop_fanout_cut(n: usize, score_mat: &[f64], cut_strength: f64) -> Vec<f64> {
    if n == 0 || score_mat.len() != n * n {
        return Vec::new();
    }
    let mut out = score_mat.to_vec();
    for i in 0..n {
        out[i * n + i] = 0.0;
    }
    let cs = cut_strength.clamp(0.0, 0.95);
    for i in 0..n {
        for j in 0..n {
            if i == j {
                continue;
            }
            let s_ij = score_mat[i * n + j].abs();
            if s_ij <= 1e-12 {
                out[i * n + j] = 0.0;
                continue;
            }
            let mut max_mediated = 0.0_f64;
            for k in 0..n {
                if k == i || k == j {
                    continue;
                }
                // 2-hop cascade: i -> k -> j
                let casc = score_mat[i * n + k].abs().min(score_mat[k * n + j].abs());
                // Fan-out co-regulation: k -> i and k -> j (symmetric confounding)
                let fanout = score_mat[k * n + i].abs().min(score_mat[k * n + j].abs());
                let med = casc.max(0.75 * fanout);
                if med > max_mediated {
                    max_mediated = med;
                }
            }
            // Only cut when mediated path is stronger than or comparable to direct edge
            let ratio = (max_mediated / s_ij).clamp(0.0, 1.5);
            let penalty = if ratio > 0.85 {
                1.0 - cs * ((ratio - 0.85) / 0.65).min(1.0)
            } else {
                1.0
            };
            out[i * n + j] = s_ij * penalty;
        }
    }
    out
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n, s_signed, alpha=0.8))]
pub fn py_signed_dyson_silencing(n: usize, s_signed: Vec<f64>, alpha: f64) -> Vec<f64> {
    signed_dyson_silencing(n, &s_signed, alpha)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n, score_mat, cut_strength=0.35))]
pub fn py_plabic_1loop_fanout_cut(n: usize, score_mat: Vec<f64>, cut_strength: f64) -> Vec<f64> {
    plabic_1loop_fanout_cut(n, &score_mat, cut_strength)
}

/// `DRM-VRC-1`: Extended Plabic (`VRC`) signed pole-free 1-loop cut over `ℝ`.
/// Preserves activation (+) vs. repression (-) signs:
/// - Cuts *sign-consistent* indirect 2-hop cascades (`S_{ij} * S_{ik} * S_{kj} > 0`)
///   and sign-consistent fan-out confounding (`S_{ki} * S_{kj} * S_{ij} > 0`).
/// - Protects *sign-opposite* incoherent feed-forward loops (IFFLs near `x_X = -1`,
///   where rational Plabic charts hit a pole!) with a small direct-edge retention boost.
pub fn vrc_signed_pole_free_cut(n: usize, s_signed: &[f64], cut_strength: f64) -> Vec<f64> {
    if n == 0 || s_signed.len() != n * n {
        return Vec::new();
    }
    let mut out = vec![0.0; n * n];
    let cs = cut_strength.clamp(0.0, 0.95);
    for i in 0..n {
        for j in 0..n {
            if i == j {
                continue;
            }
            let s_ij = s_signed[i * n + j];
            let abs_ij = s_ij.abs();
            if abs_ij <= 1e-12 {
                continue;
            }
            let sign_ij = s_ij.signum();
            let mut max_same_sign_med = 0.0_f64;
            let mut max_opp_sign_med = 0.0_f64;
            for k in 0..n {
                if k == i || k == j {
                    continue;
                }
                let s_ik = s_signed[i * n + k];
                let s_kj = s_signed[k * n + j];
                let casc_mag = s_ik.abs().min(s_kj.abs());
                if casc_mag > 1e-12 {
                    if (s_ik * s_kj).signum() == sign_ij {
                        if casc_mag > max_same_sign_med {
                            max_same_sign_med = casc_mag;
                        }
                    } else if casc_mag > max_opp_sign_med {
                        max_opp_sign_med = casc_mag;
                    }
                }
                let s_ki = s_signed[k * n + i];
                let fan_mag = 0.70 * s_ki.abs().min(s_kj.abs());
                if fan_mag > 1e-12 && (s_ki * s_kj).signum() == sign_ij {
                    if fan_mag > max_same_sign_med {
                        max_same_sign_med = fan_mag;
                    }
                }
            }
            let ratio_same = (max_same_sign_med / abs_ij).clamp(0.0, 1.5);
            let penalty = if ratio_same > 0.85 {
                1.0 - cs * ((ratio_same - 0.85) / 0.65).min(1.0)
            } else {
                1.0
            };
            // IFFL protection: opposite-sign 2-hop loop near x_X = -1 cannot explain direct edge
            let iffl_boost = if max_opp_sign_med > 0.85 * abs_ij {
                1.0 + 0.10 * cs
            } else {
                1.0
            };
            out[i * n + j] = s_ij * penalty * iffl_boost;
        }
    }
    out
}

/// `DRM-VRC-2`: Turner Model `17a` entire-function pole-free spectral damping:
///   `G_dir = S_norm * exp(-gamma * S_norm^2)`
/// evaluated via convergent Taylor series after Gershgorin norm normalization
/// (`entire_exp_formFactor_no_extra_poles` in `Model17aCovariantClosure.lean`).
/// Guaranteed pole-free across the entire complex plane (no `(I + alpha * S)^{-1}` poles).
pub fn entire_exp_dyson_silencing(n: usize, s_signed: &[f64], gamma: f64) -> Vec<f64> {
    if n == 0 || s_signed.len() != n * n {
        return Vec::new();
    }
    let mut s = s_signed.to_vec();
    let mut max_abs = 0.0_f64;
    for i in 0..n {
        s[i * n + i] = 0.0;
        for j in 0..n {
            let v = s[i * n + j].abs();
            if v > max_abs {
                max_abs = v;
            }
        }
    }
    if max_abs < 1e-12 {
        return s;
    }
    let mut max_row_sum = 0.0_f64;
    for i in 0..n {
        let mut rsum = 0.0;
        for j in 0..n {
            s[i * n + j] /= max_abs;
            rsum += s[i * n + j].abs();
        }
        if rsum > max_row_sum {
            max_row_sum = rsum;
        }
    }
    let scale = 1.0 / max_row_sum.max(1.0);
    let mut a = vec![0.0; n * n];
    for i in 0..(n * n) {
        a[i] = s[i] * scale;
    }
    // B = -gamma * A^2 (spectral radius <= |gamma|, guaranteed convergent Taylor series)
    let mut b = vec![0.0; n * n];
    for i in 0..n {
        for j in 0..n {
            let mut sum = 0.0;
            for k in 0..n {
                sum += a[i * n + k] * a[k * n + j];
            }
            b[i * n + j] = -gamma * sum;
        }
    }
    // Evaluate S * exp(B) = sum_{m=0}^{8} (S * B^m) / m!
    let mut term = s.clone();
    let mut acc = s.clone();
    let mut next = vec![0.0; n * n];
    for m in 1..=8 {
        let inv_m = 1.0 / (m as f64);
        for i in 0..n {
            for j in 0..n {
                let mut sum = 0.0;
                for k in 0..n {
                    sum += term[i * n + k] * b[k * n + j];
                }
                let val = sum * inv_m;
                next[i * n + j] = val;
                acc[i * n + j] += val;
            }
        }
        term.copy_from_slice(&next);
    }
    for i in 0..n {
        acc[i * n + i] = 0.0;
    }
    acc
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n, s_signed, cut_strength=0.40))]
pub fn py_vrc_signed_pole_free_cut(n: usize, s_signed: Vec<f64>, cut_strength: f64) -> Vec<f64> {
    vrc_signed_pole_free_cut(n, &s_signed, cut_strength)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n, s_signed, gamma=0.8))]
pub fn py_entire_exp_dyson_silencing(n: usize, s_signed: Vec<f64>, gamma: f64) -> Vec<f64> {
    entire_exp_dyson_silencing(n, &s_signed, gamma)
}

impl RustGrQscGRN {

    pub fn extract_edges(&self) -> Vec<(String, String, f64)> {
        let n = self.genes.len();
        let mut edges = Vec::new();
        for i in 0..n {
            for j in 0..n {
                if i != j && self.theta[i][j].abs() >= self.edge_threshold {
                    edges.push((
                        self.genes[i].clone(),
                        self.genes[j].clone(),
                        self.theta[i][j],
                    ));
                }
            }
        }
        edges.sort_by(|a, b| {
            b.2.abs()
                .partial_cmp(&a.2.abs())
                .unwrap_or(std::cmp::Ordering::Equal)
        });
        edges
    }

    pub fn virtual_knockout_jeffrey(
        &self,
        gene_name: &str,
        efficiency: f64,
    ) -> Result<HashMap<String, f64>, String> {
        let idx = self
            .genes
            .iter()
            .position(|g| g == gene_name)
            .ok_or_else(|| format!("unknown gene: {gene_name}"))?;
        let k = self.frame_w.len();
        let n = self.genes.len();
        let mut w = self.frame_w.clone();

        let p0: f64 = (0..k).map(|r| w[r][idx] * w[r][idx]).sum::<f64>() / (k as f64);
        let p1 = (p0 * (1.0 - efficiency)).clamp(1e-9, 1.0 - 1e-9);
        let s_t = (p1 / p0.max(1e-9)).sqrt();
        let s_p = ((1.0 - p1) / (1.0 - p0).max(1e-9)).sqrt();

        for row in &mut w {
            for (j, val) in row.iter_mut().enumerate() {
                *val *= if j == idx { s_t } else { s_p };
            }
        }
        orthonormalize_rows(&mut w);

        let mut out = HashMap::with_capacity(n);
        for j in 0..n {
            let diag_pre: f64 = (0..k).map(|r| self.frame_w[r][j].powi(2)).sum();
            let diag_post: f64 = (0..k).map(|r| w[r][j].powi(2)).sum();
            let delta = (diag_post - diag_pre) - efficiency * self.theta[idx][j];
            out.insert(self.genes[j].clone(), delta);
        }
        Ok(out)
    }

    pub fn epigenetic_perturbation_jeffrey(
        &self,
        tf_gene: &str,
        ddg_kcal_mol: f64,
        target_genes: Option<Vec<String>>,
        tf_conc_ratio: f64,
        hill_n: f64,
        temp_k: f64,
    ) -> Result<EpigeneticPerturbationAudit, String> {
        let tf_idx = self
            .genes
            .iter()
            .position(|g| g == tf_gene)
            .ok_or_else(|| format!("unknown TF gene: {tf_gene}"))?;
        let (kd_ratio, occ_ratio) =
            ddg_to_occupancy_ratio(ddg_kcal_mol, tf_conc_ratio, hill_n, temp_k);
        let eff_jeffrey = 1.0 - occ_ratio;
        let k = self.frame_w.len();
        let n = self.genes.len();

        if eff_jeffrey.abs() < 1e-15 {
            let mut delta_expression = HashMap::with_capacity(n);
            for g in &self.genes {
                delta_expression.insert(g.clone(), 0.0);
            }
            return Ok(EpigeneticPerturbationAudit {
                tf_gene: tf_gene.to_string(),
                ddg_kcal_mol,
                kd_ratio,
                occupancy_ratio: occ_ratio,
                jeffrey_efficiency: 0.0,
                stiefel_error: self.stiefel_error(),
                delta_expression,
            });
        }

        let mut weights = vec![1.0; n];
        let mut target_mask = vec![0.0; n];
        if let Some(targets) = target_genes {
            for tg in &targets {
                let idx = self
                    .genes
                    .iter()
                    .position(|g| g == tg)
                    .ok_or_else(|| format!("unknown target gene: {tg}"))?;
                target_mask[idx] = 1.0;
                let p0: f64 = (0..k)
                    .map(|r| self.frame_w[r][idx].powi(2))
                    .sum::<f64>()
                    / (k as f64);
                let sign_edge = if self.theta[tf_idx][idx].abs() > 1e-9 {
                    self.theta[tf_idx][idx].signum()
                } else {
                    1.0
                };
                let eff_local = (1.0 - (1.0 - occ_ratio) * sign_edge).max(1e-6);
                let p1 = (p0 * eff_local).clamp(1e-9, 1.0 - 1e-9);
                weights[idx] = (p1 / p0.max(1e-9)).sqrt();
            }
        } else {
            let p0: f64 = (0..k)
                .map(|r| self.frame_w[r][tf_idx].powi(2))
                .sum::<f64>()
                / (k as f64);
            let p1 = (p0 * occ_ratio).clamp(1e-9, 1.0 - 1e-9);
            let s_t = (p1 / p0.max(1e-9)).sqrt();
            let s_p = ((1.0 - p1) / (1.0 - p0).max(1e-9)).sqrt();
            for j in 0..n {
                weights[j] = if j == tf_idx { s_t } else { s_p };
                target_mask[j] = 1.0;
            }
        }

        let mut w_post = self.frame_w.clone();
        for row in &mut w_post {
            for j in 0..n {
                row[j] *= weights[j];
            }
        }
        orthonormalize_rows(&mut w_post);
        let stiefel_err = stiefel_frobenius_error(&w_post);

        let mut delta_expression = HashMap::with_capacity(n);
        for j in 0..n {
            let diag_pre: f64 = (0..k).map(|r| self.frame_w[r][j].powi(2)).sum();
            let diag_post: f64 = (0..k).map(|r| w_post[r][j].powi(2)).sum();
            let delta = (diag_post - diag_pre) - eff_jeffrey * (self.theta[tf_idx][j] * target_mask[j]);
            delta_expression.insert(self.genes[j].clone(), delta);
        }

        Ok(EpigeneticPerturbationAudit {
            tf_gene: tf_gene.to_string(),
            ddg_kcal_mol,
            kd_ratio,
            occupancy_ratio: occ_ratio,
            jeffrey_efficiency: eff_jeffrey,
            stiefel_error: stiefel_err,
            delta_expression,
        })
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl RustGrQscGRN {
    #[new]
    #[pyo3(signature = (rank_k=4, l2_reg=1e-4, edge_threshold=0.15))]
    fn py_new(rank_k: usize, l2_reg: f64, edge_threshold: f64) -> Self {
        Self::new(rank_k, l2_reg, edge_threshold)
    }

    #[pyo3(signature = (gene_names, n_cells, expr_row_major, n_qfim_steps=25, lr=0.08))]
    fn fit_matrix_py(
        &mut self,
        gene_names: Vec<String>,
        n_cells: usize,
        expr_row_major: Vec<f64>,
        n_qfim_steps: usize,
        lr: f64,
    ) -> PyResult<Vec<Vec<f64>>> {
        self.fit_matrix(&gene_names, n_cells, &expr_row_major, n_qfim_steps, lr)
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[pyo3(signature = (path, n_qfim_steps=25, lr=0.08))]
    fn fit_quantumgrn_tsv_py(
        &mut self,
        path: String,
        n_qfim_steps: usize,
        lr: f64,
    ) -> PyResult<Vec<Vec<f64>>> {
        self.fit_quantumgrn_tsv(path, n_qfim_steps, lr)
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[getter]
    fn genes(&self) -> Vec<String> {
        self.genes.clone()
    }

    #[getter]
    fn activation_ratios(&self) -> Vec<f64> {
        self.activation_ratios.clone()
    }

    #[getter]
    fn frame_w(&self) -> Vec<Vec<f64>> {
        self.frame_w.clone()
    }

    #[getter]
    fn theta(&self) -> Vec<Vec<f64>> {
        self.theta.clone()
    }

    #[getter]
    fn n_active_cells(&self) -> usize {
        self.n_active_cells
    }

    fn stiefel_error_py(&self) -> f64 {
        self.stiefel_error()
    }

    fn extract_edges_py(&self) -> Vec<(String, String, f64)> {
        self.extract_edges()
    }

    #[pyo3(signature = (gene_name, efficiency=0.90))]
    fn virtual_knockout_jeffrey_py(
        &self,
        gene_name: String,
        efficiency: f64,
    ) -> PyResult<HashMap<String, f64>> {
        self.virtual_knockout_jeffrey(&gene_name, efficiency)
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[pyo3(signature = (tf_gene, ddg_kcal_mol, target_genes=None, tf_conc_ratio=1.0, hill_n=2.0, temp_k=310.15))]
    fn epigenetic_perturbation_jeffrey_py(
        &self,
        tf_gene: String,
        ddg_kcal_mol: f64,
        target_genes: Option<Vec<String>>,
        tf_conc_ratio: f64,
        hill_n: f64,
        temp_k: f64,
    ) -> PyResult<EpigeneticPerturbationAudit> {
        self.epigenetic_perturbation_jeffrey(
            &tf_gene,
            ddg_kcal_mol,
            target_genes,
            tf_conc_ratio,
            hill_n,
            temp_k,
        )
        .map_err(pyo3::exceptions::PyValueError::new_err)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use rstest::rstest;

    #[test]
    fn test_rust_gr_qscgrn_synthetic_and_epigenetic_bridge() {
        let genes: Vec<String> = (0..8).map(|i| format!("G{i}")).collect();
        let n_cells = 400;
        let n_genes = genes.len();
        let mut data = vec![0.0; n_cells * n_genes];
        for c in 0..n_cells {
            let phase = (c as f64) * 0.13;
            let g0 = if phase.sin() > -0.1 { 1.2 } else { -0.8 };
            data[c * n_genes] = g0;
            // G1 strongly repressed by G0
            data[c * n_genes + 1] = if g0 > 0.0 { -0.9 } else { 1.1 };
            // G2 activated by G0
            data[c * n_genes + 2] = if g0 > 0.0 { 1.0 } else { -0.7 };
            for g in 3..n_genes {
                data[c * n_genes + g] = ((c * (g + 3)) as f64).cos();
            }
        }

        let mut model = RustGrQscGRN::new(4, 1e-4, 0.15);
        let theta = model.fit_matrix(&genes, n_cells, &data, 25, 0.08).unwrap();
        assert_eq!(theta.len(), n_genes);
        assert!(model.stiefel_error() < 1e-12);

        let neutral = model
            .epigenetic_perturbation_jeffrey("G0", 0.0, None, 1.0, 2.0, 310.15)
            .unwrap();
        assert!((neutral.kd_ratio - 1.0).abs() < 1e-12);
        assert!(neutral.delta_expression.values().all(|v| v.abs() < 1e-12));

        let meth = model
            .epigenetic_perturbation_jeffrey("G0", 1.15, None, 1.0, 2.0, 310.15)
            .unwrap();
        assert!((meth.kd_ratio - 6.4616).abs() < 0.05);
        assert!(meth.stiefel_error < 1e-12);
    }

    #[rstest]
    #[case(80)]
    #[case(250)]
    fn test_rust_gr_qscgrn_large_n_subspace_iteration(#[case] n_genes: usize) {
        let genes: Vec<String> = (0..n_genes).map(|i| format!("Gene_{i}")).collect();
        let n_cells = 120;
        let mut data = vec![0.0; n_cells * n_genes];
        for c in 0..n_cells {
            let z0 = ((c as f64) * 0.17).sin();
            let z1 = ((c as f64) * 0.29).cos();
            for g in 0..n_genes {
                let v = z0 * ((g as f64) * 0.11).cos() + z1 * ((g as f64) * 0.07).sin();
                data[c * n_genes + g] = v;
            }
        }
        let mut model = RustGrQscGRN::new(4, 1e-4, 0.15);
        let theta = model.fit_matrix(&genes, n_cells, &data, 10, 0.08).unwrap();
        assert_eq!(theta.len(), n_genes);
        assert!(model.stiefel_error() < 1e-12);
    }

    #[test]
    fn test_signed_dyson_silencing_and_plabic_1loop_fanout_cut() {
        // 3-gene cascade 0 -> 1 -> 2 with indirect 0 -> 2 edge
        let s = vec![
            0.0, 1.0, 0.5, // G0 -> G1 (direct), G0 -> G2 (indirect 2-hop)
            0.0, 0.0, 1.0, // G1 -> G2 (direct)
            0.0, 0.0, 0.0,
        ];
        let dir = signed_dyson_silencing(3, &s, 0.8);
        // Direct edges stay stronger than indirect 0 -> 2 after Dyson silencing
        assert!(dir[1].abs() > dir[2].abs());
        assert!(dir[5].abs() > dir[2].abs());

        let cut = plabic_1loop_fanout_cut(3, &s, 0.5);
        // Indirect 0 -> 2 (0.5) is mediated by 0 -> 1 -> 2 (min(1.0, 1.0) = 1.0 > 0.5), so cut < 0.5
        assert!(cut[2] < 0.35);
        assert!((cut[1] - 1.0).abs() < 1e-12);
    }

    #[test]
    fn test_vrc_signed_iffl_protection_and_entire_exp_pole_free_damping() {
        // Incoherent Feed-Forward Loop (IFFL): 0 -> +1 -> -2, AND direct 0 -> +2 (x_X = -1 regime)
        let iffl = vec![
            0.0, 1.0, 0.5, // direct 0 -> +2
            0.0, 0.0, -1.0, // repression 1 -| 2 (so 2-hop product is -1, opposite sign to +0.5!)
            0.0, 0.0, 0.0,
        ];
        let vrc_cut = vrc_signed_pole_free_cut(3, &iffl, 0.5);
        // VRC protects the direct IFFL edge (0 -> +2) instead of cutting it!
        assert!(vrc_cut[2] > 0.5);

        // Coherent 2-hop cascade (0 -> +1 -> +2, indirect 0 -> +2): VRC cuts it!
        let coh = vec![
            0.0, 1.0, 0.5,
            0.0, 0.0, 1.0,
            0.0, 0.0, 0.0,
        ];
        let vrc_coh = vrc_signed_pole_free_cut(3, &coh, 0.5);
        assert!(vrc_coh[2] < 0.35);

        // Model 17a entire exponential damping is finite and pole-free even for negative eigenvalues
        let damped = entire_exp_dyson_silencing(3, &iffl, 1.0);
        assert!(damped.iter().all(|v| v.is_finite()));
        assert!(damped[1].abs() > 0.0 && damped[5].abs() > 0.0);

        // Edge / error branches: empty, mismatched, and all-zero matrices
        assert!(signed_dyson_silencing(0, &[], 0.8).is_empty());
        assert!(signed_dyson_silencing(3, &[1.0], 0.8).is_empty());
        assert_eq!(signed_dyson_silencing(2, &[0.0; 4], 0.8), vec![0.0; 4]);
        assert!(plabic_1loop_fanout_cut(0, &[], 0.5).is_empty());
        assert_eq!(plabic_1loop_fanout_cut(2, &[0.0; 4], 0.5), vec![0.0; 4]);
        assert!(vrc_signed_pole_free_cut(0, &[], 0.5).is_empty());
        assert_eq!(vrc_signed_pole_free_cut(2, &[0.0; 4], 0.5), vec![0.0; 4]);
        assert!(entire_exp_dyson_silencing(0, &[], 0.8).is_empty());
        assert_eq!(entire_exp_dyson_silencing(2, &[0.0; 4], 0.8), vec![0.0; 4]);
    }

    #[test]
    fn test_rust_gr_qscgrn_error_and_locus_specific_branches() {
        let mut m = RustGrQscGRN::new(4, 1e-4, 0.15);
        assert!(m.fit_matrix(&["G0".to_string()], 2, &[1.0, 1.0], 5, 0.08).is_err());
        assert!(m.fit_matrix(&["G0".to_string(), "G1".to_string()], 2, &[1.0], 5, 0.08).is_err());
        assert!(m.fit_matrix(&["G0".to_string(), "G1".to_string()], 2, &[-1.0, -1.0, -1.0, -1.0], 5, 0.08).is_err());

        let genes: Vec<String> = (0..4).map(|i| format!("G{i}")).collect();
        let data = vec![
            1.0, -1.0, 1.0, -1.0,
            -1.0, 1.0, -1.0, 1.0,
            1.0, 1.0, -1.0, -1.0,
            -1.0, -1.0, 1.0, 1.0,
        ];
        m.fit_matrix(&genes, 4, &data, 5, 0.08).unwrap();
        assert!(m.virtual_knockout_jeffrey("MISSING", 0.9).is_err());
        assert!(m.epigenetic_perturbation_jeffrey("MISSING", 1.0, None, 1.0, 2.0, 310.15).is_err());
        assert!(m.epigenetic_perturbation_jeffrey("G0", 1.0, Some(vec!["MISSING".into()]), 1.0, 2.0, 310.15).is_err());
        let locus = m
            .epigenetic_perturbation_jeffrey("G0", 1.15, Some(vec!["G1".into()]), 1.0, 2.0, 310.15)
            .unwrap();
        assert!(locus.stiefel_error < 1e-12);
    }
}
