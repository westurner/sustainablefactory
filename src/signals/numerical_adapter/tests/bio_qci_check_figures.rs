//! Parameterized `rstest` check-figure suites for `BIO-QCI-01`, `BIO-QCI-02`,
//! `BIO-QCI-04`, and `BIO-QCI-14` (`crate::bio`).

use rstest::rstest;
use signals_numerical_adapter::bio::{
    AmyloidOrbifoldGEBR, Gr24RepressilatorSim, QciOsidGrnEngine, run_mpemba_hairpin_benchmark,
};

#[rstest]
#[case([0.5, 1.0, 1.0], 0.25)]
#[case([1.0, 1.0, 1.0], 0.65)]
#[case([2.5, 1.0, 1.0], 0.80)]
fn test_bio_qci_01_repressilator_invariants(#[case] kd_vals: [f64; 3], #[case] eff: f64) {
    let mut sim = Gr24RepressilatorSim::new(kd_vals, 2.5, 12.0);
    assert!(sim.klein_quadric_residual() < 1e-12);
    assert!(sim.stiefel_orthogonality_error() < 1e-12);

    sim.step_rk4(0.05, 100);
    assert!(sim.klein_quadric_residual() < 1e-12);

    let p0 = sim.channel_marginal(0);
    let ctrl_state = sim.get_state();
    sim.apply_crispri_jeffrey(0, eff);
    assert!(sim.klein_quadric_residual() < 1e-12);
    assert!(sim.stiefel_orthogonality_error() < 1e-12);
    assert!(sim.channel_marginal(0) < p0);
    assert!(sim.get_state()[0] < ctrl_state[0]);
}

#[rstest]
#[case(1, false)]
#[case(2, false)]
#[case(3, false)]
#[case(4, true)]
#[case(6, true)]
fn test_bio_qci_02_osid_zero_one_transition(#[case] m_probes: usize, #[case] expected_id: bool) {
    let n = 12usize;
    let k = 4usize;
    let engine = QciOsidGrnEngine::new(n, k);

    // Deterministic rank-4 Jacobian A_true = sum_{r=0}^3 sigma_r e_r e_r^T
    let sigmas = [2.4, 1.7, 1.1, 0.8];
    let mut a_true = vec![0.0; n * n];
    for r in 0..k {
        a_true[r * n + r] = sigmas[r];
    }

    // Orthonormal-like probes spanning the first m_probes basis directions
    let mut x = vec![0.0; n * m_probes];
    let mut y = vec![0.0; n * m_probes];
    for p in 0..m_probes {
        x[p * m_probes + p] = 1.0;
    }
    for r in 0..n {
        for p in 0..m_probes {
            let mut acc = 0.0;
            for c in 0..n {
                acc += a_true[r * n + c] * x[c * m_probes + p];
            }
            y[r * m_probes + p] = acc;
        }
    }

    let (identifiable, crit_k, _ratio) = engine.check_zero_one_threshold(&x, m_probes).unwrap();
    assert_eq!(crit_k, k);
    assert_eq!(identifiable, expected_id);

    let a_hat = engine.recover_grn_operator(&x, &y, m_probes, 1e-9).unwrap();
    let norm_true: f64 = a_true.iter().map(|v| v * v).sum::<f64>().sqrt();
    let norm_diff: f64 = a_hat
        .iter()
        .zip(a_true.iter())
        .map(|(a, b)| (a - b) * (a - b))
        .sum::<f64>()
        .sqrt();
    let rel_err = norm_diff / norm_true;
    if expected_id {
        assert!(rel_err < 1e-7, "expected <1e-7, got {rel_err}");
    } else {
        assert!(rel_err > 0.20, "expected >0.20, got {rel_err}");
    }
}

#[test]
fn test_bio_qci_04_mpemba_hairpin_crossover() {
    let audit = run_mpemba_hairpin_benchmark(12, 0.8, 0.15, 0.01, 300, 200);
    assert!(audit.trace_err < 1e-5, "trace_err={}", audit.trace_err);
    assert!(
        audit.hermiticity_err < 1e-5,
        "hermiticity_err={}",
        audit.hermiticity_err
    );
    assert!(
        audit.trap_overlap_after < 0.15 * audit.trap_overlap_before,
        "trap_overlap_after={} vs before={}",
        audit.trap_overlap_after,
        audit.trap_overlap_before
    );
    assert!(
        audit.mpemba_crossover,
        "expected Mpemba crossover: hot_siphoned={} vs warm={}",
        audit.d_hot_siphoned,
        audit.d_warm_unsiphoned
    );
}

#[rstest]
#[case("GNNQQNY", true)]
#[case("KLVFFA", false)]
fn test_bio_qci_14_amyloid_orbifold_polymorphs(
    #[case] seq: &str,
    #[case] expected_best_parallel: bool,
) {
    let solver = AmyloidOrbifoldGEBR::new(0.04, 80);
    let polymorphs = solver.enumerate_polymorphs(seq);
    assert_eq!(polymorphs.len(), 8);
    for p in &polymorphs {
        assert!(p.klein_residual < 1e-12);
        assert!(p.stiefel_error < 1e-12);
        assert!(p.equivariance_err < 1e-12);
    }
    assert_eq!(polymorphs[0].is_parallel, expected_best_parallel);
}
