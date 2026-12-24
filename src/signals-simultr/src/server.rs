use std::sync::Arc;

use axum::{
    Json, Router,
    extract::State,
    http::StatusCode,
    response::Html,
    routing::{get, post},
};
use serde::Serialize;
use tokio::sync::Mutex;

use crate::catalog::{PARTICLEWAVEFLUID_SIM_KEYS, SimulatorCatalogEntry, simulator_catalog};
use crate::engine::{
    OpticalBandDto, SimultrAuditResponse, SimultrEngine, SimultrParams, SimultrStepResponse,
    optical_bands_dto, run_unified_audit,
};

const INDEX_HTML: &str = include_str!("../web/index.html");

pub struct SharedSimultrApp {
    pub engine: Mutex<SimultrEngine>,
}

impl Default for SharedSimultrApp {
    fn default() -> Self {
        Self {
            engine: Mutex::new(SimultrEngine::default()),
        }
    }
}

#[derive(Serialize)]
struct CatalogResponse {
    rust_clusters: Vec<SimulatorCatalogEntry>,
    particlewavefluid_keys: &'static [&'static str],
}

pub fn build_simultr_router(app: Arc<SharedSimultrApp>) -> Router {
    Router::new()
        .route("/", get(|| async { Html(INDEX_HTML) }))
        .route("/api/simulators", get(handle_catalog))
        .route("/api/sim/params", post(handle_set_params))
        .route("/api/sim/step", post(handle_step))
        .route("/api/sim/audit", get(handle_audit))
        .route("/api/sim/bands", get(handle_bands))
        .route("/api/sim/stratton-chu", get(handle_stratton_chu))
        .route("/api/sim/e-rel-ladder", get(handle_e_rel_ladder))
        .route("/api/sim/turner-19", get(handle_turner_19))
        .route("/api/sim/circuit-phase23", get(handle_circuit_phase23))
        .route("/api/sim/soliton-bus", get(handle_soliton_bus_get).post(handle_soliton_bus_post))
        .route("/api/sim/oam-osid", get(handle_oam_osid))
        .with_state(app)
}

async fn handle_catalog() -> Json<CatalogResponse> {
    Json(CatalogResponse {
        rust_clusters: simulator_catalog(),
        particlewavefluid_keys: PARTICLEWAVEFLUID_SIM_KEYS,
    })
}

async fn handle_set_params(
    State(app): State<Arc<SharedSimultrApp>>,
    Json(params): Json<SimultrParams>,
) -> Json<SimultrParams> {
    let mut eng = app.engine.lock().await;
    eng.set_params(params.clone());
    Json(params)
}

async fn handle_step(
    State(app): State<Arc<SharedSimultrApp>>,
) -> Result<Json<SimultrStepResponse>, (StatusCode, String)> {
    let mut eng = app.engine.lock().await;
    eng.step()
        .map(Json)
        .map_err(|e| (StatusCode::BAD_REQUEST, e))
}

async fn handle_audit() -> Result<Json<SimultrAuditResponse>, (StatusCode, String)> {
    run_unified_audit()
        .map(Json)
        .map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, e))
}

async fn handle_bands() -> Json<Vec<OpticalBandDto>> {
    Json(optical_bands_dto())
}

async fn handle_stratton_chu() -> Json<serde_json::Value> {
    let a = signals_numerical_adapter::stratton_chu_fdtd::run_stratton_chu_fdtd_audit();
    let e = signals_numerical_adapter::stratton_chu_fdtd::run_stratton_chu_extensions_audit();
    Json(serde_json::json!({
        "backend": "signals-simultr-server",
        "cluster_id": "C3",
        "rad_klein_quadric_c": a.rad_klein_quadric_c,
        "rad_lorentz_i1": a.rad_lorentz_i1,
        "love_equivalence_err": a.love_equivalence_err,
        "si_z0_ohm": a.si_z0_ohm,
        "hertzian_e_rel_err_n16": a.hertzian_e_rel_err_n16,
        "hertzian_e_convergence_ratio": a.hertzian_e_convergence_ratio,
        "nffft_3d_far_klein_eq": a.nffft_3d_far_klein_eq,
        "nffft_3d_far_ez_over_norm": a.nffft_3d_far_ez_over_norm,
        "nffft_3d_far_axis_over_eq": a.nffft_3d_far_axis_over_eq,
        "kottler_vs_franz_rel_err": e.kottler_vs_franz_rel_err,
        "sc_no_rim_vs_franz_rel_err": e.sc_no_rim_vs_franz_rel_err,
        "franz_h_vs_kottler_rel_err": e.franz_h_vs_kottler_rel_err,
        "self_term_unit_square": e.self_term_unit_square,
        "drude_enz_omega": e.drude_enz_omega,
        "drude_enz_real_part": e.drude_enz_real_part,
        "drude_enz_imag_part": e.drude_enz_imag_part,
        "drude_yee_passive": e.drude_yee_passive,
        "chiral_plus_fminus_residual": e.chiral_plus_fminus_residual,
        "chiral_plus_plane_wave_err": e.chiral_plus_plane_wave_err,
    }))
}

async fn handle_e_rel_ladder() -> Json<serde_json::Value> {
    let l = signals_numerical_adapter::stratton_chu_fdtd::run_e_rel_zero_ladder();
    Json(serde_json::json!({
        "backend": "signals-simultr-server",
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
    }))
}

async fn handle_turner_19() -> Json<serde_json::Value> {
    let a = signals_numerical_adapter::turner_model_19::run_turner_model_19_audit();
    Json(serde_json::json!({
        "backend": "signals-simultr-server",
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
    }))
}

async fn handle_circuit_phase23() -> Result<Json<serde_json::Value>, (StatusCode, String)> {
    let a = signals_numerical_adapter::grassmannian_circuit_sim_ext::run_circuit_sim_phase23_audit()
        .map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, e))?;
    Ok(Json(serde_json::json!({
        "backend": "signals-simultr-server",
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
    })))
}

async fn handle_soliton_bus_get() -> Result<Json<serde_json::Value>, (StatusCode, String)> {
    let params = signals_numerical_adapter::soliton_bus_arch::SolitonBusParams::default();
    let mut snap = signals_numerical_adapter::soliton_bus_arch::simulate_soliton_bus(&params)
        .map_err(|e| (StatusCode::BAD_REQUEST, e))?;
    snap.backend = "signals-simultr-server".to_string();
    serde_json::from_str(&snap.to_json())
        .map(Json)
        .map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, e.to_string()))
}

async fn handle_soliton_bus_post(body: String) -> Result<Json<serde_json::Value>, (StatusCode, String)> {
    let params = signals_numerical_adapter::soliton_bus_arch::SolitonBusParams::from_json_loose(&body);
    let mut snap = signals_numerical_adapter::soliton_bus_arch::simulate_soliton_bus(&params)
        .map_err(|e| (StatusCode::BAD_REQUEST, e))?;
    snap.backend = "signals-simultr-server".to_string();
    serde_json::from_str(&snap.to_json())
        .map(Json)
        .map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, e.to_string()))
}

async fn handle_oam_osid() -> Json<serde_json::Value> {
    let o = signals_numerical_adapter::phase_retrieval::run_oam_and_noisy_osid_audit();
    Json(serde_json::json!({
        "backend": "signals-simultr-server",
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
    }))
}
