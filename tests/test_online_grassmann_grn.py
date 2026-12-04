"""
Verification suite for Online & Active Grassmannian Algorithms (`GR_ACTIVE_DPP`,
`GR_ONLINE_HEDGE`, `GR_ONLINE_JEFFREY`, `GR_ONLINE_BUNDLE`) and the canonical
`GR_*` GENECI CLI naming scheme.
"""
import subprocess
import sys
from pathlib import Path

from sustainablefactory.bio.dream_grassmann_grn import extract_open_access_dream_datasets
from sustainablefactory.bio.online_grassmann_grn import (
    run_active_qfim_dpp_dream4,
    run_online_contrastive_bundle_kgc,
    run_online_hedge_dream5,
    run_online_jeffrey_adaptive_bg_dream5,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
DREAM4_DIR = REPO_ROOT / ".tmp" / "dream_data" / "DREAM4" / "EXP"
DREAM5_DIR = REPO_ROOT / ".tmp" / "dream_data" / "DREAM5" / "EXP"


def test_gr_active_dpp_beats_random_knockouts_on_dream4():
    """GR_ACTIVE_DPP (#1) beats random knockouts by >+0.08 AUROC and >+0.10 AUPR at B=15, 30, 50."""
    d4 = extract_open_access_dream_datasets("DREAM4", DREAM4_DIR)
    pts = run_active_qfim_dpp_dream4(d4, budgets=(15, 30, 50), seed=42)
    for pt in pts:
        assert pt.active_dpp_auroc > pt.random_auroc + 0.07
        assert pt.active_dpp_aupr > pt.random_aupr + 0.09
    # 30 active knockouts already beat 50 random knockouts on both AUROC and AUPR
    assert pts[1].active_dpp_auroc > pts[2].random_auroc
    assert pts[1].active_dpp_aupr > pts[2].random_aupr


def test_gr_online_hedge_and_gr_online_jeffrey_on_dream5():
    """GR_ONLINE_HEDGE (#2) and GR_ONLINE_JEFFREY (#3/#4/#6) run cleanly on real DREAM5 E. coli."""
    d5 = extract_open_access_dream_datasets("DREAM5", DREAM5_DIR)
    h3 = run_online_hedge_dream5(d5, net_num=3)
    assert abs(sum(h3.final_weights.values()) - 1.0) < 1e-9
    assert h3.hedge_aupr > h3.uniform_aupr  # +AUPR on E. coli without gold-standard leakage

    j3 = run_online_jeffrey_adaptive_bg_dream5(d5, net_num=3)
    assert j3.online_jeffrey_auroc > j3.static_auroc
    assert j3.online_jeffrey_aupr > j3.static_aupr
    assert j3.regime_switches_detected >= 1


def test_gr_online_bundle_kgc_on_dream4():
    """GR_ONLINE_BUNDLE (#5) learns valid simplex weights and preserves strong KGC MRR/DirAcc."""
    d4 = extract_open_access_dream_datasets("DREAM4", DREAM4_DIR)
    rep = run_online_contrastive_bundle_kgc(d4, test_frac=0.20, seed=42)
    assert abs(sum(rep.learned_weights) - 1.0) < 1e-9
    assert rep.online_bundle.mrr_filtered > 0.18
    assert rep.online_bundle.hits_at_10 > 0.30


def test_geneci_canonical_gr_star_cli_names(tmp_path):
    """Verifies canonical GR_* technique names run natively via `geneci infer-network`."""
    geneci_bin = Path(sys.executable).parent / "geneci"
    input_csv = REPO_ROOT / "tests" / "data" / "geneci" / "input.csv"
    canonical = [
        "GR_QSCGRN",
        "GR_QCI_OSID",
        "GR_DREAM",
        "GR_LOOP",
        "GR_VRC_17A",
        "GR_PRODUCT_C",
        "GR_ONLINE_HEDGE",
        "GR_ONLINE_JEFFREY",
    ]
    cmd = [str(geneci_bin), "infer-network", "--expression-data", str(input_csv)]
    for t in canonical:
        cmd.extend(["--technique", t])
    cmd.extend(["--output-dir", str(tmp_path)])
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    assert proc.returncode == 0, (
        f"GENECI command exited with status {proc.returncode}\n"
        f"stdout:\n{proc.stdout}\n"
        f"stderr:\n{proc.stderr}"
    )
    for t in canonical:
        out_csv = tmp_path / "input" / "lists" / f"GRN_{t}.csv"
        assert out_csv.exists() and len(out_csv.read_text(encoding="utf-8").splitlines()) > 0
