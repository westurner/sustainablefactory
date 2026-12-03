#!/usr/bin/env python3
"""
Extension to bpm_tautochrone_oam_3d.py for propagating a two-mode helical OAM
superposition (l1 = 1, l2 = 4) through the Stage 3 Semi-Dirac Quantum Tautochrone
focal waist (y_f = 85 um) and verifying relative phase-shift readout.

Supports:
  - Arbitrary initial relative phase phi0 (e.g. Z_6 parafermion phases k * pi / 3)
  - Optional focal-waist relative phase-gate kick delta_phi_gate applied at y_f
  - Radial-weighted azimuthal Fourier readout of Delta_phi(y) and 3-petal rotation
  - Quartic semi-Dirac dispersion compensation (lambda_4 = -alpha_4 * (m_eff * omega)^4)
"""

from dataclasses import dataclass

import numpy as np


@dataclass(frozen=True)
class OamSuperpositionResult:
    ell1: int
    ell2: int
    phi0_rad: float
    gate_phase_rad: float
    compensate_quartic: bool
    rel_phase_in_rad: float
    rel_phase_focal_rad: float
    rel_phase_out_rad: float
    expected_focal_phase_rad: float
    expected_out_phase_rad: float
    focal_phase_error_rad: float
    out_phase_error_rad: float
    recovered_gate_phase_rad: float
    petal_angle_in_rad: float
    petal_angle_out_rad: float
    combined_purity_focal: float
    sideband_crosstalk_focal: float

def _wrap_pi(angle_rad: float) -> float:
    """Wraps an angle to (-pi, pi]."""
    return float((angle_rad + np.pi) % (2.0 * np.pi) - np.pi)

def _extract_two_mode_amplitudes(
    psi: np.ndarray,
    x_grid: np.ndarray,
    z_grid: np.ndarray,
    ell1: int,
    ell2: int,
    dx: float,
    dz: float,
) -> tuple[float, float, float, float, float]:
    """
    Projects psi(x, z) onto azimuthal harmonics ell1 and ell2 across radial annuli.

    Returns:
      rel_phase_rad: arg(sum_r c_{ell2}(r) * conj(c_{ell1}(r))) in (-pi, pi]
      combined_purity: (P(ell1) + P(ell2)) / P_total
      sideband_crosstalk: power leaked into neighboring even-parity sidebands
      petal_angle_rad: azimuthal angle of the primary intensity-petal maximum
      power_ratio: P(ell2) / P(ell1)
    """
    r_grid = np.hypot(x_grid, z_grid)
    phi_grid = np.arctan2(z_grid, x_grid)
    prob = np.abs(psi) ** 2
    total_power = float(np.sum(prob) * dx * dz)

    r_max = float(np.max(np.abs(x_grid))) * 0.9
    n_bins = 48
    edges = np.linspace(0.0, r_max, n_bins + 1)

    e1 = np.exp(-1.0j * ell1 * phi_grid)
    e2 = np.exp(-1.0j * ell2 * phi_grid)

    c1_bins = np.zeros(n_bins, dtype=np.complex128)
    c2_bins = np.zeros(n_bins, dtype=np.complex128)
    bin_areas = np.zeros(n_bins, dtype=np.float64)

    for b in range(n_bins):
        mask = (r_grid >= edges[b]) & (r_grid < edges[b + 1])
        count = int(np.sum(mask))
        if count == 0:
            continue
        bin_areas[b] = count * dx * dz
        c1_bins[b] = np.mean(psi[mask] * e1[mask])
        c2_bins[b] = np.mean(psi[mask] * e2[mask])

    p1 = float(np.sum((np.abs(c1_bins) ** 2) * bin_areas)) / total_power
    p2 = float(np.sum((np.abs(c2_bins) ** 2) * bin_areas)) / total_power
    combined_purity = min(1.0, p1 + p2)

    # Radially weighted cross-correlation reads out relative phase arg(c2) - arg(c1)
    cross_corr = np.sum(c2_bins * np.conj(c1_bins) * bin_areas)
    rel_phase_rad = float(np.angle(cross_corr))

    # Measure sideband leakage into ell1 +/- 2, ell2 +/- 2 (excluding ell1, ell2 themselves)
    sidebands = {ell1 - 2, ell1 + 2, ell2 - 2, ell2 + 2} - {ell1, ell2}
    crosstalk = 0.0
    for m in sidebands:
        em = np.exp(-1.0j * m * phi_grid)
        p_m = 0.0
        for b in range(n_bins):
            mask = (r_grid >= edges[b]) & (r_grid < edges[b + 1])
            if bin_areas[b] == 0.0:
                continue
            p_m += float(np.abs(np.mean(psi[mask] * em[mask])) ** 2) * bin_areas[b]
        crosstalk += p_m / total_power

    # Azimuthal petal angle from the |ell2 - ell1|-th harmonic of |psi|^2
    delta_ell = abs(ell2 - ell1)
    petal_phasor = np.sum(prob * np.exp(-1.0j * delta_ell * phi_grid)) * dx * dz
    petal_angle_rad = float(np.angle(petal_phasor) / delta_ell)

    return rel_phase_rad, combined_purity, crosstalk, petal_angle_rad, (p2 / max(p1, 1e-15))

def _apply_mode_selective_phase_gate(
    psi: np.ndarray,
    x_grid: np.ndarray,
    z_grid: np.ndarray,
    ell_target: int,
    delta_phi_gate: float,
) -> np.ndarray:
    """
    Applies a topological phase shift exp(i * delta_phi_gate) selectively to the
    azimuthal harmonic `ell_target` at the focal waist (modeling an MZM / Z_6
    parafermion Plucker phase gate acting on channel ell2).
    """
    if abs(delta_phi_gate) < 1e-15:
        return psi

    r_grid = np.hypot(x_grid, z_grid)
    phi_grid = np.arctan2(z_grid, x_grid)
    r_max = float(np.max(np.abs(x_grid))) * 0.95
    n_bins = 64
    edges = np.linspace(0.0, r_max, n_bins + 1)

    e_pos = np.exp(1.0j * ell_target * phi_grid)
    e_neg = np.conj(e_pos)
    phase_delta = np.exp(1.0j * delta_phi_gate) - 1.0

    psi_out = psi.copy()
    for b in range(n_bins):
        mask = (r_grid >= edges[b]) & (r_grid < edges[b + 1])
        if not np.any(mask):
            continue
        c_m = np.mean(psi[mask] * e_neg[mask])
        psi_out[mask] += phase_delta * c_m * e_pos[mask]
    return psi_out

def run_bpm_oam_superposition(
    ell1: int = 1,
    ell2: int = 4,
    phi0_rad: float = 0.0,
    gate_phase_rad: float = 0.0,
    mix_angle_rad: float = np.pi / 2.0,
    compensate_quartic: bool = True,
    alpha4: float = 0.002,
    kerr_strength: float = 0.0,
    wavelength_um: float = 1.55,
    n0: float = 1.50,
    n_grid: int = 128,
    ny: int = 160,
    span_um: float = 38.0,
    length_um: float = 170.0,
    focal_y_um: float = 85.0,
) -> OamSuperpositionResult:
    """
    Propagates a normalized two-mode superposition:
      psi(0) = cos(mix/2) * psi_{ell1} + sin(mix/2) * exp(i * phi0) * psi_{ell2}
    through the Stage 3 tautochrone focal waist and verifies relative phase readout.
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

    # Construct normalized Laguerre-Gaussian (p=0) basis modes at matched waist w0
    w0 = 4.2
    r_grid = np.hypot(x_grid, z_grid)
    phi_grid = np.arctan2(z_grid, x_grid)

    def make_lg0(ell: int) -> np.ndarray:
        mode = ((r_grid / w0) ** abs(ell)) * np.exp(-((r_grid / w0) ** 2)) * np.exp(1.0j * ell * phi_grid)
        mode = mode.astype(np.complex128)
        mode /= np.sqrt(np.sum(np.abs(mode) ** 2) * dx * dz)
        return mode

    psi1 = make_lg0(ell1)
    psi2 = make_lg0(ell2)
    psi = np.cos(0.5 * mix_angle_rad) * psi1 + np.sin(0.5 * mix_angle_rad) * np.exp(1.0j * phi0_rad) * psi2

    rel_in, _, _, petal_in, _ = _extract_two_mode_amplitudes(psi, x_grid, z_grid, ell1, ell2, dx, dz)

    half_lin = np.exp(-0.5j * k_op * dy)
    focal_step = ny // 2
    psi_focal = None

    for step in range(1, ny + 1):
        psi = np.fft.ifft2(np.fft.fft2(psi) * half_lin)
        nl_phase = v_xz - kerr_strength * (np.abs(psi) ** 2)
        psi *= np.exp(-1.0j * nl_phase * dy)
        psi = np.fft.ifft2(np.fft.fft2(psi) * half_lin)

        if step == focal_step:
            # Record pre-gate focal state, then apply focal-waist topological phase gate
            psi_focal = psi.copy()
            if abs(gate_phase_rad) > 1e-15:
                psi = _apply_mode_selective_phase_gate(psi, x_grid, z_grid, ell2, gate_phase_rad)

    assert psi_focal is not None
    rel_focal, purity_focal, crosstalk_focal, _, _ = _extract_two_mode_amplitudes(
        psi_focal, x_grid, z_grid, ell1, ell2, dx, dz
    )
    rel_out, _, _, petal_out, _ = _extract_two_mode_amplitudes(
        psi, x_grid, z_grid, ell1, ell2, dx, dz
    )

    # Exact metaplectic tautochrone Gouy phase: Delta_phi_taut(y) = -(|ell2| - |ell1|) * omega * y
    delta_order = abs(ell2) - abs(ell1)
    expected_focal = _wrap_pi(phi0_rad - delta_order * omega * focal_y_um)
    expected_out = _wrap_pi(phi0_rad - delta_order * omega * length_um + gate_phase_rad)

    focal_err = abs(_wrap_pi(rel_focal - expected_focal))
    out_err = abs(_wrap_pi(rel_out - expected_out))

    # Interferometric gate-phase recovery subtracting known tautochrone Gouy shift
    recovered_gate = _wrap_pi(rel_out - (phi0_rad - delta_order * omega * length_um))

    return OamSuperpositionResult(
        ell1=ell1,
        ell2=ell2,
        phi0_rad=phi0_rad,
        gate_phase_rad=gate_phase_rad,
        compensate_quartic=compensate_quartic,
        rel_phase_in_rad=rel_in,
        rel_phase_focal_rad=rel_focal,
        rel_phase_out_rad=rel_out,
        expected_focal_phase_rad=expected_focal,
        expected_out_phase_rad=expected_out,
        focal_phase_error_rad=focal_err,
        out_phase_error_rad=out_err,
        recovered_gate_phase_rad=recovered_gate,
        petal_angle_in_rad=petal_in,
        petal_angle_out_rad=petal_out,
        combined_purity_focal=purity_focal,
        sideband_crosstalk_focal=crosstalk_focal,
    )

if __name__ == "__main__":
    print("=== Two-Mode OAM Superposition (l1=1, l2=4) Z_6 Phase-Shift Readout ===")
    for q in range(6):
        gate_phi = _wrap_pi(q * np.pi / 3.0)
        res = run_bpm_oam_superposition(ell1=1, ell2=4, phi0_rad=0.25, gate_phase_rad=gate_phi)
        print(
            f"Z_6 charge q={q} | gate={gate_phi:+.4f} rad | "
            f"recovered={res.recovered_gate_phase_rad:+.4f} rad | "
            f"focal_err={res.focal_phase_error_rad:.4f} rad | "
            f"out_err={res.out_phase_error_rad:.4f} rad | "
            f"purity={res.combined_purity_focal:.4f}"
        )
