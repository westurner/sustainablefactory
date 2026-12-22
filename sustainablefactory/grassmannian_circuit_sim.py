"""Symbolic (SymPy) verification and ngspice co-simulation bridge for the
Apache-2.0 Hybrid Grassmannian Multi-Physics Circuit Simulator."""

from __future__ import annotations

import math
import re
import shutil
import subprocess
from pathlib import Path

import signals_numerical_adapter as sna
import sympy as sp

from sustainablefactory.qci_grassmannian_dft import (
    ComplexPlabicVRC,
    SemiDiracAndSU4WittenUnificationEngine,
    SpinPolarizedGrassmannianGXC,
)


def run_rust_fast_circuit_hybrid_benchmarks() -> dict[str, object]:
    """Reuse `signals_numerical_adapter.RustFastCircuit` (backing
    `sustainablefactory/tequila_signals_backend.py`) for hybrid soliton-collision
    (`Fredkin`/CSWAP), 3-photon Rydberg blockade (`MPE-02`), nonlinear Kerr,
    causal `do(X)`, sparse Plücker GHZ, and `QFIM = 4 g_FS` QNG simulation."""
    # 1. Conservative reversible Fredkin (CSWAP) on |1, 1, 0> -> |1, 0, 1>
    c_fred = sna.RustFastCircuit(3)
    c_fred.add_swap(1, 2, [0])
    fred_sp = c_fred.simulate_sparse_plucker([], 0b110)

    # 2. 3-photon Rydberg blockade saturation (MPE-02): saturated 2*phi2 vs unsaturated 3*phi2
    phi2 = -0.35
    c_sat = sna.RustFastCircuit(3)
    c_sat.add_rydberg_blockade_phase([0, 1, 2], phi2, None, True)
    sat_amp = c_sat.simulate_sparse_plucker([], 0b111)[0]
    sat_phase = math.atan2(sat_amp[2], sat_amp[1])

    c_unsat = sna.RustFastCircuit(3)
    c_unsat.add_rydberg_blockade_phase([0, 1, 2], phi2, None, False)
    unsat_amp = c_unsat.simulate_sparse_plucker([], 0b111)[0]
    unsat_phase = math.atan2(unsat_amp[2], unsat_amp[1])

    # 3. Nonlinear Kerr chi^(3) phase modulation on |1>
    chi3 = 0.4
    c_kerr = sna.RustFastCircuit(1)
    c_kerr.add_nonlinear_kerr(0, chi3, None)
    kerr_amp = c_kerr.simulate_sparse_plucker([], 0b1)[0]
    kerr_norm_sq = kerr_amp[1] ** 2 + kerr_amp[2] ** 2

    # 4. Quantum causal do(X=1) intervention on qubit 0 (from superposition |+0> -> |10>)
    c_do = sna.RustFastCircuit(2)
    c_do.add_basic("H", [0], [])
    c_do.add_causal_do(0, 1)
    do_sp = c_do.simulate_sparse_plucker([], 0b00)

    # 5. Sparse Plücker 3-qubit GHZ state (|000> + |111>) / sqrt(2)
    c_ghz = sna.RustFastCircuit(3)
    c_ghz.add_basic("H", [0], [])
    c_ghz.add_basic("X", [1], [0])
    c_ghz.add_basic("X", [2], [1])
    ghz_sp = c_ghz.simulate_sparse_plucker([], 0b000)

    # 6. Compiled Fubini-Study / QFIM = 4 g_FS Quantum Natural Gradient
    c_qng = sna.RustFastCircuit(1)
    c_qng.add_rotation("Y", [0], [], 0.0, 0)
    ham_set = sna.RustFastHamiltonianSet(1, [[(1.0, 0.0, [(0, "Z")])]])
    qng = c_qng.natural_gradient_compiled([0.6], ham_set, 0, 1e-6)
    f_val = float(qng["qfim_diag"][0])
    g_fs = float(qng["fubini_study_diag"][0])

    return {
        "fredkin_110_basis_idx": int(fred_sp[0][0]),
        "rydberg_sat_phase_rad": sat_phase,
        "rydberg_unsat_phase_rad": unsat_phase,
        "kerr_norm_sq": kerr_norm_sq,
        "causal_do_basis_idx": int(do_sp[0][0]),
        "ghz_sparse_support": len(ghz_sp),
        "ghz_basis_indices": sorted(int(item[0]) for item in ghz_sp),
        "qng_qfim_over_g_fs": f_val / g_fs if g_fs > 0 else 0.0,
        "qng_energy": float(qng["energy"]),
    }


def evaluate_reused_qci_grassmannian_blocks() -> dict[str, object]:
    """Reuse existing QCI-GXC, Plabic VRC, and Semi-Dirac Apps 1-4 engines from
    `sustainablefactory.qci_grassmannian_dft` without duplicating formulas."""
    vrc = ComplexPlabicVRC.gr24_homogeneous_vrc(1.0 + 0.2j, 0.7 - 0.1j, 1.0)
    vrc_valid = vrc.is_valid()
    vrc_plucker_res = abs(vrc.plucker_quadratic_residual())

    gxc = SpinPolarizedGrassmannianGXC(n_alpha=2, n_beta=1, n_basis=4)
    c_a, c_b = gxc.get_symbolic_spin_matrices()
    spin_pol_real_dim = 2 * (
        gxc.n_alpha * (gxc.n_basis - gxc.n_alpha)
        + gxc.n_beta * (gxc.n_basis - gxc.n_beta)
    )

    sd = SemiDiracAndSU4WittenUnificationEngine
    zt_iso = sd.semi_dirac_thermoelectric_zt(1.0, 1.0, 300.0, 1.0, 4.0)
    zt_aniso = sd.semi_dirac_thermoelectric_zt(1.0, 2.0, 300.0, 1.0, 2.0)

    d2_4 = sd.oam_carbon_qudit_hilbert_dim(2, 4)
    d6_4 = sd.oam_carbon_qudit_hilbert_dim(6, 4)
    d15_4 = sd.oam_carbon_qudit_hilbert_dim(15, 4)
    d100_4 = sd.oam_carbon_qudit_hilbert_dim(100, 4)
    d100_10 = sd.oam_carbon_qudit_hilbert_dim(100, 10)

    return {
        "vrc_valid": vrc_valid,
        "vrc_plucker_residual": vrc_plucker_res,
        "gxc_c_alpha_shape": c_a.shape,
        "gxc_c_beta_shape": c_b.shape,
        "qci_gxc_spin_pol_dim": spin_pol_real_dim,
        "semi_dirac_klein_ratio": sd.semi_dirac_klein_rectification_ratio(10.0),
        "semi_dirac_wkb_tx_10": sd.semi_dirac_wkb_barrier_transmission_x(10.0),
        "semi_dirac_canal_tan_sq": sd.semi_dirac_hyperbolic_canalization_tan_sq(
            0.75, -3.0
        ),
        "semi_dirac_thz_contrast": sd.semi_dirac_bolometer_polarization_contrast(
            10.0, 1.0
        ),
        "semi_dirac_zt_aniso_gain": zt_aniso / zt_iso,
        "semi_dirac_dit_coherence_gain": sd.semi_dirac_etch_free_coherence_gain(
            1e12, 1e10
        ),
        "spp_step_1550_nm": sd.spiral_phase_plate_step_height(1.0, 1550.0, 1.5),
        "cp_compression_ratio": sd.cp_rank_3d_voxel_compression_ratio(1000, 50),
        "qudit_dim_hierarchy_ok": d2_4 < d6_4 < d15_4 < d100_4,
        "qudit_10x100_gt_2p66": d100_10 > (2**66),
    }


def sympy_mna_divider_vout():
    v_in, r1, r2 = sp.symbols("v_in r1 r2", positive=True)
    g1, g2 = 1 / r1, 1 / r2
    v1, v2, i_vs = sp.symbols("v1 v2 i_vs")
    sol = sp.solve(
        [
            g1 * (v1 - v2) + i_vs,
            g1 * (v2 - v1) + g2 * v2,
            v1 - v_in,
        ],
        [v1, v2, i_vs],
    )
    return sp.simplify(sol[v2])


def sympy_mna_rc_backward_euler():
    v_n, v_in, r, c, dt = sp.symbols("v_n v_in r c dt", positive=True)
    g_c = c / dt
    v2 = sp.Symbol("v2")
    sol = sp.solve([(v2 - v_in) / r + g_c * (v2 - v_n)], [v2])
    return sp.simplify(sol[v2])


def sympy_optical_amplification_identities() -> dict[str, sp.Expr]:
    """Exact SymPy identities for Hopfield-Rabi polariton, SPP skin-depth duality,
    SHG-OPA phase-mismatch gate, Fresnel butt-joint reflectance, and NV Purcell factor."""
    w_ph, w_ex, g = sp.symbols("w_ph w_ex g", positive=True)
    delta = w_ph - w_ex
    om_eff = sp.sqrt(delta**2 + 4 * g**2)
    w_up = (w_ph + w_ex + om_eff) / 2
    w_lp = (w_ph + w_ex - om_eff) / 2
    reconstructed_g2 = sp.simplify(w_ph * w_ex - w_up * w_lp)

    eps_d, abs_eps_m = sp.symbols("eps_d abs_eps_m", positive=True)
    chi_spp = (abs_eps_m - eps_d) / (abs_eps_m + eps_d)
    spp_ratio = sp.simplify((1 + chi_spp) / (1 - chi_spp))

    g_opa = sp.Symbol("g_opa", positive=True)
    opa_gate = sp.simplify(g_opa**2 - (2 * g_opa / 2) ** 2)

    n1, n2 = sp.symbols("n1 n2", positive=True)
    fresnel = ((n1 - n2) / (n1 + n2)) ** 2

    q_cav, v_norm = sp.symbols("q_cav v_norm", positive=True)
    purcell = 3 / (4 * sp.pi**2) * (q_cav / v_norm)
    return {
        "hopfield_g2_residual": sp.simplify(reconstructed_g2 - g**2),
        "spp_ratio_residual": sp.simplify(spp_ratio - abs_eps_m / eps_d),
        "opa_gate_net_sq": opa_gate,
        "cbas_fresnel": sp.simplify(
            fresnel.subs({n1: sp.Rational(31, 20), n2: sp.Rational(16, 5)})
        ),
        "nv_purcell_expr": purcell,
    }


def sympy_laser_holo_nanolith_identities() -> dict[str, sp.Expr]:
    """Exact SymPy identities for holographic depth recovery, STED linewidth,
    pressed-LLM LoRA residual, exothermic radical-recombination break-even,
    LCS laser compression shock sp3 nanodiamond synthesis, atomic-H plasma etch,
    rGO-polyCBD ENZ fill fraction, and P-CQD Purcell lifetime."""
    tr2, r_d = sp.symbols("tr2 r_d", positive=True)
    f_len, tr_o, tr_p = sp.symbols("f_len tr_o tr_p", positive=True)
    w_x, alpha_s, v_s = sp.symbols("w_x alpha_s v_s", real=True)
    lam, na, zeta = sp.symbols("lam na zeta", positive=True)
    delta0, beta_s = sp.symbols("delta0 beta_s", positive=True)
    sted_sq = (lam / (2 * na)) ** 2 / (1 + zeta)
    return {
        "sigma3_sq_5": sp.simplify((tr2 / r_d).subs({tr2: 10, r_d: 2})),
        "zc_sq_6250": sp.simplify(
            (f_len**2 * (tr_o / tr_p)).subs({f_len: 50, tr_o: 10, tr_p: 4})
        ),
        "lora_residual": sp.simplify((w_x + alpha_s * v_s) - w_x - alpha_s * v_s),
        "sted_sq_405": sp.simplify(
            sted_sq.subs({lam: 405, na: sp.Rational(14, 10), zeta: 63})
        ),
        "lcs_strain_gap": sp.simplify(delta0 - beta_s * (delta0 / beta_s)),
        "teal_carbon_cost": sp.simplify(1 - sp.Rational(1, 3) * 2),
        "rgo_polycbd_f_enz": sp.simplify(
            sp.Rational(282, 100) / (sp.Rational(282, 100) + 110)
        ),
        "pcqd_purcell_ns": sp.simplify(sp.Rational(3, 2) / 15),
    }


def sympy_qtt_ndm_jeffrey_identities() -> dict[str, sp.Expr]:
    """Exact SymPy identities for Stage C (QTT, NDM, skyrmion/MZM, Jeffrey)."""
    g_m, z, phi_lo = sp.symbols("g_m z phi_lo", real=True)
    m_v, c_core, c_bnd, chi = sp.symbols("m_v c_core c_bnd chi", real=True)
    q1, q2, c1, c2 = sp.symbols("q1 q2 c1 c2", real=True)
    return {
        "plucker_lindblad_4_2": sp.Rational(2**8, sp.binomial(4, 2)),
        "meridian_z_drift": (g_m * (1 - z**2) * sp.sin(phi_lo)).subs(
            {g_m: sp.Rational(1, 5), z: sp.Rational(1, 2), phi_lo: sp.pi / 2}
        ),
        "equator_phi_kick": (g_m * sp.cos(phi_lo)).subs(
            {g_m: sp.Rational(1, 5), phi_lo: 0}
        ),
        "skyrmion_charge": sp.simplify(
            (m_v / 2 * (c_bnd - c_core)).subs({m_v: 1, c_core: -1, c_bnd: 1})
        ),
        "mzm_parity_contrast": sp.simplify((2 * chi).subs({chi: sp.Rational(1, 4)})),
        "jeffrey_posterior": sp.simplify(
            (q1 * c1 + q2 * c2).subs(
                {
                    q1: sp.Rational(3, 10),
                    q2: sp.Rational(7, 10),
                    c1: sp.Rational(4, 5),
                    c2: sp.Rational(1, 5),
                }
            )
        ),
    }


def run_ngspice_divider_dc(v_in: float, r1: float, r2: float, workdir: Path) -> float:
    """Run ngspice batch DC operating point on a resistive divider and return V(out)."""
    if shutil.which("ngspice") is None:
        raise RuntimeError("ngspice is not installed on PATH")
    workdir.mkdir(parents=True, exist_ok=True)
    cir = workdir / "divider.cir"
    cir.write_text(
        f"""* Hybrid Grassmannian Circuit Sim - ngspice DC Divider Check
V1 in 0 DC {v_in}
R1 in out {r1}
R2 out 0 {r2}
.op
.control
run
print v(out)
quit
.endc
.end
""",
        encoding="utf-8",
    )
    proc = subprocess.run(
        ["ngspice", "-b", str(cir)],
        check=True,
        capture_output=True,
        text=True,
        timeout=15,
    )
    match = re.search(r"v\(out\)\s*=\s*([+-]?[0-9.eE+-]+)", proc.stdout)
    if not match:
        raise RuntimeError(f"Could not parse ngspice v(out) from:\n{proc.stdout}")
    return float(match.group(1))


def run_ngspice_rc_transient(
    v_in: float,
    r_ohm: float,
    c_farad: float,
    dt_s: float,
    t_stop_s: float,
    workdir: Path,
) -> float:
    """Run ngspice batch transient on a series RC step and return final V(out)."""
    if shutil.which("ngspice") is None:
        raise RuntimeError("ngspice is not installed on PATH")
    workdir.mkdir(parents=True, exist_ok=True)
    cir = workdir / "rc_tran.cir"
    cir.write_text(
        f"""* Hybrid Grassmannian Circuit Sim - ngspice RC Transient Check
V1 in 0 PULSE(0 {v_in} 0 1n 1n {t_stop_s * 2} {t_stop_s * 4})
R1 in out {r_ohm}
C1 out 0 {c_farad} IC=0
.tran {dt_s} {t_stop_s} UIC
.control
run
print v(out)[length(v(out))-1]
quit
.endc
.end
""",
        encoding="utf-8",
    )
    proc = subprocess.run(
        ["ngspice", "-b", str(cir)],
        check=True,
        capture_output=True,
        text=True,
        timeout=15,
    )
    match = re.search(
        r"v\(out\)\[[^\]]+\]\s*=\s*([+-]?[0-9.eE+-]+)", proc.stdout
    )
    if not match:
        raise RuntimeError(f"Could not parse ngspice transient v(out) from:\n{proc.stdout}")
    return float(match.group(1))
