"""BIO-QCI-01: Coupled RK4 Hill-ODE + CRISPRi Lüders-Jeffrey tests on Gr_C(2,4)."""

import pytest
import signals_numerical_adapter as sna


@pytest.mark.parametrize(
    "kd_vals,eff",
    [([0.5, 1.0, 1.0], 0.25), ([1.0, 1.0, 1.0], 0.65), ([2.5, 1.0, 1.0], 0.80)],
)
def test_bio_qci_01_repressilator_crispri_jeffrey(kd_vals, eff):
    sim = sna.bio.Gr24RepressilatorSim(kd_vals=kd_vals, hill_n=2.5, alpha_max=12.0)
    assert sim.klein_quadric_residual() < 1e-12
    assert sim.stiefel_orthogonality_error() < 1e-12

    sim.step_rk4(0.05, 100)
    p0 = sim.channel_marginal(0)
    before = sim.get_state()
    sim.apply_crispri_jeffrey(0, eff)

    assert sim.klein_quadric_residual() < 1e-12
    assert sim.stiefel_orthogonality_error() < 1e-12
    assert sim.channel_marginal(0) < p0
    assert sim.get_state()[0] < before[0]
