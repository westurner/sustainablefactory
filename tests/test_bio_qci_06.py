"""BIO-QCI-06: Gr_C(2,6) moiré graphene polariton amyloid biosensor pytest suite."""

import pytest
import signals_numerical_adapter as sna


@pytest.mark.parametrize(
    "f_beta,expected_coop",
    [(0.0, 0.0), (0.25, 4.033333333333333), (0.50, 8.066666666666666), (1.0, 16.133333333333333)],
)
def test_bio_qci_06_moire_polariton_biosensor(f_beta, expected_coop):
    sensor = sna.bio.MoirePolaritonGr26(g0_cm1=22.0, gamma_pl=12.0, gamma_vib=10.0, tm_cm1=4.0)
    sensor.solve_for_beta_fraction(f_beta)

    assert sensor.stiefel_orthogonality_error() < 1e-12
    assert sensor.max_plucker_residual() < 1e-12
    assert abs(sensor.cooperativity(f_beta) - expected_coop) < 1e-3

    rabi = sensor.rabi_splitting_cm1(f_beta)
    if f_beta == 0.0:
        assert rabi < 12.0
    elif f_beta == 1.0:
        assert 40.0 <= rabi <= 50.0
    if 0.0 < f_beta < 1.0:
        assert sensor.qfim_beta_sensitivity(f_beta, 1e-4) > 0.0
