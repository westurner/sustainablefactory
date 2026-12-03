#!/usr/bin/env python3
"""
Split-Step Fourier Beam-Propagation Method (BPM) Simulation of the
Semi-Dirac Quantum Tautochrone Focal Taper (Stage 3, L = 170 um).

Compares:
  1. Uncompensated non-parabolic semi-Dirac waveguide (lambda_4 = 0)
  2. Quartic-compensated tautochrone waveguide (lambda_4 = -0.5 * alpha_4 * omega^4)
across low-amplitude and high-amplitude solitons launched off-axis.
"""

import numpy as np


def run_bpm_tautochrone(
    alpha4: float = 0.035,
    compensate_quartic: bool = True,
    amplitude: float = 1.0,
    x0_um: float = 1.1,
    nx: int = 512,
    ny: int = 400,
    x_span_um: float = 16.0,
    length_um: float = 170.0,
    focal_y_um: float = 85.0,
) -> dict:
    dx = x_span_um / nx
    dy = length_um / ny
    x = (np.arange(nx) - nx // 2) * dx
    kx = 2.0 * np.pi * np.fft.fftfreq(nx, d=dx)

    # Tautochrone angular spatial frequency locked to quarter-period focal plane y_f = pi / (2 * omega)
    omega = np.pi / (2.0 * focal_y_um)
    # Exact first-order secular cancellation of K(kx) = 0.5*kx^2 + alpha4*kx^4 requires lambda4 = -alpha4 * omega^4
    lambda4 = (-alpha4 * (omega ** 4)) if compensate_quartic else 0.0

    # Transverse potential V(x) = 0.5 * omega^2 * x^2 + lambda_4 * x^4
    v_x = 0.5 * (omega ** 2) * (x ** 2) + lambda4 * (x ** 4)
    # Non-parabolic semi-Dirac kinetic operator K(kx) = 0.5 * kx^2 + alpha4 * kx^4
    k_op = 0.5 * (kx ** 2) + alpha4 * (kx ** 4)

    # Initial soliton envelope displaced transversely by x0_um
    w0 = 0.65
    psi = amplitude * np.exp(-((x - x0_um) / w0) ** 2).astype(np.complex128)
    psi /= np.sqrt(np.trapezoid(np.abs(psi) ** 2, x))

    # CO2-carbonate 5x chi^(3) nonlinear Kerr coefficient
    gamma_kerr = 5.0 * 0.012 * (amplitude ** 2)

    half_lin = np.exp(-0.5j * k_op * dy)
    y_grid = np.linspace(0.0, length_um, ny + 1)
    centroid_x = np.zeros(ny + 1)
    rms_width = np.zeros(ny + 1)

    def record(step: int, field: np.ndarray) -> None:
        prob = np.abs(field) ** 2
        norm = np.trapezoid(prob, x)
        cx = np.trapezoid(x * prob, x) / norm
        centroid_x[step] = cx
        rms_width[step] = np.sqrt(np.trapezoid(((x - cx) ** 2) * prob, x) / norm)

    record(0, psi)
    for step in range(1, ny + 1):
        psi = np.fft.ifft(np.fft.fft(psi) * half_lin)
        nl_phase = v_x - gamma_kerr * (np.abs(psi) ** 2)
        psi *= np.exp(-1.0j * nl_phase * dy)
        psi = np.fft.ifft(np.fft.fft(psi) * half_lin)
        record(step, psi)

    # Locate actual focal waist (minimum RMS width near nominal y_f)
    search_window = slice(int(0.35 * ny), int(0.65 * ny))
    focal_idx = int(0.35 * ny) + int(np.argmin(rms_width[search_window]))
    return {
        "y_focal_actual_um": float(y_grid[focal_idx]),
        "focal_shift_um": float(y_grid[focal_idx] - focal_y_um),
        "centroid_at_nominal_focus_um": float(centroid_x[ny // 2]),
        "min_rms_width_um": float(rms_width[focal_idx]),
    }

if __name__ == "__main__":
    for label, comp in [("Uncompensated (lambda_4 = 0)", False), ("Quartic-Compensated Tautochrone", True)]:
        low = run_bpm_tautochrone(compensate_quartic=comp, amplitude=0.8, x0_um=0.7)
        high = run_bpm_tautochrone(compensate_quartic=comp, amplitude=2.2, x0_um=1.5)
        focal_mismatch_um = abs(low["y_focal_actual_um"] - high["y_focal_actual_um"])
        print(f"=== {label} ===")
        print(f"  Low-amp  focus: {low['y_focal_actual_um']:.2f} um | waist: {low['min_rms_width_um']:.3f} um")
        print(f"  High-amp focus: {high['y_focal_actual_um']:.2f} um | waist: {high['min_rms_width_um']:.3f} um")
        print(f"  Inter-soliton focal mismatch |y_f,low - y_f,high|: {focal_mismatch_um:.3f} um\n")
