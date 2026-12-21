---
title: "Written Plan: 100% Branch Coverage for signals-tvtuner"
description: "Module-by-module branch inventory, test matrix, headless wgpu/axum testability refactoring, and nightly cargo-llvm-cov CI gate to achieve 100% branch coverage on src/signals-tvtuner."
---

(signals-tvtuner-branch-coverage-plan)=
# Written Plan: 100% Branch Coverage for `signals-tvtuner`

- **Target Crate:** `src/signals-tvtuner/` (`2,419` LOC across `14` Rust source files)
- **Current Baseline:** `9 passed; 0 failed` unit/integration tests (`cargo test`), `cargo-llvm-cov` not yet installed in container.
- **Goal:** Achieve **100% MC/DC-style branch coverage** (`--branch`) across all library modules in `src/signals-tvtuner/src/`.

---

## 1. Tooling & Measurement Setup

1. **Install Nightly + `cargo-llvm-cov` + `llvm-tools-preview`:**
   ```bash
   rustup toolchain install nightly --component llvm-tools-preview
   cargo install cargo-llvm-cov
   ```
2. **Run Branch Coverage Locally & in CI:**
   ```bash
   cargo +nightly llvm-cov --branch --manifest-path src/signals-tvtuner/Cargo.toml \
     --lcov --output-path .tmp/signals-tvtuner-branch.lcov \
     --fail-under-branches 100
   ```
3. **Software Vulkan (`lavapipe` / `mesa-vulkan-drivers`) in CI:**
   In headless Linux containers without a hardware GPU, `WgpuPluckerPipeline::new_headless()` falls back to `device: None`. Installing `mesa-vulkan-drivers` (or setting `VK_ICD_FILENAMES` to `lvp_icd.x86_64.json` + `force_fallback_adapter: true` test helper) exercises both the `wgpu` GPU compute/readback branch and the deterministic CPU fallback branch.

---

## 2. Structural Testability Refactors (Zero Behavior Change)

1. **`tuner.rs`:**
   - Replace `unreachable!()` arms in `step_frame()` nested `match` blocks with direct exhaustive `match` or `let` bindings so the compiler/coverage tool does not emit dead unreachable branch edges.
2. **`wgpu_pipeline.rs`:**
   - Add `pub async fn new_with_fallback(force_fallback: bool) -> Self` (called by `new_headless()` with `false`) so tests can deterministically exercise both `adapter = None` (CPU fallback) and software-adapter GPU execution when available.
3. **`server.rs`:**
   - Add `tower::ServiceExt::oneshot` dev-dependency in `Cargo.toml` (`[dev-dependencies] tower = { version = "0.5", features = ["util"] }`) to test all 8 `axum` routes (`/`, `/api/state`, `/api/params`, `/api/tune`, `/api/scan`, `/api/volume`, `/api/mute`, `/api/step`) directly in-process without binding a TCP port.
4. **`main.rs`:**
   - Keep `main.rs` as a thin 10-line entrypoint delegating to `build_tauri_web_router`, or mark `main` with `#[cfg_attr(coverage_nightly, coverage(off))]` if excluded from library branch gates.

---

## 3. Module-by-Module Branch Inventory & Test Matrix

| Module | Branch Sites | Required Test Cases to Hit 100% of True/False & Match Arms |
| --- | --- | --- |
| `tuner.rs` | 31 | `atsc_rf_channel_freq_hz` for `2..=4`, `5..=6`, `7..=13`, `14..=36`, and fallback `_` (e.g., `99`); `TunerParams::clamped` with `bandwidth_hz = 0`, `SingleStickAliased` (`sample_rate_hz = 0`, `r820t2_if_bw_hz < 6M` and `>= 6M`), `Wideband` (`SoapySdr`, non-`SoapySdr`, and `>= 6.144M`); `tune_channel` hit vs unknown RF miss; `scan_channels` with `snr_db < 15.0` and `>= 15.0`; `set_audio_track`; `step_frame` across all 10 `AtscMode` variants, `rds_enabled = false`, and `virtual_minor = 0` |
| `rds.rs` | 21 | All 5 `RdsOffset` variants (`A, B, C, Cp, D`); `decode_rds_block` pass vs fail; `rbds_callsign_from_pi` for `K...` (`0x1000..=0x54A7`), `W...` (`0x54A8..=0x994F`), out-of-range (`0x0001`), and `c1 >= 26` boundary; `process_group` failing on block 1/2/3/4, Group 0A, Group 2A (`version_b = false`), Group 2B (`version_b = true`), and unknown group (`group_type = 5`); `demodulate_57khz_subcarrier` with empty slice, `fs_hz <= 2*57k`, short trailing chunk, and alternating positive/negative BPSK symbols |
| `dab.rs` | 12 | `dab_band3_freq_hz` for all 10 named blocks (`5A..12D`) + `_` default; `detect_dab_null_symbol` for short buffer / `null_len == 0`, all-zero buffer (`avg_pwr <= 1e-9`), flat non-zero buffer (no dip `< 0.2 * avg_pwr`), dip at `idx = 0`, and dip at `idx > 0`; `demodulate_dqpsk_symbol` hitting all 4 `(re < 0, im < 0)` sign combinations; `decode_dab_frame` with `DabMp2` vs `DabPlusHeAac` and `sym_len < 8` vs `sym_len >= 8` |
| `dtmb.rs` | 10 | `DtmbPnMode::{Pn420, Pn595, Pn945}`; `dtmb_uhf_channel_freq_hz` in-band (`13..=56`) and out-of-band (`1`, `99`); `detect_dtmb_pn_header` with empty/short `iq`, empty/zero `pn`, noise-only (`best_rho < 0.7`), and matched PN at `start = 0` and `start > 0`; `decode_dtmb_frame` locked and unlocked |
| `isdbt.rs` | 9 | `IsdbTMode::{Mode1, Mode2, Mode3}`; `IsdbTLayer::{LayerA, LayerB, LayerC}`; `isdbt_uhf_channel_freq_hz` in-band (`13..=52`) and out-of-band; `one_seg_only = true` vs `false`; `decode_isdbt_frame` across all 3 SNR branches (`rho <= 0.01`, `0.01 < rho < 0.999`, `rho >= 0.999`) |
| `dvbt.rs` | 8 | `DvbStandard::{DvbT, DvbT2}`; `DvbFftSize::{Fft2k, Fft4k, Fft8k, Fft16k, Fft32k}`; `dvbt_uhf_channel_freq_hz` in-band vs out-of-band; `detect_ofdm_cyclic_prefix_lock` short/zero vs valid; `decode_dvbt_frame` across all 3 SNR branches |
| `hd_radio.rs` | 8 | `HdRadioMode::{FmIboc, AmIboc}`; `measure_iboc_sidebands` covering lower, upper, center, and out-of-band bins; `decode_hd_radio_frame` with `digital_lock = true` and `false` (zero IQ) |
| `wgpu_pipeline.rs` | 6 | `project_batch(&mut [])` (empty early return); `project_batch` via software Vulkan (`lavapipe`) GPU compute + readback; `project_batch` via CPU fallback (`device: None`) |
| `radio.rs` | 4 | `demodulate_am_envelope` empty input, `mag > crystal_threshold`, and `mag <= crystal_threshold`; `demodulate_fm_quadrature` `len < 2` and `len >= 2` |
| `oxideav_sink.rs` | 1 | `on_ac4_frame(&[])` (empty) and `on_ac4_frame(&[0xAC, 0x40, ...])` (non-empty) |
| `server.rs` & `tauri_cmds.rs` | — | In-process `oneshot` HTTP tests for all 8 `axum` routes + `cmd_scan_channels` |

---

## 4. Execution Phases

1. **Phase 1 — Refactor Dead `unreachable!()` & Expose Test Hooks:** Clean up `tuner.rs` nested matches, add `WgpuPluckerPipeline::new_with_fallback`, and add `tower` (`util`) dev-dependency.
2. **Phase 2 — Add Exhaustive Unit & Route Tests:** Implement the test matrix in `src/signals-tvtuner/tests/branch_coverage.rs` (or module `#[cfg(test)]` blocks).
3. **Phase 3 — Measure & Gate:** Run `cargo +nightly llvm-cov --branch --fail-under-branches 100` in CI and archive `.tmp/signals-tvtuner-branch.lcov`.
