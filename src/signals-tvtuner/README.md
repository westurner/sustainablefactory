# `signals-tvtuner`

Multi-band SDR TV & Radio Tuner (`tauri-web` + `wgpu` + `oxideav` + pure-Rust `nusb` RTL-SDR + WebUSB).

> **Alpha-Quality Software Notice:**
> `signals-tvtuner` is **alpha-quality software**. Hardware testing so far has been performed with **only a single-stick RTL-SDR** (`Nooelec NESDR SMart v5`, `0bda:2838`, `3.2 MS/s` max).
> - **Working over-the-air decoders so far:** **FM Radio** (`88.1–107.9 MHz`, stereo/mono + live RBDS/RDS) and **NOAA WX Radio** (`162.400–162.550 MHz`, NBFM + 1050 Hz / SAME).
> - **Other modes (`ATSC 1.0/3.0`, `AM`, `HD Radio`, `DVB-T/T2`, `DAB/DAB+`, `ISDB-T`, `DTMB`):** Implemented with unit/integration tests and synthetic fixtures; live over-the-air ATSC 1.0 video lock and dual-stick coherent / wideband (`>= 6.4 MS/s`) captures have not been verified on hardware yet because only a single-stick RTL-SDR was available for testing.

## Quick Start

```bash
# Build & run local web/desktop server (pure-Rust nusb LocalUSB + WebUSB)
cargo run --manifest-path src/signals-tvtuner/Cargo.toml -- --addr 127.0.0.1:3889 --log-level info

# Run unit & integration tests
cargo test --manifest-path src/signals-tvtuner/Cargo.toml -- --test-threads=1

# Run live Knoxville, TN hardware tests (requires NESDR SMart v5 plugged in)
TVTUNER_TEST_REGION=knoxville cargo test --manifest-path src/signals-tvtuner/Cargo.toml test_knoxville_ -- --test-threads=1
```
