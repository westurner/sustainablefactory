//! `wgpu` 3D orbital compute & projection pipeline with headless CPU fallback
//! (mirroring `signals_simultr::wgpu_pipeline::WgpuPluckerPipeline`).

use bytemuck::{Pod, Zeroable};

pub const ORBIT_3D_WGSL: &str = include_str!("shaders/orbit_3d.wgsl");

#[repr(C)]
#[derive(Copy, Clone, Debug, Default, Pod, Zeroable)]
pub struct BodyGpu {
    pub pos_mass: [f32; 4],
    pub vel_pad: [f32; 4],
}

#[repr(C)]
#[derive(Copy, Clone, Debug, Default, Pod, Zeroable)]
struct OrbitParamsGpu {
    dt: f32,
    g_const: f32,
    softening2: f32,
    body_count: u32,
}

pub struct WgpuOrbitPipeline {
    device: Option<wgpu::Device>,
    queue: Option<wgpu::Queue>,
    pipeline: Option<wgpu::ComputePipeline>,
    bind_group_layout: Option<wgpu::BindGroupLayout>,
}

impl WgpuOrbitPipeline {
    pub async fn new_headless() -> Self {
        Self::new_with_fallback(false).await
    }

    pub async fn new_with_fallback(force_cpu_only: bool) -> Self {
        if force_cpu_only {
            return Self {
                device: None,
                queue: None,
                pipeline: None,
                bind_group_layout: None,
            };
        }
        let instance = wgpu::Instance::default();
        let adapter = instance
            .request_adapter(&wgpu::RequestAdapterOptions {
                power_preference: wgpu::PowerPreference::LowPower,
                compatible_surface: None,
                force_fallback_adapter: false,
            })
            .await;
        let Some(adapter) = adapter else {
            return Self {
                device: None,
                queue: None,
                pipeline: None,
                bind_group_layout: None,
            };
        };
        let Ok((device, queue)) = adapter
            .request_device(&wgpu::DeviceDescriptor::default(), None)
            .await
        else {
            return Self {
                device: None,
                queue: None,
                pipeline: None,
                bind_group_layout: None,
            };
        };
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("astrolaber-orbit-3d-wgsl"),
            source: wgpu::ShaderSource::Wgsl(ORBIT_3D_WGSL.into()),
        });
        let bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("orbit-bgl"),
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
                        ty: wgpu::BufferBindingType::Storage { read_only: false },
                        has_dynamic_offset: false,
                        min_binding_size: None,
                    },
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 2,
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
            label: Some("orbit-pl"),
            bind_group_layouts: &[&bgl],
            push_constant_ranges: &[],
        });
        let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: Some("orbit-compute"),
            layout: Some(&pl),
            module: &shader,
            entry_point: Some("main"),
            compilation_options: Default::default(),
            cache: None,
        });
        Self {
            device: Some(device),
            queue: Some(queue),
            pipeline: Some(pipeline),
            bind_group_layout: Some(bgl),
        }
    }

    pub fn is_gpu_active(&self) -> bool {
        self.device.is_some() && self.queue.is_some() && self.pipeline.is_some() && self.bind_group_layout.is_some()
    }

    /// Step N-body 3D positions using the WGSL compute shader + staging readback when a
    /// GPU adapter is active, or deterministic CPU fallback preserving exact symplectic Euler parity.
    pub fn step_batch(&self, bodies: &mut [BodyGpu], dt: f32, g_const: f32, softening: f32) {
        if bodies.is_empty() {
            return;
        }
        let eps2 = (softening * softening).max(1e-8);
        if let (Some(device), Some(queue), Some(pipeline), Some(bgl)) = (
            self.device.as_ref(),
            self.queue.as_ref(),
            self.pipeline.as_ref(),
            self.bind_group_layout.as_ref(),
        ) {
            if self.dispatch_gpu(device, queue, pipeline, bgl, bodies, dt, g_const, eps2) {
                return;
            }
        }
        self.step_batch_cpu(bodies, dt, g_const, eps2);
    }

    #[allow(clippy::too_many_arguments)]
    fn dispatch_gpu(
        &self,
        device: &wgpu::Device,
        queue: &wgpu::Queue,
        pipeline: &wgpu::ComputePipeline,
        bgl: &wgpu::BindGroupLayout,
        bodies: &mut [BodyGpu],
        dt: f32,
        g_const: f32,
        eps2: f32,
    ) -> bool {
        use wgpu::util::DeviceExt;

        let byte_len = std::mem::size_of_val(bodies) as u64;
        let params = OrbitParamsGpu {
            dt,
            g_const,
            softening2: eps2,
            body_count: bodies.len() as u32,
        };
        let in_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some("orbit-bodies-in"),
            contents: bytemuck::cast_slice(bodies),
            usage: wgpu::BufferUsages::STORAGE,
        });
        let out_buf = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("orbit-bodies-out"),
            size: byte_len,
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        });
        let staging_buf = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("orbit-bodies-staging"),
            size: byte_len,
            usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let params_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some("orbit-params"),
            contents: bytemuck::bytes_of(&params),
            usage: wgpu::BufferUsages::UNIFORM,
        });
        let bind_group = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("orbit-bg"),
            layout: bgl,
            entries: &[
                wgpu::BindGroupEntry { binding: 0, resource: in_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 1, resource: out_buf.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 2, resource: params_buf.as_entire_binding() },
            ],
        });

        let mut encoder = device.create_command_encoder(&wgpu::CommandEncoderDescriptor {
            label: Some("orbit-encoder"),
        });
        {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor {
                label: Some("orbit-compute-pass"),
                timestamp_writes: None,
            });
            pass.set_pipeline(pipeline);
            pass.set_bind_group(0, &bind_group, &[]);
            let groups = (bodies.len() as u32).div_ceil(64);
            pass.dispatch_workgroups(groups, 1, 1);
        }
        encoder.copy_buffer_to_buffer(&out_buf, 0, &staging_buf, 0, byte_len);
        queue.submit(Some(encoder.finish()));

        let slice = staging_buf.slice(..);
        let (tx, rx) = std::sync::mpsc::channel();
        slice.map_async(wgpu::MapMode::Read, move |res| {
            let _ = tx.send(res);
        });
        device.poll(wgpu::Maintain::Wait);
        if !matches!(rx.recv(), Ok(Ok(()))) {
            return false;
        }
        {
            let data = slice.get_mapped_range();
            let decoded: &[BodyGpu] = bytemuck::cast_slice(&data);
            if decoded.len() != bodies.len() {
                return false;
            }
            bodies.copy_from_slice(decoded);
        }
        staging_buf.unmap();
        true
    }

    pub fn step_batch_cpu(&self, bodies: &mut [BodyGpu], dt: f32, g_const: f32, eps2: f32) {
        let n = bodies.len();
        let mut next = bodies.to_vec();
        for i in 0..n {
            let mut ax = 0.0f32;
            let mut ay = 0.0f32;
            let mut az = 0.0f32;
            for j in 0..n {
                if i == j {
                    continue;
                }
                let dx = bodies[j].pos_mass[0] - bodies[i].pos_mass[0];
                let dy = bodies[j].pos_mass[1] - bodies[i].pos_mass[1];
                let dz = bodies[j].pos_mass[2] - bodies[i].pos_mass[2];
                let r2 = dx * dx + dy * dy + dz * dz + eps2;
                let inv_r = 1.0 / r2.sqrt();
                let s = g_const * bodies[j].pos_mass[3] * inv_r * inv_r * inv_r;
                ax += dx * s;
                ay += dy * s;
                az += dz * s;
            }
            next[i].vel_pad[0] += ax * dt;
            next[i].vel_pad[1] += ay * dt;
            next[i].vel_pad[2] += az * dt;
            next[i].pos_mass[0] += next[i].vel_pad[0] * dt;
            next[i].pos_mass[1] += next[i].vel_pad[1] * dt;
            next[i].pos_mass[2] += next[i].vel_pad[2] * dt;
        }
        bodies.copy_from_slice(&next);
    }
}
