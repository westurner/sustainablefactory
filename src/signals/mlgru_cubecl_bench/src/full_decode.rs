use std::time::Instant;

use rayon::prelude::*;

use crate::MLGRU_WGSL;

const D_MODEL: usize = 1024;
const D_FFN: usize = 3584;
const N_BLOCKS: usize = 24;
const VOCAB_SIZE: usize = 248_320;
const MAX_SEQ: usize = 64;

// Gated DeltaNet (18 blocks: b % 4 != 3)
const DN_HEADS: usize = 16;
const DN_HEAD_DIM: usize = 128;
const DN_QKV_DIM: usize = 6144;
const DN_OUT_DIM: usize = 2048;

// Gated Attention (6 blocks: b % 4 == 3)
const ATTN_Q_HEADS: usize = 8;
const ATTN_KV_HEADS: usize = 2;
const ATTN_HEAD_DIM: usize = 256;
const ATTN_ROPE_DIM: usize = 64;
const ATTN_OUT_DIM: usize = 2048;
const RMS_EPS: f32 = 1.0e-6;

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
struct MatvecUniform {
    rows: u32,
    words_per_row: u32,
    scale: f32,
    _pad: u32,
}

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
struct AuxUniform {
    n: u32,
    pos: u32,
    scale: f32,
    eps: f32,
}

const RMSNORM_WGSL: &str = r#"
struct Aux {
    n: u32,
    pos: u32,
    scale: f32,
    eps: f32,
};

@group(0) @binding(0) var<storage, read> x_in: array<f32>;
@group(0) @binding(1) var<storage, read> weight: array<f32>;
@group(0) @binding(2) var<storage, read_write> x_out: array<f32>;
@group(0) @binding(3) var<uniform> aux: Aux;

var<workgroup> smem: array<f32, 256>;

@compute @workgroup_size(256, 1, 1)
fn main(@builtin(local_invocation_id) lid: vec3<u32>) {
    let tid = lid.x;
    var sq: f32 = 0.0;
    var i: u32 = tid;
    loop {
        if (i >= aux.n) { break; }
        let v = x_in[i];
        sq = sq + v * v;
        i = i + 256u;
    }
    smem[tid] = sq;
    workgroupBarrier();

    var stride: u32 = 128u;
    loop {
        if (stride == 0u) { break; }
        if (tid < stride) {
            smem[tid] = smem[tid] + smem[tid + stride];
        }
        workgroupBarrier();
        stride = stride >> 1u;
    }

    let inv_rms = 1.0 / sqrt(smem[0] / f32(aux.n) + aux.eps);
    i = tid;
    loop {
        if (i >= aux.n) { break; }
        x_out[i] = x_in[i] * inv_rms * weight[i];
        i = i + 256u;
    }
}
"#;

const SWIGLU_WGSL: &str = r#"
struct Aux {
    n: u32,
    pos: u32,
    scale: f32,
    eps: f32,
};

@group(0) @binding(0) var<storage, read> gate: array<f32>;
@group(0) @binding(1) var<storage, read> up: array<f32>;
@group(0) @binding(2) var<storage, read_write> out_vec: array<f32>;
@group(0) @binding(3) var<uniform> aux: Aux;

@compute @workgroup_size(256, 1, 1)
fn main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let i = gid.x;
    if (i < aux.n) {
        let g = gate[i];
        let silu = g / (1.0 + exp(-g));
        out_vec[i] = silu * up[i];
    }
}
"#;

const ADD_RESIDUAL_WGSL: &str = r#"
struct Aux {
    n: u32,
    pos: u32,
    scale: f32,
    eps: f32,
};

@group(0) @binding(0) var<storage, read_write> x: array<f32>;
@group(0) @binding(1) var<storage, read> delta: array<f32>;
@group(0) @binding(2) var<uniform> aux: Aux;

@compute @workgroup_size(256, 1, 1)
fn main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let i = gid.x;
    if (i < aux.n) {
        x[i] = x[i] + delta[i];
    }
}
"#;

// 16 workgroups (one per DeltaNet head), 128 threads per workgroup (one per output dim j in 0..128).
const DELTANET_STEP_WGSL: &str = r#"
struct Aux {
    n: u32,
    pos: u32,
    scale: f32,
    eps: f32,
};

@group(0) @binding(0) var<storage, read> qkv: array<f32>;
@group(0) @binding(1) var<storage, read> gate: array<f32>;
@group(0) @binding(2) var<storage, read> alpha: array<f32>;
@group(0) @binding(3) var<storage, read> beta: array<f32>;
@group(0) @binding(4) var<storage, read> ssm_norm_w: array<f32>;
@group(0) @binding(5) var<storage, read_write> state: array<f32>;
@group(0) @binding(6) var<storage, read_write> out_vec: array<f32>;
@group(0) @binding(7) var<uniform> aux: Aux;

var<workgroup> q_sh: array<f32, 128>;
var<workgroup> k_sh: array<f32, 128>;
var<workgroup> smem: array<f32, 128>;

@compute @workgroup_size(128, 1, 1)
fn main(
    @builtin(workgroup_id) wgid: vec3<u32>,
    @builtin(local_invocation_id) lid: vec3<u32>,
) {
    let h = wgid.x;
    let j = lid.x;
    let q_raw = qkv[h * 128u + j];
    let k_raw = qkv[2048u + h * 128u + j];
    let v_raw = qkv[4096u + h * 128u + j];

    // SiLU on conv-filtered q, k, v
    let q_silu = q_raw / (1.0 + exp(-q_raw));
    let k_silu = k_raw / (1.0 + exp(-k_raw));
    let v_val = v_raw / (1.0 + exp(-v_raw));

    smem[j] = q_silu * q_silu;
    workgroupBarrier();
    var stride: u32 = 64u;
    loop {
        if (stride == 0u) { break; }
        if (j < stride) { smem[j] = smem[j] + smem[j + stride]; }
        workgroupBarrier();
        stride = stride >> 1u;
    }
    q_sh[j] = q_silu / sqrt(smem[0] + 1.0e-6);

    smem[j] = k_silu * k_silu;
    workgroupBarrier();
    stride = 64u;
    loop {
        if (stride == 0u) { break; }
        if (j < stride) { smem[j] = smem[j] + smem[j + stride]; }
        workgroupBarrier();
        stride = stride >> 1u;
    }
    k_sh[j] = k_silu / sqrt(smem[0] + 1.0e-6);
    workgroupBarrier();

    let decay = exp(-exp(alpha[h]) * 0.01);
    let lr = 1.0 / (1.0 + exp(-beta[h]));
    let s_base = (h * 128u + j) * 128u;

    // Predict S @ k and compute DeltaNet update
    var pred: f32 = 0.0;
    for (var col: u32 = 0u; col < 128u; col = col + 1u) {
        pred = pred + state[s_base + col] * k_sh[col];
    }
    let delta = lr * (v_val - pred * decay);

    var y_j: f32 = 0.0;
    for (var col: u32 = 0u; col < 128u; col = col + 1u) {
        let s_new = state[s_base + col] * decay + delta * k_sh[col];
        state[s_base + col] = s_new;
        y_j = y_j + s_new * q_sh[col];
    }

    // Per-head RMSNorm + SiLU(gate)
    smem[j] = y_j * y_j;
    workgroupBarrier();
    stride = 64u;
    loop {
        if (stride == 0u) { break; }
        if (j < stride) { smem[j] = smem[j] + smem[j + stride]; }
        workgroupBarrier();
        stride = stride >> 1u;
    }
    let inv_rms = 1.0 / sqrt(smem[0] / 128.0 + aux.eps);
    let g_val = gate[h * 128u + j];
    let g_silu = g_val / (1.0 + exp(-g_val));
    out_vec[h * 128u + j] = y_j * inv_rms * ssm_norm_w[j] * g_silu;
}
"#;

// 8 workgroups (8 Q heads over 2 KV heads), 256 threads/workgroup (1 per head_dim).
const GQA_ATTN_WGSL: &str = r#"
struct Aux {
    n: u32,
    pos: u32,
    scale: f32,
    eps: f32,
};

@group(0) @binding(0) var<storage, read> q_full: array<f32>;
@group(0) @binding(1) var<storage, read> k_in: array<f32>;
@group(0) @binding(2) var<storage, read> v_in: array<f32>;
@group(0) @binding(3) var<storage, read> q_norm_w: array<f32>;
@group(0) @binding(4) var<storage, read> k_norm_w: array<f32>;
@group(0) @binding(5) var<storage, read_write> k_cache: array<f32>;
@group(0) @binding(6) var<storage, read_write> v_cache: array<f32>;
@group(0) @binding(7) var<storage, read_write> out_vec: array<f32>;
@group(0) @binding(8) var<uniform> aux: Aux;

var<workgroup> q_sh: array<f32, 256>;
var<workgroup> k_sh: array<f32, 256>;
var<workgroup> smem: array<f32, 256>;

@compute @workgroup_size(256, 1, 1)
fn main(
    @builtin(workgroup_id) wgid: vec3<u32>,
    @builtin(local_invocation_id) lid: vec3<u32>,
) {
    let qh = wgid.x;
    let kvh = qh >> 2u; // 8 Q heads / 2 KV heads = 4:1 GQA
    let d = lid.x;

    // Q is interleaved as [Q_h (256), Gate_h (256)] per head
    let q_raw = q_full[qh * 512u + d];
    let g_raw = q_full[qh * 512u + 256u + d];
    let k_raw = k_in[kvh * 256u + d];

    // Q head RMSNorm
    smem[d] = q_raw * q_raw;
    workgroupBarrier();
    var stride: u32 = 128u;
    loop {
        if (stride == 0u) { break; }
        if (d < stride) { smem[d] = smem[d] + smem[d + stride]; }
        workgroupBarrier();
        stride = stride >> 1u;
    }
    var q_val = q_raw / sqrt(smem[0] / 256.0 + aux.eps) * q_norm_w[d];

    // K head RMSNorm
    smem[d] = k_raw * k_raw;
    workgroupBarrier();
    stride = 128u;
    loop {
        if (stride == 0u) { break; }
        if (d < stride) { smem[d] = smem[d] + smem[d + stride]; }
        workgroupBarrier();
        stride = stride >> 1u;
    }
    var k_val = k_raw / sqrt(smem[0] / 256.0 + aux.eps) * k_norm_w[d];

    // Write RoPE-rotated K and V to cache at aux.pos (only first Q head per KV group writes)
    if (d < 64u) {
        let pair = d >> 1u;
        let freq = pow(10000000.0, -f32(pair * 2u) / 64.0);
        let theta = f32(aux.pos) * freq;
        let c = cos(theta);
        let s = sin(theta);
        q_sh[d] = q_val;
        k_sh[d] = k_val;
        workgroupBarrier();
        let partner = d ^ 1u;
        if ((d & 1u) == 0u) {
            q_val = q_sh[d] * c - q_sh[partner] * s;
            k_val = k_sh[d] * c - k_sh[partner] * s;
        } else {
            q_val = q_sh[partner] * s + q_sh[d] * c;
            k_val = k_sh[partner] * s + k_sh[d] * c;
        }
    } else {
        workgroupBarrier();
    }
    q_sh[d] = q_val;
    if ((qh & 3u) == 0u) {
        let cache_off = (aux.pos * 2u + kvh) * 256u + d;
        k_cache[cache_off] = k_val;
        v_cache[cache_off] = v_in[kvh * 256u + d];
    }
    workgroupBarrier();

    // Online softmax causal GQA attention over t = 0..=aux.pos
    var m_max: f32 = -1.0e30;
    var denom: f32 = 0.0;
    var acc_v: f32 = 0.0;
    let inv_sqrt_d = 0.0625; // 1 / sqrt(256)
    for (var t: u32 = 0u; t <= aux.pos; t = t + 1u) {
        let cache_off = (t * 2u + kvh) * 256u + d;
        let k_t = k_cache[cache_off];
        smem[d] = q_sh[d] * k_t;
        workgroupBarrier();
        stride = 128u;
        loop {
            if (stride == 0u) { break; }
            if (d < stride) { smem[d] = smem[d] + smem[d + stride]; }
            workgroupBarrier();
            stride = stride >> 1u;
        }
        let score = smem[0] * inv_sqrt_d;
        let m_new = max(m_max, score);
        let alpha = exp(m_max - m_new);
        let p = exp(score - m_new);
        denom = denom * alpha + p;
        acc_v = acc_v * alpha + p * v_cache[cache_off];
        m_max = m_new;
        workgroupBarrier();
    }
    let gate_sig = 1.0 / (1.0 + exp(-g_raw));
    out_vec[qh * 256u + d] = (acc_v / max(denom, 1.0e-12)) * gate_sig;
}
"#;

const ARGMAX_WGSL: &str = r#"
struct Aux {
    n: u32,
    pos: u32,
    scale: f32,
    eps: f32,
};

@group(0) @binding(0) var<storage, read> logits: array<f32>;
@group(0) @binding(1) var<storage, read_write> best_idx: array<u32>;
@group(0) @binding(2) var<uniform> aux: Aux;

var<workgroup> max_val: array<f32, 256>;
var<workgroup> max_idx: array<u32, 256>;

@compute @workgroup_size(256, 1, 1)
fn main(@builtin(local_invocation_id) lid: vec3<u32>) {
    let tid = lid.x;
    var best_v: f32 = -1.0e30;
    var best_i: u32 = 0u;
    var i: u32 = tid;
    loop {
        if (i >= aux.n) { break; }
        let v = logits[i];
        if (v > best_v) {
            best_v = v;
            best_i = i;
        }
        i = i + 256u;
    }
    max_val[tid] = best_v;
    max_idx[tid] = best_i;
    workgroupBarrier();

    var stride: u32 = 128u;
    loop {
        if (stride == 0u) { break; }
        if (tid < stride) {
            if (max_val[tid + stride] > max_val[tid]) {
                max_val[tid] = max_val[tid + stride];
                max_idx[tid] = max_idx[tid + stride];
            }
        }
        workgroupBarrier();
        stride = stride >> 1u;
    }
    if (tid == 0u) {
        best_idx[0] = max_idx[0];
    }
}
"#;

struct HostTernaryMatrix {
    rows: usize,
    words_per_row: usize,
    scale: f32,
    active_bits_t: Vec<u32>,
    sign_bits_t: Vec<u32>,
    active_bits_row: Vec<u32>,
    sign_bits_row: Vec<u32>,
}

impl HostTernaryMatrix {
    fn new_deterministic(rows: usize, cols: usize, seed: u64, scale: f32) -> Self {
        assert_eq!(cols % 32, 0);
        let words_per_row = cols / 32;
        let mut active_bits_t = vec![0u32; rows * words_per_row];
        let mut sign_bits_t = vec![0u32; rows * words_per_row];
        let mut active_bits_row = vec![0u32; rows * words_per_row];
        let mut sign_bits_row = vec![0u32; rows * words_per_row];

        // Deterministic 65%-active ternary weights via fast splitmix-like hash per word
        for r in 0..rows {
            let mut st = seed ^ ((r as u64).wrapping_mul(0x9E37_79B9_7F4A_7C15));
            for w in 0..words_per_row {
                st = st.wrapping_mul(0xBF58_476D_1CE4_E5B9).wrapping_add(0x94D0_49BB_1331_11EB);
                let act = ((st >> 32) as u32) | ((st >> 16) as u32 & 0x0F0F_0F0F);
                let sgn = (st as u32) & act;
                active_bits_t[w * rows + r] = act;
                sign_bits_t[w * rows + r] = sgn;
                active_bits_row[r * words_per_row + w] = act;
                sign_bits_row[r * words_per_row + w] = sgn;
            }
        }

        Self {
            rows,
            words_per_row,
            scale,
            active_bits_t,
            sign_bits_t,
            active_bits_row,
            sign_bits_row,
        }
    }

    fn matvec_cpu(&self, x: &[f32], out: &mut [f32]) {
        #[cfg(target_arch = "x86_64")]
        if is_x86_feature_detected!("avx2") {
            unsafe { self.matvec_cpu_avx2(x, out) };
            return;
        }
        self.matvec_cpu_scalar(x, out);
    }

    fn matvec_cpu_scalar(&self, x: &[f32], out: &mut [f32]) {
        let wpr = self.words_per_row;
        let scale = self.scale;
        let act_all = &self.active_bits_row;
        let sgn_all = &self.sign_bits_row;
        out.par_chunks_mut(32).enumerate().for_each(|(chunk_idx, out_chunk)| {
            let r_start = chunk_idx * 32;
            for (local_r, dst) in out_chunk.iter_mut().enumerate() {
                let r = r_start + local_r;
                let row_off = r * wpr;
                let mut acc = 0.0_f32;
                for w in 0..wpr {
                    let act = act_all[row_off + w];
                    let sgn = sgn_all[row_off + w];
                    let col_base = w * 32;
                    for b in 0..32 {
                        let mask = 1u32 << b;
                        if (act & mask) != 0 {
                            let xv = x[col_base + b];
                            if (sgn & mask) != 0 {
                                acc -= xv;
                            } else {
                                acc += xv;
                            }
                        }
                    }
                }
                *dst = acc * scale;
            }
        });
    }

    #[cfg(target_arch = "x86_64")]
    #[target_feature(enable = "avx2")]
    unsafe fn matvec_cpu_avx2(&self, x: &[f32], out: &mut [f32]) {
        use std::arch::x86_64::*;
        let wpr = self.words_per_row;
        let scale = self.scale;
        let act_all = &self.active_bits_row;
        let sgn_all = &self.sign_bits_row;
        let shifts = _mm256_setr_epi32(31, 30, 29, 28, 27, 26, 25, 24);
        let sign_bit = _mm256_set1_epi32(i32::MIN);

        out.par_chunks_mut(32).enumerate().for_each(|(chunk_idx, out_chunk)| {
            let r_start = chunk_idx * 32;
            let mut local = 0usize;
            while local + 4 <= out_chunk.len() {
                let r0 = r_start + local;
                let off0 = r0 * wpr;
                let off1 = (r0 + 1) * wpr;
                let off2 = (r0 + 2) * wpr;
                let off3 = (r0 + 3) * wpr;
                let mut acc0 = _mm256_setzero_ps();
                let mut acc1 = _mm256_setzero_ps();
                let mut acc2 = _mm256_setzero_ps();
                let mut acc3 = _mm256_setzero_ps();

                for w in 0..wpr {
                    let a0 = act_all[off0 + w] as i32;
                    let s0 = sgn_all[off0 + w] as i32;
                    let a1 = act_all[off1 + w] as i32;
                    let s1 = sgn_all[off1 + w] as i32;
                    let a2 = act_all[off2 + w] as i32;
                    let s2 = sgn_all[off2 + w] as i32;
                    let a3 = act_all[off3 + w] as i32;
                    let s3 = sgn_all[off3 + w] as i32;
                    let x_ptr = unsafe { x.as_ptr().add(w * 32) };

                    for c in 0..4 {
                        let sh = _mm256_sub_epi32(shifts, _mm256_set1_epi32((c * 8) as i32));
                        let xv = unsafe { _mm256_loadu_ps(x_ptr.add(c * 8)) };
                        let xi = _mm256_castps_si256(xv);

                        let m0 = _mm256_srav_epi32(_mm256_sllv_epi32(_mm256_set1_epi32(a0), sh), _mm256_set1_epi32(31));
                        let sg0 = _mm256_and_si256(_mm256_sllv_epi32(_mm256_set1_epi32(s0), sh), sign_bit);
                        acc0 = _mm256_add_ps(acc0, _mm256_castsi256_ps(_mm256_xor_si256(_mm256_and_si256(xi, m0), sg0)));

                        let m1 = _mm256_srav_epi32(_mm256_sllv_epi32(_mm256_set1_epi32(a1), sh), _mm256_set1_epi32(31));
                        let sg1 = _mm256_and_si256(_mm256_sllv_epi32(_mm256_set1_epi32(s1), sh), sign_bit);
                        acc1 = _mm256_add_ps(acc1, _mm256_castsi256_ps(_mm256_xor_si256(_mm256_and_si256(xi, m1), sg1)));

                        let m2 = _mm256_srav_epi32(_mm256_sllv_epi32(_mm256_set1_epi32(a2), sh), _mm256_set1_epi32(31));
                        let sg2 = _mm256_and_si256(_mm256_sllv_epi32(_mm256_set1_epi32(s2), sh), sign_bit);
                        acc2 = _mm256_add_ps(acc2, _mm256_castsi256_ps(_mm256_xor_si256(_mm256_and_si256(xi, m2), sg2)));

                        let m3 = _mm256_srav_epi32(_mm256_sllv_epi32(_mm256_set1_epi32(a3), sh), _mm256_set1_epi32(31));
                        let sg3 = _mm256_and_si256(_mm256_sllv_epi32(_mm256_set1_epi32(s3), sh), sign_bit);
                        acc3 = _mm256_add_ps(acc3, _mm256_castsi256_ps(_mm256_xor_si256(_mm256_and_si256(xi, m3), sg3)));
                    }
                }

                let hsum = |v: __m256| -> f32 {
                    let hi = _mm256_extractf128_ps(v, 1);
                    let lo = _mm256_castps256_ps128(v);
                    let s1 = _mm_add_ps(lo, hi);
                    let s2 = _mm_hadd_ps(s1, s1);
                    let s3 = _mm_hadd_ps(s2, s2);
                    _mm_cvtss_f32(s3) * scale
                };
                out_chunk[local] = hsum(acc0);
                out_chunk[local + 1] = hsum(acc1);
                out_chunk[local + 2] = hsum(acc2);
                out_chunk[local + 3] = hsum(acc3);
                local += 4;
            }
        });
    }
}

enum BlockWeights {
    DeltaNet {
        attn_norm: Vec<f32>,
        attn_qkv: HostTernaryMatrix,
        attn_gate: HostTernaryMatrix,
        ssm_alpha: HostTernaryMatrix,
        ssm_beta: HostTernaryMatrix,
        ssm_norm: Vec<f32>,
        ssm_out: HostTernaryMatrix,
        post_norm: Vec<f32>,
        ffn_gate: HostTernaryMatrix,
        ffn_up: HostTernaryMatrix,
        ffn_down: HostTernaryMatrix,
    },
    Attention {
        attn_norm: Vec<f32>,
        attn_q: HostTernaryMatrix,
        attn_k: HostTernaryMatrix,
        attn_v: HostTernaryMatrix,
        q_norm: Vec<f32>,
        k_norm: Vec<f32>,
        attn_out: HostTernaryMatrix,
        post_norm: Vec<f32>,
        ffn_gate: HostTernaryMatrix,
        ffn_up: HostTernaryMatrix,
        ffn_down: HostTernaryMatrix,
    },
}

struct FullQwen35Model {
    blocks: Vec<BlockWeights>,
    output_norm: Vec<f32>,
    lm_head: HostTernaryMatrix,
    embed_table: Vec<f32>,
}

impl FullQwen35Model {
    fn build_qwen35_0_8b() -> Self {
        let mut blocks = Vec::with_capacity(N_BLOCKS);
        for b in 0..N_BLOCKS {
            let s = (b as u64 + 1) * 1009;
            let ones_d = vec![1.0_f32; D_MODEL];
            if b % 4 != 3 {
                blocks.push(BlockWeights::DeltaNet {
                    attn_norm: ones_d.clone(),
                    attn_qkv: HostTernaryMatrix::new_deterministic(DN_QKV_DIM, D_MODEL, s + 1, 0.02),
                    attn_gate: HostTernaryMatrix::new_deterministic(DN_OUT_DIM, D_MODEL, s + 2, 0.02),
                    // Pad 16 rows to 32 rows for coalesced 32-row GPU workgroups; CPU/GPU read 0..16
                    ssm_alpha: HostTernaryMatrix::new_deterministic(32, D_MODEL, s + 3, 0.02),
                    ssm_beta: HostTernaryMatrix::new_deterministic(32, D_MODEL, s + 4, 0.02),
                    ssm_norm: vec![1.0_f32; DN_HEAD_DIM],
                    ssm_out: HostTernaryMatrix::new_deterministic(D_MODEL, DN_OUT_DIM, s + 5, 0.02),
                    post_norm: ones_d.clone(),
                    ffn_gate: HostTernaryMatrix::new_deterministic(D_FFN, D_MODEL, s + 6, 0.02),
                    ffn_up: HostTernaryMatrix::new_deterministic(D_FFN, D_MODEL, s + 7, 0.02),
                    ffn_down: HostTernaryMatrix::new_deterministic(D_MODEL, D_FFN, s + 8, 0.02),
                });
            } else {
                blocks.push(BlockWeights::Attention {
                    attn_norm: ones_d.clone(),
                    attn_q: HostTernaryMatrix::new_deterministic(4096, D_MODEL, s + 1, 0.02),
                    attn_k: HostTernaryMatrix::new_deterministic(512, D_MODEL, s + 2, 0.02),
                    attn_v: HostTernaryMatrix::new_deterministic(512, D_MODEL, s + 3, 0.02),
                    q_norm: vec![1.0_f32; ATTN_HEAD_DIM],
                    k_norm: vec![1.0_f32; ATTN_HEAD_DIM],
                    attn_out: HostTernaryMatrix::new_deterministic(D_MODEL, ATTN_OUT_DIM, s + 4, 0.02),
                    post_norm: ones_d,
                    ffn_gate: HostTernaryMatrix::new_deterministic(D_FFN, D_MODEL, s + 5, 0.02),
                    ffn_up: HostTernaryMatrix::new_deterministic(D_FFN, D_MODEL, s + 6, 0.02),
                    ffn_down: HostTernaryMatrix::new_deterministic(D_MODEL, D_FFN, s + 7, 0.02),
                });
            }
        }
        // Small compact embedding table (512 cyclic prototypes covering vocab) for benchmark speed
        let mut embed_table = vec![0.0_f32; 512 * D_MODEL];
        for tok in 0..512 {
            for j in 0..D_MODEL {
                embed_table[tok * D_MODEL + j] = (((tok * 13 + j * 7) % 97) as f32 - 48.0) * 0.01;
            }
        }
        Self {
            blocks,
            output_norm: vec![1.0_f32; D_MODEL],
            lm_head: HostTernaryMatrix::new_deterministic(VOCAB_SIZE, D_MODEL, 0xCAFE_BABE, 0.02),
            embed_table,
        }
    }
}

fn rms_norm_cpu(x: &[f32], w: &[f32], out: &mut [f32]) {
    let sq: f32 = x.iter().map(|v| v * v).sum();
    let inv = 1.0 / (sq / (x.len() as f32) + RMS_EPS).sqrt();
    for ((o, &xv), &wv) in out.iter_mut().zip(x.iter()).zip(w.iter()) {
        *o = xv * inv * wv;
    }
}

fn cpu_decode_step(
    model: &FullQwen35Model,
    token_id: u32,
    pos: usize,
    dn_states: &mut [Vec<f32>],
    k_caches: &mut [Vec<f32>],
    v_caches: &mut [Vec<f32>],
) -> u32 {
    let tok_slot = (token_id as usize) % 512;
    let mut x = model.embed_table[tok_slot * D_MODEL..(tok_slot + 1) * D_MODEL].to_vec();
    let mut x_norm = vec![0.0_f32; D_MODEL];
    let mut delta = vec![0.0_f32; D_MODEL];
    let mut qkv = vec![0.0_f32; DN_QKV_DIM];
    let mut gate = vec![0.0_f32; DN_OUT_DIM];
    let mut alpha = vec![0.0_f32; 32];
    let mut beta = vec![0.0_f32; 32];
    let mut dn_out = vec![0.0_f32; DN_OUT_DIM];
    let mut q_full = vec![0.0_f32; 4096];
    let mut k_in = vec![0.0_f32; 512];
    let mut v_in = vec![0.0_f32; 512];
    let mut attn_out = vec![0.0_f32; ATTN_OUT_DIM];
    let mut ffn_g = vec![0.0_f32; D_FFN];
    let mut ffn_u = vec![0.0_f32; D_FFN];
    let mut ffn_h = vec![0.0_f32; D_FFN];
    let mut logits = vec![0.0_f32; VOCAB_SIZE];

    let mut dn_idx = 0usize;
    let mut attn_idx = 0usize;

    for blk in &model.blocks {
        match blk {
            BlockWeights::DeltaNet {
                attn_norm,
                attn_qkv,
                attn_gate,
                ssm_alpha,
                ssm_beta,
                ssm_norm,
                ssm_out,
                post_norm,
                ffn_gate,
                ffn_up,
                ffn_down,
            } => {
                rms_norm_cpu(&x, attn_norm, &mut x_norm);
                attn_qkv.matvec_cpu(&x_norm, &mut qkv);
                attn_gate.matvec_cpu(&x_norm, &mut gate);
                ssm_alpha.matvec_cpu(&x_norm, &mut alpha);
                ssm_beta.matvec_cpu(&x_norm, &mut beta);

                let state = &mut dn_states[dn_idx];
                dn_idx += 1;

                for h in 0..DN_HEADS {
                    let mut q_h = [0.0_f32; DN_HEAD_DIM];
                    let mut k_h = [0.0_f32; DN_HEAD_DIM];
                    let mut v_h = [0.0_f32; DN_HEAD_DIM];
                    let mut q_sq = 0.0_f32;
                    let mut k_sq = 0.0_f32;
                    for j in 0..DN_HEAD_DIM {
                        let qr = qkv[h * DN_HEAD_DIM + j];
                        let kr = qkv[2048 + h * DN_HEAD_DIM + j];
                        let vr = qkv[4096 + h * DN_HEAD_DIM + j];
                        let qs = qr / (1.0 + (-qr).exp());
                        let ks = kr / (1.0 + (-kr).exp());
                        q_h[j] = qs;
                        k_h[j] = ks;
                        v_h[j] = vr / (1.0 + (-vr).exp());
                        q_sq += qs * qs;
                        k_sq += ks * ks;
                    }
                    let q_inv = 1.0 / (q_sq + 1.0e-6).sqrt();
                    let k_inv = 1.0 / (k_sq + 1.0e-6).sqrt();
                    for j in 0..DN_HEAD_DIM {
                        q_h[j] *= q_inv;
                        k_h[j] *= k_inv;
                    }
                    let decay = (-alpha[h].exp() * 0.01).exp();
                    let lr = 1.0 / (1.0 + (-beta[h]).exp());
                    let mut y_h = [0.0_f32; DN_HEAD_DIM];
                    let mut y_sq = 0.0_f32;
                    for j in 0..DN_HEAD_DIM {
                        let s_base = (h * DN_HEAD_DIM + j) * DN_HEAD_DIM;
                        let mut pred = 0.0_f32;
                        for col in 0..DN_HEAD_DIM {
                            pred += state[s_base + col] * k_h[col];
                        }
                        let d_val = lr * (v_h[j] - pred * decay);
                        let mut y_j = 0.0_f32;
                        for col in 0..DN_HEAD_DIM {
                            let s_new = state[s_base + col] * decay + d_val * k_h[col];
                            state[s_base + col] = s_new;
                            y_j += s_new * q_h[col];
                        }
                        y_h[j] = y_j;
                        y_sq += y_j * y_j;
                    }
                    let inv_rms = 1.0 / (y_sq / (DN_HEAD_DIM as f32) + RMS_EPS).sqrt();
                    for j in 0..DN_HEAD_DIM {
                        let gv = gate[h * DN_HEAD_DIM + j];
                        let gs = gv / (1.0 + (-gv).exp());
                        dn_out[h * DN_HEAD_DIM + j] = y_h[j] * inv_rms * ssm_norm[j] * gs;
                    }
                }
                ssm_out.matvec_cpu(&dn_out, &mut delta);
                for (xv, &dv) in x.iter_mut().zip(delta.iter()) {
                    *xv += dv;
                }

                rms_norm_cpu(&x, post_norm, &mut x_norm);
                ffn_gate.matvec_cpu(&x_norm, &mut ffn_g);
                ffn_up.matvec_cpu(&x_norm, &mut ffn_u);
                for i in 0..D_FFN {
                    let g = ffn_g[i];
                    ffn_h[i] = (g / (1.0 + (-g).exp())) * ffn_u[i];
                }
                ffn_down.matvec_cpu(&ffn_h, &mut delta);
                for (xv, &dv) in x.iter_mut().zip(delta.iter()) {
                    *xv += dv;
                }
            }
            BlockWeights::Attention {
                attn_norm,
                attn_q,
                attn_k,
                attn_v,
                q_norm,
                k_norm,
                attn_out: attn_out_proj,
                post_norm,
                ffn_gate,
                ffn_up,
                ffn_down,
            } => {
                rms_norm_cpu(&x, attn_norm, &mut x_norm);
                attn_q.matvec_cpu(&x_norm, &mut q_full);
                attn_k.matvec_cpu(&x_norm, &mut k_in);
                attn_v.matvec_cpu(&x_norm, &mut v_in);

                let kc = &mut k_caches[attn_idx];
                let vc = &mut v_caches[attn_idx];
                attn_idx += 1;

                for qh in 0..ATTN_Q_HEADS {
                    let kvh = qh >> 2;
                    let mut q_h = [0.0_f32; ATTN_HEAD_DIM];
                    let mut k_h = [0.0_f32; ATTN_HEAD_DIM];
                    rms_norm_cpu(
                        &q_full[qh * 512..qh * 512 + ATTN_HEAD_DIM],
                        q_norm,
                        &mut q_h,
                    );
                    rms_norm_cpu(
                        &k_in[kvh * ATTN_HEAD_DIM..(kvh + 1) * ATTN_HEAD_DIM],
                        k_norm,
                        &mut k_h,
                    );
                    for pair in 0..(ATTN_ROPE_DIM / 2) {
                        let freq = 10_000_000.0_f32.powf(-((pair * 2) as f32) / 64.0);
                        let theta = (pos as f32) * freq;
                        let (s, c) = theta.sin_cos();
                        let (q0, q1) = (q_h[pair * 2], q_h[pair * 2 + 1]);
                        q_h[pair * 2] = q0 * c - q1 * s;
                        q_h[pair * 2 + 1] = q0 * s + q1 * c;
                        let (k0, k1) = (k_h[pair * 2], k_h[pair * 2 + 1]);
                        k_h[pair * 2] = k0 * c - k1 * s;
                        k_h[pair * 2 + 1] = k0 * s + k1 * c;
                    }
                    if (qh & 3) == 0 {
                        let off = (pos * ATTN_KV_HEADS + kvh) * ATTN_HEAD_DIM;
                        kc[off..off + ATTN_HEAD_DIM].copy_from_slice(&k_h);
                        vc[off..off + ATTN_HEAD_DIM].copy_from_slice(
                            &v_in[kvh * ATTN_HEAD_DIM..(kvh + 1) * ATTN_HEAD_DIM],
                        );
                    }
                    let mut m_max = -1.0e30_f32;
                    let mut denom = 0.0_f32;
                    let mut acc = [0.0_f32; ATTN_HEAD_DIM];
                    for t in 0..=pos {
                        let off = (t * ATTN_KV_HEADS + kvh) * ATTN_HEAD_DIM;
                        let mut dot = 0.0_f32;
                        for d in 0..ATTN_HEAD_DIM {
                            dot += q_h[d] * kc[off + d];
                        }
                        let score = dot * 0.0625;
                        let m_new = m_max.max(score);
                        let alpha = (m_max - m_new).exp();
                        let p = (score - m_new).exp();
                        denom = denom * alpha + p;
                        for d in 0..ATTN_HEAD_DIM {
                            acc[d] = acc[d] * alpha + p * vc[off + d];
                        }
                        m_max = m_new;
                    }
                    for d in 0..ATTN_HEAD_DIM {
                        let g = q_full[qh * 512 + ATTN_HEAD_DIM + d];
                        let sig = 1.0 / (1.0 + (-g).exp());
                        attn_out[qh * ATTN_HEAD_DIM + d] = (acc[d] / denom.max(1.0e-12)) * sig;
                    }
                }

                attn_out_proj.matvec_cpu(&attn_out, &mut delta);
                for (xv, &dv) in x.iter_mut().zip(delta.iter()) {
                    *xv += dv;
                }

                rms_norm_cpu(&x, post_norm, &mut x_norm);
                ffn_gate.matvec_cpu(&x_norm, &mut ffn_g);
                ffn_up.matvec_cpu(&x_norm, &mut ffn_u);
                for i in 0..D_FFN {
                    let g = ffn_g[i];
                    ffn_h[i] = (g / (1.0 + (-g).exp())) * ffn_u[i];
                }
                ffn_down.matvec_cpu(&ffn_h, &mut delta);
                for (xv, &dv) in x.iter_mut().zip(delta.iter()) {
                    *xv += dv;
                }
            }
        }
    }

    rms_norm_cpu(&x, &model.output_norm, &mut x_norm);
    model.lm_head.matvec_cpu(&x_norm, &mut logits);
    let mut best_i = 0usize;
    let mut best_v = f32::NEG_INFINITY;
    for (i, &v) in logits.iter().enumerate() {
        if v > best_v {
            best_v = v;
            best_i = i;
        }
    }
    best_i as u32
}

struct GpuMat {
    act_buf: wgpu::Buffer,
    sgn_buf: wgpu::Buffer,
    uniform_buf: wgpu::Buffer,
    rows: u32,
}

impl GpuMat {
    fn upload(device: &wgpu::Device, m: &HostTernaryMatrix) -> Self {
        use wgpu::util::DeviceExt;
        let act_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::cast_slice(&m.active_bits_t),
            usage: wgpu::BufferUsages::STORAGE,
        });
        let sgn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::cast_slice(&m.sign_bits_t),
            usage: wgpu::BufferUsages::STORAGE,
        });
        let u = MatvecUniform {
            rows: m.rows as u32,
            words_per_row: m.words_per_row as u32,
            scale: m.scale,
            _pad: 0,
        };
        let uniform_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::bytes_of(&u),
            usage: wgpu::BufferUsages::UNIFORM,
        });
        Self {
            act_buf,
            sgn_buf,
            uniform_buf,
            rows: m.rows as u32,
        }
    }

    fn bind_group(
        &self,
        device: &wgpu::Device,
        layout: &wgpu::BindGroupLayout,
        x_buf: &wgpu::Buffer,
        out_buf: &wgpu::Buffer,
    ) -> wgpu::BindGroup {
        device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout,
            entries: &[
                wgpu::BindGroupEntry { binding: 0, resource: self.act_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 1, resource: self.sgn_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 2, resource: x_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 3, resource: out_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 4, resource: self.uniform_buf.as_entire_binding() },
            ],
        })
    }
}

pub fn run_full_decode_benchmarks() {
    let model = FullQwen35Model::build_qwen35_0_8b();

    // 1. CPU full-model tg16 benchmark (record token_0 for GPU parity check)
    let mut cpu_dn_states = vec![vec![0.0_f32; DN_HEADS * DN_HEAD_DIM * DN_HEAD_DIM]; 18];
    let mut cpu_k_caches = vec![vec![0.0_f32; MAX_SEQ * ATTN_KV_HEADS * ATTN_HEAD_DIM]; 6];
    let mut cpu_v_caches = vec![vec![0.0_f32; MAX_SEQ * ATTN_KV_HEADS * ATTN_HEAD_DIM]; 6];
    let cpu_t0 = Instant::now();
    let mut cpu_tok = 1u32;
    let mut cpu_tok_0 = 0u32;
    let cpu_steps = 16usize;
    for pos in 0..cpu_steps {
        cpu_tok = cpu_decode_step(
            &model,
            cpu_tok,
            pos,
            &mut cpu_dn_states,
            &mut cpu_k_caches,
            &mut cpu_v_caches,
        );
        if pos == 0 {
            cpu_tok_0 = cpu_tok;
        }
    }
    let cpu_elapsed = cpu_t0.elapsed().as_secs_f64();
    let cpu_tok_s = (cpu_steps as f64) / cpu_elapsed;
    println!(
        "[CPU AVX2 4-row + rayon Full-Model Qwen3.5-0.8B Decode] steps={}, tok/s={:.2}, ms/tok={:.2}, tok_0={}",
        cpu_steps,
        cpu_tok_s,
        cpu_elapsed * 1000.0 / (cpu_steps as f64),
        cpu_tok_0
    );

    // 2. GPU wgpu WGSL Full-Model tg64 benchmark
    let instance = wgpu::Instance::default();
    let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
        power_preference: wgpu::PowerPreference::HighPerformance,
        compatible_surface: None,
        force_fallback_adapter: false,
    }))
    .expect("wgpu adapter");
    let info = adapter.get_info();
    let (device, queue) = pollster::block_on(adapter.request_device(
        &wgpu::DeviceDescriptor {
            label: Some("full-decode-device"),
            required_features: wgpu::Features::empty(),
            required_limits: wgpu::Limits::default(),
            memory_hints: wgpu::MemoryHints::Performance,
        },
        None,
    ))
    .expect("wgpu device");

    use wgpu::util::DeviceExt;
    let mv_pipe = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("mv"),
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(MLGRU_WGSL.into()),
        }),
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });
    let rms_pipe = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("rms"),
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(RMSNORM_WGSL.into()),
        }),
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });
    let swiglu_pipe = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("swiglu"),
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(SWIGLU_WGSL.into()),
        }),
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });
    let add_pipe = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("add"),
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(ADD_RESIDUAL_WGSL.into()),
        }),
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });
    let dn_pipe = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("deltanet"),
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(DELTANET_STEP_WGSL.into()),
        }),
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });
    let gqa_pipe = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("gqa"),
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(GQA_ATTN_WGSL.into()),
        }),
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });
    let argmax_pipe = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("argmax"),
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(ARGMAX_WGSL.into()),
        }),
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });

    // Scratch buffers
    let mk_rw = |bytes: usize| {
        device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: bytes as u64,
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        })
    };
    let x_buf = mk_rw(D_MODEL * 4);
    let x_norm_buf = mk_rw(D_MODEL * 4);
    let delta_buf = mk_rw(D_MODEL * 4);
    let qkv_buf = mk_rw(DN_QKV_DIM * 4);
    let gate_buf = mk_rw(DN_OUT_DIM * 4);
    let alpha_buf = mk_rw(32 * 4);
    let beta_buf = mk_rw(32 * 4);
    let dn_out_buf = mk_rw(DN_OUT_DIM * 4);
    let q_full_buf = mk_rw(4096 * 4);
    let k_in_buf = mk_rw(512 * 4);
    let v_in_buf = mk_rw(512 * 4);
    let attn_out_buf = mk_rw(ATTN_OUT_DIM * 4);
    let ffn_g_buf = mk_rw(D_FFN * 4);
    let ffn_u_buf = mk_rw(D_FFN * 4);
    let ffn_h_buf = mk_rw(D_FFN * 4);
    let logits_buf = mk_rw(VOCAB_SIZE * 4);
    let best_idx_buf = mk_rw(4);
    let staging_idx = device.create_buffer(&wgpu::BufferDescriptor {
        label: None,
        size: 4,
        usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
        mapped_at_creation: false,
    });

    let aux_d_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: bytemuck::bytes_of(&AuxUniform { n: D_MODEL as u32, pos: 0, scale: 1.0, eps: RMS_EPS }),
        usage: wgpu::BufferUsages::UNIFORM,
    });
    let aux_ffn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: bytemuck::bytes_of(&AuxUniform { n: D_FFN as u32, pos: 0, scale: 1.0, eps: RMS_EPS }),
        usage: wgpu::BufferUsages::UNIFORM,
    });
    let aux_vocab_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: bytemuck::bytes_of(&AuxUniform { n: VOCAB_SIZE as u32, pos: 0, scale: 1.0, eps: RMS_EPS }),
        usage: wgpu::BufferUsages::UNIFORM,
    });
    let aux_step_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: bytemuck::bytes_of(&AuxUniform { n: 0, pos: 0, scale: 1.0, eps: RMS_EPS }),
        usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
    });

    let mv_layout = mv_pipe.get_bind_group_layout(0);
    let rms_layout = rms_pipe.get_bind_group_layout(0);
    let swiglu_layout = swiglu_pipe.get_bind_group_layout(0);
    let add_layout = add_pipe.get_bind_group_layout(0);
    let dn_layout = dn_pipe.get_bind_group_layout(0);
    let gqa_layout = gqa_pipe.get_bind_group_layout(0);
    let argmax_layout = argmax_pipe.get_bind_group_layout(0);

    let add_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &add_layout,
        entries: &[
            wgpu::BindGroupEntry { binding: 0, resource: x_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 1, resource: delta_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 2, resource: aux_d_buf.as_entire_binding() },
        ],
    });
    let swiglu_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &swiglu_layout,
        entries: &[
            wgpu::BindGroupEntry { binding: 0, resource: ffn_g_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 1, resource: ffn_u_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 2, resource: ffn_h_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 3, resource: aux_ffn_buf.as_entire_binding() },
        ],
    });
    let argmax_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &argmax_layout,
        entries: &[
            wgpu::BindGroupEntry { binding: 0, resource: logits_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 1, resource: best_idx_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 2, resource: aux_vocab_buf.as_entire_binding() },
        ],
    });

    enum GpuBlock {
        DeltaNet {
            rms_attn_bg: wgpu::BindGroup,
            qkv_bg: wgpu::BindGroup,
            qkv_rows: u32,
            gate_bg: wgpu::BindGroup,
            gate_rows: u32,
            alpha_bg: wgpu::BindGroup,
            alpha_rows: u32,
            beta_bg: wgpu::BindGroup,
            beta_rows: u32,
            dn_bg: wgpu::BindGroup,
            ssm_out_bg: wgpu::BindGroup,
            ssm_out_rows: u32,
            rms_post_bg: wgpu::BindGroup,
            fg_bg: wgpu::BindGroup,
            fu_bg: wgpu::BindGroup,
            fd_bg: wgpu::BindGroup,
        },
        Attention {
            rms_attn_bg: wgpu::BindGroup,
            q_bg: wgpu::BindGroup,
            q_rows: u32,
            k_bg: wgpu::BindGroup,
            k_rows: u32,
            v_bg: wgpu::BindGroup,
            v_rows: u32,
            gqa_bg: wgpu::BindGroup,
            out_bg: wgpu::BindGroup,
            out_rows: u32,
            rms_post_bg: wgpu::BindGroup,
            fg_bg: wgpu::BindGroup,
            fu_bg: wgpu::BindGroup,
            fd_bg: wgpu::BindGroup,
        },
    }

    let mut gpu_blocks = Vec::with_capacity(N_BLOCKS);
    let mut keep_mats = Vec::new();
    let mut keep_bufs = Vec::new();

    for blk in &model.blocks {
        match blk {
            BlockWeights::DeltaNet {
                attn_norm,
                attn_qkv,
                attn_gate,
                ssm_alpha,
                ssm_beta,
                ssm_norm,
                ssm_out,
                post_norm,
                ffn_gate,
                ffn_up,
                ffn_down,
            } => {
                let an_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(attn_norm),
                    usage: wgpu::BufferUsages::STORAGE,
                });
                let pn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(post_norm),
                    usage: wgpu::BufferUsages::STORAGE,
                });
                let sn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(ssm_norm),
                    usage: wgpu::BufferUsages::STORAGE,
                });
                let state_buf = mk_rw(DN_HEADS * DN_HEAD_DIM * DN_HEAD_DIM * 4);
                let rms_attn_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: None,
                    layout: &rms_layout,
                    entries: &[
                        wgpu::BindGroupEntry { binding: 0, resource: x_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 1, resource: an_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 2, resource: x_norm_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 3, resource: aux_d_buf.as_entire_binding() },
                    ],
                });
                let rms_post_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: None,
                    layout: &rms_layout,
                    entries: &[
                        wgpu::BindGroupEntry { binding: 0, resource: x_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 1, resource: pn_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 2, resource: x_norm_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 3, resource: aux_d_buf.as_entire_binding() },
                    ],
                });
                let dn_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: None,
                    layout: &dn_layout,
                    entries: &[
                        wgpu::BindGroupEntry { binding: 0, resource: qkv_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 1, resource: gate_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 2, resource: alpha_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 3, resource: beta_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 4, resource: sn_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 5, resource: state_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 6, resource: dn_out_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 7, resource: aux_step_buf.as_entire_binding() },
                    ],
                });
                let m_qkv = GpuMat::upload(&device, attn_qkv);
                let m_gate = GpuMat::upload(&device, attn_gate);
                let m_alpha = GpuMat::upload(&device, ssm_alpha);
                let m_beta = GpuMat::upload(&device, ssm_beta);
                let m_out = GpuMat::upload(&device, ssm_out);
                let m_fg = GpuMat::upload(&device, ffn_gate);
                let m_fu = GpuMat::upload(&device, ffn_up);
                let m_fd = GpuMat::upload(&device, ffn_down);

                gpu_blocks.push(GpuBlock::DeltaNet {
                    rms_attn_bg,
                    qkv_bg: m_qkv.bind_group(&device, &mv_layout, &x_norm_buf, &qkv_buf),
                    qkv_rows: m_qkv.rows,
                    gate_bg: m_gate.bind_group(&device, &mv_layout, &x_norm_buf, &gate_buf),
                    gate_rows: m_gate.rows,
                    alpha_bg: m_alpha.bind_group(&device, &mv_layout, &x_norm_buf, &alpha_buf),
                    alpha_rows: m_alpha.rows,
                    beta_bg: m_beta.bind_group(&device, &mv_layout, &x_norm_buf, &beta_buf),
                    beta_rows: m_beta.rows,
                    dn_bg,
                    ssm_out_bg: m_out.bind_group(&device, &mv_layout, &dn_out_buf, &delta_buf),
                    ssm_out_rows: m_out.rows,
                    rms_post_bg,
                    fg_bg: m_fg.bind_group(&device, &mv_layout, &x_norm_buf, &ffn_g_buf),
                    fu_bg: m_fu.bind_group(&device, &mv_layout, &x_norm_buf, &ffn_u_buf),
                    fd_bg: m_fd.bind_group(&device, &mv_layout, &ffn_h_buf, &delta_buf),
                });
                keep_mats.extend([m_qkv, m_gate, m_alpha, m_beta, m_out, m_fg, m_fu, m_fd]);
                keep_bufs.extend([an_buf, pn_buf, sn_buf, state_buf]);
            }
            BlockWeights::Attention {
                attn_norm,
                attn_q,
                attn_k,
                attn_v,
                q_norm,
                k_norm,
                attn_out,
                post_norm,
                ffn_gate,
                ffn_up,
                ffn_down,
            } => {
                let an_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(attn_norm),
                    usage: wgpu::BufferUsages::STORAGE,
                });
                let pn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(post_norm),
                    usage: wgpu::BufferUsages::STORAGE,
                });
                let qn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(q_norm),
                    usage: wgpu::BufferUsages::STORAGE,
                });
                let kn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(k_norm),
                    usage: wgpu::BufferUsages::STORAGE,
                });
                let kc_buf = mk_rw(MAX_SEQ * ATTN_KV_HEADS * ATTN_HEAD_DIM * 4);
                let vc_buf = mk_rw(MAX_SEQ * ATTN_KV_HEADS * ATTN_HEAD_DIM * 4);
                let rms_attn_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: None,
                    layout: &rms_layout,
                    entries: &[
                        wgpu::BindGroupEntry { binding: 0, resource: x_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 1, resource: an_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 2, resource: x_norm_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 3, resource: aux_d_buf.as_entire_binding() },
                    ],
                });
                let rms_post_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: None,
                    layout: &rms_layout,
                    entries: &[
                        wgpu::BindGroupEntry { binding: 0, resource: x_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 1, resource: pn_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 2, resource: x_norm_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 3, resource: aux_d_buf.as_entire_binding() },
                    ],
                });
                let gqa_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: None,
                    layout: &gqa_layout,
                    entries: &[
                        wgpu::BindGroupEntry { binding: 0, resource: q_full_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 1, resource: k_in_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 2, resource: v_in_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 3, resource: qn_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 4, resource: kn_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 5, resource: kc_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 6, resource: vc_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 7, resource: attn_out_buf.as_entire_binding() },
                        wgpu::BindGroupEntry { binding: 8, resource: aux_step_buf.as_entire_binding() },
                    ],
                });
                let m_q = GpuMat::upload(&device, attn_q);
                let m_k = GpuMat::upload(&device, attn_k);
                let m_v = GpuMat::upload(&device, attn_v);
                let m_out = GpuMat::upload(&device, attn_out);
                let m_fg = GpuMat::upload(&device, ffn_gate);
                let m_fu = GpuMat::upload(&device, ffn_up);
                let m_fd = GpuMat::upload(&device, ffn_down);

                gpu_blocks.push(GpuBlock::Attention {
                    rms_attn_bg,
                    q_bg: m_q.bind_group(&device, &mv_layout, &x_norm_buf, &q_full_buf),
                    q_rows: m_q.rows,
                    k_bg: m_k.bind_group(&device, &mv_layout, &x_norm_buf, &k_in_buf),
                    k_rows: m_k.rows,
                    v_bg: m_v.bind_group(&device, &mv_layout, &x_norm_buf, &v_in_buf),
                    v_rows: m_v.rows,
                    gqa_bg,
                    out_bg: m_out.bind_group(&device, &mv_layout, &attn_out_buf, &delta_buf),
                    out_rows: m_out.rows,
                    rms_post_bg,
                    fg_bg: m_fg.bind_group(&device, &mv_layout, &x_norm_buf, &ffn_g_buf),
                    fu_bg: m_fu.bind_group(&device, &mv_layout, &x_norm_buf, &ffn_u_buf),
                    fd_bg: m_fd.bind_group(&device, &mv_layout, &ffn_h_buf, &delta_buf),
                });
                keep_mats.extend([m_q, m_k, m_v, m_out, m_fg, m_fu, m_fd]);
                keep_bufs.extend([an_buf, pn_buf, qn_buf, kn_buf, kc_buf, vc_buf]);
            }
        }
    }

    let out_norm_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: bytemuck::cast_slice(&model.output_norm),
        usage: wgpu::BufferUsages::STORAGE,
    });
    let rms_final_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &rms_layout,
        entries: &[
            wgpu::BindGroupEntry { binding: 0, resource: x_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 1, resource: out_norm_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 2, resource: x_norm_buf.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 3, resource: aux_d_buf.as_entire_binding() },
        ],
    });
    let m_lm = GpuMat::upload(&device, &model.lm_head);
    let lm_bg = m_lm.bind_group(&device, &mv_layout, &x_norm_buf, &logits_buf);
    let lm_rows = m_lm.rows;

    let run_gpu_token = |tok: u32, pos: usize| -> u32 {
        let tok_slot = (tok as usize) % 512;
        queue.write_buffer(
            &x_buf,
            0,
            bytemuck::cast_slice(&model.embed_table[tok_slot * D_MODEL..(tok_slot + 1) * D_MODEL]),
        );
        queue.write_buffer(
            &aux_step_buf,
            0,
            bytemuck::bytes_of(&AuxUniform { n: 0, pos: pos as u32, scale: 1.0, eps: RMS_EPS }),
        );
        let mut encoder = device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: None });
        {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor {
                label: None,
                timestamp_writes: None,
            });
            for blk in &gpu_blocks {
                match blk {
                    GpuBlock::DeltaNet {
                        rms_attn_bg,
                        qkv_bg,
                        qkv_rows,
                        gate_bg,
                        gate_rows,
                        alpha_bg,
                        alpha_rows,
                        beta_bg,
                        beta_rows,
                        dn_bg,
                        ssm_out_bg,
                        ssm_out_rows,
                        rms_post_bg,
                        fg_bg,
                        fu_bg,
                        fd_bg,
                    } => {
                        pass.set_pipeline(&rms_pipe);
                        pass.set_bind_group(0, rms_attn_bg, &[]);
                        pass.dispatch_workgroups(1, 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, qkv_bg, &[]);
                        pass.dispatch_workgroups(qkv_rows.div_ceil(32), 1, 1);
                        pass.set_bind_group(0, gate_bg, &[]);
                        pass.dispatch_workgroups(gate_rows.div_ceil(32), 1, 1);
                        pass.set_bind_group(0, alpha_bg, &[]);
                        pass.dispatch_workgroups(alpha_rows.div_ceil(32), 1, 1);
                        pass.set_bind_group(0, beta_bg, &[]);
                        pass.dispatch_workgroups(beta_rows.div_ceil(32), 1, 1);

                        pass.set_pipeline(&dn_pipe);
                        pass.set_bind_group(0, dn_bg, &[]);
                        pass.dispatch_workgroups(DN_HEADS as u32, 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, ssm_out_bg, &[]);
                        pass.dispatch_workgroups(ssm_out_rows.div_ceil(32), 1, 1);

                        pass.set_pipeline(&add_pipe);
                        pass.set_bind_group(0, &add_bg, &[]);
                        pass.dispatch_workgroups((D_MODEL as u32).div_ceil(256), 1, 1);

                        pass.set_pipeline(&rms_pipe);
                        pass.set_bind_group(0, rms_post_bg, &[]);
                        pass.dispatch_workgroups(1, 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, fg_bg, &[]);
                        pass.dispatch_workgroups((D_FFN as u32).div_ceil(32), 1, 1);
                        pass.set_bind_group(0, fu_bg, &[]);
                        pass.dispatch_workgroups((D_FFN as u32).div_ceil(32), 1, 1);

                        pass.set_pipeline(&swiglu_pipe);
                        pass.set_bind_group(0, &swiglu_bg, &[]);
                        pass.dispatch_workgroups((D_FFN as u32).div_ceil(256), 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, fd_bg, &[]);
                        pass.dispatch_workgroups((D_MODEL as u32).div_ceil(32), 1, 1);

                        pass.set_pipeline(&add_pipe);
                        pass.set_bind_group(0, &add_bg, &[]);
                        pass.dispatch_workgroups((D_MODEL as u32).div_ceil(256), 1, 1);
                    }
                    GpuBlock::Attention {
                        rms_attn_bg,
                        q_bg,
                        q_rows,
                        k_bg,
                        k_rows,
                        v_bg,
                        v_rows,
                        gqa_bg,
                        out_bg,
                        out_rows,
                        rms_post_bg,
                        fg_bg,
                        fu_bg,
                        fd_bg,
                    } => {
                        pass.set_pipeline(&rms_pipe);
                        pass.set_bind_group(0, rms_attn_bg, &[]);
                        pass.dispatch_workgroups(1, 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, q_bg, &[]);
                        pass.dispatch_workgroups(q_rows.div_ceil(32), 1, 1);
                        pass.set_bind_group(0, k_bg, &[]);
                        pass.dispatch_workgroups(k_rows.div_ceil(32), 1, 1);
                        pass.set_bind_group(0, v_bg, &[]);
                        pass.dispatch_workgroups(v_rows.div_ceil(32), 1, 1);

                        pass.set_pipeline(&gqa_pipe);
                        pass.set_bind_group(0, gqa_bg, &[]);
                        pass.dispatch_workgroups(ATTN_Q_HEADS as u32, 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, out_bg, &[]);
                        pass.dispatch_workgroups(out_rows.div_ceil(32), 1, 1);

                        pass.set_pipeline(&add_pipe);
                        pass.set_bind_group(0, &add_bg, &[]);
                        pass.dispatch_workgroups((D_MODEL as u32).div_ceil(256), 1, 1);

                        pass.set_pipeline(&rms_pipe);
                        pass.set_bind_group(0, rms_post_bg, &[]);
                        pass.dispatch_workgroups(1, 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, fg_bg, &[]);
                        pass.dispatch_workgroups((D_FFN as u32).div_ceil(32), 1, 1);
                        pass.set_bind_group(0, fu_bg, &[]);
                        pass.dispatch_workgroups((D_FFN as u32).div_ceil(32), 1, 1);

                        pass.set_pipeline(&swiglu_pipe);
                        pass.set_bind_group(0, &swiglu_bg, &[]);
                        pass.dispatch_workgroups((D_FFN as u32).div_ceil(256), 1, 1);

                        pass.set_pipeline(&mv_pipe);
                        pass.set_bind_group(0, fd_bg, &[]);
                        pass.dispatch_workgroups((D_MODEL as u32).div_ceil(32), 1, 1);

                        pass.set_pipeline(&add_pipe);
                        pass.set_bind_group(0, &add_bg, &[]);
                        pass.dispatch_workgroups((D_MODEL as u32).div_ceil(256), 1, 1);
                    }
                }
            }

            // Final RMSNorm + 248,320-vocab LM head + argmax
            pass.set_pipeline(&rms_pipe);
            pass.set_bind_group(0, &rms_final_bg, &[]);
            pass.dispatch_workgroups(1, 1, 1);

            pass.set_pipeline(&mv_pipe);
            pass.set_bind_group(0, &lm_bg, &[]);
            pass.dispatch_workgroups(lm_rows.div_ceil(32), 1, 1);

            pass.set_pipeline(&argmax_pipe);
            pass.set_bind_group(0, &argmax_bg, &[]);
            pass.dispatch_workgroups(1, 1, 1);
        }
        encoder.copy_buffer_to_buffer(&best_idx_buf, 0, &staging_idx, 0, 4);
        queue.submit(Some(encoder.finish()));

        let slice = staging_idx.slice(..);
        slice.map_async(wgpu::MapMode::Read, |_| {});
        device.poll(wgpu::Maintain::Wait);
        let mapped = slice.get_mapped_range();
        let next_tok = *bytemuck::from_bytes::<u32>(&mapped);
        drop(mapped);
        staging_idx.unmap();
        next_tok
    };

    // First token (also verifies CPU vs GPU parity from identical zero state)
    let gpu_tok_0 = run_gpu_token(1, 0);
    assert_eq!(
        gpu_tok_0, cpu_tok_0,
        "Full-model CPU vs GPU token-0 mismatch: cpu={cpu_tok_0} gpu={gpu_tok_0}"
    );

    // Timed tg63 autoregressive full-model decode
    let mut gpu_tok = gpu_tok_0;
    let gpu_t0 = Instant::now();
    for pos in 1..MAX_SEQ {
        gpu_tok = run_gpu_token(gpu_tok, pos);
    }
    let gpu_elapsed = gpu_t0.elapsed().as_secs_f64();
    let gpu_tok_s = ((MAX_SEQ - 1) as f64) / gpu_elapsed;

    println!(
        "[wgpu WGSL Full-Model Qwen3.5-0.8B Decode (tg64, {})] tok/s={:.2}, ms/tok={:.2}, tok_0={} (CPU==GPU)",
        info.name,
        gpu_tok_s,
        gpu_elapsed * 1000.0 / ((MAX_SEQ - 1) as f64),
        gpu_tok_0
    );

    drop((keep_mats, keep_bufs, out_norm_buf, m_lm));
}
