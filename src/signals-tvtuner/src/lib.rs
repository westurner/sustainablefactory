#![recursion_limit = "256"]

pub mod dab;
pub mod dtmb;
pub mod dvbt;
pub mod hd_radio;
pub mod isdbt;
pub mod local_sdr;
pub mod logging;
pub mod oxideav_sink;
pub mod radio;
pub mod rds;
pub mod rtl2832u_usb;
pub mod server;
pub mod station_db;
pub mod tauri_cmds;
pub mod terminal;
pub mod ts_demux;
pub mod tuner;
pub mod webusb;
pub mod wgpu_pipeline;
pub mod wx;

#[cfg(test)]
mod tests {
    use signals_numerical_adapter::atsc::cmaf_demux::{demux_cmaf_to_oxideav, CmafTrackKind};

    use crate::oxideav_sink::OxideAvTunerSink;
    use crate::server::build_tauri_web_router;
    use crate::tauri_cmds::{
        cmd_get_tuner_state, cmd_set_tuner_params, cmd_set_volume, cmd_step_tuner_frame,
        cmd_toggle_mute, cmd_tune_channel, SharedTunerApp, TuneChannelRequest, VolumeRequest,
    };
    use crate::tuner::{AtscMode, CaptureMode, IqSourceKind, TunerParams, TvTunerEngine};
    use crate::wgpu_pipeline::{Plucker6Gpu, WgpuPluckerPipeline};

    #[test]
    fn test_wx_weather_radio_and_same() {
        use crate::wx::{
            decode_wx_frame, detect_wx_1050hz_tone, parse_same_header, wx_channel_freq_hz,
            WxParams,
        };

        for (ch, freq) in [
            (1, 162_550_000),
            (2, 162_400_000),
            (3, 162_475_000),
            (4, 162_425_000),
            (5, 162_450_000),
            (6, 162_500_000),
            (7, 162_525_000),
            (9, 162_550_000),
        ] {
            assert_eq!(wx_channel_freq_hz(ch), freq);
        }

        let same = parse_same_header("ZCZC-WXR-TOR-012345+0030-3521700-KWO35-")
            .expect("valid SAME header");
        assert_eq!(same.originator, "WXR");
        assert_eq!(same.event_code, "TOR");
        assert_eq!(same.duration_hhmm, "0030");
        assert!(parse_same_header("NNNN").is_none());

        assert!(!detect_wx_1050hz_tone(&[0.0; 16], 48_000.0));
        assert!(!detect_wx_1050hz_tone(&[0.0; 128], 48_000.0));

        let wx_silent = decode_wx_frame(&[[0.0, 0.0]; 32], 48_000.0, &WxParams::default(), 1.0);
        assert!(!wx_silent.alert_tone_1050hz);
        assert!(wx_silent.same_alert.is_none());

        let mut engine = TvTunerEngine::new();
        let st_wx = engine.tune_channel(162, Some(162), Some(1));
        assert_eq!(st_wx.active_channel.mode, AtscMode::WxRadio);
        let st_wx2 = engine.step_frame(false);
        let wx_meta = st_wx2.telemetry.wx_meta.expect("WX metadata");
        assert_eq!(wx_meta.freq_hz, 162_550_000);
        assert!(wx_meta.alert_tone_1050hz);
        assert!(wx_meta.same_alert.is_none());
    }

    #[test]
    fn test_isdbt_and_dtmb() {
        use crate::dtmb::{detect_dtmb_pn_header, dtmb_uhf_channel_freq_hz, generate_dtmb_pn_sequence, synth_dtmb_tds_frame_iq};
        use crate::isdbt::isdbt_uhf_channel_freq_hz;

        assert_eq!(isdbt_uhf_channel_freq_hz(13), 473_142_857);
        assert_eq!(dtmb_uhf_channel_freq_hz(13), 474_000_000);

        let pn = generate_dtmb_pn_sequence(420);
        let dtmb_iq = synth_dtmb_tds_frame_iq(420, 256);
        let (idx, rho) = detect_dtmb_pn_header(&dtmb_iq, &pn);
        assert_eq!(idx, Some(16));
        assert!(rho > 0.99);

        let mut engine = TvTunerEngine::new();
        let st_isdb = engine.tune_channel(27, Some(27), Some(11));
        assert_eq!(st_isdb.active_channel.mode, AtscMode::IsdbT);
        let st_isdb2 = engine.step_frame(false);
        let isdb_meta = st_isdb2.telemetry.isdbt_meta.expect("ISDB-T metadata");
        assert_eq!(isdb_meta.segments_active, 13);
        assert!(isdb_meta.locked);

        let st_dtmb = engine.tune_channel(22, Some(22), Some(1));
        assert_eq!(st_dtmb.active_channel.mode, AtscMode::Dtmb);
        let st_dtmb2 = engine.step_frame(false);
        let dtmb_meta = st_dtmb2.telemetry.dtmb_meta.expect("DTMB metadata");
        assert_eq!(dtmb_meta.pn_mode, "PN420");
        assert!(dtmb_meta.locked);
    }

    #[test]
    fn test_dvbt_t2_and_dab_dab_plus() {
        use crate::dab::{dab_band3_freq_hz, detect_dab_null_symbol, synth_dab_frame_iq};
        use crate::dvbt::{detect_ofdm_cyclic_prefix_lock, dvbt_uhf_channel_freq_hz, synth_dvbt_ofdm_iq};

        assert_eq!(dvbt_uhf_channel_freq_hz(21), 474_000_000);
        assert_eq!(dvbt_uhf_channel_freq_hz(32), 562_000_000);
        let dvb_iq = synth_dvbt_ofdm_iq(512, 64);
        let (rho, cfo) = detect_ofdm_cyclic_prefix_lock(&dvb_iq, 512, 64, 9_142_857.0);
        assert!(rho > 0.99);
        assert!(cfo.abs() < 1.0);

        assert_eq!(dab_band3_freq_hz("5A"), 174_928_000);
        assert_eq!(dab_band3_freq_hz("12B"), 225_648_000);
        let dab_iq = synth_dab_frame_iq(128, 128);
        assert_eq!(detect_dab_null_symbol(&dab_iq, 128), Some(32));

        let mut engine = TvTunerEngine::new();
        let st_t2 = engine.tune_channel(32, Some(32), Some(1));
        assert_eq!(st_t2.active_channel.mode, AtscMode::DvbT2);
        let st_t2_step = engine.step_frame(false);
        let dvb_meta = st_t2_step.telemetry.dvb_meta.expect("DVB-T2 metadata");
        assert_eq!(dvb_meta.standard, "DVB-T2");
        assert!(dvb_meta.locked);

        let st_dabp = engine.tune_channel(120, Some(12), Some(2));
        assert_eq!(st_dabp.active_channel.mode, AtscMode::DabPlus);
        let st_dabp_step = engine.step_frame(false);
        let dab_meta = st_dabp_step.telemetry.dab_meta.expect("DAB+ metadata");
        assert_eq!(dab_meta.codec, "DAB+ (HE-AACv2 + RS)");
        assert!(dab_meta.locked);
    }

    #[test]
    fn test_rds_rbds_and_hd_radio_iboc() {
        use crate::rds::{
            decode_rds_block, demodulate_57khz_subcarrier, encode_rds_block,
            rbds_callsign_from_pi, RdsDecoder, RdsOffset,
        };

        // 1. RBDS PI-to-callsign & CRC-10 + offset word verification
        assert_eq!(rbds_callsign_from_pi(0x1000), "KAAA");
        assert_eq!(rbds_callsign_from_pi(0x54A8), "WAAA");
        let blk_a = encode_rds_block(0x28F0, RdsOffset::A);
        assert_eq!(decode_rds_block(blk_a, RdsOffset::A), Some(0x28F0));
        assert_eq!(decode_rds_block(blk_a, RdsOffset::B), None);
        assert_eq!(decode_rds_block(blk_a ^ 0x01, RdsOffset::A), None);

        // 2. Group 0A Program Service (8 chars) + Group 2A RadioText
        let mut rds = RdsDecoder::new(true);
        let ps_pairs = [*b"KF", *b"M-", *b"FM", *b"  "];
        for (seg, pair) in ps_pairs.iter().enumerate() {
            let g0 = [
                encode_rds_block(0x28F0, RdsOffset::A),
                encode_rds_block((0x00A0 | seg) as u16, RdsOffset::B),
                encode_rds_block(0x0000, RdsOffset::C),
                encode_rds_block(u16::from_be_bytes(*pair), RdsOffset::D),
            ];
            assert!(rds.process_group(g0));
        }
        assert_eq!(rds.meta.program_service, "KFM-FM  ");
        assert_eq!(rds.meta.pty, 5);

        let g2 = [
            encode_rds_block(0x28F0, RdsOffset::A),
            encode_rds_block(0x2000, RdsOffset::B),
            encode_rds_block(u16::from_be_bytes(*b"HI"), RdsOffset::C),
            encode_rds_block(u16::from_be_bytes(*b"!!"), RdsOffset::D),
        ];
        assert!(rds.process_group(g2));
        assert_eq!(rds.meta.radio_text, "HI!!");

        // 3. 57 kHz subcarrier demodulation
        let mpx = vec![0.1f32; 4_000];
        let bits = demodulate_57khz_subcarrier(&mpx, 228_000.0);
        assert!(!bits.is_empty());

        // 4. HD Radio FM IBOC (HD2) + FM RBDS in TvTunerEngine
        let mut engine = TvTunerEngine::new();
        let st_fm = engine.tune_channel(1011, Some(101), Some(1));
        assert_eq!(st_fm.active_channel.mode, AtscMode::FmRadio);
        let st_fm2 = engine.step_frame(false);
        assert!(st_fm2.telemetry.rds.is_some());

        let st_hd = engine.tune_channel(1011, Some(101), Some(2));
        assert_eq!(st_hd.active_channel.mode, AtscMode::HdRadioFm);
        let st_hd2 = engine.step_frame(false);
        let hd = st_hd2.telemetry.hd_station.expect("HD station metadata");
        assert_eq!(hd.program_label, "HD2");
        assert!(hd.digital_lock);
    }

    #[test]
    fn test_am_and_fm_radio_demodulation_and_tuner() {
        use crate::radio::{
            demodulate_am_envelope, demodulate_fm_quadrature, synth_am_iq, synth_fm_iq,
            AmDemodParams, FmDemodParams,
        };

        let am_params = AmDemodParams::default();
        assert!((am_params.bandwidth_hz() - 10_000.0).abs() < 1e-3);
        let am_iq = synth_am_iq(4_096, 48_000.0, 1_000.0, am_params.modulation_index);
        let am_pcm = demodulate_am_envelope(&am_iq, &am_params);
        assert_eq!(am_pcm.len(), 4_096);
        let am_peak = am_pcm.iter().fold(0.0f32, |m, &x| m.max(x.abs()));
        assert!((am_peak - 1.0).abs() < 0.05);

        let fm_params = FmDemodParams::default();
        assert!((fm_params.carson_bandwidth_hz() - 180_000.0).abs() < 1e-3);
        let fm_iq = synth_fm_iq(4_096, 240_000.0, 1_000.0, fm_params.freq_deviation_hz);
        let fm_pcm = demodulate_fm_quadrature(&fm_iq, 240_000.0, &fm_params);
        assert_eq!(fm_pcm.len(), 4_096);
        let fm_rms = (fm_pcm.iter().map(|&x| x * x).sum::<f32>() / fm_pcm.len() as f32).sqrt();
        assert!(fm_rms > 0.3);

        let mut engine = TvTunerEngine::new();
        let st_am = engine.tune_channel(880, Some(880), Some(0));
        assert_eq!(st_am.active_channel.mode, AtscMode::AmRadio);
        assert_eq!(st_am.params.center_freq_hz, 880_000);
        let st_am2 = engine.step_frame(false);
        assert_eq!(st_am2.telemetry.frames_processed, 1);

        let st_fm = engine.tune_channel(1011, Some(101), Some(1));
        assert_eq!(st_fm.active_channel.mode, AtscMode::FmRadio);
        assert_eq!(st_fm.params.center_freq_hz, 101_100_000);
        let st_fm2 = engine.step_frame(false);
        assert_eq!(st_fm2.telemetry.frames_processed, 2);
    }

    #[test]
    fn test_soapysdr_wideband_capture_params() {
        let mut engine = TvTunerEngine::new();
        let mut params = TunerParams::default();
        params.capture_mode = CaptureMode::Wideband;
        params.sample_rate_hz = 3_200_000;
        params.iq_source = IqSourceKind::SoapySdr {
            driver_args: "driver=airspy".into(),
            channel: 0,
            dual_driver_args: None,
        };
        let updated = engine.set_params(params);
        assert_eq!(updated.params.capture_mode, CaptureMode::Wideband);
        assert_eq!(updated.params.sample_rate_hz, 10_000_000);
    }

    #[test]
    fn test_single_stick_aliased_capture_in_tuner() {
        let mut engine = TvTunerEngine::new();
        let mut params = TunerParams::default();
        params.capture_mode = CaptureMode::SingleStickAliased;
        params.sample_rate_hz = 3_200_000;
        params.r820t2_if_bw_hz = 2_000_000; // should widen to >= 6 MHz
        let updated = engine.set_params(params);
        assert_eq!(updated.params.capture_mode, CaptureMode::SingleStickAliased);
        assert_eq!(updated.params.r820t2_if_bw_hz, 6_000_000);

        let st = engine.step_frame(false);
        assert_eq!(st.telemetry.frames_processed, 1);
        assert_eq!(st.telemetry.ts_packets_emitted, 1);
        assert!(st.telemetry.q4_residual_after < st.telemetry.q4_residual_before);
    }

    #[test]
    fn test_tuner_params_channels_and_volume() {
        let mut engine = TvTunerEngine::new();
        assert_eq!(engine.state.active_channel.rf_channel, 19);

        let tuned = engine.tune_channel(27, Some(27), Some(1));
        assert_eq!(tuned.active_channel.rf_channel, 27);
        assert_eq!(tuned.params.mode, AtscMode::Atsc3Cofdm);
        assert_eq!(tuned.params.center_freq_hz, 551_000_000);

        let mut p = TunerParams::default();
        p.rf_gain_db = 99.0; // should clamp to 49.6
        p.qci_threshold = 2.0; // should clamp to 1.0
        let updated = engine.set_params(p);
        assert!((updated.params.rf_gain_db - 49.6).abs() < 1e-5);
        assert!((updated.params.qci_threshold - 1.0).abs() < 1e-5);

        let v = engine.set_volume(0.4);
        assert!((v.effective_gain() - 0.4).abs() < 1e-5);
        let m = engine.toggle_mute();
        assert!(m.muted);
        assert_eq!(m.effective_gain(), 0.0);
    }

    #[test]
    fn test_oxideav_sink_cmaf_and_volume() {
        let mut sink = OxideAvTunerSink::new();
        let mut pcm = [1.0f32, -0.5f32, 0.25f32, -0.25f32];
        sink.volume_state.volume = 0.5;
        sink.volume_state.muted = false;
        sink.apply_volume_pcm_f32(&mut pcm);
        assert!((pcm[0] - 0.5).abs() < 1e-6);
        assert!((sink.peak_audio_level - 0.5).abs() < 1e-6);

        // Minimal ISOBMFF mdat box carrying one 4-byte length-prefixed HEVC IDR NALU (type 19)
        let nalu = [19u8 << 1, 0x01, 0xAA, 0xBB];
        let mut mdat = Vec::new();
        mdat.extend_from_slice(&(16u32).to_be_bytes());
        mdat.extend_from_slice(b"mdat");
        mdat.extend_from_slice(&(4u32).to_be_bytes());
        mdat.extend_from_slice(&nalu);

        let dispatched = demux_cmaf_to_oxideav(&mdat, CmafTrackKind::HevcVideo, &mut sink).unwrap();
        assert_eq!(dispatched, 1);
        assert_eq!(sink.video_nalus_decoded, 1);
        assert_eq!(sink.last_nal_type, Some(19));
    }

    #[tokio::test]
    async fn test_wgpu_and_tauri_web_commands() {
        let gpu = WgpuPluckerPipeline::new_headless().await;
        let mut batch = [Plucker6Gpu {
            p12: [1.0, 0.0],
            p13: [1.2, 0.3],
            p14: [0.4, -0.2],
            p23: [0.7, 0.1],
            p24: [0.9, 0.5],
            p34: [0.8, 0.2],
        }];
        gpu.project_batch(&mut batch);
        assert!(batch[0].p12[0].is_finite());

        let app = SharedTunerApp::new().await;
        let _router = build_tauri_web_router(app.clone());

        let s0 = cmd_get_tuner_state(&app).await;
        assert_eq!(s0.active_channel.rf_channel, 19);

        let s1 = cmd_tune_channel(
            &app,
            TuneChannelRequest {
                rf_channel: 36,
                virtual_major: Some(36),
                virtual_minor: Some(1),
            },
        )
        .await;
        assert_eq!(s1.active_channel.callsign, "SFAC-TV");

        let v1 = cmd_set_volume(&app, VolumeRequest { volume: 0.3 }).await;
        assert!((v1.effective_gain - 0.3).abs() < 1e-5);
        let v2 = cmd_toggle_mute(&app).await;
        assert_eq!(v2.effective_gain, 0.0);

        let s2 = cmd_set_tuner_params(&app, TunerParams::default()).await;
        assert_eq!(s2.params.center_freq_hz, 503_000_000);

        let s3 = cmd_step_tuner_frame(&app).await;
        assert_eq!(s3.telemetry.frames_processed, 1);
        assert!(s3.telemetry.q4_residual_after < s3.telemetry.q4_residual_before);
    }
}
