//! Parameterized `rstest` check-figure suites for `BIO-QCI-09`..`13`, `15`, `16`.

use rstest::rstest;
use signals_numerical_adapter::bio::{
    run_bio_qci_09_ggkba_chromatin, run_bio_qci_10_slavnov_dpp_perturb_seq,
    run_bio_qci_11_berry_bifurcation, run_bio_qci_12_landauer_bures_bound,
    run_bio_qci_13_twistor_knot_writhe, run_bio_qci_15_ddf_ntgs_idp_llps,
    run_bio_qci_16_cryptic_pocket_chaperonin,
};
use std::f64::consts::PI;

#[test]
fn test_bio_qci_09_ggkba_markov_limit_and_stiefel() {
    let (diff_zero, stiefel_zero, _) = run_bio_qci_09_ggkba_chromatin(200, 0.0, 0.02);
    assert!(diff_zero < 1e-12);
    assert!(stiefel_zero < 1e-12);

    let (diff_mem, stiefel_mem, _) = run_bio_qci_09_ggkba_chromatin(200, 0.5, 0.02);
    assert!(diff_mem > 1e-3);
    assert!(stiefel_mem < 1e-12);
}

#[test]
fn test_bio_qci_10_slavnov_dpp_beats_correlated_baseline() {
    let (dpp_div, base_div, halt_round) = run_bio_qci_10_slavnov_dpp_perturb_seq(4);
    assert!(dpp_div > base_div + 1.0);
    assert_eq!(halt_round, 4);
}

#[rstest]
#[case(0.35)]
#[case(0.50)]
#[case(0.65)]
fn test_bio_qci_11_berry_curvature_gauge_invariant_and_detects_bifurcation(#[case] t_bif: f64) {
    let (gauge_err, detected_t, peak) = run_bio_qci_11_berry_bifurcation(t_bif, 0.05);
    assert!(gauge_err < 1e-12);
    assert!((detected_t - t_bif).abs() < 0.05);
    assert!(peak > 1.0);
}

#[test]
fn test_bio_qci_12_landauer_bures_triangle_inequality() {
    let (d_ab, d_bc, d_ac, ok) = run_bio_qci_12_landauer_bures_bound(
        [1.0, 0.2, 0.1, 0.0],
        [0.4, 0.8, 0.3, 0.1],
        [0.1, 0.2, 0.9, 0.4],
    );
    assert!(ok);
    assert!(d_ab > 0.0 && d_bc > 0.0 && d_ac > 0.0);
}

#[test]
fn test_bio_qci_13_twistor_knot_writhe_and_klein_quadric() {
    let (wr_trefoil, wr_unknot, max_klein) = run_bio_qci_13_twistor_knot_writhe(96);
    assert!(wr_trefoil.abs() > 2.5, "expected |Wr(3_1)| > 2.5, got {wr_trefoil}");
    assert!(wr_unknot.abs() < 1e-10, "expected Wr(0_1) == 0, got {wr_unknot}");
    assert!(max_klein < 1e-12);
}

#[test]
fn test_bio_qci_15_ddf_ntgs_idp_viscosity_jump() {
    let (mass_err, eta_dilute, eta_perc) = run_bio_qci_15_ddf_ntgs_idp_llps(0.15, 0.55, 0.64);
    assert!(mass_err < 1e-15);
    assert!(eta_perc > 20.0 * eta_dilute);
}

#[test]
fn test_bio_qci_16_cryptic_pocket_and_tautochrone_chaperonin() {
    let omega = 3.696e12;
    let (dpp_div, base_div, t_arr) = run_bio_qci_16_cryptic_pocket_chaperonin(omega);
    assert!(dpp_div > base_div + 1.0);
    assert!((t_arr - PI / (2.0 * omega)).abs() < 1e-24);
}
