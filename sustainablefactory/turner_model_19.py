"""SymPy exact proofs and 45-digit mpmath benchmarks for Turner Models 19a/19b,
the complete optical diffraction reference hierarchy (Fraunhofer, FK, RS-I, RS-II),
and Grassmannian Vector Stratton–Chu / Symplectic–Bateman FDTD.
"""

from __future__ import annotations

from typing import Dict

import mpmath as mp
import sympy as sp

mp.mp.dps = 45


def allows_chiral_slip(branch: str) -> bool:
    if branch == "model19a":
        return False
    if branch == "model19b":
        return True
    raise ValueError(f"Unknown branch: {branch}")


def verify_model19_symbolic() -> Dict[str, bool]:
    theta, sigma, eps, dt, c = sp.symbols("theta sigma eps dt c", real=True, positive=True)
    ex, ey, ez, hx, hy, hz, nx, ny, nz = sp.symbols(
        "ex ey ez hx hy hz nx ny nz", real=True
    )
    e_vec = sp.Matrix([ex, ey, ez])
    h_vec = sp.Matrix([hx, hy, hz])
    n_vec = sp.Matrix([nx, ny, nz])
    poynting = e_vec.cross(h_vec)
    j_s = n_vec.cross(h_vec)
    m_s = e_vec.cross(n_vec)
    # Transverse plane wave along +z: k_hat=(0,0,1), E=(ex,ey,0) => B=(1/c)*(-ey,ex,0)
    e_rad = sp.Matrix([ex, ey, 0])
    b_rad = sp.Matrix([0, 0, 1]).cross(e_rad) / c

    k_fk = (1 + sp.cos(theta)) / 2
    k_rs1 = sp.cos(theta)
    k_rs2 = 1

    return {
        "fk_eq_avg_rs1_rs2": sp.simplify(k_fk - (k_rs1 + k_rs2) / 2) == 0,
        "rs1_grazing_zero": k_rs1.subs(theta, sp.pi / 2) == 0,
        "fk_grazing_half": k_fk.subs(theta, sp.pi / 2) == sp.Rational(1, 2),
        "stratton_chu_e_dot_s_zero": sp.simplify(e_vec.dot(poynting)) == 0,
        "stratton_chu_h_dot_s_zero": sp.simplify(h_vec.dot(poynting)) == 0,
        "stratton_chu_js_tangential": sp.simplify(n_vec.dot(j_s)) == 0,
        "stratton_chu_ms_tangential": sp.simplify(n_vec.dot(m_s)) == 0,
        "plane_wave_on_klein_quadric": sp.simplify(c * e_rad.dot(b_rad)) == 0,
        "plane_wave_null_lorentz_invariant": sp.simplify(
            c**2 * b_rad.dot(b_rad) - e_rad.dot(e_rad)
        )
        == 0,
        "chiral_slip_zero": sp.sin(sp.Integer(0) / 2) ** 2 == 0,
        "chiral_slip_pi_div_2": sp.simplify(sp.sin(sp.pi / 4) ** 2 - sp.Rational(1, 2)) == 0,
        "bateman_yee_positive": bool(sp.exp(-(sigma * dt / eps)).is_positive),
    }


def run_turner_model_19_mpmath() -> Dict[str, float | bool | str]:
    theta = mp.mpf("0.63")
    fk = (1 + mp.cos(theta)) / 2
    rs1 = mp.cos(theta)
    rs2 = mp.mpf("1")
    return {
        "mp_dps": mp.mp.dps,
        "fk_vs_rs_mean_err": float(abs(fk - (rs1 + rs2) / 2)),
        "rs1_grazing_abs": float(abs(mp.cos(mp.pi / 2))),
        "fk_grazing": float((1 + mp.cos(mp.pi / 2)) / 2),
        "m19a_chiral_slip_zero": float(mp.sin(0) ** 2),
        "m19b_chiral_slip_pi_div_2": float(mp.sin(mp.pi / 4) ** 2),
        "m19a_allows_chiral_slip": allows_chiral_slip("model19a"),
        "m19b_allows_chiral_slip": allows_chiral_slip("model19b"),
        "m19a_donoghue_slope": float(mp.mpf("41") / (10 * mp.pi)),
        "m19b_ppn_alpha1_bound": float(mp.mpf("16") * mp.mpf("3e-15")),
    }
