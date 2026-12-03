"""Parameterized two-mode (l1=1, l2=4) 3-petal OAM superposition tests (TSB-3)."""

import math

import pytest

from sustainablefactory.bpm_tautochrone_oam_superposition import (
    _wrap_pi,
    run_bpm_oam_superposition,
)


@pytest.mark.parametrize("z6_q", [0, 1, 2, 3])
def test_three_petal_superposition_recovers_z6_gate_phase(z6_q):
    gate = z6_q * math.pi / 3.0
    base = run_bpm_oam_superposition(
        ell1=1, ell2=4, phi0_rad=0.0, gate_phase_rad=0.0, compensate_quartic=True, n_grid=64, ny=80
    )
    shifted = run_bpm_oam_superposition(
        ell1=1, ell2=4, phi0_rad=0.0, gate_phase_rad=gate, compensate_quartic=True, n_grid=64, ny=80
    )
    delta = _wrap_pi(shifted.rel_phase_out_rad - base.rel_phase_out_rad - gate)
    assert abs(delta) < 0.08
    assert shifted.combined_purity_focal > 0.90
