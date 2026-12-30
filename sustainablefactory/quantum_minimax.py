"""Grassmannian Quantum Minimax, Yao's Principle, and Primal–Dual Linear Program
symbolic verification (SymPy) and Rust/PyO3 cross-validation.
"""

from __future__ import annotations

from typing import Any

import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.option_pricing_game import plucker_zero_sum_2x2


def verify_quantum_minimax_sympy_identities() -> dict[str, Any]:
    """Symbolically verify 2x2 LP strong duality via Plücker minors, Yao witness, and Helstrom."""
    C_yao = sp.Matrix([[1, 3], [2, 1]])
    plucker_res = plucker_zero_sum_2x2(C_yao)
    p_star = plucker_res["p"]
    q_star = plucker_res["q"]
    v_star = plucker_res["value"]

    # Check primal and dual indifference: p^T C = (v*, v*), C q = (v*, v*)
    p_vec = sp.Matrix([p_star[0], p_star[1]])
    q_vec = sp.Matrix([q_star[0], q_star[1]])
    primal_eq = list((p_vec.T * C_yao)) == [v_star, v_star]
    dual_eq = list(C_yao * q_vec) == [v_star, v_star]

    # Symbolic trace saddle: Tr(rho(w) M(q)) at w* and q*
    a, b, c, d, w, q = sp.symbols("a b c d w q", real=True)
    D = a - b - c + d
    w_s = (d - c) / D
    q_s = (d - b) / D
    v_s = (a * d - b * c) / D
    tr_w_star = sp.simplify(w_s * (a * q + b * (1 - q)) + (1 - w_s) * (c * q + d * (1 - q)) - v_s)
    tr_q_star = sp.simplify(w * (a * q_s + b * (1 - q_s)) + (1 - w) * (c * q_s + d * (1 - q_s)) - v_s)

    # Helstrom minimax error at theta = pi/6: (1 - sin(pi/6))/2 = 1/4
    helstrom_pi6 = sp.simplify((1 - sp.sin(sp.pi / 6)) / 2)

    return {
        "yao_v_star": v_star,
        "yao_p_star": p_star,
        "yao_q_star": q_star,
        "primal_indifference": primal_eq,
        "dual_indifference": dual_eq,
        "trace_saddle_w_star_zero": tr_w_star == 0,
        "trace_saddle_q_star_zero": tr_q_star == 0,
        "helstrom_pi_div_6": helstrom_pi6,
    }


def run_quantum_minimax_audit() -> dict[str, Any]:
    """Cross-validate SymPy Plücker minimax against Rust Simplex LP & Yao audit."""
    c_yao = [1.0, 3.0, 2.0, 1.0]
    lp = sna.py_zero_sum_primal_dual_lp(c_yao, 2, 2)
    yao = sna.py_yao_principle_audit(c_yao, 2, 2, [0.5, 0.5], [0.5, 0.5])
    qm = sna.py_grassmannian_quantum_minimax_2x2(1.0, 3.0, 2.0, 1.0, float(sp.pi.evalf() / 6.0))
    return {
        "lp_duality_gap": lp["duality_gap"],
        "lp_primal_val": lp["primal_val"],
        "yao_holds": yao["yao_inequality_holds"],
        "qm_trace_v_star": qm["trace_v_star"],
        "qm_helstrom_pi6": qm["helstrom_error"],
    }


class MinimaxOptimizer:
    """Reusable interface for general m x n / N x N minimax, Yao, LP, and robust portfolio optimization.

    Supports ``backend="simplex_lp"`` (arbitrary m x n Tableau Simplex) or
    ``backend="grassmannian_plucker"`` (G-EBR + Slavnov-Gram DPP + Plücker minors).
    """

    def __init__(self, backend: str = "simplex_lp") -> None:
        if backend not in ("simplex_lp", "grassmannian_plucker"):
            raise ValueError(f"Unsupported backend: {backend}")
        self.backend = backend

    def solve_zero_sum(self, c_mat: list[list[float]] | list[float], m: int | None = None, n: int | None = None) -> dict[str, Any]:
        if isinstance(c_mat[0], (list, tuple)):
            m_val = len(c_mat)
            n_val = len(c_mat[0])  # type: ignore[arg-type]
            flat = [float(x) for row in c_mat for x in row]  # type: ignore[union-attr]
        else:
            if m is None or n is None:
                raise ValueError("m and n must be provided for flat matrix input")
            m_val, n_val = m, n
            flat = [float(x) for x in c_mat]  # type: ignore[arg-type]

        if self.backend == "simplex_lp":
            return sna.py_zero_sum_primal_dual_lp(flat, m_val, n_val)
        # Grassmannian Plücker backend on (-C, C)
        a = [-v for v in flat]
        res = sna.py_nash_gebr_dpp_multi(a, flat, m_val, n_val, 8, 450, 0.12, 0.04, 1e-3, 1e-8)
        eq = res["equilibria"][0]
        return {
            "p": eq["x"],
            "q": eq["y"],
            "primal_val": -eq["u"],
            "dual_val": eq["v"],
            "duality_gap": abs(-eq["u"] - eq["v"]),
            "pivots": res["iters_run"],
        }

    def solve_linear_program(
        self, c_obj: list[float], a_ub: list[list[float]], b_ub: list[float]
    ) -> dict[str, Any]:
        m_con = len(a_ub)
        n_var = len(c_obj)
        flat_a = [float(x) for row in a_ub for x in row]
        return sna.py_general_lp_solve(
            [float(c) for c in c_obj], flat_a, [float(b) for b in b_ub], m_con, n_var
        )

    def solve_robust_portfolio(self, returns_mat: list[list[float]]) -> dict[str, Any]:
        n_assets = len(returns_mat)
        n_scenarios = len(returns_mat[0])
        flat_r = [float(x) for row in returns_mat for x in row]
        return sna.py_robust_portfolio_minimax(flat_r, n_assets, n_scenarios, self.backend)
