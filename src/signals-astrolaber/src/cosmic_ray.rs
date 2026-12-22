//! Cosmic-ray particle telemetry & rejection study reusing
//! `signals_numerical_adapter::multi_array_imaging` (STScI ACS IHB Sec. 4.3.7 &
//! Christensen 1976 silicon ionization energy `epsilon_eh = 3.65 eV`).

use serde::{Deserialize, Serialize};
use signals_numerical_adapter::multi_array_imaging::{
    CosmicRayCluster, RayType, analyze_cosmic_rays, cosmic_ray_deposited_energy_ev,
    cosmic_ray_let_ev_per_um, cosmic_ray_silicon_path_length_sq,
    hst_wfpc2_ngc4151_u5780205r_fixture_grid, multi_exposure_cr_survival_prob,
};
use signals_simultr::media::RgbaImage;

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct CosmicRayStudySummary {
    pub observation_id: String,
    pub total_clusters: usize,
    pub dot_count: usize,
    pub worm_count: usize,
    pub streak_count: usize,
    pub total_deposited_energy_ev: f64,
    pub max_let_ev_per_um: f64,
    pub acs_4exp_coincidence_pixels: f64,
    pub clusters: Vec<CosmicRayClusterDto>,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct CosmicRayClusterDto {
    pub id: usize,
    pub ray_type: String,
    pub area_px: usize,
    pub deposited_energy_ev: f64,
    pub cov_det: f64,
    pub let_ev_per_um: f64,
    pub aspect_ratio: f64,
}

fn ray_type_name(rt: &RayType) -> &'static str {
    match rt {
        RayType::Dot => "Dot",
        RayType::Worm => "Worm",
        RayType::Streak => "Streak",
    }
}

/// Analyze cosmic-ray impacts on the NASA HST WFPC2 NGC 4151 (`u5780205r`) fixture
/// and produce both telemetry metrics and a color-coded diagnostic overlay image.
pub fn run_ngc4151_cosmic_ray_study(
    epsilon_eh_ev: f64,
    d_si_um: f64,
    pixel_pitch_um: f64,
) -> (CosmicRayStudySummary, RgbaImage) {
    let eps = epsilon_eh_ev.max(0.5);
    let d_si = d_si_um.max(1.0);
    let pitch = pixel_pitch_um.max(1.0);
    let (grid, cr_mask, gain) = hst_wfpc2_ngc4151_u5780205r_fixture_grid();
    let clusters: Vec<CosmicRayCluster> = analyze_cosmic_rays(&grid, &cr_mask, gain);

    let mut dot_count = 0usize;
    let mut worm_count = 0usize;
    let mut streak_count = 0usize;
    let mut total_deposited_energy_ev = 0.0f64;
    let mut max_let_ev_per_um = 0.0f64;

    let dtos: Vec<CosmicRayClusterDto> = clusters
        .iter()
        .map(|c| {
            match c.ray_type {
                RayType::Dot => dot_count += 1,
                RayType::Worm => worm_count += 1,
                RayType::Streak => streak_count += 1,
            }
            let deposited_energy_ev = cosmic_ray_deposited_energy_ev(c.total_flux_dn, gain, eps);
            let proj_span_um = (c.bbox_height.max(c.bbox_width) as f64) * pitch;
            let path_um = cosmic_ray_silicon_path_length_sq(d_si, proj_span_um).sqrt().max(1e-6);
            let let_ev_per_um = cosmic_ray_let_ev_per_um(deposited_energy_ev, path_um);
            total_deposited_energy_ev += deposited_energy_ev;
            max_let_ev_per_um = max_let_ev_per_um.max(let_ev_per_um);
            CosmicRayClusterDto {
                id: c.id,
                ray_type: ray_type_name(&c.ray_type).to_string(),
                area_px: c.coordinates.len(),
                deposited_energy_ev,
                cov_det: c.cov_det_2d,
                let_ev_per_um,
                aspect_ratio: c.aspect_ratio,
            }
        })
        .collect();

    let h = grid.len();
    let w = grid[0].len();
    let mut pixels = Vec::with_capacity(w * h * 4);
    let max_dn = grid
        .iter()
        .flat_map(|r| r.iter())
        .copied()
        .fold(1.0f32, f32::max);
    for r in 0..h {
        for c in 0..w {
            if cr_mask[r][c] {
                pixels.extend_from_slice(&[255, 64, 96, 255]);
            } else {
                let g = ((grid[r][c].max(0.0) / max_dn) * 255.0).clamp(0.0, 255.0) as u8;
                pixels.extend_from_slice(&[g / 3, g / 2, g, 255]);
            }
        }
    }
    let overlay = RgbaImage::new(w as u32, h as u32, pixels).expect("valid overlay dimensions");
    let acs_4exp_coincidence_pixels = (16_777_216.0f64) * multi_exposure_cr_survival_prob(0.015, 4);

    (
        CosmicRayStudySummary {
            observation_id: "HST/WFPC2 NGC 4151 (u5780205r)".to_string(),
            total_clusters: dtos.len(),
            dot_count,
            worm_count,
            streak_count,
            total_deposited_energy_ev,
            max_let_ev_per_um,
            acs_4exp_coincidence_pixels,
            clusters: dtos,
        },
        overlay,
    )
}
