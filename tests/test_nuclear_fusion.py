"""
Symbolic (SymPy) and 45-digit `mpmath` test suite for `Signals.NuclearFusion` and
the applied FRC fusion + 6Li/10B/11B/VA-CNT tritium breeder papers.
"""

from sustainablefactory.nuclear_fusion import (
    audit_nuclear_fusion_high_precision,
    verify_symbolic_nuclear_fusion_identities,
)


def test_symbolic_nuclear_fusion_identities():
    sym_res = verify_symbolic_nuclear_fusion_identities()
    assert len(sym_res) == 8
    assert all(sym_res.values()), f"Failed symbolic checks: {sym_res}"


def test_high_precision_nuclear_fusion_and_breeder_audit():
    rep = audit_nuclear_fusion_high_precision(dps=45)
    assert rep["weak_amp_diff"] < 1e-40
    # G_F ≈ 1.166e-5 GeV^-2
    assert abs(rep["gf_gev_m2"] - 1.16637e-5) < 5e-8
    assert len(rep["cycles"]) == 10

    by_name = {c["name"]: c for c in rep["cycles"]}
    assert abs(by_name["D-T"]["z_eff_equimolar"] - 1.0) < 1e-12
    assert abs(by_name["D-He3"]["z_eff_equimolar"] - (5.0 / 3.0)) < 1e-12
    assert abs(by_name["p-B11"]["z_eff_equimolar"] - (13.0 / 3.0)) < 1e-12
    assert by_name["p-B11"]["gamow_energy_kev"] > 15.0 * by_name["D-T"]["gamow_energy_kev"]

    # Moderation in 12C (~127.7 collisions from 14.1 MeV to 0.025 eV) vs 2H (~27.8 collisions)
    assert 125.0 < rep["c12_collisions_14_1_mev"] < 130.0
    assert 26.0 < rep["d_collisions_14_1_mev"] < 29.0

    # Causal do(n_B10 = 0 in Zone 1) eliminates parasitic poisoning and achieves TBR > 1.10
    assert rep["p_li6_unzoned"] < 0.20
    assert rep["p_li6_zoned"] > 0.9999
    assert rep["tbr_unzoned"] < 0.30
    assert rep["tbr_zoned"] > 1.14

    # Fe16N2 2.4 T bias on 15 T coil saves 29.44% of pulsed coil energy
    assert abs(rep["fe16n2_bias_savings_15t"] - 0.2944) < 1e-6
    assert abs(rep["omnikinetic_combined_efficiency"] - 0.967) < 1e-6
