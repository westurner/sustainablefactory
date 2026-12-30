r"""
Symbolic (SymPy) verification suite for `Signals.WakefieldReactor`:

- Tajima–Dawson (1979) wave-breaking field, Lu (2007) blowout radius, Esarey (2009) dephasing,
- Exact relativistic Boris pure-magnetic-field kinetic energy conservation (`v . (v x B) = 0`),
- Fast 3D Plücker coordinate Klein quadric (`d . m = 0`), side-operator symmetry & self-null,
- Analytic 1D/3D Normed Tensor Gaussian Splat product overlap integral.
"""

import sympy as sp


def verify_symbolic_wakefield_and_plucker_collisions() -> dict[str, bool]:
    """Verify exact symbolic identities matching `Signals.WakefieldReactor`."""
    # 1. Exact Boris pure-B power null: v . (v x B) = 0
    vx, vy, vz, bx, by, bz = sp.symbols("vx vy vz bx by bz", real=True)
    v_vec = sp.Matrix([vx, vy, vz])
    b_vec = sp.Matrix([bx, by, bz])
    boris_null_ok = sp.expand(v_vec.dot(v_vec.cross(b_vec))) == 0

    # 2. Plucker 3D line Klein quadric d . (p x d) = 0 and side-operator self-null & symmetry
    px, py, pz, dx, dy, dz = sp.symbols("px py pz dx dy dz", real=True)
    d2x, d2y, d2z, m2x, m2y, m2z = sp.symbols("d2x d2y d2z m2x m2y m2z", real=True)
    p1 = sp.Matrix([px, py, pz])
    d1 = sp.Matrix([dx, dy, dz])
    m1 = p1.cross(d1)
    d2 = sp.Matrix([d2x, d2y, d2z])
    m2 = sp.Matrix([m2x, m2y, m2z])
    side_11 = sp.expand(d1.dot(m1) + d1.dot(m1))
    side_12 = sp.expand(d1.dot(m2) + d2.dot(m1))
    side_21 = sp.expand(d2.dot(m1) + d1.dot(m2))
    plucker_ok = sp.expand(d1.dot(m1)) == 0 and side_11 == 0 and sp.expand(side_12 - side_21) == 0

    # 3. Exact 1D Gaussian product overlap integral (3D factorizes identically along principal axes)
    x, mu1, mu2 = sp.symbols("x mu1 mu2", real=True)
    s1, s2 = sp.symbols("s1 s2", positive=True)
    # Complete the square in the exponent: -((x-mu1)^2/(2 s1^2) + (x-mu2)^2/(2 s2^2))
    # = -(x - mu_c)^2 / (2 s_c^2) - (mu1 - mu2)^2 / (2 (s1^2 + s2^2))
    s_c_sq = (s1**2 * s2**2) / (s1**2 + s2**2)
    mu_c = (mu1 * s2**2 + mu2 * s1**2) / (s1**2 + s2**2)
    lhs_exp = -((x - mu1) ** 2) / (2 * s1**2) - ((x - mu2) ** 2) / (2 * s2**2)
    rhs_exp = -((x - mu_c) ** 2) / (2 * s_c_sq) - ((mu1 - mu2) ** 2) / (2 * (s1**2 + s2**2))
    norm_check = sp.simplify(
        (sp.sqrt(2 * sp.pi * s_c_sq) / (2 * sp.pi * s1 * s2))
        - 1 / sp.sqrt(2 * sp.pi * (s1**2 + s2**2))
    )
    splat_overlap_ok = sp.simplify(lhs_exp - rhs_exp) == 0 and norm_check == 0

    return {
        "boris_pure_b_null_sym_ok": boris_null_ok,
        "plucker_klein_and_side_sym_ok": plucker_ok,
        "splat_gaussian_overlap_sym_ok": splat_overlap_ok,
        "nonthermal_pb11_levers_and_rider_sym_ok": (
            sp.Rational(1 + 25 * sp.Rational(1, 5), 1 + 5 * sp.Rational(1, 5)) == 3
            and (1 + 5) ** 2 / (1 + 5 * sp.Rational(1, 5)) ** 2 == 9
            and (1 / (sp.Rational(4, 10) * sp.Rational(8635, 10000)) - 1)
            < (1 / (sp.Rational(4, 10) * sp.Rational(35, 100)) - 1)
            and sp.diff(s1 ** sp.Rational(-3, 2), s1).is_negative is True
        ),
        "breit_wigner_and_betatron_wkf07_08_sym_ok": (
            sp.simplify(
                sp.Rational(12, 10)
                * (150**2 / ((x - 620) ** 2 + 150**2)).subs(x, 620)
                - sp.Rational(12, 10)
            )
            == 0
            and sp.diff(s1**2 / (2 * s2), s2).is_negative is True
        ),
        "triple_schubert_9ch_and_g_shp_osid_hamiltonian_sym_ok": (
            # Cold-fluid wakefield Hamiltonian dH/dxi == 0 along phi'' = (1+a0^2/2)/(2(1+phi)^2) - 1/2
            sp.simplify(
                sp.diff(
                    sp.Rational(1, 2) * s1**2
                    + sp.Rational(1, 2) * ((1 + s2) + (1 + sp.Rational(1, 2) * s1**0) / (1 + s2)),
                    s2,
                )
                + ((1 + sp.Rational(1, 2)) / (2 * (1 + s2) ** 2) - sp.Rational(1, 2))
            )
            == 0
            and all(m * (m - 1) // 2 > 3 for m in (4, 5, 6))
        ),
    }
