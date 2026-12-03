//! `BIO-QCI-04`: `Gr_C(3, 12)` β-Hairpin Quantum Mpemba Folding Simulator &
//! Givens-rotation `U_siphon` Liouvillian slow-trap optimizer.

use crate::bio::c64::{C64, jacobi_symmetric_eigen};

#[cfg(feature = "python")]
use pyo3::prelude::*;

fn mat_mul(n: usize, a: &[C64], b: &[C64]) -> Vec<C64> {
    let mut out = vec![C64::ZERO; n * n];
    for r in 0..n {
        for k in 0..n {
            let ark = a[r * n + k];
            if ark.norm_sqr() == 0.0 {
                continue;
            }
            for c in 0..n {
                out[r * n + c] += ark * b[k * n + c];
            }
        }
    }
    out
}

fn mat_adj(n: usize, a: &[C64]) -> Vec<C64> {
    let mut out = vec![C64::ZERO; n * n];
    for r in 0..n {
        for c in 0..n {
            out[c * n + r] = a[r * n + c].conj();
        }
    }
    out
}

fn mat_trace(n: usize, a: &[C64]) -> C64 {
    let mut tr = C64::ZERO;
    for i in 0..n {
        tr += a[i * n + i];
    }
    tr
}

/// Computes `|Tr(L_2^dag U rho_hot U^dag)|` and optimizes a Givens-rotation unitary
/// `U_siphon` to suppress overlap with the slow misfolded trap mode `L_2`.
pub fn optimize_mpemba_siphon(
    n: usize,
    rho_hot: &[C64],
    left_trap_mode_l2: &[C64],
    iters: usize,
) -> (Vec<C64>, f64) {
    let mut u_best = vec![C64::ZERO; n * n];
    for i in 0..n {
        u_best[i * n + i] = C64::ONE;
    }
    let l2_adj = mat_adj(n, left_trap_mode_l2);

    let overlap = |u: &[C64]| -> f64 {
        let u_adj = mat_adj(n, u);
        let tmp = mat_mul(n, u, rho_hot);
        let rotated = mat_mul(n, &tmp, &u_adj);
        let prod = mat_mul(n, &l2_adj, &rotated);
        mat_trace(n, &prod).norm()
    };

    let mut best_overlap = overlap(&u_best);
    if n < 3 {
        return (u_best, best_overlap);
    }

    for step in 0..iters {
        let k = 2 + (step % (n - 2));
        for &sign in &[1.0_f64, -1.0_f64] {
            let theta = sign * (0.25 / (1.0 + 0.02 * (step as f64)));
            let phi = 0.1 * ((step as f64 * 0.19).sin());
            let mut g = vec![C64::ZERO; n * n];
            for i in 0..n {
                g[i * n + i] = C64::ONE;
            }
            let c = C64::new(theta.cos(), 0.0);
            let s = C64::from_polar(theta.sin(), phi);
            g[n + 1] = c;
            g[k * n + k] = c;
            g[n + k] = -s.conj();
            g[k * n + 1] = s;

            let u_cand = mat_mul(n, &g, &u_best);
            let cand_overlap = overlap(&u_cand);
            if cand_overlap < best_overlap {
                best_overlap = cand_overlap;
                u_best = u_cand;
            }
        }
    }
    (u_best, best_overlap)
}

/// Trace distance `0.5 * ||A - B||_1` for Hermitian density matrices (real-symmetric or Hermitian via `2n × 2n` lift).
pub fn trace_distance_hermitian(n: usize, a: &[C64], b: &[C64]) -> f64 {
    let mut real_lift = vec![0.0; (2 * n) * (2 * n)];
    for r in 0..n {
        for c in 0..n {
            let d = a[r * n + c] - b[r * n + c];
            real_lift[r * (2 * n) + c] = d.re;
            real_lift[r * (2 * n) + (n + c)] = -d.im;
            real_lift[(n + r) * (2 * n) + c] = d.im;
            real_lift[(n + r) * (2 * n) + (n + c)] = d.re;
        }
    }
    let (evals, _) = jacobi_symmetric_eigen(2 * n, &real_lift);
    // Each eigenvalue of the Hermitian matrix appears twice in the 2n x 2n real lift
    0.25 * evals.iter().map(|e| e.abs()).sum::<f64>()
}

/// CPU reference GKSL Lindblad RK2 step matching `web/shaders/gksl_mpemba.wgsl`:
/// fast relaxation `gamma_fold` from states `k >= 2` to native state `0`,
/// slow relaxation `gamma_trap` from misfolded trap state `1` to native state `0`.
pub fn step_gksl_mpemba_rk2(
    n: usize,
    rho: &[C64],
    gamma_fold: f64,
    gamma_trap: f64,
    dt: f64,
    steps: usize,
) -> Vec<C64> {
    let rhs = |r: &[C64]| -> Vec<C64> {
        let mut dr = vec![C64::ZERO; n * n];
        for k in 1..n {
            let gamma = if k == 1 { gamma_trap } else { gamma_fold };
            // Jump operator L_k = sqrt(gamma) |0><k|
            // L rho L^dag = gamma * rho_{kk} |0><0|
            dr[0] += r[k * n + k].scale(gamma);
            // -0.5 {L^dag L, rho} = -0.5 * gamma (|k><k| rho + rho |k><k|)
            for j in 0..n {
                dr[k * n + j] -= r[k * n + j].scale(0.5 * gamma);
                dr[j * n + k] -= r[j * n + k].scale(0.5 * gamma);
            }
        }
        dr
    };

    let mut cur = rho.to_vec();
    for _ in 0..steps {
        let k1 = rhs(&cur);
        let mid: Vec<C64> = cur
            .iter()
            .zip(k1.iter())
            .map(|(&a, &b)| a + b.scale(0.5 * dt))
            .collect();
        let k2 = rhs(&mid);
        for i in 0..(n * n) {
            cur[i] += k2[i].scale(dt);
        }
    }
    cur
}

/// Summary metrics for `BIO-QCI-04` Mpemba folding crossover.
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct MpembaFoldingAudit {
    pub trace_err: f64,
    pub hermiticity_err: f64,
    pub trap_overlap_before: f64,
    pub trap_overlap_after: f64,
    pub d_hot_siphoned: f64,
    pub d_warm_unsiphoned: f64,
    pub mpemba_crossover: bool,
}

#[cfg(feature = "python")]
#[pymethods]
impl MpembaFoldingAudit {
    #[getter]
    fn trace_err(&self) -> f64 {
        self.trace_err
    }
    #[getter]
    fn hermiticity_err(&self) -> f64 {
        self.hermiticity_err
    }
    #[getter]
    fn trap_overlap_before(&self) -> f64 {
        self.trap_overlap_before
    }
    #[getter]
    fn trap_overlap_after(&self) -> f64 {
        self.trap_overlap_after
    }
    #[getter]
    fn d_hot_siphoned(&self) -> f64 {
        self.d_hot_siphoned
    }
    #[getter]
    fn d_warm_unsiphoned(&self) -> f64 {
        self.d_warm_unsiphoned
    }
    #[getter]
    fn mpemba_crossover(&self) -> bool {
        self.mpemba_crossover
    }
}

/// Runs the deterministic `BIO-QCI-04` 12-state β-hairpin Mpemba benchmark.
pub fn run_mpemba_hairpin_benchmark(
    n: usize,
    gamma_fold: f64,
    gamma_trap: f64,
    dt: f64,
    steps: usize,
    siphon_iters: usize,
) -> MpembaFoldingAudit {
    let mut rho_native = vec![C64::ZERO; n * n];
    rho_native[0] = C64::ONE;

    // Hot state: initially higher trap + excited population (further from native)
    let mut rho_hot = vec![C64::ZERO; n * n];
    rho_hot[0] = C64::new(0.05, 0.0);
    rho_hot[n + 1] = C64::new(0.45, 0.0);
    let rem_hot = 0.50 / ((n - 2) as f64);
    for k in 2..n {
        rho_hot[k * n + k] = C64::new(rem_hot, 0.0);
    }

    // Warm state: closer to native initially, but carries 0.35 slow-trap population
    let mut rho_warm = vec![C64::ZERO; n * n];
    rho_warm[0] = C64::new(0.45, 0.0);
    rho_warm[n + 1] = C64::new(0.35, 0.0);
    let rem_warm = 0.20 / ((n - 2) as f64);
    for k in 2..n {
        rho_warm[k * n + k] = C64::new(rem_warm, 0.0);
    }

    let mut l2 = vec![C64::ZERO; n * n];
    l2[n + 1] = C64::ONE;
    let trap_overlap_before = rho_hot[n + 1].norm();

    let (u_siphon, trap_overlap_after) = optimize_mpemba_siphon(n, &rho_hot, &l2, siphon_iters);
    let u_adj = mat_adj(n, &u_siphon);
    let rho_hot_siphoned_0 = mat_mul(n, &mat_mul(n, &u_siphon, &rho_hot), &u_adj);

    let rho_hot_t = step_gksl_mpemba_rk2(n, &rho_hot_siphoned_0, gamma_fold, gamma_trap, dt, steps);
    let rho_warm_t = step_gksl_mpemba_rk2(n, &rho_warm, gamma_fold, gamma_trap, dt, steps);

    let trace_err = (mat_trace(n, &rho_hot_t) - C64::ONE).norm();
    let mut herm_sq = 0.0;
    for r in 0..n {
        for c in 0..n {
            herm_sq += (rho_hot_t[r * n + c] - rho_hot_t[c * n + r].conj()).norm_sqr();
        }
    }
    let hermiticity_err = herm_sq.sqrt();
    let d_hot_siphoned = trace_distance_hermitian(n, &rho_hot_t, &rho_native);
    let d_warm_unsiphoned = trace_distance_hermitian(n, &rho_warm_t, &rho_native);

    MpembaFoldingAudit {
        trace_err,
        hermiticity_err,
        trap_overlap_before,
        trap_overlap_after,
        d_hot_siphoned,
        d_warm_unsiphoned,
        mpemba_crossover: d_hot_siphoned < d_warm_unsiphoned,
    }
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (n = 12, gamma_fold = 0.8, gamma_trap = 0.15, dt = 0.01, steps = 300, siphon_iters = 200))]
pub fn py_run_mpemba_hairpin_benchmark(
    n: usize,
    gamma_fold: f64,
    gamma_trap: f64,
    dt: f64,
    steps: usize,
    siphon_iters: usize,
) -> MpembaFoldingAudit {
    run_mpemba_hairpin_benchmark(n, gamma_fold, gamma_trap, dt, steps, siphon_iters)
}
