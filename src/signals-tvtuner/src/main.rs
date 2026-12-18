use signals_tvtuner::logging::{init_log_from_env, parse_log_level, set_log_level, LogLevel};
use signals_tvtuner::server::build_tauri_web_router;
use signals_tvtuner::tauri_cmds::SharedTunerApp;
use signals_tvtuner::tuner_log;

fn print_help() {
    println!(
        "signals-tvtuner {} (tauri-web + wgpu + oxideav + WebUSB)\n\
         \n\
         USAGE:\n\
         \tsignals-tvtuner [OPTIONS]\n\
         \n\
         OPTIONS:\n\
         \t-a, --addr <HOST:PORT>        Listen address (default: 127.0.0.1:3888 or $TVTUNER_ADDR)\n\
         \t-l, --log-level <LEVEL>       Log level: error, warn, info, debug, trace (default: info)\n\
         \t-v, --verbose                 Increase verbosity (-v = debug, -vv = trace)\n\
         \t-h, --help                    Print help information\n\
         \t-V, --version                 Print version information",
        env!("CARGO_PKG_VERSION")
    );
}

#[tokio::main]
async fn main() {
    init_log_from_env();
    let mut addr = std::env::var("TVTUNER_ADDR").unwrap_or_else(|_| "127.0.0.1:3888".to_string());
    let mut args = std::env::args().skip(1);

    while let Some(arg) = args.next() {
        match arg.as_str() {
            "-h" | "--help" => {
                print_help();
                return;
            }
            "-V" | "--version" => {
                println!("signals-tvtuner {}", env!("CARGO_PKG_VERSION"));
                return;
            }
            "-v" => set_log_level(LogLevel::Debug),
            "-vv" | "--verbose" => set_log_level(LogLevel::Trace),
            "-a" | "--addr" => {
                if let Some(val) = args.next() {
                    addr = val;
                } else {
                    eprintln!("Error: --addr requires a HOST:PORT argument");
                    std::process::exit(2);
                }
            }
            "-l" | "--log-level" => {
                if let Some(val) = args.next() {
                    if let Some(lvl) = parse_log_level(&val) {
                        set_log_level(lvl);
                    } else {
                        eprintln!(
                            "Error: invalid log level '{val}' (expected error|warn|info|debug|trace)"
                        );
                        std::process::exit(2);
                    }
                } else {
                    eprintln!("Error: --log-level requires a level argument");
                    std::process::exit(2);
                }
            }
            other => {
                eprintln!("Error: unknown argument '{other}'. Run with --help for usage.");
                std::process::exit(2);
            }
        }
    }

    tuner_log!(LogLevel::Info, "initializing SharedTunerApp (wgpu + oxideav)");
    let app = SharedTunerApp::new().await;
    tuner_log!(LogLevel::Debug, "wgpu gpu_active={}", app.gpu.is_gpu_active());
    let router = build_tauri_web_router(app);

    let listener = match tokio::net::TcpListener::bind(&addr).await {
        Ok(l) => l,
        Err(err) => {
            tuner_log!(LogLevel::Error, "failed to bind listener on {addr}: {err}");
            std::process::exit(1);
        }
    };
    let bound_addr = listener.local_addr().map(|a| a.to_string()).unwrap_or(addr);
    tuner_log!(
        LogLevel::Info,
        "signals-tvtuner (tauri-web + wgpu + oxideav + WebUSB) listening on http://{bound_addr}"
    );
    if let Err(err) = axum::serve(listener, router).await {
        tuner_log!(LogLevel::Error, "server exited with error: {err}");
        std::process::exit(1);
    }
}
