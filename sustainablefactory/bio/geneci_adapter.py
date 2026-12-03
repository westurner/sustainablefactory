"""
Native Python adapter integrating our Grassmannian GRN algorithms (`GR_QSCGRN`,
`QCI_OSID`, and `GRASSMANN_DREAM`) directly into `GENECI` (`src/geneci/`)
without requiring Docker containers.

Input format (GENECI convention):
  CSV with genes in rows (index column) and experimental conditions / time points in columns.

Output format (GENECI convention):
  `<output_dir>/lists/GRN_<TECHNIQUE>.csv` — headerless 3-column CSV
  `Regulator,Target,Confidence` normalized to [0, 1], sorted descending, no self-loops,
  plus `<output_dir>/gene_names.txt`.
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
import pandas as pd
import signals_numerical_adapter as sna

from sustainablefactory.bio.dream_grassmann_grn import (
    _rank_normalize_offdiag,
    grassmann_resolvent_deconvolution,
)

# Canonical UPPER_SNAKE_CASE `GR_*` naming scheme (Paper 2 Sec. 9.4)
CANONICAL_GR_TECHNIQUES = (
    "GR_QSCGRN",
    "GR_QCI_OSID",
    "GR_DREAM",
    "GR_LOOP",
    "GR_VRC_17A",
    "GR_PRODUCT_C",
    "GR_ONLINE_HEDGE",
    "GR_ONLINE_JEFFREY",
)

# Backward-compatible legacy aliases -> canonical GR_* names
LEGACY_GR_ALIASES = {
    "QCI_OSID": "GR_QCI_OSID",
    "GRASSMANN_DREAM": "GR_DREAM",
    "GRASSMANN_LOOP": "GR_LOOP",
    "GRASSMANN_VRC17A": "GR_VRC_17A",
    "GRASSMANN_PRODUCT": "GR_PRODUCT_C",
}

GRASSMANN_GENECI_TECHNIQUES = CANONICAL_GR_TECHNIQUES + tuple(LEGACY_GR_ALIASES.keys())


def infer_geneci_network(
    expression_csv: str | Path,
    technique: str,
    output_dir: str | Path,
    rank_k: int = 4,
) -> Path:
    """
    Runs one of our Grassmannian GRN algorithms on a GENECI-formatted expression CSV
    (rows = genes, columns = samples) and writes `output_dir/lists/GRN_<TECHNIQUE>.csv`.
    """
    tech_raw = technique.upper()
    if tech_raw not in GRASSMANN_GENECI_TECHNIQUES:
        raise ValueError(
            f"Unsupported Grassmannian technique {technique!r}; expected one of {GRASSMANN_GENECI_TECHNIQUES}"
        )
    tech = LEGACY_GR_ALIASES.get(tech_raw, tech_raw)

    df = pd.read_csv(expression_csv, index_col=0)
    genes = [str(g) for g in df.index]
    n_genes = len(genes)
    # Transpose to (samples x genes)
    X = df.to_numpy(dtype=np.float64).T
    n_samples = X.shape[0]
    k = min(rank_k, max(1, n_genes - 1))

    if tech == "GR_QSCGRN":
        # Native Rust O(n^2 k) Gr-qscGRN QFIM solver
        centered = X - np.median(X, axis=0, keepdims=True)
        rs = sna.bio.RustGrQscGRN(rank_k=k, l2_reg=1e-4, edge_threshold=0.0)
        theta_ord = np.asarray(
            rs.fit_matrix_py(genes, n_samples, centered.ravel().tolist(), 25, 0.08),
            dtype=np.float64,
        )
        g_to_rs = {g: i for i, g in enumerate(rs.genes)}
        perm = [g_to_rs[g] for g in genes]
        score = np.abs(theta_ord[np.ix_(perm, perm)])
    elif tech == "GR_QCI_OSID":
        # Lagged finite-difference QCI-OSID Jacobian + Grassmannian resolvent deconvolution
        if n_samples >= 3:
            dX = np.diff(X, axis=0)
            X_mid = 0.5 * (X[:-1] + X[1:])
            Xs = (X_mid - X_mid.mean(axis=0)) / np.maximum(X_mid.std(axis=0), 1e-6)
            dXs = (dX - dX.mean(axis=0)) / np.maximum(dX.std(axis=0), 1e-6)
            gram = Xs.T @ Xs + (0.05 * Xs.shape[0]) * np.eye(n_genes)
            score = np.abs(np.linalg.solve(gram, Xs.T @ dXs))
        else:
            score = np.abs(np.corrcoef(X.T))
        score = grassmann_resolvent_deconvolution(score, alpha=0.5)
    else:
        # GR_DREAM / GR_LOOP / GR_VRC_17A / GR_PRODUCT_C / GR_ONLINE_HEDGE / GR_ONLINE_JEFFREY
        centered = X - np.median(X, axis=0, keepdims=True)
        rs = sna.bio.RustGrQscGRN(rank_k=k, l2_reg=1e-4, edge_threshold=0.0)
        theta_ord = np.asarray(
            rs.fit_matrix_py(genes, n_samples, centered.ravel().tolist(), 25, 0.08),
            dtype=np.float64,
        )
        g_to_rs = {g: i for i, g in enumerate(rs.genes)}
        perm = [g_to_rs[g] for g in genes]
        theta_abs = np.abs(theta_ord[np.ix_(perm, perm)])

        Z = (X - X.mean(axis=0)) / np.maximum(X.std(axis=0), 1e-6)
        corr = np.abs((Z.T @ Z) / max(n_samples, 1))
        np.fill_diagonal(corr, 0.0)
        rz = (corr - corr.mean(axis=1, keepdims=True)) / np.maximum(corr.std(axis=1, keepdims=True), 1e-6)
        cz = (corr - corr.mean(axis=0, keepdims=True)) / np.maximum(corr.std(axis=0, keepdims=True), 1e-6)
        clr = np.sqrt(np.maximum(rz, 0.0) ** 2 + np.maximum(cz, 0.0) ** 2)
        deconv = grassmann_resolvent_deconvolution(clr, alpha=0.5)

        score = (
            0.40 * _rank_normalize_offdiag(theta_abs)
            + 0.35 * _rank_normalize_offdiag(clr)
            + 0.25 * _rank_normalize_offdiag(deconv)
        )
        if tech == "GR_LOOP":
            signed_corr = (Z.T @ Z) / max(n_samples, 1)
            np.fill_diagonal(signed_corr, 0.0)
            dyson = np.abs(
                np.asarray(
                    sna.bio.py_signed_dyson_silencing(n_genes, signed_corr.ravel().tolist(), 0.9),
                    dtype=np.float64,
                ).reshape((n_genes, n_genes))
            )
            plabic = np.asarray(
                sna.bio.py_plabic_1loop_fanout_cut(n_genes, score.ravel().tolist(), 0.45),
                dtype=np.float64,
            ).reshape((n_genes, n_genes))
            score = 0.55 * (plabic / max(float(np.max(plabic)), 1e-8)) + 0.45 * (
                dyson / max(float(np.max(dyson)), 1e-8)
            )
        elif tech == "GR_VRC_17A":
            signed_corr = (Z.T @ Z) / max(n_samples, 1)
            np.fill_diagonal(signed_corr, 0.0)
            vrc_cut = np.abs(
                np.asarray(
                    sna.bio.py_vrc_signed_pole_free_cut(n_genes, signed_corr.ravel().tolist(), 0.40),
                    dtype=np.float64,
                ).reshape((n_genes, n_genes))
            )
            entire = np.abs(
                np.asarray(
                    sna.bio.py_entire_exp_dyson_silencing(n_genes, signed_corr.ravel().tolist(), 0.8),
                    dtype=np.float64,
                ).reshape((n_genes, n_genes))
            )
            score = (
                0.40 * (score / max(float(np.max(score)), 1e-8))
                + 0.30 * (vrc_cut / max(float(np.max(vrc_cut)), 1e-8))
                + 0.30 * (entire / max(float(np.max(entire)), 1e-8))
            )
        elif tech in {"GR_PRODUCT_C", "GR_ONLINE_HEDGE", "GR_ONLINE_JEFFREY"}:
            from sustainablefactory.bio.dream_grassmann_grn import (
                _product_grassmann_background_and_tfa,
            )

            all_idx = list(range(n_genes))
            clr_res, ridge_res, clr_tfa, syn_3 = _product_grassmann_background_and_tfa(
                Z, all_idx, k_bg=min(2, max(1, n_samples - 2))
            )
            score = (
                0.40 * (ridge_res / max(float(np.max(ridge_res)), 1e-8))
                + 0.25 * (clr_res / max(float(np.max(clr_res)), 1e-8))
                + 0.15 * (clr_tfa / max(float(np.max(clr_tfa)), 1e-8))
                + 0.05 * (syn_3 / max(float(np.max(syn_3)), 1e-8))
                + 0.15 * (score / max(float(np.max(score)), 1e-8))
            )

    np.fill_diagonal(score, 0.0)
    max_s = float(np.max(score))
    if max_s > 0.0:
        score = score / max_s

    out_root = Path(output_dir)
    lists_dir = out_root / "lists"
    lists_dir.mkdir(parents=True, exist_ok=True)
    (out_root / "gene_names.txt").write_text("\n".join(genes) + "\n", encoding="utf-8")

    # Preserve requested filename (canonical GR_* or legacy alias) for GENECI compatibility
    out_csv = lists_dir / f"GRN_{tech_raw}.csv"
    mask = ~np.eye(n_genes, dtype=bool)
    r_idx, c_idx = np.where(mask)
    vals = score[mask]
    order = np.argsort(-vals, kind="mergesort")
    with open(out_csv, "w", encoding="utf-8") as fh:
        for k_i in order:
            v = float(vals[k_i])
            if v > 0.0:
                fh.write(f"{genes[r_idx[k_i]]},{genes[c_idx[k_i]]},{v:.6f}\n")
    return out_csv
