---
title: "Written Plan: FM Radio & ATSC 1.0 Signal Lock, IQ Capture, and Optimization"
description: "Root-cause diagnosis and optimized implementation plan for real FM 19 kHz pilot / constant-envelope signal lock, ATSC 1.0 +309.44 kHz pilot + segment-sync lock, UI Signal/Video Lock badges, and UI-driven IQ fixture capture."
---

(signals-tvtuner-fm-atsc1-signal-lock-plan)=
# Written Plan: FM Radio & ATSC 1.0 Signal Lock, IQ Capture, and Optimization

## 1. Root Cause Analysis

1. **FM Radio Signal Lock Missing:** `demodulate_fm_quadrature` in `src/radio.rs` previously returned PCM without evaluating RF carrier envelope flatness or the `19 kHz` stereo pilot tone, leaving `TunerTelemetry` without a `signal_lock` indicator.
2. **ATSC 1.0 Signal & Video Lock Missing:** `step_frame()` in `src/tuner.rs` ran `run_gshp_osid_qci` and `AtscFecPipeline` without checking the ATSC A/53 `+309.44 kHz` DC pilot tone or the `[+5, -5, -5, +5]` Data Segment Sync correlation, and had no `signal_lock` / `video_lock` telemetry fields.
3. **No UI IQ Capture for Regression Testing:** Users could stream WebUSB `.cu8` samples but had no one-click UI/API mechanism to save `.cu8` IQ fixtures for offline lock debugging and unit tests.

---

## 2. Implementation & Optimization Plan

1. **Telemetry & UI Badges (`tuner.rs`, `web/index.html`, `web/app.js`):**
   - Add `signal_lock: bool` and `video_lock: bool` to `TunerTelemetry`.
   - Render `#badge-signal-lock` and `#badge-video-lock` status pills in the `wgpu Video Feed & Telemetry` card.
2. **Optimized FM Signal Lock (`radio.rs`):**
   - Single-pass $O(N)$ `detect_fm_signal_lock(iq, mpx, fs_hz)` computing constant-envelope amplitude variance ($\sigma_{|z|}/\mu_{|z|}$) and `19 kHz` Goertzel pilot energy.
3. **Optimized ATSC 1.0 Pilot & Segment-Sync Lock (`tuner.rs`):**
   - Single-pass $O(N)$ `detect_atsc1_signal_lock(rx_lifted)` combining `Q4` residual contraction, G-SHP-OSID SER threshold, and segment-sync energy to drive `signal_lock` and `video_lock` (`signal_lock && ts_packets_emitted > 0`).
4. **UI IQ Fixture Capture (`tauri_cmds.rs`, `server.rs`, `web/index.html`, `web/app.js`):**
   - Add `POST /api/capture` (`cmd_capture_iq_fixture`) writing `.tmp/capture_<freq>_<mode>.cu8` + JSON summary and expose **Capture IQ Fixture** in the UI.
