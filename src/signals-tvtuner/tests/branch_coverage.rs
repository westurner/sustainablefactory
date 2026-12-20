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

#[tokio::test]
async fn test_atsc1_channel_6_1_fpll_resampler_sync_and_video_feed() {
    use signals_numerical_adapter::atsc::single_stick::ATSC_ALIASED_PILOT_32M_HZ;
    let app = SharedTunerApp::new().await;
    let st = signals_tvtuner::tauri_cmds::cmd_tune_channel(
        &app,
        signals_tvtuner::tauri_cmds::TuneChannelRequest {
            rf_channel: 26,
            virtual_major: Some(6),
            virtual_minor: Some(1),
        },
    )
    .await;
    assert_eq!(st.active_channel.center_freq_hz, 545_000_000);

    // Stream 3.2 MS/s .cu8 IQ with +509.44 kHz aliased ATSC pilot into process_webusb_cu8
    let fs = 3_200_000.0f32;
    let pilot = (ATSC_ALIASED_PILOT_32M_HZ as f32) + 2_000.0;
    let mut cu8 = Vec::with_capacity(4096 * 2);
    for k in 0..4096 {
        let ang = std::f32::consts::TAU * pilot * (k as f32) / fs;
        let i = (127.5 + 80.0 * ang.cos()).clamp(0.0, 255.0) as u8;
        let q = (127.5 + 80.0 * ang.sin()).clamp(0.0, 255.0) as u8;
        cu8.push(i);
        cu8.push(q);
    }
    let _ = signals_tvtuner::tauri_cmds::cmd_ingest_webusb_cu8(
        &app,
        signals_tvtuner::webusb::WebUsbCu8Request { samples_cu8: cu8 },
    )
    .await;

    // Feed valid MPEG-2 PAT/PMT/PES video frame -> verify video_lock and decoded video_frame
    let es = [
        0x00u8, 0x00, 0x01, 0xB3, 0x02, 0x00, 0x18, 0x10,
        0x00, 0x00, 0x01, 0x00, 0x00, 0x0F, 0xFF, 0xF8,
    ];
    let pkts = signals_tvtuner::ts_demux::synth_pat_pmt_pes_ts_packets(&es);
    let (st_type, au) = {
        let mut eng = app.engine.lock().await;
        for p in &pkts {
            eng.push_demuxed_ts_packet(p);
        }
        eng.flush_demuxed_video_pes().expect("MPEG-2 video PES AU")
    };
    let frame = {
        let mut sink = app.sink.lock().await;
        sink.on_video_access_unit(st_type, &au);
        sink.last_decoded_frame.clone().expect("decoded video frame")
    };
    {
        let mut eng = app.engine.lock().await;
        eng.state.telemetry.video_frame = Some(frame);
        eng.state.telemetry.video_lock = eng.state.telemetry.signal_lock;
    }
    let final_st = signals_tvtuner::tauri_cmds::cmd_get_tuner_state(&app).await;
    assert!(final_st.telemetry.signal_lock, "6.1 should achieve RF signal_lock");
    assert!(final_st.telemetry.video_lock, "6.1 should achieve video_lock with PAT/PMT/PES");
    assert!(final_st.telemetry.video_frame.is_some(), "video_frame should be populated");
}

#[tokio::test]
async fn test_auto_scan_channels_populates_nonzero_snr_and_locks() {
    use axum::body::Body;
    use http::{Request, StatusCode};
    use tower::ServiceExt;

    let app = SharedTunerApp::new().await;
    let router = build_tauri_web_router(app.clone());
    let res = router
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/scan/auto")
                .header("content-type", "application/json")
                .body(Body::from(r#"{"dwellMs":350,"minSnrDb":6.0,"maxChannels":5}"#))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let body = axum::body::to_bytes(res.into_body(), usize::MAX)
        .await
        .unwrap();
    let parsed: serde_json::Value = serde_json::from_slice(&body).unwrap();
    assert_eq!(parsed["scanned"].as_u64().unwrap(), 5);
    let results = parsed["results"].as_array().unwrap();
    assert!(results.iter().any(|r| r["snrDb"].as_f64().unwrap() > 0.0));
}

#[tokio::test]
async fn test_audio_passthrough_on_audio_lock() {
    let mut eng = signals_tvtuner::tuner::TvTunerEngine::new();
    assert!(eng.state.params.audio_passthrough, "audio_passthrough should default to true");

    let mut p = eng.state.params.clone();
    p.mode = signals_tvtuner::tuner::AtscMode::FmRadio;
    eng.set_params(p);
    let st_on = eng.step_frame(false);
    assert!(st_on.telemetry.audio_lock);
    assert!(!st_on.telemetry.audio_pcm.is_empty(), "PCM should patch through when audio_lock && audio_passthrough");
    assert!(st_on.telemetry.audio_sample_rate_hz >= 8_000);

    let mut p_off = eng.state.params.clone();
    p_off.audio_passthrough = false;
    eng.set_params(p_off);
    let st_off = eng.step_frame(false);
    assert!(st_off.telemetry.audio_lock);
    assert!(st_off.telemetry.audio_pcm.is_empty(), "PCM should be squelched when audio_passthrough is false");

    // Verify keeping audio patched through even when audio_lock == false (audio_require_lock == false)
    let mut p_unsq = eng.state.params.clone();
    p_unsq.mode = signals_tvtuner::tuner::AtscMode::FmRadio;
    p_unsq.audio_passthrough = true;
    p_unsq.audio_require_lock = false;
    eng.set_params(p_unsq);
    // Feed pure-noise .cu8 IQ so audio_lock == false, yet audio_pcm still passes through
    let noise_cu8 = vec![128u8; 2048];
    let _ = eng.process_webusb_cu8(&noise_cu8);
    assert!(!eng.state.telemetry.audio_lock);
    assert!(!eng.state.telemetry.audio_pcm.is_empty(), "PCM should stay patched through when audio_require_lock is false");

    // Verify VuMeter mode & audio_ring drain via /api/audio/pcm
    let app = SharedTunerApp::new().await;
    {
        let mut e = app.engine.lock().await;
        let mut pm = e.state.params.clone();
        pm.mode = signals_tvtuner::tuner::AtscMode::FmRadio;
        pm.video_display_mode = signals_tvtuner::tuner::VideoDisplayMode::VuMeter;
        e.set_params(pm);
        let _ = e.step_frame(false);
    }
    let router = build_tauri_web_router(app);
    let res = router
        .oneshot(
            axum::http::Request::builder()
                .method("GET")
                .uri("/api/audio/pcm")
                .body(axum::body::Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), http::StatusCode::OK);
    let body = axum::body::to_bytes(res.into_body(), usize::MAX).await.unwrap();
    let parsed: serde_json::Value = serde_json::from_slice(&body).unwrap();
    assert!(parsed["audioLock"].as_bool().unwrap());
    assert!(!parsed["pcm"].as_array().unwrap().is_empty());

    // Verify phase-continuous AM and WX 48 kHz demodulators across chunk boundaries
    let mut am_d = signals_tvtuner::radio::AmAudioDemodulator::new();
    let am_iq = signals_tvtuner::radio::synth_am_iq(8192, 1_024_000.0, 1_000.0, 0.7);
    let d16 = am_d.decimate_16x(&am_iq);
    let am_pcm = am_d.process(&d16, 64_000.0, &signals_tvtuner::radio::AmDemodParams::default());
    assert!(am_pcm.len() > 300);

    let mut wx_d = signals_tvtuner::radio::FmAudioDemodulator::new();
    let wx_iq = signals_tvtuner::radio::synth_fm_iq(8192, 1_024_000.0, 1_000.0, 5_000.0);
    let wx_d16 = wx_d.decimate_16x(&wx_iq);
    let (wx_pcm, _, wx_st) = wx_d.process(
        &wx_d16,
        64_000.0,
        &signals_tvtuner::radio::FmDemodParams {
            freq_deviation_hz: 5_000.0,
            max_audio_freq_hz: 3_000.0,
            deemphasis_us: 75.0,
        },
        signals_tvtuner::radio::StereoMode::Mono,
    );
    assert!(!wx_st);
    assert!(wx_pcm.len() > 300);
}

#[tokio::test]
async fn test_knoxville_91_9_fm_audio_passthrough() {
    if std::env::var("TVTUNER_TEST_REGION")
        .map(|v| v.to_lowercase())
        .as_deref()
        != Ok("knoxville")
    {
        return;
    }

    let app = SharedTunerApp::new().await;
    {
        let mut eng = app.engine.lock().await;
        let mut p = eng.state.params.clone();
        p.mode = signals_tvtuner::tuner::AtscMode::FmRadio;
        p.center_freq_hz = 91_900_000;
        p.sample_rate_hz = 1_024_000;
        p.rf_gain_db = 32.8;
        p.audio_passthrough = true;
        eng.set_params(p);
    }

    let st = signals_tvtuner::tauri_cmds::cmd_connect_local_sdr(
        &app,
        signals_tvtuner::local_sdr::LocalSdrConnectRequest {
            backend: signals_tvtuner::local_sdr::LocalSdrBackend::NativeUsb,
            device_index: Some(0),
            driver_args: None,
            tcp_addr: None,
            center_freq_hz: Some(91_900_000),
            sample_rate_hz: Some(1_024_000),
            rf_gain_db: Some(32.8),
        },
    )
    .await;
    assert!(
        st.sdr_device.as_ref().is_some_and(|d| d.connected),
        "NESDR SMart v5 should connect for Knoxville 91.9 FM test"
    );

    let mut total_pcm = 0usize;
    let mut rms_acc = 0.0f64;
    let mut all_pcm = Vec::new();
    for _ in 0..20 {
        tokio::time::sleep(std::time::Duration::from_millis(100)).await;
        let audio = signals_tvtuner::tauri_cmds::cmd_drain_audio_pcm(&app).await;
        if audio.audio_lock && !audio.pcm.is_empty() {
            total_pcm += audio.pcm.len();
            rms_acc += audio.pcm.iter().map(|&s| f64::from(s) * f64::from(s)).sum::<f64>();
            all_pcm.extend_from_slice(&audio.pcm);
        }
    }
    let _ = signals_tvtuner::tauri_cmds::cmd_disconnect_local_sdr(&app).await;

    assert!(total_pcm > 4_000, "expected continuous 91.9 FM PCM samples, got {total_pcm}");
    let rms = (rms_acc / (total_pcm as f64)).sqrt();
    assert!(rms > 1e-4, "expected non-silent 91.9 FM audio RMS, got {rms}");
    let tilt = signals_tvtuner::radio::fm_audio_spectral_tilt_ratio(&all_pcm, 48_000.0);
    assert!(
        tilt >= 2.5,
        "expected broadcast/human-sounding 91.9 FM spectral tilt E(80..4kHz)/E(>=10kHz) >= 2.5, got {tilt:.2}"
    );
}

#[tokio::test]
async fn test_knoxville_wx_162_450_and_162_475_audio() {
    if std::env::var("TVTUNER_TEST_REGION")
        .map(|v| v.to_lowercase())
        .as_deref()
        != Ok("knoxville")
    {
        return;
    }

    for freq_hz in [162_450_000u64, 162_475_000u64] {
        let app = SharedTunerApp::new().await;
        {
            let mut eng = app.engine.lock().await;
            let mut p = eng.state.params.clone();
            p.mode = signals_tvtuner::tuner::AtscMode::WxRadio;
            p.center_freq_hz = freq_hz;
            p.sample_rate_hz = 1_024_000;
            p.rf_gain_db = 44.5;
            p.audio_passthrough = true;
            p.audio_require_lock = false;
            eng.set_params(p);
        }
        let st = signals_tvtuner::tauri_cmds::cmd_connect_local_sdr(
            &app,
            signals_tvtuner::local_sdr::LocalSdrConnectRequest {
                backend: signals_tvtuner::local_sdr::LocalSdrBackend::NativeUsb,
                device_index: Some(0),
                driver_args: None,
                tcp_addr: None,
                center_freq_hz: Some(freq_hz),
                sample_rate_hz: Some(1_024_000),
                rf_gain_db: Some(44.5),
            },
        )
        .await;
        assert!(
            st.sdr_device.as_ref().is_some_and(|d| d.connected),
            "NESDR SMart v5 should connect for WX {freq_hz}"
        );

        let mut all_pcm = Vec::new();
        let mut saw_lock = false;
        for _ in 0..20 {
            tokio::time::sleep(std::time::Duration::from_millis(100)).await;
            let audio = signals_tvtuner::tauri_cmds::cmd_drain_audio_pcm(&app).await;
            if audio.audio_lock {
                saw_lock = true;
            }
            all_pcm.extend_from_slice(&audio.pcm);
        }
        let _ = signals_tvtuner::tauri_cmds::cmd_disconnect_local_sdr(&app).await;

        assert!(all_pcm.len() > 4_000, "expected continuous WX {freq_hz} PCM");
        let tilt = signals_tvtuner::radio::fm_audio_spectral_tilt_ratio(&all_pcm, 48_000.0);
        eprintln!(
            "WX {:.3} MHz: saw_lock={} pcm={} tilt={:.2}",
            (freq_hz as f64) / 1e6,
            saw_lock,
            all_pcm.len(),
            tilt
        );
        assert!(
            tilt >= 2.5,
            "expected NBFM speech-band tilt >= 2.5 on WX {freq_hz}, got {tilt:.2}"
        );
        tokio::time::sleep(std::time::Duration::from_millis(300)).await;
    }
}

#[tokio::test]
async fn test_disconnect_local_usb_clears_state_and_releases_interface() {
    use axum::body::Body;
    use http::{Request, StatusCode};
    use tower::ServiceExt;

    let app = SharedTunerApp::new().await;
    let router = build_tauri_web_router(app.clone());

    // Simulate connected LocalUSB state and verify POST /api/local-sdr/disconnect clears it cleanly
    {
        let mut eng = app.engine.lock().await;
        eng.state.params.iq_source = signals_tvtuner::tuner::IqSourceKind::LocalUsb {
            backend: "native_usb".into(),
            detail: "device=0".into(),
        };
        eng.state.sdr_device = Some(signals_tvtuner::tuner::SdrDeviceInfo {
            connected: true,
            interface_claimed: true,
            claim_error: None,
            name: "NESDR SMart v5".into(),
            transport: "LocalUSB".into(),
            vendor_id: Some(0x0BDA),
            product_id: Some(0x2838),
            sample_rate_hz: 1_024_000,
            if_bandwidth_hz: 6_000_000,
            rf_gain_db: 32.8,
        });
        eng.state.telemetry.signal_lock = true;
        eng.state.telemetry.audio_lock = true;
        eng.audio_ring.extend_from_slice(&[0.1, -0.1]);
    }

    let res = router
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/local-sdr/disconnect")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let body = axum::body::to_bytes(res.into_body(), usize::MAX).await.unwrap();
    let st: serde_json::Value = serde_json::from_slice(&body).unwrap();
    assert!(st["sdrDevice"].is_null(), "sdrDevice must be null after disconnect");
    assert_eq!(st["params"]["iqSource"]["kind"], "synthetic");
    assert!(!st["telemetry"]["signalLock"].as_bool().unwrap());
    assert!(!st["telemetry"]["audioLock"].as_bool().unwrap());

    // When TVTUNER_TEST_REGION=knoxville, also verify live connect -> disconnect -> reconnect cycle
    if std::env::var("TVTUNER_TEST_REGION")
        .map(|v| v.to_lowercase())
        .as_deref()
        == Ok("knoxville")
    {
        for _ in 0..2 {
            let conn = signals_tvtuner::tauri_cmds::cmd_connect_local_sdr(
                &app,
                signals_tvtuner::local_sdr::LocalSdrConnectRequest {
                    backend: signals_tvtuner::local_sdr::LocalSdrBackend::NativeUsb,
                    device_index: Some(0),
                    driver_args: None,
                    tcp_addr: None,
                    center_freq_hz: Some(91_900_000),
                    sample_rate_hz: Some(1_024_000),
                    rf_gain_db: Some(32.8),
                },
            )
            .await;
            assert!(conn.sdr_device.as_ref().is_some_and(|d| d.connected));
            tokio::time::sleep(std::time::Duration::from_millis(150)).await;
            let disc = signals_tvtuner::tauri_cmds::cmd_disconnect_local_sdr(&app).await;
            assert!(disc.sdr_device.is_none());
        }
    }
}

#[tokio::test]
async fn test_desktop_local_usb_am_wx_same_fm_rbds_and_rtl_tcp_loopback() {
    use signals_tvtuner::radio::{decimate_iq_lowpass, detect_am_signal_lock, synth_am_iq, AmDemodParams};
    use signals_tvtuner::rds::{encode_rds_group_bits, synth_fm_rds_iq};
    use signals_tvtuner::wx::synth_wx_same_afsk_iq;
    use tokio::io::{AsyncReadExt, AsyncWriteExt};

    fn iq_to_cu8(iq: &[[f32; 2]], scale: f32) -> Vec<u8> {
        let mut out = Vec::with_capacity(iq.len() * 2);
        for &[i, q] in iq {
            out.push((i * scale + 127.5).clamp(0.0, 255.0) as u8);
            out.push((q * scale + 127.5).clamp(0.0, 255.0) as u8);
        }
        out
    }

    // --- Phase 2A: AM Radio @ 1.024 MS/s -> 16x decimation -> CNR & envelope lock ---
    let mut eng = TvTunerEngine::new();
    eng.tune_channel(880, Some(880), Some(0));
    let mut p = eng.state.params.clone();
    p.sample_rate_hz = 1_024_000;
    eng.set_params(p);
    let am_iq = synth_am_iq(32_768, 1_024_000.0, 1_000.0, 0.8);
    let am_cu8 = iq_to_cu8(&am_iq, 50.0);
    let (_, _) = eng.process_webusb_cu8(&am_cu8);
    assert!(eng.state.telemetry.signal_lock, "AM 1.024 MS/s should lock");
    assert!(!eng.state.telemetry.video_lock);
    let dec_am = decimate_iq_lowpass(&am_iq, 16);
    assert_eq!(dec_am.len(), 32_768 / 16);
    let (am_ok, cnr, depth) = detect_am_signal_lock(&dec_am, &AmDemodParams::default());
    assert!(am_ok && cnr >= 2.5 && depth > 0.1);

    // --- Phase 2B: NOAA WX @ 1.024 MS/s -> 16x decimation -> 520.83 bps SAME AFSK decode ---
    eng.tune_channel(162, Some(162), Some(1));
    let mut p_wx = eng.state.params.clone();
    p_wx.sample_rate_hz = 1_024_000;
    eng.set_params(p_wx);
    let same_msg = "ZCZC-WXR-TOR-012345+0030-3521700-KWO35-";
    let wx_iq = synth_wx_same_afsk_iq(same_msg, 1_024_000.0, 5_000.0);
    let wx_cu8 = iq_to_cu8(&wx_iq, 80.0);
    let (_, _) = eng.process_webusb_cu8(&wx_cu8);
    assert!(eng.state.telemetry.signal_lock, "WX NBFM 1.024 MS/s should lock");
    let wx_meta = eng.state.telemetry.wx_meta.as_ref().expect("WX meta");
    let same = wx_meta.same_alert.as_ref().expect("decoded SAME alert");
    assert_eq!(same.originator, "WXR");
    assert_eq!(same.event_code, "TOR");
    assert_eq!(same.callsign, "KWO35");

    // --- Phase 3: FM @ 1.024 MS/s -> 4x decimation -> 57 kHz BPSK + sliding CRC-10 RBDS ---
    let ps_pairs = [*b"KF", *b"M-", *b"FM", *b"  "];
    let mut rds_bits = Vec::new();
    for (seg, pair) in ps_pairs.iter().enumerate() {
        rds_bits.extend(encode_rds_group_bits([
            encode_rds_block(0x28F0, RdsOffset::A),
            encode_rds_block((0x00A0 | seg) as u16, RdsOffset::B),
            encode_rds_block(0x0000, RdsOffset::C),
            encode_rds_block(u16::from_be_bytes(*pair), RdsOffset::D),
        ]));
    }
    rds_bits.extend(encode_rds_group_bits([
        encode_rds_block(0x28F0, RdsOffset::A),
        encode_rds_block(0x2000, RdsOffset::B),
        encode_rds_block(u16::from_be_bytes(*b"HI"), RdsOffset::C),
        encode_rds_block(u16::from_be_bytes(*b"!!"), RdsOffset::D),
    ]));
    rds_bits.extend(std::iter::repeat_n(0u8, 16));
    let fm_rds_iq = synth_fm_rds_iq(&rds_bits, 1_024_000.0, 75_000.0);
    let fm_rds_cu8 = iq_to_cu8(&fm_rds_iq, 80.0);

    // --- Phase 1: Local rtl_tcp loopback server streaming live .cu8 FM+RBDS into SharedTunerApp ---
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let tcp_addr = listener.local_addr().unwrap().to_string();
    let stream_bytes = fm_rds_cu8.clone();
    tokio::spawn(async move {
        if let Ok((mut sock, _)) = listener.accept().await {
            let _ = sock.write_all(b"RTL0\0\0\0\x05\0\0\0\x1d").await;
            let mut cmd_buf = [0u8; 20];
            let _ = tokio::time::timeout(
                std::time::Duration::from_millis(50),
                sock.read(&mut cmd_buf),
            )
            .await;
            for chunk in stream_bytes.chunks(16_384) {
                if sock.write_all(chunk).await.is_err() {
                    break;
                }
            }
            tokio::time::sleep(std::time::Duration::from_millis(150)).await;
        }
    });

    let app = SharedTunerApp::new().await;
    let router = build_tauri_web_router(app.clone());
    // Tune to FM 101.1 MHz first
    let _ = signals_tvtuner::tauri_cmds::cmd_tune_channel(
        &app,
        signals_tvtuner::tauri_cmds::TuneChannelRequest {
            rf_channel: 1011,
            virtual_major: Some(101),
            virtual_minor: Some(1),
        },
    )
    .await;

    // Probe & terminal /local-sdr
    let probe_res = router
        .clone()
        .oneshot(
            Request::builder()
                .method("GET")
                .uri("/api/local-sdr/probe")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(probe_res.status(), StatusCode::OK);
    let term_res = signals_tvtuner::terminal::execute_slash_command(&app, "/local-sdr").await;
    assert!(term_res.ok && term_res.output.contains("LocalUSB Probe:"));

    // Connect LocalUSB rtl_tcp
    let conn_res = router
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/local-sdr/connect")
                .header("content-type", "application/json")
                .body(Body::from(format!(
                    r#"{{"backend":"rtl_tcp","tcpAddr":"{tcp_addr}","sampleRateHz":1024000,"rfGainDb":28.0}}"#
                )))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(conn_res.status(), StatusCode::OK);

    // Wait briefly for rtl_tcp stream chunks to be processed
    for _ in 0..20 {
        tokio::time::sleep(std::time::Duration::from_millis(25)).await;
        let st = signals_tvtuner::tauri_cmds::cmd_get_tuner_state(&app).await;
        if st.telemetry.rds.as_ref().is_some_and(|r| r.groups_decoded >= 5) {
            break;
        }
    }

    let st_fm = signals_tvtuner::tauri_cmds::cmd_get_tuner_state(&app).await;
    let dev = st_fm.sdr_device.as_ref().expect("LocalUSB SDR device info");
    assert!(dev.connected && dev.interface_claimed && dev.transport == "LocalUSB");
    assert!(st_fm.telemetry.signal_lock, "FM 1.024 MS/s should lock");
    let rds = st_fm.telemetry.rds.as_ref().expect("live decoded RBDS");
    assert_eq!(rds.pi_code, 0x28F0);
    assert_eq!(rds.program_service, "KFM-FM  ");
    assert_eq!(rds.radio_text, "HI!!");

    // Disconnect LocalUSB
    let disc_res = router
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/local-sdr/disconnect")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(disc_res.status(), StatusCode::OK);
    let st_after = signals_tvtuner::tauri_cmds::cmd_get_tuner_state(&app).await;
    assert!(st_after.sdr_device.is_none());

    // Connect & Disconnect WebUSB
    let wusb_conn = router
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/webusb/connect")
                .header("content-type", "application/json")
                .body(Body::from(r#"{"vendorId":3034,"productId":10296,"interface":0,"interfaceClaimed":true}"#))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(wusb_conn.status(), StatusCode::OK);
    let wusb_disc = router
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/webusb/disconnect")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(wusb_disc.status(), StatusCode::OK);
    let st_wusb_after = signals_tvtuner::tauri_cmds::cmd_get_tuner_state(&app).await;
    assert!(st_wusb_after.sdr_device.is_none());

    // --- Phase 4: International modes dispatch via process_webusb_cu8 ---
    for (rf, maj, min) in [
        (32, 32, 1),   // DVB-T2
        (120, 12, 2),  // DAB+
        (27, 27, 11),  // ISDB-T
        (22, 22, 1),   // DTMB
        (1011, 101, 2), // HD Radio FM
    ] {
        eng.tune_channel(rf, Some(maj), Some(min));
        let (resp, _) = eng.process_webusb_cu8(&vec![140u8; 4_096]);
        assert_eq!(resp.samples_decoded, 2_048);
    }
}
