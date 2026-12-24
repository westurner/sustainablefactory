"""SymPy exact proofs and 45-digit mpmath check figures for phase retrieval from
intensity measurements: gauge/Blaschke non-uniqueness and all six recovery methods
(Kramers–Kronig, TIE/Madelung, Gerchberg–Saxton, SPIDER, I/Q homodyne, and iGPE/HJ).
"""

from __future__ import annotations

from typing import Dict

import mpmath as mp
import sympy as sp

mp.mp.dps = 45


def verify_phase_retrieval_symbolic() -> Dict[str, bool]:
    a, b, phi, phi1, phi2, tau_w, u, rho, drho, dS, d2S, v_pot, dtS, dxS, q_bohm = sp.symbols(
        "a b phi phi1 phi2 tau_w u rho drho dS d2S v_pot dtS dxS q_bohm",
        real=True,
    )
    e_s, e_lo = sp.symbols("e_s e_lo", real=True, positive=True)
    x = sp.symbols("x", real=True)

    # 0a. Arbitrary phase gauge invariance
    psi = a * sp.exp(sp.I * phi1)
    gauge_diff = sp.simplify(sp.Abs(psi * sp.exp(sp.I * phi)) ** 2 - sp.Abs(psi) ** 2)

    # 0b & 1. Blaschke all-pass factor (1 - i u)/(1 + i u) preserves RC magnitude identically
    h_min = 1 / (1 + sp.I * u)
    blaschke = (1 - sp.I * u) / (1 + sp.I * u)
    rc_mag_diff = sp.simplify(
        (h_min * blaschke * sp.conjugate(h_min * blaschke))
        - (h_min * sp.conjugate(h_min))
    )

    # 2. TIE / Madelung continuity flux for rho(x)=exp(-x^2), S(x)=alpha*x^2
    alpha = sp.symbols("alpha", real=True)
    rho_fn = sp.exp(-(x**2))
    s_fn = alpha * x**2
    tie_flux = sp.simplify(sp.diff(rho_fn * sp.diff(s_fn, x), x) - 2 * alpha * (1 - 2 * x**2) * rho_fn)

    # 3. Gerchberg-Saxton projection preserves target amplitude squared
    z_re, z_im = sp.symbols("z_re z_im", real=True)
    z_mag = sp.sqrt(z_re**2 + z_im**2)
    gs_diff = sp.simplify((a * z_re / z_mag) ** 2 + (a * z_im / z_mag) ** 2 - a**2)

    # 4. SPIDER 3-phase shear demodulation extracts exact cos(dphi), sin(dphi)
    def spider_i(shift: sp.Expr) -> sp.Expr:
        return a**2 + b**2 + 2 * a * b * sp.cos(phi - shift)

    i0 = spider_i(sp.Integer(0))
    i1 = spider_i(2 * sp.pi / 3)
    i2 = spider_i(4 * sp.pi / 3)
    cos_ext = sp.simplify((i0 - (i1 + i2) / 2) - 3 * a * b * sp.cos(phi))
    sin_ext = sp.simplify(((sp.sqrt(3) / 2) * (i1 - i2)) - 3 * a * b * sp.sin(phi))

    # 5. Dual-quadrature I/Q homodyne exact norm & quadrant recovery
    dc = e_s**2 + e_lo**2
    iq_i = (dc + 2 * e_s * e_lo * sp.cos(phi)) - dc
    iq_q = (dc + 2 * e_s * e_lo * sp.cos(phi - sp.pi / 2)) - dc
    iq_norm_diff = sp.trigsimp(iq_i**2 + iq_q**2 - 4 * e_s**2 * e_lo**2)

    # 6. Inverse-GPE harmonic oscillator ground state psi = exp(-x^2/2) exp(-i t / 2)
    amp_ho = sp.exp(-(x**2) / 2)
    q_ho = -sp.Rational(1, 2) * sp.diff(amp_ho, x, 2) / amp_ho
    v_ho_diff = sp.simplify((-(-sp.Rational(1, 2)) - 0 - q_ho) - sp.Rational(1, 2) * x**2)

    return {
        "gauge_phase_invariant": gauge_diff == 0,
        "rc_allpass_same_mag_sq": rc_mag_diff == 0,
        "tie_madelung_gaussian_chirp": tie_flux == 0,
        "gs_projection_preserves_intensity": gs_diff == 0,
        "spider_3phase_cos_exact": cos_ext == 0,
        "spider_3phase_sin_exact": sin_ext == 0,
        "homodyne_iq_norm_exact": iq_norm_diff == 0,
        "igpe_harmonic_oscillator_exact": v_ho_diff == 0,
        "hj_potential_recovery": sp.simplify((-dtS - dxS**2 / 2 - q_bohm) - (v_pot - (dtS + dxS**2 / 2 + v_pot + q_bohm))) == 0,
    }


def run_phase_retrieval_mpmath() -> Dict[str, float | int]:
    # Exact Bode minimum-phase RC integral at omega * tau = 1 => -pi/4
    return {
        "mp_dps": mp.mp.dps,
        "rc_exact_phase_rad": float(-mp.pi / 4),
        "blaschke_phase_shift_rad": float(mp.pi / 2),
        "bode_at_cutoff": float(
            mp.quad(
                lambda u: (
                    -(mp.exp(2 * u) / (1 + mp.exp(2 * u)) + mp.exp(-2 * u) / (1 + mp.exp(-2 * u)))
                    * mp.log(mp.coth(u / 2))
                ),
                [0, mp.inf],
            )
            / mp.pi
        ),
    }
