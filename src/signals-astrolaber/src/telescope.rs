//! Astronomical telescopy image processing for Hubble, JWST, and Nancy Grace Roman (NGR)
//! reusing `signals_numerical_adapter::multi_array_imaging` (FITS I/O, NGC 4151 fixture,
//! cosmic-ray masking, and Grassmannian multispectral projection) and `signals_simultr::media`.

use std::path::Path;

use serde::{Deserialize, Serialize};
use signals_numerical_adapter::multi_array_imaging::{
    FitsPrimaryHduF32, analyze_cosmic_rays, hst_wfpc2_ngc4151_u5780205r_fixture_grid,
    multi_exposure_cr_survival_prob, multispectral_grassmannian_subspace_project,
    parse_fits_primary_hdu_f32, serialize_fits_primary_hdu_f32,
};
use signals_simultr::media::{OxideAvMediaIo, RgbaImage};

use crate::colorify::{AstrophotographyPalette, colorify_three_band_image, sonify_image_radial};

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct ObservatorySensorSpec {
    pub id: String,
    pub observatory: String,
    pub instrument: String,
    pub chip_count: usize,
    pub chip_width: usize,
    pub chip_height: usize,
    pub total_active_pixels: u64,
    pub seam_gap_pixels: u64,
    pub spatial_grassmannian_dim_r: u64,
    pub spectral_bands: Vec<String>,
    pub spectral_grassmannian_dim_r: u64,
    pub manifold_label: String,
    pub open_access_source: String,
}

fn gr_real_dim(k: u64, n: u64) -> u64 {
    k * n.saturating_sub(k)
}

/// Authoritative observatory mosaic catalog aligned with
/// `docs/grassmannian-multispectral-hubble-medical-nanoimaging-paper.md`.
pub fn observatory_sensor_catalog() -> Vec<ObservatorySensorSpec> {
    let acs_n: u64 = 2 * 4096 * 2048;
    let wfc3_n: u64 = 2 * 4096 * 2051;
    let jwst_nircam_n: u64 = 10 * 2048 * 2048;
    let jwst_miri_n: u64 = 1032 * 1024;
    let ngr_wfi_n: u64 = 18 * 4096 * 4096;
    vec![
        ObservatorySensorSpec {
            id: "hst-acs-wfc".into(),
            observatory: "Hubble Space Telescope".into(),
            instrument: "ACS/WFC (2× CCD)".into(),
            chip_count: 2,
            chip_width: 4096,
            chip_height: 2048,
            total_active_pixels: acs_n,
            seam_gap_pixels: 50 * 4096,
            spatial_grassmannian_dim_r: gr_real_dim(4, acs_n),
            spectral_bands: vec!["F502N [O III]".into(), "F658N H-alpha".into(), "F673N [S II]".into()],
            spectral_grassmannian_dim_r: gr_real_dim(3, 10),
            manifold_label: "Gr_R(4, 16,777,216) × Gr_R(3, 10)".into(),
            open_access_source: "MAST STScI (e.g., NGC 4151 u5780205r)".into(),
        },
        ObservatorySensorSpec {
            id: "hst-wfc3-uvis".into(),
            observatory: "Hubble Space Telescope".into(),
            instrument: "WFC3/UVIS (2× CCD)".into(),
            chip_count: 2,
            chip_width: 4096,
            chip_height: 2051,
            total_active_pixels: wfc3_n,
            seam_gap_pixels: 31 * 4096,
            spatial_grassmannian_dim_r: gr_real_dim(4, wfc3_n),
            spectral_bands: vec!["F438W".into(), "F606W".into(), "F814W".into()],
            spectral_grassmannian_dim_r: gr_real_dim(3, 8),
            manifold_label: "Gr_R(4, 16,801,792) × Gr_R(3, 8)".into(),
            open_access_source: "MAST STScI Open Archive".into(),
        },
        ObservatorySensorSpec {
            id: "jwst-nircam".into(),
            observatory: "James Webb Space Telescope".into(),
            instrument: "NIRCam (10× H2RG)".into(),
            chip_count: 10,
            chip_width: 2048,
            chip_height: 2048,
            total_active_pixels: jwst_nircam_n,
            seam_gap_pixels: 0,
            spatial_grassmannian_dim_r: gr_real_dim(4, jwst_nircam_n),
            spectral_bands: vec!["F090W".into(), "F200W".into(), "F444W".into()],
            spectral_grassmannian_dim_r: gr_real_dim(3, 29),
            manifold_label: "Gr_R(4, 41,943,040) × Gr_R(3, 29)".into(),
            open_access_source: "MAST JWST Open Archive".into(),
        },
        ObservatorySensorSpec {
            id: "jwst-miri".into(),
            observatory: "James Webb Space Telescope".into(),
            instrument: "MIRI (Si:As IBC)".into(),
            chip_count: 1,
            chip_width: 1032,
            chip_height: 1024,
            total_active_pixels: jwst_miri_n,
            seam_gap_pixels: 0,
            spatial_grassmannian_dim_r: gr_real_dim(4, jwst_miri_n),
            spectral_bands: vec!["F770W".into(), "F1130W".into(), "F1500W".into()],
            spectral_grassmannian_dim_r: gr_real_dim(3, 9),
            manifold_label: "Gr_R(4, 1,056,768) × Gr_R(3, 9)".into(),
            open_access_source: "MAST JWST Open Archive".into(),
        },
        ObservatorySensorSpec {
            id: "ngr-wfi".into(),
            observatory: "Nancy Grace Roman Space Telescope".into(),
            instrument: "WFI (18× H4RG-10)".into(),
            chip_count: 18,
            chip_width: 4096,
            chip_height: 4096,
            total_active_pixels: ngr_wfi_n,
            seam_gap_pixels: 0,
            spatial_grassmannian_dim_r: gr_real_dim(4, ngr_wfi_n),
            spectral_bands: vec!["F087".into(), "F129".into(), "F184".into()],
            spectral_grassmannian_dim_r: gr_real_dim(3, 8),
            manifold_label: "Gr_R(4, 301,989,888) × Gr_R(3, 8)".into(),
            open_access_source: "MAST / IPAC Roman Open Archive".into(),
        },
    ]
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct TelescopeProcessResult {
    pub sensor_id: String,
    pub width: usize,
    pub height: usize,
    pub palette: AstrophotographyPalette,
    pub cosmic_ray_clusters: usize,
    pub masked_pixels: usize,
    pub four_exposure_cr_survival_px: f64,
    pub grassmannian_subspace_energy: f64,
    pub output_photo_path: Option<String>,
    pub output_audio_path: Option<String>,
    pub output_video_path: Option<String>,
}

/// Process open-access FITS bytes (or the real NASA HST WFPC2 NGC 4151 fixture when `fits_bytes` is `None`),
/// mask cosmic rays via 8-connected CCL, run multispectral Grassmannian projection, colorify into RGBA8,
/// and optionally save photo (`.ppm`), sonification audio (`.wav`), and stretch timelapse (`.y4m`) via `oxideav`.
pub fn process_telescope_observation(
    sensor_id: &str,
    fits_bytes: Option<&[u8]>,
    palette: AstrophotographyPalette,
    out_dir: Option<&Path>,
) -> Result<(RgbaImage, TelescopeProcessResult), String> {
    let (grid, cr_mask, gain, extra_planes) = if let Some(raw) = fits_bytes {
        let hdu = parse_fits_primary_hdu_f32(raw).map_err(|e| format!("FITS parse failed: {e}"))?;
        let h = hdu.naxis2;
        let w = hdu.naxis1;
        let plane_sz = w * h;
        let mut g = vec![vec![0.0f32; w]; h];
        let mut m = vec![vec![false; w]; h];
        for r in 0..h {
            for c in 0..w {
                let v = hdu.pixels.get(r * w + c).copied().unwrap_or(0.0);
                g[r][c] = v;
                m[r][c] = v > 500.0;
            }
        }
        // Preserve multi-band FITS cubes (NAXIS3 >= 3) directly instead of synthesizing bands
        let cube_planes = if hdu.naxis3 >= 3 && hdu.pixels.len() >= 3 * plane_sz {
            Some((
                hdu.pixels[0..plane_sz].to_vec(),
                hdu.pixels[plane_sz..2 * plane_sz].to_vec(),
                hdu.pixels[2 * plane_sz..3 * plane_sz].to_vec(),
            ))
        } else {
            None
        };
        (g, m, hdu.atodgain.max(1.0), cube_planes)
    } else {
        let (g, m, gain) = hst_wfpc2_ngc4151_u5780205r_fixture_grid();
        (g, m, gain, None)
    };

    let height = grid.len();
    let width = grid.first().map(|r| r.len()).unwrap_or(0);
    if height == 0 || width == 0 {
        return Err("Empty sensor grid".to_string());
    }

    let clusters = analyze_cosmic_rays(&grid, &cr_mask, gain);
    let masked_pixels: usize = cr_mask
        .iter()
        .flat_map(|row| row.iter())
        .filter(|&&b| b)
        .count();

    let mut clean = vec![0.0f32; width * height];
    for r in 0..height {
        for c in 0..width {
            let v = if cr_mask[r][c] {
                // Local neighbor median fallback for masked cosmic-ray pixel
                let mut acc = 0.0f32;
                let mut cnt = 0usize;
                for dr in -1isize..=1 {
                    for dc in -1isize..=1 {
                        let nr = r as isize + dr;
                        let nc = c as isize + dc;
                        if nr >= 0
                            && nc >= 0
                            && (nr as usize) < height
                            && (nc as usize) < width
                            && !cr_mask[nr as usize][nc as usize]
                        {
                            acc += grid[nr as usize][nc as usize];
                            cnt += 1;
                        }
                    }
                }
                if cnt > 0 { acc / cnt as f32 } else { 0.0 }
            } else {
                grid[r][c].max(0.0)
            };
            clean[r * width + c] = v;
        }
    }

    // Use real 3-band FITS cube planes when provided; otherwise derive synthetic O III / H-alpha / S II analogs
    let (band_low, band_mid, band_high) = if let Some((b0, b1, b2)) = extra_planes {
        (b0, b1, b2)
    } else {
        let b0: Vec<f32> = clean.iter().map(|&v| v * 0.85).collect();
        let b1: Vec<f32> = clean.clone();
        let b2: Vec<f32> = clean
            .iter()
            .enumerate()
            .map(|(i, &v)| v * (0.75 + 0.25 * (((i % width) as f32) / (width.max(1) as f32))))
            .collect();
        (b0, b1, b2)
    };

    let sample_signal = vec![
        band_low[clean.len() / 2] as f64,
        band_mid[clean.len() / 2] as f64,
        band_high[clean.len() / 2] as f64,
    ];
    let basis = vec![vec![1.0, 0.0, 0.0], vec![0.0, 1.0, 0.0]];
    let proj_energy = multispectral_grassmannian_subspace_project(&basis, &sample_signal)
        .map(|(_proj, _res, parallel_energy, _perp_energy)| parallel_energy)
        .unwrap_or(0.0);

    let photo =
        colorify_three_band_image(width, height, &band_low, &band_mid, &band_high, palette, 0.12, 8.0)?;

    let (output_photo_path, output_audio_path, output_video_path) = if let Some(dir) = out_dir {
        std::fs::create_dir_all(dir).map_err(|e| e.to_string())?;
        let mut io = OxideAvMediaIo::new();
        let photo_path = dir.join(format!("{sensor_id}_photo.ppm"));
        io.save_image(&photo_path, &photo).map_err(|e| e.to_string())?;

        let audio_samples = sonify_image_radial(&photo, 16_000, 0.25);
        let audio_path = dir.join(format!("{sensor_id}_sonification.wav"));
        io.save_audio(&audio_path, 16_000, &audio_samples)
            .map_err(|e| e.to_string())?;

        // 4-frame exposure stretch timelapse exported as YUV4MPEG2 video
        let frame_gains = [2.0, 5.0, 8.0, 14.0];
        let mut frames = Vec::with_capacity(frame_gains.len());
        for g in frame_gains {
            frames.push(colorify_three_band_image(
                width, height, &band_low, &band_mid, &band_high, palette, 0.12, g,
            )?);
        }
        let video_path = dir.join(format!("{sensor_id}_stretch.y4m"));
        io.save_video(&video_path, 12, &frames)
            .map_err(|e| e.to_string())?;

        (
            Some(photo_path.display().to_string()),
            Some(audio_path.display().to_string()),
            Some(video_path.display().to_string()),
        )
    } else {
        (None, None, None)
    };

    let sensor_px = observatory_sensor_catalog()
        .into_iter()
        .find(|s| s.id == sensor_id)
        .map(|s| s.total_active_pixels as f64)
        .unwrap_or((width * height) as f64);
    let four_exposure_cr_survival_px = sensor_px * multi_exposure_cr_survival_prob(0.015, 4);

    Ok((
        photo,
        TelescopeProcessResult {
            sensor_id: sensor_id.to_string(),
            width,
            height,
            palette,
            cosmic_ray_clusters: clusters.len(),
            masked_pixels,
            four_exposure_cr_survival_px,
            grassmannian_subspace_energy: proj_energy,
            output_photo_path,
            output_audio_path,
            output_video_path,
        },
    ))
}

/// Helper to round-trip a 2D image through real FITS primary HDU serialization.
pub fn encode_sensor_fits(width: usize, height: usize, pixels: Vec<f32>) -> Result<Vec<u8>, String> {
    let hdu = FitsPrimaryHduF32 {
        naxis1: width,
        naxis2: height,
        naxis3: 1,
        telescop: "JWST".to_string(),
        instrume: "NIRCAM".to_string(),
        targname: "ASTROLABER".to_string(),
        rootname: "astrolaber".to_string(),
        atodgain: 2.0,
        exptime: 100.0,
        pixels,
    };
    serialize_fits_primary_hdu_f32(&hdu).map_err(|e| e.to_string())
}
