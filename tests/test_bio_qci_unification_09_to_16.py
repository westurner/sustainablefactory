"""Pytest suite for Unification BIO-QCI-09..13, 15, 16 via signals_numerical_adapter.bio."""

import math

import pytest
import signals_numerical_adapter as sna


def test_bio_qci_09_ggkba_chromatin():
    diff0, stiefel0, _ = sna.bio.py_run_bio_qci_09_ggkba_chromatin(200, 0.0, 0.02)
    assert diff0 < 1e-12 and stiefel0 < 1e-12
    diff1, stiefel1, _ = sna.bio.py_run_bio_qci_09_ggkba_chromatin(200, 0.5, 0.02)
    assert diff1 > 1e-3 and stiefel1 < 1e-12


def test_bio_qci_10_slavnov_dpp_perturb_seq():
    dpp_div, base_div, halt_round = sna.bio.py_run_bio_qci_10_slavnov_dpp_perturb_seq(4)
    assert dpp_div > base_div + 1.0
    assert halt_round == 4


@pytest.mark.parametrize("t_bif", [0.35, 0.50, 0.65])
def test_bio_qci_11_berry_bifurcation(t_bif):
    gauge_err, detected_t, peak = sna.bio.py_run_bio_qci_11_berry_bifurcation(t_bif, 0.05)
    assert gauge_err < 1e-12
    assert abs(detected_t - t_bif) < 0.05
    assert peak > 1.0


def test_bio_qci_12_landauer_bures_bound():
    d_ab, d_bc, d_ac, ok = sna.bio.py_run_bio_qci_12_landauer_bures_bound(
        [1.0, 0.2, 0.1, 0.0], [0.4, 0.8, 0.3, 0.1], [0.1, 0.2, 0.9, 0.4]
    )
    assert ok is True and d_ac <= d_ab + d_bc + 1e-12


def test_bio_qci_13_twistor_knot_writhe():
    wr_trefoil, wr_unknot, max_klein = sna.bio.py_run_bio_qci_13_twistor_knot_writhe(96)
    assert abs(wr_trefoil) > 2.5
    assert abs(wr_unknot) < 1e-10
    assert max_klein < 1e-12


def test_bio_qci_15_ddf_ntgs_idp_llps():
    mass_err, eta_dilute, eta_perc = sna.bio.py_run_bio_qci_15_ddf_ntgs_idp_llps(0.15, 0.55, 0.64)
    assert mass_err < 1e-15
    assert eta_perc > 20.0 * eta_dilute


def test_bio_qci_16_cryptic_pocket_chaperonin():
    omega = 3.696e12
    dpp_div, base_div, t_arr = sna.bio.py_run_bio_qci_16_cryptic_pocket_chaperonin(omega)
    assert dpp_div > base_div + 1.0
    assert abs(t_arr - math.pi / (2.0 * omega)) < 1e-24
