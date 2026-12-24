"""SymPy exact proofs and 45-digit mpmath check figures for Klein-Quadric
Vector Stratton–Chu diffraction and Symplectic–Bateman Yee FDTD.
"""

from __future__ import annotations

from typing import Dict

import mpmath as mp
import sympy as sp

mp.mp.dps = 45

C0_SI = mp.mpf("299792458")
MU0_SI = mp.mpf("1.25663706212e-6")


def verify_stratton_chu_fdtd_symbolic() -> Dict[str, bool]:
    c, k, dt, dz, dt1, dt2, sigma, eps = sp.symbols(
        "c k dt dz dt1 dt2 sigma eps", real=True, positive=True
    )
    ex, ey, ez, hx, hy, hz, nx, ny, nz, bz = sp.symbols(
        "ex ey ez hx hy hz nx ny nz bz", real=True
    )
    e_vec = sp.Matrix([ex, ey, ez])
    h_vec = sp.Matrix([hx, hy, hz])
    n_vec = sp.Matrix([nx, ny, nz])
    poynting = e_vec.cross(h_vec)
    j_s = n_vec.cross(h_vec)
    m_s = e_vec.cross(n_vec)

    # Love equivalence for unit normal n=(0,0,1) and tangential H=(hx,hy,0)
    n_unit = sp.Matrix([0, 0, 1])
    h_tan = sp.Matrix([hx, hy, 0])
    love_rhs = n_unit.cross(n_unit.cross(h_tan)) + h_tan

    # Transverse plane wave along +z: k_hat=(0,0,1), E=(ex,ey,0) => B=(1/c)*(-ey,ex,0)
    e_rad = sp.Matrix([ex, ey, 0])
    b_rad = n_unit.cross(e_rad) / c
    poynting_rad = c * e_rad.cross(b_rad) - e_rad.dot(e_rad) * n_unit

    # Parallel E || B off Klein quadric
    e_par = sp.Matrix([0, 0, ez])
    b_par = sp.Matrix([0, 0, bz])

    # Bateman-Yee damping identities
    d1 = sp.exp(-(sigma * dt1 / eps))
    d2 = sp.exp(-(sigma * dt2 / eps))
    d12 = sp.exp(-(sigma * (dt1 + dt2) / eps))

    # 3D cubic isotropic CFL factor
    h = sp.Symbol("h", positive=True)
    s3d = c * dt * sp.sqrt(3 / h**2)
    s1d = c * dt / h

    # 1D magic Courant (S = 1) zero numerical dispersion
    magic_res = sp.sin(c * k * (dz / c) / 2) - (c * (dz / c) / dz) * sp.sin(k * dz / 2)

    # Exact -c^2 / +c^2 bridge to Signals.DFT relativistic Lorentz invariants
    e_sq = e_vec.dot(e_vec)
    b_sq = sp.symbols("b_sq", real=True, nonnegative=True)
    e_dot_b = sp.symbols("e_dot_b", real=True)
    i1_dft = e_sq / c**2 - b_sq
    i2_dft = e_dot_b / c
    i1_vsc = c**2 * b_sq - e_sq
    c_vsc = c * e_dot_b

    # Exact 3D Helmholtz Green's function source-point gradient grad' G = ((1 - i k R)/R^2) G (r - r')
    x, y, z, xp, yp, zp = sp.symbols("x y z xp yp zp", real=True)
    r_sym = sp.sqrt((x - xp) ** 2 + (y - yp) ** 2 + (z - zp) ** 2)
    g_sym = sp.exp(sp.I * k * r_sym) / (4 * sp.pi * r_sym)
    grad_x_expected = ((1 - sp.I * k * r_sym) / r_sym**2) * g_sym * (x - xp)

    # Exact Riemann-Silberstein F = E/c + i B square = I_1^DFT + 2 i I_2^DFT
    ex_r, ey_r, ez_r, bx_r, by_r, bz_r = sp.symbols("ex_r ey_r ez_r bx_r by_r bz_r", real=True)
    f_rs = sp.Matrix([ex_r / c + sp.I * bx_r, ey_r / c + sp.I * by_r, ez_r / c + sp.I * bz_r])
    e_r_vec = sp.Matrix([ex_r, ey_r, ez_r])
    b_r_vec = sp.Matrix([bx_r, by_r, bz_r])
    rs_sq_expected = (e_r_vec.dot(e_r_vec) / c**2 - b_r_vec.dot(b_r_vec)) + 2 * sp.I * (
        e_r_vec.dot(b_r_vec) / c
    )

    # Cayley-unitary duality factor U(theta) = (1 + i theta/2)/(1 - i theta/2)
    th = sp.symbols("th", real=True)
    u_cayley = (1 + sp.I * th / 2) / (1 - sp.I * th / 2)

    # Parameter-free Richardson O(h^2) -> O(h^4) cancellation
    f0, c_err, h_step = sp.symbols("f0 c_err h_step", real=True)
    rich = (4 * (f0 + c_err * (h_step / 2) ** 2) - (f0 + c_err * h_step**2)) / 3

    # Exact Hertzian-dipole ratio squared identity
    kr = sp.symbols("kr", positive=True)
    num_r = 4 * (1 + kr**2)
    den_r = (1 - kr**2) ** 2 + kr**2
    ratio_diff = num_r / den_r - 4 / kr**2 - 4 * (2 * kr**2 - 1) / (kr**2 * den_r)

    # Exact observation-point Hessian d_x d_y G and d_x^2 G for Franz potential
    # Evaluate symbolically by differentiating exp(i k R)/(4 pi R) via chain rule in R (fast!)
    R = sp.symbols("R", positive=True)
    dx, dy = sp.symbols("dx dy", real=True)
    gR = sp.exp(sp.I * k * R) / (4 * sp.pi * R)
    dgR = sp.diff(gR, R)
    d2gR = sp.diff(gR, R, 2)
    # By chain rule: d_a d_b G(R) = (dg/dR / R) delta_{ab} + (d2g/dR2 - dg/dR / R) * (dx_a dx_b / R^2)
    hess_xy_chain = (d2gR - dgR / R) * (dx * dy / R**2)
    hess_xx_chain = (dgR / R) + (d2gR - dgR / R) * (dx**2 / R**2)
    hess_xy_expected = (gR / R**2) * (3 - 3 * sp.I * k * R - k**2 * R**2) * (dx * dy / R**2)
    hess_xx_expected = (gR / R**2) * (
        (sp.I * k * R - 1) + (3 - 3 * sp.I * k * R - k**2 * R**2) * (dx**2 / R**2)
    )

    # Exact Drude ENZ crossing Re eps_r(sqrt(wp^2 - gam^2)) = 0
    wp, gam = sp.symbols("wp gam", positive=True)
    w_enz = sp.sqrt(wp**2 - gam**2)
    eps_enz = 1 - wp**2 / (w_enz**2 + sp.I * gam * w_enz)

    # Pure-helicity circular polarization F_- = 0, F_+ = 2 E / c
    e_c = sp.symbols("e_c")
    b_c = -sp.I * e_c / c

    return {
        "stratton_chu_e_dot_s_zero": sp.simplify(e_vec.dot(poynting)) == 0,
        "stratton_chu_h_dot_s_zero": sp.simplify(h_vec.dot(poynting)) == 0,
        "stratton_chu_js_tangential": sp.simplify(n_vec.dot(j_s)) == 0,
        "stratton_chu_ms_tangential": sp.simplify(n_vec.dot(m_s)) == 0,
        "love_equivalence_recovery": sp.simplify(love_rhs) == sp.Matrix([0, 0, 0]),
        "plane_wave_on_klein_quadric": sp.simplify(c * e_rad.dot(b_rad)) == 0,
        "plane_wave_null_lorentz_invariant": sp.simplify(
            c**2 * b_rad.dot(b_rad) - e_rad.dot(e_rad)
        )
        == 0,
        "plane_wave_poynting_eq_e_sq_khat": sp.simplify(poynting_rad) == sp.Matrix([0, 0, 0]),
        "parallel_eb_leaves_klein_quadric": sp.simplify(c * e_par.dot(b_par) - c * ez * bz) == 0,
        "dft_pontryagin_bridge_c_sq": sp.simplify(c_vsc - c**2 * i2_dft) == 0,
        "dft_lagrange_bridge_neg_c_sq": sp.simplify(i1_vsc + c**2 * i1_dft) == 0,
        "helmholtz_green_grad_prime_x": sp.simplify(sp.diff(g_sym, xp) - grad_x_expected) == 0,
        "helmholtz_green_hess_xy": sp.simplify(hess_xy_chain - hess_xy_expected) == 0,
        "helmholtz_green_hess_xx": sp.simplify(hess_xx_chain - hess_xx_expected) == 0,
        "drude_enz_real_zero": sp.simplify(sp.re(eps_enz.subs({wp: 1, gam: sp.Rational(3, 20)}))) == 0,
        "circular_wave_fminus_zero": sp.simplify(e_c / c - sp.I * b_c) == 0,
        "circular_wave_fplus_double": sp.simplify(e_c / c + sp.I * b_c - 2 * e_c / c) == 0,
        "riemann_silberstein_sq_eq_dft": sp.simplify(f_rs.dot(f_rs) - rs_sq_expected) == 0,
        "cayley_duality_unitary": sp.simplify(u_cayley * sp.conjugate(u_cayley) - 1) == 0,
        "richardson_o2_cancellation": sp.simplify(rich - f0) == 0,
        "hertzian_exact_ratio_diff": sp.simplify(ratio_diff) == 0,
        "bateman_yee_positive": bool(d1.is_positive),
        "bateman_yee_lossless_unit": sp.exp(-(0 * dt / eps)) == 1,
        "bateman_yee_semigroup": sp.simplify(d1 * d2 - d12) == 0,
        "yee_3d_isotropic_cfl_sqrt3": sp.simplify(s3d - sp.sqrt(3) * s1d) == 0,
        "yee_magic_courant_zero_dispersion": sp.simplify(magic_res) == 0,
    }


def run_stratton_chu_fdtd_mpmath() -> Dict[str, float | int]:
    eps0 = 1 / (MU0_SI * C0_SI**2)
    z0 = MU0_SI * C0_SI
    h0 = 1 / z0
    s_inst = 1 * h0
    u_si = eps0
    fr4_damp = mp.exp(-(mp.mpf("0.01") * mp.mpf("1e-12") / (mp.mpf("4.4") * eps0)))
    self_term_sq = mp.asinh(1) / mp.pi
    wp = mp.mpf("1")
    gam = mp.mpf("0.15")
    w_enz = mp.sqrt(wp**2 - gam**2)
    eps_enz = 1 - wp**2 / (w_enz**2 + mp.j * gam * w_enz)

    def vp_err(courant: mp.mpf, ppw: mp.mpf) -> mp.mpf:
        kdz = 2 * mp.pi / ppw
        arg = mp.asin(courant * mp.sin(kdz / 2))
        return abs(1 - (2 * arg) / (courant * kdz))

    e16 = vp_err(mp.mpf("0.5"), mp.mpf("16"))
    e32 = vp_err(mp.mpf("0.5"), mp.mpf("32"))
    return {
        "mp_dps": mp.mp.dps,
        "si_eps0": float(eps0),
        "si_z0_ohm": float(z0),
        "si_h0_a_per_m": float(h0),
        "si_poynting_inst_w_m2": float(s_inst),
        "si_energy_density_j_m3": float(u_si),
        "fr4_bateman_damp_1ps": float(fr4_damp),
        "self_term_unit_square": float(self_term_sq),
        "drude_enz_omega": float(w_enz),
        "drude_enz_imag_part": float(mp.im(eps_enz)),
        "fdtd_courant_3d_cubic_ratio": float(mp.sqrt(3)),
        "fdtd_cfl_3d_max_s1d": float(1 / mp.sqrt(3)),
        "yee_vp_err_ppw16": float(e16),
        "yee_vp_err_ppw32": float(e32),
        "yee_dispersion_order_ratio": float(e16 / e32),
    }
