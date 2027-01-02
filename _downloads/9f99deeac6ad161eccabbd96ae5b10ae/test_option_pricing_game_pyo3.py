"""Parameterized pytest suite validating Grassmannian options pricing,
Lord–Shulman Black–Scholes PDE, Burgers gamma-feedback, Landau double-well
Mpemba relaxation, QHO–GPE 3-channel decomposition, and ICO / Pearl do()
interventions across Python/SymPy and Rust/PyO3.

Source provenance: ``data/chats/Grassmannian-Nash-Equilibrium-applied.md``.
"""

from __future__ import annotations

import numpy as np
import pytest
import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.nash_equilibrium import enumerate_plucker_nash
from sustainablefactory.nautilus_option_adapter import (
    fetch_deribit_option_chain,
    fetch_fred_csv,
    run_nautilus_walk_forward_backtest,
)
from sustainablefactory.option_pricing_game import (
    bs_call,
    cole_hopf_burgers_multi_shock,
    ico_lord_shulman_and_nash,
    landau_mpemba_relax,
    plucker_zero_sum_2x2,
    run_pyo3_and_python_option_game_audit,
    simulate_qho_gpe_market,
    simulate_qho_gpe_yoshida4,
    solve_burgers_gamma_feedback,
    solve_coupled_lord_shulman,
    solve_lord_shulman_bateman_spectral,
    solve_lord_shulman_bs,
    verify_literature_criteria_sympy,
)


def test_call_spread_interior_positroid_sympy_and_pyo3():
    A_spread = sp.Matrix([[sp.Rational(2), sp.Rational(8)], [sp.Rational(6), sp.Rational(1)]])
    sym = plucker_zero_sum_2x2(A_spread)
    rust = sna.py_option_plucker_2x2([2.0, 8.0, 6.0, 1.0])

    assert sym["regime"] == "interior (mixed positroid cell)"
    assert sym["p"] == (sp.Rational(5, 11), sp.Rational(6, 11))
    assert sym["q"] == (sp.Rational(7, 11), sp.Rational(4, 11))
    assert sym["value"] == sp.Rational(46, 11)

    assert rust["is_interior"] is True
    assert np.allclose(rust["p"], [5.0 / 11.0, 6.0 / 11.0], atol=1e-12)
    assert np.allclose(rust["q"], [7.0 / 11.0, 4.0 / 11.0], atol=1e-12)
    assert abs(rust["value"] - 46.0 / 11.0) < 1e-12


def test_bs_call_monotonic_check_figures():
    c_min = bs_call(100.0, 100.0, 0.0, 0.15, 1.0)
    c_mid = bs_call(100.0, 100.0, 0.0, 0.25, 1.0)
    c_max = bs_call(100.0, 100.0, 0.0, 0.35, 1.0)
    assert 5.9 < c_min < c_mid < c_max < 14.0


def test_lord_shulman_bs_python_vs_rust():
    x_py, u_par_py = solve_lord_shulman_bs(tau_q=0.0, D=0.04, T=0.25)
    _, u_ls_py = solve_lord_shulman_bs(tau_q=0.05, D=0.04, T=0.25)

    r_par = sna.py_option_lord_shulman_bs(0.0, 0.04, 0.25, 201, 2.0, 0.45)
    r_ls = sna.py_option_lord_shulman_bs(0.05, 0.04, 0.25, 201, 2.0, 0.45)

    wing_idx = np.abs(x_py) > 0.45
    assert abs(np.linalg.norm(u_par_py[wing_idx]) - r_par["wing_l2"]) < 1e-10
    assert abs(np.linalg.norm(u_ls_py[wing_idx]) - r_ls["wing_l2"]) < 1e-10
    assert r_ls["wing_l2"] < r_par["wing_l2"] * 0.5


def test_burgers_gamma_feedback_python_vs_rust():
    x_py, v_lin = solve_burgers_gamma_feedback(lam=0.0, nu=0.015)
    _, v_gam = solve_burgers_gamma_feedback(lam=2.0, nu=0.015)

    r_lin = sna.py_option_burgers_gamma_feedback(0.0, 0.015, 0.4, 201, 2.0)
    r_gam = sna.py_option_burgers_gamma_feedback(2.0, 0.015, 0.4, 201, 2.0)

    assert abs(float(np.max(np.abs(np.gradient(v_lin, x_py)))) - r_lin["max_grad"]) < 1e-10
    assert abs(float(np.max(np.abs(np.gradient(v_gam, x_py)))) - r_gam["max_grad"]) < 1e-10
    assert r_gam["max_grad"] > r_lin["max_grad"]


def test_landau_mpemba_python_vs_rust():
    t_mild_py, phi_mild_py = landau_mpemba_relax(-0.35)
    t_shock_py, phi_shock_py = landau_mpemba_relax(2.20)
    r_mild = sna.py_option_landau_mpemba_relax(-0.35)
    r_shock = sna.py_option_landau_mpemba_relax(2.20)

    assert abs(t_mild_py - r_mild["t_eq"]) < 1e-12
    assert abs(t_shock_py - r_shock["t_eq"]) < 1e-12
    assert abs(phi_mild_py - r_mild["final_phi"]) < 1e-12
    assert abs(phi_shock_py - r_shock["final_phi"]) < 1e-12
    assert t_shock_py < t_mild_py


@pytest.mark.parametrize("g_val", [0.0, 2.0, -1.5])
def test_qho_gpe_market_python_vs_rust(g_val: float):
    _, _, _, diag = simulate_qho_gpe_market(g=g_val)
    rust = sna.py_option_qho_gpe_market(g=g_val)

    assert abs(diag["peak_rho"] - rust["peak_rho"]) < 1e-8
    assert abs(diag["E_hydro"] - rust["e_hydro"]) < 1e-8
    assert abs(diag["E_fisher"] - rust["e_fisher"]) < 1e-8
    assert abs(diag["E_impact"] - rust["e_impact"]) < 1e-8


@pytest.mark.parametrize(
    "d_coup,tau_coup",
    [(0.0, 0.0), (0.008, 0.01), (0.014, 0.02)],
)
def test_coupled_lord_shulman_python_vs_rust(d_coup: float, tau_coup: float):
    _, u_py, (cm_py, cp_py) = solve_coupled_lord_shulman(D_coup=d_coup, tau_coup=tau_coup)
    rust = sna.py_option_coupled_lord_shulman(d_coup=d_coup, tau_coup=tau_coup)

    assert abs(cm_py - rust["c_minus"]) < 1e-10
    assert abs(cp_py - rust["c_plus"]) < 1e-10
    assert abs(float(np.max(np.abs(u_py[1]))) - rust["max_leak_sigma"]) < 1e-10


@pytest.mark.parametrize(
    "w,eta,expect_interior,expect_hyperbolic",
    [
        (1.0, 0.0, True, True),
        (0.5, 0.0, True, True),
        (0.5, 0.6, False, True),
        (0.5, -0.6, True, True),
        (0.5, 4.0, False, False),
    ],
)
def test_ico_lord_shulman_and_do_restoration(
    w: float,
    eta: float,
    expect_interior: bool,
    expect_hyperbolic: bool,
):
    py = ico_lord_shulman_and_nash(w=w, eta=eta)
    rust = sna.py_option_ico_lord_shulman_nash(w=w, eta=eta)

    assert py["hyperbolic"] is expect_hyperbolic
    assert rust["hyperbolic"] is expect_hyperbolic
    assert (py["regime"] == "interior (Gr>0)") is expect_interior
    assert rust["interior_gr_pos"] is expect_interior
    assert abs(py["p1_minor"] - rust["p1_minor"]) < 1e-12
    assert abs(py["det_tq"] - rust["det_tq"]) < 1e-12


def test_audit_helper():
    a = run_pyo3_and_python_option_game_audit()
    assert a["sym_spread_value"] == sp.Rational(46, 11)
    assert abs(a["rust_spread_value"] - 46.0 / 11.0) < 1e-12
    assert a["full_enum_count"] == 1
    assert a["ico_interior_gr_pos"] is False
    assert abs(a["yoshida4_l2_norm"] - 1.0) < 1e-10
    assert a["gddf_respects_ceiling"] is True
    assert a["osid_tau_q_rel_err"] < 0.05
    assert abs(a["uvm_butterfly_bid"] - 2.29769) < 0.05


def test_cole_hopf_burgers_python_vs_rust():
    c_w = [1.0, 2.5, 0.8]
    alphas = [-1.5, 0.5, 2.5]
    x_py, v_py, tau_min_py = cole_hopf_burgers_multi_shock(c_w, alphas, lam=2.0, nu=0.015, t=0.4)
    rust = sna.py_option_cole_hopf_burgers(c_w, alphas, lam=2.0, nu=0.015, t=0.4)

    assert tau_min_py > 0.0
    assert abs(tau_min_py - rust["tau_min"]) < 1e-12
    assert np.allclose(v_py, rust["v"], atol=1e-12)
    assert abs(float(np.max(np.abs(np.gradient(v_py, x_py)))) - rust["max_grad"]) < 1e-10


@pytest.mark.parametrize("g_val", [0.0, 2.0, -1.5])
def test_qho_gpe_yoshida4_python_vs_rust(g_val: float):
    py = simulate_qho_gpe_yoshida4(g=g_val, dt=0.01)
    rust = sna.py_option_qho_gpe_yoshida4(g=g_val, dt=0.01)

    assert abs(py["l2_norm"] - 1.0) < 1e-10
    assert abs(rust["l2_norm"] - 1.0) < 1e-10
    assert abs(py["peak_rho"] - rust["peak_rho"]) < 1e-8
    assert abs(py["E_hydro"] - rust["e_hydro"]) < 1e-8
    assert abs(py["E_fisher"] - rust["e_fisher"]) < 1e-8
    assert abs(py["E_impact"] - rust["e_impact"]) < 1e-8


def test_lord_shulman_bateman_spectral_and_akns_soliton():
    py_spec = solve_lord_shulman_bateman_spectral(tau_q=0.05, D=0.04, T=0.25)
    rust_spec = sna.py_option_lord_shulman_bateman_spectral(tau_q=0.05, d=0.04, t_horizon=0.25)

    assert py_spec["underdamped_modes"] == rust_spec["underdamped_modes"]
    assert abs(py_spec["wing_l2"] - rust_spec["wing_l2"]) < 1e-10
    assert abs(py_spec["l2_norm"] - rust_spec["l2_norm"]) < 1e-10

    akns = sna.py_option_akns_nls_soliton(amp=1.5, vel=0.5, t=0.3)
    assert abs(akns["l2_norm"] - 4.0 * 1.5) < 1e-6
    assert abs(akns["velocity"] - 1.0) < 1e-12


def test_literature_criteria_sympy_and_pyo3():
    sym = verify_literature_criteria_sympy()
    assert sym["frey_stremme_dF_match"] is True
    assert sym["kac_diffusivity_match"] is True
    assert sym["ocb_violation_positive"] is True
    assert abs(sym["ocb_exact_value"] - 0.8535533906) < 1e-8
    assert sym["ahn2018_second_moment_match"] is True
    assert abs(sym["ahn2018_psi0_zero"] - 0.7511255445) < 1e-8

    # Pooley-Forsyth-Vetzal (2003) / Le Floc'h (2021) butterfly worst-long ~ 2.29769
    bsb = sna.py_option_uvm_bsb_butterfly(100.0, 90.0, 100.0, 110.0, 0.10, 0.25, 0.15, 0.25, 241, 200.0)
    assert bsb["bid_price"] <= bsb["constant_vol_price"] <= bsb["ask_price"]
    assert abs(bsb["bid_price"] - 2.29769) < 0.05

    # Frey-Stremme (1997) / Cruz-Sevcovic (2019)
    fs_ok = sna.py_option_frey_stremme_check(0.2, 100.0, 0.1, 0.02)
    assert abs(fs_ok["rho_s_gamma"] - 0.2) < 1e-12
    assert abs(fs_ok["sigma_eff"] - 0.25) < 1e-12
    assert fs_ok["is_elliptic"] is True

    fs_bad = sna.py_option_frey_stremme_check(0.2, 100.0, 0.1, -0.15)
    assert fs_bad["is_elliptic"] is False
    assert fs_bad["f_prime"] < 0.0

    # Lu & Raz (2017) 3-state Arrhenius Mpemba
    lr = sna.py_option_lu_raz_mpemba(0.1, 0.42, 1.3)
    assert lr["mpemba_criteria_met"] is True
    assert lr["abs_a2_hot"] < lr["abs_a2_cold"]

    # Ahn et al. (2018, EPL 120, 38003) QHO mixture
    ahn_g = sna.py_option_ahn2018_qho_mixture(1.0, 1.0, 1.0, 1.0, 2001, 10.0)
    assert abs(ahn_g["psi0_zero"] - sym["ahn2018_psi0_zero"]) < 1e-10
    assert abs(ahn_g["e0"] - 0.5) < 1e-12
    assert abs(ahn_g["second_moment"] - 0.5) < 1e-6

    ahn_mix = sna.py_option_ahn2018_qho_mixture(1.0, 1.0, 1.0, 0.4, 2001, 10.0)
    assert abs(ahn_mix["second_moment"] - (1.5 - 0.4)) < 1e-5
    assert abs(ahn_mix["l2_norm"] - 1.0) < 1e-5


def test_benchmark_against_normal_black_scholes():
    bm = sna.py_option_benchmark_vs_bs()

    # Cross-check SymPy exact BS butterfly & call against Rust bs_call_exact
    bs_min_sym = bs_call(100.0, 90.0, 0.10, 0.15, 0.25) - 2.0 * bs_call(100.0, 100.0, 0.10, 0.15, 0.25) + bs_call(100.0, 110.0, 0.10, 0.15, 0.25)
    bs_max_sym = bs_call(100.0, 90.0, 0.10, 0.25, 0.25) - 2.0 * bs_call(100.0, 100.0, 0.10, 0.25, 0.25) + bs_call(100.0, 110.0, 0.10, 0.25, 0.25)
    assert abs(bm["bs_butterfly_sig_min"] - bs_min_sym) < 1e-4
    assert abs(bm["bs_butterfly_sig_max"] - bs_max_sym) < 1e-4
    assert abs(bm["bs_call_sigma20"] - bs_call(100.0, 100.0, 0.0, 0.20, 1.0)) < 1e-4
    assert abs(bm["bs_call_frey_stremme_sigma25"] - bs_call(100.0, 100.0, 0.0, 0.25, 1.0)) < 1e-4

    # Quantitative superiority / separation checks
    assert bm["uvm_butterfly_bid"] < bm["bs_butterfly_sig_max"] < bm["bs_butterfly_sig_mid"] < bm["bs_butterfly_sig_min"] < bm["uvm_butterfly_ask"]
    assert bm["bs_parabolic_wing_l2"] / bm["ls_hyperbolic_wing_l2"] > 10.0
    assert bm["bs_parabolic_wing_l2"] / bm["ls_bateman_spectral_wing_l2"] > 8.0
    assert bm["burgers_nonlinear_max_grad"] / bm["burgers_linear_max_grad"] > 4.0
    assert abs(bm["bs_gaussian_kurtosis"]) < 1e-10
    assert abs(bm["ahn_qho_mixed_kurtosis"]) > 0.5


def test_dual_schubert_qho_fit_and_gddf_flux_audit():
    r_grid = np.linspace(-5.0, 5.0, 401)
    alpha_true, w0_true = 1.15, 0.88
    x = alpha_true * r_grid
    g = np.exp(-(x**2))
    rho0 = (alpha_true / np.sqrt(np.pi)) * g
    rho2 = (alpha_true / (8.0 * np.sqrt(np.pi))) * ((4.0 * x**2 - 2.0) ** 2) * g
    rho_ref = w0_true * rho0 + (1.0 - w0_true) * rho2

    fit = sna.py_option_fit_dual_schubert_qho(r_grid.tolist(), rho_ref.tolist())
    assert fit["fit_l2_err"] < 1e-3
    assert fit["excess_kurtosis"] > 0.0
    assert fit["min_excited_density"] < 1e-3
    assert fit["min_dual_schubert_density"] > 0.0
    assert fit["qfim_channel_sum"] > 0.0

    flux = sna.py_option_gddf_vs_lord_shulman(1.8)
    assert flux["ls_exceeds_ballistic_ceiling"] is True
    assert flux["gddf_respects_ceiling"] is True
    assert flux["min_plucker_channel_product"] > 0.0

    gddf_pde = sna.py_option_gddf_tem_pde(0.05, 0.04, 0.4, 2.0, 0.15, 201, 2.0)
    assert gddf_pde["ls_max_flux_ratio"] > 1.0
    assert gddf_pde["gddf_max_flux_ratio"] < 1.0
    assert gddf_pde["min_plucker_product"] > 0.0

    osid = sna.py_option_g_shp_osid_recovery(0.05, 0.04, 0.30, 161, 2.0)
    assert osid["tau_q_rel_err"] < 0.05
    assert osid["d_rel_err"] < 0.02


def test_phase_abc_cn_uvm_3x3_basket_and_nautilus_backtest():
    # Phase B1: Rannacher Crank-Nicolson UVM BSB grid refinement
    cn_241 = sna.py_option_uvm_bsb_butterfly_cn(100.0, 90.0, 100.0, 110.0, 0.10, 0.25, 0.15, 0.25, 241, 150, 200.0)
    cn_481 = sna.py_option_uvm_bsb_butterfly_cn(100.0, 90.0, 100.0, 110.0, 0.10, 0.25, 0.15, 0.25, 481, 200, 200.0)
    assert cn_481["bid_price"] <= cn_481["constant_vol_price"] <= cn_481["ask_price"]
    assert abs(cn_481["bid_price"] - 2.29769) < 0.015
    assert abs(cn_481["bid_price"] - cn_241["bid_price"]) < 0.02

    # Phase B2: 3x3 multi-strike hedging game via enumerate_plucker_nash
    A3 = sp.Matrix([[1, 4, 2], [3, 1, 5], [2, 3, 1]])
    eqs3 = enumerate_plucker_nash(A3, -A3)
    assert len(eqs3) >= 1
    assert sum(eqs3[0]["x"]) == 1
    assert sum(eqs3[0]["y"]) == 1

    # Phase A + C: NautilusTrader walk-forward backtest + cached open-data loaders
    bt = run_nautilus_walk_forward_backtest(n_bars=180, seed=42)
    assert bt["bars_processed"] == 180
    assert bt["rebalance_steps"] >= 10
    assert bt["ending_balance_usd"] > 0.0
    assert bt["uvm_containment_rate"] == 1.0
    assert bt["gddf_flux_ceiling_respected"] is True
    assert bt["min_dual_schubert_density"] > 0.0
    assert bt["frey_stremme_elliptic_fraction"] > 0.5


def test_cached_fred_and_deribit_loaders(tmp_path):
    fred_file = tmp_path / "fred_VIXCLS.csv"
    fred_file.write_text("DATE,VIXCLS\n2025-01-02,16.5\n2025-01-03,17.2\n", encoding="utf-8")
    df_fred = fetch_fred_csv("VIXCLS", cache_dir=tmp_path, allow_network=False)
    assert len(df_fred) == 2
    assert float(df_fred["VIXCLS"].iloc[-1]) == 17.2

    deribit_file = tmp_path / "deribit_BTC_options.json"
    deribit_file.write_text(
        '{"result": [{"instrument_name": "BTC-28MAR25-100000-C", "mark_iv": 62.5}]}',
        encoding="utf-8",
    )
    chain = fetch_deribit_option_chain("BTC", cache_dir=tmp_path, allow_network=False)
    assert len(chain) == 1
    assert chain[0]["mark_iv"] == 62.5


def test_american_put_2d_spread_and_qho_smile():
    am = sna.py_option_american_put_uvm(100.0, 100.0, 0.05, 0.5, 0.15, 0.30, 201, 100, 200.0)
    assert am["intrinsic_value"] <= am["bid_price"] <= am["constant_vol_price"] <= am["ask_price"]
    # American put must strictly exceed European put value at S0=K=100, r=0.05
    euro_put_mid = bs_call(100.0, 100.0, 0.05, 0.225, 0.5) - 100.0 + 100.0 * np.exp(-0.05 * 0.5)
    assert am["constant_vol_price"] > euro_put_mid

    sp2d = sna.py_option_uvm_2d_spread(100.0, 100.0, 0.0, 0.04, 0.25, 0.20, 0.25, -0.5, 0.5, 31, 200.0)
    assert sp2d["bid_price"] <= sp2d["mid_corr_price"] <= sp2d["ask_price"]
    assert sp2d["bid_price"] > 0.0

    smile = sna.py_option_qho_implied_smile(100.0, 0.04, 0.25, 0.85, 4.0, [85.0, 100.0, 115.0])
    assert len(smile["implied_vols"]) == 3
    assert smile["implied_vols"][0] > smile["implied_vols"][1]
    assert smile["implied_vols"][2] > smile["implied_vols"][1]


def test_mlgru_jeffrey_filter_and_ncm_multiscale_surface():
    filt = sna.py_option_mlgru_jeffrey_filter([0.12, 0.28, 0.19, 0.24], 0.7, 0.18, 0.10, 0.35)
    assert filt["bounds_preserved"] is True
    assert all(0.10 <= v <= 0.35 for v in filt["filtered_vols"])

    surf = sna.py_option_ncm_multiscale_surface(
        100.0, 0.04, 0.25, 0.85, 4.0,
        [80.0, 90.0, 100.0, 110.0, 120.0],
        [80.0, 85.0, 90.0, 95.0, 100.0, 105.0, 110.0, 115.0, 120.0],
    )
    assert surf["vrc_convexity_ok"] is True
    assert surf["min_butterfly_spread"] >= -1e-10
    assert len(surf["fine_prices"]) == 9
