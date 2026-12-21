---
title: "Written Plan: Native Desktop Local-USB SDR Execution and Real RF Signal Lock (AM/WX -> FM/RBDS -> ATSC 1.0/3.0)"
description: "Phased engineering plan to run signals-tvtuner with a local USB SDR device (SoapySDR / rtl_sdr / librtlsdr) bypassing WebUSB kernel-driver limits, and achieve real RF signal lock sequentially on AM/WX, FM/RBDS, and ATSC 1.0/3.0."
---

(signals-tvtuner-desktop-usb-signal-lock-plan)=
# Written Plan: Native Desktop Local-USB SDR Execution and Real RF Signal Lock

## 1. Why Move from Browser WebUSB to Local USB Device (`signals-tvtuner` Desktop / Local Backend)

Browser WebUSB (`navigator.usb`) on Linux/Windows faces two structural blockers for RTL-SDR (`0bda:2838` `NESDR SMart v5`):
1. **Kernel Driver Contention:** On Linux, `dvb_usb_rtl28xxu` binds Interface 0 at plug-in, causing `claimInterface(0)` to fail with `Unable to claim interface`.
2. **Missing Tuner Initialization in JS:** Even after claiming Interface 0, RTL2832U/R820T2 requires ~40+ USB vendor control transfers (`controlTransferOut`) to power on the demodulator, set the 28.8 MHz crystal, configure R820T2 PLL frequency, set IF gain, and set sample rate before `transferIn` streams valid IQ.

Running `signals-tvtuner` with a **local USB backend** (`SoapySDR` `--features soapy`, `librtlsdr`, or `rtl_sdr` / `rtl_tcp` subprocess stream) in the Rust process solves both immediately: `librtlsdr` / `SoapySDR` automatically detaches `dvb_usb_rtl28xxu` (`libusb_detach_kernel_driver`) and runs full R820T2 register initialization.

---

## 2. Phased Implementation Plan

### Phase 1 — Local USB IQ Streamer & Desktop Launch (`src/signals-tvtuner`)
1. **Local USB Source (`local_sdr.rs`):**
   - Implement `LocalUsbStreamer` supporting:
     - `SoapySdrSource` (`--features soapy`, any SoapySDR device: RTL-SDR, Airspy, HackRF, LimeSDR, PlutoSDR).
     - `rtl_sdr` / `rtl_tcp` fallback (`rtl_sdr -f <freq> -s <fs> -g <gain> -` piped into `iq_capture_ring` at `1.024–3.2 MS/s`, zero extra C-link deps required!).
   - Expose `POST /api/local-sdr/connect` and UI **"Connect Local USB SDR"** button alongside WebUSB, setting `SdrDeviceInfo { transport: "LocalUSB", interface_claimed: true }`.
2. **Tauri Desktop / Local Web Launch:**
   - Run `cargo run --manifest-path src/signals-tvtuner/Cargo.toml -- --addr 127.0.0.1:3889 --log-level debug` (or `--features tauri-desktop` when WebKitGTK is installed) so the Rust process owns the USB dongle directly.

### Phase 2 — Solve Signal Lock on AM & NOAA WX Radio (`162.400–162.550 MHz`, `530–1700 kHz`)
1. **Why WX / AM First:** Narrowband signals (`16 kHz` NBFM for WX, `10 kHz` for AM) fit cleanly inside `256 kS/s`–`1.024 MS/s` with zero aliasing and >15 dB processing gain after decimation.
2. **Signal Lock Criteria:**
   - Capture at `fs = 1.024 MS/s`, low-pass + decimate by `16×` to `64 kS/s` (or `48 kS/s`).
   - **AM Lock:** Carrier-to-noise ratio `CNR >= 10 dB` at DC bin + envelope modulation depth `0.05..=1.0`.
   - **WX Lock:** Constant-envelope NBFM (`cv < 0.35`, `SNR >= 10 dB` at `162.475 MHz` `WXK46` or local WX1–WX7) + `detect_wx_1050hz_tone` + `520.83 bps` AFSK SAME (`2083.3 Hz` / `1562.5 Hz`) preamble `0xAB` sync -> `parse_same_header`.
3. **Verification:** Record a `.cu8` WX fixture via **Capture IQ Fixture**, verify `signal_lock == true` and real audio demodulation.

### Phase 3 — Solve Signal Lock on Wideband FM & RBDS/RDS (`88.1–107.9 MHz`)
1. **Decimation & Channelization:** Capture at `1.024 MS/s` (or `2.4 MS/s`), low-pass + decimate by `4×` to `256 kS/s` (`> 200 kHz` FM channel bandwidth).
2. **Signal Lock & Stereo Pilot:**
   - Polar quadrature discriminator -> MPX baseband (`0–100 kHz`).
   - `detect_fm_signal_lock` verifies constant-envelope `cv < 0.35` AND `19 kHz` Goertzel stereo pilot (`detect_fm_19khz_pilot >= 0.02`).
3. **Live RBDS/RDS Bit-Sync & Group Framing:**
   - `57 kHz` BPSK coherent/Costas mix -> `1187.5 bps` symbol timing recovery -> differential decoding -> 26-bit sliding-window CRC-10 (`rds_crc10`) syndrome lock on offset words `A, B, C/C', D` -> `RdsDecoder::process_group` populating live `PI`, `Callsign`, `PS`, `PTY`, and 64-char `RadioText`.

### Phase 4 — Solve Signal Lock & Video Decode on ATSC 1.0 (`545 / 569 MHz`), ATSC 3.0, & International Modes
1. **ATSC 1.0 (`8-VSB`, Single-Stick `3.2 MS/s` w/ R820T2 `6 MHz` IF or Dual-Stick `6 MS/s`):**
   - Lock `+309.44 kHz` DC pilot via FPLL -> resample `3.2 MS/s` -> `10.762238 Mbaud` (`AtscSyncResampler`) -> correlate `[+5, -5, -5, +5]` Segment Sync every `832` symbols & `PN511` Field Sync every `313` segments.
   - Run `project_q4` + G-SHP-OSID McWeeny equalizer + QCI erasure gating -> 12-way Viterbi + 52-branch Ramsey + `Rs207_187` -> `TsDemuxer` PAT/PMT/PES -> `OxideAvTunerSink` -> `video_lock = true`.
2. **ATSC 3.0 / DVB-T / DVB-T2 / DAB+ / ISDB-T / DTMB:** Reuse `IqSource` + mode-specific sync (`zadoffChu`, CP autocorrelation, DAB Null symbol, DTMB PN420/595/945).
