//! Parameterized `rstest` check-figure suite for `BIO-QCI-06`
//! (`Gr_C(2, 6)` moiré graphene polariton amyloid biosensor).

use rstest::rstest;
use signals_numerical_adapter::bio::MoirePolaritonGr26;

#[rstest]
#[case(0.0, 0.0)]
#[case(0.25, 4.033333333333333)]
#[case(0.50, 8.066666666666666)]
#[case(1.0, 16.133333333333333)]
fn test_bio_qci_06_polariton_invariants_and_cooperativity(
    #[case] f_beta: f64,
    #[case] expected_coop: f64,
) {
    let mut sensor = MoirePolaritonGr26::new(22.0, 12.0, 10.0, 4.0);
    sensor.solve_for_beta_fraction(f_beta);

    assert!(sensor.stiefel_orthogonality_error() < 1e-12);
    assert!(sensor.max_plucker_residual() < 1e-12);
    assert!((sensor.cooperativity(f_beta) - expected_coop).abs() < 1e-3);

    let rabi = sensor.rabi_splitting_cm1(f_beta);
    if f_beta == 0.0 {
        assert!(rabi < 12.0, "expected rabi(0.0) < 12.0, got {rabi}");
    } else if (f_beta - 1.0).abs() < 1e-12 {
        assert!(
            (40.0..=50.0).contains(&rabi),
            "expected rabi(1.0) in [40, 50], got {rabi}"
        );
    }

    if f_beta > 0.0 && f_beta < 1.0 {
        let qfim = sensor.qfim_beta_sensitivity(f_beta, 1e-4);
        assert!(qfim > 0.0, "expected positive QFIM sensitivity, got {qfim}");
    }
}
