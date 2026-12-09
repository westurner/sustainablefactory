"""
Symbolic (SymPy) and 45-digit `mpmath` test suite for `Signals.NuclearFusion` and
the applied FRC fusion + 6Li/10B/11B/VA-CNT tritium breeder papers.
"""

from sustainablefactory.nuclear_fusion import (
    audit_nuclear_fusion_high_precision,
    discover_and_score_fusion_loops,
    evaluate_ten_literature_check_figures,
    verify_symbolic_nuclear_fusion_identities,
)


def test_symbolic_nuclear_fusion_identities():
    sym_res = verify_symbolic_nuclear_fusion_identities()
    assert len(sym_res) == 12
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


def test_discover_and_score_fusion_loops_across_profiles():
    frc_loops = discover_and_score_fusion_loops(max_total_steps=4, profile="frc")
    aneu_loops = discover_and_score_fusion_loops(max_total_steps=4, profile="aneutronic")
    low_loops = discover_and_score_fusion_loops(max_total_steps=4, profile="low_barrier")
    assert len(frc_loops) >= 10
    assert len(frc_loops) == len(aneu_loops) == len(low_loops)
    # Key multi-step closed loops are automatically discovered:
    rc_set = {tuple(lp["reaction_counts"]) for lp in frc_loops}
    assert (("D-T", 1), ("6Li(n,a)T", 1)) in rc_set
    assert (("T-T", 1), ("6Li(n,a)T", 2)) in rc_set
    assert (("D-He3", 1), ("D-D(n)", 1)) in rc_set
    assert (("p-Li6", 1), ("He3-Li6", 1)) in rc_set
    assert (("D-He3", 1), ("p-Li6", 1)) in rc_set
    assert (("He3-He3", 1), ("p-Li6", 2)) in rc_set
    # Top aneutronic-weighted loop is Semi-Cat-D (fn = 0.113), and top strictly-aneutronic (fn = 0) loop is D-He3 + p-Li6
    assert tuple(aneu_loops[0]["reaction_counts"]) == (("D-He3", 1), ("D-D(n)", 1))
    assert aneu_loops[0]["recommended_breeder_mode"].startswith("Mode B")
    strict_zero_n = [lp for lp in aneu_loops if lp["fn_effective"] == 0.0]
    assert tuple(strict_zero_n[0]["reaction_counts"]) == (("D-He3", 1), ("p-Li6", 1))
    assert strict_zero_n[0]["recommended_breeder_mode"].startswith("Mode C")
    dt_li6 = next(lp for lp in frc_loops if tuple(lp["reaction_counts"]) == (("D-T", 1), ("6Li(n,a)T", 1)))
    assert dt_li6["recommended_breeder_mode"].startswith("Mode A")
    assert abs(dt_li6["tbr_required"] - 1.0) < 1e-12
    assert dt_li6["breeder_compatibility"] == 1.0


def test_ten_literature_check_figures_all_pass():
    cfs = evaluate_ten_literature_check_figures()
    assert len(cfs) == 10
    assert all(cf["passed"] for cf in cfs), f"Failed check figures: {[c for c in cfs if not c['passed']]}"
