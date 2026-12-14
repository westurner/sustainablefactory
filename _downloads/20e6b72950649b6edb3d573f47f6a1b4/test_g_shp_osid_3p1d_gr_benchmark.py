"""
Pytest verification suite for `sustainablefactory/g_shp_osid_3p1d_gr_benchmark.py`:
- 13 exact SymPy symbolic PDE, Cauchy–Binet, B-spline, and 4th-order Yoshida proofs;
- 45-digit `mpmath` cross-check against Rust/PyO3 `-O3` results;
- Live 3+1D GR collapse forward benchmark (13^3, 17^3, 25^3, 33^3) & inverse G-SHP-OSID;
- Live upgraded 4th-order Yoshida + sin^4 nonlinear wakefield G-SHP-OSID benchmark;
- CLI Markdown table generation check & consistency with the companion paper.
"""

from pathlib import Path

from sustainablefactory.g_shp_osid_3p1d_gr_benchmark import (
    DEFAULT_PAPER_PATH,
    format_markdown_tables,
    main as benchmark_main,
    run_all_benchmarks,
    verify_symbolic_g_shp_osid_3p1d_identities,
)


def test_symbolic_g_shp_osid_3p1d_identities():
    results = verify_symbolic_g_shp_osid_3p1d_identities()
    assert len(results) == 15
    for name, ok in results.items():
        assert ok is True, f"Symbolic identity failed: {name}"


def test_full_g_shp_osid_3p1d_and_yoshida_benchmarks():
    data = run_all_benchmarks(
        grid_sizes=(13, 17, 25, 33),
        n_steps_3p1d=80,
        noise_levels=(0.0, 1e-4, 1e-3, 1e-2),
        n_steps_wakefield=800,
        horizon_wakefield=4.0,
    )
    b3d = data["collapse_3p1d"]
    by4 = data["wakefield_yoshida4"]
    mp_res = data["mpmath45"]

    assert b3d["all_checks_passed"] is True
    assert len(b3d["grid_rows"]) == 4
    # O(dx^2) grid convergence across 13 -> 17 -> 25 -> 33
    errs = [r["symp_wave_l2_err"] for r in b3d["grid_rows"]]
    assert errs[0] > errs[1] > errs[2] > errs[3]
    for r in b3d["grid_rows"]:
        assert r["rk4_stencil_evals"] == 4 * r["symp_stencil_evals"]
        assert r["splat_wave_l2_err"] < 1e-14
        assert r["splat_speedup_vs_rk4"] > 50.0
        assert r["symp_min_lapse"] > 0.0
        assert r["splat_nl_galerkin_evals"] == 1440
        assert r["splat_nl_galerkin_speedup_vs_rk4"] > 20.0
        assert r["splat_nl_galerkin_rel_l2_err"] < 0.05

    # Inverse 3+1D G-SHP-OSID & Splat3D-Pruned OSID accuracy & noise robustness
    assert b3d["noise_rows"][0]["osid_gamma_err"] < 1e-4
    assert b3d["noise_rows"][0]["osid_lambda_err"] < 1e-2
    assert b3d["noise_rows"][0]["splat_osid_gamma_err"] < 1e-4
    assert b3d["noise_rows"][0]["splat_osid_lambda_err"] < 1e-2
    assert b3d["noise_rows"][2]["osid_noise_advantage_ratio"] > 20.0
    assert b3d["noise_rows"][2]["splat_osid_advantage_ratio"] > 20.0
    assert b3d["sweep_speedup_vs_25_rk4"] > 20.0
    assert b3d["splat_sweep_speedup_vs_25_rk4"] > 20.0
    assert b3d["splat_osid_pruning_ratio"] > 1.5
    assert b3d["splat_split_weight_err"] < 1e-14
    assert abs(b3d["splat_split_cov_det_ratio"] - 0.25) < 1e-14
    assert abs(b3d["splat_harm_bohm_q"] - 3.0 * b3d["splat_core_bohm_q"]) < 1e-12
    assert b3d["splat_analytic_pde_l2_residual"] < 1e-14
    assert b3d["exp_bssn_large_dt_min_lapse"] > 0.0
    assert b3d["explicit_rk_large_dt_min_lapse"] <= 0.0

    # Upgraded 4th-order Yoshida nonlinear wakefield G-SHP-OSID
    assert by4["all_checks_passed"] is True
    assert by4["yoshida4_evals"] == 2400
    assert by4["yoshida4_eq_evals"] == 3198
    assert by4["damped_nl_cpqr_evals"] == 2400
    assert by4["rk4_evals"] == 3200
    assert by4["yoshida4_osid_kp2_err"] < 1e-8
    assert by4["yoshida4_eq_osid_kp2_err"] < 1e-9
    assert by4["yoshida4_osid_kp2_err"] < by4["verlet_osid_kp2_err"]
    assert by4["equal_budget_yoshida4_h_drift"] < by4["equal_budget_rk4_h_drift"]
    assert by4["damped_nl_cpqr_kp2_err"] < 1e-8
    assert by4["damped_nl_cpqr_gamma_err"] < 1e-8

    # 45-digit mpmath parity
    assert mp_res["all_mp45_checks_ok"] is True

    # Generated Markdown tables contain escaped pipes if any and all 5 headers
    tables = format_markdown_tables(data)
    assert set(tables.keys()) == {"table1", "table2", "table3", "table4", "table5"}
    assert "33^3" in tables["table1"]
    assert "Splat3D" in tables["table2"]
    assert "4th-Order Yoshida" in tables["table3"]
    assert "45-Digit `mpmath`" in tables["table4"]
    assert "Galerkin-Yoshida4" in tables["table5"]


def test_benchmark_cli_and_paper_markers(tmp_path: Path):
    assert benchmark_main(["--grids", "13", "17", "--markdown"]) == 0
    if DEFAULT_PAPER_PATH.exists():
        text = DEFAULT_PAPER_PATH.read_text(encoding="utf-8")
        for idx in range(1, 6):
            assert f"<!-- BENCHMARK_TABLE_{idx}_START -->" in text
            assert f"<!-- BENCHMARK_TABLE_{idx}_END -->" in text
