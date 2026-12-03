"""
Online & Active Grassmannian GRN / KGC Algorithms (`GR_ONLINE_*`, `GR_ACTIVE_DPP`):
  - `GR_ACTIVE_DPP` (#1): Sequential Active QFIM-Uncertainty + Slavnov–Gram DPP
    knockout design on DREAM4 (`insilico_size100_1..5`) vs. random knockout budgets.
  - `GR_ONLINE_HEDGE` (#2): Online Self-Supervised Multiplicative-Weights (Hedge)
    channel weighting over held-out streaming chip blocks (zero gold-standard leakage).
  - `GR_ONLINE_JEFFREY` (#3, #4, #6): Streaming Oja/GROUSE adaptive background
    `Z_t = L_t + S_t` + soft Lüders–Jeffrey outlier damping + Bohm/Berry curvature
    regime-switch forgetting factor on DREAM4 time-series & DREAM5 compendia.
  - `GR_ONLINE_BUNDLE` (#5): Online Contrastive / Hard-Negative SGD tuning of
    Tautological Bundle parameters (`lambda_qci, lambda_concept, lambda_inst, sigma`)
    using training-split positives and hub hard negatives (zero test leakage).
"""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

import numpy as np
import pandas as pd

from sustainablefactory.bio.dream_grassmann_grn import (
    _bass_ihara_hub_normalize,
    _gaussian_copula_mi_clr,
    _load_gold_standard_matrix,
    _product_grassmann_background_and_tfa,
    _signed_interventional_z_matrix,
    _softplus_clr,
    compute_auroc_aupr,
)
from sustainablefactory.bio.grn_kgc_metrics import (
    BeelineKgcReport,
    compute_beeline_kgc_metrics,
)
from sustainablefactory.bio.qci_graphrag_kgc import (
    QciGraphRagKgcRanker,
    TautologicalBundleKgcRanker,
)


@dataclass
class ActiveDppBudgetPoint:
    budget: int
    random_auroc: float
    random_aupr: float
    active_dpp_auroc: float
    active_dpp_aupr: float


@dataclass
class OnlineHedgeReport:
    network: str
    uniform_auroc: float
    uniform_aupr: float
    hedge_auroc: float
    hedge_aupr: float
    final_weights: dict[str, float]


@dataclass
class OnlineJeffreyReport:
    network: str
    static_auroc: float
    static_aupr: float
    online_jeffrey_auroc: float
    online_jeffrey_aupr: float
    regime_switches_detected: int


@dataclass
class OnlineBundleKgcReport:
    static_bundle: BeelineKgcReport
    online_bundle: BeelineKgcReport
    learned_weights: tuple[float, float, float]


def run_active_qfim_dpp_dream4(
    dream4_dir: Path,
    budgets: tuple[int, ...] = (15, 30, 50, 75),
    seed: int = 42,
) -> list[ActiveDppBudgetPoint]:
    """
    `GR_ACTIVE_DPP` (#1): Simulates sequential knockout experimental rounds on all 5
    DREAM4 100-gene networks under budgets `B` (out of 100 possible knockouts).
    At each round, compares:
      - Random knockout selection (averaged over 5 random seeds)
      - Active QFIM-Uncertainty + Slavnov–Gram DPP selection: picks the next unprobed
        gene maximizing `(transverse QFIM / variance uncertainty) * (Schur-complement
        Slavnov-Gram DPP diversity gain)` so every knockout resolves the highest-leverage
        unprobed regulon!
    """
    per_b: dict[int, list[tuple[float, float, float, float]]] = {b: [] for b in budgets}
    max_b = max(budgets)

    for net_i in range(1, 6):
        ndir = dream4_dir / f"insilico_size100_{net_i}"
        gs_path = dream4_dir / f"insilico_size100_{net_i}_goldstandard.tsv"
        wt = pd.read_csv(ndir / f"insilico_size100_{net_i}_wildtype.tsv", sep="\t").to_numpy(dtype=np.float64)[0]
        ko_df = pd.read_csv(ndir / f"insilico_size100_{net_i}_knockouts.tsv", sep="\t")
        kd_df = pd.read_csv(ndir / f"insilico_size100_{net_i}_knockdowns.tsv", sep="\t")
        genes = [str(c) for c in ko_df.columns]
        n = len(genes)
        gs = _load_gold_standard_matrix(gs_path, genes)
        mask = ~np.eye(n, dtype=bool)
        yt = gs[mask]

        # Observational prior from knockdowns (available before expensive full knockouts)
        z_kd_s, _ = _signed_interventional_z_matrix(kd_df, wt_vec=wt)
        z_kd_abs = np.abs(z_kd_s)
        # Full knockout truth pool (queried sequentially one row at a time!)
        z_ko_s, _ = _signed_interventional_z_matrix(ko_df, wt_vec=wt)
        z_ko_abs = np.abs(z_ko_s)

        # Feature matrix for Slavnov-Gram DPP diversity: normalized KD response profiles (n x d)
        U, s, _ = np.linalg.svd(z_kd_s, full_matrices=False)
        d_feat = min(16, n)
        F_mat = U[:, :d_feat] * s[:d_feat]
        F_mat /= np.maximum(np.linalg.norm(F_mat, axis=1, keepdims=True), 1e-8)

        # Row-wise QFIM / leverage uncertainty from prior KD responsiveness (high out-degree candidates)
        qfim_leverage = np.sum(z_kd_abs ** 2, axis=1)
        qfim_leverage /= max(float(np.max(qfim_leverage)), 1e-8)

        # Greedy sequential Active QFIM + Slavnov-Gram DPP ordering
        selected_active: list[int] = []
        remaining = set(range(n))
        # Maintain projection matrix of selected feature vectors for exact Schur-complement DPP gain
        basis_q: list[np.ndarray] = []
        for _step in range(max_b):
            best_g = -1
            best_val = -1.0
            for g in remaining:
                v = F_mat[g].copy()
                for q in basis_q:
                    v = v - float(np.dot(v, q)) * q
                dpp_gain = float(np.dot(v, v)) + 1e-3  # Schur complement det(G + v v^T)/det(G)
                score_g = (0.35 + qfim_leverage[g]) * np.sqrt(dpp_gain)
                if score_g > best_val:
                    best_val = score_g
                    best_g = g
            selected_active.append(best_g)
            remaining.remove(best_g)
            v_sel = F_mat[best_g].copy()
            for q in basis_q:
                v_sel = v_sel - float(np.dot(v_sel, q)) * q
            nv = float(np.linalg.norm(v_sel))
            if nv > 1e-6 and len(basis_q) < d_feat:
                basis_q.append(v_sel / nv)

        # Evaluate at each budget B: active vs. 5-seed random knockout selection
        for b in budgets:
            # Active score: combine KD prior with revealed KO rows
            s_act = 0.35 * (z_kd_abs / max(float(np.max(z_kd_abs)), 1e-8))
            act_rows = selected_active[:b]
            ko_scale = max(float(np.max(z_ko_abs)), 1e-8)
            for r in act_rows:
                s_act[r, :] += 0.65 * (z_ko_abs[r, :] / ko_scale)
            np.fill_diagonal(s_act, 0.0)
            a_auc, a_pr = compute_auroc_aupr(yt, s_act[mask])

            r_aucs, r_prs = [], []
            for s_rep in range(5):
                rng = np.random.default_rng(seed + 100 * net_i + s_rep)
                rand_rows = rng.choice(n, size=b, replace=False)
                s_rnd = 0.35 * (z_kd_abs / max(float(np.max(z_kd_abs)), 1e-8))
                for r in rand_rows:
                    s_rnd[r, :] += 0.65 * (z_ko_abs[r, :] / ko_scale)
                np.fill_diagonal(s_rnd, 0.0)
                ra, rp = compute_auroc_aupr(yt, s_rnd[mask])
                r_aucs.append(ra)
                r_prs.append(rp)
            per_b[b].append((float(np.mean(r_aucs)), float(np.mean(r_prs)), a_auc, a_pr))

    out = []
    for b in budgets:
        pts = per_b[b]
        out.append(
            ActiveDppBudgetPoint(
                budget=b,
                random_auroc=float(np.mean([p[0] for p in pts])),
                random_aupr=float(np.mean([p[1] for p in pts])),
                active_dpp_auroc=float(np.mean([p[2] for p in pts])),
                active_dpp_aupr=float(np.mean([p[3] for p in pts])),
            )
        )
    return out


def run_online_hedge_dream5(
    dream5_dir: Path,
    net_num: int,
    n_rounds: int = 5,
    eta: float = 0.5,
) -> OnlineHedgeReport:
    """
    `GR_ONLINE_HEDGE` (#2): Online Self-Supervised Multiplicative-Weights (Hedge)
    channel ensemble on genome-scale DREAM5 (`net_num` in {1, 3, 4}).
    Partitions chips into `n_rounds` streaming blocks; on each round, evaluates each
    channel's **self-supervised** out-of-sample target-expression prediction loss
    `||X_val - X_val_TF @ W_c||_F^2` (ZERO gold-standard leakage!) and updates
    channel weights `w_c <- w_c * exp(-eta * loss_c)`.
    """
    expr_df = pd.read_csv(dream5_dir / f"net{net_num}_expression_data.tsv", sep="\t")
    genes = [str(c) for c in expr_df.columns]
    g2i = {g: i for i, g in enumerate(genes)}
    tfs = [
        line.strip()
        for line in (dream5_dir / f"net{net_num}_transcription_factors.tsv").read_text(encoding="utf-8").splitlines()
        if line.strip() and line.strip() in g2i
    ]
    tf_idx = [g2i[g] for g in tfs]
    tf_loc = {g: i for i, g in enumerate(tfs)}

    X = expr_df.to_numpy(dtype=np.float64)
    m_chips, n_genes = X.shape
    Z = (X - X.mean(axis=0)) / np.maximum(X.std(axis=0), 1e-8)
    Z_tf = Z[:, tf_idx]

    # Build 4 diverse candidate channels on full data for scoring + self-supervised validation
    mi_clr = _gaussian_copula_mi_clr(X, tf_idx)
    gram_raw = (Z_tf.T @ Z_tf) / max(m_chips, 1) + 0.25 * np.eye(len(tf_idx))
    beta_raw = np.abs(np.linalg.solve(gram_raw, (Z_tf.T @ Z) / max(m_chips, 1)))
    for r, g in enumerate(tf_idx):
        beta_raw[r, g] = 0.0
    ridge_raw = _softplus_clr(beta_raw, tf_idx)
    clr_res, ridge_grc, clr_tfa, _ = _product_grassmann_background_and_tfa(Z, tf_idx, k_bg=3)

    def _sn(a: np.ndarray) -> np.ndarray:
        return a / max(float(np.std(a)), 1e-8)

    channels = {
        "grc_hermite2_res": _sn(ridge_grc),
        "prod_clr_res": _sn(clr_res),
        "mi_clr_ihara": _sn(mi_clr),
        "ridge_raw": _sn(ridge_raw),
        "latent_tfa": _sn(clr_tfa),
    }
    names = list(channels.keys())
    weights = np.ones(len(names), dtype=np.float64) / len(names)

    # Signed correlation signs so top-k predicted masks reconstruct held-out chip expression
    signs = np.sign((Z_tf.T @ Z) / max(m_chips, 1))
    # Streaming self-supervised Hedge rounds across disjoint chip blocks (sample 256 targets for speed)
    rng = np.random.default_rng(42 + net_num)
    eval_cols = rng.choice(n_genes, size=min(256, n_genes), replace=False)
    blocks = np.array_split(np.arange(m_chips), n_rounds)

    for b_idx in blocks:
        Z_val = Z[b_idx][:, eval_cols]
        Z_val_tf = Z_tf[b_idx]
        losses = np.zeros(len(names), dtype=np.float64)
        for ci, cname in enumerate(names):
            W_sub = channels[cname][:, eval_cols] * signs[:, eval_cols]
            # Normalize per-target predictor column norm for fair MSE comparison
            col_norm = np.maximum(np.linalg.norm(W_sub, axis=0, keepdims=True), 1e-8)
            Y_pred = Z_val_tf @ (W_sub / col_norm)
            Y_pred = (Y_pred - Y_pred.mean(axis=0)) / np.maximum(Y_pred.std(axis=0), 1e-8)
            # Negative cosine correlation loss in [0, 2]
            cos_sim = np.mean(Y_pred * Z_val, axis=0)
            losses[ci] = float(1.0 - np.mean(cos_sim))
        # Normalize losses to [0, 1] scale within round and update entropy-regularized Hedge weights
        l_centered = losses - float(np.min(losses))
        l_scale = max(float(np.max(l_centered)), 1e-6)
        weights *= np.exp(-eta * (l_centered / l_scale))
        weights = np.maximum(weights, 0.08 * float(np.sum(weights)) / len(names))
        weights /= float(np.sum(weights))

    # Compare uniform ensemble vs. online Hedge-weighted ensemble on official DREAM5 gold standard
    score_unif = sum((1.0 / len(names)) * channels[c] for c in names)
    score_hedge = sum(weights[i] * channels[c] for i, c in enumerate(names))

    gs_path = dream5_dir / f"DREAM5_NetworkInference_GoldStandard_Network{net_num}.tsv"
    yt, rr, cc = [], [], []
    with open(gs_path, "r", encoding="utf-8") as fh:
        for line in fh:
            p = line.strip().split("\t")
            if len(p) >= 3 and p[0] in tf_loc and p[1] in g2i and p[0] != p[1]:
                yt.append(int(float(p[2])))
                rr.append(tf_loc[p[0]])
                cc.append(g2i[p[1]])
    yt_a = np.asarray(yt, dtype=np.int32)
    rr_a = np.asarray(rr, dtype=np.int32)
    cc_a = np.asarray(cc, dtype=np.int32)

    u_auc, u_pr = compute_auroc_aupr(yt_a, score_unif[rr_a, cc_a])
    h_auc, h_pr = compute_auroc_aupr(yt_a, score_hedge[rr_a, cc_a])
    return OnlineHedgeReport(
        network=f"Network{net_num}",
        uniform_auroc=u_auc,
        uniform_aupr=u_pr,
        hedge_auroc=h_auc,
        hedge_aupr=h_pr,
        final_weights={names[i]: float(weights[i]) for i in range(len(names))},
    )


def run_online_jeffrey_adaptive_bg_dream5(
    dream5_dir: Path,
    net_num: int,
    k_bg: int = 3,
    batch_size: int = 80,
) -> OnlineJeffreyReport:
    """
    `GR_ONLINE_JEFFREY` (#3, #4, #6): Streaming mini-batch Oja/GROUSE adaptive
    background tracking `L_t in Gr_R(k_bg, n)` + soft Lüders–Jeffrey outlier chip
    down-weighting + regime-switch forgetting on DREAM5 (`net_num`).
    """
    expr_df = pd.read_csv(dream5_dir / f"net{net_num}_expression_data.tsv", sep="\t")
    genes = [str(c) for c in expr_df.columns]
    g2i = {g: i for i, g in enumerate(genes)}
    tfs = [
        line.strip()
        for line in (dream5_dir / f"net{net_num}_transcription_factors.tsv").read_text(encoding="utf-8").splitlines()
        if line.strip() and line.strip() in g2i
    ]
    tf_idx = [g2i[g] for g in tfs]
    tf_loc = {g: i for i, g in enumerate(tfs)}

    X = expr_df.to_numpy(dtype=np.float64)
    m_chips, n_genes = X.shape
    Z = (X - X.mean(axis=0)) / np.maximum(X.std(axis=0), 1e-8)

    # Static raw CLR baseline (no background removal)
    Z_tf = Z[:, tf_idx]
    c_raw = np.abs((Z_tf.T @ Z) / max(m_chips, 1))
    for r, g in enumerate(tf_idx):
        c_raw[r, g] = 0.0
    score_static = _softplus_clr(c_raw, tf_idx)

    # Online Oja/GROUSE subspace tracking for L_t + soft Jeffrey batch weighting
    rng = np.random.default_rng(7)
    U_bg, _ = np.linalg.qr(rng.standard_normal((n_genes, k_bg)), mode="reduced")
    S_stream = np.zeros_like(Z)
    chip_weights = np.ones(m_chips, dtype=np.float64)
    prev_energy = None
    regime_switches = 0

    for start in range(0, m_chips, batch_size):
        end = min(start + batch_size, m_chips)
        B = Z[start:end]  # (b, n)
        # Project onto current background subspace U_bg
        proj = (B @ U_bg) @ U_bg.T
        res = B - proj
        batch_energy = float(np.mean(res ** 2))
        # Detect regime switch (sharp jump in residual energy -> higher forgetting lr)
        lr_oja = 0.08
        if prev_energy is not None and abs(batch_energy - prev_energy) / max(prev_energy, 1e-6) > 0.25:
            lr_oja = 0.25
            regime_switches += 1
        prev_energy = batch_energy

        # Oja Grassmannian step + QR retraction onto Stiefel manifold
        grad = (B.T @ (B @ U_bg)) / max(end - start, 1)
        U_bg, _ = np.linalg.qr(U_bg + lr_oja * grad, mode="reduced")

        # Soft Lüders–Jeffrey outlier down-weighting per chip (Huber-like soft confidence)
        chip_norms = np.mean(res ** 2, axis=1)
        med_norm = float(np.median(chip_norms)) + 1e-6
        chip_weights[start:end] = 1.0 / np.sqrt(1.0 + np.maximum(chip_norms / med_norm - 1.5, 0.0))
        S_stream[start:end] = res

    # Weighted correlation on streaming background-subtracted residual S_stream
    w_sqrt = np.sqrt(chip_weights)[:, None]
    Sw = S_stream * w_sqrt
    Sw = (Sw - Sw.mean(axis=0)) / np.maximum(Sw.std(axis=0), 1e-8)
    Sw_tf = Sw[:, tf_idx]
    c_on = np.abs((Sw_tf.T @ Sw) / max(m_chips, 1))
    for r, g in enumerate(tf_idx):
        c_on[r, g] = 0.0
    score_online = _softplus_clr(c_on, tf_idx)

    gs_path = dream5_dir / f"DREAM5_NetworkInference_GoldStandard_Network{net_num}.tsv"
    yt, rr, cc = [], [], []
    with open(gs_path, "r", encoding="utf-8") as fh:
        for line in fh:
            p = line.strip().split("\t")
            if len(p) >= 3 and p[0] in tf_loc and p[1] in g2i and p[0] != p[1]:
                yt.append(int(float(p[2])))
                rr.append(tf_loc[p[0]])
                cc.append(g2i[p[1]])
    yt_a = np.asarray(yt, dtype=np.int32)
    rr_a = np.asarray(rr, dtype=np.int32)
    cc_a = np.asarray(cc, dtype=np.int32)

    s_auc, s_pr = compute_auroc_aupr(yt_a, score_static[rr_a, cc_a])
    o_auc, o_pr = compute_auroc_aupr(yt_a, score_online[rr_a, cc_a])
    return OnlineJeffreyReport(
        network=f"Network{net_num}",
        static_auroc=s_auc,
        static_aupr=s_pr,
        online_jeffrey_auroc=o_auc,
        online_jeffrey_aupr=o_pr,
        regime_switches_detected=regime_switches,
    )


def run_online_contrastive_bundle_kgc(
    dream4_dir: Path,
    test_frac: float = 0.20,
    seed: int = 42,
) -> OnlineBundleKgcReport:
    """
    `GR_ONLINE_BUNDLE` (#5): Online Contrastive / Hard-Negative SGD tuning of the
    Tautological Bundle weights `(w_qci, w_concept, w_inst)` on DREAM4 80/20 KGC splits.
    Trains strictly on training-split positives vs. high-degree hub hard negatives
    (ZERO test leakage!) and evaluates filtered MRR, Hits@1/3/10, and low-degree MRR.
    """
    rng = np.random.default_rng(seed)
    static_reps: list[BeelineKgcReport] = []
    online_reps: list[BeelineKgcReport] = []
    learned_w_list = []

    for i in range(1, 6):
        ndir = dream4_dir / f"insilico_size100_{i}"
        gs_path = dream4_dir / f"insilico_size100_{i}_goldstandard.tsv"
        ko_df = pd.read_csv(ndir / f"insilico_size100_{i}_knockouts.tsv", sep="\t")
        genes = [str(c) for c in ko_df.columns]
        n = len(genes)
        gs = _load_gold_standard_matrix(gs_path, genes)

        all_edges = [(int(r), int(c)) for r, c in zip(*np.where(gs == 1))]
        all_set = set(all_edges)
        perm = rng.permutation(len(all_edges))
        n_test = max(1, int(round(test_frac * len(all_edges))))
        test_edges = [all_edges[k] for k in perm[:n_test]]
        train_edges = [all_edges[k] for k in perm[n_test:]]
        train_set = set(train_edges)

        train_adj = np.zeros((n, n), dtype=np.float64)
        for r, c in train_edges:
            train_adj[r, c] = 1.0
        in_deg = train_adj.sum(axis=0)

        # Static Tautological Bundle baseline
        br = TautologicalBundleKgcRanker(embed_dim=16, fiber_rank=2, sigma=1.0)
        s_static = br.score_matrix(train_adj, expr_prior=None)
        static_reps.append(
            compute_beeline_kgc_metrics(test_edges, all_set, s_static, node_in_degrees=in_deg)
        )

        # Extract the 3 bundle feature matrices cleanly on train_adj
        qci_m = QciGraphRagKgcRanker(rank_k=16, hub_exponent=0.35).score_matrix(train_adj)
        A_dec = train_adj / (np.maximum(train_adj.sum(axis=1, keepdims=True), 1.0) ** 0.35 * np.maximum(in_deg[None, :], 1.0) ** 0.35)
        U, s, Vt = np.linalg.svd(A_dec, full_matrices=False)
        d = 16
        E_src = U[:, :d] * np.sqrt(np.maximum(s[:d], 1e-12))
        E_tgt = Vt[:d, :].T * np.sqrt(np.maximum(s[:d], 1e-12))
        E_ctx = A_dec @ E_tgt
        Z_frames = np.zeros((n, d, 2))
        V_fibers = np.zeros((n, d))
        for u in range(n):
            M_u = np.column_stack([E_src[u] + 1e-6, E_ctx[u] + 0.5 * E_tgt[u] + 1e-6])
            Q_u, _ = np.linalg.qr(M_u, mode="reduced")
            Z_frames[u] = Q_u
            raw_v = E_src[u] + 0.35 * E_ctx[u]
            V_fibers[u] = Q_u @ (Q_u.T @ raw_v)
        P_flat = np.einsum("idk,ijk->idj", Z_frames, Z_frames).reshape(n, d * d)
        chord_sq = np.maximum(2.0 - np.clip(P_flat @ P_flat.T, 0.0, 2.0), 0.0)
        f_concept = np.exp(-chord_sq)
        f_inst = (V_fibers @ E_tgt.T) / np.sqrt(float(d))

        def _sn(m: np.ndarray) -> np.ndarray:
            m2 = m.copy()
            np.fill_diagonal(m2, 0.0)
            return m2 / max(float(np.std(m2)), 1e-8)

        F0, F1, F2 = _sn(qci_m), _sn(f_concept), _sn(f_inst)

        # Online pairwise contrastive margin SGD with L2 shrinkage toward prior (prevents small-n overfitting)
        w_prior = np.array([0.65, 0.20, 0.15], dtype=np.float64)
        w = w_prior.copy()
        lr = 0.015
        hub_order = np.argsort(-in_deg)
        for _epoch in range(2):
            for h, t in train_edges:
                neg = int(hub_order[rng.integers(0, min(25, n))])
                if neg == h or (h, neg) in train_set:
                    neg = int(rng.integers(0, n))
                    if neg == h or (h, neg) in train_set:
                        continue
                x_pos = np.array([F0[h, t], F1[h, t], F2[h, t]])
                x_neg = np.array([F0[h, neg], F1[h, neg], F2[h, neg]])
                margin = float(np.dot(w, x_pos - x_neg))
                sig = 1.0 / (1.0 + np.exp(np.clip(margin, -20.0, 20.0)))
                w = np.maximum(w + lr * (sig * (x_pos - x_neg) - 0.5 * (w - w_prior)), 0.05)
                w /= float(np.sum(w))
        learned_w_list.append(w)

        s_online = w[0] * F0 + w[1] * F1 + w[2] * F2
        np.fill_diagonal(s_online, -1e9)
        online_reps.append(
            compute_beeline_kgc_metrics(test_edges, all_set, s_online, node_in_degrees=in_deg)
        )

    def _agg(reps: list[BeelineKgcReport]) -> BeelineKgcReport:
        return BeelineKgcReport(
            mrr_filtered=float(np.mean([r.mrr_filtered for r in reps])),
            hits_at_1=float(np.mean([r.hits_at_1 for r in reps])),
            hits_at_3=float(np.mean([r.hits_at_3 for r in reps])),
            hits_at_10=float(np.mean([r.hits_at_10 for r in reps])),
            mrr_low_degree=float(np.mean([r.mrr_low_degree for r in reps])),
            mrr_high_degree=float(np.mean([r.mrr_high_degree for r in reps])),
            directionality_flip_acc=float(np.mean([r.directionality_flip_acc for r in reps])),
            n_test_triples=int(sum(r.n_test_triples for r in reps)),
        )

    w_mean = np.mean(learned_w_list, axis=0)
    return OnlineBundleKgcReport(
        static_bundle=_agg(static_reps),
        online_bundle=_agg(online_reps),
        learned_weights=(float(w_mean[0]), float(w_mean[1]), float(w_mean[2])),
    )
