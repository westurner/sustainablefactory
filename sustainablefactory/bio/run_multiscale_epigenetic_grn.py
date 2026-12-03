#!/usr/bin/env python3
"""
End-to-End Multiscale Quantum Biology CLI:
  Stage 1 (BIO-QCI-03): QCI-GXC + MADNESS MRA-PNO + Tequila -> ddG_bind(5mC - C)
  Stage 2 (BIO-QCI-07): Gr-qscGRN fit on QuantumGRN Pearson-residual scRNA-seq data
  Stage 3 (BIO-QCI-08): Lüders-Jeffrey epigenetic perturbation on Gr_C(k, n)
"""
import argparse
import json
import time
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import pandas as pd

from sustainablefactory.bio.gr_qscgrn_epigenetic import EpigeneticGrQscGRN
from sustainablefactory.bio.provenance_earl import (
    build_multiscale_prov_earl_graph,
    write_prov_earl_jsonld,
)
from sustainablefactory.bio.qci_gxc_zif268_benchmark import compute_epigenetic_ddg


def make_fallback_nfkb_df(n_cells: int = 2000, seed: int = 42) -> pd.DataFrame:
    """Synthetic 7-gene NF-kB Pearson-residual fallback when QuantumGRN dataset is absent."""
    rng = np.random.default_rng(seed)
    genes = ["NFKB1", "RELA", "NFKBIA", "TNF", "IL6", "BCL2", "MYC"]
    X = rng.normal(0.0, 0.6, size=(n_cells, 7))
    X[:, 1] += 1.2 * (X[:, 0] > 0)
    X[:, 2] += 1.0 * (X[:, 0] > 0)
    X[:, 3] += 1.1 * (X[:, 1] > 0)
    X[:, 4] += 0.9 * (X[:, 1] > 0)
    X[:, 5] += 0.8 * (X[:, 3] > 0)
    X[:, 6] += 0.8 * (X[:, 4] > 0)
    return pd.DataFrame(X, columns=genes)

def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Pipe QCI-GXC (BIO-QCI-03) ddG_bind into EpigeneticGrQscGRN (BIO-QCI-08)."
    )
    parser.add_argument(
        "--dataset",
        type=Path,
        default=Path("dataset/expr_matrix_pearsonresidual_7.txt"),
        help="Path to QuantumGRN tab-delimited Pearson residual matrix.",
    )
    parser.add_argument(
        "--artifact-root",
        type=Path,
        default=None,
        help="Optional MADNESS MRA-PNO integral directory (uses synthetic 6e/6o proxy if omitted).",
    )
    parser.add_argument(
        "--tf",
        type=str,
        default=None,
        help="Transcription factor gene to perturb (defaults to highest-activation gene).",
    )
    parser.add_argument(
        "--targets",
        type=str,
        default=None,
        help="Optional comma-separated locus-specific target promoters (global TF methylation if omitted).",
    )
    parser.add_argument("--rank-k", type=int, default=4, help="Grassmannian subspace rank k.")
    parser.add_argument("--qfim-steps", type=int, default=25, help="QFIM natural-gradient iterations.")
    parser.add_argument("--hill-n", type=float, default=2.0, help="Hill cooperativity coefficient.")
    parser.add_argument("--conc-ratio", type=float, default=1.0, help="Normalized [TF]/Kd(C) ratio.")
    parser.add_argument("--temp-k", type=float, default=310.15, help="Temperature in Kelvin.")
    parser.add_argument("--json-out", type=Path, default=None, help="Optional JSON output path.")
    parser.add_argument(
        "--prov-out",
        type=Path,
        default=None,
        help="Optional W3C PROV-O + EARL JSON-LD provenance output path.",
    )
    return parser.parse_args()

def print_perturbation_table(model: EpigeneticGrQscGRN, res, tf_idx: int) -> None:
    print("\n" + "=" * 78)
    print(f"MULTISCALE EPIGENETIC PERTURBATION SUMMARY (TF = {res.tf_gene})")
    print("=" * 78)
    print(f"  QCI-GXC ddG_bind (5mC - C) : {res.ddg_kcal_mol:+.4f} kcal/mol")
    print(f"  Boltzmann Kd(5mC) / Kd(C)  : {res.kd_ratio:.4f}x")
    print(f"  Hill Occupancy Ratio rho   : {res.occupancy_ratio:.4f}")
    print(f"  Jeffrey Efficiency eta_epi : {res.jeffrey_efficiency:+.4f}")
    print(f"  Post-Update Stiefel Error  : {res.stiefel_error:.3e}")
    print("-" * 78)
    header = f"{'Gene':<14} {'Act.Ratio':>10} {'Theta[TF->g]':>14} {'Delta Expr':>14} {'Response':>14}"
    print(header)
    print("-" * 78)

    rows = []
    for i, gene in enumerate(model.genes):
        act = float(model.activation_ratios[i])
        theta_val = float(model.theta[tf_idx, i])
        delta = res.delta_expression[gene]
        if abs(delta) < 1e-4:
            status = "NEUTRAL"
        elif delta < 0:
            status = "REPRESSED"
        else:
            status = "ENHANCED"
        rows.append((gene, act, theta_val, delta, status))

    # Sort by magnitude of induced perturbation
    rows.sort(key=lambda r: -abs(r[3]))
    for gene, act, theta_val, delta, status in rows:
        marker = " *" if gene == res.tf_gene else ""
        print(f"{gene + marker:<14} {act:>10.4f} {theta_val:>+14.4f} {delta:>+14.4f} {status:>14}")
    print("=" * 78 + "\n")

def main() -> None:
    args = parse_args()
    started_at = datetime.now(timezone.utc).isoformat()
    t0 = time.perf_counter()

    # Stage 1: Ab initio QCI-GXC + MRA-PNO binding shift
    print("[Stage 1/3] Running QCI-GXC + MADNESS MRA-PNO + Tequila (BIO-QCI-03)...")
    ddg_kcal, _ = compute_epigenetic_ddg(artifact_root=args.artifact_root)

    # Stage 2: Load QuantumGRN dataset and fit Gr-qscGRN
    print(f"\n[Stage 2/3] Loading scRNA-seq dataset: {args.dataset}")
    if args.dataset.exists():
        df = EpigeneticGrQscGRN.load_quantumgrn_dataset(args.dataset)
        source_label = str(args.dataset)
    else:
        print("  -> Dataset file not found; using synthetic 7-gene NF-kB fallback.")
        df = make_fallback_nfkb_df()
        source_label = "synthetic_nfkb_7gene"

    model = EpigeneticGrQscGRN(rank_k=args.rank_k, edge_threshold=0.15)
    model.fit(df, n_qfim_steps=args.qfim_steps)
    tf_gene = args.tf if args.tf is not None else model.genes[0]
    if tf_gene not in model.genes:
        raise ValueError(f"TF '{tf_gene}' not found in dataset genes: {model.genes}")
    tf_idx = model.genes.index(tf_gene)
    target_list = [t.strip() for t in args.targets.split(",") if t.strip()] if args.targets else None

    # Stage 3: Pipe ddG_bind into Lüders-Jeffrey subspace conditioning
    print(f"[Stage 3/3] Applying Lüders-Jeffrey epigenetic perturbation on Gr_C({model.frame_W.shape[0]}, {model.frame_W.shape[1]})...")
    res = model.epigenetic_perturbation_jeffrey(
        tf_gene=tf_gene,
        ddg_kcal_mol=ddg_kcal,
        target_genes=target_list,
        tf_conc_ratio=args.conc_ratio,
        hill_n=args.hill_n,
        temp_k=args.temp_k,
    )
    elapsed_ms = (time.perf_counter() - t0) * 1000.0
    ended_at = datetime.now(timezone.utc).isoformat()

    print_perturbation_table(model, res, tf_idx)
    print(f"Completed multiscale pipeline in {elapsed_ms:.1f} ms.")

    if args.json_out:
        payload = {
            "dataset": source_label,
            "tf_gene": res.tf_gene,
            "target_genes": target_list,
            "ddg_kcal_mol": res.ddg_kcal_mol,
            "kd_ratio": res.kd_ratio,
            "occupancy_ratio": res.occupancy_ratio,
            "jeffrey_efficiency": res.jeffrey_efficiency,
            "stiefel_error": res.stiefel_error,
            "elapsed_ms": elapsed_ms,
            "delta_expression": res.delta_expression,
        }
        args.json_out.write_text(json.dumps(payload, indent=2))
        print(f"Wrote JSON summary to {args.json_out}")

    if args.prov_out:
        prov_doc = build_multiscale_prov_earl_graph(
            dataset_label=source_label,
            artifact_root=str(args.artifact_root) if args.artifact_root else None,
            tf_gene=res.tf_gene,
            target_genes=target_list,
            ddg_kcal_mol=res.ddg_kcal_mol,
            kd_ratio=res.kd_ratio,
            occupancy_ratio=res.occupancy_ratio,
            jeffrey_efficiency=res.jeffrey_efficiency,
            stiefel_error=res.stiefel_error,
            rank_k=model.frame_W.shape[0],
            n_genes=model.frame_W.shape[1],
            elapsed_ms=elapsed_ms,
            delta_expression=res.delta_expression,
            started_at=started_at,
            ended_at=ended_at,
        )
        write_prov_earl_jsonld(args.prov_out, prov_doc)
        print(f"Wrote W3C PROV-O / EARL JSON-LD to {args.prov_out}")

if __name__ == "__main__":
    main()
