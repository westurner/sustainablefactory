"""
Pytest verification suite for `sustainablefactory/sato_ns_yoshida_benchmark.py`:
- 11 exact SymPy symbolic identities (Bateman, Cole-Hopf Sato tau, AKNS, Taylor-Green,
  Korteweg, Bresch-Desjardins, Splat3D viscous heat/curl, Yoshida4);
- 45-digit `mpmath` parity cross-check;
- Live Rust/PyO3 `-O3` integrated benchmarks across Sato PlabicGrKNSolver, AKNS Yoshida4,
  2D Bateman-IF4 Navier-Stokes, 1D Compressible NSK OSID, and 3D Splat3D vortex + pruning;
- CLI Markdown generation & paper marker checks.
"""

from sustainablefactory.sato_ns_yoshida_benchmark import (
    DEFAULT_PAPER_PATH,
    format_markdown_tables,
    main as benchmark_main,
    run_all_benchmarks,
    verify_symbolic_sato_ns_yoshida_identities,
)


def test_symbolic_sato_ns_yoshida_identities():
    results = verify_symbolic_sato_ns_yoshida_identities()
    assert len(results) == 11
    for name, ok in results.items():
        assert ok is True, f"Symbolic identity failed: {name}"


def test_full_sato_ns_yoshida_benchmarks():
    data = run_all_benchmarks()
    r = data["rust"]
    mp_res = data["mpmath45"]

    assert r["all_checks_passed"] is True
    assert mp_res["all_mp45_checks_ok"] is True

    # 1. Sato PlabicGrKNSolver & Cole-Hopf Burgers
    assert len(r["sato_rows"]) == 5
    for row in r["sato_rows"]:
        assert row["max_pde_residual"] < 1e-12
        assert row["far_field_residual"] < 1e-12
        assert row["speedup_vs_rk4"] > 10.0

    # 2. AKNS Yoshida4 FSAL split-step vs explicit RK4 + OSID
    ak = r["akns"]
    assert ak["yoshida4_evals"] == 1200
    assert ak["rk4_evals"] == 1600
    assert ak["yoshida4_l2_err"] < 1e-5
    assert ak["yoshida4_mass_drift"] < 1e-11
    assert ak["cfl_rk4_blew_up"] is True
    assert ak["cfl_yoshida4_mass_drift"] < 1e-12
    assert ak["osid_noise_advantage_ratio"] > 20.0

    # 3. 2D Incompressible Dual-Schubert NS (Bateman-IF4 vs RK2)
    inc = r["incomp_2d"]
    assert inc["tg_bateman_if4_l2_err"] < 1e-13
    assert inc["tg_accuracy_gain"] > 1e4
    assert inc["tg_ch2_osmotic_energy"] == 0.0
    assert inc["tg_qfim_fs_ratio_residual"] == 0.0
    assert inc["stiff_rk2_blew_up"] is True
    assert inc["stiff_bateman_if4_max_div"] < 1e-13
    assert inc["mm_osid_noise_advantage"] > 20.0

    # 4. 1D Compressible NSK OSID
    cmp = r["comp_nsk_1d"]
    assert cmp["mass_drift"] < 1e-13
    assert cmp["bd_identity_residual"] < 1e-15
    assert cmp["osid_cs2_err_noiseless"] < 1e-3
    assert cmp["osid_noise_advantage"] > 20.0

    # 5. 3D Splat3D curl vortex + pruning OSID
    assert len(r["vortex_3d_rows"]) == 2
    for row in r["vortex_3d_rows"]:
        assert row["analytic_div_l2"] < 1e-12
        assert row["analytic_pde_l2_err"] < 1e-12
        assert row["galerkin_rel_l2_err"] < 0.05
        assert row["galerkin_speedup_vs_rk4"] > 20.0
        assert row["snapshot_galerkin_rel_l2_err"] < 0.02
        assert row["snapshot_galerkin_speedup_vs_rk4"] > 20.0
        assert row["snapshot_galerkin_rel_l2_err"] < row["galerkin_rel_l2_err"]
    assert r["vortex_3d_osid_nu_err_noiseless"] < 1e-4
    assert r["vortex_3d_osid_noise_advantage"] > 20.0
    assert r["vortex_3d_pruning_ratio"] > 3.0
    assert r["vortex_3d_sweep_speedup_vs_25_rk4"] > 20.0

    tables = format_markdown_tables(data)
    assert set(tables.keys()) == {"table1", "table2", "table3", "table4", "table5"}
    assert "Cole–Hopf" in tables["table1"]
    assert "Yoshida FSAL" in tables["table2"]
    assert "Bateman-`IF4`" in tables["table3"]
    assert "Splat3D" in tables["table4"]
    assert "45-Digit `mpmath`" in tables["table5"]


def test_benchmark_cli_and_paper_markers():
    assert benchmark_main(["--markdown"]) == 0
    if DEFAULT_PAPER_PATH.exists():
        text = DEFAULT_PAPER_PATH.read_text(encoding="utf-8")
        for idx in range(1, 6):
            assert f"<!-- BENCHMARK_TABLE_{idx}_START -->" in text
            assert f"<!-- BENCHMARK_TABLE_{idx}_END -->" in text
