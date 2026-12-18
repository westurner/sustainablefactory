use std::sync::Arc;

use axum::{
    extract::State,
    response::Html,
    routing::{get, post},
    Json, Router,
};

use crate::tauri_cmds::{
    cmd_get_tuner_state, cmd_scan_channels, cmd_set_tuner_params, cmd_set_volume,
    cmd_step_tuner_frame, cmd_toggle_mute, cmd_tune_channel, SharedTunerApp, TuneChannelRequest,
    VolumeRequest, VolumeResponse,
};
use crate::tuner::{TunerParams, TunerState};

const INDEX_HTML: &str = include_str!("../web/index.html");

pub fn build_tauri_web_router(app: Arc<SharedTunerApp>) -> Router {
    Router::new()
        .route("/", get(|| async { Html(INDEX_HTML) }))
        .route("/api/state", get(handle_get_state))
        .route("/api/params", post(handle_set_params))
        .route("/api/tune", post(handle_tune))
        .route("/api/scan", post(handle_scan))
        .route("/api/volume", post(handle_volume))
        .route("/api/mute", post(handle_mute))
        .route("/api/step", post(handle_step))
        .with_state(app)
}

async fn handle_get_state(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_get_tuner_state(&app).await)
}

async fn handle_set_params(
    State(app): State<Arc<SharedTunerApp>>,
    Json(params): Json<TunerParams>,
) -> Json<TunerState> {
    Json(cmd_set_tuner_params(&app, params).await)
}

async fn handle_tune(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<TuneChannelRequest>,
) -> Json<TunerState> {
    Json(cmd_tune_channel(&app, req).await)
}

async fn handle_scan(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_scan_channels(&app).await)
}

async fn handle_volume(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<VolumeRequest>,
) -> Json<VolumeResponse> {
    Json(cmd_set_volume(&app, req).await)
}

async fn handle_mute(State(app): State<Arc<SharedTunerApp>>) -> Json<VolumeResponse> {
    Json(cmd_toggle_mute(&app).await)
}

async fn handle_step(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_step_tuner_frame(&app).await)
}
