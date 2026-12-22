//! Multispectral astrophotography colorification, Lupton/asinh tone mapping,
//! and radial brightness audio sonification (for `oxideav` WAV export).

use serde::{Deserialize, Serialize};
use signals_simultr::media::RgbaImage;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum AstrophotographyPalette {
    /// Hubble narrowband palette: [S II] -> R, H-alpha -> G, [O III] -> B
    HubbleSho,
    /// Hubble bicolor palette: H-alpha -> R, [O III] -> G/B
    HubbleHoo,
    /// JWST NIRCam/MIRI palette: F444W/F770W -> R, F200W -> G, F090W -> B
    JwstNirCam,
    /// Nancy Grace Roman Wide Field Instrument (WFI) palette
    NgrWideField,
    /// Balanced natural RGB scaling
    NaturalRgb,
}

impl AstrophotographyPalette {
    pub fn channel_gains(self) -> ([f64; 3], [f64; 3], [f64; 3]) {
        // Rows map input (band_low, band_mid, band_high) -> output (R, G, B)
        match self {
            Self::HubbleSho => ([0.0, 0.25, 1.0], [0.15, 1.0, 0.1], [1.0, 0.1, 0.0]),
            Self::HubbleHoo => ([0.0, 0.9, 0.8], [0.75, 0.2, 0.05], [1.0, 0.1, 0.0]),
            Self::JwstNirCam => ([0.0, 0.25, 1.1], [0.2, 0.95, 0.3], [1.05, 0.2, 0.0]),
            Self::NgrWideField => ([0.05, 0.2, 1.05], [0.2, 0.85, 0.25], [0.95, 0.3, 0.0]),
            Self::NaturalRgb => ([0.0, 0.0, 1.0], [0.0, 1.0, 0.0], [1.0, 0.0, 0.0]),
        }
    }
}

/// Chromaticity-preserving Lupton/asinh stretch delegating to `cubecl_kernels`.
pub fn asinh_stretch_scalar(x: f64, softening: f64, gain: f64) -> f64 {
    f64::from(
        crate::cubecl_kernels::batch_asinh_stretch_cpu(&[x as f32], softening as f32, gain as f32)[0],
    )
}

/// Colorify 3 co-registered floating-point sensor bands `(band_blue, band_mid, band_red)`
/// into an RGBA8 astrophotography frame using the chosen observatory palette and asinh stretch.
pub fn colorify_three_band_image(
    width: usize,
    height: usize,
    band_low: &[f32],
    band_mid: &[f32],
    band_high: &[f32],
    palette: AstrophotographyPalette,
    softening: f64,
    gain: f64,
) -> Result<RgbaImage, String> {
    let n = width * height;
    if band_low.len() != n || band_mid.len() != n || band_high.len() != n {
        return Err("All 3 spectral bands must match width * height".to_string());
    }
    let (wr, wg, wb) = palette.channel_gains();
    let max_val = band_low
        .iter()
        .chain(band_mid.iter())
        .chain(band_high.iter())
        .copied()
        .fold(1e-6f32, f32::max) as f64;

    let mut pixels = Vec::with_capacity(n * 4);
    for i in 0..n {
        let b0 = (band_low[i].max(0.0) as f64) / max_val;
        let b1 = (band_mid[i].max(0.0) as f64) / max_val;
        let b2 = (band_high[i].max(0.0) as f64) / max_val;
        let r_lin = (wr[0] * b0 + wr[1] * b1 + wr[2] * b2).max(0.0);
        let g_lin = (wg[0] * b0 + wg[1] * b1 + wg[2] * b2).max(0.0);
        let b_lin = (wb[0] * b0 + wb[1] * b1 + wb[2] * b2).max(0.0);
        let lum = (r_lin + g_lin + b_lin) / 3.0;
        let lum_stretched = asinh_stretch_scalar(lum, softening, gain);
        let scale = if lum > 1e-9 { lum_stretched / lum } else { 0.0 };
        pixels.push((r_lin * scale * 255.0).clamp(0.0, 255.0).round() as u8);
        pixels.push((g_lin * scale * 255.0).clamp(0.0, 255.0).round() as u8);
        pixels.push((b_lin * scale * 255.0).clamp(0.0, 255.0).round() as u8);
        pixels.push(255);
    }
    RgbaImage::new(width as u32, height as u32, pixels).map_err(|e| e.to_string())
}

/// Convert the radial brightness profile of an astrophotography image into a mono PCM
/// audio sonification suitable for `signals_simultr::media::write_wav_mono_f32`.
pub fn sonify_image_radial(img: &RgbaImage, sample_rate: u32, duration_s: f32) -> Vec<f32> {
    let w = img.width as usize;
    let h = img.height as usize;
    let bins = 64usize;
    let mut ring_sum = vec![0.0f64; bins];
    let mut ring_cnt = vec![0usize; bins];
    let cx = (w as f64) * 0.5;
    let cy = (h as f64) * 0.5;
    let max_r = (cx * cx + cy * cy).sqrt().max(1.0);
    for y in 0..h {
        for x in 0..w {
            let off = (y * w + x) * 4;
            let lum = (f64::from(img.pixels[off])
                + f64::from(img.pixels[off + 1])
                + f64::from(img.pixels[off + 2]))
                / (3.0 * 255.0);
            let r = ((x as f64 - cx).powi(2) + (y as f64 - cy).powi(2)).sqrt();
            let bin = ((r / max_r) * ((bins - 1) as f64)).round() as usize;
            ring_sum[bin] += lum;
            ring_cnt[bin] += 1;
        }
    }
    let profile: Vec<f32> = (0..bins)
        .map(|b| {
            if ring_cnt[b] > 0 {
                (ring_sum[b] / ring_cnt[b] as f64) as f32
            } else {
                0.0
            }
        })
        .collect();
    let total = ((sample_rate as f32) * duration_s.max(0.05)).round() as usize;
    let mut out = Vec::with_capacity(total);
    let mut phase = 0.0f32;
    for i in 0..total {
        let t = (i as f32) / (total.max(1) as f32);
        let idx = ((t * (bins - 1) as f32).floor() as usize).min(bins - 1);
        let amp = profile[idx].clamp(0.0, 1.0);
        let freq = 220.0 + 660.0 * amp;
        phase += 2.0 * std::f32::consts::PI * freq / (sample_rate as f32);
        out.push(0.5 * amp * phase.sin());
    }
    out
}
