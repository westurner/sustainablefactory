//! Multi-architecture `QCI-NCM-MLGRU` ternary BitLinear + diagonal recurrence kernels
//! for `x86_64` (AVX2 branchless bitwise-mask + `vaddpd`), `aarch64` (ARM NEON `vaddq_f64`),
//! and `riscv64` (`riscv64gc` branchless bitmask-add), with zero floating-point multiplications
//! in the ternary projections.

use std::time::Instant;

use crate::quantum_causal_inference::{
    mlgru_qci_ncm_coherent_kgc_score, mlgru_sigmoid, mlgru_silu, mlgru_state_step,
};

/// Active architecture backend identifier.
pub fn active_arch_name() -> &'static str {
    #[cfg(target_arch = "x86_64")]
    {
        if std::is_x86_feature_detected!("avx2") {
            return "x86_64-avx2";
        }
        return "x86_64-sse2-scalar";
    }
    #[cfg(target_arch = "aarch64")]
    {
        return "aarch64-neon";
    }
    #[cfg(target_arch = "riscv64")]
    {
        return "riscv64gc-bitmask";
    }
    #[cfg(not(any(
        target_arch = "x86_64",
        target_arch = "aarch64",
        target_arch = "riscv64"
    )))]
    {
        "portable-scalar"
    }
}

/// Pre-encoded 64-bit active & sign masks for a ternary weight vector `w[j] in {-1, 0, +1}`,
/// enabling branchless zero-FP-MAC ternary accumulation `(x & active) ^ sign`.
#[derive(Debug, Clone)]
pub struct TernaryMaskRow {
    pub active_masks: Vec<u64>,
    pub sign_masks: Vec<u64>,
}

impl TernaryMaskRow {
    pub fn from_i8(w: &[i8]) -> Self {
        let mut active_masks = Vec::with_capacity(w.len());
        let mut sign_masks = Vec::with_capacity(w.len());
        for &wi in w {
            match wi {
                1 => {
                    active_masks.push(u64::MAX);
                    sign_masks.push(0);
                }
                -1 => {
                    active_masks.push(u64::MAX);
                    sign_masks.push(1u64 << 63);
                }
                _ => {
                    active_masks.push(0);
                    sign_masks.push(0);
                }
            }
        }
        Self {
            active_masks,
            sign_masks,
        }
    }
}

/// Scalar reference ternary accumulation using branchless bitmasking (zero FP-MACs).
#[inline]
pub fn ternary_accumulate_scalar(x: &[f64], row: &TernaryMaskRow) -> f64 {
    let mut acc = 0.0_f64;
    for ((&xj, &act), &sgn) in x
        .iter()
        .zip(row.active_masks.iter())
        .zip(row.sign_masks.iter())
    {
        let masked = f64::from_bits((xj.to_bits() & act) ^ sgn);
        acc += masked;
    }
    acc
}

/// `x86_64` AVX2 ternary accumulation: 4 `f64`s per cycle using `_mm256_and_si256` /
/// `_mm256_xor_si256` + `_mm256_add_pd` with zero `vmulpd` instructions.
#[cfg(target_arch = "x86_64")]
#[target_feature(enable = "avx2")]
unsafe fn ternary_accumulate_avx2(x: &[f64], row: &TernaryMaskRow) -> f64 {
    use std::arch::x86_64::*;

    let n = x.len().min(row.active_masks.len());
    let mut i = 0usize;
    let mut vsum = _mm256_setzero_pd();

    while i + 4 <= n {
        let vx = unsafe { _mm256_loadu_pd(x.as_ptr().add(i)) };
        let vact = unsafe { _mm256_loadu_si256(row.active_masks.as_ptr().add(i) as *const __m256i) };
        let vsgn = unsafe { _mm256_loadu_si256(row.sign_masks.as_ptr().add(i) as *const __m256i) };
        let vbits = _mm256_castpd_si256(vx);
        let vmasked = _mm256_xor_si256(_mm256_and_si256(vbits, vact), vsgn);
        vsum = _mm256_add_pd(vsum, _mm256_castsi256_pd(vmasked));
        i += 4;
    }

    let mut tmp = [0.0_f64; 4];
    unsafe { _mm256_storeu_pd(tmp.as_mut_ptr(), vsum) };
    let mut acc = (tmp[0] + tmp[1]) + (tmp[2] + tmp[3]);
    while i < n {
        let masked = f64::from_bits((x[i].to_bits() & row.active_masks[i]) ^ row.sign_masks[i]);
        acc += masked;
        i += 1;
    }
    acc
}

/// `aarch64` ARM NEON ternary accumulation: 2 `f64`s per 128-bit lane using
/// `vandq_u64` / `veorq_u64` + `vaddq_f64` with zero `fmul` instructions.
#[cfg(target_arch = "aarch64")]
unsafe fn ternary_accumulate_neon(x: &[f64], row: &TernaryMaskRow) -> f64 {
    use std::arch::aarch64::*;

    let n = x.len().min(row.active_masks.len());
    let mut i = 0usize;
    let mut vsum = unsafe { vdupq_n_f64(0.0) };

    while i + 2 <= n {
        let vx = unsafe { vld1q_f64(x.as_ptr().add(i)) };
        let vact = unsafe { vld1q_u64(row.active_masks.as_ptr().add(i)) };
        let vsgn = unsafe { vld1q_u64(row.sign_masks.as_ptr().add(i)) };
        let vbits = unsafe { vreinterpretq_u64_f64(vx) };
        let vmasked = unsafe { veorq_u64(vandq_u64(vbits, vact), vsgn) };
        vsum = unsafe { vaddq_f64(vsum, vreinterpretq_f64_u64(vmasked)) };
        i += 2;
    }

    let mut tmp = [0.0_f64; 2];
    unsafe { vst1q_f64(tmp.as_mut_ptr(), vsum) };
    let mut acc = tmp[0] + tmp[1];
    while i < n {
        let masked = f64::from_bits((x[i].to_bits() & row.active_masks[i]) ^ row.sign_masks[i]);
        acc += masked;
        i += 1;
    }
    acc
}

/// `riscv64` (`riscv64gc`) 4-way unrolled branchless bitmask-add ternary accumulation.
#[cfg(target_arch = "riscv64")]
#[inline]
fn ternary_accumulate_riscv64(x: &[f64], row: &TernaryMaskRow) -> f64 {
    let n = x.len().min(row.active_masks.len());
    let mut i = 0usize;
    let mut s0 = 0.0_f64;
    let mut s1 = 0.0_f64;
    let mut s2 = 0.0_f64;
    let mut s3 = 0.0_f64;
    while i + 4 <= n {
        s0 += f64::from_bits((x[i].to_bits() & row.active_masks[i]) ^ row.sign_masks[i]);
        s1 += f64::from_bits((x[i + 1].to_bits() & row.active_masks[i + 1]) ^ row.sign_masks[i + 1]);
        s2 += f64::from_bits((x[i + 2].to_bits() & row.active_masks[i + 2]) ^ row.sign_masks[i + 2]);
        s3 += f64::from_bits((x[i + 3].to_bits() & row.active_masks[i + 3]) ^ row.sign_masks[i + 3]);
        i += 4;
    }
    let mut acc = (s0 + s1) + (s2 + s3);
    while i < n {
        acc += f64::from_bits((x[i].to_bits() & row.active_masks[i]) ^ row.sign_masks[i]);
        i += 1;
    }
    acc
}

/// Architecture-dispatched zero-FP-MAC ternary accumulation (`x86_64` AVX2, `aarch64` NEON,
/// `riscv64` unrolled bitmask, or scalar fallback).
#[inline]
pub fn ternary_accumulate_arch(x: &[f64], row: &TernaryMaskRow) -> f64 {
    #[cfg(target_arch = "x86_64")]
    {
        if std::is_x86_feature_detected!("avx2") {
            return unsafe { ternary_accumulate_avx2(x, row) };
        }
        return ternary_accumulate_scalar(x, row);
    }
    #[cfg(target_arch = "aarch64")]
    {
        return unsafe { ternary_accumulate_neon(x, row) };
    }
    #[cfg(target_arch = "riscv64")]
    {
        return ternary_accumulate_riscv64(x, row);
    }
    #[cfg(not(any(
        target_arch = "x86_64",
        target_arch = "aarch64",
        target_arch = "riscv64"
    )))]
    {
        ternary_accumulate_scalar(x, row)
    }
}

/// Runs a 4-level coarse-to-fine `QCI-NCM-MLGRU` pass (`l = [16, 32, 64, 128]`) with dimension
/// `d_model`, returning `(final_h_norm, vrc_destructive_residual, max_arch_vs_scalar_err)`.
pub fn verify_qci_ncm_mlgru_arch_pass(d_model: usize) -> (f64, f64, f64) {
    let levels = [16usize, 32, 64, 128];
    let wf: Vec<i8> = (0..d_model).map(|j| [1, 0, -1, 1][j % 4]).collect();
    let wc: Vec<i8> = (0..d_model).map(|j| [1, 1, 0, -1][j % 4]).collect();
    let wg: Vec<i8> = (0..d_model).map(|j| [0, -1, 1, 1][j % 4]).collect();
    let row_f = TernaryMaskRow::from_i8(&wf);
    let row_c = TernaryMaskRow::from_i8(&wc);
    let row_g = TernaryMaskRow::from_i8(&wg);

    let mut h_arch = 0.0_f64;
    let mut h_scalar = 0.0_f64;
    let mut max_err = 0.0_f64;

    for &lk in &levels {
        for pos in 0..lk {
            let x: Vec<f64> = (0..d_model)
                .map(|j| ((pos + j) % 7) as f64 * 0.1 - 0.3)
                .collect();

            let f_a = mlgru_sigmoid(ternary_accumulate_arch(&x, &row_f) * 0.05);
            let c_a = mlgru_silu(ternary_accumulate_arch(&x, &row_c) * 0.05);
            let g_a = ternary_accumulate_arch(&x, &row_g) * 0.05;
            h_arch = mlgru_state_step(f_a, h_arch, c_a);
            let _o_a = g_a * mlgru_sigmoid(h_arch);

            let f_s = mlgru_sigmoid(ternary_accumulate_scalar(&x, &row_f) * 0.05);
            let c_s = mlgru_silu(ternary_accumulate_scalar(&x, &row_c) * 0.05);
            h_scalar = mlgru_state_step(f_s, h_scalar, c_s);

            max_err = max_err.max((h_arch - h_scalar).abs());
        }
    }

    let vrc_destructive = mlgru_qci_ncm_coherent_kgc_score(h_arch.abs() + 1.0, 0.7, -0.2, -0.7, 0.2);
    (h_arch, vrc_destructive, max_err)
}

#[derive(Debug, Clone)]
pub struct MlgruX86BenchmarkReport {
    pub arch_name: String,
    pub d_model: usize,
    pub iters: usize,
    pub dense_fp64_matmul_us: f64,
    pub scalar_ternary_us: f64,
    pub arch_simd_ternary_us: f64,
    pub arch_simd_vs_dense_speedup: f64,
    pub arch_simd_vs_scalar_speedup: f64,
    pub qci_ncm_mlgru_4level_us: f64,
    pub ncm_quadratic_attn_4level_us: f64,
    pub qci_ncm_mlgru_vs_ncm_attn_speedup: f64,
    pub max_arch_vs_scalar_err: f64,
    pub vrc_destructive_residual: f64,
}

/// Real wall-clock benchmark on the host CPU (`x86_64` AVX2 on Intel Core i9-13900H, or active
/// `aarch64`/`riscv64` target) comparing Dense FP64 MatMul, Scalar Ternary, Arch-SIMD Ternary,
/// 4-level `QCI-NCM-MLGRU` (`l = [16,32,64,128]`), and 4-level `NCM` quadratic attention.
pub fn run_mlgru_qci_ncm_arch_benchmark(d_model: usize, iters: usize) -> MlgruX86BenchmarkReport {
    let x: Vec<f64> = (0..d_model).map(|j| ((j % 11) as f64) * 0.1 - 0.5).collect();
    let w_f64: Vec<f64> = (0..d_model).map(|j| [1.0, 0.0, -1.0, 1.0][j % 4]).collect();
    let w_i8: Vec<i8> = (0..d_model).map(|j| [1, 0, -1, 1][j % 4]).collect();
    let row = TernaryMaskRow::from_i8(&w_i8);

    // Warmup
    let mut sink = 0.0_f64;
    for _ in 0..64 {
        sink += ternary_accumulate_arch(&x, &row);
    }
    std::hint::black_box(sink);

    // 1. Dense FP64 MatMul dot-product baseline
    let t0 = Instant::now();
    let mut acc_dense = 0.0_f64;
    for _ in 0..iters {
        let mut s = 0.0_f64;
        for j in 0..d_model {
            s += std::hint::black_box(x[j]) * std::hint::black_box(w_f64[j]);
        }
        acc_dense += s;
    }
    std::hint::black_box(acc_dense);
    let dense_fp64_matmul_us = t0.elapsed().as_secs_f64() * 1e6;

    // 2. Scalar ternary bitmask
    let t1 = Instant::now();
    let mut acc_sc = 0.0_f64;
    for _ in 0..iters {
        acc_sc += ternary_accumulate_scalar(std::hint::black_box(&x), std::hint::black_box(&row));
    }
    std::hint::black_box(acc_sc);
    let scalar_ternary_us = t1.elapsed().as_secs_f64() * 1e6;

    // 3. Arch-SIMD (AVX2 / NEON / RV64) ternary bitmask
    let t2 = Instant::now();
    let mut acc_simd = 0.0_f64;
    for _ in 0..iters {
        acc_simd += ternary_accumulate_arch(std::hint::black_box(&x), std::hint::black_box(&row));
    }
    std::hint::black_box(acc_simd);
    let arch_simd_ternary_us = t2.elapsed().as_secs_f64() * 1e6;

    // 4. 4-level QCI-NCM-MLGRU pass (16 + 32 + 64 + 128 = 240 steps, 3 ternary projections/step)
    let levels = [16usize, 32, 64, 128];
    let t3 = Instant::now();
    let mut h = 0.0_f64;
    for &lk in &levels {
        for _ in 0..lk {
            let f_t = mlgru_sigmoid(ternary_accumulate_arch(&x, &row) * 0.05);
            let c_t = mlgru_silu(ternary_accumulate_arch(&x, &row) * 0.05);
            let g_t = ternary_accumulate_arch(&x, &row) * 0.05;
            h = mlgru_state_step(f_t, h, c_t);
            std::hint::black_box(g_t * mlgru_sigmoid(h));
        }
    }
    let qci_ncm_mlgru_4level_us = t3.elapsed().as_secs_f64() * 1e6;

    // 5. 4-level NCM quadratic attention pass (16^2 + 32^2 + 64^2 + 128^2 = 21,760 pairs)
    let t4 = Instant::now();
    let mut attn_acc = 0.0_f64;
    for &lk in &levels {
        for _ in 0..lk {
            for _ in 0..lk {
                let mut dot = 0.0_f64;
                for j in 0..d_model {
                    dot += std::hint::black_box(x[j]) * std::hint::black_box(x[j]);
                }
                attn_acc += dot;
            }
        }
    }
    std::hint::black_box(attn_acc);
    let ncm_quadratic_attn_4level_us = t4.elapsed().as_secs_f64() * 1e6;

    let (_h, vrc_destructive_residual, max_arch_vs_scalar_err) =
        verify_qci_ncm_mlgru_arch_pass(d_model);

    MlgruX86BenchmarkReport {
        arch_name: active_arch_name().to_string(),
        d_model,
        iters,
        dense_fp64_matmul_us,
        scalar_ternary_us,
        arch_simd_ternary_us,
        arch_simd_vs_dense_speedup: dense_fp64_matmul_us / arch_simd_ternary_us.max(1e-9),
        arch_simd_vs_scalar_speedup: scalar_ternary_us / arch_simd_ternary_us.max(1e-9),
        qci_ncm_mlgru_4level_us,
        ncm_quadratic_attn_4level_us,
        qci_ncm_mlgru_vs_ncm_attn_speedup: ncm_quadratic_attn_4level_us
            / qci_ncm_mlgru_4level_us.max(1e-9),
        max_arch_vs_scalar_err,
        vrc_destructive_residual,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mlgru_arch_ternary_matches_scalar_and_vrc_excludes() {
        let (_h, vrc_res, max_err) = verify_qci_ncm_mlgru_arch_pass(64);
        assert!(max_err < 1e-12, "max_err={max_err}");
        assert!(vrc_res.abs() < 1e-15, "vrc_res={vrc_res}");
    }

    #[test]
    fn mlgru_arch_benchmark_runs_cleanly() {
        let rep = run_mlgru_qci_ncm_arch_benchmark(256, 5_000);
        assert!(rep.max_arch_vs_scalar_err < 1e-12);
        assert!(rep.qci_ncm_mlgru_vs_ncm_attn_speedup > 10.0);
    }
}
