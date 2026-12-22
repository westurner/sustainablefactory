#[cfg(feature = "server")]
#[tokio::main]
async fn main() {
    use std::sync::Arc;
    use signals_simultr::server::{SharedSimultrApp, build_simultr_router};

    let addr = std::env::var("SIMULTR_ADDR").unwrap_or_else(|_| "127.0.0.1:8787".to_string());
    let listener = tokio::net::TcpListener::bind(&addr)
        .await
        .expect("bind signals-simultr addr");
    println!("signals-simultr tauri-web server listening on http://{addr}");
    let app = build_simultr_router(Arc::new(SharedSimultrApp::default()));
    axum::serve(listener, app).await.expect("serve axum");
}

#[cfg(not(feature = "server"))]
fn main() {}
