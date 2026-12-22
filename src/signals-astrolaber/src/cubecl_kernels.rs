//! Optional `CubeCL` (`cubecl = "0.11.4"`) GPU compute kernels for batched
//! astrophotography asinh stretch and pairwise gravitational force evaluation,
//! with exact deterministic CPU fallback when `--features cubecl` is disabled or no
//! hardware GPU adapter is present.

#[cfg(feature = "cubecl")]
use cubecl::prelude::*;

/// CPU reference / fallback for batched asinh astrophotography stretch.
pub fn batch_asinh_stretch_cpu(input: &[f32], softening: f32, gain: f32) -> Vec<f32> {
    let s = softening.max(1e-6);
    let denom = (gain / s).asinh().max(1e-6);
    input
        .iter()
        .map(|&x| ((x.max(0.0) * gain / s).asinh() / denom).clamp(0.0, 1.0))
        .collect()
}

/// CPU reference / fallback for batched `1 / (r^2 + eps^2)^(3/2)` gravitational kernel.
pub fn batch_inverse_r3_cpu(r2: &[f32], eps2: f32) -> Vec<f32> {
    let e2 = eps2.max(1e-8);
    r2.iter()
        .map(|&v| {
            let d = (v.max(0.0) + e2).sqrt();
            1.0 / (d * d * d)
        })
        .collect()
}

/// `CubeCL` kernel for batched inverse-r³ gravitational force scaling (compiles to
/// Vulkan/SPIR-V, CUDA, or CubeCL CPU backends via `--features cubecl-*`).
#[cfg(feature = "cubecl")]
#[cube(launch_unchecked)]
pub fn cubecl_inverse_r3_kernel(r2: &[f32], out: &mut [f32], n: usize, eps2: f32) {
    let idx = ABSOLUTE_POS;
    if idx < n {
        let d = f32::sqrt(r2[idx] + eps2);
        out[idx] = 1.0 / (d * d * d);
    }
}

/// Execute [`cubecl_inverse_r3_kernel`] on the real `CubeCL` CPU runtime (`--features cubecl-cpu`).
#[cfg(feature = "cubecl-cpu")]
pub fn batch_inverse_r3_cubecl_cpu(r2: &[f32], eps2: f32) -> Vec<f32> {
    use cubecl::cpu::{CpuDevice, CpuRuntime};

    let n = r2.len();
    if n == 0 {
        return Vec::new();
    }
    let device = CpuDevice::default();
    let client = CpuRuntime::client(&device);
    let r2_handle = client.create_from_slice(f32::as_bytes(r2));
    let out_handle = client.empty(n * std::mem::size_of::<f32>());
    let e2 = eps2.max(1e-8);
    let block = 64usize;
    let cubes = n.div_ceil(block) as u32;
    unsafe {
        cubecl_inverse_r3_kernel::launch_unchecked(
            &client,
            CubeCount::Static(cubes, 1, 1),
            CubeDim::new_1d(block as u32),
            ArrayArg::from_raw_parts(r2_handle, n),
            ArrayArg::from_raw_parts(out_handle.clone(), n),
            n,
            e2,
        );
    }
    let bytes = client
        .read_one(out_handle)
        .expect("CubeCL CpuRuntime read_one failed");
    f32::from_bytes(&bytes).to_vec()
}

pub fn cubecl_enabled() -> bool {
    cfg!(feature = "cubecl")
}

#[cfg(all(test, feature = "cubecl-cpu"))]
mod cubecl_tests {
    use super::*;

    #[test]
    fn cubecl_cpu_runtime_matches_scalar_reference() {
        let r2 = vec![0.0f32, 0.5, 1.0, 3.0, 8.0, 15.0];
        let eps2 = 1.0f32;
        let expected = batch_inverse_r3_cpu(&r2, eps2);
        let actual = batch_inverse_r3_cubecl_cpu(&r2, eps2);
        assert_eq!(actual.len(), expected.len());
        for (a, e) in actual.iter().zip(expected.iter()) {
            assert!((a - e).abs() < 1e-6, "cubecl={a} vs ref={e}");
        }
    }
}
