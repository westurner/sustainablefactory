---
title: "Written Plan: Real MPEG-2 TS / CMAF Video Decoding & Display via oxideav and wgpu"
description: "Architecture and phased plan to replace the synthetic Gaussian-blob video placeholder in signals-tvtuner with real ATSC 1.0 MPEG-2 TS PAT/PMT/PES demuxing, ATSC 3.0 ROUTE/CMAF HEVC demuxing, oxideav decoder backend registration, YUV-to-RGBA wgpu shader conversion, and honest video_lock gating."
---

(signals-tvtuner-video-decode-plan)=
# Written Plan: Real MPEG-2 TS / CMAF Video Decoding & Display via `oxideav` and `wgpu`

## 1. Current State & Why Real Video Is Not Displayed Yet

1. **Synthetic Placeholder Frame (`tuner.rs`):** `build_decoded_video_frame()` currently generates a moving Gaussian luminance blob (`VideoFeed`) or color bars (`Bt709ColorBars`) with modular noise rather than decoding video elementary streams.
2. **Unregistered `oxideav` Codecs (`oxideav_sink.rs`):** `OxideAvTunerSink` constructs an empty `oxideav::RuntimeContext::new()` without registered video/audio codec backends (`oxideav-meta` / MPEG-2 / H.264 / HEVC / AC-3 / AC-4).
3. **Permissive `video_lock`:** `telemetry.video_lock` is currently set from `ts_sync_ok && signal_lock` (188-byte `0x47` sync framing), before any PAT/PMT/PES video stream or `oxideav` frame is decoded.

---

## 2. Implementation Plan

### Phase 1 — ATSC 1.0 MPEG-2 TS Demuxer (`ts_demux.rs`)
1. Parse 188-byte TS packet headers (`0x47`, `PID`, `PUSI`, adaptation field).
2. Parse **PAT** (`PID 0x0000`) -> **PMT** -> discover active Video PID (MPEG-2 `0x02` / H.264 `0x1B` / HEVC `0x24`) and Audio PID (AC-3 `0x81`).
3. Reassemble **PES** packets (`0x00 0x00 0x01 0xE0`) into complete Annex-B / MPEG-2 video access units and pass them to `OxideAvTunerSink`.

### Phase 2 — `oxideav` Codec Registration & Frame Extraction (`oxideav_sink.rs`)
1. Register available `oxideav` video/audio backends on `oxideav::RuntimeContext` (via `oxideav-meta` or individual codec crates).
2. Open `oxideav::StreamDecoder` with the detected `CodecParameters` (width, height, pixel format, frame rate).
3. On each decoded `oxideav_core::Frame::Video`, convert `YUV420p` / `NV12` planes to `RGBA8` (or upload Y/U/V planes to `wgpu` textures for BT.709 conversion in WGSL) and store in `telemetry.video_frame`.

### Phase 3 — Honest `video_lock` Gating & Web Display (`tuner.rs`, `web/app.js`)
1. Gate `telemetry.video_lock` on `signal_lock && pat_pmt_locked && video_frames_decoded > 0` (so `Video Lock: LOCKED` only lights up when real video frames are decoded).
2. Stream decoded RGBA/YUV frames to `#wgpu-video-canvas` (with `VideoDisplayMode::VideoFeed` showing the decoded `oxideav` frame, or `"Awaiting PES/Video Frame"` when no elementary video stream is present).
