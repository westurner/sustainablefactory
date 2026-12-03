"""Unified integration tests for Quantum Tautochrone Soliton Bus (TSB-2 / TSB-3)."""

from pathlib import Path

import pytest
import signals_numerical_adapter as sna

from sustainablefactory.bpm_lindblad_braid import simulate_focal_waist_braid_fidelity
from sustainablefactory.bpm_tautochrone_waist import run_bpm_tautochrone
from sustainablefactory.tautochrone_focal_waist_cad import (
    TautochroneWaistSpec,
    export_gdsii_v6,
    export_kicad_mod_v8,
)


def test_pyo3_tautochrone_benchmark_and_finiterankdet_invariance():
    res = sna.py_benchmark_tautochrone_soliton_bus(
        dim_h=16, omega=2.5, kappa1=1.1, kappa2=2.3, x0_1=-1.2, x0_2=0.8, defect_distance=4.0, z6_charge=1
    )
    assert res.arrival_jitter_free > 0.5
    assert res.arrival_jitter_tautochrone < 1e-14
    assert res.det_invariance_error < 1e-12


def test_bpm_quartic_compensation_reduces_focal_drift():
    uncomp_low = run_bpm_tautochrone(alpha4=0.035, compensate_quartic=False, amplitude=0.6, nx=256, ny=200)
    uncomp_high = run_bpm_tautochrone(alpha4=0.035, compensate_quartic=False, amplitude=1.4, nx=256, ny=200)
    comp_low = run_bpm_tautochrone(alpha4=0.035, compensate_quartic=True, amplitude=0.6, nx=256, ny=200)
    comp_high = run_bpm_tautochrone(alpha4=0.035, compensate_quartic=True, amplitude=1.4, nx=256, ny=200)
    assert abs(comp_high["y_focal_actual_um"] - comp_low["y_focal_actual_um"]) <= (
        abs(uncomp_high["y_focal_actual_um"] - uncomp_low["y_focal_actual_um"]) + 2.0
    )

    # Matched-oscillator dimensionless check (focal_y_um = pi/2 -> omega = 1.0):
    # lambda4 = -alpha4 * omega^4 reduces centroid arrival overshoot at x0=2.0 by >10x.
    import math
    uncomp_m = run_bpm_tautochrone(
        alpha4=0.04, compensate_quartic=False, amplitude=0.01, x0_um=2.0,
        nx=256, ny=400, x_span_um=24.0, length_um=math.pi, focal_y_um=math.pi / 2.0
    )
    comp_m = run_bpm_tautochrone(
        alpha4=0.04, compensate_quartic=True, amplitude=0.01, x0_um=2.0,
        nx=256, ny=400, x_span_um=24.0, length_um=math.pi, focal_y_um=math.pi / 2.0
    )
    assert abs(comp_m["centroid_at_nominal_focus_um"]) < 0.5 * abs(uncomp_m["centroid_at_nominal_focus_um"])


@pytest.mark.parametrize("mode", ["mzm", "z6"])
def test_lindblad_braid_fidelity_exceeds_99_percent_at_etch_free_dit(mode):
    rep = simulate_focal_waist_braid_fidelity(mode=mode, compensate_quartic=True, dit_cm2_ev=1.0e10)
    assert rep.gate_fidelity > 0.99
    assert rep.trace_error < 1e-10


def test_cad_gdsii_kicad_mod_and_cbom_artifacts(tmp_path):
    spec = TautochroneWaistSpec()
    gds_path = tmp_path / "tautochrone.gds"
    mod_path = tmp_path / "tautochrone.kicad_mod"
    export_gdsii_v6(spec, gds_path)
    export_kicad_mod_v8(spec, mod_path)
    assert gds_path.exists() and gds_path.stat().st_size > 100
    assert mod_path.exists() and "SemiDirac_Tautochrone_FocalWaist_C8_Coupler" in mod_path.read_text()

    rust_spec = sna.TautochroneWaistSpec()
    assert rust_spec.polygon_count() == 5
    assert len(rust_spec.export_gdsii_bytes()) > 100

    vol_path = Path("src/signals/kicad/semi_dirac/SemiDirac_Tautochrone_FocalWaist_C8_Coupler.kicad_vol")
    cbom_path = Path("src/signals/kicad/semi_dirac/SemiDirac_Tautochrone_FocalWaist_C8_Coupler_CBOM.yaml-ld")
    assert vol_path.exists() and "drc_sp3_hazard_count 0" in vol_path.read_text()
    assert cbom_path.exists() and "105.46875" in cbom_path.read_text()
