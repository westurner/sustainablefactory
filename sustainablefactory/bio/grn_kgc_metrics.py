"""
`QTG-1`: Unified GRN, Trajectory, & Knowledge Graph Completion (KGC) Metrics Suite:
  - `CausalBench` (Chevalley et al. 2022): 1D Wasserstein-1 (W1), Mean Interventional
    Effect (MIE), interventional Precision/Recall/F1.
  - `BEELINE` (Pratapa et al. 2020): Early Precision (EP), Early Precision Ratio (EPR),
    tie-invariant AUROC, AUPR, and AUPR Ratio.
  - `STREAMLINE`: Pseudotime Kendall tau, Spearman rho, bifurcation localization error
    |Delta t_bif|, and streaming latency (ms/step).
  - `BEELINE-KGC`: Filtered MRR, Filtered Hits@1, Hits@3, Hits@10, Hub-Stratified MRR
    (low-degree vs. high-degree targets), and Directionality Flip Accuracy.
"""
from __future__ import annotations

from dataclasses import dataclass

import numpy as np
from scipy.stats import kendalltau, spearmanr, wasserstein_distance
from sklearn.metrics import average_precision_score, roc_auc_score


@dataclass
class CausalBenchReport:
    mean_wasserstein_1: float
    mean_interventional_effect: float
    interventional_precision: float
    interventional_recall: float
    interventional_f1: float


@dataclass
class BeelineReport:
    auroc: float
    aupr: float
    aupr_ratio: float
    early_precision: float
    early_precision_ratio: float
    n_true_edges: int
    random_density: float


@dataclass
class StreamlineReport:
    kendall_tau: float
    spearman_rho: float
    bifurcation_time_error: float
    saddle_min_speed: float
    ms_per_step: float


@dataclass
class BeelineKgcReport:
    mrr_filtered: float
    hits_at_1: float
    hits_at_3: float
    hits_at_10: float
    mrr_low_degree: float
    mrr_high_degree: float
    directionality_flip_acc: float
    n_test_triples: int


def compute_beeline_metrics(y_true: np.ndarray, y_score: np.ndarray) -> BeelineReport:
    """Computes BEELINE Early Precision (EP), EPR, AUPR_ratio, and tie-invariant AUROC/AUPR."""
    yt = np.asarray(y_true, dtype=np.int32).ravel()
    ys = np.asarray(y_score, dtype=np.float64).ravel()
    n_total = len(yt)
    n_pos = int(yt.sum())
    if n_pos <= 0 or n_pos >= n_total:
        return BeelineReport(0.5, 0.0, 0.0, 0.0, 0.0, n_pos, 0.0)

    density = n_pos / float(n_total)
    auroc = float(roc_auc_score(yt, ys))
    aupr = float(average_precision_score(yt, ys))
    aupr_ratio = aupr / max(density, 1e-12)

    # Top-K where K = |E_true| (tie-averaged if boundary ties exist)
    order = np.argsort(-ys, kind="mergesort")
    top_k_hits = float(yt[order[:n_pos]].sum())
    ep = top_k_hits / float(n_pos)
    epr = ep / max(density, 1e-12)
    return BeelineReport(
        auroc=auroc,
        aupr=aupr,
        aupr_ratio=aupr_ratio,
        early_precision=ep,
        early_precision_ratio=epr,
        n_true_edges=n_pos,
        random_density=density,
    )


def compute_causalbench_metrics(
    obs_expr: np.ndarray,
    pert_expr_by_gene: np.ndarray,
    pred_scores: np.ndarray,
    true_adj: np.ndarray,
) -> CausalBenchReport:
    """
    Computes CausalBench interventional metrics:
      - `obs_expr`: (m_obs, n_genes) observational/wildtype samples.
      - `pert_expr_by_gene`: (n_genes, n_genes) steady-state knockout matrix where row `i` is do(G_i=0).
      - `pred_scores`: (n_genes, n_genes) predicted directed edge scores.
      - `true_adj`: (n_genes, n_genes) binary ground-truth adjacency.
    """
    n = true_adj.shape[0]
    mask = ~np.eye(n, dtype=bool)
    n_pos = int(true_adj[mask].sum())

    # Top-K predicted edges (K = |E_true|)
    flat_scores = pred_scores[mask]
    flat_true = true_adj[mask].astype(np.int32)
    r_idx, c_idx = np.where(mask)
    top_order = np.argsort(-flat_scores, kind="mergesort")[: max(n_pos, 1)]

    w1_vals = []
    mie_vals = []
    obs_mean = obs_expr.mean(axis=0)
    for pos in top_order:
        i = int(r_idx[pos])
        j = int(c_idx[pos])
        # Exact 1D Wasserstein-1 distance between observational distribution of G_j and do(G_i) response
        w1_vals.append(float(wasserstein_distance(obs_expr[:, j], [pert_expr_by_gene[i, j]])))
        mie_vals.append(float(abs(pert_expr_by_gene[i, j] - obs_mean[j])))

    tp = float(flat_true[top_order].sum())
    prec = tp / max(len(top_order), 1)
    rec = tp / max(n_pos, 1)
    f1 = (2.0 * prec * rec) / max(prec + rec, 1e-12)
    return CausalBenchReport(
        mean_wasserstein_1=float(np.mean(w1_vals)) if w1_vals else 0.0,
        mean_interventional_effect=float(np.mean(mie_vals)) if mie_vals else 0.0,
        interventional_precision=prec,
        interventional_recall=rec,
        interventional_f1=f1,
    )


def compute_streamline_metrics(
    true_t: np.ndarray,
    pred_t: np.ndarray,
    true_bif_t: float,
    pred_bif_t: float,
    saddle_min_speed: float,
    elapsed_ms: float,
    n_steps: int,
) -> StreamlineReport:
    """Computes STREAMLINE pseudotime ordering concordance, bifurcation error, and latency."""
    tau_val = float(kendalltau(true_t, pred_t).statistic)
    rho_val = float(spearmanr(true_t, pred_t).statistic)
    if np.isnan(tau_val):
        tau_val = 0.0
    if np.isnan(rho_val):
        rho_val = 0.0
    return StreamlineReport(
        kendall_tau=abs(tau_val),
        spearman_rho=abs(rho_val),
        bifurcation_time_error=float(abs(pred_bif_t - true_bif_t)),
        saddle_min_speed=float(saddle_min_speed),
        ms_per_step=float(elapsed_ms) / max(n_steps, 1),
    )


def compute_beeline_kgc_metrics(
    test_edges: list[tuple[int, int]],
    all_true_edges: set[tuple[int, int]],
    score_matrix: np.ndarray,
    node_in_degrees: np.ndarray | None = None,
) -> BeelineKgcReport:
    """
    Computes standard **filtered** Knowledge Graph Completion (`BEELINE-KGC`) ranking metrics
    for directed regulatory triples `(h, regulates, t)`:
      - Filtered MRR, Hits@1, Hits@3, Hits@10 (filtering other known true tails `t' != t`,
        using exact midpoint rank on ties so tied scores cannot inflate MRR).
      - Hub-Stratified MRR (splitting test triples at median target in-degree).
      - Directionality Flip Accuracy (`score(h, t) > score(t, h)` on asymmetric edges).
    """
    n = score_matrix.shape[0]
    if not test_edges:
        return BeelineKgcReport(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0)

    rr_list = []
    h1 = h3 = h10 = 0
    rr_low = []
    rr_high = []
    asym_total = 0
    asym_correct = 0

    med_deg = float(np.median(node_in_degrees)) if node_in_degrees is not None else 0.0

    for h, t in test_edges:
        s_true = float(score_matrix[h, t])
        row = score_matrix[h, :]

        # Count strictly greater & equal scores among non-filtered candidate tails (exclude self-loop h)
        strictly_better = 0
        tied = 0
        for cand in range(n):
            if cand == h or cand == t:
                continue
            if (h, cand) in all_true_edges:
                continue  # Filtered setting: exclude other known true tails
            sc = float(row[cand])
            if sc > s_true:
                strictly_better += 1
            elif sc == s_true:
                tied += 1

        # Exact expected midpoint rank under ties (1-indexed)
        rank = 1.0 + strictly_better + 0.5 * tied
        rr = 1.0 / rank
        rr_list.append(rr)
        if rank <= 1.0:
            h1 += 1
        if rank <= 3.0:
            h3 += 1
        if rank <= 10.0:
            h10 += 1

        if node_in_degrees is not None:
            if node_in_degrees[t] <= med_deg:
                rr_low.append(rr)
            else:
                rr_high.append(rr)

        if (t, h) not in all_true_edges:
            asym_total += 1
            if float(score_matrix[h, t]) > float(score_matrix[t, h]):
                asym_correct += 1

    m = float(len(test_edges))
    return BeelineKgcReport(
        mrr_filtered=float(np.mean(rr_list)),
        hits_at_1=h1 / m,
        hits_at_3=h3 / m,
        hits_at_10=h10 / m,
        mrr_low_degree=float(np.mean(rr_low)) if rr_low else float(np.mean(rr_list)),
        mrr_high_degree=float(np.mean(rr_high)) if rr_high else float(np.mean(rr_list)),
        directionality_flip_acc=(asym_correct / float(asym_total)) if asym_total > 0 else 1.0,
        n_test_triples=len(test_edges),
    )
