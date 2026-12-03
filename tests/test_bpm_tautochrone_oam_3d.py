"""Parameterized (2+1)D helical OAM BPM conservation tests (TSB-3)."""

import pytest

from sustainablefactory.bpm_tautochrone_oam_3d import run_bpm_oam_3d


@pytest.mark.parametrize("ell", [1, -2, 4])
def test_oam_topological_charge_and_purity_preserved(ell):
    res = run_bpm_oam_3d(
        ell=ell, compensate_quartic=True, n_grid=64, ny=80
    )
    assert abs(res.l_expectation_in - ell) < 0.08
    assert abs(res.l_expectation_out - ell) < 0.12
    assert res.winding_number_focal == float(ell)
    assert res.oam_purity_focal > 0.99
    assert res.oam_purity_out > 0.99
