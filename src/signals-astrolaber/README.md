# `signals-astrolaber`

astronomical imaging, colorification, cosmic-ray telemetry, Morris–Thorne/DDF wormhole study, and planetary orbital simulator (`amplitudegravitysim` re-implemented in Rust with `Signals.DDF` and all 11 Turner gravity models through `17a`/`17b`), built on `signals-simultr` with `tauri-web` + `wgpu` 3D + optional `CubeCL`.

## Links

- **Source:** https://github.com/westurner/sustainablefactory/tree/main/src/signals-astrolaber
- **Docs:**
  - https://github.com/westurner/sustainablefactory/blob/main/docs/signals-simultr-plan.md
  - https://github.com/westurner/sustainablefactory/blob/main/docs/grassmannian-signals-simultr-unified-platform-paper.md
  - https://github.com/westurner/sustainablefactory/blob/main/docs/grassmannian-multispectral-hubble-medical-nanoimaging-paper.md

## Features

| Feature | Purpose |
| :--- | :--- |
| *(default)* | `axum`/`tokio` `tauri-web` server, `signals-simultr` (`server`, `sqlite`, `media`/`oxideav`), `wgpu` 3D orbital compute dispatch (`dispatch_gpu()` + CPU fallback), Hubble/JWST/NGR FITS processing |
| `tauri-desktop` | Enables optional native desktop WebView shell (`tauri = "2"`) |
| `cubecl` | Enables `cubecl_inverse_r3_kernel` (`cubecl 0.11.4`) |
| `cubecl-wgpu` | Enables `CubeCL` `wgpu` / Vulkan / SPIR-V backend (no LLVM required) |
| `cubecl-cpu` | Enables `CubeCL` CPU backend *(note: `pliron-llvm 0.19.0` currently conflicts with `llvm-sys 231.0.6` in some environments)* |
| `hdf5` / `vortex` / `arrow` / `storage` | Forwarded to `signals-simultr` scientific storage features |

## Install (from source)

```bash
git clone https://github.com/westurner/sustainablefactory.git
cd sustainablefactory

cargo build --release --manifest-path src/signals-astrolaber/Cargo.toml
# Or with CubeCL wgpu/Vulkan backend
cargo check --manifest-path src/signals-astrolaber/Cargo.toml --features cubecl-wgpu
```

## Usage

```bash
# CLI help & version
cargo run --manifest-path src/signals-astrolaber/Cargo.toml -- --help
cargo run --manifest-path src/signals-astrolaber/Cargo.toml -- --version

# Run local tauri-web UI & API server (default 127.0.0.1:8788 or $ASTROLABER_ADDR)
cargo run --manifest-path src/signals-astrolaber/Cargo.toml -- --addr 127.0.0.1:8788

# Run tests
cargo test --manifest-path src/signals-astrolaber/Cargo.toml
```

### API Endpoints

- `GET /api/capabilities` — storage & `cubecl` feature status
- `GET /api/sensors` — `HST ACS/WFC`, `HST WFC3/UVIS`, `JWST NIRCam`, `JWST MIRI`, `NGR WFI` catalog
- `POST /api/telescope/process` — FITS/NGC 4151 ingestion, CR masking, colorification, optional `.ppm`/`.wav`/`.y4m` export
- `POST /api/cosmic-rays/study` — 8-connected CCL `Dot`/`Worm`/`Streak` telemetry & overlay
- `POST /api/wormhole/study` — geometric Morris–Thorne/DDF throat analog *(mathematical model only)*
- `GET /api/orbit/models` & `POST /api/orbit/step` — velocity-Verlet N-body (`16` models incl. `signals-ddf` and `turner-3-6`..`turner-17b`)
- `GET /api/runs` — SQLite run history

## Contributing

Issues and pull requests are welcome at https://github.com/westurner/sustainablefactory. Run `cargo test --manifest-path src/signals-astrolaber/Cargo.toml`, `cargo check --manifest-path src/signals-astrolaber/Cargo.toml --features cubecl-wgpu`, and `git diff --check` before submitting.

## License

Licensed under the Apache License, Version 2.0 (`Apache-2.0`).

## Citations

### This Package

```bibtex
@software{turner2026signals_astrolaber,
  author  = {Turner, Wes},
  title   = {signals-astrolaber: Astronomical imaging, colorification, cosmic-ray, wormhole, and wgpu 3D orbital simulator},
  year    = {2026},
  url     = {https://github.com/westurner/sustainablefactory/tree/main/src/signals-astrolaber},
  license = {Apache-2.0}
}
```

### Packages & Methods Implemented

```bibtex
@software{cubecl,
  author = {{Tracel AI Contributors}},
  title  = {CubeCL: Multi-platform high-performance compute language extension for Rust},
  url    = {https://github.com/tracel-ai/cubecl}
}

@article{lupton2004color,
  author  = {Lupton, Robert and Blanton, Michael R. and Fekete, George and Hogg, David W. and O'Mullane, Wil and Szalay, Alex and Wherry, Nicholas},
  title   = {Preparing Red-Green-Blue Images from CCD Data},
  journal = {Publications of the Astronomical Society of the Pacific},
  volume  = {116},
  number  = {816},
  pages   = {133--137},
  year    = {2004},
  doi     = {10.1086/382245}
}

@article{morris1988wormholes,
  author  = {Morris, Michael S. and Thorne, Kip S.},
  title   = {Wormholes in spacetime and their use for interstellar travel: A tool for teaching general relativity},
  journal = {American Journal of Physics},
  volume  = {56},
  number  = {5},
  pages   = {395--412},
  year    = {1988},
  doi     = {10.1119/1.15620}
}

@article{miles2021cr,
  author  = {Miles, Nathan D. and {STScI ACS Team}},
  title   = {HST Cosmic Ray Characterization and Rejection},
  journal = {STScI Instrument Science Report},
  year    = {2021}
}
```
