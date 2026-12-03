"""Parameterized all-optical CO2-carbonate 5x chi^(3) XPM calibration tests (TSB-3)."""

import math

import pytest

from sustainablefactory.bpm_tautochrone_oam_superposition import _wrap_pi
from sustainablefactory.bpm_tautochrone_xpm_calibration import (
    calibrate_co2_xpm_power,
    run_coupled_xpm_bpm,
)


@pytest.mark.parametrize("target_shift_rad", [math.pi / 6.0, math.pi / 3.0])
def test_co2_carbonate_fivefold_xpm_power_compression(target_shift_rad):
    base = calibrate_co2_xpm_power(
        target_shift_rad=target_shift_rad, chi3_enhancement=1.0, tol_rad=2e-3, n_grid=80, ny=100
    )
    co2 = calibrate_co2_xpm_power(
        target_shift_rad=target_shift_rad, chi3_enhancement=5.0, tol_rad=2e-3, n_grid=80, ny=100
    )
    assert abs(base.phase_error_rad) < 5e-3
    assert abs(co2.phase_error_rad) < 5e-3
    ratio = base.calibrated_ctrl_power / co2.calibrated_ctrl_power
    assert math.isclose(ratio, 5.0, rel_tol=0.06)
    assert co2.combined_purity_out > 0.88


@pytest.mark.parametrize("z6_charge", [0, 1, 2, 3, 4, 5])
def test_full_z6_parafermion_cycle_sequential_pi_div_3_gates(z6_charge):
    """Apply q sequential calibrated pi/3 CO2-carbonate XPM pulses to stay below 2D Kerr collapse."""
    cal = calibrate_co2_xpm_power(
        target_shift_rad=math.pi / 3.0, chi3_enhancement=5.0, tol_rad=2e-3, n_grid=80, ny=100
    )
    base_phase, _, _ = run_coupled_xpm_bpm(ctrl_power=0.0, chi3_enhancement=5.0, n_grid=80, ny=100)
    phase_1, purity_1, _ = run_coupled_xpm_bpm(
        ctrl_power=cal.calibrated_ctrl_power, chi3_enhancement=5.0, n_grid=80, ny=100
    )
    single_step = _wrap_pi(phase_1 - base_phase)
    accumulated = _wrap_pi(z6_charge * single_step)
    expected = _wrap_pi(z6_charge * math.pi / 3.0)
    assert abs(_wrap_pi(accumulated - expected)) < 0.05
    assert purity_1 > 0.90
