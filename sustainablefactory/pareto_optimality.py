"""Pareto optimality frontier, Kaldor–Hicks welfare, Price of Anarchy / Stability,
Nash Bargaining Solution (NBS), and Eisert–Wilkens–Lewenstein (EWL 1999)
quantum/Grassmannian Pareto escape in Python/SymPy and Rust/PyO3.
"""

from __future__ import annotations

from typing import Any

import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.nash_equilibrium import enumerate_plucker_nash


def pareto_dominates(x: tuple[sp.Expr, sp.Expr], y: tuple[sp.Expr, sp.Expr]) -> bool:
    """Return True iff payoff profile ``x`` strictly Pareto-dominates ``y``."""
    return bool(x[0] >= y[0] and x[1] >= y[1] and (x[0] > y[0] or x[1] > y[1]))


def pareto_frontier_2d_exact(
    points: list[tuple[sp.Expr, sp.Expr]],
) -> list[tuple[sp.Expr, sp.Expr]]:
    """Exact ``O(N log N)`` 2D Pareto frontier over SymPy rational/exact points."""
    if not points:
        return []
    ordered = sorted(points, key=lambda p: (-float(p[0]), -float(p[1])))
    frontier: list[tuple[sp.Expr, sp.Expr]] = []
    best_u2 = -sp.oo
    for u1, u2 in ordered:
        if not frontier or u2 > best_u2:
            frontier.append((u1, u2))
            best_u2 = u2
        elif u1 == frontier[-1][0] and u2 == best_u2:
            frontier.append((u1, u2))
    return frontier


def verify_pareto_sympy_identities() -> dict[str, Any]:
    """Symbolically verify Nash Bargaining symmetry, Prisoner's Dilemma PoA, BoS dominance, and EWL."""
    u1, u2, d = sp.symbols("u1 u2 d", real=True)
    nbs_sym = ((u1 + u2) / 2 - d) ** 2 - (u1 - d) * (u2 - d)
    nbs_sym_factored = sp.factor(nbs_sym)
    nbs_ok = sp.simplify(nbs_sym_factored - (u1 - u2) ** 2 / 4) == 0

    # Prisoner's Dilemma PoA = 3
    pd_A = sp.Matrix([[3, 0], [5, 1]])
    pd_B = sp.Matrix([[3, 5], [0, 1]])
    pd_eqs = enumerate_plucker_nash(pd_A, pd_B)
    pd_ne_welfare = sum(pd_eqs[0]["payoffs"])
    pd_opt_welfare = sp.Integer(6)
    pd_poa = sp.Rational(pd_opt_welfare, pd_ne_welfare)

    # Battle of the Sexes: mixed NE (2/3, 2/3) dominated by 50/50 correlated (3/2, 3/2)
    bos_mixed = (sp.Rational(2, 3), sp.Rational(2, 3))
    bos_corr50 = (sp.Rational(3, 2), sp.Rational(3, 2))
    bos_dom = pareto_dominates(bos_corr50, bos_mixed)

    # EWL Quantum Prisoner's Dilemma at gamma = pi/2
    gamma = sp.pi / 2
    s_ent = sp.sin(gamma) ** 2
    u_qq = sp.simplify(3 * s_ent + (1 - s_ent))
    u_dev = sp.simplify(5 * (1 - s_ent) + s_ent)

    return {
        "nbs_symmetry_identity": nbs_ok,
        "pd_poa": pd_poa,
        "bos_mixed_ne_dominated": bos_dom,
        "ewl_u_qq": u_qq,
        "ewl_u_dev": u_dev,
    }


def run_pareto_and_std_nash_audit() -> dict[str, Any]:
    """Cross-validate standard Nash, Grassmannian Nash, and Pareto audits."""
    bos_a = [2.0, 0.0, 0.0, 1.0]
    bos_b = [1.0, 0.0, 0.0, 2.0]
    std_eqs = sna.py_std_nash_support_enum(bos_a, bos_b, 2, 2, 1e-9)
    lh_eq = sna.py_std_nash_lemke_howson(bos_a, bos_b, 2, 2, 0, 1e-12)
    pareto_bos = sna.py_bimatrix_nash_pareto_audit(bos_a, bos_b, 2, 2, 0.0, 0.0)
    ewl_q = sna.py_ewl_quantum_pd_pareto(float(sp.pi.evalf() / 2.0))

    return {
        "bos_std_count": len(std_eqs),
        "bos_lh_regret": lh_eq["max_dev_regret"],
        "bos_pareto_opt_count": sum(1 for ok in pareto_bos["ne_is_pareto_optimal"] if ok),
        "bos_nbs_payoff": pareto_bos["nbs_payoff"],
        "ewl_q_poa": ewl_q["poa"],
        "ewl_q_escapes": ewl_q["escapes_classical_trap"],
    }
