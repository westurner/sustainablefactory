struct FftParams {
    n: u32,           // Grid dimension (power of 2, e.g. 128)
    stage: u32,       // 0 .. log2(n) - 1
    axis: u32,        // 0 = X (rows), 1 = Z (columns)
    direction: f32,   // -1.0 = forward, +1.0 = inverse
};

@group(0) @binding(0) var<uniform> fft_params: FftParams;
@group(0) @binding(1) var<storage, read> src_field: array<vec2<f32>>;
@group(0) @binding(2) var<storage, read_write> dst_field: array<vec2<f32>>;

const TWO_PI: f32 = 6.283185307179586;

fn cmul(a: vec2<f32>, b: vec2<f32>) -> vec2<f32> {
    return vec2<f32>(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

@compute @workgroup_size(16, 16, 1)
fn main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let n = fft_params.n;
    if (gid.x >= n || gid.y >= n) {
        return;
    }

    let line = select(gid.y, gid.x, fft_params.axis == 1u);
    let idx  = select(gid.x, gid.y, fft_params.axis == 1u);

    let half_span = 1u << fft_params.stage;
    let span = half_span << 1u;
    let block = idx / span;
    let offset = idx % half_span;
    let is_upper = (idx % span) >= half_span;

    let src_a_1d = block * half_span + offset;
    let src_b_1d = src_a_1d + (n >> 1u);

    let a_pos = select(line * n + src_a_1d, src_a_1d * n + line, fft_params.axis == 1u);
    let b_pos = select(line * n + src_b_1d, src_b_1d * n + line, fft_params.axis == 1u);
    let dst_pos = gid.y * n + gid.x;

    let angle = fft_params.direction * TWO_PI * f32(offset) / f32(span);
    let twiddle = vec2<f32>(cos(angle), sin(angle));

    let a = src_field[a_pos];
    let wb = cmul(twiddle, src_field[b_pos]);
    var out_val = select(a + wb, a - wb, is_upper);

    // Apply 1/N normalization on the final inverse stage
    if (fft_params.direction > 0.0 && span == n) {
        out_val *= (1.0 / f32(n));
    }
    dst_field[dst_pos] = out_val;
}
