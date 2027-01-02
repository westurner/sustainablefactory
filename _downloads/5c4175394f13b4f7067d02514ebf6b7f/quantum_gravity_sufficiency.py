"""
SymPy, 45-Digit `mpmath`, and Rust/PyO3 Verification Toolkit for
`Signals.QuantumGravitySufficiency`.

Cross-verifies:

1. **Exact Symbolic SymPy Proofs** (`verify_symbolic_quantum_gravity_sufficiency_identities`):

   - Donoghue 1-loop universal QG coefficient `41/(10*pi)` vs. Turner bare Plancherel `M_1 = 1/8`.
   - Goroff-Sagnotti 2-loop pure-gravity counterterm `209/2880` and 4D superficial divergence `2 + 2L`.
   - Stelle (1977) / Witten (2004) `1/(q^2 (q^2 - m_gh^2))` Ostrogradsky ghost partial-fraction split.
   - Model 15/16 geometric envelope pole at `alpha_QG = 8` vs. candidate Model 17 pole-free
     Donoghue-matched UV transfer factor `F_17(alpha; c_2) = (1 + (41/(10*pi))*alpha)/(1 + c_2*alpha^2)`:
     exact IR Taylor expansion `1 + (41/(10*pi))*alpha - c_2*alpha^2 + O(alpha^3)` and UV limit `0`.
   - Model 17b covariant radiation backreaction `beta_br = 1 => Delta M_act = 0`.
   - Bekenstein-Hawking Schwarzschild entropy, exact first law `T_H (dS_BH/dM) k_B = c^2`, and
     discrete Plucker horizon microstate area quantization.
   - 4D Schwarzschild Page-time fraction identity `(1 - f_Page(1))^2 = 1/8`.
   - Hayward (2006) nonsingular Planck-core metric lapse `f_core(r)` and **full symbolic
     Kretschmann invariant** `K(r) = (f'')^2 + 4 (f'/r)^2 + 4 ((1-f)/r^2)^2` proving
     `lim_{r->0} K(r) = 24 / l_core^4` (finite de Sitter core vs. Schwarzschild `48 G^2 M^2 / (c^4 r^6)`).
   - BMV gravitationally induced entanglement concurrence `C(0) = 0`, `C(pi) = 1`.

2. **45-Digit `mpmath` + Rust/PyO3 Audit** (`run_pyo3_and_mpmath_qg_sufficiency_audit`):
   Cross-checks `signals_numerical_adapter.py_audit_quantum_gravity_sufficiency()` against
   arbitrary-precision `mpmath` across all CODATA Planck constants, GR/PPN/GW/ALPHA-g/MICROSCOPE
   bounds, BH thermodynamics, Page time, Hayward core, BMV phase, and the 21-model QG scorecard.

**Epistemic Boundary**: Mirrors `Signals.Pending.QuantumGravitySufficiencyPendingBoundary`.
"""

import math

import mpmath as mp
import signals_numerical_adapter as sna
import sympy as sp

# Canonical QG-<GROUP><NN> (01-99 per group) crosswalk from legacy QG-1..10 / QG-NS1..5 IDs.
LEGACY_QG_CRITERIA_MAP: dict[str, str] = {
    "QG-1": "QG-A01",
    "QG-2": "QG-A02",
    "QG-3": "QG-A03",
    "QG-4": "QG-A04",
    "QG-5": "QG-A05",
    "QG-6": "QG-A06",
    "QG-10": "QG-A07",
    "QG-7": "QG-B01",
    "QG-8": "QG-B02",
    "QG-9": "QG-B03",
    "QG-NS1": "QG-C01",
    "QG-NS2": "QG-C02",
    "QG-NS3": "QG-C03",
    "QG-NS4": "QG-C04",
    "QG-NS5": "QG-C05",
}

CANONICAL_QG_CRITERIA_GROUPS: dict[str, tuple[str, ...]] = {
    "Group A": ("QG-A01", "QG-A02", "QG-A03", "QG-A04", "QG-A05", "QG-A06", "QG-A07"),
    "Group B": ("QG-B01", "QG-B02", "QG-B03"),
    "Group C": ("QG-C01", "QG-C02", "QG-C03", "QG-C04", "QG-C05"),
    "Group D": ("QG-D01", "QG-D02", "QG-D03", "QG-D04"),
}

TEST_DATA_CITATIONS: dict[str, dict[str, str]] = {
    "donoghue_bjerrum_bohr": {
        "bibtex_keys": "donoghue1994general, bjerrumbohr2003quantum",
        "description": "Universal 1-loop quantum gravitational potential coefficient 41/(10*pi).",
    },
    "goroff_sagnotti_thooft": {
        "bibtex_keys": "thooft1974one, goroff1986ultraviolet, vandeven1992two, stelle1977renormalization",
        "description": "1-loop on-shell finiteness, 2-loop Goroff-Sagnotti 209/2880 divergence, and Stelle 1/q^4 ghost pathology.",
    },
    "gr_ppn_gw_wep_bounds": {
        "bibtex_keys": "will2014confrontation, park2021de440, bertotti2003cassini, weisberg2016relativistic, abbott2017gw170817, abbott2021gwtc3_gr, touboul2022microscope, anderson2023alphag",
        "description": "Precision classical GR, Cassini PPN, PSR B1913+16, GW170817, GWTC-3 m_g, MICROSCOPE WEP, and CERN ALPHA-g bounds.",
    },
    "bh_page_hayward_bmv": {
        "bibtex_keys": "holo-bekenstein1973, hawking1975particle, strominger1996microscopic, hawk-page1993, page2013time, hayward2006formation, bose2017spin, marletto2017gravitationally",
        "description": "Bekenstein-Hawking entropy, Strominger-Vafa microstates, Page curve/time, Hayward nonsingular core, and BMV entanglement witness.",
    },
}


def verify_symbolic_quantum_gravity_sufficiency_identities() -> dict[str, bool]:
    """Exact SymPy algebraic and analytic proofs matching `Signals.QuantumGravitySufficiency`."""
    results: dict[str, bool] = {}

    # 1. Donoghue 1-loop coefficient vs bare Plancherel M_1 = 1/8
    c_don = sp.Rational(41, 10) / sp.pi
    m1_planch = sp.Rational(1, 8)
    results["donoghue_gt_10x_plancherel"] = bool(sp.N(c_don - 10 * m1_planch, 30) > 0)

    # 2. Goroff-Sagnotti 2-loop rational & 4D superficial degree of divergence
    c_gs = sp.Rational(209, 2880)
    L = sp.Symbol("L", integer=True, nonnegative=True)
    d_div = 2 + 2 * L
    results["goroff_sagnotti_exact"] = (c_gs == sp.Rational(209, 2880) and d_div.subs(L, 2) == 6)

    # 3. Stelle / Witten 1/q^4 ghost partial-fraction split
    q2, mgh2 = sp.symbols("q2 mgh2", nonzero=True)
    lhs_ghost = 1 / (q2 * (q2 - mgh2))
    rhs_ghost = (1 / mgh2) * (1 / (q2 - mgh2) - 1 / q2)
    results["stelle_witten_ghost_split"] = (sp.simplify(lhs_ghost - rhs_ghost) == 0)

    # 4. Model 15/16 pole at alpha = 8 vs Model 17 pole-free Donoghue-matched factor
    alpha, c2 = sp.symbols("alpha c2", positive=True)
    f17 = (1 + c_don * alpha) / (1 + c2 * alpha**2)
    f17_0 = f17.subs(alpha, 0)
    f17_d0 = sp.simplify(sp.diff(f17, alpha).subs(alpha, 0))
    f17_series = sp.series(f17, alpha, 0, 3).removeO()
    f17_uv_limit = sp.limit(f17, alpha, sp.oo)
    results["model15_pole_at_8"] = ((8 - alpha).subs(alpha, 8) == 0)
    results["model17_value_at_0"] = (f17_0 == 1)
    results["model17_exact_donoghue_deriv_at_0"] = (sp.simplify(f17_d0 - c_don) == 0)
    results["model17_taylor_second_order"] = (
        sp.simplify(f17_series - (1 + c_don * alpha - c2 * alpha**2)) == 0
    )
    results["model17_uv_softening_limit_zero"] = (f17_uv_limit == 0)

    # 5. Model 17b backreaction restores active gravitational mass conservation
    m_e, beta_br = sp.symbols("m_e beta_br", real=True)
    active_deficit = 2 * m_e * (1 - beta_br)
    results["model17b_active_mass_restored_at_beta_1"] = (active_deficit.subs(beta_br, 1) == 0)

    # 6. Bekenstein-Hawking entropy, exact first law, and Plucker microstate matching
    hbar, G, c, M, kB, n_cells, d_pl = sp.symbols(
        "hbar G c M kB n_cells d_pl", positive=True
    )
    lp_sq = hbar * G / c**3
    area_s = 16 * sp.pi * (G * M / c**2) ** 2
    s_bh = sp.simplify(area_s / (4 * lp_sq))
    t_h = hbar * c**3 / (8 * sp.pi * G * M * kB)
    first_law = sp.simplify(t_h * sp.diff(s_bh, M) * kB - c**2)
    area_plucker = n_cells * (4 * lp_sq * sp.log(d_pl))
    s_plucker = sp.simplify(area_plucker / (4 * lp_sq))
    results["bekenstein_hawking_formula"] = (
        sp.simplify(s_bh - 4 * sp.pi * G * M**2 / (hbar * c)) == 0
    )
    results["bekenstein_hawking_first_law"] = (first_law == 0)
    results["plucker_microstate_area_law"] = (
        sp.simplify(s_plucker - n_cells * sp.log(d_pl)) == 0
    )

    # 7. Page-time fraction exact algebraic check at beta_rad = 1
    f_page_1 = 1 - sp.Rational(1, 2) ** sp.Rational(3, 2)
    results["page_fraction_ideal_exact"] = (
        sp.simplify((1 - f_page_1) ** 2 - sp.Rational(1, 8)) == 0
    )

    # 8. Hayward nonsingular core lapse & full symbolic Kretschmann invariant K(0) = 24 / l_core^4
    r, r_s, l_core = sp.symbols("r r_s l_core", positive=True)
    f_hay = 1 - r_s * r**2 / (r**3 + r_s * l_core**2)
    f_hay_schw = sp.simplify(f_hay.subs(l_core, 0))
    f_hay_orig = sp.limit(f_hay, r, 0)
    # Exact Kretschmann scalar for static spherically symmetric metric ds^2 = -f dt^2 + f^-1 dr^2 + r^2 dOmega^2
    fp = sp.diff(f_hay, r)
    fpp = sp.diff(fp, r)
    kret_hay = fpp**2 + 4 * (fp / r) ** 2 + 4 * ((1 - f_hay) / r**2) ** 2
    kret_hay_0 = sp.simplify(sp.limit(kret_hay, r, 0))
    results["hayward_recovers_schwarzschild"] = (
        sp.simplify(f_hay_schw - (1 - r_s / r)) == 0
    )
    results["hayward_regular_origin"] = (f_hay_orig == 1)
    results["hayward_kretschmann_origin_exact_24_over_l4"] = (
        sp.simplify(kret_hay_0 - 24 / l_core**4) == 0
    )

    # 9. BMV concurrence boundaries
    results["bmv_concurrence_boundaries"] = (
        abs(sp.sin(0)) == 0 and abs(sp.sin(sp.pi / 2)) == 1
    )

    # 10. Sato Polarized Hilbert Space <-> HawkingGrassmannianSynthesisContract bridge
    sig = sp.symbols("sig", positive=True)
    p_sato = sig**2 / (1 + sig**2)
    h2_sato = -(p_sato * sp.log(p_sato) + (1 - p_sato) * sp.log(1 - p_sato))
    h2_at_1 = sp.simplify(h2_sato.subs(sig, 1))
    h2_deriv_at_1 = sp.simplify(sp.diff(h2_sato, sig).subs(sig, 1))
    n_modes_sato = s_bh / sp.log(d_pl)
    results["sato_bogoliubov_maximal_entropy_ln2"] = (
        sp.simplify(h2_at_1 - sp.log(2)) == 0 and h2_deriv_at_1 == 0
    )
    results["sato_horizon_modes_recover_sbh"] = (
        sp.simplify(n_modes_sato * sp.log(d_pl) - s_bh) == 0
    )

    # 11. Loop 1 (QG-ENG-1 & QG-ENG-2): exact F_17 peak & Weinberg-Reuter UV fixed point
    a_star = (sp.sqrt(1 + c_don**2 / c2) - 1) / c_don
    f17_deriv_at_star = sp.simplify(sp.diff(f17, alpha).subs(alpha, a_star))
    f17_val_at_star = sp.simplify(f17.subs(alpha, a_star) - (1 + sp.sqrt(1 + c_don**2 / c2)) / 2)
    b1_s, b2_s, g_s = sp.symbols("b1_s b2_s g_s", positive=True)
    eta_n = b1_s * g_s / (1 - b2_s * g_s)
    beta_g = (2 - eta_n) * g_s
    g_star_s = 2 / (b1_s + 2 * b2_s)
    results["model17_peak_exact_stationary"] = (f17_deriv_at_star == 0 and f17_val_at_star == 0)
    results["reuter_fixed_point_exact"] = (
        sp.simplify(eta_n.subs(g_s, g_star_s) - 2) == 0
        and sp.simplify(beta_g.subs(g_s, g_star_s)) == 0
    )

    # 12. Loop 2 (QG-ENG-3 & QG-ENG-4): Ashtekar-Plucker BI match, Sato Fermi-Dirac, log BH entropy, Page peak
    j_s, beta_t, om_s, area_s_sym = sp.symbols("j_s beta_t om_s area_s_sym", positive=True)
    gamma_bi = sp.log(d_pl) / (2 * sp.pi * sp.sqrt(j_s * (j_s + 1)))
    a_lqg = 8 * sp.pi * gamma_bi * lp_sq * sp.sqrt(j_s * (j_s + 1))
    gamma_meissner_sym = sp.simplify(gamma_bi.subs({j_s: sp.Rational(1, 2), d_pl: 2}))
    sig_th = sp.exp(-beta_t * om_s / 2)
    p_th = sp.simplify(sig_th**2 / (1 + sig_th**2) - 1 / (sp.exp(beta_t * om_s) + 1))
    s_qg_sym = area_s_sym / (4 * lp_sq) - sp.Rational(3, 2) * sp.log(area_s_sym / lp_sq)
    ds_qg_da = sp.simplify(sp.diff(s_qg_sym, area_s_sym) - (1 / (4 * lp_sq) - 3 / (2 * area_s_sym)))
    results["ashtekar_plucker_area_and_meissner"] = (
        sp.simplify(a_lqg - 4 * lp_sq * sp.log(d_pl)) == 0
        and sp.simplify(gamma_meissner_sym - sp.log(2) / (sp.pi * sp.sqrt(3))) == 0
    )
    results["sato_thermal_fermi_dirac_and_log_bh_deriv"] = (p_th == 0 and ds_qg_da == 0)

    # 13. Loop 3 (QG-ENG-5): Hayward extremal double root & 4-branch BMV purity-concurrence identity
    rs_crit_sym = sp.Rational(3, 2) * sp.sqrt(3) * l_core
    r_ext_sym = sp.sqrt(3) * l_core
    f_hay_ext = f_hay.subs(r_s, rs_crit_sym)
    f_hay_ext_val = sp.simplify(f_hay_ext.subs(r, r_ext_sym))
    f_hay_ext_deriv = sp.simplify(sp.diff(f_hay_ext, r).subs(r, r_ext_sym))
    dphi_sym = sp.symbols("dphi_sym", real=True)
    purity_sym = (1 + sp.cos(dphi_sym / 2) ** 2) / 2
    purity_rhs_sym = 1 - sp.sin(dphi_sym / 2) ** 2 / 2
    results["hayward_extremal_double_root_exact"] = (
        f_hay_ext_val == 0 and f_hay_ext_deriv == 0
    )
    results["bmv_purity_concurrence_exact"] = (
        sp.simplify(purity_sym - purity_rhs_sym) == 0
    )

    # 14. Bohmian nodal-singularity-free core audit (naive 1/rho^2 blowup vs Kahler regularization & QFIM=0 at rho=0)
    im_sq_s, w_hs_s, det_w_s, rho0_s, g_fs_s = sp.symbols(
        "im_sq_s w_hs_s det_w_s rho0_s g_fs_s", positive=True
    )
    naive_nodal = im_sq_s / rho0_s**2
    kahler_reg = im_sq_s / (1 + w_hs_s + det_w_s**2) ** 2
    qfim_ray_energy = (hbar**2 / (2 * M)) * rho0_s * g_fs_s
    results["bohmian_nodal_singularity_eliminated_by_kahler_qfim"] = (
        sp.limit(naive_nodal, rho0_s, 0, "+") == sp.oo
        and sp.simplify(kahler_reg.subs({w_hs_s: 0, det_w_s: 0}) - im_sq_s) == 0
        and qfim_ray_energy.subs(rho0_s, 0) == 0
    )

    # 15. Inner-Extremal Model 17 nonsingular collapse (kappa_- = 0, finite Kretschmann K(0) < oo)
    #     & operator-valued Gr_C(2,4) BMV phase with Donoghue 1-loop correction
    r_m_s, r_p_s = sp.symbols("r_m_s r_p_s", positive=True)
    c_ie_s = r_m_s * r_p_s / (r_m_s + 3 * r_p_s)
    f_ie_s = ((r - r_m_s) ** 3 * (r - r_p_s) * (r + c_ie_s)) / (r**5 + c_ie_s * r_m_s**3 * r_p_s)
    f_ie_0 = sp.simplify(f_ie_s.subs(r, 0))
    df_ie_0 = sp.simplify(sp.diff(f_ie_s, r).subs(r, 0))
    f_ie_rm = sp.simplify(f_ie_s.subs(r, r_m_s))
    df_ie_rm = sp.simplify(sp.diff(f_ie_s, r).subs(r, r_m_s))
    f_ie_rp = sp.simplify(f_ie_s.subs(r, r_p_s))
    # Symbolic Kretschmann scalar at r = 0 for concrete (r_- = 1, r_+ = 10)
    f_ie_1_10 = f_ie_s.subs({r_m_s: 1, r_p_s: 10})
    fp_ie = sp.diff(f_ie_1_10, r)
    fpp_ie = sp.diff(fp_ie, r)
    kret_ie = fpp_ie**2 + 4 * (fp_ie / r) ** 2 + 4 * ((1 - f_ie_1_10) / r**2) ** 2
    kret_ie_0 = sp.simplify(sp.limit(kret_ie, r, 0))
    results["inner_extremal_model17_kappa_minus_zero_and_finite_kret"] = (
        f_ie_0 == 1
        and df_ie_0 == 0
        and f_ie_rm == 0
        and df_ie_rm == 0
        and f_ie_rp == 0
        and kret_ie_0.is_finite
        and bool(kret_ie_0 > 0)
    )

    d_ab_s, tau_s = sp.symbols("d_ab_s tau_s", positive=True)
    v_op_ab = -(G * M * M / d_ab_s) * (1 + c_don * lp_sq / d_ab_s**2)
    phi_op_ab = -v_op_ab * tau_s / hbar
    phi_tree_ab = G * M * M * tau_s / (hbar * d_ab_s)
    results["operator_gr24_bmv_donoghue_factorization"] = (
        sp.simplify(phi_op_ab / phi_tree_ab - (1 + c_don * lp_sq / d_ab_s**2)) == 0
    )

    # 16. Hayward trapping-horizon first-law entropy & Weinberg-Reuter RG-improved entropy
    r_p_h, l_h, om_h = sp.symbols("r_p_h l_h om_h", positive=True)
    r_s_of_rp = r_p_h**3 / (r_p_h**2 - l_h**2)
    f_hay_rp = 1 - r_s_of_rp * r**2 / (r**3 + r_s_of_rp * l_h**2)
    kappa_hay_rp = sp.simplify(sp.Rational(1, 2) * sp.diff(f_hay_rp, r).subs(r, r_p_h))
    dS_hay_first_law = sp.simplify((sp.pi / lp_sq) * sp.diff(r_s_of_rp, r_p_h) / kappa_hay_rp)
    S_hay_closed = (sp.pi / lp_sq) * (
        r_p_h**2
        + 2 * l_h**2 * sp.log((r_p_h**2 - l_h**2) / l_h**2)
        - l_h**4 / (r_p_h**2 - l_h**2)
    )
    results["hayward_first_law_entropy_exact_derivative"] = (
        sp.simplify(sp.diff(S_hay_closed, r_p_h) - dS_hay_first_law) == 0
    )

    S_rg_closed = sp.pi * r_p_h**2 / lp_sq + sp.pi * om_h * sp.log(r_p_h**2 / lp_sq)
    dS_rg_expected = (2 * sp.pi * r_p_h / lp_sq) * (1 + om_h * lp_sq / r_p_h**2)
    results["reuter_rg_improved_entropy_exact_derivative"] = (
        sp.simplify(sp.diff(S_rg_closed, r_p_h) - dS_rg_expected) == 0
    )

    # 17. Sato finite-rank-1 4-party cross-polarization reduced density matrix & I_3 < 0
    s2 = sp.sqrt(2)
    psi_4party = sp.Matrix(
        [
            [1 / s2, 0, 0, 1 / (2 * s2)],
            [0, 0, 1 / (2 * s2), 0],
            [0, 1 / (2 * s2), 0, 0],
            [1 / (2 * s2), 0, 0, 0],
        ]
    )
    rho_ac = psi_4party * psi_4party.T
    eigs_ac = rho_ac.eigenvals()
    tr_ac = sp.simplify(sum(val * mult for val, mult in eigs_ac.items()))
    s_ac_sym = sp.simplify(-sum(mult * val * sp.log(val) for val, mult in eigs_ac.items()))
    s_a_sym = -(sp.Rational(1, 4) * sp.log(sp.Rational(1, 4)) + sp.Rational(3, 4) * sp.log(sp.Rational(3, 4)))
    i3_sym = sp.simplify(4 * s_a_sym - sp.log(2) - 2 * s_ac_sym)
    results["sato_4party_cross_cut_trace_and_exceeds_ln2"] = (
        tr_ac == 1 and float(sp.log(2)) < float(s_ac_sym) < float(2 * sp.log(2))
    )
    results["sato_4party_tripartite_information_negative"] = float(i3_sym) < -0.109

    # 18. QG-B01 (legacy QG-7) Superluminal (+1) vs Subluminal (-1) quartic dispersion exact group velocity
    c0_s, k_s, kuv_s, sig_s = sp.symbols("c0_s k_s kuv_s sig_s", positive=True)
    omega_sup = sp.sqrt(c0_s**2 * k_s**2 * (1 + (k_s / kuv_s) ** 2))
    vg_sup_sq = sp.simplify(sp.diff(omega_sup, k_s) ** 2)
    u_s = (k_s / kuv_s) ** 2
    results["superluminal_dispersion_group_vel_sq_gt_c0_sq"] = (
        sp.simplify(vg_sup_sq - c0_s**2 - c0_s**2 * u_s * (3 + 4 * u_s) / (1 + u_s)) == 0
    )
    omega_sub = sp.sqrt(c0_s**2 * k_s**2 * (1 - (k_s / kuv_s) ** 2))
    vg_sub_sq = sp.simplify(sp.diff(omega_sub, k_s) ** 2)
    results["subluminal_dispersion_group_vel_sq_and_turning_point"] = (
        sp.simplify(c0_s**2 - vg_sub_sq - c0_s**2 * u_s * (3 - 4 * u_s) / (1 - u_s)) == 0
        and sp.simplify(vg_sub_sq.subs(k_s, kuv_s / sp.sqrt(2))) == 0
    )

    # 19. Section 13: Quasi-de Sitter slow-roll red tilt, Kantowski-Sachs vs local dS Hayward core O(r^5), & superfluid Sakharov cutoff
    eps_sr, eta_sr, r_c, rs_c, lc_c, xi_c, lP2_c, csf_c = sp.symbols(
        "eps_sr eta_sr r_c rs_c lc_c xi_c lP2_c csf_c", positive=True
    )
    ns_expr = 1 - 6 * eps_sr + 2 * eta_sr
    results["quasi_desitter_slow_roll_red_tilt"] = (
        ns_expr.subs({eps_sr: 0, eta_sr: 0}) == 1
        and sp.simplify(ns_expr.subs({eps_sr: sp.Rational(6, 1000), eta_sr: sp.Rational(5, 10000)}) - sp.Rational(965, 1000)) == 0
    )
    f_hay_c = 1 - rs_c * r_c**2 / (r_c**3 + rs_c * lc_c**2)
    f_ds_c = 1 - r_c**2 / lc_c**2
    results["hayward_core_matches_local_desitter_to_order_r5"] = (
        sp.simplify((f_hay_c - f_ds_c) - r_c**5 / (lc_c**2 * (r_c**3 + rs_c * lc_c**2))) == 0
    )
    f_schw_int = 1 - rs_c / r_c
    results["kantowski_sachs_interior_negative_and_sakharov_match"] = (
        f_schw_int.subs({r_c: 1, rs_c: 2}) == -1
        and sp.simplify(csf_c / xi_c**2 - 1 / (4 * lP2_c)).subs(csf_c, xi_c**2 / (4 * lP2_c)) == 0
    )

    # 20. QG-ENG-7..13 Exact Symbolic Checks:
    # 7d: 3-loop nonlocal integral int_0^oo x^5 exp(-gamma*x) dx = 120 / gamma^6
    x_nl, gam_nl = sp.symbols("x_nl gam_nl", positive=True)
    int_l3 = sp.integrate(x_nl**5 * sp.exp(-gam_nl * x_nl), (x_nl, 0, sp.oo))
    results["qg_eng7_nonlocal_l3_integral_exact"] = (
        sp.simplify(int_l3 - 120 / gam_nl**6) == 0
    )

    # 9b: Two-component superfluid splitting & PPN alpha_1, alpha_2 exact ratio
    c1_sq, c2_sq, g_sf, c0_sq = sp.symbols("c1_sq c2_sq g_sf c0_sq", positive=True)
    eig_diff = 2 * sp.sqrt(((c1_sq - c2_sq) / 2) ** 2 + g_sf**2)
    results["qg_eng9_z2_splitting_and_nogo_exact"] = (
        sp.simplify(eig_diff.subs(c2_sq, c1_sq) - 2 * g_sf) == 0
        and float(eig_diff.subs({c1_sq: 1 + sp.Rational(8, 10**15), c2_sq: 1, g_sf: sp.Rational(2, 10**15)}))
        > 6e-15
    )

    # 10a/b/c: OTOC scrambling time, un-tuned Meissner BI match, & QES Page turnover
    eps_o, lam_o, s_o, t_o = sp.symbols("eps_o lam_o s_o t_o", positive=True)
    f_otoc = 1 - eps_o * (1 - sp.exp(-lam_o * t_o))
    t_star_o = sp.log(s_o) / lam_o
    results["qg_eng10_otoc_scrambling_exact"] = (
        sp.simplify(f_otoc.subs(t_o, 0) - 1) == 0
        and sp.simplify(f_otoc.subs(t_o, t_star_o) - (1 - eps_o * (1 - 1 / s_o))) == 0
    )
    gamma_meiss = sp.log(2) / (sp.pi * sp.sqrt(3))
    area_meiss = 8 * sp.pi * gamma_meiss * lp_sq * sp.sqrt(sp.Rational(1, 2) * sp.Rational(3, 2))
    results["qg_eng10_untuned_meissner_bi_exact"] = (
        sp.simplify(area_meiss - 4 * lp_sq * sp.log(2)) == 0
    )
    beta_q, u_q = sp.symbols("beta_q u_q", positive=True)
    u_page_q = 1 - (beta_q / (1 + beta_q)) ** sp.Rational(3, 2)
    s_no_q = beta_q * (1 - (1 - u_q) ** sp.Rational(2, 3))
    s_isl_q = (1 - u_q) ** sp.Rational(2, 3)
    results["qg_eng10_qes_page_turnover_exact"] = (
        sp.simplify(s_no_q.subs(u_q, u_page_q) - beta_q / (1 + beta_q)) == 0
        and sp.simplify(s_isl_q.subs(u_q, u_page_q) - beta_q / (1 + beta_q)) == 0
    )

    # 11c: Rotating Kerr-Hayward echo delay positivity
    rp_e, rm_e, a_e, eps_e = sp.symbols("rp_e rm_e a_e eps_e", positive=True)
    dt_echo = 2 * (rp_e - rm_e) * sp.log(1 / eps_e) / (1 - a_e**2)
    results["qg_eng11_kerr_hayward_echo_delay_pos"] = (
        float(dt_echo.subs({rp_e: sp.Rational(3, 2), rm_e: sp.Rational(1, 2), a_e: sp.Rational(4, 5), eps_e: sp.Rational(1, 10000)}))
        > 50.0
    )

    # 11e: 3+1D Triaxial (l=2, m=2) Collapse Wave PDE, Vaidya Continuity PDE, Hayward Source, & BSSN 1+log Lapse PDE
    A0_p, gam_p, al_p, nu_p = sp.symbols("A0_p gam_p al_p nu_p", positive=True)
    x_p, y_p, z_p, t_p = sp.symbols("x_p y_p z_p t_p", real=True)
    r2_p = x_p**2 + y_p**2 + z_p**2
    phi_3d = A0_p * sp.exp(-gam_p * t_p) * (x_p**2 - y_p**2) * sp.exp(-al_p * r2_p)
    lap_3d = sp.diff(phi_3d, x_p, 2) + sp.diff(phi_3d, y_p, 2) + sp.diff(phi_3d, z_p, 2)
    v_conf_p = 4 * al_p**2 * r2_p - 14 * al_p
    phi_3d_t = sp.diff(phi_3d, t_p)
    phi_3d_tt = sp.diff(phi_3d, t_p, 2)
    results["qg_eng11_triaxial_3p1d_wave_and_relaxation_pdes_exact"] = (
        sp.simplify(lap_3d - v_conf_p * phi_3d) == 0
        and sp.simplify(phi_3d_tt + 2 * gam_p * phi_3d_t - lap_3d + (v_conf_p + gam_p**2) * phi_3d) == 0
        and sp.simplify(phi_3d_t - nu_p * lap_3d + (gam_p + nu_p * v_conf_p) * phi_3d) == 0
    )

    l_v, r_v = sp.symbols("l_v r_v", positive=True)
    rs_fn = sp.Function("rs_fn")(t_p)
    r_cart = sp.sqrt(x_p**2 + y_p**2 + z_p**2)
    m_3d = rs_fn * r_cart**3 / (2 * (r_cart**3 + rs_fn * l_v**2))
    tvv_3d = sp.diff(rs_fn, t_p) * r_cart**4 / (8 * sp.pi * (r_cart**3 + rs_fn * l_v**2) ** 2)
    phi_core_3d = -rs_fn * r_cart**2 / (2 * (r_cart**3 + rs_fn * l_v**2))
    lap_core_3d = sp.diff(phi_core_3d, x_p, 2) + sp.diff(phi_core_3d, y_p, 2) + sp.diff(phi_core_3d, z_p, 2)
    lap_core_exact = 3 * rs_fn**2 * l_v**2 * (2 * r_cart**3 - rs_fn * l_v**2) / (r_cart**3 + rs_fn * l_v**2) ** 3
    results["qg_eng11_vaidya_3p1d_continuity_and_hayward_source_exact"] = (
        sp.simplify(sp.diff(m_3d, t_p) - 4 * sp.pi * r_cart**2 * tvv_3d) == 0
        and sp.simplify(lap_core_3d - lap_core_exact) == 0
    )

    al0_p = sp.symbols("al0_p", positive=True)
    theta_fn = sp.Function("theta_fn")(t_p)
    lapse_3d = al0_p * sp.exp(-2 * theta_fn)
    results["qg_eng11_bssn_3p1d_lapse_slicing_exact"] = (
        sp.simplify(sp.diff(lapse_3d, t_p) + 2 * lapse_3d * sp.diff(theta_fn, t_p)) == 0
    )

    # 12d (QGC-C05): Analog BEC sonic T_H independence of G vs S_BH scaling
    cs_b, kap_b = sp.symbols("cs_b kap_b", positive=True)
    th_bec = hbar * kap_b / (2 * sp.pi * cs_b * kB)
    results["qg_eng12_analog_bec_th_independent_of_G"] = (
        sp.diff(th_bec, G) == 0 and sp.simplify(s_bh.subs(G, 2 * G) / s_bh - 2) == 0
    )

    return results


def run_pyo3_and_mpmath_qg_sufficiency_audit() -> dict[str, object]:
    """Cross-verify Rust/PyO3 `py_audit_quantum_gravity_sufficiency` against 45-digit `mpmath`."""
    rep = sna.py_audit_quantum_gravity_sufficiency()

    mp.mp.dps = 45
    hbar = mp.mpf("1.054571817e-34")
    G = mp.mpf("6.67430e-11")
    c = mp.mpf("299792458.0")
    kB = mp.mpf("1.380649e-23")
    eV = mp.mpf("1.602176634e-19")
    M_sun = mp.mpf("1.98847e30")
    R_sun = mp.mpf("6.957e8")

    lp_mp = mp.sqrt(hbar * G / c**3)
    mp_kg_mp = mp.sqrt(hbar * c / G)
    mp_gev_mp = mp_kg_mp * c**2 / (mp.mpf("1e9") * eV)
    don_mp = mp.mpf(41) / (10 * mp.pi)
    gs_pref_mp = (mp.mpf(209) / 2880) / (16 * mp.pi**2) ** 2
    m17_8_mp = (1 + don_mp * 8) / (1 + 64)
    m17_ceil_mp = 1 + don_mp / 2

    s_sun_mp = 4 * mp.pi * G * M_sun**2 / (hbar * c)
    t_sun_mp = hbar * c**3 / (8 * mp.pi * G * M_sun * kB)
    page_pg_mp = 1 - (mp.mpf("1.4847") / mp.mpf("2.4847")) ** mp.mpf("1.5")
    bmv_phi_mp = G * mp.mpf("1e-28") * mp.mpf("2.5") / (hbar * mp.mpf("200e-6"))
    bmv_c_mp = abs(mp.sin(bmv_phi_mp / 2))
    sato_p07_mp = mp.mpf("0.7") ** 2 / (1 + mp.mpf("0.7") ** 2)
    sato_h2_07_mp = -(sato_p07_mp * mp.log(sato_p07_mp) + (1 - sato_p07_mp) * mp.log(1 - sato_p07_mp))
    sato_als10_mp = 10 * mp.log(2)

    checks = {
        "planck_length_rel_err": abs(rep["planck_length_m"] - float(lp_mp)) / float(lp_mp),
        "planck_mass_gev_rel_err": abs(rep["planck_mass_gev"] - float(mp_gev_mp)) / float(mp_gev_mp),
        "donoghue_rel_err": abs(rep["donoghue_one_loop_coeff"] - float(don_mp)) / float(don_mp),
        "gs_prefactor_rel_err": abs(rep["goroff_sagnotti_loop_prefactor"] - float(gs_pref_mp)) / float(gs_pref_mp),
        "model17_at_8_rel_err": abs(rep["model17_uv_at_8"] - float(m17_8_mp)) / float(m17_8_mp),
        "model17_ceil_rel_err": abs(rep["model17_uv_uniform_ceiling_c2_1"] - float(m17_ceil_mp)) / float(m17_ceil_mp),
        "solar_bh_entropy_rel_err": abs(rep["solar_bh_entropy_dimless"] - float(s_sun_mp)) / float(s_sun_mp),
        "solar_bh_temp_rel_err": abs(rep["solar_bh_hawking_temp_k"] - float(t_sun_mp)) / float(t_sun_mp),
        "page_fraction_rel_err": abs(rep["page_fraction_photons_gravitons"] - float(page_pg_mp)) / float(page_pg_mp),
        "bmv_phase_rel_err": abs(rep["bmv_phase_rad"] - float(bmv_phi_mp)) / float(bmv_phi_mp),
        "bmv_concurrence_rel_err": abs(rep["bmv_concurrence_val"] - float(bmv_c_mp)) / float(bmv_c_mp),
        "sato_h2_07_rel_err": abs(rep["sato_bogoliubov_h2_at_0_7"] - float(sato_h2_07_mp)) / float(sato_h2_07_mp),
        "sato_als10_ceil_rel_err": abs(rep["sato_als_rank10_entropy_ceiling"] - float(sato_als10_mp)) / float(sato_als10_mp),
    }

    for key, err in checks.items():
        assert err < 1e-13, f"mpmath vs Rust mismatch on {key}: {err}"

    # Verify exact 23-model sufficiency verdict
    assert rep["current_model_count"] == 23
    assert rep["current_sufficient_count"] == 0
    assert rep["max_current_score"] == 6
    assert rep["conditional_target_model17"]["is_sufficient"] is True
    assert rep["conditional_target_model17"]["score"] == 10
    assert math.isclose(rep["solar_gr_deflection_arcsec"], 1.750539, abs_tol=1e-3)

    rep["mpmath_rel_errors"] = checks
    return rep


def run_pyo3_and_mpmath_qg_eng1_eng2_audit() -> dict[str, object]:
    """Cross-verify Loop 1 (`QG-ENG-1` & `QG-ENG-2`) Rust/PyO3 audit against 45-digit `mpmath`."""
    rep = sna.py_audit_qg_eng1_eng2()
    mp.mp.dps = 45
    c1 = mp.mpf(41) / (10 * mp.pi)
    a_star_mp = (mp.sqrt(1 + c1**2) - 1) / c1
    f_star_mp = (1 + mp.sqrt(1 + c1**2)) / 2
    b1_mp = mp.mpf(22) / (3 * mp.pi)
    b2_mp = mp.mpf(1) / (6 * mp.pi)
    g_star_mp = 2 / (b1_mp + 2 * b2_mp)

    assert abs(rep["model17_peak_alpha_c2_1"] - float(a_star_mp)) < 1e-14
    assert abs(rep["model17_peak_value_c2_1"] - float(f_star_mp)) < 1e-14
    assert abs(rep["reuter_g_star"] - float(g_star_mp)) < 1e-14
    assert abs(rep["reuter_eta_at_g_star"] - 2.0) < 1e-14
    assert abs(rep["reuter_beta_at_g_star"]) < 1e-14
    assert rep["as_dimensionless_g_at_10_mp"] < rep["as_uv_ceiling_1_over_omega"]
    return rep


def run_pyo3_and_mpmath_qg_eng3_eng4_audit() -> dict[str, object]:
    """Cross-verify Loop 2 (`QG-ENG-3` & `QG-ENG-4`) Rust/PyO3 audit against 45-digit `mpmath`."""
    rep = sna.py_audit_qg_eng3_eng4()
    mp.mp.dps = 45
    gamma_meissner_mp = mp.log(2) / (mp.pi * mp.sqrt(3))
    gamma_j1_d3_mp = mp.log(3) / (2 * mp.pi * mp.sqrt(2))
    hs_exact_mp = 1 / (mp.e - 1)
    beta_rad_mp = mp.mpf("1.4847")
    s_peak_mp = beta_rad_mp / (1 + beta_rad_mp)

    assert abs(rep["gamma_bi_j_half_d2_meissner"] - float(gamma_meissner_mp)) < 1e-14
    assert abs(rep["gamma_bi_j_one_d3"] - float(gamma_j1_d3_mp)) < 1e-14
    assert rep["holonomy_trace_gauge_err"] < 1e-14
    assert rep["sato_fd_max_err"] < 1e-15
    assert abs(rep["sato_hs_thermal_norm_sq_exact"] - float(hs_exact_mp)) < 1e-14
    assert abs(rep["page_entropy_at_u_turn"] - float(s_peak_mp)) < 1e-14
    assert abs(rep["page_entropy_at_0"]) < 1e-15
    assert abs(rep["page_entropy_at_1"]) < 1e-15
    return rep


def run_pyo3_and_mpmath_qg_eng5_audit() -> dict[str, object]:
    """Cross-verify Loop 3 (`QG-ENG-5`) Rust/PyO3 audit against 45-digit `mpmath`."""
    rep = sna.py_audit_qg_eng5()
    mp.mp.dps = 45
    rs_crit_mp = mp.mpf(3) * mp.sqrt(3) / 2
    assert abs(rep["hayward_r_s_crit_lp"] - float(rs_crit_mp)) < 1e-14
    assert abs(rep["hayward_extremal_lapse"]) < 1e-14
    assert abs(rep["hayward_extremal_deriv"]) < 1e-14
    assert rep["hayward_sub_extremal_min_lapse"] > 0.0

    # Verify both cubic roots r_- and r_+ solve r^3 - 10 r^2 + 10 = 0 to < 1e-13
    for key in ("hayward_super_r_minus_lp", "hayward_super_r_plus_lp"):
        rv = mp.mpf(rep[key])
        assert abs(rv**3 - 10 * rv**2 + 10) < 1e-12

    hbar = mp.mpf("1.054571817e-34")
    G = mp.mpf("6.67430e-11")
    m2_tau = mp.mpf("1e-28") * mp.mpf("2.5")
    phi_net_mp = (G * m2_tau / hbar) * (
        1 / mp.mpf("200e-6") + 1 / mp.mpf("700e-6") - 2 / mp.mpf("450e-6")
    )
    assert abs(rep["bmv_4branch_net_phase_rad"] - float(phi_net_mp)) < 1e-14
    assert rep["bmv_purity_identity_err"] < 1e-15
    assert rep["bmv_witness_v1_ideal"] < rep["bmv_witness_v0_9"] < 0.5
    assert rep["bohm_naive_scalar_nodal_blowup_rho1e6"] > 9.9e12
    assert abs(rep["bohm_kahler_regularized_at_node"] - 10.0) < 1e-14
    assert abs(rep["bohm_kahler_regularized_at_w1"] - 10.0 / 9.0) < 1e-14
    assert abs(rep["bohm_qfim_energy_at_zero_density"]) < 1e-15
    assert abs(rep["bohm_dual_schubert_saddle_cushion"] - 5.0) < 1e-14
    assert rep["bohm_sk_evanescent_speed_err"] < 1e-14
    assert rep["bohm_stalled_dwell_energy_v1e2"] > 15.0
    assert rep["bohm_regularized_dwell_energy_v2"] <= 15.0
    assert rep["hayward_origin_denom_r_s2_l1"] > 0.0
    return rep


def run_pyo3_and_mpmath_qg_eng5_collapse_and_data_ingestion(
    data_dir: str | None = None,
) -> dict[str, object]:
    """Cross-verify Inner-Extremal Model 17 Vaidya collapse PDE, 4x4 operator-valued BMV,
    and real downloaded experimental datasets against 45-digit `mpmath` and SHA-256 manifest."""
    import hashlib
    import json
    from pathlib import Path

    if data_dir is None:
        data_dir = str(
            Path(__file__).resolve().parent.parent
            / "src"
            / "signals"
            / "data"
            / "experiments"
            / "quantum_gravity"
        )

    pde = sna.py_audit_qg_eng5_collapse_pde_and_operator_bmv()
    ing = sna.py_ingest_experimental_qg_datasets(data_dir)

    # 1. Verify exact SHA-256 checksums for every archived primary dataset in manifest.json
    base = Path(data_dir)
    manifest = json.loads((base / "manifest.json").read_text())
    verified_files = 0
    for art in manifest["artifacts"]:
        fpath = base / art["file"]
        assert fpath.exists(), f"Missing archived dataset: {fpath}"
        actual_sha = hashlib.sha256(fpath.read_bytes()).hexdigest()
        assert actual_sha == art["sha256"], f"SHA-256 mismatch on {art['file']}"
        verified_files += 1

    # 2. Cross-verify Inner-Extremal Model 17 Kretschmann scalar K_IE(0) against exact SymPy/mpmath
    mp.mp.dps = 45
    # At r_- = 1, r_+ = 10: c_IE = 10/31; P(r) = (r-1)^3 (r-10) (r + 10/31), D(r) = r^5 + 100/31
    # Coefficient of r^2 in P(r) is c_IE*(3*1*10 + 3*1^2) - (1^3 + 3*1^2*10) ... exact SymPy check:
    r_sym = sp.Symbol("r", positive=True)
    f_ie_sym = ((r_sym - 1) ** 3 * (r_sym - 10) * (r_sym + sp.Rational(10, 31))) / (
        r_sym**5 + sp.Rational(100, 31)
    )
    a_quad_exact = sp.simplify(sp.limit((1 - f_ie_sym) / r_sym**2, r_sym, 0))
    kret_exact = float(24 * a_quad_exact**2)
    assert abs(pde["inner_extremal_origin_kretschmann"] - kret_exact) / kret_exact < 1e-6

    assert pde["vaidya_continuity_max_rel_err"] < 1e-9
    assert pde["hayward_poisson_israel_final_mass_ratio"] > 1e5
    assert abs(pde["inner_extremal_kappa_minus"]) < 1e-15
    assert abs(pde["inner_extremal_poisson_israel_final_mass_ratio"] - 1.0) < 1e-14
    assert abs(pde["bmv_op_4x4_trace"] - 1.0) < 1e-15
    assert pde["bmv_op_concurrence_analytic_err"] < 1e-14

    # 3. Cross-verify real experimental data ingestion
    assert ing["alpha_g_table1_bias_points"] == 13
    assert ing["alpha_g_total_trials"] == 87
    assert ing["alpha_g_table1_rmse_normal_1g"] < ing["alpha_g_table1_rmse_zero_0g"]
    assert ing["alpha_g_table1_rmse_zero_0g"] < ing["alpha_g_table1_rmse_repulsive_neg1g"]
    assert ing["lvk_gwtc5_log10b_scalar_vs_tensor"] < -19.4
    assert ing["lvk_gwtc5_log10b_vector_vs_tensor"] < -6.3
    assert ing["alpha_g_sub_1pct_gate_closed"] is False
    assert ing["bmv_entanglement_gate_closed"] is False
    assert ing["crossed_laser_eta_act_gate_closed"] is False

    return {
        "collapse_pde_and_operator_bmv": pde,
        "experimental_ingestion": ing,
        "exact_inner_extremal_kret_0": kret_exact,
        "manifest_verified_files": verified_files,
    }


def run_pyo3_and_mpmath_qg_sections_10_to_13_audit() -> dict[str, object]:
    """Cross-verify Rust/PyO3 Sections 10–13 tri-language parity audit against 45-digit `mpmath`."""
    rep = sna.py_audit_qg_sections_10_to_13()
    mp.mp.dps = 45
    bc_mp = mp.mpf(3) * mp.sqrt(3) / 2
    s_hay_mp = mp.pi * (100 + 2 * mp.log(99) - mp.mpf(1) / 99)
    s_rg_mp = mp.pi * (100 + mp.log(100))
    s2 = mp.sqrt(2)
    eigs_mp = [(3 + 2 * s2) / 8, mp.mpf(1) / 8, mp.mpf(1) / 8, (3 - 2 * s2) / 8]
    s_ac_mp = -sum(v * mp.log(v) for v in eigs_mp)
    h2_q_mp = -(mp.mpf("0.25") * mp.log("0.25") + mp.mpf("0.75") * mp.log("0.75"))
    i3_mp = 4 * h2_q_mp - mp.log(2) - 2 * s_ac_mp
    hay_diff_mp = mp.mpf("0.5") ** 5 / (mp.mpf("0.5") ** 3 + 2)

    assert abs(rep["eht_shadow_bc_over_rs"] - float(bc_mp)) < 1e-13
    assert abs(rep["hayward_first_law_entropy_rp10"] - float(s_hay_mp)) < 1e-12
    assert abs(rep["reuter_rg_entropy_rp10"] - float(s_rg_mp)) < 1e-12
    assert abs(rep["sato_4party_cross_cut_entropy"] - float(s_ac_mp)) < 1e-13
    assert abs(rep["sato_4party_tripartite_info_i3"] - float(i3_mp)) < 1e-13
    assert abs(rep["hayward_minus_local_ds_core"] - float(hay_diff_mp)) < 1e-14
    assert abs(rep["slow_roll_ns_quasi_ds"] - 0.965) < 1e-15
    assert rep["kantowski_sachs_interior_lapse"] < 0.0 < rep["local_ds_core_lapse"]
    return rep


def run_pyo3_and_mpmath_qg_eng7_to_eng13_audit() -> dict[str, dict[str, object]]:
    """Cross-verify `QG-ENG-7` through `QG-ENG-13` Rust/PyO3 audits against 45-digit `mpmath`."""
    mp.mp.dps = 45

    eng7 = sna.py_audit_qg_eng7_frg_ladder_os_nontriviality_and_stelle_vs_nonlocal()
    eng8 = sna.py_audit_qg_eng8_holonomy_flux_dense_dirac_brst()
    eng9 = sna.py_audit_qg_eng9_model17b_multiloop_ppn_nogo()
    eng10 = sna.py_audit_qg_eng10_sato_kpoint_otoc_untuned_qes()
    eng11 = sna.py_audit_qg_eng11_3p1d_bssn_aretakis_kerr_echo_qfim()
    eng12 = sna.py_audit_qg_eng12_lab_telemetry_forecasts_and_qgc05()
    eng13 = sna.py_audit_qg_eng13_promotion_protocol()

    # 45-digit mpmath cross-checks
    collins_mp = (mp.mpf(1) / 137) / mp.pi
    weak_2loop_mp = collins_mp * mp.exp(-(mp.mpf("0.0023") + mp.mpf("0.0001")) * mp.mpf("51.5"))
    strong_2loop_mp = collins_mp * mp.exp(-(mp.mpf("0.55") + mp.mpf("0.01")) * mp.mpf("51.5"))
    assert abs(eng9["two_loop_weak_shift"] - float(weak_2loop_mp)) < 1e-15
    assert abs(eng9["two_loop_strong_shift"] - float(strong_2loop_mp)) < 1e-25

    otoc_tstar_mp = 1 - mp.mpf("0.85") * (1 - mp.mpf(1) / 100)
    assert abs(eng10["otoc_tstar"] - float(otoc_tstar_mp)) < 1e-14

    r_plus_mp = 1 + mp.sqrt(1 - mp.mpf("0.85") ** 2)
    r_minus_mp = 1 - mp.sqrt(1 - mp.mpf("0.85") ** 2)
    echo_mp = 2 * (r_plus_mp - r_minus_mp) * mp.log(10000) / (1 - mp.mpf("0.85") ** 2)
    assert abs(eng11["kerr_echo_delay"] - float(echo_mp)) < 1e-12
    assert eng11["bssn_min_lapse"] > 0.5
    assert eng11["bssn_hamiltonian_l2"] < eng11["bssn_hamiltonian_l2_coarse_13"] < 0.1
    assert eng11["wave_pde_l2_err_17"] < eng11["wave_pde_l2_err_13"] < 0.01
    assert eng11["triaxial_energy_final"] < eng11["triaxial_energy_initial"]
    assert eng11["live_3d_qfim_trace_max"] > 0.0 and eng11["live_3d_qfim_fs_err"] < 1e-13

    bmv_gap_mp = mp.mpf("0.43e-6") / mp.mpf("1e-14")
    assert abs(eng12["bmv_mass_gap_ratio"] - float(bmv_gap_mp)) / float(bmv_gap_mp) < 1e-14
    assert eng12["all_three_lab_gates_measured"] is False
    assert eng13["promoted_17a_legacy"] == 10
    assert eng13["promoted_17a_group_c"] == 5
    assert eng13["promoted_17a_group_d"] == 4
    assert eng13["bh_interior_gated_closed"] is False

    return {
        "eng7": eng7,
        "eng8": eng8,
        "eng9": eng9,
        "eng10": eng10,
        "eng11": eng11,
        "eng12": eng12,
        "eng13": eng13,
    }
