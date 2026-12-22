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
