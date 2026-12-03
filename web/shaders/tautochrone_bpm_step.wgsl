struct BpmParams {
    n: u32,
    dx: f32,
    dy: f32,
    m_eff: f32,
    diff_coeff: f32,
    omega: f32,
    alpha4: f32,
    lambda4: f32,
    gamma_eff: f32,
    xpm_factor: f32,
    _pad0: f32,
    _pad1: f32,
};

@group(0) @binding(0) var<uniform> params: BpmParams;
@group(0) @binding(1) var<storage, read_write> psi_sig: array<vec2<f32>>;
@group(0) @binding(2) var<storage, read_write> psi_ctrl: array<vec2<f32>>;

const TWO_PI: f32 = 6.283185307179586;

fn cmul(a: vec2<f32>, b: vec2<f32>) -> vec2<f32> {
    return vec2<f32>(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x);
}

fn cexp_i(theta: f32) -> vec2<f32> {
    return vec2<f32>(cos(theta), sin(theta));
}

fn fft_freq(idx: u32, n: u32, dx: f32) -> f32 {
    let signed_i = select(i32(idx), i32(idx) - i32(n), idx >= (n >> 1u));
    return TWO_PI * f32(signed_i) / (f32(n) * dx);
}

@compute @workgroup_size(16, 16, 1)
fn apply_kinetic_half_step(@builtin(global_invocation_id) gid: vec3<u32>) {
    let n = params.n;
    if (gid.x >= n || gid.y >= n) {
        return;
    }
    let idx = gid.y * n + gid.x;
    let kx = fft_freq(gid.x, n, params.dx);
    let kz = fft_freq(gid.y, n, params.dx);
    let kx2 = kx * kx;
    let kz2 = kz * kz;

    // Non-parabolic semi-Dirac kinetic dispersion: D*(kx^2 + kz^2) + alpha4*kx^4
    let k_op = params.diff_coeff * (kx2 + kz2) + params.alpha4 * (kx2 * kx2);
    let phase = cexp_i(-0.5 * k_op * params.dy);

    psi_sig[idx] = cmul(psi_sig[idx], phase);
    psi_ctrl[idx] = cmul(psi_ctrl[idx], phase);
}

@compute @workgroup_size(16, 16, 1)
fn apply_potential_xpm_step(@builtin(global_invocation_id) gid: vec3<u32>) {
    let n = params.n;
    if (gid.x >= n || gid.y >= n) {
        return;
    }
    let idx = gid.y * n + gid.x;
    let half_n = 0.5 * f32(n);
    let x = (f32(gid.x) - half_n) * params.dx;
    let z = (f32(gid.y) - half_n) * params.dx;
    let x2 = x * x;
    let z2 = z * z;

    // Quartic-compensated tautochrone confining potential
    let v_xz = 0.5 * params.m_eff * params.omega * params.omega * (x2 + z2)
             + params.lambda4 * (x2 * x2);

    let s = psi_sig[idx];
    let c = psi_ctrl[idx];
    let i_sig = dot(s, s);
    let i_ctrl = dot(c, c);

    // Coupled CO2-carbonate 5x chi^(3) SPM + XPM phase evolution
    let phi_sig  = -(v_xz - params.gamma_eff * (i_sig + params.xpm_factor * i_ctrl)) * params.dy;
    let phi_ctrl = -(v_xz - params.gamma_eff * (i_ctrl + params.xpm_factor * i_sig)) * params.dy;

    psi_sig[idx]  = cmul(s, cexp_i(phi_sig));
    psi_ctrl[idx] = cmul(c, cexp_i(phi_ctrl));
}
