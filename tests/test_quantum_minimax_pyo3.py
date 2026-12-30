"""Parameterized pytest suite validating Grassmannian Quantum Minimax,
Yao's Principle, and Primal–Dual Linear Programming across Lean/SymPy and Rust/PyO3.
"""

from __future__ import annotations

import numpy as np
import pytest
import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.quantum_minimax import (
    MinimaxOptimizer,
    run_quantum_minimax_audit,
    verify_quantum_minimax_sympy_identities,
)


def test_quantum_minimax_sympy_identities():
    res = verify_quantum_minimax_sympy_identities()
    assert res["yao_v_star"] == sp.Rational(5, 3)
    assert res["yao_p_star"] == (sp.Rational(1, 3), sp.Rational(2, 3))
    assert res["yao_q_star"] == (sp.Rational(2, 3), sp.Rational(1, 3))
    assert res["primal_indifference"] is True
    assert res["dual_indifference"] is True
    assert res["trace_saddle_w_star_zero"] is True
    assert res["trace_saddle_q_star_zero"] is True
    assert res["helstrom_pi_div_6"] == sp.Rational(1, 4)


@pytest.mark.parametrize(
    "name,c_mat,m,n,expected_v",
    [
        ("yao_2x2", [1.0, 3.0, 2.0, 1.0], 2, 2, 5.0 / 3.0),
        ("matching_pennies", [1.0, -1.0, -1.0, 1.0], 2, 2, 0.0),
        ("rps_3x3", [0.0, -1.0, 1.0, 1.0, 0.0, -1.0, -1.0, 1.0, 0.0], 3, 3, 0.0),
        ("call_spread_2x2", [2.0, 8.0, 6.0, 1.0], 2, 2, 46.0 / 11.0),
    ],
)
def test_primal_dual_lp_strong_duality_parametrized(
    name: str, c_mat: list[float], m: int, n: int, expected_v: float
):
    lp = sna.py_zero_sum_primal_dual_lp(c_mat, m, n)
    assert lp["duality_gap"] < 1e-11, f"{name}: gap={lp['duality_gap']}"
    assert abs(lp["primal_val"] - expected_v) < 1e-11
    assert abs(lp["dual_val"] - expected_v) < 1e-11
    assert abs(sum(lp["p"]) - 1.0) < 1e-12
    assert abs(sum(lp["q"]) - 1.0) < 1e-12


def test_yao_principle_and_quantum_minimax_pyo3():
    c_yao = [1.0, 3.0, 2.0, 1.0]
    yao = sna.py_yao_principle_audit(c_yao, 2, 2, [0.5, 0.5], [0.5, 0.5])
    assert yao["yao_inequality_holds"] is True
    assert yao["best_det_against_q"] <= yao["minimax_v_star"] <= yao["worst_input_for_p"]

    qm = sna.py_grassmannian_quantum_minimax_2x2(1.0, 3.0, 2.0, 1.0, float(np.pi / 6.0))
    assert qm["lp_duality_gap"] < 1e-12
    assert abs(qm["trace_v_star"] - 5.0 / 3.0) < 1e-12
    assert abs(qm["helstrom_error"] - 0.25) < 1e-12

    audit = run_quantum_minimax_audit()
    assert audit["yao_holds"] is True
    assert abs(audit["qm_helstrom_pi6"] - 0.25) < 1e-12


@pytest.mark.parametrize("n", [3, 4, 6, 10])
def test_nxn_quantum_minimax_and_general_optimizer_interface(n: int):
    # Skew-symmetric N x N tournament / zero-sum matrix (unique or exact v* = 0)
    rng = np.random.default_rng(100 + n)
    raw = rng.uniform(-2.0, 2.0, size=(n, n))
    skew = raw - raw.T
    flat = skew.flatten().tolist()

    lp = sna.py_zero_sum_primal_dual_lp(flat, n, n)
    assert lp["duality_gap"] < 1e-10
    assert abs(lp["primal_val"]) < 1e-10
    assert abs(sum(lp["p"]) - 1.0) < 1e-11
    assert abs(sum(lp["q"]) - 1.0) < 1e-11

    qm_n = sna.py_grassmannian_quantum_minimax_nxn(flat, n, float(np.pi / 4.0))
    assert qm_n["lp_duality_gap"] < 1e-10
    assert abs(qm_n["helstrom_error"] - 0.5 * (1.0 - np.sin(np.pi / 4.0))) < 1e-12

    opt = MinimaxOptimizer(backend="simplex_lp")
    glp = opt.solve_linear_program([3.0, 2.0], [[1.0, 1.0], [2.0, 1.0]], [4.0, 5.0])
    assert glp["duality_gap"] < 1e-11
    assert abs(glp["primal_obj"] - 9.0) < 1e-11
    assert np.allclose(glp["x"], [1.0, 3.0], atol=1e-11)

    port = opt.solve_robust_portfolio([[0.10, -0.02, 0.05], [0.02, 0.09, 0.04], [0.04, 0.05, 0.08]])
    assert port["duality_gap"] < 1e-11
    assert port["worst_case_return"] > 0.03
    assert abs(sum(port["weights"]) - 1.0) < 1e-11


def test_application_examples_factory_grid_portfolio_and_query_bounds():
    opt = MinimaxOptimizer(backend="simplex_lp")

    # 1. Sustainable Factory Production & Energy/Carbon Cap LP
    # Maximize 40*x1 + 55*x2 + 70*x3 s.t. power (2x1+3x2+4x3<=120), cooling (x1+2x2+2x3<=70), carbon (3x1+2x2+5x3<=150)
    factory_lp = opt.solve_linear_program(
        [40.0, 55.0, 70.0],
        [[2.0, 3.0, 4.0], [1.0, 2.0, 2.0], [3.0, 2.0, 5.0]],
        [120.0, 70.0, 150.0],
    )
    assert factory_lp["duality_gap"] < 1e-9
    assert factory_lp["primal_obj"] > 2000.0
    assert all(s >= -1e-12 for s in factory_lp["dual_shadow"])

    # 2. Microgrid Dispatch under 4 Weather/Demand Regimes (3 dispatch mixes x 4 regimes)
    dispatch_costs = [
        [12.0, 18.0, 30.0, 24.0],  # Solar-heavy
        [20.0, 15.0, 19.0, 22.0],  # Balanced battery + gas
        [28.0, 25.0, 14.0, 16.0],  # Firm baseload
    ]
    grid_res = opt.solve_zero_sum(dispatch_costs)
    assert grid_res["duality_gap"] < 1e-10
    assert abs(sum(grid_res["p"]) - 1.0) < 1e-11
    flat_grid = [x for row in dispatch_costs for x in row]
    yao_grid = sna.py_yao_principle_audit(flat_grid, 3, 4, [1.0 / 3.0] * 3, [0.25] * 4)
    assert yao_grid["yao_inequality_holds"] is True
    assert yao_grid["minimax_v_star"] <= yao_grid["worst_input_for_p"] + 1e-9

    # 3. 4-Asset x 4-Regime Robust Macro Portfolio Allocation
    returns_4x4 = [
        [0.14, -0.06, -0.10, 0.08],  # Equities
        [-0.02, 0.12, 0.18, -0.01],  # Long-vol / options hedge
        [0.03, 0.04, 0.05, 0.04],    # T-bills
        [0.06, 0.11, -0.04, 0.02],   # Energy futures
    ]
    port4 = opt.solve_robust_portfolio(returns_4x4)
    assert port4["duality_gap"] < 1e-10
    assert port4["worst_case_return"] > 0.035
    assert abs(sum(port4["weights"]) - 1.0) < 1e-11

    # 4. 4x4 Quantum Receiver / Randomized Query Lower Bound
    query_mat = [
        1.0, 4.0, 3.0, 2.0,
        3.0, 1.0, 4.0, 2.0,
        2.0, 3.0, 1.0, 4.0,
        4.0, 2.0, 3.0, 1.0,
    ]
    qm4 = sna.py_grassmannian_quantum_minimax_nxn(query_mat, 4, float(np.pi / 3.0))
    assert qm4["lp_duality_gap"] < 1e-10
    assert abs(qm4["trace_v_star"] - 2.5) < 1e-10
    assert qm4["helstrom_error"] < 0.10

    # 5. JEV (observational) vs. Pearl do() deconfounded robust minimax portfolio
    ret_obs = [0.14, -0.05, 0.04, 0.03, 0.09, 0.04, 0.05, 0.06, 0.07]
    ret_do = [0.06, -0.02, 0.04, 0.03, 0.09, 0.04, 0.05, 0.06, 0.07]
    cdo = sna.py_causal_do_robust_portfolio(ret_obs, ret_do, 3, 3)
    assert cdo["causal_gap"] > 0.0
    assert abs(sum(cdo["do_weights"]) - 1.0) < 1e-11
