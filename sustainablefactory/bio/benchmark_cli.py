"""
Reproducible CLI (`python3 -m sustainablefactory.bio.benchmark_cli`) to generate
and validate all summary tables in Paper 2 (`DREAM3`, `DREAM4`, `DREAM5`,
`STREAMLINE` 1/3/6-ch trajectories, `BEELINE-KGC`, and `GR_ACTIVE_DPP` /
`GR_ONLINE_*` benchmarks).
"""
from __future__ import annotations

import argparse
import json
from dataclasses import asdict
from pathlib import Path
from typing import Sequence

from sustainablefactory.bio.dream_grassmann_grn import (
    extract_open_access_dream_datasets,
    solve_dream3_network,
    solve_dream4_network,
    solve_dream5_network,
)
from sustainablefactory.bio.online_grassmann_grn import (
    run_active_qfim_dpp_dream4,
    run_online_contrastive_bundle_kgc,
    run_online_hedge_dream5,
    run_online_jeffrey_adaptive_bg_dream5,
)
from sustainablefactory.bio.qci_graphrag_kgc import run_beeline_kgc_benchmark_on_dream4
from sustainablefactory.bio.trajectory_benchmarks import (
    evaluate_dream4_causalbench_and_beeline,
    run_beeline_bifurcation_trajectory_benchmark,
)

DREAM3_NETWORKS = (
    "InSilicoSize50-Ecoli1",
    "InSilicoSize50-Ecoli2",
    "InSilicoSize50-Yeast1",
    "InSilicoSize50-Yeast2",
    "InSilicoSize50-Yeast3",
)


def run_dream3_summary(dream3_dir: Path) -> dict:
    """Runs all 5 DREAM3 InSilicoSize50 networks and returns per-network + mean metrics."""
    rows = []
    for net in DREAM3_NETWORKS:
        res = solve_dream3_network(
            dream3_dir / f"{net}_knockouts.tsv",
            dream3_dir / f"{net}_goldstandard.tsv",
        )
        rows.append(
            {
                "network": res.network,
                "auroc": round(res.auroc, 4),
                "aupr": round(res.aupr, 4),
                "runtime_ms": round(res.runtime_ms, 2),
            }
        )
    return {
        "networks": rows,
        "mean_auroc": round(sum(r["auroc"] for r in rows) / len(rows), 4),
        "mean_aupr": round(sum(r["aupr"] for r in rows) / len(rows), 4),
    }


def run_dream4_summary(dream4_dir: Path) -> dict:
    """Runs all 5 DREAM4 insilico_size100 networks plus CausalBench/BEELINE summaries."""
    rows = []
    for i in range(1, 6):
        res = solve_dream4_network(
            dream4_dir / f"insilico_size100_{i}",
            dream4_dir / f"insilico_size100_{i}_goldstandard.tsv",
        )
        rows.append(
            {
                "network": res.network,
                "auroc": round(res.auroc, 4),
                "aupr": round(res.aupr, 4),
                "runtime_ms": round(res.runtime_ms, 2),
            }
        )
    cb_list, bl_list = evaluate_dream4_causalbench_and_beeline(dream4_dir)
    return {
        "networks": rows,
        "mean_auroc": round(sum(r["auroc"] for r in rows) / len(rows), 4),
        "mean_aupr": round(sum(r["aupr"] for r in rows) / len(rows), 4),
        "causalbench_mean_w1": round(sum(c.mean_wasserstein_1 for c in cb_list) / len(cb_list), 4),
        "causalbench_mean_f1": round(sum(c.interventional_f1 for c in cb_list) / len(cb_list), 4),
        "beeline_mean_epr": round(sum(b.early_precision_ratio for b in bl_list) / len(bl_list), 2),
        "beeline_mean_aupr_ratio": round(sum(b.aupr_ratio for b in bl_list) / len(bl_list), 2),
    }


def run_dream5_summary(dream5_dir: Path, nets: Sequence[int] = (1, 3, 4)) -> dict:
    """Runs genome-scale DREAM5 networks (`Network1`, `Network3`, `Network4`)."""
    rows = []
    for num in nets:
        res = solve_dream5_network(dream5_dir, num)
        rows.append(
            {
                "network": res.network,
                "n_genes": res.n_genes,
                "n_tfs": res.n_tfs,
                "auroc": round(res.auroc, 4),
                "aupr": round(res.aupr, 4),
                "runtime_ms": round(res.runtime_ms, 2),
            }
        )
    return {
        "networks": rows,
        "mean_auroc": round(sum(r["auroc"] for r in rows) / len(rows), 4),
        "mean_aupr": round(sum(r["aupr"] for r in rows) / len(rows), 4),
    }


def run_streamline_summary(n_steps: int = 81, t_bif_true: float = 0.50, seed: int = 42) -> dict:
    """Runs 1-ch, 3-ch, and 6-ch Dual-Schubert STREAMLINE trajectory benchmarks."""
    reports = run_beeline_bifurcation_trajectory_benchmark(
        n_steps=n_steps, t_bif_true=t_bif_true, seed=seed
    )
    return {name: asdict(rep) for name, rep in reports.items()}


def run_beeline_kgc_summary(dream4_dir: Path, test_frac: float = 0.20, seed: int = 42) -> dict:
    """Runs BEELINE-KGC filtered MRR / Hits@1/3/10 ranking on DREAM4 80/20 splits."""
    reports = run_beeline_kgc_benchmark_on_dream4(dream4_dir, test_frac=test_frac, seed=seed)
    return {name: asdict(rep) for name, rep in reports.items()}


def run_online_active_summary(
    dream4_dir: Path,
    dream5_dir: Path,
    budgets: Sequence[int] = (15, 30, 50),
    seed: int = 42,
) -> dict:
    """Runs GR_ACTIVE_DPP, GR_ONLINE_HEDGE, GR_ONLINE_JEFFREY, and GR_ONLINE_BUNDLE."""
    dpp_pts = [
        asdict(p) for p in run_active_qfim_dpp_dream4(dream4_dir, budgets=tuple(budgets), seed=seed)
    ]
    hedge_net3 = asdict(run_online_hedge_dream5(dream5_dir, net_num=3))
    jeffrey_net3 = asdict(run_online_jeffrey_adaptive_bg_dream5(dream5_dir, net_num=3))
    bundle_kgc = asdict(run_online_contrastive_bundle_kgc(dream4_dir, seed=seed))
    return {
        "gr_active_dpp": dpp_pts,
        "gr_online_hedge_net3": hedge_net3,
        "gr_online_jeffrey_net3": jeffrey_net3,
        "gr_online_bundle_kgc": bundle_kgc,
    }


def format_markdown_summary(results: dict) -> str:
    """Formats benchmark results into compact Markdown tables."""
    lines: list[str] = []
    if "streamline" in results:
        lines.append("### STREAMLINE (1-ch vs 3-ch vs 6-ch Dual-Schubert)")
        lines.append("| Method | Kendall tau | Spearman rho | |dt_bif| | Saddle Speed |")
        lines.append("| :--- | ---: | ---: | ---: | ---: |")
        for name, rep in results["streamline"].items():
            lines.append(
                f"| `{name}` | `{rep['kendall_tau']:.4f}` | `{rep['spearman_rho']:.4f}` "
                f"| `{rep['bifurcation_time_error']:.4f}` | `{rep['saddle_min_speed']:.4f}` |"
            )
        lines.append("")
    if "dream3" in results:
        d3 = results["dream3"]
        lines.append(
            f"### DREAM3 Mean: AUROC=`{d3['mean_auroc']:.4f}`, AUPR=`{d3['mean_aupr']:.4f}`\n"
        )
    if "dream4" in results:
        d4 = results["dream4"]
        lines.append(
            f"### DREAM4 Mean: AUROC=`{d4['mean_auroc']:.4f}`, AUPR=`{d4['mean_aupr']:.4f}`, "
            f"EPR=`{d4['beeline_mean_epr']:.2f}x`, W1=`{d4['causalbench_mean_w1']:.4f}`\n"
        )
    if "dream5" in results:
        d5 = results["dream5"]
        lines.append(
            f"### DREAM5 Mean: AUROC=`{d5['mean_auroc']:.4f}`, AUPR=`{d5['mean_aupr']:.4f}`\n"
        )
    if "kgc" in results:
        lines.append("### BEELINE-KGC (DREAM4 80/20)")
        lines.append("| Method | MRR | Hits@1 | Hits@10 | DirAcc |")
        lines.append("| :--- | ---: | ---: | ---: | ---: |")
        for name, rep in results["kgc"].items():
            lines.append(
                f"| `{name}` | `{rep['mrr_filtered']:.4f}` | `{rep['hits_at_1']:.4f}` "
                f"| `{rep['hits_at_10']:.4f}` | `{rep['directionality_flip_acc']:.4f}` |"
            )
        lines.append("")
    if "online" in results:
        lines.append("### GR_ACTIVE_DPP (DREAM4)")
        lines.append("| Budget | Random AUROC/AUPR | Active DPP AUROC/AUPR |")
        lines.append("| ---: | :---: | :---: |")
        for pt in results["online"]["gr_active_dpp"]:
            lines.append(
                f"| `{pt['budget']}` | `{pt['random_auroc']:.4f}` / `{pt['random_aupr']:.4f}` "
                f"| `{pt['active_dpp_auroc']:.4f}` / `{pt['active_dpp_aupr']:.4f}` |"
            )
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="python3 -m sustainablefactory.bio.benchmark_cli",
        description="Reproduce and validate Paper 2 DREAM3/4/5, STREAMLINE, BEELINE-KGC, and GR_ONLINE_* tables.",
    )
    parser.add_argument(
        "--suite",
        choices=("all", "dream3", "dream4", "dream5", "streamline", "kgc", "online"),
        default="all",
        help="Benchmark suite to run (default: all).",
    )
    parser.add_argument(
        "--data-root",
        type=Path,
        default=Path(".tmp/dream_data"),
        help="Root directory containing DREAM3/DREAM4/DREAM5 extracted data.",
    )
    parser.add_argument(
        "--budgets",
        type=int,
        nargs="+",
        default=[15, 30, 50],
        help="Active knockout budgets for GR_ACTIVE_DPP (default: 15 30 50).",
    )
    parser.add_argument(
        "--json-out",
        type=Path,
        default=None,
        help="Optional path to write full JSON benchmark report.",
    )
    parser.add_argument(
        "--markdown",
        action="store_true",
        help="Print Markdown summary tables to stdout.",
    )
    return parser


def main(argv: Sequence[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    suite = args.suite
    root = args.data_root
    results: dict = {}

    if suite in ("all", "streamline"):
        results["streamline"] = run_streamline_summary()
    if suite in ("all", "dream3"):
        d3 = extract_open_access_dream_datasets("DREAM3", root / "DREAM3" / "EXP")
        results["dream3"] = run_dream3_summary(d3)
    if suite in ("all", "dream4"):
        d4 = extract_open_access_dream_datasets("DREAM4", root / "DREAM4" / "EXP")
        results["dream4"] = run_dream4_summary(d4)
    if suite in ("all", "dream5"):
        d5 = extract_open_access_dream_datasets("DREAM5", root / "DREAM5" / "EXP")
        results["dream5"] = run_dream5_summary(d5)
    if suite in ("all", "kgc"):
        d4 = extract_open_access_dream_datasets("DREAM4", root / "DREAM4" / "EXP")
        results["kgc"] = run_beeline_kgc_summary(d4)
    if suite in ("all", "online"):
        d4 = extract_open_access_dream_datasets("DREAM4", root / "DREAM4" / "EXP")
        d5 = extract_open_access_dream_datasets("DREAM5", root / "DREAM5" / "EXP")
        results["online"] = run_online_active_summary(d4, d5, budgets=args.budgets)

    if args.json_out is not None:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        args.json_out.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")

    if args.markdown:
        print(format_markdown_summary(results))
    else:
        print(json.dumps(results, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
