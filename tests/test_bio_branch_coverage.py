"""
Focused branch-coverage suite closing edge-case, error-handling, and CLI formatting
branches across `sustainablefactory.bio.{grn_kgc_metrics, benchmark_cli, geneci_adapter,
dream_grassmann_grn, trajectory_benchmarks}`.
"""
from pathlib import Path
from unittest.mock import patch

import numpy as np
import pandas as pd
import pytest

from sustainablefactory.bio import benchmark_cli
from sustainablefactory.bio.dream_grassmann_grn import (
    _dyngenie3_extratrees_jacobian,
    _load_gold_standard_matrix,
    _rank_normalize_offdiag,
    _read_dream_tsv,
    _timeseries_ggkba_decay_jacobian,
    _timeseries_grc_phase_velocity_dir,
    compute_auroc_aupr,
    extract_open_access_dream_datasets,
    grassmann_resolvent_deconvolution,
    write_dream_submission,
)
from sustainablefactory.bio.geneci_adapter import infer_geneci_network
from sustainablefactory.bio.grn_kgc_metrics import (
    compute_beeline_kgc_metrics,
    compute_beeline_metrics,
    compute_streamline_metrics,
)


def test_grn_kgc_metrics_degenerate_and_tie_branches():
    # Degenerate all-zero / all-one labels
    bl0 = compute_beeline_metrics(np.zeros(4, dtype=int), np.array([0.1, 0.2, 0.3, 0.4]))
    assert bl0.auroc == 0.5 and bl0.aupr == 0.0

    # Constant pred_t -> NaN Kendall/Spearman coerced to 0.0
    st = compute_streamline_metrics(
        true_t=np.linspace(0, 1, 5),
        pred_t=np.ones(5),
        true_bif_t=0.5,
        pred_bif_t=0.5,
        saddle_min_speed=1.0,
        elapsed_ms=1.0,
        n_steps=5,
    )
    assert st.kendall_tau == 0.0 and st.spearman_rho == 0.0

    # Empty test_edges
    empty_kgc = compute_beeline_kgc_metrics([], set(), np.zeros((3, 3)))
    assert empty_kgc.n_test_triples == 0 and empty_kgc.mrr_filtered == 0.0

    # Ties + node_in_degrees=None + symmetric edge (t, h) in all_true_edges
    mat = np.full((4, 4), 0.5)
    np.fill_diagonal(mat, -1e9)
    tied_kgc = compute_beeline_kgc_metrics(
        test_edges=[(0, 1)],
        all_true_edges={(0, 1), (1, 0)},
        score_matrix=mat,
        node_in_degrees=None,
    )
    assert 0.0 < tied_kgc.mrr_filtered <= 1.0
    assert tied_kgc.directionality_flip_acc == 1.0


def test_dream_grassmann_grn_edge_branches(tmp_path):
    # compute_auroc_aupr degenerate branch
    assert compute_auroc_aupr(np.zeros(5), np.arange(5, dtype=float)) == (0.5, 0.0)

    # grassmann_resolvent_deconvolution zero matrix & non-zero matrix
    z3 = np.zeros((3, 3))
    assert np.allclose(grassmann_resolvent_deconvolution(z3), z3)
    m3 = np.array([[0.0, 1.0, 0.5], [0.0, 0.0, 1.0], [0.0, 0.0, 0.0]])
    assert grassmann_resolvent_deconvolution(m3, alpha=0.5).shape == (3, 3)

    # _rank_normalize_offdiag 1x1 empty off-diagonal
    assert _rank_normalize_offdiag(np.array([[1.0]])).shape == (1, 1)

    # extract_open_access_dream_datasets unsupported DB
    with pytest.raises(ValueError, match="Unsupported database"):
        extract_open_access_dream_datasets("DREAM99", tmp_path)

    # _read_dream_tsv comma-decimal without alpha strain column
    tsv = tmp_path / "comma.tsv"
    tsv.write_text("G1\tG2\n0,5\t1,25\n1,0\t0,25\n", encoding="utf-8")
    df = _read_dream_tsv(tsv)
    assert list(df.columns) == ["G1", "G2"]
    assert abs(df.iloc[0, 0] - 0.5) < 1e-12

    # _load_gold_standard_matrix skips short/comment lines
    gs_f = tmp_path / "gs.tsv"
    gs_f.write_text("short_line\nG1\tG2\t1\nG2\tG1\t0\n", encoding="utf-8")
    gs = _load_gold_standard_matrix(gs_f, ["G1", "G2"])
    assert gs[0, 1] == 1 and gs[1, 0] == 0

    # Empty / short timeseries files return zero matrices cleanly
    ts_empty = tmp_path / "empty_ts.tsv"
    ts_empty.write_text("Time\tG1\tG2\n\n0\t1.0\n", encoding="utf-8")
    assert np.allclose(_timeseries_ggkba_decay_jacobian(ts_empty, 2), 0.0)
    assert np.allclose(_dyngenie3_extratrees_jacobian(ts_empty, 2, n_estimators=5), 0.0)
    assert np.allclose(_timeseries_grc_phase_velocity_dir(ts_empty, 2), 0.0)

    # write_dream_submission without tf_indices
    sub_out = write_dream_submission(["G1", "G2"], np.array([[0.0, 0.9], [0.2, 0.0]]), tmp_path / "sub.tsv")
    assert len(sub_out.read_text(encoding="utf-8").splitlines()) == 2


def test_geneci_adapter_error_and_small_sample_branches(tmp_path):
    csv_path = tmp_path / "tiny.csv"
    pd.DataFrame({"S1": [1.0, 2.0, 0.5], "S2": [2.0, 1.0, 1.5]}, index=["G1", "G2", "G3"]).to_csv(csv_path)

    with pytest.raises(ValueError, match="Unsupported Grassmannian technique"):
        infer_geneci_network(csv_path, "INVALID_TECH", tmp_path)

    # n_samples = 2 triggers correlation fallback in GR_QCI_OSID
    out = infer_geneci_network(csv_path, "GR_QCI_OSID", tmp_path)
    assert out.exists() and out.name == "GRN_GR_QCI_OSID.csv"

    # In-process coverage of all canonical GR_* branches on 6-sample matrix
    rng = np.random.default_rng(11)
    df6 = pd.DataFrame(rng.standard_normal((5, 6)), index=[f"G{i}" for i in range(5)])
    csv6 = tmp_path / "six.csv"
    df6.to_csv(csv6)
    for tech in ("GR_QSCGRN", "GR_QCI_OSID", "GR_DREAM", "GR_LOOP", "GR_VRC_17A", "GR_PRODUCT_C"):
        p = infer_geneci_network(csv6, tech, tmp_path / "out6")
        assert p.exists() and len(p.read_text(encoding="utf-8").splitlines()) > 0


def test_benchmark_cli_all_format_and_dispatch_branches(tmp_path, capsys):
    # Test format_markdown_summary across all 6 keys simultaneously
    mock_results = {
        "streamline": {
            "3ch_plucker_mpemba": {
                "kendall_tau": 0.96,
                "spearman_rho": 0.99,
                "bifurcation_time_error": 0.0125,
                "saddle_min_speed": 10.8,
            }
        },
        "dream3": {"mean_auroc": 0.8238, "mean_aupr": 0.5064},
        "dream4": {
            "mean_auroc": 0.8578,
            "mean_aupr": 0.4043,
            "beeline_mean_epr": 21.64,
            "causalbench_mean_w1": 0.3390,
        },
        "dream5": {"mean_auroc": 0.6793, "mean_aupr": 0.1460},
        "kgc": {
            "Bundle-QCI-GraphRAG": {
                "mrr_filtered": 0.1914,
                "hits_at_1": 0.1139,
                "hits_at_10": 0.3498,
                "directionality_flip_acc": 0.5794,
            }
        },
        "online": {
            "gr_active_dpp": [
                {
                    "budget": 30,
                    "random_auroc": 0.6858,
                    "random_aupr": 0.1686,
                    "active_dpp_auroc": 0.7970,
                    "active_dpp_aupr": 0.3219,
                }
            ]
        },
    }
    md = benchmark_cli.format_markdown_summary(mock_results)
    for hdr in ("### STREAMLINE", "### DREAM3", "### DREAM4", "### DREAM5", "### BEELINE-KGC", "### GR_ACTIVE_DPP"):
        assert hdr in md

    # Test --suite all dispatch cleanly with fast mocked runners
    with (
        patch.object(benchmark_cli, "extract_open_access_dream_datasets", return_value=tmp_path),
        patch.object(benchmark_cli, "run_dream3_summary", return_value=mock_results["dream3"]),
        patch.object(benchmark_cli, "run_dream4_summary", return_value=mock_results["dream4"]),
        patch.object(benchmark_cli, "run_dream5_summary", return_value=mock_results["dream5"]),
        patch.object(benchmark_cli, "run_beeline_kgc_summary", return_value=mock_results["kgc"]),
        patch.object(benchmark_cli, "run_online_active_summary", return_value=mock_results["online"]),
    ):
        rc = benchmark_cli.main(["--suite", "all", "--markdown"])
        assert rc == 0
        out = capsys.readouterr().out
        assert "### GR_ACTIVE_DPP" in out

    # Cover run_dream4_summary, run_dream5_summary, run_online_active_summary bodies cleanly
    from sustainablefactory.bio.dream_grassmann_grn import DreamBenchmarkResult
    from sustainablefactory.bio.grn_kgc_metrics import BeelineKgcReport, BeelineReport, CausalBenchReport
    from sustainablefactory.bio.online_grassmann_grn import (
        ActiveDppBudgetPoint,
        OnlineBundleKgcReport,
        OnlineHedgeReport,
        OnlineJeffreyReport,
    )

    dummy_dr = DreamBenchmarkResult("D", "N", 10, 5, 10, 90, 0.85, 0.40, 12.0, [])
    dummy_cb = CausalBenchReport(0.3, 0.3, 0.4, 0.4, 0.4)
    dummy_bl = BeelineReport(0.85, 0.40, 20.0, 0.44, 21.0, 10, 0.02)
    dummy_kgc = BeelineKgcReport(0.2, 0.1, 0.2, 0.35, 0.15, 0.25, 0.6, 20)
    with (
        patch.object(benchmark_cli, "solve_dream4_network", return_value=dummy_dr),
        patch.object(benchmark_cli, "evaluate_dream4_causalbench_and_beeline", return_value=([dummy_cb], [dummy_bl])),
        patch.object(benchmark_cli, "solve_dream5_network", return_value=dummy_dr),
        patch.object(benchmark_cli, "run_active_qfim_dpp_dream4", return_value=[ActiveDppBudgetPoint(15, 0.6, 0.1, 0.7, 0.3)]),
        patch.object(benchmark_cli, "run_online_hedge_dream5", return_value=OnlineHedgeReport("N3", 0.6, 0.1, 0.6, 0.12, {})),
        patch.object(benchmark_cli, "run_online_jeffrey_adaptive_bg_dream5", return_value=OnlineJeffreyReport("N3", 0.6, 0.07, 0.61, 0.09, 2)),
        patch.object(benchmark_cli, "run_online_contrastive_bundle_kgc", return_value=OnlineBundleKgcReport(dummy_kgc, dummy_kgc, (0.6, 0.2, 0.2))),
    ):
        assert benchmark_cli.run_dream4_summary(tmp_path)["mean_auroc"] == 0.85
        assert benchmark_cli.run_dream5_summary(tmp_path)["mean_auroc"] == 0.85
        assert "gr_active_dpp" in benchmark_cli.run_online_active_summary(tmp_path, tmp_path)
    # Also cover format_markdown_summary with empty dict (false branch of every if)
    assert benchmark_cli.format_markdown_summary({}) == "\n"
