pub mod catalog;
pub mod engine;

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
        assert_eq!(cat.len(), 8);
        assert_eq!(PARTICLEWAVEFLUID_SIM_KEYS.len(), 19);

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
        assert_eq!(val["rust_clusters"].as_array().unwrap().len(), 8);
        assert_eq!(val["particlewavefluid_keys"].as_array().unwrap().len(), 19);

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
}
