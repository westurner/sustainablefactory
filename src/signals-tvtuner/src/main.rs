use signals_tvtuner::server::build_tauri_web_router;
use signals_tvtuner::tauri_cmds::SharedTunerApp;

#[tokio::main]
async fn main() {
    let app = SharedTunerApp::new().await;
    let router = build_tauri_web_router(app);
    let addr = std::env::var("TVTUNER_ADDR").unwrap_or_else(|_| "127.0.0.1:3888".to_string());
    let listener = tokio::net::TcpListener::bind(&addr)
        .await
        .expect("bind tauri-web listener");
    println!("signals-tvtuner (tauri-web + wgpu + oxideav) listening on http://{addr}");
    axum::serve(listener, router).await.expect("serve tauri-web");
}
