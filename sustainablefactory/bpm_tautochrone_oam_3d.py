#!/usr/bin/env python3
"""
(2+1)D Split-Step Fourier Beam-Propagation Method (BPM) for Helical OAM Solitons
(l in [-24, +24]) through the Semi-Dirac Quantum Tautochrone Focal Waist
(Stage 3: y in [0, 170 um], focal waist at y_f = 85 um).

Tracks:
  - Spectral OAM expectation value <L_y>
  - Topological phase winding number around the ring-core intensity peak
  - Azimuthal OAM modal purity P(l) and sideband crosstalk (l +/- 2, l +/- 4)
  - Radial RMS waist compression through y_f = 85 um
"""

from dataclasses import dataclass

import numpy as np


@dataclass(frozen=True)
class OamBpmResult:
    ell_target: int
    compensate_quartic: bool
    y_focal_actual_um: float
    min_rms_radius_um: float
    l_expectation_in: float
    l_expectation_focal: float
    l_expectation_out: float
    winding_number_focal: float
    oam_purity_focal: float
    oam_purity_out: float
    sideband_crosstalk_focal: float

def _spectral_oam_expectation(
    psi: np.ndarray,
    x_grid: np.ndarray,
    z_grid: np.ndarray,
    kx_grid: np.ndarray,
    kz_grid: np.ndarray,
    dx: float,
    dz: float,
) -> float:
    """Computes <L_y> = <psi | -i (x d/dz - z d/dx) | psi> / <psi | psi> via 2D FFT."""
    psi_k = np.fft.fft2(psi)
    dpsi_dx = np.fft.ifft2(1.0j * kx_grid * psi_k)
    dpsi_dz = np.fft.ifft2(1.0j * kz_grid * psi_k)
    ly_psi = -1.0j * (x_grid * dpsi_dz - z_grid * dpsi_dx)
    norm = float(np.sum(np.abs(psi) ** 2) * dx * dz)
    expect = float(np.real(np.sum(np.conj(psi) * ly_psi) * dx * dz))
    return expect / norm

def _oam_modal_purity(
    psi: np.ndarray,
    x_grid: np.ndarray,
    z_grid: np.ndarray,
    ell_target: int,
    dx: float,
    dz: float,
) -> tuple[float, float, float]:
    """
    Computes:
      1. Azimuthal OAM modal purity P(ell_target) on radial annuli
      2. Combined sideband crosstalk P(ell +/- 2) + P(ell +/- 4)
      3. Discrete topological winding number around the peak-intensity ring
    """
    r_grid = np.hypot(x_grid, z_grid)
    phi_grid = np.arctan2(z_grid, x_grid)
    prob = np.abs(psi) ** 2
    total_power = float(np.sum(prob) * dx * dz)

    # Radial binning for exact azimuthal Fourier projection c_m(r)
    r_max = float(np.max(np.abs(x_grid))) * 0.9
    n_bins = 48
    edges = np.linspace(0.0, r_max, n_bins + 1)

    def mode_power(m: int) -> float:
        phase_factor = np.exp(-1.0j * m * phi_grid)
        p_m = 0.0
        for b in range(n_bins):
            mask = (r_grid >= edges[b]) & (r_grid < edges[b + 1])
            count = int(np.sum(mask))
            if count == 0:
                continue
            # Average complex projection on annulus, weighted by annulus area
            c_m = np.mean(psi[mask] * phase_factor[mask])
            p_m += float(np.abs(c_m) ** 2) * (count * dx * dz)
        return p_m / total_power

    purity = min(1.0, mode_power(ell_target))
    crosstalk = sum(mode_power(ell_target + dm) for dm in (-4, -2, 2, 4))

    # Ring-contour winding number at peak intensity radius
    peak_idx = np.unravel_index(int(np.argmax(prob)), prob.shape)
    r_peak = max(float(r_grid[peak_idx]), 0.5)
    n_theta = 128
    thetas = np.linspace(0.0, 2.0 * np.pi, n_theta, endpoint=False)
    xs_ring = r_peak * np.cos(thetas)
    zs_ring = r_peak * np.sin(thetas)

    # Nearest-grid sampling along the peak-intensity ring
    x_axis = x_grid[:, 0]
    z_axis = z_grid[0, :]
    ix = np.clip(np.searchsorted(x_axis, xs_ring), 0, len(x_axis) - 1)
    iz = np.clip(np.searchsorted(z_axis, zs_ring), 0, len(z_axis) - 1)
    ring_phases = np.angle(psi[ix, iz])
    dphi = np.angle(np.exp(1.0j * (np.roll(ring_phases, -1) - ring_phases)))
    winding = float(np.sum(dphi) / (2.0 * np.pi))

    return purity, crosstalk, winding

def run_bpm_oam_3d(
    ell: int = 3,
    compensate_quartic: bool = True,
    alpha4: float = 0.004,
    amplitude: float = 1.0,
    wavelength_um: float = 1.55,
    n0: float = 1.50,
    n_grid: int = 128,
    ny: int = 160,
    span_um: float = 36.0,
    length_um: float = 170.0,
    focal_y_um: float = 85.0,
) -> OamBpmResult:
    """
    Propagates a Laguerre-Gaussian / helical OAM soliton of charge `ell`
    along Stage 3 (y in [0, 170 um]) through the tautochrone focal waist.
    """
    dx = span_um / n_grid
    dz = dx
    dy = length_um / ny

    axis = (np.arange(n_grid) - n_grid // 2) * dx
    x_grid, z_grid = np.meshgrid(axis, axis, indexing="ij")
    k_axis = 2.0 * np.pi * np.fft.fftfreq(n_grid, d=dx)
    kx_grid, kz_grid = np.meshgrid(k_axis, k_axis, indexing="ij")

    # Effective optical mass m_eff = k0 * n0; paraxial diffraction D = 1 / (2 * m_eff)
    m_eff = (2.0 * np.pi * n0) / wavelength_um
    diff_coeff = 1.0 / (2.0 * m_eff)

    # Tautochrone spatial frequency locked to focal plane y_f = pi / (2 * omega)
    omega = np.pi / (2.0 * focal_y_um)
    # Exact first-order action-angle quartic trim: lambda_4 = -alpha_4 * (m_eff * omega)^4
    lambda4 = (-alpha4 * ((m_eff * omega) ** 4)) if compensate_quartic else 0.0

    # Transverse potential V(x, z) + non-parabolic semi-Dirac kinetic operator K(kx, kz)
    v_xz = 0.5 * m_eff * (omega ** 2) * (x_grid ** 2 + z_grid ** 2) + lambda4 * (x_grid ** 4)
    k_op = diff_coeff * (kx_grid ** 2 + kz_grid ** 2) + alpha4 * (kx_grid ** 4)

    # Initial helical OAM ring-core soliton (collimated waist w0 > w_eq to focus at y_f)
    w0 = 4.6
    r_grid = np.hypot(x_grid, z_grid)
    phi_grid = np.arctan2(z_grid, x_grid)
    psi = ((r_grid / w0) ** abs(ell)) * np.exp(-((r_grid / w0) ** 2)) * np.exp(1.0j * ell * phi_grid)
    psi = psi.astype(np.complex128)
    psi /= np.sqrt(np.sum(np.abs(psi) ** 2) * dx * dz)
    psi *= amplitude

    # CO2-carbonate 5x chi^(3) self-focusing Kerr coupling
    gamma_kerr = 5.0 * 0.0025

    half_lin = np.exp(-0.5j * k_op * dy)
    y_grid = np.linspace(0.0, length_um, ny + 1)
    rms_radii = np.zeros(ny + 1)

    l_in = _spectral_oam_expectation(psi, x_grid, z_grid, kx_grid, kz_grid, dx, dz)
    focal_step = ny // 2
    psi_focal = None

    def calc_rms_r(field: np.ndarray) -> float:
        prob = np.abs(field) ** 2
        return float(np.sqrt(np.sum((r_grid ** 2) * prob) / np.sum(prob)))

    rms_radii[0] = calc_rms_r(psi)
    for step in range(1, ny + 1):
        psi = np.fft.ifft2(np.fft.fft2(psi) * half_lin)
        nl_phase = v_xz - gamma_kerr * (np.abs(psi) ** 2)
        psi *= np.exp(-1.0j * nl_phase * dy)
        psi = np.fft.ifft2(np.fft.fft2(psi) * half_lin)
        rms_radii[step] = calc_rms_r(psi)
        if step == focal_step:
            psi_focal = psi.copy()

    assert psi_focal is not None
    l_focal = _spectral_oam_expectation(psi_focal, x_grid, z_grid, kx_grid, kz_grid, dx, dz)
    l_out = _spectral_oam_expectation(psi, x_grid, z_grid, kx_grid, kz_grid, dx, dz)

    purity_focal, crosstalk_focal, winding_focal = _oam_modal_purity(
        psi_focal, x_grid, z_grid, ell, dx, dz
    )
    purity_out, _, _ = _oam_modal_purity(psi, x_grid, z_grid, ell, dx, dz)

    window = slice(int(0.30 * ny), int(0.70 * ny))
    focal_idx = int(0.30 * ny) + int(np.argmin(rms_radii[window]))

    return OamBpmResult(
        ell_target=ell,
        compensate_quartic=compensate_quartic,
        y_focal_actual_um=float(y_grid[focal_idx]),
        min_rms_radius_um=float(rms_radii[focal_idx]),
        l_expectation_in=l_in,
        l_expectation_focal=l_focal,
        l_expectation_out=l_out,
        winding_number_focal=winding_focal,
        oam_purity_focal=purity_focal,
        oam_purity_out=purity_out,
        sideband_crosstalk_focal=crosstalk_focal,
    )

if __name__ == "__main__":
    for ell in (1, 3, 6):
        uncomp = run_bpm_oam_3d(ell=ell, compensate_quartic=False)
        comp = run_bpm_oam_3d(ell=ell, compensate_quartic=True)
        print(f"=== OAM Charge l = +{ell} ===")
        print(
            f"  Uncompensated: y_f={uncomp.y_focal_actual_um:.1f} um | "
            f"<L_y>_focal={uncomp.l_expectation_focal:.4f} | "
            f"purity={uncomp.oam_purity_focal:.4f} | crosstalk={uncomp.sideband_crosstalk_focal:.5f}"
        )
        print(
            f"  Compensated:   y_f={comp.y_focal_actual_um:.1f} um | "
            f"<L_y>_focal={comp.l_expectation_focal:.4f} | "
            f"winding={comp.winding_number_focal:.2f} | "
            f"purity={comp.oam_purity_focal:.4f} | crosstalk={comp.sideband_crosstalk_focal:.5f}\n"
        )
