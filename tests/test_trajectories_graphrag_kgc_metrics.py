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

from sustainablefactory.bio.dream_grassmann_grn import extract_open_access_dream_datasets
from sustainablefactory.bio.grn_kgc_metrics import (
    compute_beeline_kgc_metrics,
    compute_beeline_metrics,
)
from sustainablefactory.bio.qci_graphrag_kgc import run_beeline_kgc_benchmark_on_dream4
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

    # 3-channel + Strong Mpemba slow-mode projection dramatically outperforms 1-channel
    assert r3.kendall_tau > 0.90 and r3.kendall_tau > r1.kendall_tau + 0.30
    assert r3.spearman_rho > 0.98 and r3.spearman_rho > r1.spearman_rho + 0.15
    # Channel B Bohm curvature locates bifurcation >10x more accurately than 1-channel phase minimum
    assert r3.bifurcation_time_error < 0.03
    assert r3.bifurcation_time_error < 0.2 * r1.bifurcation_time_error
    assert r3.saddle_min_speed > r1.saddle_min_speed


def test_dream4_causalbench_beeline_and_beeline_kgc_qci_graphrag():
    d4 = extract_open_access_dream_datasets("DREAM4", DREAM4_DIR)
    cb_list, bl_list = evaluate_dream4_causalbench_and_beeline(d4)
    assert float(np.mean([c.mean_wasserstein_1 for c in cb_list])) > 0.25
    assert float(np.mean([c.interventional_f1 for c in cb_list])) > 0.40
    assert float(np.mean([b.early_precision_ratio for b in bl_list])) > 18.0
    assert float(np.mean([b.aupr_ratio for b in bl_list])) > 18.0

    kgc = run_beeline_kgc_benchmark_on_dream4(d4, test_frac=0.20, seed=42)
    qci_g = kgc["QCI-GraphRAG"]
    qci_e = kgc["QCI-GraphRAG+Expr"]
    cos = kgc["Cosine-RAG"]
    dm = kgc["DistMult"]
    ppr = kgc["PPR"]

    # Graph-only QCI-GraphRAG strictly beats Cosine-RAG, DistMult, and PPR on MRR, Hits@1/3/10, and DirAcc
    for base in (cos, dm, ppr):
        assert qci_g.mrr_filtered > base.mrr_filtered
        assert qci_g.hits_at_1 > base.hits_at_1
        assert qci_g.hits_at_3 > base.hits_at_3
        assert qci_g.hits_at_10 > base.hits_at_10
        assert qci_g.directionality_flip_acc > base.directionality_flip_acc

    # Hybrid QCI-GraphRAG + QCI-OSID expression fiber achieves high MRR, Hits@10, and non-hub MRR
    assert qci_e.mrr_filtered > 0.40
    assert qci_e.hits_at_1 > 0.30
    assert qci_e.hits_at_10 > 0.65
    assert qci_e.mrr_low_degree > 0.40
    assert qci_e.directionality_flip_acc > 0.90
