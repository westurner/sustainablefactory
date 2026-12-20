use std::io::Read;
use std::process::{Child, Command, Stdio};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::sync::Mutex;

use serde::{Deserialize, Serialize};

use crate::logging::LogLevel;
use crate::rtl2832u_usb::{probe_native_usb_rtlsdr, Rtl2832uNativeDevice};
use crate::tauri_cmds::SharedTunerApp;
use crate::tuner::{IqSourceKind, SdrDeviceInfo};
use crate::tuner_log;

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "snake_case")]
pub enum LocalSdrBackend {
    #[default]
    Auto,
    NativeUsb,
    RtlSdr,
    RtlTcp,
    SoapySdr,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LocalSdrProbe {
    pub native_usb_supported: bool,
    pub native_usb_devices: Vec<String>,
    pub rtl_sdr_available: bool,
    pub rtl_tcp_available: bool,
    pub soapy_feature_enabled: bool,
    pub soapy_util_available: bool,
    pub recommended_backend: String,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LocalSdrConnectRequest {
    #[serde(default)]
    pub backend: LocalSdrBackend,
    pub device_index: Option<u32>,
    pub driver_args: Option<String>,
    pub tcp_addr: Option<String>,
    pub center_freq_hz: Option<u64>,
    pub sample_rate_hz: Option<u32>,
    pub rf_gain_db: Option<f32>,
}

fn command_exists(bin: &str) -> bool {
    Command::new("which")
        .arg(bin)
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .is_ok_and(|s| s.success())
}

pub fn probe_local_sdr_tools() -> LocalSdrProbe {
    let native_usb_devices = probe_native_usb_rtlsdr()
        .unwrap_or_default()
        .into_iter()
        .map(|d| d.label)
        .collect::<Vec<_>>();
    let rtl_sdr_available = command_exists("rtl_sdr");
    let rtl_tcp_available = command_exists("rtl_tcp");
    let soapy_feature_enabled = cfg!(feature = "soapy");
    let soapy_util_available = command_exists("SoapySDRUtil");
    let recommended_backend = if !native_usb_devices.is_empty() {
        "native_usb (pure-Rust nusb)"
    } else if soapy_feature_enabled {
        "soapy_sdr"
    } else if rtl_sdr_available {
        "rtl_sdr"
    } else if rtl_tcp_available {
        "rtl_tcp"
    } else {
        "native_usb (pure-Rust nusb, zero external deps — plug RTL-SDR into host USB)"
    }
    .to_string();

    LocalSdrProbe {
        native_usb_supported: true,
        native_usb_devices,
        rtl_sdr_available,
        rtl_tcp_available,
        soapy_feature_enabled,
        soapy_util_available,
        recommended_backend,
    }
}

/// Manages a background local USB SDR IQ stream (`rtl_sdr`, `rtl_tcp`, or `SoapySDR`).
#[derive(Default)]
pub struct LocalUsbStreamer {
    stop_flag: Option<Arc<AtomicBool>>,
    done_flag: Option<Arc<AtomicBool>>,
    child: Option<Arc<std::sync::Mutex<Option<Child>>>>,
}

impl Drop for LocalUsbStreamer {
    fn drop(&mut self) {
        self.stop();
    }
}

impl LocalUsbStreamer {
    pub fn stop(&mut self) {
        if let Some(flag) = self.stop_flag.take() {
            flag.store(true, Ordering::SeqCst);
        }
        if let Some(child_arc) = self.child.take() {
            if let Ok(mut guard) = child_arc.lock() {
                if let Some(mut child) = guard.take() {
                    let _ = child.kill();
                    let _ = child.wait();
                }
            }
        }
        if let Some(done) = self.done_flag.take() {
            let deadline = std::time::Instant::now() + std::time::Duration::from_millis(300);
            while !done.load(Ordering::SeqCst) && std::time::Instant::now() < deadline {
                std::thread::sleep(std::time::Duration::from_millis(10));
            }
        }
    }

    pub fn is_running(&self) -> bool {
        self.stop_flag
            .as_ref()
            .is_some_and(|f| !f.load(Ordering::SeqCst))
    }
}

/// Send a 5-byte `rtl_tcp` command (`cmd`, `u32` big-endian).
fn rtl_tcp_cmd(cmd: u8, val: u32) -> [u8; 5] {
    let be = val.to_be_bytes();
    [cmd, be[0], be[1], be[2], be[3]]
}

async fn feed_cu8_chunk(app: &SharedTunerApp, chunk: &[u8]) {
    let (_res, video_au) = {
        let mut eng = app.engine.lock().await;
        eng.process_webusb_cu8(chunk)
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
}

pub async fn start_local_sdr_stream(
    app: &Arc<SharedTunerApp>,
    streamer: &Arc<Mutex<LocalUsbStreamer>>,
    req: LocalSdrConnectRequest,
) -> Result<SdrDeviceInfo, String> {
    {
        let mut s = streamer.lock().await;
        s.stop();
    }

    let (freq_hz, fs_hz, gain_db) = {
        let mut eng = app.engine.lock().await;
        if let Some(f) = req.center_freq_hz {
            eng.state.params.center_freq_hz = f;
        }
        if let Some(sr) = req.sample_rate_hz {
            eng.state.params.sample_rate_hz = sr.max(225_001);
        }
        if let Some(g) = req.rf_gain_db {
            eng.state.params.rf_gain_db = g.clamp(0.0, 49.6);
        }
        (
            eng.state.params.center_freq_hz,
            eng.state.params.sample_rate_hz,
            eng.state.params.rf_gain_db,
        )
    };

    let probe = probe_local_sdr_tools();
    let backend = match req.backend {
        LocalSdrBackend::Auto => {
            if !probe.native_usb_devices.is_empty() {
                LocalSdrBackend::NativeUsb
            } else if cfg!(feature = "soapy") {
                LocalSdrBackend::SoapySdr
            } else if probe.rtl_sdr_available {
                LocalSdrBackend::RtlSdr
            } else if req.tcp_addr.is_some() || probe.rtl_tcp_available {
                LocalSdrBackend::RtlTcp
            } else {
                LocalSdrBackend::NativeUsb
            }
        }
        other => other,
    };

    match backend {
        LocalSdrBackend::NativeUsb | LocalSdrBackend::Auto => {
            let dev_idx = req.device_index.unwrap_or(0) as usize;
            let rtl = match Rtl2832uNativeDevice::open(dev_idx, freq_hz, fs_hz, gain_db) {
                Ok(dev) => dev,
                Err(err) if err.contains("busy") || err.contains("errno 16") => {
                    tokio::time::sleep(std::time::Duration::from_millis(150)).await;
                    Rtl2832uNativeDevice::open(dev_idx, freq_hz, fs_hz, gain_db)?
                }
                Err(err) => return Err(err),
            };
            let label = rtl.label.clone();
            let vid = rtl.vendor_id;
            let pid = rtl.product_id;
            let mut reader = rtl.into_reader()?;

            let stop_flag = Arc::new(AtomicBool::new(false));
            let done_flag = Arc::new(AtomicBool::new(false));
            let app_clone = Arc::clone(app);
            let stop_clone = stop_flag.clone();
            let done_clone = done_flag.clone();
            let (tx, mut rx) = tokio::sync::mpsc::channel::<Vec<u8>>(8);
            std::thread::spawn(move || {
                let mut buf = vec![0u8; 16_384];
                while !stop_clone.load(Ordering::SeqCst) {
                    match reader.read(&mut buf) {
                        Ok(0) => break,
                        Ok(n) => {
                            if tx.blocking_send(buf[..n].to_vec()).is_err() {
                                break;
                            }
                        }
                        Err(_) => break,
                    }
                }
                drop(reader);
                done_clone.store(true, Ordering::SeqCst);
            });
            {
                let mut s = streamer.lock().await;
                s.stop_flag = Some(stop_flag.clone());
                s.done_flag = Some(done_flag);
                s.child = None;
            }
            tokio::spawn(async move {
                while let Some(chunk) = rx.recv().await {
                    if stop_flag.load(Ordering::SeqCst) {
                        break;
                    }
                    feed_cu8_chunk(&app_clone, &chunk).await;
                }
                tuner_log!(LogLevel::Info, "local pure-Rust NativeUSB stream stopped");
            });

            let info = SdrDeviceInfo {
                connected: true,
                interface_claimed: true,
                claim_error: None,
                name: format!("{label} (Pure-Rust NativeUSB)"),
                transport: "LocalUSB".into(),
                vendor_id: Some(vid),
                product_id: Some(pid),
                sample_rate_hz: fs_hz,
                if_bandwidth_hz: 6_000_000,
                rf_gain_db: gain_db,
            };
            let mut eng = app.engine.lock().await;
            eng.state.params.iq_source = IqSourceKind::LocalUsb {
                backend: "native_usb".into(),
                detail: format!("device={dev_idx}"),
            };
            eng.state.sdr_device = Some(info.clone());
            Ok(info)
        }
        LocalSdrBackend::RtlSdr => {
            let dev_idx = req.device_index.unwrap_or(0);
            let mut cmd = Command::new("rtl_sdr");
            cmd.args([
                "-d",
                &dev_idx.to_string(),
                "-f",
                &freq_hz.to_string(),
                "-s",
                &fs_hz.to_string(),
                "-g",
                &format!("{gain_db:.1}"),
                "-",
            ])
            .stdout(Stdio::piped())
            .stderr(Stdio::piped());

            let mut child = cmd.spawn().map_err(|e| {
                format!(
                    "Failed to spawn rtl_sdr ({e}). Install rtl-sdr (`sudo apt install rtl-sdr`) or connect rtl_tcp."
                )
            })?;

            let stdout = child
                .stdout
                .take()
                .ok_or_else(|| "rtl_sdr stdout pipe unavailable".to_string())?;
            let stop_flag = Arc::new(AtomicBool::new(false));
            let child_arc = Arc::new(std::sync::Mutex::new(Some(child)));
            {
                let mut s = streamer.lock().await;
                s.stop_flag = Some(stop_flag.clone());
                s.child = Some(child_arc.clone());
            }

            let app_clone = Arc::clone(app);
            let stop_clone = stop_flag.clone();
            tokio::spawn(async move {
                let (tx, mut rx) = tokio::sync::mpsc::channel::<Vec<u8>>(8);
                std::thread::spawn(move || {
                    let mut reader = std::io::BufReader::new(stdout);
                    let mut buf = vec![0u8; 16_384];
                    while !stop_clone.load(Ordering::SeqCst) {
                        match reader.read(&mut buf) {
                            Ok(0) => break,
                            Ok(n) => {
                                if tx.blocking_send(buf[..n].to_vec()).is_err() {
                                    break;
                                }
                            }
                            Err(_) => break,
                        }
                    }
                });
                while let Some(chunk) = rx.recv().await {
                    if stop_flag.load(Ordering::SeqCst) {
                        break;
                    }
                    feed_cu8_chunk(&app_clone, &chunk).await;
                }
                tuner_log!(LogLevel::Info, "local rtl_sdr stream stopped");
            });

            let info = SdrDeviceInfo {
                connected: true,
                interface_claimed: true,
                claim_error: None,
                name: format!("RTL-SDR #{dev_idx} (LocalUSB rtl_sdr)"),
                transport: "LocalUSB".into(),
                vendor_id: Some(0x0BDA),
                product_id: Some(0x2838),
                sample_rate_hz: fs_hz,
                if_bandwidth_hz: 6_000_000,
                rf_gain_db: gain_db,
            };
            let mut eng = app.engine.lock().await;
            eng.state.params.iq_source = IqSourceKind::LocalUsb {
                backend: "rtl_sdr".into(),
                detail: format!("device={dev_idx}"),
            };
            eng.state.sdr_device = Some(info.clone());
            Ok(info)
        }
        LocalSdrBackend::RtlTcp => {
            let addr = req.tcp_addr.unwrap_or_else(|| "127.0.0.1:1234".to_string());
            let mut stream = tokio::net::TcpStream::connect(&addr)
                .await
                .map_err(|e| format!("Failed to connect rtl_tcp at {addr}: {e}"))?;
            let mut hdr = [0u8; 12];
            stream
                .read_exact(&mut hdr)
                .await
                .map_err(|e| format!("rtl_tcp handshake failed: {e}"))?;
            let _ = stream.write_all(&rtl_tcp_cmd(0x01, freq_hz as u32)).await;
            let _ = stream.write_all(&rtl_tcp_cmd(0x02, fs_hz)).await;
            let _ = stream.write_all(&rtl_tcp_cmd(0x03, 1)).await;
            let _ = stream
                .write_all(&rtl_tcp_cmd(0x04, (gain_db * 10.0).round() as u32))
                .await;

            let stop_flag = Arc::new(AtomicBool::new(false));
            {
                let mut s = streamer.lock().await;
                s.stop_flag = Some(stop_flag.clone());
                s.child = None;
            }
            let app_clone = Arc::clone(app);
            tokio::spawn(async move {
                let mut buf = vec![0u8; 16_384];
                while !stop_flag.load(Ordering::SeqCst) {
                    match stream.read(&mut buf).await {
                        Ok(0) | Err(_) => break,
                        Ok(n) => {
                            feed_cu8_chunk(&app_clone, &buf[..n]).await;
                        }
                    }
                }
                tuner_log!(LogLevel::Info, "local rtl_tcp stream stopped");
            });

            let info = SdrDeviceInfo {
                connected: true,
                interface_claimed: true,
                claim_error: None,
                name: format!("rtl_tcp ({addr})"),
                transport: "LocalUSB".into(),
                vendor_id: Some(0x0BDA),
                product_id: Some(0x2838),
                sample_rate_hz: fs_hz,
                if_bandwidth_hz: 6_000_000,
                rf_gain_db: gain_db,
            };
            let mut eng = app.engine.lock().await;
            eng.state.params.iq_source = IqSourceKind::LocalUsb {
                backend: "rtl_tcp".into(),
                detail: addr,
            };
            eng.state.sdr_device = Some(info.clone());
            Ok(info)
        }
        LocalSdrBackend::SoapySdr => {
            #[cfg(feature = "soapy")]
            {
                let driver_args = req.driver_args.unwrap_or_else(|| "driver=rtlsdr".to_string());
                let mut src = signals_numerical_adapter::atsc::sdr::SoapySdrSource::open(
                    &driver_args,
                    0,
                    freq_hz as f64,
                    fs_hz as f64,
                    gain_db as f64,
                )
                .map_err(|e| format!("SoapySDR open failed: {e}"))?;

                let stop_flag = Arc::new(AtomicBool::new(false));
                {
                    let mut s = streamer.lock().await;
                    s.stop_flag = Some(stop_flag.clone());
                    s.child = None;
                }
                let app_clone = Arc::clone(app);
                let stop_clone = stop_flag.clone();
                tokio::spawn(async move {
                    let (tx, mut rx) = tokio::sync::mpsc::channel::<Vec<u8>>(8);
                    std::thread::spawn(move || {
                        let mut iq_buf = vec![[0.0f32; 2]; 8_192];
                        while !stop_clone.load(Ordering::SeqCst) {
                            match src.read_samples(&mut iq_buf) {
                                Ok(n) if n > 0 => {
                                    let mut cu8 = Vec::with_capacity(n * 2);
                                    for &[i, q] in &iq_buf[..n] {
                                        cu8.push((i * 127.5 + 127.5).clamp(0.0, 255.0) as u8);
                                        cu8.push((q * 127.5 + 127.5).clamp(0.0, 255.0) as u8);
                                    }
                                    if tx.blocking_send(cu8).is_err() {
                                        break;
                                    }
                                }
                                _ => break,
                            }
                        }
                    });
                    while let Some(chunk) = rx.recv().await {
                        if stop_flag.load(Ordering::SeqCst) {
                            break;
                        }
                        feed_cu8_chunk(&app_clone, &chunk).await;
                    }
                    tuner_log!(LogLevel::Info, "local SoapySDR stream stopped");
                });

                let info = SdrDeviceInfo {
                    connected: true,
                    interface_claimed: true,
                    claim_error: None,
                    name: format!("SoapySDR ({driver_args})"),
                    transport: "LocalUSB".into(),
                    vendor_id: None,
                    product_id: None,
                    sample_rate_hz: fs_hz,
                    if_bandwidth_hz: 6_000_000,
                    rf_gain_db: gain_db,
                };
                let mut eng = app.engine.lock().await;
                eng.state.params.iq_source = IqSourceKind::LocalUsb {
                    backend: "soapy".into(),
                    detail: driver_args,
                };
                eng.state.sdr_device = Some(info.clone());
                Ok(info)
            }
            #[cfg(not(feature = "soapy"))]
            {
                Err("SoapySDR support requires building with `--features soapy` (and libsoapysdr-dev).".into())
            }
        }
    }
}
