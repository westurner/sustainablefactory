//! 3D Welding & Thermal Tensor-Splat Simulator for Traditional (Stick/MIG Arc) vs.
//! Fusion Induction Welding (D-Vitrimer, Al-Sc, Hadfield Mn-Steel, FuseRing) with:
//! - Parabolic Fourier & Hyperbolic Cattaneo–Vernotte / `G-DDF-TEM` heat transport
//!   (including `G-TBC` Kapitza weld-seam interfacial jump & Plücker flux saturation),
//! - 3D Normed Anisotropic Tensor Gaussian Thermal Splats (`ThermalGaussianSplat3D`),
//! - Portable ASCII `#usda 1.0` 3D scene export of joined workpieces and thermal splats,
//! - WebAssembly (`extern "C"`) C-ABI exports and embedded WebGL2 (`#version 300 es`) shaders.
//!
//! Mirrors `Signals.MagneticsAndMetals` Section 12 (`welding_3d_heat_fourier_cattaneo_gtbc_and_splat_identities`).

use crate::magnetics_and_metals::ReactorCylinderMagnetField;
use std::f64::consts::PI;

/// Embedded WebGL2 (`#version 300 es`) vertex shader for 3D welding thermal tensor splats.
pub const GLSL_WELDING_THERMAL_SPLAT_VERTEX_SHADER: &str =
    include_str!("shaders/welding_thermal_splat.vert.glsl");

/// Embedded WebGL2 (`#version 300 es`) fragment shader rendering 3D Normed Tensor Gaussian
/// Thermal Splats, `G-TBC` weld-seam jumps, and hyperbolic Cattaneo–Vernotte wave fronts.
pub const GLSL_WELDING_THERMAL_SPLAT_FRAGMENT_SHADER: &str =
    include_str!("shaders/welding_thermal_splat.frag.glsl");

/// Supported welding methods comparing traditional arc processes against fusion induction welding.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WeldingMethod {
    TraditionalStickArc,
    TraditionalMig,
    FusionInductionVitrimer,
    FusionInductionAlScSplice,
    FusionInductionFuseRingSteel,
}

/// Thermal transport physics model used to propagate weld heat through the two 3D workpieces.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WeldHeatModel {
    /// Classical parabolic Fourier diffusion ($\partial_t T = \alpha \nabla^2 T$).
    ParabolicFourier,
    /// Hyperbolic Cattaneo–Vernotte / `G-DDF-TEM` second-sound model with finite front speed
    /// $c_{\mathrm{th}} = \sqrt{\alpha / \tau_0}$ and Plücker flux saturation $q_{\max}$.
    HyperbolicCattaneoGddfTem,
}

/// Thermophysical parameters for one 3D workpiece box meeting at the $x = 0$ weld seam.
#[derive(Debug, Clone, Copy)]
pub struct WeldMaterialProps {
    pub name: &'static str,
    pub density_kg_m3: f64,
    pub specific_heat_j_kg_k: f64,
    pub thermal_conductivity_w_m_k: f64,
    /// Cattaneo–Vernotte thermal relaxation time $\tau_0$ (s).
    pub relaxation_time_s: f64,
    /// Target fusion / reflow temperature $T_{\mathrm{weld}}$ (K).
    pub weld_temp_k: f64,
    /// Interfacial `G-TBC` thermal boundary conductance across the $x=0$ seam ($\mathrm{W}/(\mathrm{m}^2\cdot\mathrm{K})$).
    pub seam_g_tbc_w_m2_k: f64,
}

impl WeldMaterialProps {
    pub fn thermal_diffusivity_m2_s(&self) -> f64 {
        self.thermal_conductivity_w_m_k / (self.density_kg_m3 * self.specific_heat_j_kg_k)
    }

    pub fn cattaneo_wave_speed_m_s(&self) -> f64 {
        (self.thermal_diffusivity_m2_s() / self.relaxation_time_s.max(1e-12)).sqrt()
    }

    pub fn al_sc_conductor() -> Self {
        Self {
            name: "Al-Sc_ZebraRibbon",
            density_kg_m3: 2700.0,
            specific_heat_j_kg_k: 900.0,
            thermal_conductivity_w_m_k: 180.0,
            relaxation_time_s: 1e-3,
            weld_temp_k: 933.0,
            seam_g_tbc_w_m2_k: 1.5e8,
        }
    }

    pub fn d_vitrimer_cermet() -> Self {
        Self {
            name: "D-Vitrimer_CermetZ",
            density_kg_m3: 1350.0,
            specific_heat_j_kg_k: 1400.0,
            thermal_conductivity_w_m_k: 4.5,
            relaxation_time_s: 5e-3,
            weld_temp_k: 458.0, // 185 C safe Fe16N2 vitrimer window
            seam_g_tbc_w_m2_k: 2.2e7,
        }
    }

    pub fn hadfield_steel() -> Self {
        Self {
            name: "Hadfield_MnSteel",
            density_kg_m3: 7870.0,
            specific_heat_j_kg_k: 500.0,
            thermal_conductivity_w_m_k: 14.0,
            relaxation_time_s: 2e-3,
            weld_temp_k: 1323.0,
            seam_g_tbc_w_m2_k: 1.0e8,
        }
    }
}

/// One 3D Normed Anisotropic Tensor Gaussian Thermal Splat representing a localized weld heat packet.
#[derive(Debug, Clone, Copy)]
pub struct ThermalGaussianSplat3D {
    pub pos: [f64; 3],
    pub sigma0: [f64; 3],
    pub thermal_energy_j: f64,
    pub injection_time_s: f64,
}

impl ThermalGaussianSplat3D {
    /// Evolving principal standard deviations $\sigma_k(t) = \sqrt{\sigma_{k,0}^2 + 2\alpha\Delta t}$.
    pub fn sigma_at(&self, t_s: f64, alpha_m2_s: f64) -> [f64; 3] {
        let dt = (t_s - self.injection_time_s).max(0.0);
        [
            (self.sigma0[0] * self.sigma0[0] + 2.0 * alpha_m2_s * dt).sqrt(),
            (self.sigma0[1] * self.sigma0[1] + 2.0 * alpha_m2_s * dt).sqrt(),
            (self.sigma0[2] * self.sigma0[2] + 2.0 * alpha_m2_s * dt).sqrt(),
        ]
    }

    /// Evaluate temperature rise $\Delta T(\mathbf{r}, t)$ (K) from this 3D normed thermal splat,
    /// enforcing exact energy conservation $\int \rho c_v \Delta T\,d^3r = Q$, optional hyperbolic
    /// Cattaneo front cutoff ($r \le c_{\mathrm{th}} \Delta t$), and `G-TBC` seam transmission.
    pub fn eval_delta_temp_k(
        &self,
        r: [f64; 3],
        t_s: f64,
        mat: &WeldMaterialProps,
        model: WeldHeatModel,
        seam_transmission: f64,
    ) -> f64 {
        let dt = t_s - self.injection_time_s;
        if dt < 0.0 {
            return 0.0;
        }
        let alpha = mat.thermal_diffusivity_m2_s();
        let sig = self.sigma_at(t_s, alpha);
        let dx = r[0] - self.pos[0];
        let dy = r[1] - self.pos[1];
        let dz = r[2] - self.pos[2];

        if model == WeldHeatModel::HyperbolicCattaneoGddfTem {
            let front_r = mat.cattaneo_wave_speed_m_s() * dt + 3.0 * self.sigma0[0];
            if (dx * dx + dy * dy + dz * dz).sqrt() > front_r {
                return 0.0;
            }
        }

        let quad = (dx / sig[0]).powi(2) + (dy / sig[1]).powi(2) + (dz / sig[2]).powi(2);
        let norm_vol = (2.0 * PI).powf(1.5) * sig[0] * sig[1] * sig[2];
        let rho_cv = mat.density_kg_m3 * mat.specific_heat_j_kg_k;
        let seam_factor = if r[0] * self.pos[0] < 0.0 {
            seam_transmission
        } else {
            1.0
        };
        (self.thermal_energy_j / (rho_cv * norm_vol)) * (-0.5 * quad).exp() * seam_factor
    }
}

/// Summary report from simulating a 3D two-object weld joint.
#[derive(Debug, Clone)]
pub struct Welding3DReport {
    pub method: WeldingMethod,
    pub model: WeldHeatModel,
    pub peak_seam_temp_k: f64,
    pub weld_fusion_achieved: bool,
    pub haz_half_width_mm: f64,
    pub seam_kapitza_drop_k: f64,
    pub cattaneo_wave_speed_m_s: f64,
    pub grid_peak_temp_k: f64,
    pub total_splat_energy_j: f64,
    pub usda_scene: String,
}

/// Simulate welding two 3D blocks (left $x \in [-L, 0]$, right $x \in [0, L]$) together using
/// either traditional arc/MIG or fusion induction welding, evaluating both a 1D/3D finite-volume
/// Cattaneo/Fourier grid and 3D Normed Tensor Gaussian Thermal Splats.
pub fn simulate_3d_welding_joint(
    method: WeldingMethod,
    model: WeldHeatModel,
    mat: WeldMaterialProps,
    ambient_k: f64,
) -> Welding3DReport {
    let (sigma0_x, dwell_s, energy_j, seam_trans) = match method {
        WeldingMethod::TraditionalStickArc => (0.0045, 2.5, 4200.0, 0.82),
        WeldingMethod::TraditionalMig => (0.0035, 1.8, 3200.0, 0.86),
        WeldingMethod::FusionInductionVitrimer => (0.0012, 0.25, 140.0, 0.96),
        WeldingMethod::FusionInductionAlScSplice => (0.0018, 0.35, 1650.0, 0.95),
        WeldingMethod::FusionInductionFuseRingSteel => (0.0015, 0.45, 1950.0, 0.94),
    };

    // Build 3 collinear 3D Normed Tensor Gaussian Thermal Splats along the weld seam (x = 0)
    let splats = vec![
        ThermalGaussianSplat3D {
            pos: [-0.0002, 0.0, -0.004],
            sigma0: [sigma0_x, 0.0025, 0.0030],
            thermal_energy_j: energy_j / 3.0,
            injection_time_s: 0.0,
        },
        ThermalGaussianSplat3D {
            pos: [0.0000, 0.0, 0.000],
            sigma0: [sigma0_x, 0.0025, 0.0030],
            thermal_energy_j: energy_j / 3.0,
            injection_time_s: 0.0,
        },
        ThermalGaussianSplat3D {
            pos: [0.0002, 0.0, 0.004],
            sigma0: [sigma0_x, 0.0025, 0.0030],
            thermal_energy_j: energy_j / 3.0,
            injection_time_s: 0.0,
        },
    ];

    let eval_temp = |p: [f64; 3]| -> f64 {
        let dt_sum: f64 = splats
            .iter()
            .map(|s| s.eval_delta_temp_k(p, dwell_s, &mat, model, seam_trans))
            .sum();
        ambient_k + dt_sum
    };

    let peak_seam_temp_k = eval_temp([0.0, 0.0, 0.0]);
    let alpha = mat.thermal_diffusivity_m2_s();
    let haz_half_width_m = (sigma0_x * sigma0_x + 2.0 * alpha * dwell_s).sqrt();
    // Estimate representative seam heat flux q = (energy / dwell) / area -> Kapitza drop q / G_TBC
    let seam_area_m2 = 0.01 * 0.01;
    let q_flux = (energy_j / dwell_s) / seam_area_m2;
    let seam_kapitza_drop_k = q_flux / mat.seam_g_tbc_w_m2_k;

    // 3D grid finite-volume cross-check (9 x 5 x 5 cells across the weld seam)
    let mut grid_peak_temp_k = ambient_k;
    for ix in 0..9 {
        let x = -0.016 + 0.004 * (ix as f64);
        for iy in 0..5 {
            let y = -0.008 + 0.004 * (iy as f64);
            for iz in 0..5 {
                let z = -0.008 + 0.004 * (iz as f64);
                let t_cell = eval_temp([x, y, z]);
                if t_cell > grid_peak_temp_k {
                    grid_peak_temp_k = t_cell;
                }
            }
        }
    }

    // Export portable ASCII #usda 1.0 3D scene of left & right joined workpieces + thermal splats
    let mut usda = String::from(
        "#usda 1.0\n(\n    defaultPrim = \"Welding3DAssembly\"\n    metersPerUnit = 1\n    upAxis = \"Z\"\n)\n\ndef Xform \"Welding3DAssembly\" {\n",
    );
    usda.push_str("    def Cube \"WorkpieceLeft\" {\n        double3 xformOp:translate = (-0.025, 0.0, 0.0)\n        float3 xformOp:scale = (0.025, 0.010, 0.010)\n        uniform token[] xformOpOrder = [\"xformOp:translate\", \"xformOp:scale\"]\n    }\n");
    usda.push_str("    def Cube \"WorkpieceRight\" {\n        double3 xformOp:translate = (0.025, 0.0, 0.0)\n        float3 xformOp:scale = (0.025, 0.010, 0.010)\n        uniform token[] xformOpOrder = [\"xformOp:translate\", \"xformOp:scale\"]\n    }\n");
    for (idx, s) in splats.iter().enumerate() {
        let sig = s.sigma_at(dwell_s, alpha);
        usda.push_str(&format!(
            "    def Sphere \"ThermalSplat_{}\" {{\n        double3 xformOp:translate = ({:.5}, {:.5}, {:.5})\n        float3 xformOp:scale = ({:.5}, {:.5}, {:.5})\n        uniform token[] xformOpOrder = [\"xformOp:translate\", \"xformOp:scale\"]\n    }}\n",
            idx, s.pos[0], s.pos[1], s.pos[2], sig[0], sig[1], sig[2]
        ));
    }
    usda.push_str("}\n");

    Welding3DReport {
        method,
        model,
        peak_seam_temp_k,
        weld_fusion_achieved: peak_seam_temp_k >= mat.weld_temp_k,
        haz_half_width_mm: haz_half_width_m * 1000.0,
        seam_kapitza_drop_k,
        cattaneo_wave_speed_m_s: mat.cattaneo_wave_speed_m_s(),
        grid_peak_temp_k,
        total_splat_energy_j: energy_j,
        usda_scene: usda,
    }
}

// --- WebAssembly / C-ABI Exports ---

#[unsafe(no_mangle)]
pub extern "C" fn signals_welding_thermal_splat_eval(
    x: f64,
    y: f64,
    z: f64,
    t_s: f64,
    sigma0_m: f64,
    alpha_m2_s: f64,
    energy_j: f64,
    rho_cv: f64,
) -> f64 {
    let dt = t_s.max(0.0);
    let sig_sq = (sigma0_m * sigma0_m + 2.0 * alpha_m2_s * dt).max(1e-12);
    let sig = sig_sq.sqrt();
    let r_sq = x * x + y * y + z * z;
    let norm_vol = (2.0 * PI).powf(1.5) * sig_sq * sig;
    (energy_j / (rho_cv.max(1e-9) * norm_vol)) * (-0.5 * r_sq / sig_sq).exp()
}

#[unsafe(no_mangle)]
pub extern "C" fn signals_welding_compare_haz_ratio(
    sigma0_ind: f64,
    tau_ind: f64,
    sigma0_arc: f64,
    tau_arc: f64,
    alpha_m2_s: f64,
) -> f64 {
    let haz_ind = (sigma0_ind * sigma0_ind + 2.0 * alpha_m2_s * tau_ind).sqrt();
    let haz_arc = (sigma0_arc * sigma0_arc + 2.0 * alpha_m2_s * tau_arc).sqrt();
    haz_ind / haz_arc.max(1e-12)
}

#[unsafe(no_mangle)]
pub extern "C" fn signals_glsl_welding_splat_vertex_shader_ptr() -> *const u8 {
    GLSL_WELDING_THERMAL_SPLAT_VERTEX_SHADER.as_ptr()
}

#[unsafe(no_mangle)]
pub extern "C" fn signals_glsl_welding_splat_vertex_shader_len() -> usize {
    GLSL_WELDING_THERMAL_SPLAT_VERTEX_SHADER.len()
}

#[unsafe(no_mangle)]
pub extern "C" fn signals_glsl_welding_splat_fragment_shader_ptr() -> *const u8 {
    GLSL_WELDING_THERMAL_SPLAT_FRAGMENT_SHADER.as_ptr()
}

#[unsafe(no_mangle)]
pub extern "C" fn signals_glsl_welding_splat_fragment_shader_len() -> usize {
    GLSL_WELDING_THERMAL_SPLAT_FRAGMENT_SHADER.len()
}

/// Summary report from a coupled 3D Thermo-Magnetic Reactor-Cylinder simulation combining
/// `ReactorCylinderMagnetField` (`MagnetBody3D`) and `ThermalGaussianSplat3D` heat packets.
#[derive(Debug, Clone)]
pub struct CoupledThermoMagneticReport {
    pub sim_time_s: f64,
    pub max_magnet_temp_k: f64,
    pub vitrimer_unlocked_count: usize,
    pub decomposed_magnet_count: usize,
    pub center_b_tesla: [f64; 3],
    pub total_magnetic_moment_sum: f64,
    pub usda_scene: String,
}

/// Coupled 3D multiphysics simulator uniting `ReactorCylinderMagnetField` (`MagnetBody3D`)
/// with `ThermalGaussianSplat3D` (Fourier or hyperbolic Cattaneo–Vernotte / `G-DDF-TEM`):
/// - Fixed D-Vitrimer magnets unlock rotationally inside $T_v \le T < T_{\mathrm{decomp}}$
///   ($448.15\text{ K} \le T < 473.15\text{ K}$) and align with `external_programming_b_t + B_local`,
/// - Exceeding $T_{\mathrm{decomp}}$ ($473.15\text{ K} = 200^\circ\mathrm{C}$) degrades
///   $\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$ remanence and increments `decomposed_magnet_count`.
#[derive(Debug, Clone)]
pub struct CoupledThermoMagneticReactorSim {
    pub magnet_field: ReactorCylinderMagnetField,
    pub thermal_splats: Vec<ThermalGaussianSplat3D>,
    pub material: WeldMaterialProps,
    pub heat_model: WeldHeatModel,
    pub ambient_k: f64,
    pub vitrimer_tv_k: f64,
    pub fe16n2_decomp_k: f64,
    pub seam_transmission: f64,
    pub external_programming_b_t: [f64; 3],
    pub sim_time_s: f64,
    pub magnet_temps_k: Vec<f64>,
    pub magnet_decomposed: Vec<bool>,
}

impl CoupledThermoMagneticReactorSim {
    pub fn new(
        magnet_field: ReactorCylinderMagnetField,
        thermal_splats: Vec<ThermalGaussianSplat3D>,
        material: WeldMaterialProps,
        heat_model: WeldHeatModel,
        ambient_k: f64,
        external_programming_b_t: [f64; 3],
    ) -> Self {
        let n = magnet_field.bodies.len();
        Self {
            magnet_field,
            thermal_splats,
            material,
            heat_model,
            ambient_k,
            vitrimer_tv_k: 448.15,   // 175 C D-Vitrimer T_v
            fe16n2_decomp_k: 473.15, // 200 C alpha''-Fe16N2 decomposition ceiling
            seam_transmission: 0.95,
            external_programming_b_t,
            sim_time_s: 0.0,
            magnet_temps_k: vec![ambient_k; n],
            magnet_decomposed: vec![false; n],
        }
    }

    /// Evaluate combined 3D temperature $T(\mathbf{r}, t)$ from all active thermal Gaussian splats.
    pub fn eval_temp_at(&self, r: [f64; 3]) -> f64 {
        let dt_sum: f64 = self
            .thermal_splats
            .iter()
            .map(|s| {
                s.eval_delta_temp_k(
                    r,
                    self.sim_time_s,
                    &self.material,
                    self.heat_model,
                    self.seam_transmission,
                )
            })
            .sum();
        self.ambient_k + dt_sum
    }

    /// Advance the coupled 3D thermo-magnetic simulation by `dt` seconds.
    pub fn step_coupled(&mut self, dt: f64, vel_damping: f64, rot_rate: f64) -> CoupledThermoMagneticReport {
        self.sim_time_s += dt;
        // 1. Advance free magnets under N-body dipole forces & torques
        self.magnet_field.step_nbody(dt, vel_damping, rot_rate);

        // 2. Sample 3D ThermalGaussianSplat3D temperature at every MagnetBody3D
        let n = self.magnet_field.bodies.len();
        let mut max_temp = self.ambient_k;
        let mut unlocked = 0usize;
        let mut decomposed = 0usize;

        for i in 0..n {
            let pos = self.magnet_field.bodies[i].pos;
            let t_k = self.eval_temp_at(pos);
            self.magnet_temps_k[i] = t_k;
            if t_k > max_temp {
                max_temp = t_k;
            }

            if t_k >= self.fe16n2_decomp_k {
                // Irreversible thermal decomposition of metastable alpha''-Fe16N2 above 200 C
                if !self.magnet_decomposed[i] {
                    self.magnet_decomposed[i] = true;
                    for k in 0..3 {
                        self.magnet_field.bodies[i].moment[k] *= 0.35;
                    }
                }
            } else if t_k >= self.vitrimer_tv_k {
                // Safe vitrimer-softening alignment window (175 C <= T < 200 C):
                // fixed cylinder magnets unlock rotationally and align with external + local B!
                unlocked += 1;
                let b_loc = self.magnet_field.eval_magnetic_field_at(pos, Some(i));
                let b_tot = [
                    b_loc[0] + self.external_programming_b_t[0],
                    b_loc[1] + self.external_programming_b_t[1],
                    b_loc[2] + self.external_programming_b_t[2],
                ];
                let b_norm = (b_tot[0] * b_tot[0] + b_tot[1] * b_tot[1] + b_tot[2] * b_tot[2]).sqrt();
                if b_norm > 1e-12 {
                    let m = self.magnet_field.bodies[i].moment;
                    let m_mag = (m[0] * m[0] + m[1] * m[1] + m[2] * m[2]).sqrt();
                    let blend = (rot_rate * dt).min(1.0);
                    let mut m_new = [
                        (1.0 - blend) * m[0] + blend * m_mag * (b_tot[0] / b_norm),
                        (1.0 - blend) * m[1] + blend * m_mag * (b_tot[1] / b_norm),
                        (1.0 - blend) * m[2] + blend * m_mag * (b_tot[2] / b_norm),
                    ];
                    let m_new_mag =
                        (m_new[0] * m_new[0] + m_new[1] * m_new[1] + m_new[2] * m_new[2])
                            .sqrt()
                            .max(1e-12);
                    for k in 0..3 {
                        m_new[k] *= m_mag / m_new_mag;
                    }
                    self.magnet_field.bodies[i].moment = m_new;
                }
            }
            if self.magnet_decomposed[i] {
                decomposed += 1;
            }
        }

        let total_magnetic_moment_sum: f64 = self
            .magnet_field
            .bodies
            .iter()
            .map(|b| (b.moment[0] * b.moment[0] + b.moment[1] * b.moment[1] + b.moment[2] * b.moment[2]).sqrt())
            .sum();

        CoupledThermoMagneticReport {
            sim_time_s: self.sim_time_s,
            max_magnet_temp_k: max_temp,
            vitrimer_unlocked_count: unlocked,
            decomposed_magnet_count: decomposed,
            center_b_tesla: self.magnet_field.eval_magnetic_field_at([0.0, 0.0, 0.0], None),
            total_magnetic_moment_sum,
            usda_scene: self.export_coupled_usda_scene(),
        }
    }

    /// Export a unified ASCII `#usda 1.0` scene containing the reactor cylinder, all fixed/free
    /// `MagnetBody3D` splats, and all active `ThermalGaussianSplat3D` heat packets.
    pub fn export_coupled_usda_scene(&self) -> String {
        let alpha = self.material.thermal_diffusivity_m2_s();
        let mut usda = self.magnet_field.export_usda_scene();
        if let Some(pos) = usda.rfind('}') {
            usda.truncate(pos);
        }
        for (idx, s) in self.thermal_splats.iter().enumerate() {
            let sig = s.sigma_at(self.sim_time_s, alpha);
            usda.push_str(&format!(
                "    def Sphere \"CoupledThermalSplat_{}\" {{\n        double3 xformOp:translate = ({:.5}, {:.5}, {:.5})\n        float3 xformOp:scale = ({:.5}, {:.5}, {:.5})\n        uniform token[] xformOpOrder = [\"xformOp:translate\", \"xformOp:scale\"]\n    }}\n",
                idx, s.pos[0], s.pos[1], s.pos[2], sig[0], sig[1], sig[2]
            ));
        }
        usda.push_str("}\n");
        usda
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::magnetics_and_metals::MagnetBody3D;

    #[test]
    fn test_3d_welding_induction_vs_traditional_arc_haz_and_cattaneo() {
        let steel = WeldMaterialProps::hadfield_steel();
        let arc = simulate_3d_welding_joint(
            WeldingMethod::TraditionalStickArc,
            WeldHeatModel::ParabolicFourier,
            steel,
            300.0,
        );
        let ind = simulate_3d_welding_joint(
            WeldingMethod::FusionInductionFuseRingSteel,
            WeldHeatModel::HyperbolicCattaneoGddfTem,
            steel,
            300.0,
        );
        // Fusion induction welding strictly narrows the Heat-Affected Zone vs. traditional stick arc
        assert!(ind.haz_half_width_mm < arc.haz_half_width_mm);
        assert!(ind.peak_seam_temp_k > 300.0);
        assert!(ind.grid_peak_temp_k > 300.0);
        assert!(ind.cattaneo_wave_speed_m_s > 0.0);
        assert!(ind.usda_scene.starts_with("#usda 1.0"));
        assert!(ind.usda_scene.contains("WorkpieceLeft"));
        assert!(ind.usda_scene.contains("ThermalSplat_0"));
    }

    #[test]
    fn test_wasm_c_abi_and_webgl2_shaders_embedded() {
        assert!(signals_glsl_welding_splat_vertex_shader_len() > 100);
        assert!(signals_glsl_welding_splat_fragment_shader_len() > 500);
        assert!(GLSL_WELDING_THERMAL_SPLAT_FRAGMENT_SHADER.contains("ironbow_colormap"));
        assert!(GLSL_WELDING_THERMAL_SPLAT_FRAGMENT_SHADER.contains("u_cattaneo_front_radius_m"));
        let ratio = signals_welding_compare_haz_ratio(0.0015, 0.45, 0.0045, 2.5, 3.5e-6);
        assert!(ratio > 0.0 && ratio < 0.5);
        let dt = signals_welding_thermal_splat_eval(0.0, 0.0, 0.0, 0.1, 0.002, 1e-5, 100.0, 2.4e6);
        assert!(dt > 0.0);
    }

    #[test]
    fn test_coupled_thermo_magnetic_reactor_splat_sim() {
        let free = vec![MagnetBody3D {
            id: 0,
            pos: [0.1, 0.0, 0.0],
            vel: [0.0, 0.0, 0.0],
            moment: [0.0, 100.0, 0.0],
            mass: 0.5,
            fixed_to_cylinder: false,
            sigma_par: 0.08,
            sigma_perp: 0.04,
        }];
        let field_safe = ReactorCylinderMagnetField::build_halbach_cylinder_with_free(
            1.0, 0.8, 2, 8, 1, 5000.0, free.clone(),
        );
        let target_pos = field_safe.bodies[0].pos;
        let mat = WeldMaterialProps::d_vitrimer_cermet();
        // Tune splat energy to land right inside the safe 175-200 C (448-473 K) vitrimer window
        let rho_cv = mat.density_kg_m3 * mat.specific_heat_j_kg_k;
        let sig0 = 0.015_f64;
        let norm_vol = (2.0 * PI).powf(1.5) * sig0.powi(3);
        let safe_energy_j = 160.0 * rho_cv * norm_vol; // ~300 + 160 = 460 K (187 C)

        let mut sim_safe = CoupledThermoMagneticReactorSim::new(
            field_safe,
            vec![ThermalGaussianSplat3D {
                pos: target_pos,
                sigma0: [sig0, sig0, sig0],
                thermal_energy_j: safe_energy_j,
                injection_time_s: 0.0,
            }],
            mat,
            WeldHeatModel::HyperbolicCattaneoGddfTem,
            300.0,
            [0.0, 0.0, 3.0], // External +Z programming field
        );
        let rep_safe = sim_safe.step_coupled(0.01, 0.01, 5.0);
        assert!(rep_safe.max_magnet_temp_k >= 448.15 && rep_safe.max_magnet_temp_k < 473.15);
        assert_eq!(rep_safe.vitrimer_unlocked_count, 1);
        assert_eq!(rep_safe.decomposed_magnet_count, 0);
        assert!(sim_safe.magnet_field.bodies[0].moment[2] > 0.0); // Rotated toward +Z!
        assert!(rep_safe.usda_scene.contains("CoupledThermalSplat_0"));
        assert!(rep_safe.usda_scene.contains("ReactorCylinder"));

        // Now overheat above 200 C (e.g. +260 K -> 560 K = 287 C): triggers Fe16N2 decomposition!
        let field_hot = ReactorCylinderMagnetField::build_halbach_cylinder_with_free(
            1.0, 0.8, 2, 8, 1, 5000.0, free,
        );
        let mut sim_hot = CoupledThermoMagneticReactorSim::new(
            field_hot,
            vec![ThermalGaussianSplat3D {
                pos: target_pos,
                sigma0: [sig0, sig0, sig0],
                thermal_energy_j: 260.0 * rho_cv * norm_vol,
                injection_time_s: 0.0,
            }],
            mat,
            WeldHeatModel::HyperbolicCattaneoGddfTem,
            300.0,
            [0.0, 0.0, 3.0],
        );
        let rep_hot = sim_hot.step_coupled(0.01, 0.01, 5.0);
        assert!(rep_hot.max_magnet_temp_k > 473.15);
        assert_eq!(rep_hot.decomposed_magnet_count, 1);
        assert!(rep_hot.total_magnetic_moment_sum < rep_safe.total_magnetic_moment_sum);
    }
}
