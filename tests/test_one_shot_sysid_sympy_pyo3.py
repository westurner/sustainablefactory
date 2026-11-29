"""
Tri-language verification suite (SymPy + 45-digit mpmath + Rust/PyO3 `signals_numerical_adapter`)
for `Signals.QuantumCausalInference` Section 16 (`QCI-OSID`),
`Signals.Pending.OneShotQuantumSysIdPendingBoundary`,
`docs/quantum-causal-one-shot-system-identification-plan.md`, and
`docs/grassmannian-quantum-causal-one-shot-system-identification-paper.md`.
"""

from signals_numerical_adapter.one_shot_sysid import (
    audit_qci_literature_benchmarks_high_precision,
    audit_qci_one_shot_sysid_high_precision,
    tequila_osid_noisy_mcweeny_pure_vs_mixed_audit,
    tequila_osid_quantum_switch_circuit,
    tequila_osid_single_eigenstate_recovery,
    tequila_osid_sparse_plucker_126qubit_audit,
    tequila_osid_vqe_davis_kahan_audit,
    verify_symbolic_literature_check_figures,
    verify_symbolic_qci_one_shot_sysid_identities,
)


def test_symbolic_qci_one_shot_sysid_identities():
    sym_res = verify_symbolic_qci_one_shot_sysid_identities()
    assert len(sym_res) == 5
    assert all(sym_res.values()), f"Failed symbolic checks: {sym_res}"


def test_pyo3_and_mpmath_qci_one_shot_sysid_audit():
    rep = audit_qci_one_shot_sysid_high_precision(dps=45)
    assert rep["cauchy_binet_plucker_2x3_sym_ok"]
    assert rep["circulant_vs_hankel_sym_ok"]
    assert rep["pearl_do_and_abduction_sym_ok"]
    assert rep["quantum_switch_vrc_sym_ok"]
    assert rep["jeffrey_qfim_qcrb_landauer_sym_ok"]

    assert rep["cb_diff"] < 1e-14
    assert rep["circ_gram_diff"] < 1e-11
    assert rep["switch_sym_diff"] < 1e-15
    assert rep["switch_anti_diff"] < 1e-15
    assert rep["switch_ratio_diff"] < 1e-15
    assert rep["lorenz_beta_diff"] < 1e-7
    assert rep["jeffrey_diff"] < 1e-14
    assert rep["qcrb1_diff"] < 1e-15
    assert rep["landauer1_diff"] < 1e-15

    rust = rep["rust_report"]
    # Allen-Cahn PDE 1-shot vs degenerate harmonic
    assert rust["ac_generic_rank"] == 3
    assert rust["ac_generic_max_coeff_err"] < 1e-12
    assert rust["ac_generic_sigma_min"] > 1e-5
    assert rust["ac_generic_gram_det"] > 0.0
    assert rust["ac_degenerate_rank"] == 1
    assert rust["ac_degenerate_sigma_min"] < 1e-12
    assert abs(rust["ac_degenerate_gram_det"]) < 1e-24
    assert abs(rust["ac_cross_lag_q4_residual"]) > 0.5

    # Lorenz chaotic ODE 1-shot + Pearl do-deconfounding
    assert rust["lorenz_rank"] == 6
    assert rust["lorenz_max_param_err"] < 1e-6
    assert rust["lorenz_sigma_min"] > 1e-4
    assert abs(rust["lorenz_obs_confounded_slope"] - 10.45) < 1e-12
    assert abs(rust["lorenz_do_deconfounded_slope"] - 10.0) < 1e-12
    assert abs(rust["lorenz_abduced_exogenous_u"] - 1.5) < 1e-12

    # Circulant 1-shot vs Hankel 1-probe deficit / 2-probe recovery + Quantum Switch
    assert rust["circulant_rank_1shot"] == 4
    assert rust["circulant_max_err"] < 1e-12
    assert rust["circulant_n40_rank"] == 40
    assert rust["circulant_n40_max_err"] < 1e-12
    assert rust["hankel_1shot_rows"] == 3
    assert rust["hankel_1shot_cols"] == 5
    assert rust["hankel_1shot_rank"] == 3
    assert rust["hankel_2shot_rank"] == 5
    assert rust["hankel_2shot_max_err"] < 1e-12
    assert rust["hankel_n40_1shot_rank"] == 40
    assert rust["hankel_n40_2shot_rank"] == 79
    assert rust["hankel_n40_2shot_max_err"] < 1e-11
    assert abs(rust["hankel_2x2_two_probe_det"]) > 0.5
    assert abs(rust["vrc_destructive_minor"]) < 1e-14

    # Jeffrey, QFIM = 4 g_FS QCRB, and Landauer bounds
    assert abs(rust["quantum_jeffrey_phase_avg"] - rust["jeffrey_do_estimate"]) < 1e-14
    assert abs(rust["qfim"] - 5.0) < 1e-14
    assert abs(rust["qcrb_4shot_var_bound"] - 0.05) < 1e-15
    assert abs(rust["landauer_10shot_closed_heat"] - 12.5) < 1e-14


def test_symbolic_literature_check_figures():
    sym_res = verify_symbolic_literature_check_figures()
    assert len(sym_res) == 8
    assert all(sym_res.values()), f"Failed literature symbolic checks: {sym_res}"


def test_pyo3_and_mpmath_literature_benchmarks_audit():
    rep = audit_qci_literature_benchmarks_high_precision(dps=45)
    assert rep["duffing_scale_sym_ok"]
    assert rep["elliptic_prop36_sym_ok"]
    assert rep["qi_ranard_quad_sym_ok"]
    assert rep["qi_ranard_2q_exact_ok"]
    assert rep["bairey_2q_exact_ok"]
    assert rep["qi_ranard_dim_compression_ok"]
    assert rep["zhao_scaling_sym_ok"]
    assert rep["goswami_sym_ok"]

    assert rep["zhao_rmse5_diff"] < 1e-15
    assert rep["zhao_het5_diff"] < 1e-15
    assert rep["zhao_fixed5_diff"] < 1e-15
    assert rep["zhao_rmse15_diff"] < 1e-15
    assert rep["zhao_fixed15_diff"] < 1e-15
    assert rep["zhao_ratio15_diff"] < 1e-14
    assert rep["goswami_z_ideal_diff"] < 1e-13
    assert rep["goswami_z_mis_diff"] < 1e-13
    assert rep["hankel_1000_params"] == 1999
    assert rep["hankel_1000_1shot_deficit"] == 999

    rust = rep["rust_report"]
    # Forced Duffing (NBoulle/wias 02_duffing.ipynb, Fig. 1D)
    assert rust["duffing_rank"] == 11
    assert abs(rust["duffing_alpha"] - 1.0) < 1e-6
    assert abs(rust["duffing_delta"] - 0.02) < 1e-6
    assert abs(rust["duffing_beta"] - 5.0) < 1e-6
    assert abs(rust["duffing_gamma"] - 8.0) < 1e-6
    assert rust["duffing_max_coeff_err"] < 1e-6

    # 2D Allen-Cahn, Elliptic Prop. 36, and Navier-Stokes continuity + 16-term momentum
    assert rust["allen_cahn_2d_rank"] == 9
    assert rust["allen_cahn_2d_max_coeff_err"] < 1e-10
    assert rust["elliptic_coprime_rank"] == 1
    assert 0.0 <= rust["elliptic_coprime_gram_det"] < 1e-18
    assert rust["elliptic_coprime_ray_residual"] < 1e-12
    assert rust["elliptic_multimode_rank"] == 2
    assert rust["elliptic_multimode_max_err"] < 1e-11
    assert rust["ns_continuity_rank"] == 3
    assert rust["ns_continuity_sigma4"] < 1e-12
    assert rust["ns_continuity_max_coeff_err"] < 1e-12
    assert rust["ns_momentum_rank"] == 16
    assert abs(rust["ns_momentum_recovered_nu"] - 1e-3) < 1e-12
    assert rust["ns_momentum_max_coeff_err"] < 1e-10

    # Qi & Ranard (2019) & Bairey et al. (2019) single-eigenstate 4-qubit recovery
    assert rust["qi_ranard_num_qubits"] == 4
    assert rust["qi_ranard_local_basis_dim"] == 8
    assert rust["qi_ranard_hilbert_dim"] == 16
    assert abs(rust["qi_ranard_lambda1"]) < 1e-12
    assert rust["qi_ranard_lambda2"] > 1e-3
    assert rust["qi_ranard_angle_err_rad"] < 1e-10
    assert rust["qi_ranard_max_scaled_coeff_err"] < 1e-10
    assert 0.0 < rust["qi_ranard_dk_lhs"] <= rust["qi_ranard_dk_rhs"]
    assert rust["bairey_commutator_residual"] < 1e-12
    assert abs(rust["bairey_ktk_lambda1"]) < 1e-12
    assert rust["bairey_ktk_lambda2"] > 1e-4
    assert rust["bairey_recovered_max_err"] < 1e-11

    # Zhao et al. (2020) & Goswami et al. (2018)
    assert abs(rust["zhao_n5_switch_fisher"] - 625.0) < 1e-12
    assert abs(rust["zhao_n15_switch_fisher"] - 50625.0) < 1e-12
    assert rust["zhao_n15_switch_rmse_ideal"] < rust["zhao_n15_fixed_heisenberg_bound"]
    assert rust["goswami_z_ideal_bound"] >= 18.0
    assert rust["goswami_z_misaligned_bound"] > 14.0


def test_tequila_osid_vqe_switch_and_davis_kahan_shot_noise():
    import numpy as np
    import tequila as tq

    # 1. Cross-backend single-eigenstate OSID parity (signals vs grassmann vs symbolic)
    th = 0.6
    U_pair = tq.gates.X(target=0) + tq.gates.Ry(angle=th, target=1) + tq.gates.CNOT(control=1, target=0)
    basis_2q = [
        tq.QubitHamiltonian("0.5*Z(0) - 0.5*Z(1)"),
        tq.QubitHamiltonian("0.5*X(0)X(1) + 0.5*Y(0)Y(1)"),
    ]
    c_2q = [float(np.cos(th)), -float(np.sin(th))]
    for b in ("signals", "grassmann", "symbolic"):
        r = tequila_osid_single_eigenstate_recovery(
            U_pair, basis_2q, c_true=c_2q, backend=b
        )
        assert abs(r["lambda1"]) < 1e-13
        assert abs(r["lambda2"] - 1.0) < 1e-12
        assert r["max_scaled_err"] < 1e-13

    # 2. VQE -> QCI-OSID + QFIM=4*g_FS + Davis-Kahan 1/lambda2 shot-noise penalty
    vqe = tequila_osid_vqe_davis_kahan_audit()
    assert vqe["vqe_energy_err"] < 1e-10
    for qf, fs in zip(vqe["qfim_diag"], vqe["fubini_study_diag"]):
        assert abs(qf - 4.0 * fs) < 1e-12
    assert abs(vqe["exact_vqe_osid"]["lambda1"]) < 1e-12
    assert vqe["exact_vqe_osid"]["lambda2"] > 1e-2
    assert vqe["exact_vqe_osid"]["max_scaled_err"] < 1e-4
    assert vqe["exact_vqe_osid"]["bairey_max_scaled_err"] < 1e-4
    # Low-shot (4k) error is amplified by 1/lambda2, whereas 200k shots suppresses it >5x
    assert vqe["high_shot_200k_osid"]["projective_angle_err_rad"] < (
        0.2 * vqe["low_shot_4k_osid"]["projective_angle_err_rad"]
    )

    # 3. Coherent Gr_C(2,4) Quantum Switch QCircuit across backends
    sw = tequila_osid_quantum_switch_circuit()
    assert abs(sw["delta_signals"] - sw["delta_symbolic"]) < 1e-13
    assert abs(sw["delta_grassmann"] - sw["delta_symbolic"]) < 1e-13
    assert abs(sw["e_plus"] - sw["exact_e_plus"]) < 1e-13
    assert abs(sw["e_minus"] - sw["exact_e_minus"]) < 1e-13
    assert abs(sw["plucker_ratio"] - sw["exact_plucker_ratio"]) < 1e-13


def test_tequila_osid_126qubit_sparse_plucker_and_mcweeny_tradeoff():
    # 1. 126-qubit sparse Plucker HCB-SPA recovery (1024 bytes vs 2^130 dense bytes)
    p126 = tequila_osid_sparse_plucker_126qubit_audit()
    assert p126["n_qubits"] == 126
    assert p126["active_support_size"] == 64
    assert p126["sparse_bytes"] == 1024
    assert p126["dense_bytes_log2"] == 130
    assert abs(p126["lambda1"]) < 1e-13
    assert abs(p126["lambda2"] - 1.0) < 1e-12
    assert p126["max_scaled_err"] < 1e-12

    # 2. McWeeny pure-eigenstate healing advantage vs Gibbs mixed-state distortion disadvantage
    mc = tequila_osid_noisy_mcweeny_pure_vs_mixed_audit()
    assert mc["purity_purified"] > mc["purity_raw"]
    assert mc["pure_depolarized_angle_err_purified"] < mc["pure_depolarized_angle_err_raw"]
    assert mc["pure_depolarized_lambda1_purified"] < mc["pure_depolarized_lambda1_raw"]
    assert mc["mcwf_heralded_no_jump_energy"] < mc["mcwf_ensemble_energy"]
    assert 0.5 < mc["mcwf_survival_prob"] < 1.0
    # Gibbs thermal state diag(0.65, 0.35) distorted by McWeeny toward rank-1
    assert abs(mc["gibbs_p0_after_mcweeny"] - 0.71825) < 1e-12
    assert abs(mc["gibbs_p1_after_mcweeny"] - 0.28175) < 1e-12
    assert mc["gibbs_trace_distortion"] > 0.05
