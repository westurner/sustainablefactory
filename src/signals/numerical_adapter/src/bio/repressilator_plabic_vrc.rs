//! `BIO-QCI-01`: 3-Gene Cyclic Repressilator (`TetR -| cI -| LacI -| TetR`)
//! + latent chromatin channel on `Gr_C(2, 4)` with RK4 Hill-ODE and mid-cycle
//! CRISPRi Lüders–Jeffrey subspace conditioning.

use crate::bio::c64::C64;

#[cfg(feature = "python")]
use pyo3::prelude::*;

#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct Gr24RepressilatorSim {
    frame: [C64; 8],
    state: [f64; 4],
    kd: [f64; 3],
    alpha_max: f64,
    alpha_0: f64,
    hill_n: f64,
    decay_rate: f64,
}

impl Gr24RepressilatorSim {
    pub fn new(kd_vals: [f64; 3], hill_n: f64, alpha_max: f64) -> Self {
        let mut sim = Self {
            frame: [C64::ZERO; 8],
            state: [4.0, 0.5, 0.2, 0.85],
            kd: kd_vals,
            alpha_max,
            alpha_0: 0.05,
            hill_n,
            decay_rate: 1.0,
        };
        sim.sync_frame_from_state();
        sim
    }

    pub fn sync_frame_from_state(&mut self) {
        for i in 0..4 {
            self.frame[i] = C64::new(self.state[i].max(1e-9).sqrt(), 0.0);
        }
        let phase = std::f64::consts::FRAC_PI_3;
        for target in 0..3 {
            let repressor = (target + 2) % 3;
            let x = self.state[repressor].max(1e-9);
            let k = self.kd[repressor];
            let jac = (self.hill_n * x.powf(self.hill_n - 1.0))
                / (k.powf(self.hill_n) + x.powf(self.hill_n));
            self.frame[4 + target] =
                C64::from_polar(jac * self.state[3], phase * (target as f64 + 1.0));
        }
        self.frame[7] = C64::new(self.state[3].sqrt(), 0.25);
        self.orthonormalize();
    }

    fn orthonormalize(&mut self) {
        let n0: f64 = (0..4)
            .map(|j| self.frame[j].norm_sqr())
            .sum::<f64>()
            .sqrt()
            .max(1e-12);
        for j in 0..4 {
            self.frame[j] /= n0;
        }
        let mut dot = C64::ZERO;
        for j in 0..4 {
            dot += self.frame[j].conj() * self.frame[4 + j];
        }
        for j in 0..4 {
            self.frame[4 + j] -= dot * self.frame[j];
        }
        let n1: f64 = (0..4)
            .map(|j| self.frame[4 + j].norm_sqr())
            .sum::<f64>()
            .sqrt()
            .max(1e-12);
        for j in 0..4 {
            self.frame[4 + j] /= n1;
        }
    }

    fn rhs(&self, y: &[f64; 4]) -> [f64; 4] {
        let chrom = y[3].clamp(0.0, 1.0);
        let mut dy = [0.0; 4];
        for i in 0..3 {
            let rep_idx = (i + 2) % 3;
            let ratio = (y[rep_idx].max(0.0) / self.kd[rep_idx]).powf(self.hill_n);
            let txn = chrom * (self.alpha_0 + self.alpha_max / (1.0 + ratio));
            dy[i] = txn - self.decay_rate * y[i];
        }
        dy[3] = 0.05 * (0.85 - y[3]);
        dy
    }

    pub fn step_rk4(&mut self, dt: f64, steps: usize) {
        for _ in 0..steps {
            let y = self.state;
            let k1 = self.rhs(&y);
            let y2 = [
                y[0] + 0.5 * dt * k1[0],
                y[1] + 0.5 * dt * k1[1],
                y[2] + 0.5 * dt * k1[2],
                y[3] + 0.5 * dt * k1[3],
            ];
            let k2 = self.rhs(&y2);
            let y3 = [
                y[0] + 0.5 * dt * k2[0],
                y[1] + 0.5 * dt * k2[1],
                y[2] + 0.5 * dt * k2[2],
                y[3] + 0.5 * dt * k2[3],
            ];
            let k3 = self.rhs(&y3);
            let y4 = [
                y[0] + dt * k3[0],
                y[1] + dt * k3[1],
                y[2] + dt * k3[2],
                y[3] + dt * k3[3],
            ];
            let k4 = self.rhs(&y4);
            for i in 0..4 {
                self.state[i] =
                    (y[i] + (dt / 6.0) * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i])).max(1e-6);
            }
        }
        self.sync_frame_from_state();
    }

    pub fn channel_marginal(&self, target_idx: usize) -> f64 {
        0.5 * (self.frame[target_idx].norm_sqr() + self.frame[4 + target_idx].norm_sqr())
    }

    pub fn apply_crispri_jeffrey(&mut self, target_idx: usize, efficiency: f64) {
        let p0 = self.channel_marginal(target_idx);
        let p1 = (p0 * (1.0 - efficiency)).clamp(1e-9, 1.0 - 1e-9);
        let s_target = (p1 / p0).sqrt();
        let s_perp = ((1.0 - p1) / (1.0 - p0)).sqrt();

        for row in 0..2 {
            for col in 0..4 {
                let idx = row * 4 + col;
                self.frame[idx] =
                    self.frame[idx].scale(if col == target_idx { s_target } else { s_perp });
            }
        }
        self.orthonormalize();
        self.state[target_idx] *= 1.0 - efficiency;
        if target_idx < 3 {
            self.kd[target_idx] *= 1.0 + 2.0 * efficiency;
        }
    }

    pub fn klein_quadric_residual(&self) -> f64 {
        let d = |a: usize, b: usize| self.frame[a] * self.frame[4 + b] - self.frame[b] * self.frame[4 + a];
        (d(0, 1) * d(2, 3) - d(0, 2) * d(1, 3) + d(0, 3) * d(1, 2)).norm()
    }

    pub fn stiefel_orthogonality_error(&self) -> f64 {
        let n0: f64 = (0..4).map(|j| self.frame[j].norm_sqr()).sum();
        let n1: f64 = (0..4).map(|j| self.frame[4 + j].norm_sqr()).sum();
        let mut dot = C64::ZERO;
        for j in 0..4 {
            dot += self.frame[j].conj() * self.frame[4 + j];
        }
        (n0 - 1.0).abs() + (n1 - 1.0).abs() + dot.norm()
    }

    pub fn get_state(&self) -> Vec<f64> {
        self.state.to_vec()
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl Gr24RepressilatorSim {
    #[new]
    #[pyo3(signature = (kd_vals = [1.0, 1.0, 1.0], hill_n = 2.5, alpha_max = 12.0))]
    fn py_new(kd_vals: [f64; 3], hill_n: f64, alpha_max: f64) -> Self {
        Self::new(kd_vals, hill_n, alpha_max)
    }

    #[pyo3(name = "sync_frame_from_state")]
    fn py_sync_frame_from_state(&mut self) {
        self.sync_frame_from_state();
    }

    #[pyo3(name = "step_rk4")]
    fn py_step_rk4(&mut self, dt: f64, steps: usize) {
        self.step_rk4(dt, steps);
    }

    #[pyo3(name = "apply_crispri_jeffrey")]
    fn py_apply_crispri_jeffrey(&mut self, target_idx: usize, efficiency: f64) {
        self.apply_crispri_jeffrey(target_idx, efficiency);
    }

    #[pyo3(name = "channel_marginal")]
    fn py_channel_marginal(&self, target_idx: usize) -> f64 {
        self.channel_marginal(target_idx)
    }

    #[pyo3(name = "klein_quadric_residual")]
    fn py_klein_quadric_residual(&self) -> f64 {
        self.klein_quadric_residual()
    }

    #[pyo3(name = "stiefel_orthogonality_error")]
    fn py_stiefel_orthogonality_error(&self) -> f64 {
        self.stiefel_orthogonality_error()
    }

    #[pyo3(name = "get_state")]
    fn py_get_state(&self) -> Vec<f64> {
        self.get_state()
    }
}
