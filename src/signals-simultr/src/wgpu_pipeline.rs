use bytemuck::{Pod, Zeroable};
use signals_numerical_adapter::atsc::bench::{project_q4, Plucker6};

pub const GRASSMANN_SIMULTR_WGSL: &str = include_str!("shaders/grassmann_simultr.wgsl");

#[repr(C)]
#[derive(Copy, Clone, Debug, Default, Pod, Zeroable)]
pub struct Plucker6Gpu {
    pub p12: [f32; 2],
    pub p13: [f32; 2],
    pub p14: [f32; 2],
    pub p23: [f32; 2],
    pub p24: [f32; 2],
    pub p34: [f32; 2],
}

pub struct WgpuPluckerPipeline {
    device: Option<wgpu::Device>,
    queue: Option<wgpu::Queue>,
    pipeline: Option<wgpu::ComputePipeline>,
    bind_group_layout: Option<wgpu::BindGroupLayout>,
}

impl WgpuPluckerPipeline {
    /// Initialize a headless `wgpu` compute pipeline if a GPU adapter is present;
    /// otherwise return a CPU-fallback pipeline that still preserves exact Q4 semantics.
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
            label: Some("grassmann_simultr_wgsl"),
            source: wgpu::ShaderSource::Wgsl(GRASSMANN_SIMULTR_WGSL.into()),
        });

        let bind_group_layout =
            device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
                label: Some("plucker_bgl"),
                entries: &[wgpu::BindGroupLayoutEntry {
                    binding: 0,
                    visibility: wgpu::ShaderStages::COMPUTE,
                    ty: wgpu::BindingType::Buffer {
                        ty: wgpu::BufferBindingType::Storage { read_only: false },
                        has_dynamic_offset: false,
                        min_binding_size: None,
                    },
                    count: None,
                }],
            });

        let pipeline_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("plucker_pl"),
            bind_group_layouts: &[&bind_group_layout],
            push_constant_ranges: &[],
        });

        let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: Some("project_q4_pipeline"),
            layout: Some(&pipeline_layout),
            module: &shader,
            entry_point: Some("project_q4_main"),
            compilation_options: wgpu::PipelineCompilationOptions::default(),
            cache: None,
        });

        Self {
            device: Some(device),
            queue: Some(queue),
            pipeline: Some(pipeline),
            bind_group_layout: Some(bind_group_layout),
        }
    }

    pub fn is_gpu_active(&self) -> bool {
        self.device.is_some() && self.pipeline.is_some()
    }

    pub fn project_batch(&self, items: &mut [Plucker6Gpu]) {
        if items.is_empty() {
            return;
        }
        if let (Some(device), Some(queue), Some(pipeline), Some(bgl)) = (
            &self.device,
            &self.queue,
            &self.pipeline,
            &self.bind_group_layout,
        ) {
            use wgpu::util::DeviceExt;
            let size = std::mem::size_of_val(items) as u64;
            let storage = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: Some("plucker_storage"),
                contents: bytemuck::cast_slice(items),
                usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
            });
            let readback = device.create_buffer(&wgpu::BufferDescriptor {
                label: Some("plucker_readback"),
                size,
                usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
                mapped_at_creation: false,
            });
            let bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
                label: Some("plucker_bg"),
                layout: bgl,
                entries: &[wgpu::BindGroupEntry {
                    binding: 0,
                    resource: storage.as_entire_binding(),
                }],
            });
            let mut enc = device.create_command_encoder(&wgpu::CommandEncoderDescriptor::default());
            {
                let mut pass = enc.begin_compute_pass(&wgpu::ComputePassDescriptor::default());
                pass.set_pipeline(pipeline);
                pass.set_bind_group(0, &bg, &[]);
                pass.dispatch_workgroups((items.len() as u32).div_ceil(64), 1, 1);
            }
            enc.copy_buffer_to_buffer(&storage, 0, &readback, 0, size);
            queue.submit(Some(enc.finish()));

            let slice = readback.slice(..);
            let (tx, rx) = std::sync::mpsc::channel();
            slice.map_async(wgpu::MapMode::Read, move |res| {
                let _ = tx.send(res);
            });
            device.poll(wgpu::Maintain::Wait);
            if rx.recv().ok().and_then(|r| r.ok()).is_some() {
                let data = slice.get_mapped_range();
                items.copy_from_slice(bytemuck::cast_slice(&data));
                drop(data);
                readback.unmap();
                return;
            }
        }

        // Deterministic CPU fallback matching `grassmann_tuner.wgsl`
        for item in items.iter_mut() {
            let p = Plucker6 {
                p12: [item.p12[0] as f64, item.p12[1] as f64],
                p13: [item.p13[0] as f64, item.p13[1] as f64],
                p14: [item.p14[0] as f64, item.p14[1] as f64],
                p23: [item.p23[0] as f64, item.p23[1] as f64],
                p24: [item.p24[0] as f64, item.p24[1] as f64],
                p34: [item.p34[0] as f64, item.p34[1] as f64],
            };
            let q = project_q4(p);
            item.p12 = [q.p12[0] as f32, q.p12[1] as f32];
            item.p13 = [q.p13[0] as f32, q.p13[1] as f32];
            item.p14 = [q.p14[0] as f32, q.p14[1] as f32];
            item.p23 = [q.p23[0] as f32, q.p23[1] as f32];
            item.p24 = [q.p24[0] as f32, q.p24[1] as f32];
            item.p34 = [q.p34[0] as f32, q.p34[1] as f32];
        }
    }
}
