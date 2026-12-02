"""End-to-end SymPy, `mpmath`, and Rust/PyO3 verification for `Signals.SatoGrassmannian`."""

from __future__ import annotations

import math
import pytest
import signals_numerical_adapter as sna

from sustainablefactory.sato_grassmannian import (
    audit_carleman_mpmath_vs_rust,
    audit_det3_anomaly_and_weil_infinite_tail_mpmath_vs_rust,
    audit_riemann_spectral_bridge_on_true_zeros,
    audit_unified_pending_closures_mpmath_vs_rust,
    verify_symbolic_sato_pde_identities,
)


def test_symbolic_sato_pde_and_bridge_identities():
    res = verify_symbolic_sato_pde_identities()
    assert len(res) == 17
    for name, ok in res.items():
        assert ok, f"Symbolic identity failed: {name}"


@pytest.mark.parametrize(
    "kappa,weights,pt",
    [
        ([-2.0, -0.5, 0.7, 1.8], (1.2, 0.8, 1.5, 2.1), (0.0, 0.0, 0.0)),
        ([-2.0, -0.5, 0.7, 1.8], (1.2, 0.8, 1.5, 2.1), (1.3, -2.4, 0.9)),
        ([-1.5, -0.3, 0.4, 1.2], (0.5, 3.0, 0.7, 1.1), (-5.0, 4.0, -2.5)),
        ([-1.0, 0.0, 1.0, 2.0], (2.0, 2.0, 2.0, 2.0), (100.0, -50.0, 20.0)),
    ],
)
def test_pyo3_plabic_gr24_solver_kp2(kappa, weights, pt):
    solver = sna.PlabicGr24Solver.from_plabic_weights(kappa, *weights)
    assert abs(solver.klein_quadric_residual()) < 1e-13
    jet = solver.eval_jet(*pt)
    assert jet.u >= 0.0
    assert abs(jet.kp2_residual) < 1e-11
    grid = solver.eval_grid([pt[0], pt[0] + 0.25], [pt[1]], pt[2])
    assert len(grid) == 2
    assert math.isclose(grid[0], jet.u, rel_tol=1e-12, abs_tol=1e-12)


def test_pyo3_kdv_two_soliton_and_lax_and_akns_and_qfim():
    k1, k2, c1, c2 = 0.6, 1.3, 1.4, 0.9
    solver = sna.PlabicGr24Solver.from_frame(
        [-k2, -k1, k1, k2], [1.0, 0.0, 0.0, -c2], [0.0, 1.0, c1, 0.0]
    )
    j0 = solver.eval_jet(0.7, 0.0, 0.4)
    j1 = solver.eval_jet(0.7, 17.5, 0.4)
    assert abs(j0.u - j1.u) < 1e-13
    assert abs(j0.u_y) < 1e-13
    assert abs(j0.u_yy) < 1e-13
    assert abs(j0.kp2_residual) < 1e-11

    lax = sna.py_audit_ba_lax_pair(0.8, 0.3, 1.1, 0.4, -0.2, 0.5)
    assert lax["b2_residual_abs"] < 1e-12
    assert lax["b3_residual_abs"] < 1e-12

    akns = sna.py_audit_akns_solitons(1.3, 0.7, -0.4)
    assert akns["bright_nls_residual_abs"] < 1e-12
    assert akns["dark_gpe_residual_abs"] < 1e-12

    qfim = sna.py_audit_dual_schubert_qfim(
        [0.3, 0.2, 0.15, 0.1, 0.15, 0.1],
        [0.1, -0.05, 0.04, -0.03, -0.04, -0.02],
        [0.2, 0.5, -0.3, 0.7, -0.1, 0.4],
        [0.25, 0.25, 0.1, 0.2, 0.1, 0.1],
        [-0.08, 0.06, 0.02, -0.01, 0.03, -0.02],
        [-0.4, 0.1, 0.6, -0.2, 0.3, -0.5],
    )
    assert qfim["total_identity_residual"] < 1e-13
    assert qfim["fq_total_six_channel"] > 0.0

    sw = sna.py_audit_segal_wilson_gr24_tau(
        [0.4, -0.7, 1.2, 0.3], [0.9, 0.2, -0.5, 1.1], 0.35, -0.2, 0.15
    )
    assert sw["mismatch_abs"] < 1e-13

    sk = sna.py_audit_sharoglazova_klaers_evanescent_qfim(1.0, 1.0, 2.5, 1.5, 0.37)
    assert sk["ch1_bohm_speed_sq"] == 0.0
    assert sk["ch3_qfim_speed_sq"] > 0.0
    assert sk["speed_law_residual"] < 1e-14
    assert math.isclose(sk["qfim_xx"], 4.0 * sk["fubini_study_xx"], rel_tol=1e-14)
    with pytest.raises(ValueError):
        sna.py_audit_sharoglazova_klaers_evanescent_qfim(1.0, 1.0, 0.5, 1.5, 0.37)


def test_carleman_mpmath_vs_rust_and_critical_line_det3():
    # Classical convergence strip σ = 2.0: det₁ matches 1/|ζ(2 + 5i)| closely
    c_strip = audit_carleman_mpmath_vs_rust(2.0, 5.0, prime_limit=1000, dps=40)
    assert c_strip["det1_abs_diff"] < 1e-12
    assert c_strip["det2_abs_diff"] < 1e-12
    assert c_strip["det3_abs_diff"] < 1e-12
    assert c_strip["det2_anomaly_residual"] < 1e-12
    assert c_strip["det1_vs_inv_zeta_diff"] < 1e-3

    # Critical line σ = 1/2 at first Riemann zero γ₁ ≈ 14.134725: det₃ converges and is nonzero
    c_crit = audit_carleman_mpmath_vs_rust(0.5, 14.134725141734694, prime_limit=1500, dps=40)
    assert c_crit["det3_abs_diff"] < 1e-11
    assert c_crit["mp_det3_abs"] > 0.0
    assert c_crit["sum_p_neg_3sigma"] < 2.0


def test_riemann_spectral_bridge_on_first_10_true_zeros():
    rep = audit_riemann_spectral_bridge_on_true_zeros(count=10)
    assert rep["zero_count"] == 10.0
    assert abs(rep["first_gamma"] - 14.134725141734694) < 1e-8
    assert rep["max_li_cayley_err"] < 1e-14
    assert rep["weil_critical_line_re"] >= 0.0
    assert abs(rep["weil_critical_line_im"]) < 1e-12
    assert rep["weil_off_line_witness"] < rep["weil_neg_4pi_bound"]
    assert rep["det3_at_first_zero_abs"] > 0.0


def test_det3_anomaly_weil_infinite_tail_and_finite_fredholm_det():
    res = audit_det3_anomaly_and_weil_infinite_tail_mpmath_vs_rust(prime_limit=1500, dps=80)
    assert res["mp_det3_anom_res"] < 1e-70
    assert res["rust_det3_anom_res"] < 1e-13
    assert res["det3_ab_abs_diff"] < 1e-13
    assert res["rust_det1_mul_res"] < 1e-14
    assert res["rust_wtail_abs"] < 1e-35
    assert res["rust_wfull_re"] < -4.0 * math.pi
    assert res["mp_core_re"] < -4.0 * math.pi
    assert res["mp_core_zero_resid"] < 1e-60
    assert res["mp_tail_abs"] < 1e-40
    assert res["fdet_nilp_err"] < 1e-15
    assert res["fdet_blk_err"] < 1e-14
    assert res["fdet_conj_err"] < 1e-14


def test_unified_finite_rank_invariant_det_strip_weil_and_seven_boundaries():
    u = audit_unified_pending_closures_mpmath_vs_rust(dps=60)
    assert u["inv_ambient_dim"] == 12.0
    assert u["inv_subspace_dim"] <= 4.0
    assert u["inv_invariance_residual"] < 1e-14
    assert u["inv_orth_ker_residual"] < 1e-14
    assert u["inv_subspace_indep_err"] < 1e-14
    assert u["inv_det_vs_tau_err"] < 1e-13
    assert u["strip_max_bound_ratio"] <= 1.0 + 1e-14
    assert u["strip_constant_diff"] < 1e-14
    assert u["strip_weil_re_diff"] < 1e-55
    assert u["strip_subgauss_log10"] < -80.0
    assert u["strip_weil_re"] >= 0.0
    assert u["ns_tg_energy_diss_err"] < 1e-13
    assert math.isclose(u["pe_enz_gain"], 400.0, rel_tol=1e-13)
    assert math.isclose(u["pe_oam_qfim_ratio"], 4.0, rel_tol=1e-14)
    assert u["ag_gr_chi2_err"] < 1e-13
    assert u["ym_jost_err"] < 1e-14


def test_pyo3_plabic_grkn_arbitrary_n_soliton_solver():
    # 1. KdV N = 3, 4, 5 exact Hirota N-solitons (y-invariant, overflow-proof Boltzmann cumulants)
    for amps, shifts, pt in [
        ([0.4, 0.8, 1.3], [0.2, -0.3, 0.1], (0.5, 9.0, -0.4)),
        ([0.35, 0.7, 1.05, 1.45], [0.1, -0.2, 0.3, -0.1], (-0.7, -4.0, 0.3)),
        ([0.3, 0.6, 0.9, 1.2, 1.5], [0.0] * 5, (80.0, 0.0, 15.0)),
    ]:
        s_kdv = sna.PlabicGrKNSolver.from_kdv_n_soliton(amps, shifts)
        assert s_kdv.num_terms == 1 << len(amps)
        j = s_kdv.eval_jet(*pt)
        assert j.u >= 0.0 and math.isfinite(j.u)
        assert abs(j.u_y) < 1e-14
        assert abs(j.u_yy) < 1e-14
        assert abs(j.kp2_residual) < 1e-11

    # 2. Totally positive Gr_>0(2, 5) (10 terms) & Gr_>0(3, 6) (20 terms) KP-II N-soliton webs
    s25 = sna.PlabicGrKNSolver.from_totally_positive_vandermonde(
        [-1.6, -0.8, 0.1, 0.9, 1.7], [-0.4, 0.5]
    )
    assert s25.k == 2 and s25.n == 5 and s25.num_terms == 10
    j25 = s25.eval_jet(0.6, -0.4, 0.3)
    assert j25.u > 0.0 and abs(j25.kp2_residual) < 1e-11

    s36 = sna.PlabicGrKNSolver.from_totally_positive_vandermonde(
        [-1.8, -1.0, -0.2, 0.5, 1.2, 1.9], [-0.5, 0.1, 0.6]
    )
    assert s36.k == 3 and s36.n == 6 and s36.num_terms == 20
    j36 = s36.eval_jet(-0.3, 0.7, -0.2)
    assert j36.u > 0.0 and abs(j36.kp2_residual) < 1e-11

    # 3. Negative Plücker minor must be rejected cleanly
    with pytest.raises(ValueError):
        sna.PlabicGrKNSolver.from_frame(
            [-1.0, 0.0, 1.0, 2.0],
            [[0.0, 1.0, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0]],
        )


def test_trace_class_fredholm_det_simon_lipschitz_and_qes_turnover():
    """Verify RH-ENG-0 / QG-ENG-4 Simon Theorem 3.4 Lipschitz bound and QES Page turnover."""
    import sympy as sp

    for beta, n_low, n_high in [(0.5, 10, 40), (1.0, 5, 30), (0.25, 20, 60)]:
        r = sna.py_audit_trace_class_lipschitz(beta, n_low, n_high)
        assert 0.0 < r["det_high"] < 1.0
        assert 0.0 < r["lhs_diff"] <= r["rhs_simon_bound"]
        assert 0.0 < r["bound_ratio"] <= 1.0
        # Cross-check against direct Python product
        det_lo = math.prod(1.0 - math.exp(-beta * k) for k in range(1, n_low + 1))
        det_hi = math.prod(1.0 - math.exp(-beta * k) for k in range(1, n_high + 1))
        assert abs(r["det_high"] - det_hi) < 1e-14
        assert abs(r["lhs_diff"] - abs(det_hi - det_lo)) < 1e-14

    # Symbolic QES Page turnover identity: S_no_island(u_Page) == S_island(u_Page) == beta/(1+beta)
    beta_rad = sp.Symbol("beta_rad", positive=True)
    u_page = 1 - (beta_rad / (1 + beta_rad)) ** sp.Rational(3, 2)
    s_island = (1 - u_page) ** sp.Rational(2, 3)
    s_no_island = beta_rad * (1 - (1 - u_page) ** sp.Rational(2, 3))
    target = beta_rad / (1 + beta_rad)
    assert sp.simplify(s_island - target) == 0
    assert sp.simplify(s_no_island - target) == 0
    assert abs(float(u_page.subs(beta_rad, 1.4847)) - 0.538101) < 1e-5
    assert abs(float(target.subs(beta_rad, 1.4847)) - 0.597537) < 1e-5


def test_rh_eng_1234_connes_prolate_and_adelic_det3_counterterm():
    """Verify RH-ENG-2 det_3 counterterm factorization and RH-ENG-4 Connes prolate operator."""
    import sympy as sp

    # 1. Symbolic Legendre u^2 diagonal identity: alpha_m^2 + alpha_{m-1}^2 == (2m^2+2m-1)/((2m-1)(2m+3))
    m = sp.Symbol("m", integer=True, positive=True)
    alpha_m_sq = (m + 1) ** 2 / ((2 * m + 1) * (2 * m + 3))
    alpha_prev_sq = m**2 / ((2 * m - 1) * (2 * m + 1))
    u2_diag = (2 * m**2 + 2 * m - 1) / ((2 * m - 1) * (2 * m + 3))
    assert sp.simplify(alpha_m_sq + alpha_prev_sq - u2_diag) == 0

    # 2. Rust Sturm-sequence bisection eigensolver for Connes prolate operator at lambda = 2.0
    rp = sna.py_audit_connes_prolate_even_ground_pair(2.0, 24)
    assert abs(rp["c_param"] - 8.0 * math.pi) < 1e-12
    assert 24.3 < rp["e0_prolate"] < 24.45
    assert rp["e0_prolate"] < rp["e1_prolate"]
    assert abs(rp["e0_prolate"] - rp["ho_ground_approx"]) < 0.05

    # 3. Rust finite-cutoff det_3 counterterm renormalization on critical line at first zeta zero
    rd = sna.py_audit_adelic_det3_counterterm(0.5, 14.134725141734695, 200)
    assert rd["n_primes"] == 46
    assert rd["euler_norm"] > 0.0 and rd["det3_norm"] > 0.0
    assert rd["recon_err"] < 1e-13
    # Modulus isolation: |Euler| == |det_3| * exp(-Re(counterterm))
    assert abs(rd["euler_norm"] - rd["det3_norm"] * math.exp(-rd["counterterm_re"])) < 1e-13

    # 4. Critical-line Li summand nonnegativity check (RH-ENG-3)
    for gamma in (14.134725141734695, 21.022039638771555, 25.010857580145688):
        rho = complex(0.5, gamma)
        w = 1.0 - 1.0 / rho
        assert abs(abs(w) - 1.0) < 1e-15
        for n in (1, 2, 5, 11):
            assert (1.0 - w**n).real >= -1e-15


def test_rh_open_123_gln_li_prolate_lambda_tower_and_det3_shells():
    """Verify RH-OPEN-2 automorphic GL_N Li bounds & RH-OPEN-3 prolate lambda-tower / det_3 shells."""
    r = sna.py_audit_gln_li_and_prolate_lambda_tower()
    assert r["min_critical_li_re"] >= -1e-14
    assert r["offline_cayley_norm"] > 1.0
    assert r["prolate_ho_err_lam30"] < r["prolate_ho_err_lam15"]
    assert r["max_det3_recon_err"] < 1e-12
