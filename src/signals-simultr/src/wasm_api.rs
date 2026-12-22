use wasm_bindgen::prelude::*;

use crate::catalog::simulator_catalog;
use crate::engine::{optical_bands_dto, run_unified_audit};
use signals_numerical_adapter::grassmannian_circuit_sim::{
    MnaElement, mna_solve_dc, mna_solve_spiking_rtd_sa_node,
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
