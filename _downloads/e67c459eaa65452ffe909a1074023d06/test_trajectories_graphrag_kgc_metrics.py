"""
`QTG-4` Verification Suite:
  - Analytical unit tests for CausalBench, BEELINE, STREAMLINE, and BEELINE-KGC metrics.
  - 3-Channel Plücker–Madelung–QFIM + Lehmer–Mpemba slow-mode trajectory benchmark.
  - DREAM4 CausalBench (W1, MIE, F1) & BEELINE (EPR, AUPR_ratio) validation.
  - BEELINE-KGC head-to-head ranking (Filtered MRR, Hits@1/3/10, Hub-Stratified MRR,
    Directionality Flip Accuracy): QCI-GraphRAG vs Cosine-RAG, DistMult, and PPR.
"""
from pathlib import Path

import numpy as np

from sustainablefactory.bio.dream_grassmann_grn import (
    extract_open_access_dream_datasets,
)
from sustainablefactory.bio.grn_kgc_metrics import (
    compute_beeline_kgc_metrics,
    compute_beeline_metrics,
)
from sustainablefactory.bio.qci_graphrag_kgc import (
    MlgruTautologicalBundleKgcRanker,
    TautologicalBundleKgcRanker,
    run_beeline_kgc_benchmark_on_dream4,
)
from sustainablefactory.bio.trajectory_benchmarks import (
    evaluate_dream4_causalbench_and_beeline,
    run_beeline_bifurcation_trajectory_benchmark,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
DREAM4_DIR = REPO_ROOT / ".tmp" / "dream_data" / "DREAM4" / "EXP"


def test_beeline_and_kgc_metrics_exact_analytical_identities():
    # Perfect BEELINE ranking -> AUROC=1, AUPR=1, EP=1
    y_true = np.array([1, 1, 0, 0, 0, 0, 0, 0])
    y_score = np.array([0.9, 0.8, 0.4, 0.3, 0.2, 0.1, 0.05, 0.01])
    bl = compute_beeline_metrics(y_true, y_score)
    assert abs(bl.auroc - 1.0) < 1e-12
    assert abs(bl.aupr - 1.0) < 1e-12
    assert abs(bl.early_precision - 1.0) < 1e-12
    assert abs(bl.early_precision_ratio - 4.0) < 1e-12

    # Perfect KGC ranking -> MRR=1, Hits@1=1, DirAcc=1
    score = np.full((5, 5), 0.1)
    score[0, 1] = 0.9
    score[2, 3] = 0.95
    np.fill_diagonal(score, -1e9)
    kgc = compute_beeline_kgc_metrics(
        test_edges=[(0, 1), (2, 3)],
        all_true_edges={(0, 1), (2, 3)},
        score_matrix=score,
        node_in_degrees=np.array([0, 1, 0, 1, 0]),
    )
    assert abs(kgc.mrr_filtered - 1.0) < 1e-12
    assert abs(kgc.hits_at_1 - 1.0) < 1e-12
    assert abs(kgc.directionality_flip_acc - 1.0) < 1e-12


def test_streamline_3ch_plucker_mpemba_beats_1ch_phase_only():
    reports = run_beeline_bifurcation_trajectory_benchmark(n_steps=81, t_bif_true=0.50, seed=42)
    r1 = reports["1ch_phase_only"]
    r3 = reports["3ch_plucker_mpemba"]
    r6 = reports["6ch_dual_schubert_mpemba"]

    # 3-channel and 6-channel Dual-Schubert + Strong Mpemba dramatically outperform 1-channel
    assert r3.kendall_tau > 0.90 and r3.kendall_tau > r1.kendall_tau + 0.30
    assert r3.spearman_rho > 0.98 and r3.spearman_rho > r1.spearman_rho + 0.15
    # Channel B Bohm curvature locates bifurcation >10x more accurately than 1-channel phase minimum
    assert r3.bifurcation_time_error < 0.03
    assert r3.bifurcation_time_error < 0.2 * r1.bifurcation_time_error
    assert r3.saddle_min_speed > r1.saddle_min_speed

    # 6-channel Dual-Schubert preserves ordering & bifurcation accuracy with sqrt(2) dual-sector norm
    assert r6.kendall_tau > 0.90
    assert r6.bifurcation_time_error < 0.03
    assert r6.saddle_min_speed > 1.3 * r3.saddle_min_speed


#@mark("slow")
def test_dream4_causalbench_beeline_and_beeline_kgc_qci_graphrag():
    d4 = extract_open_access_dream_datasets("DREAM4", DREAM4_DIR)
    cb_list, bl_list = evaluate_dream4_causalbench_and_beeline(d4)
    assert float(np.mean([c.mean_wasserstein_1 for c in cb_list])) > 0.25
    assert float(np.mean([c.interventional_f1 for c in cb_list])) > 0.40
    assert float(np.mean([b.early_precision_ratio for b in bl_list])) > 18.0
    assert float(np.mean([b.aupr_ratio for b in bl_list])) > 18.0

    kgc = run_beeline_kgc_benchmark_on_dream4(d4, test_frac=0.20, seed=42)
    qci_g = kgc["QCI-GraphRAG"]
    bnd_g = kgc["QCI-GraphRAG-Bundle"]
    mlg_g = kgc["QCI-Bundle-MLGRU"]
    qci_e = kgc["QCI-GraphRAG+Expr"]
    bnd_e = kgc["QCI-GraphRAG-Bundle+Expr"]
    mlg_e = kgc["QCI-Bundle-MLGRU+Expr"]
    cos = kgc["Cosine-RAG"]
    dm = kgc["DistMult"]
    ppr = kgc["PPR"]

    # Graph-only QCI-GraphRAG and QCI-Bundle-MLGRU strictly beat Cosine-RAG, DistMult, and PPR
    for base in (cos, dm, ppr):
        assert qci_g.mrr_filtered > base.mrr_filtered
        assert qci_g.hits_at_1 > base.hits_at_1
        assert qci_g.hits_at_3 > base.hits_at_3
        assert qci_g.hits_at_10 > base.hits_at_10
        assert qci_g.directionality_flip_acc > base.directionality_flip_acc
        assert mlg_g.mrr_filtered > base.mrr_filtered
        assert mlg_g.hits_at_10 > base.hits_at_10
        assert mlg_g.directionality_flip_acc > base.directionality_flip_acc

    # Bundle improves aggregate and top-k ranking; Hits@1 may vary by a couple
    # of triples across BLAS/LAPACK implementations because its cutoff is discrete.
    assert bnd_g.mrr_filtered > qci_g.mrr_filtered
    assert bnd_g.hits_at_1 >= qci_g.hits_at_1 - 0.01
    assert bnd_g.hits_at_3 > qci_g.hits_at_3
    assert bnd_g.hits_at_10 > qci_g.hits_at_10 + 0.03
    assert bnd_g.mrr_low_degree > qci_g.mrr_low_degree

    # Verify exact tautological bundle incidence (Pi_Z v = v) & bounded chordal metric (d^2 <= k)
    rng = np.random.default_rng(7)
    adj_small = (rng.random((20, 20)) < 0.15).astype(np.float64)
    np.fill_diagonal(adj_small, 0.0)
    br = TautologicalBundleKgcRanker(embed_dim=8, fiber_rank=2, sigma=1.0)
    _ = br.score_matrix(adj_small)
    assert br.last_max_incidence_err < 1e-12
    assert 0.0 <= br.last_max_chordal_sq <= 2.0 + 1e-9

    # Hybrid QCI-GraphRAG + QCI-OSID expression fiber achieves high MRR, Hits@10, and non-hub MRR
    assert qci_e.mrr_filtered > 0.40
    assert bnd_e.hits_at_10 > 0.67
    assert bnd_e.mrr_low_degree > 0.43
    assert mlg_e.mrr_filtered > 0.40
    assert mlg_e.mrr_low_degree > 0.43

    # Verify MlgruTautologicalBundleKgcRanker incidence, chordal bound, and ternary sparsity
    mbr = MlgruTautologicalBundleKgcRanker(embed_dim=8, fiber_rank=2, sigma=1.0)
    _ = mbr.score_matrix(adj_small)
    assert mbr.last_max_incidence_err < 1e-12
    assert 0.0 <= mbr.last_max_chordal_sq <= 2.0 + 1e-9
    assert 0.0 < mbr.last_ternary_sparsity < 1.0
    assert qci_e.directionality_flip_acc > 0.90
