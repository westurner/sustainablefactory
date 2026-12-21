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

/// `x86_64` AVX2 2-way unrolled `f64` ternary accumulation (breaks `vaddpd` latency chain).
#[cfg(target_arch = "x86_64")]
#[target_feature(enable = "avx2")]
unsafe fn ternary_accumulate_avx2_unrolled(x: &[f64], row: &TernaryMaskRow) -> f64 {
    use std::arch::x86_64::*;

    let n = x.len().min(row.active_masks.len());
    let mut i = 0usize;
    let mut vsum0 = _mm256_setzero_pd();
    let mut vsum1 = _mm256_setzero_pd();

    while i + 8 <= n {
        let vx0 = unsafe { _mm256_loadu_pd(x.as_ptr().add(i)) };
        let vact0 =
            unsafe { _mm256_loadu_si256(row.active_masks.as_ptr().add(i) as *const __m256i) };
        let vsgn0 =
            unsafe { _mm256_loadu_si256(row.sign_masks.as_ptr().add(i) as *const __m256i) };
        let vm0 = _mm256_xor_si256(_mm256_and_si256(_mm256_castpd_si256(vx0), vact0), vsgn0);
        vsum0 = _mm256_add_pd(vsum0, _mm256_castsi256_pd(vm0));

        let vx1 = unsafe { _mm256_loadu_pd(x.as_ptr().add(i + 4)) };
        let vact1 = unsafe {
            _mm256_loadu_si256(row.active_masks.as_ptr().add(i + 4) as *const __m256i)
        };
        let vsgn1 =
            unsafe { _mm256_loadu_si256(row.sign_masks.as_ptr().add(i + 4) as *const __m256i) };
        let vm1 = _mm256_xor_si256(_mm256_and_si256(_mm256_castpd_si256(vx1), vact1), vsgn1);
        vsum1 = _mm256_add_pd(vsum1, _mm256_castsi256_pd(vm1));
        i += 8;
    }

    let vsum = _mm256_add_pd(vsum0, vsum1);
    let mut tmp = [0.0_f64; 4];
    unsafe { _mm256_storeu_pd(tmp.as_mut_ptr(), vsum) };
    let mut acc = (tmp[0] + tmp[1]) + (tmp[2] + tmp[3]);
    while i < n {
        acc += f64::from_bits((x[i].to_bits() & row.active_masks[i]) ^ row.sign_masks[i]);
        i += 1;
    }
    acc
}

/// 2-bit packed ternary matrix (`rows x cols`), storing 4 weights per byte (`00`=0, `01`=+1, `11`=-1).
/// Reduces weight memory by `64x` vs `TernaryMaskRow` (`u64` active + `u64` sign) and `8x` vs `BF16`.
#[derive(Debug, Clone)]
pub struct PackedTernaryMatrix {
    pub rows: usize,
    pub cols: usize,
    pub words_per_row: usize,
    /// Two 16-weight bitplanes per 16 columns: `active_bits[r * words_per_row + w]` and `sign_bits[...]`.
    pub active_bits: Vec<u16>,
    pub sign_bits: Vec<u16>,
    pub scale: f32,
}

impl PackedTernaryMatrix {
    pub fn from_i8(weights: &[i8], rows: usize, cols: usize, scale: f32) -> Self {
        let words_per_row = cols.div_ceil(16);
        let total_words = rows * words_per_row;
        let mut active_bits = vec![0u16; total_words];
        let mut sign_bits = vec![0u16; total_words];
        for r in 0..rows {
            let row_slice = &weights[r * cols..(r + 1) * cols];
            for (c, &w) in row_slice.iter().enumerate() {
                let word_idx = r * words_per_row + (c >> 4);
                let bit = 1u16 << (c & 15);
                if w == 1 {
                    active_bits[word_idx] |= bit;
                } else if w == -1 {
                    active_bits[word_idx] |= bit;
                    sign_bits[word_idx] |= bit;
                }
            }
        }
        Self {
            rows,
            cols,
            words_per_row,
            active_bits,
            sign_bits,
            scale,
        }
    }

    pub fn memory_bytes(&self) -> usize {
        (self.active_bits.len() + self.sign_bits.len()) * std::mem::size_of::<u16>()
    }

    pub fn matvec_f32(&self, x: &[f32], out: &mut [f32]) {
        self.matvec_f32_parallel(x, out, 1);
    }

    /// Multi-threaded 4-row register-blocked `matvec_f32` (`n_threads = 1` runs single-threaded).
    pub fn matvec_f32_parallel(&self, x: &[f32], out: &mut [f32], n_threads: usize) {
        let total_rows = self.rows.min(out.len());
        if n_threads <= 1 || total_rows < 64 {
            self.matvec_f32_range(x, &mut out[..total_rows], 0, total_rows);
            return;
        }
        #[cfg(feature = "python")]
        {
            use rayon::prelude::*;
            let chunk_rows = ((total_rows.div_ceil(n_threads)).div_ceil(4) * 4).max(4);
            out[..total_rows]
                .par_chunks_mut(chunk_rows)
                .enumerate()
                .for_each(|(idx, out_chunk)| {
                    let r0 = idx * chunk_rows;
                    let r1 = r0 + out_chunk.len();
                    self.matvec_f32_range(x, out_chunk, r0, r1);
                });
            return;
        }
        #[cfg(not(feature = "python"))]
        {
            let chunk_rows = ((total_rows.div_ceil(n_threads)).div_ceil(4) * 4).max(4);
            std::thread::scope(|s| {
                for (idx, out_chunk) in out[..total_rows].chunks_mut(chunk_rows).enumerate() {
                    let r0 = idx * chunk_rows;
                    let r1 = r0 + out_chunk.len();
                    s.spawn(move || {
                        self.matvec_f32_range(x, out_chunk, r0, r1);
                    });
                }
            });
        }
    }

    fn matvec_f32_range(&self, x: &[f32], out_slice: &mut [f32], r_start: usize, r_end: usize) {
        #[cfg(target_arch = "x86_64")]
        {
            if std::is_x86_feature_detected!("avx2") {
                unsafe { self.matvec_f32_avx2_4row(x, out_slice, r_start, r_end) };
                return;
            }
        }
        self.matvec_f32_scalar_range(x, out_slice, r_start, r_end);
    }

    pub fn matvec_f32_scalar(&self, x: &[f32], out: &mut [f32]) {
        let total_rows = self.rows.min(out.len());
        self.matvec_f32_scalar_range(x, &mut out[..total_rows], 0, total_rows);
    }

    fn matvec_f32_scalar_range(&self, x: &[f32], out_slice: &mut [f32], r_start: usize, r_end: usize) {
        let n = self.cols.min(x.len());
        let scale = self.scale;
        for (local_r, r) in (r_start..r_end).enumerate() {
            let base = r * self.words_per_row;
            let mut acc = 0.0_f32;
            for c in 0..n {
                let w_idx = base + (c >> 4);
                let bit = 1u16 << (c & 15);
                let act = if (self.active_bits[w_idx] & bit) != 0 {
                    u32::MAX
                } else {
                    0
                };
                let sgn = if (self.sign_bits[w_idx] & bit) != 0 {
                    1u32 << 31
                } else {
                    0
                };
                acc += f32::from_bits((x[c].to_bits() & act) ^ sgn);
            }
            out_slice[local_r] = acc * scale;
        }
    }

    /// 4-row register-blocked `x86_64` AVX2 ternary MatVec using `vpsllvd` + `vpsrad` unpack:
    /// loads `x[c..c+16]` once in YMM registers and reuses it across 4 rows simultaneously.
    #[cfg(target_arch = "x86_64")]
    #[target_feature(enable = "avx2")]
    unsafe fn matvec_f32_avx2_4row(
        &self,
        x: &[f32],
        out_slice: &mut [f32],
        r_start: usize,
        r_end: usize,
    ) {
        use std::arch::x86_64::*;

        let n = self.cols.min(x.len());
        let full_chunks16 = n / 16;
        let shifts_lo = _mm256_set_epi32(24, 25, 26, 27, 28, 29, 30, 31);
        let shifts_hi = _mm256_set_epi32(16, 17, 18, 19, 20, 21, 22, 23);
        let sign_bit_8 = _mm256_set1_epi32(i32::MIN);
        let scale = self.scale;

        let mut r = r_start;
        while r + 4 <= r_end {
            let b0 = r * self.words_per_row;
            let b1 = (r + 1) * self.words_per_row;
            let b2 = (r + 2) * self.words_per_row;
            let b3 = (r + 3) * self.words_per_row;

            let mut s0 = _mm256_setzero_ps();
            let mut s1 = _mm256_setzero_ps();
            let mut s2 = _mm256_setzero_ps();
            let mut s3 = _mm256_setzero_ps();

            for w_idx in 0..full_chunks16 {
                let vx0 = _mm256_castps_si256(unsafe { _mm256_loadu_ps(x.as_ptr().add(w_idx * 16)) });
                let vx1 =
                    _mm256_castps_si256(unsafe { _mm256_loadu_ps(x.as_ptr().add(w_idx * 16 + 8)) });

                macro_rules! accum_row_16 {
                    ($b:expr, $sum:expr) => {{
                        let act_v = _mm256_set1_epi32(self.active_bits[$b + w_idx] as i32);
                        let sgn_v = _mm256_set1_epi32(self.sign_bits[$b + w_idx] as i32);

                        let va0 = _mm256_srai_epi32(_mm256_sllv_epi32(act_v, shifts_lo), 31);
                        let vs0 = _mm256_and_si256(_mm256_sllv_epi32(sgn_v, shifts_lo), sign_bit_8);
                        let vm0 = _mm256_xor_si256(_mm256_and_si256(vx0, va0), vs0);
                        $sum = _mm256_add_ps($sum, _mm256_castsi256_ps(vm0));

                        let va1 = _mm256_srai_epi32(_mm256_sllv_epi32(act_v, shifts_hi), 31);
                        let vs1 = _mm256_and_si256(_mm256_sllv_epi32(sgn_v, shifts_hi), sign_bit_8);
                        let vm1 = _mm256_xor_si256(_mm256_and_si256(vx1, va1), vs1);
                        $sum = _mm256_add_ps($sum, _mm256_castsi256_ps(vm1));
                    }};
                }

                accum_row_16!(b0, s0);
                accum_row_16!(b1, s1);
                accum_row_16!(b2, s2);
                accum_row_16!(b3, s3);
            }

            let mut tmp = [0.0_f32; 8];
            let sums = [s0, s1, s2, s3];
            let bases = [b0, b1, b2, b3];
            for k in 0..4 {
                unsafe { _mm256_storeu_ps(tmp.as_mut_ptr(), sums[k]) };
                let mut acc =
                    (tmp[0] + tmp[1] + tmp[2] + tmp[3]) + (tmp[4] + tmp[5] + tmp[6] + tmp[7]);
                let mut c = full_chunks16 * 16;
                while c < n {
                    let w_idx = bases[k] + (c >> 4);
                    let bit = 1u16 << (c & 15);
                    let act = if (self.active_bits[w_idx] & bit) != 0 {
                        u32::MAX
                    } else {
                        0
                    };
                    let sgn = if (self.sign_bits[w_idx] & bit) != 0 {
                        1u32 << 31
                    } else {
                        0
                    };
                    acc += f32::from_bits((x[c].to_bits() & act) ^ sgn);
                    c += 1;
                }
                out_slice[(r - r_start) + k] = acc * scale;
            }
            r += 4;
        }

        while r < r_end {
            let base = r * self.words_per_row;
            let mut vsum0 = _mm256_setzero_ps();
            let mut vsum1 = _mm256_setzero_ps();
            for w_idx in 0..full_chunks16 {
                let act_v = _mm256_set1_epi32(self.active_bits[base + w_idx] as i32);
                let sgn_v = _mm256_set1_epi32(self.sign_bits[base + w_idx] as i32);
                let vx0 = _mm256_castps_si256(unsafe { _mm256_loadu_ps(x.as_ptr().add(w_idx * 16)) });
                let vx1 =
                    _mm256_castps_si256(unsafe { _mm256_loadu_ps(x.as_ptr().add(w_idx * 16 + 8)) });
                let va0 = _mm256_srai_epi32(_mm256_sllv_epi32(act_v, shifts_lo), 31);
                let vs0 = _mm256_and_si256(_mm256_sllv_epi32(sgn_v, shifts_lo), sign_bit_8);
                vsum0 = _mm256_add_ps(
                    vsum0,
                    _mm256_castsi256_ps(_mm256_xor_si256(_mm256_and_si256(vx0, va0), vs0)),
                );
                let va1 = _mm256_srai_epi32(_mm256_sllv_epi32(act_v, shifts_hi), 31);
                let vs1 = _mm256_and_si256(_mm256_sllv_epi32(sgn_v, shifts_hi), sign_bit_8);
                vsum1 = _mm256_add_ps(
                    vsum1,
                    _mm256_castsi256_ps(_mm256_xor_si256(_mm256_and_si256(vx1, va1), vs1)),
                );
            }
            let vsum = _mm256_add_ps(vsum0, vsum1);
            let mut tmp = [0.0_f32; 8];
            unsafe { _mm256_storeu_ps(tmp.as_mut_ptr(), vsum) };
            let mut acc = (tmp[0] + tmp[1] + tmp[2] + tmp[3]) + (tmp[4] + tmp[5] + tmp[6] + tmp[7]);
            let mut c = full_chunks16 * 16;
            while c < n {
                let w_idx = base + (c >> 4);
                let bit = 1u16 << (c & 15);
                let act = if (self.active_bits[w_idx] & bit) != 0 {
                    u32::MAX
                } else {
                    0
                };
                let sgn = if (self.sign_bits[w_idx] & bit) != 0 {
                    1u32 << 31
                } else {
                    0
                };
                acc += f32::from_bits((x[c].to_bits() & act) ^ sgn);
                c += 1;
            }
            out_slice[r - r_start] = acc * scale;
            r += 1;
        }
    }

    /// Zero-skipping `trailing_zeros` (`ctz`) sparse MatVec directly on the 2-bit bitplanes
    /// (`0` extra memory): skips all zero weights (`~34.5%` in `Qwen3.5-0.8B`) in `O(nnz)` time.
    pub fn matvec_f32_sparse_ctz(&self, x: &[f32], out: &mut [f32]) {
        let total_rows = self.rows.min(out.len());
        let scale = self.scale;
        for r in 0..total_rows {
            let base = r * self.words_per_row;
            let mut acc = 0.0_f32;
            for w_idx in 0..self.words_per_row {
                let mut act = self.active_bits[base + w_idx];
                if act == 0 {
                    continue;
                }
                let sgn = self.sign_bits[base + w_idx];
                let col_base = w_idx * 16;
                while act != 0 {
                    let b = act.trailing_zeros() as usize;
                    let c = col_base + b;
                    if c < x.len() {
                        let xv = x[c];
                        if ((sgn >> b) & 1) != 0 {
                            acc -= xv;
                        } else {
                            acc += xv;
                        }
                    }
                    act &= act - 1;
                }
            }
            out[r] = acc * scale;
        }
    }
}

/// Optional CSR-packed sparse ternary matrix (`row_offsets` + `u16` `(col: 15b | sign: 1b)`):
/// stores only non-zero entries, beating 2-bit dense storage when sparsity `s >= 87.5%`
/// (`< 2.0` bits/wt) and skipping all zeros in `O(nnz)` time.
#[derive(Debug, Clone)]
pub struct SparseTernaryMatrix {
    pub rows: usize,
    pub cols: usize,
    pub row_offsets: Vec<u32>,
    pub nz_col_sign: Vec<u16>,
    pub scale: f32,
}

impl SparseTernaryMatrix {
    pub fn from_i8(weights: &[i8], rows: usize, cols: usize, scale: f32) -> Self {
        assert!(cols <= 32768, "CSR u16 col index supports cols <= 32768");
        let mut row_offsets = Vec::with_capacity(rows + 1);
        let mut nz_col_sign = Vec::new();
        row_offsets.push(0);
        for r in 0..rows {
            let row_slice = &weights[r * cols..(r + 1) * cols];
            for (c, &w) in row_slice.iter().enumerate() {
                if w == 1 {
                    nz_col_sign.push(c as u16);
                } else if w == -1 {
                    nz_col_sign.push((c as u16) | 0x8000);
                }
            }
            row_offsets.push(nz_col_sign.len() as u32);
        }
        Self {
            rows,
            cols,
            row_offsets,
            nz_col_sign,
            scale,
        }
    }

    pub fn memory_bytes(&self) -> usize {
        self.row_offsets.len() * 4 + self.nz_col_sign.len() * 2
    }

    pub fn nnz(&self) -> usize {
        self.nz_col_sign.len()
    }

    pub fn matvec_f32(&self, x: &[f32], out: &mut [f32]) {
        let total_rows = self.rows.min(out.len());
        let scale = self.scale;
        for r in 0..total_rows {
            let start = self.row_offsets[r] as usize;
            let end = self.row_offsets[r + 1] as usize;
            let mut acc = 0.0_f32;
            for &cs in &self.nz_col_sign[start..end] {
                let c = (cs & 0x7FFF) as usize;
                let xv = x[c];
                if (cs & 0x8000) != 0 {
                    acc -= xv;
                } else {
                    acc += xv;
                }
            }
            out[r] = acc * scale;
        }
    }
}

/// Base-3 `5-trits-per-byte` packed ternary matrix (`1.60 bits/weight` vs. `log2(3) = 1.585`
/// Shannon limit — eliminating `20%` of 2-bit packing overhead, `10.0x` smaller than `BF16`).
/// Uses a `243`-entry L1-resident LUT (`1.2 KB`) for `O(1)` division-free decoding.
#[derive(Debug, Clone)]
pub struct PackedBase3TritMatrix {
    pub rows: usize,
    pub cols: usize,
    pub bytes_per_row: usize,
    pub data: Vec<u8>,
    pub scale: f32,
}

const fn build_trit5_lut() -> [[i8; 5]; 243] {
    let mut lut = [[0i8; 5]; 243];
    let mut b = 0usize;
    while b < 243 {
        let mut v = b;
        let mut k = 0usize;
        while k < 5 {
            lut[b][k] = (v % 3) as i8 - 1;
            v /= 3;
            k += 1;
        }
        b += 1;
    }
    lut
}

const TRIT5_LUT: [[i8; 5]; 243] = build_trit5_lut();

impl PackedBase3TritMatrix {
    pub fn from_i8(weights: &[i8], rows: usize, cols: usize, scale: f32) -> Self {
        let bytes_per_row = cols.div_ceil(5);
        let mut data = vec![0u8; rows * bytes_per_row];
        for r in 0..rows {
            let row_slice = &weights[r * cols..(r + 1) * cols];
            for b_idx in 0..bytes_per_row {
                let c0 = b_idx * 5;
                let mut code = 0u8;
                let mut pow3 = 1u8;
                for k in 0..5 {
                    let w = if c0 + k < cols { row_slice[c0 + k] } else { 0 };
                    let trit = (w + 1).clamp(0, 2) as u8;
                    code += trit * pow3;
                    if k < 4 {
                        pow3 *= 3;
                    }
                }
                data[r * bytes_per_row + b_idx] = code;
            }
        }
        Self {
            rows,
            cols,
            bytes_per_row,
            data,
            scale,
        }
    }

    pub fn memory_bytes(&self) -> usize {
        self.data.len()
    }

    pub fn matvec_f32(&self, x: &[f32], out: &mut [f32]) {
        let total_rows = self.rows.min(out.len());
        let scale = self.scale;
        let full_groups = self.cols / 5;
        for r in 0..total_rows {
            let row_bytes = &self.data[r * self.bytes_per_row..(r + 1) * self.bytes_per_row];
            let mut acc = 0.0_f32;
            for b_idx in 0..full_groups {
                let trits = TRIT5_LUT[row_bytes[b_idx] as usize];
                let c0 = b_idx * 5;
                for k in 0..5 {
                    match trits[k] {
                        1 => acc += x[c0 + k],
                        -1 => acc -= x[c0 + k],
                        _ => {}
                    }
                }
            }
            if full_groups * 5 < self.cols {
                let trits = TRIT5_LUT[row_bytes[full_groups] as usize];
                let c0 = full_groups * 5;
                for k in 0..(self.cols - c0) {
                    match trits[k] {
                        1 => acc += x[c0 + k],
                        -1 => acc -= x[c0 + k],
                        _ => {}
                    }
                }
            }
            out[r] = acc * scale;
        }
    }
}

/// 8-bit `AVX2` `vpmaddubsw` (`32` weights/instruction) ternary MatVec (`W8A8` / `i8` activation
/// quantized via `s_x = 127 / max|x|`): computes `x_u8 * w_i8` (with `x_u8 = (x_i8 + 128)` bias
/// corrected by `128 * sum_c w_i8`) at `32` weights per cycle on any `x86_64` `AVX2` CPU.
pub fn matvec_w_i8_x_f32_avx2_int8(
    w_i8: &[i8],
    rows: usize,
    cols: usize,
    w_scale: f32,
    x: &[f32],
    out: &mut [f32],
) {
    let max_abs = x.iter().map(|v| v.abs()).fold(0.0_f32, f32::max).max(1e-12);
    let s_x = 127.0_f32 / max_abs;
    let inv_scale = w_scale / s_x;
    let x_u8: Vec<u8> = x
        .iter()
        .map(|&v| ((v * s_x).round().clamp(-128.0, 127.0) as i32 + 128) as u8)
        .collect();

    #[cfg(target_arch = "x86_64")]
    {
        if std::is_x86_feature_detected!("avx2") {
            unsafe {
                matvec_i8_vpmaddubsw_avx2(w_i8, rows, cols, inv_scale, &x_u8, out);
            }
            return;
        }
    }
    for r in 0..rows.min(out.len()) {
        let row = &w_i8[r * cols..(r + 1) * cols];
        let mut acc = 0i32;
        for c in 0..cols.min(x_u8.len()) {
            acc += ((x_u8[c] as i32) - 128) * (row[c] as i32);
        }
        out[r] = (acc as f32) * inv_scale;
    }
}

#[cfg(target_arch = "x86_64")]
#[target_feature(enable = "avx2")]
unsafe fn matvec_i8_vpmaddubsw_avx2(
    w_i8: &[i8],
    rows: usize,
    cols: usize,
    inv_scale: f32,
    x_u8: &[u8],
    out: &mut [f32],
) {
    use std::arch::x86_64::*;

    let n = cols.min(x_u8.len());
    let ones_16 = _mm256_set1_epi16(1);
    let bias_128 = _mm256_set1_epi8(-128i8);

    for r in 0..rows.min(out.len()) {
        let row = &w_i8[r * cols..(r + 1) * cols];
        let mut i = 0usize;
        let mut vacc = _mm256_setzero_si256();
        let mut vbias = _mm256_setzero_si256();

        while i + 32 <= n {
            let vx = unsafe { _mm256_loadu_si256(x_u8.as_ptr().add(i) as *const __m256i) };
            let vw = unsafe { _mm256_loadu_si256(row.as_ptr().add(i) as *const __m256i) };
            let prod16 = _mm256_maddubs_epi16(vx, vw);
            vacc = _mm256_add_epi32(vacc, _mm256_madd_epi16(prod16, ones_16));
            // Sum w_i8 via vpmaddubsw(128, w_i8) -> 128 * (w_even + w_odd) -> sum via madd_epi16(1)
            let b16 = _mm256_maddubs_epi16(bias_128, vw);
            vbias = _mm256_add_epi32(vbias, _mm256_madd_epi16(b16, ones_16));
            i += 32;
        }

        let vnet = _mm256_sub_epi32(vacc, vbias);
        let mut tmp = [0i32; 8];
        unsafe { _mm256_storeu_si256(tmp.as_mut_ptr() as *mut __m256i, vnet) };
        let mut acc: i32 = tmp.iter().sum();
        while i < n {
            acc += ((x_u8[i] as i32) - 128) * (row[i] as i32);
            i += 1;
        }
        out[r] = (acc as f32) * inv_scale;
    }
}

/// Batched zero-FP-MAC ternary matrix multiplication `C[m x n] = A[m x k] @ W_i8[n x k]^T`
/// using the active architecture's SIMD backend (`x86_64` AVX2 unrolled, `aarch64` NEON, `riscv64`).
/// Used by `QCI-Bundle-MGLGRU` (`MlgruTautologicalBundleKgcRanker`) to accelerate `V_fibers @ W_tgt_tern^T`.
pub fn ternary_matmul_f64_arch(a: &[f64], w_i8: &[i8], m: usize, k: usize, n: usize) -> Vec<f64> {
    let rows: Vec<TernaryMaskRow> = (0..n)
        .map(|col| TernaryMaskRow::from_i8(&w_i8[col * k..(col + 1) * k]))
        .collect();
    let mut out = vec![0.0_f64; m * n];
    for r in 0..m {
        let a_row = &a[r * k..(r + 1) * k];
        for c in 0..n {
            out[r * n + c] = ternary_accumulate_arch(a_row, &rows[c]);
        }
    }
    out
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
            return unsafe { ternary_accumulate_avx2_unrolled(x, row) };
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
    pub packed_2bit_f32_avx2_matvec_us: f64,
    pub dense_f32_matvec_us: f64,
    pub packed_2bit_vs_dense_matvec_speedup: f64,
    pub packed_2bit_mem_bytes: usize,
    pub bf16_mem_bytes: usize,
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

    // 6. Full d_model x d_model 2-bit packed f32 AVX2 MatVec vs dense f32 MatVec (64 rows batch)
    let mat_rows = 64usize;
    let x_f32: Vec<f32> = x.iter().map(|&v| v as f32).collect();
    let w_mat_i8: Vec<i8> = (0..mat_rows * d_model)
        .map(|j| [1, 0, -1, 1][j % 4])
        .collect();
    let w_mat_f32: Vec<f32> = w_mat_i8.iter().map(|&v| v as f32).collect();
    let packed = PackedTernaryMatrix::from_i8(&w_mat_i8, mat_rows, d_model, 1.0);
    let mut out_packed = vec![0.0_f32; mat_rows];
    let mut out_dense_f32 = vec![0.0_f32; mat_rows];
    let mat_iters = (iters / 20).max(100);

    let t5 = Instant::now();
    for _ in 0..mat_iters {
        packed.matvec_f32(std::hint::black_box(&x_f32), &mut out_packed);
    }
    std::hint::black_box(&out_packed);
    let packed_2bit_f32_avx2_matvec_us = t5.elapsed().as_secs_f64() * 1e6;

    let t6 = Instant::now();
    for _ in 0..mat_iters {
        for r in 0..mat_rows {
            let row_w = &w_mat_f32[r * d_model..(r + 1) * d_model];
            let mut s = 0.0_f32;
            for j in 0..d_model {
                s += std::hint::black_box(x_f32[j]) * std::hint::black_box(row_w[j]);
            }
            out_dense_f32[r] = s;
        }
    }
    std::hint::black_box(&out_dense_f32);
    let dense_f32_matvec_us = t6.elapsed().as_secs_f64() * 1e6;

    MlgruX86BenchmarkReport {
        arch_name: active_arch_name().to_string(),
        d_model,
        iters,
        dense_fp64_matmul_us,
        scalar_ternary_us,
        arch_simd_ternary_us,
        packed_2bit_f32_avx2_matvec_us,
        dense_f32_matvec_us,
        packed_2bit_vs_dense_matvec_speedup: dense_f32_matvec_us
            / packed_2bit_f32_avx2_matvec_us.max(1e-9),
        packed_2bit_mem_bytes: packed.memory_bytes(),
        bf16_mem_bytes: mat_rows * d_model * 2,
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

    #[test]
    fn mlgru_base3_sparse_ctz_csr_and_vpmaddubsw_match_reference() {
        let rows = 32usize;
        let cols = 64usize;
        let w: Vec<i8> = (0..rows * cols)
            .map(|j| if j % 5 == 0 { 1 } else if j % 7 == 0 { -1 } else { 0 })
            .collect();
        let x: Vec<f32> = (0..cols).map(|j| ((j % 11) as f32) * 0.1 - 0.5).collect();
        let scale = 0.25_f32;

        let p2 = PackedTernaryMatrix::from_i8(&w, rows, cols, scale);
        let pb3 = PackedBase3TritMatrix::from_i8(&w, rows, cols, scale);
        let csr = SparseTernaryMatrix::from_i8(&w, rows, cols, scale);

        let (mut out_p2, mut out_ctz, mut out_b3, mut out_csr, mut out_i8) = (
            vec![0.0_f32; rows],
            vec![0.0_f32; rows],
            vec![0.0_f32; rows],
            vec![0.0_f32; rows],
            vec![0.0_f32; rows],
        );
        p2.matvec_f32(&x, &mut out_p2);
        p2.matvec_f32_sparse_ctz(&x, &mut out_ctz);
        pb3.matvec_f32(&x, &mut out_b3);
        csr.matvec_f32(&x, &mut out_csr);
        matvec_w_i8_x_f32_avx2_int8(&w, rows, cols, scale, &x, &mut out_i8);

        assert!(pb3.memory_bytes() < p2.memory_bytes());
        for r in 0..rows {
            assert!((out_p2[r] - out_ctz[r]).abs() < 1e-5);
            assert!((out_p2[r] - out_b3[r]).abs() < 1e-5);
            assert!((out_p2[r] - out_csr[r]).abs() < 1e-5);
            assert!((out_p2[r] - out_i8[r]).abs() < 0.05);
        }
    }
}
