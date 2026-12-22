fn print_help() {
    println!(
        "signals-astrolaber {} (tauri-web + wgpu 3D + CubeCL + oxideav)\n\
         \n\
         USAGE:\n\
         \tsignals-astrolaber [OPTIONS]\n\
         \n\
         OPTIONS:\n\
         \t-a, --addr <HOST:PORT>   Listen address (default: 127.0.0.1:8788 or $ASTROLABER_ADDR)\n\
         \t-h, --help               Print help information\n\
         \t-V, --version            Print version information",
        env!("CARGO_PKG_VERSION")
    );
}

#[tokio::main]
async fn main() {
    use std::sync::Arc;
    use signals_astrolaber::server::{SharedAstrolaberApp, build_astrolaber_router};

    let mut addr = std::env::var("ASTROLABER_ADDR").unwrap_or_else(|_| "127.0.0.1:8788".to_string());
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "-h" | "--help" => {
                print_help();
                return;
            }
            "-V" | "--version" => {
                println!("signals-astrolaber {}", env!("CARGO_PKG_VERSION"));
                return;
            }
            "-a" | "--addr" => {
                if let Some(val) = args.next() {
                    addr = val;
                } else {
                    eprintln!("Error: --addr requires a HOST:PORT argument");
                    std::process::exit(2);
                }
            }
            other => {
                eprintln!("Error: unknown argument '{other}'. Run with --help for usage.");
                std::process::exit(2);
            }
        }
    }

    let listener = tokio::net::TcpListener::bind(&addr)
        .await
        .expect("bind signals-astrolaber addr");
    println!("signals-astrolaber tauri-web server listening on http://{addr}");
    let app = build_astrolaber_router(Arc::new(SharedAstrolaberApp::default()));
    axum::serve(listener, app).await.expect("serve axum");
}
