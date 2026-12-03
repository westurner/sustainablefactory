#!/usr/bin/env python3
"""
All-Optical CO2-Carbonate 5x chi^(3) XPM Gate Calibration for Two-Mode OAM
Superposition (l1 = 1, l2 = 4) through the Stage 3 Semi-Dirac Tautochrone Waist.

Replaces the artificial mode-selective phase kick with coupled (2+1)D signal +
control soliton propagation and solves for the exact optical control power
P_ctrl* that drives a target Z_6 parafermion shift (e.g. pi/3 rad).
"""

from dataclasses import dataclass
import numpy as np
from sustainablefactory.bpm_tautochrone_oam_superposition import _extract_two_mode_amplitudes, _wrap_pi

@dataclass(frozen=True)
class XpmCalibrationResult:
    target_shift_rad: float
    chi3_enhancement: float
    calibrated_ctrl_power: float
    achieved_shift_rad: float
    phase_error_rad: float
    combined_purity_out: float
    sideband_crosstalk_out: float

def run_coupled_xpm_bpm(
    ctrl_power: float,
    chi3_enhancement: float = 5.0,
    ell1: int = 1,
    ell2: int = 4,
    ell_ctrl: int = 4,
    phi0_rad: float = 0.0,
    compensate_quartic: bool = True,
    alpha4: float = 0.002,
    gamma0: float = 0.015,
    xpm_factor: float = 2.0,
    wavelength_um: float = 1.55,
    n0: float = 1.50,
    n_grid: int = 96,
    ny: int = 120,
    span_um: float = 38.0,
    length_um: float = 170.0,
    focal_y_um: float = 85.0,
) -> tuple[float, float, float]:
    """
    Propagates a weak signal superposition (ell1, ell2) co-propagating with an
    optical control soliton (ell_ctrl) in the Stage 3 CO2-carbonate tautochrone bus.

    Returns:
      (rel_phase_out_rad, combined_purity_out, sideband_crosstalk_out)
    """
    dx = span_um / n_grid
    dz = dx
    dy = length_um / ny

    axis = (np.arange(n_grid) - n_grid // 2) * dx
    x_grid, z_grid = np.meshgrid(axis, axis, indexing="ij")
    k_axis = 2.0 * np.pi * np.fft.fftfreq(n_grid, d=dx)
    kx_grid, kz_grid = np.meshgrid(k_axis, k_axis, indexing="ij")

    m_eff = (2.0 * np.pi * n0) / wavelength_um
    diff_coeff = 1.0 / (2.0 * m_eff)
    omega = np.pi / (2.0 * focal_y_um)
    lambda4 = (-alpha4 * ((m_eff * omega) ** 4)) if compensate_quartic else 0.0

    v_xz = 0.5 * m_eff * (omega ** 2) * (x_grid ** 2 + z_grid ** 2) + lambda4 * (x_grid ** 4)
    k_op = diff_coeff * (kx_grid ** 2 + kz_grid ** 2) + alpha4 * (kx_grid ** 4)
    half_lin = np.exp(-0.5j * k_op * dy)

    w0 = 4.2
    r_grid = np.hypot(x_grid, z_grid)
    phi_grid = np.arctan2(z_grid, x_grid)

    def make_lg0(ell: int) -> np.ndarray:
        mode = ((r_grid / w0) ** abs(ell)) * np.exp(-((r_grid / w0) ** 2)) * np.exp(1.0j * ell * phi_grid)
        mode = mode.astype(np.complex128)
        mode /= np.sqrt(np.sum(np.abs(mode) ** 2) * dx * dz)
        return mode

    # Weak probe signal (unit power) + high-intensity optical control soliton
    psi_sig = (make_lg0(ell1) + np.exp(1.0j * phi0_rad) * make_lg0(ell2)) / np.sqrt(2.0)
    psi_ctrl = np.sqrt(max(ctrl_power, 0.0)) * make_lg0(ell_ctrl)

    gamma_eff = chi3_enhancement * gamma0

    for _ in range(ny):
        # First linear half-step (both signal and control focus at y_f = 85 um)
        psi_sig = np.fft.ifft2(np.fft.fft2(psi_sig) * half_lin)
        psi_ctrl = np.fft.ifft2(np.fft.fft2(psi_ctrl) * half_lin)

        # Coupled Kerr SPM + XPM step in CO2-carbonate ring core
        i_ctrl = np.abs(psi_ctrl) ** 2
        i_sig = np.abs(psi_sig) ** 2
        psi_sig *= np.exp(-1.0j * (v_xz - gamma_eff * (i_sig + xpm_factor * i_ctrl)) * dy)
        psi_ctrl *= np.exp(-1.0j * (v_xz - gamma_eff * (i_ctrl + xpm_factor * i_sig)) * dy)

        # Second linear half-step
        psi_sig = np.fft.ifft2(np.fft.fft2(psi_sig) * half_lin)
        psi_ctrl = np.fft.ifft2(np.fft.fft2(psi_ctrl) * half_lin)

    rel_out, purity_out, crosstalk_out, _, _ = _extract_two_mode_amplitudes(
        psi_sig, x_grid, z_grid, ell1, ell2, dx, dz
    )
    return rel_out, purity_out, crosstalk_out

def calibrate_co2_xpm_power(
    target_shift_rad: float = np.pi / 3.0,
    chi3_enhancement: float = 5.0,
    tol_rad: float = 1e-3,
    max_iter: int = 10,
    **bpm_kwargs,
) -> XpmCalibrationResult:
    """
    Secant root-finder calibrating the optical control power P_ctrl* required
    to induce an exact differential XPM shift `target_shift_rad` between l1 and l2.
    """
    base_phase, _, _ = run_coupled_xpm_bpm(
        ctrl_power=0.0, chi3_enhancement=chi3_enhancement, **bpm_kwargs
    )

    def eval_shift(p_ctrl: float) -> tuple[float, float, float]:
        phase, purity, crosstalk = run_coupled_xpm_bpm(
            ctrl_power=p_ctrl, chi3_enhancement=chi3_enhancement, **bpm_kwargs
        )
        return _wrap_pi(phase - base_phase), purity, crosstalk

    # Initial two-point bracket scaled inversely by chi3_enhancement
    p0 = 0.0
    f0 = -target_shift_rad
    p1 = 3.0 / chi3_enhancement
    shift1, purity1, crosstalk1 = eval_shift(p1)
    f1 = shift1 - target_shift_rad

    for _ in range(max_iter):
        if abs(f1) < tol_rad or abs(f1 - f0) < 1e-12:
            break
        p_next = max(0.0, p1 - f1 * (p1 - p0) / (f1 - f0))
        shift_next, purity1, crosstalk1 = eval_shift(p_next)
        p0, f0 = p1, f1
        p1, f1 = p_next, shift_next - target_shift_rad

    achieved = f1 + target_shift_rad
    return XpmCalibrationResult(
        target_shift_rad=target_shift_rad,
        chi3_enhancement=chi3_enhancement,
        calibrated_ctrl_power=p1,
        achieved_shift_rad=achieved,
        phase_error_rad=abs(f1),
        combined_purity_out=purity1,
        sideband_crosstalk_out=crosstalk1,
    )

if __name__ == "__main__":
    undoped = calibrate_co2_xpm_power(target_shift_rad=np.pi / 3.0, chi3_enhancement=1.0)
    co2 = calibrate_co2_xpm_power(target_shift_rad=np.pi / 3.0, chi3_enhancement=5.0)
    ratio = undoped.calibrated_ctrl_power / co2.calibrated_ctrl_power
    print(f"Undoped (1x chi^3) P_ctrl* = {undoped.calibrated_ctrl_power:.4f} (err={undoped.phase_error_rad:.4e} rad)")
    print(f"CO2-Carb (5x chi^3) P_ctrl* = {co2.calibrated_ctrl_power:.4f} (err={co2.phase_error_rad:.4e} rad)")
    print(f"Verified Power Compression Ratio: {ratio:.3f}x (theory: 5.000x)")
