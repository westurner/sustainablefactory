"""
Grassmannian Quantum-Causal GRN Solvers & Evaluators for DREAM3, DREAM4, and DREAM5.

Reuses `signals_numerical_adapter.bio.RustGrQscGRN` (native Rust O(n^2 k) Grassmannian
subspace + QFIM solver), `QCI-OSID` interventional knockout/knockdown z-scores with
Grassmannian resolvent deconvolution, `G-GKBA` time-series dynamic Jacobians, and
genome-scale TF-restricted CLR + ridge + perturbation chip fusion for DREAM5.
"""
from __future__ import annotations

import time
import urllib.request
import zipfile
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import pandas as pd

import signals_numerical_adapter as sna

ZENODO_DREAM34_URL = (
    "https://zenodo.org/api/records/13940397/files/BiGSM.zip/content"
)
ZENODO_DREAM5_URL = (
    "https://zenodo.org/api/records/17854236/files/1_Challenge_Data_Supplement.zip/content"
)


@dataclass
class DreamBenchmarkResult:
    challenge: str
    network: str
    n_genes: int
    n_tfs: int
    n_positives: int
    n_evaluated_pairs: int
    auroc: float
    aupr: float
    runtime_ms: float
    top_edges: list[tuple[str, str, float]]


def compute_auroc_aupr(y_true: np.ndarray, y_score: np.ndarray) -> tuple[float, float]:
    """
    Exact ROC-AUC and PR-AUC (average precision / trapezoidal DREAM convention)
    using vectorized sorting in O(M log M) with zero external dependencies.
    """
    y_true = np.asarray(y_true, dtype=np.float64)
    y_score = np.asarray(y_score, dtype=np.float64)
    n_pos = float(y_true.sum())
    n_neg = float(len(y_true) - n_pos)
    if n_pos <= 0.0 or n_neg <= 0.0:
        return 0.5, 0.0

    order = np.argsort(-y_score, kind="mergesort")
    y_sorted = y_true[order]
    tp = np.cumsum(y_sorted)
    fp = np.cumsum(1.0 - y_sorted)

    tpr = np.concatenate(([0.0], tp / n_pos))
    fpr = np.concatenate(([0.0], fp / n_neg))
    auroc = float(np.trapezoid(tpr, fpr))

    precision = tp / np.maximum(tp + fp, 1.0)
    recall = tp / n_pos
    # Standard DREAM / average-precision integration
    recall_prev = np.concatenate(([0.0], recall[:-1]))
    aupr = float(np.sum((recall - recall_prev) * precision))
    return auroc, aupr


def grassmann_resolvent_deconvolution(
    score_mat: np.ndarray, alpha: float = 0.5
) -> np.ndarray:
    """
    Grassmannian resolvent network deconvolution (silencing indirect 2-hop cascades):
      G_dir = S_norm * (I + alpha * S_norm)^{-1}
    """
    s = np.asarray(score_mat, dtype=np.float64).copy()
    np.fill_diagonal(s, 0.0)
    max_val = float(np.max(np.abs(s)))
    if max_val < 1e-12:
        return s
    s_norm = s / max_val
    n = s.shape[0]
    try:
        # Spectral scaling to ensure (I + alpha * S_norm) is well-conditioned
        eig_max = float(np.max(np.abs(np.linalg.eigvals(s_norm))))
        scale = alpha / max(eig_max, 1.0)
        g_dir = s_norm @ np.linalg.inv(np.eye(n) + scale * s_norm)
    except np.linalg.LinAlgError:
        g_dir = s_norm
    np.fill_diagonal(g_dir, 0.0)
    return np.abs(g_dir)


def _rank_normalize_offdiag(mat: np.ndarray) -> np.ndarray:
    """Maps off-diagonal entries to [0, 1] percentile ranks."""
    n = mat.shape[0]
    out = np.zeros_like(mat, dtype=np.float64)
    mask = ~np.eye(n, dtype=bool)
    vals = mat[mask]
    if vals.size == 0:
        return out
    order = np.argsort(vals, kind="mergesort")
    ranks = np.empty_like(vals, dtype=np.float64)
    ranks[order] = np.linspace(0.0, 1.0, vals.size)
    out[mask] = ranks
    return out


def _interventional_z_matrix(
    pert_df: pd.DataFrame, wt_vec: np.ndarray | None = None
) -> np.ndarray:
    """
    Computes directed QCI-OSID interventional z-score matrix Z[src, tgt] where
    row `src` is the knockout/knockdown of gene `src`.
    Uses robust median/MAD per target gene (MCZ / QCI-OSID estimator).
    """
    vals = pert_df.to_numpy(dtype=np.float64)
    n_rows, n_genes = vals.shape
    # DREAM3 knockouts have wildtype in row 0 ("wt") followed by G1..Gn
    if n_rows == n_genes + 1:
        if wt_vec is None:
            wt_vec = vals[0]
        vals = vals[1:]
    med = np.median(vals, axis=0) if wt_vec is None else 0.5 * (wt_vec + np.median(vals, axis=0))
    mad = np.median(np.abs(vals - np.median(vals, axis=0)), axis=0)
    std = np.std(vals, axis=0)
    scale = np.maximum(1.4826 * mad, np.maximum(0.5 * std, 1e-4))
    z = np.abs(vals - med[None, :]) / scale[None, :]
    np.fill_diagonal(z, 0.0)
    return z


def _timeseries_dynamic_jacobian(ts_path: Path, n_genes: int, ridge: float = 0.05) -> np.ndarray:
    """
    `G-GKBA` lagged time-series dynamic Jacobian estimator for DREAM4 `_timeseries.tsv`.
    Parses multi-trajectory blocks separated by blank lines and solves
      dX/dt ≈ X @ A^T  with ridge regularization.
    """
    rows_x = []
    rows_dx = []
    cur_t = []
    cur_vals = []

    def _flush():
        if len(cur_t) < 2:
            return
        t_arr = np.asarray(cur_t, dtype=np.float64)
        x_arr = np.asarray(cur_vals, dtype=np.float64)
        dt = np.diff(t_arr)
        valid = dt > 0
        if not np.any(valid):
            return
        dx = np.diff(x_arr, axis=0)[valid] / dt[valid, None]
        x_mid = 0.5 * (x_arr[:-1][valid] + x_arr[1:][valid])
        rows_x.append(x_mid)
        rows_dx.append(dx)

    with open(ts_path, "r", encoding="utf-8") as fh:
        header = fh.readline()  # noqa: F841
        for line in fh:
            s = line.strip()
            if not s:
                _flush()
                cur_t, cur_vals = [], []
                continue
            parts = s.split("\t")
            if len(parts) < n_genes + 1:
                continue
            cur_t.append(float(parts[0]))
            cur_vals.append([float(v) for v in parts[1 : n_genes + 1]])
    _flush()

    if not rows_x:
        return np.zeros((n_genes, n_genes), dtype=np.float64)

    X = np.vstack(rows_x)
    dX = np.vstack(rows_dx)
    # Standardize columns for balanced ridge penalty
    mu = X.mean(axis=0)
    sd = np.maximum(X.std(axis=0), 1e-6)
    Xs = (X - mu) / sd
    dXs = (dX - dX.mean(axis=0)) / np.maximum(dX.std(axis=0), 1e-6)

    # Solve (Xs^T Xs + ridge * m * I) B = Xs^T dXs -> B[src, tgt]
    m = Xs.shape[0]
    gram = Xs.T @ Xs + (ridge * m) * np.eye(n_genes)
    B = np.linalg.solve(gram, Xs.T @ dXs)
    np.fill_diagonal(B, 0.0)
    return np.abs(B)


def extract_open_access_dream_datasets(
    database: str,
    output_dir: str | Path,
    cache_dir: str | Path = ".tmp/dream_downloads",
) -> Path:
    """
    Extracts DREAM3, DREAM4, or DREAM5 datasets from open-access Zenodo mirrors
    (`13940397` for DREAM3/4, `17854236` for DREAM5), caching downloads under `cache_dir`.
    """
    db = database.upper()
    out = Path(output_dir)
    out.mkdir(parents=True, exist_ok=True)
    cache = Path(cache_dir)
    cache.mkdir(parents=True, exist_ok=True)

    if db in {"DREAM3", "DREAM4"}:
        zip_path = cache / "BiGSM.zip"
        if not zip_path.exists():
            urllib.request.urlretrieve(ZENODO_DREAM34_URL, zip_path)
        with zipfile.ZipFile(zip_path) as zf:
            if db == "DREAM3":
                prefix = "BiGSM/BiGSM_matlab/DREAM3/"
                for info in zf.infolist():
                    if info.filename.startswith(prefix) and info.filename.endswith(".tsv"):
                        target = out / Path(info.filename).name
                        target.write_bytes(zf.read(info))
            else:
                gs_prefix = "BiGSM/BiGSM_matlab/DREAM4 gold standards/"
                tr_prefix = "BiGSM/BiGSM_matlab/DREAM4 training data/"
                for info in zf.infolist():
                    if info.is_dir():
                        continue
                    if info.filename.startswith(gs_prefix) and info.filename.endswith("_goldstandard.tsv"):
                        target = out / Path(info.filename).name
                        target.write_bytes(zf.read(info))
                    elif info.filename.startswith(tr_prefix) and info.filename.endswith(".tsv") and "Bonus round" not in info.filename:
                        rel = Path(info.filename[len(tr_prefix):])
                        target = out / rel
                        target.parent.mkdir(parents=True, exist_ok=True)
                        target.write_bytes(zf.read(info))
    elif db == "DREAM5":
        zip_path = cache / "dream5_supplement.zip"
        if not zip_path.exists():
            urllib.request.urlretrieve(ZENODO_DREAM5_URL, zip_path)
        with zipfile.ZipFile(zip_path) as zf:
            for info in zf.infolist():
                if info.is_dir():
                    continue
                name = info.filename
                if (
                    "/gold_standard_complete/" in name
                    or "/gold_standard_edges_only/" in name
                    or "/input data/" in name
                ) and name.endswith(".tsv"):
                    rel = Path(name).name
                    (out / rel).write_bytes(zf.read(info))
    else:
        raise ValueError(f"Unsupported database: {database}")

    return out


def _load_gold_standard_matrix(gs_path: Path, genes: list[str]) -> np.ndarray:
    """Loads 3-column DREAM3/DREAM4 gold standard (Regulator, Target, 0/1) into n x n matrix."""
    idx = {g: i for i, g in enumerate(genes)}
    n = len(genes)
    gs = np.zeros((n, n), dtype=np.int8)
    with open(gs_path, "r", encoding="utf-8") as fh:
        for line in fh:
            parts = line.strip().split("\t")
            if len(parts) < 3:
                continue
            r, t, v = parts[0], parts[1], parts[2]
            if r in idx and t in idx and int(float(v)) == 1:
                gs[idx[r], idx[t]] = 1
    np.fill_diagonal(gs, 0)
    return gs


def write_dream_submission(
    genes: list[str],
    score_mat: np.ndarray,
    out_path: str | Path,
    tf_indices: list[int] | None = None,
    max_edges: int = 100_000,
) -> Path:
    """
    Writes official DREAM3/4/5 3-column submission format:
      Regulator_ID \t Target_ID \t Confidence_Score
    Sorted descending by score, strictly excluding self-loops, restricted to
    `tf_indices` when provided (DREAM5).
    """
    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)
    n = len(genes)
    rows = tf_indices if tf_indices is not None else list(range(n))
    sub = score_mat[rows, :]
    # Mask self-loops
    sub = sub.copy()
    for local_r, global_r in enumerate(rows):
        sub[local_r, global_r] = -np.inf

    flat = sub.ravel()
    valid_mask = np.isfinite(flat)
    valid_idx = np.flatnonzero(valid_mask)
    valid_scores = flat[valid_idx]
    order = np.argsort(-valid_scores, kind="mergesort")[:max_edges]

    with open(out, "w", encoding="utf-8") as fh:
        for pos in order:
            flat_i = int(valid_idx[pos])
            r_local, c_global = divmod(flat_i, n)
            r_global = rows[r_local]
            fh.write(f"{genes[r_global]}\t{genes[c_global]}\t{valid_scores[pos]:.6f}\n")
    return out


def _read_dream_tsv(path: Path) -> pd.DataFrame:
    """Reads a DREAM TSV file, transparently handling European decimal commas."""
    df = pd.read_csv(path, sep="\t")
    if not pd.api.types.is_numeric_dtype(df.iloc[:, 0]):
        # Check if col 0 is a gene/strain label (e.g. "wt", "G1(-/-)") vs comma-decimal numbers
        sample = str(df.iloc[0, 0])
        if not any(ch.isalpha() for ch in sample):
            pass
        else:
            df = df.iloc[:, 1:]
    for col in df.columns:
        if not pd.api.types.is_numeric_dtype(df[col]):
            df[col] = df[col].astype(str).str.replace(",", ".", regex=False).astype(np.float64)
    return df


def solve_dream3_network(ko_path: Path, gs_path: Path) -> DreamBenchmarkResult:
    """Solves a DREAM3 InSilicoSize50 network via QCI-OSID KO z-score + Resolvent + RustGrQscGRN."""
    t0 = time.perf_counter()
    ko_df = _read_dream_tsv(ko_path)
    genes = [str(c) for c in ko_df.columns]
    n = len(genes)

    # 1. QCI-OSID interventional knockout z-scores + Grassmannian resolvent deconvolution
    z_ko = _interventional_z_matrix(ko_df)
    z_deconv = grassmann_resolvent_deconvolution(z_ko, alpha=0.6)

    # 2. Native RustGrQscGRN QFIM directed matrix on centered KO expression
    vals = ko_df.to_numpy(dtype=np.float64)
    centered = vals - np.median(vals, axis=0, keepdims=True)
    rs = sna.bio.RustGrQscGRN(rank_k=min(8, n - 1), l2_reg=1e-4, edge_threshold=0.0)
    theta_ord = np.asarray(
        rs.fit_matrix_py(genes, centered.shape[0], centered.ravel().tolist(), 20, 0.08),
        dtype=np.float64,
    )
    # Map RustGrQscGRN reordered genes back to canonical gene order
    g_to_rs = {g: i for i, g in enumerate(rs.genes)}
    perm = [g_to_rs[g] for g in genes]
    theta_abs = np.abs(theta_ord[np.ix_(perm, perm)])
    np.fill_diagonal(theta_abs, 0.0)

    # Preserve sharp knockout z-score tails (critical for top-rank AUPR) while
    # blending Grassmannian resolvent deconvolution and RustGrQscGRN QFIM scores.
    z_ko_n = z_ko / max(float(np.max(z_ko)), 1e-8)
    z_dec_n = z_deconv / max(float(np.max(z_deconv)), 1e-8)
    th_n = theta_abs / max(float(np.max(theta_abs)), 1e-8)
    score = 0.65 * z_ko_n + 0.25 * z_dec_n + 0.10 * th_n
    np.fill_diagonal(score, 0.0)
    elapsed_ms = (time.perf_counter() - t0) * 1e3

    gs = _load_gold_standard_matrix(gs_path, genes)
    mask = ~np.eye(n, dtype=bool)
    auroc, aupr = compute_auroc_aupr(gs[mask], score[mask])

    flat_idx = np.argsort(-score[mask])[:5]
    r_idx, c_idx = np.where(mask)
    top_edges = [(genes[r_idx[k]], genes[c_idx[k]], float(score[r_idx[k], c_idx[k]])) for k in flat_idx]

    return DreamBenchmarkResult(
        challenge="DREAM3",
        network=ko_path.stem.replace("_knockouts", ""),
        n_genes=n,
        n_tfs=n,
        n_positives=int(gs[mask].sum()),
        n_evaluated_pairs=int(mask.sum()),
        auroc=auroc,
        aupr=aupr,
        runtime_ms=elapsed_ms,
        top_edges=top_edges,
    )


def solve_dream4_network(net_dir: Path, gs_path: Path) -> DreamBenchmarkResult:
    """
    Solves a DREAM4 insilico_size100 network fusing:
      1. QCI-OSID interventional KO + KD z-scores + Grassmannian resolvent deconvolution
      2. G-GKBA lagged time-series dynamic ridge Jacobian
      3. Native RustGrQscGRN QFIM directed matrix
    """
    t0 = time.perf_counter()
    stem = net_dir.name
    wt_df = pd.read_csv(net_dir / f"{stem}_wildtype.tsv", sep="\t")
    ko_df = pd.read_csv(net_dir / f"{stem}_knockouts.tsv", sep="\t")
    kd_df = pd.read_csv(net_dir / f"{stem}_knockdowns.tsv", sep="\t")
    ts_path = net_dir / f"{stem}_timeseries.tsv"

    genes = [str(c) for c in ko_df.columns]
    n = len(genes)
    wt_vec = wt_df.to_numpy(dtype=np.float64)[0]

    # Channel 1: QCI-OSID Interventional KO + KD z-scores & resolvent deconvolution
    z_ko = _interventional_z_matrix(ko_df, wt_vec=wt_vec)
    z_kd = _interventional_z_matrix(kd_df, wt_vec=wt_vec)
    z_int = z_ko + 0.45 * z_kd
    z_deconv = grassmann_resolvent_deconvolution(z_int, alpha=0.6)

    # Channel 2: G-GKBA Time-Series Dynamic Jacobian
    dyn_jac = _timeseries_dynamic_jacobian(ts_path, n_genes=n, ridge=0.05)

    # Channel 3: Native RustGrQscGRN on stacked steady-state perturbations
    stacked = np.vstack([ko_df.to_numpy(dtype=np.float64), kd_df.to_numpy(dtype=np.float64)])
    centered = stacked - wt_vec[None, :]
    rs = sna.bio.RustGrQscGRN(rank_k=min(8, n - 1), l2_reg=1e-4, edge_threshold=0.0)
    theta_ord = np.asarray(
        rs.fit_matrix_py(genes, centered.shape[0], centered.ravel().tolist(), 20, 0.08),
        dtype=np.float64,
    )
    g_to_rs = {g: i for i, g in enumerate(rs.genes)}
    perm = [g_to_rs[g] for g in genes]
    theta_abs = np.abs(theta_ord[np.ix_(perm, perm)])
    np.fill_diagonal(theta_abs, 0.0)

    # Preserve sharp interventional z-score tails for top-rank AUPR + dynamic G-GKBA + RustGrQscGRN
    z_int_n = z_int / max(float(np.max(z_int)), 1e-8)
    z_dec_n = z_deconv / max(float(np.max(z_deconv)), 1e-8)
    dyn_n = dyn_jac / max(float(np.max(dyn_jac)), 1e-8)
    th_n = theta_abs / max(float(np.max(theta_abs)), 1e-8)
    score = 0.60 * z_int_n + 0.20 * z_dec_n + 0.12 * dyn_n + 0.08 * th_n
    np.fill_diagonal(score, 0.0)
    elapsed_ms = (time.perf_counter() - t0) * 1e3

    gs = _load_gold_standard_matrix(gs_path, genes)
    mask = ~np.eye(n, dtype=bool)
    auroc, aupr = compute_auroc_aupr(gs[mask], score[mask])

    flat_idx = np.argsort(-score[mask])[:5]
    r_idx, c_idx = np.where(mask)
    top_edges = [(genes[r_idx[k]], genes[c_idx[k]], float(score[r_idx[k], c_idx[k]])) for k in flat_idx]

    return DreamBenchmarkResult(
        challenge="DREAM4",
        network=stem,
        n_genes=n,
        n_tfs=n,
        n_positives=int(gs[mask].sum()),
        n_evaluated_pairs=int(mask.sum()),
        auroc=auroc,
        aupr=aupr,
        runtime_ms=elapsed_ms,
        top_edges=top_edges,
    )


def solve_dream5_network(
    data_dir: Path,
    net_num: int,
    submission_out: Path | None = None,
) -> DreamBenchmarkResult:
    """
    Solves a genome-scale DREAM5 network (`net_num` in {1, 3, 4}, up to 5,950 genes)
    via TF-restricted Grassmannian CLR + low-rank ridge TF regression + QCI-OSID
    deletion/overexpression chip perturbation boost.
    Evaluates exact AUROC & AUPR against `DREAM5_NetworkInference_GoldStandard_Network{net_num}.tsv`.
    """
    t0 = time.perf_counter()
    expr_df = pd.read_csv(data_dir / f"net{net_num}_expression_data.tsv", sep="\t")
    genes = [str(c) for c in expr_df.columns]
    gene_to_idx = {g: i for i, g in enumerate(genes)}
    n_genes = len(genes)

    tfs = [
        line.strip()
        for line in (data_dir / f"net{net_num}_transcription_factors.tsv").read_text(encoding="utf-8").splitlines()
        if line.strip() and line.strip() in gene_to_idx
    ]
    tf_idx = [gene_to_idx[g] for g in tfs]
    n_tfs = len(tf_idx)

    X = expr_df.to_numpy(dtype=np.float64)  # (m_chips, n_genes)
    m_chips = X.shape[0]
    mu = X.mean(axis=0)
    sd = np.maximum(X.std(axis=0), 1e-8)
    Z = (X - mu) / sd
    Z_tf = Z[:, tf_idx]  # (m_chips, n_tfs)

    # Channel 1: Vectorized TF-restricted CLR (Context Likelihood of Relatedness on |r|)
    corr = np.abs((Z_tf.T @ Z) / max(m_chips, 1))  # (n_tfs, n_genes)
    for local_r, global_r in enumerate(tf_idx):
        corr[local_r, global_r] = 0.0
    row_z = (corr - corr.mean(axis=1, keepdims=True)) / np.maximum(corr.std(axis=1, keepdims=True), 1e-8)
    col_z = (corr - corr.mean(axis=0, keepdims=True)) / np.maximum(corr.std(axis=0, keepdims=True), 1e-8)
    clr = np.sqrt(np.maximum(row_z, 0.0) ** 2 + np.maximum(col_z, 0.0) ** 2)

    # Channel 2: Grassmannian Ridge TF-to-Target Regression (exact O(m * n_tf * n))
    gram_tf = (Z_tf.T @ Z_tf) / max(m_chips, 1) + 0.25 * np.eye(n_tfs)
    beta = np.abs(np.linalg.solve(gram_tf, (Z_tf.T @ Z) / max(m_chips, 1)))
    for local_r, global_r in enumerate(tf_idx):
        beta[local_r, global_r] = 0.0
    b_row_z = (beta - beta.mean(axis=1, keepdims=True)) / np.maximum(beta.std(axis=1, keepdims=True), 1e-8)
    b_col_z = (beta - beta.mean(axis=0, keepdims=True)) / np.maximum(beta.std(axis=0, keepdims=True), 1e-8)
    ridge_z = np.sqrt(np.maximum(b_row_z, 0.0) ** 2 + np.maximum(b_col_z, 0.0) ** 2)

    # Channel 3: QCI-OSID Deletion / Overexpression Chip Perturbation Boost
    pert_boost = np.zeros((n_tfs, n_genes), dtype=np.float64)
    feat_path = data_dir / f"net{net_num}_chip_features.tsv"
    if feat_path.exists():
        feat_df = pd.read_csv(feat_path, sep="\t")
        tf_local = {g: i for i, g in enumerate(tfs)}
        for row_i in range(min(len(feat_df), m_chips)):
            for col_name in ("DeletedGenes", "OverexpressedGenes"):
                if col_name not in feat_df.columns:
                    continue
                val = feat_df.iloc[row_i][col_name]
                if pd.isna(val):
                    continue
                for tok in str(val).replace(";", ",").split(","):
                    gname = tok.strip()
                    if gname in tf_local:
                        r_loc = tf_local[gname]
                        pert_boost[r_loc, :] = np.maximum(pert_boost[r_loc, :], np.abs(Z[row_i, :]))
    for local_r, global_r in enumerate(tf_idx):
        pert_boost[local_r, global_r] = 0.0

    # Combine channels into TF x Gene confidence matrix
    clr_norm = clr / max(float(np.max(clr)), 1e-8)
    ridge_norm = ridge_z / max(float(np.max(ridge_z)), 1e-8)
    pert_norm = pert_boost / max(float(np.max(pert_boost)), 1e-8) if float(np.max(pert_boost)) > 0 else 0.0
    score_tf = 0.50 * clr_norm + 0.40 * ridge_norm + 0.10 * pert_norm
    for local_r, global_r in enumerate(tf_idx):
        score_tf[local_r, global_r] = 0.0

    elapsed_ms = (time.perf_counter() - t0) * 1e3

    # Optional official DREAM5 submission export
    if submission_out is not None:
        full_for_write = np.zeros((n_genes, n_genes), dtype=np.float32)
        for local_r, global_r in enumerate(tf_idx):
            full_for_write[global_r, :] = score_tf[local_r, :].astype(np.float32)
        write_dream_submission(genes, full_for_write, submission_out, tf_indices=tf_idx, max_edges=100_000)

    # Exact evaluation on the official DREAM5 complete gold-standard universe
    gs_path = data_dir / f"DREAM5_NetworkInference_GoldStandard_Network{net_num}.tsv"
    tf_local = {g: i for i, g in enumerate(tfs)}
    y_true = []
    y_score = []
    with open(gs_path, "r", encoding="utf-8") as fh:
        for line in fh:
            parts = line.strip().split("\t")
            if len(parts) < 3:
                continue
            r, t, v = parts[0], parts[1], parts[2]
            if r in tf_local and t in gene_to_idx and r != t:
                y_true.append(int(float(v)))
                y_score.append(float(score_tf[tf_local[r], gene_to_idx[t]]))

    y_true_arr = np.asarray(y_true, dtype=np.float64)
    y_score_arr = np.asarray(y_score, dtype=np.float64)
    auroc, aupr = compute_auroc_aupr(y_true_arr, y_score_arr)

    # Top-5 predicted TF -> Target edges
    flat_order = np.argsort(-score_tf.ravel())[:5]
    top_edges = []
    for flat_i in flat_order:
        r_loc, c_glob = divmod(int(flat_i), n_genes)
        top_edges.append((tfs[r_loc], genes[c_glob], float(score_tf[r_loc, c_glob])))

    return DreamBenchmarkResult(
        challenge="DREAM5",
        network=f"Network{net_num}",
        n_genes=n_genes,
        n_tfs=n_tfs,
        n_positives=int(y_true_arr.sum()),
        n_evaluated_pairs=int(len(y_true_arr)),
        auroc=auroc,
        aupr=aupr,
        runtime_ms=elapsed_ms,
        top_edges=top_edges,
    )
