"""Parameterized pytest suite validating Grassmannian Nash Equilibrium identities,
check figures, Zampetakis (2612.06298v1) lemmas, reversible Grover oracle simulation,
and cross-language consistency across Lean 4, Rust/PyO3, and Python/SymPy.

Source provenance: ``data/chats/Grassmannian-Nash-Equilibrium.md``.
"""

from __future__ import annotations

import numpy as np
import pytest
import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.nash_equilibrium import (
    NASH_CHECK_FIGURES,
    NASH_CITATIONS,
    ReversiblePluckerOracle,
    _int_det_exact,
    enumerate_plucker_nash,
    run_pyo3_and_sympy_nash_audit,
    verify_symbolic_nash_identities,
    zampetakis_centered_charge_check,
)


def test_all_symbolic_nash_identities():
    res = verify_symbolic_nash_identities()
    assert len(res) == 12
    for name, ok in res.items():
        assert ok is True, f"Symbolic identity failed: {name}"


@pytest.mark.parametrize(
    "name,A,B,expected_count,expected_mixed_support,expected_mixed_payoffs",
    [
        (
            "matching_pennies",
            sp.Matrix([[1, -1], [-1, 1]]),
            sp.Matrix([[-1, 1], [1, -1]]),
            1,
            ((0, 1), (0, 1)),
            (sp.Integer(0), sp.Integer(0)),
        ),
        (
            "battle_of_the_sexes",
            sp.Matrix([[2, 0], [0, 1]]),
            sp.Matrix([[1, 0], [0, 2]]),
            3,
            ((0, 1), (0, 1)),
            (sp.Rational(2, 3), sp.Rational(2, 3)),
        ),
        (
            "rock_paper_scissors",
            sp.Matrix([[0, -1, 1], [1, 0, -1], [-1, 1, 0]]),
            sp.Matrix([[0, 1, -1], [-1, 0, 1], [1, -1, 0]]),
            1,
            ((0, 1, 2), (0, 1, 2)),
            (sp.Integer(0), sp.Integer(0)),
        ),
        (
            "prisoners_dilemma",
            sp.Matrix([[3, 0], [5, 1]]),
            sp.Matrix([[3, 5], [0, 1]]),
            1,
            ((1,), (1,)),
            (sp.Integer(1), sp.Integer(1)),
        ),
        (
            "stag_hunt",
            sp.Matrix([[4, 1], [3, 2]]),
            sp.Matrix([[4, 3], [1, 2]]),
            3,
            ((0, 1), (0, 1)),
            (sp.Rational(5, 2), sp.Rational(5, 2)),
        ),
    ],
)
def test_enumerate_plucker_nash_canonical_games(
    name: str,
    A: sp.Matrix,
    B: sp.Matrix,
    expected_count: int,
    expected_mixed_support: tuple[tuple[int, ...], tuple[int, ...]],
    expected_mixed_payoffs: tuple[sp.Expr, sp.Expr],
):
    eqs = enumerate_plucker_nash(A, B)
    assert len(eqs) == expected_count, f"{name}: got {len(eqs)} equilibria"
    matches = [eq for eq in eqs if eq["support"] == expected_mixed_support]
    assert len(matches) == 1, f"{name}: expected support {expected_mixed_support}"
    assert matches[0]["payoffs"] == expected_mixed_payoffs
    assert sum(matches[0]["x"]) == 1
    assert sum(matches[0]["y"]) == 1


@pytest.mark.parametrize("N", [3, 5, 7, 9, 15, 21, 35])
def test_zampetakis_n_sources_rust_parametrized(N: int):
    r = sna.py_nash_zampetakis_n_sources(N)
    assert r["matches_2n"] is True
    assert r["l_count"] == N**3 - N
    assert r["h_count"] == N**3 + N
    assert r["doubled_signed_excess"] == 2 * N
    if N == 15:
        assert r["l_count"] == NASH_CHECK_FIGURES["zampetakis_15_L"]
        assert r["h_count"] == NASH_CHECK_FIGURES["zampetakis_15_H"]
        assert r["doubled_signed_excess"] == NASH_CHECK_FIGURES["zampetakis_15_doubled_excess"]


@pytest.mark.parametrize("N", [3, 5, 7, 9, 15])
def test_zampetakis_projective_charge_exhaustive(N: int):
    res = zampetakis_centered_charge_check(N)
    assert res["checked_triples"] == N * N
    assert set(res["k_values"]).issubset({-1, 0, 1})


@pytest.mark.parametrize("n", [3, 5, 7, 15, 25])
def test_generalized_rps_warm_start_pyo3(n: int):
    ws = sna.py_nash_generalized_rps_warm_start(n, 2.0, 150, 0.08, 0.15, 1e-9)
    assert ws["nodes_checked"] == 1
    expected = 1.0 / n
    assert max(abs(v - expected) for v in ws["x"]) < 1e-13
    assert max(abs(v - expected) for v in ws["y"]) < 1e-13
    assert abs(ws["u"] - 2.0) < 1e-12
    assert abs(ws["v"] - 2.0) < 1e-12


@pytest.mark.parametrize("grid", [32, 64, 128])
def test_2x2_phase_diagram_segre_exact(grid: int):
    rep = sna.py_nash_sweep_2x2_phase_diagram(grid, -2.0, 4.0)
    assert rep["total_games"] == grid * grid
    assert rep["max_segre_residual"] == 0.0
    total_count = sum(c for _, _, c in rep["regimes"])
    assert total_count == grid * grid


@pytest.mark.parametrize(
    "name,A,B,m,n,expected_ne_count",
    [
        ("battle_of_the_sexes", [2.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 2.0], 2, 2, 3),
        (
            "rock_paper_scissors",
            [2.0, 1.0, 3.0, 3.0, 2.0, 1.0, 1.0, 3.0, 2.0],
            [2.0, 3.0, 1.0, 1.0, 2.0, 3.0, 3.0, 1.0, 2.0],
            3,
            3,
            1,
        ),
    ],
)
def test_gebr_dpp_multi_nash_and_do_regret_audit(
    name: str, A: list[float], B: list[float], m: int, n: int, expected_ne_count: int
):
    res = sna.py_nash_gebr_dpp_multi(A, B, m, n, 6, 350, 0.12, 0.06, 1e-3, 1e-8)
    assert len(res["equilibria"]) == expected_ne_count, f"{name}: wrong NE count"
    for eq in res["equilibria"]:
        assert eq["max_dev_regret"] <= 1e-8
        assert eq["active_prob_margin"] > 0.0
        assert eq["orientation_sign"] in (-1, 1)


def test_ihara_bass_and_schwinger_2_cocycle_separation():
    k4_minus_e = [(0, 1), (1, 2), (2, 0), (0, 3), (2, 3)]
    r = sna.py_nash_ihara_bass_and_cocycles(4, k4_minus_e, 0.25, [-1, -1, 1])
    assert r["bass_abs_diff"] < 1e-12
    assert abs(r["bass_lhs"] - NASH_CHECK_FIGURES["k4_minus_e_bass_val"]) < 1e-6
    assert abs(r["spectral_radius_b"] - NASH_CHECK_FIGURES["k4_minus_e_spectral_radius"]) < 1e-4
    assert r["holonomy_1_cocycle"] == NASH_CHECK_FIGURES["k4_minus_e_holonomy_1"]
    assert r["product_2_cocycle"] == NASH_CHECK_FIGURES["k4_minus_e_product_2"]


@pytest.mark.parametrize("eps", [1e-2, 1e-3, 1e-4])
def test_gxc_first_order_shift_quadratic_scaling(eps: float):
    A0 = np.array([[2.0, 0.0], [0.0, 1.0]])
    dA = np.array([[0.5, -0.2], [0.3, 0.4]])
    w0 = np.linalg.solve(A0, np.ones(2))
    dw = -np.linalg.solve(A0, dA @ w0)
    res_exact = (A0 + eps * dA) @ (w0 + eps * dw) - np.ones(2)
    expected_rem = (eps**2) * (dA @ dw)
    assert np.max(np.abs(res_exact - expected_rem)) < 1e-14


@pytest.mark.parametrize("steps", [200, 1000])
def test_gxc_homotopy_phase_transition_pyo3(steps: int):
    a0 = [
        3.0, 1.0, 0.5, 0.2,
        0.5, 2.5, 1.0, 0.3,
        1.0, 0.5, 2.2, 0.1,
        0.2, 0.2, 0.2, 0.5,
    ]
    b0 = [
        2.5, 0.8, 0.4, 0.1,
        0.6, 3.0, 0.9, 0.2,
        0.9, 0.4, 2.4, 0.2,
        0.1, 0.1, 0.1, 0.4,
    ]
    a1 = list(a0)
    b1 = list(b0)
    for k in range(4):
        a1[2 * 4 + k] -= 1.8
        b1[k * 4 + 2] -= 1.8
    r = sna.py_nash_gxc_homotopy_track(a0, b0, a1, b1, 4, 4, [0, 1, 2], [0, 1, 2], steps, 1e-6, 1e-8)
    assert r["pivots"] >= 1
    assert r["gxc_steps"] > r["full_solves"]
    assert r["drift_vs_cold"] < 1e-10
    # After strategy 2 drops out, both ([0, 1], [0, 1]) and ([1], [1]) are exact NE
    assert r["end_s1"] == r["end_s2"]
    assert r["end_s1"] in ([0, 1], [1])


def test_plabic_vrc_degenerate_cell_probe():
    r = sna.py_nash_plabic_vrc_probe([1.0, 1.0, 1.0, 1.0], 2, 1e-6)
    assert abs(r["real_shadow"][0] - 0.5) < 1e-10
    assert abs(r["real_shadow"][1] - 0.5) < 1e-10
    assert r["max_imag_leakage"] < 1e-10


@pytest.mark.parametrize(
    "name,A,B,n_iters,expected_marked_count,expected_qubits,min_prob",
    [
        ("bos_2x2", [[2, 0], [0, 1]], [[1, 0], [0, 2]], 1, 3, 75, 0.94),
        ("rps_3x3", [[0, -1, 1], [1, 0, -1], [-1, 1, 0]], [[0, 1, -1], [-1, 0, 1], [1, -1, 0]], 6, 1, 84, 0.99),
    ],
)
def test_reversible_grover_oracle_check_figures(
    name: str,
    A: list[list[int]],
    B: list[list[int]],
    n_iters: int,
    expected_marked_count: int,
    expected_qubits: int,
    min_prob: float,
):
    oracle = ReversiblePluckerOracle(A, B)
    q = oracle.estimate_qubits()
    assert q["total_qubits"] == expected_qubits, f"{name}: qubit mismatch"
    rust_q = sna.py_nash_grover_qubit_estimate(len(A), len(A[0]), max(abs(v) for row in A + B for v in row))
    assert rust_q["total_qubits"] == expected_qubits
    marked, probs = oracle.run_grover(n_iters)
    assert len(marked) == expected_marked_count
    assert float(sum(probs[idx] for idx in marked)) >= min_prob
    if name == "rps_3x3":
        assert marked == [63]


def test_cross_language_audit_and_citations():
    assert "zampetakis_2026" in NASH_CITATIONS
    out = run_pyo3_and_sympy_nash_audit()
    assert all(out["symbolic"].values())
    ra = out["rust_audit"]
    assert abs(ra["bos_mixed_u"] - float(NASH_CHECK_FIGURES["bos_mixed_payoffs"][0])) < 1e-12
    assert ra["bos_grover_total_qubits"] == NASH_CHECK_FIGURES["bos_grover_total_qubits"]
    assert ra["rps_grover_total_qubits"] == NASH_CHECK_FIGURES["rps_grover_total_qubits"]
    assert ra["zampetakis_15_matches"] is True
    assert ra["ihara_holonomy_1"] == 1
    assert ra["ihara_product_2"] == -1


@pytest.mark.parametrize(
    "mat",
    [
        [[7]],
        [[2, 0], [0, 1]],
        [[0, 1, 2], [3, 0, 4], [5, 6, 0]],
        [[1, 2, 3], [2, 4, 6], [7, 8, 9]],
        [[3, 1, 0, 2], [0, 0, 5, 1], [1, 2, 1, 0], [4, 1, 2, 3]],
    ],
)
def test_bareiss_int_det_exact_matches_sympy(mat: list[list[int]]):
    assert _int_det_exact(mat) == int(sp.Matrix(mat).det())


def test_input_validation_guards():
    with pytest.raises(ValueError):
        zampetakis_centered_charge_check(4)
    with pytest.raises(ValueError):
        ReversiblePluckerOracle([], [])
    with pytest.raises(ValueError):
        ReversiblePluckerOracle([[1, 2]], [[1], [2]])
    with pytest.raises(ValueError):
        ReversiblePluckerOracle([[2, 0], [0, 1]], [[1, 0], [0, 2]]).run_grover(-1)


def test_1024x1024_phase_diagram_and_dpp_sympy_pyo3():
    from sustainablefactory.nash_equilibrium import verify_phase_diagram_and_dpp_sympy

    sym = verify_phase_diagram_and_dpp_sympy()
    assert all(sym.values())

    rep = sna.py_nash_sweep_1024_dpp_audit(1024, -2.0, 4.0)
    assert rep["grid"] == 1024
    assert rep["total_games"] == 1_048_576
    assert rep["max_segre_residual"] == 0.0
    assert rep["q1_dpp_equilibria"] == 3
    assert rep["q2_dpp_equilibria"] == 1
    assert rep["q3_dpp_equilibria"] == 1
    assert rep["q4_dpp_equilibria"] == 1
    regimes_dict = {(mask, hm): count for mask, hm, count in rep["regimes"]}
    assert regimes_dict[(0b1001, True)] == 465_124
    assert regimes_dict[(0b0001, False)] == 232_562
    assert regimes_dict[(0b1000, False)] == 232_562
    assert regimes_dict[(0b0100 if False else 0b0010, False)] == 116_281
    # Confirm against standard support enumeration that 3, 1, 1, 1 are ALL non-degenerate NEs
    assert len(sna.py_std_nash_support_enum([2.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 2.0], 2, 2, 1e-9)) == 3
    assert len(sna.py_std_nash_support_enum([-1.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 2.0], 2, 2, 1e-9)) == 1
    assert len(sna.py_std_nash_support_enum([-1.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, -1.0], 2, 2, 1e-9)) == 1
    assert len(sna.py_std_nash_support_enum([2.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, -1.0], 2, 2, 1e-9)) == 1


def test_slavnov_gram_dpp_general_applications_pyo3():
    # General Slavnov-Gram DPP repulsion & greedy selection (e.g., diverse Pareto / asset ensembles)
    ortho = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
    collinear = [[1.0, 0.0, 0.0], [0.99, 0.1, 0.0], [0.98, 0.2, 0.0]]
    ev_ortho = sna.py_slavnov_dpp_evaluate(ortho, 1e-3, 1.0)
    ev_coll = sna.py_slavnov_dpp_evaluate(collinear, 1e-3, 1.0)
    assert ev_ortho["log_det"] > ev_coll["log_det"]
    assert ev_ortho["neg_lambda_log_det"] < ev_coll["neg_lambda_log_det"]
    assert len(ev_ortho["repulsion_grad"]) == 3

    # Greedy DPP selection picks orthogonal diverse subset from a 4-candidate pool
    pool = [[1.0, 0.0], [0.99, 0.05], [0.0, 1.0], [0.05, 0.99]]
    sel = sna.py_slavnov_dpp_greedy_select(pool, 2, 1e-3)
    assert len(sel["selected_indices"]) == 2
    assert set(sel["selected_indices"]) == {0, 2}


def test_degenerate_boundary_continua_and_dpp_sampling():
    # Axis a00 = 0, b11 = 2: continuum x0 in [2/3, 1] x {y0=1} plus pure (0, 0)
    comps = sna.py_nash_degenerate_continua_2x2([0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 2.0], 1e-9)
    conts = [c for c in comps if c["is_continuum"]]
    assert len(conts) == 1
    assert abs(conts[0]["x0_lo"] - 2.0 / 3.0) < 1e-9
    assert abs(conts[0]["x0_hi"] - 1.0) < 1e-9
    assert abs(conts[0]["y0_lo"] - 1.0) < 1e-9

    # Origin a00 = 0, b11 = 0: two 1D continua ({x0=1} x [0,1] and [0,1] x {y0=1}) + (0,0)
    comps_origin = sna.py_nash_degenerate_continua_2x2([0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 0.0], 1e-9)
    assert sum(1 for c in comps_origin if c["is_continuum"]) >= 2

    # Sample diverse points along the continuum [2/3, 1] using Slavnov-Gram DPP
    pts = [[x0, 1.0 - x0] for x0 in np.linspace(2.0 / 3.0, 1.0, 11)]
    sel = sna.py_slavnov_dpp_greedy_select(pts, 2, 1e-4)
    assert set(sel["selected_indices"]) == {0, 10}


@pytest.mark.parametrize("n", [3, 4])
def test_mxn_degenerate_continua_biclique_decomposition(n: int):
    # N x N diagonal game with a_00 = 0 (degenerate continuum) and a_ii = i, b_ii = i + 1
    A = np.diag([0.0] + [float(i) for i in range(1, n)])
    B = np.diag([float(i + 1) for i in range(n)])
    comps = sna.py_nash_degenerate_continua_mxn(A.flatten().tolist(), B.flatten().tolist(), n, n, 1e-9)
    conts = [c for c in comps if c["is_continuum"]]
    assert len(conts) >= 1
    # Verify any convex combination inside the biclique continuum is an exact NE (regret < 1e-9)
    c0 = conts[0]
    x_bar = np.mean(np.asarray(c0["x_vertices"]), axis=0)
    y_bar = np.mean(np.asarray(c0["y_vertices"]), axis=0)
    u = float(x_bar @ A @ y_bar)
    v = float(x_bar @ B @ y_bar)
    assert float(np.max(A @ y_bar) - u) < 1e-9
    assert float(np.max(B.T @ x_bar) - v) < 1e-9
    with pytest.raises(ValueError):
        sna.py_nash_ihara_bass_and_cocycles(4, [(0, 9)], 0.25, [1])
    with pytest.raises(ValueError):
        sna.py_nash_ihara_bass_and_cocycles(4, [(0, 1)], 0.25, [2])
    with pytest.raises(ValueError):
        sna.py_nash_zampetakis_n_sources(10_000_000)
    with pytest.raises(ValueError):
        sna.py_nash_gxc_homotopy_track([1.0], [1.0], [1.0], [1.0], 1, 1, [0], [0], 0, 1e-6, 1e-8)
    with pytest.raises(ValueError):
        sna.py_nash_gxc_homotopy_track([1.0], [1.0], [1.0], [1.0], 1, 1, [5], [0], 10, 1e-6, 1e-8)
    with pytest.raises(ValueError):
        sna.py_nash_grover_qubit_estimate(0, 2, 1)
    with pytest.raises(ValueError):
        sna.py_nash_plabic_vrc_probe([1.0], 1, 0.0)
    with pytest.raises(ValueError):
        sna.py_nash_sweep_2x2_phase_diagram(0, -2.0, 4.0)
