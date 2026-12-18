use std::sync::Arc;
use tokio::sync::Mutex;

use serde::{Deserialize, Serialize};

use crate::oxideav_sink::OxideAvTunerSink;
use crate::tuner::{TunerParams, TunerState, TvTunerEngine, VolumeState};
use crate::wgpu_pipeline::WgpuPluckerPipeline;

pub struct SharedTunerApp {
    pub engine: Mutex<TvTunerEngine>,
    pub sink: Mutex<OxideAvTunerSink>,
    pub gpu: WgpuPluckerPipeline,
}

impl SharedTunerApp {
    pub async fn new() -> Arc<Self> {
        let gpu = WgpuPluckerPipeline::new_headless().await;
        Arc::new(Self {
            engine: Mutex::new(TvTunerEngine::new()),
            sink: Mutex::new(OxideAvTunerSink::new()),
            gpu,
        })
    }
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TuneChannelRequest {
    pub rf_channel: u16,
    pub virtual_major: Option<u16>,
    pub virtual_minor: Option<u16>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct VolumeRequest {
    pub volume: f32,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct VolumeResponse {
    pub volume: VolumeState,
    pub effective_gain: f32,
}

pub async fn cmd_get_tuner_state(app: &SharedTunerApp) -> TunerState {
    app.engine.lock().await.state.clone()
}

pub async fn cmd_set_tuner_params(app: &SharedTunerApp, params: TunerParams) -> TunerState {
    app.engine.lock().await.set_params(params)
}

pub async fn cmd_tune_channel(app: &SharedTunerApp, req: TuneChannelRequest) -> TunerState {
    app.engine
        .lock()
        .await
        .tune_channel(req.rf_channel, req.virtual_major, req.virtual_minor)
}

pub async fn cmd_scan_channels(app: &SharedTunerApp) -> TunerState {
    app.engine.lock().await.scan_channels()
}

pub async fn cmd_set_volume(app: &SharedTunerApp, req: VolumeRequest) -> VolumeResponse {
    let vol = app.engine.lock().await.set_volume(req.volume);
    app.sink.lock().await.set_volume_state(vol.clone());
    VolumeResponse {
        effective_gain: vol.effective_gain(),
        volume: vol,
    }
}

pub async fn cmd_toggle_mute(app: &SharedTunerApp) -> VolumeResponse {
    let vol = app.engine.lock().await.toggle_mute();
    app.sink.lock().await.set_volume_state(vol.clone());
    VolumeResponse {
        effective_gain: vol.effective_gain(),
        volume: vol,
    }
}

pub async fn cmd_step_tuner_frame(app: &SharedTunerApp) -> TunerState {
    app.engine.lock().await.step_frame(app.gpu.is_gpu_active())
}
