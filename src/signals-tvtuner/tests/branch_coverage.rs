use axum::body::Body;
use http::{Request, StatusCode};
use tower::ServiceExt;

use signals_numerical_adapter::atsc::cmaf_demux::OxideAvMediaSink;
use signals_tvtuner::dab::{
    dab_band3_freq_hz, decode_dab_frame, demodulate_dqpsk_symbol, detect_dab_null_symbol,
    DabCodec, DabMode, DabParams,
};
use signals_tvtuner::dtmb::{
    decode_dtmb_frame, detect_dtmb_pn_header, dtmb_uhf_channel_freq_hz,
    generate_dtmb_pn_sequence, synth_dtmb_tds_frame_iq, DtmbParams, DtmbPnMode,
};
use signals_tvtuner::dvbt::{
    decode_dvbt_frame, detect_ofdm_cyclic_prefix_lock, dvbt_uhf_channel_freq_hz, DvbFftSize,
    DvbParams, DvbStandard,
};
use signals_tvtuner::hd_radio::{decode_hd_radio_frame, HdRadioMode, HdRadioParams};
use signals_tvtuner::isdbt::{
    decode_isdbt_frame, isdbt_uhf_channel_freq_hz, IsdbTLayer, IsdbTMode, IsdbTParams,
};
use signals_tvtuner::oxideav_sink::OxideAvTunerSink;
use signals_tvtuner::radio::{
    demodulate_am_envelope, demodulate_fm_quadrature, AmDemodParams, FmDemodParams,
};
use signals_tvtuner::rds::{
    decode_rds_block, demodulate_57khz_subcarrier, encode_rds_block, pi_from_rbds_callsign,
    rbds_callsign_from_pi, RdsDecoder, RdsOffset,
};
use signals_tvtuner::logging::{
    current_log_level, init_log_from_env, log_enabled, parse_log_level, set_log_level, LogLevel,
};
use signals_tvtuner::server::build_tauri_web_router;
use signals_tvtuner::station_db::{RegionFilter, StationDatabase, StationRecord};
use signals_tvtuner::tauri_cmds::{cmd_scan_channels, SharedTunerApp};
use signals_tvtuner::tuner::{
    atsc_rf_channel_freq_hz, AtscMode, CaptureMode, IqSourceKind, TunerParams, TvTunerEngine,
};
use signals_tvtuner::tuner_log;
use signals_tvtuner::webusb::{identify_webusb_device, ingest_webusb_cu8};
use signals_tvtuner::wgpu_pipeline::{Plucker6Gpu, WgpuPluckerPipeline};

#[test]
fn test_tuner_all_freq_bands_clamping_and_modes() {
    assert_eq!(atsc_rf_channel_freq_hz(2), 57_000_000);
    assert_eq!(atsc_rf_channel_freq_hz(5), 79_000_000);
    assert_eq!(atsc_rf_channel_freq_hz(7), 177_000_000);
    assert_eq!(atsc_rf_channel_freq_hz(14), 473_000_000);
    assert_eq!(atsc_rf_channel_freq_hz(99), 503_000_000);

    let mut engine = TvTunerEngine::default();
    engine.set_audio_track(2);
    assert_eq!(engine.state.volume.audio_track, 2);

    let miss = engine.tune_channel(44, None, None);
    assert_eq!(miss.active_channel.callsign, "CH-44");

    engine.state.sdr_device = Some(signals_tvtuner::tuner::SdrDeviceInfo {
        connected: true,
        interface_claimed: true,
        claim_error: None,
        name: "Test SDR".into(),
        transport: "Test".into(),
        vendor_id: None,
        product_id: None,
        sample_rate_hz: 3_200_000,
        if_bandwidth_hz: 6_000_000,
        rf_gain_db: 28.0,
    });
    engine.state.region_filter.region = "NOMATCH".into();
    engine.state.channels[0].snr_db = 10.0;
    engine.state.channels[1].snr_db = 24.0;
    let scanned = engine.scan_channels();
    assert!(!scanned.channels[0].locked);
    assert!(scanned.channels[1].locked);
    engine.state.region_filter.region = "USA".into();
    let usa_scanned = engine.scan_channels();
    assert!(usa_scanned.channels.len() >= 7);
    engine.state.sdr_device = None;

    let mut p = TunerParams::default();
    p.bandwidth_hz = 0;
    p.capture_mode = CaptureMode::SingleStickAliased;
    p.sample_rate_hz = 0;
    p.r820t2_if_bw_hz = 1_000_000;
    let s1 = engine.set_params(p);
    assert_eq!(s1.params.bandwidth_hz, 6_000_000);
    assert_eq!(s1.params.sample_rate_hz, 3_200_000);
    assert_eq!(s1.params.r820t2_if_bw_hz, 6_000_000);

    let mut p2 = TunerParams::default();
    p2.capture_mode = CaptureMode::Wideband;
    p2.sample_rate_hz = 3_200_000;
    p2.iq_source = IqSourceKind::Synthetic;
    let s2 = engine.set_params(p2);
    assert_eq!(s2.params.sample_rate_hz, 6_144_000);

    for mode in [
        AtscMode::DvbT,
        AtscMode::Dab,
        AtscMode::AmRadio,
        AtscMode::HdRadioAm,
        AtscMode::Atsc3Cofdm,
    ] {
        let mut pm = TunerParams::default();
        pm.mode = mode;
        engine.state.active_channel.virtual_minor = 0;
        engine.set_params(pm);
        engine.step_frame(false);
    }

    let mut pm_fm = TunerParams::default();
    pm_fm.mode = AtscMode::FmRadio;
    pm_fm.rds_enabled = false;
    engine.set_params(pm_fm);
    let st_fm = engine.step_frame(false);
    assert!(st_fm.telemetry.signal_lock);
    assert!(!st_fm.telemetry.video_lock);
    assert!(st_fm.telemetry.rds.is_none());
    assert!(!st_fm.telemetry.spectral.waveform.is_empty());
    assert_eq!(st_fm.telemetry.spectral.spectrum_db.len(), 64);
    assert!(st_fm.telemetry.video_frame.is_none());

    let mut p_atsc = TunerParams::default();
    p_atsc.mode = AtscMode::Atsc18Vsb;
    engine.set_params(p_atsc);
    let st_atsc = engine.step_frame(false);
    assert!(st_atsc.telemetry.signal_lock);
    assert!(!st_atsc.telemetry.video_lock);
    assert!(st_atsc.telemetry.video_frame.is_none());

    // TS Demuxer PAT -> PMT -> Video PES + BT.709 YUV420p -> RGBA8
    let es_payload = [0x00u8, 0x00, 0x01, 0xB3, 0x12, 0x34];
    let pkts = signals_tvtuner::ts_demux::synth_pat_pmt_pes_ts_packets(&es_payload);
    let mut demux = signals_tvtuner::ts_demux::TsDemuxer::new();
    for p in &pkts {
        demux.push_ts_packet(p);
    }
    assert!(demux.is_pat_pmt_locked());
    assert_eq!(demux.video_pid, Some(0x0031));
    assert_eq!(demux.audio_pid, Some(0x0034));
    let (st, au) = demux.flush_video_pes().expect("PES access unit");
    assert_eq!(st, 0x02);
    assert_eq!(&au[..es_payload.len()], &es_payload);

    let rgba = signals_tvtuner::oxideav_sink::yuv420p_to_rgba8(
        &[128u8; 4],
        &[128u8; 1],
        &[128u8; 1],
        2,
        2,
    );
    assert_eq!(rgba.len(), 16);

    // MPEG-2 Video Sequence Header (0xB3, 160x90) + Picture (0x00) + Slice (0x01) -> DecodedVideoFrame + video_lock
    let mpeg2_au = [
        0x00u8, 0x00, 0x01, 0xB3, 0x0A, 0x00, 0x5A, 0x13, 0x80, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00,
        0x01, 0x01, 0xAA, 0xBB, 0xCC,
    ];
    let mut sink2 = OxideAvTunerSink::new();
    sink2.on_video_access_unit(0x02, &mpeg2_au);
    assert_eq!(sink2.video_frames_decoded, 1);
    let df = sink2.last_decoded_frame.expect("decoded MPEG-2 frame");
    assert_eq!(df.width, 160);
    assert_eq!(df.height, 90);
    assert_eq!(df.pixels_rgba.len(), 160 * 90 * 4);

    for vmode in [
        signals_tvtuner::tuner::VideoDisplayMode::Bt709ColorBars,
        signals_tvtuner::tuner::VideoDisplayMode::RawByteRasterizer,
    ] {
        let mut pv = TunerParams::default();
        pv.video_display_mode = vmode;
        engine.set_params(pv);
        engine.state.telemetry.frames_processed = 50_000;
        assert!(engine.step_frame(false).telemetry.video_frame.is_some());
    }
}

#[test]
fn test_rds_all_offsets_groups_and_errors() {
    assert_eq!(RdsOffset::Cp.word(), 0x350);
    assert_eq!(rbds_callsign_from_pi(0x0001), "PI-0001");

    let mut rds = RdsDecoder::default();
    assert!(!rds.process_group([0, 0, 0, 0]));
    let a = encode_rds_block(0x1000, RdsOffset::A);
    assert!(!rds.process_group([a, 0, 0, 0]));
    let b0 = encode_rds_block(0x0000, RdsOffset::B);
    assert!(!rds.process_group([a, b0, 0, 0]));
    let c = encode_rds_block(0x0000, RdsOffset::C);
    assert!(!rds.process_group([a, b0, c, 0]));

    let b2b = encode_rds_block(0x2800, RdsOffset::B);
    let cp = encode_rds_block(0x0000, RdsOffset::Cp);
    let d = encode_rds_block(u16::from_be_bytes(*b"AB"), RdsOffset::D);
    assert!(rds.process_group([a, b2b, cp, d]));
    assert_eq!(rds.meta.radio_text, "AB");

    let b5 = encode_rds_block(0x5000, RdsOffset::B);
    assert!(rds.process_group([a, b5, c, d]));

    assert!(demodulate_57khz_subcarrier(&[], 228_000.0).is_empty());
    assert!(demodulate_57khz_subcarrier(&[0.1; 100], 100_000.0).is_empty());
    let bits = demodulate_57khz_subcarrier(&[0.5; 250], 228_000.0);
    assert!(!bits.is_empty());
    assert!(decode_rds_block(a, RdsOffset::A).is_some());
}

#[test]
fn test_dab_dtmb_isdbt_dvbt_hd_radio_and_oxideav_branches() {
    for b in ["5A", "5B", "5C", "5D", "10B", "11D", "12A", "12B", "12C", "12D", "13F"] {
        assert!(dab_band3_freq_hz(b) > 0);
    }
    assert_eq!(detect_dab_null_symbol(&[], 16), None);
    assert_eq!(detect_dab_null_symbol(&[[0.0, 0.0]; 32], 16), None);
    assert_eq!(detect_dab_null_symbol(&[[1.0, 0.0]; 32], 16), None);
    let mut dip_zero = vec![[0.0, 0.0]; 16];
    dip_zero.extend(std::iter::repeat_n([1.0, 0.0], 32));
    assert_eq!(detect_dab_null_symbol(&dip_zero, 16), Some(0));

    let dibits = demodulate_dqpsk_symbol(
        &[[1.0, 0.0], [1.0, 0.0], [1.0, 0.0], [1.0, 0.0]],
        &[[1.0, 1.0], [1.0, -1.0], [-1.0, 1.0], [-1.0, -1.0]],
    );
    assert_eq!(dibits, vec![0b00, 0b01, 0b10, 0b11]);
    let dab_short = decode_dab_frame(&[[1.0, 0.0]; 8], &DabParams {
        codec: DabCodec::DabMp2,
        tx_mode: DabMode::ModeII,
        subchannel_id: 1,
        ensemble_block: "5A".into(),
    }, "SHORT");
    assert!(!dab_short.locked);

    assert_eq!(dtmb_uhf_channel_freq_hz(99), 474_000_000);
    assert_eq!(DtmbPnMode::Pn595.len(), 595);
    assert_eq!(DtmbPnMode::Pn945.len(), 945);
    assert_eq!(detect_dtmb_pn_header(&[], &[1.0]), (None, 0.0));
    assert_eq!(detect_dtmb_pn_header(&[[1.0, 0.0]; 16], &[0.0; 4]), (None, 0.0));
    let pn = generate_dtmb_pn_sequence(32);
    let dtmb_noise = vec![[0.1, 0.1]; 64];
    assert!(detect_dtmb_pn_header(&dtmb_noise, &pn).0.is_none());
    let _ = synth_dtmb_tds_frame_iq(32, 32);
    let dtmb_un = decode_dtmb_frame(&[[0.0, 0.0]; 16], &DtmbParams::default());
    assert!(!dtmb_un.locked);

    assert_eq!(isdbt_uhf_channel_freq_hz(99), 473_142_857);
    assert_eq!(IsdbTMode::Mode2.n_fft(), 4096);
    assert_eq!(IsdbTMode::Mode3.n_fft(), 8192);
    let isdb_un = decode_isdbt_frame(&[[0.0, 0.0]; 16], &IsdbTParams {
        tx_mode: IsdbTMode::Mode1,
        guard_interval_denom: 8,
        one_seg_only: true,
        active_layer: IsdbTLayer::LayerA,
    });
    assert_eq!(isdb_un.segments_active, 1);
    assert!(!isdb_un.locked);

    assert_eq!(dvbt_uhf_channel_freq_hz(99), 474_000_000);
    assert_eq!(DvbFftSize::Fft4k.n_fft(), 4096);
    assert_eq!(DvbFftSize::Fft16k.n_fft(), 16384);
    assert_eq!(DvbFftSize::Fft32k.n_fft(), 32768);
    assert_eq!(detect_ofdm_cyclic_prefix_lock(&[], 64, 8, 1e6), (0.0, 0.0));
    let dvb_un = decode_dvbt_frame(&[[0.0, 0.0]; 16], 1e6, &DvbParams {
        standard: DvbStandard::DvbT,
        fft_size: DvbFftSize::Fft2k,
        guard_interval_denom: 8,
        bandwidth_hz: 8_000_000,
        plp_id: 0,
    });
    assert!(!dvb_un.locked);

    let hd_un = decode_hd_radio_frame(&[[0.0, 0.0]; 64], 500_000.0, &HdRadioParams {
        hd_mode: HdRadioMode::AmIboc,
        program_id: 0,
        blend_to_analog: true,
    }, "AM-HD");
    assert!(!hd_un.digital_lock);

    assert!(demodulate_am_envelope(&[], &AmDemodParams::default()).is_empty());
    let am_th = demodulate_am_envelope(&[[0.1, 0.0], [0.8, 0.0]], &AmDemodParams {
        modulation_index: 0.8,
        audio_bw_hz: 5000.0,
        crystal_threshold: 0.3,
    });
    assert_eq!(am_th.len(), 2);
    assert_eq!(demodulate_fm_quadrature(&[[1.0, 0.0]], 48_000.0, &FmDemodParams::default()), vec![0.0]);

    let mut sink = OxideAvTunerSink::default();
    sink.on_ac4_frame(&[]).unwrap();
    sink.on_ac4_frame(&[0xAC, 0x40, 0x00, 0x00]).unwrap();
    assert_eq!(sink.audio_frames_decoded, 2);
}

#[tokio::test]
async fn test_capture_569_replay_313_segments() {
    let cap569 = std::path::Path::new(".tmp/capture_569000000.cu8");
    if cap569.exists() {
        let raw = std::fs::read(cap569).unwrap();
        assert_eq!(raw.len(), 520_832);
        let app569 = SharedTunerApp::new().await;
        for chunk in raw.chunks(832 * 2) {
            let r = signals_tvtuner::tauri_cmds::cmd_ingest_webusb_cu8(
                &app569,
                signals_tvtuner::webusb::WebUsbCu8Request {
                    samples_cu8: chunk.to_vec(),
                },
            )
            .await;
            assert!(r.ts_sync_ok);
        }
        let st569 = signals_tvtuner::tauri_cmds::cmd_get_tuner_state(&app569).await;
        assert_eq!(st569.telemetry.ts_packets_emitted, 313);
        assert!(st569.telemetry.signal_lock);
    }
}

#[tokio::test]
async fn test_wgpu_fallback_and_all_axum_routes() {
    let gpu_cpu = WgpuPluckerPipeline::new_with_fallback(true).await;
    assert!(!gpu_cpu.is_gpu_active());
    let mut empty: [Plucker6Gpu; 0] = [];
    gpu_cpu.project_batch(&mut empty);
    let mut one = [Plucker6Gpu::default()];
    gpu_cpu.project_batch(&mut one);

    let app = SharedTunerApp::new().await;
    let _ = cmd_scan_channels(&app).await;
    let router = build_tauri_web_router(app);

    let routes: &[(&str, &str, &str)] = &[
        ("GET", "/", ""),
        ("GET", "/app.js", ""),
        ("GET", "/favicon.ico", ""),
        ("GET", "/api/state", ""),
        ("GET", "/api/logs", ""),
        ("GET", "/api/stations", ""),
        ("GET", "/api/stations/export.csv", ""),
        ("GET", "/api/stations/export/gqrx.csv", ""),
        ("GET", "/api/stations/export/dvbv5.conf", ""),
        ("POST", "/api/region", r#"{"region":"Knoxville, TN","zipCode":"37902","modes":["wx_radio","fm_radio"]}"#),
        ("POST", "/api/capture", "{}"),
        ("POST", "/api/logs/clear", "{}"),
        ("POST", "/api/scan", "{}"),
        ("POST", "/api/scan/rds", "{}"),
        ("POST", "/api/tune", r#"{"rfChannel":19,"virtualMajor":19,"virtualMinor":1}"#),
        ("POST", "/api/volume", r#"{"volume":0.5}"#),
        ("POST", "/api/mute", "{}"),
        ("POST", "/api/step", "{}"),
        ("POST", "/api/webusb/connect", r#"{"vendorId":3034,"productId":10296,"productName":"RTL2838UHIDIR"}"#),
        ("POST", "/api/terminal", r#"{"command":"/help"}"#),
        ("POST", "/api/terminal", r#"{"command":"/status"}"#),
        ("POST", "/api/terminal", r#"{"command":"/scan-rds"}"#),
        ("POST", "/api/terminal", r#"{"command":"/db list"}"#),
        ("POST", "/api/terminal", r#"{"command":"/db lookup 101.1"}"#),
        ("POST", "/api/terminal", r#"{"command":"/db add 99.5 KNEW New Station"}"#),
        ("POST", "/api/terminal", r#"{"command":"/log debug"}"#),
    ];
    for &(method, uri, body) in routes {
        let req = Request::builder()
            .method(method)
            .uri(uri)
            .header("content-type", "application/json")
            .body(Body::from(body.to_string()))
            .unwrap();
        let resp = router.clone().oneshot(req).await.unwrap();
        assert!(
            resp.status().is_success(),
            "route {method} {uri} failed with {}",
            resp.status()
        );
    }

    let st_usb_conn = serde_json::from_slice::<signals_tvtuner::tuner::TunerState>(
        &axum::body::to_bytes(
            router
                .clone()
                .oneshot(
                    Request::builder()
                        .method("POST")
                        .uri("/api/webusb/connect")
                        .header("content-type", "application/json")
                        .body(Body::from(r#"{"vendorId":3034,"productId":10296,"productName":"RTL2838UHIDIR"}"#))
                        .unwrap(),
                )
                .await
                .unwrap()
                .into_body(),
            usize::MAX,
        )
        .await
        .unwrap(),
    )
    .unwrap();
    assert!(st_usb_conn.sdr_device.as_ref().is_some_and(|d| d.connected));

    let params_json = serde_json::to_string(&TunerParams::default()).unwrap();
    let req_p = Request::builder()
        .method("POST")
        .uri("/api/params")
        .header("content-type", "application/json")
        .body(Body::from(params_json))
        .unwrap();
    let resp_p = router.clone().oneshot(req_p).await.unwrap();
    assert_eq!(resp_p.status(), StatusCode::OK);

    // WebUSB IQ ingest route + device identification
    assert_eq!(
        identify_webusb_device(0x0BDA, 0x2838),
        Some("RTL-SDR (RTL2832U / R820T2)")
    );
    assert_eq!(identify_webusb_device(0x1234, 0x5678), None);
    let cu8_res = ingest_webusb_cu8(&[200u8; 832 * 2]);
    assert_eq!(cu8_res.samples_decoded, 832);
    assert!(cu8_res.ts_sync_ok);

    let cu8_body = serde_json::json!({ "samplesCu8": vec![200u8; 832 * 2] }).to_string();
    let req_usb = Request::builder()
        .method("POST")
        .uri("/api/iq/cu8")
        .header("content-type", "application/json")
        .body(Body::from(cu8_body))
        .unwrap();
    let resp_usb = router.oneshot(req_usb).await.unwrap();
    assert_eq!(resp_usb.status(), StatusCode::OK);

    // Logging levels
    init_log_from_env();
    for (s, lvl) in [
        ("error", LogLevel::Error),
        ("warn", LogLevel::Warn),
        ("info", LogLevel::Info),
        ("debug", LogLevel::Debug),
        ("trace", LogLevel::Trace),
    ] {
        assert_eq!(parse_log_level(s), Some(lvl));
        set_log_level(lvl);
        assert_eq!(current_log_level(), lvl);
        assert!(log_enabled(lvl));
        tuner_log!(lvl, "log level check {:?}", lvl);
    }
    assert_eq!(parse_log_level("bogus"), None);
    set_log_level(LogLevel::Info);

    // RBDS PI <-> Callsign round-trip + StationDatabase file round-trip + CHIRP CSV
    let pi_kfmx = pi_from_rbds_callsign("KFMX").unwrap();
    assert_eq!(rbds_callsign_from_pi(pi_kfmx), "KFMX");
    assert_eq!(pi_from_rbds_callsign("BAD"), None);

    let mut db = StationDatabase::default();
    db.upsert(StationRecord {
        freq_hz: 101_100_000,
        location: "US-Local".into(),
        zip_prefixes: Vec::new(),
        channel: "101.1".into(),
        mode: AtscMode::FmRadio,
        callsign: "KFMX".into(),
        name: "KFMX Updated".into(),
        labels: vec!["fm".into()],
        comments: "updated".into(),
        history: Vec::new(),
    });
    assert!(db.lookup_by_freq(101_100_000, 10_000).is_some());
    assert!(db.export_chirp_csv().contains("Location,Name,Frequency"));
    let tmp_db = std::path::Path::new("../../.tmp/test_stations_db.json");
    db.save_json_file(tmp_db).unwrap();
    let loaded = StationDatabase::load_json_file(tmp_db).unwrap();
    assert_eq!(loaded.stations.len(), db.stations.len());

    // CHIRP CSV, GQRX bookmarks.csv, LinuxTV dvbv5, and SQLite round-trips
    let chirp = db.export_chirp_csv();
    let mut db2 = StationDatabase::default();
    assert!(db2.import_chirp_csv(&chirp, "CHIRP-Test") > 0);
    let gqrx = db.export_gqrx_csv();
    assert!(db2.import_gqrx_csv(&gqrx, "GQRX-Test") > 0);
    let dvbv5 = db.export_dvbv5_conf();
    assert!(db2.import_dvbv5_conf(&dvbv5, "DVBV5-Test") > 0);

    let sqlite_path = std::path::Path::new("../../.tmp/test_stations.sqlite");
    db.save_sqlite(sqlite_path).unwrap();
    let loaded_sql = StationDatabase::load_sqlite(sqlite_path).unwrap();
    assert_eq!(loaded_sql.stations.len(), db.stations.len());

    // Region / ZIP / multi-mode filtering (USA all 7 WX + Knoxville 37902)
    let usa_wx = db.filter_stations(&RegionFilter {
        region: "USA".into(),
        zip_code: None,
        modes: vec![AtscMode::WxRadio],
    });
    assert_eq!(usa_wx.len(), 7);
    let knox_multi = db.filter_stations(&RegionFilter {
        region: "Knoxville, TN".into(),
        zip_code: Some("37902".into()),
        modes: vec![AtscMode::FmRadio, AtscMode::Atsc18Vsb],
    });
    assert!(knox_multi.iter().any(|s| s.callsign == "WUOT"));
    assert!(knox_multi.iter().any(|s| s.callsign == "WBIR"));

    // Capture IQ fixture -> replay via WebUSB cu8 ingest -> verify lock & spectral update
    let app2 = SharedTunerApp::new().await;
    let _ = signals_tvtuner::tauri_cmds::cmd_step_tuner_frame(&app2).await;
    let cap = signals_tvtuner::tauri_cmds::cmd_capture_iq_fixture(&app2).await;
    let captured_bytes = std::fs::read(&cap.path).unwrap();
    assert_eq!(captured_bytes.len(), cap.bytes_written);
    let ingest = signals_tvtuner::tauri_cmds::cmd_ingest_webusb_cu8(
        &app2,
        signals_tvtuner::webusb::WebUsbCu8Request {
            samples_cu8: captured_bytes,
        },
    )
    .await;
    assert!(ingest.samples_decoded > 0);

    // FM 19 kHz Goertzel pilot detector
    let pilot_pcm: Vec<f32> = (0..1024)
        .map(|k| (std::f32::consts::TAU * 19_000.0 * (k as f32) / 48_000.0).sin())
        .collect();
    assert!(signals_tvtuner::radio::detect_fm_19khz_pilot(&pilot_pcm, 48_000.0) > 0.4);

    // Ch 6.1 Single-Stick WebUSB multi-chunk streaming + PAT/PMT/PES persistence
    let app_ch6 = SharedTunerApp::new().await;
    let _ = signals_tvtuner::tauri_cmds::cmd_tune_channel(
        &app_ch6,
        signals_tvtuner::tauri_cmds::TuneChannelRequest {
            rf_channel: 26,
            virtual_major: Some(6),
            virtual_minor: Some(1),
        },
    )
    .await;
    for _ in 0..3 {
        let r = signals_tvtuner::tauri_cmds::cmd_ingest_webusb_cu8(
            &app_ch6,
            signals_tvtuner::webusb::WebUsbCu8Request {
                samples_cu8: vec![200u8; 832 * 2],
            },
        )
        .await;
        assert!(r.ts_sync_ok);
    }
    let st6 = signals_tvtuner::tauri_cmds::cmd_get_tuner_state(&app_ch6).await;
    assert_eq!(st6.telemetry.ts_packets_emitted, 3);
    assert_eq!(st6.telemetry.frames_processed, 3);

    // Feed PAT/PMT/PES into engine's persistent TsDemuxer -> verify video_au extraction
    let es = [0x00u8, 0x00, 0x01, 0xB3, 0x20, 0x20];
    let pkts = signals_tvtuner::ts_demux::synth_pat_pmt_pes_ts_packets(&es);
    {
        let mut eng = app_ch6.engine.lock().await;
        for p in &pkts {
            eng.push_demuxed_ts_packet(p);
        }
        let (st, au) = eng.flush_demuxed_video_pes().expect("PES AU from engine");
        assert_eq!(st, 0x02);
        assert_eq!(&au[..es.len()], &es);
    }
}
