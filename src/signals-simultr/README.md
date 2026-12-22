# `signals-simultr`

Unified multi-physics simulator shell (`tauri-web` + `wgpu` + `wasm32`) over `signals-numerical-adapter`, with optional SQLite, HDF5, Vortex, Arrow, and `oxideav` image/audio/video support.

## Links

- **Source:** https://github.com/westurner/sustainablefactory/tree/main/src/signals-simultr
- **Docs:**
  - https://github.com/westurner/sustainablefactory/blob/main/docs/signals-simultr-plan.md
  - https://github.com/westurner/sustainablefactory/blob/main/docs/grassmannian-signals-simultr-unified-platform-paper.md
  - https://github.com/westurner/sustainablefactory/blob/main/docs/grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md

## Features

| Feature | Purpose |
| :--- | :--- |
| `server` *(default)* | `axum`/`tokio` `tauri-web` API (`/api/simulators`, `/api/sim/params`, `/api/sim/step`, `/api/sim/audit`, `/api/sim/bands`) + `wgpu` Plücker Q4 compute pipeline |
| `wasm` | `wasm-bindgen` exports targeting `wasm32-unknown-unknown` (no `axum`/`tokio`/`wgpu`) |
| `tauri-desktop` | Enables optional native desktop WebView shell (`tauri = "2"`) |
| `sqlite` | `SimultrDb` (`rusqlite` bundled) for run and scalar telemetry persistence |
| `hdf5` | `inspect_hdf5_file` via `hdf5-pure` (forwarded to `signals-numerical-adapter/hdf5`) |
| `vortex` | Async-safe `write_f32_vortex_async` compressed columnar writer (`vortex 0.86.1`) |
| `arrow` | `samples_to_arrow_batch` (`arrow-array` / `arrow-schema 59.3.x`) |
| `storage` | Meta-feature enabling `sqlite`, `hdf5`, `vortex`, and `arrow` |
| `media` | `OxideAvMediaIo` (`oxideav 0.0.7`) plus lossless PPM image, PCM WAV audio, and `.y4m` video I/O |

## Install (from source)

```bash
git clone https://github.com/westurner/sustainablefactory.git
cd sustainablefactory

# Native server with all storage & media features
cargo build --release --manifest-path src/signals-simultr/Cargo.toml \
  --features "server sqlite media arrow hdf5 vortex"

# WebAssembly tooling (idempotent; installs wasm32 target, wasm-bindgen-cli, wasm-pack)
bash scripts/install_wasm_tools.sh
cargo build --manifest-path src/signals-simultr/Cargo.toml \
  --target wasm32-unknown-unknown --no-default-features --features wasm
wasm-bindgen --target web --out-dir .tmp/signals-simultr-pkg \
  src/signals-simultr/target/wasm32-unknown-unknown/debug/signals_simultr.wasm
```

## Usage

```bash
# CLI help & version
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --help
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --version

# Run headless tauri-web API server (default 127.0.0.1:8787 or $SIMULTR_ADDR)
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --addr 127.0.0.1:8787

# Run full feature-gated test suite
cargo test --manifest-path src/signals-simultr/Cargo.toml \
  --features "server sqlite media arrow hdf5 vortex"
```

## Contributing

Issues and pull requests are welcome at https://github.com/westurner/sustainablefactory. Run `cargo test --manifest-path src/signals-simultr/Cargo.toml --features "server sqlite media arrow hdf5 vortex"` and `git diff --check` before submitting.

## License

Licensed under the Apache License, Version 2.0 (`Apache-2.0`).

## Citations

### This Package

```bibtex
@software{turner2026signals_simultr,
  author  = {Turner, Wes},
  title   = {signals-simultr: Unified tauri-web, wgpu, and wasm32 multi-physics simulator shell},
  year    = {2026},
  url     = {https://github.com/westurner/sustainablefactory/tree/main/src/signals-simultr},
  license = {Apache-2.0}
}
```

### Packages & Methods Implemented

```bibtex
@software{wasm_bindgen,
  author = {{rustwasm Contributors}},
  title  = {wasm-bindgen: Facilitating high-level interactions between Wasm modules and JavaScript},
  url    = {https://github.com/rustwasm/wasm-bindgen}
}

@software{oxideav,
  author = {{oxideav Contributors}},
  title  = {oxideav: Pure-Rust audio/video pipeline and codec runtime},
  url    = {https://crates.io/crates/oxideav}
}

@software{rusqlite,
  author = {Gallagher, John and {rusqlite Contributors}},
  title  = {rusqlite: Ergonomic wrapper for SQLite in Rust},
  url    = {https://github.com/rusqlite/rusqlite}
}

@article{ho1975mna,
  author  = {Ho, Chung-Wen and Ruehli, Albert E. and Brennan, Pierce A.},
  title   = {The Modified Nodal Approach to Network Analysis},
  journal = {IEEE Transactions on Circuits and Systems},
  volume  = {22},
  number  = {6},
  pages   = {504--509},
  year    = {1975},
  doi     = {10.1109/TCS.1975.1084079}
}
```

See: citations.bib