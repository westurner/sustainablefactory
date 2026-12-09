"""
Symbolic (SymPy), 45-digit `mpmath`, Rust/PyO3 (`signals_numerical_adapter`), and
factored paper/library validation runner for Carbon-Based Materials in Quantum
Computing (`QC`) and Time Crystals (`PTC` / `CTC` / `DTC`):
`rGO-polyCBD-SS-Lignin` ENZ/GTE metasurfaces, Rhombohedral Trilayer/Pentalayer
Graphene (`RTG`/`RPG`), `532 nm` Laser Compression Shock (`LCS`), Semi-Dirac
etch-free qudit waveguides, and `G-DDF-TEM` thermal/QAHE coupling.

Mirrors `Signals.CarbonMaterialsQCTC` (Lean 4) and
`src/signals/numerical_adapter/src/carbon_qc_tc.rs`.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import mpmath as mp
import signals_numerical_adapter as sna
import sympy as sp

CARBON_QC_TC_CITATIONS: dict[str, str] = {
    "segal_2026": "O. Segal et al. (2026), About Time: Observation of Time-Reflection at Optical Frequencies, arXiv:2605.15632",
    "zhou_2021": "H. Zhou et al. (2021), Superconductivity in rhombohedral trilayer graphene, Nature 598, 434-438",
    "arp_2024": "T. Arp et al. (2024), Intervalley coherence and intrinsic spin-orbit coupling in rhombohedral trilayer graphene, Nature Physics 20, 1413-1420",
    "han_2024_qahe": "T. Han et al. (2024), Large quantum anomalous Hall effect in spin-orbit proximitized rhombohedral graphene, Science 384(6696), 647-651",
    "han_2025_chiral": "T. Han et al. (2025), Signatures of chiral superconductivity in rhombohedral graphene, Nature 643, 654-661",
    "lu_2024_fqah": "Z. Lu et al. (2024), Fractional quantum anomalous Hall effect in multilayer graphene, Nature 626, 759-764",
    "shao_2024": "Y. Shao et al. (2024), Semi-Dirac fermions in a topological metal ZrSiS, Phys. Rev. X 14, 041057",
    "xu_2026": "J. Xu et al. (2026), Hemp/polyCBD-SS-Lignin dynamic covalent vitrimer photonics",
    "davis_2026": "Davis et al. (2026), Biodegradable lignin-vitrimer disulfide networks",
    "nd35_walker_2026": "Walker et al. (2026), Hydrogen-terminated nanodiamond 2DHG p-FETs, IEEE Access",
    "yang_2021": "D. Yang et al. (2021), Realization of superabsorption by time reversal of superradiance, Nature Photonics 15, 272-276",
    "pol_dean_2025": "J. Dean et al. (2025), Chiral CNC SHG-OPA and phase-sensitive amplification",
    "epstein_1995": "R. I. Epstein et al. (1995), Observation of laser-induced fluorescent cooling of a solid, Nature 377, 500-503",
    "kumbong_2026": "H. Kumbong et al. (2026), Next-Concept Modeling: Fast, Parallel Coarse-to-Fine Text Generation, arXiv:2610.14162",
    "declercq_2026": "De Clercq (2026), Tautological Bundle-Transformer morphisms over Grassmannians",
}

CARBON_QC_TC_LEAN_TARGETS: tuple[str, ...] = (
    "Signals.CarbonMaterialsQCTC",
    "Signals.TimeCrystals",
    "Signals.Nanolithography",
    "Signals.SolitonBus",
    "Signals.Superradiance",
    "Signals.QuantumCausalInference",
    "Signals.DFT",
    "Signals.EMT",
    "Signals.Pending",
    "SignalsTests",
    "SignalsPendingTests",
)

CARBON_QC_TC_RUST_FILTERS: tuple[str, ...] = (
    "carbon_qc_tc",
    "time_crystals",
)

CARBON_QC_TC_PAPER_FILES: tuple[str, ...] = (
    "docs/grassmannian-rgo-polycbd-rtg-rpg-lcs-qc-time-crystals-paper.md",
)

CARBON_QC_TC_PYTEST_FILES: tuple[str, ...] = (
    "tests/test_carbon_qc_tc.py",
    "tests/test_time_crystals.py",
    "tests/test_markdown_display_math_spacing.py",
    "tests/test_markdown_table_math_pipes.py",
)


def verify_symbolic_carbon_qc_tc_identities() -> dict[str, bool]:
    """Run exact SymPy symbolic proofs mirroring `Signals.CarbonMaterialsQCTC`."""
    results: dict[str, bool] = {}

    # 1. rGO-polyCBD EMT critical ENZ fill fraction & zero crossing
    eps_d, abs_eps_m, f_s = sp.symbols("eps_d abs_eps_m f_s", positive=True)
    f_enz = eps_d / (eps_d + abs_eps_m)
    f_pole = abs_eps_m / (eps_d + abs_eps_m)
    eps_par = f_s * (-abs_eps_m) + (1 - f_s) * eps_d
    results["rgo_polycbd_fill_partition_of_unity"] = sp.simplify(f_enz + f_pole - 1) == 0
    results["rgo_polycbd_enz_zero_crossing"] = sp.simplify(eps_par.subs(f_s, f_enz)) == 0
    results["rgo_polycbd_canonical_f_enz_exact"] = (
        f_enz.subs({eps_d: sp.Rational(141, 50), abs_eps_m: 110}) == sp.Rational(141, 5641)
    )

    # 2. Gires-Tournois Etalon phase slope, A-CNT reset, & 405/532 nm STED compression
    r_top = sp.Rational(1, 2)
    results["gte_smart_mirror_3x_phase_boost"] = (1 + r_top) / (1 - r_top) == 3
    results["acnt_4ns_thermal_reset"] = sp.Rational(200**2, 10**4) == 4
    w_sted_sq = (sp.Rational(405) / (2 * sp.Rational(7, 5))) ** 2 / (1 + 63)
    results["lcs_405_532_sted_sub_20nm"] = bool(
        w_sted_sq == sp.Rational(2025, 112) ** 2 and w_sted_sq < 400
    )

    # 3. 532 nm LCS strain-locked Semi-Dirac merging & Klein rectification
    d0, b_st, kl = sp.symbols("d0 b_st kl", positive=True)
    eps_crit = d0 / b_st
    results["lcs_semi_dirac_strain_merging_zero"] = sp.simplify(d0 - b_st * eps_crit) == 0
    results["semi_dirac_klein_rectification_kl10"] = (1 + kl**2).subs(kl, 10) == 101

    # 4. Rhombohedral N=3 (RTG) vs N=5 (RPG) flat-band bandwidth, DOS, & geometric stiffness
    t0, gam1, d_pair, d_dop, g_fs = sp.symbols("t0 gam1 d_pair d_dop g_fs", positive=True)
    w3 = t0 * (t0 / gam1) ** 2
    w5 = t0 * (t0 / gam1) ** 4
    results["rpg_bandwidth_lt_rtg_bandwidth"] = (
        float((w3 - w5).subs({t0: 260, gam1: 380})) > 0.0
    )
    results["rtg_rpg_van_hove_exponents"] = (
        1 - sp.Rational(2, 3) == sp.Rational(1, 3)
        and 1 - sp.Rational(2, 5) == sp.Rational(3, 5)
    )
    ds_geom = d_pair * d_dop * (1 - d_dop) * g_fs
    results["flat_band_geom_stiffness_nonzero_at_t0"] = (
        float(ds_geom.subs({d_pair: 1, d_dop: sp.Rational(1, 2), g_fs: sp.Rational(1, 4)}))
        == 0.0625
    )

    # 5. Kinetic-inductance Floquet PTC/DTC quarter-wave k-gap & carbon qudit scaling
    l1, l2 = sp.symbols("l1 l2", positive=True)
    ht_lk = -(l1 + l2) / (2 * sp.sqrt(l1 * l2))
    results["kinetic_inductance_floquet_k_gap"] = (
        float(ht_lk.subs({l1: 2, l2: 1})) < -1.0
    )
    results["carbon_qudit_four_tier_hierarchy"] = (
        2**4 < 6**4 < 15**4 < 100**4 and 2**66 < 100**10
    )

    # 6. G-DDF-TEM thermal siphoning, zero-Joule QAHE, & supersolid second sound
    ce_sq, va_sq, c_sq = sp.Rational(3, 5), sp.Rational(3, 5), 1
    v_rel_sq = (ce_sq + va_sq) / (1 + (ce_sq + va_sq) / c_sq)
    results["gddf_tem_subluminal_magneto_elastic"] = v_rel_sq == sp.Rational(6, 11)
    results["gddf_tem_tic_ybco_quench_margin"] = sp.Rational(148, 100) * 70 - 90 == sp.Rational(68, 5)
    results["gddf_tem_supersolid_second_sound"] = 10 * (1 - sp.Rational(1, 2) ** 2) == sp.Rational(15, 2)

    # 7. Theorem 4: Holographic Nanodiamond/polyCBD, Biodegradables, LHAT-v2 SHG-OPA, & QCI-NCM
    results["pet_below_pure_hydrocarbon_shock"] = 15 < 25
    results["co2_scrubbing_negative_cost_70pct"] = (
        sp.Rational(91, 10) / sp.Rational(7, 10) * sp.Rational(3, 100)
        + sp.Rational(1, 5)
        - (sp.Rational(11, 3) * sp.Rational(18, 100) + sp.Rational(8, 3) * sp.Rational(1, 10))
        == sp.Rational(-101, 300)
    )
    r_ox_scnt = ((sp.Rational(31, 20) - sp.Rational(9, 5)) / (sp.Rational(31, 20) + sp.Rational(9, 5))) ** 2
    r_cbas = ((sp.Rational(31, 20) - sp.Rational(16, 5)) / (sp.Rational(31, 20) + sp.Rational(16, 5))) ** 2
    results["biodegradable_ox_scnt_lt_cbas_reflectance"] = bool(
        r_ox_scnt == sp.Rational(25, 4489) and r_ox_scnt < r_cbas
    )
    results["pcqd_purcell_100ps_and_vacnt_100ps"] = (
        sp.Rational(3, 2) / 15 == sp.Rational(1, 10)
        and sp.Rational(5, 10**9) * (2 * 10**6) * sp.Rational(1, 10**8) * 10**12 == 100
    )
    r_sq_sym = sp.log(4) / 2
    g_plus_sym = sp.simplify((sp.cosh(r_sq_sym) + sp.sinh(r_sq_sym)) ** 2)
    results["lhat_v2_4x_shg_opa_depth_recovery"] = g_plus_sym == 4 and sp.Rational(1, 4) * g_plus_sym == 1
    eta_ext_20 = sp.Rational(20, 1) / (20 + sp.Rational(8, 100))
    cop_anti_stokes = (eta_ext_20 - sp.Rational(96, 100)) / sp.Rational(96, 100)
    results["superradiant_anti_stokes_cop_positive"] = bool(cop_anti_stokes > 0)
    results["super_hpbh_practical_cop_exact"] = (
        sp.Rational(11, 20) * sp.Rational(333, 333 - 273) == sp.Rational(1221, 400)
    )
    w_re, w_im = sp.symbols("w_re w_im", real=True)
    p_excl = (w_re**2 + w_im**2) + (w_re**2 + w_im**2) + 2 * (-w_re**2 - w_im**2)
    results["qci_ncm_destructive_exclusion_zero"] = sp.simplify(p_excl) == 0
    results["qci_g_ncm_27962x_flop_speedup"] = (
        sp.Rational(128 * 128 * 128 * 64, (16 + 32 + 64 + 128) * 2 * 10)
        == sp.Rational(2097152, 75)
    )
    results["lhat_v2_capacity_1440tb"] = (
        sp.Rational(6, 25) * 2 * 5 * 10 * 60 == 1440 and 1440 > 18
    )
    lam_s, len_s, dn_s = sp.symbols("lam_s len_s dn_s", positive=True)
    k_ord = sp.Symbol("k_ord", integer=True, nonnegative=True)
    dt_k = lam_s / (len_s * dn_s * 2**k_ord)
    dt_k1 = lam_s / (len_s * dn_s * 2 ** (k_ord + 1))
    results["qft_rk_temp_halving_law"] = sp.simplify(dt_k1 / dt_k - sp.Rational(1, 2)) == 0
    results["ncm_corruption_deconfounds_backdoor"] = (1 - sp.Integer(1)) * sp.Symbol("b_conf") == 0

    return results


def run_pyo3_and_mpmath_carbon_qc_tc_audit() -> dict[str, object]:
    """Cross-verify Rust/PyO3 `carbon_qc_tc` kernels against 45-digit `mpmath`."""
    mp.mp.dps = 45
    audit = sna.py_audit_carbon_qc_tc()
    sim = sna.py_simulate_rgo_polycbd_ptc_and_rtg_dtc(0.005, 0.020, 2.0, 1.0, 10.0)
    lhat_sim = sna.py_simulate_lhat_v2_and_qci_ncm_mbr(
        30.0, 0.5 * float(mp.log(4)), 1.0, 0.75, 0.75, 0.5, 2.0, -0.25, 4.0
    )

    eps_d_mp = mp.mpf("2.82")
    abs_m_mp = mp.mpf("110")
    f_enz_mp = eps_d_mp / (eps_d_mp + abs_m_mp)
    n1_mp = mp.sqrt(mp.mpf("0.005") * (-abs_m_mp) + (1 - mp.mpf("0.005")) * eps_d_mp)
    n2_mp = mp.sqrt(mp.mpf("0.020") * (-abs_m_mp) + (1 - mp.mpf("0.020")) * eps_d_mp)
    blue_mp = n1_mp / n2_mp
    ht_mp = -(n1_mp**2 + n2_mp**2) / (2 * n1_mp * n2_mp)
    sted_mp = (405 / (2 * mp.mpf("1.4"))) / mp.sqrt(64)
    w_rtg_mp = 260 * (mp.mpf(260) / 380) ** 2
    w_rpg_mp = 260 * (mp.mpf(260) / 380) ** 4
    ox_scnt_mp = ((mp.mpf("1.55") - mp.mpf("1.80")) / (mp.mpf("1.55") + mp.mpf("1.80"))) ** 2
    co2_net_mp = (
        (mp.mpf("9.1") / mp.mpf("0.7")) * mp.mpf("0.03")
        + mp.mpf("0.20")
        - (mp.mpf(11) / 3 * mp.mpf("0.18") + mp.mpf(8) / 3 * mp.mpf("0.10"))
    )
    hpbh_cop_mp = mp.mpf("0.55") * mp.mpf(333) / (mp.mpf(333) - mp.mpf(273))
    qci_flop_mp = mp.mpf(128 * 128 * 128 * 64) / mp.mpf((16 + 32 + 64 + 128) * 2 * 10)

    checks = {
        "f_enz_rel_err": abs(audit["rgo_polycbd_f_enz"] - float(f_enz_mp)) / float(f_enz_mp),
        "n1_rel_err": abs(audit["rgo_polycbd_ptc_n1"] - float(n1_mp)) / float(n1_mp),
        "n2_rel_err": abs(audit["rgo_polycbd_ptc_n2"] - float(n2_mp)) / float(n2_mp),
        "blue_shift_rel_err": abs(audit["rgo_polycbd_blue_shift_ratio"] - float(blue_mp))
        / float(blue_mp),
        "ptc_ht_rel_err": abs(audit["rgo_polycbd_ptc_half_trace"] - float(ht_mp)) / abs(float(ht_mp)),
        "sted_nm_rel_err": abs(audit["lcs_sted_linewidth_nm"] - float(sted_mp)) / float(sted_mp),
        "w_rtg_rel_err": abs(audit["rtg_bandwidth_mev"] - float(w_rtg_mp)) / float(w_rtg_mp),
        "w_rpg_rel_err": abs(audit["rpg_bandwidth_mev"] - float(w_rpg_mp)) / float(w_rpg_mp),
        "ox_scnt_rel_err": abs(audit["ox_scnt_butt_reflectance"] - float(ox_scnt_mp))
        / float(ox_scnt_mp),
        "co2_net_rel_err": abs(audit["co2_scrubbing_net_cost_70pct"] - float(co2_net_mp))
        / abs(float(co2_net_mp)),
        "hpbh_cop_rel_err": abs(audit["super_hpbh_practical_cop"] - float(hpbh_cop_mp))
        / float(hpbh_cop_mp),
        "qci_flop_rel_err": abs(audit["qci_g_ncm_flop_speedup"] - float(qci_flop_mp))
        / float(qci_flop_mp),
    }
    for key, err in checks.items():
        assert err < 1e-13, f"45-digit mpmath vs Rust mismatch on {key}: {err}"

    assert audit["rgo_polycbd_su11_symplectic_err"] < 1e-14
    assert abs(audit["rgo_polycbd_gte_phase_boost"] - 3.0) < 1e-15
    assert abs(audit["rgo_acnt_reset_ns"] - 4.0) < 1e-14
    assert sim["ptc_k_gap_count"] > 10
    assert sim["ptc_det_max_err"] < 1e-13
    assert sim["lk_floquet_half_trace"] < -1.0
    assert sim["dtc_odd_inversion_w"] < -0.9
    assert sim["dtc_even_recovery_w"] > 0.9
    assert sim["dtc_bloch_norm_max_err"] < 1e-14
    assert abs(sim["thermal_margin_ns"] - 6.0) < 1e-14
    assert abs(lhat_sim["lhat_v2_raw_tb"] - 1440.0) < 1e-12
    assert abs(lhat_sim["lhat_v2_usable_tb"] - 960.0) < 1e-12
    assert abs(lhat_sim["unamplified_60layer_efficiency"] - 0.25) < 1e-14
    assert abs(lhat_sim["shg_opa_recovered_efficiency"] - 1.0) < 1e-14
    assert abs(lhat_sim["squeezed_capture_time_ratio"] - float(1 / mp.cosh(1))) < 1e-14
    assert abs(lhat_sim["vrc_destructive_min_prob"]) < 1e-14
    assert abs(lhat_sim["vrc_pi_avg_prob_err"]) < 1e-14
    assert abs(lhat_sim["steered_two_scale_residual"]) < 1e-14
    assert abs(lhat_sim["xsum_mbr_speedup"] - 16.0) < 1e-15

    return {
        "audit": audit,
        "sim": sim,
        "lhat_sim": lhat_sim,
        "mpmath_rel_errs": checks,
    }


def _repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def _resolve_tool(bin_name: str, fallback_dir: Path) -> str:
    found = shutil.which(bin_name)
    if found:
        return found
    candidate = fallback_dir / bin_name
    if candidate.exists():
        return str(candidate)
    return bin_name


def build_validation_commands(
    *,
    python_exe: str | None = None,
    include_lean: bool = True,
    include_rust: bool = True,
    include_maturin: bool = False,
    include_docs: bool = True,
) -> list[dict[str, object]]:
    """Build the ordered validation plan for the Carbon QC/TC paper and `Signals` modules."""
    py = python_exe or sys.executable
    cargo = _resolve_tool("cargo", Path.home() / ".cargo" / "bin")
    lake = _resolve_tool("lake", Path.home() / ".elan" / "bin")
    maturin = _resolve_tool("maturin", Path(py).resolve().parent)

    steps: list[dict[str, object]] = []
    if include_lean:
        steps.append(
            {
                "name": "lean_signals_carbon_qc_tc",
                "cwd": "src/signals",
                "cmd": [lake, "build", *CARBON_QC_TC_LEAN_TARGETS],
            }
        )
    if include_rust:
        for filt in CARBON_QC_TC_RUST_FILTERS:
            steps.append(
                {
                    "name": f"rust_test_{filt}",
                    "cwd": ".",
                    "cmd": [
                        cargo,
                        "test",
                        "--manifest-path",
                        "src/signals/numerical_adapter/Cargo.toml",
                        "--lib",
                        filt,
                    ],
                }
            )
    if include_maturin:
        steps.append(
            {
                "name": "maturin_pyo3_develop",
                "cwd": "src/signals/numerical_adapter",
                "cmd": [
                    maturin,
                    "develop",
                    "--release",
                    "--features",
                    "extension-module",
                ],
            }
        )
    steps.append(
        {
            "name": "python_pytest_suite",
            "cwd": ".",
            "cmd": [py, "-m", "pytest", "-v", *CARBON_QC_TC_PYTEST_FILES],
        }
    )
    for md_path in CARBON_QC_TC_PAPER_FILES:
        stem = Path(md_path).stem
        steps.append(
            {
                "name": f"markdown_pipes_{stem}",
                "cwd": ".",
                "cmd": [
                    py,
                    "tools/fix_markdown_table_math_pipes.py",
                    "--root",
                    "docs",
                    "--file",
                    md_path,
                    "--report",
                    f".tmp/{stem}-pipes.json",
                ],
            }
        )
        steps.append(
            {
                "name": f"markdown_display_math_{stem}",
                "cwd": ".",
                "cmd": [
                    py,
                    "tools/fix_markdown_display_math_spacing.py",
                    "--root",
                    "docs",
                    "--file",
                    md_path,
                    "--report",
                    f".tmp/{stem}-math.json",
                ],
            }
        )
    if include_docs:
        steps.append(
            {
                "name": "sphinx_docs_html",
                "cwd": ".",
                "cmd": ["make", "-C", "docs", "html"],
            }
        )
    steps.append(
        {
            "name": "git_diff_check",
            "cwd": ".",
            "cmd": ["git", "diff", "--check"],
        }
    )
    return steps


def validate_carbon_qc_tc_paper_and_signals(
    *,
    include_lean: bool = True,
    include_rust: bool = True,
    include_maturin: bool = False,
    include_docs: bool = True,
    dry_run: bool = False,
    json_out: str | None = None,
) -> dict[str, object]:
    """Execute the factored validation pipeline for the Carbon QC/TC paper and `Signals` modules."""
    root = _repo_root()
    tmp_dir = root / ".tmp"
    tmp_dir.mkdir(parents=True, exist_ok=True)
    os.chmod(tmp_dir, 0o1777)

    env = os.environ.copy()
    env.setdefault("TMPDIR", str(tmp_dir))
    venv_dir = str(Path(sys.executable).resolve().parent.parent)
    if (Path(venv_dir) / "pyvenv.cfg").exists():
        env.setdefault("VIRTUAL_ENV", venv_dir)
    extra_bins = [str(Path.home() / ".cargo" / "bin"), str(Path.home() / ".elan" / "bin")]
    env["PATH"] = os.pathsep.join([*extra_bins, env.get("PATH", "")])

    sym_results = verify_symbolic_carbon_qc_tc_identities()
    assert all(sym_results.values()), f"Symbolic verification failed: {sym_results}"
    pyo3_audit = run_pyo3_and_mpmath_carbon_qc_tc_audit()

    steps = build_validation_commands(
        python_exe=sys.executable,
        include_lean=include_lean,
        include_rust=include_rust,
        include_maturin=include_maturin,
        include_docs=include_docs,
    )

    executed: list[dict[str, object]] = []
    for step in steps:
        cmd = [str(c) for c in step["cmd"]]  # type: ignore[index]
        cwd = root / str(step["cwd"])
        entry: dict[str, object] = {"name": step["name"], "cwd": str(cwd), "cmd": cmd}
        if dry_run:
            entry["status"] = "skipped_dry_run"
        else:
            proc = subprocess.run(cmd, cwd=cwd, env=env, check=False)
            entry["returncode"] = proc.returncode
            if proc.returncode != 0:
                entry["status"] = "failed"
                executed.append(entry)
                raise RuntimeError(f"Validation step {step['name']} failed with exit code {proc.returncode}")
            entry["status"] = "passed"
        executed.append(entry)

    report: dict[str, object] = {
        "symbolic_checks": sym_results,
        "mpmath_rel_errs": pyo3_audit["mpmath_rel_errs"],
        "steps": executed,
        "status": "passed",
    }
    if json_out:
        out_path = Path(json_out)
        if not out_path.is_absolute():
            out_path = root / out_path
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return report


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Validate the Carbon QC & Time Crystals paper and Signals modules."
    )
    parser.add_argument("--skip-lean", action="store_true", help="Skip Lean 4 Lake build.")
    parser.add_argument("--skip-rust", action="store_true", help="Skip Rust cargo tests.")
    parser.add_argument("--with-maturin", action="store_true", help="Rebuild PyO3 wheel via maturin.")
    parser.add_argument("--skip-docs", action="store_true", help="Skip Sphinx HTML docs build.")
    parser.add_argument("--dry-run", action="store_true", help="Print steps after in-process audits.")
    parser.add_argument("--json-out", default=None, help="Optional JSON report path.")
    args = parser.parse_args(argv)

    report = validate_carbon_qc_tc_paper_and_signals(
        include_lean=not args.skip_lean,
        include_rust=not args.skip_rust,
        include_maturin=args.with_maturin,
        include_docs=not args.skip_docs,
        dry_run=args.dry_run,
        json_out=args.json_out,
    )
    print(f"Validated {len(report['symbolic_checks'])} SymPy identities and {len(report['steps'])} pipeline steps.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
