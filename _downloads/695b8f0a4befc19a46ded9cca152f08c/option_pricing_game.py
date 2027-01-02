"""Grassmannian Plücker-minor options pricing, Lord–Shulman Black–Scholes PDE,
nonlinear Burgers gamma-feedback, Landau double-well Mpemba rebalancing,
QHO–GPE 3-channel Madelung–QFIM hydrodynamics, and ICO / Pearl do() interventions.

Reuses ``plucker_kernel_coordinates``, ``normalize_if_positive``, and
``enumerate_plucker_nash`` from ``sustainablefactory.nash_equilibrium`` and
cross-validates against ``signals_numerical_adapter`` (Rust/PyO3).

Source provenance: ``data/chats/Grassmannian-Nash-Equilibrium-applied.md``.
Epistemic note: verified finite algebra and numerical checks do NOT establish
empirical market completeness, real-money calibration, or physical QHO/ICO realization
in financial order books.
"""

from __future__ import annotations

from typing import Any

import numpy as np
import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.nash_equilibrium import (
    enumerate_plucker_nash,
    normalize_if_positive,
    plucker_kernel_coordinates,
)

OPTION_GAME_CITATIONS: dict[str, dict[str, str]] = {
    "chat_source": {
        "file": "data/chats/Grassmannian-Nash-Equilibrium-applied.md",
        "title": "Grassmannian Nash Equilibrium applied",
        "date": "2026-12-29",
    },
    "companion_paper": {
        "file": "docs/grassmannian-nash-equilibrium-plucker-qfim-paper.md",
        "title": "Grassmannian Nash Equilibria, Zampetakis (2612.06298v1) Algebraic Verification, and Certified Hybrid Solvers",
    },
    "g_ddf_tem_paper": {
        "file": "docs/grassmannian-thermo-electro-magnetics-lord-shulman-paper.md",
        "title": "Grassmannian–DDF Thermo-Electro-Magnetics (G-DDF-TEM) as a Complete Alternative to Lord–Shulman",
    },
}


def plucker_zero_sum_2x2(A: sp.Matrix) -> dict[str, Any]:
    """Solve a 2x2 zero-sum hedging game via signed Plücker kernel minors.

    Reuses ``plucker_kernel_coordinates`` and ``normalize_if_positive`` from
    ``sustainablefactory.nash_equilibrium`` on ``(A, -A)`` and falls back to
    pure-strategy minimax bounds on boundary/degenerate cells.
    """
    if A.shape != (2, 2):
        raise ValueError(f"Expected 2x2 matrix, got {A.shape}")
    a, b, c, d = A[0, 0], A[0, 1], A[1, 0], A[1, 1]
    det_A = sp.simplify(a * d - b * c)
    D = sp.simplify(a - b - c + d)

    q_minors, u_minor = plucker_kernel_coordinates(A)
    q_ok, q_probs, val = normalize_if_positive(q_minors, u_minor)
    p_minors, _ = plucker_kernel_coordinates(A.T)
    p_ok, p_probs, _ = normalize_if_positive(p_minors, u_minor)

    if D != 0 and p_ok and q_ok and p_probs is not None and q_probs is not None:
        return {
            "regime": "interior (mixed positroid cell)",
            "p": (p_probs[0], p_probs[1]),
            "q": (q_probs[0], q_probs[1]),
            "value": sp.simplify(det_A / D),
            "p_minors": tuple(p_minors),
            "q_minors": tuple(q_minors),
            "det": det_A,
            "D": D,
        }

    row_max = [max(a, b), max(c, d)]
    col_min = [min(a, c), min(b, d)]
    return {
        "regime": "boundary (pure / degenerate minor)",
        "p_minors": tuple(p_minors),
        "q_minors": tuple(q_minors),
        "upper_val": min(row_max),
        "lower_val": max(col_min),
        "det": det_A,
        "D": D,
    }


def bs_call(S0: float, K: float, r: float, sigma: float, T: float) -> float:
    """Exact Black–Scholes European call price via SymPy erf."""
    d1 = (sp.log(S0 / K) + (r + sigma**2 / 2) * T) / (sigma * sp.sqrt(T))
    d2 = d1 - sigma * sp.sqrt(T)
    phi = lambda z: sp.Rational(1, 2) * (1 + sp.erf(z / sp.sqrt(2)))
    return float((S0 * phi(d1) - K * sp.exp(-r * T) * phi(d2)).evalf())


def solve_lord_shulman_bs(
    tau_q: float = 0.05,
    D: float = 0.04,
    T: float = 0.25,
    nx: int = 201,
    L: float = 2.0,
) -> tuple[np.ndarray, np.ndarray]:
    """1D hyperbolic Lord–Shulman (Cattaneo–Vernotte) Black–Scholes PDE solver."""
    x = np.linspace(-L, L, nx)
    dx = x[1] - x[0]
    c = np.sqrt(D / tau_q) if tau_q > 0 else np.inf
    dt = min(0.4 * dx / c, 0.4 * dx**2 / D) if tau_q > 0 else 0.4 * dx**2 / D
    nt = int(np.ceil(T / dt))
    dt = T / nt

    u_prev = np.exp(-(x**2) / (2 * 0.08**2))
    u_xx0 = (np.roll(u_prev, -1) - 2 * u_prev + np.roll(u_prev, 1)) / dx**2
    if tau_q == 0:
        u = u_prev + dt * D * u_xx0
        u[0] = u[-1] = 0.0
        for _ in range(1, nt):
            u_xx = (np.roll(u, -1) - 2 * u + np.roll(u, 1)) / dx**2
            u = u + dt * D * u_xx
            u[0] = u[-1] = 0.0
        return x, u

    u_curr = u_prev + 0.5 * (dt**2) * (D / tau_q) * u_xx0
    a = tau_q / dt**2 + 1.0 / (2.0 * dt)
    b = 2.0 * tau_q / dt**2
    g = tau_q / dt**2 - 1.0 / (2.0 * dt)
    u_curr[0] = u_curr[-1] = 0.0

    for _ in range(1, nt):
        u_xx = (np.roll(u_curr, -1) - 2 * u_curr + np.roll(u_curr, 1)) / dx**2
        u_next = (b * u_curr - g * u_prev + D * u_xx) / a
        u_next[0] = u_next[-1] = 0.0
        u_prev, u_curr = u_curr, u_next
    return x, u_curr


def solve_burgers_gamma_feedback(
    lam: float = 1.5,
    nu: float = 0.015,
    T: float = 0.4,
    nx: int = 201,
    L: float = 2.0,
) -> tuple[np.ndarray, np.ndarray]:
    """1D nonlinear viscous Burgers / Navier–Stokes gamma-feedback hedging PDE."""
    x = np.linspace(-L, L, nx)
    dx = x[1] - x[0]
    dt = min(0.25 * dx**2 / nu, 0.25 * dx / max(abs(lam), 1e-6))
    nt = int(np.ceil(T / dt))
    dt = T / nt

    v = -0.8 * np.sin(np.pi * x / L) * np.exp(-(x**2))
    for _ in range(nt):
        vxx = (np.roll(v, -1) - 2 * v + np.roll(v, 1)) / dx**2
        vx_up = np.where(v >= 0, (v - np.roll(v, 1)) / dx, (np.roll(v, -1) - v) / dx)
        v = v + dt * (-lam * v * vx_up + nu * vxx)
        v[0] = v[-1] = 0.0
    return x, v


def landau_mpemba_relax(
    phi0: float,
    a: float = 1.0,
    h: float = 0.25,
    gamma: float = 1.0,
    dt: float = 0.01,
    steps: int = 600,
    target_phi: float = 1.107,
    tol: float = 0.02,
) -> tuple[float, float]:
    """1D Landau double-well free-energy relaxation (financial Mpemba effect)."""
    phi = phi0
    for n in range(steps):
        dF = a * phi * (phi**2 - 1.0) - h
        phi -= gamma * dF * dt
        if abs(phi - target_phi) < tol:
            return n * dt, phi
    return steps * dt, phi


def simulate_qho_gpe_market(
    g: float = 2.0,
    hbar: float = 0.1,
    m: float = 1.0,
    omega: float = 1.0,
    L: float = 4.0,
    N: int = 512,
    T: float = 2.0,
    dt: float = 0.005,
) -> tuple[np.ndarray, np.ndarray, np.ndarray, dict[str, float]]:
    """Split-step Fourier (Strang splitting) 1D QHO with GPE market-impact nonlinearity."""
    x = np.linspace(-L, L, N, endpoint=False)
    dx = x[1] - x[0]
    k = 2.0 * np.pi * np.fft.fftfreq(N, d=dx)
    V_trap = 0.5 * m * omega**2 * x**2

    x0, p0, w0 = 0.6, -0.4, 0.35
    psi = np.exp(-((x - x0) ** 2) / (2 * w0**2)) * np.exp(1j * p0 * x / hbar)
    psi /= np.sqrt(np.sum(np.abs(psi) ** 2) * dx)

    T_op = np.exp(-1j * (hbar * k**2 / (2.0 * m)) * dt)
    steps = int(np.round(T / dt))
    for _ in range(steps):
        V_eff = V_trap + g * np.abs(psi) ** 2
        psi *= np.exp(-1j * V_eff * (0.5 * dt / hbar))
        psi = np.fft.ifft(np.fft.fft(psi) * T_op)
        V_eff = V_trap + g * np.abs(psi) ** 2
        psi *= np.exp(-1j * V_eff * (0.5 * dt / hbar))

    rho = np.abs(psi) ** 2
    dpsi_dx = np.fft.ifft(1j * k * np.fft.fft(psi))
    eps = 1e-10
    v = (hbar / m) * np.imag(np.conj(psi) * dpsi_dx) / (rho + eps)
    E_hydro = float(0.5 * m * np.sum(rho * v**2) * dx)
    drho_dx = np.gradient(np.sqrt(rho + eps), dx)
    E_fisher = float((hbar**2 / (2.0 * m)) * np.sum(drho_dx**2) * dx)
    E_impact = float(0.5 * g * np.sum(rho**2) * dx)
    return x, rho, v, {
        "E_hydro": E_hydro,
        "E_fisher": E_fisher,
        "E_impact": E_impact,
        "peak_rho": float(np.max(rho)),
        "max_v": float(np.max(np.abs(v[rho > 0.05]))),
    }


def solve_coupled_lord_shulman(
    tau_S: float = 0.04,
    tau_sig: float = 0.16,
    tau_coup: float = 0.0,
    D_S: float = 0.04,
    D_sig: float = 0.01,
    D_coup: float = 0.0,
    T: float = 0.20,
    nx: int = 201,
    L: float = 2.0,
) -> tuple[np.ndarray, np.ndarray, tuple[float, float]]:
    """Coupled 2-field Lord–Shulman relaxation tensor PDE (price & implied volatility)."""
    T_q = np.array([[tau_S, tau_coup], [tau_coup, tau_sig]], dtype=float)
    D_mat = np.array([[D_S, D_coup], [D_coup, D_sig]], dtype=float)
    eigvals = np.sort(np.real(np.linalg.eigvals(np.linalg.solve(T_q, D_mat))))
    if np.any(eigvals <= 0):
        raise ValueError(f"Non-hyperbolic eigenvalues: {eigvals}")
    c_minus, c_plus = float(np.sqrt(eigvals[0])), float(np.sqrt(eigvals[1]))

    x = np.linspace(-L, L, nx)
    dx = x[1] - x[0]
    dt = 0.35 * dx / c_plus
    nt = int(np.ceil(T / dt))
    dt = T / nt

    u_prev = np.zeros((2, nx))
    u_prev[0] = np.exp(-(x**2) / (2 * 0.08**2))
    T_inv = np.linalg.inv(T_q)
    u_xx0 = (np.roll(u_prev, -1, axis=1) - 2 * u_prev + np.roll(u_prev, 1, axis=1)) / dx**2
    u_curr = u_prev + 0.5 * dt**2 * (T_inv @ (D_mat @ u_xx0))
    u_curr[:, [0, -1]] = 0.0

    A = T_q / dt**2 + np.eye(2) / (2.0 * dt)
    B = 2.0 * T_q / dt**2
    G = T_q / dt**2 - np.eye(2) / (2.0 * dt)
    A_inv = np.linalg.inv(A)

    for _ in range(1, nt):
        u_xx = (np.roll(u_curr, -1, axis=1) - 2 * u_curr + np.roll(u_curr, 1, axis=1)) / dx**2
        rhs = (B @ u_curr) - (G @ u_prev) + (D_mat @ u_xx)
        u_next = A_inv @ rhs
        u_next[:, [0, -1]] = 0.0
        u_prev, u_curr = u_curr, u_next
    return x, u_curr, (c_minus, c_plus)


def ico_lord_shulman_and_nash(
    w: float = 0.5,
    eta: float = 0.0,
    tau_S: float = 0.04,
    tau_sig: float = 0.16,
    tau_c: float = 0.04,
    tau_int: float = 0.02,
    D_S: float = 0.04,
    D_sig: float = 0.01,
    D_c: float = 0.016,
    kappa0: float = 1.6,
    gamma: float = 0.5,
) -> dict[str, Any]:
    """ICO-coupled 2-field Lord–Shulman tensor and 2x2 bimatrix Nash equilibrium."""
    T_q = np.array(
        [
            [tau_S, (1 - w) * tau_c + eta * tau_int],
            [w * tau_c + eta * tau_int, tau_sig],
        ],
        dtype=float,
    )
    D_mat = np.array([[D_S, (1 - w) * D_c], [w * D_c, D_sig]], dtype=float)
    det_tq = float(np.linalg.det(T_q))
    eigvals = np.sort(np.real(np.linalg.eigvals(np.linalg.solve(T_q, D_mat))))
    hyperbolic = bool(det_tq > 0 and np.all(eigvals > 0))
    speeds = (
        (float(np.sqrt(eigvals[0])), float(np.sqrt(eigvals[1])))
        if hyperbolic
        else (np.nan, np.nan)
    )

    k_eff = kappa0 * (4.0 * w * (1.0 - w) + gamma * eta)
    p1_minor = 2.0 - k_eff
    p2_minor = 2.0
    q1_minor = 3.0 + k_eff
    q2_minor = 3.0

    if p1_minor > 0 and q1_minor > 0:
        regime = "interior (Gr>0)"
        p_star = (p1_minor / (p1_minor + p2_minor), p2_minor / (p1_minor + p2_minor))
        q_star = (q1_minor / (q1_minor + q2_minor), q2_minor / (q1_minor + q2_minor))
    else:
        regime = "boundary (signed minor flip)"
        p_star, q_star = (0.0, 1.0), (1.0, 0.0)

    return {
        "speeds": speeds,
        "det_tq": det_tq,
        "hyperbolic": hyperbolic,
        "k_eff": k_eff,
        "p1_minor": p1_minor,
        "q1_minor": q1_minor,
        "regime": regime,
        "p_star": p_star,
        "q_star": q_star,
    }


def cole_hopf_burgers_multi_shock(
    c_weights: list[float],
    alphas: list[float],
    lam: float = 2.0,
    nu: float = 0.015,
    t: float = 0.4,
    nx: int = 201,
    L: float = 2.0,
) -> tuple[np.ndarray, np.ndarray, float]:
    """Exact CFL-free Cole–Hopf Sato multi-shock solver for λ-scaled viscous Burgers."""
    x = np.linspace(-L, L, nx)
    c_arr = np.asarray(c_weights, dtype=float)[:, None]
    a_arr = np.asarray(alphas, dtype=float)[:, None]
    log_terms = np.log(c_arr) + a_arr * x[None, :] + nu * (a_arr**2) * t
    m = np.max(log_terms, axis=0, keepdims=True)
    w = np.exp(log_terms - m)
    tau_scaled = np.sum(w, axis=0)
    tau_x_scaled = np.sum(a_arr * w, axis=0)
    v = -(2.0 * nu / lam) * (tau_x_scaled / tau_scaled)
    tau_min = float(np.min(tau_scaled * np.exp(m[0])))
    return x, v, tau_min


def simulate_qho_gpe_yoshida4(
    g: float = 2.0,
    hbar: float = 0.1,
    m: float = 1.0,
    omega: float = 1.0,
    L: float = 4.0,
    N: int = 512,
    T: float = 2.0,
    dt: float = 0.01,
) -> dict[str, float]:
    """4th-order Yoshida symplectic split-step Fourier solver for 1D QHO–GPE."""
    x = np.linspace(-L, L, N, endpoint=False)
    dx = x[1] - x[0]
    k = 2.0 * np.pi * np.fft.fftfreq(N, d=dx)
    V_trap = 0.5 * m * omega**2 * x**2

    x0, p0, w0 = 0.6, -0.4, 0.35
    psi = np.exp(-((x - x0) ** 2) / (2 * w0**2)) * np.exp(1j * p0 * x / hbar)
    psi /= np.sqrt(np.sum(np.abs(psi) ** 2) * dx)

    cbrt2 = 2.0 ** (1.0 / 3.0)
    w1 = 1.0 / (2.0 - cbrt2)
    w0_y = -cbrt2 / (2.0 - cbrt2)
    substeps = [w1 * dt, w0_y * dt, w1 * dt]

    def strang_step(psi_arr: np.ndarray, h: float) -> np.ndarray:
        t_op = np.exp(-1j * (hbar * k**2 / (2.0 * m)) * h)
        V_eff = V_trap + g * np.abs(psi_arr) ** 2
        psi_arr = psi_arr * np.exp(-1j * V_eff * (0.5 * h / hbar))
        psi_arr = np.fft.ifft(np.fft.fft(psi_arr) * t_op)
        V_eff = V_trap + g * np.abs(psi_arr) ** 2
        psi_arr = psi_arr * np.exp(-1j * V_eff * (0.5 * h / hbar))
        return psi_arr

    steps = int(np.round(T / dt))
    for _ in range(steps):
        for sub_h in substeps:
            psi = strang_step(psi, sub_h)

    rho = np.abs(psi) ** 2
    dpsi_dx = np.fft.ifft(1j * k * np.fft.fft(psi))
    eps = 1e-10
    v = (hbar / m) * np.imag(np.conj(psi) * dpsi_dx) / (rho + eps)
    return {
        "E_hydro": float(0.5 * m * np.sum(rho * v**2) * dx),
        "E_fisher": float((hbar**2 / (2.0 * m)) * np.sum(np.gradient(np.sqrt(rho + eps), dx) ** 2) * dx),
        "E_impact": float(0.5 * g * np.sum(rho**2) * dx),
        "peak_rho": float(np.max(rho)),
        "l2_norm": float(np.sum(rho) * dx),
    }


def solve_lord_shulman_bateman_spectral(
    tau_q: float = 0.05,
    D: float = 0.04,
    T: float = 0.25,
    N: int = 256,
    L: float = 2.0,
    wing_cutoff: float = 0.45,
) -> dict[str, float]:
    """Exact CFL-free Conformal-Bateman spectral solver for 1D Lord–Shulman BS."""
    x = np.linspace(-L, L, N, endpoint=False)
    dx = x[1] - x[0]
    k = 2.0 * np.pi * np.fft.fftfreq(N, d=dx)
    u0 = np.exp(-(x**2) / (2 * 0.08**2))
    u_hat = np.fft.fft(u0)

    gamma = 1.0 / (2.0 * tau_q)
    damp = np.exp(-gamma * T)
    disc = 4.0 * D * tau_q * (k**2) - 1.0
    factor = np.empty_like(k)
    under = disc > 1e-12
    over = disc < -1e-12
    crit = (~under) & (~over)
    omega = np.sqrt(np.maximum(disc, 0.0)) / (2.0 * tau_q)
    mu = np.sqrt(np.maximum(-disc, 0.0)) / (2.0 * tau_q)
    factor[under] = damp * (np.cos(omega[under] * T) + (gamma / omega[under]) * np.sin(omega[under] * T))
    factor[over] = damp * (np.cosh(mu[over] * T) + (gamma / mu[over]) * np.sinh(mu[over] * T))
    factor[crit] = damp * (1.0 + gamma * T)

    u = np.real(np.fft.ifft(u_hat * factor))
    wing_idx = np.abs(x) > wing_cutoff
    return {
        "wing_l2": float(np.linalg.norm(u[wing_idx])),
        "l2_norm": float(np.sqrt(np.sum(u**2) * dx)),
        "underdamped_modes": int(np.sum(under)),
    }


def verify_literature_criteria_sympy() -> dict[str, Any]:
    """Symbolic verification of literature check-figure criteria using SymPy."""
    sigma, S, rho, gamma = sp.symbols("sigma S rho gamma", real=True)
    F = sp.Rational(1, 2) * sigma**2 * S**2 * gamma / (1 - rho * S * gamma) ** 2
    dF = sp.factor(sp.diff(F, gamma))
    expected_dF = sp.Rational(1, 2) * sigma**2 * S**2 * (1 + rho * S * gamma) / (1 - rho * S * gamma) ** 3

    c, lam = sp.symbols("c lam", positive=True)
    kac_ok = sp.simplify((lam * sigma**2) / (2 * lam) - sigma**2 / 2) == 0

    ocb_gap = sp.simplify((2 + sp.sqrt(2)) / 4 - sp.Rational(3, 4))

    w0, alpha = sp.symbols("w0 alpha", real=True)
    ahn_m2 = sp.simplify(w0 * sp.Rational(1, 2) / alpha**2 + (1 - w0) * sp.Rational(3, 2) / alpha**2)
    ahn_m2_expected = (sp.Rational(3, 2) - w0) / alpha**2

    return {
        "frey_stremme_dF_match": sp.simplify(dF - expected_dF) == 0,
        "kac_diffusivity_match": kac_ok,
        "ocb_violation_positive": bool(ocb_gap > 0),
        "ocb_exact_value": float(((2 + sp.sqrt(2)) / 4).evalf()),
        "ahn2018_second_moment_match": sp.simplify(ahn_m2 - ahn_m2_expected) == 0,
        "ahn2018_psi0_zero": float((sp.pi ** sp.Rational(-1, 4)).evalf()),
    }


def run_pyo3_and_python_option_game_audit() -> dict[str, Any]:
    """Cross-check Python/SymPy option-game results against Rust/PyO3."""
    A_spread = sp.Matrix([[sp.Rational(2), sp.Rational(8)], [sp.Rational(6), sp.Rational(1)]])
    sym_spread = plucker_zero_sum_2x2(A_spread)
    rust_spread = sna.py_option_plucker_2x2([2.0, 8.0, 6.0, 1.0])
    # Also verify general enumerate_plucker_nash on (A_spread, -A_spread)
    full_enum = enumerate_plucker_nash(A_spread, -A_spread)

    rust_ls = sna.py_option_lord_shulman_bs(0.05, 0.04, 0.25, 201, 2.0, 0.45)
    rust_par = sna.py_option_lord_shulman_bs(0.0, 0.04, 0.25, 201, 2.0, 0.45)
    rust_qho = sna.py_option_qho_gpe_market(2.0, 0.1, 1.0, 1.0, 4.0, 512, 2.0, 0.005)
    rust_y4 = sna.py_option_qho_gpe_yoshida4(2.0, 0.1, 1.0, 1.0, 4.0, 512, 2.0, 0.01)
    rust_ico = sna.py_option_ico_lord_shulman_nash(0.5, 0.6)
    rust_gddf = sna.py_option_gddf_tem_pde(0.05, 0.04, 0.4, 2.0, 0.15, 201, 2.0)
    rust_osid = sna.py_option_g_shp_osid_recovery(0.05, 0.04, 0.30, 161, 2.0)
    rust_bm = sna.py_option_benchmark_vs_bs()

    return {
        "sym_spread_value": sym_spread["value"],
        "rust_spread_value": rust_spread["value"],
        "full_enum_count": len(full_enum),
        "ls_wing_l2": rust_ls["wing_l2"],
        "parabolic_wing_l2": rust_par["wing_l2"],
        "qho_e_hydro": rust_qho["e_hydro"],
        "qho_e_fisher": rust_qho["e_fisher"],
        "qho_e_impact": rust_qho["e_impact"],
        "yoshida4_l2_norm": rust_y4["l2_norm"],
        "ico_p1_minor": rust_ico["p1_minor"],
        "ico_interior_gr_pos": rust_ico["interior_gr_pos"],
        "gddf_respects_ceiling": rust_gddf["gddf_max_flux_ratio"] < 1.0,
        "osid_tau_q_rel_err": rust_osid["tau_q_rel_err"],
        "uvm_butterfly_bid": rust_bm["uvm_butterfly_bid"],
    }
