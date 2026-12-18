"""SymPy symbolic verification for `Signals.ATSC` and `Signals.ATSC3`."""

from __future__ import annotations

import sympy as sp


def klein_quadric_residual(p: tuple[sp.Expr, ...]) -> sp.Expr:
    p12, p13, p14, p23, p24, p34 = p
    return sp.expand(p12 * p34 - p13 * p24 + p14 * p23)


def plucker_from_faces(
    f1: sp.Expr, f2: sp.Expr, f3: sp.Expr, f4: sp.Expr
) -> tuple[sp.Expr, ...]:
    return (
        sp.Integer(1),
        f1,
        f1 * f2,
        f3,
        f3 * (f2 + f4),
        f1 * f3 * f4,
    )


def plabic_square_move(
    f1: sp.Expr, f2: sp.Expr, f3: sp.Expr, f4: sp.Expr
) -> tuple[sp.Expr, ...]:
    s = 1 + f4
    return (f1 * s, f2 * f4 / s, f3 * s, 1 / f4)


def mcweeny_poly(x: sp.Expr) -> sp.Expr:
    return 3 * x**2 - 2 * x**3


def verify_symbolic_atsc_identities() -> dict[str, bool]:
    results: dict[str, bool] = {}

    f1, f2, f3, f4 = sp.symbols("f1 f2 f3 f4", complex=True)
    theta = sp.Symbol("theta", real=True)

    # 1. Plabic boundary map lies on Q4
    p_faces = plucker_from_faces(f1, f2, f3, f4)
    results["plabic_boundary_on_q4"] = sp.simplify(klein_quadric_residual(p_faces)) == 0

    # 2. Global carrier phase invariance on Q4
    e = sp.exp(2 * sp.I * theta)
    p_rot = tuple(e * x for x in p_faces)
    results["klein_quadric_phase_invariance"] = (
        sp.simplify(klein_quadric_residual(p_rot)) == 0
    )

    # 3. Plabic square move preserves Q4
    w_mut = plabic_square_move(f1, f2, f3, f4)
    p_mut = plucker_from_faces(*w_mut)
    results["plabic_square_move_preserves_q4"] = (
        sp.simplify(klein_quadric_residual(p_mut)) == 0
    )

    # 4. Plabic square move f4 involution
    w_mut2 = plabic_square_move(*w_mut)
    results["plabic_square_move_f4_involutive"] = sp.simplify(w_mut2[3] - f4) == 0

    # 5. Signals.Plabic gr24HomogeneousVRC minors satisfy Q4
    x1, x2, xX = sp.symbols("x1 x2 xX", complex=True)
    B = sp.Matrix([[1, 0, -x1, -x1 * (1 + x2)], [0, 1, xX, xX * x2]])
    m01 = B[:, [0, 1]].det()
    m02 = B[:, [0, 2]].det()
    m03 = B[:, [0, 3]].det()
    m12 = B[:, [1, 2]].det()
    m13 = B[:, [1, 3]].det()
    m23 = B[:, [2, 3]].det()
    results["plabic_vrc_homogeneous_q4"] = (
        sp.simplify(klein_quadric_residual((m01, m02, m03, m12, m13, m23))) == 0
    )

    # 6. McWeeny fixed points at 0 and 1
    results["mcweeny_fixed_points"] = (
        mcweeny_poly(sp.Integer(0)) == 0 and mcweeny_poly(sp.Integer(1)) == 1
    )

    # 7 & 8. McWeeny quadratic contraction near 1 and 0
    eps = sp.Symbol("eps", real=True)
    results["mcweeny_quadratic_contraction_one"] = (
        sp.expand((1 - mcweeny_poly(1 - eps)) - eps**2 * (3 - 2 * eps)) == 0
    )
    results["mcweeny_quadratic_contraction_zero"] = (
        sp.expand(mcweeny_poly(eps) - eps**2 * (3 - 2 * eps)) == 0
    )

    # 9. QCI causal asymmetry antisymmetry under H+ / H- swap
    zpr, zpi, zmr, zmi = sp.symbols("zpr zpi zmr zmi", real=True)
    zplr, zpli, zmlr, zmli = sp.symbols("zplr zpli zmlr zmli", real=True)
    zp = zpr + sp.I * zpi
    zm = zmr + sp.I * zmi
    zpl = zplr + sp.I * zpli
    zml = zmlr + sp.I * zmli
    a_fwd = sp.im(zp * sp.conjugate(zml)) - sp.im(zm * sp.conjugate(zpl))
    a_swp = sp.im(zm * sp.conjugate(zpl)) - sp.im(zp * sp.conjugate(zml))
    results["qci_causal_asymmetry_antisymmetry"] = sp.expand(a_fwd + a_swp) == 0

    # 10. Schubert QFIM 2x2 natural gradient inverse
    g_tt, g_tx, g_xx, grad_t, grad_x, eta = sp.symbols(
        "g_tt g_tx g_xx grad_t grad_x eta", real=True
    )
    G = sp.Matrix([[g_tt, g_tx], [g_tx, g_xx]])
    grad = sp.Matrix([grad_t, grad_x])
    det = g_tt * g_xx - g_tx**2
    step = -eta * sp.Matrix([g_xx * grad_t - g_tx * grad_x, -g_tx * grad_t + g_tt * grad_x]) / det
    results["schubert_qfim_natural_step"] = sp.simplify(G * step + eta * grad) == sp.zeros(2, 1)

    # 11. Zadoff-Chu CAZAC unit modulus
    u, n, N = sp.symbols("u n N", real=True, positive=True)
    zc = sp.exp(-sp.I * sp.pi * u * n * (n + 1) / N)
    results["zadoff_chu_cazac_unit_modulus"] = (
        sp.simplify(zc * sp.conjugate(zc)) == 1
    )

    # 12. GF(2) Frobenius squaring for BCH even syndromes: (a + b)^2 == a^2 + b^2 mod 2
    a, b, alpha = sp.symbols("a b alpha")
    results["bch_even_syndrome_frobenius_gf2"] = (
        sp.Poly((a + b) ** 2 - (a**2 + b**2), a, b, modulus=2).is_zero
    )

    # 13. 2-fold alias folding bilinear adjointness: <A x, y>_2 == <x, A^T y>_4
    x0, x1, x2, x3, y0, y1 = sp.symbols("x0 x1 x2 x3 y0 y1", complex=True)
    ax0, ax1 = x0 + x2, x1 + x3
    lhs = ax0 * y0 + ax1 * y1
    rhs = x0 * y0 + x1 * y1 + x2 * y0 + x3 * y1
    results["alias_fold_2x_bilinear_adjoint"] = sp.expand(lhs - rhs) == 0

    return results
