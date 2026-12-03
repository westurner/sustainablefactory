#!/usr/bin/env python3
"""
Lindblad Master-Equation Fidelity Simulator for MZM (d=2) and Z_6 Parafermion (d=6)
Braiding Coupled to the Semi-Dirac Quantum Tautochrone BPM Focal Waist.
"""

from dataclasses import dataclass

import numpy as np

from sustainablefactory.bpm_tautochrone_waist import run_bpm_tautochrone


@dataclass(frozen=True)
class BraidFidelityReport:
    mode: str
    compensate_quartic: bool
    dit_cm2_ev: float
    focal_mismatch_um: float
    dephasing_rate: float
    gate_fidelity: float
    trace_error: float

def _rk4_lindblad(
    rho0: np.ndarray,
    h_op: np.ndarray,
    jump_ops: list[np.ndarray],
    t_total: float = 1.0,
    steps: int = 200,
) -> np.ndarray:
    """Integrates drho/dt = -i[H, rho] + sum_k (L_k rho L_k^dag - 0.5 {L_k^dag L_k, rho})."""
    dt = t_total / steps

    def rhs(rho: np.ndarray) -> np.ndarray:
        drho = -1.0j * (h_op @ rho - rho @ h_op)
        for l_op in jump_ops:
            l_dag = l_op.conj().T
            l_dag_l = l_dag @ l_op
            drho += l_op @ rho @ l_dag - 0.5 * (l_dag_l @ rho + rho @ l_dag_l)
        return drho

    rho = rho0.astype(np.complex128, copy=True)
    for _ in range(steps):
        k1 = rhs(rho)
        k2 = rhs(rho + 0.5 * dt * k1)
        k3 = rhs(rho + 0.5 * dt * k2)
        k4 = rhs(rho + dt * k3)
        rho = rho + (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
    return rho

def simulate_focal_waist_braid_fidelity(
    mode: str = "z6",
    compensate_quartic: bool = True,
    dit_cm2_ev: float = 1.0e10,
    waist_um: float = 0.85,
) -> BraidFidelityReport:
    """
    Runs 2-soliton BPM to obtain focal mismatch |y_f,low - y_f,high|, then evolves
    either an MZM half-braid (d=2) or a Z_6 parafermion braid (d=6) under Lindblad noise.
    """
    low = run_bpm_tautochrone(compensate_quartic=compensate_quartic, amplitude=0.8, x0_um=0.7)
    high = run_bpm_tautochrone(compensate_quartic=compensate_quartic, amplitude=2.2, x0_um=1.5)
    focal_mismatch_um = abs(low["y_focal_actual_um"] - high["y_focal_actual_um"])

    # Dephasing rate: etch-free D_it baseline (1e10 -> 1e-4) + focal-mismatch jitter penalty
    gamma_dit = 1.0e-4 * (dit_cm2_ev / 1.0e10)
    gamma_jitter = 0.045 * ((focal_mismatch_um / waist_um) ** 2)
    gamma_phi = gamma_dit + gamma_jitter

    if mode == "mzm":
        # d = 2 Majorana parity basis: B_AB = exp(-i * (pi/4) * sigma_z)
        q_op = np.diag([0.5, -0.5]).astype(np.complex128)
        h_op = (np.pi / 2.0) * q_op
        psi0 = np.array([1.0, 1.0], dtype=np.complex128) / np.sqrt(2.0)
        u_ideal = np.diag(np.exp(-1.0j * np.diag(h_op)))
    elif mode == "z6":
        # d = 6 Z_6 parafermion clock basis: B_Z6 |q> = exp(i * (pi/6) * q * (q + 6)) |q>
        q_vals = np.arange(6, dtype=np.float64)
        q_op = np.diag(q_vals - 2.5).astype(np.complex128)
        phases = (np.pi / 6.0) * q_vals * (q_vals + 6.0)
        h_op = np.diag(-phases).astype(np.complex128)
        psi0 = np.ones(6, dtype=np.complex128) / np.sqrt(6.0)
        u_ideal = np.diag(np.exp(1.0j * phases))
    else:
        raise ValueError(f"Unsupported braid mode: {mode!r} (expected 'mzm' or 'z6')")

    rho0 = np.outer(psi0, psi0.conj())
    psi_target = u_ideal @ psi0
    jump_ops = [np.sqrt(gamma_phi) * q_op]

    rho_out = _rk4_lindblad(rho0, h_op, jump_ops, t_total=1.0, steps=250)
    fidelity = float(np.real(psi_target.conj() @ rho_out @ psi_target))
    trace_error = float(abs(np.trace(rho_out) - 1.0))

    return BraidFidelityReport(
        mode=mode,
        compensate_quartic=compensate_quartic,
        dit_cm2_ev=dit_cm2_ev,
        focal_mismatch_um=focal_mismatch_um,
        dephasing_rate=gamma_phi,
        gate_fidelity=fidelity,
        trace_error=trace_error,
    )
