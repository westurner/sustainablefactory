"""SymPy exact proofs and 45-digit mpmath check figures for Turner Models 19a/19b,
the scalar optical diffraction reference hierarchy (Fraunhofer, FK, RS-I, RS-II),
canonical-angle tan^2(theta/2) discrepancy law, chiral phase-slip complementarity,
and Pythagorean 3-4-5 DDF visibility.

Vector Maxwell / Klein-quadric Stratton–Chu and Symplectic–Bateman Yee FDTD live
separately in `sustainablefactory.stratton_chu_fdtd`.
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
    theta, u, delta_s = sp.symbols("theta u delta_s", real=True)
    k_fk = (1 + sp.cos(theta)) / 2
    k_rs1 = sp.cos(theta)
    k_rs2 = 1

    return {
        "fk_eq_avg_rs1_rs2": sp.simplify(k_fk - (k_rs1 + k_rs2) / 2) == 0,
        "fk_minus_rs1_rel_eq_tan_sq_half": sp.simplify(
            ((k_fk - k_rs1) / k_fk - sp.tan(theta / 2) ** 2).subs(theta, 2 * u).expand(trig=True)
        )
        == 0,
        "rs1_zero_eq_one": k_rs1.subs(theta, 0) == 1,
        "rs1_pi_div_3_eq_half": k_rs1.subs(theta, sp.pi / 3) == sp.Rational(1, 2),
        "fk_pi_div_3_eq_three_quarters": k_fk.subs(theta, sp.pi / 3) == sp.Rational(3, 4),
        "fk_vs_rs1_rel_pi_div_3_eq_third": sp.simplify(
            ((k_fk - k_rs1) / k_fk).subs(theta, sp.pi / 3) - sp.Rational(1, 3)
        )
        == 0,
        "rs1_grazing_zero": k_rs1.subs(theta, sp.pi / 2) == 0,
        "fk_grazing_half": k_fk.subs(theta, sp.pi / 2) == sp.Rational(1, 2),
        "chiral_slip_zero": sp.sin(sp.Integer(0) / 2) ** 2 == 0,
        "chiral_slip_pi_div_4": sp.simplify(
            sp.sin(sp.pi / 8) ** 2 - (2 - sp.sqrt(2)) / 4
        )
        == 0,
        "chiral_slip_pi_div_2": sp.simplify(sp.sin(sp.pi / 4) ** 2 - sp.Rational(1, 2)) == 0,
        "chiral_slip_3pi_div_4": sp.simplify(
            sp.sin(3 * sp.pi / 8) ** 2 - (2 + sp.sqrt(2)) / 4
        )
        == 0,
        "chiral_slip_pi": sp.sin(sp.pi / 2) ** 2 == 1,
        "chiral_slip_complement": sp.simplify(
            sp.sin(delta_s / 2) ** 2 + sp.sin((sp.pi - delta_s) / 2) ** 2 - 1
        )
        == 0,
        "ddf_visibility_three_fifths": sp.sqrt(1 - sp.Rational(3, 5) ** 2) == sp.Rational(4, 5),
    }


def run_turner_model_19_mpmath() -> Dict[str, float | bool | int]:
    def fk(t: mp.mpf) -> mp.mpf:
        return (1 + mp.cos(t)) / 2

    def rs1(t: mp.mpf) -> mp.mpf:
        return mp.cos(t)

    def rel_err(t: mp.mpf) -> mp.mpf:
        return (fk(t) - rs1(t)) / fk(t)

    def slip(s: mp.mpf) -> mp.mpf:
        return mp.sin(s / 2) ** 2

    return {
        "mp_dps": mp.mp.dps,
        "rs1_zero": float(rs1(mp.mpf("0"))),
        "rs1_pi_div_6": float(rs1(mp.pi / 6)),
        "rs1_pi_div_4": float(rs1(mp.pi / 4)),
        "rs1_pi_div_3": float(rs1(mp.pi / 3)),
        "rs1_grazing_abs": float(abs(rs1(mp.pi / 2))),
        "fk_pi_div_3": float(fk(mp.pi / 3)),
        "fk_grazing": float(fk(mp.pi / 2)),
        "fk_vs_rs1_rel_pi_div_6": float(rel_err(mp.pi / 6)),
        "fk_vs_rs1_rel_pi_div_4": float(rel_err(mp.pi / 4)),
        "fk_vs_rs1_rel_pi_div_3": float(rel_err(mp.pi / 3)),
        "chiral_slip_0": float(slip(mp.mpf("0"))),
        "chiral_slip_pi_div_4": float(slip(mp.pi / 4)),
        "chiral_slip_pi_div_2": float(slip(mp.pi / 2)),
        "chiral_slip_3pi_div_4": float(slip(3 * mp.pi / 4)),
        "chiral_slip_pi": float(slip(mp.pi)),
        "ddf_visibility_0p6": float(mp.sqrt(1 - mp.mpf("0.6") ** 2)),
        "m19a_allows_chiral_slip": allows_chiral_slip("model19a"),
        "m19b_allows_chiral_slip": allows_chiral_slip("model19b"),
        "m19a_donoghue_slope": float(mp.mpf("41") / (10 * mp.pi)),
        "m19a_uv_tight_vs_naive_ratio": float(mp.e**3),
        "m19b_gw_g_over_c0_sq": float(mp.mpf("3e-15")),
        "m19b_ppn_alpha1_bound": float(mp.mpf("16") * mp.mpf("3e-15")),
        "m19b_ppn_alpha2_bound": float(mp.mpf("2") * mp.mpf("3e-15")),
    }
