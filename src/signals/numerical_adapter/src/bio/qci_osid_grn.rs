//! `BIO-QCI-02`: One-Shot GRN Identification (`QCI-OSID` Zero-One Law + 6-Channel QFIM).

use crate::bio::c64::{C64, invert_real_matrix, jacobi_symmetric_eigen};

#[cfg(feature = "python")]
use pyo3::prelude::*;

#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct QciOsidGrnEngine {
    pub n_genes: usize,
    pub rank_k: usize,
    qfim_6ch: [f64; 36],
}

impl QciOsidGrnEngine {
    pub fn new(n_genes: usize, rank_k: usize) -> Self {
        let mut qfim = [0.0; 36];
        for i in 0..6 {
            qfim[i * 6 + i] = 1.0;
        }
        Self {
            n_genes,
            rank_k,
            qfim_6ch: qfim,
        }
    }

    /// Compute 6-channel QFIM `F_{mu,nu} = 4 Re(Tr(dW_mu^H (I - W W^H) dW_nu))`
    /// and inverse-variance probe allocation weights.
    pub fn update_qfim_6ch(
        &mut self,
        w_re: &[f64],
        w_im: &[f64],
        dw_re: &[Vec<f64>],
        dw_im: &[Vec<f64>],
    ) -> Result<(f64, Vec<f64>), String> {
        let n = self.n_genes;
        let k = self.rank_k;
        if w_re.len() != n * k || w_im.len() != n * k || dw_re.len() != 6 || dw_im.len() != 6 {
            return Err("Invalid frame or 6-channel tangent dimensions".to_string());
        }
        let w: Vec<C64> = (0..(n * k)).map(|i| C64::new(w_re[i], w_im[i])).collect();

        // Project each dW_mu -> (I - W W^H) dW_mu = dW_mu - W (W^H dW_mu)
        let mut p_dws: Vec<Vec<C64>> = Vec::with_capacity(6);
        for ch in 0..6 {
            let dw: Vec<C64> = (0..(n * k))
                .map(|i| C64::new(dw_re[ch][i], dw_im[ch][i]))
                .collect();
            // wh_dw is k x k
            let mut wh_dw = vec![C64::ZERO; k * k];
            for r in 0..k {
                for c in 0..k {
                    let mut acc = C64::ZERO;
                    for row in 0..n {
                        acc += w[row * k + r].conj() * dw[row * k + c];
                    }
                    wh_dw[r * k + c] = acc;
                }
            }
            let mut proj = vec![C64::ZERO; n * k];
            for row in 0..n {
                for c in 0..k {
                    let mut sub = C64::ZERO;
                    for r in 0..k {
                        sub += w[row * k + r] * wh_dw[r * k + c];
                    }
                    proj[row * k + c] = dw[row * k + c] - sub;
                }
            }
            p_dws.push(proj);
        }

        let mut f_mat = [0.0; 36];
        for mu in 0..6 {
            for nu in mu..6 {
                let mut tr_re = 0.0;
                for i in 0..(n * k) {
                    tr_re += (p_dws[nu][i].conj() * p_dws[mu][i]).re;
                }
                let val = 4.0 * tr_re;
                f_mat[mu * 6 + nu] = val;
                f_mat[nu * 6 + mu] = val;
            }
        }
        self.qfim_6ch = f_mat;

        let (evals, _) = jacobi_symmetric_eigen(6, &f_mat);
        let min_ev = evals.iter().copied().fold(f64::INFINITY, f64::min).max(1e-12);
        let max_ev = evals.iter().copied().fold(0.0_f64, f64::max);
        let cond_num = max_ev / min_ev;

        let mut weights = vec![0.0_f64; 6];
        let mut sum_w = 0.0;
        for ch in 0..6 {
            let w_ch = 1.0 / (self.qfim_6ch[ch * 6 + ch].max(1e-9)).sqrt();
            weights[ch] = w_ch;
            sum_w += w_ch;
        }
        for w_ch in &mut weights {
            *w_ch /= sum_w;
        }
        Ok((cond_num, weights))
    }

    pub fn qfim_matrix(&self) -> [f64; 36] {
        self.qfim_6ch
    }

    /// Evaluates the Boullé–Halikias–Otto–Townsend (2026) Zero-One Law identifiability threshold
    /// using the singular values of the `n_genes × m_probes` probe matrix `X`.
    pub fn check_zero_one_threshold(
        &self,
        probes_flat: &[f64],
        m_probes: usize,
    ) -> Result<(bool, usize, f64), String> {
        if probes_flat.len() != self.n_genes * m_probes {
            return Err("probes_flat length mismatch".to_string());
        }
        if m_probes < self.rank_k {
            return Ok((false, self.rank_k, 0.0));
        }
        // Compute Gram matrix X^T X (m x m) and take sqrt of its eigenvalues = singular values of X
        let mut xtx = vec![0.0; m_probes * m_probes];
        for i in 0..m_probes {
            for j in i..m_probes {
                let mut acc = 0.0;
                for r in 0..self.n_genes {
                    acc += probes_flat[r * m_probes + i] * probes_flat[r * m_probes + j];
                }
                xtx[i * m_probes + j] = acc;
                xtx[j * m_probes + i] = acc;
            }
        }
        let (mut evals, _) = jacobi_symmetric_eigen(m_probes, &xtx);
        evals.sort_by(|a, b| b.partial_cmp(a).unwrap_or(std::cmp::Ordering::Equal));
        let s_max = evals[0].max(0.0).sqrt().max(1e-12);
        let s_k = evals[self.rank_k - 1].max(0.0).sqrt();
        let ratio = s_k / s_max;
        let identifiable = m_probes >= self.rank_k && ratio > 1e-3;
        Ok((identifiable, self.rank_k, ratio))
    }

    /// One-shot recovery of rank-`k` GRN Jacobian `A_hat = Y * X^+` (`n × n` row-major).
    pub fn recover_grn_operator(
        &self,
        x_flat: &[f64],
        y_flat: &[f64],
        m_probes: usize,
        tikhonov_reg: f64,
    ) -> Result<Vec<f64>, String> {
        let n = self.n_genes;
        if x_flat.len() != n * m_probes || y_flat.len() != n * m_probes {
            return Err("x_flat or y_flat length mismatch".to_string());
        }
        let mut xtx = vec![0.0; m_probes * m_probes];
        for i in 0..m_probes {
            for j in 0..m_probes {
                let mut acc = 0.0;
                for r in 0..n {
                    acc += x_flat[r * m_probes + i] * x_flat[r * m_probes + j];
                }
                if i == j {
                    acc += tikhonov_reg;
                }
                xtx[i * m_probes + j] = acc;
            }
        }
        let xtx_inv = invert_real_matrix(m_probes, &xtx)
            .ok_or_else(|| "Singular probe Gram matrix".to_string())?;

        // pinv = xtx_inv * X^T (m x n)
        let mut pinv = vec![0.0; m_probes * n];
        for i in 0..m_probes {
            for j in 0..n {
                let mut acc = 0.0;
                for l in 0..m_probes {
                    acc += xtx_inv[i * m_probes + l] * x_flat[j * m_probes + l];
                }
                pinv[i * n + j] = acc;
            }
        }
        // A_hat = Y * pinv (n x n)
        let mut a_hat = vec![0.0; n * n];
        for r in 0..n {
            for c in 0..n {
                let mut acc = 0.0;
                for l in 0..m_probes {
                    acc += y_flat[r * m_probes + l] * pinv[l * n + c];
                }
                a_hat[r * n + c] = acc;
            }
        }
        Ok(a_hat)
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl QciOsidGrnEngine {
    #[new]
    fn py_new(n_genes: usize, rank_k: usize) -> Self {
        Self::new(n_genes, rank_k)
    }

    #[pyo3(name = "update_qfim_6ch")]
    fn py_update_qfim_6ch(
        &mut self,
        w_re: Vec<f64>,
        w_im: Vec<f64>,
        dw_re: Vec<Vec<f64>>,
        dw_im: Vec<Vec<f64>>,
    ) -> PyResult<(f64, Vec<f64>)> {
        self.update_qfim_6ch(&w_re, &w_im, &dw_re, &dw_im)
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[pyo3(name = "check_zero_one_threshold")]
    fn py_check_zero_one_threshold(
        &self,
        probes_flat: Vec<f64>,
        m_probes: usize,
    ) -> PyResult<(bool, usize, f64)> {
        self.check_zero_one_threshold(&probes_flat, m_probes)
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }

    #[pyo3(name = "recover_grn_operator")]
    fn py_recover_grn_operator(
        &self,
        x_flat: Vec<f64>,
        y_flat: Vec<f64>,
        m_probes: usize,
        tikhonov_reg: f64,
    ) -> PyResult<Vec<f64>> {
        self.recover_grn_operator(&x_flat, &y_flat, m_probes, tikhonov_reg)
            .map_err(pyo3::exceptions::PyValueError::new_err)
    }
}
