# `signals-tvtuner`

Multi-band SDR TV & Radio Tuner (`tauri-web` + `wgpu` + `oxideav` + pure-Rust `nusb` RTL-SDR + WebUSB).

> **Alpha-Quality Software Notice:**
> `signals-tvtuner` is **alpha-quality software**. Hardware testing so far has been performed with **only a single-stick RTL-SDR** (`Nooelec NESDR SMart v5`, `0bda:2838`, `3.2 MS/s` max).
> - **Working over-the-air decoders so far:** **FM Radio** (`88.1–107.9 MHz`, stereo/mono + live RBDS/RDS) and **NOAA WX Radio** (`162.400–162.550 MHz`, NBFM + 1050 Hz / SAME).
> - **Other modes (`ATSC 1.0/3.0`, `AM`, `HD Radio`, `DVB-T/T2`, `DAB/DAB+`, `ISDB-T`, `DTMB`):** Implemented with unit/integration tests and synthetic fixtures; live over-the-air ATSC 1.0 video lock and dual-stick coherent / wideband (`>= 6.4 MS/s`) captures have not been verified on hardware yet because only a single-stick RTL-SDR was available for testing.

## Links

- **Source:** https://github.com/westurner/sustainablefactory/tree/main/src/signals-tvtuner
- **Docs:**
  - https://github.com/westurner/sustainablefactory/blob/main/docs/signals-tvtuner-plan.md
  - https://github.com/westurner/sustainablefactory/blob/main/docs/grassmannian-signals-simultr-unified-platform-paper.md

## Features

| Feature | Purpose |
| :--- | :--- |
| *(default)* | `axum`/`tokio` `tauri-web` server, `wgpu` Plücker compute pipeline, `oxideav` media sink, `rusqlite` station database, pure-Rust `nusb` RTL-SDR USB transport |
| `soapy` | Forwards `signals-numerical-adapter/soapy` for optional SoapySDR wideband capture |
| `tauri-desktop` | Enables optional native desktop WebView shell (`tauri = "2"`) |

## Install (from source)

```bash
git clone https://github.com/westurner/sustainablefactory.git
cd sustainablefactory

cargo build --release --manifest-path src/signals-tvtuner/Cargo.toml
```

## Usage

```bash
# CLI help & version
cargo run --manifest-path src/signals-tvtuner/Cargo.toml -- --help
cargo run --manifest-path src/signals-tvtuner/Cargo.toml -- --version

# Run local web/desktop server (default 127.0.0.1:3888 or $TVTUNER_ADDR)
cargo run --manifest-path src/signals-tvtuner/Cargo.toml -- --addr 127.0.0.1:3889 --log-level info

# Run unit tests (fast; note tests/branch_coverage.rs has long-running integration tests)
cargo test --manifest-path src/signals-tvtuner/Cargo.toml --lib -- --test-threads=1

# Run live Knoxville, TN hardware tests (requires NESDR SMart v5 plugged in)
TVTUNER_TEST_REGION=knoxville cargo test --manifest-path src/signals-tvtuner/Cargo.toml test_knoxville_ -- --test-threads=1
```

## Contributing

Issues and pull requests are welcome at https://github.com/westurner/sustainablefactory. Run `cargo test --manifest-path src/signals-tvtuner/Cargo.toml --lib` and `git diff --check` before submitting.

## License

Licensed under the Apache License, Version 2.0 (`Apache-2.0`).

## Citations

### This Package

```bibtex
@software{turner2026signals_tvtuner,
  author  = {Turner, Wes},
  title   = {signals-tvtuner: Multi-band SDR TV and Radio Tuner with tauri-web, wgpu, oxideav, and pure-Rust nusb},
  year    = {2026},
  url     = {https://github.com/westurner/sustainablefactory/tree/main/src/signals-tvtuner},
  license = {Apache-2.0}
}
```

### Packages & Methods Implemented

```bibtex
@software{oxideav,
  author = {{oxideav Contributors}},
  title  = {oxideav: Pure-Rust audio/video pipeline and codec runtime},
  url    = {https://crates.io/crates/oxideav}
}

@software{wgpu,
  author = {{gfx-rs Contributors}},
  title  = {wgpu: Cross-platform, safe, pure-Rust graphics and compute API},
  url    = {https://github.com/gfx-rs/wgpu}
}

@software{nusb,
  author = {Mehne, Kevin and {nusb Contributors}},
  title  = {nusb: Pure-Rust cross-platform USB host library},
  url    = {https://github.com/kevinmehne/nusb}
}

@techreport{atsc_a53,
  author      = {{Advanced Television Systems Committee}},
  title       = {ATSC Digital Television Standard (A/53)},
  institution = {ATSC},
  year        = {2013},
  url         = {https://www.atsc.org/atsc-documents/a53-atsc-digital-television-standard/}
}
```
