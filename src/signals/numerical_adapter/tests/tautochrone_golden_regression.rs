//! Golden BPM & WGSL shader regression test (`TSB-4` / `TSB-5`).
//!
//! Validates all 4 WGSL compute shaders (`tautochrone_fft_radix2.wgsl`,
//! `tautochrone_bpm_step.wgsl`, `tautochrone_oam_reduce.wgsl`, `gksl_mpemba.wgsl`),
//! verifies the 128x128 NumPy golden complex64 field (`tautochrone_sig_out.f32`)
//! and PNG (`tautochrone_sig_out.png`), and computes the 4th-order centered
//! finite-difference OAM expectation `<L_y>` matching `tautochrone_oam_reduce.wgsl`.

use std::fs;
use std::path::PathBuf;

fn repo_root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../..")
}

#[test]
fn wgsl_compute_shaders_present_and_well_formed() {
    let root = repo_root();
    let shaders = [
        ("web/shaders/tautochrone_fft_radix2.wgsl", "@compute"),
        ("web/shaders/tautochrone_bpm_step.wgsl", "@compute"),
        ("web/shaders/tautochrone_oam_reduce.wgsl", "subgroupAdd"),
        ("web/shaders/gksl_mpemba.wgsl", "tautochrone_cavity_potential"),
    ];
    for (rel, marker) in shaders {
        let content = fs::read_to_string(root.join(rel))
            .unwrap_or_else(|e| panic!("failed to read {rel}: {e}"));
        assert!(
            content.contains(marker),
            "shader {rel} missing expected marker {marker}"
        );
    }
}

#[test]
fn golden_bpm_field_png_and_fourth_order_oam_expectation() {
    let root = repo_root();
    let f32_bytes = fs::read(root.join("tests/golden/tautochrone_sig_out.f32"))
        .expect("missing tests/golden/tautochrone_sig_out.f32");
    let n = 128usize;
    assert_eq!(f32_bytes.len(), n * n * 2 * 4);

    let mut re = vec![0.0_f64; n * n];
    let mut im = vec![0.0_f64; n * n];
    for idx in 0..(n * n) {
        let base = idx * 8;
        re[idx] = f32::from_le_bytes(f32_bytes[base..base + 4].try_into().unwrap()) as f64;
        im[idx] = f32::from_le_bytes(f32_bytes[base + 4..base + 8].try_into().unwrap()) as f64;
        assert!(re[idx].is_finite() && im[idx].is_finite());
    }

    // 4th-order centered finite difference <L_y> = <z p_x - x p_z> matching tautochrone_oam_reduce.wgsl
    let span = 36.0_f64;
    let dx = span / (n as f64);
    let mut ly_num = 0.0_f64;
    let mut norm_den = 0.0_f64;
    for iz in 2..(n - 2) {
        let z = -0.5 * span + (iz as f64) * dx;
        for ix in 2..(n - 2) {
            let x = -0.5 * span + (ix as f64) * dx;
            let idx = iz * n + ix;
            let pr = re[idx];
            let pi = im[idx];
            let dpsi_dx_r = (-re[iz * n + ix + 2] + 8.0 * re[iz * n + ix + 1]
                - 8.0 * re[iz * n + ix - 1]
                + re[iz * n + ix - 2])
                / (12.0 * dx);
            let dpsi_dx_i = (-im[iz * n + ix + 2] + 8.0 * im[iz * n + ix + 1]
                - 8.0 * im[iz * n + ix - 1]
                + im[iz * n + ix - 2])
                / (12.0 * dx);
            let dpsi_dz_r = (-re[(iz + 2) * n + ix] + 8.0 * re[(iz + 1) * n + ix]
                - 8.0 * re[(iz - 1) * n + ix]
                + re[(iz - 2) * n + ix])
                / (12.0 * dx);
            let dpsi_dz_i = (-im[(iz + 2) * n + ix] + 8.0 * im[(iz + 1) * n + ix]
                - 8.0 * im[(iz - 1) * n + ix]
                + im[(iz - 2) * n + ix])
                / (12.0 * dx);

            // L_y = -i (x d/dz - z d/dx) -> Re(psi^* L_y psi) = pr * (x dpsi_dz_i - z dpsi_dx_i) - pi * (x dpsi_dz_r - z dpsi_dx_r)
            let op_r = x * dpsi_dz_r - z * dpsi_dx_r;
            let op_i = x * dpsi_dz_i - z * dpsi_dx_i;
            ly_num += pr * op_i - pi * op_r;
            norm_den += pr * pr + pi * pi;
        }
    }
    let l_y = ly_num / norm_den.max(1e-15);
    assert!(
        (l_y.abs() - 2.5).abs() < 0.20,
        "expected |<L_y>| near 2.5 for (l1=1, l2=4), got {l_y}"
    );

    let png_bytes = fs::read(root.join("tests/golden/tautochrone_sig_out.png"))
        .expect("missing tests/golden/tautochrone_sig_out.png");
    assert_eq!(&png_bytes[0..8], b"\x89PNG\r\n\x1a\n");
    let width = u32::from_be_bytes(png_bytes[16..20].try_into().unwrap());
    let height = u32::from_be_bytes(png_bytes[20..24].try_into().unwrap());
    assert_eq!((width, height), (128, 128));
}
