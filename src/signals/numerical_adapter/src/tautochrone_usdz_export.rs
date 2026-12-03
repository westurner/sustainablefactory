//! Portable, zero-dependency USDZ exporter for the Stage 3 Semi-Dirac Quantum
//! Tautochrone Taper and 3-Petal (`l1=1, l2=4`) Helical OAM Superposition Isosurface.
//!
//! Writes a valid uncompressed ZIP (`.usdz`) archive with 64-byte-aligned payload
//! containing an ASCII `#usda 1.0` scene with both mesh prims and vertex colors.

use crate::cannon_mask_cad::TautochroneWaistSpec;
use std::f32::consts::{PI, TAU};
use std::fmt::Write as _;
use std::fs;
use std::io;
use std::path::Path;

#[cfg(feature = "python")]
use pyo3::prelude::*;

#[derive(Clone, Debug)]
pub struct TriMesh {
    pub positions: Vec<[f32; 3]>,
    pub indices: Vec<u32>,
}

fn hsv_to_rgb(h: f32, s: f32, v: f32) -> [f32; 3] {
    let h6 = h.rem_euclid(1.0) * 6.0;
    let c = v * s;
    let x = c * (1.0 - ((h6 % 2.0) - 1.0).abs());
    let m = v - c;
    let (r, g, b) = if h6 < 1.0 {
        (c, x, 0.0)
    } else if h6 < 2.0 {
        (x, c, 0.0)
    } else if h6 < 3.0 {
        (0.0, c, x)
    } else if h6 < 4.0 {
        (0.0, x, c)
    } else if h6 < 5.0 {
        (x, 0.0, c)
    } else {
        (c, 0.0, x)
    };
    [r + m, g + m, b + m]
}

/// Generates a tubular mesh for the Stage 3 quartic-compensated ring-core envelope.
pub fn build_tautochrone_taper_mesh(
    spec: &TautochroneWaistSpec,
    n_y: usize,
    n_theta: usize,
) -> (TriMesh, Vec<[f32; 3]>) {
    let mut positions = Vec::with_capacity((n_y + 1) * n_theta);
    let mut colors = Vec::with_capacity((n_y + 1) * n_theta);
    let mut indices = Vec::with_capacity(n_y * n_theta * 6);

    for iy in 0..=n_y {
        let y_um = spec.stage3_length_um * (iy as f64) / (n_y as f64);
        let r_um = spec.half_width_um(y_um) as f32;
        let y_centered = (y_um - spec.focal_y_um) as f32;
        for it in 0..n_theta {
            let theta = TAU * (it as f32) / (n_theta as f32);
            positions.push([r_um * theta.cos(), y_centered, r_um * theta.sin()]);
            colors.push([0.30, 0.63, 1.00]);
        }
    }

    for iy in 0..n_y {
        let row0 = (iy * n_theta) as u32;
        let row1 = ((iy + 1) * n_theta) as u32;
        for it in 0..n_theta {
            let next = ((it + 1) % n_theta) as u32;
            let a = row0 + it as u32;
            let b = row0 + next;
            let c = row1 + next;
            let d = row1 + it as u32;
            indices.extend_from_slice(&[a, b, c, a, c, d]);
        }
    }

    (TriMesh { positions, indices }, colors)
}

/// Generates the 3-petal (`l1=1, l2=4`) helical OAM intensity isosurface mesh
/// with phase-mapped HSV vertex colors across Stage 3 (`y in [0, 170 um]`).
pub fn build_three_petal_oam_mesh(
    spec: &TautochroneWaistSpec,
    z6_charge: i32,
    n_y: usize,
    n_theta: usize,
) -> (TriMesh, Vec<[f32; 3]>) {
    let gate_phase = (z6_charge.rem_euclid(6) as f32) * (PI / 3.0);
    let mut positions = Vec::with_capacity((n_y + 1) * n_theta);
    let mut colors = Vec::with_capacity((n_y + 1) * n_theta);
    let mut indices = Vec::with_capacity(n_y * n_theta * 6);

    for iy in 0..=n_y {
        let u = (iy as f32) / (n_y as f32);
        let y_um = spec.stage3_length_um as f32 * u;
        let y_centered = y_um - (spec.focal_y_um as f32);
        let r_base = (spec.half_width_um(y_um as f64) as f32) * 0.72;
        let t = ((u - 0.25) / 0.50).clamp(0.0, 1.0);
        let smooth_xpm = t * t * (3.0 - 2.0 * t);
        let rel_phase = -3.0 * PI * u + gate_phase * smooth_xpm;

        for it in 0..n_theta {
            let phi = TAU * (it as f32) / (n_theta as f32);
            let psi_re = phi.cos() + (4.0 * phi + rel_phase).cos();
            let psi_im = phi.sin() + (4.0 * phi + rel_phase).sin();
            let amp = (psi_re * psi_re + psi_im * psi_im).sqrt() * 0.5;
            let r_petal = r_base * (0.35 + 0.65 * amp);
            positions.push([r_petal * phi.cos(), y_centered, r_petal * phi.sin()]);
            let hue = (psi_im.atan2(psi_re) / TAU).rem_euclid(1.0);
            colors.push(hsv_to_rgb(hue, 0.85, 0.40 + 0.60 * amp));
        }
    }

    for iy in 0..n_y {
        let row0 = (iy * n_theta) as u32;
        let row1 = ((iy + 1) * n_theta) as u32;
        for it in 0..n_theta {
            let next = ((it + 1) % n_theta) as u32;
            let a = row0 + it as u32;
            let b = row0 + next;
            let c = row1 + next;
            let d = row1 + it as u32;
            indices.extend_from_slice(&[a, b, c, a, c, d]);
        }
    }

    (TriMesh { positions, indices }, colors)
}

fn format_usda_mesh(name: &str, mesh: &TriMesh, colors: &[[f32; 3]], opacity: f32) -> String {
    let mut out = String::new();
    let _ = writeln!(out, "    def Mesh \"{name}\" {{");
    let n_tris = mesh.indices.len() / 3;
    let _ = write!(out, "        int[] faceVertexCounts = [");
    for i in 0..n_tris {
        if i > 0 {
            out.push_str(", ");
        }
        out.push('3');
    }
    out.push_str("]\n");

    let _ = write!(out, "        int[] faceVertexIndices = [");
    for (i, idx) in mesh.indices.iter().enumerate() {
        if i > 0 {
            out.push_str(", ");
        }
        let _ = write!(out, "{idx}");
    }
    out.push_str("]\n");

    let _ = write!(out, "        point3f[] points = [");
    for (i, p) in mesh.positions.iter().enumerate() {
        if i > 0 {
            out.push_str(", ");
        }
        let _ = write!(out, "({:.4}, {:.4}, {:.4})", p[0], p[1], p[2]);
    }
    out.push_str("]\n");

    let _ = write!(out, "        color3f[] primvars:displayColor = [");
    for (i, c) in colors.iter().enumerate() {
        if i > 0 {
            out.push_str(", ");
        }
        let _ = write!(out, "({:.4}, {:.4}, {:.4})", c[0], c[1], c[2]);
    }
    out.push_str("]\n");
    let _ = writeln!(out, "        float[] primvars:displayOpacity = [{opacity:.3}]");
    out.push_str("    }\n");
    out
}

fn crc32(bytes: &[u8]) -> u32 {
    let mut crc = 0xFFFF_FFFFu32;
    for &b in bytes {
        crc ^= b as u32;
        for _ in 0..8 {
            let mask = (crc & 1).wrapping_neg();
            crc = (crc >> 1) ^ (0xEDB8_8320 & mask);
        }
    }
    !crc
}

/// Packages a single uncompressed 64-byte-aligned `.usda` payload into a valid `.usdz` ZIP archive.
fn pack_uncompressed_usdz(entry_name: &str, payload: &[u8]) -> Vec<u8> {
    let name_bytes = entry_name.as_bytes();
    let base_header_len = 30 + name_bytes.len();
    let pad = (64 - (base_header_len % 64)) % 64;
    let extra = vec![0u8; pad];
    let crc = crc32(payload);
    let size = payload.len() as u32;

    let mut out = Vec::with_capacity(base_header_len + pad + payload.len() + 128);
    // Local file header
    out.extend_from_slice(&0x0403_4b50u32.to_le_bytes());
    out.extend_from_slice(&20u16.to_le_bytes()); // version needed
    out.extend_from_slice(&0u16.to_le_bytes()); // flags
    out.extend_from_slice(&0u16.to_le_bytes()); // compression = STORED (0)
    out.extend_from_slice(&0u16.to_le_bytes()); // mod time
    out.extend_from_slice(&0u16.to_le_bytes()); // mod date
    out.extend_from_slice(&crc.to_le_bytes());
    out.extend_from_slice(&size.to_le_bytes());
    out.extend_from_slice(&size.to_le_bytes());
    out.extend_from_slice(&(name_bytes.len() as u16).to_le_bytes());
    out.extend_from_slice(&(extra.len() as u16).to_le_bytes());
    out.extend_from_slice(name_bytes);
    out.extend_from_slice(&extra);
    out.extend_from_slice(payload);

    let cd_offset = out.len() as u32;
    // Central directory header
    out.extend_from_slice(&0x0201_4b50u32.to_le_bytes());
    out.extend_from_slice(&20u16.to_le_bytes());
    out.extend_from_slice(&20u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&crc.to_le_bytes());
    out.extend_from_slice(&size.to_le_bytes());
    out.extend_from_slice(&size.to_le_bytes());
    out.extend_from_slice(&(name_bytes.len() as u16).to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u32.to_le_bytes());
    out.extend_from_slice(&0u32.to_le_bytes()); // local header offset
    out.extend_from_slice(name_bytes);

    let cd_size = (out.len() as u32) - cd_offset;
    // End of central directory record
    out.extend_from_slice(&0x0605_4b50u32.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out.extend_from_slice(&1u16.to_le_bytes());
    out.extend_from_slice(&1u16.to_le_bytes());
    out.extend_from_slice(&cd_size.to_le_bytes());
    out.extend_from_slice(&cd_offset.to_le_bytes());
    out.extend_from_slice(&0u16.to_le_bytes());
    out
}

/// Exports both the Stage 3 semi-Dirac tautochrone taper and the calibrated
/// 3-petal `Z_6` OAM superposition isosurface into a single uncompressed `.usdz` archive.
pub fn export_tautochrone_oam_usdz(
    spec: &TautochroneWaistSpec,
    z6_charge: i32,
    out_path: &Path,
) -> io::Result<()> {
    let (taper_mesh, taper_colors) = build_tautochrone_taper_mesh(spec, 32, 24);
    let (petal_mesh, petal_colors) = build_three_petal_oam_mesh(spec, z6_charge, 48, 36);

    let mut usda = String::from(
        "#usda 1.0\n(\n    metersPerUnit = 1e-06\n    upAxis = \"Z\"\n    defaultPrim = \"TautochroneSolitonBus\"\n)\n\ndef Xform \"TautochroneSolitonBus\" {\n",
    );
    usda.push_str(&format_usda_mesh(
        "Stage3_SemiDirac_Taper",
        &taper_mesh,
        &taper_colors,
        0.25,
    ));
    let petal_name = format!("OAM_3Petal_Z6_q{}", z6_charge.rem_euclid(6));
    usda.push_str(&format_usda_mesh(&petal_name, &petal_mesh, &petal_colors, 0.92));
    usda.push_str("}\n");

    let archive = pack_uncompressed_usdz("tautochrone_oam.usda", usda.as_bytes());
    if let Some(parent) = out_path.parent()
        && !parent.as_os_str().is_empty()
    {
        fs::create_dir_all(parent)?;
    }
    fs::write(out_path, archive)
}

#[cfg(feature = "python")]
#[pyfunction]
#[pyo3(signature = (out_path, z6_charge = 1, quartic_trim_coeff = -0.018))]
pub fn py_export_tautochrone_oam_usdz(
    out_path: &str,
    z6_charge: i32,
    quartic_trim_coeff: f64,
) -> PyResult<String> {
    let spec = TautochroneWaistSpec {
        quartic_trim_coeff,
        ..TautochroneWaistSpec::default()
    };
    let path = Path::new(out_path);
    export_tautochrone_oam_usdz(&spec, z6_charge, path)
        .map_err(|e| pyo3::exceptions::PyIOError::new_err(e.to_string()))?;
    Ok(out_path.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn usdz_export_produces_valid_64byte_aligned_zip() {
        let spec = TautochroneWaistSpec::default();
        let tmp_dir = std::path::PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("../../..")
            .join(".tmp");
        let _ = fs::create_dir_all(&tmp_dir);
        let out = tmp_dir.join("test_tautochrone_oam.usdz");
        export_tautochrone_oam_usdz(&spec, 2, &out).unwrap();
        let bytes = fs::read(&out).unwrap();
        assert_eq!(&bytes[0..4], b"PK\x03\x04");
        let name_len = u16::from_le_bytes([bytes[26], bytes[27]]) as usize;
        let extra_len = u16::from_le_bytes([bytes[28], bytes[29]]) as usize;
        assert_eq!((30 + name_len + extra_len) % 64, 0);
        let text = String::from_utf8_lossy(&bytes);
        assert!(text.contains("Stage3_SemiDirac_Taper"));
        assert!(text.contains("OAM_3Petal_Z6_q2"));
        let _ = fs::remove_file(&out);
    }
}
