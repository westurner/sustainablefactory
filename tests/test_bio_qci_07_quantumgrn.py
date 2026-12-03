"""BIO-QCI-07: Gr-qscGRN drop-in QuantumGRN parity tests."""

import numpy as np

from sustainablefactory.bio.gr_qscgrn import GrQscGRN
from sustainablefactory.bio.run_multiscale_epigenetic_grn import make_fallback_nfkb_df


def test_bio_qci_07_gr_qscgrn_fit_and_virtual_knockout():
    df = make_fallback_nfkb_df(n_cells=600, seed=42)
    model = GrQscGRN(rank_k=4, edge_threshold=0.15)
    model.fit(df, n_qfim_steps=20)

    assert len(model.genes) == 7
    assert model.frame_W.shape == (4, 7)
    stiefel_err = float(np.linalg.norm(model.frame_W @ model.frame_W.conj().T - np.eye(4)))
    assert stiefel_err < 1e-11
    assert model.theta.shape == (7, 7)

    ko = model.virtual_knockout_jeffrey(model.genes[0], efficiency=0.8)
    assert isinstance(ko, dict)
    assert model.genes[0] in ko
