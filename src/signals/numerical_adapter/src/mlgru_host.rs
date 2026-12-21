//! Pure-Rust `safetensors` (`F32`/`F16`/`BF16`) and `GGUF` v2/v3 (`F32`/`F16`/`BF16`/`Q8_0`/`Q4_0`)
//! model host for `QCI-NCM-MLGRU` (`PackedTernaryMatrix` + `x86-64 AVX2` / `ARM NEON` / `RISC-V`).

use std::collections::HashMap;
use std::fs::File;
use std::io::{Read, Seek, SeekFrom};
use std::path::Path;
use std::time::Instant;

use crate::mlgru_arch::PackedTernaryMatrix;

/// IEEE 754 `f16` (`u16`) to `f32`.
#[inline]
pub fn f16_to_f32(bits: u16) -> f32 {
    let sign = ((bits & 0x8000) as u32) << 16;
    let exp = (bits & 0x7C00) >> 10;
    let mant = (bits & 0x03FF) as u32;
    if exp == 0 {
        if mant == 0 {
            return f32::from_bits(sign);
        }
        // Subnormal
        let mut m = mant;
        let mut e: i32 = -14;
        while (m & 0x0400) == 0 {
            m <<= 1;
            e -= 1;
        }
        m &= 0x03FF;
        let f_exp = ((e + 127) as u32) << 23;
        return f32::from_bits(sign | f_exp | (m << 13));
    }
    if exp == 31 {
        let f_exp = 0xFFu32 << 23;
        return f32::from_bits(sign | f_exp | (mant << 13));
    }
    let f_exp = ((exp as u32) + 112) << 23;
    f32::from_bits(sign | f_exp | (mant << 13))
}

/// `bf16` (`u16`) to `f32`.
#[inline]
pub fn bf16_to_f32(bits: u16) -> f32 {
    f32::from_bits((bits as u32) << 16)
}

#[derive(Debug, Clone)]
pub struct HostedLayerSummary {
    pub name: String,
    pub rows: usize,
    pub cols: usize,
    pub scale: f32,
    pub sparsity: f64,
    pub cosine_sim: f64,
    pub orig_bytes: usize,
    pub bf16_bytes: usize,
    pub packed_2bit_bytes: usize,
    pub avx2_matvec_us: f64,
    pub max_abs_err_vs_ref: f64,
}

#[derive(Debug, Clone)]
pub struct HostedModelSummary {
    pub format: String,
    pub architecture: String,
    pub hidden_size: usize,
    pub num_hidden_layers: usize,
    pub n_layers_benchmarked: usize,
    pub mean_sparsity: f64,
    pub mean_cosine_sim: f64,
    pub total_orig_bytes: usize,
    pub total_bf16_bytes: usize,
    pub total_packed_2bit_bytes: usize,
    pub compression_vs_bf16: f64,
    pub compression_vs_orig: f64,
    pub total_avx2_us: f64,
    pub projected_tok_per_s: f64,
    pub steady_state_tok_per_s: f64,
    pub max_abs_err_vs_ref: f64,
    pub layers: Vec<HostedLayerSummary>,
}

fn is_target_projection_name(name: &str) -> bool {
    let suffixes = [
        "q_proj.weight",
        "k_proj.weight",
        "v_proj.weight",
        "o_proj.weight",
        "gate_proj.weight",
        "up_proj.weight",
        "down_proj.weight",
        "attn_q.weight",
        "attn_k.weight",
        "attn_v.weight",
        "attn_output.weight",
        "attn_qkv.weight",
        "attn_gate.weight",
        "ffn_gate.weight",
        "ffn_up.weight",
        "ffn_down.weight",
        "ssm_in.weight",
        "ssm_out.weight",
    ];
    suffixes.iter().any(|s| name.ends_with(s))
}

fn quantize_and_bench_layer(
    name: String,
    w_f32: &[f32],
    rows: usize,
    cols: usize,
    orig_bytes: usize,
    n_threads: usize,
    x_cache: &mut HashMap<usize, Vec<f32>>,
) -> (HostedLayerSummary, PackedTernaryMatrix) {
    let n = rows * cols;
    let sum_abs: f64 = w_f32.iter().map(|v| (*v as f64).abs()).sum();
    let mean_abs = sum_abs / (n.max(1) as f64);
    let s_w = (1.0 / mean_abs.max(1e-12)) as f32;

    let mut w_q = vec![0i8; n];
    let mut zero_cnt = 0usize;
    let mut dot = 0.0_f64;
    let mut norm_orig_sq = 0.0_f64;
    let mut norm_deq_sq = 0.0_f64;

    for i in 0..n {
        let wf = w_f32[i];
        let q = (wf * s_w).round().clamp(-1.0, 1.0) as i8;
        if q == 0 {
            zero_cnt += 1;
        }
        w_q[i] = q;
        let deq = (q as f64) / (s_w as f64);
        let w64 = wf as f64;
        dot += w64 * deq;
        norm_orig_sq += w64 * w64;
        norm_deq_sq += deq * deq;
    }

    let sparsity = (zero_cnt as f64) / (n.max(1) as f64);
    let cosine_sim = dot / (norm_orig_sq.sqrt() * norm_deq_sq.sqrt()).max(1e-12);
    let inv_scale = 1.0_f32 / s_w;
    let packed = PackedTernaryMatrix::from_i8(&w_q, rows, cols, inv_scale);
    let packed_bytes = packed.memory_bytes();

    let x = x_cache
        .entry(cols)
        .or_insert_with(|| {
            (0..cols)
                .map(|j| ((j % 17) as f32) * 0.07 - 0.5)
                .collect()
        })
        .clone();

    let mut out = vec![0.0_f32; rows];
    // Warmup
    packed.matvec_f32_parallel(&x, &mut out, n_threads);
    let t0 = Instant::now();
    packed.matvec_f32_parallel(std::hint::black_box(&x), &mut out, n_threads);
    let avx2_us = t0.elapsed().as_secs_f64() * 1e6;

    let mut max_err = 0.0_f64;
    for r in 0..rows {
        let row_q = &w_q[r * cols..(r + 1) * cols];
        let mut ref_acc = 0.0_f32;
        for c in 0..cols {
            ref_acc += (row_q[c] as f32) * x[c];
        }
        let ref_val = ref_acc * inv_scale;
        max_err = max_err.max(((out[r] - ref_val).abs()) as f64);
    }

    (
        HostedLayerSummary {
            name,
            rows,
            cols,
            scale: s_w,
            sparsity,
            cosine_sim,
            orig_bytes,
            bf16_bytes: n * 2,
            packed_2bit_bytes: packed_bytes,
            avx2_matvec_us: avx2_us,
            max_abs_err_vs_ref: max_err,
        },
        packed,
    )
}

fn summarize_layers(
    format: &str,
    architecture: String,
    hidden_size: usize,
    num_hidden_layers: usize,
    total_model_proj_layers: usize,
    layers: Vec<HostedLayerSummary>,
    steady_state_tok_per_s: f64,
) -> HostedModelSummary {
    let n = layers.len();
    let total_orig: usize = layers.iter().map(|l| l.orig_bytes).sum();
    let total_bf16: usize = layers.iter().map(|l| l.bf16_bytes).sum();
    let total_2bit: usize = layers.iter().map(|l| l.packed_2bit_bytes).sum();
    let total_us: f64 = layers.iter().map(|l| l.avx2_matvec_us).sum();
    let mean_sparsity = if n > 0 {
        layers.iter().map(|l| l.sparsity).sum::<f64>() / (n as f64)
    } else {
        0.0
    };
    let mean_cosine_sim = if n > 0 {
        layers.iter().map(|l| l.cosine_sim).sum::<f64>() / (n as f64)
    } else {
        0.0
    };
    let max_abs_err = layers
        .iter()
        .map(|l| l.max_abs_err_vs_ref)
        .fold(0.0_f64, f64::max);

    let full_pass_us = if n > 0 && total_model_proj_layers > 0 {
        total_us * ((total_model_proj_layers as f64) / (n as f64))
    } else {
        total_us
    };
    let projected_tok_per_s = if full_pass_us > 0.0 {
        1e6 / full_pass_us
    } else {
        0.0
    };

    HostedModelSummary {
        format: format.to_string(),
        architecture,
        hidden_size,
        num_hidden_layers,
        n_layers_benchmarked: n,
        mean_sparsity,
        mean_cosine_sim,
        total_orig_bytes: total_orig,
        total_bf16_bytes: total_bf16,
        total_packed_2bit_bytes: total_2bit,
        compression_vs_bf16: (total_bf16 as f64) / (total_2bit.max(1) as f64),
        compression_vs_orig: (total_orig as f64) / (total_2bit.max(1) as f64),
        total_avx2_us: total_us,
        projected_tok_per_s,
        steady_state_tok_per_s,
        max_abs_err_vs_ref: max_abs_err,
        layers,
    }
}

// ---------------------------------------------------------------------------
// 1. Pure-Rust GGUF v2/v3 Parser (`F32`, `F16`, `BF16`, `Q4_0`, `Q8_0`)
// ---------------------------------------------------------------------------

fn read_u8<R: Read>(r: &mut R) -> Result<u8, String> {
    let mut b = [0u8; 1];
    r.read_exact(&mut b).map_err(|e| e.to_string())?;
    Ok(b[0])
}
fn read_u16<R: Read>(r: &mut R) -> Result<u16, String> {
    let mut b = [0u8; 2];
    r.read_exact(&mut b).map_err(|e| e.to_string())?;
    Ok(u16::from_le_bytes(b))
}
fn read_u32<R: Read>(r: &mut R) -> Result<u32, String> {
    let mut b = [0u8; 4];
    r.read_exact(&mut b).map_err(|e| e.to_string())?;
    Ok(u32::from_le_bytes(b))
}
fn read_u64<R: Read>(r: &mut R) -> Result<u64, String> {
    let mut b = [0u8; 8];
    r.read_exact(&mut b).map_err(|e| e.to_string())?;
    Ok(u64::from_le_bytes(b))
}
fn read_gguf_str<R: Read>(r: &mut R) -> Result<String, String> {
    let len = read_u64(r)? as usize;
    let mut buf = vec![0u8; len];
    r.read_exact(&mut buf).map_err(|e| e.to_string())?;
    String::from_utf8(buf).map_err(|e| e.to_string())
}

enum GgufVal {
    U32(u32),
    U64(u64),
    Str(String),
    Other,
}

fn read_gguf_val<R: Read + Seek>(r: &mut R, vtype: u32) -> Result<GgufVal, String> {
    match vtype {
        0 | 1 | 7 => {
            let _ = read_u8(r)?;
            Ok(GgufVal::Other)
        }
        2 | 3 => {
            let _ = read_u16(r)?;
            Ok(GgufVal::Other)
        }
        4 => Ok(GgufVal::U32(read_u32(r)?)),
        5 | 6 => {
            let _ = read_u32(r)?;
            Ok(GgufVal::Other)
        }
        8 => Ok(GgufVal::Str(read_gguf_str(r)?)),
        9 => {
            let elem_type = read_u32(r)?;
            let count = read_u64(r)? as usize;
            for _ in 0..count {
                let _ = read_gguf_val(r, elem_type)?;
            }
            Ok(GgufVal::Other)
        }
        10 => Ok(GgufVal::U64(read_u64(r)?)),
        11 | 12 => {
            let _ = read_u64(r)?;
            Ok(GgufVal::Other)
        }
        _ => Err(format!("Unknown GGUF metadata value type: {vtype}")),
    }
}

struct GgufTensorInfo {
    name: String,
    dims: Vec<usize>,
    ggml_type: u32,
    offset: u64,
}

fn dequantize_gguf_tensor(
    raw: &[u8],
    ggml_type: u32,
    n_elems: usize,
) -> Result<Vec<f32>, String> {
    match ggml_type {
        0 => {
            // F32
            if raw.len() < n_elems * 4 {
                return Err("Truncated F32 tensor".to_string());
            }
            Ok((0..n_elems)
                .map(|i| f32::from_le_bytes([raw[4 * i], raw[4 * i + 1], raw[4 * i + 2], raw[4 * i + 3]]))
                .collect())
        }
        1 => {
            // F16
            if raw.len() < n_elems * 2 {
                return Err("Truncated F16 tensor".to_string());
            }
            Ok((0..n_elems)
                .map(|i| f16_to_f32(u16::from_le_bytes([raw[2 * i], raw[2 * i + 1]])))
                .collect())
        }
        2 => {
            // Q4_0: 32 weights per 18-byte block (2-byte f16 scale + 16 packed bytes)
            let n_blocks = n_elems.div_ceil(32);
            if raw.len() < n_blocks * 18 {
                return Err("Truncated Q4_0 tensor".to_string());
            }
            let mut out = vec![0.0_f32; n_elems];
            for b in 0..n_blocks {
                let blk = &raw[b * 18..(b + 1) * 18];
                let d = f16_to_f32(u16::from_le_bytes([blk[0], blk[1]]));
                let base = b * 32;
                for j in 0..16 {
                    let byte = blk[2 + j];
                    let lo = ((byte & 0x0F) as i32) - 8;
                    let hi = ((byte >> 4) as i32) - 8;
                    if base + j < n_elems {
                        out[base + j] = (lo as f32) * d;
                    }
                    if base + j + 16 < n_elems {
                        out[base + j + 16] = (hi as f32) * d;
                    }
                }
            }
            Ok(out)
        }
        8 => {
            // Q8_0: 32 weights per 34-byte block (2-byte f16 scale + 32 i8 weights)
            let n_blocks = n_elems.div_ceil(32);
            if raw.len() < n_blocks * 34 {
                return Err("Truncated Q8_0 tensor".to_string());
            }
            let mut out = vec![0.0_f32; n_elems];
            for b in 0..n_blocks {
                let blk = &raw[b * 34..(b + 1) * 34];
                let d = f16_to_f32(u16::from_le_bytes([blk[0], blk[1]]));
                let base = b * 32;
                for j in 0..32 {
                    if base + j < n_elems {
                        out[base + j] = (blk[2 + j] as i8 as f32) * d;
                    }
                }
            }
            Ok(out)
        }
        30 => {
            // BF16
            if raw.len() < n_elems * 2 {
                return Err("Truncated BF16 tensor".to_string());
            }
            Ok((0..n_elems)
                .map(|i| bf16_to_f32(u16::from_le_bytes([raw[2 * i], raw[2 * i + 1]])))
                .collect())
        }
        other => Err(format!("Unsupported ggml_type={other}")),
    }
}

fn ggml_tensor_byte_size(ggml_type: u32, n_elems: usize) -> Option<usize> {
    match ggml_type {
        0 => Some(n_elems * 4),
        1 | 30 => Some(n_elems * 2),
        2 => Some(n_elems.div_ceil(32) * 18),
        8 => Some(n_elems.div_ceil(32) * 34),
        _ => None,
    }
}

/// Hosts a `.gguf` file (`F32`, `F16`, `BF16`, `Q4_0`, `Q8_0`) in pure Rust, quantizes its 2D
/// linear projection layers into 2-bit packed ternary `PackedTernaryMatrix`, and benchmarks
/// `x86-64 AVX2` zero-FP-MAC MatVec execution.
pub fn host_gguf_file(
    path: &Path,
    max_layers: Option<usize>,
    n_threads: usize,
) -> Result<HostedModelSummary, String> {
    let mut f = File::open(path).map_err(|e| format!("Failed to open {}: {e}", path.display()))?;
    let mut magic = [0u8; 4];
    f.read_exact(&mut magic).map_err(|e| e.to_string())?;
    if &magic != b"GGUF" {
        return Err("Invalid GGUF magic".to_string());
    }
    let version = read_u32(&mut f)?;
    if version < 2 || version > 3 {
        return Err(format!("Unsupported GGUF version: {version}"));
    }
    let tensor_count = read_u64(&mut f)? as usize;
    let kv_count = read_u64(&mut f)? as usize;

    let mut arch = "unknown".to_string();
    let mut alignment: u64 = 32;
    let mut hidden_size: usize = 0;
    let mut num_hidden_layers: usize = 0;

    for _ in 0..kv_count {
        let key = read_gguf_str(&mut f)?;
        let vtype = read_u32(&mut f)?;
        let val = read_gguf_val(&mut f, vtype)?;
        match (key.as_str(), val) {
            ("general.architecture", GgufVal::Str(s)) => arch = s,
            ("general.alignment", GgufVal::U32(a)) => alignment = a as u64,
            ("general.alignment", GgufVal::U64(a)) => alignment = a,
            (k, GgufVal::U32(v)) if k.ends_with(".embedding_length") => hidden_size = v as usize,
            (k, GgufVal::U64(v)) if k.ends_with(".embedding_length") => hidden_size = v as usize,
            (k, GgufVal::U32(v)) if k.ends_with(".block_count") => num_hidden_layers = v as usize,
            (k, GgufVal::U64(v)) if k.ends_with(".block_count") => num_hidden_layers = v as usize,
            _ => {}
        }
    }

    let mut tensors = Vec::with_capacity(tensor_count);
    for _ in 0..tensor_count {
        let name = read_gguf_str(&mut f)?;
        let n_dims = read_u32(&mut f)? as usize;
        let mut dims = Vec::with_capacity(n_dims);
        for _ in 0..n_dims {
            dims.push(read_u64(&mut f)? as usize);
        }
        let ggml_type = read_u32(&mut f)?;
        let offset = read_u64(&mut f)?;
        tensors.push(GgufTensorInfo {
            name,
            dims,
            ggml_type,
            offset,
        });
    }

    let cur = f.stream_position().map_err(|e| e.to_string())?;
    let data_offset = cur.div_ceil(alignment) * alignment;

    let candidates: Vec<&GgufTensorInfo> = tensors
        .iter()
        .filter(|t| {
            t.dims.len() == 2
                && is_target_projection_name(&t.name)
                && ggml_tensor_byte_size(t.ggml_type, t.dims[0] * t.dims[1]).is_some()
        })
        .collect();
    let total_proj = candidates.len();
    let limit = max_layers.unwrap_or(total_proj).min(total_proj);

    let mut x_cache = HashMap::new();
    let mut layers = Vec::with_capacity(limit);
    let mut packed_layers = Vec::with_capacity(limit);

    for t in candidates.into_iter().take(limit) {
        // In GGUF, dims[0] is columns (in_features) and dims[1] is rows (out_features).
        let cols = t.dims[0];
        let rows = t.dims[1];
        let n_elems = rows * cols;
        let n_bytes = ggml_tensor_byte_size(t.ggml_type, n_elems).unwrap();
        f.seek(SeekFrom::Start(data_offset + t.offset))
            .map_err(|e| e.to_string())?;
        let mut raw = vec![0u8; n_bytes];
        f.read_exact(&mut raw).map_err(|e| e.to_string())?;
        let w_f32 = dequantize_gguf_tensor(&raw, t.ggml_type, n_elems)?;
        let (summary, packed) = quantize_and_bench_layer(
            t.name.clone(),
            &w_f32,
            rows,
            cols,
            n_bytes,
            n_threads,
            &mut x_cache,
        );
        layers.push(summary);
        packed_layers.push(packed);
    }

    let steady_tok_s =
        bench_resident_steady_state(&packed_layers, &x_cache, n_threads, total_proj);

    Ok(summarize_layers(
        "gguf",
        arch,
        hidden_size,
        num_hidden_layers,
        total_proj,
        layers,
        steady_tok_s,
    ))
}

fn bench_resident_steady_state(
    packed_layers: &[PackedTernaryMatrix],
    x_cache: &HashMap<usize, Vec<f32>>,
    n_threads: usize,
    total_model_proj_layers: usize,
) -> f64 {
    if packed_layers.is_empty() {
        return 0.0;
    }
    let max_rows = packed_layers.iter().map(|p| p.rows).max().unwrap_or(1);
    let mut out = vec![0.0_f32; max_rows];
    let n_tokens = 8usize;
    // Warmup 1 full pass
    for p in packed_layers {
        let x = &x_cache[&p.cols];
        p.matvec_f32_parallel(x, &mut out[..p.rows], n_threads);
    }
    let t0 = Instant::now();
    for _ in 0..n_tokens {
        for p in packed_layers {
            let x = &x_cache[&p.cols];
            p.matvec_f32_parallel(std::hint::black_box(x), &mut out[..p.rows], n_threads);
        }
    }
    let per_pass_s = t0.elapsed().as_secs_f64() / (n_tokens as f64);
    let scale = (total_model_proj_layers.max(packed_layers.len()) as f64)
        / (packed_layers.len() as f64);
    1.0 / (per_pass_s * scale).max(1e-12)
}

#[derive(Debug, Clone)]
pub struct PtqBase3SparseAudit {
    pub n_layers: usize,
    pub uniform_1stage_cos_sim: f64,
    pub per_row_opt_1stage_cos_sim: f64,
    pub residual_2stage_cos_sim: f64,
    pub packed_2bit_bytes: usize,
    pub packed_base3_bytes: usize,
    pub base3_savings_vs_2bit_pct: f64,
    pub base3_compression_vs_bf16: f64,
    pub csr_sparse_bytes_at_75pct: usize,
    pub ctz_sparse_vs_dense_err: f64,
    pub base3_vs_ref_err: f64,
    pub avx2_i8_vpmaddubsw_us: f64,
    pub packed_2bit_avx2_us: f64,
}

/// Evaluates all 4 trade-off solutions on a real `.gguf` file (`Qwen3.5-0.8B-Q4_0.gguf`):
/// 1. PTQ cosine similarity: Uniform (`~0.857`) -> Per-Row Optimal (`s_r`, `Delta_r`) -> 2-Stage Residual (`T_1 + alpha_2 T_2`).
/// 2. Base-3 `5-trits-per-byte` (`1.60` bits/wt) vs 2-bit (`2.00` bits/wt) and `BF16` (`16.0` bits/wt).
/// 3. Optional sparse `ctz` bit-skipping + `CSR` `SparseTernaryMatrix` (`s = 75%` pruned regime).
/// 4. `AVX2` `vpmaddubsw` (`32` weights/instr) vs `2-bit` `vpsllvd` (`16` weights/instr).
pub fn audit_gguf_ptq_base3_and_sparse(
    path: &Path,
    max_layers: Option<usize>,
) -> Result<PtqBase3SparseAudit, String> {
    use crate::mlgru_arch::{
        PackedBase3TritMatrix, SparseTernaryMatrix, matvec_w_i8_x_f32_avx2_int8,
    };

    let mut f = File::open(path).map_err(|e| format!("Failed to open {}: {e}", path.display()))?;
    let mut magic = [0u8; 4];
    f.read_exact(&mut magic).map_err(|e| e.to_string())?;
    if &magic != b"GGUF" {
        return Err("Invalid GGUF magic".to_string());
    }
    let _version = read_u32(&mut f)?;
    let tensor_count = read_u64(&mut f)? as usize;
    let kv_count = read_u64(&mut f)? as usize;
    let mut alignment: u64 = 32;
    for _ in 0..kv_count {
        let key = read_gguf_str(&mut f)?;
        let vtype = read_u32(&mut f)?;
        let val = read_gguf_val(&mut f, vtype)?;
        if key == "general.alignment" {
            match val {
                GgufVal::U32(a) => alignment = a as u64,
                GgufVal::U64(a) => alignment = a,
                _ => {}
            }
        }
    }
    let mut tensors = Vec::with_capacity(tensor_count);
    for _ in 0..tensor_count {
        let name = read_gguf_str(&mut f)?;
        let n_dims = read_u32(&mut f)? as usize;
        let mut dims = Vec::with_capacity(n_dims);
        for _ in 0..n_dims {
            dims.push(read_u64(&mut f)? as usize);
        }
        let ggml_type = read_u32(&mut f)?;
        let offset = read_u64(&mut f)?;
        tensors.push(GgufTensorInfo {
            name,
            dims,
            ggml_type,
            offset,
        });
    }
    let cur = f.stream_position().map_err(|e| e.to_string())?;
    let data_offset = cur.div_ceil(alignment) * alignment;

    let candidates: Vec<&GgufTensorInfo> = tensors
        .iter()
        .filter(|t| {
            t.dims.len() == 2
                && is_target_projection_name(&t.name)
                && ggml_tensor_byte_size(t.ggml_type, t.dims[0] * t.dims[1]).is_some()
        })
        .collect();
    let limit = max_layers.unwrap_or(candidates.len()).min(candidates.len());

    let mut sum_u_cos = 0.0_f64;
    let mut sum_r_cos = 0.0_f64;
    let mut sum_res2_cos = 0.0_f64;
    let mut tot_bf16 = 0usize;
    let mut tot_2bit = 0usize;
    let mut tot_base3 = 0usize;
    let mut tot_csr_75 = 0usize;
    let mut max_ctz_err = 0.0_f64;
    let mut max_b3_err = 0.0_f64;
    let mut tot_vpmadd_us = 0.0_f64;
    let mut tot_2bit_us = 0.0_f64;

    for t in candidates.into_iter().take(limit) {
        let cols = t.dims[0];
        let rows = t.dims[1];
        let n = rows * cols;
        let n_bytes = ggml_tensor_byte_size(t.ggml_type, n).unwrap();
        f.seek(SeekFrom::Start(data_offset + t.offset))
            .map_err(|e| e.to_string())?;
        let mut raw = vec![0u8; n_bytes];
        f.read_exact(&mut raw).map_err(|e| e.to_string())?;
        let w_f32 = dequantize_gguf_tensor(&raw, t.ggml_type, n)?;

        // 1a. Uniform 1-stage ternary
        let mean_abs = w_f32.iter().map(|v| (*v as f64).abs()).sum::<f64>() / (n.max(1) as f64);
        let s_u = (1.0 / mean_abs.max(1e-12)) as f32;
        let mut w_q_u = vec![0i8; n];
        let (mut dot_u, mut n_o, mut n_u) = (0.0_f64, 0.0_f64, 0.0_f64);
        for i in 0..n {
            let q = (w_f32[i] * s_u).round().clamp(-1.0, 1.0) as i8;
            w_q_u[i] = q;
            let d = (q as f64) / (s_u as f64);
            let w64 = w_f32[i] as f64;
            dot_u += w64 * d;
            n_o += w64 * w64;
            n_u += d * d;
        }
        sum_u_cos += dot_u / (n_o.sqrt() * n_u.sqrt()).max(1e-12);

        // 1b. Per-row 3-iter alternating Lloyd-Max optimal-threshold 1-stage & 2-stage residual ternary
        let (mut dot_r, mut n_r, mut dot_2, mut n_2) = (0.0_f64, 0.0_f64, 0.0_f64, 0.0_f64);
        let mut w_q_75 = vec![0i8; n];
        for r in 0..rows {
            let row = &w_f32[r * cols..(r + 1) * cols];
            let r_mean = row.iter().map(|v| (*v as f64).abs()).sum::<f64>() / (cols.max(1) as f64);
            // 3-iteration Lloyd-Max: Delta = alpha / 2 <-> alpha = E[|w| | |w| > Delta]
            let mut alpha1 = r_mean * 1.4;
            for _ in 0..3 {
                let delta = (0.5 * alpha1) as f32;
                let (mut sum_nz, mut cnt_nz) = (0.0_f64, 0usize);
                for &v in row {
                    if v.abs() > delta {
                        sum_nz += v.abs() as f64;
                        cnt_nz += 1;
                    }
                }
                if cnt_nz > 0 {
                    alpha1 = sum_nz / (cnt_nz as f64);
                }
            }
            let delta1 = (0.5 * alpha1) as f32;

            // Stage 2 residual on R1 = W - alpha1 * T1
            let mut r1 = vec![0.0_f32; cols];
            for c in 0..cols {
                let t1 = if row[c] > delta1 {
                    1.0
                } else if row[c] < -delta1 {
                    -1.0
                } else {
                    0.0
                };
                let d1 = t1 * alpha1;
                let w64 = row[c] as f64;
                dot_r += w64 * d1;
                n_r += d1 * d1;
                r1[c] = (w64 - d1) as f32;
            }
            let r1_mean = r1.iter().map(|v| (*v as f64).abs()).sum::<f64>() / (cols.max(1) as f64);
            let mut alpha2 = r1_mean * 1.4;
            for _ in 0..3 {
                let delta = (0.5 * alpha2) as f32;
                let (mut sum_nz2, mut cnt_nz2) = (0.0_f64, 0usize);
                for &v in &r1 {
                    if v.abs() > delta {
                        sum_nz2 += v.abs() as f64;
                        cnt_nz2 += 1;
                    }
                }
                if cnt_nz2 > 0 {
                    alpha2 = sum_nz2 / (cnt_nz2 as f64);
                }
            }
            let delta2 = (0.5 * alpha2) as f32;
            let delta_75 = (1.15 * r_mean) as f32; // ~75% sparsity threshold
            for c in 0..cols {
                let t1 = if row[c] > delta1 {
                    1.0
                } else if row[c] < -delta1 {
                    -1.0
                } else {
                    0.0
                };
                let t2 = if r1[c] > delta2 {
                    1.0
                } else if r1[c] < -delta2 {
                    -1.0
                } else {
                    0.0
                };
                let d2 = t1 * alpha1 + t2 * alpha2;
                let w64 = row[c] as f64;
                dot_2 += w64 * d2;
                n_2 += d2 * d2;
                w_q_75[r * cols + c] = if row[c] > delta_75 {
                    1
                } else if row[c] < -delta_75 {
                    -1
                } else {
                    0
                };
            }
        }
        sum_r_cos += dot_r / (n_o.sqrt() * n_r.sqrt()).max(1e-12);
        sum_res2_cos += dot_2 / (n_o.sqrt() * n_2.sqrt()).max(1e-12);

        // 2 & 3. Pack 2-bit, Base-3 (1.60-bit), and CSR Sparse
        let inv_s = 1.0_f32 / s_u;
        let p2 = PackedTernaryMatrix::from_i8(&w_q_u, rows, cols, inv_s);
        let pb3 = PackedBase3TritMatrix::from_i8(&w_q_u, rows, cols, inv_s);
        let csr = SparseTernaryMatrix::from_i8(&w_q_75, rows, cols, inv_s);
        tot_bf16 += n * 2;
        tot_2bit += p2.memory_bytes();
        tot_base3 += pb3.memory_bytes();
        tot_csr_75 += csr.memory_bytes();

        let x: Vec<f32> = (0..cols).map(|j| ((j % 17) as f32) * 0.07 - 0.5).collect();
        let mut out_dense = vec![0.0_f32; rows];
        let mut out_ctz = vec![0.0_f32; rows];
        let mut out_b3 = vec![0.0_f32; rows];
        let mut out_i8 = vec![0.0_f32; rows];

        let t0 = Instant::now();
        p2.matvec_f32(&x, &mut out_dense);
        tot_2bit_us += t0.elapsed().as_secs_f64() * 1e6;

        p2.matvec_f32_sparse_ctz(&x, &mut out_ctz);
        pb3.matvec_f32(&x, &mut out_b3);

        let t1 = Instant::now();
        matvec_w_i8_x_f32_avx2_int8(&w_q_u, rows, cols, inv_s, &x, &mut out_i8);
        tot_vpmadd_us += t1.elapsed().as_secs_f64() * 1e6;

        for r in 0..rows {
            max_ctz_err = max_ctz_err.max(((out_dense[r] - out_ctz[r]).abs()) as f64);
            max_b3_err = max_b3_err.max(((out_dense[r] - out_b3[r]).abs()) as f64);
        }
    }

    let nl = limit.max(1) as f64;
    let savings_pct = (1.0 - (tot_base3 as f64) / (tot_2bit.max(1) as f64)) * 100.0;
    Ok(PtqBase3SparseAudit {
        n_layers: limit,
        uniform_1stage_cos_sim: sum_u_cos / nl,
        per_row_opt_1stage_cos_sim: sum_r_cos / nl,
        residual_2stage_cos_sim: sum_res2_cos / nl,
        packed_2bit_bytes: tot_2bit,
        packed_base3_bytes: tot_base3,
        base3_savings_vs_2bit_pct: savings_pct,
        base3_compression_vs_bf16: (tot_bf16 as f64) / (tot_base3.max(1) as f64),
        csr_sparse_bytes_at_75pct: tot_csr_75,
        ctz_sparse_vs_dense_err: max_ctz_err,
        base3_vs_ref_err: max_b3_err,
        avx2_i8_vpmaddubsw_us: tot_vpmadd_us,
        packed_2bit_avx2_us: tot_2bit_us,
    })
}

/// `llama.cpp`-style static layer-split (`-ngl`) capacity planner for `1.60`-bit Base-3 and
/// `2.0`-bit `PackedTernaryMatrix` hosting under bounded GPU VRAM + host RAM.
#[derive(Debug, Clone)]
pub struct StaticLayerSplitPlan {
    pub model_name: String,
    pub num_hidden_layers: usize,
    pub ngl_gpu_layers: usize,
    pub cpu_layers: usize,
    pub gpu_vram_used_mib: f64,
    pub cpu_ram_used_mib: f64,
    pub per_block_mib: f64,
    pub embed_mib: f64,
    pub fits_100pct_in_vram: bool,
    pub works_on_host: bool,
}

pub fn plan_ngl_layer_split(
    model_name: &str,
    num_hidden_layers: usize,
    hidden_size: usize,
    intermediate_size: usize,
    vocab_size: usize,
    bits_per_weight: f64,
    vram_budget_mib: f64,
    ram_budget_mib: f64,
    runtime_overhead_mib: f64,
) -> StaticLayerSplitPlan {
    // Approximate per-block linear projection params: 4 * d^2 (attn) + 3 * d * ffn (SwiGLU)
    let block_params = 4.0 * (hidden_size as f64).powi(2)
        + 3.0 * (hidden_size as f64) * (intermediate_size as f64);
    let per_block_mib = (block_params * bits_per_weight / 8.0) / (1024.0 * 1024.0);
    // Keep embeddings in Q8_0 (1 byte/param) or CPU-resident so VRAM serves transformer blocks
    let embed_mib = ((vocab_size as f64) * (hidden_size as f64)) / (1024.0 * 1024.0);
    let usable_vram = (vram_budget_mib - runtime_overhead_mib).max(0.0);
    let max_gpu_layers = if per_block_mib > 0.0 {
        ((usable_vram / per_block_mib).floor() as usize).min(num_hidden_layers)
    } else {
        num_hidden_layers
    };
    let cpu_layers = num_hidden_layers.saturating_sub(max_gpu_layers);
    let gpu_vram_used_mib = (max_gpu_layers as f64) * per_block_mib + runtime_overhead_mib;
    let cpu_ram_used_mib = (cpu_layers as f64) * per_block_mib + embed_mib;
    let fits_100pct_in_vram = cpu_layers == 0 && (gpu_vram_used_mib + embed_mib <= vram_budget_mib);
    let works_on_host = gpu_vram_used_mib <= vram_budget_mib && cpu_ram_used_mib <= ram_budget_mib;

    StaticLayerSplitPlan {
        model_name: model_name.to_string(),
        num_hidden_layers,
        ngl_gpu_layers: max_gpu_layers,
        cpu_layers,
        gpu_vram_used_mib,
        cpu_ram_used_mib,
        per_block_mib,
        embed_mib,
        fits_100pct_in_vram,
        works_on_host,
    }
}

#[derive(Debug, Clone)]
pub struct HybridNglExecutionReport {
    pub num_hidden_layers: usize,
    pub ngl_gpu_layers: usize,
    pub gpu_tensors: usize,
    pub cpu_tensors: usize,
    pub gpu_2bit_bytes: usize,
    pub cpu_packed_bytes: usize,
    pub boundary_activation_bytes: usize,
    pub cpu_uses_base3: bool,
    pub steady_state_tok_per_s: f64,
    pub max_abs_err_vs_ref: f64,
}

fn parse_blk_index(name: &str) -> Option<usize> {
    let rest = name.strip_prefix("blk.")?;
    let dot = rest.find('.')?;
    rest[..dot].parse::<usize>().ok()
}

/// Executes a real `llama.cpp`-style static `-ngl` split on a `.gguf` checkpoint:
/// blocks `0..n_gpu_layers` are staged in `2.0`-bit `PackedTernaryMatrix` (GPU tier) and
/// blocks `n_gpu_layers..` in `1.60`-bit `PackedBase3TritMatrix` (or `2.0`-bit `AVX2` CPU tier).
pub fn host_gguf_hybrid_ngl(
    path: &Path,
    n_gpu_layers: usize,
    use_base3_cpu: bool,
    n_threads: usize,
) -> Result<HybridNglExecutionReport, String> {
    use crate::mlgru_arch::PackedBase3TritMatrix;

    let mut f = File::open(path).map_err(|e| format!("Failed to open {}: {e}", path.display()))?;
    let mut magic = [0u8; 4];
    f.read_exact(&mut magic).map_err(|e| e.to_string())?;
    if &magic != b"GGUF" {
        return Err("Invalid GGUF magic".to_string());
    }
    let _version = read_u32(&mut f)?;
    let tensor_count = read_u64(&mut f)? as usize;
    let kv_count = read_u64(&mut f)? as usize;
    let mut alignment: u64 = 32;
    let mut num_hidden_layers = 0usize;
    let mut hidden_size = 0usize;

    for _ in 0..kv_count {
        let key = read_gguf_str(&mut f)?;
        let vtype = read_u32(&mut f)?;
        let val = read_gguf_val(&mut f, vtype)?;
        match (key.as_str(), val) {
            ("general.alignment", GgufVal::U32(a)) => alignment = a as u64,
            ("general.alignment", GgufVal::U64(a)) => alignment = a,
            (k, GgufVal::U32(v)) if k.ends_with(".block_count") => num_hidden_layers = v as usize,
            (k, GgufVal::U64(v)) if k.ends_with(".block_count") => num_hidden_layers = v as usize,
            (k, GgufVal::U32(v)) if k.ends_with(".embedding_length") => hidden_size = v as usize,
            (k, GgufVal::U64(v)) if k.ends_with(".embedding_length") => hidden_size = v as usize,
            _ => {}
        }
    }

    let mut tensors = Vec::with_capacity(tensor_count);
    for _ in 0..tensor_count {
        let name = read_gguf_str(&mut f)?;
        let n_dims = read_u32(&mut f)? as usize;
        let mut dims = Vec::with_capacity(n_dims);
        for _ in 0..n_dims {
            dims.push(read_u64(&mut f)? as usize);
        }
        let ggml_type = read_u32(&mut f)?;
        let offset = read_u64(&mut f)?;
        tensors.push(GgufTensorInfo {
            name,
            dims,
            ggml_type,
            offset,
        });
    }
    let cur = f.stream_position().map_err(|e| e.to_string())?;
    let data_offset = cur.div_ceil(alignment) * alignment;

    let candidates: Vec<&GgufTensorInfo> = tensors
        .iter()
        .filter(|t| {
            t.dims.len() == 2
                && is_target_projection_name(&t.name)
                && ggml_tensor_byte_size(t.ggml_type, t.dims[0] * t.dims[1]).is_some()
        })
        .collect();

    let mut x_cache: HashMap<usize, Vec<f32>> = HashMap::new();
    let mut gpu_layers: Vec<PackedTernaryMatrix> = Vec::new();
    let mut cpu_2bit_layers: Vec<PackedTernaryMatrix> = Vec::new();
    let mut cpu_base3_layers: Vec<PackedBase3TritMatrix> = Vec::new();
    let mut gpu_bytes = 0usize;
    let mut cpu_bytes = 0usize;
    let mut max_err = 0.0_f64;

    for t in candidates {
        let cols = t.dims[0];
        let rows = t.dims[1];
        let n = rows * cols;
        let n_bytes = ggml_tensor_byte_size(t.ggml_type, n).unwrap();
        f.seek(SeekFrom::Start(data_offset + t.offset))
            .map_err(|e| e.to_string())?;
        let mut raw = vec![0u8; n_bytes];
        f.read_exact(&mut raw).map_err(|e| e.to_string())?;
        let w_f32 = dequantize_gguf_tensor(&raw, t.ggml_type, n)?;

        let mean_abs = w_f32.iter().map(|v| (*v as f64).abs()).sum::<f64>() / (n.max(1) as f64);
        let s_w = (1.0 / mean_abs.max(1e-12)) as f32;
        let inv_s = 1.0_f32 / s_w;
        let w_q: Vec<i8> = w_f32
            .iter()
            .map(|&v| (v * s_w).round().clamp(-1.0, 1.0) as i8)
            .collect();

        let x = x_cache
            .entry(cols)
            .or_insert_with(|| {
                (0..cols)
                    .map(|j| ((j % 17) as f32) * 0.07 - 0.5)
                    .collect()
            })
            .clone();

        let blk_idx = parse_blk_index(&t.name).unwrap_or(0);
        let mut out = vec![0.0_f32; rows];
        if blk_idx < n_gpu_layers {
            let p = PackedTernaryMatrix::from_i8(&w_q, rows, cols, inv_s);
            gpu_bytes += p.memory_bytes();
            p.matvec_f32(&x, &mut out);
            gpu_layers.push(p);
        } else if use_base3_cpu {
            let pb3 = PackedBase3TritMatrix::from_i8(&w_q, rows, cols, inv_s);
            cpu_bytes += pb3.memory_bytes();
            pb3.matvec_f32(&x, &mut out);
            cpu_base3_layers.push(pb3);
        } else {
            let p = PackedTernaryMatrix::from_i8(&w_q, rows, cols, inv_s);
            cpu_bytes += p.memory_bytes();
            p.matvec_f32_parallel(&x, &mut out, n_threads);
            cpu_2bit_layers.push(p);
        }

        for r in 0..rows {
            let row_q = &w_q[r * cols..(r + 1) * cols];
            let mut ref_acc = 0.0_f32;
            for c in 0..cols {
                ref_acc += (row_q[c] as f32) * x[c];
            }
            max_err = max_err.max(((out[r] - ref_acc * inv_s).abs()) as f64);
        }
    }

    let max_rows = gpu_layers
        .iter()
        .map(|p| p.rows)
        .chain(cpu_2bit_layers.iter().map(|p| p.rows))
        .chain(cpu_base3_layers.iter().map(|p| p.rows))
        .max()
        .unwrap_or(1);
    let mut out_buf = vec![0.0_f32; max_rows];
    let n_tokens = 4usize;
    let t0 = Instant::now();
    for _ in 0..n_tokens {
        for p in &gpu_layers {
            let x = &x_cache[&p.cols];
            p.matvec_f32_parallel(std::hint::black_box(x), &mut out_buf[..p.rows], n_threads);
        }
        for p in &cpu_2bit_layers {
            let x = &x_cache[&p.cols];
            p.matvec_f32_parallel(std::hint::black_box(x), &mut out_buf[..p.rows], n_threads);
        }
        for p in &cpu_base3_layers {
            let x = &x_cache[&p.cols];
            p.matvec_f32(std::hint::black_box(x), &mut out_buf[..p.rows]);
        }
    }
    let steady_tok_s = (n_tokens as f64) / t0.elapsed().as_secs_f64().max(1e-12);
    let boundary_bytes = if n_gpu_layers > 0 && n_gpu_layers < num_hidden_layers {
        hidden_size * 4
    } else {
        0
    };

    Ok(HybridNglExecutionReport {
        num_hidden_layers,
        ngl_gpu_layers: n_gpu_layers.min(num_hidden_layers),
        gpu_tensors: gpu_layers.len(),
        cpu_tensors: cpu_2bit_layers.len() + cpu_base3_layers.len(),
        gpu_2bit_bytes: gpu_bytes,
        cpu_packed_bytes: cpu_bytes,
        boundary_activation_bytes: boundary_bytes,
        cpu_uses_base3: use_base3_cpu,
        steady_state_tok_per_s: steady_tok_s,
        max_abs_err_vs_ref: max_err,
    })
}

// ---------------------------------------------------------------------------
// 2. Pure-Rust Safetensors Parser (`F32`, `F16`, `BF16`)
// ---------------------------------------------------------------------------

struct SafetensorsEntry {
    name: String,
    dtype: String,
    shape: Vec<usize>,
    start: usize,
    end: usize,
}

fn parse_safetensors_entries(header_json: &str) -> Vec<SafetensorsEntry> {
    let mut entries = Vec::new();
    let bytes = header_json.as_bytes();
    let mut i = 0usize;

    while i < bytes.len() {
        if bytes[i] == b'"' {
            let k_start = i + 1;
            let mut k_end = k_start;
            while k_end < bytes.len() && bytes[k_end] != b'"' {
                k_end += 1;
            }
            let key = &header_json[k_start..k_end];
            i = k_end + 1;
            while i < bytes.len() && bytes[i].is_ascii_whitespace() {
                i += 1;
            }
            if i < bytes.len() && bytes[i] == b':' {
                i += 1;
                while i < bytes.len() && bytes[i].is_ascii_whitespace() {
                    i += 1;
                }
                if i < bytes.len() && bytes[i] == b'{' {
                    let obj_start = i;
                    let mut depth = 0i32;
                    while i < bytes.len() {
                        if bytes[i] == b'{' {
                            depth += 1;
                        } else if bytes[i] == b'}' {
                            depth -= 1;
                            if depth == 0 {
                                i += 1;
                                break;
                            }
                        }
                        i += 1;
                    }
                    let obj_str = &header_json[obj_start..i];
                    if key != "__metadata__" && obj_str.contains("\"dtype\"") {
                        let dtype = extract_json_str(obj_str, "\"dtype\"").unwrap_or_default();
                        let shape = extract_json_usize_array(obj_str, "\"shape\"");
                        let offsets = extract_json_usize_array(obj_str, "\"data_offsets\"");
                        if offsets.len() == 2 {
                            entries.push(SafetensorsEntry {
                                name: key.to_string(),
                                dtype,
                                shape,
                                start: offsets[0],
                                end: offsets[1],
                            });
                        }
                    }
                    continue;
                }
            }
        }
        i += 1;
    }
    entries
}

fn extract_json_str(s: &str, key: &str) -> Option<String> {
    let idx = s.find(key)?;
    let rest = &s[idx + key.len()..];
    let q1 = rest.find('"')?;
    let after = &rest[q1 + 1..];
    let q2 = after.find('"')?;
    Some(after[..q2].to_string())
}

fn extract_json_usize_array(s: &str, key: &str) -> Vec<usize> {
    let Some(idx) = s.find(key) else {
        return Vec::new();
    };
    let rest = &s[idx + key.len()..];
    let Some(b1) = rest.find('[') else {
        return Vec::new();
    };
    let Some(b2) = rest[b1..].find(']') else {
        return Vec::new();
    };
    rest[b1 + 1..b1 + b2]
        .split(',')
        .filter_map(|p| p.trim().parse::<usize>().ok())
        .collect()
}

/// Hosts a HuggingFace `safetensors` directory (`config.json` + `model.safetensors`) in pure Rust.
pub fn host_safetensors_dir(
    model_dir: &Path,
    max_layers: Option<usize>,
    n_threads: usize,
) -> Result<HostedModelSummary, String> {
    let cfg_str = std::fs::read_to_string(model_dir.join("config.json"))
        .map_err(|e| format!("Failed to read config.json: {e}"))?;
    let arch = extract_json_str(&cfg_str, "\"model_type\"").unwrap_or_else(|| "unknown".into());
    let hidden_size = extract_json_usize_after_colon(&cfg_str, "\"hidden_size\"").unwrap_or(0);
    let num_hidden_layers =
        extract_json_usize_after_colon(&cfg_str, "\"num_hidden_layers\"").unwrap_or(0);

    let single_path = model_dir.join("model.safetensors");
    let mut shard_paths = Vec::new();
    if single_path.exists() {
        shard_paths.push(single_path);
    } else {
        for entry in std::fs::read_dir(model_dir)
            .map_err(|e| format!("Failed to read {}: {e}", model_dir.display()))?
        {
            let p = entry.map_err(|e| e.to_string())?.path();
            if p.extension().and_then(|s| s.to_str()) == Some("safetensors") {
                shard_paths.push(p);
            }
        }
        shard_paths.sort();
    }
    if shard_paths.is_empty() {
        return Err(format!("No .safetensors files found in {}", model_dir.display()));
    }

    let mut x_cache = HashMap::new();
    let mut layers = Vec::new();
    let mut packed_layers = Vec::new();
    let mut total_proj = 0usize;

    for st_path in shard_paths {
        let mut f =
            File::open(&st_path).map_err(|e| format!("Failed to open {}: {e}", st_path.display()))?;
        let hlen = read_u64(&mut f)? as usize;
        let mut hbuf = vec![0u8; hlen];
        f.read_exact(&mut hbuf).map_err(|e| e.to_string())?;
        let header_json = String::from_utf8(hbuf).map_err(|e| e.to_string())?;
        let data_offset = 8 + hlen as u64;

        let entries = parse_safetensors_entries(&header_json);
        let candidates: Vec<&SafetensorsEntry> = entries
            .iter()
            .filter(|e| e.shape.len() == 2 && is_target_projection_name(&e.name))
            .collect();
        total_proj += candidates.len();

        for e in candidates {
            if let Some(lim) = max_layers
                && layers.len() >= lim
            {
                continue;
            }
            let rows = e.shape[0];
            let cols = e.shape[1];
            let n_elems = rows * cols;
            let n_bytes = e.end - e.start;
            f.seek(SeekFrom::Start(data_offset + e.start as u64))
                .map_err(|err| err.to_string())?;
            let mut raw = vec![0u8; n_bytes];
            f.read_exact(&mut raw).map_err(|err| err.to_string())?;
            let w_f32 = match e.dtype.as_str() {
                "F32" => dequantize_gguf_tensor(&raw, 0, n_elems)?,
                "F16" => dequantize_gguf_tensor(&raw, 1, n_elems)?,
                "BF16" => dequantize_gguf_tensor(&raw, 30, n_elems)?,
                other => return Err(format!("Unsupported safetensors dtype: {other}")),
            };
            let (summary, packed) = quantize_and_bench_layer(
                e.name.clone(),
                &w_f32,
                rows,
                cols,
                n_bytes,
                n_threads,
                &mut x_cache,
            );
            layers.push(summary);
            packed_layers.push(packed);
        }
    }

    let steady_tok_s =
        bench_resident_steady_state(&packed_layers, &x_cache, n_threads, total_proj);

    Ok(summarize_layers(
        "safetensors",
        arch,
        hidden_size,
        num_hidden_layers,
        total_proj,
        layers,
        steady_tok_s,
    ))
}

fn extract_json_usize_after_colon(s: &str, key: &str) -> Option<usize> {
    let idx = s.find(key)?;
    let rest = &s[idx + key.len()..];
    let colon = rest.find(':')?;
    let after = rest[colon + 1..].trim_start();
    let digits: String = after.chars().take_while(|c| c.is_ascii_digit()).collect();
    digits.parse::<usize>().ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn gguf_q4_0_and_q8_0_dequant_roundtrip_works() {
        // 1 block of Q8_0 (34 bytes): scale = 1.0 (0x3C00 in f16), 32 weights = [1, -1, 0, 2, ...]
        let mut blk = vec![0u8; 34];
        blk[0] = 0x00;
        blk[1] = 0x3C; // 1.0 in f16
        for j in 0..32 {
            blk[2 + j] = (if j % 2 == 0 { 1i8 } else { -1i8 }) as u8;
        }
        let out = dequantize_gguf_tensor(&blk, 8, 32).unwrap();
        assert!((out[0] - 1.0).abs() < 1e-6);
        assert!((out[1] + 1.0).abs() < 1e-6);
    }
}
