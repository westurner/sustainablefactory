//! Planetary orbital N-body simulator re-implementing `particlewavefluid`'s
//! `amplitudegravitysim` in pure Rust with `Signals.DDF`, 1PN GR, and all 11 Turner
//! gravity models (`turner-3-6` .. `turner-17a` / `turner-17b`).

use serde::{Deserialize, Serialize};
use signals_simultr::media::RgbaImage;

pub const DONOGHUE_ONE_LOOP_COEFF: f64 = 41.0 / (10.0 * std::f64::consts::PI);

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct GravityModelSpec {
    pub id: &'static str,
    pub label: &'static str,
    pub score: u8,
    pub has_ddf: bool,
    pub active_radiation_eta: f64,
}

/// Complete catalog mirroring `amplitudeGravityModel.js` + `Signals.QuantumGravitySufficiency`.
pub fn orbit_gravity_models() -> Vec<GravityModelSpec> {
    vec![
        GravityModelSpec { id: "newtonian", label: "Newtonian (Spin-2 tree limit)", score: 1, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "general-relativity", label: "GR (1PN General Relativity)", score: 4, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "spin2-tree", label: "Spin-2 EFT tree proxy", score: 2, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "gravituhedron", label: "Gravituhedron (exploratory)", score: 2, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "signals-ddf", label: "Signals.DDF (MovingSheath + RiverExterior)", score: 4, has_ddf: true, active_radiation_eta: 0.0 },
        GravityModelSpec { id: "turner-3-6", label: "Turner 3 & 6 (Baseline Plücker)", score: 1, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "turner-12", label: "Turner 12 (QED-Plücker)", score: 2, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "turner-13", label: "Turner 13 (Bare DDF)", score: 2, has_ddf: true, active_radiation_eta: 0.0 },
        GravityModelSpec { id: "turner-14a", label: "Turner 14a (Plücker iGPE, no DDF)", score: 3, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "turner-14b", label: "Turner 14b (Dual-Gr(2,4) iGPE + DDF)", score: 3, has_ddf: true, active_radiation_eta: 0.0 },
        GravityModelSpec { id: "turner-15a", label: "Turner 15a (Celestial Plücker, no DDF)", score: 4, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "turner-15b", label: "Turner 15b (Celestial Dual-Gr(2,4) + DDF)", score: 3, has_ddf: true, active_radiation_eta: 0.0 },
        GravityModelSpec { id: "turner-16a", label: "Turner 16a (Celestial IR Massless BMS)", score: 5, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "turner-16b", label: "Turner 16b (Celestial IR + DDF)", score: 3, has_ddf: true, active_radiation_eta: 0.0 },
        GravityModelSpec { id: "turner-17a", label: "Turner 17a (Covariant Nonlocal Twistor)", score: 6, has_ddf: false, active_radiation_eta: 1.0 },
        GravityModelSpec { id: "turner-17b", label: "Turner 17b (Custodial Backreacted DDF)", score: 5, has_ddf: true, active_radiation_eta: 0.0 },
    ]
}

/// Lean-verified pole-free Donoghue-matched UV transfer factor
/// `F_17(alpha_QG; c_2) = (1 + (41 / (10 pi)) * alpha_QG) / (1 + c_2 * alpha_QG^2)`.
pub fn turner_model_17_uv_transfer(alpha_qg: f64, c2: f64) -> f64 {
    let a = alpha_qg.max(0.0);
    let c = c2.max(1e-9);
    (1.0 + DONOGHUE_ONE_LOOP_COEFF * a) / (1.0 + c * a * a)
}

pub fn evaluate_turner_factor(model_id: &str, alpha_qg: f64, c2: f64, kappa_ir: f64) -> f64 {
    let ir_screen = (-kappa_ir.max(0.0)).exp();
    match model_id {
        "turner-17a" | "turner-17b" => turner_model_17_uv_transfer(alpha_qg, c2) * ir_screen,
        "turner-16a" | "turner-16b" => (1.0 + 0.0958 * alpha_qg.max(0.0)) * ir_screen,
        "turner-15a" | "turner-15b" => 1.0 + 0.0958 * alpha_qg.max(0.0),
        "turner-14a" | "turner-14b" => 1.0 + 0.04 * alpha_qg.max(0.0),
        _ => 1.0,
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct CelestialBody {
    pub name: String,
    pub mass: f64,
    pub pos: [f64; 3],
    pub vel: [f64; 3],
    pub color_rgb: [u8; 3],
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct OrbitSimulation {
    pub model_id: String,
    pub g_const: f64,
    pub speed_of_light: f64,
    pub softening: f64,
    pub alpha_qg: f64,
    pub time: f64,
    pub bodies: Vec<CelestialBody>,
}

impl Default for OrbitSimulation {
    fn default() -> Self {
        // Scaled inner solar system fixture (AU-like units, G*M_sun = 1.0)
        Self {
            model_id: "turner-17a".to_string(),
            g_const: 1.0,
            speed_of_light: 20.0,
            softening: 0.02,
            alpha_qg: 0.05,
            time: 0.0,
            bodies: vec![
                CelestialBody { name: "Sun".into(), mass: 1.0, pos: [0.0, 0.0, 0.0], vel: [0.0, 0.0, 0.0], color_rgb: [255, 210, 90] },
                CelestialBody { name: "Mercury".into(), mass: 1.66e-7, pos: [0.39, 0.0, 0.0], vel: [0.0, 1.601, 0.05], color_rgb: [190, 185, 175] },
                CelestialBody { name: "Venus".into(), mass: 2.45e-6, pos: [0.72, 0.0, 0.0], vel: [0.0, 1.178, -0.02], color_rgb: [235, 195, 120] },
                CelestialBody { name: "Earth".into(), mass: 3.00e-6, pos: [1.0, 0.0, 0.0], vel: [0.0, 1.0, 0.0], color_rgb: [90, 165, 255] },
                CelestialBody { name: "Mars".into(), mass: 3.23e-7, pos: [1.52, 0.0, 0.0], vel: [0.0, 0.811, 0.02], color_rgb: [235, 115, 80] },
            ],
        }
    }
}

/// Zero-allocation lookup matching `orbit_gravity_models()` `has_ddf` flags.
#[inline]
pub fn model_has_ddf(model_id: &str) -> bool {
    matches!(
        model_id,
        "signals-ddf"
            | "turner-13"
            | "turner-14b"
            | "turner-15b"
            | "turner-16b"
            | "turner-17b"
    )
}

/// Pairwise momentum-conserving acceleration for all bodies under `sim.model_id`.
pub fn compute_accelerations(sim: &OrbitSimulation) -> Vec<[f64; 3]> {
    let n = sim.bodies.len();
    let mut acc = vec![[0.0; 3]; n];
    let has_ddf = model_has_ddf(&sim.model_id);
    let c2 = (sim.speed_of_light * sim.speed_of_light).max(1.0);
    let eps2 = (sim.softening * sim.softening).max(1e-8);

    for i in 0..n {
        for j in (i + 1)..n {
            let dx = sim.bodies[j].pos[0] - sim.bodies[i].pos[0];
            let dy = sim.bodies[j].pos[1] - sim.bodies[i].pos[1];
            let dz = sim.bodies[j].pos[2] - sim.bodies[i].pos[2];
            let r2 = dx * dx + dy * dy + dz * dz + eps2;
            let r = r2.sqrt();
            let dvx = sim.bodies[j].vel[0] - sim.bodies[i].vel[0];
            let dvy = sim.bodies[j].vel[1] - sim.bodies[i].vel[1];
            let dvz = sim.bodies[j].vel[2] - sim.bodies[i].vel[2];
            let v2 = dvx * dvx + dvy * dvy + dvz * dvz;

            let mut scale = match sim.model_id.as_str() {
                "general-relativity" => 1.0 + 3.0 * v2 / c2,
                "gravituhedron" => 1.0 + sim.alpha_qg * (1.0 / (1.0 + r2)),
                "signals-ddf" => {
                    let beta = (v2.sqrt() / sim.speed_of_light.max(1e-3)).min(0.99);
                    (1.0 - beta * beta).sqrt()
                }
                id if id.starts_with("turner-") => {
                    let tf = evaluate_turner_factor(id, sim.alpha_qg / r.max(0.05), 1.0, 0.0);
                    let ddf = if has_ddf {
                        let beta = (v2.sqrt() / sim.speed_of_light.max(1e-3)).min(0.99);
                        (1.0 - beta * beta).sqrt()
                    } else {
                        1.0
                    };
                    tf * ddf
                }
                _ => 1.0,
            };
            if !scale.is_finite() {
                scale = 1.0;
            }

            let inv_r3 = 1.0 / (r2 * r);
            let f_mag = sim.g_const * sim.bodies[i].mass * sim.bodies[j].mass * inv_r3 * scale;
            let fx = f_mag * dx;
            let fy = f_mag * dy;
            let fz = f_mag * dz;

            let inv_mi = 1.0 / sim.bodies[i].mass.max(1e-12);
            let inv_mj = 1.0 / sim.bodies[j].mass.max(1e-12);
            acc[i][0] += fx * inv_mi;
            acc[i][1] += fy * inv_mi;
            acc[i][2] += fz * inv_mi;
            acc[j][0] -= fx * inv_mj;
            acc[j][1] -= fy * inv_mj;
            acc[j][2] -= fz * inv_mj;
        }
    }
    acc
}

impl OrbitSimulation {
    /// Symplectic velocity-Verlet integrator (matching `amplitudeGravityModel.js`).
    pub fn step(&mut self, dt: f64, substeps: usize) {
        let k = substeps.max(1);
        let h = dt / (k as f64);
        for _ in 0..k {
            let a0 = compute_accelerations(self);
            for (i, b) in self.bodies.iter_mut().enumerate() {
                b.pos[0] += b.vel[0] * h + 0.5 * a0[i][0] * h * h;
                b.pos[1] += b.vel[1] * h + 0.5 * a0[i][1] * h * h;
                b.pos[2] += b.vel[2] * h + 0.5 * a0[i][2] * h * h;
            }
            let a1 = compute_accelerations(self);
            for (i, b) in self.bodies.iter_mut().enumerate() {
                b.vel[0] += 0.5 * (a0[i][0] + a1[i][0]) * h;
                b.vel[1] += 0.5 * (a0[i][1] + a1[i][1]) * h;
                b.vel[2] += 0.5 * (a0[i][2] + a1[i][2]) * h;
            }
            self.time += h;
        }
    }

    pub fn total_momentum(&self) -> [f64; 3] {
        let mut p = [0.0; 3];
        for b in &self.bodies {
            p[0] += b.mass * b.vel[0];
            p[1] += b.mass * b.vel[1];
            p[2] += b.mass * b.vel[2];
        }
        p
    }

    /// Total mechanical energy (kinetic + softened Newtonian potential) for symplectic drift checks.
    pub fn total_energy(&self) -> f64 {
        let eps2 = (self.softening * self.softening).max(1e-8);
        let mut ke = 0.0;
        let mut pe = 0.0;
        for (i, b) in self.bodies.iter().enumerate() {
            ke += 0.5 * b.mass * (b.vel[0] * b.vel[0] + b.vel[1] * b.vel[1] + b.vel[2] * b.vel[2]);
            for bj in self.bodies.iter().skip(i + 1) {
                let dx = bj.pos[0] - b.pos[0];
                let dy = bj.pos[1] - b.pos[1];
                let dz = bj.pos[2] - b.pos[2];
                let r = (dx * dx + dy * dy + dz * dz + eps2).sqrt();
                pe -= self.g_const * b.mass * bj.mass / r;
            }
        }
        ke + pe
    }

    /// Render a top-down RGBA8 frame for browser display or `oxideav` `.y4m` video timelapse.
    pub fn render_frame(&self, width: u32, height: u32, extent_au: f64) -> RgbaImage {
        let w = width as usize;
        let h = height as usize;
        let mut pixels = vec![10u8; w * h * 4];
        for i in 0..(w * h) {
            pixels[i * 4] = 8;
            pixels[i * 4 + 1] = 12;
            pixels[i * 4 + 2] = 24;
            pixels[i * 4 + 3] = 255;
        }
        let scale = (w.min(h) as f64) * 0.45 / extent_au.max(0.2);
        let cx = (w as f64) * 0.5;
        let cy = (h as f64) * 0.5;
        for (idx, b) in self.bodies.iter().enumerate() {
            let px = (cx + b.pos[0] * scale).round() as isize;
            let py = (cy - b.pos[1] * scale).round() as isize;
            let rad: isize = if idx == 0 { 4 } else { 2 };
            for dy in -rad..=rad {
                for dx in -rad..=rad {
                    if dx * dx + dy * dy <= rad * rad {
                        let x = px + dx;
                        let y = py + dy;
                        if x >= 0 && y >= 0 && (x as usize) < w && (y as usize) < h {
                            let off = ((y as usize) * w + (x as usize)) * 4;
                            pixels[off] = b.color_rgb[0];
                            pixels[off + 1] = b.color_rgb[1];
                            pixels[off + 2] = b.color_rgb[2];
                            pixels[off + 3] = 255;
                        }
                    }
                }
            }
        }
        RgbaImage::new(width, height, pixels).expect("valid frame")
    }
}
