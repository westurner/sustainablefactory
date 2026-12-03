//! `BIO-QCI-06`: `Gr_C(2, 6)` Moiré Graphene Polariton Biosensor for label-free
//! cross-β amyloid fibril readout via amide-I vibrational strong coupling.

use crate::bio::c64::{C64, jacobi_symmetric_eigen};

#[cfg(feature = "python")]
use pyo3::prelude::*;

#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct MoirePolaritonGr26 {
    g0_cm1: f64,
    gamma_pl: f64,
    gamma_vib: f64,
    tm_cm1: f64,
    frame: [C64; 12],
    eigenfreqs: [f64; 6],
}

impl MoirePolaritonGr26 {
    pub fn new(g0_cm1: f64, gamma_pl: f64, gamma_vib: f64, tm_cm1: f64) -> Self {
        let mut sensor = Self {
            g0_cm1,
            gamma_pl,
            gamma_vib,
            tm_cm1,
            frame: [C64::ZERO; 12],
            eigenfreqs: [0.0; 6],
        };
        sensor.solve_for_beta_fraction(0.0);
        sensor
    }

    fn build_hamiltonian(&self, f_beta: f64) -> [f64; 36] {
        let fb = f_beta.clamp(0.0, 1.0);
        let g_beta = self.g0_cm1 * fb.sqrt();
        let g_alpha = self.g0_cm1 * (1.0 - fb).sqrt();
        let g_sub = 6.0;
        let mut h = [0.0; 36];
        let diag = [1625.0, 1625.0, 1580.0, 1690.0, 1655.0, 1625.0];
        for i in 0..6 {
            h[i * 6 + i] = diag[i];
        }
        h[1] = self.tm_cm1;
        h[6] = self.tm_cm1;
        h[2] = g_sub;
        h[12] = g_sub;
        h[4] = g_alpha;
        h[24] = g_alpha;
        h[5] = g_beta;
        h[30] = g_beta;
        h
    }

    pub fn solve_for_beta_fraction(&mut self, f_beta: f64) {
        let h = self.build_hamiltonian(f_beta);
        let (evals, evecs) = jacobi_symmetric_eigen(6, &h);
        let mut order: Vec<usize> = (0..6).collect();
        order.sort_by(|&a, &b| evals[a].partial_cmp(&evals[b]).unwrap());
        for (rank, &idx) in order.iter().enumerate() {
            self.eigenfreqs[rank] = evals[idx];
        }

        let mut branch_scores: Vec<(usize, f64)> = order
            .iter()
            .map(|&idx| {
                let v = &evecs[idx];
                (idx, v[0] * v[0] + v[5] * v[5])
            })
            .collect();
        branch_scores.sort_by(|a, b| b.1.partial_cmp(&a.1).unwrap());

        let idx_a = branch_scores[0].0;
        let idx_b = branch_scores[1].0;
        for col in 0..6 {
            self.frame[col] = C64::new(evecs[idx_a][col], 0.0);
            self.frame[6 + col] = C64::new(evecs[idx_b][col], 0.0);
        }
    }

    pub fn cooperativity(&self, f_beta: f64) -> f64 {
        let g_beta_sq = self.g0_cm1 * self.g0_cm1 * f_beta.clamp(0.0, 1.0);
        (4.0 * g_beta_sq) / (self.gamma_pl * self.gamma_vib)
    }

    pub fn rabi_splitting_cm1(&self, f_beta: f64) -> f64 {
        let h = self.build_hamiltonian(f_beta);
        let (evals, evecs) = jacobi_symmetric_eigen(6, &h);
        let mut scored: Vec<(f64, f64)> = (0..6)
            .map(|i| {
                let v = &evecs[i];
                (evals[i], v[0] * v[0] + v[5] * v[5])
            })
            .collect();
        scored.sort_by(|a, b| b.1.partial_cmp(&a.1).unwrap());
        (scored[0].0 - scored[1].0).abs()
    }

    pub fn stiefel_orthogonality_error(&self) -> f64 {
        let n0: f64 = (0..6).map(|j| self.frame[j].norm_sqr()).sum();
        let n1: f64 = (0..6).map(|j| self.frame[6 + j].norm_sqr()).sum();
        let mut dot = C64::ZERO;
        for j in 0..6 {
            dot += self.frame[j].conj() * self.frame[6 + j];
        }
        ((n0 - 1.0).powi(2) + (n1 - 1.0).powi(2) + 2.0 * dot.norm_sqr()).sqrt()
    }

    pub fn max_plucker_residual(&self) -> f64 {
        let d = |a: usize, b: usize| {
            self.frame[a] * self.frame[6 + b] - self.frame[b] * self.frame[6 + a]
        };
        let mut max_res = 0.0_f64;
        for a in 0..6 {
            for b in (a + 1)..6 {
                for c in (b + 1)..6 {
                    for e in (c + 1)..6 {
                        let res = (d(a, b) * d(c, e) - d(a, c) * d(b, e) + d(a, e) * d(b, c)).norm();
                        if res > max_res {
                            max_res = res;
                        }
                    }
                }
            }
        }
        max_res
    }

    pub fn qfim_beta_sensitivity(&self, f_beta: f64, eps: f64) -> f64 {
        let mut s_plus = self.clone();
        let mut s_minus = self.clone();
        let mut s_mid = self.clone();
        s_plus.solve_for_beta_fraction((f_beta + eps).min(1.0));
        s_minus.solve_for_beta_fraction((f_beta - eps).max(0.0));
        s_mid.solve_for_beta_fraction(f_beta);

        // Align eigenvector signs with s_mid to avoid arbitrary sign flips in central diff
        for row in 0..2 {
            let dot_p: f64 = (0..6)
                .map(|c| s_mid.frame[row * 6 + c].re * s_plus.frame[row * 6 + c].re)
                .sum();
            if dot_p < 0.0 {
                for c in 0..6 {
                    s_plus.frame[row * 6 + c] = -s_plus.frame[row * 6 + c];
                }
            }
            let dot_m: f64 = (0..6)
                .map(|c| s_mid.frame[row * 6 + c].re * s_minus.frame[row * 6 + c].re)
                .sum();
            if dot_m < 0.0 {
                for c in 0..6 {
                    s_minus.frame[row * 6 + c] = -s_minus.frame[row * 6 + c];
                }
            }
        }

        let mut dw = [C64::ZERO; 12];
        for i in 0..12 {
            dw[i] = (s_plus.frame[i] - s_minus.frame[i]).scale(1.0 / (2.0 * eps));
        }

        // Compute 4 * Tr(dW (I - W^H W) dW^H) = 4 * (||dW||_F^2 - ||dW W^H||_F^2)
        let dw_norm_sq: f64 = dw.iter().map(|z| z.norm_sqr()).sum();
        let mut dww_norm_sq = 0.0;
        for r1 in 0..2 {
            for r2 in 0..2 {
                let mut acc = C64::ZERO;
                for c in 0..6 {
                    acc += dw[r1 * 6 + c] * s_mid.frame[r2 * 6 + c].conj();
                }
                dww_norm_sq += acc.norm_sqr();
            }
        }
        4.0 * (dw_norm_sq - dww_norm_sq).max(0.0)
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl MoirePolaritonGr26 {
    #[new]
    #[pyo3(signature = (g0_cm1 = 22.0, gamma_pl = 12.0, gamma_vib = 10.0, tm_cm1 = 4.0))]
    fn py_new(g0_cm1: f64, gamma_pl: f64, gamma_vib: f64, tm_cm1: f64) -> Self {
        Self::new(g0_cm1, gamma_pl, gamma_vib, tm_cm1)
    }

    #[pyo3(name = "solve_for_beta_fraction")]
    fn py_solve_for_beta_fraction(&mut self, f_beta: f64) {
        self.solve_for_beta_fraction(f_beta);
    }

    #[pyo3(name = "cooperativity")]
    fn py_cooperativity(&self, f_beta: f64) -> f64 {
        self.cooperativity(f_beta)
    }

    #[pyo3(name = "rabi_splitting_cm1")]
    fn py_rabi_splitting_cm1(&self, f_beta: f64) -> f64 {
        self.rabi_splitting_cm1(f_beta)
    }

    #[pyo3(name = "stiefel_orthogonality_error")]
    fn py_stiefel_orthogonality_error(&self) -> f64 {
        self.stiefel_orthogonality_error()
    }

    #[pyo3(name = "max_plucker_residual")]
    fn py_max_plucker_residual(&self) -> f64 {
        self.max_plucker_residual()
    }

    #[pyo3(name = "qfim_beta_sensitivity")]
    fn py_qfim_beta_sensitivity(&self, f_beta: f64, eps: f64) -> f64 {
        self.qfim_beta_sensitivity(f_beta, eps)
    }
}
