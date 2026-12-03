#!/usr/bin/env python3
"""
Generates golden NumPy BPM reference artifacts for the Rust offscreen wgpu
visual-regression test:
  - tests/golden/tautochrone_sig_out.f32 (interleaved float32 re/im, row-major [iz, ix])
  - tests/golden/tautochrone_sig_out.png (HSV phase + intensity RGB frame)
"""

from pathlib import Path

import numpy as np
from PIL import Image


def complex_to_hsv_rgb(field: np.ndarray) -> np.ndarray:
    """Maps a 2D complex field to an uint8 RGB image matching the Rust test renderer."""
    intensity = np.abs(field) ** 2
    max_i = max(float(np.max(intensity)), 1e-12)
    norm_i = intensity / max_i

    hue = (np.angle(field) / (2.0 * np.pi)) % 1.0
    v = np.clip(np.sqrt(norm_i) * 1.15, 0.0, 1.0)
    s = 0.85

    h6 = hue * 6.0
    c = v * s
    x = c * (1.0 - np.abs((h6 % 2.0) - 1.0))
    m = v - c

    r = np.zeros_like(hue)
    g = np.zeros_like(hue)
    b = np.zeros_like(hue)

    for sector, (rc, gc, bc) in enumerate(
        [(c, x, 0), (x, c, 0), (0, c, x), (0, x, c), (x, 0, c), (c, 0, x)]
    ):
        mask = (h6 >= sector) & (h6 < sector + 1.0)
        r = np.where(mask, rc, r)
        g = np.where(mask, gc, g)
        b = np.where(mask, bc, b)

    rgb = np.stack([r + m, g + m, b + m], axis=-1)
    return np.clip(np.round(rgb * 255.0), 0, 255).astype(np.uint8)

def generate_golden(
    out_dir: Path = Path("tests/golden"),
    n: int = 128,
    ny: int = 120,
    span_um: float = 38.0,
    length_um: float = 170.0,
    focal_y_um: float = 85.0,
    ctrl_power: float = 0.6,
    chi3_enhancement: float = 5.0,
) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)

    dx = span_um / n
    dy = length_um / ny
    axis = (np.arange(n) - n // 2) * dx
    # indexing="xy" -> x varies along cols (gid.x), z varies along rows (gid.y)
    x_grid, z_grid = np.meshgrid(axis, axis, indexing="xy")

    k_axis = 2.0 * np.pi * np.fft.fftfreq(n, d=dx)
    kx_grid, kz_grid = np.meshgrid(k_axis, k_axis, indexing="xy")

    wavelength_um = 1.55
    n0 = 1.50
    alpha4 = 0.002
    gamma0 = 0.015

    m_eff = (2.0 * np.pi * n0) / wavelength_um
    diff_coeff = 1.0 / (2.0 * m_eff)
    omega = np.pi / (2.0 * focal_y_um)
    lambda4 = -alpha4 * ((m_eff * omega) ** 4)
    gamma_eff = chi3_enhancement * gamma0

    v_xz = 0.5 * m_eff * (omega ** 2) * (x_grid ** 2 + z_grid ** 2) + lambda4 * (x_grid ** 4)
    k_op = diff_coeff * (kx_grid ** 2 + kz_grid ** 2) + alpha4 * (kx_grid ** 4)
    half_lin = np.exp(-0.5j * k_op * dy)

    w0 = 4.2
    r_grid = np.hypot(x_grid, z_grid)
    phi_grid = np.arctan2(z_grid, x_grid)

    def make_lg0(ell: int) -> np.ndarray:
        mode = ((r_grid / w0) ** abs(ell)) * np.exp(-((r_grid / w0) ** 2)) * np.exp(1.0j * ell * phi_grid)
        mode = mode.astype(np.complex128)
        mode /= np.sqrt(np.sum(np.abs(mode) ** 2) * dx * dx)
        return mode

    psi_sig = (make_lg0(1) + make_lg0(4)) / np.sqrt(2.0)
    psi_ctrl = np.sqrt(ctrl_power) * make_lg0(4)

    for _ in range(ny):
        psi_sig = np.fft.ifft2(np.fft.fft2(psi_sig) * half_lin)
        psi_ctrl = np.fft.ifft2(np.fft.fft2(psi_ctrl) * half_lin)

        i_sig = np.abs(psi_sig) ** 2
        i_ctrl = np.abs(psi_ctrl) ** 2
        psi_sig *= np.exp(-1.0j * (v_xz - gamma_eff * (i_sig + 2.0 * i_ctrl)) * dy)
        psi_ctrl *= np.exp(-1.0j * (v_xz - gamma_eff * (i_ctrl + 2.0 * i_sig)) * dy)

        psi_sig = np.fft.ifft2(np.fft.fft2(psi_sig) * half_lin)
        psi_ctrl = np.fft.ifft2(np.fft.fft2(psi_ctrl) * half_lin)

    # Save interleaved float32 [re0, im0, re1, im1, ...]
    interleaved = np.empty((n * n * 2,), dtype=np.float32)
    flat = psi_sig.ravel()
    interleaved[0::2] = flat.real.astype(np.float32)
    interleaved[1::2] = flat.imag.astype(np.float32)
    (out_dir / "tautochrone_sig_out.f32").write_bytes(interleaved.tobytes())

    # Save HSV-phase RGB golden frame
    rgb = complex_to_hsv_rgb(psi_sig)
    Image.fromarray(rgb, mode="RGB").save(out_dir / "tautochrone_sig_out.png")
    print(f"Wrote golden reference ({n}x{n}, ny={ny}) to {out_dir}")

if __name__ == "__main__":
    generate_golden()
