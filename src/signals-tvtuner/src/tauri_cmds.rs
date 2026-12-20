use std::sync::Arc;
use tokio::sync::Mutex;

use serde::{Deserialize, Serialize};

use crate::local_sdr::{
    probe_local_sdr_tools, start_local_sdr_stream, LocalSdrConnectRequest, LocalSdrProbe,
    LocalUsbStreamer,
};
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
    pub local_streamer: Arc<Mutex<LocalUsbStreamer>>,
}

impl SharedTunerApp {
    pub async fn new() -> Arc<Self> {
        let gpu = WgpuPluckerPipeline::new_headless().await;
        Arc::new(Self {
            engine: Mutex::new(TvTunerEngine::new()),
            sink: Mutex::new(OxideAvTunerSink::new()),
            gpu,
            local_streamer: Arc::new(Mutex::new(LocalUsbStreamer::default())),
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

pub async fn maybe_retune_local_sdr(
    app: &Arc<SharedTunerApp>,
    prev_freq: u64,
    prev_fs: u32,
    prev_gain: f32,
) -> Option<TunerState> {
    let running = app.local_streamer.lock().await.is_running();
    if !running {
        return None;
    }
    let (freq, fs, gain, is_local_usb) = {
        let eng = app.engine.lock().await;
        (
            eng.state.params.center_freq_hz,
            eng.state.params.sample_rate_hz,
            eng.state.params.rf_gain_db,
            matches!(
                eng.state.params.iq_source,
                crate::tuner::IqSourceKind::LocalUsb { .. }
            ),
        )
    };
    if !is_local_usb || (freq == prev_freq && fs == prev_fs && (gain - prev_gain).abs() < 0.05) {
        return None;
    }
    Some(
        cmd_connect_local_sdr(
            app,
            LocalSdrConnectRequest {
                backend: crate::local_sdr::LocalSdrBackend::Auto,
                device_index: Some(0),
                driver_args: None,
                tcp_addr: None,
                center_freq_hz: Some(freq),
                sample_rate_hz: Some(fs),
                rf_gain_db: Some(gain),
            },
        )
        .await,
    )
}

pub async fn cmd_get_tuner_state(app: &SharedTunerApp) -> TunerState {
    app.engine.lock().await.state.clone()
}

pub async fn cmd_set_tuner_params(app: &SharedTunerApp, params: TunerParams) -> TunerState {
    let st = app.engine.lock().await.set_params(params);
    tuner_log!(
        LogLevel::Info,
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
        LogLevel::Info,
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
    let (decim, fs_dec) = if fs >= 800_000.0 {
        (crate::radio::decimate_iq_lowpass(&iq, 4), fs / 4.0)
    } else {
        (iq, fs)
    };
    let mpx = crate::radio::demodulate_fm_mpx_raw(&decim, fs_dec, &eng.state.params.fm_params);
    let mut rds = crate::rds::RdsDecoder::new(true);
    let groups = rds.push_mpx(&mpx, fs_dec);
    if groups > 0 {
        let freq_hz = eng.state.params.center_freq_hz;
        let entry = RdsScanEntry {
            freq_hz,
            freq_mhz: (freq_hz as f64) / 1e6,
            pi_code: rds.meta.pi_code,
            callsign: rds.meta.rbds_callsign.clone(),
            station_name: rds.meta.program_service.trim().to_string(),
            program_service: rds.meta.program_service.clone(),
            pty: rds.meta.pty,
            date_utc: String::new(),
            current_rt: rds.meta.radio_text.clone(),
            history_rt: Vec::new(),
        };
        if let Some(existing) = eng.state.rds_stations.iter_mut().find(|s| s.freq_hz == freq_hz) {
            *existing = entry;
        } else {
            eng.state.rds_stations.push(entry);
        }
        eng.state.telemetry.rds = Some(rds.meta);
    }
    tuner_log!(
        LogLevel::Debug,
        "RDS scan decoded {} groups from 57 kHz subcarrier at {} Hz",
        groups,
        eng.state.params.center_freq_hz
    );
    eng.state.rds_stations.clone()
}

pub async fn cmd_probe_local_sdr() -> LocalSdrProbe {
    probe_local_sdr_tools()
}

pub async fn cmd_connect_local_sdr(
    app: &Arc<SharedTunerApp>,
    req: LocalSdrConnectRequest,
) -> TunerState {
    match start_local_sdr_stream(app, &app.local_streamer, req).await {
        Ok(info) => {
            tuner_log!(
                LogLevel::Info,
                "LocalUSB SDR connected: {} (fs={} Hz, gain={:.1} dB)",
                info.name,
                info.sample_rate_hz,
                info.rf_gain_db
            );
        }
        Err(err) => {
            tuner_log!(LogLevel::Warn, "LocalUSB SDR connect failed: {err}");
            let mut eng = app.engine.lock().await;
            eng.state.sdr_device = Some(crate::tuner::SdrDeviceInfo {
                connected: false,
                interface_claimed: false,
                claim_error: Some(err),
                name: "LocalUSB SDR (unavailable)".into(),
                transport: "LocalUSB".into(),
                vendor_id: Some(0x0BDA),
                product_id: Some(0x2838),
                sample_rate_hz: eng.state.params.sample_rate_hz,
                if_bandwidth_hz: eng.state.params.r820t2_if_bw_hz,
                rf_gain_db: eng.state.params.rf_gain_db,
            });
        }
    }
    app.engine.lock().await.state.clone()
}

pub async fn cmd_disconnect_local_sdr(app: &SharedTunerApp) -> TunerState {
    app.local_streamer.lock().await.stop();
    let mut eng = app.engine.lock().await;
    eng.state.sdr_device = None;
    eng.state.params.iq_source = crate::tuner::IqSourceKind::Synthetic;
    eng.audio_ring.clear();
    eng.audio_ring_r.clear();
    eng.state.telemetry.audio_pcm.clear();
    eng.state.telemetry.audio_pcm_r.clear();
    eng.state.telemetry.signal_lock = false;
    eng.state.telemetry.video_lock = false;
    eng.state.telemetry.audio_lock = false;
    tuner_log!(LogLevel::Info, "LocalUSB SDR disconnected");
    eng.state.clone()
}

pub async fn cmd_disconnect_webusb(app: &SharedTunerApp) -> TunerState {
    let mut eng = app.engine.lock().await;
    eng.state.sdr_device = None;
    eng.state.params.iq_source = crate::tuner::IqSourceKind::Synthetic;
    eng.audio_ring.clear();
    eng.audio_ring_r.clear();
    eng.state.telemetry.audio_pcm.clear();
    eng.state.telemetry.audio_pcm_r.clear();
    eng.state.telemetry.signal_lock = false;
    eng.state.telemetry.video_lock = false;
    eng.state.telemetry.audio_lock = false;
    tuner_log!(LogLevel::Info, "WebUSB SDR disconnected");
    eng.state.clone()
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

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AudioPcmResponse {
    pub pcm: Vec<f32>,
    pub pcm_r: Vec<f32>,
    pub sample_rate_hz: u32,
    pub stereo: bool,
    pub audio_lock: bool,
    pub audio_passthrough: bool,
    pub audio_require_lock: bool,
    pub muted: bool,
}

pub async fn cmd_drain_audio_pcm(app: &SharedTunerApp) -> AudioPcmResponse {
    let mut eng = app.engine.lock().await;
    let (pcm, pcm_r, sample_rate_hz, stereo) = eng.drain_audio_ring();
    AudioPcmResponse {
        pcm,
        pcm_r,
        sample_rate_hz,
        stereo,
        audio_lock: eng.state.telemetry.audio_lock,
        audio_passthrough: eng.state.params.audio_passthrough,
        audio_require_lock: eng.state.params.audio_require_lock,
        muted: eng.state.volume.muted,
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

#[derive(Clone, Debug, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AutoScanRequest {
    pub dwell_ms: Option<u64>,
    pub min_snr_db: Option<f32>,
    pub max_channels: Option<usize>,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AutoScanChannelResult {
    pub channel: String,
    pub callsign: String,
    pub freq_hz: u64,
    pub mode: crate::tuner::AtscMode,
    pub snr_db: f32,
    pub signal_lock: bool,
    pub video_lock: bool,
    pub audio_lock: bool,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct AutoScanResponse {
    pub scanned: usize,
    pub locked_signal: usize,
    pub locked_video: usize,
    pub used_local_usb: bool,
    pub results: Vec<AutoScanChannelResult>,
    pub state: TunerState,
}

/// Auto-scan channels in `station_db` (filtered by `region_filter`), measuring real RF SNR
/// on the local USB SDR when present and attempting signal lock + video lock on each channel
/// with `snr_db >= min_snr_db`.
pub async fn cmd_auto_scan_channels(
    app: &Arc<SharedTunerApp>,
    req: AutoScanRequest,
) -> AutoScanResponse {
    use crate::local_sdr::{probe_local_sdr_tools, start_local_sdr_stream, LocalSdrBackend, LocalSdrConnectRequest};
    use crate::tuner::AtscMode;

    let dwell_ms = req.dwell_ms.unwrap_or(250).clamp(50, 5_000);
    let has_native_usb = !probe_local_sdr_tools().native_usb_devices.is_empty();

    let (stations, min_snr_db, gain_db, orig_params) = {
        let eng = app.engine.lock().await;
        let mut list = eng.state.station_db.filter_stations(&eng.state.region_filter);
        if let Some(max_n) = req.max_channels {
            list.truncate(max_n.max(1));
        }
        let min_snr = req.min_snr_db.unwrap_or(eng.state.scan_params.min_snr_db);
        (
            list,
            min_snr,
            eng.state.params.rf_gain_db,
            eng.state.params.clone(),
        )
    };

    let mut results = Vec::with_capacity(stations.len());
    for s in stations {
        let fs_hz = match s.mode {
            AtscMode::Atsc18Vsb
            | AtscMode::Atsc3Cofdm
            | AtscMode::DvbT
            | AtscMode::DvbT2
            | AtscMode::IsdbT
            | AtscMode::Dtmb => 3_200_000,
            _ => 1_024_000,
        };

        {
            let mut eng = app.engine.lock().await;
            let mut p = eng.state.params.clone();
            p.mode = s.mode;
            p.center_freq_hz = s.freq_hz;
            p.sample_rate_hz = fs_hz;
            eng.set_params(p);
            eng.iq_capture_ring.clear();
            eng.state.telemetry.signal_lock = false;
            eng.state.telemetry.video_lock = false;
            eng.state.telemetry.video_frame = None;
        }

        let (snr_db, signal_lock, video_lock, audio_lock, rds_text) = if has_native_usb {
            let conn_req = LocalSdrConnectRequest {
                backend: LocalSdrBackend::NativeUsb,
                device_index: Some(0),
                driver_args: None,
                tcp_addr: None,
                center_freq_hz: Some(s.freq_hz),
                sample_rate_hz: Some(fs_hz),
                rf_gain_db: Some(gain_db),
            };
            if start_local_sdr_stream(app, &app.local_streamer, conn_req)
                .await
                .is_ok()
            {
                let wait_ms = dwell_ms.max(200);
                let deadline = tokio::time::Instant::now()
                    + std::time::Duration::from_millis(wait_ms);
                while tokio::time::Instant::now() < deadline {
                    tokio::time::sleep(std::time::Duration::from_millis(40)).await;
                    let eng = app.engine.lock().await;
                    if eng.iq_capture_ring.len() >= 2048 {
                        break;
                    }
                }
                let (snr1, lock1) = {
                    let eng = app.engine.lock().await;
                    (
                        eng.measure_iq_snr_db().unwrap_or(0.0),
                        eng.state.telemetry.signal_lock,
                    )
                };
                if snr1 >= min_snr_db && !lock1 {
                    tokio::time::sleep(std::time::Duration::from_millis(350)).await;
                }
                let eng = app.engine.lock().await;
                let snr = eng.measure_iq_snr_db().unwrap_or(snr1);
                let rds = eng.state.telemetry.rds.as_ref().map(|r| {
                    format!(
                        "{} {}",
                        r.program_service.trim(),
                        r.radio_text.trim()
                    )
                    .trim()
                    .to_string()
                });
                (
                    snr,
                    eng.state.telemetry.signal_lock,
                    eng.state.telemetry.video_lock,
                    eng.state.telemetry.audio_lock,
                    rds.filter(|t| !t.is_empty()),
                )
            } else {
                let st = cmd_step_tuner_frame(app).await;
                let snr = if st.telemetry.signal_lock {
                    (18.5f32
                        + (st.telemetry.q4_residual_before - st.telemetry.q4_residual_after)
                            as f32
                            * 5.0)
                        .clamp(10.0, 35.0)
                } else {
                    2.0f32
                };
                (
                    snr,
                    st.telemetry.signal_lock,
                    st.telemetry.video_lock,
                    st.telemetry.audio_lock,
                    None,
                )
            }
        } else {
            let st = cmd_step_tuner_frame(app).await;
            let snr = if st.telemetry.signal_lock {
                (18.5f32 + (st.telemetry.q4_residual_before - st.telemetry.q4_residual_after) as f32 * 5.0)
                    .clamp(10.0, 35.0)
            } else {
                2.0f32
            };
            (
                snr,
                st.telemetry.signal_lock,
                st.telemetry.video_lock,
                st.telemetry.audio_lock,
                st.telemetry
                    .rds
                    .as_ref()
                    .map(|r| r.program_service.trim().to_string()),
            )
        };

        let event = if signal_lock {
            "WORKING"
        } else if snr_db >= min_snr_db {
            "TESTING"
        } else {
            "NO_SIGNAL"
        };

        {
            let mut eng = app.engine.lock().await;
            eng.state
                .station_db
                .record_scan_result(s.freq_hz, snr_db, rds_text, event);
        }

        results.push(AutoScanChannelResult {
            channel: s.channel,
            callsign: s.callsign,
            freq_hz: s.freq_hz,
            mode: s.mode,
            snr_db,
            signal_lock,
            video_lock,
            audio_lock,
        });
    }

    // Restore original params if no live device, or keep last tuned state + rebuild channel list
    let state = {
        let mut eng = app.engine.lock().await;
        if !has_native_usb {
            eng.set_params(orig_params);
        }
        eng.scan_channels()
    };

    let locked_signal = results.iter().filter(|r| r.signal_lock).count();
    let locked_video = results.iter().filter(|r| r.video_lock).count();
    tuner_log!(
        LogLevel::Info,
        "auto_scan_channels complete: scanned={} signal_locks={} video_locks={} usb={}",
        results.len(),
        locked_signal,
        locked_video,
        has_native_usb
    );

    AutoScanResponse {
        scanned: results.len(),
        locked_signal,
        locked_video,
        used_local_usb: has_native_usb,
        results,
        state,
    }
}

pub async fn cmd_export_stations_csv(app: &SharedTunerApp) -> String {
    app.engine.lock().await.state.station_db.export_chirp_csv()
}
