//! `BIO-QCI-14`: 80 Layer-Group Orbifold `G-EBR` solver on `Q_4 = Gr_C(2, 4)`
//! for Sawaya & Eisenberg's 8 cross-β amyloid steric-zipper symmetry classes.

use crate::bio::c64::C64;

#[cfg(feature = "python")]
use pyo3::prelude::*;

#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct StericZipperPolymorph {
    pub class_id: u8,
    pub layer_group: String,
    pub is_parallel: bool,
    pub face_to_face: bool,
    pub up_up: bool,
    pub energy_kcal_mol: f64,
    pub klein_residual: f64,
    pub stiefel_error: f64,
    pub equivariance_err: f64,
}

#[cfg(feature = "python")]
#[pymethods]
impl StericZipperPolymorph {
    #[getter]
    fn class_id(&self) -> u8 {
        self.class_id
    }
    #[getter]
    fn layer_group(&self) -> String {
        self.layer_group.clone()
    }
    #[getter]
    fn is_parallel(&self) -> bool {
        self.is_parallel
    }
    #[getter]
    fn face_to_face(&self) -> bool {
        self.face_to_face
    }
    #[getter]
    fn up_up(&self) -> bool {
        self.up_up
    }
    #[getter]
    fn energy_kcal_mol(&self) -> f64 {
        self.energy_kcal_mol
    }
    #[getter]
    fn klein_residual(&self) -> f64 {
        self.klein_residual
    }
    #[getter]
    fn stiefel_error(&self) -> f64 {
        self.stiefel_error
    }
    #[getter]
    fn equivariance_err(&self) -> f64 {
        self.equivariance_err
    }
}

#[derive(Clone, Copy)]
struct SequenceProfile {
    polar_ladder: f64,
    hydrophobic_pack: f64,
    terminal_charge: f64,
}

fn profile_from_sequence(seq: &str) -> SequenceProfile {
    let n = seq.len().max(1) as f64;
    let mut polar = 0.0;
    let mut hydro = 0.0;
    let mut charge = 0.0;
    for ch in seq.chars() {
        match ch.to_ascii_uppercase() {
            'N' | 'Q' | 'S' | 'T' | 'Y' => polar += 1.0,
            'V' | 'L' | 'I' | 'F' | 'A' | 'M' | 'W' => hydro += 1.0,
            'K' | 'R' | 'D' | 'E' => charge += 1.0,
            _ => {}
        }
    }
    SequenceProfile {
        polar_ladder: polar / n,
        hydrophobic_pack: hydro / n,
        terminal_charge: charge / n,
    }
}

fn orthonormalize(w: &mut [C64; 8]) {
    let n0: f64 = (0..4).map(|j| w[j].norm_sqr()).sum::<f64>().sqrt().max(1e-12);
    for j in 0..4 {
        w[j] /= n0;
    }
    let mut dot = C64::ZERO;
    for j in 0..4 {
        dot += w[j].conj() * w[4 + j];
    }
    for j in 0..4 {
        w[4 + j] -= dot * w[j];
    }
    let n1: f64 = (0..4)
        .map(|j| w[4 + j].norm_sqr())
        .sum::<f64>()
        .sqrt()
        .max(1e-12);
    for j in 0..4 {
        w[4 + j] /= n1;
    }
}

fn plucker(w: &[C64; 8], a: usize, b: usize) -> C64 {
    w[a] * w[4 + b] - w[b] * w[4 + a]
}

fn klein_quadric_residual(w: &[C64; 8]) -> f64 {
    (plucker(w, 0, 1) * plucker(w, 2, 3)
        - plucker(w, 0, 2) * plucker(w, 1, 3)
        + plucker(w, 0, 3) * plucker(w, 1, 2))
    .norm()
}

fn stiefel_error(w: &[C64; 8]) -> f64 {
    let n0: f64 = (0..4).map(|j| w[j].norm_sqr()).sum();
    let n1: f64 = (0..4).map(|j| w[4 + j].norm_sqr()).sum();
    let mut dot = C64::ZERO;
    for j in 0..4 {
        dot += w[j].conj() * w[4 + j];
    }
    ((n0 - 1.0).powi(2) + (n1 - 1.0).powi(2) + 2.0 * dot.norm_sqr()).sqrt()
}

fn apply_layer_group_generator(w: &[C64; 8], is_parallel: bool, f2f: bool) -> [C64; 8] {
    let mut out = [C64::ZERO; 8];
    let phase_hb = if is_parallel { 1.0 } else { -1.0 };
    for r in 0..2 {
        out[r * 4] = w[r * 4 + 1].scale(phase_hb);
        out[r * 4 + 1] = w[r * 4].scale(phase_hb);
        if f2f {
            out[r * 4 + 2] = w[r * 4 + 3];
            out[r * 4 + 3] = w[r * 4 + 2];
        } else {
            out[r * 4 + 2] = -w[r * 4 + 2];
            out[r * 4 + 3] = -w[r * 4 + 3];
        }
    }
    out
}

fn zipper_energy(
    w: &[C64; 8],
    prof: SequenceProfile,
    is_parallel: bool,
    f2f: bool,
    up_up: bool,
) -> f64 {
    let d01_sq = plucker(w, 0, 1).norm_sqr();
    let d23_sq = plucker(w, 2, 3).norm_sqr();
    let twist_sym = plucker(w, 0, 2).norm_sqr()
        + plucker(w, 1, 3).norm_sqr()
        + plucker(w, 0, 3).norm_sqr()
        + plucker(w, 1, 2).norm_sqr();

    let e_hb = if is_parallel {
        (-6.2 - 5.5 * prof.polar_ladder + 12.0 * prof.terminal_charge) * d01_sq
    } else {
        (-6.8 - 1.5 * prof.polar_ladder - 4.0 * prof.terminal_charge) * d01_sq
    };

    let f2f_factor = if f2f { 1.15 } else { 0.95 };
    let ud_factor = if up_up { 1.05 } else { 1.00 };
    let e_zip = -4.5 * prof.hydrophobic_pack * f2f_factor * ud_factor * d23_sq;
    let e_strain = 1.8 * twist_sym;
    e_hb + e_zip + e_strain
}

#[cfg_attr(feature = "python", pyclass)]
#[derive(Clone, Debug)]
pub struct AmyloidOrbifoldGEBR {
    lr: f64,
    max_iters: usize,
}

impl AmyloidOrbifoldGEBR {
    pub fn new(lr: f64, max_iters: usize) -> Self {
        Self { lr, max_iters }
    }

    pub fn enumerate_polymorphs(&self, sequence: &str) -> Vec<StericZipperPolymorph> {
        let prof = profile_from_sequence(sequence);
        let classes: [(u8, &str, bool, bool, bool); 8] = [
            (1, "L_4 (p2_1)", true, true, true),
            (2, "L_1 (p1)", true, false, true),
            (3, "L_8 (p112)", true, true, false),
            (4, "L_2 (p-1)", true, false, false),
            (5, "L_9 (p112_1)", false, true, true),
            (6, "L_1 (p1-ap)", false, false, true),
            (7, "L_21 (p2_12_12)", false, true, false),
            (8, "L_20 (p2_122)", false, false, false),
        ];

        let mut results = Vec::with_capacity(8);
        for (cid, lg, is_par, f2f, uu) in classes {
            let p_phase = if is_par {
                0.0
            } else {
                std::f64::consts::FRAC_PI_2
            };
            let mut w = [
                C64::new(0.70, 0.0),
                C64::from_polar(0.65, p_phase),
                C64::new(0.20, 0.05),
                C64::new(0.15, -0.05),
                C64::new(0.15, 0.05),
                C64::from_polar(0.20, p_phase),
                C64::new(0.68, 0.0),
                C64::new(0.66, 0.10),
            ];
            orthonormalize(&mut w);

            let eps = 1e-6;
            for _ in 0..self.max_iters {
                let e0 = zipper_energy(&w, prof, is_par, f2f, uu);
                let mut grad = [C64::ZERO; 8];
                for idx in 0..8 {
                    let mut w_re = w;
                    w_re[idx].re += eps;
                    orthonormalize(&mut w_re);
                    let de_re = (zipper_energy(&w_re, prof, is_par, f2f, uu) - e0) / eps;

                    let mut w_im = w;
                    w_im[idx].im += eps;
                    orthonormalize(&mut w_im);
                    let de_im = (zipper_energy(&w_im, prof, is_par, f2f, uu) - e0) / eps;
                    grad[idx] = C64::new(de_re, de_im);
                }
                let g_norm: f64 = grad.iter().map(|g| g.norm_sqr()).sum::<f64>().sqrt();
                if g_norm < 1e-5 {
                    break;
                }
                for idx in 0..8 {
                    w[idx] -= grad[idx].scale(self.lr);
                }
                orthonormalize(&mut w);
            }

            let e_final = zipper_energy(&w, prof, is_par, f2f, uu);
            let w_gen = apply_layer_group_generator(&w, is_par, f2f);
            let e_gen = zipper_energy(&w_gen, prof, is_par, f2f, uu);

            results.push(StericZipperPolymorph {
                class_id: cid,
                layer_group: lg.to_string(),
                is_parallel: is_par,
                face_to_face: f2f,
                up_up: uu,
                energy_kcal_mol: e_final,
                klein_residual: klein_quadric_residual(&w),
                stiefel_error: stiefel_error(&w),
                equivariance_err: (e_final - e_gen).abs(),
            });
        }

        results.sort_by(|a, b| a.energy_kcal_mol.partial_cmp(&b.energy_kcal_mol).unwrap());
        results
    }
}

#[cfg(feature = "python")]
#[pymethods]
impl AmyloidOrbifoldGEBR {
    #[new]
    #[pyo3(signature = (lr = 0.04, max_iters = 80))]
    fn py_new(lr: f64, max_iters: usize) -> Self {
        Self::new(lr, max_iters)
    }

    #[pyo3(name = "enumerate_polymorphs")]
    fn py_enumerate_polymorphs(&self, sequence: &str) -> Vec<StericZipperPolymorph> {
        self.enumerate_polymorphs(sequence)
    }
}
