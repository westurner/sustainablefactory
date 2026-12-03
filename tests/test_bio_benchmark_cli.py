"""
Tests for `sustainablefactory.bio.benchmark_cli` (named benchmark functions,
argparse CLI options, JSON export, and Markdown table formatting).
"""
import json
from pathlib import Path

from sustainablefactory.bio.benchmark_cli import (
    build_parser,
    format_markdown_summary,
    main,
    run_streamline_summary,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
DREAM_ROOT = REPO_ROOT / ".tmp" / "dream_data"


def test_benchmark_cli_argparse_options():
    parser = build_parser()
    args = parser.parse_args(
        ["--suite", "kgc", "--data-root", ".tmp/dream_data", "--budgets", "10", "25", "--markdown"]
    )
    assert args.suite == "kgc"
    assert args.data_root == Path(".tmp/dream_data")
    assert args.budgets == [10, 25]
    assert args.markdown is True


def test_benchmark_cli_streamline_markdown_and_json_out(tmp_path, capsys):
    json_path = tmp_path / "streamline.json"
    rc = main(["--suite", "streamline", "--markdown", "--json-out", str(json_path)])
    assert rc == 0
    assert json_path.exists()

    payload = json.loads(json_path.read_text(encoding="utf-8"))
    assert set(payload["streamline"].keys()) == {
        "1ch_phase_only",
        "3ch_plucker_mpemba",
        "6ch_dual_schubert_mpemba",
    }
    assert payload["streamline"]["3ch_plucker_mpemba"]["kendall_tau"] > 0.90

    captured = capsys.readouterr().out
    assert "### STREAMLINE" in captured
    assert "6ch_dual_schubert_mpemba" in captured


def test_benchmark_cli_dream3_and_kgc_suites(tmp_path):
    d3_json = tmp_path / "dream3.json"
    assert main(["--suite", "dream3", "--data-root", str(DREAM_ROOT), "--json-out", str(d3_json)]) == 0
    d3_data = json.loads(d3_json.read_text(encoding="utf-8"))["dream3"]
    assert len(d3_data["networks"]) == 5
    assert d3_data["mean_auroc"] > 0.80

    kgc_json = tmp_path / "kgc.json"
    assert main(["--suite", "kgc", "--data-root", str(DREAM_ROOT), "--json-out", str(kgc_json)]) == 0
    kgc_data = json.loads(kgc_json.read_text(encoding="utf-8"))["kgc"]
    assert kgc_data["Bundle-QCI-GraphRAG"]["mrr_filtered"] > kgc_data["Cosine-RAG"]["mrr_filtered"]
    md = format_markdown_summary({"streamline": run_streamline_summary(), "kgc": kgc_data})
    assert "### BEELINE-KGC" in md
