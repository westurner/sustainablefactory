struct Plucker6Uniform {
    p12: vec2<f32>,
    p13: vec2<f32>,
    p14: vec2<f32>,
    p23: vec2<f32>,
    p24: vec2<f32>,
    p34: vec2<f32>,
};

@group(0) @binding(0) var<storage, read_write> plucker_buf: array<Plucker6Uniform>;

fn cmul(a: vec2<f32>, b: vec2<f32>) -> vec2<f32> {
    return vec2<f32>(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

fn cconj(a: vec2<f32>) -> vec2<f32> {
    return vec2<f32>(a.x, -a.y);
}

@compute @workgroup_size(64)
fn project_q4_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let idx = gid.x;
    if (idx >= arrayLength(&plucker_buf)) {
        return;
    }
    let p = plucker_buf[idx];
    let r = cmul(p.p12, p.p34) - cmul(p.p13, p.p24) + cmul(p.p14, p.p23);
    let norm_sq = dot(p.p12, p.p12) + dot(p.p13, p.p13) + dot(p.p14, p.p14)
                + dot(p.p23, p.p23) + dot(p.p24, p.p24) + dot(p.p34, p.p34);
    var alpha = vec2<f32>(0.0, 0.0);
    if (norm_sq > 1e-12) {
        alpha = r / norm_sq;
    }
    var out: Plucker6Uniform;
    out.p12 = p.p12 - cmul(alpha, cconj(p.p34));
    out.p13 = p.p13 + cmul(alpha, cconj(p.p24));
    out.p14 = p.p14 - cmul(alpha, cconj(p.p23));
    out.p23 = p.p23 - cmul(alpha, cconj(p.p14));
    out.p24 = p.p24 + cmul(alpha, cconj(p.p13));
    out.p34 = p.p34 - cmul(alpha, cconj(p.p12));
    plucker_buf[idx] = out;
}
