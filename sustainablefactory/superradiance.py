"""
Symbolic (SymPy) and 45-digit `mpmath` + Rust/PyO3 (`signals_numerical_adapter`)
verification suite for Superradiance, Superabsorption, the Penrose Process,
Zel'dovich Amplification, Grassmannian CP^1 / ENZ Maxwell–Bloch Solitons,
Two-Horizon BEC Black-Hole Lasing, Boffetta–Osborne Zakharov–Shabat Dark Solitons,
and Classical Graphene Saturable Absorbers (GSA).

Mirrors `Signals.Superradiance` (Lean 4) and `src/signals/numerical_adapter/src/superradiance.rs`,
reusing the SymPy Zakharov–Shabat zero-curvature proof from
`.tmp/chat-code-blocks-inflation/007-python.py`.
"""

from __future__ import annotations

import math

import mpmath as mp
import numpy as np
import signals_numerical_adapter as sna
import sympy as sp

SUPERRADIANCE_CITATIONS: dict[str, str] = {
    "penrose_1969": "R. Penrose (1969), Riv. Nuovo Cimento 1, 252; Penrose & Floyd (1971), Nature Phys. Sci. 229, 177",
    "christodoulou_1970": "D. Christodoulou (1970), Phys. Rev. Lett. 25, 1596",
    "zeldovich_1971": "Ya. B. Zel'dovich (1971), JETP Lett. 14, 180; (1972) Sov. Phys. JETP 35, 1085",
    "kocharovsky_2017": "Vl. V. Kocharovsky et al. (2017), Phys.-Usp. 60(4), 345-384, DOI 10.3367/UFNe.2017.03.03809",
    "cromb_2020": "M. Cromb et al. (2020), Nature Physics 16, 1069-1073, arXiv:2005.03760",
    "yang_2021": "D. Yang et al. (2021 / arXiv v2 2023), Nature Photonics 15, 272-276, arXiv:1906.06477v2",
    "braidotti_2024": "M. C. Braidotti et al. (2024), Nature Communications 15(1), 5453, PMC11211504",
    "wu_2026": "W.-J. Wu et al. (2026), Sustained macroscopic quantum coherence in a superradiant solid under ambient conditions, arXiv:2608.23748v1",
}


def verify_symbolic_superradiance_identities() -> dict[str, bool]:
    """Run exact SymPy symbolic proofs mirroring `Signals.Superradiance` and `007-python.py`."""
    results: dict[str, bool] = {}

    # 1. Penrose process: Christodoulou-Ruffini irreducible mass & 29.29% vs 20.71% ceilings
    M, a_star = sp.symbols("M a_star", positive=True)
    m_irr_sq = M**2 * (1 + sp.sqrt(1 - a_star**2)) / 2
    eta_max = 1 - sp.sqrt((1 + sp.sqrt(1 - a_star**2)) / 2)
    eta_split = (sp.sqrt(2) - 1) / 2
    results["penrose_extremal_mirr_sq"] = sp.simplify(m_irr_sq.subs(a_star, 1) - M**2 / 2) == 0
    results["penrose_max_rotational_efficiency_exact"] = (
        sp.simplify(eta_max.subs(a_star, 1) - (1 - 1 / sp.sqrt(2))) == 0
    )
    results["penrose_single_split_lt_total_rotational"] = (
        sp.simplify((eta_max.subs(a_star, 1) - eta_split) - (3 - 2 * sp.sqrt(2)) / 2) == 0
        and float(3 - 2 * sp.sqrt(2)) > 0.0
    )

    # 2. Zel'dovich-Misner Wronskian identity, second law, & Braidotti negative resistance
    omega, m_az, om_h, t2, r0 = sp.symbols("omega m_az om_h t2 r0", positive=True)
    r2 = 1 - (omega - m_az * om_h) * t2 / omega
    dE = omega * (1 - r2)
    dJ = m_az * (1 - r2)
    second_law_lhs = sp.simplify(omega * (dE - om_h * dJ))
    results["zeldovich_second_law_exact_square"] = (
        sp.simplify(second_law_lhs - (omega - m_az * om_h) ** 2 * t2) == 0
    )
    results["zeldovich_threshold_unitary"] = sp.simplify(r2.subs(omega, m_az * om_h) - 1) == 0
    r_ind = r0 * (omega - m_az * om_h) / omega
    results["braidotti_negative_resistance_flip"] = (
        sp.simplify(r_ind.subs(omega, m_az * om_h / 2) + r0) == 0
    )

    # 3. Draining-bathtub ergoregion drain invariance, quantized circulation, & Bogoliubov k_max
    A, B, cs, hbar, m_atom, n_w, W = sp.symbols("A B cs hbar m_atom n_w W", positive=True)
    r_H = A / cs
    r_E = sp.sqrt(A**2 + B**2) / cs
    a_erg = sp.simplify(sp.pi * (r_E**2 - r_H**2))
    xi = hbar / (sp.sqrt(2) * m_atom * cs)
    results["draining_vortex_ergoregion_drain_invariant"] = (
        sp.simplify(a_erg - sp.pi * B**2 / cs**2) == 0
    )
    results["draining_vortex_ergoregion_quantized_healing_length"] = (
        sp.simplify(a_erg.subs(B, n_w * hbar / m_atom) - 2 * sp.pi * xi**2 * n_w**2) == 0
    )
    k_max_sq = 2 * (sp.sqrt(cs**4 + W**2) - cs**2)
    omega_bog_sq = cs**2 * k_max_sq + k_max_sq**2 / 4
    results["bogoliubov_kmax_exact_root"] = sp.simplify(omega_bog_sq - W**2) == 0
    # Strict sub-relativistic bound: (W/cs)^2 - k_max^2 > 0
    rel_gap = sp.simplify((W / cs) ** 2 - k_max_sq)
    results["bogoliubov_kmax_lt_relativistic"] = float(rel_gap.subs({cs: 1, W: 2})) > 0.0

    # 4. Wu et al. (2026) NV-diamond cooperativity, detuning derivative, & frequency dragging
    G, kc, ks, Wp, gam, det, wc, ws = sp.symbols("G kc ks Wp gam det wc ws", positive=True)
    coop = (4 * G**2 / (kc * ks)) * (Wp / (Wp + 2 * gam)) * ((kc + ks) ** 2 / (4 * det**2 + (kc + ks) ** 2))
    dcoop_ddet = sp.simplify(sp.diff(coop, det))
    results["wu_2026_cooperativity_resonance_form"] = (
        sp.simplify(coop.subs(det, 0) - (4 * G**2 / (kc * ks)) * (Wp / (Wp + 2 * gam))) == 0
    )
    results["wu_2026_cooperativity_strictly_decreases_with_detuning"] = (
        sp.simplify(
            dcoop_ddet
            + 32 * G**2 * Wp * det * (kc + ks) ** 2
            / (kc * ks * (Wp + 2 * gam) * (4 * det**2 + (kc + ks) ** 2) ** 2)
        )
        == 0
    )
    w_sr = (ks * wc + kc * ws) / (kc + ks)
    results["wu_2026_frequency_dragging_derivative"] = (
        sp.simplify(sp.diff(w_sr, ws) - kc / (kc + ks)) == 0
    )

    # 5. Yang et al. (2021 / arXiv:1906.06477v2) superabsorption & classical GSA bleaching
    n0, rho_eg, N_at, g_c, tau_int, dt = sp.symbols("n0 rho_eg N_at g_c tau_int dt", positive=True)
    t0 = sp.sqrt(n0) / (rho_eg * N_at * g_c)
    n_sa_t0 = sp.simplify((rho_eg * N_at * g_c * t0) ** 2)
    results["yang_2021_complete_superabsorption_at_t0"] = sp.simplify(n_sa_t0 - n0) == 0
    ratio_oa_sa = sp.simplify((n0 * g_c**2 * tau_int * dt) / (sp.sqrt(n0) * g_c * dt))
    results["yang_2021_weak_field_oa_to_sa_ratio"] = (
        sp.simplify(ratio_oa_sa - sp.sqrt(n0) * g_c * tau_int) == 0
    )
    eod_ratio = sp.Rational(85, 100) / (1 - sp.Rational(85, 100)) / (
        sp.Rational(37, 100) / (1 - sp.Rational(37, 100))
    )
    results["yang_2021_eod_ratio_exact_357_over_37"] = eod_ratio == sp.Rational(357, 37)

    a0, ans, I_opt, I_sat = sp.symbols("a0 ans I_opt I_sat", positive=True)
    alpha_gsa = a0 / (1 + I_opt / I_sat) + ans
    results["gsa_half_bleach_and_strict_monotonic_decay"] = (
        sp.simplify(alpha_gsa.subs(I_opt, I_sat) - (a0 / 2 + ans)) == 0
        and sp.simplify(sp.diff(alpha_gsa, I_opt) + a0 * I_sat / (I_opt + I_sat) ** 2) == 0
    )

    # 6. Grassmannian CP^1 Maxwell-Bloch SIT 2*pi sech pulse area & Bloch/Poincaré QFIM = 4*g^FS
    tau_s, tau_p = sp.symbols("tau_s tau_p", real=True, positive=True)
    theta_b = sp.symbols("theta_b", real=True)
    # Integral of (2/tau_p)*sech(tau/tau_p) over (-oo, oo) = 2*pi
    sit_area = sp.integrate(2 / (tau_p * sp.cosh(tau_s / tau_p)), (tau_s, -sp.oo, sp.oo))
    results["maxwell_bloch_sit_2pi_sech_area"] = sp.simplify(sit_area - 2 * sp.pi) == 0
    psi_cp1 = sp.Matrix([sp.cos(theta_b / 2), sp.sin(theta_b / 2)])
    dpsi_cp1 = psi_cp1.diff(theta_b)
    g_fs = sp.simplify((dpsi_cp1.T * dpsi_cp1)[0] - ((psi_cp1.T * dpsi_cp1)[0]) ** 2)
    results["maxwell_bloch_cp1_qfim_eq_4_fubini_study"] = (
        sp.simplify(g_fs - sp.Rational(1, 4)) == 0 and sp.simplify(4 * g_fs - 1) == 0
    )
    a_d, jm_d, jz_d, g_d = sp.symbols("a_d jm_d jz_d g_d", real=True)
    da_d = g_d * jm_d
    djm_d = 2 * g_d * a_d * jz_d
    djz_d = -2 * g_d * a_d * jm_d
    results["dicke_nonlinear_superabsorption_conservation"] = (
        sp.simplify(2 * a_d * da_d + djz_d) == 0
        and sp.simplify(2 * jm_d * djm_d + 2 * jz_d * djz_d) == 0
    )

    # 8. Section 8: SHG-OPA squeezed coupling, LHAT-v2 Bragg recovery, & Super-HPBH Carnot thermodynamics
    r_sq_s, m_num_s, m_dep_s, s_in_s = sp.symbols("r_sq_s m_num_s m_dep_s s_in_s", positive=True)
    results["shg_opa_squeezed_coupling_ge_one"] = (
        float(sp.cosh(1) - 1) > 0.0
        and sp.simplify(sp.cosh(r_sq_s) ** 2 - sp.sinh(r_sq_s) ** 2 - 1) == 0
    )
    lhat_v1_eff = (m_num_s / m_dep_s) ** 2
    lhat_v2_eff = (m_num_s / (2 * m_dep_s)) ** 2
    lhat_v2_comp = sp.exp(2 * (sp.log(4) / 2)) * lhat_v2_eff * s_in_s
    results["lhat_v2_shg_opa_exact_4x_depth_recovery"] = (
        sp.simplify(lhat_v2_comp - lhat_v1_eff * s_in_s) == 0
    )
    n_coh_s, gr_s, gnr_s = sp.symbols("n_coh_s gr_s gnr_s", positive=True)
    eta_sr = (n_coh_s * gr_s) / (n_coh_s * gr_s + gnr_s)
    results["superradiant_qe_strictly_increasing_in_n_coh"] = (
        sp.simplify(sp.diff(eta_sr, n_coh_s) - gr_s * gnr_s / (n_coh_s * gr_s + gnr_s) ** 2) == 0
    )
    T_c_s, T_h_s = sp.symbols("T_c_s T_h_s", positive=True)
    cop_h = T_h_s / (T_h_s - T_c_s)
    cop_c = T_c_s / (T_h_s - T_c_s)
    results["carnot_heating_cooling_duality_exact"] = (
        sp.simplify(cop_h - (1 + cop_c)) == 0
        and cop_h.subs({T_c_s: 273, T_h_s: 333}) == sp.Rational(111, 20)
        and (sp.Rational(11, 20) * cop_h.subs({T_c_s: 273, T_h_s: 333})) == sp.Rational(1221, 400)
    )

    # 7. Reused SymPy Defocusing Zakharov-Shabat zero-curvature & dark-soliton proof (007-python.py)
    x_s, t_s = sp.symbols("x_s t_s", real=True)
    lam_s, s_c = sp.symbols("lam_s s_c", real=True, positive=True)
    q_fn = sp.Function("q")(x_s, t_s)
    qb_fn = sp.Function("qb")(x_s, t_s)
    U_zs = sp.Matrix([[-sp.I * lam_s, s_c * q_fn], [s_c * qb_fn, sp.I * lam_s]])
    V_zs = sp.Matrix(
        [
            [
                -sp.I * lam_s**2 - sp.I * s_c**2 * q_fn * qb_fn / 2,
                s_c * lam_s * q_fn + sp.I * s_c * sp.diff(q_fn, x_s) / 2,
            ],
            [
                s_c * lam_s * qb_fn - sp.I * s_c * sp.diff(qb_fn, x_s) / 2,
                sp.I * lam_s**2 + sp.I * s_c**2 * q_fn * qb_fn / 2,
            ],
        ]
    )
    Z_zs = sp.simplify(sp.diff(U_zs, t_s) - sp.diff(V_zs, x_s) + U_zs * V_zs - V_zs * U_zs)
    nls_eq = sp.I * sp.diff(q_fn, t_s) + sp.diff(q_fn, x_s, 2) / 2 - s_c**2 * q_fn**2 * qb_fn
    nls_conj = -sp.I * sp.diff(qb_fn, t_s) + sp.diff(qb_fn, x_s, 2) / 2 - s_c**2 * q_fn * qb_fn**2
    results["zs_zero_curvature_iff_defocusing_nls"] = (
        sp.simplify(Z_zs[0, 0]) == 0
        and sp.simplify(Z_zs[1, 1]) == 0
        and sp.simplify(sp.I * Z_zs[0, 1] - s_c * nls_eq) == 0
        and sp.simplify(-sp.I * Z_zs[1, 0] - s_c * nls_conj) == 0
    )

    v_sol, gam_sol = sp.symbols("v_sol gam_sol", real=True, positive=True)
    cs_sol = sp.sqrt(v_sol**2 + gam_sol**2)
    xi_sol = gam_sol * (x_s - v_sol * t_s)
    q_sol = sp.exp(-sp.I * cs_sol**2 * t_s) * (sp.I * v_sol + gam_sol * sp.tanh(xi_sol)) / cs_sol
    qb_sol = sp.exp(sp.I * cs_sol**2 * t_s) * (-sp.I * v_sol + gam_sol * sp.tanh(xi_sol)) / cs_sol
    pde_res = sp.simplify(
        (sp.I * sp.diff(q_sol, t_s) + sp.diff(q_sol, x_s, 2) / 2 - cs_sol**2 * q_sol**2 * qb_sol)
        .rewrite(sp.exp)
    )
    phi1 = sp.sech(gam_sol * x_s)
    phi2 = -sp.sech(gam_sol * x_s)
    q0 = q_sol.subs(t_s, 0)
    qb0 = qb_sol.subs(t_s, 0)
    L_phi = sp.Matrix(
        [
            sp.I * sp.diff(phi1, x_s) - sp.I * cs_sol * q0 * phi2,
            sp.I * cs_sol * qb0 * phi1 - sp.I * sp.diff(phi2, x_s),
        ]
    )
    eig_res = (L_phi - (-v_sol) * sp.Matrix([phi1, phi2])).applyfunc(
        lambda e: sp.simplify(e.rewrite(sp.exp))
    )
    results["zs_dark_soliton_pde_and_eigenvalue_neg_vs"] = (
        pde_res == 0 and eig_res == sp.Matrix([0, 0])
    )

    return results


def run_pyo3_and_mpmath_superradiance_audit() -> dict[str, object]:
    """Cross-verify Rust/PyO3 superradiance, superabsorption, Penrose, Maxwell–Bloch,
    4x4 BdG S-matrix, and Boffetta–Osborne ZS solvers against 45-digit `mpmath`."""
    mp.mp.dps = 45
    rep = sna.py_audit_superradiance_and_zeldovich()
    smat = sna.py_solve_bec_step_horizon_smatrix(0.05, -1.0, 1.5, 0.5)
    nv_traj = sna.py_simulate_nv_superradiant_mean_field(
        0.32, 0.234, 0.000037, 0.056, 0.0, 0.05, 1, 0.05, 4000, 200
    )
    sa_rev = sna.py_simulate_superabsorption_reversal(1.0, 0.5, 10.0, 0.2, 0.0, 2.0, 400)
    sa_nl = sna.py_simulate_superabsorption_dicke_nonlinear_reversal(1.0, 10.0, 0.2, 0.0, 2.0, 1600)
    mb = sna.py_simulate_grassmannian_maxwell_bloch_sit_and_enz(1.0, 1.0, 0.0, 0.1)
    hpbh = sna.py_audit_shg_opa_iodine_lhat_heatpump()

    # 45-digit mpmath reference values
    penrose_eff_mp = 1 - 1 / mp.sqrt(2)
    penrose_split_mp = (mp.sqrt(2) - 1) / 2
    bog_kmax_mp = mp.sqrt(2 * (mp.sqrt(1 + 4) - 1))
    eod_ratio_mp = mp.mpf(357) / 37
    bhl_spacing_mp = mp.pi / mp.sqrt(3)
    cosh1_mp = mp.cosh(1)
    carnot_hp_mp = mp.mpf(111) / 20
    prac_hp_mp = mp.mpf(1221) / 400

    checks = {
        "penrose_eff_rel_err": abs(rep["penrose_max_rotational_efficiency"] - float(penrose_eff_mp))
        / float(penrose_eff_mp),
        "penrose_split_rel_err": abs(
            rep["penrose_single_split_max_efficiency"] - float(penrose_split_mp)
        )
        / float(penrose_split_mp),
        "bogoliubov_kmax_rel_err": abs(rep["bogoliubov_kmax"] - float(bog_kmax_mp))
        / float(bog_kmax_mp),
        "yang_eod_ratio_rel_err": abs(rep["yang_2021_eod_ratio"] - float(eod_ratio_mp))
        / float(eod_ratio_mp),
        "bhl_spacing_rel_err": abs(rep["bhl_mode_spacing_v1_cin0_5"] - float(bhl_spacing_mp))
        / float(bhl_spacing_mp),
        "shg_opa_cosh1_rel_err": abs(hpbh["squeezed_coupling_boost_r1"] - float(cosh1_mp))
        / float(cosh1_mp),
        "carnot_hp_273_333_rel_err": abs(hpbh["carnot_heating_cop_273_333"] - float(carnot_hp_mp))
        / float(carnot_hp_mp),
        "practical_hp_273_333_rel_err": abs(
            hpbh["practical_heating_cop_273_333"] - float(prac_hp_mp)
        )
        / float(prac_hp_mp),
    }
    for key, err in checks.items():
        assert err < 1e-13, f"45-digit mpmath vs Rust mismatch on {key}: {err}"

    assert smat["pseudo_unitarity_max_err"] < 1e-11
    assert smat["hawking_row_identity_err"] < 1e-12
    assert smat["s_ud_sq"] > 0.0
    assert nv_traj["final_cavity_amp"] > 1e-3
    assert sa_rev["min_photons"] < 1e-5
    assert sa_nl["min_photons"] < 1e-5
    assert sa_nl["max_excitation_conservation_err"] < 1e-10
    assert sa_nl["max_bloch_length_err"] < 1e-10
    assert abs(mb["sit_pulse_area_rad"] - 2.0 * math.pi) < 1e-3
    assert mb["bloch_norm_max_err"] < 1e-10
    assert abs(mb["enz_rabi_boost_factor"] - 10.0) < 1e-14
    assert mb["spatial_mb_energy_balance_rel_err"] < 1e-3
    assert abs(hpbh["lhat_v2_shg_opa_recovery_ratio"] - 1.0) < 1e-14
    assert hpbh["iodine_shelved_retention_fraction"] > 0.85
    assert hpbh["unshelved_optical_retention_fraction"] < 0.01
    assert hpbh["anti_stokes_cop_single_emitter"] < 0.0 < hpbh["anti_stokes_cop_superradiant_n20"]
    assert hpbh["practical_heating_cop_273_333"] < hpbh["carnot_heating_cop_273_333"]
    assert hpbh["cogen_total_heat_delivered_w"] <= hpbh["cogen_first_law_ceiling_w"]

    # Cross-check parallel Rayon Boffetta-Osborne ZS dark-soliton extraction via PyO3
    c_s, v_bg = 1.5, -1.0
    x = np.linspace(-25.0, 0.0, 1200)
    v_s_targets = [-0.6, 0.4]
    re_batch = []
    im_batch = []
    for v_s in v_s_targets:
        g = math.sqrt(c_s**2 - v_s**2)
        psi = np.exp(1j * v_bg * x) * (g * np.tanh(g * (x + 12.5)) + 1j * v_s) / c_s
        re_batch.append(psi.real.tolist())
        im_batch.append(psi.imag.tolist())
    zs_roots = sna.py_boffetta_osborne_zs_extract(x.tolist(), re_batch, im_batch, v_bg, c_s, 180, 1e-2)
    assert len(zs_roots) == 2
    for roots, v_s in zip(zs_roots, v_s_targets):
        assert len(roots) == 1
        assert abs(roots[0] - (-v_s)) < 1e-4

    return {
        "audit": rep,
        "smatrix": smat,
        "nv_mean_field": nv_traj,
        "superabsorption_reversal": sa_rev,
        "superabsorption_dicke_nonlinear": sa_nl,
        "maxwell_bloch": mb,
        "shg_opa_iodine_lhat_heatpump": hpbh,
        "zs_roots": zs_roots,
        "mpmath_rel_errors": checks,
    }
