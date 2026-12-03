#!/usr/bin/env python3
"""
Parametric GDSII v6.0 (.gds) & KiCAD v8 (.kicad_mod) Generator for the
Semi-Dirac Quantum Tautochrone Focal-Waist Taper & C8 Star-Via Coupler.

Integrates Stage 3 (3_SEMI_DIRAC_RING_CORE_CO2_CNOT, 170 um) and Stage 4
(4_C8_STAR_VIA_LUT_CORDIC_QRAM, 140 um) from:
  - grassmannian-semi-dirac-soliton-bus-crow-rdma-qram-kicad-paper.md
  - grassmannian-semi-dirac-topological-qudit-waveguides-phase-lasing-kicad-paper.md
"""

import math
import struct
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class TautochroneWaistSpec:
    name: str = "SemiDirac_Tautochrone_FocalWaist_C8_Coupler"
    # Stage 3: 3_SEMI_DIRAC_RING_CORE_CO2_CNOT (170 um)
    stage3_length_um: float = 170.0
    focal_y_um: float = 85.0
    bus_width_in_um: float = 4.20
    focal_waist_width_um: float = 0.85   # Sub-micron waist for 5x chi^(3) CO2-carbonate CNOT
    ring_core_inner_ratio: float = 0.38  # Hollow ring-core ratio preserving OAM l in [-24, +24]
    # Quartic semi-Dirac non-parabolicity compensation (lambda_4 = -0.5 * alpha_4 * m_x*^4 * omega_x^4)
    quartic_trim_coeff: float = -0.018
    # Stage 4: 4_C8_STAR_VIA_LUT_CORDIC_QRAM (140 um)
    stage4_length_um: float = 140.0
    c8_star_outer_radius_um: float = 12.0
    c8_star_inner_radius_um: float = 4.8
    # Klein gate & helical OAM trim electrodes flanking focal waist
    klein_electrode_length_um: float = 36.0
    klein_electrode_gap_um: float = 0.65
    klein_electrode_width_um: float = 3.50
    num_samples: int = 128

def tautochrone_half_width_um(y_um: float, spec: TautochroneWaistSpec) -> float:
    """
    Computes the adiabatic tautochrone waveguide half-width w(y)/2 with
    quartic semi-Dirac non-parabolic dispersion compensation.
    """
    dy_norm = (y_um - spec.focal_y_um) / spec.focal_y_um
    w_in = spec.bus_width_in_um
    w_0 = spec.focal_waist_width_um
    # Parabolic tautochrone profile + quartic non-parabolic semi-Dirac trim
    gamma_2 = (w_in / w_0) ** 2 - 1.0 - spec.quartic_trim_coeff
    scale_sq = max(1.0, 1.0 + gamma_2 * (dy_norm ** 2) + spec.quartic_trim_coeff * (dy_norm ** 4))
    return 0.5 * w_0 * math.sqrt(scale_sq)

def build_waveguide_polygons(spec: TautochroneWaistSpec) -> list[tuple[int, str, list[tuple[float, float]]]]:
    """
    Returns (gds_layer, tag, closed_polygon_points_um) across:
      Layer 1: Etch-free 532 nm LCS Semi-Dirac Ring-Core Tautochrone Taper (upper & lower rails)
      Layer 2: Ballistic Semi-Dirac Klein Gate & Z6/OAM Phase-Trim Electrodes
      Layer 3: C8 Star-Shaped Quantum Ancilla Via & N-LIG Disulfide Bus Pads
    """
    polys: list[tuple[int, str, list[tuple[float, float]]]] = []

    # --- LAYER 1: Ring-Core Semi-Dirac Tautochrone Taper (Upper & Lower Ring Rails) ---
    ys = [spec.stage3_length_um * i / spec.num_samples for i in range(spec.num_samples + 1)]
    upper_outer, upper_inner = [], []
    lower_outer, lower_inner = [], []
    for y in ys:
        hw_out = tautochrone_half_width_um(y, spec)
        hw_in = hw_out * spec.ring_core_inner_ratio
        upper_outer.append((y, hw_out))
        upper_inner.append((y, hw_in))
        lower_outer.append((y, -hw_out))
        lower_inner.append((y, -hw_in))

    polys.append((1, "SD_RING_CORE_UPPER_RAIL", upper_outer + list(reversed(upper_inner))))
    polys.append((1, "SD_RING_CORE_LOWER_RAIL", lower_outer + list(reversed(lower_inner))))

    # --- LAYER 2: Ballistic Klein Gate & OAM Phase-Trim Electrodes at Focal Waist ---
    y0 = spec.focal_y_um - 0.5 * spec.klein_electrode_length_um
    y1 = spec.focal_y_um + 0.5 * spec.klein_electrode_length_um
    hw_waist = 0.5 * spec.focal_waist_width_um
    e_in = hw_waist + spec.klein_electrode_gap_um
    e_out = e_in + spec.klein_electrode_width_um

    polys.append((2, "KLEIN_GATE_TOP", [(y0, e_in), (y1, e_in), (y1, e_out), (y0, e_out)]))
    polys.append((2, "KLEIN_GATE_BOT", [(y0, -e_out), (y1, -e_out), (y1, -e_in), (y0, -e_in)]))

    # --- LAYER 3: C8 Star-Shaped Quantum Ancilla Via in Stage 4 ---
    cx = spec.stage3_length_um + 0.5 * spec.stage4_length_um
    cy = 0.0
    star_pts: list[tuple[float, float]] = []
    for k in range(16):
        angle = k * (math.pi / 8.0)
        r = spec.c8_star_outer_radius_um if (k % 2 == 0) else spec.c8_star_inner_radius_um
        star_pts.append((cx + r * math.cos(angle), cy + r * math.sin(angle)))
    polys.append((3, "C8_STAR_ANCILLA_VIA", star_pts))

    # Perimeter N-LIG disulfide bus pads
    pad_w, pad_h = 18.0, 12.0
    polys.append((3, "NLIG_BUS_PAD_IN", [(0.0, 12.0), (pad_w, 12.0), (pad_w, 12.0 + pad_h), (0.0, 12.0 + pad_h)]))
    polys.append((3, "NLIG_BUS_PAD_OUT", [(cx + 25.0, -0.5 * pad_h), (cx + 25.0 + pad_w, -0.5 * pad_h),
                                          (cx + 25.0 + pad_w, 0.5 * pad_h), (cx + 25.0, 0.5 * pad_h)]))
    return polys

def _gds_record(rec_type: int, data_type: int, payload: bytes = b"") -> bytes:
    total_len = 4 + len(payload)
    return struct.pack(">HBB", total_len, rec_type, data_type) + payload

def export_gdsii_v6(spec: TautochroneWaistSpec, out_path: Path) -> None:
    """Writes a compliant Calma GDSII v6.0 binary stream (1 nm database unit)."""
    polys = build_waveguide_polygons(spec)
    buf = bytearray()
    buf += _gds_record(0x00, 0x02, struct.pack(">h", 600))  # HEADER v6.0
    buf += _gds_record(0x01, 0x02, struct.pack(">12h", 2026, 11, 28, 12, 0, 0, 2026, 11, 28, 12, 0, 0))
    lib_bytes = b"TAUTOCHRONE_BUS\x00"
    buf += _gds_record(0x02, 0x06, lib_bytes)
    # UNITS: 1e-3 user unit (1 nm) in 1e-9 meters (IBM REAL8: 0.001 and 1e-9)
    buf += _gds_record(0x03, 0x05, bytes.fromhex("3E4189374BC6A7F03944B82FA09B5A52"))
    buf += _gds_record(0x05, 0x02, struct.pack(">12h", 2026, 11, 28, 12, 0, 0, 2026, 11, 28, 12, 0, 0))
    str_name = spec.name[:32].encode("ascii")
    if len(str_name) % 2 == 1:
        str_name += b"\x00"
    buf += _gds_record(0x06, 0x06, str_name)

    for layer, _tag, pts in polys:
        buf += _gds_record(0x08, 0x00)  # BOUNDARY
        buf += _gds_record(0x0D, 0x02, struct.pack(">h", layer))
        buf += _gds_record(0x0E, 0x02, struct.pack(">h", 0))
        closed = pts + [pts[0]]
        xy_payload = bytearray()
        for x_um, y_um in closed:
            xy_payload += struct.pack(">ii", int(round(x_um * 1000.0)), int(round(y_um * 1000.0)))
        buf += _gds_record(0x10, 0x03, bytes(xy_payload))
        buf += _gds_record(0x11, 0x00)  # ENDEL

    buf += _gds_record(0x07, 0x00)  # ENDSTR
    buf += _gds_record(0x04, 0x00)  # ENDLIB
    out_path.write_bytes(bytes(buf))

def export_kicad_mod_v8(spec: TautochroneWaistSpec, out_path: Path) -> None:
    """Writes a KiCAD v8 S-expression footprint (.kicad_mod) in millimeters."""
    polys = build_waveguide_polygons(spec)
    layer_map = {1: "F.Fab", 2: "F.Cu", 3: "F.Mask"}
    lines = [
        f'(footprint "{spec.name}"',
        '  (version 20240108)',
        '  (generator "tautochrone_focal_waist_cad")',
        '  (layer "F.Cu")',
        f'  (descr "Semi-Dirac Tautochrone Focal Waist ({spec.focal_waist_width_um} um) + C8 Star Via")',
    ]
    for layer, tag, pts in polys:
        kicad_layer = layer_map.get(layer, "F.Fab")
        # Convert um -> mm
        pts_str = " ".join(f"(xy {x * 1e-3:.6f} {y * 1e-3:.6f})" for x, y in pts)
        lines.append(f'  (fp_poly (pts {pts_str}) (stroke (width 0.0001) (type solid)) (fill solid) (layer "{kicad_layer}"))')
    # Add numbered SMD pads for electrical & RDMA optical-clock interfaces
    cx_mm = (spec.stage3_length_um + 0.5 * spec.stage4_length_um) * 1e-3
    lines.append('  (pad "1" smd rect (at 0.009 0.018) (size 0.018 0.012) (layers "F.Cu" "F.Mask"))')
    lines.append(f'  (pad "2" smd rect (at {cx_mm + 0.034:.6f} 0.000) (size 0.018 0.012) (layers "F.Cu" "F.Mask"))')
    lines.append(")")
    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")

if __name__ == "__main__":
    spec = TautochroneWaistSpec()
    export_gdsii_v6(spec, Path("SemiDirac_Tautochrone_FocalWaist_C8_Coupler.gds"))
    export_kicad_mod_v8(spec, Path("SemiDirac_Tautochrone_FocalWaist_C8_Coupler.kicad_mod"))
    print(f"Generated GDSII & KiCAD v8 footprint for {spec.name} (waist = {spec.focal_waist_width_um} um at y = {spec.focal_y_um} um)")
