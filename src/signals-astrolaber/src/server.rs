use std::path::PathBuf;
use std::sync::Arc;

use axum::{
    Json, Router,
    extract::State,
    http::StatusCode,
    response::Html,
    routing::{get, post},
};
use serde::{Deserialize, Serialize};
use signals_simultr::db::SimultrDb;
use signals_simultr::media::{OxideAvMediaIo, RgbaImage};
use signals_simultr::storage::{StorageCapabilities, storage_capabilities};
use tokio::sync::Mutex;

use crate::colorify::AstrophotographyPalette;
use crate::cosmic_ray::{CosmicRayStudySummary, run_ngc4151_cosmic_ray_study};
use crate::cubecl_kernels::cubecl_enabled;
use crate::orbital::{GravityModelSpec, OrbitSimulation, orbit_gravity_models};
use crate::telescope::{
    ObservatorySensorSpec, TelescopeProcessResult, observatory_sensor_catalog,
    process_telescope_observation,
};
use crate::wormhole::{WormholeParams, WormholeStudyResult, run_wormhole_study};

const INDEX_HTML: &str = include_str!("../web/index.html");

pub struct SharedAstrolaberApp {
    pub orbit: Mutex<OrbitSimulation>,
    pub db: Mutex<SimultrDb>,
    pub output_dir: PathBuf,
}

impl SharedAstrolaberApp {
    pub fn new(output_dir: PathBuf) -> Self {
        let db = SimultrDb::open_in_memory().expect("init astrolaber sqlite db");
        Self {
            orbit: Mutex::new(OrbitSimulation::default()),
            db: Mutex::new(db),
            output_dir,
        }
    }
}

impl Default for SharedAstrolaberApp {
    fn default() -> Self {
        Self::new(PathBuf::from(".tmp/astrolaber_out"))
    }
}

#[derive(Serialize)]
struct CapabilitiesDto {
    storage: StorageCapabilities,
    cubecl_enabled: bool,
}

#[derive(Deserialize)]
pub struct TelescopeRequest {
    pub sensor_id: String,
    pub palette: Option<AstrophotographyPalette>,
    pub export_media: Option<bool>,
}

#[derive(Serialize)]
struct ImageResponse<T> {
    summary: T,
    width: u32,
    height: u32,
    rgba_preview: Vec<u8>,
}

#[derive(Deserialize)]
pub struct OrbitStepRequest {
    pub model_id: Option<String>,
    pub dt: Option<f64>,
    pub substeps: Option<usize>,
    pub save_video_frames: Option<usize>,
}

#[derive(Serialize)]
struct OrbitStepResponse {
    time: f64,
    model_id: String,
    total_momentum: [f64; 3],
    bodies: Vec<crate::orbital::CelestialBody>,
    video_path: Option<String>,
}

pub fn build_astrolaber_router(app: Arc<SharedAstrolaberApp>) -> Router {
    Router::new()
        .route("/", get(|| async { Html(INDEX_HTML) }))
        .route("/api/capabilities", get(handle_capabilities))
        .route("/api/sensors", get(handle_sensors))
        .route("/api/telescope/process", post(handle_telescope_process))
        .route("/api/cosmic-rays/study", post(handle_cosmic_rays))
        .route("/api/wormhole/study", post(handle_wormhole))
        .route("/api/orbit/models", get(handle_orbit_models))
        .route("/api/orbit/step", post(handle_orbit_step))
        .route("/api/runs", get(handle_list_runs))
        .with_state(app)
}

async fn handle_capabilities() -> Json<CapabilitiesDto> {
    Json(CapabilitiesDto {
        storage: storage_capabilities(),
        cubecl_enabled: cubecl_enabled(),
    })
}

async fn handle_sensors() -> Json<Vec<ObservatorySensorSpec>> {
    Json(observatory_sensor_catalog())
}

fn now_timestamp_label() -> String {
    let secs = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    format!("unix:{secs}")
}

async fn handle_telescope_process(
    State(app): State<Arc<SharedAstrolaberApp>>,
    Json(req): Json<TelescopeRequest>,
) -> Result<Json<ImageResponse<TelescopeProcessResult>>, (StatusCode, String)> {
    let palette = req.palette.unwrap_or(AstrophotographyPalette::HubbleSho);
    let out_dir = if req.export_media.unwrap_or(false) {
        Some(app.output_dir.as_path())
    } else {
        None
    };
    let (img, summary) = process_telescope_observation(&req.sensor_id, None, palette, out_dir)
        .map_err(|e| (StatusCode::BAD_REQUEST, e))?;

    let db = app.db.lock().await;
    let _ = db.insert_run(
        &req.sensor_id,
        &format!("{palette:?}"),
        &now_timestamp_label(),
        "{}",
        &serde_json::to_string(&summary).unwrap_or_default(),
        summary.output_photo_path.as_deref(),
    );

    Ok(Json(ImageResponse {
        summary,
        width: img.width,
        height: img.height,
        rgba_preview: img.pixels,
    }))
}

async fn handle_cosmic_rays(
    State(app): State<Arc<SharedAstrolaberApp>>,
) -> Json<ImageResponse<CosmicRayStudySummary>> {
    let (summary, overlay): (CosmicRayStudySummary, RgbaImage) =
        run_ngc4151_cosmic_ray_study(3.65, 15.0, 10.0);
    let db = app.db.lock().await;
    let _ = db.insert_run(
        "cosmic-ray-study",
        "ngc4151-ccl-8conn",
        &now_timestamp_label(),
        "{}",
        &serde_json::to_string(&summary).unwrap_or_default(),
        None,
    );
    Json(ImageResponse {
        summary,
        width: overlay.width,
        height: overlay.height,
        rgba_preview: overlay.pixels,
    })
}

async fn handle_wormhole(
    State(app): State<Arc<SharedAstrolaberApp>>,
    Json(params): Json<WormholeParams>,
) -> Json<WormholeStudyResult> {
    let res = run_wormhole_study(&params);
    let db = app.db.lock().await;
    let _ = db.insert_run(
        "wormhole-study",
        "morris-thorne-ddf",
        &now_timestamp_label(),
        &serde_json::to_string(&params).unwrap_or_default(),
        &serde_json::to_string(&res).unwrap_or_default(),
        None,
    );
    Json(res)
}

async fn handle_orbit_models() -> Json<Vec<GravityModelSpec>> {
    Json(orbit_gravity_models())
}

async fn handle_orbit_step(
    State(app): State<Arc<SharedAstrolaberApp>>,
    Json(req): Json<OrbitStepRequest>,
) -> Result<Json<OrbitStepResponse>, (StatusCode, String)> {
    let mut sim = app.orbit.lock().await;
    if let Some(model_id) = req.model_id {
        sim.model_id = model_id;
    }
    let dt = req.dt.unwrap_or(0.1).clamp(1e-4, 2.0);
    let substeps = req.substeps.unwrap_or(8).clamp(1, 128);
    let video_frames_n = req.save_video_frames.unwrap_or(0).min(60);

    let video_path = if video_frames_n > 0 {
        std::fs::create_dir_all(&app.output_dir).map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, e.to_string()))?;
        let mut frames = Vec::with_capacity(video_frames_n);
        for _ in 0..video_frames_n {
            sim.step(dt, substeps);
            frames.push(sim.render_frame(160, 160, 2.0));
        }
        let path = app.output_dir.join(format!("orbit_{}.y4m", sim.model_id));
        let mut io = OxideAvMediaIo::new();
        io.save_video(&path, 12, &frames)
            .map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, e.to_string()))?;
        Some(path.display().to_string())
    } else {
        sim.step(dt, substeps);
        None
    };

    Ok(Json(OrbitStepResponse {
        time: sim.time,
        model_id: sim.model_id.clone(),
        total_momentum: sim.total_momentum(),
        bodies: sim.bodies.clone(),
        video_path,
    }))
}

async fn handle_list_runs(
    State(app): State<Arc<SharedAstrolaberApp>>,
) -> Result<Json<Vec<signals_simultr::db::SimulationRunRecord>>, (StatusCode, String)> {
    let db = app.db.lock().await;
    db.list_runs(None)
        .map(Json)
        .map_err(|e| (StatusCode::INTERNAL_SERVER_ERROR, e.to_string()))
}
