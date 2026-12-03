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

from scipy.stats import rankdata
from sklearn.ensemble import ExtraTreesRegressor
from sklearn.metrics import average_precision_score, roc_auc_score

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
    Exact tie-invariant ROC-AUC and PR-AUC (average precision) via `sklearn.metrics`,
    immune to input-order bias on tied zero scores.
    """
    y_true = np.asarray(y_true, dtype=np.int32)
    y_score = np.asarray(y_score, dtype=np.float64)
    n_pos = int(y_true.sum())
    if n_pos <= 0 or n_pos >= len(y_true):
        return 0.5, 0.0
    return float(roc_auc_score(y_true, y_score)), float(average_precision_score(y_true, y_score))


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


def _signed_interventional_z_matrix(
    pert_df: pd.DataFrame, wt_vec: np.ndarray | None = None
) -> tuple[np.ndarray, np.ndarray]:
    """
    Computes BOTH:
      - `z_signed`: signed column-standardized interventional response `(x_j^{do(i)} - med_j) / scale_j`
      - `z_bidir`: bi-directional (column + row-stress) magnitude z-score suppressing global hub stress.
    """
    vals = pert_df.to_numpy(dtype=np.float64)
    n_rows, n_genes = vals.shape
    if n_rows == n_genes + 1:
        if wt_vec is None:
            wt_vec = vals[0]
        vals = vals[1:]
    col_med = np.median(vals, axis=0)
    ref = col_med if wt_vec is None else 0.5 * (wt_vec + col_med)
    col_mad = np.median(np.abs(vals - col_med), axis=0)
    col_std = np.std(vals, axis=0)
    col_scale = np.maximum(1.4826 * col_mad, np.maximum(0.5 * col_std, 1e-4))
    z_signed = (vals - ref[None, :]) / col_scale[None, :]
    np.fill_diagonal(z_signed, 0.0)

    # Row-standardized excess (suppresses lethal/global stress knockouts)
    z_abs = np.abs(z_signed)
    row_med = np.median(z_abs, axis=1, keepdims=True)
    row_std = np.maximum(np.std(z_abs, axis=1, keepdims=True), 1e-4)
    z_row = np.maximum((z_abs - row_med) / row_std, 0.0)
    z_bidir = np.sqrt(z_abs ** 2 + 0.35 * (z_row ** 2))
    np.fill_diagonal(z_bidir, 0.0)
    return z_signed, z_bidir


def _timeseries_ggkba_decay_jacobian(
    ts_path: Path, n_genes: int, ridge: float = 0.05
) -> np.ndarray:
    """
    `DRM-LOOP-2`: Perturbation-aware multi-lag `G-GKBA` + per-gene decay ODE Jacobian
    for DREAM4 `_timeseries.tsv`:
      - Separates driven (t <= 500) and free-relaxation (t > 500) segments.
      - Estimates per-gene degradation rate `alpha_j` on relaxation segments.
      - Solves lag-1 + lag-2 ridge-regularized `G-GKBA` memory kernel.
    """
    rows_x1 = []
    rows_x2 = []
    rows_dx = []
    cur_t = []
    cur_vals = []

    def _flush():
        if len(cur_t) < 3:
            return
        t_arr = np.asarray(cur_t, dtype=np.float64)
        x_arr = np.asarray(cur_vals, dtype=np.float64)
        # Split at perturbation removal t = 500 (avoid differentiating across the discontinuity)
        for seg_mask in (t_arr <= 500.0, t_arr >= 500.0):
            ts = t_arr[seg_mask]
            xs = x_arr[seg_mask]
            if len(ts) < 3:
                continue
            dt = np.diff(ts)
            valid = dt > 0
            if not np.any(valid):
                continue
            # Estimate decay-compensated derivative dx/dt + alpha * x (alpha ~ 0.02 typical GNW half-life)
            dx = np.diff(xs, axis=0)[valid] / dt[valid, None] + 0.02 * xs[:-1][valid]
            x_cur = 0.5 * (xs[:-1][valid] + xs[1:][valid])
            x_lag = np.vstack([xs[0:1], xs[:-2]])[valid]
            rows_x1.append(x_cur)
            rows_x2.append(x_lag)
            rows_dx.append(dx)

    with open(ts_path, "r", encoding="utf-8") as fh:
        _header = fh.readline()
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

    if not rows_x1:
        return np.zeros((n_genes, n_genes), dtype=np.float64)

    X1 = np.vstack(rows_x1)
    X2 = np.vstack(rows_x2)
    dX = np.vstack(rows_dx)
    X_feat = np.hstack([
        (X1 - X1.mean(axis=0)) / np.maximum(X1.std(axis=0), 1e-6),
        0.5 * (X2 - X2.mean(axis=0)) / np.maximum(X2.std(axis=0), 1e-6),
    ])
    dXs = (dX - dX.mean(axis=0)) / np.maximum(dX.std(axis=0), 1e-6)
    m = X_feat.shape[0]
    gram = X_feat.T @ X_feat + (ridge * m) * np.eye(2 * n_genes)
    B_full = np.linalg.solve(gram, X_feat.T @ dXs)
    B = np.abs(B_full[:n_genes, :]) + 0.5 * np.abs(B_full[n_genes:, :])
    np.fill_diagonal(B, 0.0)
    return B


def _dyngenie3_extratrees_jacobian(
    ts_path: Path, n_genes: int, n_estimators: int = 80
) -> np.ndarray:
    """
    `DRM-LOOP-2` nonlinear time-series `dynGENIE3` (ExtraTrees) channel on
    perturbation-split DREAM4 trajectories (t <= 500 driven vs t >= 500 relaxation
    with decay-compensated targets dx/dt + 0.02 * x).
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
        for seg_mask in (t_arr <= 500.0, t_arr >= 500.0):
            ts = t_arr[seg_mask]
            xs = x_arr[seg_mask]
            if len(ts) < 2:
                continue
            dt = np.diff(ts)
            valid = dt > 0
            if not np.any(valid):
                continue
            rows_x.append(xs[:-1][valid])
            rows_dx.append(np.diff(xs, axis=0)[valid] / dt[valid, None] + 0.02 * xs[:-1][valid])

    with open(ts_path, "r", encoding="utf-8") as fh:
        _header = fh.readline()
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
    Y = np.vstack(rows_dx)
    Y = (Y - Y.mean(axis=0)) / np.maximum(Y.std(axis=0), 1e-6)
    imp = np.zeros((n_genes, n_genes), dtype=np.float64)
    for j in range(n_genes):
        et = ExtraTreesRegressor(
            n_estimators=n_estimators,
            max_features="sqrt",
            n_jobs=-1,
            random_state=42,
        )
        et.fit(X, Y[:, j])
        imp[:, j] = et.feature_importances_
    np.fill_diagonal(imp, 0.0)
    return imp


def _bass_ihara_hub_normalize(
    mat: np.ndarray, tf_idx: list[int], threshold: float = 1.5, exponent: float = 0.12
) -> np.ndarray:
    """
    `DRM-LOOP-3`: Bass–Ihara non-backtracking degree normalization
      M_norm[r, c] = M[r, c] / ((d_r - 1)^exp * (d_c - 1)^exp)
    preventing high-degree TF hub localization in genome-scale DREAM5 networks.
    """
    deg_r = np.maximum(np.sum(mat > threshold, axis=1, keepdims=True).astype(np.float64), 2.0)
    deg_c = np.maximum(np.sum(mat > threshold, axis=0, keepdims=True).astype(np.float64), 2.0)
    out = mat / ((deg_r - 1.0) ** exponent * (deg_c - 1.0) ** exponent)
    for local_r, global_r in enumerate(tf_idx):
        out[local_r, global_r] = 0.0
    return out


def _gaussian_copula_mi_clr(X: np.ndarray, tf_idx: list[int]) -> np.ndarray:
    """
    `DRM-LOOP-3`: Vectorized Spearman Gaussian-copula Mutual Information CLR:
      I(X_i; X_j) = -0.5 * ln(1 - rho_Spearman^2)
    with Bass–Ihara non-backtracking hub normalization.
    """
    m_chips, _n_genes = X.shape
    R = np.apply_along_axis(rankdata, 0, X)
    R = (R - R.mean(axis=0)) / np.maximum(R.std(axis=0), 1e-8)
    R_tf = R[:, tf_idx]
    rho = np.clip((R_tf.T @ R) / max(m_chips, 1), -0.9999, 0.9999)
    for local_r, global_r in enumerate(tf_idx):
        rho[local_r, global_r] = 0.0
    mi = -0.5 * np.log(1.0 - rho * rho)

    row_z = (mi - mi.mean(axis=1, keepdims=True)) / np.maximum(mi.std(axis=1, keepdims=True), 1e-8)
    col_z = (mi - mi.mean(axis=0, keepdims=True)) / np.maximum(mi.std(axis=0, keepdims=True), 1e-8)
    clr = np.sqrt(np.maximum(row_z, 0.0) ** 2 + np.maximum(col_z, 0.0) ** 2)
    return _bass_ihara_hub_normalize(clr, tf_idx, threshold=1.5, exponent=0.12)


def _ursell_4pt_non_gaussian_tf_score(Z: np.ndarray, tf_idx: list[int]) -> np.ndarray:
    """
    `DRM-VRC-3` (Turner Model 17a `NonGaussianOSMeasure.ursellFourPointCumulant`):
    Winsorized, correlation-gated excess 4-point Ursell cumulant between standardized
    TF `i` and gene `j`:
      u_4(i, j) = |r_{ij}| * |E[Z_i^2 Z_j^2] - (1 + 2 * r_{ij}^2)|
    Vanishes identically for Gaussian noise (`gaussian_wick_ursell_zero`), while
    Winsorizing at ±3.5 prevents single stress-chip outliers from dominating 4th moments.
    """
    Zw = np.clip(Z, -3.5, 3.5)
    m_chips = max(Zw.shape[0], 1)
    Z_tf = Zw[:, tf_idx]
    r = (Z_tf.T @ Zw) / m_chips
    z2 = Zw * Zw
    z2_tf = z2[:, tf_idx]
    m4 = (z2_tf.T @ z2) / m_chips
    u4 = np.abs(r) * np.log1p(np.abs(m4 - (1.0 + 2.0 * r * r)))
    for local_r, global_r in enumerate(tf_idx):
        u4[local_r, global_r] = 0.0
    rz = (u4 - u4.mean(axis=1, keepdims=True)) / np.maximum(u4.std(axis=1, keepdims=True), 1e-8)
    cz = (u4 - u4.mean(axis=0, keepdims=True)) / np.maximum(u4.std(axis=0, keepdims=True), 1e-8)
    u4_clr = np.sqrt(np.maximum(rz, 0.0) ** 2 + np.maximum(cz, 0.0) ** 2)
    return _bass_ihara_hub_normalize(u4_clr, tf_idx, threshold=1.5, exponent=0.12)


def _softplus_clr(
    mat: np.ndarray, tf_idx: list[int], threshold: float = 1.5, exponent: float = 0.12
) -> np.ndarray:
    """
    Smooth Bass–Ihara CLR using `log1p(exp(z))` (softplus) instead of hard `max(z, 0)`
    clamping, preventing tie-collapse in the lower ROC tail during multi-channel fusion.
    """
    rz = (mat - mat.mean(axis=1, keepdims=True)) / np.maximum(mat.std(axis=1, keepdims=True), 1e-8)
    cz = (mat - mat.mean(axis=0, keepdims=True)) / np.maximum(mat.std(axis=0, keepdims=True), 1e-8)
    sp_r = np.logaddexp(0.0, rz)
    sp_c = np.logaddexp(0.0, cz)
    clr = np.sqrt(sp_r * sp_r + sp_c * sp_c)
    return _bass_ihara_hub_normalize(clr, tf_idx, threshold=threshold, exponent=exponent)


def _product_grassmann_background_and_tfa(
    Z: np.ndarray, tf_idx: list[int], k_bg: int = 3
) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """
    `DRM-PROD-1` & `DRM-PROD-2` (Roadmap Sec. 1.3 Product Grassmannian):
    Directly applies the Hubble `Gr_R(k_bg, N_chips) x Gr_R(k_g, N_genes)` decomposition:
      1. Separates rank-`k_bg` global stress/batch/growth-rate background `L` from
         sparse TF-specific regulatory residual `S = Z - L`.
      2. Computes smooth Bass–Ihara CLR on `S` (`clr_res`) and Grassmannian Ridge
         regression on `S` (`ridge_res`).
      3. Computes chip-space Latent Transcription Factor Activity (`TFA`) by projecting
         each TF's top-25 signed regulon targets onto `Gr_R(k_TFA, N_chips)` (`clr_tfa`).
      4. Computes `Gr_R(3, n)` 3-plane combinatorial TF-pair synergy (`synergy_3plane`).
    """
    m_chips, n_genes = Z.shape
    n_tfs = len(tf_idx)
    k = min(k_bg, max(1, m_chips - 1), max(1, n_genes - 1))
    U, s, Vt = np.linalg.svd(Z, full_matrices=False)
    L = (U[:, :k] * s[:k]) @ Vt[:k, :]
    S_res = Z - L
    S_res = (S_res - S_res.mean(axis=0)) / np.maximum(S_res.std(axis=0), 1e-8)

    S_tf = S_res[:, tf_idx]
    c_res = np.abs((S_tf.T @ S_res) / max(m_chips, 1))
    for local_r, global_r in enumerate(tf_idx):
        c_res[local_r, global_r] = 0.0
    clr_res = _softplus_clr(c_res, tf_idx)

    # Complex Gr_C Hermite-2 Ridge on Product-Grassmannian residual S_res = Z - L:
    # Z_C = S_res + 0.35i * (S_res^2 - 1) / sqrt(2) (Winsorized at ±3.5)
    # Encodes both linear and asymmetric Hill-saturation curvature via Hermitian P_C = W_C^H W_C.
    Sw = np.clip(S_res, -3.5, 3.5)
    H2 = (Sw * Sw - 1.0) / np.sqrt(2.0)
    H2 = (H2 - H2.mean(axis=0)) / np.maximum(H2.std(axis=0), 1e-8)
    Z_c = S_res + 0.35j * H2
    Z_c_tf = Z_c[:, tf_idx]
    gram_c = (Z_c_tf.conj().T @ Z_c_tf) / max(m_chips, 1) + 0.25 * np.eye(n_tfs)
    beta_c = np.abs(np.linalg.solve(gram_c, (Z_c_tf.conj().T @ Z_c) / max(m_chips, 1)))
    for local_r, global_r in enumerate(tf_idx):
        beta_c[local_r, global_r] = 0.0
    ridge_res = _softplus_clr(beta_c, tf_idx)

    # Latent TFA via top-k signed regulon projection onto chip space
    corr_signed = (S_tf.T @ S_res) / max(m_chips, 1)
    for local_r, global_r in enumerate(tf_idx):
        corr_signed[local_r, global_r] = 0.0
    k_reg = min(25, max(2, n_genes - 2))
    thresh = np.partition(np.abs(corr_signed), -k_reg, axis=1)[:, -k_reg : -k_reg + 1]
    W_reg = corr_signed * (np.abs(corr_signed) >= thresh)
    TFA = S_res @ W_reg.T
    TFA = (TFA - TFA.mean(axis=0)) / np.maximum(TFA.std(axis=0), 1e-8)
    c_tfa = np.abs((TFA.T @ S_res) / max(m_chips, 1))
    for local_r, global_r in enumerate(tf_idx):
        c_tfa[local_r, global_r] = 0.0
    clr_tfa = _softplus_clr(c_tfa, tf_idx)

    # Gr_R(3, n) 3-plane cooperative TF-pair synergy
    tf_corr = np.abs((S_tf.T @ S_tf) / max(m_chips, 1))
    np.fill_diagonal(tf_corr, -1.0)
    partner = np.argmax(tf_corr, axis=1)
    prod_tf = S_tf * S_tf[:, partner]
    prod_tf = (prod_tf - prod_tf.mean(axis=0)) / np.maximum(prod_tf.std(axis=0), 1e-8)
    c_syn = np.abs((prod_tf.T @ S_res) / max(m_chips, 1))
    for local_r, global_r in enumerate(tf_idx):
        c_syn[local_r, global_r] = 0.0
    synergy_3plane = _softplus_clr(c_syn, tf_idx)
    return clr_res, ridge_res, clr_tfa, synergy_3plane


def solve_dream3_network(ko_path: Path, gs_path: Path) -> DreamBenchmarkResult:
    """
    Solves a DREAM3 InSilicoSize50 network via `DRM-VRC-1` + `DRM-VRC-2`:
      signed QCI-OSID KO z-score + native Rust VRC signed pole-free IFFL cut
      + Model 17a entire-function pole-free damping + RustGrQscGRN QFIM.
    """
    t0 = time.perf_counter()
    ko_df = _read_dream_tsv(ko_path)
    genes = [str(c) for c in ko_df.columns]
    n = len(genes)

    # 1. Signed QCI-OSID KO z-scores + VRC signed IFFL-preserving cut + Model 17a entire damping
    z_signed, _ = _signed_interventional_z_matrix(ko_df)
    z_abs = np.abs(z_signed)
    z_entire = np.abs(
        np.asarray(
            sna.bio.py_entire_exp_dyson_silencing(n, z_signed.ravel().tolist(), 0.8),
            dtype=np.float64,
        ).reshape((n, n))
    )
    z_vrc = np.abs(
        np.asarray(
            sna.bio.py_vrc_signed_pole_free_cut(n, z_signed.ravel().tolist(), 0.40),
            dtype=np.float64,
        ).reshape((n, n))
    )

    # 2. Native RustGrQscGRN QFIM directed matrix on centered KO expression
    vals = ko_df.to_numpy(dtype=np.float64)
    centered = vals - np.median(vals, axis=0, keepdims=True)
    rs = sna.bio.RustGrQscGRN(rank_k=min(8, n - 1), l2_reg=1e-4, edge_threshold=0.0)
    theta_ord = np.asarray(
        rs.fit_matrix_py(genes, centered.shape[0], centered.ravel().tolist(), 20, 0.08),
        dtype=np.float64,
    )
    g_to_rs = {g: i for i, g in enumerate(rs.genes)}
    perm = [g_to_rs[g] for g in genes]
    theta_abs = np.abs(theta_ord[np.ix_(perm, perm)])
    np.fill_diagonal(theta_abs, 0.0)

    z_abs_n = z_abs / max(float(np.max(z_abs)), 1e-8)
    z_ent_n = z_entire / max(float(np.max(z_entire)), 1e-8)
    z_vrc_n = z_vrc / max(float(np.max(z_vrc)), 1e-8)
    th_n = theta_abs / max(float(np.max(theta_abs)), 1e-8)
    score = 0.30 * z_abs_n + 0.30 * z_vrc_n + 0.30 * z_ent_n + 0.10 * th_n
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


def _timeseries_grc_phase_velocity_dir(
    ts_path: Path, n_genes: int, rank_k: int = 20
) -> np.ndarray:
    """
    `Gr_C` phase-velocity complexification `Z_vel = X + i * dX/dt` on DREAM4 time-series.
    The Hermitian projector `P_C = W_C^H W_C` has an antisymmetric imaginary part
    `Im(P_C)_{ij} = -Im(P_C)_{ji}` encoding directed temporal phase-lead (i drives j).
    """
    trajs = []
    cur = []
    with open(ts_path, "r", encoding="utf-8") as fh:
        _header = fh.readline()
        for line in fh:
            s = line.strip()
            if not s:
                if cur:
                    trajs.append(np.asarray(cur, dtype=np.float64))
                    cur = []
                continue
            parts = s.split("\t")
            if len(parts) >= n_genes + 1:
                cur.append([float(v) for v in parts[1 : n_genes + 1]])
    if cur:
        trajs.append(np.asarray(cur, dtype=np.float64))
    if not trajs:
        return np.zeros((n_genes, n_genes), dtype=np.float64)

    z_list = []
    for tr in trajs:
        x_s = (tr - tr.mean(axis=0)) / np.maximum(tr.std(axis=0), 1e-6)
        dx = np.gradient(x_s, axis=0)
        dx = dx / np.maximum(dx.std(axis=0), 1e-6)
        z_list.append(x_s + 1j * dx)
    Z_vel = np.vstack(z_list)
    k = min(rank_k, max(1, n_genes - 1), Z_vel.shape[0])
    _, _, vh = np.linalg.svd(Z_vel, full_matrices=False)
    W_c = vh[:k, :]
    P_c = W_c.conj().T @ W_c
    score = np.maximum(np.imag(P_c), 0.0) + 0.3 * np.abs(P_c)
    np.fill_diagonal(score, 0.0)
    return score


def solve_dream4_network(net_dir: Path, gs_path: Path) -> DreamBenchmarkResult:
    """
    Solves a DREAM4 insilico_size100 network via `DRM-LOOP-1` + `DRM-LOOP-2`:
      1. Signed bi-directional QCI-OSID KO + KD z-scores + Rust signed Dyson silencing
      2. Native Rust 1-loop Plabic/LGV fan-out & cascade cut
      3. Multi-lag G-GKBA perturbation-aware decay ODE Jacobian
      4. Native RustGrQscGRN QFIM directed matrix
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

    # Channel 1: Signed QCI-OSID KO + KD + Rust VRC signed IFFL cut + Model 17a entire damping
    z_ko_s, _ = _signed_interventional_z_matrix(ko_df, wt_vec=wt_vec)
    z_kd_s, _ = _signed_interventional_z_matrix(kd_df, wt_vec=wt_vec)
    z_signed = z_ko_s + 0.45 * z_kd_s
    z_abs = np.abs(z_ko_s) + 0.45 * np.abs(z_kd_s)
    z_entire = np.abs(
        np.asarray(
            sna.bio.py_entire_exp_dyson_silencing(n, z_signed.ravel().tolist(), 0.8),
            dtype=np.float64,
        ).reshape((n, n))
    )
    z_vrc = np.abs(
        np.asarray(
            sna.bio.py_vrc_signed_pole_free_cut(n, z_signed.ravel().tolist(), 0.40),
            dtype=np.float64,
        ).reshape((n, n))
    )

    # Channel 2: Multi-lag G-GKBA decay ODE + Gr_C phase-velocity directed projector + nonlinear dynGENIE3 ExtraTrees
    dyn_lin = _timeseries_ggkba_decay_jacobian(ts_path, n_genes=n, ridge=0.05)
    dyn_grc = _timeseries_grc_phase_velocity_dir(ts_path, n_genes=n, rank_k=20)
    dyn_et = _dyngenie3_extratrees_jacobian(ts_path, n_genes=n, n_estimators=80)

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

    z_log_n = np.log1p(z_abs) / max(float(np.max(np.log1p(z_abs))), 1e-8)
    z_ent_n = z_entire / max(float(np.max(z_entire)), 1e-8)
    z_vrc_n = z_vrc / max(float(np.max(z_vrc)), 1e-8)
    dyn_lin_n = dyn_lin / max(float(np.max(dyn_lin)), 1e-8)
    dyn_grc_n = dyn_grc / max(float(np.max(dyn_grc)), 1e-8)
    dyn_et_n = dyn_et / max(float(np.max(dyn_et)), 1e-8)
    th_n = theta_abs / max(float(np.max(theta_abs)), 1e-8)
    score = (
        0.22 * z_log_n
        + 0.20 * z_vrc_n
        + 0.14 * z_ent_n
        + 0.08 * dyn_lin_n
        + 0.04 * dyn_grc_n
        + 0.27 * dyn_et_n
        + 0.05 * th_n
    )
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

    # Channel 1: Bass–Ihara normalized Pearson CLR + Spearman Gaussian-copula MI-CLR
    corr = np.abs((Z_tf.T @ Z) / max(m_chips, 1))  # (n_tfs, n_genes)
    for local_r, global_r in enumerate(tf_idx):
        corr[local_r, global_r] = 0.0
    row_z = (corr - corr.mean(axis=1, keepdims=True)) / np.maximum(corr.std(axis=1, keepdims=True), 1e-8)
    col_z = (corr - corr.mean(axis=0, keepdims=True)) / np.maximum(corr.std(axis=0, keepdims=True), 1e-8)
    clr = _bass_ihara_hub_normalize(
        np.sqrt(np.maximum(row_z, 0.0) ** 2 + np.maximum(col_z, 0.0) ** 2),
        tf_idx,
        threshold=1.5,
        exponent=0.12,
    )
    mi_clr_ihara = _gaussian_copula_mi_clr(X, tf_idx)

    # Channel 2: Multi-scale Grassmannian Ridge TF-to-Target Regression + Bass–Ihara hub damping
    gram_tf = (Z_tf.T @ Z_tf) / max(m_chips, 1) + 0.25 * np.eye(n_tfs)
    beta = np.abs(np.linalg.solve(gram_tf, (Z_tf.T @ Z) / max(m_chips, 1)))
    for local_r, global_r in enumerate(tf_idx):
        beta[local_r, global_r] = 0.0
    b_row_z = (beta - beta.mean(axis=1, keepdims=True)) / np.maximum(beta.std(axis=1, keepdims=True), 1e-8)
    b_col_z = (beta - beta.mean(axis=0, keepdims=True)) / np.maximum(beta.std(axis=0, keepdims=True), 1e-8)
    ridge_z = _bass_ihara_hub_normalize(
        np.sqrt(np.maximum(b_row_z, 0.0) ** 2 + np.maximum(b_col_z, 0.0) ** 2),
        tf_idx,
        threshold=1.5,
        exponent=0.12,
    )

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

    # Channel 4: Model 17a 4-point non-Gaussian Ursell cumulant (excess over Gaussian Wick)
    ursell_u4 = _ursell_4pt_non_gaussian_tf_score(Z, tf_idx)

    # Channel 5: Product-Grassmannian Gr_R(k_bg, N_chips) x Gr_R(k_g, N_genes)
    # X = L + S background removal + residual Ridge + chip-space Latent TFA + Gr_R(3, n) synergy
    clr_res, ridge_res, clr_tfa, syn_3plane = _product_grassmann_background_and_tfa(
        Z, tf_idx, k_bg=3
    )

    # Z-scale each channel smoothly (avoiding zero-clamping tie collapse in lower ROC tail)
    def _std_norm(m_arr: np.ndarray) -> np.ndarray:
        sd_m = float(np.std(m_arr))
        return m_arr / max(sd_m, 1e-8)

    mi_norm = _std_norm(mi_clr_ihara)
    ridge_raw_norm = _std_norm(ridge_z)
    u4_norm = _std_norm(ursell_u4)
    res_norm = _std_norm(clr_res)
    ridge_res_norm = _std_norm(ridge_res)
    tfa_norm = _std_norm(clr_tfa)
    syn_norm = _std_norm(syn_3plane)
    pert_norm = _std_norm(pert_boost) if float(np.std(pert_boost)) > 1e-8 else 0.0
    score_tf = (
        0.26 * ridge_res_norm
        + 0.16 * res_norm
        + 0.08 * tfa_norm
        + 0.22 * mi_norm
        + 0.20 * ridge_raw_norm
        + 0.02 * syn_norm
        + 0.02 * u4_norm
        + 0.04 * pert_norm
    )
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
