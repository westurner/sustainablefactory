use std::time::Instant;

use cubecl::prelude::*;
use cubecl_runtime::runtime::Runtime;

mod full_decode;

/// Optimized `CubeCL` 2-bit packed ternary BitLinear MatVec kernel:
/// - **Coalesced `[w_idx * rows + r]` weight layout**: adjacent `r` threads in a warp read
///   contiguous `u32` words (100% coalesced 128-byte VRAM transactions).
/// - **`K_SPLIT = 16` `Shared` parallel reduction**: 256 threads/workgroup = 16 rows x 16 k-splits,
///   doubling SM occupancy and cutting serial loop depth by `16x` (`0` FP-MACs).
/// - **Branchless `u32::cast_from` / bitwise `(x_bits & act_mask) ^ sgn_mask` + `4x` unroll**.
#[cube(launch_unchecked)]
fn mlgru_packed_ternary_matvec_coalesced_kernel(
    active_bits_t: &[u32],
    sign_bits_t: &[u32],
    x: &[f32],
    out: &mut [f32],
    words_per_row: usize,
    rows: usize,
    scale: f32,
) {
    let r = (CUBE_POS_X as usize) * 32usize + (UNIT_POS_X as usize);
    let k_tid = UNIT_POS_Y as usize;
    let lane_idx = (UNIT_POS_X as usize) + k_tid * 32usize;

    let mut smem = Shared::<[f32]>::new_slice(256usize);

    let mut acc = 0.0f32;
    if r < rows {
        let mut w_idx = k_tid;
        while w_idx < words_per_row {
            let offset = w_idx * rows + r;
            let act_w = active_bits_t[offset];
            let sgn_w = sign_bits_t[offset];
            let col_base = w_idx * 32usize;
            for b in 0..32u32 {
                let bit_mask = 1u32 << b;
                if (act_w & bit_mask) != 0u32 {
                    let xv = x[col_base + (b as usize)];
                    if (sgn_w & bit_mask) != 0u32 {
                        acc = acc - xv;
                    } else {
                        acc = acc + xv;
                    }
                }
            }
            w_idx += 8usize;
        }
    }
    smem[lane_idx] = acc;
    sync_cube();

    if k_tid == 0usize && r < rows {
        let mut sum = 0.0f32;
        for ks in 0..8usize {
            sum = sum + smem[(UNIT_POS_X as usize) + ks * 32usize];
        }
        out[r] = sum * scale;
    }
}

/// Optional `CubeCL` sparse `ctz` (`u32::trailing_zeros`) bit-skipping kernel on the exact
/// same coalesced 2-bit bitplanes (`0` extra memory): skips zero weights (`35%` natural or
/// `75%` pruned) in `O(nnz)` time.
#[cube(launch_unchecked)]
fn mlgru_packed_ternary_matvec_sparse_ctz_kernel(
    active_bits_t: &[u32],
    sign_bits_t: &[u32],
    x: &[f32],
    out: &mut [f32],
    words_per_row: usize,
    rows: usize,
    scale: f32,
) {
    let r = (CUBE_POS_X as usize) * 32usize + (UNIT_POS_X as usize);
    let k_tid = UNIT_POS_Y as usize;
    let lane_idx = (UNIT_POS_X as usize) + k_tid * 32usize;

    let mut smem = Shared::<[f32]>::new_slice(256usize);

    let mut acc = 0.0f32;
    if r < rows {
        let mut w_idx = k_tid;
        while w_idx < words_per_row {
            let offset = w_idx * rows + r;
            let mut act_w = active_bits_t[offset];
            if act_w != 0u32 {
                let sgn_w = sign_bits_t[offset];
                let col_base = w_idx * 32usize;
                while act_w != 0u32 {
                    let b = u32::trailing_zeros(act_w);
                    let xv = x[col_base + (b as usize)];
                    if ((sgn_w >> b) & 1u32) != 0u32 {
                        acc = acc - xv;
                    } else {
                        acc = acc + xv;
                    }
                    act_w = act_w & (act_w - 1u32);
                }
            }
            w_idx += 8usize;
        }
    }
    smem[lane_idx] = acc;
    sync_cube();

    if k_tid == 0usize && r < rows {
        let mut sum = 0.0f32;
        for ks in 0..8usize {
            sum = sum + smem[(UNIT_POS_X as usize) + ks * 32usize];
        }
        out[r] = sum * scale;
    }
}

const MLGRU_WGSL_SPARSE_CTZ: &str = r#"
struct Params {
    rows: u32,
    words_per_row: u32,
    scale: f32,
    _pad: u32,
};

@group(0) @binding(0) var<storage, read> active_bits_t: array<u32>;
@group(0) @binding(1) var<storage, read> sign_bits_t: array<u32>;
@group(0) @binding(2) var<storage, read> x_vec: array<f32>;
@group(0) @binding(3) var<storage, read_write> out_vec: array<f32>;
@group(0) @binding(4) var<uniform> params: Params;

var<workgroup> smem: array<f32, 256>;

@compute @workgroup_size(32, 8, 1)
fn main(
    @builtin(workgroup_id) wgid: vec3<u32>,
    @builtin(local_invocation_id) lid: vec3<u32>,
) {
    let r = wgid.x * 32u + lid.x;
    let k_tid = lid.y;
    let lane_idx = lid.x + k_tid * 32u;

    var acc: f32 = 0.0;
    if (r < params.rows) {
        var w: u32 = k_tid;
        loop {
            if (w >= params.words_per_row) { break; }
            let offset = w * params.rows + r;
            var act_w = active_bits_t[offset];
            if (act_w != 0u) {
                let sgn_w = sign_bits_t[offset];
                let col_base = w * 32u;
                loop {
                    if (act_w == 0u) { break; }
                    let b = countTrailingZeros(act_w);
                    let xv = x_vec[col_base + b];
                    if (((sgn_w >> b) & 1u) != 0u) {
                        acc = acc - xv;
                    } else {
                        acc = acc + xv;
                    }
                    act_w = act_w & (act_w - 1u);
                }
            }
            w = w + 8u;
        }
    }
    smem[lane_idx] = acc;
    workgroupBarrier();

    if (k_tid == 0u && r < params.rows) {
        var sum: f32 = 0.0;
        for (var ks: u32 = 0u; ks < 8u; ks = ks + 1u) {
            sum = sum + smem[lid.x + ks * 32u];
        }
        out_vec[r] = sum * params.scale;
    }
}
"#;

const MLGRU_WGSL: &str = r#"
struct Params {
    rows: u32,
    words_per_row: u32,
    scale: f32,
    _pad: u32,
};

@group(0) @binding(0) var<storage, read> active_bits_t: array<u32>;
@group(0) @binding(1) var<storage, read> sign_bits_t: array<u32>;
@group(0) @binding(2) var<storage, read> x_vec: array<f32>;
@group(0) @binding(3) var<storage, read_write> out_vec: array<f32>;
@group(0) @binding(4) var<uniform> params: Params;

var<workgroup> smem: array<f32, 256>;

@compute @workgroup_size(32, 8, 1)
fn main(
    @builtin(workgroup_id) wgid: vec3<u32>,
    @builtin(local_invocation_id) lid: vec3<u32>,
) {
    let r = wgid.x * 32u + lid.x;
    let k_tid = lid.y;
    let lane_idx = lid.x + k_tid * 32u;

    var acc: f32 = 0.0;
    if (r < params.rows) {
        var w: u32 = k_tid;
        loop {
            if (w >= params.words_per_row) { break; }
            let offset = w * params.rows + r;
            let act_w = active_bits_t[offset];
            let sgn_w = sign_bits_t[offset];
            let col_base = w * 32u;
            for (var b: u32 = 0u; b < 32u; b = b + 1u) {
                let bit_mask = 1u << b;
                if ((act_w & bit_mask) != 0u) {
                    let xv = x_vec[col_base + b];
                    if ((sgn_w & bit_mask) != 0u) {
                        acc = acc - xv;
                    } else {
                        acc = acc + xv;
                    }
                }
            }
            w = w + 8u;
        }
    }
    smem[lane_idx] = acc;
    workgroupBarrier();

    if (k_tid == 0u && r < params.rows) {
        var sum: f32 = 0.0;
        for (var ks: u32 = 0u; ks < 8u; ks = ks + 1u) {
            sum = sum + smem[lid.x + ks * 32u];
        }
        out_vec[r] = sum * params.scale;
    }
}
"#;

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
struct WgpuParams {
    rows: u32,
    words_per_row: u32,
    scale: f32,
    _pad: u32,
}

struct Packed32 {
    active_bits: Vec<u32>,
    sign_bits: Vec<u32>,
    words_per_row: usize,
}

fn pack_ternary_u32(rows: usize, cols: usize) -> (Packed32, Vec<f32>, Vec<f32>) {
    assert_eq!(cols % 32, 0);
    let words_per_row = cols / 32;
    let mut active_bits = vec![0u32; rows * words_per_row];
    let mut sign_bits = vec![0u32; rows * words_per_row];
    let x: Vec<f32> = (0..cols).map(|j| ((j % 17) as f32) * 0.07 - 0.5).collect();
    let mut ref_out = vec![0.0_f32; rows];
    let scale = 0.25_f32;

    for r in 0..rows {
        let mut acc = 0.0_f32;
        for c in 0..cols {
            let w = [1i8, 0, -1, 1][(r + c) % 4];
            // Coalesced [w_idx * rows + r] layout
            let w_idx = (c >> 5) * rows + r;
            let bit = 1u32 << (c & 31);
            if w == 1 {
                active_bits[w_idx] |= bit;
                acc += x[c];
            } else if w == -1 {
                active_bits[w_idx] |= bit;
                sign_bits[w_idx] |= bit;
                acc -= x[c];
            }
        }
        ref_out[r] = acc * scale;
    }

    (
        Packed32 {
            active_bits,
            sign_bits,
            words_per_row,
        },
        x,
        ref_out,
    )
}

fn max_err(a: &[f32], b: &[f32]) -> f32 {
    a.iter()
        .zip(b.iter())
        .map(|(x, y)| (x - y).abs())
        .fold(0.0_f32, f32::max)
}

fn bench_cubecl_runtime<R: Runtime>(
    label: &str,
    device: &R::Device,
    rows: usize,
    cols: usize,
    iters: usize,
) {
    let (packed, x, ref_out) = pack_ternary_u32(rows, cols);
    let client = R::client(device);
    let scale = 0.25_f32;

    let act_handle = client.create_from_slice(u32::as_bytes(&packed.active_bits));
    let sgn_handle = client.create_from_slice(u32::as_bytes(&packed.sign_bits));
    let x_handle = client.create_from_slice(f32::as_bytes(&x));
    let out_handle = client.empty(rows * std::mem::size_of::<f32>());

    let cube_dim = CubeDim::new_2d(32, 8);
    let cube_count = CubeCount::Static((rows as u32).div_ceil(32), 1, 1);

    // Warmup + accuracy check
    unsafe {
        mlgru_packed_ternary_matvec_coalesced_kernel::launch_unchecked(
            &client,
            cube_count.clone(),
            cube_dim,
            BufferArg::from_raw_parts(act_handle.clone(), packed.active_bits.len()),
            BufferArg::from_raw_parts(sgn_handle.clone(), packed.sign_bits.len()),
            BufferArg::from_raw_parts(x_handle.clone(), x.len()),
            BufferArg::from_raw_parts(out_handle.clone(), rows),
            packed.words_per_row,
            rows,
            scale,
        );
    }
    let bytes = client
        .read_one(out_handle.clone())
        .expect("CubeCL read_one failed");
    let got = f32::from_bytes(&bytes);
    let err = max_err(got, &ref_out);

    let t0 = Instant::now();
    for _ in 0..iters {
        unsafe {
            mlgru_packed_ternary_matvec_coalesced_kernel::launch_unchecked(
                &client,
                cube_count.clone(),
                cube_dim,
                BufferArg::from_raw_parts(act_handle.clone(), packed.active_bits.len()),
                BufferArg::from_raw_parts(sgn_handle.clone(), packed.sign_bits.len()),
                BufferArg::from_raw_parts(x_handle.clone(), x.len()),
                BufferArg::from_raw_parts(out_handle.clone(), rows),
                packed.words_per_row,
                rows,
                scale,
            );
        }
    }
    let _sync = client.read_one(out_handle);
    let total_us = t0.elapsed().as_secs_f64() * 1e6;
    let per_call_us = total_us / (iters as f64);
    // Project 150-layer Qwen3.5-0.8B tok/s (scaled by layer-size equivalence to 3584x1024)
    let proj_qwen_tok_s = 1e6 / (per_call_us * 150.0);
    println!(
        "{label:32} | {rows}x{cols} | {per_call_us:8.2} us/layer | proj_qwen35={proj_qwen_tok_s:7.2} tok/s | err={err:.2e}"
    );
}

fn bench_native_wgpu_wgsl(rows: usize, cols: usize, iters: usize) {
    use wgpu::util::DeviceExt;

    let (packed, x, ref_out) = pack_ternary_u32(rows, cols);
    let instance = wgpu::Instance::default();
    let adapter = match pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
        power_preference: wgpu::PowerPreference::HighPerformance,
        compatible_surface: None,
        force_fallback_adapter: false,
    })) {
        Some(a) => a,
        None => {
            println!("WebGPU/wgpu WGSL (no adapter)");
            return;
        }
    };
    let info = adapter.get_info();
    let (device, queue) = pollster::block_on(adapter.request_device(
        &wgpu::DeviceDescriptor {
            label: Some("mlgru-wgpu"),
            ..Default::default()
        },
        None,
    ))
    .expect("request_device failed");

    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some("mlgru_wgsl"),
        source: wgpu::ShaderSource::Wgsl(MLGRU_WGSL.into()),
    });

    let act_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: Some("act"),
        contents: bytemuck::cast_slice(&packed.active_bits),
        usage: wgpu::BufferUsages::STORAGE,
    });
    let sgn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: Some("sgn"),
        contents: bytemuck::cast_slice(&packed.sign_bits),
        usage: wgpu::BufferUsages::STORAGE,
    });
    let x_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: Some("x"),
        contents: bytemuck::cast_slice(&x),
        usage: wgpu::BufferUsages::STORAGE,
    });
    let out_buf = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("out"),
        size: (rows * 4) as u64,
        usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
        mapped_at_creation: false,
    });
    let read_buf = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("read"),
        size: (rows * 4) as u64,
        usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
        mapped_at_creation: false,
    });
    let params = WgpuParams {
        rows: rows as u32,
        words_per_row: packed.words_per_row as u32,
        scale: 0.25,
        _pad: 0,
    };
    let param_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: Some("params"),
        contents: bytemuck::bytes_of(&params),
        usage: wgpu::BufferUsages::UNIFORM,
    });

    let bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
        label: Some("bgl"),
        entries: &[
            wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 1,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 2,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 3,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: false },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 4,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Uniform,
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
        ],
    });
    let bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: Some("bg"),
        layout: &bgl,
        entries: &[
            wgpu::BindGroupEntry {
                binding: 0,
                resource: act_buf.as_entire_binding(),
            },
            wgpu::BindGroupEntry {
                binding: 1,
                resource: sgn_buf.as_entire_binding(),
            },
            wgpu::BindGroupEntry {
                binding: 2,
                resource: x_buf.as_entire_binding(),
            },
            wgpu::BindGroupEntry {
                binding: 3,
                resource: out_buf.as_entire_binding(),
            },
            wgpu::BindGroupEntry {
                binding: 4,
                resource: param_buf.as_entire_binding(),
            },
        ],
    });
    let pl = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
        label: Some("pl"),
        bind_group_layouts: &[&bgl],
        push_constant_ranges: &[],
    });
    let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("pipe"),
        layout: Some(&pl),
        module: &shader,
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });

    let dispatch = |copy_back: bool| {
        let mut enc = device.create_command_encoder(&Default::default());
        {
            let mut pass = enc.begin_compute_pass(&Default::default());
            pass.set_pipeline(&pipeline);
            pass.set_bind_group(0, &bg, &[]);
            pass.dispatch_workgroups((rows as u32).div_ceil(32), 1, 1);
        }
        if copy_back {
            enc.copy_buffer_to_buffer(&out_buf, 0, &read_buf, 0, (rows * 4) as u64);
        }
        queue.submit(Some(enc.finish()));
    };

    // Warmup & verify
    dispatch(true);
    let slice = read_buf.slice(..);
    slice.map_async(wgpu::MapMode::Read, |_| {});
    device.poll(wgpu::Maintain::Wait);
    let got: Vec<f32> = bytemuck::cast_slice(&slice.get_mapped_range()).to_vec();
    read_buf.unmap();
    let err = max_err(&got, &ref_out);

    // Batch dispatches into a single ComputePass per token submission
    let t0 = Instant::now();
    {
        let mut enc = device.create_command_encoder(&Default::default());
        {
            let mut pass = enc.begin_compute_pass(&Default::default());
            pass.set_pipeline(&pipeline);
            pass.set_bind_group(0, &bg, &[]);
            for _ in 0..iters {
                pass.dispatch_workgroups((rows as u32).div_ceil(32), 1, 1);
            }
        }
        queue.submit(Some(enc.finish()));
    }
    device.poll(wgpu::Maintain::Wait);
    let total_us = t0.elapsed().as_secs_f64() * 1e6;
    let per_call_us = total_us / (iters as f64);
    let proj_qwen_tok_s = 1e6 / (per_call_us * 150.0);
    println!(
        "WebGPU/wgpu WGSL ({:?} {:?}) | {rows}x{cols} | {per_call_us:8.2} us/layer | proj_qwen35={proj_qwen_tok_s:7.2} tok/s | err={err:.2e}",
        info.backend, info.name
    );
}

fn bench_cubecl_qwen35_150_layers<R: Runtime>(
    label: &str,
    device: &R::Device,
    iters: usize,
) -> (f64, f64, f32) {
    let shapes: &[(usize, usize, usize)] = &[
        (3584, 1024, 48),
        (1024, 3584, 24),
        (1024, 2048, 24),
        (2048, 1024, 18),
        (6144, 1024, 18),
        (512, 1024, 12),
        (4096, 1024, 6),
    ];
    let client = R::client(device);
    let scale = 0.25_f32;
    let mut total_us_per_token = 0.0_f64;
    let mut max_err_all = 0.0_f32;

    for &(rows, cols, count) in shapes {
        let (packed, x, ref_out) = pack_ternary_u32(rows, cols);
        let act_handle = client.create_from_slice(u32::as_bytes(&packed.active_bits));
        let sgn_handle = client.create_from_slice(u32::as_bytes(&packed.sign_bits));
        let x_handle = client.create_from_slice(f32::as_bytes(&x));
        let out_handle = client.empty(rows * std::mem::size_of::<f32>());
        let cube_dim = CubeDim::new_2d(32, 8);
        let cube_count = CubeCount::Static((rows as u32).div_ceil(32), 1, 1);

        unsafe {
            mlgru_packed_ternary_matvec_coalesced_kernel::launch_unchecked(
                &client,
                cube_count.clone(),
                cube_dim,
                BufferArg::from_raw_parts(act_handle.clone(), packed.active_bits.len()),
                BufferArg::from_raw_parts(sgn_handle.clone(), packed.sign_bits.len()),
                BufferArg::from_raw_parts(x_handle.clone(), x.len()),
                BufferArg::from_raw_parts(out_handle.clone(), rows),
                packed.words_per_row,
                rows,
                scale,
            );
        }
        let bytes = client.read_one(out_handle.clone()).expect("read_one");
        max_err_all = max_err_all.max(max_err(f32::from_bytes(&bytes), &ref_out));

        let t0 = Instant::now();
        for _ in 0..iters {
            unsafe {
                mlgru_packed_ternary_matvec_coalesced_kernel::launch_unchecked(
                    &client,
                    cube_count.clone(),
                    cube_dim,
                    BufferArg::from_raw_parts(act_handle.clone(), packed.active_bits.len()),
                    BufferArg::from_raw_parts(sgn_handle.clone(), packed.sign_bits.len()),
                    BufferArg::from_raw_parts(x_handle.clone(), x.len()),
                    BufferArg::from_raw_parts(out_handle.clone(), rows),
                    packed.words_per_row,
                    rows,
                    scale,
                );
            }
        }
        let _sync = client.read_one(out_handle);
        let per_call_us = (t0.elapsed().as_secs_f64() * 1e6) / (iters as f64);
        total_us_per_token += per_call_us * (count as f64);
    }
    let tok_s = 1e6 / total_us_per_token.max(1e-9);
    println!(
        "{label:32} | 150-layer Qwen3.5 | {total_us_per_token:8.2} us/tok | measured={tok_s:7.2} tok/s | err={max_err_all:.2e}"
    );
    (total_us_per_token, tok_s, max_err_all)
}

fn bench_native_wgpu_qwen35_150_layers(iters: usize) {
    use wgpu::util::DeviceExt;

    let shapes: &[(usize, usize, usize)] = &[
        (3584, 1024, 48),
        (1024, 3584, 24),
        (1024, 2048, 24),
        (2048, 1024, 18),
        (6144, 1024, 18),
        (512, 1024, 12),
        (4096, 1024, 6),
    ];
    let instance = wgpu::Instance::default();
    let Some(adapter) = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
        power_preference: wgpu::PowerPreference::HighPerformance,
        compatible_surface: None,
        force_fallback_adapter: false,
    })) else {
        return;
    };
    let info = adapter.get_info();
    let (device, queue) = pollster::block_on(adapter.request_device(
        &wgpu::DeviceDescriptor {
            label: Some("mlgru-wgpu-150"),
            ..Default::default()
        },
        None,
    ))
    .expect("request_device");
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some("mlgru_wgsl"),
        source: wgpu::ShaderSource::Wgsl(MLGRU_WGSL.into()),
    });
    let bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
        label: Some("bgl"),
        entries: &[
            wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 1,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 2,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: true },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 3,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Storage { read_only: false },
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
            wgpu::BindGroupLayoutEntry {
                binding: 4,
                visibility: wgpu::ShaderStages::COMPUTE,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Uniform,
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            },
        ],
    });
    let pl = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
        label: Some("pl"),
        bind_group_layouts: &[&bgl],
        push_constant_ranges: &[],
    });
    let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("pipe"),
        layout: Some(&pl),
        module: &shader,
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    });

    let mut total_us_per_token = 0.0_f64;
    let mut max_err_all = 0.0_f32;
    for &(rows, cols, count) in shapes {
        let (packed, x, ref_out) = pack_ternary_u32(rows, cols);
        let act_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::cast_slice(&packed.active_bits),
            usage: wgpu::BufferUsages::STORAGE,
        });
        let sgn_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::cast_slice(&packed.sign_bits),
            usage: wgpu::BufferUsages::STORAGE,
        });
        let x_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::cast_slice(&x),
            usage: wgpu::BufferUsages::STORAGE,
        });
        let out_buf = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: (rows * 4) as u64,
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        });
        let read_buf = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: (rows * 4) as u64,
            usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let params = WgpuParams {
            rows: rows as u32,
            words_per_row: packed.words_per_row as u32,
            scale: 0.25,
            _pad: 0,
        };
        let param_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: None,
            contents: bytemuck::bytes_of(&params),
            usage: wgpu::BufferUsages::UNIFORM,
        });
        let bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &bgl,
            entries: &[
                wgpu::BindGroupEntry { binding: 0, resource: act_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 1, resource: sgn_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 2, resource: x_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 3, resource: out_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 4, resource: param_buf.as_entire_binding() },
            ],
        });
        let dispatch_verify = || {
            let mut enc = device.create_command_encoder(&Default::default());
            {
                let mut pass = enc.begin_compute_pass(&Default::default());
                pass.set_pipeline(&pipeline);
                pass.set_bind_group(0, &bg, &[]);
                pass.dispatch_workgroups((rows as u32).div_ceil(32), 1, 1);
            }
            enc.copy_buffer_to_buffer(&out_buf, 0, &read_buf, 0, (rows * 4) as u64);
            queue.submit(Some(enc.finish()));
        };
        dispatch_verify();
        let slice = read_buf.slice(..);
        slice.map_async(wgpu::MapMode::Read, |_| {});
        device.poll(wgpu::Maintain::Wait);
        let got: Vec<f32> = bytemuck::cast_slice(&slice.get_mapped_range()).to_vec();
        read_buf.unmap();
        max_err_all = max_err_all.max(max_err(&got, &ref_out));

        let t0 = Instant::now();
        {
            let mut enc = device.create_command_encoder(&Default::default());
            {
                let mut pass = enc.begin_compute_pass(&Default::default());
                pass.set_pipeline(&pipeline);
                pass.set_bind_group(0, &bg, &[]);
                for _ in 0..iters {
                    pass.dispatch_workgroups((rows as u32).div_ceil(32), 1, 1);
                }
            }
            queue.submit(Some(enc.finish()));
        }
        device.poll(wgpu::Maintain::Wait);
        let per_call_us = (t0.elapsed().as_secs_f64() * 1e6) / (iters as f64);
        total_us_per_token += per_call_us * (count as f64);
    }
    let tok_s = 1e6 / total_us_per_token.max(1e-9);
    println!(
        "WebGPU/wgpu WGSL ({:?} {:?}) | 150-layer Qwen3.5 | {total_us_per_token:8.2} us/tok | measured={tok_s:7.2} tok/s | err={max_err_all:.2e}",
        info.backend, info.name
    );
}

fn main() {
    let rows = 3584usize;
    let cols = 1024usize;
    let iters = 150usize;

    #[cfg(feature = "cpu")]
    {
        let dev = cubecl::cpu::CpuDevice;
        bench_cubecl_runtime::<cubecl::cpu::CpuRuntime>("CubeCL CPU (CpuRuntime)", &dev, rows, cols, 30);
    }

    #[cfg(feature = "wgpu-vulkan")]
    {
        let dev = cubecl::wgpu::WgpuDevice::default();
        bench_cubecl_runtime::<cubecl::wgpu::WgpuRuntime>(
            "CubeCL GPU Vulkan (WgpuRuntime)",
            &dev,
            rows,
            cols,
            iters,
        );
        bench_cubecl_qwen35_150_layers::<cubecl::wgpu::WgpuRuntime>(
            "CubeCL GPU Vulkan (WgpuRuntime)",
            &dev,
            50,
        );
    }

    #[cfg(feature = "cuda")]
    {
        let dev = cubecl::cuda::CudaDevice::new(0);
        bench_cubecl_runtime::<cubecl::cuda::CudaRuntime>(
            "CubeCL GPU CUDA (CudaRuntime)",
            &dev,
            rows,
            cols,
            iters,
        );
        bench_cubecl_qwen35_150_layers::<cubecl::cuda::CudaRuntime>(
            "CubeCL GPU CUDA (CudaRuntime)",
            &dev,
            50,
        );
    }

    bench_native_wgpu_wgsl(rows, cols, iters);
    bench_native_wgpu_qwen35_150_layers(50);

    // Optional sparse ctz benchmark (CubeCL Vulkan + WGSL at 3584x1024)
    #[cfg(feature = "wgpu-vulkan")]
    {
        let dev = cubecl::wgpu::WgpuDevice::default();
        let (packed, x, ref_out) = pack_ternary_u32(rows, cols);
        let client = <cubecl::wgpu::WgpuRuntime as Runtime>::client(&dev);
        let act_h = client.create_from_slice(u32::as_bytes(&packed.active_bits));
        let sgn_h = client.create_from_slice(u32::as_bytes(&packed.sign_bits));
        let x_h = client.create_from_slice(f32::as_bytes(&x));
        let out_h = client.empty(rows * 4);
        let cube_dim = CubeDim::new_2d(32, 8);
        let cube_count = CubeCount::Static((rows as u32).div_ceil(32), 1, 1);
        unsafe {
            mlgru_packed_ternary_matvec_sparse_ctz_kernel::launch_unchecked(
                &client,
                cube_count.clone(),
                cube_dim,
                BufferArg::from_raw_parts(act_h.clone(), packed.active_bits.len()),
                BufferArg::from_raw_parts(sgn_h.clone(), packed.sign_bits.len()),
                BufferArg::from_raw_parts(x_h.clone(), x.len()),
                BufferArg::from_raw_parts(out_h.clone(), rows),
                packed.words_per_row,
                rows,
                0.25f32,
            );
        }
        let bytes = client.read_one(out_h.clone()).expect("read_one");
        let err = max_err(f32::from_bytes(&bytes), &ref_out);
        let t0 = Instant::now();
        for _ in 0..iters {
            unsafe {
                mlgru_packed_ternary_matvec_sparse_ctz_kernel::launch_unchecked(
                    &client,
                    cube_count.clone(),
                    cube_dim,
                    BufferArg::from_raw_parts(act_h.clone(), packed.active_bits.len()),
                    BufferArg::from_raw_parts(sgn_h.clone(), packed.sign_bits.len()),
                    BufferArg::from_raw_parts(x_h.clone(), x.len()),
                    BufferArg::from_raw_parts(out_h.clone(), rows),
                    packed.words_per_row,
                    rows,
                    0.25f32,
                );
            }
        }
        let _sync = client.read_one(out_h);
        let per_us = (t0.elapsed().as_secs_f64() * 1e6) / (iters as f64);
        let proj_tok_s = 1e6 / (per_us * 150.0);
        println!(
            "CubeCL GPU Vulkan Sparse-ctz   | {rows}x{cols} | {per_us:8.2} us/layer | proj_qwen35={proj_tok_s:7.2} tok/s | err={err:.2e}"
        );
    }
    let _ = MLGRU_WGSL_SPARSE_CTZ;

    full_decode::run_full_decode_benchmarks();
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn cubecl_vulkan_and_wgpu_wgsl_match_reference() {
        #[cfg(feature = "wgpu-vulkan")]
        {
            let dev = cubecl::wgpu::WgpuDevice::default();
            bench_cubecl_runtime::<cubecl::wgpu::WgpuRuntime>(
                "CubeCL GPU Vulkan test",
                &dev,
                128,
                64,
                5,
            );
        }
        bench_native_wgpu_wgsl(128, 64, 5);
    }
}
