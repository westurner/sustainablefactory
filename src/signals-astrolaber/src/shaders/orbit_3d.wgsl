struct BodyGpu {
    pos_mass: vec4<f32>,
    vel_pad: vec4<f32>,
};

struct OrbitParams {
    dt: f32,
    g_const: f32,
    softening2: f32,
    body_count: u32,
};

@group(0) @binding(0) var<storage, read> bodies_in: array<BodyGpu>;
@group(0) @binding(1) var<storage, read_write> bodies_out: array<BodyGpu>;
@group(0) @binding(2) var<uniform> params: OrbitParams;

@compute @workgroup_size(64)
fn main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let i = gid.x;
    if (i >= params.body_count) {
        return;
    }
    let bi = bodies_in[i];
    var acc = vec3<f32>(0.0, 0.0, 0.0);
    for (var j: u32 = 0u; j < params.body_count; j = j + 1u) {
        if (i == j) {
            continue;
        }
        let bj = bodies_in[j];
        let d = bj.pos_mass.xyz - bi.pos_mass.xyz;
        let r2 = dot(d, d) + params.softening2;
        let inv_r = inverseSqrt(r2);
        let inv_r3 = inv_r * inv_r * inv_r;
        acc = acc + d * (params.g_const * bj.pos_mass.w * inv_r3);
    }
    let next_vel = bi.vel_pad.xyz + acc * params.dt;
    let next_pos = bi.pos_mass.xyz + next_vel * params.dt;
    bodies_out[i] = BodyGpu(
        vec4<f32>(next_pos, bi.pos_mass.w),
        vec4<f32>(next_vel, 0.0),
    );
}
