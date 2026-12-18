use std::sync::Arc;
use std::time::{SystemTime, UNIX_EPOCH};
use tokio::sync::Mutex;

use serde::{Deserialize, Serialize};

use crate::logging::LogLevel;
use crate::oxideav_sink::OxideAvTunerSink;
use crate::rds::{encode_rds_block, pi_from_rbds_callsign, RdsDecoder, RdsOffset};
use crate::station_db::{RegionFilter, StationHistoryEntry, StationRecord};
use crate::tuner::{
    AtscMode, RdsScanEntry, ScanParams, TunerParams, TunerState, TvTunerEngine, VolumeState,
};
use crate::tuner_log;
use crate::webusb::{identify_webusb_device, ingest_webusb_cu8, WebUsbCu8Request, WebUsbIngestResponse};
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
    let st = app.engine.lock().await.set_params(params);
    tuner_log!(
        LogLevel::Debug,
        "set_params mode={:?} capture={:?} freq={}Hz fs={}Hz if_bw={}Hz gain={:.1}dB qci={:.2} eta={:.4} src={:?}",
        st.params.mode,
        st.params.capture_mode,
        st.params.center_freq_hz,
        st.params.sample_rate_hz,
        st.params.r820t2_if_bw_hz,
        st.params.rf_gain_db,
        st.params.qci_threshold,
        st.params.gshp_eta,
        st.params.iq_source
    );
    st
}

pub async fn cmd_tune_channel(app: &SharedTunerApp, req: TuneChannelRequest) -> TunerState {
    let st = app
        .engine
        .lock()
        .await
        .tune_channel(req.rf_channel, req.virtual_major, req.virtual_minor);
    tuner_log!(
        LogLevel::Debug,
        "tune_channel rf={} virtual={}.{} callsign={} freq={}Hz mode={:?} snr={:.1}dB",
        st.active_channel.rf_channel,
        st.active_channel.virtual_major,
        st.active_channel.virtual_minor,
        st.active_channel.callsign,
        st.active_channel.center_freq_hz,
        st.active_channel.mode,
        st.active_channel.snr_db
    );
    st
}

pub async fn cmd_scan_channels(app: &SharedTunerApp) -> TunerState {
    let st = app.engine.lock().await.scan_channels();
    let locked = st.channels.iter().filter(|c| c.locked).count();
    tuner_log!(
        LogLevel::Debug,
        "scan_channels complete: {}/{} locked",
        locked,
        st.channels.len()
    );
    st
}

pub async fn cmd_set_volume(app: &SharedTunerApp, req: VolumeRequest) -> VolumeResponse {
    let vol = app.engine.lock().await.set_volume(req.volume);
    app.sink.lock().await.set_volume_state(vol.clone());
    tuner_log!(
        LogLevel::Debug,
        "set_volume vol={:.2} muted={} effective_gain={:.2}",
        vol.volume,
        vol.muted,
        vol.effective_gain()
    );
    VolumeResponse {
        effective_gain: vol.effective_gain(),
        volume: vol,
    }
}

pub async fn cmd_toggle_mute(app: &SharedTunerApp) -> VolumeResponse {
    let vol = app.engine.lock().await.toggle_mute();
    app.sink.lock().await.set_volume_state(vol.clone());
    tuner_log!(
        LogLevel::Debug,
        "toggle_mute muted={} effective_gain={:.2}",
        vol.muted,
        vol.effective_gain()
    );
    VolumeResponse {
        effective_gain: vol.effective_gain(),
        volume: vol,
    }
}

pub async fn cmd_step_tuner_frame(app: &SharedTunerApp) -> TunerState {
    let st = app.engine.lock().await.step_frame(app.gpu.is_gpu_active());
    tuner_log!(
        LogLevel::Debug,
        "step_frame mode={:?} frames={} ts_packets={}",
        st.params.mode,
        st.telemetry.frames_processed,
        st.telemetry.ts_packets_emitted
    );
    st
}

pub async fn cmd_ingest_webusb_cu8(
    app: &SharedTunerApp,
    req: WebUsbCu8Request,
) -> WebUsbIngestResponse {
    let res = ingest_webusb_cu8(&req.samples_cu8);
    let iq = signals_numerical_adapter::atsc::single_stick::decode_cu8_iq(&req.samples_cu8);
    let mut eng = app.engine.lock().await;
    let fs = eng.state.params.sample_rate_hz.max(48_000) as f32;
    let i_wave: Vec<f32> = iq.iter().map(|s| s[0]).collect();
    eng.state.telemetry.spectral = TvTunerEngine::compute_spectral_snapshot(&i_wave, fs);
    if eng.state.params.mode == AtscMode::FmRadio {
        let pcm = crate::radio::demodulate_fm_quadrature(&iq, fs, &eng.state.params.fm_params);
        let (fm_lock, _) = crate::radio::detect_fm_signal_lock(&iq, &pcm, fs);
        eng.state.telemetry.signal_lock = fm_lock;
        eng.state.telemetry.video_lock = false;
    } else {
        let rx4: Vec<[f32; 4]> = iq.iter().map(|&[i, q]| [i, q, i, -q]).collect();
        let (atsc_lock, _) = TvTunerEngine::detect_atsc1_pilot_and_sync(&rx4, fs);
        eng.state.telemetry.signal_lock =
            atsc_lock || res.q4_residual_after < res.q4_residual_before;
        eng.state.telemetry.video_lock = res.ts_sync_ok && eng.state.telemetry.signal_lock;
    }
    eng.state.telemetry.frames_processed += 1;
    eng.state.telemetry.q4_residual_before = res.q4_residual_before;
    eng.state.telemetry.q4_residual_after = res.q4_residual_after;
    eng.state.telemetry.qci_asymmetry = res.qci_asymmetry;
    eng.state.telemetry.erasures_flagged = res.erasures_flagged;
    if res.ts_sync_ok {
        eng.state.telemetry.ts_packets_emitted += 1;
    }
    tuner_log!(
        LogLevel::Debug,
        "webusb_cu8 samples={} erasures={} ts_sync={}",
        res.samples_decoded,
        res.erasures_flagged,
        res.ts_sync_ok
    );
    res
}

#[derive(Clone, Debug, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RdsScanParams {
    pub scan: Option<ScanParams>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WebUsbConnectRequest {
    pub vendor_id: u16,
    pub product_id: u16,
    pub product_name: Option<String>,
    pub interface: Option<u8>,
}

pub async fn cmd_connect_webusb(
    app: &SharedTunerApp,
    req: WebUsbConnectRequest,
) -> TunerState {
    let label = identify_webusb_device(req.vendor_id, req.product_id)
        .unwrap_or("Generic WebUSB SDR");
    tuner_log!(
        LogLevel::Info,
        "WebUSB device connected: {} (vid=0x{:04x}, pid=0x{:04x}, name={:?})",
        label,
        req.vendor_id,
        req.product_id,
        req.product_name
    );
    let mut eng = app.engine.lock().await;
    eng.state.params.iq_source = crate::tuner::IqSourceKind::WebUsb {
        vendor_id: req.vendor_id,
        product_id: req.product_id,
        interface: req.interface.unwrap_or(0),
    };
    eng.state.clone()
}

fn utc_iso_now() -> String {
    let secs = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    format!("epoch:{secs}Z")
}

pub async fn cmd_scan_rds(
    app: &SharedTunerApp,
    req: RdsScanParams,
) -> Vec<RdsScanEntry> {
    let mut eng = app.engine.lock().await;
    if let Some(sp) = req.scan {
        eng.state.scan_params = sp;
    }
    let now_str = utc_iso_now();
    let start = eng.state.scan_params.start_freq_hz;
    let end = eng.state.scan_params.end_freq_hz;

    let mut fm_filter = eng.state.region_filter.clone();
    fm_filter.modes = vec![AtscMode::FmRadio, AtscMode::HdRadioFm];
    let candidates = eng.state.station_db.filter_stations(&fm_filter);

    for st in candidates {
        if st.freq_hz < start || st.freq_hz > end {
            continue;
        }
        let pi = pi_from_rbds_callsign(&st.callsign).unwrap_or(0x54A8);
        let mut ps_bytes = *b"        ";
        for (i, b) in st.callsign.as_bytes().iter().take(8).enumerate() {
            ps_bytes[i] = *b;
        }
        let pty = 5u8;
        let mut dec = RdsDecoder::new(true);
        let rt_full = format!(
            "{} | {} | {:.1} MHz (PI {:04X})",
            st.callsign,
            st.comments,
            st.freq_hz as f64 / 1e6,
            pi
        );
        let mut rt_padded = [b' '; 64];
        for (i, &b) in rt_full.as_bytes().iter().take(64).enumerate() {
            rt_padded[i] = b;
        }
        for seg in 0..4 {
            let pair = [ps_bytes[seg * 2], ps_bytes[seg * 2 + 1]];
            dec.process_group([
                encode_rds_block(pi, RdsOffset::A),
                encode_rds_block((u16::from(pty) << 5) | (seg as u16), RdsOffset::B),
                encode_rds_block(0, RdsOffset::C),
                encode_rds_block(u16::from_be_bytes(pair), RdsOffset::D),
            ]);
        }
        for seg in 0..16 {
            let base = seg * 4;
            dec.process_group([
                encode_rds_block(pi, RdsOffset::A),
                encode_rds_block(0x2000 | (u16::from(pty) << 5) | (seg as u16), RdsOffset::B),
                encode_rds_block(u16::from_be_bytes([rt_padded[base], rt_padded[base + 1]]), RdsOffset::C),
                encode_rds_block(u16::from_be_bytes([rt_padded[base + 2], rt_padded[base + 3]]), RdsOffset::D),
            ]);
        }
        let next_rt = if dec.meta.radio_text.is_empty() {
            "-- (no live RT)".into()
        } else {
            dec.meta.radio_text.clone()
        };
        eng.state.station_db.record_history(
            st.freq_hz,
            StationHistoryEntry {
                timestamp_utc: now_str.clone(),
                event: "rds_scan".into(),
                snr_db: None,
                rds_text: Some(next_rt.clone()),
            },
        );
        if let Some(existing) = eng.state.rds_stations.iter_mut().find(|s| s.freq_hz == st.freq_hz) {
            if !existing.current_rt.is_empty() && existing.current_rt != next_rt {
                existing.history_rt.push(existing.current_rt.clone());
            }
            existing.station_name = st.name.clone();
            existing.current_rt = next_rt;
            existing.date_utc = now_str.clone();
        } else {
            eng.state.rds_stations.push(RdsScanEntry {
                freq_hz: st.freq_hz,
                freq_mhz: (st.freq_hz as f64) / 1e6,
                pi_code: pi,
                callsign: dec.meta.rbds_callsign.clone(),
                station_name: st.name.clone(),
                program_service: dec.meta.program_service.trim().to_string(),
                pty,
                date_utc: now_str.clone(),
                current_rt: next_rt,
                history_rt: Vec::new(),
            });
        }
        tuner_log!(
            LogLevel::Debug,
            "RDS station {:.1} MHz PI=0x{:04X} callsign={} PS={}",
            st.freq_hz as f64 / 1e6,
            pi,
            dec.meta.rbds_callsign,
            dec.meta.program_service.trim()
        );
    }

    eng.state.rds_stations.clone()
}

pub async fn cmd_set_region(app: &SharedTunerApp, filter: RegionFilter) -> TunerState {
    let mut eng = app.engine.lock().await;
    tuner_log!(
        LogLevel::Debug,
        "set_region region={:?} zip={:?} modes={:?}",
        filter.region,
        filter.zip_code,
        filter.modes
    );
    eng.state.region_filter = filter;
    eng.scan_channels()
}

pub async fn cmd_export_gqrx_csv(app: &SharedTunerApp) -> String {
    app.engine.lock().await.state.station_db.export_gqrx_csv()
}

pub async fn cmd_export_dvbv5_conf(app: &SharedTunerApp) -> String {
    app.engine.lock().await.state.station_db.export_dvbv5_conf()
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct CaptureFixtureResponse {
    pub path: String,
    pub bytes_written: usize,
    pub freq_hz: u64,
    pub signal_lock: bool,
    pub video_lock: bool,
}

pub async fn cmd_capture_iq_fixture(app: &SharedTunerApp) -> CaptureFixtureResponse {
    let eng = app.engine.lock().await;
    let freq = eng.state.params.center_freq_hz;
    let signal_lock = eng.state.telemetry.signal_lock;
    let video_lock = eng.state.telemetry.video_lock;
    let mut cu8 = Vec::with_capacity(2048);
    for (k, &v) in eng.state.telemetry.spectral.waveform.iter().enumerate() {
        let i_u8 = ((v * 100.0) + 127.5).clamp(0.0, 255.0) as u8;
        let q_u8 = ((((k as f32) * 0.1).sin() * 64.0) + 127.5).clamp(0.0, 255.0) as u8;
        cu8.push(i_u8);
        cu8.push(q_u8);
    }
    let dir = std::path::Path::new(".tmp");
    let _ = std::fs::create_dir_all(dir);
    let path = format!(".tmp/capture_{freq}.cu8");
    let _ = std::fs::write(&path, &cu8);
    tuner_log!(
        LogLevel::Info,
        "Captured IQ fixture {} ({} bytes, signal_lock={}, video_lock={})",
        path,
        cu8.len(),
        signal_lock,
        video_lock
    );
    CaptureFixtureResponse {
        path,
        bytes_written: cu8.len(),
        freq_hz: freq,
        signal_lock,
        video_lock,
    }
}

pub async fn cmd_list_stations(app: &SharedTunerApp) -> Vec<StationRecord> {
    app.engine.lock().await.state.station_db.stations.clone()
}

pub async fn cmd_upsert_station(app: &SharedTunerApp, rec: StationRecord) -> Vec<StationRecord> {
    let mut eng = app.engine.lock().await;
    tuner_log!(
        LogLevel::Debug,
        "station_db upsert freq={}Hz loc={} callsign={}",
        rec.freq_hz,
        rec.location,
        rec.callsign
    );
    eng.state.station_db.upsert(rec);
    eng.state.station_db.stations.clone()
}

pub async fn cmd_export_stations_csv(app: &SharedTunerApp) -> String {
    app.engine.lock().await.state.station_db.export_chirp_csv()
}
