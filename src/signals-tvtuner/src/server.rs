use std::sync::Arc;

use axum::{
    extract::State,
    http::{header, StatusCode},
    response::{Html, IntoResponse},
    routing::{get, post},
    Json, Router,
};

use crate::local_sdr::{LocalSdrConnectRequest, LocalSdrProbe};
use crate::logging::{clear_logs, get_logs, LogEntry};
use crate::station_db::{RegionFilter, StationRecord};
use crate::tauri_cmds::{
    cmd_auto_scan_channels, cmd_capture_iq_fixture, cmd_connect_local_sdr, cmd_connect_webusb,
    cmd_disconnect_local_sdr, cmd_disconnect_webusb, cmd_drain_audio_pcm, cmd_export_dvbv5_conf,
    cmd_export_gqrx_csv, cmd_export_stations_csv, cmd_get_tuner_state, cmd_ingest_webusb_cu8,
    cmd_list_stations, cmd_probe_local_sdr, cmd_scan_channels, cmd_scan_rds, cmd_set_region,
    cmd_set_tuner_params, cmd_set_volume, cmd_step_tuner_frame, cmd_toggle_mute, cmd_tune_channel,
    cmd_upsert_station, maybe_retune_local_sdr, AudioPcmResponse, AutoScanRequest,
    AutoScanResponse, CaptureFixtureResponse, RdsScanParams, SharedTunerApp, TuneChannelRequest,
    VolumeRequest, VolumeResponse, WebUsbConnectRequest,
};
use crate::terminal::{execute_slash_command, TerminalRequest, TerminalResponse};
use crate::tuner::{RdsScanEntry, TunerParams, TunerState};
use crate::webusb::{WebUsbCu8Request, WebUsbIngestResponse};

const INDEX_HTML: &str = include_str!("../web/index.html");
const APP_JS: &str = include_str!("../web/app.js");

pub fn build_tauri_web_router(app: Arc<SharedTunerApp>) -> Router {
    Router::new()
        .route("/", get(|| async { Html(INDEX_HTML) }))
        .route("/app.js", get(handle_app_js))
        .route("/favicon.ico", get(handle_favicon))
        .route("/api/state", get(handle_get_state))
        .route("/api/params", post(handle_set_params))
        .route("/api/tune", post(handle_tune))
        .route("/api/scan", post(handle_scan))
        .route("/api/scan/auto", post(handle_auto_scan))
        .route("/api/scan/rds", post(handle_scan_rds))
        .route("/api/volume", post(handle_volume))
        .route("/api/mute", post(handle_mute))
        .route("/api/audio/pcm", get(handle_drain_audio_pcm))
        .route("/api/step", post(handle_step))
        .route("/api/iq/cu8", post(handle_webusb_cu8))
        .route("/api/webusb/connect", post(handle_webusb_connect))
        .route("/api/webusb/disconnect", post(handle_webusb_disconnect))
        .route("/api/local-sdr/probe", get(handle_local_sdr_probe))
        .route("/api/local-sdr/connect", post(handle_local_sdr_connect))
        .route("/api/local-sdr/disconnect", post(handle_local_sdr_disconnect))
        .route("/api/logs", get(handle_get_logs))
        .route("/api/logs/clear", post(handle_clear_logs))
        .route("/api/terminal", post(handle_terminal))
        .route("/api/stations", get(handle_list_stations).post(handle_upsert_station))
        .route("/api/stations/export.csv", get(handle_export_stations_csv))
        .route("/api/stations/export/gqrx.csv", get(handle_export_gqrx_csv))
        .route("/api/stations/export/dvbv5.conf", get(handle_export_dvbv5_conf))
        .route("/api/region", post(handle_set_region))
        .route("/api/capture", post(handle_capture_iq))
        .with_state(app)
}

async fn handle_app_js() -> impl IntoResponse {
    (
        [(header::CONTENT_TYPE, "application/javascript; charset=utf-8")],
        APP_JS,
    )
}

async fn handle_favicon() -> impl IntoResponse {
    (StatusCode::NO_CONTENT, "")
}

async fn handle_get_state(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_get_tuner_state(&app).await)
}

async fn handle_set_params(
    State(app): State<Arc<SharedTunerApp>>,
    Json(params): Json<TunerParams>,
) -> Json<TunerState> {
    let (pf, pfs, pg) = {
        let eng = app.engine.lock().await;
        (
            eng.state.params.center_freq_hz,
            eng.state.params.sample_rate_hz,
            eng.state.params.rf_gain_db,
        )
    };
    let st = cmd_set_tuner_params(&app, params).await;
    if let Some(retuned) = maybe_retune_local_sdr(&app, pf, pfs, pg).await {
        return Json(retuned);
    }
    Json(st)
}

async fn handle_tune(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<TuneChannelRequest>,
) -> Json<TunerState> {
    let (pf, pfs, pg) = {
        let eng = app.engine.lock().await;
        (
            eng.state.params.center_freq_hz,
            eng.state.params.sample_rate_hz,
            eng.state.params.rf_gain_db,
        )
    };
    let st = cmd_tune_channel(&app, req).await;
    if let Some(retuned) = maybe_retune_local_sdr(&app, pf, pfs, pg).await {
        return Json(retuned);
    }
    Json(st)
}

async fn handle_scan(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_scan_channels(&app).await)
}

async fn handle_auto_scan(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<AutoScanRequest>,
) -> Json<AutoScanResponse> {
    Json(cmd_auto_scan_channels(&app, req).await)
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

async fn handle_drain_audio_pcm(State(app): State<Arc<SharedTunerApp>>) -> Json<AudioPcmResponse> {
    Json(cmd_drain_audio_pcm(&app).await)
}

async fn handle_step(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_step_tuner_frame(&app).await)
}

async fn handle_webusb_cu8(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<WebUsbCu8Request>,
) -> Json<WebUsbIngestResponse> {
    Json(cmd_ingest_webusb_cu8(&app, req).await)
}

async fn handle_webusb_connect(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<WebUsbConnectRequest>,
) -> Json<TunerState> {
    Json(cmd_connect_webusb(&app, req).await)
}

async fn handle_local_sdr_probe() -> Json<LocalSdrProbe> {
    Json(cmd_probe_local_sdr().await)
}

async fn handle_local_sdr_connect(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<LocalSdrConnectRequest>,
) -> Json<TunerState> {
    Json(cmd_connect_local_sdr(&app, req).await)
}

async fn handle_webusb_disconnect(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_disconnect_webusb(&app).await)
}

async fn handle_local_sdr_disconnect(State(app): State<Arc<SharedTunerApp>>) -> Json<TunerState> {
    Json(cmd_disconnect_local_sdr(&app).await)
}

async fn handle_scan_rds(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<RdsScanParams>,
) -> Json<Vec<RdsScanEntry>> {
    Json(cmd_scan_rds(&app, req).await)
}

async fn handle_get_logs() -> Json<Vec<LogEntry>> {
    Json(get_logs())
}

async fn handle_clear_logs() -> Json<Vec<LogEntry>> {
    clear_logs();
    Json(Vec::new())
}

async fn handle_terminal(
    State(app): State<Arc<SharedTunerApp>>,
    Json(req): Json<TerminalRequest>,
) -> Json<TerminalResponse> {
    Json(execute_slash_command(&app, &req.command).await)
}

async fn handle_list_stations(State(app): State<Arc<SharedTunerApp>>) -> Json<Vec<StationRecord>> {
    Json(cmd_list_stations(&app).await)
}

async fn handle_upsert_station(
    State(app): State<Arc<SharedTunerApp>>,
    Json(rec): Json<StationRecord>,
) -> Json<Vec<StationRecord>> {
    Json(cmd_upsert_station(&app, rec).await)
}

async fn handle_export_stations_csv(State(app): State<Arc<SharedTunerApp>>) -> impl IntoResponse {
    let csv = cmd_export_stations_csv(&app).await;
    ([(header::CONTENT_TYPE, "text/csv; charset=utf-8")], csv)
}

async fn handle_export_gqrx_csv(State(app): State<Arc<SharedTunerApp>>) -> impl IntoResponse {
    let csv = cmd_export_gqrx_csv(&app).await;
    ([(header::CONTENT_TYPE, "text/csv; charset=utf-8")], csv)
}

async fn handle_export_dvbv5_conf(State(app): State<Arc<SharedTunerApp>>) -> impl IntoResponse {
    let conf = cmd_export_dvbv5_conf(&app).await;
    ([(header::CONTENT_TYPE, "text/plain; charset=utf-8")], conf)
}

async fn handle_set_region(
    State(app): State<Arc<SharedTunerApp>>,
    Json(filter): Json<RegionFilter>,
) -> Json<TunerState> {
    Json(cmd_set_region(&app, filter).await)
}

async fn handle_capture_iq(State(app): State<Arc<SharedTunerApp>>) -> Json<CaptureFixtureResponse> {
    Json(cmd_capture_iq_fixture(&app).await)
}
