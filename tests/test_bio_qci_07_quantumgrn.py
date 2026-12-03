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


def test_bio_qci_07_real_quantumgrn_human_lymphoblastoid_dataset():
    """Validate Gr-qscGRN on the real 28,208-cell Roman-Vicharra & Cai (2023) dataset."""
    from pathlib import Path
    dataset_path = Path("tests/data/bio/quantumgrn/expr_matrix_pearsonresidual_7.txt")
    assert dataset_path.exists()
    df = GrQscGRN.load_quantumgrn_dataset(dataset_path)
    assert df.shape == (28208, 6)

    model = GrQscGRN(rank_k=4, edge_threshold=0.15)
    model.fit(df, n_qfim_steps=25)
    stiefel_err = float(np.linalg.norm(model.frame_W @ model.frame_W.conj().T - np.eye(4)))
    assert stiefel_err < 1e-12

    # Verify canonical B-cell/plasma-cell mutual repression PRDM1 -| PAX5
    i_prdm1 = model.genes.index("PRDM1")
    i_pax5 = model.genes.index("PAX5")
    assert model.theta[i_prdm1, i_pax5] < -0.5
    assert model.theta[i_pax5, i_prdm1] < -0.5
