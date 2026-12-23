use wasm_bindgen::prelude::*;

use crate::catalog::simulator_catalog;
use crate::engine::{optical_bands_dto, run_unified_audit};
use signals_numerical_adapter::grassmannian_circuit_sim::{
    MnaElement, mna_solve_dc, mna_solve_spiking_rtd_sa_node,
};
use signals_numerical_adapter::tangential_swirl::SwirlMode;
use signals_numerical_adapter::turner_model_18::{
    Model18Branch, admissible_swirl, run_turner_model_18_audit,
};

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
}
