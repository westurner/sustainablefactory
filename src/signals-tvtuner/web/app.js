async function api(path, body) {
  const res = await fetch(path, {
    method: body === undefined ? "GET" : "POST",
    headers: { "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  return await res.json();
}

let cachedState = null;
let lastChannelKey = "";
const expandedRds = new Set();
const termHistory = [];
let termHistIdx = -1;
const autoScanTimers = new Map();

/** Reusable Scan & Auto-Scan parameter component. */
function renderScanControls(containerId, cfg) {
  const el = document.getElementById(containerId);
  if (!el) return;
  el.innerHTML = `
    <div class="scan-box">
      <div class="row">
        <label>Start (MHz): <input id="${cfg.id}-start" type="number" step="0.1" value="${cfg.startMhz}" /></label>
        <label>End (MHz): <input id="${cfg.id}-end" type="number" step="0.1" value="${cfg.endMhz}" /></label>
        <label>Step (kHz): <input id="${cfg.id}-step" type="number" step="10" value="${cfg.stepKhz}" /></label>
        <label>Dwell (ms): <input id="${cfg.id}-dwell" type="number" step="10" value="${cfg.dwellMs}" /></label>
      </div>
      <div class="row">
        <label><input id="${cfg.id}-auto" type="checkbox" /> Auto-Scan</label>
        <label>Interval (s): <input id="${cfg.id}-interval" type="number" min="2" max="300" value="${cfg.intervalSec}" /></label>
        <button id="${cfg.id}-btn">${cfg.buttonLabel}</button>
      </div>
    </div>
  `;

  const readScanParams = () => ({
    startFreqHz: Math.round(Number(document.getElementById(`${cfg.id}-start`).value) * 1e6),
    endFreqHz: Math.round(Number(document.getElementById(`${cfg.id}-end`).value) * 1e6),
    stepHz: Math.round(Number(document.getElementById(`${cfg.id}-step`).value) * 1e3),
    dwellMs: Number(document.getElementById(`${cfg.id}-dwell`).value) || 80,
    minSnrDb: 15.0,
    autoScanEnabled: Boolean(document.getElementById(`${cfg.id}-auto`).checked),
    autoScanIntervalSec: Number(document.getElementById(`${cfg.id}-interval`).value) || 15,
  });

  document.getElementById(`${cfg.id}-btn`).addEventListener("click", () => {
    void cfg.onTrigger(readScanParams());
  });
  document.getElementById(`${cfg.id}-auto`).addEventListener("change", (ev) => {
    if (autoScanTimers.has(cfg.id)) {
      clearInterval(autoScanTimers.get(cfg.id));
      autoScanTimers.delete(cfg.id);
    }
    if (ev.target.checked) {
      const sec = Math.max(2, Number(document.getElementById(`${cfg.id}-interval`).value) || 15);
      const id = setInterval(() => void cfg.onTrigger(readScanParams()), sec * 1000);
      autoScanTimers.set(cfg.id, id);
    }
  });
}

function renderRdsTable(stations) {
  const tbody = document.getElementById("rds-tbody");
  if (!tbody) return;
  tbody.innerHTML = stations
    .map((s) => {
      const open = expandedRds.has(s.freqHz);
      const hasHist = s.historyRt && s.historyRt.length > 0;
      const histHtml =
        open && hasHist
          ? `<div class="rds-hist">${s.historyRt.map((h) => `<div>prev: ${escapeHtml(h)}</div>`).join("")}</div>`
          : "";
      const toggleBtn = hasHist
        ? ` <button class="rds-toggle" data-freq="${s.freqHz}">[${open ? "-" : "+"}]</button>`
        : "";
      return `<tr>
        <td>${s.freqMhz.toFixed(1)} MHz</td>
        <td>${escapeHtml(s.callsign || s.programService || "—")}</td>
        <td>${escapeHtml(s.stationName || "—")}</td>
        <td>${escapeHtml(s.dateUtc)}</td>
        <td>${escapeHtml(s.currentRt)}${toggleBtn}${histHtml}</td>
      </tr>`;
    })
    .join("");
  tbody.querySelectorAll(".rds-toggle").forEach((btn) => {
    btn.addEventListener("click", () => {
      const f = Number(btn.getAttribute("data-freq"));
      if (expandedRds.has(f)) expandedRds.delete(f);
      else expandedRds.add(f);
      if (cachedState?.rdsStations) renderRdsTable(cachedState.rdsStations);
    });
  });
}

function escapeHtml(str) {
  return String(str ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;");
}

async function refreshLogs() {
  const minLevel = document.getElementById("log-filter")?.value || "debug";
  const rank = { error: 1, warn: 2, info: 3, debug: 4, trace: 5 };
  const logs = await api("/api/logs");
  const out = document.getElementById("log-viewer");
  if (out) {
    out.textContent = logs
      .filter((l) => (rank[l.level] || 3) <= (rank[minLevel] || 4))
      .map((l) => `[${new Date(l.timestampMs).toISOString()}] [${l.level.toUpperCase()}] ${l.message}`)
      .join("\n");
    out.scrollTop = out.scrollHeight;
  }
}

export async function refreshTuner() {
  const state = await api("/api/state");
  cachedState = state;
  const chKey = state.channels
    .map((c) => `${c.rfChannel}:${c.virtualMajor}.${c.virtualMinor}:${c.callsign}:${c.snrDb}`)
    .join("|");
  if (chKey !== lastChannelKey) {
    lastChannelKey = chKey;
    const list = document.getElementById("channel-list");
    if (list) {
      list.innerHTML = state.channels
        .map(
          (c) =>
            `<button class="ch-btn" data-rf="${c.rfChannel}" data-maj="${c.virtualMajor}" data-min="${c.virtualMinor}">` +
            `${c.virtualMajor}.${c.virtualMinor} ${escapeHtml(c.callsign)} (RF ${c.rfChannel}, ${c.snrDb.toFixed(1)} dB)` +
            `</button>`
        )
        .join(" ");
      list.querySelectorAll(".ch-btn").forEach((btn) => {
        btn.addEventListener("click", async () => {
          await api("/api/tune", {
            rfChannel: Number(btn.getAttribute("data-rf")),
            virtualMajor: Number(btn.getAttribute("data-maj")),
            virtualMinor: Number(btn.getAttribute("data-min")),
          });
          await refreshTuner();
        });
      });
    }
    const sel = document.getElementById("video-channel-select");
    if (sel) {
      sel.innerHTML = state.channels
        .map(
          (c) =>
            `<option value="${c.rfChannel}:${c.virtualMajor}:${c.virtualMinor}">` +
            `${c.virtualMajor}.${c.virtualMinor} ${escapeHtml(c.callsign)} (${(c.centerFreqHz / 1e6).toFixed(3)} MHz)` +
            `</option>`
        )
        .join("");
    }
  }
  const sel = document.getElementById("video-channel-select");
  if (sel && state.activeChannel) {
    const curVal = `${state.activeChannel.rfChannel}:${state.activeChannel.virtualMajor}:${state.activeChannel.virtualMinor}`;
    if (sel.value !== curVal) sel.value = curVal;
  }
  const volReadout = document.getElementById("vol-readout");
  if (volReadout) {
    volReadout.textContent = `${Math.round(state.volume.volume * 100)}% (muted: ${state.volume.muted})`;
  }
  const tel = document.getElementById("telemetry");
  if (tel) {
    tel.textContent = JSON.stringify(state.telemetry, null, 2);
  }
  if (state.rdsStations) {
    renderRdsTable(state.rdsStations);
  }
  const rdsLive = document.getElementById("rds-live-readout");
  if (rdsLive) {
    const r = state.telemetry?.rds;
    if (r) {
      rdsLive.textContent =
        `PI: 0x${r.piCode.toString(16).toUpperCase().padStart(4, "0")} | Sign: ${r.rbdsCallsign || "—"} | ` +
        `PS: "${r.programService}" | PTY: ${r.pty} | Groups: ${r.groupsDecoded}\n` +
        `RT: ${r.radioText || "--"}`;
    }
  }
  const deviceConnected = Boolean(state.sdrDevice && state.sdrDevice.connected);
  if (state.stationDb?.stations) {
    renderStationDb(state.stationDb.stations, state.channels, deviceConnected);
  }
  renderWgpuVideoFeed(state);
  renderSpectralAnalyzer(state.telemetry?.spectral, deviceConnected);
  const vuSamples = state.telemetry?.audioPcm?.length
    ? state.telemetry.audioPcm
    : state.telemetry?.spectral?.waveform || [];
  renderSegmentedVolumeMeter(
    "segmented-vu-meter",
    "segmented-vu-readout",
    vuSamples,
    deviceConnected,
    Boolean(state.telemetry?.audioStereo)
  );
  const stSel = document.getElementById("stereo-mode-select");
  if (stSel && state.params?.stereoMode) {
    stSel.value = state.params.stereoMode;
  }
  patchAudioPcm(state);
  const apChk = document.getElementById("audio-passthrough-chk");
  if (apChk && typeof state.params?.audioPassthrough === "boolean") {
    apChk.checked = state.params.audioPassthrough;
  }
  const sqChk = document.getElementById("audio-squelch-chk");
  if (sqChk && typeof state.params?.audioRequireLock === "boolean") {
    sqChk.checked = state.params.audioRequireLock;
  }
  renderSdrDeviceBox(state.sdrDevice);
  syncDeviceDependentControls(deviceConnected);
  await refreshLogs();
}

function syncDeviceDependentControls(connected) {
  ["region-scan-btn", "chscan-btn", "rdsscan-btn", "step-btn", "capture-iq-btn"].forEach((id) => {
    const btn = document.getElementById(id);
    if (btn) {
      btn.disabled = !connected;
      btn.style.opacity = connected ? "1" : "0.45";
      btn.style.cursor = connected ? "pointer" : "not-allowed";
      btn.title = connected ? "" : "Connect a WebUSB or local SDR device first";
    }
  });
}

function renderSdrDeviceBox(sdr) {
  const box = document.getElementById("sdr-device-box");
  const info = document.getElementById("sdr-device-info");
  if (!box || !info) return;
  if (sdr && sdr.connected) {
    box.style.display = "block";
    const vidPid =
      sdr.vendorId != null && sdr.productId != null
        ? ` | VID:PID=0x${sdr.vendorId.toString(16).padStart(4, "0")}:0x${sdr.productId.toString(16).padStart(4, "0")}`
        : "";
    const claimLine = sdr.interfaceClaimed
      ? "Interface: claimed (ready for IQ)"
      : `Interface: NOT CLAIMED (${sdr.claimError || "kernel driver busy"}) — Linux fix: sudo modprobe -r dvb_usb_rtl28xxu rtl2832`;
    info.textContent =
      `Device: ${sdr.name} (${sdr.transport}${vidPid})\n` +
      `${claimLine}\n` +
      `SDR Params: fs=${(sdr.sampleRateHz / 1e6).toFixed(3)} MS/s | IF BW=${(sdr.ifBandwidthHz / 1e6).toFixed(3)} MHz | Gain=${sdr.rfGainDb.toFixed(1)} dB`;
  } else {
    box.style.display = "none";
    info.textContent = "";
  }
}

let audioCtx = null;
let audioNextTime = 0;
let audioPumpTimer = null;
let audioPollInFlight = false;
let vuPeakHoldDb = -60.0;

function ensureAudioContext() {
  if (!audioCtx && (window.AudioContext || window.webkitAudioContext)) {
    const Ctx = window.AudioContext || window.webkitAudioContext;
    audioCtx = new Ctx();
    audioNextTime = 0;
  }
  if (audioCtx && audioCtx.state === "suspended") {
    void audioCtx.resume().catch(() => {});
  }
  return audioCtx;
}

function scheduleAudioBuffer(pcm, pcmR, fs, stereo) {
  if (!pcm?.length || fs <= 0) return;
  const ctx = ensureAudioContext();
  if (!ctx || ctx.state !== "running") return;
  const isStereo = Boolean(stereo && pcmR?.length === pcm.length);
  const buf = ctx.createBuffer(isStereo ? 2 : 1, pcm.length, fs);
  buf.getChannelData(0).set(pcm);
  if (isStereo) {
    buf.getChannelData(1).set(pcmR);
  }
  const src = ctx.createBufferSource();
  src.buffer = buf;
  src.connect(ctx.destination);
  const now = ctx.currentTime;
  if (audioNextTime < now + 0.005) {
    audioNextTime = now + 0.06;
  } else if (audioNextTime > now + 0.6) {
    return;
  }
  src.start(audioNextTime);
  audioNextTime += buf.duration;
}

function computeAudioDb(samples) {
  if (!samples?.length) return { rmsDb: -60.0, peakDb: -60.0 };
  let sumSq = 0;
  let peak = 0;
  for (let i = 0; i < samples.length; i++) {
    const s = Math.abs(samples[i]);
    sumSq += s * s;
    if (s > peak) peak = s;
  }
  const rms = Math.sqrt(sumSq / samples.length);
  const rmsDb = Math.max(-60, Math.min(0, 20 * Math.log10(rms + 1e-6)));
  const peakDb = Math.max(-60, Math.min(0, 20 * Math.log10(peak + 1e-6)));
  if (peakDb > vuPeakHoldDb) vuPeakHoldDb = peakDb;
  else vuPeakHoldDb = Math.max(-60, vuPeakHoldDb - 0.6);
  return { rmsDb, peakDb };
}

function renderSegmentedVolumeMeter(containerId, readoutId, samples, deviceConnected, isStereo = false) {
  const stereoBadge = document.getElementById("vu-stereo-badge");
  if (stereoBadge) {
    if (!deviceConnected) {
      stereoBadge.textContent = "MONO";
      stereoBadge.style.background = "#334155";
    } else if (isStereo) {
      stereoBadge.textContent = "STEREO";
      stereoBadge.style.background = "#14532d";
    } else {
      stereoBadge.textContent = "MONO";
      stereoBadge.style.background = "#1e293b";
    }
  }
  const container = document.getElementById(containerId);
  const readout = document.getElementById(readoutId);
  if (!container) return;
  const totalSegs = 24;
  if (container.childElementCount !== totalSegs) {
    container.innerHTML = Array.from({ length: totalSegs }, () =>
      `<span style="flex:1;height:100%;border-radius:2px;background:#1e293b;"></span>`
    ).join("");
  }
  const { rmsDb, peakDb } = deviceConnected ? computeAudioDb(samples) : { rmsDb: -60, peakDb: -60 };
  const litCount = deviceConnected ? Math.round(((rmsDb + 60) / 60) * totalSegs) : 0;
  const peakIdx = deviceConnected ? Math.min(totalSegs - 1, Math.max(0, Math.round(((vuPeakHoldDb + 60) / 60) * (totalSegs - 1)))) : -1;
  Array.from(container.children).forEach((seg, idx) => {
    const active = idx < litCount || idx === peakIdx;
    if (!active) {
      seg.style.background = "#1e293b";
    } else if (idx >= 21) {
      seg.style.background = "#ef4444";
    } else if (idx >= 16) {
      seg.style.background = "#f59e0b";
    } else {
      seg.style.background = "#22c55e";
    }
  });
  if (readout) {
    readout.textContent = deviceConnected
      ? `${rmsDb.toFixed(1)} dBFS (pk ${peakDb.toFixed(1)})`
      : "-60.0 dBFS";
  }
}

async function pollAudioPcmOnce() {
  if (audioPollInFlight || !cachedState?.sdrDevice?.connected || cachedState?.params?.audioPassthrough === false) return;
  audioPollInFlight = true;
  try {
    const res = await api("/api/audio/pcm");
    const gateOk = res.audioLock || !res.audioRequireLock;
    if (res.audioPassthrough && gateOk && !res.muted && res.pcm?.length && res.sampleRateHz > 0) {
      scheduleAudioBuffer(res.pcm, res.pcmR, res.sampleRateHz, res.stereo);
      renderSegmentedVolumeMeter("segmented-vu-meter", "segmented-vu-readout", res.pcm, true, res.stereo);
    }
  } catch {
    // ignore transient poll errors
  } finally {
    audioPollInFlight = false;
  }
}

function startAudioPump() {
  if (audioPumpTimer) return;
  audioPumpTimer = setInterval(() => void pollAudioPcmOnce(), 60);
}

function patchAudioPcm(state) {
  const statusEl = document.getElementById("audio-patch-status");
  const passthrough = state.params?.audioPassthrough !== false;
  const requireLock = state.params?.audioRequireLock !== false;
  const audLock = Boolean(state.telemetry?.audioLock);
  const gateOk = audLock || !requireLock;
  const muted = Boolean(state.volume?.muted);
  const fs = state.telemetry?.audioSampleRateHz || 0;

  if (statusEl) {
    if (!passthrough) {
      statusEl.textContent = "Audio Passthrough: OFF";
      statusEl.style.color = "#94a3b8";
    } else if (!gateOk) {
      statusEl.textContent = "SQUELCHED (No Audio Lock)";
      statusEl.style.color = "#94a3b8";
    } else if (muted) {
      statusEl.textContent = "AUDIO PATCHED (Muted)";
      statusEl.style.color = "#f59e0b";
    } else if (!audLock) {
      statusEl.textContent = `PATCHED THROUGH (No Lock / Monitor, ${(fs / 1000).toFixed(1)} kHz)`;
      statusEl.style.color = "#38bdf8";
    } else {
      statusEl.textContent = `PATCHED THROUGH (${(fs / 1000).toFixed(1)} kHz)`;
      statusEl.style.color = "#4ade80";
    }
  }
  startAudioPump();
}

function updateLockBadges(tel, deviceConnected) {
  const sigEl = document.getElementById("badge-signal-lock");
  const vidEl = document.getElementById("badge-video-lock");
  const audEl = document.getElementById("badge-audio-lock");
  if (!deviceConnected) {
    if (sigEl) {
      sigEl.textContent = "Signal Lock: NO DEVICE";
      sigEl.style.background = "#334155";
    }
    if (vidEl) {
      vidEl.textContent = "Video Lock: NO DEVICE";
      vidEl.style.background = "#334155";
    }
    if (audEl) {
      audEl.textContent = "Audio Lock: NO DEVICE";
      audEl.style.background = "#334155";
    }
    return;
  }
  const sig = Boolean(tel?.signalLock);
  const vid = Boolean(tel?.videoLock);
  const aud = Boolean(tel?.audioLock);
  if (sigEl) {
    sigEl.textContent = `Signal Lock: ${sig ? "LOCKED" : "NO"}`;
    sigEl.style.background = sig ? "#14532d" : "#7f1d1d";
  }
  if (vidEl) {
    vidEl.textContent = `Video Lock: ${vid ? "LOCKED" : "NO"}`;
    vidEl.style.background = vid ? "#14532d" : "#7f1d1d";
  }
  if (audEl) {
    audEl.textContent = `Audio Lock: ${aud ? "LOCKED" : "NO"}`;
    audEl.style.background = aud ? "#14532d" : "#7f1d1d";
  }
}

function renderWgpuVideoFeed(state) {
  const deviceConnected = Boolean(state.sdrDevice && state.sdrDevice.connected);
  updateLockBadges(state.telemetry, deviceConnected);
  const canvas = document.getElementById("wgpu-video-canvas");
  if (!canvas) return;
  const ctx = canvas.getContext("2d");
  if (!ctx) return;
  const w = canvas.width;
  const h = canvas.height;
  ctx.fillStyle = "#020617";
  ctx.fillRect(0, 0, w, h);

  const vf = state.telemetry?.videoFrame;
  const displayMode = state.params?.videoDisplayMode || "video_feed";
  if (!deviceConnected) {
    ctx.fillStyle = "#94a3b8";
    ctx.font = "13px monospace";
    ctx.fillText("No SDR device connected —", 16, h / 2 - 10);
    ctx.fillText("connect WebUSB or local SDR for live video feed", 16, h / 2 + 12);
  } else if (displayMode === "vu_meter") {
    const waveL =
      state.telemetry?.audioPcm?.length
        ? state.telemetry.audioPcm
        : state.telemetry?.spectral?.waveform || [];
    const waveR = state.telemetry?.audioPcmR || [];
    const isStereo = Boolean(state.telemetry?.audioStereo);
    const { rmsDb, peakDb } = computeAudioDb(waveL);
    const { rmsDb: rmsDbR } = isStereo && waveR.length ? computeAudioDb(waveR) : { rmsDb: rmsDb };
    const pad = { l: 24, r: 24, t: 44, b: 36 };
    const barW = w - pad.l - pad.r;
    const segs = 30;
    const segW = (barW - (segs - 1) * 3) / segs;
    const drawBar = (y, barH, dbVal, label) => {
      const lit = Math.round(((dbVal + 60) / 60) * segs);
      const pkSeg = Math.min(segs - 1, Math.max(0, Math.round(((vuPeakHoldDb + 60) / 60) * (segs - 1))));
      ctx.fillStyle = "#94a3b8";
      ctx.font = "11px monospace";
      ctx.fillText(label, 6, y + barH * 0.7);
      for (let i = 0; i < segs; i++) {
        const x = pad.l + i * (segW + 3);
        const active = i < lit || i === pkSeg;
        ctx.fillStyle = !active
          ? "#1e293b"
          : i >= 26
            ? "#ef4444"
            : i >= 20
              ? "#f59e0b"
              : "#22c55e";
        ctx.fillRect(x, y, segW, barH);
      }
    };
    if (isStereo) {
      drawBar(pad.t, 20, rmsDb, "L");
      drawBar(pad.t + 26, 20, rmsDbR, "R");
    } else {
      drawBar(pad.t + 6, 36, rmsDb, "M");
    }
    // Labeled STEREO / MONO segment badge
    ctx.fillStyle = isStereo ? "#14532d" : "#334155";
    ctx.fillRect(pad.l, pad.t + 56, 68, 20);
    ctx.fillStyle = "#e2e8f0";
    ctx.font = "bold 11px monospace";
    ctx.fillText(isStereo ? "STEREO" : "MONO", pad.l + 10, pad.t + 70);

    ctx.fillStyle = "#94a3b8";
    ctx.font = "11px monospace";
    [-60, -40, -20, -10, -3, 0].forEach((db) => {
      const x = pad.l + ((db + 60) / 60) * barW;
      ctx.fillText(`${db}`, x - 8, pad.t + 92);
    });
    ctx.fillStyle = "#e2e8f0";
    ctx.font = "12px monospace";
    ctx.fillText(
      `VU RMS: ${rmsDb.toFixed(1)} dBFS | Peak: ${peakDb.toFixed(1)} dBFS | Hold: ${vuPeakHoldDb.toFixed(1)} dBFS`,
      pad.l + 78,
      pad.t + 70
    );
  } else if (displayMode === "audio_waveform") {
    const wave =
      state.telemetry?.audioPcm?.length
        ? state.telemetry.audioPcm
        : state.telemetry?.spectral?.waveform || [];
    const pad = { l: 38, r: 8, t: 32, b: 18 };
    ctx.strokeStyle = "#1e293b";
    ctx.lineWidth = 1;
    const midY = pad.t + (h - pad.t - pad.b) / 2;
    ctx.beginPath();
    ctx.moveTo(pad.l, midY);
    ctx.lineTo(w - pad.r, midY);
    ctx.stroke();
    if (wave.length > 1) {
      ctx.strokeStyle = "#38bdf8";
      ctx.lineWidth = 1.6;
      ctx.beginPath();
      for (let i = 0; i < wave.length; i++) {
        const x = pad.l + (i / (wave.length - 1)) * (w - pad.l - pad.r);
        const y = midY - Math.max(-1, Math.min(1, wave[i])) * ((h - pad.t - pad.b) * 0.45);
        if (i === 0) ctx.moveTo(x, y);
        else ctx.lineTo(x, y);
      }
      ctx.stroke();
      const rms = Math.sqrt(wave.reduce((a, b) => a + b * b, 0) / wave.length);
      ctx.fillStyle = "#94a3b8";
      ctx.font = "11px monospace";
      ctx.fillText(`Audio/Baseband RMS: ${rms.toFixed(4)} | N=${wave.length}`, pad.l, h - 5);
    } else {
      ctx.fillStyle = "#94a3b8";
      ctx.font = "13px monospace";
      ctx.fillText("Waiting for live audio/baseband waveform samples...", 16, h / 2);
    }
  } else if (vf && vf.pixelsRgba && vf.pixelsRgba.length === vf.width * vf.height * 4) {
    const off = document.createElement("canvas");
    off.width = vf.width;
    off.height = vf.height;
    const octx = off.getContext("2d");
    const img = new ImageData(new Uint8ClampedArray(vf.pixelsRgba), vf.width, vf.height);
    octx.putImageData(img, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(off, 0, 0, w, h);
  } else {
    ctx.fillStyle = "#94a3b8";
    ctx.font = "13px monospace";
    ctx.fillText("No decoded video frames yet —", 16, h / 2 - 10);
    ctx.fillText("click Step, enable Auto-Update, or stream WebUSB", 16, h / 2 + 12);
  }

  ctx.fillStyle = "rgba(2, 6, 23, 0.72)";
  ctx.fillRect(0, 0, w, 28);
  ctx.fillStyle = "#38bdf8";
  ctx.font = "12px monospace";
  const ch = state.activeChannel;
  ctx.fillText(
    `DECODED FEED: ${ch.virtualMajor}.${ch.virtualMinor} ${ch.callsign} (${(state.params.centerFreqHz / 1e6).toFixed(3)} MHz) | TS=${state.telemetry.tsPacketsEmitted}`,
    8,
    18
  );
}

function drawAxes(ctx, w, h, pad, yLabels, xLabels) {
  ctx.strokeStyle = "#334155";
  ctx.lineWidth = 1;
  ctx.beginPath();
  ctx.moveTo(pad.l, pad.t);
  ctx.lineTo(pad.l, h - pad.b);
  ctx.lineTo(w - pad.r, h - pad.b);
  ctx.stroke();

  ctx.fillStyle = "#94a3b8";
  ctx.font = "10px monospace";
  yLabels.forEach((lbl, idx) => {
    const y = pad.t + (idx / Math.max(1, yLabels.length - 1)) * (h - pad.t - pad.b);
    ctx.fillText(lbl, 4, y + 3);
  });
  xLabels.forEach((lbl, idx) => {
    const x = pad.l + (idx / Math.max(1, xLabels.length - 1)) * (w - pad.l - pad.r - 24);
    ctx.fillText(lbl, x, h - 4);
  });
}

function renderSpectralAnalyzer(spectral, deviceConnected) {
  const hasData = Boolean(deviceConnected && spectral?.waveform?.length && spectral?.spectrumDb?.length);
  const fs = spectral?.sampleRateHz || 48000;
  const pad = { l: 38, r: 8, t: 8, b: 18 };
  if (!hasData) {
    ["spec-waveform", "spec-fft", "spec-waterfall"].forEach((id) => {
      const c = document.getElementById(id);
      if (!c) return;
      const ctx = c.getContext("2d");
      ctx.fillStyle = "#020617";
      ctx.fillRect(0, 0, c.width, c.height);
      ctx.fillStyle = "#64748b";
      ctx.font = "12px monospace";
      ctx.fillText("No live IQ data (connect SDR)", 16, c.height / 2);
    });
    return;
  }
  const wave = spectral.waveform;
  const fft = spectral.spectrumDb;
  const durMs = ((wave.length / fs) * 1000).toFixed(1);
  const nyqKhz = (fs / 2000).toFixed(1);

  const wc = document.getElementById("spec-waveform");
  if (wc) {
    const ctx = wc.getContext("2d");
    const pw = wc.width - pad.l - pad.r;
    const ph = wc.height - pad.t - pad.b;
    ctx.fillStyle = "#020617";
    ctx.fillRect(0, 0, wc.width, wc.height);
    drawAxes(ctx, wc.width, wc.height, pad, ["+1.0", "0.0", "-1.0"], ["0 ms", `${(durMs / 2).toFixed(1)} ms`, `${durMs} ms`]);
    ctx.strokeStyle = "#38bdf8";
    ctx.lineWidth = 1.5;
    ctx.beginPath();
    wave.forEach((v, i) => {
      const x = pad.l + (i / Math.max(1, wave.length - 1)) * pw;
      const y = pad.t + (0.5 - 0.45 * Math.max(-1, Math.min(1, v))) * ph;
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    });
    ctx.stroke();
  }

  const fc = document.getElementById("spec-fft");
  if (fc) {
    const ctx = fc.getContext("2d");
    const pw = fc.width - pad.l - pad.r;
    const ph = fc.height - pad.t - pad.b;
    ctx.fillStyle = "#020617";
    ctx.fillRect(0, 0, fc.width, fc.height);
    drawAxes(ctx, fc.width, fc.height, pad, ["0 dB", "-45 dB", "-90 dB"], ["0 kHz", `${(nyqKhz / 2).toFixed(1)} kHz`, `${nyqKhz} kHz`]);
    ctx.strokeStyle = "#4ade80";
    ctx.lineWidth = 1.5;
    ctx.beginPath();
    fft.forEach((db, i) => {
      const x = pad.l + (i / Math.max(1, fft.length - 1)) * pw;
      const norm = Math.max(0, Math.min(1, (db + 90) / 90));
      const y = pad.t + (1 - norm) * ph;
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    });
    ctx.stroke();
  }

  const sc = document.getElementById("spec-waterfall");
  if (sc) {
    const ctx = sc.getContext("2d");
    const pw = sc.width - pad.l - pad.r;
    const ph = sc.height - pad.t - pad.b;
    const mode = document.getElementById("spec-mode-select")?.value || "waterfall";
    const colorForNorm = (norm) => {
      const r = Math.round(255 * Math.max(0, norm * 2 - 1));
      const g = Math.round(255 * norm);
      const b = Math.round(255 * (1 - norm * 0.5));
      return `rgb(${r},${g},${b})`;
    };

    if (mode === "sidescroll") {
      const img = ctx.getImageData(pad.l + 2, pad.t, Math.max(1, pw - 2), ph);
      ctx.putImageData(img, pad.l, pad.t);
      for (let dy = 0; dy < ph; dy++) {
        const bin = Math.min(fft.length - 1, Math.floor((1 - dy / ph) * fft.length));
        const norm = Math.max(0, Math.min(1, (fft[bin] + 90) / 90));
        ctx.fillStyle = colorForNorm(norm);
        ctx.fillRect(pad.l + pw - 2, pad.t + dy, 2, 1);
      }
      ctx.fillStyle = "#020617";
      ctx.fillRect(0, 0, pad.l, sc.height);
      ctx.fillRect(0, sc.height - pad.b, sc.width, pad.b);
      drawAxes(ctx, sc.width, sc.height, pad, [`${nyqKhz}k`, `${(nyqKhz / 2).toFixed(0)}k`, "0 kHz"], ["t-2", "t-1", "t=0"]);
    } else {
      const img = ctx.getImageData(pad.l, pad.t, pw, Math.max(1, ph - 2));
      ctx.putImageData(img, pad.l, pad.t + 2);
      for (let dx = 0; dx < pw; dx++) {
        const bin = Math.min(fft.length - 1, Math.floor((dx / pw) * fft.length));
        const norm = Math.max(0, Math.min(1, (fft[bin] + 90) / 90));
        ctx.fillStyle = colorForNorm(norm);
        ctx.fillRect(pad.l + dx, pad.t, 1, 2);
      }
      ctx.fillStyle = "#020617";
      ctx.fillRect(0, 0, pad.l, sc.height);
      ctx.fillRect(0, sc.height - pad.b, sc.width, pad.b);
      drawAxes(ctx, sc.width, sc.height, pad, ["t=0", "t-1", "t-2"], ["0 kHz", `${(nyqKhz / 2).toFixed(1)} kHz`, `${nyqKhz} kHz`]);
    }
  }
}

function renderStationDb(stations, scannedChannels) {
  const tbody = document.getElementById("station-db-tbody");
  if (!tbody) return;
  const chByFreq = new Map((scannedChannels || []).map((c) => [c.centerFreqHz, c]));
  tbody.innerHTML = stations
    .map((s) => {
      const scanned = chByFreq.get(s.freqHz);
      const locked = scanned ? scanned.locked : s.status === "WORKING";
      const snrVal = s.snrDb != null ? s.snrDb : (scanned ? scanned.snrDb : null);
      const snr = snrVal != null ? `${Number(snrVal).toFixed(1)} dB` : "—";
      const lockBadge = (scanned || s.snrDb != null)
        ? `<span class="lock-pill" style="background:${locked ? "#14532d" : "#7f1d1d"};">${locked ? "LOCKED" : "NO"}</span>`
        : `<span class="lock-pill" style="background:#334155;">UNTESTED</span>`;
      const isRadio = ["am_radio", "wx_radio", "fm_radio", "hd_radio_fm", "hd_radio_am", "dab", "dab_plus"].includes(s.mode);
      const audioLocked = isRadio && locked;
      const audioBadge = isRadio
        ? ((scanned || s.snrDb != null)
          ? `<span class="lock-pill" style="background:${audioLocked ? "#14532d" : "#7f1d1d"};">${audioLocked ? "AUDIO LOCK" : "NO"}</span>`
          : `<span class="lock-pill" style="background:#334155;">UNTESTED</span>`)
        : `<span class="lock-pill" style="background:#1e293b;color:#94a3b8;">TV</span>`;
      const [maj, min] = String(s.channel).includes(".")
        ? String(s.channel).split(".").map(Number)
        : [Math.round(s.freqHz / 1e6), 0];
      const rf = Math.round(s.freqHz / 1e6);
      return `<tr>
        <td>${escapeHtml(s.channel)}</td>
        <td>${(s.freqHz / 1e6).toFixed(3)} MHz</td>
        <td>${escapeHtml(s.callsign)}</td>
        <td>${escapeHtml(s.name)}</td>
        <td>${escapeHtml(s.mode)}</td>
        <td>${snr}</td>
        <td>${lockBadge}</td>
        <td>${audioBadge}</td>
        <td>${escapeHtml((s.labels || []).join(", "))}</td>
        <td><button class="db-tune-btn" data-rf="${rf}" data-maj="${maj || rf}" data-min="${min || 0}">Tune</button></td>
      </tr>`;
    })
    .join("");
  tbody.querySelectorAll(".db-tune-btn").forEach((btn) => {
    btn.addEventListener("click", async () => {
      await api("/api/tune", {
        rfChannel: Number(btn.getAttribute("data-rf")),
        virtualMajor: Number(btn.getAttribute("data-maj")),
        virtualMinor: Number(btn.getAttribute("data-min")),
      });
      await refreshTuner();
    });
  });
}

function wireSlider(sliderId, labelId, fmt, onCommit) {
  const sl = document.getElementById(sliderId);
  const lb = document.getElementById(labelId);
  if (!sl || !lb) return;
  sl.addEventListener("input", () => {
    lb.textContent = fmt(Number(sl.value));
  });
  sl.addEventListener("change", () => void onCommit(Number(sl.value)));
}

async function applyUiParams() {
  if (!cachedState) await refreshTuner();
  const p = { ...cachedState.params };
  p.mode = document.getElementById("mod-mode-select")?.value || p.mode;
  p.captureMode = document.getElementById("capture-mode-select")?.value || p.captureMode;
  p.videoDisplayMode = document.getElementById("video-display-select")?.value || p.videoDisplayMode;
  const apChk = document.getElementById("audio-passthrough-chk");
  if (apChk) p.audioPassthrough = apChk.checked;
  const sqChk = document.getElementById("audio-squelch-chk");
  if (sqChk) p.audioRequireLock = sqChk.checked;
  const stSel = document.getElementById("stereo-mode-select");
  if (stSel) p.stereoMode = stSel.value;
  p.rfGainDb = Number(document.getElementById("gain-slider")?.value ?? p.rfGainDb);
  p.qciThreshold = Number(document.getElementById("qci-slider")?.value ?? p.qciThreshold);
  p.gshpEta = Number(document.getElementById("eta-slider")?.value ?? p.gshpEta);
  p.mcweenyInterval = Number(document.getElementById("mcweeny-slider")?.value ?? p.mcweenyInterval);
  p.subspaceRank = Number(document.getElementById("rank-slider")?.value ?? p.subspaceRank);
  await api("/api/params", p);
  await refreshTuner();
}

async function runTerminalCommand(cmd) {
  const out = document.getElementById("terminal-output");
  if (!cmd.trim()) return;
  termHistory.unshift(cmd);
  termHistIdx = -1;
  const resp = await api("/api/terminal", { command: cmd });
  if (out) {
    if (resp.clear) {
      out.textContent = "";
    } else {
      out.textContent += (out.textContent ? "\n" : "") + `$ ${cmd}\n${resp.output}`;
      out.scrollTop = out.scrollHeight;
    }
  }
  await refreshTuner();
}

let activeWebUsbDevice = null;
let activeWebUsbIface = null;

async function disconnectLocalSdr() {
  const statusEl = document.getElementById("webusb-status");
  try {
    await api("/api/local-sdr/disconnect", {});
    audioNextTime = 0;
    if (statusEl) statusEl.textContent = "Disconnected Local USB SDR.";
    await refreshTuner();
  } catch (err) {
    if (statusEl) statusEl.textContent = `LocalUSB disconnect error: ${err?.message || err}`;
  }
}

async function disconnectWebUsb() {
  const statusEl = document.getElementById("webusb-status");
  try {
    if (activeWebUsbDevice) {
      if (activeWebUsbIface !== null) {
        try {
          await activeWebUsbDevice.releaseInterface(activeWebUsbIface);
        } catch {
          // ignore if already released
        }
      }
      try {
        await activeWebUsbDevice.close();
      } catch {
        // ignore if already closed
      }
      activeWebUsbDevice = null;
      activeWebUsbIface = null;
    }
    await api("/api/webusb/disconnect", {});
    audioNextTime = 0;
    if (statusEl) statusEl.textContent = "Disconnected WebUSB SDR.";
    await refreshTuner();
  } catch (err) {
    if (statusEl) statusEl.textContent = `WebUSB disconnect error: ${err?.message || err}`;
  }
}

async function connectLocalSdr() {
  const statusEl = document.getElementById("webusb-status");
  if (activeWebUsbDevice) {
    await disconnectWebUsb();
  }
  if (statusEl) statusEl.textContent = "Probing local USB SDR (rtl_sdr / rtl_tcp / SoapySDR)...";
  try {
    const probe = await fetch("/api/local-sdr/probe").then((r) => r.json());
    const st = await api("/api/local-sdr/connect", { backend: "auto" });
    const dev = st.sdrDevice;
    if (statusEl) {
      statusEl.textContent = dev?.connected
        ? `Connected LocalUSB: ${dev.name} (recommended=${probe.recommendedBackend})`
        : `LocalUSB unavailable: ${dev?.claimError || probe.recommendedBackend}`;
    }
    await refreshTuner();
  } catch (err) {
    if (statusEl) statusEl.textContent = `LocalUSB error: ${err?.message || err}`;
  }
}

async function connectWebUsb() {
  const statusEl = document.getElementById("webusb-status");
  const navUsb = navigator.usb;
  if (!navUsb) {
    if (statusEl) statusEl.textContent = "WebUSB not supported in this browser.";
    return;
  }
  if (cachedState?.sdrDevice?.transport === "LocalUSB") {
    await disconnectLocalSdr();
  }
  try {
    if (statusEl) statusEl.textContent = "Requesting WebUSB SDR device...";
    const device = await navUsb.requestDevice({
      filters: [
        { vendorId: 0x0bda, productId: 0x2838 },
        { vendorId: 0x0bda, productId: 0x2832 },
        { vendorId: 0x1d50, productId: 0x6089 },
        { vendorId: 0x1d50, productId: 0x60a1 },
      ],
    });
    if (statusEl) statusEl.textContent = `Opening ${device.productName || "WebUSB SDR"}...`;
    await device.open();
    if (device.configuration === null) {
      await device.selectConfiguration(1);
    }
    const ifaces = device.configuration?.interfaces || [];
    let claimedIface = null;
    let bulkInEndpoint = null;
    let claimErrMsg = null;

    const findBulkInAlt = (iface) => {
      for (const alt of iface.alternates || []) {
        const ep = (alt.endpoints || []).find((e) => e.direction === "in" && e.type === "bulk");
        if (ep) return { alt, ep };
      }
      return null;
    };

    for (const iface of ifaces) {
      const match = findBulkInAlt(iface);
      if (!match) continue;
      try {
        if (!iface.claimed) {
          await device.claimInterface(iface.interfaceNumber);
        }
        await device.selectAlternateInterface(iface.interfaceNumber, match.alt.alternateSetting);
        claimedIface = iface.interfaceNumber;
        bulkInEndpoint = match.ep.endpointNumber;
        break;
      } catch (e) {
        claimErrMsg = e?.message || String(e);
      }
    }
    if (claimedIface === null && ifaces.length === 0) {
      try {
        await device.claimInterface(0);
        claimedIface = 0;
        bulkInEndpoint = 1;
      } catch (e) {
        claimErrMsg = e?.message || String(e);
      }
    }
    if (claimedIface === null && !claimErrMsg) {
      claimErrMsg = "No claimable interface with a bulk-in IQ endpoint (interface 0 may still be bound by dvb_usb_rtl28xxu)";
    }
    const isClaimed = claimedIface !== null && bulkInEndpoint !== null;
    activeWebUsbDevice = device;
    activeWebUsbIface = claimedIface;
    await api("/api/webusb/connect", {
      vendorId: device.vendorId,
      productId: device.productId,
      productName: device.productName || null,
      interface: claimedIface ?? 0,
      interfaceClaimed: isClaimed,
      claimError: isClaimed ? null : claimErrMsg,
    });
    if (statusEl) {
      statusEl.textContent = isClaimed
        ? `Connected WebUSB: ${device.productName || "SDR"} (iface ${claimedIface}, epIn ${bulkInEndpoint})`
        : `Opened ${device.productName || "SDR"}, but unable to claim bulk-in IQ endpoint (${claimErrMsg}).`;
    }
    await refreshTuner();

    if (isClaimed) {
      while (device.opened) {
        const transfer = await device.transferIn(bulkInEndpoint, 1664);
        if (!transfer?.data || transfer.data.byteLength === 0) break;
        const bytes = Array.from(new Uint8Array(transfer.data.buffer));
        await api("/api/iq/cu8", { samplesCu8: bytes });
        await refreshTuner();
      }
    }
  } catch (err) {
    if (statusEl) {
      statusEl.textContent = `WebUSB error: ${err?.message || err}`;
    }
  }
}

window.addEventListener("DOMContentLoaded", () => {
  renderScanControls("ch-scan-controls", {
    id: "chscan",
    startMhz: 473.0,
    endMhz: 605.0,
    stepKhz: 6000,
    dwellMs: 80,
    intervalSec: 20,
    buttonLabel: "Auto-Scan Channels",
    onTrigger: async (scan) => {
      await api("/api/scan/auto", { dwellMs: scan.dwellMs || 250, minSnrDb: 6.0 });
      await refreshTuner();
      await refreshLogs();
    },
  });

  const autoScanBtn = document.getElementById("auto-scan-btn");
  if (autoScanBtn) {
    autoScanBtn.addEventListener("click", async () => {
      await api("/api/scan/auto", { dwellMs: 250, minSnrDb: 6.0 });
      await refreshTuner();
      await refreshLogs();
    });
  }

  renderScanControls("rds-scan-controls", {
    id: "rdsscan",
    startMhz: 88.1,
    endMhz: 107.9,
    stepKhz: 200,
    dwellMs: 100,
    intervalSec: 15,
    buttonLabel: "Scan RDS",
    onTrigger: async (scan) => {
      const stations = await api("/api/scan/rds", { scan });
      if (cachedState) cachedState.rdsStations = stations;
      renderRdsTable(stations);
      await refreshLogs();
    },
  });

  wireSlider("vol-slider", "vol-val", (v) => `${Math.round(v * 100)}%`, async (v) => {
    await api("/api/volume", { volume: v });
    await refreshTuner();
  });
  wireSlider("gain-slider", "gain-val", (v) => `${v.toFixed(1)} dB`, applyUiParams);
  wireSlider("qci-slider", "qci-val", (v) => v.toFixed(2), applyUiParams);
  wireSlider("eta-slider", "eta-val", (v) => v.toFixed(3), applyUiParams);
  wireSlider("mcweeny-slider", "mcweeny-val", (v) => `${v} sym`, applyUiParams);
  wireSlider("rank-slider", "rank-val", (v) => `${v}`, applyUiParams);

  document.getElementById("mod-mode-select")?.addEventListener("change", () => void applyUiParams());
  document.getElementById("capture-mode-select")?.addEventListener("change", () => void applyUiParams());
  document.getElementById("video-display-select")?.addEventListener("change", () => void applyUiParams());
  document.getElementById("audio-passthrough-chk")?.addEventListener("change", () => {
    ensureAudioContext();
    void applyUiParams();
  });
  document.getElementById("audio-squelch-chk")?.addEventListener("change", () => {
    ensureAudioContext();
    void applyUiParams();
  });
  document.getElementById("stereo-mode-select")?.addEventListener("change", () => {
    ensureAudioContext();
    void applyUiParams();
  });
  document.addEventListener("click", () => ensureAudioContext(), { once: true });
  document.getElementById("video-channel-select")?.addEventListener("change", async (ev) => {
    const [rf, maj, min] = ev.target.value.split(":").map(Number);
    await api("/api/tune", { rfChannel: rf, virtualMajor: maj, virtualMinor: min });
    await refreshTuner();
  });
  document.getElementById("mute-btn")?.addEventListener("click", () => void api("/api/mute", {}).then(refreshTuner));
  document.getElementById("step-btn")?.addEventListener("click", () => void api("/api/step", {}).then(refreshTuner));
  document.getElementById("capture-iq-btn")?.addEventListener("click", async () => {
    const res = await api("/api/capture", {});
    const statusEl = document.getElementById("webusb-status");
    if (statusEl) statusEl.textContent = `Captured ${res.bytesWritten}B -> ${res.path}`;
    await refreshLogs();
  });
  document.getElementById("local-sdr-btn")?.addEventListener("click", () => void connectLocalSdr());
  document.getElementById("local-sdr-disconnect-btn")?.addEventListener("click", () => void disconnectLocalSdr());
  document.getElementById("webusb-btn")?.addEventListener("click", () => void connectWebUsb());
  document.getElementById("webusb-disconnect-btn")?.addEventListener("click", () => void disconnectWebUsb());
  document.getElementById("log-refresh-btn")?.addEventListener("click", () => void refreshLogs());
  document.getElementById("log-clear-btn")?.addEventListener("click", async () => {
    await api("/api/logs/clear", {});
    await refreshLogs();
  });
  document.getElementById("log-filter")?.addEventListener("change", () => void refreshLogs());
  let specTimer = null;
  let specPollInFlight = false;
  const resetSpecTimer = () => {
    if (specTimer !== null) {
      clearInterval(specTimer);
      specTimer = null;
    }
    const chk = document.getElementById("spec-auto-chk");
    const ms = Math.max(50, Number(document.getElementById("spec-interval-input")?.value) || 250);
    if (chk?.checked) {
      specTimer = setInterval(async () => {
        if (specPollInFlight) return;
        specPollInFlight = true;
        try {
          const endpoint = cachedState?.sdrDevice?.connected ? "/api/state" : "/api/step";
          const st = await api(endpoint, endpoint === "/api/step" ? {} : undefined);
          cachedState = st;
          renderSpectralAnalyzer(st.telemetry?.spectral, Boolean(st.sdrDevice?.connected));
        } finally {
          specPollInFlight = false;
        }
      }, ms);
    }
  };
  document.getElementById("spec-auto-chk")?.addEventListener("change", resetSpecTimer);
  document.getElementById("spec-interval-input")?.addEventListener("change", resetSpecTimer);
  document.getElementById("spec-mode-select")?.addEventListener("change", () => {
    if (cachedState?.telemetry?.spectral) {
      renderSpectralAnalyzer(cachedState.telemetry.spectral, Boolean(cachedState.sdrDevice?.connected));
    }
  });

  let videoTimer = null;
  let videoPollInFlight = false;
  const resetVideoTimer = () => {
    if (videoTimer !== null) {
      clearInterval(videoTimer);
      videoTimer = null;
    }
    const chk = document.getElementById("video-auto-chk");
    const ms = Math.max(50, Number(document.getElementById("video-interval-input")?.value) || 250);
    if (chk?.checked) {
      videoTimer = setInterval(async () => {
        if (videoPollInFlight) return;
        videoPollInFlight = true;
        try {
          const endpoint = cachedState?.sdrDevice?.connected ? "/api/state" : "/api/step";
          const st = await api(endpoint, endpoint === "/api/step" ? {} : undefined);
          cachedState = st;
          renderWgpuVideoFeed(st);
          const vuSamples = st.telemetry?.audioPcm?.length
            ? st.telemetry.audioPcm
            : st.telemetry?.spectral?.waveform || [];
          renderSegmentedVolumeMeter(
            "segmented-vu-meter",
            "segmented-vu-readout",
            vuSamples,
            Boolean(st.sdrDevice?.connected),
            Boolean(st.telemetry?.audioStereo)
          );
          const tel = document.getElementById("telemetry");
          if (tel) tel.textContent = JSON.stringify(st.telemetry, null, 2);
        } finally {
          videoPollInFlight = false;
        }
      }, ms);
    }
  };
  document.getElementById("video-auto-chk")?.addEventListener("change", resetVideoTimer);
  document.getElementById("video-interval-input")?.addEventListener("change", resetVideoTimer);

  const syncFeedVisibility = () => {
    const showVideo = document.getElementById("chk-show-video")?.checked ?? true;
    const showLocks = document.getElementById("chk-show-locks")?.checked ?? true;
    const showTel = document.getElementById("chk-show-telemetry")?.checked ?? true;
    const vc = document.getElementById("wgpu-video-canvas");
    const lw = document.getElementById("lock-badges-wrap");
    const tel = document.getElementById("telemetry");
    if (vc) vc.style.display = showVideo ? "block" : "none";
    if (lw) lw.style.display = showLocks ? "inline" : "none";
    if (tel) tel.style.display = showTel ? "block" : "none";
  };
  ["chk-show-video", "chk-show-locks", "chk-show-telemetry"].forEach((id) => {
    document.getElementById(id)?.addEventListener("change", syncFeedVisibility);
  });
  syncFeedVisibility();
  document.getElementById("region-scan-btn")?.addEventListener("click", async () => {
    const region = document.getElementById("region-select")?.value || "USA";
    const zipRaw = document.getElementById("zip-input")?.value?.trim();
    const modes = Array.from(document.querySelectorAll(".scan-mode-chk:checked")).map((el) => el.value);
    await api("/api/region", { region, zipCode: zipRaw || null, modes });
    await refreshTuner();
  });

  const termInput = document.getElementById("terminal-input");
  termInput?.addEventListener("keydown", (ev) => {
    if (ev.key === "Enter") {
      const val = termInput.value;
      termInput.value = "";
      void runTerminalCommand(val);
    } else if (ev.key === "ArrowUp" && termHistory.length > 0) {
      termHistIdx = Math.min(termHistIdx + 1, termHistory.length - 1);
      termInput.value = termHistory[termHistIdx];
    } else if (ev.key === "ArrowDown") {
      termHistIdx = Math.max(termHistIdx - 1, -1);
      termInput.value = termHistIdx >= 0 ? termHistory[termHistIdx] : "";
    }
  });
  document.getElementById("terminal-run-btn")?.addEventListener("click", () => {
    if (!termInput) return;
    const val = termInput.value;
    termInput.value = "";
    void runTerminalCommand(val);
  });

  void refreshTuner();
});
