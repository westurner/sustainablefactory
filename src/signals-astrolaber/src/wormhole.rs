//! Morris–Thorne traversable wormhole & DDF acoustic-horizon throat geometry study.
//! Epistemic boundary: mathematical/geometric toy-model study only — not a claim of
//! physical traversable wormholes or exotic matter.

use serde::{Deserialize, Serialize};

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct WormholeParams {
    /// Throat radius `b_0` (normalized length units).
    pub throat_radius: f64,
    /// Maximum radial coordinate to sample.
    pub r_max: f64,
    /// Number of radial profile samples.
    pub samples: usize,
    /// Effective DDF horizon mass parameter `G_phi * M / c^2` for comparison.
    pub ddf_mass_length: f64,
}

impl Default for WormholeParams {
    fn default() -> Self {
        Self {
            throat_radius: 1.0,
            r_max: 6.0,
            samples: 32,
            ddf_mass_length: 0.5,
        }
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct WormholeProfilePoint {
    pub r: f64,
    /// Shape function `b(r) = b_0^2 / r` (Ellis–Bronnikov / zero-tidal-force Morris–Thorne).
    pub shape_b: f64,
    /// Flamm-like embedding height `z(r) = b_0 * acosh(r / b_0)`.
    pub embedding_z: f64,
    /// Radial NEC indicator `rho + p_r ∝ (b' r - b) / r^3` (negative near throat).
    pub nec_indicator: f64,
    /// Weak-field gravitational deflection angle proxy `2 b_0^2 / r^2` (rad).
    pub light_deflection_rad: f64,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct WormholeStudyResult {
    pub throat_radius: f64,
    /// Flare-out derivative `b'(b_0)` (must satisfy `< 1`; equals `-1.0` for `b(r)=b_0^2/r`).
    pub flare_out_derivative: f64,
    pub flare_out_satisfied: bool,
    pub nec_violated_at_throat: bool,
    /// Comparable DDF acoustic horizon `r_H = 2 G_phi M / c^2` (`Signals.DDF.RiverExterior`).
    pub ddf_acoustic_horizon_r_h: f64,
    pub model_status: String,
    pub profile: Vec<WormholeProfilePoint>,
}

pub fn run_wormhole_study(params: &WormholeParams) -> WormholeStudyResult {
    let b0 = params.throat_radius.max(1e-3);
    let r_max = params.r_max.max(b0 * 1.1);
    let n = params.samples.clamp(4, 512);
    let mut profile = Vec::with_capacity(n);
    for i in 0..n {
        let t = (i as f64) / ((n - 1) as f64);
        let r = b0 + t * (r_max - b0);
        let shape_b = (b0 * b0) / r;
        let b_prime = -(b0 * b0) / (r * r);
        let embedding_z = b0 * (r / b0).max(1.0).acosh();
        let nec_indicator = (b_prime * r - shape_b) / (r * r * r);
        let light_deflection_rad = 2.0 * (b0 * b0) / (r * r);
        profile.push(WormholeProfilePoint {
            r,
            shape_b,
            embedding_z,
            nec_indicator,
            light_deflection_rad,
        });
    }
    let flare_out_derivative = -1.0;
    let nec_violated_at_throat = profile
        .first()
        .map(|p| p.nec_indicator < 0.0)
        .unwrap_or(true);
    WormholeStudyResult {
        throat_radius: b0,
        flare_out_derivative,
        flare_out_satisfied: flare_out_derivative < 1.0,
        nec_violated_at_throat,
        ddf_acoustic_horizon_r_h: 2.0 * params.ddf_mass_length.max(0.0),
        model_status: "Mathematical/geometric Morris-Thorne analog only (NEC-violating); not physical evidence of traversable wormholes.".into(),
        profile,
    }
}
