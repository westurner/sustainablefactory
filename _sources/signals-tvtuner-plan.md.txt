---
title: "Written Plan: signals-tvtuner (tauri-web + wgpu + oxideav) ATSC 1.0/3.0 TV Tuner Crate"
description: "Phased implementation plan for the signals-tvtuner Rust crate integrating Tauri-web IPC/UI, wgpu WGSL compute/render shaders for Grassmannian Plücker Q4/McWeeny/Bistatic visualization, and oxideav media decoding with full params, channels, and volume controls."
---

(signals-tvtuner-plan)=
# Written Plan: `signals-tvtuner` (`tauri-web` + `wgpu` + `oxideav`) ATSC 1.0/3.0 TV Tuner Crate

- **Author:** Wes Turner
- **Owning Paper:** [Grassmannian ATSC 1.0/3.0 Decoding with RTL-SDR, `wgpu`, `oxideav`, and `signals-tvtuner`](grassmannian-atsc-rtl-sdr-tvtuner-paper.md)
- **Primary Source Chat Provenance:** `data/chats/Decoding-ATSC-with-RTL-SDR.md` (`6609` lines)
- **Verified Foundation:**
  - Lean 4: `Signals.ATSC` (`KleinQuadric`, `McWeenyQCI`, `PlabicEqualizer`, reusing `Signals.SatoGrassmannian.SchubertQFIM`, `Signals.DFT.mcweenyPurificationPoly`, and `Signals.Plabic.gr24HomogeneousVRC`) and `Signals.ATSC3` (`ZadoffChuQCI`, `BCHSyndrome`)
  - Rust + PyO3: `src/signals/numerical_adapter/src/atsc/` (`bench`, `fec`, `bch`, `occlusion_solver`, `cmaf_demux`, `stitch`)
  - Python + SymPy: `sustainablefactory/atsc.py` and `tests/test_atsc_sympy_pyo3.py`

---

## 1. Objectives & Architecture

Create `src/signals-tvtuner/` as a standalone Rust crate depending on:
- `signals-numerical-adapter` (path `../signals/numerical_adapter`) for ATSC 1.0/3.0 FEC (`AtscFecPipeline`), `Atsc3BchDecoder`, `project_q4`, `mcweeny_4x4`, `qci_causal_asymmetry`, `CoherentStitcher`, `demux_cmaf_to_oxideav`, and `solve_occlusion_3d`.
- `wgpu` for WGSL GPU compute (Plücker $Q_4$ Newton–Cayley projection + McWeeny $3P^2 - 2P^3$ rank-2 projector update) and WebGPU/WGSL bistatic ellipsoid & 8-VSB constellation rendering, with a deterministic CPU fallback when running in headless CI without a Vulkan/GL adapter.
- `oxideav` (`0.0.7`) for media facade registration, HEVC/MPEG-2 video + AC-4/AC-3 audio sink dispatch, and PCM volume/mute scaling.
- `tauri-web` dual-mode interface:
  1. **Headless / Browser `tauri-web` HTTP + JSON-RPC/WebSocket server** (`axum` / `tokio`) serving `web/` and exposing the exact same command schema as Tauri IPC (`get_tuner_state`, `set_tuner_params`, `tune_channel`, `scan_channels`, `set_volume`, `toggle_mute`, `step_tuner_frame`), so it builds and passes tests in Linux containers without `webkit2gtk`.
  2. **Optional `tauri-desktop` feature** (`tauri = "2"`) for native desktop bundling when system WebKitGTK is present.

---

## 2. TV Tuner Interface Specification

### 2.1 Tuner Parameters (`TunerParams`)
- `mode`: `AtscMode::Atsc1_8Vsb` | `AtscMode::Atsc3_Cofdm`
- `center_freq_hz`: `u64` (UHF/VHF ATSC RF center frequency, e.g., `503_000_000` for RF Ch 19)
- `bandwidth_hz`: `u32` (default `6_000_000`)
- `rf_gain_db`: `f32` (`0.0..=49.6` dB)
- `qci_threshold`: `f32` (`0.0..=1.0`, reliability gate for VRC/QCI erasure flagging)
- `gshp_eta`: `f32` (Schubert tangent step $\eta$ for G-SHP-OSID)
- `mcweeny_interval`: `u32` (symbols per McWeeny $3P^2 - 2P^3$ pass, e.g., `12`)
- `subspace_rank`: `u8` (default `2` on $\mathrm{Gr}_{\mathbb{C}}(2,4)$)
- `iq_source`: `Synthetic` | `File(PathBuf)` | `RtlSdr { device_index: u32, dual_stick: bool }`

### 2.2 Channels (`ChannelEntry` & `ChannelMap`)
- Built-in ATSC UHF/VHF channel table (RF channels 2–36, virtual channels `major.minor` such as `19.1`, `19.2`, `36.1`, `7.1`)
- `tune_channel(rf_channel, virtual_major, virtual_minor)` updates `center_freq_hz`, resets `AtscFecPipeline` / `AtscSync`, and returns updated `TunerState`.
- `scan_channels()` sweeps configured RF frequencies, computes QCI causal asymmetry + SNR + lock status, and populates `channels`.

### 2.3 Volume & Audio (`VolumeState` & `OxideAvTunerSink`)
- `volume`: `f32` clamped to `[0.0, 1.0]`
- `muted`: `bool`
- `audio_track`: `u8` (primary / SAP / AC-4 dialogue enhancement)
- `OxideAvTunerSink` implements `OxideAvMediaSink`, registers with `oxideav`, applies `effective_gain = if muted { 0.0 } else { volume }` to decoded PCM frames, and tracks `video_nalus_decoded`, `audio_frames_decoded`, and `peak_audio_level`.

---

## 3. Verification Plan

1. **Unit & Integration Tests (`cargo test` in `src/signals-tvtuner`)**:
   - `TunerParams` validation & clamping (`rf_gain_db`, `qci_threshold`, `gshp_eta`).
   - `ChannelMap` scan, frequency lookup, and channel switching (`tune_channel`).
   - `VolumeState` & `OxideAvTunerSink` volume scaling, mute/unmute, and CMAF HEVC/AC-4 dispatch.
   - `wgpu` WGSL shader syntax/pipeline validation (with headless adapter if available and CPU parity check).
   - `tauri-web` command router round-trip (`get_tuner_state`, `set_tuner_params`, `tune_channel`, `set_volume`, `toggle_mute`, `step_tuner_frame`).
2. **Documentation & Complexity Paper**:
   - Write `docs/grassmannian-atsc-rtl-sdr-tvtuner-paper.md` in MyST Markdown detailing the implemented mechanics and $O(r^2)$ vs. $O(L)$ / $O(N \log N)$ / GF($2^m$) Frobenius complexity advantages.
   - Run `make -C docs html` and `git diff --check`.
