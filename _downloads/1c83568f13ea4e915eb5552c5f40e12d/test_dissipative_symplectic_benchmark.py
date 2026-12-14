"""
Pytest verification suite for `sustainablefactory/dissipative_symplectic_benchmark.py`:
- 10 exact SymPy symbolic identities (Sanders Methods I/II, Poiseuille fixed point,
  Hairer-Lubich-Wanner Yoshida4 negative w0, conformal Bateman gauge, Bateman pairing,
  G-DDF-TEM subluminal bound, Plucker heat-flux ceiling, Raman Bose-Einstein, Turner 17a);
- 45-digit `mpmath` parity cross-check;
- Live Rust/PyO3 `-O3` benchmarks across linear drag, quadratic drag, unsteady Poiseuille,
  naive Yoshida4 barrier vs. CS-Yoshida4, G-DDF-TEM, Turner 17a/17b, and G-SHP-OSID;
- CLI Markdown generation & paper marker checks.
"""

from sustainablefactory.dissipative_symplectic_benchmark import (
    DEFAULT_PAPER_PATH,
    format_markdown_tables,
    main as benchmark_main,
    run_all_benchmarks,
    verify_symbolic_dissipative_symplectic_identities,
)


def test_symbolic_dissipative_symplectic_identities():
    results = verify_symbolic_dissipative_symplectic_identities()
    assert len(results) == 13
    for name, ok in results.items():
        assert ok is True, f"Symbolic identity failed: {name}"


def test_full_dissipative_symplectic_benchmarks():
    data = run_all_benchmarks()
    r = data["rust"]
    mp_res = data["mpmath45"]

    assert r["all_checks_passed"] is True
    assert mp_res["all_mp45_checks_ok"] is True

    # 1. Linear drag (arXiv:2411.13569v1 Sec. 3)
    lin = r["linear_drag_rows"]
    assert lin[0]["rk4_blew_up"] is True
    assert lin[1]["sanders_m2_oscillated"] is True
    for row in lin:
        assert row["sanders_m1_max_err"] < row["implicit_euler_max_err"] + 1e-15
        assert row["bateman_if_max_err"] < 1e-14

    # 2. Quadratic drag (Sec. 4)
    quad = r["quadratic_drag_rows"]
    assert quad[1]["sanders_m1_max_err"] < quad[1]["implicit_euler_max_err"]
    for row in quad:
        if row["step_h"] <= 0.1:
            assert row["osid_drag_coeff_err"] < 1e-4

    # 3. Unsteady Poiseuille (Sec. 5)
    pois = r["poiseuille_rows"]
    assert pois[0]["domain_rk4_blew_up"] is True
    assert pois[-1]["multimode_bateman_max_err"] < 1e-6
    assert pois[-1]["bateman_vs_sanders_m1_gain"] > 1e4

    # 4. Naive Yoshida4 barrier vs CS-Yoshida4 & G-SHP-OSID
    cy = r["conformal_yoshida"]
    assert cy["naive_yoshida4_diffusion_blew_up"] is True
    assert cy["rk4_stiff_diffusion_blew_up"] is True
    assert cy["bateman_stiff_diffusion_err"] < 1e-14
    assert cy["cs_yoshida4_evals"] == 1200
    assert cy["rk4_evals"] == 1600
    assert cy["cs_yoshida4_l2_err"] < cy["cs_verlet_l2_err"]
    assert cy["cs_yoshida4_l2_err"] < cy["sanders_m1_osc_l2_err"]
    assert cy["osid_osc_noisy_gain_vs_fd"] > 50.0

    # 5. G-DDF-TEM, Turner 17a/17b, 9-ch QFIM, & Poiseuille OSID
    gt = r["gddf_turner17"]
    assert gt["c_th_ddf_over_c"] < 1.0
    assert gt["min_plucker_flux_product"] > 0.0
    assert gt["gddf_rel_me_speed_sq"] < 1.0 < gt["nr_me_speed_sq"]
    assert gt["antenna_medium_interval"] < 0.0
    assert gt["tic_quench_margin"] > 0.0
    assert gt["turner17_uv_transfer"] > 1.0
    assert gt["bssn_exp_lapse_min"] > 0.0
    assert gt["model17b_eta_act"] == 1.0
    assert gt["qfim_9ch_closure_residual"] < 1e-14
    assert gt["poiseuille_osid_nu_err_noiseless"] < 1e-5
    assert gt["poiseuille_osid_noise_advantage"] > 100.0

    # 6. Mpemba & Dissipation
    mpd = r["mpemba_dissipation"]
    assert abs(mpd["gr12_slow_mode_overlap_after"]) < 1e-14
    assert mpd["bateman_d_hot_at_t15"] < mpd["bateman_d_cold_at_t15"]
    assert mpd["sanders_m1_d_hot_at_t15"] < mpd["sanders_m1_d_cold_at_t15"]
    assert mpd["sanders_m2_fast_factor"] < 0.0
    assert mpd["sanders_m2_destroyed_crossing"] is True
    assert mpd["gksl_mpemba_crossover"] is True
    assert mpd["gksl_hairpin_d_hot"] < mpd["gksl_hairpin_d_warm"]
    assert mpd["gksl_hairpin_trace_err"] < 1e-12
    assert mpd["closed_loop_q_over_kbtln2"] >= 1.0

    tables = format_markdown_tables(data)
    assert set(tables.keys()) == {"table1", "table2", "table3", "table4", "table5", "table6", "table7"}


def test_benchmark_cli_and_paper_markers():
    assert benchmark_main(["--markdown"]) == 0
    if DEFAULT_PAPER_PATH.exists():
        text = DEFAULT_PAPER_PATH.read_text(encoding="utf-8")
        for idx in range(1, 8):
            assert f"<!-- BENCHMARK_TABLE_{idx}_START -->" in text
            assert f"<!-- BENCHMARK_TABLE_{idx}_END -->" in text
