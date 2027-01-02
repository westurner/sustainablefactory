"""Grassmannian Plücker-minor Nash equilibrium solver, Zampetakis (2612.06298v1)
algebraic verification, reversible Grover oracle simulator, and Rust/PyO3 audit helpers.

Source provenance: ``data/chats/Grassmannian-Nash-Equilibrium.md``.
Epistemic note: verified finite algebra and numerical checks do NOT prove a
polynomial-time worst-case PPAD/factoring algorithm or an unconditional quantum speedup.
"""

from __future__ import annotations

from itertools import combinations
import math
from typing import Any

import numpy as np
import sympy as sp

NASH_CITATIONS: dict[str, dict[str, str]] = {
    "chat_source": {
        "file": "data/chats/Grassmannian-Nash-Equilibrium.md",
        "title": "Branch • Grassmannian Nash Equilibrium",
        "date": "2026-12-26",
    },
    "zampetakis_2026": {
        "id": "2612.06298v1",
        "title": "Integer Factorization Reduces to Finding Nash Equilibrium",
        "url": "https://hexagonmath.org/2612.06298v1",
    },
    "dgp_2006": {
        "authors": "Daskalakis, Goldberg, Papadimitriou",
        "year": "2006",
        "title": "The Complexity of Computing a Nash Equilibrium",
    },
    "cdt_2009": {
        "authors": "Chen, Deng, Teng",
        "year": "2009",
        "title": "Settling the Complexity of Computing Two-Player Nash Equilibria",
    },
}

NASH_CHECK_FIGURES: dict[str, Any] = {
    "bos_mixed_x": (sp.Rational(2, 3), sp.Rational(1, 3)),
    "bos_mixed_y": (sp.Rational(1, 3), sp.Rational(2, 3)),
    "bos_mixed_payoffs": (sp.Rational(2, 3), sp.Rational(2, 3)),
    "matching_pennies_segre_p": (
        sp.Rational(1, 4),
        sp.Rational(1, 4),
        sp.Rational(1, 4),
        sp.Rational(1, 4),
    ),
    "rps_mixed_prob": sp.Rational(1, 3),
    "zampetakis_15_L": 3360,
    "zampetakis_15_H": 3390,
    "zampetakis_15_doubled_excess": 30,
    "k4_minus_e_bass_u": 0.25,
    "k4_minus_e_bass_val": 0.93091965,
    "k4_minus_e_spectral_radius": 1.521380,
    "k4_minus_e_holonomy_1": 1,
    "k4_minus_e_product_2": -1,
    "bos_grover_total_qubits": 75,
    "rps_grover_total_qubits": 84,
}


def plucker_kernel_coordinates(M: sp.Matrix) -> tuple[list[sp.Expr], sp.Expr]:
    """Return signed ``k × k`` maximal minors (Plücker coordinates) of ``[M | -1]``."""
    k, cols = M.shape
    if k != cols:
        raise ValueError(f"Expected square k x k submatrix, got {k}x{cols}.")
    M_tilde = M.row_join(-sp.ones(k, 1))
    raw_minors: list[sp.Expr] = []
    for j in range(k + 1):
        sub = M_tilde[:, [c for c in range(k + 1) if c != j]]
        raw_minors.append(sp.simplify(((-1) ** j) * sub.det()))
    return raw_minors[:k], raw_minors[k]


def normalize_if_positive(
    minors: list[sp.Expr], u_minor: sp.Expr
) -> tuple[bool, list[sp.Expr] | None, sp.Expr | None]:
    """Check strict same-sign positivity of strategy minors and normalize to the simplex."""
    total = sp.simplify(sum(minors))
    if total == 0:
        return False, None, None
    if all(m > 0 for m in minors) or all(m < 0 for m in minors):
        probs = [sp.simplify(m / total) for m in minors]
        payoff = sp.simplify(u_minor / total)
        return True, probs, payoff
    return False, None, None


def enumerate_plucker_nash(A: sp.Matrix, B: sp.Matrix) -> list[dict[str, Any]]:
    """Enumerate all non-degenerate Nash equilibria of an ``m × n`` bimatrix game ``(A, B)``.

    Payoff entries must be concrete numeric or rational values (not free SymPy symbols).
    """
    m, n = A.shape
    if m == 0 or n == 0:
        raise ValueError("Payoff matrices A and B must be non-empty.")
    if B.shape != (m, n):
        raise ValueError("Payoff matrices A and B must have the same shape.")

    equilibria: list[dict[str, Any]] = []
    for k in range(1, min(m, n) + 1):
        for s1 in combinations(range(m), k):
            for s2 in combinations(range(n), k):
                a_sub = A.extract(list(s1), list(s2))
                bt_sub = B.T.extract(list(s2), list(s1))

                y_minors, u_minor = plucker_kernel_coordinates(a_sub)
                y_ok, y_sub, u_val = normalize_if_positive(y_minors, u_minor)
                if not y_ok or y_sub is None or u_val is None:
                    continue

                x_minors, v_minor = plucker_kernel_coordinates(bt_sub)
                x_ok, x_sub, v_val = normalize_if_positive(x_minors, v_minor)
                if not x_ok or x_sub is None or v_val is None:
                    continue

                x_full = sp.zeros(m, 1)
                for idx, val in zip(s1, x_sub):
                    x_full[idx] = val
                y_full = sp.zeros(n, 1)
                for idx, val in zip(s2, y_sub):
                    y_full[idx] = val

                p1_payoffs = A * y_full
                p2_payoffs = B.T * x_full
                p1_br = all(
                    sp.simplify(p1_payoffs[r] - u_val) <= 0
                    for r in range(m)
                    if r not in s1
                )
                p2_br = all(
                    sp.simplify(p2_payoffs[c] - v_val) <= 0
                    for c in range(n)
                    if c not in s2
                )
                if p1_br and p2_br:
                    equilibria.append(
                        {
                            "support": (s1, s2),
                            "x": list(x_full),
                            "y": list(y_full),
                            "payoffs": (u_val, v_val),
                            "x_minors": x_minors,
                            "y_minors": y_minors,
                        }
                    )
    return equilibria


def zampetakis_centered_charge_check(N: int) -> dict[str, Any]:
    """Exhaustively check ``eq:charge`` over all triples ``(w1, w2, w3)`` with sum ``1 mod N``."""
    if N < 3 or N % 2 == 0:
        raise ValueError(f"N must be an odd integer >= 3, got {N}")
    half = (N - 1) // 2

    def centered(v: int) -> int:
        r = v % N
        return r - N if r > half else r

    k_values: set[int] = set()
    checked = 0
    for w1 in range(N):
        for w2 in range(N):
            w3 = (1 - w1 - w2) % N
            s1, s2, s3 = centered(2 * w1 - 1), centered(2 * w2 - 1), centered(2 * w3 - 1)
            total = 1 + s1 + s2 + s3
            assert total % N == 0
            k = total // N
            assert k in (-1, 0, 1)
            k_values.add(k)
            checked += 1
    return {"N": N, "checked_triples": checked, "k_values": sorted(k_values)}


def verify_symbolic_nash_identities() -> dict[str, bool]:
    """Symbolically verify the core identities formalized in ``Signals.NashEquilibrium``."""
    x0, x1, y0, y1 = sp.symbols("x0 x1 y0 y1")
    a00, a01, a10, a11 = sp.symbols("a00 a01 a10 a11")
    b00, b01, b10, b11 = sp.symbols("b00 b01 b10 b11")
    c, s, t, N = sp.symbols("c s t N")
    a_bq, px, py, qx, qy = sp.symbols("a_bq px py qx qy")
    eps = sp.symbols("eps")

    # 1. Segre / Klein quadric
    segre_ok = sp.simplify((x0 * y0) * (x1 * y1) - (x0 * y1) * (x1 * y0)) == 0

    # 2. Generic 2x2 division-free spinor indifference & Segre residual
    wy0, wy1 = a11 - a01, a00 - a10
    u_num = a00 * a11 - a01 * a10
    wx0, wx1 = b11 - b10, b00 - b01
    v_num = b00 * b11 - b01 * b10
    spinor_indiff_ok = (
        sp.simplify(a00 * wy0 + a01 * wy1 - u_num) == 0
        and sp.simplify(a10 * wy0 + a11 * wy1 - u_num) == 0
        and sp.simplify(b00 * wx0 + b10 * wx1 - v_num) == 0
        and sp.simplify(b01 * wx0 + b11 * wx1 - v_num) == 0
    )
    spinor_segre_ok = sp.simplify((wx0 * wy0) * (wx1 * wy1) - (wx0 * wy1) * (wx1 * wy0)) == 0

    # 3. Generic 2x2 Plücker kernel orthogonality
    A_gen = sp.Matrix([[a00, a01], [a10, a11]])
    A_tilde = A_gen.row_join(-sp.ones(2, 1))
    minors_y, u_m = plucker_kernel_coordinates(A_gen)
    ker_prod = A_tilde * sp.Matrix(minors_y + [u_m])
    ker_ok = all(sp.simplify(ker_prod[i, 0]) == 0 for i in range(2))

    # 4. Zampetakis conic chart norm-1 & inverse round-trip
    U = (1 + c * s**2) / (1 - c * s**2)
    V = (2 * s) / (1 - c * s**2)
    conic_norm_ok = sp.simplify(U**2 - c * V**2 - 1) == 0
    conic_inv_ok = sp.simplify(V / (U + 1) - s) == 0

    # 5. Zampetakis N-sources counts & doubled signed excess
    L_expr = (N - 2) * (N + 1) ** 2 + 2 * (N + 1)
    H_expr = N**2 * (N - 1) + N * (N + 1)
    n_sources_ok = (
        sp.simplify(L_expr - (N**3 - N)) == 0
        and sp.simplify(H_expr - (N**3 + N)) == 0
        and sp.simplify(
            2 * N**3 * (H_expr - L_expr) - (H_expr * (H_expr - 1) - L_expr * (L_expr - 1)) - 2 * N
        )
        == 0
    )

    # 6. Zampetakis projective involution & boundary count
    inv_ok = sp.simplify(1 / (1 + 1 / t) - (1 - 1 / (1 + t))) == 0
    boundary_ok = (
        sp.simplify((N**2 + N + 1) + 3 - 3 * (N + 1) - (N - 1) ** 2) == 0
        and sp.simplify((N - 1) ** 2 - N * (N - 2) - 1) == 0
    )

    # 7. Biquadratic norm multiplicativity & squaring
    def normA(x: sp.Expr, y: sp.Expr) -> sp.Expr:
        return x**2 - a_bq * y**2

    rx = px * qx + a_bq * py * qy
    ry = px * qy + py * qx
    biquad_ok = sp.simplify(normA(rx, ry) - normA(px, py) * normA(qx, qy)) == 0

    # 8. First-order QCI-GXC perturbation identity on a generic 2x2 matrix
    d00, d01, d10, d11 = sp.symbols("d00 d01 d10 d11")
    w0, w1, dw0, dw1 = sp.symbols("w0 w1 dw0 dw1")
    M = sp.Matrix([[a00, a01], [a10, a11]])
    dM = sp.Matrix([[d00, d01], [d10, d11]])
    w_vec = sp.Matrix([w0, w1])
    dw_vec = sp.Matrix([dw0, dw1])
    ones = sp.Matrix([1, 1])
    # Exact symbolic residual identity: (M + eps dM)(w + eps dw) = Mw + eps(M dw + dM w) + eps^2 dM dw
    lhs = (M + eps * dM) * (w_vec + eps * dw_vec)
    rhs = M * w_vec + eps * (M * dw_vec + dM * w_vec) + eps**2 * (dM * dw_vec)
    gxc_ok = all(sp.simplify(lhs[i] - rhs[i]) == 0 for i in range(2))
    # Also verify exact substitution when Mw = 1 and M dw = -dM w using inverse
    gxc_sub_ok = True
    try:
        M_num = sp.Matrix([[2, 0], [0, 1]])
        dM_num = sp.Matrix([[1, 2], [3, -1]])
        w_num = M_num.inv() * ones
        dw_num = -(M_num.inv() * (dM_num * w_num))
        res_num = (M_num + eps * dM_num) * (w_num + eps * dw_num) - ones - eps**2 * (dM_num * dw_num)
        gxc_sub_ok = all(sp.simplify(res_num[i]) == 0 for i in range(2))
    except Exception:
        gxc_sub_ok = False

    return {
        "segre_plucker_quadric": segre_ok,
        "spinor_2x2_indifference": spinor_indiff_ok,
        "spinor_2x2_segre": spinor_segre_ok,
        "plucker_kernel_orthogonality_2x2": ker_ok,
        "zampetakis_conic_norm": conic_norm_ok,
        "zampetakis_conic_inverse": conic_inv_ok,
        "zampetakis_n_sources_and_excess": n_sources_ok,
        "zampetakis_involution": inv_ok,
        "zampetakis_boundary_one_source": boundary_ok,
        "zampetakis_biquadratic_norm_mul": biquad_ok,
        "gxc_perturbation_expansion": gxc_ok,
        "gxc_perturbation_exact_residual": gxc_sub_ok,
    }


def _int_det_exact(mat: list[list[int]]) -> int:
    """Exact fraction-free Bareiss determinant over Python arbitrary-precision ints in O(k^3)."""
    k = len(mat)
    if k == 0:
        return 1
    if k == 1:
        return mat[0][0]
    a = [row[:] for row in mat]
    sign = 1
    prev_pivot = 1
    for i in range(k - 1):
        if a[i][i] == 0:
            swap_row = -1
            for r in range(i + 1, k):
                if a[r][i] != 0:
                    swap_row = r
                    break
            if swap_row == -1:
                return 0
            a[i], a[swap_row] = a[swap_row], a[i]
            sign = -sign
        piv = a[i][i]
        for r in range(i + 1, k):
            for c in range(i + 1, k):
                a[r][c] = (a[r][c] * piv - a[r][i] * a[i][c]) // prev_pivot
            a[r][i] = 0
        prev_pivot = piv
    return sign * a[k - 1][k - 1]


def _signed_minors_int(sub: list[list[int]]) -> tuple[list[int], int]:
    k = len(sub)
    aug = [row + [-1] for row in sub]
    minors: list[int] = []
    for drop in range(k + 1):
        m = [[aug[r][c] for c in range(k + 1) if c != drop] for r in range(k)]
        minors.append(((-1) ** drop) * _int_det_exact(m))
    return minors[:k], minors[k]


class ReversiblePluckerOracle:
    """Bit-exact division-free integer oracle for Grover support-search simulation."""

    def __init__(self, A: list[list[int]], B: list[list[int]]) -> None:
        if not A or not B or not A[0] or not B[0]:
            raise ValueError("Payoff matrices A and B must be non-empty.")
        m, n = len(A), len(A[0])
        if len(B) != m or any(len(r) != n for r in A) or any(len(r) != n for r in B):
            raise ValueError("Payoff matrices A and B must be rectangular with identical shape.")
        self.A = A
        self.B = B
        self.m = m
        self.n = n
        self.k_max = min(self.m, self.n)
        max_abs = max(abs(v) for row in A + B for v in row)
        bound = int(math.ceil((self.k_max ** (self.k_max / 2.0)) * (max_abs ** (self.k_max + 1)) * (self.k_max + 1) + 1))
        self.bits = int(math.ceil(math.log2(max(bound, 2)))) + 2

    def estimate_qubits(self) -> dict[str, int]:
        support_q = self.m + self.n
        minor_q = 2 * (self.k_max + 1) * self.bits
        flag_q = 5
        scratch_q = 2 * self.bits + max(self.m, self.n)
        return {
            "support_qubits": support_q,
            "bit_width_b": self.bits,
            "minor_ancillas": minor_q,
            "flag_qubits": flag_q,
            "scratch_qubits": scratch_q,
            "total_qubits": support_q + minor_q + flag_q + scratch_q,
        }

    def is_marked(self, mask1: int, mask2: int) -> bool:
        s1 = [i for i in range(self.m) if (mask1 >> i) & 1]
        s2 = [j for j in range(self.n) if (mask2 >> j) & 1]
        if len(s1) == 0 or len(s1) != len(s2):
            return False
        a_sub = [[self.A[i][j] for j in s2] for i in s1]
        bt_sub = [[self.B[i][j] for i in s1] for j in s2]
        wy, u_num = _signed_minors_int(a_sub)
        wx, v_num = _signed_minors_int(bt_sub)
        all_pos_y = all(w > 0 for w in wy)
        all_neg_y = all(w < 0 for w in wy)
        all_pos_x = all(w > 0 for w in wx)
        all_neg_x = all(w < 0 for w in wx)
        if not ((all_pos_y or all_neg_y) and (all_pos_x or all_neg_x)):
            return False
        sy_sign = 1 if all_pos_y else -1
        sx_sign = 1 if all_pos_x else -1
        for r in range(self.m):
            if r not in s1:
                payoff_num = sum(self.A[r][s2[idx]] * wy[idx] for idx in range(len(s2)))
                if sy_sign * (u_num - payoff_num) < 0:
                    return False
        for c in range(self.n):
            if c not in s2:
                payoff_num = sum(self.B[s1[idx]][c] * wx[idx] for idx in range(len(s1)))
                if sx_sign * (v_num - payoff_num) < 0:
                    return False
        return True

    def run_grover(self, n_iters: int) -> tuple[list[int], np.ndarray]:
        if n_iters < 0:
            raise ValueError(f"n_iters must be >= 0, got {n_iters}")
        if self.m + self.n > 14:
            raise ValueError(
                f"Statevector simulation capped at m + n <= 14 (got {self.m + self.n})."
            )
        dim = 1 << (self.m + self.n)
        marked = [
            idx
            for idx in range(dim)
            if self.is_marked(idx >> self.n, idx & ((1 << self.n) - 1))
        ]
        marked_set = set(marked)
        psi = np.full(dim, 1.0 / math.sqrt(dim), dtype=np.complex128)
        for _ in range(n_iters):
            for idx in marked_set:
                psi[idx] = -psi[idx]
            psi = 2.0 * np.mean(psi) - psi
        return marked, np.abs(psi) ** 2


def verify_phase_diagram_and_dpp_sympy() -> dict[str, bool]:
    """Symbolically verify the 2x2 phase-diagram payoffs/Segre identity and 2-point Slavnov-Gram DPP."""
    a00, b11 = sp.symbols("a00 b11", positive=True)
    A = sp.Matrix([[a00, 0], [0, 1]])
    B = sp.Matrix([[1, 0], [0, b11]])
    y_minors, u_m = plucker_kernel_coordinates(A)
    x_minors, v_m = plucker_kernel_coordinates(B.T)
    y_ok, y_probs, u_val = normalize_if_positive(y_minors, u_m)
    x_ok, x_probs, v_val = normalize_if_positive(x_minors, v_m)

    segre_res = sp.simplify(
        (x_probs[0] * y_probs[0]) * (x_probs[1] * y_probs[1])
        - (x_probs[0] * y_probs[1]) * (x_probs[1] * y_probs[0])
    )
    u_match = sp.simplify(u_val - a00 / (1 + a00)) == 0
    v_match = sp.simplify(v_val - b11 / (1 + b11)) == 0

    # 2x2 Slavnov-Gram DPP determinant: det(Z Z^T + eps I_2)
    z11, z12, z21, z22 = sp.symbols("z11 z12 z21 z22", real=True)
    eps = sp.Symbol("eps", positive=True)
    Z = sp.Matrix([[z11, z12], [z21, z22]])
    dpp_mat = Z * Z.T + eps * sp.eye(2)
    dpp_det = sp.simplify(dpp_mat.det() - (z11 * z22 - z12 * z21) ** 2 - eps * (z11**2 + z12**2 + z21**2 + z22**2) - eps**2)

    return {
        "mixed_positive": bool(y_ok and x_ok),
        "u_star_matches": u_match,
        "v_star_matches": v_match,
        "segre_residual_zero": segre_res == 0,
        "slavnov_gram_dpp_det_identity": dpp_det == 0,
    }


def run_pyo3_and_sympy_nash_audit() -> dict[str, Any]:
    """Cross-check Python/SymPy results against the Rust/PyO3 ``signals_numerical_adapter``."""
    import signals_numerical_adapter as sna

    sym_results = verify_symbolic_nash_identities()
    rust_audit = sna.py_audit_nash_equilibrium()
    phase_128 = sna.py_nash_sweep_2x2_phase_diagram(128, -2.0, 4.0)
    k4_minus_e = [(0, 1), (1, 2), (2, 0), (0, 3), (2, 3)]
    ihara = sna.py_nash_ihara_bass_and_cocycles(4, k4_minus_e, 0.25, [-1, -1, 1])
    return {
        "symbolic": sym_results,
        "rust_audit": rust_audit,
        "phase_128": phase_128,
        "ihara_k4_minus_e": ihara,
    }
