"""
`SRB-3` Validation Suite:
  - `BIO-QCI-06` Dynamical CP^1/ENZ Maxwell–Bloch & weak-field superabsorption upgrade
  - `BIO-QCI-17` Photosynthetic LH2 B850 / FMO / Chlorosome superabsorption (1/N capture)
  - `BIO-QCI-18` Tryptophan mega-network UV superradiance (Babcock et al. 2024 QY boost)
  - `TSB` Selective Zel'dovich OAM mode filter (ell=1 damped, ell=4 amplified)
"""
import math

import pytest
import signals_numerical_adapter as sna


def test_bio_qci_06_enz_maxwell_bloch_rescues_low_f_beta_oligomers():
    """
    Verifies that ENZ normal-field boost (eps_i=0.1 -> 10x Rabi, 100x intensity)
    lifts pre-fibrillar f_beta=0.02 from weak coupling (C < 1) into strong coupling
    (C_ENZ > 30), while preserving CP^1 Bloch norm (< 1e-9), 2*pi SIT area, and
    Yang et al. (2021) EOD(0.85)/EOD(0.37) = 357/37.
    """
    audit = sna.bio.py_run_bio_qci_06_enz_maxwell_bloch_audit(f_beta=0.02, eps_i=0.1)
    assert audit.static_cooperativity < 1.0
    assert abs(audit.enz_rabi_boost_factor - 10.0) < 1e-12
    assert abs(audit.enz_cooperativity - 100.0 * audit.static_cooperativity) < 1e-10
    assert audit.rescued_into_strong_coupling is True
    assert audit.cp1_bloch_norm_max_err < 1e-9
    assert abs(audit.sit_2pi_pulse_area - 2.0 * math.pi) < 1e-2
    assert audit.slab_energy_rel_err < 1e-2
    assert abs(audit.superabsorption_eod_ratio - (357.0 / 37.0)) < 1e-12
    # Frequency dragging lies strictly between cavity (1625) and amide-I beta (1630)
    assert 1625.0 < audit.dragged_freq_cm1 < 1630.0


@pytest.mark.parametrize("n_chromophores", [7, 18, 64])
def test_bio_qci_17_lh2_superabsorption_1_over_n_scaling(n_chromophores: int):
    """
    Verifies exact 1/N collective capture speedup and exact Dicke equator-to-pole
    excitation capacity min(1, (N/2)/n0) (0.875 for FMO N=7, 1.0 for LH2 N=18 & N=64).
    """
    n0 = 4.0
    audit = sna.bio.py_run_bio_qci_17_lh2_superabsorption(
        n_chromophores=n_chromophores, n0_photons=n0, g_coupling=0.05
    )
    assert abs(audit.speedup_factor - float(n_chromophores)) < 1e-12
    assert audit.t0_ring < audit.t0_monomer
    expected_dicke_ceiling = min(1.0, (0.5 * n_chromophores) / n0)
    assert abs(audit.capture_fraction - expected_dicke_ceiling) < 1e-3


def test_bio_qci_18_tryptophan_fibril_uv_superradiance():
    """Verifies cooperative UV QY boost in ordered microtubule/amyloid tryptophan networks."""
    audit = sna.bio.py_run_bio_qci_18_tryptophan_fibril_superradiance(
        n_coh=16.0, gamma_r=0.15, gamma_nr=1.0
    )
    expected_mono = 0.15 / 1.15
    expected_net = (16.0 * 0.15) / (16.0 * 0.15 + 1.0)
    assert abs(audit.monomer_qy - expected_mono) < 1e-12
    assert abs(audit.network_qy - expected_net) < 1e-12
    assert audit.monomer_qy < audit.network_qy < 1.0
    assert audit.qy_enhancement_ratio > 5.0


def test_tsb_zeldovich_oam_selective_mode_filter():
    """Verifies omega/4 < Omega < omega selectively amplifies ell=4 while damping ell=1."""
    audit = sna.bio.py_run_tsb_zeldovich_oam_mode_filter(omega=1.0, omega_rot=0.5, t2=0.4)
    assert audit.selective_amplification_achieved is True
    assert abs(audit.refl_sq_ell1 - 0.8) < 1e-12
    assert abs(audit.refl_sq_ell4 - 1.4) < 1e-12
    assert abs(audit.selectivity_ratio - 1.75) < 1e-12
