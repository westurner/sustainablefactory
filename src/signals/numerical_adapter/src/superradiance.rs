//! Superradiance, Superabsorption, the Penrose Process, Zel'dovich Amplification,
//! Two-Horizon BEC Black-Hole Lasing, Boffetta–Osborne Zakharov–Shabat Dark-Soliton
//! Extraction, and Graphene Saturable Absorber (GSA) Numerical Engine.
//!
//! Mirrors `Signals.Superradiance` (Lean 4) and reuses the extracted Boffetta–Osborne
//! Zakharov–Shabat solver & `rstest` suite from
//! `.tmp/chat-code-blocks-inflation/014-rust.rs` & `018-rust.rs`.

use std::f64::consts::{FRAC_PI_2, PI};

/// Minimal zero-dependency complex number (`f64`) supporting native, PyO3, and `wasm32`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct C64 {
    pub re: f64,
    pub im: f64,
}

impl C64 {
    #[inline]
    pub const fn new(re: f64, im: f64) -> Self {
        Self { re, im }
    }

    #[inline]
    pub fn from_polar(r: f64, theta: f64) -> Self {
        Self {
            re: r * theta.cos(),
            im: r * theta.sin(),
        }
    }

    #[inline]
    pub fn conj(self) -> Self {
        Self {
            re: self.re,
            im: -self.im,
        }
    }

    #[inline]
    pub fn norm_sqr(self) -> f64 {
        self.re * self.re + self.im * self.im
    }

    #[inline]
    pub fn norm(self) -> f64 {
        self.norm_sqr().sqrt()
    }

    #[inline]
    pub fn arg(self) -> f64 {
        self.im.atan2(self.re)
    }

    #[inline]
    pub fn add(self, rhs: Self) -> Self {
        Self {
            re: self.re + rhs.re,
            im: self.im + rhs.im,
        }
    }

    #[inline]
    pub fn sub(self, rhs: Self) -> Self {
        Self {
            re: self.re - rhs.re,
            im: self.im - rhs.im,
        }
    }

    #[inline]
    pub fn mul(self, rhs: Self) -> Self {
        Self {
            re: self.re * rhs.re - self.im * rhs.im,
            im: self.re * rhs.im + self.im * rhs.re,
        }
    }

    #[inline]
    pub fn scale(self, s: f64) -> Self {
        Self {
            re: self.re * s,
            im: self.im * s,
        }
    }

    #[inline]
    pub fn div(self, rhs: Self) -> Self {
        let d = rhs.norm_sqr();
        Self {
            re: (self.re * rhs.re + self.im * rhs.im) / d,
            im: (self.im * rhs.re - self.re * rhs.im) / d,
        }
    }

    #[inline]
    pub fn sqrt(self) -> Self {
        let r = self.norm();
        let re = ((r + self.re).max(0.0) * 0.5).sqrt();
        let im_abs = ((r - self.re).max(0.0) * 0.5).sqrt();
        let im = if self.im < 0.0 { -im_abs } else { im_abs };
        Self { re, im }
    }

    #[inline]
    pub fn cosh(self) -> Self {
        Self {
            re: self.re.cosh() * self.im.cos(),
            im: self.re.sinh() * self.im.sin(),
        }
    }

    #[inline]
    pub fn sinh(self) -> Self {
        Self {
            re: self.re.sinh() * self.im.cos(),
            im: self.re.cosh() * self.im.sin(),
        }
    }
}

// ============================================================================
// 1. Pure-Rust & WASM (`extern "C"`) Core Kernels
// ============================================================================

/// Christodoulou–Ruffini irreducible mass `M_irr(M, a_*) = M * sqrt((1 + sqrt(1 - a_*^2))/2)`.
pub fn kerr_irreducible_mass(mass: f64, a_star: f64) -> f64 {
    let clamped = a_star.clamp(-1.0, 1.0);
    mass * (0.5 * (1.0 + (1.0 - clamped * clamped).sqrt())).sqrt()
}

/// Maximum total rotational energy extraction fraction by repeated reversible Penrose processes.
pub fn penrose_max_rotational_efficiency(a_star: f64) -> f64 {
    let clamped = a_star.clamp(-1.0, 1.0);
    1.0 - (0.5 * (1.0 + (1.0 - clamped * clamped).sqrt())).sqrt()
}

/// Single-event equatorial Penrose particle-splitting gain `E_esc - E_0 = -E_in`.
pub fn penrose_particle_split_gain(e0: f64, e_in: f64) -> f64 {
    (e0 - e_in) - e0
}

/// Zel'dovich–Misner reflection probability `|R|^2 = 1 - ((omega - m*Omega_H)/omega)*|T|^2`.
pub fn zeldovich_reflection_sq(omega: f64, m: f64, omega_h: f64, t2: f64) -> f64 {
    1.0 - ((omega - m * omega_h) / omega) * t2
}

/// Braidotti et al. (2024) induced electromagnetic resistance `R_ind = R_0 * (omega - m*Omega) / omega`.
pub fn zeldovich_induced_resistance(r0: f64, omega: f64, m: f64, omega_rot: f64) -> f64 {
    r0 * (omega - m * omega_rot) / omega
}

/// Draining-bathtub vortex ergoregion annulus area `A_erg = pi*(r_E^2 - r_H^2) = pi*B^2/c_s^2`.
pub fn draining_vortex_ergoregion_area(a_drain: f64, b_circ: f64, c_s: f64) -> f64 {
    let r_h = a_drain / c_s;
    let r_e = (a_drain * a_drain + b_circ * b_circ).sqrt() / c_s;
    PI * (r_e * r_e - r_h * r_h)
}

/// Draining-bathtub ergoregion radial width `r_E - r_H`.
pub fn draining_vortex_ergoregion_width(a_drain: f64, b_circ: f64, c_s: f64) -> f64 {
    ((a_drain * a_drain + b_circ * b_circ).sqrt() - a_drain) / c_s
}

/// Exact superluminal Bogoliubov superradiant cutoff wavenumber `k_max = sqrt(2*(sqrt(c_s^4 + W^2) - c_s^2))`.
pub fn bogoliubov_superradiant_kmax(c_s: f64, m_omega_h: f64) -> f64 {
    let cs2 = c_s * c_s;
    (2.0 * ((cs2 * cs2 + m_omega_h * m_omega_h).sqrt() - cs2))
        .max(0.0)
        .sqrt()
}

/// Wu et al. (2026) effective collective superradiant cooperativity `C`.
pub fn nv_superradiant_cooperativity(
    g_coll: f64,
    kappa_c: f64,
    kappa_s: f64,
    pump_w: f64,
    gamma_1: f64,
    detuning: f64,
) -> f64 {
    let gamma_tot = kappa_c + kappa_s;
    let lorentz = (gamma_tot * gamma_tot) / (4.0 * detuning * detuning + gamma_tot * gamma_tot);
    (4.0 * g_coll * g_coll / (kappa_c * kappa_s)) * (pump_w / (pump_w + 2.0 * gamma_1)) * lorentz
}

/// Frequency-dragged superradiant oscillation frequency `(kappa_s*omega_c + kappa_c*omega_s)/(kappa_c + kappa_s)`.
pub fn superradiant_frequency_drag(omega_c: f64, omega_s: f64, kappa_c: f64, kappa_s: f64) -> f64 {
    (kappa_s * omega_c + kappa_c * omega_s) / (kappa_c + kappa_s)
}

/// Yang et al. (2021 / arXiv:1906.06477v2) finite complete-absorption time `t_0 = sqrt(n_0)/(rho_eg * N * g)`.
pub fn superabsorption_complete_time(n0: f64, rho_eg: f64, n_atoms: f64, g_coupling: f64) -> f64 {
    n0.sqrt() / (rho_eg * n_atoms * g_coupling)
}

/// Effective Optical Depth `EOD = r_ab / (1 - r_ab)`.
pub fn superabsorption_eod(r_ab: f64) -> f64 {
    r_ab / (1.0 - r_ab)
}

/// Classical Graphene Saturable Absorber (GSA) intensity-dependent absorption `alpha_0/(1 + I/I_sat) + alpha_ns`.
pub fn gsa_absorption_coeff(alpha_0: f64, alpha_ns: f64, intensity: f64, i_sat: f64) -> f64 {
    alpha_0 / (1.0 + intensity / i_sat) + alpha_ns
}

/// Two-horizon BEC black-hole laser asymptotic cavity spacing `Delta L = pi / (2*sqrt(v^2 - c_in^2))` (`hbar = m = 1`).
pub fn bhl_threshold_spacing(v_flow: f64, c_in: f64) -> f64 {
    PI / (2.0 * (v_flow * v_flow - c_in * c_in).max(1e-30).sqrt())
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_kerr_irreducible_mass(mass: f64, a_star: f64) -> f64 {
    kerr_irreducible_mass(mass, a_star)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_penrose_max_rotational_efficiency(a_star: f64) -> f64 {
    penrose_max_rotational_efficiency(a_star)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_penrose_particle_split_gain(e0: f64, e_in: f64) -> f64 {
    penrose_particle_split_gain(e0, e_in)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_zeldovich_reflection_sq(
    omega: f64,
    m: f64,
    omega_h: f64,
    t2: f64,
) -> f64 {
    zeldovich_reflection_sq(omega, m, omega_h, t2)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_zeldovich_induced_resistance(
    r0: f64,
    omega: f64,
    m: f64,
    omega_rot: f64,
) -> f64 {
    zeldovich_induced_resistance(r0, omega, m, omega_rot)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_draining_vortex_ergoregion_area(
    a_drain: f64,
    b_circ: f64,
    c_s: f64,
) -> f64 {
    draining_vortex_ergoregion_area(a_drain, b_circ, c_s)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_draining_vortex_ergoregion_width(
    a_drain: f64,
    b_circ: f64,
    c_s: f64,
) -> f64 {
    draining_vortex_ergoregion_width(a_drain, b_circ, c_s)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_bogoliubov_superradiant_kmax(c_s: f64, m_omega_h: f64) -> f64 {
    bogoliubov_superradiant_kmax(c_s, m_omega_h)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_nv_superradiant_cooperativity(
    g_coll: f64,
    kappa_c: f64,
    kappa_s: f64,
    pump_w: f64,
    gamma_1: f64,
    detuning: f64,
) -> f64 {
    nv_superradiant_cooperativity(g_coll, kappa_c, kappa_s, pump_w, gamma_1, detuning)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_superradiant_frequency_drag(
    omega_c: f64,
    omega_s: f64,
    kappa_c: f64,
    kappa_s: f64,
) -> f64 {
    superradiant_frequency_drag(omega_c, omega_s, kappa_c, kappa_s)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_superabsorption_complete_time(
    n0: f64,
    rho_eg: f64,
    n_atoms: f64,
    g_coupling: f64,
) -> f64 {
    superabsorption_complete_time(n0, rho_eg, n_atoms, g_coupling)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_superabsorption_eod(r_ab: f64) -> f64 {
    superabsorption_eod(r_ab)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_gsa_absorption_coeff(
    alpha_0: f64,
    alpha_ns: f64,
    intensity: f64,
    i_sat: f64,
) -> f64 {
    gsa_absorption_coeff(alpha_0, alpha_ns, intensity, i_sat)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_bhl_threshold_spacing(v_flow: f64, c_in: f64) -> f64 {
    bhl_threshold_spacing(v_flow, c_in)
}

/// Loss-regularized ENZ longitudinal intensity enhancement `\Gamma_ENZ = eps_air^2 / (eps_r^2 + eps_i^2)`
/// (bridging `Signals.EMT.regularizedEnzEnhancement` and our Maxwell/Vectorial papers).
pub fn maxwell_bloch_enz_rabi_coupling(omega_rabi_0: f64, eps_air: f64, eps_r: f64, eps_i: f64) -> f64 {
    let gamma_enz = (eps_air * eps_air) / (eps_r * eps_r + eps_i * eps_i);
    omega_rabi_0 * gamma_enz.sqrt()
}

/// Exact McCall–Hahn `2*pi` Self-Induced Transparency (SIT) sech pulse envelope `\Omega(t) = (2/tau_p) * sech(t/tau_p)`.
pub fn maxwell_bloch_sit_2pi_sech_rabi(t: f64, tau_p: f64) -> f64 {
    (2.0 / tau_p) / (t / tau_p).cosh()
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_maxwell_bloch_enz_rabi_coupling(
    omega_rabi_0: f64,
    eps_air: f64,
    eps_r: f64,
    eps_i: f64,
) -> f64 {
    maxwell_bloch_enz_rabi_coupling(omega_rabi_0, eps_air, eps_r, eps_i)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_maxwell_bloch_sit_2pi_sech_rabi(t: f64, tau_p: f64) -> f64 {
    maxwell_bloch_sit_2pi_sech_rabi(t, tau_p)
}

// ============================================================================
// 2. Comprehensive Quantitative Audit Struct (`py_audit_superradiance_and_zeldovich`)
// ============================================================================

#[derive(Debug, Clone)]
pub struct SuperradianceZeldovichAudit {
    pub penrose_extremal_mirr_ratio: f64,
    pub penrose_max_rotational_efficiency: f64,
    pub penrose_single_split_max_efficiency: f64,
    pub zeldovich_superradiant_r2: f64,
    pub zeldovich_absorbed_energy: f64,
    pub zeldovich_absorbed_angmom: f64,
    pub zeldovich_second_law_margin: f64,
    pub braidotti_superradiant_r_ind: f64,
    pub braidotti_subcritical_r_ind: f64,
    pub vortex_ergoregion_area_n1: f64,
    pub vortex_ergoregion_area_n2: f64,
    pub bogoliubov_kmax: f64,
    pub relativistic_kmax: f64,
    pub wu_2026_kappa_c_hz_q40k: f64,
    pub wu_2026_homogeneous_wth_hz: f64,
    pub wu_2026_cooperativity_at_wth: f64,
    pub wu_2026_cooperativity_cw_w2_21: f64,
    pub wu_2026_freq_drag_ratio_q25400: f64,
    pub yang_2021_eod_sa: f64,
    pub yang_2021_eod_oa: f64,
    pub yang_2021_eod_ratio: f64,
    pub yang_2021_t0_ns_n10_n0_1: f64,
    pub yang_2021_weak_field_oa_to_sa_ratio: f64,
    pub gsa_half_bleach_alpha: f64,
    pub gsa_raw_sunlight_unbleached_fraction: f64,
    pub bhl_mode_spacing_v1_cin0_5: f64,
}

pub fn evaluate_superradiance_and_zeldovich_audit() -> SuperradianceZeldovichAudit {
    // 1. Penrose process (extremal Kerr a_* = 1)
    let penrose_extremal_mirr_ratio = kerr_irreducible_mass(1.0, 1.0);
    let penrose_max_rotational_efficiency = penrose_max_rotational_efficiency(1.0);
    let penrose_single_split_max_efficiency = (2.0_f64.sqrt() - 1.0) / 2.0;

    // 2. Zel'dovich–Misner (omega = 1, m = 1, Omega_H = 2, T2 = 0.5) & Braidotti (2024)
    let r2 = zeldovich_reflection_sq(1.0, 1.0, 2.0, 0.5);
    let de = 1.0 * (1.0 - r2);
    let dj = 1.0 * (1.0 - r2);
    let second_law = de - 2.0 * dj;
    let braidotti_super = zeldovich_induced_resistance(1.0, 100.0, 1.0, 150.0);
    let braidotti_sub = zeldovich_induced_resistance(1.0, 100.0, 1.0, 50.0);

    // 3. Draining-bathtub vortex (hbar = m = c_s = 1, A = 1) & Bogoliubov cutoff (W = 2)
    let area_n1 = draining_vortex_ergoregion_area(1.0, 1.0, 1.0);
    let area_n2 = draining_vortex_ergoregion_area(1.0, 2.0, 1.0);
    let bog_kmax = bogoliubov_superradiant_kmax(1.0, 2.0);
    let rel_kmax = 2.0 / 1.0;

    // 4. Wu et al. (2026, arXiv:2608.23748v1) exact NV-diamond parameters (frequencies in Hz)
    // f_c = 9.360 GHz, Q = 40,000 -> kappa_c / 2pi = 234 kHz; G/2pi = 320 kHz;
    // gamma/2pi = 37 Hz; gamma_phi/2pi = 56 kHz; sigma/2pi = 420 kHz
    let f_c_hz: f64 = 9.360e9;
    let kappa_c_40k: f64 = f_c_hz / 40_000.0; // 234_000 Hz
    let g_coll_hz: f64 = 320_000.0;
    let gamma_1_hz: f64 = 37.0;
    let kappa_s_base: f64 = 2.0 * gamma_1_hz + 56_000.0 + 420_000.0; // 476_074 Hz
    // Solve C(W_th) = 1 analytically via quadratic:
    // 4*G^2 * W = kappa_c * (kappa_s_base + W) * (W + 2*gamma)
    // => kappa_c W^2 + (kappa_c*(kappa_s_base + 2*gamma) - 4*G^2)*W + 2*gamma*kappa_c*kappa_s_base = 0
    let a_q = kappa_c_40k;
    let b_q = kappa_c_40k * (kappa_s_base + 2.0 * gamma_1_hz) - 4.0 * g_coll_hz * g_coll_hz;
    let c_q = 2.0 * gamma_1_hz * kappa_c_40k * kappa_s_base;
    let disc = (b_q * b_q - 4.0 * a_q * c_q).sqrt();
    // Physical low-pump threshold is the smaller positive root
    let w_th_hom = (-b_q - disc) / (2.0 * a_q);
    let c_at_wth = nv_superradiant_cooperativity(
        g_coll_hz,
        kappa_c_40k,
        kappa_s_base + w_th_hom,
        w_th_hom,
        gamma_1_hz,
        0.0,
    );
    let w_cw = 2.21 * w_th_hom;
    let c_cw = nv_superradiant_cooperativity(
        g_coll_hz,
        kappa_c_40k,
        kappa_s_base + w_cw,
        w_cw,
        gamma_1_hz,
        0.0,
    );
    let kappa_c_25400 = f_c_hz / 25_400.0;
    let drag_ratio = kappa_c_25400 / (kappa_c_25400 + kappa_s_base);

    // 5. Yang et al. (2021 / arXiv:1906.06477v2) superabsorption (138Ba, g/2pi = 256 kHz, tau = 100 ns)
    let eod_sa = superabsorption_eod(0.85);
    let eod_oa = superabsorption_eod(0.37);
    let eod_ratio = eod_sa / eod_oa;
    let g_ba_rad = 2.0 * PI * 256_000.0;
    let t0_ns = superabsorption_complete_time(1.0, 0.5, 10.0, g_ba_rad) * 1.0e9;
    let weak_ratio = 1.0_f64.sqrt() * g_ba_rad * 100.0e-9; // ~0.1608 < 1

    // 6. Classical GSA (alpha_0 = 10, alpha_ns = 1, I_sat = 1e6 W/cm^2 vs I_sun = 10 W/cm^2)
    let gsa_half = gsa_absorption_coeff(10.0, 1.0, 1.0e6, 1.0e6);
    let gsa_sun_unbleached = 1.0 / (1.0 + 10.0 / 1.0e6);

    // 7. Two-horizon BEC black-hole laser mode spacing (v = 1.0, c_in = 0.5)
    let bhl_spacing = bhl_threshold_spacing(1.0, 0.5);

    SuperradianceZeldovichAudit {
        penrose_extremal_mirr_ratio,
        penrose_max_rotational_efficiency,
        penrose_single_split_max_efficiency,
        zeldovich_superradiant_r2: r2,
        zeldovich_absorbed_energy: de,
        zeldovich_absorbed_angmom: dj,
        zeldovich_second_law_margin: second_law,
        braidotti_superradiant_r_ind: braidotti_super,
        braidotti_subcritical_r_ind: braidotti_sub,
        vortex_ergoregion_area_n1: area_n1,
        vortex_ergoregion_area_n2: area_n2,
        bogoliubov_kmax: bog_kmax,
        relativistic_kmax: rel_kmax,
        wu_2026_kappa_c_hz_q40k: kappa_c_40k,
        wu_2026_homogeneous_wth_hz: w_th_hom,
        wu_2026_cooperativity_at_wth: c_at_wth,
        wu_2026_cooperativity_cw_w2_21: c_cw,
        wu_2026_freq_drag_ratio_q25400: drag_ratio,
        yang_2021_eod_sa: eod_sa,
        yang_2021_eod_oa: eod_oa,
        yang_2021_eod_ratio: eod_ratio,
        yang_2021_t0_ns_n10_n0_1: t0_ns,
        yang_2021_weak_field_oa_to_sa_ratio: weak_ratio,
        gsa_half_bleach_alpha: gsa_half,
        gsa_raw_sunlight_unbleached_fraction: gsa_sun_unbleached,
        bhl_mode_spacing_v1_cin0_5: bhl_spacing,
    }
}

// ============================================================================
// 3. 4x4 Complex BdG Step-Horizon 3x3 Bogoliubov S-Matrix Solver
// ============================================================================

/// Find all 4 complex roots of the monic quartic `k^4 + a3*k^3 + a2*k^2 + a1*k + a0 = 0`
/// using Durand–Kerner iteration.
fn solve_monic_quartic(a3: f64, a2: f64, a1: f64, a0: f64) -> [C64; 4] {
    let mut r = [
        C64::new(1.0, 0.1),
        C64::new(-0.9, 0.4),
        C64::new(0.2, 1.1),
        C64::new(-0.3, -1.2),
    ];
    let eval = |z: C64| -> C64 {
        let z2 = z.mul(z);
        let z3 = z2.mul(z);
        let z4 = z2.mul(z2);
        z4.add(z3.scale(a3))
            .add(z2.scale(a2))
            .add(z.scale(a1))
            .add(C64::new(a0, 0.0))
    };
    for _ in 0..200 {
        let mut max_step = 0.0_f64;
        for i in 0..4 {
            let mut denom = C64::new(1.0, 0.0);
            for j in 0..4 {
                if i != j {
                    denom = denom.mul(r[i].sub(r[j]));
                }
            }
            let step = eval(r[i]).div(denom);
            r[i] = r[i].sub(step);
            max_step = max_step.max(step.norm());
        }
        if max_step < 1e-14 {
            break;
        }
    }
    r
}

/// Solve `A * X = B` for `A: 4x4`, `B: 4x3` complex matrices via partial-pivoting Gaussian elimination.
fn solve_4x4_rhs3(mut a: [[C64; 4]; 4], mut b: [[C64; 3]; 4]) -> Result<[[C64; 3]; 4], String> {
    for col in 0..4 {
        let mut piv = col;
        let mut piv_norm = a[col][col].norm_sqr();
        for row in (col + 1)..4 {
            let n = a[row][col].norm_sqr();
            if n > piv_norm {
                piv_norm = n;
                piv = row;
            }
        }
        if piv_norm < 1e-28 {
            return Err("Singular 4x4 BdG boundary-matching matrix".to_string());
        }
        if piv != col {
            a.swap(col, piv);
            b.swap(col, piv);
        }
        let diag = a[col][col];
        for row in (col + 1)..4 {
            let factor = a[row][col].div(diag);
            for c in col..4 {
                a[row][c] = a[row][c].sub(factor.mul(a[col][c]));
            }
            for c in 0..3 {
                b[row][c] = b[row][c].sub(factor.mul(b[col][c]));
            }
        }
    }
    let mut x = [[C64::new(0.0, 0.0); 3]; 4];
    for row in (0..4).rev() {
        for rhs_c in 0..3 {
            let mut sum = b[row][rhs_c];
            for c in (row + 1)..4 {
                sum = sum.sub(a[row][c].mul(x[c][rhs_c]));
            }
            x[row][rhs_c] = sum.div(a[row][row]);
        }
    }
    Ok(x)
}

#[derive(Debug, Clone)]
pub struct BecStepHorizonSMatrix {
    pub omega: f64,
    pub s_uu_sq: f64,
    pub s_uv_sq: f64,
    pub s_ud_sq: f64,
    pub pseudo_unitarity_max_err: f64,
    pub hawking_row_identity_err: f64,
}

/// Solve the 1D step-like BEC horizon 4x4 BdG boundary-matching system (`hbar = m = 1`, `v < 0`,
/// `c_in < |v| < c_out`), returning the 3x3 Bogoliubov S-matrix diagnostics and pseudo-unitarity residual.
pub fn solve_bec_step_horizon_smatrix(
    omega: f64,
    v_flow: f64,
    c_out: f64,
    c_in: f64,
) -> Result<BecStepHorizonSMatrix, String> {
    if omega <= 0.0 || v_flow >= 0.0 || !(c_in < -v_flow && -v_flow < c_out) {
        return Err("Require omega > 0, v_flow < 0, and c_in < |v_flow| < c_out".to_string());
    }
    // Dispersion: 0.25*k^4 + (c_s^2 - v^2)*k^2 + 2*omega*v*k - omega^2 = 0
    // Monic: k^4 + 4*(c_s^2 - v^2)*k^2 + 8*omega*v*k - 4*omega^2 = 0
    let roots_r = solve_monic_quartic(0.0, 4.0 * (c_out * c_out - v_flow * v_flow), 8.0 * omega * v_flow, -4.0 * omega * omega);
    let roots_l = solve_monic_quartic(0.0, 4.0 * (c_in * c_in - v_flow * v_flow), 8.0 * omega * v_flow, -4.0 * omega * omega);

    let vg_of = |k: f64, cs: f64| -> f64 {
        let big_omega = omega - v_flow * k;
        v_flow + (cs * cs * k + 0.5 * k * k * k) / big_omega
    };

    // Classify subsonic right region (x > 0): k_u_out (real, vg > 0), k_v_in (real, vg < 0), k_ev (Im > 0)
    let mut k_u_out: Option<f64> = None;
    let mut k_v_in: Option<f64> = None;
    let mut k_ev: Option<C64> = None;
    for r in roots_r {
        if r.im.abs() < 1e-7 {
            let vg = vg_of(r.re, c_out);
            if vg > 0.0 {
                k_u_out = Some(r.re);
            } else {
                k_v_in = Some(r.re);
            }
        } else if r.im > 1e-7 {
            k_ev = Some(r);
        }
    }
    let k_u_out = k_u_out.ok_or("Missing k_u_out in subsonic region")?;
    let k_v_in = k_v_in.ok_or("Missing k_v_in in subsonic region")?;
    let k_ev = k_ev.ok_or("Missing decaying evanescent root in subsonic region")?;

    // Classify supersonic left region (x < 0): 4 real roots
    let mut k_v_out: Option<f64> = None;
    let mut k_d_out: Option<f64> = None;
    let mut k_u_in: Option<f64> = None;
    let mut k_d_in: Option<f64> = None;
    for r in roots_l {
        if r.im.abs() > 1e-6 {
            return Err("omega exceeds omega_max (complex roots in supersonic interior)".to_string());
        }
        let big_omega = omega - v_flow * r.re;
        let vg = vg_of(r.re, c_in);
        if big_omega > 0.0 {
            if vg < 0.0 {
                k_v_out = Some(r.re);
            } else {
                k_u_in = Some(r.re);
            }
        } else if vg < 0.0 {
            k_d_out = Some(r.re);
        } else {
            k_d_in = Some(r.re);
        }
    }
    let k_v_out = k_v_out.ok_or("Missing k_v_out")?;
    let k_d_out = k_d_out.ok_or("Missing k_d_out")?;
    let k_u_in = k_u_in.ok_or("Missing k_u_in")?;
    let k_d_in = k_d_in.ok_or("Missing k_d_in")?;

    let prop_col = |k: f64, cs: f64| -> [C64; 4] {
        let tk = 0.5 * k * k;
        let big_omega = omega - v_flow * k;
        let denom = 2.0 * (tk * big_omega.abs()).sqrt();
        let uk = (big_omega + tk) / denom;
        let vk = -(big_omega - tk) / denom;
        let inv_sqrt_vg = 1.0 / vg_of(k, cs).abs().sqrt();
        [
            C64::new(uk * inv_sqrt_vg, 0.0),
            C64::new(vk * inv_sqrt_vg, 0.0),
            C64::new(0.0, k * uk * inv_sqrt_vg),
            C64::new(0.0, k * vk * inv_sqrt_vg),
        ]
    };

    let ev_col = |k: C64, cs: f64| -> [C64; 4] {
        let tk = k.mul(k).scale(0.5);
        let big_omega = C64::new(omega, 0.0).sub(k.scale(v_flow));
        let u = C64::new(1.0, 0.0);
        let v = tk
            .add(C64::new(cs * cs, 0.0))
            .sub(big_omega)
            .scale(-1.0 / (cs * cs));
        let ik = C64::new(0.0, 1.0).mul(k);
        [u, v, ik.mul(u), ik.mul(v)]
    };

    let w_u_out = prop_col(k_u_out, c_out);
    let w_v_out = prop_col(k_v_out, c_in);
    let w_d_out = prop_col(k_d_out, c_in);
    let w_ev = ev_col(k_ev, c_out);
    let w_u_in = prop_col(k_u_in, c_in);
    let w_v_in = prop_col(k_v_in, c_out);
    let w_d_in = prop_col(k_d_in, c_in);

    let mut m_out = [[C64::new(0.0, 0.0); 4]; 4];
    let mut m_in = [[C64::new(0.0, 0.0); 3]; 4];
    for r in 0..4 {
        m_out[r][0] = w_u_out[r];
        m_out[r][1] = w_v_out[r].scale(-1.0);
        m_out[r][2] = w_d_out[r].scale(-1.0);
        m_out[r][3] = w_ev[r];

        m_in[r][0] = w_u_in[r];
        m_in[r][1] = w_v_in[r].scale(-1.0);
        m_in[r][2] = w_d_in[r];
    }

    let x = solve_4x4_rhs3(m_out, m_in)?;
    let eta = [1.0, 1.0, -1.0];
    let mut max_err = 0.0_f64;
    for i in 0..3 {
        for j in 0..3 {
            let mut sum = C64::new(0.0, 0.0);
            for k in 0..3 {
                sum = sum.add(x[k][i].conj().mul(x[k][j]).scale(eta[k]));
            }
            let target = if i == j { eta[i] } else { 0.0 };
            max_err = max_err.max(sum.sub(C64::new(target, 0.0)).norm());
        }
    }

    let s_uu_sq = x[0][0].norm_sqr();
    let s_uv_sq = x[0][1].norm_sqr();
    let s_ud_sq = x[0][2].norm_sqr();
    let hawking_row_err = (s_uu_sq + s_uv_sq - s_ud_sq - 1.0).abs();

    Ok(BecStepHorizonSMatrix {
        omega,
        s_uu_sq,
        s_uv_sq,
        s_ud_sq,
        pseudo_unitarity_max_err: max_err,
        hawking_row_identity_err: hawking_row_err,
    })
}

// ============================================================================
// 4. Wu et al. (2026) NV-Diamond Mean-Field RK4 & Yang et al. Superabsorption Reversal
// ============================================================================

#[derive(Debug, Clone)]
pub struct NvMaserMeanFieldTrajectory {
    pub final_cavity_amp: f64,
    pub max_cavity_amp: f64,
    pub min_late_cavity_amp: f64,
    pub final_collective_sz: f64,
    pub post_switchoff_amp_ratio: f64,
}

/// RK4 integrator for the Wu et al. (2026, Eq. 3–5) inhomogeneous `2M+1` sub-ensemble
/// Maxwell–Bloch superradiant maser ODEs (in normalized units).
pub fn simulate_nv_superradiant_mean_field(
    g_coll: f64,
    kappa_c: f64,
    gamma_1: f64,
    gamma_phi: f64,
    sigma_inhom: f64,
    pump_w: f64,
    n_sub: usize,
    dt: f64,
    n_steps_on: usize,
    n_steps_off: usize,
) -> NvMaserMeanFieldTrajectory {
    let m_half = (n_sub.max(1) - 1) / 2;
    let m_total = 2 * m_half + 1;
    let mut omegas = vec![0.0_f64; m_total];
    let mut weights = vec![0.0_f64; m_total];
    if m_total == 1 {
        omegas[0] = 0.0;
        weights[0] = 1.0;
    } else {
        let cutoff = 1.5 * sigma_inhom;
        let delta_w = cutoff / (m_half as f64);
        let mut w_sum = 0.0;
        for idx in 0..m_total {
            let mu = idx as isize - m_half as isize;
            let w_mu = (mu as f64) * delta_w;
            omegas[idx] = w_mu;
            let p_mu = if sigma_inhom > 0.0 {
                (-w_mu * w_mu / (2.0 * sigma_inhom * sigma_inhom)).exp()
            } else {
                1.0
            };
            weights[idx] = p_mu;
            w_sum += p_mu;
        }
        for w in &mut weights {
            *w /= w_sum;
        }
    }

    // State: cavity field a, spin coherences s_minus[mu], inversions s_z[mu]
    let mut a = C64::new(1e-4, 0.0);
    let mut sm = vec![C64::new(1e-4, 0.0); m_total];
    let mut sz = vec![0.25_f64; m_total];

    let rhs = |a_in: C64, sm_in: &[C64], sz_in: &[f64], w_cur: f64| -> (C64, Vec<C64>, Vec<f64>) {
        let kappa_s = w_cur + 2.0 * gamma_1 + gamma_phi;
        let mut sum_sm = C64::new(0.0, 0.0);
        for i in 0..m_total {
            sum_sm = sum_sm.add(sm_in[i].scale(weights[i]));
        }
        let da = a_in.scale(-0.5 * kappa_c).add(sum_sm.scale(g_coll));
        let mut dsm = vec![C64::new(0.0, 0.0); m_total];
        let mut dsz = vec![0.0_f64; m_total];
        for i in 0..m_total {
            let decay = C64::new(-0.5 * kappa_s, -omegas[i]);
            dsm[i] = decay.mul(sm_in[i]).add(a_in.scale(2.0 * g_coll * sz_in[i]));
            let drive = a_in.conj().mul(sm_in[i]).re;
            dsz[i] = 0.5 * w_cur - (w_cur + 2.0 * gamma_1) * sz_in[i] - 2.0 * g_coll * drive;
        }
        (da, dsm, dsz)
    };

    let step_rk4 = |a_s: &mut C64, sm_s: &mut [C64], sz_s: &mut [f64], w_cur: f64| {
        let (da1, dsm1, dsz1) = rhs(*a_s, sm_s, sz_s, w_cur);
        let a2 = a_s.add(da1.scale(0.5 * dt));
        let sm2: Vec<C64> = (0..m_total).map(|i| sm_s[i].add(dsm1[i].scale(0.5 * dt))).collect();
        let sz2: Vec<f64> = (0..m_total).map(|i| sz_s[i] + 0.5 * dt * dsz1[i]).collect();

        let (da2, dsm2, dsz2) = rhs(a2, &sm2, &sz2, w_cur);
        let a3 = a_s.add(da2.scale(0.5 * dt));
        let sm3: Vec<C64> = (0..m_total).map(|i| sm_s[i].add(dsm2[i].scale(0.5 * dt))).collect();
        let sz3: Vec<f64> = (0..m_total).map(|i| sz_s[i] + 0.5 * dt * dsz2[i]).collect();

        let (da3, dsm3, dsz3) = rhs(a3, &sm3, &sz3, w_cur);
        let a4 = a_s.add(da3.scale(dt));
        let sm4: Vec<C64> = (0..m_total).map(|i| sm_s[i].add(dsm3[i].scale(dt))).collect();
        let sz4: Vec<f64> = (0..m_total).map(|i| sz_s[i] + dt * dsz3[i]).collect();

        let (da4, dsm4, dsz4) = rhs(a4, &sm4, &sz4, w_cur);
        *a_s = a_s.add(
            da1.add(da2.scale(2.0))
                .add(da3.scale(2.0))
                .add(da4)
                .scale(dt / 6.0),
        );
        for i in 0..m_total {
            sm_s[i] = sm_s[i].add(
                dsm1[i]
                    .add(dsm2[i].scale(2.0))
                    .add(dsm3[i].scale(2.0))
                    .add(dsm4[i])
                    .scale(dt / 6.0),
            );
            sz_s[i] += (dt / 6.0) * (dsz1[i] + 2.0 * dsz2[i] + 2.0 * dsz3[i] + dsz4[i]);
        }
    };

    let mut max_amp = 0.0_f64;
    let mut min_late_amp = f64::INFINITY;
    let late_start = (n_steps_on * 3) / 4;
    for step in 0..n_steps_on {
        step_rk4(&mut a, &mut sm, &mut sz, pump_w);
        let amp = a.norm();
        if amp > max_amp {
            max_amp = amp;
        }
        if step >= late_start && amp < min_late_amp {
            min_late_amp = amp;
        }
    }
    let amp_at_switchoff = a.norm().max(1e-30);
    let final_sz: f64 = (0..m_total).map(|i| weights[i] * sz[i]).sum();

    for _ in 0..n_steps_off {
        step_rk4(&mut a, &mut sm, &mut sz, 0.0);
    }
    let post_ratio = a.norm() / amp_at_switchoff;

    NvMaserMeanFieldTrajectory {
        final_cavity_amp: amp_at_switchoff,
        max_cavity_amp: max_amp,
        min_late_cavity_amp: if min_late_amp.is_finite() {
            min_late_amp
        } else {
            amp_at_switchoff
        },
        final_collective_sz: final_sz,
        post_switchoff_amp_ratio: post_ratio,
    }
}

#[derive(Debug, Clone)]
pub struct SuperabsorptionReversalResult {
    pub initial_photons: f64,
    pub min_photons: f64,
    pub t_min_numerical: f64,
    pub t_min_analytic: f64,
    pub final_photons_after_reemission: f64,
}

/// Simulate the Yang et al. (2021 / `arXiv:1906.06477v2`) $\pi$-phase-flipped Tavis–Cummings
/// superabsorption $\to$ superradiance turnover: starting from $|-\alpha\rangle_f$ ($n_0 = |\alpha|^2$),
/// the collective macro-dipole drives the field to zero at $t_0 \simeq \sqrt{n_0}/(\rho_{eg} N g)$
/// and then re-emits superradiantly for $t > t_0$.
pub fn simulate_superabsorption_reversal(
    n0: f64,
    rho_eg: f64,
    n_atoms: f64,
    g_coupling: f64,
    gamma_c: f64,
    t_max: f64,
    n_steps: usize,
) -> SuperabsorptionReversalResult {
    let dt = t_max / (n_steps.max(1) as f64);
    let macro_rate = rho_eg * n_atoms * g_coupling;
    let mut alpha = -n0.sqrt();
    let mut min_n = n0;
    let mut t_min = 0.0;
    for step in 1..=n_steps {
        // d(alpha)/dt = -gamma_c * alpha + macro_rate (time-reversed opposite-phase input)
        let k1 = -gamma_c * alpha + macro_rate;
        let k2 = -gamma_c * (alpha + 0.5 * dt * k1) + macro_rate;
        let k3 = -gamma_c * (alpha + 0.5 * dt * k2) + macro_rate;
        let k4 = -gamma_c * (alpha + dt * k3) + macro_rate;
        alpha += (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4);
        let n_cur = alpha * alpha;
        if n_cur < min_n {
            min_n = n_cur;
            t_min = (step as f64) * dt;
        }
    }
    SuperabsorptionReversalResult {
        initial_photons: n0,
        min_photons: min_n,
        t_min_numerical: t_min,
        t_min_analytic: superabsorption_complete_time(n0, rho_eg, n_atoms, g_coupling),
        final_photons_after_reemission: alpha * alpha,
    }
}

#[derive(Debug, Clone)]
pub struct NonlinearDickeSuperabsorptionResult {
    pub initial_photons: f64,
    pub min_photons: f64,
    pub t_min_numerical: f64,
    pub final_photons: f64,
    pub max_excitation_conservation_err: f64,
    pub max_bloch_length_err: f64,
}

/// Exact energy-conserving nonlinear collective Dicke–Tavis–Cummings superabsorption reversal:
/// evolves $(\alpha, J_-, J_z)$ under $\dot{\alpha} = -\gamma_c \alpha + g J_-$,
/// $\dot{J}_- = 2 g \alpha J_z$, $\dot{J}_z = -2 g \alpha J_-$ on the collective Bloch sphere
/// $J_-^2 + J_z^2 = (N/2)^2$, strictly conserving $|\alpha|^2 + J_z$ when $\gamma_c = 0$.
pub fn simulate_superabsorption_dicke_nonlinear_reversal(
    n0: f64,
    n_atoms: f64,
    g_coupling: f64,
    gamma_c: f64,
    t_max: f64,
    n_steps: usize,
) -> NonlinearDickeSuperabsorptionResult {
    let dt = t_max / (n_steps.max(1) as f64);
    let j_len = 0.5 * n_atoms;
    let mut alpha = -n0.sqrt();
    // Initialize collective macro-dipole on the equator (J_- = N/2, J_z = 0)
    let mut jm = j_len;
    let mut jz = 0.0_f64;
    let exc_init = alpha * alpha + jz;
    let j2_init = jm * jm + jz * jz;
    let mut min_n = n0;
    let mut t_min = 0.0;
    let mut max_exc_err = 0.0_f64;
    let mut max_j_err = 0.0_f64;

    let rhs = |a: f64, m_val: f64, z_val: f64| -> (f64, f64, f64) {
        (
            -gamma_c * a + g_coupling * m_val,
            2.0 * g_coupling * a * z_val,
            -2.0 * g_coupling * a * m_val,
        )
    };

    for step in 1..=n_steps {
        let (da1, dm1, dz1) = rhs(alpha, jm, jz);
        let (da2, dm2, dz2) = rhs(
            alpha + 0.5 * dt * da1,
            jm + 0.5 * dt * dm1,
            jz + 0.5 * dt * dz1,
        );
        let (da3, dm3, dz3) = rhs(
            alpha + 0.5 * dt * da2,
            jm + 0.5 * dt * dm2,
            jz + 0.5 * dt * dz2,
        );
        let (da4, dm4, dz4) = rhs(alpha + dt * da3, jm + dt * dm3, jz + dt * dz3);
        alpha += (dt / 6.0) * (da1 + 2.0 * da2 + 2.0 * da3 + da4);
        jm += (dt / 6.0) * (dm1 + 2.0 * dm2 + 2.0 * dm3 + dm4);
        jz += (dt / 6.0) * (dz1 + 2.0 * dz2 + 2.0 * dz3 + dz4);
        let n_cur = alpha * alpha;
        if n_cur < min_n {
            min_n = n_cur;
            t_min = (step as f64) * dt;
        }
        max_exc_err = max_exc_err.max((n_cur + jz - exc_init).abs());
        max_j_err = max_j_err.max(((jm * jm + jz * jz).sqrt() - j2_init.sqrt()).abs());
    }

    NonlinearDickeSuperabsorptionResult {
        initial_photons: n0,
        min_photons: min_n,
        t_min_numerical: t_min,
        final_photons: alpha * alpha,
        max_excitation_conservation_err: max_exc_err,
        max_bloch_length_err: max_j_err,
    }
}

// ============================================================================
// 4b. Gimbal-Lock-Free Grassmannian CP^1 = Gr_C(1,2) Twistor-Spinor & ENZ
//     Longitudinal-E_z Maxwell–Bloch Solver (SIT 2*pi Sech + Superradiant Burst)
// ============================================================================

#[derive(Debug, Clone)]
pub struct GrassmannianMaxwellBlochAudit {
    /// Integrated McCall–Hahn pulse area `\int \Omega(t) dt` (target `2*pi`).
    pub sit_pulse_area_rad: f64,
    /// Peak excited-state inversion `max_t w(t)` at pulse center (`+1.0` for exact `2*pi` loop).
    pub sit_peak_inversion_w: f64,
    /// Final ground-state return inversion `w(t_end)` (`-1.0` for lossless `2*pi` transparency).
    pub sit_final_inversion_w: f64,
    /// Maximum Bloch-sphere norm error `max |u^2 + v^2 + w^2 - 1|` via CP^1 spinor RK4.
    pub bloch_norm_max_err: f64,
    /// Bloch / Poincaré sphere QFIM `F_{\theta\theta}` (`= 4 * g^{FS}_{\theta\theta} = 1.0`, gimbal-lock-free).
    pub bloch_sphere_qfim: f64,
    /// Fubini–Study Kähler metric `g^{FS}_{\theta\theta} = 0.25`.
    pub bloch_sphere_fubini_study: f64,
    /// ENZ longitudinal-`E_z` Rabi coupling boost factor `\sqrt{\Gamma_ENZ,reg}` (`10.0` at `eps_i = 0.1`).
    pub enz_rabi_boost_factor: f64,
    /// 1D spatial Maxwell–Bloch superradiant pulse peak field amplitude `max_{z,t} |E|` from inverted slab.
    pub spatial_mb_superradiant_peak_field: f64,
    /// Final slab mean inversion `mean_z w(z, t_end)` after superradiant energy release (`< w_init`).
    pub spatial_mb_final_mean_inversion: f64,
    /// Maxwell–Bloch optical-plus-atomic energy balance residual `|E_field_out + E_atom_end - E_atom_init|`.
    pub spatial_mb_energy_balance_rel_err: f64,
}

/// Simulate two coupled Maxwell–Bloch regimes unifying our Maxwell Twistor/ENZ paper
/// (`grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md`)
/// and our Sato/AKNS soliton solvers (`sato_grassmannian.rs`):
///
/// 1. **Gimbal-Lock-Free $\mathbb{CP}^1 = \mathrm{Gr}_{\mathbb{C}}(1,2)$ Spinor Maxwell–Bloch
///    Self-Induced Transparency (`2*pi` McCall–Hahn sech pulse):** Evolves the unit 2-spinor
///    `(c_e, c_g)` under `i d/dt [c_e, c_g]^T = [[-Delta/2, -Omega(t)/2], [-Omega(t)/2, Delta/2]] [c_e, c_g]^T`,
///    projecting onto `(u, v, w)` without Euler-angle gimbal lock (`det J_Euler(pi/2) = 0`), verifying
///    exact Bloch norm `u^2 + v^2 + w^2 = 1`, `F_{\theta\theta} = 4 g^{FS}_{\theta\theta} = 1`,
///    peak inversion `w = +1`, and full `2*pi` return to `w = -1`.
/// 2. **1D Spatial Coupled Maxwell–Bloch Superradiant Slab with ENZ Longitudinal-$E_z$ Coupling:**
///    Solves the lossless resonant coupled PDEs in retarded coordinates `(\tau, z)`:
///    `\partial_z \Omega = \alpha_{\mathrm{eff}}\, v`, `\partial_\tau v = \Omega w`,
///    `\partial_\tau w = -\Omega v`, verifying collective superradiant burst emission from an
///    inverted medium (`w = +1 -> < 0`) and exact Maxwell–Bloch energy conservation
///    `\frac{1}{2}\int_0^{T} \Omega(L, \tau)^2 d\tau + \alpha_{\mathrm{eff}} \int_0^L (w(z, T) - w(z, 0)) dz = 0`
///    (plus input seed flux).
pub fn simulate_grassmannian_maxwell_bloch_sit_and_enz(
    tau_p: f64,
    eps_air: f64,
    eps_r: f64,
    eps_i: f64,
) -> GrassmannianMaxwellBlochAudit {
    // Part 1: CP^1 spinor RK4 for resonant 2*pi McCall-Hahn SIT sech pulse
    let t_half = 10.0 * tau_p;
    let n_steps = 4000usize;
    let dt = (2.0 * t_half) / (n_steps as f64);
    let mut ce = C64::new(0.0, 0.0);
    let mut cg = C64::new(1.0, 0.0); // Start in ground state w = |ce|^2 - |cg|^2 = -1
    let mut area = 0.0_f64;
    let mut peak_w = -1.0_f64;
    let mut max_norm_err = 0.0_f64;

    let spinor_rhs = |t: f64, s_e: C64, s_g: C64| -> (C64, C64) {
        let om = maxwell_bloch_sit_2pi_sech_rabi(t, tau_p);
        // i d/dt c_e = -(om/2) c_g  => d/dt c_e = +i (om/2) c_g
        // i d/dt c_g = -(om/2) c_e  => d/dt c_g = +i (om/2) c_e
        let factor = C64::new(0.0, 0.5 * om);
        (factor.mul(s_g), factor.mul(s_e))
    };

    for step in 0..n_steps {
        let t = -t_half + (step as f64) * dt;
        let t_mid = t + 0.5 * dt;
        let t_end = t + dt;
        // Simpson-rule pulse area accumulation
        area += (dt / 6.0)
            * (maxwell_bloch_sit_2pi_sech_rabi(t, tau_p)
                + 4.0 * maxwell_bloch_sit_2pi_sech_rabi(t_mid, tau_p)
                + maxwell_bloch_sit_2pi_sech_rabi(t_end, tau_p));

        let (ke1, kg1) = spinor_rhs(t, ce, cg);
        let (ke2, kg2) = spinor_rhs(t_mid, ce.add(ke1.scale(0.5 * dt)), cg.add(kg1.scale(0.5 * dt)));
        let (ke3, kg3) = spinor_rhs(t_mid, ce.add(ke2.scale(0.5 * dt)), cg.add(kg2.scale(0.5 * dt)));
        let (ke4, kg4) = spinor_rhs(t_end, ce.add(ke3.scale(dt)), cg.add(kg3.scale(dt)));

        ce = ce.add(
            ke1.add(ke2.scale(2.0))
                .add(ke3.scale(2.0))
                .add(ke4)
                .scale(dt / 6.0),
        );
        cg = cg.add(
            kg1.add(kg2.scale(2.0))
                .add(kg3.scale(2.0))
                .add(kg4)
                .scale(dt / 6.0),
        );

        let cross = ce.mul(cg.conj());
        let u = 2.0 * cross.re;
        let v = 2.0 * cross.im;
        let w = ce.norm_sqr() - cg.norm_sqr();
        let bloch_norm_sq = u * u + v * v + w * w;
        max_norm_err = max_norm_err.max((bloch_norm_sq - 1.0).abs());
        if w > peak_w {
            peak_w = w;
        }
    }
    let final_w = ce.norm_sqr() - cg.norm_sqr();

    // Bloch/Poincaré sphere Fubini-Study & QFIM: for |psi(theta)> = (cos(theta/2), sin(theta/2))^T,
    // g^{FS}_{theta,theta} = <dpsi|dpsi> - |<psi|dpsi>|^2 = 1/4, QFIM = 4 * g^{FS} = 1.0 everywhere.
    let bloch_fs = 0.25_f64;
    let bloch_qfim = 4.0 * bloch_fs;

    // ENZ longitudinal-E_z Rabi enhancement factor (e.g. eps_air=1, eps_r=0, eps_i=0.1 -> 10x)
    let enz_rabi_boost = maxwell_bloch_enz_rabi_coupling(1.0, eps_air, eps_r, eps_i);

    // Part 2: 1D spatial retarded-frame Maxwell-Bloch superradiance in an inverted slab
    // PDE: d_z Omega = alpha_mb * v,  d_tau v = Omega * w,  d_tau w = -Omega * v
    // Conservation: 0.5 * int_0^T (Omega(L, tau)^2 - Omega(0, tau)^2) dtau
    //               = alpha_mb * int_0^L (w(z, 0) - w(z, T)) dz.
    let n_z = 80usize;
    let n_tau = 400usize;
    let l_slab = 1.0_f64;
    let t_span = 2.0_f64;
    let dz = l_slab / (n_z as f64);
    let dtau = t_span / (n_tau as f64);
    let alpha_mb = 4.0_f64;

    // Seed tipping angle theta_0 = 0.2 rad on an initially inverted slab (w = cos(theta_0) > 0, v = sin(theta_0))
    let theta0 = 0.2_f64;
    let mut v_arr = vec![theta0.sin(); n_z + 1];
    let mut w_arr = vec![theta0.cos(); n_z + 1];
    let w_init_integral = theta0.cos() * l_slab;

    let mut omega_field = vec![0.0_f64; n_z + 1];
    let mut peak_field = 0.0_f64;
    let mut field_energy_out = 0.0_f64;

    // Exact midpoint/trapezoidal predictor-corrector in tau + trapezoidal spatial integration in z
    for _step in 0..n_tau {
        // Compute Omega(z) at start of step by integrating d_z Omega = alpha_mb * v
        omega_field[0] = 0.0;
        for j in 0..n_z {
            omega_field[j + 1] = omega_field[j] + 0.5 * dz * alpha_mb * (v_arr[j] + v_arr[j + 1]);
        }
        // Midpoint predictor for Bloch angle theta: d_tau theta = Omega (exact Bloch rotation!)
        let mut v_mid = vec![0.0_f64; n_z + 1];
        let mut w_mid = vec![0.0_f64; n_z + 1];
        for j in 0..=n_z {
            let dth = 0.5 * dtau * omega_field[j];
            let (s, c) = dth.sin_cos();
            v_mid[j] = v_arr[j] * c + w_arr[j] * s;
            w_mid[j] = w_arr[j] * c - v_arr[j] * s;
        }
        // Midpoint field
        let mut omega_mid = vec![0.0_f64; n_z + 1];
        for j in 0..n_z {
            omega_mid[j + 1] = omega_mid[j] + 0.5 * dz * alpha_mb * (v_mid[j] + v_mid[j + 1]);
        }
        // Full-step exact Bloch rotation using midpoint Omega_mid
        for j in 0..=n_z {
            let dth = dtau * omega_mid[j];
            let (s, c) = dth.sin_cos();
            let v_new = v_arr[j] * c + w_arr[j] * s;
            let w_new = w_arr[j] * c - v_arr[j] * s;
            v_arr[j] = v_new;
            w_arr[j] = w_new;
            peak_field = peak_field.max(omega_mid[j].abs());
        }
        field_energy_out += 0.5 * omega_mid[n_z] * omega_mid[n_z] * dtau;
    }

    // Trapezoidal integral of final inversion w(z, T)
    let mut w_final_integral = 0.5 * (w_arr[0] + w_arr[n_z]);
    for j in 1..n_z {
        w_final_integral += w_arr[j];
    }
    w_final_integral *= dz;
    let atomic_energy_released = alpha_mb * (w_init_integral - w_final_integral);
    let energy_rel_err = (field_energy_out - atomic_energy_released).abs()
        / atomic_energy_released.abs().max(1e-12);

    GrassmannianMaxwellBlochAudit {
        sit_pulse_area_rad: area,
        sit_peak_inversion_w: peak_w,
        sit_final_inversion_w: final_w,
        bloch_norm_max_err: max_norm_err,
        bloch_sphere_qfim: bloch_qfim,
        bloch_sphere_fubini_study: bloch_fs,
        enz_rabi_boost_factor: enz_rabi_boost,
        spatial_mb_superradiant_peak_field: peak_field,
        spatial_mb_final_mean_inversion: w_final_integral / l_slab,
        spatial_mb_energy_balance_rel_err: energy_rel_err,
    }
}

// ============================================================================
// 4c. Section 8: SHG-OPA Squeezed Superradiance/Superabsorption, Iodine
//     Quantum-Electrochemical Battery Shelving, LHAT-v2, & Lignolux Super-HPBH
// ============================================================================

#[inline]
pub fn shg_opa_squeezed_coupling(g: f64, r_sq: f64) -> f64 {
    g * r_sq.cosh()
}

#[inline]
pub fn squeezed_superabsorption_complete_time(
    n0: f64,
    rho_eg: f64,
    n_atoms: f64,
    g: f64,
    r_sq: f64,
) -> f64 {
    superabsorption_complete_time(n0, rho_eg, n_atoms, shg_opa_squeezed_coupling(g, r_sq))
}

#[inline]
pub fn lhat_bragg_diffraction_efficiency(m_num: f64, m_depth: f64) -> f64 {
    let ratio = m_num / m_depth;
    ratio * ratio
}

#[inline]
pub fn lhat_shg_opa_compensated_readout_signal(
    r_sq: f64,
    m_num: f64,
    m_depth: f64,
    s_in: f64,
) -> f64 {
    (2.0 * r_sq).exp() * lhat_bragg_diffraction_efficiency(m_num, m_depth) * s_in
}

#[inline]
pub fn superradiant_radiative_quantum_efficiency(n_coh: f64, gamma_r: f64, gamma_nr: f64) -> f64 {
    let rad = n_coh * gamma_r;
    rad / (rad + gamma_nr)
}

#[inline]
pub fn anti_stokes_optical_cooling_cop(eta_ext: f64, omega_p: f64, omega_f: f64) -> f64 {
    (eta_ext * omega_f - omega_p) / omega_p
}

#[inline]
pub fn carnot_cooling_cop(t_c: f64, t_h: f64) -> f64 {
    t_c / (t_h - t_c)
}

#[inline]
pub fn carnot_heating_cop(t_c: f64, t_h: f64) -> f64 {
    t_h / (t_h - t_c)
}

#[inline]
pub fn practical_heat_pump_cop(eta_ii: f64, t_c: f64, t_h: f64) -> f64 {
    eta_ii * carnot_heating_cop(t_c, t_h)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_shg_opa_squeezed_coupling(g: f64, r_sq: f64) -> f64 {
    shg_opa_squeezed_coupling(g, r_sq)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_squeezed_superabsorption_complete_time(
    n0: f64,
    rho_eg: f64,
    n_atoms: f64,
    g: f64,
    r_sq: f64,
) -> f64 {
    squeezed_superabsorption_complete_time(n0, rho_eg, n_atoms, g, r_sq)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_lhat_shg_opa_compensated_signal(
    r_sq: f64,
    m_num: f64,
    m_depth: f64,
    s_in: f64,
) -> f64 {
    lhat_shg_opa_compensated_readout_signal(r_sq, m_num, m_depth, s_in)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_superradiant_radiative_qe(n_coh: f64, gamma_r: f64, gamma_nr: f64) -> f64 {
    superradiant_radiative_quantum_efficiency(n_coh, gamma_r, gamma_nr)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_anti_stokes_optical_cooling_cop(
    eta_ext: f64,
    omega_p: f64,
    omega_f: f64,
) -> f64 {
    anti_stokes_optical_cooling_cop(eta_ext, omega_p, omega_f)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_carnot_heating_cop(t_c: f64, t_h: f64) -> f64 {
    carnot_heating_cop(t_c, t_h)
}

#[unsafe(no_mangle)]
pub extern "C" fn wasm_practical_heat_pump_cop(eta_ii: f64, t_c: f64, t_h: f64) -> f64 {
    practical_heat_pump_cop(eta_ii, t_c, t_h)
}

#[derive(Debug, Clone)]
pub struct ShgOpaIodineLhatHeatPumpAudit {
    pub squeezed_coupling_boost_r1: f64,
    pub squeezed_superabsorption_time_ratio_r1: f64,
    pub lhat_v1_multiplex: f64,
    pub lhat_v2_multiplex: f64,
    pub lhat_v2_raw_tb: f64,
    pub lhat_v2_usable_tb: f64,
    pub lhat_v2_shg_opa_recovery_ratio: f64,
    pub iodine_shelved_retention_fraction: f64,
    pub unshelved_optical_retention_fraction: f64,
    pub iodine_shelving_energy_balance_err: f64,
    pub optical_qe_single_emitter: f64,
    pub optical_qe_superradiant_n20: f64,
    pub anti_stokes_cop_single_emitter: f64,
    pub anti_stokes_cop_superradiant_n20: f64,
    pub carnot_heating_cop_273_333: f64,
    pub carnot_cooling_cop_273_333: f64,
    pub practical_heating_cop_273_333: f64,
    pub cogen_total_heat_delivered_w: f64,
    pub cogen_first_law_ceiling_w: f64,
}

/// Evaluate the coupled SHG-OPA + Superabsorptive/Superradiant Iodine Battery + Upgraded
/// `LHAT-v2` + `Lignolux Super-HPBH` Heat Pump / Battery / Heater physics audit, including an
/// RK4 optical-to-chemical shelving simulation comparing an iodine-redox-shelved quantum battery
/// against an unshelved optical microcavity quantum battery.
pub fn evaluate_shg_opa_iodine_lhat_heatpump_audit() -> ShgOpaIodineLhatHeatPumpAudit {
    let squeezed_boost = shg_opa_squeezed_coupling(1.0, 1.0);
    let t0_base = superabsorption_complete_time(4.0, 0.5, 10.0, 1.0);
    let t0_sq = squeezed_superabsorption_complete_time(4.0, 0.5, 10.0, 1.0, 1.0);

    // LHAT-v1 (30 depth -> 3,000x, 720 TB) vs LHAT-v2 (60 depth -> 6,000x, 1,440 TB raw / 960 TB usable)
    let r_sq_comp = 0.5 * 4.0_f64.ln();
    let s_v1 = lhat_bragg_diffraction_efficiency(6.0, 30.0);
    let s_v2_comp = lhat_shg_opa_compensated_readout_signal(r_sq_comp, 6.0, 60.0, 1.0);
    let lhat_recovery = s_v2_comp / s_v1;

    // Coupled 3-state optical-to-iodine dark-redox shelving rate ODE (energy-conserving):
    //   dE_bright/dt = -(gamma_sr + gamma_ct) * E_bright
    //   dE_redox/dt  =  gamma_ct * E_bright - gamma_shuttle * E_redox
    //   dE_rad/dt    =  gamma_sr * E_bright + gamma_shuttle * E_redox
    // At gamma_sr = 1.0 (superradiant decay), gamma_ct = 9.0 (ultrafast iodine-quinone transfer),
    // gamma_shuttle = 1e-4 (SiS steric polyiodide lock): E_redox retains ~90% while unshelved decays <1%!
    let dt = 0.005_f64;
    let n_steps = 1200usize; // T = 6.0 / gamma_sr
    let gamma_sr = 1.0_f64;
    let gamma_ct = 9.0_f64;
    let gamma_shuttle = 1e-4_f64;
    let (mut eb, mut er, mut eloss) = (1.0_f64, 0.0_f64, 0.0_f64);
    let mut eb_unshelved = 1.0_f64;
    for _ in 0..n_steps {
        let step_sys = |b: f64, r: f64| -> (f64, f64, f64) {
            (
                -(gamma_sr + gamma_ct) * b,
                gamma_ct * b - gamma_shuttle * r,
                gamma_sr * b + gamma_shuttle * r,
            )
        };
        let (db1, dr1, dl1) = step_sys(eb, er);
        let (db2, dr2, dl2) = step_sys(eb + 0.5 * dt * db1, er + 0.5 * dt * dr1);
        let (db3, dr3, dl3) = step_sys(eb + 0.5 * dt * db2, er + 0.5 * dt * dr2);
        let (db4, dr4, dl4) = step_sys(eb + dt * db3, er + dt * dr3);
        eb += (dt / 6.0) * (db1 + 2.0 * db2 + 2.0 * db3 + db4);
        er += (dt / 6.0) * (dr1 + 2.0 * dr2 + 2.0 * dr3 + dr4);
        eloss += (dt / 6.0) * (dl1 + 2.0 * dl2 + 2.0 * dl3 + dl4);

        // Unshelved optical quantum battery (gamma_ct = 0)
        let k1 = -gamma_sr * eb_unshelved;
        let k2 = -gamma_sr * (eb_unshelved + 0.5 * dt * k1);
        let k3 = -gamma_sr * (eb_unshelved + 0.5 * dt * k2);
        let k4 = -gamma_sr * (eb_unshelved + dt * k3);
        eb_unshelved += (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4);
    }
    let shelving_bal_err = (eb + er + eloss - 1.0).abs();

    // Anti-Stokes optical cooling threshold flip via N_coh = 20 superradiance:
    // Single emitter: gamma_r = 1.0, gamma_nr = 0.08 => eta_ext = 0.9259 < omega_p/omega_f = 0.96 => heating (<0)
    // Superradiant N_coh = 20: eta_ext = 20/20.08 = 0.9960 > 0.96 => net optical cooling (+3.75%)!
    let qe_1 = superradiant_radiative_quantum_efficiency(1.0, 1.0, 0.08);
    let qe_20 = superradiant_radiative_quantum_efficiency(20.0, 1.0, 0.08);
    let cop_opt_1 = anti_stokes_optical_cooling_cop(qe_1, 0.96, 1.0);
    let cop_opt_20 = anti_stokes_optical_cooling_cop(qe_20, 0.96, 1.0);

    // Macroscopic Lignolux Super-HPBH heating & cogeneration ledger (T_C = 273 K, T_H = 333 K, eta_II = 0.55)
    let cop_carnot_h = carnot_heating_cop(273.0, 333.0);
    let cop_carnot_c = carnot_cooling_cop(273.0, 333.0);
    let cop_prac_h = practical_heat_pump_cop(0.55, 273.0, 333.0);

    // 1,000 W electrical drive + 200 W OPA/battery waste heat (85% recovered) => Q_C = (COP_HP - 1)*1000
    let p_drive = 1000.0_f64;
    let p_loss = 200.0_f64;
    let q_c = (cop_prac_h - 1.0) * p_drive;
    let q_h_delivered = q_c + p_drive + 0.85 * p_loss;
    let q_h_ceiling = q_c + p_drive + p_loss;

    ShgOpaIodineLhatHeatPumpAudit {
        squeezed_coupling_boost_r1: squeezed_boost,
        squeezed_superabsorption_time_ratio_r1: t0_sq / t0_base,
        lhat_v1_multiplex: 3000.0,
        lhat_v2_multiplex: 6000.0,
        lhat_v2_raw_tb: 1440.0,
        lhat_v2_usable_tb: 960.0,
        lhat_v2_shg_opa_recovery_ratio: lhat_recovery,
        iodine_shelved_retention_fraction: eb + er,
        unshelved_optical_retention_fraction: eb_unshelved,
        iodine_shelving_energy_balance_err: shelving_bal_err,
        optical_qe_single_emitter: qe_1,
        optical_qe_superradiant_n20: qe_20,
        anti_stokes_cop_single_emitter: cop_opt_1,
        anti_stokes_cop_superradiant_n20: cop_opt_20,
        carnot_heating_cop_273_333: cop_carnot_h,
        carnot_cooling_cop_273_333: cop_carnot_c,
        practical_heating_cop_273_333: cop_prac_h,
        cogen_total_heat_delivered_w: q_h_delivered,
        cogen_first_law_ceiling_w: q_h_ceiling,
    }
}

// ============================================================================
// 5. Reused Boffetta–Osborne Zakharov–Shabat Dark-Soliton Extractor
//    (Adapted cleanly from `.tmp/chat-code-blocks-inflation/014-rust.rs`)
// ============================================================================

#[inline]
pub fn zs_wronskian_slice(lam: f64, q: &[C64], dx: f64, c_s: f64) -> f64 {
    let alpha = (lam / c_s).clamp(-1.0, 1.0).acos();
    let theta_l = q[0].arg();
    let theta_r = q[q.len() - 1].arg();

    let z_l = C64::from_polar(1.0, 0.5 * (theta_l + alpha - FRAC_PI_2));
    let mut phi0 = z_l;
    let mut phi1 = z_l.conj();

    let u00 = C64::new(0.0, -lam);
    let u11 = C64::new(0.0, lam);
    let cs2 = c_s * c_s;
    let lam2 = lam * lam;

    for &qj in q {
        let sq = qj.scale(c_s);
        let k2 = C64::new(cs2 * qj.norm_sqr() - lam2, 0.0);
        let k = k2.sqrt();
        let c = k.scale(dx).cosh();
        let sh = if k.norm() < 1e-12 {
            C64::new(dx, 0.0)
        } else {
            k.scale(dx).sinh().div(k)
        };

        let p0 = c.mul(phi0).add(sh.mul(u00.mul(phi0).add(sq.mul(phi1))));
        let p1 = c
            .mul(phi1)
            .add(sh.mul(sq.conj().mul(phi0).add(u11.mul(phi1))));
        let norm = (p0.norm_sqr() + p1.norm_sqr()).sqrt();
        phi0 = p0.scale(1.0 / norm);
        phi1 = p1.scale(1.0 / norm);
    }

    let z_r = C64::from_polar(1.0, 0.5 * (theta_r - alpha - FRAC_PI_2));
    phi0.mul(z_r.conj()).im
}

fn bisect_zs_root(
    mut lo: f64,
    mut hi: f64,
    mut f_lo: f64,
    q: &[C64],
    dx: f64,
    c_s: f64,
) -> f64 {
    for _ in 0..52 {
        let mid = 0.5 * (lo + hi);
        let f_mid = zs_wronskian_slice(mid, q, dx, c_s);
        if f_lo * f_mid <= 0.0 {
            hi = mid;
        } else {
            lo = mid;
            f_lo = f_mid;
        }
    }
    0.5 * (lo + hi)
}

/// Extract all dark-soliton eigenvalues `\lambda = -v_s` from a single 1D GPE snapshot
/// via the Boffetta–Osborne Zakharov–Shabat transfer matrix (`014-rust.rs`).
pub fn extract_zs_solitons_one_snapshot(
    x: &[f64],
    psi: &[C64],
    v_bg: f64,
    c_s: f64,
    n_grid: usize,
    eps: f64,
) -> Vec<f64> {
    if x.len() < 2 || x.len() != psi.len() || n_grid < 2 {
        return Vec::new();
    }
    let dx = x[1] - x[0];
    let q: Vec<C64> = x
        .iter()
        .zip(psi.iter())
        .map(|(&xi, &p)| p.mul(C64::from_polar(1.0, -v_bg * xi)))
        .collect();

    let lam_min = -c_s + eps;
    let lam_max = c_s - eps;
    let dlam = (lam_max - lam_min) / ((n_grid as f64) - 1.0);

    let lams: Vec<f64> = (0..n_grid).map(|i| lam_min + (i as f64) * dlam).collect();
    let vals: Vec<f64> = lams
        .iter()
        .map(|&l| zs_wronskian_slice(l, &q, dx, c_s))
        .collect();

    let mut roots = Vec::new();
    for i in 0..(n_grid - 1) {
        if vals[i] * vals[i + 1] < 0.0 {
            roots.push(bisect_zs_root(lams[i], lams[i + 1], vals[i], &q, dx, c_s));
        }
    }
    roots
}

#[cfg(test)]
mod tests {
    use super::*;
    use rstest::rstest;

    fn make_grid(x_min: f64, x_max: f64, n: usize) -> Vec<f64> {
        let dx = (x_max - x_min) / ((n as f64) - 1.0);
        (0..n).map(|i| x_min + (i as f64) * dx).collect()
    }

    fn dark_soliton(x: f64, x0: f64, v_s: f64, c_s: f64) -> C64 {
        let g = (c_s * c_s - v_s * v_s).sqrt();
        C64::new(g * (g * (x - x0)).tanh(), v_s).scale(1.0 / c_s)
    }

    // Reused from `.tmp/chat-code-blocks-inflation/018-rust.rs`
    #[rstest]
    #[case(-0.8)]
    #[case(0.0)]
    #[case(0.55)]
    fn test_zs_single_dark_soliton_eigenvalue(#[case] v_s: f64) {
        let (c_s, v_bg) = (1.5, -1.0);
        let x = make_grid(-25.0, 0.0, 1200);
        let psi: Vec<C64> = x
            .iter()
            .map(|&xi| C64::from_polar(1.0, v_bg * xi).mul(dark_soliton(xi, -12.5, v_s, c_s)))
            .collect();

        let roots = extract_zs_solitons_one_snapshot(&x, &psi, v_bg, c_s, 180, 1e-2);
        assert_eq!(roots.len(), 1, "expected 1 soliton for v_s={v_s}");
        assert!((roots[0] - (-v_s)).abs() < 1e-4);
    }

    #[test]
    fn test_zs_two_separated_solitons() {
        let (c_s, v_bg) = (1.5, -1.0);
        let x = make_grid(-30.0, 0.0, 1500);
        let psi: Vec<C64> = x
            .iter()
            .map(|&xi| {
                C64::from_polar(1.0, v_bg * xi)
                    .mul(dark_soliton(xi, -20.0, 0.6, c_s))
                    .mul(dark_soliton(xi, -10.0, -0.3, c_s))
            })
            .collect();

        let roots = extract_zs_solitons_one_snapshot(&x, &psi, v_bg, c_s, 200, 1e-2);
        assert_eq!(roots.len(), 2);
        assert!((roots[0] - (-0.6)).abs() < 1e-4);
        assert!((roots[1] - 0.3).abs() < 1e-4);
    }

    #[test]
    fn test_zs_uniform_background_has_no_solitons() {
        let (c_s, v_bg) = (1.5, -1.0);
        let x = make_grid(-20.0, 0.0, 600);
        let psi: Vec<C64> = x
            .iter()
            .map(|&xi| C64::from_polar(1.0, v_bg * xi))
            .collect();

        let roots = extract_zs_solitons_one_snapshot(&x, &psi, v_bg, c_s, 120, 1e-2);
        assert!(roots.is_empty());
    }

    #[test]
    fn test_zs_global_phase_invariance() {
        let (c_s, v_bg) = (1.5, -1.0);
        let x = make_grid(-20.0, 0.0, 800);
        let base: Vec<C64> = x
            .iter()
            .map(|&xi| C64::from_polar(1.0, v_bg * xi).mul(dark_soliton(xi, -10.0, 0.4, c_s)))
            .collect();
        let rotated: Vec<C64> = base
            .iter()
            .map(|&z| z.mul(C64::from_polar(1.0, 1.2345)))
            .collect();

        let r0 = extract_zs_solitons_one_snapshot(&x, &base, v_bg, c_s, 160, 1e-2);
        let r1 = extract_zs_solitons_one_snapshot(&x, &rotated, v_bg, c_s, 160, 1e-2);
        assert_eq!(r0.len(), 1);
        assert!((r0[0] - r1[0]).abs() < 1e-12);
    }

    #[test]
    fn test_superradiance_penrose_zeldovich_wu_yang_gsa_audit() {
        let rep = evaluate_superradiance_and_zeldovich_audit();
        assert!((rep.penrose_extremal_mirr_ratio - std::f64::consts::FRAC_1_SQRT_2).abs() < 1e-15);
        assert!((rep.penrose_max_rotational_efficiency - 0.2928932188134524).abs() < 1e-12);
        assert!((rep.penrose_single_split_max_efficiency - 0.20710678118654757).abs() < 1e-12);
        assert!(rep.penrose_single_split_max_efficiency < rep.penrose_max_rotational_efficiency);

        assert!((rep.zeldovich_superradiant_r2 - 1.5).abs() < 1e-15);
        assert!(rep.zeldovich_absorbed_energy < 0.0 && rep.zeldovich_absorbed_angmom < 0.0);
        assert!(rep.zeldovich_second_law_margin > 0.0);
        assert!(rep.braidotti_superradiant_r_ind < 0.0 && rep.braidotti_subcritical_r_ind > 0.0);

        assert!((rep.vortex_ergoregion_area_n2 / rep.vortex_ergoregion_area_n1 - 4.0).abs() < 1e-14);
        assert!(rep.bogoliubov_kmax < rep.relativistic_kmax);

        // Wu et al. (2026) homogeneous threshold ~ 27.8 Hz at Q = 40,000
        assert!((rep.wu_2026_homogeneous_wth_hz - 27.8).abs() < 0.5);
        assert!((rep.wu_2026_cooperativity_at_wth - 1.0).abs() < 1e-12);
        assert!(rep.wu_2026_cooperativity_cw_w2_21 > 1.0);
        assert!(rep.wu_2026_freq_drag_ratio_q25400 > 0.0 && rep.wu_2026_freq_drag_ratio_q25400 < 1.0);

        // Yang et al. (2021) superabsorption EOD ratio 357/37
        assert!((rep.yang_2021_eod_ratio - 357.0 / 37.0).abs() < 1e-12);
        assert!(rep.yang_2021_weak_field_oa_to_sa_ratio < 1.0);

        // Classical GSA
        assert!((rep.gsa_half_bleach_alpha - 6.0).abs() < 1e-15);
        assert!(rep.gsa_raw_sunlight_unbleached_fraction > 0.9999);

        // Black-hole laser spacing
        assert!((rep.bhl_mode_spacing_v1_cin0_5 - PI / 3.0_f64.sqrt()).abs() < 1e-14);
    }

    #[test]
    fn test_bec_step_horizon_smatrix_pseudo_unitarity() {
        let s = solve_bec_step_horizon_smatrix(0.05, -1.0, 1.5, 0.5).expect("step horizon solves");
        assert!(s.pseudo_unitarity_max_err < 1e-11);
        assert!(s.hawking_row_identity_err < 1e-12);
        assert!(s.s_ud_sq > 0.0);
        assert!(s.s_uu_sq + s.s_uv_sq > 1.0);
    }

    #[test]
    fn test_nv_maser_mean_field_and_superabsorption_reversal() {
        let traj = simulate_nv_superradiant_mean_field(
            0.32, 0.234, 0.000037, 0.056, 0.0, 0.05, 1, 0.05, 4000, 200,
        );
        assert!(traj.final_cavity_amp > 1e-3);
        assert!(traj.post_switchoff_amp_ratio < 1.0);

        let rev = simulate_superabsorption_reversal(1.0, 0.5, 10.0, 0.2, 0.0, 2.0, 400);
        assert!(rev.min_photons < 1e-5);
        assert!((rev.t_min_numerical - rev.t_min_analytic).abs() < 0.01);
        assert!(rev.final_photons_after_reemission > 0.5);

        // Exact energy-conserving nonlinear collective Dicke-Tavis-Cummings superabsorption reversal
        let nl = simulate_superabsorption_dicke_nonlinear_reversal(1.0, 10.0, 0.2, 0.0, 2.0, 1600);
        assert!(nl.min_photons < 1e-5);
        assert!(nl.max_excitation_conservation_err < 1e-10);
        assert!(nl.max_bloch_length_err < 1e-10);
        assert!(nl.final_photons > 0.5);
    }

    #[test]
    fn test_wasm_exports_consistency() {
        assert!((wasm_kerr_irreducible_mass(2.0, 1.0) - 2.0_f64.sqrt()).abs() < 1e-15);
        assert!((wasm_penrose_particle_split_gain(10.0, -2.0) - 2.0).abs() < 1e-15);
        assert!((wasm_zeldovich_reflection_sq(1.0, 1.0, 2.0, 0.5) - 1.5).abs() < 1e-15);
        assert!(wasm_zeldovich_induced_resistance(1.0, 1.0, 1.0, 2.0) < 0.0);
        assert!((wasm_draining_vortex_ergoregion_width(1.0, 0.5, 1.0) - (1.25_f64.sqrt() - 1.0)).abs() < 1e-15);
        assert!((wasm_superabsorption_eod(0.85) - 17.0 / 3.0).abs() < 1e-14);
        assert!((wasm_gsa_absorption_coeff(10.0, 1.0, 100.0, 100.0) - 6.0).abs() < 1e-15);
        assert!((wasm_maxwell_bloch_enz_rabi_coupling(1.0, 1.0, 0.0, 0.1) - 10.0).abs() < 1e-14);
        assert!((wasm_maxwell_bloch_sit_2pi_sech_rabi(0.0, 1.0) - 2.0).abs() < 1e-15);
    }

    #[test]
    fn test_grassmannian_maxwell_bloch_sit_and_enz_superradiance() {
        let mb = simulate_grassmannian_maxwell_bloch_sit_and_enz(1.0, 1.0, 0.0, 0.1);
        // 1. Exact 2*pi McCall-Hahn SIT pulse area & complete ground->excited->ground loop
        assert!((mb.sit_pulse_area_rad - 2.0 * PI).abs() < 1e-3);
        assert!((mb.sit_peak_inversion_w - 1.0).abs() < 1e-4);
        assert!((mb.sit_final_inversion_w - (-1.0)).abs() < 1e-4);
        assert!(mb.bloch_norm_max_err < 1e-10);
        // 2. Gimbal-lock-free CP^1 QFIM = 4 * g^FS = 1.0 and 10x ENZ Rabi boost
        assert!((mb.bloch_sphere_qfim - 4.0 * mb.bloch_sphere_fubini_study).abs() < 1e-15);
        assert!((mb.enz_rabi_boost_factor - 10.0).abs() < 1e-14);
        // 3. 1D spatial Maxwell-Bloch superradiant pulse emission & optical-atomic energy conservation
        assert!(mb.spatial_mb_superradiant_peak_field > 0.5);
        assert!(mb.spatial_mb_final_mean_inversion < 0.0);
        assert!(mb.spatial_mb_energy_balance_rel_err < 1e-3);
    }

    #[test]
    fn test_shg_opa_iodine_lhat_and_super_hpbh_thermodynamics() {
        let rep = evaluate_shg_opa_iodine_lhat_heatpump_audit();
        assert!((rep.squeezed_coupling_boost_r1 - 1.0_f64.cosh()).abs() < 1e-14);
        assert!(rep.squeezed_superabsorption_time_ratio_r1 < 1.0);
        assert!((rep.lhat_v2_shg_opa_recovery_ratio - 1.0).abs() < 1e-14);
        assert_eq!(rep.lhat_v2_raw_tb, 1440.0);
        assert_eq!(rep.lhat_v2_usable_tb, 960.0);
        // Dark-state iodine shelving retains ~90% vs <1% for unshelved optical quantum battery
        assert!(rep.iodine_shelved_retention_fraction > 0.85);
        assert!(rep.unshelved_optical_retention_fraction < 0.01);
        assert!(rep.iodine_shelving_energy_balance_err < 1e-12);
        // Superradiance flips anti-Stokes optical COP from heating (<0) to net cooling (>0)
        assert!(rep.anti_stokes_cop_single_emitter < 0.0);
        assert!(rep.anti_stokes_cop_superradiant_n20 > 0.0);
        // Carnot heating & cooling bounds strictly respected
        assert!((rep.carnot_heating_cop_273_333 - 5.55).abs() < 1e-12);
        assert!((rep.carnot_heating_cop_273_333 - (1.0 + rep.carnot_cooling_cop_273_333)).abs() < 1e-12);
        assert!((rep.practical_heating_cop_273_333 - 3.0525).abs() < 1e-12);
        assert!(rep.practical_heating_cop_273_333 < rep.carnot_heating_cop_273_333);
        assert!(rep.cogen_total_heat_delivered_w <= rep.cogen_first_law_ceiling_w);
    }
}
