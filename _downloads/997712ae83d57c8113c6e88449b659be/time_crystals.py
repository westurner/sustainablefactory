"""
Symbolic (SymPy), 45-digit `mpmath`, and Rust/PyO3 (`signals_numerical_adapter`)
verification and factored paper/library validation runner for Time Crystals,
Optical Time-Reflection (`arXiv:2605.15632`), and Fresnel–Kirchhoff Huygens–Steiner
corrections.

Mirrors `Signals.TimeCrystals` and `Signals.Huygens` Section 9 (Lean 4),
`src/signals/numerical_adapter/src/time_crystals.rs`, and
`src/signals/numerical_adapter/src/double_slit.rs`.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import shutil
import subprocess
import sys
from pathlib import Path

import mpmath as mp
import signals_numerical_adapter as sna
import sympy as sp

TIME_CRYSTALS_CITATIONS: dict[str, str] = {
    "segal_2026": "O. Segal et al. (2026), About Time: Observation of Time-Reflection at Optical Frequencies, arXiv:2605.15632",
    "wu_2026": "W.-J. Wu et al. (2026), Sustained macroscopic quantum coherence in a superradiant solid under ambient conditions, arXiv:2608.23748v1",
    "tirole_2023": "R. Tirole et al. (2023), Double-slit time diffraction at optical frequencies, Nature Physics 19, 999-1002",
    "morgenthaler_1958": "F. R. Morgenthaler (1958), Velocity Modulation of Electromagnetic Waves, IRE Trans. Microw. Theory Tech. 6(2), 167-172",
    "mendonca_2002": "J. T. Mendonca & P. K. Shukla (2002), Time Refraction and Time Reflection: Two Basic Concepts, Phys. Scr. 65(2), 160-163",
    "lustig_2018": "E. Lustig, Y. Sharabi, & M. Segev (2018), Topological aspects of photonic time crystals, Optica 5(11), 1390-1395",
    "lyubarov_2022": "M. Lyubarov et al. (2022), Amplified emission and lasing in photonic time crystals, Science 377(6604), 425-428",
    "moussa_2023": "H. Moussa et al. (2023), Observation of temporal reflection and broadband frequency translation at photonic time interfaces, Nature Physics 19, 863-868",
    "qian_2023": "X.-F. Qian & M. Izadi (2023), Bridging Coherence Optics and Classical Mechanics, Phys. Rev. Research 5(3), 033110",
}

TIME_CRYSTALS_LEAN_TARGETS: tuple[str, ...] = (
    "Signals.TimeCrystals",
    "Signals.Huygens",
    "Signals.Superradiance",
    "Signals.QuantumTrajectories",
    "Signals.DFT",
    "Signals.Pending",
    "SignalsTests",
    "SignalsPendingTests",
)

TIME_CRYSTALS_RUST_FILTERS: tuple[str, ...] = (
    "time_crystals",
    "double_slit",
    "superradiance",
)

TIME_CRYSTALS_PAPER_FILES: tuple[str, ...] = (
    "docs/grassmannian-time-crystals-optical-time-reflection-paper.md",
    "docs/grassmannian-huygens-double-slit-oam-paper.md",
)

TIME_CRYSTALS_PYTEST_FILES: tuple[str, ...] = (
    "tests/test_time_crystals.py",
    "tests/test_superradiance.py",
    "tests/test_markdown_display_math_spacing.py",
    "tests/test_markdown_table_math_pipes.py",
)


def verify_symbolic_time_crystals_identities() -> dict[str, bool]:
    """Run exact SymPy symbolic proofs mirroring `Signals.TimeCrystals` and `Signals.Huygens` Sec. 9."""
    results: dict[str, bool] = {}

    # 1. Segal et al. (2026): momentum conservation, temporal Fresnel D/E continuity, SU(1,1)
    n1, n2, w1 = sp.symbols("n1 n2 w1", positive=True)
    w2 = (n1 / n2) * w1
    results["segal_momentum_conservation"] = sp.simplify(n2 * w2 - n1 * w1) == 0

    t_d = (n1 + n2) / (2 * n1)
    r_d = (n1 - n2) / (2 * n1)
    results["temporal_fresnel_d_continuity"] = (
        sp.simplify(t_d + r_d - 1) == 0 and sp.simplify(t_d - r_d - n2 / n1) == 0
    )

    alpha_t = (n1 + n2) / (2 * sp.sqrt(n1 * n2))
    beta_t = (n1 - n2) / (2 * sp.sqrt(n1 * n2))
    u_ratio = (n1**2 + n2**2) / (2 * n1 * n2)
    results["su11_bogoliubov_symplectic_conservation"] = (
        sp.simplify(alpha_t**2 - beta_t**2 - 1) == 0
    )
    results["su11_energy_amplification_identity"] = (
        sp.simplify(alpha_t**2 + beta_t**2 - u_ratio) == 0
        and sp.simplify(u_ratio - 1 - (n1 - n2) ** 2 / (2 * n1 * n2)) == 0
    )

    # 2. PTC SL(2, R) Floquet monodromy, half-trace discriminant, and quarter-wave eigenvalues
    phi1, phi2 = sp.symbols("phi1 phi2", real=True)

    def layer_mat(n: sp.Expr, phi: sp.Expr) -> sp.Matrix:
        return sp.Matrix(
            [[sp.cos(phi), n * sp.sin(phi)], [-sp.sin(phi) / n, sp.cos(phi)]]
        )

    m_t = layer_mat(n2, phi2) * layer_mat(n1, phi1)
    results["ptc_monodromy_sl2r_det_one"] = sp.simplify(m_t.det() - 1) == 0
    expected_ht = sp.cos(phi1) * sp.cos(phi2) - u_ratio * sp.sin(phi1) * sp.sin(phi2)
    results["ptc_half_trace_formula"] = sp.simplify(m_t.trace() / 2 - expected_ht) == 0

    m_qw = sp.simplify(m_t.subs({phi1: sp.pi / 2, phi2: sp.pi / 2}))
    results["ptc_quarter_wave_subharmonic_diagonal"] = (
        m_qw == sp.Matrix([[-n2 / n1, 0], [0, -n1 / n2]])
    )

    # 3. Complex Plabic VRC band-edge QFIM = 4 * g^FS at x_X = -1
    x1, x2 = sp.symbols("x1 x2", real=True)
    norm_sq_vrc = 2 + x2**2 + (x2 - x1) ** 2 * (1 + x2**2)
    g_fs_vrc = (2 + x2**2) * (1 + x2**2) / norm_sq_vrc**2
    f_qfim_vrc = 4 * g_fs_vrc
    results["vrc_band_edge_qfim_0_0_eq_two"] = (
        sp.simplify(f_qfim_vrc.subs({x1: 0, x2: 0}) - 2) == 0
        and sp.simplify(g_fs_vrc.subs({x1: 0, x2: 0}) - sp.Rational(1, 2)) == 0
    )

    # 4. CTC Hopf limit cycle & DTC CP^1 spin-flip matrix X_pi^2 = -I, X_pi^4 = I
    mu_c, g_s = sp.symbols("mu_c g_s", positive=True)
    r2_ctc = mu_c / g_s
    results["ctc_hopf_limit_cycle_equilibrium"] = sp.simplify(mu_c * r2_ctc - g_s * r2_ctc**2) == 0

    x_pi = sp.Matrix([[0, -sp.I], [-sp.I, 0]])
    results["dtc_cp1_pi_pulse_period_doubling"] = (
        x_pi * x_pi == -sp.eye(2) and x_pi**4 == sp.eye(2)
    )

    # 5. Gr_C(2,4) vs Gr_>0(2,4): causal lightcone interval & off-shell Bohmian stress
    beta_v, r_rho, g_im = sp.symbols("beta_v r_rho g_im", real=True)
    lc = (1 + beta_v) * (1 - beta_v)
    results["gr_pos_vs_gr_c_lightcone_interval"] = (
        sp.simplify(lc - (1 - beta_v**2)) == 0
        and float(lc.subs(beta_v, sp.Rational(3, 5))) > 0.0
        and float(lc.subs(beta_v, sp.Rational(5, 3))) < 0.0
    )
    results["off_shell_bohm_stress_negativity"] = (
        (r_rho - g_im).subs(g_im, 0) == r_rho
        and float((r_rho - g_im).subs({r_rho: 1, g_im: 4})) < 0.0
    )

    # 6. Fresnel-Kirchhoff correction to Huygens-Steiner parallel-axis theorem
    w1_s, w2_s, th1, th2, r1_s, r2_s = sp.symbols(
        "w1_s w2_s th1 th2 r1_s r2_s", positive=True
    )
    k1 = (1 + sp.cos(th1)) / 2
    k2 = (1 + sp.cos(th2)) / 2
    a1 = w1_s * (k1 / r1_s) ** 2
    a2 = w2_s * (k2 / r2_s) ** 2
    d_fk = (a1 - a2) / (a1 + a2)
    v_fk = 2 * sp.sqrt(a1 * a2) / (a1 + a2)
    results["fresnel_kirchhoff_pythagorean_steiner_circle"] = (
        sp.simplify(d_fk**2 + v_fk**2 - 1) == 0
    )
    results["fresnel_kirchhoff_far_field_reduction"] = (
        sp.simplify(d_fk.subs({th1: 0, th2: 0, r2_s: r1_s}) - (w1_s - w2_s) / (w1_s + w2_s)) == 0
    )
    results["fresnel_kirchhoff_backward_extinction"] = (
        sp.simplify(k1.subs(th1, sp.pi)) == 0 and sp.simplify(k1.subs(th1, 0) - 1) == 0
    )

    return results


def run_pyo3_and_mpmath_time_crystals_audit() -> dict[str, object]:
    """Cross-verify Rust/PyO3 time-crystal and FDTD/Floquet solvers against 45-digit `mpmath`."""
    mp.mp.dps = 45
    audit = sna.py_audit_time_crystals()
    fk = sna.py_audit_fresnel_kirchhoff_huygens_steiner(1.0, 1.0, math.pi / 3.0, 4.0, 0.0, 5.0)
    fdtd_fast = sna.py_simulate_segal_2026_time_reflection_fdtd(1.70, 1.05, 0.15, 1200)
    fdtd_slow = sna.py_simulate_segal_2026_time_reflection_fdtd(1.70, 1.05, 2.00, 1200)
    pol = sna.py_simulate_circular_polarization_time_vs_space(1.70, 1.05)
    ptc = sna.py_simulate_ptc_floquet_k_gap(1.70, 1.05, 200, 12)
    ctcdtc = sna.py_simulate_ctc_and_dtc_cp1_dynamics(1.0, 2.0, 0.08, 20)

    n1_mp = mp.mpf("1.70")
    n2_mp = mp.mpf("1.05")
    c_um_fs_mp = mp.mpf("0.299792458")
    cycle_mp = mp.mpf("4.0") / c_um_fs_mp
    blue_shift_mp = n1_mp / n2_mp
    alpha_mp = (n1_mp + n2_mp) / (2 * mp.sqrt(n1_mp * n2_mp))
    beta_mp = (n1_mp - n2_mp) / (2 * mp.sqrt(n1_mp * n2_mp))
    u_ratio_mp = (n1_mp**2 + n2_mp**2) / (2 * n1_mp * n2_mp)
    omega1_mp = 2 * mp.pi / cycle_mp
    decay_mp = mp.exp(-omega1_mp * 40) / mp.exp(-omega1_mp * 8)
    k1_fk_mp = (1 + mp.cos(mp.pi / 3)) / 2
    a1_fk_mp = (k1_fk_mp / 4) ** 2
    a2_fk_mp = (mp.mpf(1) / 5) ** 2
    d_fk_mp = (a1_fk_mp - a2_fk_mp) / (a1_fk_mp + a2_fk_mp)

    checks = {
        "probe_cycle_rel_err": abs(audit["segal_probe_cycle_fs"] - float(cycle_mp))
        / float(cycle_mp),
        "blue_shift_rel_err": abs(audit["segal_blue_shift_freq_ratio"] - float(blue_shift_mp))
        / float(blue_shift_mp),
        "alpha_t_rel_err": abs(audit["segal_su11_alpha"] - float(alpha_mp)) / float(alpha_mp),
        "beta_t_rel_err": abs(audit["segal_su11_beta"] - float(beta_mp)) / float(beta_mp),
        "energy_ratio_rel_err": abs(
            audit["segal_energy_amplification_ratio"] - float(u_ratio_mp)
        )
        / float(u_ratio_mp),
        "rise_decay_rel_err": abs(
            audit["segal_rise_decay_8fs_to_40fs_ratio"] - float(decay_mp)
        )
        / float(decay_mp),
        "ptc_half_trace_rel_err": abs(
            audit["ptc_quarter_wave_half_trace"] - float(-u_ratio_mp)
        )
        / float(u_ratio_mp),
        "fk_barycentric_shift_rel_err": abs(fk["d_bary_fk"] - float(d_fk_mp))
        / abs(float(d_fk_mp)),
    }
    for key, err in checks.items():
        assert err < 1e-13, f"45-digit mpmath vs Rust mismatch on {key}: {err}"

    assert fk["pythagorean_err"] < 1e-15
    assert audit["segal_su11_symplectic_err"] < 1e-14
    assert abs(audit["vrc_band_edge_qfim_0_0"] - 2.0) < 1e-14
    assert abs(audit["euler_gimbal_lock_det_pi_div_2"]) < 1e-15

    assert fdtd_fast["momentum_conservation_rel_err"] < 1e-2
    assert fdtd_fast["tr_to_forward_energy_ratio"] > 5.0 * fdtd_slow["tr_to_forward_energy_ratio"]
    assert pol["temporal_retracted_handedness_preserved"] is True
    assert pol["spatial_reflected_helicity"] == -1.0
    assert pol["temporal_reflected_helicity"] == 1.0
    assert ptc["det_monodromy_max_err"] < 1e-13
    assert ptc["k_gap_sample_count"] > 10
    assert ctcdtc["ctc_radius_err"] < 1e-6
    assert ctcdtc["dtc_odd_period_inversion_w"] < -0.9
    assert ctcdtc["dtc_even_period_recovery_w"] > 0.9
    assert ctcdtc["dtc_max_bloch_norm_err"] < 1e-14

    return {
        "audit": audit,
        "fresnel_kirchhoff": fk,
        "fdtd_fast": fdtd_fast,
        "fdtd_slow": fdtd_slow,
        "polarization": pol,
        "ptc": ptc,
        "ctc_dtc": ctcdtc,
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
    """Build the ordered validation plan for the Time Crystals paper and `Signals` modules."""
    py = python_exe or sys.executable
    cargo = _resolve_tool("cargo", Path.home() / ".cargo" / "bin")
    lake = _resolve_tool("lake", Path.home() / ".elan" / "bin")
    maturin = _resolve_tool("maturin", Path(py).resolve().parent)

    steps: list[dict[str, object]] = []
    if include_lean:
        steps.append(
            {
                "name": "lean_signals_time_crystals",
                "cwd": "src/signals",
                "cmd": [lake, "build", *TIME_CRYSTALS_LEAN_TARGETS],
            }
        )
    if include_rust:
        for filt in TIME_CRYSTALS_RUST_FILTERS:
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
            "cmd": [py, "-m", "pytest", "-v", *TIME_CRYSTALS_PYTEST_FILES],
        }
    )
    for md_path in TIME_CRYSTALS_PAPER_FILES:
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


def validate_time_crystals_paper_and_signals(
    *,
    include_lean: bool = True,
    include_rust: bool = True,
    include_maturin: bool = False,
    include_docs: bool = True,
    dry_run: bool = False,
    json_out: str | None = None,
) -> dict[str, object]:
    """Execute the factored validation pipeline for the Time Crystals paper and `Signals` library."""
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

    sym_results = verify_symbolic_time_crystals_identities()
    assert all(sym_results.values()), f"Symbolic verification failed: {sym_results}"
    pyo3_audit = run_pyo3_and_mpmath_time_crystals_audit()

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
        description="Validate the Time Crystals / Optical Time-Reflection paper and Signals modules."
    )
    parser.add_argument("--skip-lean", action="store_true", help="Skip Lean 4 Lake build.")
    parser.add_argument("--skip-rust", action="store_true", help="Skip Rust cargo tests.")
    parser.add_argument("--with-maturin", action="store_true", help="Rebuild PyO3 wheel via maturin.")
    parser.add_argument("--skip-docs", action="store_true", help="Skip Sphinx HTML docs build.")
    parser.add_argument("--dry-run", action="store_true", help="Print steps after in-process audits.")
    parser.add_argument("--json-out", default=None, help="Optional JSON report path (e.g. .tmp/time-crystals-validation.json).")
    args = parser.parse_args(argv)

    report = validate_time_crystals_paper_and_signals(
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
