#[tokio::main]
async fn main() {
    use std::sync::Arc;
    use signals_astrolaber::server::{SharedAstrolaberApp, build_astrolaber_router};

    let addr = std::env::var("ASTROLABER_ADDR").unwrap_or_else(|_| "127.0.0.1:8788".to_string());
    let listener = tokio::net::TcpListener::bind(&addr)
        .await
        .expect("bind signals-astrolaber addr");
    println!("signals-astrolaber tauri-web server listening on http://{addr}");
    let app = build_astrolaber_router(Arc::new(SharedAstrolaberApp::default()));
    axum::serve(listener, app).await.expect("serve axum");
}
