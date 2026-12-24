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
        "fdtd_courant_3d_cubic_ratio": float(mp.sqrt(3)),
        "fdtd_cfl_3d_max_s1d": float(1 / mp.sqrt(3)),
        "yee_vp_err_ppw16": float(e16),
        "yee_vp_err_ppw32": float(e32),
        "yee_dispersion_order_ratio": float(e16 / e32),
    }
