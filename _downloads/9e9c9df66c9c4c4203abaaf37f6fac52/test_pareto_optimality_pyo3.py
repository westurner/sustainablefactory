"""Parameterized pytest suite validating standard Nash equilibrium (`nash_equilibrium.rs`),
Pareto optimality frontier (`O(N log N)` sweep vs `O(N^2)` naive), Price of Anarchy,
Nash Bargaining Solution, and EWL quantum/Grassmannian Pareto escape across
Python/SymPy and Rust/PyO3.
"""

from __future__ import annotations

import numpy as np
import pytest
import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.pareto_optimality import (
    pareto_frontier_2d_exact,
    run_pareto_and_std_nash_audit,
    verify_pareto_sympy_identities,
)


def test_pareto_sympy_identities():
    res = verify_pareto_sympy_identities()
    assert res["nbs_symmetry_identity"] is True
    assert res["pd_poa"] == sp.Integer(3)
    assert res["bos_mixed_ne_dominated"] is True
    assert res["ewl_u_qq"] == sp.Integer(3)
    assert res["ewl_u_dev"] == sp.Integer(1)


def test_std_nash_vs_grassmannian_nash_pyo3():
    # Battle of the Sexes
    bos_a = [2.0, 0.0, 0.0, 1.0]
    bos_b = [1.0, 0.0, 0.0, 2.0]
    std_eqs = sna.py_std_nash_support_enum(bos_a, bos_b, 2, 2, 1e-9)
    grass_res = sna.py_nash_gebr_dpp_multi(bos_a, bos_b, 2, 2, 6, 350, 0.12, 0.06, 1e-3, 1e-8)
    assert len(std_eqs) == 3
    assert len(grass_res["equilibria"]) == 3
    for drop in range(4):
        lh = sna.py_std_nash_lemke_howson(bos_a, bos_b, 2, 2, drop, 1e-12)
        assert lh["max_dev_regret"] < 1e-12

    # Matching Pennies Fictitious Play
    mp_a = [1.0, -1.0, -1.0, 1.0]
    mp_b = [-1.0, 1.0, 1.0, -1.0]
    fp = sna.py_std_nash_fictitious_play(mp_a, mp_b, 2, 2, 5000)
    assert fp["max_dev_regret"] < 0.02
    assert abs(fp["x"][0] - 0.5) < 0.02


def test_pareto_frontier_2d_complexity_and_exact_parity():
    pts_exact = [
        (sp.Integer(1), sp.Integer(4)),
        (sp.Integer(2), sp.Integer(3)),
        (sp.Integer(2), sp.Integer(2)),
        (sp.Integer(4), sp.Integer(1)),
        (sp.Integer(3), sp.Integer(2)),
    ]
    front_py = pareto_frontier_2d_exact(pts_exact)
    front_rs = sna.py_pareto_frontier_2d([[float(x), float(y)] for x, y in pts_exact])
    assert len(front_py) == len(front_rs["frontier_points"]) == 4
    assert front_rs["sweep_comparisons"] < front_rs["naive_comparisons"]


@pytest.mark.parametrize(
    "name,a,b,expected_poa,expected_opt_ne_count",
    [
        ("prisoners_dilemma", [3.0, 0.0, 5.0, 1.0], [3.0, 5.0, 0.0, 1.0], 3.0, 0),
        ("battle_of_the_sexes", [2.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0, 2.0], 2.25, 2),
        ("stag_hunt", [4.0, 1.0, 3.0, 2.0], [4.0, 3.0, 1.0, 2.0], 2.0, 1),
    ],
)
def test_bimatrix_nash_pareto_audit_parametrized(
    name: str,
    a: list[float],
    b: list[float],
    expected_poa: float,
    expected_opt_ne_count: int,
):
    res = sna.py_bimatrix_nash_pareto_audit(a, b, 2, 2, 0.0, 0.0)
    assert abs(res["price_of_anarchy"] - expected_poa) < 1e-9, f"{name}: poa={res['price_of_anarchy']}"
    opt_count = sum(1 for ok in res["ne_is_pareto_optimal"] if ok)
    assert opt_count == expected_opt_ne_count


def test_ewl_quantum_pareto_and_audit_helper():
    cl = sna.py_ewl_quantum_pd_pareto(0.0)
    assert cl["q_is_nash"] is False
    assert abs(cl["poa"] - 3.0) < 1e-12

    qu = sna.py_ewl_quantum_pd_pareto(float(np.pi / 2.0))
    assert qu["q_is_nash"] is True
    assert qu["escapes_classical_trap"] is True
    assert abs(qu["poa"] - 1.0) < 1e-12
    assert np.allclose(qu["payoff_qq"], [3.0, 3.0], atol=1e-12)

    audit = run_pareto_and_std_nash_audit()
    assert audit["bos_std_count"] == 3
    assert audit["bos_pareto_opt_count"] == 2
    assert audit["ewl_q_escapes"] is True
