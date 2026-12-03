struct SimParams {
    dim: u32,           // Hilbert / contact space dimension N = 12
    num_traj: u32,      // Batch size of candidate U_siphon trajectories
    dt: f32,
    gamma_fold: f32,    // Native hydrophobic collapse jump rate
    gamma_trap: f32,    // Misfolded register-shift trap rate
    omega_taut: f32,    // Metaplectic Tautochrone cavity frequency (T_arr = pi / (2 * omega_taut))
    alpha4_trim: f32,   // Quartic strain-trim coefficient (lambda4 = -alpha4_trim * omega_taut^4)
    cavity_coupling: f32, // Chaperonin cavity coupling strength (0.0 = free Mpemba, >0 = GroEL/GroES)
};

struct Complex {
    re: f32,
    im: f32,
};

const PI: f32 = 3.141592653589793;

// Quartic-compensated Metaplectic Tautochrone confining potential on reaction-coordinate mode k
fn tautochrone_cavity_potential(k: u32, n: u32, omega: f32, alpha4: f32) -> f32 {
    if (omega <= 0.0 || n <= 1u) {
        return 0.0;
    }
    let x_norm = f32(k) / f32(n - 1u);
    let x2 = x_norm * x_norm;
    let w2 = omega * omega;
    let lambda4 = -alpha4 * w2 * w2;
    return 0.5 * w2 * x2 + lambda4 * x2 * x2;
}

fn c_mul(a: Complex, b: Complex) -> Complex {
    return Complex(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re);
}

fn c_conj(a: Complex) -> Complex {
    return Complex(a.re, -a.im);
}

fn c_add(a: Complex, b: Complex) -> Complex {
    return Complex(a.re + b.re, a.im + b.im);
}

fn c_sub(a: Complex, b: Complex) -> Complex {
    return Complex(a.re - b.re, a.im - b.im);
}

@group(0) @binding(0) var<uniform> params: SimParams;
@group(0) @binding(1) var<storage, read> h_eff: array<Complex>;        // N x N contact Hamiltonian
@group(0) @binding(2) var<storage, read> rho_native: array<Complex>;   // N x N target native density
@group(0) @binding(3) var<storage, read_write> rhos: array<Complex>;   // num_traj x N x N
@group(0) @binding(4) var<storage, read_write> trace_dist: array<f32>; // num_traj scalar distances

@compute @workgroup_size(64)
fn main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let tid = gid.x;
    if (tid >= params.num_traj) {
        return;
    }

    let n = params.dim;
    let stride = n * n;
    let base = tid * stride;

    // One Euler-Lindblad step + Metaplectic Tautochrone chaperonin cavity confinement
    // (site 0 = native hairpin core, site 1 = misfold trap, k >= 2 = denatured modes)
    let gamma_taut = params.cavity_coupling * (2.0 * params.omega_taut / PI);
    let gamma_eff = params.gamma_fold + gamma_taut;

    var dist_accum: f32 = 0.0;
    for (var i: u32 = 0u; i < n; i = i + 1u) {
        let v_i = params.cavity_coupling * tautochrone_cavity_potential(i, n, params.omega_taut, params.alpha4_trim);
        for (var j: u32 = 0u; j < n; j = j + 1u) {
            let v_j = params.cavity_coupling * tautochrone_cavity_potential(j, n, params.omega_taut, params.alpha4_trim);
            let idx = i * n + j;
            let rho_ij = rhos[base + idx];

            // Unitary commutator -i [H_eff + V_taut, rho]_{ij}
            var comm = Complex(0.0, 0.0);
            for (var k: u32 = 0u; k < n; k = k + 1u) {
                let h_ik = h_eff[i * n + k];
                let r_kj = rhos[base + k * n + j];
                let r_ik = rhos[base + i * n + k];
                let h_kj = h_eff[k * n + j];
                comm = c_sub(c_add(comm, c_mul(h_ik, r_kj)), c_mul(r_ik, h_kj));
            }
            // Diagonal tautochrone cavity commutator: (V_i - V_j) * rho_{ij}
            let dv = v_i - v_j;
            comm = c_add(comm, Complex(dv * rho_ij.re, dv * rho_ij.im));
            let drho_unitary = Complex(comm.im, -comm.re);

            // Dissipative entropy-siphoning + tautochrone chaperonin jump into native core (state 0)
            var diss = Complex(0.0, 0.0);
            if (i == 0u && j == 0u) {
                var pop_high: f32 = 0.0;
                for (var k: u32 = 2u; k < n; k = k + 1u) {
                    pop_high = pop_high + rhos[base + k * n + k].re;
                }
                diss.re = gamma_eff * pop_high + 0.12 * gamma_eff * rhos[base + n + 1u].re - params.gamma_trap * rho_ij.re;
            } else if (i == 1u && j == 1u) {
                // Slow escape from kinetic trap mode L_2 (balanced with site 0 inflow for exact Tr(drho)=0)
                diss.re = params.gamma_trap * rhos[base].re - 0.12 * gamma_eff * rho_ij.re;
            } else {
                let decay = 0.5 * gamma_eff * (select(0.0, 1.0, i >= 2u) + select(0.0, 1.0, j >= 2u));
                diss = Complex(-decay * rho_ij.re, -decay * rho_ij.im);
            }

            let updated = Complex(
                rho_ij.re + params.dt * (drho_unitary.re + diss.re),
                rho_ij.im + params.dt * (drho_unitary.im + diss.im)
            );
            rhos[base + idx] = updated;

            let diff = c_sub(updated, rho_native[idx]);
            dist_accum = dist_accum + sqrt(diff.re * diff.re + diff.im * diff.im);
        }
    }
    trace_dist[tid] = 0.5 * dist_accum;
}
