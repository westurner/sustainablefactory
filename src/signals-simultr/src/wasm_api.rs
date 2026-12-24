use wasm_bindgen::prelude::*;

use crate::catalog::simulator_catalog;
use crate::engine::{optical_bands_dto, run_unified_audit};
use signals_numerical_adapter::grassmannian_circuit_sim::{
    MnaElement, mna_solve_dc, mna_solve_spiking_rtd_sa_node,
};
use signals_numerical_adapter::lhat::{
    all_optical_lif_step, fredkin_map, lhat_bitmap_ternary_effective_capacity_tb,
    lhat_compensated_readout_gain, qci_ncm_neuromorphic_seq_energy_ratio, soliton_full_adder,
    spiking_brain_active_fraction, supercontinuum_wdm_channels,
};
use signals_numerical_adapter::navier_stokes::{
    CompressibleNskDualSchubertSolver1D, IncompressibleDualSchubertSolver2D,
    evaluate_bogoliubov_korteweg_stokes_and_rh, evaluate_clebsch_spinor_vorticity,
    evaluate_taylor_green_2d,
};
use signals_numerical_adapter::sato_grassmannian::{
    PlabicGrKNSolver, evaluate_akns_solitons, evaluate_ba_lax_pair,
};
use signals_numerical_adapter::phase_retrieval::run_oam_and_noisy_osid_audit;
use signals_numerical_adapter::soliton_bus_arch::{SolitonBusParams, simulate_soliton_bus};
use signals_numerical_adapter::tangential_swirl::SwirlMode;
use signals_numerical_adapter::grassmannian_circuit_sim_ext::{
    run_circuit_sim_phase23_audit, solve_spice_dc_netlist,
};
use signals_numerical_adapter::stratton_chu_fdtd::{
    run_e_rel_zero_ladder, run_stratton_chu_extensions_audit, run_stratton_chu_fdtd_audit,
};
use signals_numerical_adapter::turner_model_18::{
    Model18Branch, admissible_swirl, run_turner_model_18_audit,
};
use signals_numerical_adapter::turner_model_19::run_turner_model_19_audit;

#[wasm_bindgen]
pub fn simultr_mna_divider_dc(v_in: f64, r1: f64, r2: f64) -> f64 {
    mna_solve_dc(
        2,
        &[
            MnaElement::VoltageSource {
                n_pos: 1,
                n_neg: 0,
                v_volt: v_in,
            },
            MnaElement::Resistor {
                n1: 1,
                n2: 2,
                r_ohm: r1,
            },
            MnaElement::Resistor {
                n1: 2,
                n2: 0,
                r_ohm: r2,
            },
        ],
    )
    .map(|sol| sol[1])
    .unwrap_or(f64::NAN)
}

#[wasm_bindgen]
pub fn simultr_mna_rtd_sa_node_json(
    v_supply: f64,
    r_series: f64,
    g_pos: f64,
    g_ndr: f64,
    g_load: f64,
    alpha_ns: f64,
    q0: f64,
    i_pulse: f64,
    i_sat: f64,
) -> String {
    match mna_solve_spiking_rtd_sa_node(
        v_supply, r_series, g_pos, g_ndr, g_load, alpha_ns, q0, i_pulse, i_sat,
    ) {
        Ok((v_node2, g_rtd_eff, t_sa)) => serde_json::json!({
            "v_node2": v_node2,
            "g_rtd_eff": g_rtd_eff,
            "t_sa": t_sa,
        })
        .to_string(),
        Err(e) => serde_json::json!({ "error": e }).to_string(),
    }
}

#[wasm_bindgen]
pub fn simultr_catalog_json() -> String {
    serde_json::to_string(&simulator_catalog()).unwrap_or_else(|_| "[]".to_string())
}

#[wasm_bindgen]
pub fn simultr_optical_bands_json() -> String {
    serde_json::to_string(&optical_bands_dto()).unwrap_or_else(|_| "[]".to_string())
}

#[wasm_bindgen]
pub fn simultr_integrated_audit_json() -> String {
    match run_unified_audit() {
        Ok(rep) => serde_json::to_string(&rep).unwrap_or_else(|_| "{}".to_string()),
        Err(e) => serde_json::json!({ "error": e }).to_string(),
    }
}

#[wasm_bindgen]
pub fn simultr_turner_model_18_audit_json() -> String {
    let a = run_turner_model_18_audit();
    serde_json::json!({
        "m18a_exp_form_factor_origin": a.m18a_exp_form_factor_origin,
        "m18a_uv_cubic_peak_gamma1": a.m18a_uv_cubic_peak_gamma1,
        "m18a_uv_cubic_bound_gamma1": a.m18a_uv_cubic_bound_gamma1,
        "m18a_effective_weight_sample": a.m18a_effective_weight_sample,
        "m18a_berry_gyro_work_dot": a.m18a_berry_gyro_work_dot,
        "m18a_gpb_lt_mas_yr": a.m18a_gpb_lt_mas_yr,
        "m18a_gpb_rel_err_vs_gr": a.m18a_gpb_rel_err_vs_gr,
        "m18a_donoghue_slope": a.m18a_donoghue_slope,
        "m18b_splitting_over_c0_sq": a.m18b_splitting_over_c0_sq,
        "m18b_ppn_alpha1_bound": a.m18b_ppn_alpha1_bound,
        "m18b_ppn_alpha2_bound": a.m18b_ppn_alpha2_bound,
        "m18b_eta1_parity_zero": a.m18b_eta1_parity_zero,
        "m18b_custodial_vortex_ratio": a.m18b_custodial_vortex_ratio,
        "m18b_kahler_cushion_node": a.m18b_kahler_cushion_node,
        "m18b_dual_schubert_torque_sum": a.m18b_dual_schubert_torque_sum,
        "m18b_he4_kappa_m2_s": a.m18b_he4_kappa_m2_s,
        "m18b_pr_lifetime_1au_yr": a.m18b_pr_lifetime_1au_yr,
        "m18b_drori_kerr_rel_err": a.m18b_drori_kerr_rel_err,
        "m18b_drori_mcguire_rel_err": a.m18b_drori_mcguire_rel_err,
        "m18b_drori_te_lambda_boost": a.m18b_drori_te_lambda_boost,
        "m18a_allows_plucker_vortex": a.m18a_allows_plucker_vortex,
        "m18b_allows_plucker_vortex": a.m18b_allows_plucker_vortex,
    })
    .to_string()
}

#[wasm_bindgen]
pub fn simultr_admissible_swirl(branch: &str, mode: &str) -> bool {
    if mode == "off" {
        return true;
    }
    let b = match branch {
        "model18a" | "turner-18a" => Model18Branch::Model18a,
        "model18b" | "turner-18b" => Model18Branch::Model18b,
        _ => return false,
    };
    let m = match mode {
        "berry-gyro" => SwirlMode::BerryGyro,
        "plucker-vortex" => SwirlMode::PluckerVortex,
        "dual-schubert-torque" => SwirlMode::DualSchubertTorque,
        _ => return false,
    };
    admissible_swirl(b, m)
}

#[wasm_bindgen]
pub fn simultr_geometric_swirl_modes_json() -> String {
    serde_json::json!({
        "branches": ["model18a", "model18b"],
        "modes": ["off", "berry-gyro", "plucker-vortex", "dual-schubert-torque"],
        "defaults": {
            "geometric_swirl_mode": "off",
            "geometric_swirl_scale": 0.0,
            "plucker_vortex_core_radius": 0.4,
            "turner_model_18_branch": "model18a"
        }
    })
    .to_string()
}

// ── Phase B: Signals.NavierStokes (Bateman-IF4 + Compressible NSK) ──────────

#[wasm_bindgen]
pub fn simultr_ns_incompressible_step_bateman_if4_json(
    n: usize,
    u0: f64,
    nu: f64,
    k_mode: f64,
    dt: f64,
    steps: usize,
) -> String {
    let mut solver = match IncompressibleDualSchubertSolver2D::from_taylor_green_rust(n, u0, nu, k_mode) {
        Ok(s) => s,
        Err(e) => return serde_json::json!({ "error": e }).to_string(),
    };
    match solver.step_bateman_if4_rust(dt, steps) {
        Ok(snap) => {
            let l2_err = solver.taylor_green_l2_error_rust(u0, k_mode);
            serde_json::json!({
                "backend": "signals-simultr-wasm",
                "solver": "IncompressibleDualSchubertSolver2D::step_bateman_if4",
                "time": snap.time,
                "kinetic_energy": snap.kinetic_energy,
                "enstrophy": snap.enstrophy,
                "max_divergence": snap.max_divergence,
                "ch1_hydro_energy": snap.ch1_hydro_energy,
                "ch2_osmotic_energy": snap.ch2_osmotic_energy,
                "taylor_green_l2_err": l2_err,
            })
            .to_string()
        }
        Err(e) => serde_json::json!({ "error": e }).to_string(),
    }
}

#[wasm_bindgen]
pub fn simultr_ns_compressible_nsk_step_json(
    n: usize,
    cs: f64,
    kappa_k: f64,
    nu_bd: f64,
    zeta: f64,
    dt: f64,
    steps: usize,
) -> String {
    let mut solver = match CompressibleNskDualSchubertSolver1D::from_acoustic_wave_rust(
        n,
        2.0 * std::f64::consts::PI,
        1.0,
        0.05,
        cs,
        0.0,
        nu_bd,
        zeta,
        kappa_k,
    ) {
        Ok(s) => s,
        Err(e) => return serde_json::json!({ "error": e }).to_string(),
    };
    let mut last = None;
    for _ in 0..steps.max(1) {
        match solver.step_central_rk2_rust(dt, 1) {
            Ok(snap) => last = Some(snap),
            Err(e) => return serde_json::json!({ "error": e }).to_string(),
        }
    }
    let snap = last.unwrap();
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "solver": "CompressibleNskDualSchubertSolver1D::step_central_rk2",
        "time": snap.time,
        "total_mass": snap.total_mass,
        "total_momentum": snap.total_momentum,
        "min_density": snap.min_density,
        "ch1_hydro_energy": snap.ch1_hydro_energy,
        "ch2_osmotic_fisher_energy": snap.ch2_osmotic_fisher_energy,
        "bd_dual_schubert_energy": snap.bd_dual_schubert_energy,
        "bd_identity_residual": snap.bd_identity_residual,
        "acoustic_capillary_energy": snap.acoustic_capillary_energy,
    })
    .to_string()
}

#[wasm_bindgen]
pub fn simultr_ns_dual_schubert_audit_json() -> String {
    let tg = evaluate_taylor_green_2d(1.0, 1.0, 0.05, 1.0, 0.3, 0.4, 0.5).ok();
    let clebsch = evaluate_clebsch_spinor_vorticity(1.0, 1.0, 1.1, 0.7, -0.3, 0.4, 0.8, -0.5, 0.6).ok();
    let bks = evaluate_bogoliubov_korteweg_stokes_and_rh(
        1.0, 1.0, 1.0, 1.0, 0.05, 0.02, 1.0, 1.0, 1.5, 1.0, 0.0, 1.2, 0.8, 0.9, 0.4,
    )
    .ok();
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "taylor_green_ok": tg.is_some(),
        "clebsch_ok": clebsch.is_some(),
        "bogoliubov_korteweg_stokes_ok": bks.is_some(),
        "pending_boundary": "DualSchubertNavierStokesPendingBoundary",
    })
    .to_string()
}

// ── Phase C: Zero-Alloc WASM Batch N-Body Orbit Stepper ─────────────────────

#[derive(serde::Deserialize, serde::Serialize)]
struct WasmBody {
    mass: f64,
    position: [f64; 3],
    velocity: [f64; 3],
}

#[wasm_bindgen]
pub fn simultr_orbit_batch_step_json(
    bodies_json: &str,
    mode: &str,
    dt: f64,
    steps: usize,
    gm_scale: f64,
    alpha_qg: f64,
    kappa_ir: f64,
) -> String {
    let mut bodies: Vec<WasmBody> = match serde_json::from_str(bodies_json) {
        Ok(b) => b,
        Err(e) => return serde_json::json!({ "error": e.to_string() }).to_string(),
    };
    let n = bodies.len();
    if n == 0 || steps == 0 || !dt.is_finite() || dt == 0.0 {
        return serde_json::json!({ "bodies": bodies, "steps": 0, "backend": "signals-simultr-wasm" }).to_string();
    }
    let donoghue = 41.0 / (10.0 * std::f64::consts::PI);
    let transfer = if mode.starts_with("turner-17") || mode.starts_with("turner-18") {
        let a = alpha_qg.max(0.0);
        let k_ir = kappa_ir.max(0.0);
        // Exact eq-p1-g17-full IR screening: (1 + kappa_IR) * exp(-kappa_IR)
        ((1.0 + donoghue * a) / (1.0 + a * a)) * (1.0 + k_ir) * (-k_ir).exp()
    } else {
        1.0
    };
    let compute_acc = |bs: &[WasmBody], out: &mut [[f64; 3]]| {
        for a in out.iter_mut() {
            *a = [0.0, 0.0, 0.0];
        }
        for i in 0..bs.len() {
            for j in (i + 1)..bs.len() {
                let dx = bs[j].position[0] - bs[i].position[0];
                let dy = bs[j].position[1] - bs[i].position[1];
                let dz = bs[j].position[2] - bs[i].position[2];
                let r2 = (dx * dx + dy * dy + dz * dz + 1e-18).max(1e-18);
                let inv_r3 = (1.0 / r2.sqrt()) / r2;
                let s = gm_scale * transfer * inv_r3;
                let ai = s * bs[j].mass;
                let aj = s * bs[i].mass;
                out[i][0] += ai * dx;
                out[i][1] += ai * dy;
                out[i][2] += ai * dz;
                out[j][0] -= aj * dx;
                out[j][1] -= aj * dy;
                out[j][2] -= aj * dz;
            }
        }
    };
    let mut acc = vec![[0.0_f64; 3]; n];
    let mut next_acc = vec![[0.0_f64; 3]; n];
    compute_acc(&bodies, &mut acc);
    for _ in 0..steps {
        for i in 0..n {
            for k in 0..3 {
                bodies[i].velocity[k] += 0.5 * acc[i][k] * dt;
                bodies[i].position[k] += bodies[i].velocity[k] * dt;
            }
        }
        compute_acc(&bodies, &mut next_acc);
        for i in 0..n {
            for k in 0..3 {
                bodies[i].velocity[k] += 0.5 * next_acc[i][k] * dt;
            }
        }
        std::mem::swap(&mut acc, &mut next_acc);
    }
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "mode": mode,
        "transfer_factor": transfer,
        "steps": steps,
        "bodies": bodies,
    })
    .to_string()
}

// ── Phase E: Signals.SatoGrassmannian & Signals.SolitonBus ──────────────────

#[wasm_bindgen]
pub fn simultr_sato_plabic_kn_kp2_json(x: f64, y: f64, t: f64) -> String {
    let kp2_solver = match PlabicGrKNSolver::from_totally_positive_vandermonde_rust(
        vec![-1.2, -0.5, 0.4, 1.1, 1.8],
        vec![-0.4, 0.6],
    ) {
        Ok(s) => s,
        Err(e) => return serde_json::json!({ "error": e }).to_string(),
    };
    let kdv_solver = match PlabicGrKNSolver::from_kdv_n_soliton_rust(vec![0.6, 1.1, 1.6], vec![0.0, 0.5, -0.4]) {
        Ok(s) => s,
        Err(e) => return serde_json::json!({ "error": e }).to_string(),
    };
    let kp = kp2_solver.eval_jet_rust(x, y, t);
    let kdv = kdv_solver.eval_jet_rust(x, 0.0, t);
    let lax = evaluate_ba_lax_pair(0.8, 0.3, 0.1, x, y, t);
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "kp2_gr25": {
            "u": kp.u,
            "u_x": kp.u_x,
            "u_y": kp.u_y,
            "u_t": kp.u_t,
            "log_tau": kp.log_tau,
            "kp2_residual": kp.kp2_residual,
        },
        "kdv_3soliton": {
            "u": kdv.u,
            "log_tau": kdv.log_tau,
            "kp2_residual": kdv.kp2_residual,
        },
        "lax_pair": {
            "b2_residual_abs": lax.b2_residual_abs,
            "b3_residual_abs": lax.b3_residual_abs,
        },
        "pending_boundary": "SatoRiemannSpectralPendingBoundary",
    })
    .to_string()
}

#[wasm_bindgen]
pub fn simultr_sato_akns_solitons_json(amp: f64, x: f64, t: f64) -> String {
    let a = evaluate_akns_solitons(amp, x, t);
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "amp": amp,
        "bright_abs": a.bright_abs,
        "bright_nls_residual_abs": a.bright_nls_residual_abs,
        "dark_abs": a.dark_abs,
        "dark_gpe_residual_abs": a.dark_gpe_residual_abs,
    })
    .to_string()
}

#[wasm_bindgen]
pub fn simultr_lhat_soliton_bus_audit_json() -> String {
    let (v_next, fired) = all_optical_lif_step(0.6, 0.85, 0.3, 1.0);
    let fredkin_ok = fredkin_map(true, true, false) == (true, false, true);
    let adder_ok = soliton_full_adder(true, true, true) == (true, true);
    let wdm_ch = supercontinuum_wdm_channels(30.0, 50.0);
    let active_frac = spiking_brain_active_fraction(0.6915);
    let seq_ratio = qci_ncm_neuromorphic_seq_energy_ratio(8.0, 128.0, 0.8);
    let v3_cap = lhat_bitmap_ternary_effective_capacity_tb(1920.0, 10.0, 0.6915, 1.0, 1.6);
    let v4_net_gain = lhat_compensated_readout_gain(240.0, 30.0, 16.0, 4.0);
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "fredkin_swap_ok": fredkin_ok,
        "soliton_full_adder_111_ok": adder_ok,
        "all_optical_lif_v_next": v_next,
        "all_optical_lif_fired": fired,
        "wdm_channels": wdm_ch,
        "spiking_brain_active_fraction": active_frac,
        "seq_energy_ratio": seq_ratio,
        "lhat_v3_bitmap_capacity_tb": v3_cap,
        "lhat_v4_net_readout_gain": v4_net_gain,
        "pending_boundaries": [
            "LhatV3V4SpikingSolitonPendingBoundary",
            "LhatV5ClassicalSolitonPendingBoundary"
        ],
    })
    .to_string()
}

/// Export the full Klein-Quadric Vector `Stratton-Chu` / Symplectic-Bateman `FDTD`
/// audit together with the five completed extensions (Kottler rim, Franz potentials,
/// square-patch self-term, 2x2 CN-Bateman Drude/ENZ ADE, and single-helicity `F_+`).
#[wasm_bindgen]
pub fn simultr_stratton_chu_fdtd_audit_json() -> String {
    let a = run_stratton_chu_fdtd_audit();
    let e = run_stratton_chu_extensions_audit();
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "cluster_id": "C3",
        "rad_klein_quadric_c": a.rad_klein_quadric_c,
        "rad_lorentz_i1": a.rad_lorentz_i1,
        "love_equivalence_err": a.love_equivalence_err,
        "si_z0_ohm": a.si_z0_ohm,
        "fdtd_courant_3d_cubic_ratio": a.fdtd_courant_3d_cubic_ratio,
        "magic_courant_pulse_err": a.magic_courant_pulse_err,
        "yee_dispersion_order_ratio": a.yee_dispersion_order_ratio,
        "hertzian_e_rel_err_n16": a.hertzian_e_rel_err_n16,
        "hertzian_e_convergence_ratio": a.hertzian_e_convergence_ratio,
        "nffft_3d_far_klein_eq": a.nffft_3d_far_klein_eq,
        "nffft_3d_far_ez_over_norm": a.nffft_3d_far_ez_over_norm,
        "nffft_3d_far_axis_over_eq": a.nffft_3d_far_axis_over_eq,
        "kottler_vs_franz_rel_err": e.kottler_vs_franz_rel_err,
        "sc_no_rim_vs_franz_rel_err": e.sc_no_rim_vs_franz_rel_err,
        "franz_h_vs_kottler_rel_err": e.franz_h_vs_kottler_rel_err,
        "self_term_unit_square": e.self_term_unit_square,
        "smooth_rem_limit_err": e.smooth_rem_limit_err,
        "drude_enz_omega": e.drude_enz_omega,
        "drude_enz_real_part": e.drude_enz_real_part,
        "drude_enz_imag_part": e.drude_enz_imag_part,
        "drude_yee_passive": e.drude_yee_passive,
        "chiral_plus_fminus_residual": e.chiral_plus_fminus_residual,
        "chiral_plus_plane_wave_err": e.chiral_plus_plane_wave_err,
    })
    .to_string()
}

/// Export the 5-method `E_rel -> 0` convergence ladder (Yee -> Richardson -> GL-8x8 -> QCI-GXC).
#[wasm_bindgen]
pub fn simultr_e_rel_zero_ladder_json() -> String {
    let l = run_e_rel_zero_ladder();
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "exact_ratio": l.exact_ratio,
        "yee_24_rel_err": l.yee_24_rel_err,
        "yee_30_mur_kyee_rel_err": l.yee_30_mur_kyee_rel_err,
        "rs_mid_n8_rel_err": l.rs_mid_n8_rel_err,
        "rs_mid_n16_rel_err": l.rs_mid_n16_rel_err,
        "rs_richardson_n8_n16_rel_err": l.rs_richardson_n8_n16_rel_err,
        "rs_gl8_sub1_rel_err": l.rs_gl8_sub1_rel_err,
        "rs_gl8_sub2_rel_err": l.rs_gl8_sub2_rel_err,
        "rs_gl8_sub2_field_err": l.rs_gl8_sub2_field_err,
        "qci_gxc_zero_residual_rel_err": l.qci_gxc_zero_residual_rel_err,
        "qci_gxc_perturbed_residual_err": l.qci_gxc_perturbed_residual_err,
        "cayley_duality_norm_err": l.cayley_duality_norm_err,
    })
    .to_string()
}

/// Export Turner Models `-19a-19b-` scalar diffraction hierarchy, chiral slip, & DDF visibility.
#[wasm_bindgen]
pub fn simultr_turner_model_19_audit_json() -> String {
    let a = run_turner_model_19_audit();
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "cluster_id": "C4",
        "fk_vs_rs_mean_err": a.fk_vs_rs_mean_err,
        "tan_sq_identity_max_err": a.tan_sq_identity_max_err,
        "rs1_pi_div_3": a.rs1_pi_div_3,
        "fk_pi_div_3": a.fk_pi_div_3,
        "fk_vs_rs1_rel_pi_div_3": a.fk_vs_rs1_rel_pi_div_3,
        "rs1_grazing_abs": a.rs1_grazing_abs,
        "fk_grazing": a.fk_grazing,
        "chiral_slip_pi_div_2": a.chiral_slip_pi_div_2,
        "chiral_complement_err": a.chiral_complement_err,
        "ddf_visibility_0p6": a.ddf_visibility_0p6,
        "m19a_allows_chiral_slip": a.m19a_allows_chiral_slip,
        "m19b_allows_chiral_slip": a.m19b_allows_chiral_slip,
        "m19a_donoghue_slope": a.m19a_donoghue_slope,
        "m19a_uv_tight_vs_naive_ratio": a.m19a_uv_tight_vs_naive_ratio,
        "m19b_gw_g_over_c0_sq": a.m19b_gw_g_over_c0_sq,
        "m19b_ppn_alpha1_bound": a.m19b_ppn_alpha1_bound,
        "m19b_ppn_alpha2_bound": a.m19b_ppn_alpha2_bound,
    })
    .to_string()
}

/// Export Hybrid Circuit Simulator Phase 2 & Phase 3 audit (sparse CSC 1,000-node ladder,
/// SPICE .subckt parser, adaptive BDF2 RC & RTD-NDR, photonic Redheffer S-params, batched 3m-QFIM).
#[wasm_bindgen]
pub fn simultr_circuit_sim_phase23_audit_json() -> String {
    match run_circuit_sim_phase23_audit() {
        Ok(a) => serde_json::json!({
            "backend": "signals-simultr-wasm",
            "sparse_ladder_nodes": a.sparse_ladder_nodes,
            "sparse_ladder_nnz": a.sparse_ladder_nnz,
            "sparse_ladder_density": a.sparse_ladder_density,
            "sparse_ladder_max_err": a.sparse_ladder_max_err,
            "spice_subckt_vout_v": a.spice_subckt_vout_v,
            "spice_subckt_calls": a.spice_subckt_calls,
            "bdf2_rc_final_v": a.bdf2_rc_final_v,
            "bdf2_rc_steps": a.bdf2_rc_steps,
            "bdf2_rc_rel_err": a.bdf2_rc_rel_err,
            "bdf2_rtd_ndr_stable": a.bdf2_rtd_ndr_stable,
            "sparam_mzi_unitarity_err": a.sparam_mzi_unitarity_err,
            "sparam_mzi_bar_t2": a.sparam_mzi_bar_t2,
            "sparam_mzi_cross_t2": a.sparam_mzi_cross_t2,
            "sparam_cnc_10m_net_t2": a.sparam_cnc_10m_net_t2,
            "batch_qfim_evals": a.batch_qfim_evals,
            "batch_qfim_max_residual": a.batch_qfim_max_residual,
        })
        .to_string(),
        Err(e) => serde_json::json!({ "error": e }).to_string(),
    }
}

/// Parse a SPICE netlist subset (`.op`/`.dc`/`.ac`/`.tran`, `.subckt`/`X`, `R/C/L/V/I`)
/// and solve its DC operating point directly in WASM using the sparse `CSC` MNA solver.
#[wasm_bindgen]
pub fn simultr_spice_solve_dc_json(netlist: &str) -> String {
    match solve_spice_dc_netlist(netlist) {
        Ok((parsed, volts, csc)) => serde_json::json!({
            "backend": "signals-simultr-wasm",
            "analysis": parsed.analysis,
            "num_nodes": parsed.num_nodes,
            "subckt_calls": parsed.subckt_calls,
            "nnz": csc.nnz(),
            "nodes": volts,
        })
        .to_string(),
        Err(e) => serde_json::json!({ "error": e }).to_string(),
    }
}

/// Simulate the 7-stage integrated Soliton Bus Architecture (Cluster A3) with inline M0-M8 taps.
#[wasm_bindgen]
pub fn simultr_soliton_bus_json(params_json: &str) -> String {
    let params = SolitonBusParams::from_json_loose(params_json);
    match simulate_soliton_bus(&params) {
        Ok(mut snap) => {
            snap.backend = "signals-simultr-wasm".to_string();
            snap.to_json()
        }
        Err(e) => serde_json::json!({ "error": e }).to_string(),
    }
}

/// Export live zero-mean noisy TIE/iGPE OSID benchmarks & all 4 OAM parameter recovery methods.
#[wasm_bindgen]
pub fn simultr_oam_and_noisy_osid_audit_json() -> String {
    let o = run_oam_and_noisy_osid_audit();
    serde_json::json!({
        "backend": "signals-simultr-wasm",
        "noisy_tie_fd_err": o.noisy_tie_fd_err,
        "noisy_tie_osid_err": o.noisy_tie_osid_err,
        "noisy_tie_osid_gain": o.noisy_tie_osid_gain,
        "noisy_igpe_fd_err": o.noisy_igpe_fd_err,
        "noisy_igpe_osid_err": o.noisy_igpe_osid_err,
        "noisy_igpe_osid_gain": o.noisy_igpe_osid_gain,
        "oam_tie_signed_err_pos2": o.oam_tie_signed_err_pos2,
        "oam_tie_signed_err_neg2": o.oam_tie_signed_err_neg2,
        "oam_holo_max_charge_err": o.oam_holo_max_charge_err,
        "oam_holo_all_7_exact": o.oam_holo_all_7_exact,
        "oam_mplc_max_modal_err": o.oam_mplc_max_modal_err,
        "oam_qfim_l1": o.oam_qfim_l1,
        "oam_qfim_l3": o.oam_qfim_l3,
        "oam_qfim_l5": o.oam_qfim_l5,
        "oam_qfim_max_rel_err": o.oam_qfim_max_rel_err,
    })
    .to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn turner_18_wasm_api_parity_and_admissibility() {
        let parsed: serde_json::Value =
            serde_json::from_str(&simultr_turner_model_18_audit_json()).expect("valid json");
        assert_eq!(parsed["m18b_eta1_parity_zero"], true);
        assert_eq!(parsed["m18a_allows_plucker_vortex"], false);
        assert_eq!(parsed["m18b_allows_plucker_vortex"], true);
        assert!(simultr_admissible_swirl("turner-18a", "berry-gyro"));
        assert!(!simultr_admissible_swirl("turner-18a", "plucker-vortex"));
        assert!(simultr_admissible_swirl("turner-18b", "dual-schubert-torque"));
        assert!(simultr_admissible_swirl("turner-18a", "off"));
    }

    #[test]
    fn phases_b_c_e_wasm_exports_pass_check_figures() {
        let ns: serde_json::Value =
            serde_json::from_str(&simultr_ns_incompressible_step_bateman_if4_json(16, 1.0, 0.05, 1.0, 0.02, 5))
                .expect("valid ns json");
        assert!(ns["taylor_green_l2_err"].as_f64().unwrap() < 1e-10);
        assert!(ns["max_divergence"].as_f64().unwrap() < 1e-12);
        assert_eq!(ns["ch2_osmotic_energy"].as_f64().unwrap(), 0.0);

        let nsk: serde_json::Value =
            serde_json::from_str(&simultr_ns_compressible_nsk_step_json(32, 1.0, 0.02, 0.01, 0.01, 0.01, 4))
                .expect("valid nsk json");
        assert!(nsk["bd_identity_residual"].as_f64().unwrap().abs() < 1e-12);

        let orbit: serde_json::Value = serde_json::from_str(&simultr_orbit_batch_step_json(
            r#"[{"mass":1.0,"position":[0,0,0],"velocity":[0,0,0]},{"mass":1e-6,"position":[1,0,0],"velocity":[0,6.283185307179586,0]}]"#,
            "turner-18a",
            0.005,
            20,
            39.47841760435743,
            0.0,
            0.0,
        ))
        .expect("valid orbit json");
        assert_eq!(orbit["steps"], 20);
        assert!((orbit["transfer_factor"].as_f64().unwrap() - 1.0).abs() < 1e-12);

        let kp: serde_json::Value =
            serde_json::from_str(&simultr_sato_plabic_kn_kp2_json(1.2, -0.4, 0.3)).expect("valid kp json");
        assert!(kp["kp2_gr25"]["kp2_residual"].as_f64().unwrap().abs() < 1e-11);
        assert!(kp["lax_pair"]["b2_residual_abs"].as_f64().unwrap() < 1e-13);

        let akns: serde_json::Value =
            serde_json::from_str(&simultr_sato_akns_solitons_json(1.2, 0.5, 0.3)).expect("valid akns json");
        assert!(akns["bright_nls_residual_abs"].as_f64().unwrap() < 1e-13);
        assert!(akns["dark_gpe_residual_abs"].as_f64().unwrap() < 1e-13);

        let lhat: serde_json::Value =
            serde_json::from_str(&simultr_lhat_soliton_bus_audit_json()).expect("valid lhat json");
        assert_eq!(lhat["fredkin_swap_ok"], true);
        assert_eq!(lhat["soliton_full_adder_111_ok"], true);
        assert_eq!(lhat["wdm_channels"], 600);

        let vsc: serde_json::Value =
            serde_json::from_str(&simultr_stratton_chu_fdtd_audit_json()).expect("valid vsc json");
        assert_eq!(vsc["cluster_id"], "C3");
        assert!(vsc["kottler_vs_franz_rel_err"].as_f64().unwrap() < 1e-14);
        assert!(vsc["sc_no_rim_vs_franz_rel_err"].as_f64().unwrap() > 0.05);
        assert_eq!(vsc["drude_yee_passive"], true);
        assert_eq!(vsc["chiral_plus_fminus_residual"].as_f64().unwrap(), 0.0);

        let lad: serde_json::Value =
            serde_json::from_str(&simultr_e_rel_zero_ladder_json()).expect("valid ladder json");
        assert!(lad["rs_gl8_sub2_rel_err"].as_f64().unwrap() < 1e-11);
        assert!(lad["qci_gxc_zero_residual_rel_err"].as_f64().unwrap() < 1e-15);

        let m19: serde_json::Value =
            serde_json::from_str(&simultr_turner_model_19_audit_json()).expect("valid m19 json");
        assert_eq!(m19["cluster_id"], "C4");
        assert_eq!(m19["m19a_allows_chiral_slip"], false);
        assert_eq!(m19["m19b_allows_chiral_slip"], true);
        assert!((m19["ddf_visibility_0p6"].as_f64().unwrap() - 0.8).abs() < 1e-15);

        let p23: serde_json::Value =
            serde_json::from_str(&simultr_circuit_sim_phase23_audit_json()).expect("valid p23 json");
        assert_eq!(p23["sparse_ladder_nodes"], 1000);
        assert!(p23["sparse_ladder_max_err"].as_f64().unwrap() < 1e-8);
        assert!((p23["spice_subckt_vout_v"].as_f64().unwrap() - 2.5).abs() < 1e-12);
        assert!(p23["sparam_mzi_unitarity_err"].as_f64().unwrap() < 1e-13);
        assert_eq!(p23["batch_qfim_evals"], 1024);

        let sp: serde_json::Value = serde_json::from_str(&simultr_spice_solve_dc_json(
            "* bridge\nV1 in 0 DC 10\nR1 in mid 2k\nR2 mid 0 2k\n.op\n.end\n",
        ))
        .expect("valid spice json");
        assert!((sp["nodes"]["mid"].as_f64().unwrap() - 5.0).abs() < 1e-12);
        assert!((lhat["lhat_v4_net_readout_gain"].as_f64().unwrap() - 1.0).abs() < 1e-12);
    }
}
