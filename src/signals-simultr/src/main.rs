#[cfg(feature = "server")]
fn print_help() {
    println!(
        "signals-simultr {} (tauri-web + wgpu + wasm32)\n\
         \n\
         USAGE:\n\
         \tsignals-simultr [OPTIONS]\n\
         \n\
         OPTIONS:\n\
         \t-a, --addr <HOST:PORT>   Listen address (default: 127.0.0.1:8787 or $SIMULTR_ADDR)\n\
         \t-h, --help               Print help information\n\
         \t-V, --version            Print version information",
        env!("CARGO_PKG_VERSION")
    );
}

#[cfg(feature = "server")]
#[tokio::main]
async fn main() {
    use std::sync::Arc;
    use signals_simultr::server::{SharedSimultrApp, build_simultr_router};

    let mut addr = std::env::var("SIMULTR_ADDR").unwrap_or_else(|_| "127.0.0.1:8787".to_string());
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "-h" | "--help" => {
                print_help();
                return;
            }
            "-V" | "--version" => {
                println!("signals-simultr {}", env!("CARGO_PKG_VERSION"));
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
        .expect("bind signals-simultr addr");
    println!("signals-simultr tauri-web server listening on http://{addr}");
    let app = build_simultr_router(Arc::new(SharedSimultrApp::default()));
    axum::serve(listener, app).await.expect("serve axum");
}

#[cfg(not(feature = "server"))]
fn main() {
    println!("signals-simultr {} (built without 'server' feature)", env!("CARGO_PKG_VERSION"));
}
