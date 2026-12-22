pub mod colorify;
pub mod cosmic_ray;
pub mod cubecl_kernels;
pub mod orbital;
pub mod server;
pub mod telescope;
pub mod wgpu_orbit;
pub mod wormhole;

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use axum::body::{Body, to_bytes};
    use http::{Request, StatusCode};
    use tower::ServiceExt;

    use crate::colorify::{AstrophotographyPalette, colorify_three_band_image};
    use crate::cosmic_ray::run_ngc4151_cosmic_ray_study;
    use crate::cubecl_kernels::{batch_asinh_stretch_cpu, batch_inverse_r3_cpu};
    use crate::orbital::{OrbitSimulation, orbit_gravity_models, turner_model_17_uv_transfer};
    use crate::server::{SharedAstrolaberApp, build_astrolaber_router};
    use crate::telescope::{
        encode_sensor_fits, observatory_sensor_catalog, process_telescope_observation,
    };
    use crate::wgpu_orbit::{BodyGpu, WgpuOrbitPipeline};
    use crate::wormhole::{WormholeParams, run_wormhole_study};

    #[test]
    fn observatory_catalog_and_fits_media_pipeline_work() {
        let sensors = observatory_sensor_catalog();
        assert_eq!(sensors.len(), 5);
        assert_eq!(sensors[0].total_active_pixels, 16_777_216);
        assert_eq!(sensors[0].spatial_grassmannian_dim_r, 67_108_848);

        let tmp = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../.tmp/astrolaber_unit");
        let (photo, res) = process_telescope_observation(
            "hst-acs-wfc",
            None,
            AstrophotographyPalette::HubbleSho,
            Some(&tmp),
        )
        .expect("process ngc4151 fixture");
        assert!(photo.width > 0 && photo.height > 0);
        assert!(res.cosmic_ray_clusters >= 1);
        assert!(res.four_exposure_cr_survival_px < 1.0);
        assert!(res.output_photo_path.is_some());
        assert!(res.output_audio_path.is_some());
        assert!(res.output_video_path.is_some());

        // Round-trip synthetic FITS primary HDU for JWST NIRCam colorification
        let fits = encode_sensor_fits(8, 8, vec![120.0; 64]).expect("encode fits");
        let (_img2, res2) = process_telescope_observation(
            "jwst-nircam",
            Some(&fits),
            AstrophotographyPalette::JwstNirCam,
            None,
        )
        .expect("process fits");
        assert_eq!(res2.width, 8);
        assert_eq!(res2.height, 8);

        let _ = std::fs::remove_dir_all(&tmp);
    }

    #[test]
    fn colorify_cosmic_rays_wormhole_and_cubecl_fallbacks_work() {
        let img = colorify_three_band_image(
            2,
            2,
            &[0.1, 0.5, 0.9, 0.2],
            &[0.2, 0.4, 0.6, 0.8],
            &[0.9, 0.3, 0.1, 0.5],
            AstrophotographyPalette::NgrWideField,
            0.1,
            10.0,
        )
        .expect("colorify");
        assert_eq!(img.pixels.len(), 16);

        let (cr_summary, overlay) = run_ngc4151_cosmic_ray_study(3.65, 15.0, 10.0);
        let (cr_lvp, _) = run_ngc4151_cosmic_ray_study(4.5, 15.0, 10.0);
        assert!(cr_summary.total_clusters >= 1);
        assert!(cr_summary.total_deposited_energy_ev > 0.0);
        assert!(
            ((cr_lvp.total_deposited_energy_ev / cr_summary.total_deposited_energy_ev) - (4.5 / 3.65))
                .abs()
                < 1e-6
        );
        assert!(cr_summary.acs_4exp_coincidence_pixels < 1.0);
        assert_eq!(overlay.pixels.len(), (overlay.width * overlay.height * 4) as usize);

        let miri_fits = encode_sensor_fits(4, 4, vec![10.0; 16]).expect("encode miri fits");
        let (_, miri_res) = process_telescope_observation(
            "jwst-miri",
            Some(&miri_fits),
            AstrophotographyPalette::JwstNirCam,
            None,
        )
        .expect("process miri");
        assert!((miri_res.four_exposure_cr_survival_px - 1_056_768.0 * 0.015f64.powi(4)).abs() < 1e-6);

        let wh = run_wormhole_study(&WormholeParams::default());
        assert!(wh.flare_out_satisfied);
        assert!(wh.nec_violated_at_throat);
        assert!((wh.ddf_acoustic_horizon_r_h - 1.0).abs() < 1e-12);

        let stretched = batch_asinh_stretch_cpu(&[0.0, 0.5, 1.0], 0.1, 10.0);
        assert!((stretched[0] - 0.0).abs() < 1e-6);
        assert!((stretched[2] - 1.0).abs() < 1e-6);
        let ir3 = batch_inverse_r3_cpu(&[3.0], 1.0);
        assert!((ir3[0] - 0.125).abs() < 1e-6); // 1 / 4^(3/2) = 1/8
    }

    #[tokio::test]
    async fn orbit_turner_models_momentum_conservation_and_wgpu_fallback() {
        let models = orbit_gravity_models();
        assert_eq!(models.len(), 16);
        for m in &models {
            assert_eq!(crate::orbital::model_has_ddf(m.id), m.has_ddf);
        }
        assert!((turner_model_17_uv_transfer(0.0, 1.0) - 1.0).abs() < 1e-12);

        let mut sim = OrbitSimulation::default();
        let p0 = sim.total_momentum();
        let e0 = sim.total_energy();
        sim.step(0.5, 16);
        let p1 = sim.total_momentum();
        let e1 = sim.total_energy();
        for axis in 0..3 {
            assert!((p1[axis] - p0[axis]).abs() < 1e-9);
        }
        assert!((e1 - e0).abs() < 1e-4);

        // wgpu 3D pipeline headless fallback
        let pipe = WgpuOrbitPipeline::new_with_fallback(true).await;
        let mut bodies = vec![
            BodyGpu { pos_mass: [0.0, 0.0, 0.0, 1.0], vel_pad: [0.0; 4] },
            BodyGpu { pos_mass: [1.0, 0.0, 0.0, 1e-5], vel_pad: [0.0, 1.0, 0.0, 0.0] },
        ];
        pipe.step_batch(&mut bodies, 0.01, 1.0, 0.02);
        assert!(bodies[1].vel_pad[0] < 0.0); // pulled toward Sun at origin
    }

    #[tokio::test]
    async fn astrolaber_router_serves_all_endpoints_and_logs_sqlite() {
        let app = build_astrolaber_router(Arc::new(SharedAstrolaberApp::default()));
        for path in ["/api/capabilities", "/api/sensors", "/api/orbit/models"] {
            let res = app
                .clone()
                .oneshot(Request::get(path).body(Body::empty()).unwrap())
                .await
                .unwrap();
            assert_eq!(res.status(), StatusCode::OK, "GET {path} failed");
        }
        let tele_res = app
            .clone()
            .oneshot(
                Request::post("/api/telescope/process")
                    .header("content-type", "application/json")
                    .body(Body::from(r#"{"sensor_id":"hst-acs-wfc","palette":"hubble-sho"}"#))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(tele_res.status(), StatusCode::OK);

        let wh_res = app
            .clone()
            .oneshot(
                Request::post("/api/wormhole/study")
                    .header("content-type", "application/json")
                    .body(Body::from(r#"{"throat_radius":1.0,"r_max":5.0,"samples":12,"ddf_mass_length":0.5}"#))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(wh_res.status(), StatusCode::OK);

        let runs_res = app
            .oneshot(Request::get("/api/runs").body(Body::empty()).unwrap())
            .await
            .unwrap();
        assert_eq!(runs_res.status(), StatusCode::OK);
        let body = to_bytes(runs_res.into_body(), 1024 * 1024).await.unwrap();
        let runs: serde_json::Value = serde_json::from_slice(&body).unwrap();
        assert_eq!(runs.as_array().unwrap().len(), 2);
    }
}
