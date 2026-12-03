"""BIO-QCI-08: Multiscale QCI-GXC -> Gr-qscGRN epigenetic perturbation bridge tests."""

import pytest

from sustainablefactory.bio.gr_qscgrn_epigenetic import (
    EpigeneticGrQscGRN,
    ddg_to_occupancy_ratio,
)
from sustainablefactory.bio.run_multiscale_epigenetic_grn import make_fallback_nfkb_df


def test_bio_qci_08_thermodynamic_to_jeffrey_regimes():
    rk0, rho0 = ddg_to_occupancy_ratio(0.0)
    assert abs(rk0 - 1.0) < 1e-12
    assert abs(rho0 - 1.0) < 1e-12
    assert abs(1.0 - rho0) < 1e-12

    rk_rep, rho_rep = ddg_to_occupancy_ratio(+1.5)
    assert rk_rep > 1.0 and 0.0 < rho_rep < 1.0 and 0.0 < (1.0 - rho_rep) < 1.0

    rk_read, rho_read = ddg_to_occupancy_ratio(-1.5)
    assert rk_read < 1.0 and rho_read > 1.0 and (1.0 - rho_read) < 0.0


@pytest.mark.parametrize("ddg", [0.0, +1.2, -1.2])
def test_bio_qci_08_epigenetic_perturbation_preserves_stiefel(ddg):
    df = make_fallback_nfkb_df(n_cells=600, seed=42)
    model = EpigeneticGrQscGRN(rank_k=4, edge_threshold=0.15)
    model.fit(df, n_qfim_steps=15)
    res = model.epigenetic_perturbation_jeffrey(tf_gene=model.genes[0], ddg_kcal_mol=ddg)
    assert res.stiefel_error < 1e-11
    if ddg == 0.0:
        assert abs(res.jeffrey_efficiency) < 1e-12
