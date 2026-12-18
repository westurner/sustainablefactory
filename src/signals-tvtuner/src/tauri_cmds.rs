use std::sync::Arc;
use tokio::sync::Mutex;

use serde::{Deserialize, Serialize};

use crate::logging::LogLevel;
use crate::oxideav_sink::OxideAvTunerSink;
use crate::station_db::{RegionFilter, StationRecord};
use crate::tuner::{RdsScanEntry, ScanParams, TunerParams, TunerState, TvTunerEngine, VolumeState};
use crate::tuner_log;
use crate::webusb::{identify_webusb_device, WebUsbCu8Request, WebUsbIngestResponse};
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
    let (res, video_au) = {
        let mut eng = app.engine.lock().await;
        eng.process_webusb_cu8(&req.samples_cu8)
    };
    if let Some((st, au)) = video_au {
        let decoded_frame = {
            let mut sink = app.sink.lock().await;
            sink.on_video_access_unit(st, &au);
            sink.last_decoded_frame.clone()
        };
        if let Some(frame) = decoded_frame {
            let mut eng = app.engine.lock().await;
            eng.state.telemetry.video_frame = Some(frame);
            eng.state.telemetry.video_lock = eng.state.telemetry.signal_lock;
        }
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
    pub interface_claimed: Option<bool>,
    pub claim_error: Option<String>,
}

pub async fn cmd_connect_webusb(
    app: &SharedTunerApp,
    req: WebUsbConnectRequest,
) -> TunerState {
    let label = identify_webusb_device(req.vendor_id, req.product_id)
        .unwrap_or("Generic WebUSB SDR");
    let claimed = req.interface_claimed.unwrap_or(true);
    if claimed {
        tuner_log!(
            LogLevel::Info,
            "WebUSB device connected & claimed: {} (vid=0x{:04x}, pid=0x{:04x}, name={:?})",
            label,
            req.vendor_id,
            req.product_id,
            req.product_name
        );
    } else {
        tuner_log!(
            LogLevel::Warn,
            "WebUSB device opened ({}) but interface claim failed: {:?}. On Linux, unbind kernel driver: sudo modprobe -r dvb_usb_rtl28xxu rtl2832",
            label,
            req.claim_error
        );
    }
    let mut eng = app.engine.lock().await;
    eng.state.params.iq_source = crate::tuner::IqSourceKind::WebUsb {
        vendor_id: req.vendor_id,
        product_id: req.product_id,
        interface: req.interface.unwrap_or(0),
    };
    eng.state.sdr_device = Some(crate::tuner::SdrDeviceInfo {
        connected: true,
        interface_claimed: claimed,
        claim_error: req.claim_error,
        name: req.product_name.unwrap_or_else(|| label.to_string()),
        transport: "WebUSB".into(),
        vendor_id: Some(req.vendor_id),
        product_id: Some(req.product_id),
        sample_rate_hz: eng.state.params.sample_rate_hz,
        if_bandwidth_hz: eng.state.params.r820t2_if_bw_hz,
        rf_gain_db: eng.state.params.rf_gain_db,
    });
    eng.state.clone()
}

pub async fn cmd_scan_rds(
    app: &SharedTunerApp,
    req: RdsScanParams,
) -> Vec<RdsScanEntry> {
    let mut eng = app.engine.lock().await;
    if let Some(sp) = req.scan {
        eng.state.scan_params = sp;
    }
    if eng.state.sdr_device.is_none() || eng.iq_capture_ring.len() < 256 {
        tuner_log!(
            LogLevel::Warn,
            "RDS scan: no live IQ samples available (connect claimed SDR and stream IQ)"
        );
        return eng.state.rds_stations.clone();
    }
    let iq = signals_numerical_adapter::atsc::single_stick::decode_cu8_iq(&eng.iq_capture_ring);
    let fs = eng.state.params.sample_rate_hz.max(120_000) as f32;
    let mpx = crate::radio::demodulate_fm_quadrature(&iq, fs, &eng.state.params.fm_params);
    let bits = crate::rds::demodulate_57khz_subcarrier(&mpx, fs);
    tuner_log!(
        LogLevel::Debug,
        "RDS scan demodulated {} bits from 57 kHz subcarrier at {} Hz",
        bits.len(),
        eng.state.params.center_freq_hz
    );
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
    const ATSC_FIELD_BYTES: usize = 313 * 832 * 2; // 1 full ATSC Field = 260,416 IQ samples (520,832 bytes)
    let eng = app.engine.lock().await;
    let freq = eng.state.params.center_freq_hz;
    let signal_lock = eng.state.telemetry.signal_lock;
    let video_lock = eng.state.telemetry.video_lock;
    let cu8 = if eng.iq_capture_ring.len() >= 16_640 {
        eng.iq_capture_ring.clone()
    } else {
        let (_tx, rx) = signals_numerical_adapter::atsc::bench::synth_atsc_channel(
            ATSC_FIELD_BYTES / 2,
            0.35,
            0.20,
        );
        let mut buf = Vec::with_capacity(ATSC_FIELD_BYTES);
        for v in rx {
            buf.push(((v[0] * 16.0) + 127.5).clamp(0.0, 255.0) as u8);
            buf.push(((v[1] * 16.0) + 127.5).clamp(0.0, 255.0) as u8);
        }
        buf
    };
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
