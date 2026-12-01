"""
Pytest verification suite for Superradiance, Superabsorption, the Penrose Process,
Zel'dovich Amplification, Grassmannian CP^1 / ENZ Maxwell–Bloch Solitons,
Two-Horizon BEC Black-Hole Lasing, Boffetta–Osborne Zakharov–Shabat Solitons,
and Graphene Saturable Absorbers (GSA).
"""

import math

from sustainablefactory.superradiance import (
    SUPERRADIANCE_CITATIONS,
    run_pyo3_and_mpmath_superradiance_audit,
    verify_symbolic_superradiance_identities,
)


def test_symbolic_superradiance_and_zeldovich_identities():
    results = verify_symbolic_superradiance_identities()
    assert len(results) == 26
    for name, passed in results.items():
        assert passed is True, f"Symbolic superradiance identity failed: {name}"


def test_pyo3_and_mpmath_superradiance_zeldovich_maxwell_bloch_and_zs():
    out = run_pyo3_and_mpmath_superradiance_audit()
    audit = out["audit"]
    smat = out["smatrix"]
    mb = out["maxwell_bloch"]
    rev = out["superabsorption_reversal"]
    nl = out["superabsorption_dicke_nonlinear"]
    hpbh = out["shg_opa_iodine_lhat_heatpump"]

    assert "wu_2026" in SUPERRADIANCE_CITATIONS
    assert "yang_2021" in SUPERRADIANCE_CITATIONS
    assert "cromb_2020" in SUPERRADIANCE_CITATIONS
    assert "braidotti_2024" in SUPERRADIANCE_CITATIONS
    assert "kocharovsky_2017" in SUPERRADIANCE_CITATIONS

    # Penrose & Zel'dovich
    assert 0.292 < audit["penrose_max_rotational_efficiency"] < 0.293
    assert 0.207 < audit["penrose_single_split_max_efficiency"] < 0.208
    assert audit["zeldovich_superradiant_r2"] == 1.5
    assert audit["braidotti_superradiant_r_ind"] < 0.0 < audit["braidotti_subcritical_r_ind"]

    # Wu (2026) NV-diamond & Yang (2021/2023) superabsorption & GSA
    assert 27.3 < audit["wu_2026_homogeneous_wth_hz"] < 28.3
    assert abs(audit["wu_2026_cooperativity_at_wth"] - 1.0) < 1e-12
    assert abs(audit["yang_2021_eod_ratio"] - 357.0 / 37.0) < 1e-12
    assert audit["yang_2021_weak_field_oa_to_sa_ratio"] < 1.0
    assert audit["gsa_raw_sunlight_unbleached_fraction"] > 0.9999

    # 4x4 BdG S-matrix, superabsorption reversal, Grassmannian Maxwell-Bloch, and ZS
    assert smat["pseudo_unitarity_max_err"] < 1e-11
    assert smat["s_ud_sq"] > 0.0
    assert rev["min_photons"] < 1e-5
    assert nl["min_photons"] < 1e-5
    assert nl["max_excitation_conservation_err"] < 1e-10
    assert nl["max_bloch_length_err"] < 1e-10
    assert abs(mb["sit_pulse_area_rad"] - 2.0 * math.pi) < 1e-3
    assert abs(mb["sit_peak_inversion_w"] - 1.0) < 1e-4
    assert abs(mb["sit_final_inversion_w"] - (-1.0)) < 1e-4
    assert mb["bloch_norm_max_err"] < 1e-10
    assert abs(mb["bloch_sphere_qfim"] - 1.0) < 1e-15
    assert mb["spatial_mb_final_mean_inversion"] < 0.0
    assert mb["spatial_mb_energy_balance_rel_err"] < 1e-3
    assert abs(hpbh["lhat_v2_shg_opa_recovery_ratio"] - 1.0) < 1e-14
    assert hpbh["lhat_v2_raw_tb"] == 1440.0 and hpbh["lhat_v2_usable_tb"] == 960.0
    assert hpbh["iodine_shelved_retention_fraction"] > 0.85
    assert hpbh["unshelved_optical_retention_fraction"] < 0.01
    assert hpbh["anti_stokes_cop_single_emitter"] < 0.0 < hpbh["anti_stokes_cop_superradiant_n20"]
    assert abs(hpbh["practical_heating_cop_273_333"] - 3.0525) < 1e-12
    assert hpbh["practical_heating_cop_273_333"] < hpbh["carnot_heating_cop_273_333"]
    assert len(out["zs_roots"]) == 2
