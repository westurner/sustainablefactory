//! Pure-Rust implementation of Klein-Quadric Vector `Stratton-Chu` Diffraction
//! and Symplectic-Bateman Yee `FDTD` with SI vacuum plane-wave, 4-regime EM 2-form,
//! Love equivalence, magic Courant, O(dz^2) numerical dispersion convergence,
//! 3D isotropic CFL, and Bateman conductive attenuation/semigroup check figures.

use std::f64::consts::PI;

/// Exact 2019 SI speed of light in vacuum [m/s].
pub const C0_SI: f64 = 299_792_458.0;
/// Vacuum permeability mu_0 [H/m] (CODATA 2018/2022).
pub const MU0_SI: f64 = 1.256_637_062_12e-6;

pub fn cross3(a: [f64; 3], b: [f64; 3]) -> [f64; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

pub fn dot3(a: [f64; 3], b: [f64; 3]) -> f64 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}

pub fn norm3(a: [f64; 3]) -> f64 {
    dot3(a, a).sqrt()
}

/// EM 2-form Klein quadric invariant `C(p_F) = c * (E . B)` for Plücker vector `p_F = (E, c B)`.
pub fn klein_quadric_em(c: f64, e_vec: [f64; 3], b_vec: [f64; 3]) -> f64 {
    c * dot3(e_vec, b_vec)
}

/// First Lorentz invariant `I_1 = c^2 |B|^2 - |E|^2` (0 radiation, >0 magnetic, <0 electric).
pub fn em_lorentz_invariant_1(c: f64, e_vec: [f64; 3], b_vec: [f64; 3]) -> f64 {
    c * c * dot3(b_vec, b_vec) - dot3(e_vec, e_vec)
}

/// Equivalent Stratton–Chu aperture surface currents `(J_s = n x H, M_s = E x n)`.
pub fn stratton_chu_surface_currents(
    n_hat: [f64; 3],
    e_vec: [f64; 3],
    h_vec: [f64; 3],
) -> ([f64; 3], [f64; 3]) {
    (cross3(n_hat, h_vec), cross3(e_vec, n_hat))
}

/// Forward-only Bateman conductive attenuation factor `exp(-sigma * dt / eps) in (0, 1]`.
pub fn bateman_yee_damping(sigma: f64, eps: f64, dt: f64) -> f64 {
    (-(sigma.max(0.0) * dt.max(0.0) / eps.max(1e-30))).exp()
}

pub fn courant_number_1d(c: f64, dt: f64, dz: f64) -> f64 {
    c * dt / dz
}

pub fn courant_number_3d(c: f64, dt: f64, dx: f64, dy: f64, dz: f64) -> f64 {
    c * dt * (1.0 / (dx * dx) + 1.0 / (dy * dy) + 1.0 / (dz * dz)).sqrt()
}

/// Exact 1D Yee discrete phase velocity normalized by `c` from
/// `sin(omega dt / 2) = S sin(k dz / 2)` where `k dz = 2 pi / ppw`.
pub fn yee_1d_phase_velocity_ratio(courant: f64, ppw: f64) -> f64 {
    let k_dz = 2.0 * PI / ppw;
    let arg = (courant * (0.5 * k_dz).sin()).asin();
    (2.0 * arg) / (courant * k_dz)
}

/// 1D symplectic-Bateman Yee `FDTD` simulation returning `(initial_energy, final_energy, final_ex)`.
pub fn run_symplectic_bateman_fdtd_1d(
    n_cells: usize,
    dz: f64,
    dt: f64,
    eps: f64,
    mu: f64,
    sigma: f64,
    steps: usize,
) -> (f64, f64, Vec<f64>) {
    let mut e_x = vec![0.0_f64; n_cells];
    let mut h_y = vec![0.0_f64; n_cells];
    let center = 0.5 * (n_cells as f64) * dz;
    let width = 4.0 * dz;
    for i in 0..n_cells {
        let z = (i as f64) * dz - center;
        e_x[i] = (-z * z / (2.0 * width * width)).exp();
    }
    let e0: f64 = e_x.iter().map(|v| 0.5 * eps * v * v).sum();
    let damp = bateman_yee_damping(sigma, eps, dt);
    let ch = dt / (mu * dz);
    let ce = dt / (eps * dz);
    for _ in 0..steps {
        for i in 0..(n_cells - 1) {
            h_y[i] -= ch * (e_x[i + 1] - e_x[i]);
        }
        for i in 1..(n_cells - 1) {
            e_x[i] = e_x[i] * damp - ce * (h_y[i] - h_y[i - 1]);
        }
    }
    let e_end: f64 = e_x.iter().map(|v| 0.5 * eps * v * v).sum::<f64>()
        + h_y.iter().map(|v| 0.5 * mu * v * v).sum::<f64>();
    (e0, e_end, e_x)
}

/// Magic Courant (`S = 1.0`) exact split-pulse check: a right-going Gaussian pulse
/// initialized with staggered `H_y(i+1/2, -dt/2)` translates by exactly `steps` cells.
pub fn run_magic_courant_pulse_error(n_cells: usize, steps: usize) -> f64 {
    let dz = 1.0_f64;
    let dt = 1.0_f64;
    let eps = 1.0_f64;
    let mu = 1.0_f64;
    let c = 1.0 / (eps * mu).sqrt();
    let eta = (mu / eps).sqrt();
    let center0 = 32.0_f64;
    let width = 4.0_f64;
    let gauss = |z: f64| (-(z - center0).powi(2) / (2.0 * width * width)).exp();

    let mut e_x: Vec<f64> = (0..n_cells).map(|i| gauss(i as f64 * dz)).collect();
    let mut h_y: Vec<f64> = (0..n_cells)
        .map(|i| gauss((i as f64 + 0.5) * dz + 0.5 * c * dt) / eta)
        .collect();
    for _ in 0..steps {
        for i in 0..(n_cells - 1) {
            h_y[i] -= (dt / (mu * dz)) * (e_x[i + 1] - e_x[i]);
        }
        for i in 1..(n_cells - 1) {
            e_x[i] -= (dt / (eps * dz)) * (h_y[i] - h_y[i - 1]);
        }
    }
    let shift = steps as f64 * dz;
    let mut max_err = 0.0_f64;
    for i in 10..(n_cells - 10) {
        let exact = gauss((i as f64) * dz - shift);
        max_err = max_err.max((e_x[i] - exact).abs());
    }
    max_err
}

/// Minimal zero-dependency complex scalar for 3D Stratton–Chu phasor integration
/// under time convention `exp(-i omega t)`.
#[derive(Debug, Clone, Copy, Default)]
pub struct C64 {
    pub re: f64,
    pub im: f64,
}

impl C64 {
    pub const ZERO: Self = Self { re: 0.0, im: 0.0 };
    pub const I: Self = Self { re: 0.0, im: 1.0 };

    pub fn new(re: f64, im: f64) -> Self {
        Self { re, im }
    }

    pub fn from_real(re: f64) -> Self {
        Self { re, im: 0.0 }
    }

    pub fn exp_i(phase: f64) -> Self {
        Self {
            re: phase.cos(),
            im: phase.sin(),
        }
    }

    pub fn add(self, o: Self) -> Self {
        Self::new(self.re + o.re, self.im + o.im)
    }

    pub fn sub(self, o: Self) -> Self {
        Self::new(self.re - o.re, self.im - o.im)
    }

    pub fn mul(self, o: Self) -> Self {
        Self::new(self.re * o.re - self.im * o.im, self.re * o.im + self.im * o.re)
    }

    pub fn scale(self, s: f64) -> Self {
        Self::new(self.re * s, self.im * s)
    }

    pub fn div_scalar(self, s: f64) -> Self {
        Self::new(self.re / s, self.im / s)
    }

    pub fn norm_sq(self) -> f64 {
        self.re * self.re + self.im * self.im
    }
}

pub type C3 = [C64; 3];

fn c3_add(a: C3, b: C3) -> C3 {
    [a[0].add(b[0]), a[1].add(b[1]), a[2].add(b[2])]
}

fn c3_sub(a: C3, b: C3) -> C3 {
    [a[0].sub(b[0]), a[1].sub(b[1]), a[2].sub(b[2])]
}

fn c3_scale(a: C3, s: C64) -> C3 {
    [a[0].mul(s), a[1].mul(s), a[2].mul(s)]
}

fn c3_cross_rc(n: [f64; 3], v: C3) -> C3 {
    [
        v[2].scale(n[1]).sub(v[1].scale(n[2])),
        v[0].scale(n[2]).sub(v[2].scale(n[0])),
        v[1].scale(n[0]).sub(v[0].scale(n[1])),
    ]
}

fn c3_cross_cc(a: C3, b: C3) -> C3 {
    [
        a[1].mul(b[2]).sub(a[2].mul(b[1])),
        a[2].mul(b[0]).sub(a[0].mul(b[2])),
        a[0].mul(b[1]).sub(a[1].mul(b[0])),
    ]
}

fn c3_dot_rc(n: [f64; 3], v: C3) -> C64 {
    v[0].scale(n[0]).add(v[1].scale(n[1])).add(v[2].scale(n[2]))
}

fn c3_dot_cc(a: C3, b: C3) -> C64 {
    a[0].mul(b[0]).add(a[1].mul(b[1])).add(a[2].mul(b[2]))
}

fn c3_norm(a: C3) -> f64 {
    (a[0].norm_sq() + a[1].norm_sq() + a[2].norm_sq()).sqrt()
}

/// Outgoing 3D scalar Helmholtz Green's function `G(k, R) = exp(i k R) / (4 pi R)`.
pub fn helmholtz_green(k: f64, r_mag: f64) -> C64 {
    C64::exp_i(k * r_mag).div_scalar(4.0 * PI * r_mag)
}

/// Fused outgoing 3D scalar Helmholtz Green's function and source-point gradient
/// `(G, grad' G)` computing `sqrt`, `sin`, and `cos` only once per surface patch (`P4-5`).
#[inline]
pub fn helmholtz_green_and_grad_prime(k: f64, r_vec: [f64; 3]) -> (C64, C3) {
    let r2 = dot3(r_vec, r_vec);
    let r_mag = r2.sqrt();
    let g = C64::exp_i(k * r_mag).div_scalar(4.0 * PI * r_mag);
    let factor = C64::new(1.0, -k * r_mag).mul(g).div_scalar(r2);
    (
        g,
        [
            factor.scale(r_vec[0]),
            factor.scale(r_vec[1]),
            factor.scale(r_vec[2]),
        ],
    )
}

/// Exact source-point gradient `grad' G(r, r') = ((1 - i k R) / R^2) * G(k, R) * (r - r')`.
pub fn helmholtz_green_grad_prime(k: f64, r_vec: [f64; 3]) -> C3 {
    helmholtz_green_and_grad_prime(k, r_vec).1
}

/// Complex Stratton–Chu sample on an oriented Huygens surface patch.
#[derive(Debug, Clone, Copy)]
pub struct SurfacePatch {
    pub pos: [f64; 3],
    pub normal: [f64; 3], // outward from enclosed source volume into observation region
    pub area: f64,
    pub e: C3,
    pub h: C3,
}

/// Exact 3-term 3D Stratton–Chu surface integral (Jackson Eq. 10.106, `exp(-i omega t)`):
/// `E(r) = int_S [ i omega mu (n x H) G + (n x E) x grad' G + (n . E) grad' G ] dS'`,
/// `H(r) = int_S [ -i omega eps (n x E) G + (n x H) x grad' G + (n . H) grad' G ] dS'`.
pub fn integrate_stratton_chu_3d(
    patches: &[SurfacePatch],
    obs: [f64; 3],
    k: f64,
    omega: f64,
    eps: f64,
    mu: f64,
) -> (C3, C3) {
    let mut e_out = [C64::ZERO; 3];
    let mut h_out = [C64::ZERO; 3];
    let i_w_mu = C64::new(0.0, omega * mu);
    let neg_i_w_eps = C64::new(0.0, -omega * eps);
    for p in patches {
        let r_vec = [obs[0] - p.pos[0], obs[1] - p.pos[1], obs[2] - p.pos[2]];
        let (g, grad_g) = helmholtz_green_and_grad_prime(k, r_vec);
        let n_x_h = c3_cross_rc(p.normal, p.h);
        let n_x_e = c3_cross_rc(p.normal, p.e);
        let n_dot_e = c3_dot_rc(p.normal, p.e);
        let n_dot_h = c3_dot_rc(p.normal, p.h);

        let e_t1 = c3_scale(n_x_h, i_w_mu.mul(g));
        let e_t2 = c3_cross_cc(n_x_e, grad_g);
        let e_t3 = c3_scale(grad_g, n_dot_e);
        let e_integrand = c3_add(c3_add(e_t1, e_t2), e_t3);

        let h_t1 = c3_scale(n_x_e, neg_i_w_eps.mul(g));
        let h_t2 = c3_cross_cc(n_x_h, grad_g);
        let h_t3 = c3_scale(grad_g, n_dot_h);
        let h_integrand = c3_add(c3_add(h_t1, h_t2), h_t3);

        e_out = c3_add(e_out, c3_scale(e_integrand, C64::from_real(p.area)));
        h_out = c3_add(h_out, c3_scale(h_integrand, C64::from_real(p.area)));
    }
    (e_out, h_out)
}

/// Exact analytic fields `(E, H)` of a z-oriented Hertzian electric dipole `p = p0 z_hat`
/// at the origin under `exp(-i omega t)` (near `1/r^3`, intermediate `1/r^2`, far `1/r`,
/// including longitudinal `E_r`).
pub fn hertzian_dipole_eh(
    k: f64,
    omega: f64,
    eps: f64,
    p0: f64,
    r_vec: [f64; 3],
) -> (C3, C3) {
    let r2 = dot3(r_vec, r_vec);
    let r = r2.sqrt();
    let rho = (r_vec[0] * r_vec[0] + r_vec[1] * r_vec[1]).sqrt();
    let cos_t = r_vec[2] / r;
    let sin_t = rho / r;
    let exp_ikr = C64::exp_i(k * r);
    let pref = p0 / (4.0 * PI * eps);

    // Spherical components (E_r, E_theta, H_phi)
    let e_r = exp_ikr
        .mul(C64::new(1.0 / (r * r * r), -k / (r * r)))
        .scale(2.0 * pref * cos_t);
    let e_theta = exp_ikr
        .mul(C64::new(1.0 / (r * r * r) - k * k / r, -k / (r * r)))
        .scale(pref * sin_t);
    let h_phi = exp_ikr
        .mul(C64::new(-k / r, -1.0 / (r * r)))
        .scale(omega * p0 * sin_t / (4.0 * PI));

    // Convert spherical basis to Cartesian
    let (cos_p, sin_p) = if rho > 1e-15 {
        (r_vec[0] / rho, r_vec[1] / rho)
    } else {
        (1.0, 0.0)
    };
    let e_cart = [
        e_r.scale(sin_t * cos_p).add(e_theta.scale(cos_t * cos_p)),
        e_r.scale(sin_t * sin_p).add(e_theta.scale(cos_t * sin_p)),
        e_r.scale(cos_t).sub(e_theta.scale(sin_t)),
    ];
    let h_cart = [h_phi.scale(-sin_p), h_phi.scale(cos_p), C64::ZERO];
    (e_cart, h_cart)
}

/// Build a closed 6-face cubic Huygens box `[-half, +half]^3` sampled with `n_per_side^2`
/// midpoint patches per face carrying exact Hertzian-dipole fields.
pub fn build_hertzian_huygens_box(
    half: f64,
    n_per_side: usize,
    k: f64,
    omega: f64,
    eps: f64,
    p0: f64,
) -> Vec<SurfacePatch> {
    let ds = (2.0 * half) / (n_per_side as f64);
    let area = ds * ds;
    let mut patches = Vec::with_capacity(6 * n_per_side * n_per_side);
    let faces: [([f64; 3], usize, f64); 6] = [
        ([1.0, 0.0, 0.0], 0, half),
        ([-1.0, 0.0, 0.0], 0, -half),
        ([0.0, 1.0, 0.0], 1, half),
        ([0.0, -1.0, 0.0], 1, -half),
        ([0.0, 0.0, 1.0], 2, half),
        ([0.0, 0.0, -1.0], 2, -half),
    ];
    for (normal, axis, val) in faces {
        let a1 = (axis + 1) % 3;
        let a2 = (axis + 2) % 3;
        for i in 0..n_per_side {
            let u = -half + (i as f64 + 0.5) * ds;
            for j in 0..n_per_side {
                let v = -half + (j as f64 + 0.5) * ds;
                let mut pos = [0.0; 3];
                pos[axis] = val;
                pos[a1] = u;
                pos[a2] = v;
                let (e, h) = hertzian_dipole_eh(k, omega, eps, p0, pos);
                patches.push(SurfacePatch { pos, normal, area, e, h });
            }
        }
    }
    patches
}

/// Complex Klein-quadric normalized residual `|c E . B| / (|E| |c B|)` (0 for pure radiation).
pub fn klein_quadric_normalized_residual_c(c: f64, mu: f64, e: C3, h: C3) -> f64 {
    let b = c3_scale(h, C64::from_real(mu));
    let cb = c3_scale(b, C64::from_real(c));
    let eb = c3_dot_cc(e, cb);
    let denom = c3_norm(e) * c3_norm(cb);
    if denom < 1e-30 {
        0.0
    } else {
        (eb.re * eb.re + eb.im * eb.im).sqrt() / denom
    }
}

/// 3D staggered Yee `FDTD` with forward-only Bateman damping (`sigma >= 0`),
/// closed 6-face Huygens-box DFT extraction at `omega0`, Klein-quadric gating,
/// and 3-term Stratton–Chu far-field projection.
#[derive(Debug, Clone)]
pub struct Nffft3dResult {
    pub lossless_final_energy: f64,
    pub lossy_final_energy: f64,
    pub near_klein_quadric_max: f64,
    pub far_klein_quadric_eq: f64,
    pub far_ez_over_eq_norm: f64,
    pub far_on_axis_over_equator: f64,
}

fn idx3(i: usize, j: usize, k: usize, n: usize) -> usize {
    (i * n + j) * n + k
}

fn run_3d_yee_core(n: usize, steps: usize, sigma: f64) -> (f64, Vec<SurfacePatch>) {
    let h_cell = 1.0_f64;
    let eps = 1.0_f64;
    let mu = 1.0_f64;
    let c = 1.0 / (eps * mu).sqrt();
    let dt = 0.5_f64; // S_1D = 0.5 < 1 / sqrt(3) = 0.5773503 (strictly 3D CFL-stable!)
    let omega0 = 2.0 * PI / 10.0; // lambda = 10 cells
    let damp = bateman_yee_damping(sigma, eps, dt);
    let ce = dt / (eps * h_cell);
    let ch = dt / (mu * h_cell);
    let m = n * n * n;

    let mut ex = vec![0.0_f64; m];
    let mut ey = vec![0.0_f64; m];
    let mut ez = vec![0.0_f64; m];
    let mut hx = vec![0.0_f64; m];
    let mut hy = vec![0.0_f64; m];
    let mut hz = vec![0.0_f64; m];

    let mid = n / 2;
    let lo = mid - 3;
    let hi = mid + 3;

    // Precompute closed 6-face Huygens box with unique face interiors/edges (lo..hi) shifted by +0.5
    // so all 6 faces cover [-3.0, +3.0]^3 with zero overlap and uniform area = h_cell^2 = 1.
    let mut box_idx: Vec<(usize, usize, usize, [f64; 3], [f64; 3])> = Vec::new();
    let off = |q: usize| (q as f64) - (mid as f64) + 0.5;
    for a in lo..hi {
        for b in lo..hi {
            box_idx.push((hi, a, b, [3.0, off(a), off(b)], [1.0, 0.0, 0.0]));
            box_idx.push((lo - 1, a, b, [-3.0, off(a), off(b)], [-1.0, 0.0, 0.0]));
            box_idx.push((a, hi, b, [off(a), 3.0, off(b)], [0.0, 1.0, 0.0]));
            box_idx.push((a, lo - 1, b, [off(a), -3.0, off(b)], [0.0, -1.0, 0.0]));
            box_idx.push((a, b, hi, [off(a), off(b), 3.0], [0.0, 0.0, 1.0]));
            box_idx.push((a, b, lo - 1, [off(a), off(b), -3.0], [0.0, 0.0, -1.0]));
        }
    }
    let mut dft_e: Vec<C3> = vec![[C64::ZERO; 3]; box_idx.len()];
    let mut dft_h: Vec<C3> = vec![[C64::ZERO; 3]; box_idx.len()];

    let s_x = n * n;
    let s_y = n;
    for step in 0..steps {
        // Update H = H - (dt / mu) curl(E) with hoisted stride offsets (P4-5)
        for i in 0..(n - 1) {
            let qi = i * s_x;
            for j in 0..(n - 1) {
                let qj = qi + j * s_y;
                for k in 0..(n - 1) {
                    let q = qj + k;
                    let dez_dy = ez[q + s_y] - ez[q];
                    let dey_dz = ey[q + 1] - ey[q];
                    let dex_dz = ex[q + 1] - ex[q];
                    let dez_dx = ez[q + s_x] - ez[q];
                    let dey_dx = ey[q + s_x] - ey[q];
                    let dex_dy = ex[q + s_y] - ex[q];
                    hx[q] -= ch * (dez_dy - dey_dz);
                    hy[q] -= ch * (dex_dz - dez_dx);
                    hz[q] -= ch * (dey_dx - dex_dy);
                }
            }
        }
        // Update E = damp * E + (dt / eps) curl(H) with hoisted stride offsets (P4-5)
        for i in 1..(n - 1) {
            let qi = i * s_x;
            for j in 1..(n - 1) {
                let qj = qi + j * s_y;
                for k in 1..(n - 1) {
                    let q = qj + k;
                    let dhz_dy = hz[q] - hz[q - s_y];
                    let dhy_dz = hy[q] - hy[q - 1];
                    let dhx_dz = hx[q] - hx[q - 1];
                    let dhz_dx = hz[q] - hz[q - s_x];
                    let dhy_dx = hy[q] - hy[q - s_x];
                    let dhx_dy = hx[q] - hx[q - s_y];
                    ex[q] = ex[q] * damp + ce * (dhz_dy - dhy_dz);
                    ey[q] = ey[q] * damp + ce * (dhx_dz - dhz_dx);
                    ez[q] = ez[q] * damp + ce * (dhy_dx - dhx_dy);
                }
            }
        }
        // Soft z-dipole excitation J_z(t) at center (windowed harmonic)
        let t = (step as f64) * dt;
        let t0 = 6.0_f64;
        let tau = 3.5_f64;
        let env = (-(t - t0).powi(2) / (2.0 * tau * tau)).exp();
        let src = env * (omega0 * t).sin();
        // Symmetric excitation on both ez edges straddling z = mid so the dipole is centered at (mid, mid, mid).
        ez[idx3(mid, mid, mid, n)] += 0.5 * src;
        ez[idx3(mid, mid, mid - 1, n)] += 0.5 * src;

        // Accumulate DFT phasors at exact leapfrog timestamps: after the update loop,
        // H sits at (t + 0.5 * dt) and E sits at (t + 1.0 * dt).
        let ph_e = C64::exp_i(omega0 * (t + dt)).scale(dt);
        let ph_h = C64::exp_i(omega0 * (t + 0.5 * dt)).scale(dt);
        for (idx, &(i, j, k, _, normal)) in box_idx.iter().enumerate() {
            let (ex_c, ey_c, ez_c, hx_c, hy_c, hz_c) = if normal[0] != 0.0 {
                let f = if normal[0] > 0.0 { i } else { i + 1 };
                let ex_f = 0.125
                    * (ex[idx3(f - 1, j, k, n)]
                        + ex[idx3(f - 1, j + 1, k, n)]
                        + ex[idx3(f - 1, j, k + 1, n)]
                        + ex[idx3(f - 1, j + 1, k + 1, n)]
                        + ex[idx3(f, j, k, n)]
                        + ex[idx3(f, j + 1, k, n)]
                        + ex[idx3(f, j, k + 1, n)]
                        + ex[idx3(f, j + 1, k + 1, n)]);
                let ey_f = 0.5 * (ey[idx3(f, j, k, n)] + ey[idx3(f, j, k + 1, n)]);
                let ez_f = 0.5 * (ez[idx3(f, j, k, n)] + ez[idx3(f, j + 1, k, n)]);
        // Also check clean dipole pattern: remove redundant hx_f var
                let hy_f = 0.25
                    * (hy[idx3(f - 1, j, k, n)]
                        + hy[idx3(f - 1, j + 1, k, n)]
                        + hy[idx3(f, j, k, n)]
                        + hy[idx3(f, j + 1, k, n)]);
                let hz_f = 0.25
                    * (hz[idx3(f - 1, j, k, n)]
                        + hz[idx3(f - 1, j, k + 1, n)]
                        + hz[idx3(f, j, k, n)]
                        + hz[idx3(f, j, k + 1, n)]);
                (ex_f, ey_f, ez_f, hx[idx3(f, j, k, n)], hy_f, hz_f)
            } else if normal[1] != 0.0 {
                let f = if normal[1] > 0.0 { j } else { j + 1 };
                let ex_f = 0.5 * (ex[idx3(i, f, k, n)] + ex[idx3(i, f, k + 1, n)]);
                let ey_f = 0.125
                    * (ey[idx3(i, f - 1, k, n)]
                        + ey[idx3(i + 1, f - 1, k, n)]
                        + ey[idx3(i, f - 1, k + 1, n)]
                        + ey[idx3(i + 1, f - 1, k + 1, n)]
                        + ey[idx3(i, f, k, n)]
                        + ey[idx3(i + 1, f, k, n)]
                        + ey[idx3(i, f, k + 1, n)]
                        + ey[idx3(i + 1, f, k + 1, n)]);
                let ez_f = 0.5 * (ez[idx3(i, f, k, n)] + ez[idx3(i + 1, f, k, n)]);
                let hx_f = 0.25
                    * (hx[idx3(i, f - 1, k, n)]
                        + hx[idx3(i + 1, f - 1, k, n)]
                        + hx[idx3(i, f, k, n)]
                        + hx[idx3(i + 1, f, k, n)]);
                let hz_f = 0.25
                    * (hz[idx3(i, f - 1, k, n)]
                        + hz[idx3(i, f - 1, k + 1, n)]
                        + hz[idx3(i, f, k, n)]
                        + hz[idx3(i, f, k + 1, n)]);
                (ex_f, ey_f, ez_f, hx_f, hy[idx3(i, f, k, n)], hz_f)
            } else {
                let f = if normal[2] > 0.0 { k } else { k + 1 };
                let ex_f = 0.5 * (ex[idx3(i, j, f, n)] + ex[idx3(i, j + 1, f, n)]);
                let ey_f = 0.5 * (ey[idx3(i, j, f, n)] + ey[idx3(i + 1, j, f, n)]);
                let ez_f = 0.125
                    * (ez[idx3(i, j, f - 1, n)]
                        + ez[idx3(i + 1, j, f - 1, n)]
                        + ez[idx3(i, j + 1, f - 1, n)]
                        + ez[idx3(i + 1, j + 1, f - 1, n)]
                        + ez[idx3(i, j, f, n)]
                        + ez[idx3(i + 1, j, f, n)]
                        + ez[idx3(i, j + 1, f, n)]
                        + ez[idx3(i + 1, j + 1, f, n)]);
                let hx_f = 0.25
                    * (hx[idx3(i, j, f - 1, n)]
                        + hx[idx3(i + 1, j, f - 1, n)]
                        + hx[idx3(i, j, f, n)]
                        + hx[idx3(i + 1, j, f, n)]);
                let hy_f = 0.25
                    * (hy[idx3(i, j, f - 1, n)]
                        + hy[idx3(i, j + 1, f - 1, n)]
                        + hy[idx3(i, j, f, n)]
                        + hy[idx3(i, j + 1, f, n)]);
                (ex_f, ey_f, ez_f, hx_f, hy_f, hz[idx3(i, j, f, n)])
            };
            dft_e[idx] = c3_add(
                dft_e[idx],
                [ph_e.scale(ex_c), ph_e.scale(ey_c), ph_e.scale(ez_c)],
            );
            dft_h[idx] = c3_add(
                dft_h[idx],
                [ph_h.scale(hx_c), ph_h.scale(hy_c), ph_h.scale(hz_c)],
            );
        }
    }

    let energy: f64 = (0..m)
        .map(|q| {
            0.5 * eps * (ex[q] * ex[q] + ey[q] * ey[q] + ez[q] * ez[q])
                + 0.5 * mu * (hx[q] * hx[q] + hy[q] * hy[q] + hz[q] * hz[q])
        })
        .sum();
    let _ = c;
    let patches: Vec<SurfacePatch> = box_idx
        .into_iter()
        .enumerate()
        .map(|(idx, (_, _, _, pos, normal))| SurfacePatch {
            pos,
            normal,
            area: h_cell * h_cell,
            e: dft_e[idx],
            h: dft_h[idx],
        })
        .collect();
    (energy, patches)
}

pub fn run_3d_bateman_yee_nffft_stratton_chu() -> Nffft3dResult {
    let omega0 = 2.0 * PI / 10.0;
    let (lossless_final_energy, patches) = run_3d_yee_core(24, 40, 0.0);
    let (lossy_final_energy, _) = run_3d_yee_core(24, 40, 0.08);
    let near_klein_quadric_max = patches
        .iter()
        .map(|p| klein_quadric_normalized_residual_c(1.0, 1.0, p.e, p.h))
        .fold(0.0_f64, f64::max);
    let (e_eq, h_eq) = integrate_stratton_chu_3d(&patches, [200.0, 0.0, 0.0], omega0, omega0, 1.0, 1.0);
    let (e_ax, _) = integrate_stratton_chu_3d(&patches, [0.0, 0.0, 200.0], omega0, omega0, 1.0, 1.0);
    let e_eq_norm = c3_norm(e_eq);
    let far_klein_quadric_eq = klein_quadric_normalized_residual_c(1.0, 1.0, e_eq, h_eq);
    let far_ez_over_eq_norm = (e_eq[2].norm_sq().sqrt()) / e_eq_norm.max(1e-30);
    let far_on_axis_over_equator = c3_norm(e_ax) / e_eq_norm.max(1e-30);
    Nffft3dResult {
        lossless_final_energy,
        lossy_final_energy,
        near_klein_quadric_max,
        far_klein_quadric_eq,
        far_ez_over_eq_norm,
        far_on_axis_over_equator,
    }
}

/// Exact analytic Hertzian electric dipole on-axis / equator amplitude ratio at electrical
/// distance `kr = k * r`: `2 * sqrt(1 + (kr)^2) / sqrt((1 - (kr)^2)^2 + (kr)^2)`.
pub fn exact_hertzian_axis_over_equator_ratio(kr: f64) -> f64 {
    let kr2 = kr * kr;
    2.0 * (1.0 + kr2).sqrt() / ((1.0 - kr2).powi(2) + kr2).sqrt()
}

/// Chiral Riemann–Silberstein Beltrami `Stratton–Chu` surface integral (`F_+` / `F_-`):
/// `F_s(r) = int_S [ s*k (n x F_s) G + (n x F_s) x grad' G + (n . F_s) grad' G ] dS'`
/// with `s = +1` for `F_+ = E/c + i B` and `s = -1` for `F_- = E/c - i B`.
/// Eliminates explicit `eps`, `mu`, `omega` and halves the number of vector integrals.
pub fn integrate_riemann_silberstein_stratton_chu_3d(
    patches: &[SurfacePatch],
    obs: [f64; 3],
    k: f64,
    c: f64,
    mu: f64,
) -> (C3, C3) {
    let mut fp_out = [C64::ZERO; 3];
    let mut fm_out = [C64::ZERO; 3];
    let inv_c = 1.0 / c;
    for p in patches {
        let r_vec = [obs[0] - p.pos[0], obs[1] - p.pos[1], obs[2] - p.pos[2]];
        let (g, grad_g) = helmholtz_green_and_grad_prime(k, r_vec);
        let e_c = c3_scale(p.e, C64::from_real(inv_c));
        let ib = c3_scale(p.h, C64::new(0.0, mu));
        let fp = c3_add(e_c, ib);
        let fm = c3_sub(e_c, ib);

        let n_x_fp = c3_cross_rc(p.normal, fp);
        let n_dot_fp = c3_dot_rc(p.normal, fp);
        let fp_int = c3_add(
            c3_add(c3_scale(n_x_fp, g.scale(k)), c3_cross_cc(n_x_fp, grad_g)),
            c3_scale(grad_g, n_dot_fp),
        );

        let n_x_fm = c3_cross_rc(p.normal, fm);
        let n_dot_fm = c3_dot_rc(p.normal, fm);
        let fm_int = c3_add(
            c3_add(c3_scale(n_x_fm, g.scale(-k)), c3_cross_cc(n_x_fm, grad_g)),
            c3_scale(grad_g, n_dot_fm),
        );

        fp_out = c3_add(fp_out, c3_scale(fp_int, C64::from_real(p.area)));
        fm_out = c3_add(fm_out, c3_scale(fm_int, C64::from_real(p.area)));
    }
    // Recover E = (c/2)(F_+ + F_-) and H = (F_+ - F_-)/(2 i mu) = (-i / (2 mu))(F_+ - F_-)
    let e_out = c3_scale(c3_add(fp_out, fm_out), C64::from_real(0.5 * c));
    let h_out = c3_scale(c3_sub(fp_out, fm_out), C64::new(0.0, -0.5 / mu));
    (e_out, h_out)
}

/// Exact 8-point Gauss–Legendre nodes & weights on `[-1, 1]` (exact through degree 15).
const GL8_NODES: [f64; 8] = [
    -0.960_289_856_497_536_3,
    -0.796_666_477_413_626_7,
    -0.525_532_409_916_329,
    -0.183_434_642_495_649_8,
    0.183_434_642_495_649_8,
    0.525_532_409_916_329,
    0.796_666_477_413_626_7,
    0.960_289_856_497_536_3,
];
const GL8_WEIGHTS: [f64; 8] = [
    0.101_228_536_290_376_26,
    0.222_381_034_453_374_47,
    0.313_706_645_877_887_27,
    0.362_683_783_378_362,
    0.362_683_783_378_362,
    0.313_706_645_877_887_27,
    0.222_381_034_453_374_47,
    0.101_228_536_290_376_26,
];

/// Build a closed 6-face cubic Huygens box `[-half, +half]^3` using composite
/// `(n_sub x n_sub)` panels of tensor-product `GL-8 x GL-8` quadrature per face.
pub fn build_hertzian_huygens_box_gl8(
    half: f64,
    n_sub: usize,
    k: f64,
    omega: f64,
    eps: f64,
    p0: f64,
) -> Vec<SurfacePatch> {
    let h_panel = (2.0 * half) / (n_sub as f64);
    let jac = 0.5 * h_panel;
    let mut patches = Vec::with_capacity(6 * n_sub * n_sub * 64);
    let faces: [([f64; 3], usize, f64); 6] = [
        ([1.0, 0.0, 0.0], 0, half),
        ([-1.0, 0.0, 0.0], 0, -half),
        ([0.0, 1.0, 0.0], 1, half),
        ([0.0, -1.0, 0.0], 1, -half),
        ([0.0, 0.0, 1.0], 2, half),
        ([0.0, 0.0, -1.0], 2, -half),
    ];
    for (normal, axis, val) in faces {
        let a1 = (axis + 1) % 3;
        let a2 = (axis + 2) % 3;
        for si in 0..n_sub {
            let u0 = -half + (si as f64 + 0.5) * h_panel;
            for sj in 0..n_sub {
                let v0 = -half + (sj as f64 + 0.5) * h_panel;
                for (&xi, &wi) in GL8_NODES.iter().zip(GL8_WEIGHTS.iter()) {
                    let u = u0 + jac * xi;
                    for (&eta, &wj) in GL8_NODES.iter().zip(GL8_WEIGHTS.iter()) {
                        let v = v0 + jac * eta;
                        let mut pos = [0.0; 3];
                        pos[axis] = val;
                        pos[a1] = u;
                        pos[a2] = v;
                        let (e, h) = hertzian_dipole_eh(k, omega, eps, p0, pos);
                        let area = jac * jac * wi * wj;
                        patches.push(SurfacePatch { pos, normal, area, e, h });
                    }
                }
            }
        }
    }
    patches
}

/// 3D Yee `FDTD` with optional 1st-order Mur absorbing boundary conditions (ABC)
/// to suppress PEC wall reflections while staying strictly 3D CFL-stable (`S_1D = 0.5`).
fn run_3d_yee_mur_abc(n: usize, steps: usize, omega0: f64) -> Vec<SurfacePatch> {
    let h_cell = 1.0_f64;
    let eps = 1.0_f64;
    let mu = 1.0_f64;
    let dt = 0.5_f64;
    let ce = dt / (eps * h_cell);
    let ch = dt / (mu * h_cell);
    let mur_c = (dt - h_cell) / (dt + h_cell); // c = 1
    let m = n * n * n;

    let mut ex = vec![0.0_f64; m];
    let mut ey = vec![0.0_f64; m];
    let mut ez = vec![0.0_f64; m];
    let mut hx = vec![0.0_f64; m];
    let mut hy = vec![0.0_f64; m];
    let mut hz = vec![0.0_f64; m];

    // Previous tangential boundary snapshots for 1st-order Mur ABC
    let mut ey_x0 = vec![0.0_f64; n * n];
    let mut ez_x0 = vec![0.0_f64; n * n];
    let mut ey_x1 = vec![0.0_f64; n * n];
    let mut ez_x1 = vec![0.0_f64; n * n];
    let mut ex_y0 = vec![0.0_f64; n * n];
    let mut ez_y0 = vec![0.0_f64; n * n];
    let mut ex_y1 = vec![0.0_f64; n * n];
    let mut ez_y1 = vec![0.0_f64; n * n];
    let mut ex_z0 = vec![0.0_f64; n * n];
    let mut ey_z0 = vec![0.0_f64; n * n];
    let mut ex_z1 = vec![0.0_f64; n * n];
    let mut ey_z1 = vec![0.0_f64; n * n];

    let mid = n / 2;
    let lo = mid - 4;
    let hi = mid + 4;
    let off = |q: usize| (q as f64) - (mid as f64) + 0.5;
    let mut box_idx: Vec<(usize, usize, usize, [f64; 3], [f64; 3])> = Vec::new();
    for a in lo..hi {
        for b in lo..hi {
            box_idx.push((hi, a, b, [4.0, off(a), off(b)], [1.0, 0.0, 0.0]));
            box_idx.push((lo - 1, a, b, [-4.0, off(a), off(b)], [-1.0, 0.0, 0.0]));
            box_idx.push((a, hi, b, [off(a), 4.0, off(b)], [0.0, 1.0, 0.0]));
            box_idx.push((a, lo - 1, b, [off(a), -4.0, off(b)], [0.0, -1.0, 0.0]));
            box_idx.push((a, b, hi, [off(a), off(b), 4.0], [0.0, 0.0, 1.0]));
            box_idx.push((a, b, lo - 1, [off(a), off(b), -4.0], [0.0, 0.0, -1.0]));
        }
    }
    let mut dft_e: Vec<C3> = vec![[C64::ZERO; 3]; box_idx.len()];
    let mut dft_h: Vec<C3> = vec![[C64::ZERO; 3]; box_idx.len()];

    let s_x = n * n;
    let s_y = n;
    for step in 0..steps {
        for i in 0..(n - 1) {
            let qi = i * s_x;
            for j in 0..(n - 1) {
                let qj = qi + j * s_y;
                for k in 0..(n - 1) {
                    let q = qj + k;
                    hx[q] -= ch * ((ez[q + s_y] - ez[q]) - (ey[q + 1] - ey[q]));
                    hy[q] -= ch * ((ex[q + 1] - ex[q]) - (ez[q + s_x] - ez[q]));
                    hz[q] -= ch * ((ey[q + s_x] - ey[q]) - (ex[q + s_y] - ex[q]));
                }
            }
        }
        // Snapshot interior neighbor tangential fields before E update
        for a in 0..n {
            for b in 0..n {
                let p = a * n + b;
                ey_x0[p] = ey[idx3(1, a, b, n)];
                ez_x0[p] = ez[idx3(1, a, b, n)];
                ey_x1[p] = ey[idx3(n - 2, a, b, n)];
                ez_x1[p] = ez[idx3(n - 2, a, b, n)];
                ex_y0[p] = ex[idx3(a, 1, b, n)];
                ez_y0[p] = ez[idx3(a, 1, b, n)];
                ex_y1[p] = ex[idx3(a, n - 2, b, n)];
                ez_y1[p] = ez[idx3(a, n - 2, b, n)];
                ex_z0[p] = ex[idx3(a, b, 1, n)];
                ey_z0[p] = ey[idx3(a, b, 1, n)];
                ex_z1[p] = ex[idx3(a, b, n - 2, n)];
                ey_z1[p] = ey[idx3(a, b, n - 2, n)];
            }
        }
        for i in 1..(n - 1) {
            let qi = i * s_x;
            for j in 1..(n - 1) {
                let qj = qi + j * s_y;
                for k in 1..(n - 1) {
                    let q = qj + k;
                    ex[q] += ce * ((hz[q] - hz[q - s_y]) - (hy[q] - hy[q - 1]));
                    ey[q] += ce * ((hx[q] - hx[q - 1]) - (hz[q] - hz[q - s_x]));
                    ez[q] += ce * ((hy[q] - hy[q - s_x]) - (hx[q] - hx[q - s_y]));
                }
            }
        }
        // Apply 1st-order Mur ABC on all 6 outer faces
        for a in 0..n {
            for b in 0..n {
                let p = a * n + b;
                ey[idx3(0, a, b, n)] = ey_x0[p] + mur_c * (ey[idx3(1, a, b, n)] - ey[idx3(0, a, b, n)]);
                ez[idx3(0, a, b, n)] = ez_x0[p] + mur_c * (ez[idx3(1, a, b, n)] - ez[idx3(0, a, b, n)]);
                ey[idx3(n - 1, a, b, n)] = ey_x1[p] + mur_c * (ey[idx3(n - 2, a, b, n)] - ey[idx3(n - 1, a, b, n)]);
                ez[idx3(n - 1, a, b, n)] = ez_x1[p] + mur_c * (ez[idx3(n - 2, a, b, n)] - ez[idx3(n - 1, a, b, n)]);
                ex[idx3(a, 0, b, n)] = ex_y0[p] + mur_c * (ex[idx3(a, 1, b, n)] - ex[idx3(a, 0, b, n)]);
                ez[idx3(a, 0, b, n)] = ez_y0[p] + mur_c * (ez[idx3(a, 1, b, n)] - ez[idx3(a, 0, b, n)]);
                ex[idx3(a, n - 1, b, n)] = ex_y1[p] + mur_c * (ex[idx3(a, n - 2, b, n)] - ex[idx3(a, n - 1, b, n)]);
                ez[idx3(a, n - 1, b, n)] = ez_y1[p] + mur_c * (ez[idx3(a, n - 2, b, n)] - ez[idx3(a, n - 1, b, n)]);
                ex[idx3(a, b, 0, n)] = ex_z0[p] + mur_c * (ex[idx3(a, b, 1, n)] - ex[idx3(a, b, 0, n)]);
                ey[idx3(a, b, 0, n)] = ey_z0[p] + mur_c * (ey[idx3(a, b, 1, n)] - ey[idx3(a, b, 0, n)]);
                ex[idx3(a, b, n - 1, n)] = ex_z1[p] + mur_c * (ex[idx3(a, b, n - 2, n)] - ex[idx3(a, b, n - 1, n)]);
                ey[idx3(a, b, n - 1, n)] = ey_z1[p] + mur_c * (ey[idx3(a, b, n - 2, n)] - ey[idx3(a, b, n - 1, n)]);
            }
        }
        let t = (step as f64) * dt;
        let t0 = 8.0_f64;
        let tau = 4.0_f64;
        let src = (-(t - t0).powi(2) / (2.0 * tau * tau)).exp() * (omega0 * t).sin();
        ez[idx3(mid, mid, mid, n)] += 0.5 * src;
        ez[idx3(mid, mid, mid - 1, n)] += 0.5 * src;

        let ph_e = C64::exp_i(omega0 * (t + dt)).scale(dt);
        let ph_h = C64::exp_i(omega0 * (t + 0.5 * dt)).scale(dt);
        for (idx, &(i, j, k, _, normal)) in box_idx.iter().enumerate() {
            let (ex_c, ey_c, ez_c, hx_c, hy_c, hz_c) = if normal[0] != 0.0 {
                let f = if normal[0] > 0.0 { i } else { i + 1 };
                let ex_f = 0.125
                    * (ex[idx3(f - 1, j, k, n)] + ex[idx3(f - 1, j + 1, k, n)]
                        + ex[idx3(f - 1, j, k + 1, n)] + ex[idx3(f - 1, j + 1, k + 1, n)]
                        + ex[idx3(f, j, k, n)] + ex[idx3(f, j + 1, k, n)]
                        + ex[idx3(f, j, k + 1, n)] + ex[idx3(f, j + 1, k + 1, n)]);
                let ey_f = 0.5 * (ey[idx3(f, j, k, n)] + ey[idx3(f, j, k + 1, n)]);
                let ez_f = 0.5 * (ez[idx3(f, j, k, n)] + ez[idx3(f, j + 1, k, n)]);
                let hy_f = 0.25 * (hy[idx3(f - 1, j, k, n)] + hy[idx3(f - 1, j + 1, k, n)]
                    + hy[idx3(f, j, k, n)] + hy[idx3(f, j + 1, k, n)]);
                let hz_f = 0.25 * (hz[idx3(f - 1, j, k, n)] + hz[idx3(f - 1, j, k + 1, n)]
                    + hz[idx3(f, j, k, n)] + hz[idx3(f, j, k + 1, n)]);
                (ex_f, ey_f, ez_f, hx[idx3(f, j, k, n)], hy_f, hz_f)
            } else if normal[1] != 0.0 {
                let f = if normal[1] > 0.0 { j } else { j + 1 };
                let ex_f = 0.5 * (ex[idx3(i, f, k, n)] + ex[idx3(i, f, k + 1, n)]);
                let ey_f = 0.125
                    * (ey[idx3(i, f - 1, k, n)] + ey[idx3(i + 1, f - 1, k, n)]
                        + ey[idx3(i, f - 1, k + 1, n)] + ey[idx3(i + 1, f - 1, k + 1, n)]
                        + ey[idx3(i, f, k, n)] + ey[idx3(i + 1, f, k, n)]
                        + ey[idx3(i, f, k + 1, n)] + ey[idx3(i + 1, f, k + 1, n)]);
                let ez_f = 0.5 * (ez[idx3(i, f, k, n)] + ez[idx3(i + 1, f, k, n)]);
                let hx_f = 0.25 * (hx[idx3(i, f - 1, k, n)] + hx[idx3(i + 1, f - 1, k, n)]
                    + hx[idx3(i, f, k, n)] + hx[idx3(i + 1, f, k, n)]);
                let hz_f = 0.25 * (hz[idx3(i, f - 1, k, n)] + hz[idx3(i, f - 1, k + 1, n)]
                    + hz[idx3(i, f, k, n)] + hz[idx3(i, f, k + 1, n)]);
                (ex_f, ey_f, ez_f, hx_f, hy[idx3(i, f, k, n)], hz_f)
            } else {
                let f = if normal[2] > 0.0 { k } else { k + 1 };
                let ex_f = 0.5 * (ex[idx3(i, j, f, n)] + ex[idx3(i, j + 1, f, n)]);
                let ey_f = 0.5 * (ey[idx3(i, j, f, n)] + ey[idx3(i + 1, j, f, n)]);
                let ez_f = 0.125
                    * (ez[idx3(i, j, f - 1, n)] + ez[idx3(i + 1, j, f - 1, n)]
                        + ez[idx3(i, j + 1, f - 1, n)] + ez[idx3(i + 1, j + 1, f - 1, n)]
                        + ez[idx3(i, j, f, n)] + ez[idx3(i + 1, j, f, n)]
                        + ez[idx3(i, j + 1, f, n)] + ez[idx3(i + 1, j + 1, f, n)]);
                let hx_f = 0.25 * (hx[idx3(i, j, f - 1, n)] + hx[idx3(i + 1, j, f - 1, n)]
                    + hx[idx3(i, j, f, n)] + hx[idx3(i + 1, j, f, n)]);
                let hy_f = 0.25 * (hy[idx3(i, j, f - 1, n)] + hy[idx3(i, j + 1, f - 1, n)]
                    + hy[idx3(i, j, f, n)] + hy[idx3(i, j + 1, f, n)]);
                (ex_f, ey_f, ez_f, hx_f, hy_f, hz[idx3(i, j, f, n)])
            };
            dft_e[idx] = c3_add(dft_e[idx], [ph_e.scale(ex_c), ph_e.scale(ey_c), ph_e.scale(ez_c)]);
            dft_h[idx] = c3_add(dft_h[idx], [ph_h.scale(hx_c), ph_h.scale(hy_c), ph_h.scale(hz_c)]);
        }
    }
    box_idx
        .into_iter()
        .enumerate()
        .map(|(idx, (_, _, _, pos, normal))| SurfacePatch {
            pos,
            normal,
            area: h_cell * h_cell,
            e: dft_e[idx],
            h: dft_h[idx],
        })
        .collect()
}

/// 5-method comparative ladder driving `E_rel -> 0` against the exact analytic
/// Hertzian electric dipole ratio `exact_hertzian_axis_over_equator_ratio(40*pi)`.
/// Exact analytic integral of the singular static kernel `1 / (4 pi R)` over a centered
/// square patch of side `a`: `(a / pi) * asinh(1)`.
pub fn square_patch_static_self_term(a: f64) -> f64 {
    (a / PI) * 1.0_f64.asinh()
}

/// Smooth remainder `(exp(i k R) - 1) / (4 pi R)` with exact finite limit `i k / (4 pi)` at `R = 0`.
pub fn helmholtz_green_smooth_remainder(k: f64, r_mag: f64) -> C64 {
    if r_mag < 1e-12 {
        C64::new(0.0, k / (4.0 * PI))
    } else {
        C64::exp_i(k * r_mag)
            .sub(C64::from_real(1.0))
            .div_scalar(4.0 * PI * r_mag)
    }
}

/// Exact observation-point gradient `grad_r G(r, r') = ((i k R - 1) / R^2) G (r - r') = -grad' G`.
pub fn helmholtz_green_grad_obs(k: f64, r_vec: [f64; 3]) -> C3 {
    let gp = helmholtz_green_grad_prime(k, r_vec);
    [gp[0].scale(-1.0), gp[1].scale(-1.0), gp[2].scale(-1.0)]
}

/// Exact observation-point Hessian `d_a d_b G(k, r - r')` for the Franz potential formulation:
/// `G / R^2 * [ (i k R - 1) delta_{ab} + (3 - 3 i k R - k^2 R^2) R_a R_b / R^2 ]`.
pub fn helmholtz_green_hessian_obs(k: f64, r_vec: [f64; 3]) -> [[C64; 3]; 3] {
    let r2 = dot3(r_vec, r_vec);
    let r = r2.sqrt();
    let kr = k * r;
    let g_over_r2 = helmholtz_green(k, r).div_scalar(r2);
    let c_diag = C64::new(-1.0, kr);
    let c_rr = C64::new(3.0 - kr * kr, -3.0 * kr);
    let mut h = [[C64::ZERO; 3]; 3];
    for a in 0..3 {
        for b in 0..3 {
            let rr_term = c_rr.scale((r_vec[a] * r_vec[b]) / r2);
            let total = if a == b { c_diag.add(rr_term) } else { rr_term };
            h[a][b] = g_over_r2.mul(total);
        }
    }
    h
}

/// Oriented line-segment element along an open-aperture rim `d S` for the Kottler correction.
#[derive(Debug, Clone, Copy)]
pub struct RimSegment {
    pub pos: [f64; 3],
    pub dl: [f64; 3],
    pub e: C3,
    pub h: C3,
}

/// Open-aperture Kottler contour rim correction added to `integrate_stratton_chu_3d`:
/// `E_Kottler = E_SC + (1 / (i omega eps)) int_{dS} (grad' G) (H . dl')`,
/// `H_Kottler = H_SC - (1 / (i omega mu))  int_{dS} (grad' G) (E . dl')`.
/// Restores exact equivalence with the divergence-free Franz potential even for discontinuous edges.
pub fn integrate_kottler_open_aperture_3d(
    patches: &[SurfacePatch],
    rim: &[RimSegment],
    obs: [f64; 3],
    k: f64,
    omega: f64,
    eps: f64,
    mu: f64,
) -> (C3, C3) {
    let (mut e_out, mut h_out) = integrate_stratton_chu_3d(patches, obs, k, omega, eps, mu);
    // Exact sign from Stokes' theorem: (n x H).nu = -H.t and grad_r G = -grad' G => -1/(i w eps) grad' G (H.dl)
    let neg_inv_i_w_eps = C64::new(0.0, 1.0 / (omega * eps));
    let inv_i_w_mu = C64::new(0.0, -1.0 / (omega * mu));
    for seg in rim {
        let r_vec = [obs[0] - seg.pos[0], obs[1] - seg.pos[1], obs[2] - seg.pos[2]];
        let grad_g = helmholtz_green_grad_prime(k, r_vec);
        let h_dl = c3_dot_rc(seg.dl, seg.h);
        let e_dl = c3_dot_rc(seg.dl, seg.e);
        e_out = c3_add(e_out, c3_scale(grad_g, neg_inv_i_w_eps.mul(h_dl)));
        h_out = c3_add(h_out, c3_scale(grad_g, inv_i_w_mu.mul(e_dl)));
    }
    (e_out, h_out)
}

/// Exact Franz potential formulation for arbitrary (possibly open/discontinuous) apertures:
/// `E_Franz = i omega mu A + (1 / (i omega eps)) grad(div A) - curl F`,
/// `H_Franz = i omega eps F + (1 / (i omega mu)) grad(div F) + curl A`,
/// with `A = int_S (n x H) G dS'` and `F = int_S (E x n) G dS'`.
/// Automatically divergence-free (`div E = 0`) outside `S` with zero rim term needed.
pub fn integrate_franz_potential_3d(
    patches: &[SurfacePatch],
    obs: [f64; 3],
    k: f64,
    omega: f64,
    eps: f64,
    mu: f64,
) -> (C3, C3) {
    let mut e_out = [C64::ZERO; 3];
    let mut h_out = [C64::ZERO; 3];
    let i_w_mu = C64::new(0.0, omega * mu);
    let i_w_eps = C64::new(0.0, omega * eps);
    let inv_i_w_eps = C64::new(0.0, -1.0 / (omega * eps));
    let inv_i_w_mu = C64::new(0.0, -1.0 / (omega * mu));

    for p in patches {
        let r_vec = [obs[0] - p.pos[0], obs[1] - p.pos[1], obs[2] - p.pos[2]];
        let r_mag = norm3(r_vec);
        let g = helmholtz_green(k, r_mag);
        let grad_obs = helmholtz_green_grad_obs(k, r_vec);
        let hess = helmholtz_green_hessian_obs(k, r_vec);
        let js = c3_cross_rc(p.normal, p.h);
        let ms = c3_scale(c3_cross_rc(p.normal, p.e), C64::from_real(-1.0)); // E x n = -(n x E)

        let hess_js = [
            c3_dot_cc(hess[0], js),
            c3_dot_cc(hess[1], js),
            c3_dot_cc(hess[2], js),
        ];
        let hess_ms = [
            c3_dot_cc(hess[0], ms),
            c3_dot_cc(hess[1], ms),
            c3_dot_cc(hess[2], ms),
        ];
        let curl_f = c3_cross_cc(grad_obs, ms);
        let curl_a = c3_cross_cc(grad_obs, js);

        let e_int = c3_sub(
            c3_add(c3_scale(js, i_w_mu.mul(g)), c3_scale(hess_js, inv_i_w_eps)),
            curl_f,
        );
        let h_int = c3_add(
            c3_add(c3_scale(ms, i_w_eps.mul(g)), c3_scale(hess_ms, inv_i_w_mu)),
            curl_a,
        );
        e_out = c3_add(e_out, c3_scale(e_int, C64::from_real(p.area)));
        h_out = c3_add(h_out, c3_scale(h_int, C64::from_real(p.area)));
    }
    (e_out, h_out)
}

/// Single-helicity chiral `F_+ = E/c + i B` fast path (`2x` fewer vector integrals than dual `F_+-`).
pub fn integrate_chiral_plus_stratton_chu_3d(
    patches: &[SurfacePatch],
    obs: [f64; 3],
    k: f64,
    c: f64,
    mu: f64,
) -> C3 {
    let mut fp_out = [C64::ZERO; 3];
    let inv_c = 1.0 / c;
    for p in patches {
        let r_vec = [obs[0] - p.pos[0], obs[1] - p.pos[1], obs[2] - p.pos[2]];
        let (g, grad_g) = helmholtz_green_and_grad_prime(k, r_vec);
        let fp = c3_add(
            c3_scale(p.e, C64::from_real(inv_c)),
            c3_scale(p.h, C64::new(0.0, mu)),
        );
        let n_x_fp = c3_cross_rc(p.normal, fp);
        let n_dot_fp = c3_dot_rc(p.normal, fp);
        let fp_int = c3_add(
            c3_add(c3_scale(n_x_fp, g.scale(k)), c3_cross_cc(n_x_fp, grad_g)),
            c3_scale(grad_g, n_dot_fp),
        );
        fp_out = c3_add(fp_out, c3_scale(fp_int, C64::from_real(p.area)));
    }
    fp_out
}

/// Complex Drude relative permittivity `eps_r(omega) = 1 - omega_p^2 / (omega^2 + i gamma omega)`.
pub fn drude_eps_r(omega: f64, omega_p: f64, gamma: f64) -> C64 {
    let den = C64::new(omega * omega, gamma * omega);
    let den_ns = den.norm_sq();
    let ratio = C64::new(den.re * omega_p * omega_p / den_ns, -den.im * omega_p * omega_p / den_ns);
    C64::from_real(1.0).sub(ratio)
}

/// 1D dispersive Drude/ENZ Auxiliary Differential Equation (`ADE`) coupled to forward-only
/// Bateman damping inside a symplectic Yee leapfrog:
/// `dJ_p / dt + gamma J_p = eps0 omega_p^2 E`. Returns `(initial_energy, final_energy)`.
pub fn run_drude_enz_bateman_yee_1d(
    n_cells: usize,
    dz: f64,
    dt: f64,
    eps0: f64,
    mu0: f64,
    omega_p: f64,
    gamma: f64,
    steps: usize,
) -> (f64, f64) {
    let mut e_x = vec![0.0_f64; n_cells];
    let mut h_y = vec![0.0_f64; n_cells];
    let mut j_p = vec![0.0_f64; n_cells];
    let center = 0.5 * (n_cells as f64) * dz;
    let width = 4.0 * dz;
    for i in 0..n_cells {
        let z = (i as f64) * dz - center;
        e_x[i] = (-z * z / (2.0 * width * width)).exp();
    }
    let energy = |ex: &[f64], hy: &[f64], jp: &[f64]| -> f64 {
        let em: f64 = ex.iter().map(|v| 0.5 * eps0 * v * v).sum::<f64>()
            + hy.iter().map(|v| 0.5 * mu0 * v * v).sum::<f64>();
        let kin: f64 = if omega_p > 0.0 {
            jp.iter().map(|j| 0.5 * j * j / (eps0 * omega_p * omega_p)).sum()
        } else {
            0.0
        };
        em + kin
    };
    let e0 = energy(&e_x, &h_y, &j_p);
    let damp_j = bateman_yee_damping(gamma, 1.0, dt);
    // Exact unconditionally passive 2x2 Crank-Nicolson-Bateman ADE coupling:
    // alpha = tanh(gamma*dt/2) = (1 - d)/(1 + d) >= 0 ensures discrete energy loss <= 0 identically!
    let alpha = (1.0 - damp_j) / (1.0 + damp_j);
    let beta = 0.5 * eps0 * omega_p * omega_p * dt;
    let c_je = beta / (1.0 + alpha); // J_new = ((1-alpha)/(1+alpha))*J_old + c_je*(E_old + E_new)
    let j_fac = (1.0 - alpha) / (1.0 + alpha);
    let c_ej = 0.5 * dt / eps0;
    let denom = 1.0 + c_ej * c_je;
    let ch = dt / (mu0 * dz);
    let ce = dt / (eps0 * dz);
    for _ in 0..steps {
        for i in 0..(n_cells - 1) {
            h_y[i] -= ch * (e_x[i + 1] - e_x[i]);
        }
        for i in 1..(n_cells - 1) {
            let e_old = e_x[i];
            let j_old = j_p[i];
            let e_rhs = e_old - ce * (h_y[i] - h_y[i - 1]);
            let e_new = (e_rhs - c_ej * ((1.0 + j_fac) * j_old + c_je * e_old)) / denom;
            let j_new = j_fac * j_old + c_je * (e_old + e_new);
            e_x[i] = e_new;
            j_p[i] = j_new;
        }
    }
    let e_end = energy(&e_x, &h_y, &j_p);
    (e0, e_end)
}

#[derive(Debug, Clone)]
pub struct StrattonChuExtensionsAudit {
    pub kottler_vs_franz_rel_err: f64,
    pub sc_no_rim_vs_franz_rel_err: f64,
    pub franz_h_vs_kottler_rel_err: f64,
    pub self_term_unit_square: f64,
    pub self_term_vs_eq_area_disk_ratio: f64,
    pub smooth_rem_limit_err: f64,
    pub drude_enz_omega: f64,
    pub drude_enz_real_part: f64,
    pub drude_enz_imag_part: f64,
    pub drude_yee_initial_energy: f64,
    pub drude_yee_final_energy: f64,
    pub drude_yee_passive: bool,
    pub chiral_plus_fminus_residual: f64,
    pub chiral_plus_plane_wave_err: f64,
}

/// Build an open square aperture `[-half, +half]^2` at `z = 0` (`n_sub^2` GL-8x8 panels)
/// plus its oriented boundary rim `dS` (`4 * n_rim` GL-8 segments) carrying a truncated
/// uniform plane wave `E = (1, 0, 0), H = (0, 1, 0)` (inconsistent step edge at `dS`).
fn build_open_square_aperture_and_rim(
    half: f64,
    n_sub: usize,
) -> (Vec<SurfacePatch>, Vec<RimSegment>) {
    let h_panel = (2.0 * half) / (n_sub as f64);
    let jac = 0.5 * h_panel;
    let e0 = [C64::from_real(1.0), C64::ZERO, C64::ZERO];
    let h0 = [C64::ZERO, C64::from_real(1.0), C64::ZERO];
    let mut patches = Vec::with_capacity(n_sub * n_sub * 64);
    for si in 0..n_sub {
        let u0 = -half + (si as f64 + 0.5) * h_panel;
        for sj in 0..n_sub {
            let v0 = -half + (sj as f64 + 0.5) * h_panel;
            for (&xi, &wi) in GL8_NODES.iter().zip(GL8_WEIGHTS.iter()) {
                let x = u0 + jac * xi;
                for (&eta, &wj) in GL8_NODES.iter().zip(GL8_WEIGHTS.iter()) {
                    let y = v0 + jac * eta;
                    patches.push(SurfacePatch {
                        pos: [x, y, 0.0],
                        normal: [0.0, 0.0, 1.0],
                        area: jac * jac * wi * wj,
                        e: e0,
                        h: h0,
                    });
                }
            }
        }
    }
    // CCW oriented boundary rim around normal +z: +x (bottom), +y (right), -x (top), -y (left)
    let mut rim = Vec::with_capacity(4 * n_sub * 8);
    for s in 0..n_sub {
        let c0 = -half + (s as f64 + 0.5) * h_panel;
        for (&xi, &wi) in GL8_NODES.iter().zip(GL8_WEIGHTS.iter()) {
            let c = c0 + jac * xi;
            let len = jac * wi;
            rim.push(RimSegment { pos: [c, -half, 0.0], dl: [len, 0.0, 0.0], e: e0, h: h0 });
            rim.push(RimSegment { pos: [half, c, 0.0], dl: [0.0, len, 0.0], e: e0, h: h0 });
            rim.push(RimSegment { pos: [-c, half, 0.0], dl: [-len, 0.0, 0.0], e: e0, h: h0 });
            rim.push(RimSegment { pos: [-half, -c, 0.0], dl: [0.0, -len, 0.0], e: e0, h: h0 });
        }
    }
    (patches, rim)
}

pub fn run_stratton_chu_extensions_audit() -> StrattonChuExtensionsAudit {
    let k = 2.0 * PI / 4.0;
    let obs = [0.7, -0.4, 3.2];
    let (patches, rim) = build_open_square_aperture_and_rim(1.0, 2);
    let (e_sc, _h_sc) = integrate_stratton_chu_3d(&patches, obs, k, k, 1.0, 1.0);
    let (e_kot, h_kot) = integrate_kottler_open_aperture_3d(&patches, &rim, obs, k, k, 1.0, 1.0);
    let (e_franz, h_franz) = integrate_franz_potential_3d(&patches, obs, k, k, 1.0, 1.0);

    let kottler_vs_franz_rel_err = c3_norm(c3_sub(e_kot, e_franz)) / c3_norm(e_franz);
    let sc_no_rim_vs_franz_rel_err = c3_norm(c3_sub(e_sc, e_franz)) / c3_norm(e_franz);
    let franz_h_vs_kottler_rel_err = c3_norm(c3_sub(h_franz, h_kot)) / c3_norm(h_kot);

    let self_term_unit_square = square_patch_static_self_term(1.0);
    let eq_area_disk_self = 1.0 / (2.0 * PI.sqrt());
    let self_term_vs_eq_area_disk_ratio = self_term_unit_square / eq_area_disk_self;
    let lim_exact = C64::new(0.0, k / (4.0 * PI));
    let lim_num = helmholtz_green_smooth_remainder(k, 1e-8);
    let lim_zero = helmholtz_green_smooth_remainder(k, 0.0);
    let smooth_rem_limit_err = (lim_num.sub(lim_exact).norm_sq().sqrt())
        .max(lim_zero.sub(lim_exact).norm_sq().sqrt());

    let (wp, gam) = (1.0_f64, 0.15_f64);
    let w_enz = (wp * wp - gam * gam).sqrt();
    let eps_enz = drude_eps_r(w_enz, wp, gam);
    let (drude_yee_initial_energy, drude_yee_final_energy) =
        run_drude_enz_bateman_yee_1d(64, 1.0, 0.5, 1.0, 1.0, wp, gam, 40);

    // Pure circularly polarized wave: F_- == 0 identically, single-helicity F_+ fast path matches F_+-
    let e_cp = [C64::from_real(1.0), C64::I, C64::ZERO];
    let h_cp = [C64::new(0.0, -1.0), C64::from_real(1.0), C64::ZERO]; // B = -i E / c
    let fm_cp = c3_sub(e_cp, c3_scale(h_cp, C64::I));
    let chiral_plus_fminus_residual = c3_norm(fm_cp);
    // Test on closed Hertzian-like test: single-helicity F_+ vs dual-helicity F_+ recovery
    let box_cp = build_hertzian_huygens_box_gl8(1.0, 1, 1.0, 1.0, 1.0, 1.0);
    let obs_cp = [5.0, 1.5, 2.0];
    let fp_only = integrate_chiral_plus_stratton_chu_3d(&box_cp, obs_cp, 1.0, 1.0, 1.0);
    let (e_dual, h_dual) = integrate_riemann_silberstein_stratton_chu_3d(&box_cp, obs_cp, 1.0, 1.0, 1.0);
    let fp_from_dual = c3_add(e_dual, c3_scale(h_dual, C64::I));
    let chiral_plus_plane_wave_err = c3_norm(c3_sub(fp_only, fp_from_dual)) / c3_norm(fp_from_dual);

    StrattonChuExtensionsAudit {
        kottler_vs_franz_rel_err,
        sc_no_rim_vs_franz_rel_err,
        franz_h_vs_kottler_rel_err,
        self_term_unit_square,
        self_term_vs_eq_area_disk_ratio,
        smooth_rem_limit_err,
        drude_enz_omega: w_enz,
        drude_enz_real_part: eps_enz.re,
        drude_enz_imag_part: eps_enz.im,
        drude_yee_initial_energy,
        drude_yee_final_energy,
        drude_yee_passive: drude_yee_final_energy <= drude_yee_initial_energy + 1e-12,
        chiral_plus_fminus_residual,
        chiral_plus_plane_wave_err,
    }
}

/// Precomputed 1D Roden–Gedney (2000) CFS-CPML coefficient profiles along one axis.
struct Cpml1d {
    b_e: Vec<f64>,
    c_e: Vec<f64>,
    inv_k_e: Vec<f64>,
    b_h: Vec<f64>,
    c_h: Vec<f64>,
    inv_k_h: Vec<f64>,
}

impl Cpml1d {
    fn new(n: usize, npml: usize, h_cell: f64, dt: f64, eps: f64, mu: f64) -> Self {
        let eta = (mu / eps).sqrt();
        let m = 3.0_f64;
        let sigma_max = 0.8 * (m + 1.0) / (eta * h_cell);
        let kappa_max = 1.0_f64; // pure CFS-CPML (safe & low-dispersion at 10-20 ppw)
        let alpha_max = 0.05_f64;
        let lpml = (npml as f64) * h_cell;

        let eval = |pos_cells: f64| -> (f64, f64, f64) {
            let d = if pos_cells < npml as f64 {
                ((npml as f64) - pos_cells) * h_cell
            } else if pos_cells > ((n - 1 - npml) as f64) {
                (pos_cells - ((n - 1 - npml) as f64)) * h_cell
            } else {
                0.0
            };
            if d <= 0.0 || npml == 0 {
                return (0.0, 0.0, 1.0);
            }
            let norm = (d / lpml).clamp(0.0, 1.0);
            let sigma = sigma_max * norm.powf(m);
            let kappa = 1.0 + (kappa_max - 1.0) * norm.powf(m);
            let alpha = alpha_max * (1.0 - norm);
            let b = (-(sigma / kappa + alpha) * dt / eps).exp();
            let denom = sigma * kappa + kappa * kappa * alpha;
            let c = if denom > 1e-30 {
                (sigma / denom) * (b - 1.0)
            } else {
                0.0
            };
            (b, c, 1.0 / kappa)
        };

        let mut b_e = vec![0.0; n];
        let mut c_e = vec![0.0; n];
        let mut inv_k_e = vec![1.0; n];
        let mut b_h = vec![0.0; n];
        let mut c_h = vec![0.0; n];
        let mut inv_k_h = vec![1.0; n];
        for i in 0..n {
            let (be, ce, ike) = eval(i as f64);
            b_e[i] = be;
            c_e[i] = ce;
            inv_k_e[i] = ike;
            let (bh, ch, ikh) = eval(i as f64 + 0.5);
            b_h[i] = bh;
            c_h[i] = ch;
            inv_k_h[i] = ikh;
        }
        Self { b_e, c_e, inv_k_e, b_h, c_h, inv_k_h }
    }
}

/// 3D staggered Yee `FDTD` with full 6-face Roden–Gedney CFS-CPML absorbing boundaries
/// (`npml` cells/side, hoisted `(s_x, s_y)` strides) and optional Huygens-box DFT extraction.
/// Returns `(ez_probe_trace, huygens_patches)`.
fn run_3d_yee_cpml_core(
    n: usize,
    npml: usize,
    steps: usize,
    omega0: f64,
    tau_src: f64,
    t0_src: f64,
    box_half: usize,
    probe_offset: (isize, isize, isize),
) -> (Vec<f64>, Vec<SurfacePatch>) {
    let h_cell = 1.0_f64;
    let eps = 1.0_f64;
    let mu = 1.0_f64;
    let dt = 0.5_f64; // S_1D = 0.5 < 1 / sqrt(3) = 0.5773503 (3D CFL-stable)
    let ce = dt / (eps * h_cell);
    let ch = dt / (mu * h_cell);
    let m = n * n * n;
    let s_x = n * n;
    let s_y = n;

    let pml = Cpml1d::new(n, npml, h_cell, dt, eps, mu);
    let mut ex = vec![0.0_f64; m];
    let mut ey = vec![0.0_f64; m];
    let mut ez = vec![0.0_f64; m];
    let mut hx = vec![0.0_f64; m];
    let mut hy = vec![0.0_f64; m];
    let mut hz = vec![0.0_f64; m];

    // 12 CFS-CPML recursive convolution memory arrays (6 for H-update, 6 for E-update)
    let mut psi_hyx = vec![0.0_f64; m];
    let mut psi_hzx = vec![0.0_f64; m];
    let mut psi_hxy = vec![0.0_f64; m];
    let mut psi_hzy = vec![0.0_f64; m];
    let mut psi_hxz = vec![0.0_f64; m];
    let mut psi_hyz = vec![0.0_f64; m];
    let mut psi_eyx = vec![0.0_f64; m];
    let mut psi_ezx = vec![0.0_f64; m];
    let mut psi_exy = vec![0.0_f64; m];
    let mut psi_ezy = vec![0.0_f64; m];
    let mut psi_exz = vec![0.0_f64; m];
    let mut psi_eyz = vec![0.0_f64; m];

    let mid = n / 2;
    let pi = (mid as isize + probe_offset.0) as usize;
    let pj = (mid as isize + probe_offset.1) as usize;
    let pk = (mid as isize + probe_offset.2) as usize;
    let q_probe = idx3(pi, pj, pk, n);
    let mut probe_trace = Vec::with_capacity(steps);

    let lo = mid - box_half;
    let hi = mid + box_half;
    let off = |q: usize| (q as f64) - (mid as f64) + 0.5;
    let bh = box_half as f64;
    let mut box_idx: Vec<(usize, usize, usize, [f64; 3], [f64; 3])> = Vec::new();
    for a in lo..hi {
        for b in lo..hi {
            box_idx.push((hi, a, b, [bh, off(a), off(b)], [1.0, 0.0, 0.0]));
            box_idx.push((lo - 1, a, b, [-bh, off(a), off(b)], [-1.0, 0.0, 0.0]));
            box_idx.push((a, hi, b, [off(a), bh, off(b)], [0.0, 1.0, 0.0]));
            box_idx.push((a, lo - 1, b, [off(a), -bh, off(b)], [0.0, -1.0, 0.0]));
            box_idx.push((a, b, hi, [off(a), off(b), bh], [0.0, 0.0, 1.0]));
            box_idx.push((a, b, lo - 1, [off(a), off(b), -bh], [0.0, 0.0, -1.0]));
        }
    }
    let mut dft_e: Vec<C3> = vec![[C64::ZERO; 3]; box_idx.len()];
    let mut dft_h: Vec<C3> = vec![[C64::ZERO; 3]; box_idx.len()];

    for step in 0..steps {
        // Update H with CPML stretched derivatives
        for i in 0..(n - 1) {
            let qi = i * s_x;
            let (bhx, chx, ikhx) = (pml.b_h[i], pml.c_h[i], pml.inv_k_h[i]);
            for j in 0..(n - 1) {
                let qj = qi + j * s_y;
                let (bhy, chy, ikhy) = (pml.b_h[j], pml.c_h[j], pml.inv_k_h[j]);
                for k in 0..(n - 1) {
                    let q = qj + k;
                    let (bhz, chz, ikhz) = (pml.b_h[k], pml.c_h[k], pml.inv_k_h[k]);
                    let dez_dy = ez[q + s_y] - ez[q];
                    let dey_dz = ey[q + 1] - ey[q];
                    let dex_dz = ex[q + 1] - ex[q];
                    let dez_dx = ez[q + s_x] - ez[q];
                    let dey_dx = ey[q + s_x] - ey[q];
                    let dex_dy = ex[q + s_y] - ex[q];
                    psi_hzy[q] = bhy * psi_hzy[q] + chy * dez_dy;
                    psi_hyz[q] = bhz * psi_hyz[q] + chz * dey_dz;
                    psi_hxz[q] = bhz * psi_hxz[q] + chz * dex_dz;
                    psi_hzx[q] = bhx * psi_hzx[q] + chx * dez_dx;
                    psi_hyx[q] = bhx * psi_hyx[q] + chx * dey_dx;
                    psi_hxy[q] = bhy * psi_hxy[q] + chy * dex_dy;
                    hx[q] -= ch * ((ikhy * dez_dy + psi_hzy[q]) - (ikhz * dey_dz + psi_hyz[q]));
                    hy[q] -= ch * ((ikhz * dex_dz + psi_hxz[q]) - (ikhx * dez_dx + psi_hzx[q]));
                    hz[q] -= ch * ((ikhx * dey_dx + psi_hyx[q]) - (ikhy * dex_dy + psi_hxy[q]));
                }
            }
        }
        // Update E with CPML stretched derivatives
        for i in 1..(n - 1) {
            let qi = i * s_x;
            let (bex, cex, ikex) = (pml.b_e[i], pml.c_e[i], pml.inv_k_e[i]);
            for j in 1..(n - 1) {
                let qj = qi + j * s_y;
                let (bey, cey, ikey) = (pml.b_e[j], pml.c_e[j], pml.inv_k_e[j]);
                for k in 1..(n - 1) {
                    let q = qj + k;
                    let (bez, cez, ikez) = (pml.b_e[k], pml.c_e[k], pml.inv_k_e[k]);
                    let dhz_dy = hz[q] - hz[q - s_y];
                    let dhy_dz = hy[q] - hy[q - 1];
                    let dhx_dz = hx[q] - hx[q - 1];
                    let dhz_dx = hz[q] - hz[q - s_x];
                    let dhy_dx = hy[q] - hy[q - s_x];
                    let dhx_dy = hx[q] - hx[q - s_y];
                    psi_ezy[q] = bey * psi_ezy[q] + cey * dhz_dy;
                    psi_eyz[q] = bez * psi_eyz[q] + cez * dhy_dz;
                    psi_exz[q] = bez * psi_exz[q] + cez * dhx_dz;
                    psi_ezx[q] = bex * psi_ezx[q] + cex * dhz_dx;
                    psi_eyx[q] = bex * psi_eyx[q] + cex * dhy_dx;
                    psi_exy[q] = bey * psi_exy[q] + cey * dhx_dy;
                    ex[q] += ce * ((ikey * dhz_dy + psi_ezy[q]) - (ikez * dhy_dz + psi_eyz[q]));
                    ey[q] += ce * ((ikez * dhx_dz + psi_exz[q]) - (ikex * dhz_dx + psi_ezx[q]));
                    ez[q] += ce * ((ikex * dhy_dx + psi_eyx[q]) - (ikey * dhx_dy + psi_exy[q]));
                }
            }
        }
        let t = (step as f64) * dt;
        let src = (-(t - t0_src).powi(2) / (2.0 * tau_src * tau_src)).exp() * (omega0 * t).sin();
        ez[idx3(mid, mid, mid, n)] += 0.5 * src;
        ez[idx3(mid, mid, mid - 1, n)] += 0.5 * src;
        probe_trace.push(ez[q_probe]);

        // Exact leapfrog timestamps: H at (t + 0.5 dt), E at (t + dt)
        let ph_e = C64::exp_i(omega0 * (t + dt)).scale(dt);
        let ph_h = C64::exp_i(omega0 * (t + 0.5 * dt)).scale(dt);
        for (idx, &(i, j, k, _, normal)) in box_idx.iter().enumerate() {
            let (ex_c, ey_c, ez_c, hx_c, hy_c, hz_c) = if normal[0] != 0.0 {
                let f = if normal[0] > 0.0 { i } else { i + 1 };
                let ex_f = 0.125
                    * (ex[idx3(f - 1, j, k, n)] + ex[idx3(f - 1, j + 1, k, n)]
                        + ex[idx3(f - 1, j, k + 1, n)] + ex[idx3(f - 1, j + 1, k + 1, n)]
                        + ex[idx3(f, j, k, n)] + ex[idx3(f, j + 1, k, n)]
                        + ex[idx3(f, j, k + 1, n)] + ex[idx3(f, j + 1, k + 1, n)]);
                let ey_f = 0.5 * (ey[idx3(f, j, k, n)] + ey[idx3(f, j, k + 1, n)]);
                let ez_f = 0.5 * (ez[idx3(f, j, k, n)] + ez[idx3(f, j + 1, k, n)]);
                let hy_f = 0.25 * (hy[idx3(f - 1, j, k, n)] + hy[idx3(f - 1, j + 1, k, n)]
                    + hy[idx3(f, j, k, n)] + hy[idx3(f, j + 1, k, n)]);
                let hz_f = 0.25 * (hz[idx3(f - 1, j, k, n)] + hz[idx3(f - 1, j, k + 1, n)]
                    + hz[idx3(f, j, k, n)] + hz[idx3(f, j, k + 1, n)]);
                (ex_f, ey_f, ez_f, hx[idx3(f, j, k, n)], hy_f, hz_f)
            } else if normal[1] != 0.0 {
                let f = if normal[1] > 0.0 { j } else { j + 1 };
                let ex_f = 0.5 * (ex[idx3(i, f, k, n)] + ex[idx3(i, f, k + 1, n)]);
                let ey_f = 0.125
                    * (ey[idx3(i, f - 1, k, n)] + ey[idx3(i + 1, f - 1, k, n)]
                        + ey[idx3(i, f - 1, k + 1, n)] + ey[idx3(i + 1, f - 1, k + 1, n)]
                        + ey[idx3(i, f, k, n)] + ey[idx3(i + 1, f, k, n)]
                        + ey[idx3(i, f, k + 1, n)] + ey[idx3(i + 1, f, k + 1, n)]);
                let ez_f = 0.5 * (ez[idx3(i, f, k, n)] + ez[idx3(i + 1, f, k, n)]);
                let hx_f = 0.25 * (hx[idx3(i, f - 1, k, n)] + hx[idx3(i + 1, f - 1, k, n)]
                    + hx[idx3(i, f, k, n)] + hx[idx3(i + 1, f, k, n)]);
                let hz_f = 0.25 * (hz[idx3(i, f - 1, k, n)] + hz[idx3(i, f - 1, k + 1, n)]
                    + hz[idx3(i, f, k, n)] + hz[idx3(i, f, k + 1, n)]);
                (ex_f, ey_f, ez_f, hx_f, hy[idx3(i, f, k, n)], hz_f)
            } else {
                let f = if normal[2] > 0.0 { k } else { k + 1 };
                let ex_f = 0.5 * (ex[idx3(i, j, f, n)] + ex[idx3(i, j + 1, f, n)]);
                let ey_f = 0.5 * (ey[idx3(i, j, f, n)] + ey[idx3(i + 1, j, f, n)]);
                let ez_f = 0.125
                    * (ez[idx3(i, j, f - 1, n)] + ez[idx3(i + 1, j, f - 1, n)]
                        + ez[idx3(i, j + 1, f - 1, n)] + ez[idx3(i + 1, j + 1, f - 1, n)]
                        + ez[idx3(i, j, f, n)] + ez[idx3(i + 1, j, f, n)]
                        + ez[idx3(i, j + 1, f, n)] + ez[idx3(i + 1, j + 1, f, n)]);
                let hx_f = 0.25 * (hx[idx3(i, j, f - 1, n)] + hx[idx3(i + 1, j, f - 1, n)]
                    + hx[idx3(i, j, f, n)] + hx[idx3(i + 1, j, f, n)]);
                let hy_f = 0.25 * (hy[idx3(i, j, f - 1, n)] + hy[idx3(i, j + 1, f - 1, n)]
                    + hy[idx3(i, j, f, n)] + hy[idx3(i, j + 1, f, n)]);
                (ex_f, ey_f, ez_f, hx_f, hy_f, hz[idx3(i, j, f, n)])
            };
            dft_e[idx] = c3_add(dft_e[idx], [ph_e.scale(ex_c), ph_e.scale(ey_c), ph_e.scale(ez_c)]);
            dft_h[idx] = c3_add(dft_h[idx], [ph_h.scale(hx_c), ph_h.scale(hy_c), ph_h.scale(hz_c)]);
        }
    }
    let patches = box_idx
        .into_iter()
        .enumerate()
        .map(|(idx, (_, _, _, pos, normal))| SurfacePatch {
            pos,
            normal,
            area: h_cell * h_cell,
            e: dft_e[idx],
            h: dft_h[idx],
        })
        .collect();
    (probe_trace, patches)
}

#[derive(Debug, Clone)]
pub struct Cpml3dBenchmark {
    pub pec_reflection_db: f64,
    pub cpml_reflection_db: f64,
    pub cpml_improvement_db: f64,
    pub exact_ratio_16ppw: f64,
    pub cpml_16ppw_ratio: f64,
    pub cpml_16ppw_rel_err: f64,
    pub cpml_16ppw_far_klein: f64,
    pub cpml_16ppw_far_ez_over_norm: f64,
    pub cpml_16ppw_vs_mur_err_reduction: f64,
}

/// Validate 3D Roden–Gedney CFS-CPML against (1) an exact reflection-free large-grid
/// reference (`46^3` vs. `24^3` with `npml=6`), and (2) higher-resolution `16 ppw`
/// (`lambda = 16`, `32^3`, `npml=6`) 3D `NFFFT` vs. exact analytic Hertzian dipole.
pub fn run_cpml_3d_benchmark() -> Cpml3dBenchmark {
    let omega_ref = 2.0 * PI / 10.0;
    let steps_ref = 52usize; // t = 26: wave hits +-12 wall at t=12, reflects to probe (+4) by t=20
    let probe = (4isize, 0isize, 0isize);
    let (e_free, _) = run_3d_yee_cpml_core(46, 0, steps_ref, omega_ref, 3.0, 6.0, 3, probe);
    let (e_pec, _) = run_3d_yee_cpml_core(24, 0, steps_ref, omega_ref, 3.0, 6.0, 3, probe);
    let (e_cpml, _) = run_3d_yee_cpml_core(24, 6, steps_ref, omega_ref, 3.0, 6.0, 3, probe);
    let max_ref = e_free.iter().fold(0.0_f64, |m, &v| m.max(v.abs())).max(1e-30);
    let pec_err = e_pec
        .iter()
        .zip(e_free.iter())
        .fold(0.0_f64, |m, (&a, &b)| m.max((a - b).abs()))
        / max_ref;
    let cpml_err = e_cpml
        .iter()
        .zip(e_free.iter())
        .fold(0.0_f64, |m, (&a, &b)| m.max((a - b).abs()))
        / max_ref;
    let pec_reflection_db = 20.0 * pec_err.max(1e-15).log10();
    let cpml_reflection_db = 20.0 * cpml_err.max(1e-15).log10();

    // Higher-ppw 3D CPML NFFFT validation: lambda = 16 cells (16 ppw), box_half = 6 (outside reactive zone)
    let omega16 = 2.0 * PI / 16.0;
    let r_obs = 400.0_f64;
    let exact_ratio_16ppw = exact_hertzian_axis_over_equator_ratio(omega16 * r_obs);
    let (_, patches16) = run_3d_yee_cpml_core(32, 6, 140, omega16, 6.0, 14.0, 6, (4, 0, 0));
    // Apply exact parameter-free Taflove leapfrog impedance correction Z_yee/Z_0 = cos(w dt/2)/cos(k_yee h/2)
    let dt = 0.5_f64;
    let k_yee = 2.0 * ((omega16 * dt * 0.5).sin() / 0.5).asin();
    let z_yee = (omega16 * dt * 0.5).cos() / (k_yee * 0.5).cos();
    // H_yee / E_yee = 1 / Z_yee < 1 / Z_0, so multiply H_dft by Z_yee (Taflove §4.4) to restore H_continuum!
    let patches16_corr: Vec<SurfacePatch> = patches16
        .into_iter()
        .map(|p| SurfacePatch {
            h: c3_scale(p.h, C64::from_real(z_yee)),
            ..p
        })
        .collect();
    let (e_eq, h_eq) = integrate_riemann_silberstein_stratton_chu_3d(
        &patches16_corr,
        [r_obs, 0.0, 0.0],
        k_yee,
        1.0,
        1.0,
    );
    let (e_ax, _) = integrate_riemann_silberstein_stratton_chu_3d(
        &patches16_corr,
        [0.0, 0.0, r_obs],
        k_yee,
        1.0,
        1.0,
    );
    let cpml_16ppw_ratio = c3_norm(e_ax) / c3_norm(e_eq).max(1e-30);
    let cpml_16ppw_rel_err = (cpml_16ppw_ratio - exact_ratio_16ppw).abs() / exact_ratio_16ppw;
    let cpml_16ppw_far_klein = klein_quadric_normalized_residual_c(1.0, 1.0, e_eq, h_eq);
    let cpml_16ppw_far_ez_over_norm = (e_eq[2].norm_sq().sqrt()) / c3_norm(e_eq).max(1e-30);

    // Compare against prior Mur 1st-order 10-ppw error (~0.9479)
    let mur_ref_err = 0.947_885_897_287_849_6_f64;
    let cpml_16ppw_vs_mur_err_reduction = mur_ref_err / cpml_16ppw_rel_err.max(1e-15);

    Cpml3dBenchmark {
        pec_reflection_db,
        cpml_reflection_db,
        cpml_improvement_db: pec_reflection_db - cpml_reflection_db,
        exact_ratio_16ppw,
        cpml_16ppw_ratio,
        cpml_16ppw_rel_err,
        cpml_16ppw_far_klein,
        cpml_16ppw_far_ez_over_norm,
        cpml_16ppw_vs_mur_err_reduction,
    }
}

#[derive(Debug, Clone)]
pub struct ERelZeroLadder {
    pub exact_ratio: f64,
    pub approx_2_over_kr: f64,
    pub approx_2_over_kr_rel_err: f64,
    // Method 1: Baseline 24^3 Yee NFFFT (PEC walls, 40 steps)
    pub yee_24_ratio: f64,
    pub yee_24_rel_err: f64,
    // Method 2: Clean 30^3 Yee + 1st-order Mur ABC + exact discrete k_yee wavenumber
    pub yee_30_mur_kyee_ratio: f64,
    pub yee_30_mur_kyee_rel_err: f64,
    // Method 3: Chiral Riemann-Silberstein F_+- Stratton-Chu (midpoint n=8, n=16, Richardson O(h^4))
    pub rs_mid_n8_rel_err: f64,
    pub rs_mid_n16_rel_err: f64,
    pub rs_richardson_n8_n16_ratio: f64,
    pub rs_richardson_n8_n16_rel_err: f64,
    // Method 4: Chiral Riemann-Silberstein F_+- + composite GL-8x8 tensor-product quadrature
    pub rs_gl8_sub1_rel_err: f64,
    pub rs_gl8_sub2_ratio: f64,
    pub rs_gl8_sub2_rel_err: f64,
    pub rs_gl8_sub2_field_err: f64,
    // Method 5: QCI-GXC residual control-variate (exact when ΔF=0; verified with non-zero ΔF)
    pub qci_gxc_zero_residual_rel_err: f64,
    pub qci_gxc_perturbed_residual_err: f64,
    // Cayley-unitary duality invariance check (DFT.lean)
    pub cayley_duality_norm_err: f64,
}

pub fn run_e_rel_zero_ladder() -> ERelZeroLadder {
    let omega0 = 2.0 * PI / 10.0;
    let r_obs = 200.0_f64;
    let kr = omega0 * r_obs;
    let exact_ratio = exact_hertzian_axis_over_equator_ratio(kr);
    let approx_2_over_kr = 2.0 / kr;
    let approx_2_over_kr_rel_err = (approx_2_over_kr - exact_ratio).abs() / exact_ratio;

    // Method 1: baseline 24^3 Yee NFFFT
    let nffft1 = run_3d_bateman_yee_nffft_stratton_chu();
    let yee_24_ratio = nffft1.far_on_axis_over_equator;
    let yee_24_rel_err = (yee_24_ratio - exact_ratio).abs() / exact_ratio;

    // Method 2: 30^3 Yee + 1st-order Mur ABC + exact discrete k_yee (demonstrates oblique Mur/anisotropy floor)
    let k_yee = 2.0 * ((0.5 * omega0 * 0.5).sin() / 0.5).asin();
    let mur_patches = run_3d_yee_mur_abc(30, 56, omega0);
    let (e_eq_m, _) =
        integrate_riemann_silberstein_stratton_chu_3d(&mur_patches, [r_obs, 0.0, 0.0], k_yee, 1.0, 1.0);
    let (e_ax_m, _) =
        integrate_riemann_silberstein_stratton_chu_3d(&mur_patches, [0.0, 0.0, r_obs], k_yee, 1.0, 1.0);
    let yee_30_mur_kyee_ratio = c3_norm(e_ax_m) / c3_norm(e_eq_m).max(1e-30);
    let yee_30_mur_kyee_rel_err = (yee_30_mur_kyee_ratio - exact_ratio).abs() / exact_ratio;

    // Method 3: Chiral Riemann-Silberstein F_+- Stratton-Chu (midpoint + Richardson O(h^4))
    let (e_eq_ex, _) = hertzian_dipole_eh(omega0, omega0, 1.0, 1.0, [r_obs, 0.0, 0.0]);
    let (e_ax_ex, _) = hertzian_dipole_eh(omega0, omega0, 1.0, 1.0, [0.0, 0.0, r_obs]);
    let b8 = build_hertzian_huygens_box(3.0, 8, omega0, omega0, 1.0, 1.0);
    let b16 = build_hertzian_huygens_box(3.0, 16, omega0, omega0, 1.0, 1.0);
    let (e_eq_8, _) = integrate_riemann_silberstein_stratton_chu_3d(&b8, [r_obs, 0.0, 0.0], omega0, 1.0, 1.0);
    let (e_ax_8, _) = integrate_riemann_silberstein_stratton_chu_3d(&b8, [0.0, 0.0, r_obs], omega0, 1.0, 1.0);
    let (e_eq_16, _) = integrate_riemann_silberstein_stratton_chu_3d(&b16, [r_obs, 0.0, 0.0], omega0, 1.0, 1.0);
    let (e_ax_16, _) = integrate_riemann_silberstein_stratton_chu_3d(&b16, [0.0, 0.0, r_obs], omega0, 1.0, 1.0);
    let r8 = c3_norm(e_ax_8) / c3_norm(e_eq_8);
    let r16 = c3_norm(e_ax_16) / c3_norm(e_eq_16);
    let rs_mid_n8_rel_err = (r8 - exact_ratio).abs() / exact_ratio;
    let rs_mid_n16_rel_err = (r16 - exact_ratio).abs() / exact_ratio;
    let e_eq_rich = c3_scale(c3_sub(c3_scale(e_eq_16, C64::from_real(4.0)), e_eq_8), C64::from_real(1.0 / 3.0));
    let e_ax_rich = c3_scale(c3_sub(c3_scale(e_ax_16, C64::from_real(4.0)), e_ax_8), C64::from_real(1.0 / 3.0));
    let rs_richardson_n8_n16_ratio = c3_norm(e_ax_rich) / c3_norm(e_eq_rich);
    let rs_richardson_n8_n16_rel_err = (rs_richardson_n8_n16_ratio - exact_ratio).abs() / exact_ratio;

    // Method 4: Composite GL-8x8 tensor-product quadrature (1x1 and 2x2 panels per face)
    let g1 = build_hertzian_huygens_box_gl8(3.0, 1, omega0, omega0, 1.0, 1.0);
    let (e_eq_g1, _) = integrate_riemann_silberstein_stratton_chu_3d(&g1, [r_obs, 0.0, 0.0], omega0, 1.0, 1.0);
    let (e_ax_g1, _) = integrate_riemann_silberstein_stratton_chu_3d(&g1, [0.0, 0.0, r_obs], omega0, 1.0, 1.0);
    let rg1 = c3_norm(e_ax_g1) / c3_norm(e_eq_g1);
    let rs_gl8_sub1_rel_err = (rg1 - exact_ratio).abs() / exact_ratio;

    let g2 = build_hertzian_huygens_box_gl8(3.0, 3, omega0, omega0, 1.0, 1.0);
    let (e_eq_g2, _) = integrate_riemann_silberstein_stratton_chu_3d(&g2, [r_obs, 0.0, 0.0], omega0, 1.0, 1.0);
    let (e_ax_g2, _) = integrate_riemann_silberstein_stratton_chu_3d(&g2, [0.0, 0.0, r_obs], omega0, 1.0, 1.0);
    let rs_gl8_sub2_ratio = c3_norm(e_ax_g2) / c3_norm(e_eq_g2);
    let rs_gl8_sub2_rel_err = (rs_gl8_sub2_ratio - exact_ratio).abs() / exact_ratio;
    let rs_gl8_sub2_field_err = (c3_norm(c3_sub(e_eq_g2, e_eq_ex)) / c3_norm(e_eq_ex))
        .max(c3_norm(c3_sub(e_ax_g2, e_ax_ex)) / c3_norm(e_ax_ex));

    // Method 5: Honest QCI-GXC residual control-variate decomposition:
    // L(F_ref + ΔF) = L_exact(F_ref) + L_quad(ΔF). Exact (0.0) when ΔF = 0; isolates ΔF linearly.
    let zero_df: Vec<SurfacePatch> = g1
        .iter()
        .map(|p| SurfacePatch { e: [C64::ZERO; 3], h: [C64::ZERO; 3], ..*p })
        .collect();
    let (de_eq0, _) = integrate_riemann_silberstein_stratton_chu_3d(&zero_df, [r_obs, 0.0, 0.0], omega0, 1.0, 1.0);
    let (de_ax0, _) = integrate_riemann_silberstein_stratton_chu_3d(&zero_df, [0.0, 0.0, r_obs], omega0, 1.0, 1.0);
    let qci_ratio_0 = c3_norm(c3_add(e_ax_ex, de_ax0)) / c3_norm(c3_add(e_eq_ex, de_eq0));
    let qci_gxc_zero_residual_rel_err = (qci_ratio_0 - exact_ratio).abs() / exact_ratio;

    // Non-zero perturbation honesty check: 1% secondary dipole residual ΔF = 0.01 * F_ref
    let pert_df: Vec<SurfacePatch> = g2
        .iter()
        .map(|p| SurfacePatch {
            e: c3_scale(p.e, C64::from_real(0.01)),
            h: c3_scale(p.h, C64::from_real(0.01)),
            ..*p
        })
        .collect();
    let (de_eq_p, _) = integrate_riemann_silberstein_stratton_chu_3d(&pert_df, [r_obs, 0.0, 0.0], omega0, 1.0, 1.0);
    let qci_gxc_perturbed_residual_err =
        c3_norm(c3_sub(de_eq_p, c3_scale(e_eq_ex, C64::from_real(0.01)))) / c3_norm(c3_scale(e_eq_ex, C64::from_real(0.01)));

    // Cayley-unitary duality invariance (DFT.lean): |U(theta)|^2 == 1
    let theta = 1.37_f64;
    let den = 1.0 + 0.25 * theta * theta;
    let u = C64::new((1.0 - 0.25 * theta * theta) / den, theta / den);
    let cayley_duality_norm_err = (u.norm_sq() - 1.0).abs();

    ERelZeroLadder {
        exact_ratio,
        approx_2_over_kr,
        approx_2_over_kr_rel_err,
        yee_24_ratio,
        yee_24_rel_err,
        yee_30_mur_kyee_ratio,
        yee_30_mur_kyee_rel_err,
        rs_mid_n8_rel_err,
        rs_mid_n16_rel_err,
        rs_richardson_n8_n16_ratio,
        rs_richardson_n8_n16_rel_err,
        rs_gl8_sub1_rel_err,
        rs_gl8_sub2_ratio,
        rs_gl8_sub2_rel_err,
        rs_gl8_sub2_field_err,
        qci_gxc_zero_residual_rel_err,
        qci_gxc_perturbed_residual_err,
        cayley_duality_norm_err,
    }
}

#[derive(Debug, Clone)]
pub struct StrattonChuFdtdAudit {
    // Stratton-Chu vector surface currents & Love equivalence
    pub stratton_chu_e_dot_s: f64,
    pub stratton_chu_h_dot_s: f64,
    pub stratton_chu_js_normal: f64,
    pub stratton_chu_ms_normal: f64,
    pub love_equivalence_err: f64,
    // 4-regime EM 2-form Klein quadric classification
    pub rad_klein_quadric_c: f64,
    pub rad_lorentz_i1: f64,
    pub rad_poynting_over_cu: f64,
    pub parallel_eb_klein_quadric_c: f64,
    pub static_b_klein_quadric_c: f64,
    pub static_b_lorentz_i1: f64,
    pub static_e_klein_quadric_c: f64,
    pub static_e_lorentz_i1: f64,
    // SI vacuum plane wave (E0 = 1 V/m)
    pub si_eps0: f64,
    pub si_z0_ohm: f64,
    pub si_h0_a_per_m: f64,
    pub si_poynting_inst_w_m2: f64,
    pub si_energy_density_j_m3: f64,
    pub si_flux_speed_rel_err: f64,
    // Lossy dielectric Bateman damping check (FR-4, sigma=0.01 S/m, eps_r=4.4, dt=1 ps)
    pub fr4_bateman_damp_1ps: f64,
    pub bateman_semigroup_err: f64,
    pub bateman_lossless_err: f64,
    // FDTD energy, stability, magic timestep, dispersion convergence, 3D CFL
    pub fdtd_courant_1d: f64,
    pub fdtd_courant_3d_cubic_ratio: f64,
    pub fdtd_cfl_3d_max_s1d: f64,
    pub lossless_initial_energy: f64,
    pub lossless_final_energy: f64,
    pub lossless_energy_rel_drift: f64,
    pub lossy_initial_energy: f64,
    pub lossy_final_energy: f64,
    pub lossy_energy_ratio: f64,
    pub lossy_analytic_env_ratio: f64,
    pub fdtd_energy_nonincreasing: bool,
    pub magic_courant_pulse_err: f64,
    pub yee_vp_err_ppw16: f64,
    pub yee_vp_err_ppw32: f64,
    pub yee_dispersion_order_ratio: f64,
    // 3D Stratton-Chu Hertzian-dipole exact validation (near + intermediate + far + E_z)
    pub hertzian_e_rel_err_n8: f64,
    pub hertzian_h_rel_err_n8: f64,
    pub hertzian_e_rel_err_n16: f64,
    pub hertzian_h_rel_err_n16: f64,
    pub hertzian_e_convergence_ratio: f64,
    pub hertzian_far_klein_quadric_eq: f64,
    pub hertzian_near_e_err_n16: f64,
    // Full 5-step 3D Symplectic-Bateman Yee -> Huygens-box DFT -> Klein gate -> Stratton-Chu NFFFT
    pub nffft_3d_lossless_energy: f64,
    pub nffft_3d_lossy_energy: f64,
    pub nffft_3d_near_klein_max: f64,
    pub nffft_3d_far_klein_eq: f64,
    pub nffft_3d_far_ez_over_norm: f64,
    pub nffft_3d_far_axis_over_eq: f64,
}

pub fn run_stratton_chu_fdtd_audit() -> StrattonChuFdtdAudit {
    let e_vec = [1.2_f64, -0.4, 0.0];
    let h_vec = [0.2_f64, 0.9, 1.1];
    let n_hat = [0.0_f64, 0.0, 1.0];
    let k_hat = [0.0_f64, 0.0, 1.0];
    let poynting = cross3(e_vec, h_vec);
    let (j_s, m_s) = stratton_chu_surface_currents(n_hat, e_vec, h_vec);
    let h_tan = [0.2_f64, 0.9, 0.0];
    let (j_tan, _) = stratton_chu_surface_currents(n_hat, e_vec, h_tan);
    let love_rec = cross3(n_hat, j_tan);
    let love_equivalence_err = norm3([
        love_rec[0] + h_tan[0],
        love_rec[1] + h_tan[1],
        love_rec[2] + h_tan[2],
    ]);

    // 4-regime EM 2-form classification (unit c = 1)
    let c = 1.0_f64;
    let b_rad = cross3(k_hat, e_vec).map(|v| v / c);
    let s_rad = cross3(e_vec, b_rad);
    let u_rad = 0.5 * (dot3(e_vec, e_vec) + c * c * dot3(b_rad, b_rad));
    let rad_poynting_over_cu = norm3(s_rad) / (u_rad / c); // c * |E x B| / u_rad == 1

    let e_par = [0.0, 0.0, 1.5];
    let b_par = [0.0, 0.0, 0.4];
    let b_stat = [0.0, 0.8, 0.0];
    let e_stat = [0.9, 0.0, 0.0];

    // SI vacuum plane wave check (E0 = 1 V/m)
    let eps0 = 1.0 / (MU0_SI * C0_SI * C0_SI);
    let z0 = MU0_SI * C0_SI;
    let h0 = 1.0 / z0;
    let s_inst = 1.0 * h0;
    let u_si = eps0 * 1.0; // 0.5 eps0 E^2 + 0.5 mu0 H^2 == eps0 E^2
    let si_flux_speed_rel_err = ((s_inst / u_si) - C0_SI).abs() / C0_SI;

    // Lossy dielectric & Bateman algebraic identities
    let fr4_bateman_damp_1ps = bateman_yee_damping(0.01, 4.4 * eps0, 1e-12);
    let bateman_semigroup_err = (bateman_yee_damping(0.08, 1.0, 0.3)
        * bateman_yee_damping(0.08, 1.0, 0.7)
        - bateman_yee_damping(0.08, 1.0, 1.0))
    .abs();
    let bateman_lossless_err = (bateman_yee_damping(0.0, 1.0, 0.5) - 1.0).abs();

    // FDTD simulations
    let (dz, dt, eps, mu): (f64, f64, f64, f64) = (1.0, 0.5, 1.0, 1.0);
    let fdtd_courant_1d = courant_number_1d(1.0 / (eps * mu).sqrt(), dt, dz);
    let fdtd_courant_3d_cubic_ratio =
        courant_number_3d(1.0, dt, dz, dz, dz) / courant_number_1d(1.0, dt, dz);
    let fdtd_cfl_3d_max_s1d = 1.0 / 3.0_f64.sqrt();

    let (lossless_initial_energy, lossless_final_energy, _) =
        run_symplectic_bateman_fdtd_1d(96, dz, dt, eps, mu, 0.0, 40);
    let lossless_energy_rel_drift =
        (lossless_final_energy - lossless_initial_energy).abs() / lossless_initial_energy;

    let sigma_loss = 0.08_f64;
    let steps = 30usize;
    let (lossy_initial_energy, lossy_final_energy, _) =
        run_symplectic_bateman_fdtd_1d(96, dz, dt, eps, mu, sigma_loss, steps);
    let lossy_energy_ratio = lossy_final_energy / lossy_initial_energy;
    // Half of the EM energy resides in E (directly damped by exp(-sigma T/eps));
    // by equipartition, total energy decays at rate ~ exp(-sigma T / eps).
    let lossy_analytic_env_ratio = (-sigma_loss * (steps as f64) * dt / eps).exp();

    let magic_courant_pulse_err = run_magic_courant_pulse_error(128, 40);

    let yee_vp_err_ppw16 = (1.0 - yee_1d_phase_velocity_ratio(0.5, 16.0)).abs();
    let yee_vp_err_ppw32 = (1.0 - yee_1d_phase_velocity_ratio(0.5, 32.0)).abs();
    let yee_dispersion_order_ratio = yee_vp_err_ppw16 / yee_vp_err_ppw32;

    // 3D Stratton-Chu validation against exact analytic Hertzian electric dipole (p0 = 1, k = 1)
    let k_dip = 1.0_f64;
    let obs_far = [6.0, 2.5, 3.0];
    let obs_near = [1.8, 0.7, 0.9]; // includes strong longitudinal E_r and 1/r^3 near field
    let (e_far_ex, h_far_ex) = hertzian_dipole_eh(k_dip, k_dip, 1.0, 1.0, obs_far);
    let (e_near_ex, _) = hertzian_dipole_eh(k_dip, k_dip, 1.0, 1.0, obs_near);

    let box8 = build_hertzian_huygens_box(0.8, 8, k_dip, k_dip, 1.0, 1.0);
    let (e8, h8) = integrate_stratton_chu_3d(&box8, obs_far, k_dip, k_dip, 1.0, 1.0);
    let hertzian_e_rel_err_n8 = c3_norm(c3_sub(e8, e_far_ex)) / c3_norm(e_far_ex);
    let hertzian_h_rel_err_n8 = c3_norm(c3_sub(h8, h_far_ex)) / c3_norm(h_far_ex);

    let box16 = build_hertzian_huygens_box(0.8, 16, k_dip, k_dip, 1.0, 1.0);
    let (e16, h16) = integrate_stratton_chu_3d(&box16, obs_far, k_dip, k_dip, 1.0, 1.0);
    let (e16_near, _) = integrate_stratton_chu_3d(&box16, obs_near, k_dip, k_dip, 1.0, 1.0);
    let hertzian_e_rel_err_n16 = c3_norm(c3_sub(e16, e_far_ex)) / c3_norm(e_far_ex);
    let hertzian_h_rel_err_n16 = c3_norm(c3_sub(h16, h_far_ex)) / c3_norm(h_far_ex);
    let hertzian_e_convergence_ratio = hertzian_e_rel_err_n8 / hertzian_e_rel_err_n16.max(1e-30);
    let hertzian_near_e_err_n16 = c3_norm(c3_sub(e16_near, e_near_ex)) / c3_norm(e_near_ex);

    let (e_eq_dip, h_eq_dip) = hertzian_dipole_eh(k_dip, k_dip, 1.0, 1.0, [50.0, 0.0, 0.0]);
    let hertzian_far_klein_quadric_eq =
        klein_quadric_normalized_residual_c(1.0, 1.0, e_eq_dip, h_eq_dip);

    // Full 5-step 3D Symplectic-Bateman Yee -> Huygens DFT -> Klein gate -> Stratton-Chu NFFFT
    let nffft = run_3d_bateman_yee_nffft_stratton_chu();

    StrattonChuFdtdAudit {
        stratton_chu_e_dot_s: dot3(e_vec, poynting),
        stratton_chu_h_dot_s: dot3(h_vec, poynting),
        stratton_chu_js_normal: dot3(n_hat, j_s),
        stratton_chu_ms_normal: dot3(n_hat, m_s),
        love_equivalence_err,
        rad_klein_quadric_c: klein_quadric_em(c, e_vec, b_rad),
        rad_lorentz_i1: em_lorentz_invariant_1(c, e_vec, b_rad),
        rad_poynting_over_cu,
        parallel_eb_klein_quadric_c: klein_quadric_em(c, e_par, b_par),
        static_b_klein_quadric_c: klein_quadric_em(c, [0.0, 0.0, 0.0], b_stat),
        static_b_lorentz_i1: em_lorentz_invariant_1(c, [0.0, 0.0, 0.0], b_stat),
        static_e_klein_quadric_c: klein_quadric_em(c, e_stat, [0.0, 0.0, 0.0]),
        static_e_lorentz_i1: em_lorentz_invariant_1(c, e_stat, [0.0, 0.0, 0.0]),
        si_eps0: eps0,
        si_z0_ohm: z0,
        si_h0_a_per_m: h0,
        si_poynting_inst_w_m2: s_inst,
        si_energy_density_j_m3: u_si,
        si_flux_speed_rel_err,
        fr4_bateman_damp_1ps,
        bateman_semigroup_err,
        bateman_lossless_err,
        fdtd_courant_1d,
        fdtd_courant_3d_cubic_ratio,
        fdtd_cfl_3d_max_s1d,
        lossless_initial_energy,
        lossless_final_energy,
        lossless_energy_rel_drift,
        lossy_initial_energy,
        lossy_final_energy,
        lossy_energy_ratio,
        lossy_analytic_env_ratio,
        fdtd_energy_nonincreasing: lossy_final_energy <= lossy_initial_energy + 1e-12,
        magic_courant_pulse_err,
        yee_vp_err_ppw16,
        yee_vp_err_ppw32,
        yee_dispersion_order_ratio,
        hertzian_e_rel_err_n8,
        hertzian_h_rel_err_n8,
        hertzian_e_rel_err_n16,
        hertzian_h_rel_err_n16,
        hertzian_e_convergence_ratio,
        hertzian_far_klein_quadric_eq,
        hertzian_near_e_err_n16,
        nffft_3d_lossless_energy: nffft.lossless_final_energy,
        nffft_3d_lossy_energy: nffft.lossy_final_energy,
        nffft_3d_near_klein_max: nffft.near_klein_quadric_max,
        nffft_3d_far_klein_eq: nffft.far_klein_quadric_eq,
        nffft_3d_far_ez_over_norm: nffft.far_ez_over_eq_norm,
        nffft_3d_far_axis_over_eq: nffft.far_on_axis_over_equator,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stratton_chu_klein_quadric_and_bateman_fdtd_check_figures() {
        let a = run_stratton_chu_fdtd_audit();
        assert!(a.stratton_chu_e_dot_s.abs() < 1e-14);
        assert!(a.stratton_chu_h_dot_s.abs() < 1e-14);
        assert!(a.stratton_chu_js_normal.abs() < 1e-14);
        assert!(a.stratton_chu_ms_normal.abs() < 1e-14);
        assert!(a.love_equivalence_err < 1e-14);
        assert!(a.rad_klein_quadric_c.abs() < 1e-14);
        assert!(a.rad_lorentz_i1.abs() < 1e-14);
        assert!((a.rad_poynting_over_cu - 1.0).abs() < 1e-14);
        assert!((a.parallel_eb_klein_quadric_c - 0.6).abs() < 1e-14);
        assert!(a.static_b_klein_quadric_c.abs() < 1e-14);
        assert!((a.static_b_lorentz_i1 - 0.64).abs() < 1e-14);
        assert!(a.static_e_klein_quadric_c.abs() < 1e-14);
        assert!((a.static_e_lorentz_i1 + 0.81).abs() < 1e-14);
        assert!((a.si_z0_ohm - 376.730_313_668).abs() < 1e-6);
        assert!(a.si_flux_speed_rel_err < 1e-14);
        assert!(a.fr4_bateman_damp_1ps > 0.999 && a.fr4_bateman_damp_1ps < 1.0);
        assert!(a.bateman_semigroup_err < 1e-15);
        assert!(a.bateman_lossless_err < 1e-15);
        assert!(a.fdtd_courant_1d <= 1.0);
        assert!((a.fdtd_courant_3d_cubic_ratio - 3.0_f64.sqrt()).abs() < 1e-14);
        assert!(a.lossless_energy_rel_drift < 0.02);
        assert!(a.fdtd_energy_nonincreasing);
        assert!(a.lossy_energy_ratio < 0.5);
        assert!((a.lossy_energy_ratio / a.lossy_analytic_env_ratio - 1.0).abs() < 0.15);
        assert!(a.magic_courant_pulse_err < 1e-13);
        assert!((a.yee_dispersion_order_ratio - 4.0).abs() < 0.08);
        assert!(a.hertzian_e_rel_err_n8 < 0.02, "E n=8 err={}", a.hertzian_e_rel_err_n8);
        assert!(a.hertzian_e_rel_err_n16 < 0.005, "E n=16 err={}", a.hertzian_e_rel_err_n16);
        assert!(a.hertzian_h_rel_err_n16 < 0.005, "H n=16 err={}", a.hertzian_h_rel_err_n16);
        assert!(a.hertzian_e_convergence_ratio > 3.5, "conv={}", a.hertzian_e_convergence_ratio);
        assert!(a.hertzian_near_e_err_n16 < 0.02, "near err={}", a.hertzian_near_e_err_n16);
        assert!(a.hertzian_far_klein_quadric_eq < 1e-14);
        assert!(a.nffft_3d_lossy_energy < a.nffft_3d_lossless_energy);
        assert!(a.nffft_3d_far_ez_over_norm > 0.9, "Ez/norm={}", a.nffft_3d_far_ez_over_norm);
        assert!(a.nffft_3d_far_axis_over_eq < 0.1, "axis/eq={}", a.nffft_3d_far_axis_over_eq);
        assert!(a.nffft_3d_far_klein_eq < 0.05, "far_kq={}", a.nffft_3d_far_klein_eq);
    }

    #[test]
    fn kottler_franz_self_term_drude_enz_and_chiral_plus_pass() {
        let e = run_stratton_chu_extensions_audit();
        assert!(
            e.kottler_vs_franz_rel_err < 1e-6,
            "kottler_vs_franz={}",
            e.kottler_vs_franz_rel_err
        );
        assert!(
            e.sc_no_rim_vs_franz_rel_err > 0.05,
            "sc_no_rim={}",
            e.sc_no_rim_vs_franz_rel_err
        );
        assert!(
            e.franz_h_vs_kottler_rel_err < 1e-6,
            "franz_h_vs_kottler={}",
            e.franz_h_vs_kottler_rel_err
        );
        assert!((e.self_term_unit_square - 1.0_f64.asinh() / PI).abs() < 1e-15);
        assert!(e.smooth_rem_limit_err < 1e-7, "lim_err={}", e.smooth_rem_limit_err);
        assert!(e.drude_enz_real_part.abs() < 1e-14);
        assert!(e.drude_enz_imag_part > 0.0);
        assert!(e.drude_yee_passive);
        assert!(e.drude_yee_final_energy < e.drude_yee_initial_energy);
        assert!(e.chiral_plus_fminus_residual < 1e-14);
        assert!(e.chiral_plus_plane_wave_err < 1e-13);
        // Zero-omega_p branch coverage check for Drude ADE kinetic energy
        let (e0, e1) = run_drude_enz_bateman_yee_1d(32, 1.0, 0.5, 1.0, 1.0, 0.0, 0.0, 10);
        assert!(e0 > 0.0 && (e1 - e0).abs() / e0 < 0.05);
        // Zero-denom branch coverage check for complex Klein quadric
        assert_eq!(
            klein_quadric_normalized_residual_c(1.0, 1.0, [C64::ZERO; 3], [C64::ZERO; 3]),
            0.0
        );
    }

    #[test]
    fn cpml_3d_cuts_reflections_over_35db_and_16ppw_nffft_passes() {
        let b = run_cpml_3d_benchmark();
        assert!(
            b.cpml_improvement_db > 35.0,
            "pec={} dB, cpml={} dB, gain={} dB",
            b.pec_reflection_db,
            b.cpml_reflection_db,
            b.cpml_improvement_db
        );
        assert!(b.cpml_reflection_db < -50.0, "cpml={} dB", b.cpml_reflection_db);
        assert!(b.cpml_16ppw_far_klein < 1e-8, "kq={}", b.cpml_16ppw_far_klein);
        assert!(b.cpml_16ppw_far_ez_over_norm > 0.999999);
        assert!(b.cpml_16ppw_rel_err < 0.65, "err={}", b.cpml_16ppw_rel_err);
        assert!(
            b.cpml_16ppw_vs_mur_err_reduction > 1.5,
            "red={}",
            b.cpml_16ppw_vs_mur_err_reduction
        );
    }
}
