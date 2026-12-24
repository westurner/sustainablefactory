pub mod catalog;
pub mod engine;

#[cfg(feature = "sqlite")]
pub mod db;
#[cfg(feature = "media")]
pub mod media;
pub mod storage;
#[cfg(feature = "server")]
pub mod server;
#[cfg(feature = "server")]
pub mod wgpu_pipeline;
#[cfg(feature = "wasm")]
pub mod wasm_api;

#[cfg(all(test, feature = "server"))]
mod tests {
    use std::sync::Arc;

    use axum::body::{Body, to_bytes};
    use http::{Request, StatusCode};
    use tower::ServiceExt;

    use crate::catalog::{PARTICLEWAVEFLUID_SIM_KEYS, simulator_catalog};
    use crate::engine::{SimultrEngine, run_unified_audit};
    use crate::server::{SharedSimultrApp, build_simultr_router};
    use crate::wgpu_pipeline::{Plucker6Gpu, WgpuPluckerPipeline};

    #[test]
    fn catalog_and_unified_audit_check_figures() {
        let cat = simulator_catalog();
        assert_eq!(cat.len(), 11);
        assert_eq!(PARTICLEWAVEFLUID_SIM_KEYS.len(), 20);

        let audit = run_unified_audit().expect("unified audit succeeds");
        assert!((audit.hybrid_mna_divider_vout_v - 2.5).abs() < 1e-12);
        assert!((audit.lhat_v5_readout_gain_balanced - 1.0).abs() < 1e-12);
        assert!(audit.lhat_v5_bitmap_capacity_tb > 82_200.0);
        assert!((audit.ckw_ghz_tangle - 1.0).abs() < 1e-12);
        assert!(audit.ckw_w_tangle.abs() < 1e-12);
        assert!(audit.qfim_3m_closure_err < 1e-12);
        assert!((audit.semi_dirac_klein_ratio - 101.0).abs() < 1e-12);
        assert!(audit.qudit_10x100_gt_2p66);
        assert!((audit.polariton_rabi_gap - 0.24).abs() < 1e-12);
        assert!(audit.sted_linewidth_nm < 20.0);
        assert_eq!(audit.multi_flash_sp3_hazards, 0);
        assert!((audit.plucker_lindblad_comp_4_2 - 128.0 / 3.0).abs() < 1e-12);
        assert!((audit.skyrmion_charge - 1.0).abs() < 1e-12);
        assert!(audit.thermo_mag_max_temp_k > 300.0);
        assert!(audit.fusion_3d_steps >= 1);
        assert!(audit.wakefield_3d_omega_p > 0.0);
        assert!(audit.fdtd_momentum_rel_err < 1e-2);
        assert!(audit.mb_bloch_norm_max_err < 1e-8);
        assert!(audit.ptc_k_gap_count > 0);
        assert!((audit.lhat_v2_recovered_eff - 1.0).abs() < 1e-9);
        assert!(audit.bio_repressilator_klein_res < 1e-9);

        // Verify engine step executes MNA + RTD-NDR/SA + CNC repeaters
        let mut eng = SimultrEngine::default();
        let step = eng.step().expect("step succeeds");
        assert_eq!(step.step_count, 1);
        assert!((step.mna_divider_vout_v - 2.5).abs() < 1e-12);
        assert!(step.rtd_sa_g_eff < 0.0);
        assert!((step.cnc_max_spacing_m - 10.0).abs() < 1e-12);
        assert_eq!(step.cnc_station_count, 1000);
        assert!(step.cnc_net_link_gain_db.abs() < 1e-12);
    }

    #[tokio::test]
    async fn tauri_web_router_endpoints_work() {
        let app = build_simultr_router(Arc::new(SharedSimultrApp::default()));

        let res = app
            .clone()
            .oneshot(Request::get("/api/simulators").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(res.status(), StatusCode::OK);
        let body = to_bytes(res.into_body(), 1024 * 1024).await.unwrap();
        let val: serde_json::Value = serde_json::from_slice(&body).unwrap();
        assert_eq!(val["rust_clusters"].as_array().unwrap().len(), 11);
        assert_eq!(val["particlewavefluid_keys"].as_array().unwrap().len(), 20);

        let step_res = app
            .clone()
            .oneshot(Request::post("/api/sim/step").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(step_res.status(), StatusCode::OK);

        let audit_res = app
            .clone()
            .oneshot(Request::get("/api/sim/audit").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(audit_res.status(), StatusCode::OK);

        let sc_res = app
            .clone()
            .oneshot(Request::get("/api/sim/stratton-chu").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(sc_res.status(), StatusCode::OK);
        let sc_val: serde_json::Value =
            serde_json::from_slice(&to_bytes(sc_res.into_body(), 1024 * 1024).await.unwrap()).unwrap();
        assert_eq!(sc_val["cluster_id"], "C3");
        assert!(sc_val["kottler_vs_franz_rel_err"].as_f64().unwrap() < 1e-14);
        assert_eq!(sc_val["drude_yee_passive"], true);

        let lad_res = app
            .clone()
            .oneshot(Request::get("/api/sim/e-rel-ladder").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(lad_res.status(), StatusCode::OK);

        let sb_res = app
            .clone()
            .oneshot(Request::get("/api/sim/soliton-bus").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(sb_res.status(), StatusCode::OK);
        let sb_val: serde_json::Value =
            serde_json::from_slice(&to_bytes(sb_res.into_body(), 1024 * 1024).await.unwrap()).unwrap();
        assert_eq!(sb_val["cluster_id"], "A3");
        assert_eq!(sb_val["nodes"].as_array().unwrap().len(), 7);
        assert_eq!(sb_val["measurement_taps"].as_array().unwrap().len(), 9);
        assert!((sb_val["hud"]["crow_length_mm"].as_f64().unwrap() - 24.0).abs() < 1e-9);
        assert!(sb_val["hud"]["cryo_within_budget"].as_bool().unwrap());

        let sb_post = app
            .clone()
            .oneshot(
                Request::post("/api/sim/soliton-bus")
                    .header("content-type", "application/json")
                    .body(Body::from(r#"{"crow_ng":150,"oam_charge":3}"#))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(sb_post.status(), StatusCode::OK);
        let sbp: serde_json::Value =
            serde_json::from_slice(&to_bytes(sb_post.into_body(), 1024 * 1024).await.unwrap()).unwrap();
        assert!((sbp["hud"]["crow_length_mm"].as_f64().unwrap() - 48.0).abs() < 1e-9);
        assert!((sbp["hud"]["oam_qfim_4l2"].as_f64().unwrap() - 36.0).abs() < 1e-9);

        let oam_res = app
            .clone()
            .oneshot(Request::get("/api/sim/oam-osid").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(oam_res.status(), StatusCode::OK);
        let oam_val: serde_json::Value =
            serde_json::from_slice(&to_bytes(oam_res.into_body(), 1024 * 1024).await.unwrap()).unwrap();
        assert!(oam_val["noisy_tie_osid_gain"].as_f64().unwrap() > 50.0);
        assert!(oam_val["noisy_igpe_osid_gain"].as_f64().unwrap() > 100.0);
        assert_eq!(oam_val["oam_holo_all_7_exact"], true);
        let lad_val: serde_json::Value =
            serde_json::from_slice(&to_bytes(lad_res.into_body(), 1024 * 1024).await.unwrap()).unwrap();
        assert!(lad_val["rs_gl8_sub2_rel_err"].as_f64().unwrap() < 1e-11);

        let m19_res = app
            .clone()
            .oneshot(Request::get("/api/sim/turner-19").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(m19_res.status(), StatusCode::OK);
        let m19_val: serde_json::Value =
            serde_json::from_slice(&to_bytes(m19_res.into_body(), 1024 * 1024).await.unwrap()).unwrap();
        assert_eq!(m19_val["cluster_id"], "C4");
        assert_eq!(m19_val["m19a_allows_chiral_slip"], false);
        assert_eq!(m19_val["m19b_allows_chiral_slip"], true);

        let bands_res = app
            .oneshot(Request::get("/api/sim/bands").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(bands_res.status(), StatusCode::OK);
        let bbody = to_bytes(bands_res.into_body(), 1024 * 1024).await.unwrap();
        let bval: serde_json::Value = serde_json::from_slice(&bbody).unwrap();
        assert_eq!(bval.as_array().unwrap().len(), 10);
    }

    #[tokio::test]
    async fn wgpu_plucker_pipeline_cpu_fallback_preserves_q4() {
        let pipe = WgpuPluckerPipeline::new_with_fallback(true).await;
        let mut items = vec![Plucker6Gpu {
            p12: [1.0, 0.0],
            p13: [0.2, 0.0],
            p14: [0.0, 0.0],
            p23: [0.0, 0.0],
            p24: [0.3, 0.0],
            p34: [0.06, 0.0],
        }];
        pipe.project_batch(&mut items);
        assert_eq!(items.len(), 1);
        let r_re = items[0].p12[0] * items[0].p34[0] - items[0].p13[0] * items[0].p24[0];
        assert!(r_re.abs() < 1e-5);
    }

    #[cfg(feature = "sqlite")]
    #[test]
    fn sqlite_db_persists_runs_and_telemetry() {
        let db = crate::db::SimultrDb::open_in_memory().expect("open in-memory db");
        let run_id = db
            .insert_run(
                "A1",
                "mna-divider",
                "2026-12-22T21:35:00Z",
                r#"{"v_supply":5.0}"#,
                r#"{"vout":2.5}"#,
                Some(".tmp/out.ppm"),
            )
            .expect("insert run");
        db.insert_telemetry(run_id, "vout_v", 2.5).expect("insert metric");
        let runs = db.list_runs(Some("A1")).expect("list runs");
        assert_eq!(runs.len(), 1);
        assert_eq!(runs[0].model_name, "mna-divider");
        assert_eq!(db.get_telemetry(run_id).expect("telemetry"), vec![("vout_v".to_string(), 2.5)]);
    }

    #[cfg(feature = "media")]
    #[test]
    fn oxideav_media_roundtrips_image_audio_and_video() {
        use crate::media::{OxideAvMediaIo, RgbaImage, read_wav_mono_f32};

        let tmp = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../.tmp");
        std::fs::create_dir_all(&tmp).expect("mkdir .tmp");
        let img = RgbaImage::from_rgb(
            4,
            2,
            &[
                255, 0, 0, 0, 255, 0, 0, 0, 255, 255, 255, 0, 0, 255, 255, 255, 0, 255, 128, 128,
                128, 10, 20, 30,
            ],
        )
        .expect("rgb img");
        let mut io = OxideAvMediaIo::new();
        let img_path = tmp.join("simultr_test.ppm");
        io.save_image(&img_path, &img).expect("save image");
        let loaded = RgbaImage::read_ppm(&img_path).expect("read image");
        assert_eq!(loaded, img);

        let wav_path = tmp.join("simultr_test.wav");
        let samples = vec![0.0f32, 0.5, -0.5, 0.25];
        io.save_audio(&wav_path, 16_000, &samples).expect("save wav");
        let (sr, decoded) = read_wav_mono_f32(&wav_path).expect("read wav");
        assert_eq!(sr, 16_000);
        assert_eq!(decoded.len(), 4);
        assert!((decoded[1] - 0.5).abs() < 1e-3);

        let y4m_path = tmp.join("simultr_test.y4m");
        io.save_video(&y4m_path, 24, &[img.clone(), img]).expect("save video");
        let raw_y4m = std::fs::read(&y4m_path).expect("read y4m");
        assert!(raw_y4m.starts_with(b"YUV4MPEG2 W4 H2 F24:1"));
        assert_eq!(io.frames_exported, 3);
        let _ = io.probe_video_decoder("h264");
        let _ = (
            std::fs::remove_file(&img_path),
            std::fs::remove_file(&wav_path),
            std::fs::remove_file(&y4m_path),
        );
    }

    #[cfg(feature = "arrow")]
    #[test]
    fn arrow_batch_builds_columns() {
        let batch = crate::storage::samples_to_arrow_batch(
            vec![0.0, 1.0],
            vec![2.0, 3.0],
            vec![4.0, 5.0],
            vec![10.0, 20.0],
        )
        .expect("arrow batch");
        assert_eq!(batch.num_rows(), 2);
        assert_eq!(batch.num_columns(), 4);
    }

    #[cfg(feature = "vortex")]
    #[tokio::test]
    async fn vortex_async_writer_creates_nonempty_file() {
        let tmp = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../.tmp");
        std::fs::create_dir_all(&tmp).expect("mkdir .tmp");
        let vpath = tmp.join("simultr_test.vortex");
        crate::storage::write_f32_vortex_async(&vpath, vec![1.0, 2.0, 3.0, 4.0])
            .await
            .expect("write vortex");
        let meta = std::fs::metadata(&vpath).expect("vortex file exists");
        assert!(meta.len() > 0);
        let _ = std::fs::remove_file(&vpath);
    }

    #[test]
    fn storage_capabilities_report_enabled_features() {
        let caps = crate::storage::storage_capabilities();
        assert_eq!(caps.sqlite_enabled, cfg!(feature = "sqlite"));
        assert_eq!(caps.hdf5_enabled, cfg!(feature = "hdf5"));
        assert_eq!(caps.vortex_enabled, cfg!(feature = "vortex"));
        assert_eq!(caps.arrow_enabled, cfg!(feature = "arrow"));
    }
}
