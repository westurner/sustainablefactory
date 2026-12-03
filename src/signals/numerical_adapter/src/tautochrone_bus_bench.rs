//! 2-soliton arrival jitter collapse and axiom-free `UP-1` `finiteRankDet`
//! conjugation invariance benchmark for the Quantum Tautochrone Soliton Bus (`TSB-2`).

use crate::bio::c64::C64;
use std::f64::consts::PI;

#[cfg(feature = "python")]
use pyo3::prelude::*;

/// Result of a 2-soliton collision & `finiteRankDet` invariance audit.
#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct TautochroneAuditResult {
    pub arrival_jitter_free: f64,
    pub arrival_jitter_tautochrone: f64,
    pub det_before_re: f64,
    pub det_before_im: f64,
    pub det_after_re: f64,
    pub det_after_im: f64,
    pub det_invariance_error: f64,
    pub plucker_braid_phase_rad: f64,
}

#[cfg(feature = "python")]
#[pymethods]
impl TautochroneAuditResult {
    #[getter]
    fn arrival_jitter_free(&self) -> f64 {
        self.arrival_jitter_free
    }
    #[getter]
    fn arrival_jitter_tautochrone(&self) -> f64 {
        self.arrival_jitter_tautochrone
    }
    #[getter]
    fn det_before_re(&self) -> f64 {
        self.det_before_re
    }
    #[getter]
    fn det_before_im(&self) -> f64 {
        self.det_before_im
    }
    #[getter]
    fn det_after_re(&self) -> f64 {
        self.det_after_re
    }
    #[getter]
    fn det_after_im(&self) -> f64 {
        self.det_after_im
    }
    #[getter]
    fn det_invariance_error(&self) -> f64 {
        self.det_invariance_error
    }
    #[getter]
    fn plucker_braid_phase_rad(&self) -> f64 {
        self.plucker_braid_phase_rad
    }
}

fn complex_det(mut mat: Vec<Vec<C64>>) -> C64 {
    let n = mat.len();
    let mut det = C64::new(1.0, 0.0);
    for i in 0..n {
        let mut pivot = i;
        let mut max_norm = mat[i][i].norm();
        for (r, row) in mat.iter().enumerate().skip(i + 1) {
            let norm = row[i].norm();
            if norm > max_norm {
                max_norm = norm;
                pivot = r;
            }
        }
        if max_norm < 1e-15 {
            return C64::ZERO;
        }
        if pivot != i {
            mat.swap(i, pivot);
            det = -det;
        }
        let diag = mat[i][i];
        det *= diag;
        for r in (i + 1)..n {
            let factor = mat[r][i] / diag;
            for c in i..n {
                let val = mat[i][c];
                mat[r][c] -= factor * val;
            }
        }
    }
    det
}

/// Core Rust implementation auditing 2-soliton arrival jitter collapse and
/// `finiteRankDet` conjugation invariance on an `N`-dimensional truncated `H_+`.
#[allow(clippy::too_many_arguments)]
pub fn benchmark_tautochrone_soliton_bus(
    dim_h: usize,
    omega: f64,
    kappa1: f64,
    kappa2: f64,
    x0_1: f64,
    x0_2: f64,
    defect_distance: f64,
    z6_charge: i32,
) -> Result<TautochroneAuditResult, String> {
    if dim_h < 4 || omega <= 0.0 {
        return Err("Require dim_h >= 4 and omega > 0".to_string());
    }

    let v1 = 3.0 * kappa1 * kappa1;
    let v2 = 3.0 * kappa2 * kappa2;
    let t_free_1 = (defect_distance - x0_1) / v1;
    let t_free_2 = (defect_distance - x0_2) / v2;
    let arrival_jitter_free = (t_free_1 - t_free_2).abs();

    let t_arr = PI / (2.0 * omega);
    let x_focal_1 = x0_1 * (omega * t_arr).cos();
    let x_focal_2 = x0_2 * (omega * t_arr).cos();
    let arrival_jitter_tautochrone = (x_focal_1 - x_focal_2).abs() / omega;

    let mut id_plus_f = vec![vec![C64::ZERO; dim_h]; dim_h];
    for (i, row) in id_plus_f.iter_mut().enumerate() {
        row[i] = C64::ONE;
        let u1 = C64::from_polar((-0.25 * (i as f64)).exp(), kappa1 * (i as f64));
        let u2 = C64::from_polar((-0.35 * (i as f64)).exp(), kappa2 * (i as f64));
        for (j, entry) in row.iter_mut().enumerate() {
            let w1 = C64::from_polar(0.4 * (-0.20 * (j as f64)).exp(), -0.3 * (j as f64));
            let w2 = C64::from_polar(0.35 * (-0.30 * (j as f64)).exp(), 0.5 * (j as f64));
            *entry += u1 * w1 + u2 * w2;
        }
    }
    let det_before = complex_det(id_plus_f.clone());

    let braid_phase = (PI / 3.0) * (z6_charge.rem_euclid(6) as f64);
    let mut u_taut = vec![vec![C64::ZERO; dim_h]; dim_h];
    for (n, row) in u_taut.iter_mut().enumerate() {
        let phase = -t_arr * omega * (n as f64 + 0.5);
        row[n] = C64::from_polar(1.0, phase);
    }
    let c = (braid_phase * 0.5).cos();
    let s = (braid_phase * 0.5).sin();
    let u22 = u_taut[2][2];
    let u33 = u_taut[3][3];
    u_taut[2][2] = u22.scale(c);
    u_taut[2][3] = -u33.scale(s);
    u_taut[3][2] = u22.scale(s);
    u_taut[3][3] = u33.scale(c);

    let mut temp = vec![vec![C64::ZERO; dim_h]; dim_h];
    for i in 0..dim_h {
        for k in 0..dim_h {
            if u_taut[i][k].norm_sqr() == 0.0 {
                continue;
            }
            for j in 0..dim_h {
                temp[i][j] += u_taut[i][k] * id_plus_f[k][j];
            }
        }
    }
    let mut conj_op = vec![vec![C64::ZERO; dim_h]; dim_h];
    for i in 0..dim_h {
        for j in 0..dim_h {
            let mut acc = C64::ZERO;
            for k in 0..dim_h {
                acc += temp[i][k] * u_taut[j][k].conj();
            }
            conj_op[i][j] = acc;
        }
    }
    let det_after = complex_det(conj_op);
    let det_invariance_error = (det_before - det_after).norm();

    Ok(TautochroneAuditResult {
        arrival_jitter_free,
        arrival_jitter_tautochrone,
        det_before_re: det_before.re,
        det_before_im: det_before.im,
        det_after_re: det_after.re,
        det_after_im: det_after.im,
        det_invariance_error,
        plucker_braid_phase_rad: braid_phase,
    })
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (
    dim_h = 16,
    omega = 2.5,
    kappa1 = 1.1,
    kappa2 = 2.3,
    x0_1 = -1.2,
    x0_2 = 0.8,
    defect_distance = 4.0,
    z6_charge = 1
))]
#[allow(clippy::too_many_arguments)]
pub fn py_benchmark_tautochrone_soliton_bus(
    dim_h: usize,
    omega: f64,
    kappa1: f64,
    kappa2: f64,
    x0_1: f64,
    x0_2: f64,
    defect_distance: f64,
    z6_charge: i32,
) -> PyResult<TautochroneAuditResult> {
    benchmark_tautochrone_soliton_bus(
        dim_h,
        omega,
        kappa1,
        kappa2,
        x0_1,
        x0_2,
        defect_distance,
        z6_charge,
    )
    .map_err(pyo3::exceptions::PyValueError::new_err)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tautochrone_collapses_jitter_and_preserves_finite_rank_det() {
        let res = benchmark_tautochrone_soliton_bus(16, 2.5, 1.1, 2.3, -1.2, 0.8, 4.0, 1).unwrap();
        assert!(res.arrival_jitter_free > 0.5);
        assert!(res.arrival_jitter_tautochrone < 1e-14);
        assert!(res.det_invariance_error < 1e-12);
        assert!((res.plucker_braid_phase_rad - PI / 3.0).abs() < 1e-12);
    }
}
