"""
`DRM-4` Verification Suite:
  - End-to-end DREAM3 (InSilicoSize50, 5 networks), DREAM4 (insilico_size100, 5 networks),
    and genome-scale DREAM5 (Network1 1,643 genes, Network3 E. coli 4,511 genes,
    Network4 S. cerevisiae 5,950 genes) Grassmannian GRN benchmarks.
  - Official DREAM5 3-column submission schema audit (TF-only, no self-loops, descending).
  - Native `geneci` CLI integration (`GR_QSCGRN`, `GR_QCI_OSID`, `GR_DREAM`).
"""
import subprocess
import sys
from pathlib import Path

import pytest

from sustainablefactory.bio.dream_grassmann_grn import (
    extract_open_access_dream_datasets,
    solve_dream3_network,
    solve_dream4_network,
    solve_dream5_network,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
DREAM_ROOT = REPO_ROOT / ".tmp" / "dream_data"


@pytest.fixture(scope="module")
def dream_dirs():
    d3 = extract_open_access_dream_datasets("DREAM3", DREAM_ROOT / "DREAM3" / "EXP")
    d4 = extract_open_access_dream_datasets("DREAM4", DREAM_ROOT / "DREAM4" / "EXP")
    d5 = extract_open_access_dream_datasets("DREAM5", DREAM_ROOT / "DREAM5" / "EXP")
    return d3, d4, d5


def test_dream3_insilico_size50_all_five_networks(dream_dirs):
    d3, _, _ = dream_dirs
    nets = [
        "InSilicoSize50-Ecoli1",
        "InSilicoSize50-Ecoli2",
        "InSilicoSize50-Yeast1",
        "InSilicoSize50-Yeast2",
        "InSilicoSize50-Yeast3",
    ]
    results = [
        solve_dream3_network(d3 / f"{net}_knockouts.tsv", d3 / f"{net}_goldstandard.tsv")
        for net in nets
    ]
    mean_auroc = sum(r.auroc for r in results) / len(results)
    mean_aupr = sum(r.aupr for r in results) / len(results)
    assert results[0].auroc > 0.90  # Ecoli1
    assert mean_auroc > 0.80
    assert mean_aupr > 0.45


#@mark("slow")
def test_dream4_insilico_size100_all_five_networks(dream_dirs):
    _, d4, _ = dream_dirs
    results = [
        solve_dream4_network(
            d4 / f"insilico_size100_{i}",
            d4 / f"insilico_size100_{i}_goldstandard.tsv",
        )
        for i in range(1, 6)
    ]
    mean_auroc = sum(r.auroc for r in results) / len(results)
    mean_aupr = sum(r.aupr for r in results) / len(results)
    assert results[0].auroc > 0.91  # insilico_size100_1 (0.9163)
    assert mean_auroc > 0.85        # DRM-LOOP mean AUROC (0.8575 vs 0.8308 baseline)
    assert mean_aupr > 0.39         # DRM-LOOP mean AUPR (0.4027 vs 0.3529 baseline)


def test_dream5_genome_scale_networks_and_submission_schema(dream_dirs, tmp_path):
    _, _, d5 = dream_dirs
    sub_net1 = tmp_path / "DREAM5_NetworkInference_Grassmann_Network1.tsv"
    r1 = solve_dream5_network(d5, 1, submission_out=sub_net1)
    r3 = solve_dream5_network(d5, 3)
    r4 = solve_dream5_network(d5, 4)

    assert r1.n_genes == 1643 and r1.auroc > 0.77 and r1.aupr > 0.26
    assert r3.n_genes == 4511 and r3.auroc > 0.68 and r3.aupr > 0.13
    assert r4.n_genes == 5950 and r4.auroc > 0.55 and r4.aupr > 0.027

    # Verify official DREAM5 submission schema: TF-only, no self-loops, descending scores
    tfs = set((d5 / "net1_transcription_factors.tsv").read_text(encoding="utf-8").splitlines())
    lines = sub_net1.read_text(encoding="utf-8").splitlines()[:200]
    assert len(lines) == 200
    prev_score = float("inf")
    for line in lines:
        reg, tgt, sc_str = line.split("\t")
        sc = float(sc_str)
        assert reg in tfs
        assert reg != tgt
        assert sc <= prev_score + 1e-12
        prev_score = sc


def test_geneci_cli_native_grassmannian_techniques(tmp_path):
    """Runs `geneci infer-network` with GR_QSCGRN, GR_QCI_OSID, and GR_DREAM."""
    geneci_bin = Path(sys.executable).parent / "geneci"
    input_csv = REPO_ROOT / "tests" / "data" / "geneci" / "input.csv"
    assert geneci_bin.exists(), f"Missing geneci CLI at {geneci_bin}"
    assert input_csv.exists(), f"Missing GENECI example CSV at {input_csv}"

    proc = subprocess.run(
        [
            str(geneci_bin),
            "infer-network",
            "--expression-data",
            str(input_csv),
            "--technique",
            "GR_QSCGRN",
            "--technique",
            "GR_QCI_OSID",
            "--technique",
            "GR_DREAM",
            "--technique",
            "GR_LOOP",
            "--technique",
            "GR_VRC_17A",
            "--technique",
            "GR_PRODUCT_C",
            "--output-dir",
            str(tmp_path),
        ],
        capture_output=True,
        text=True,
        check=False,
    )
    assert proc.returncode == 0, (
        f"GENECI command exited with status {proc.returncode}\n"
        f"stdout:\n{proc.stdout}\n"
        f"stderr:\n{proc.stderr}"
    )
    assert "GR_technique" in proc.stdout
    lists_dir = tmp_path / "input" / "lists"
    for tech in (
        "GR_QSCGRN",
        "GR_QCI_OSID",
        "GR_DREAM",
        "GR_LOOP",
        "GR_VRC_17A",
        "GR_PRODUCT_C",
    ):
        out_csv = lists_dir / f"GRN_{tech}.csv"
        assert out_csv.exists()
        rows = out_csv.read_text(encoding="utf-8").splitlines()
        assert len(rows) > 0
        # Verify headerless 3-column format, no self-loops, descending confidence in (0, 1]
        prev = 1.0 + 1e-9
        for row in rows[:20]:
            r, t, c = row.split(",")
            cv = float(c)
            assert r != t
            assert 0.0 < cv <= prev + 1e-9
            prev = cv
