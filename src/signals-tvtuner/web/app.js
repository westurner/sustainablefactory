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

function updateLockBadges(tel, deviceConnected) {
  const sigEl = document.getElementById("badge-signal-lock");
  const vidEl = document.getElementById("badge-video-lock");
  if (!deviceConnected) {
    if (sigEl) {
      sigEl.textContent = "Signal Lock: NO DEVICE";
      sigEl.style.background = "#334155";
    }
    if (vidEl) {
      vidEl.textContent = "Video Lock: NO DEVICE";
      vidEl.style.background = "#334155";
    }
    return;
  }
  const sig = Boolean(tel?.signalLock);
  const vid = Boolean(tel?.videoLock);
  if (sigEl) {
    sigEl.textContent = `Signal Lock: ${sig ? "LOCKED" : "NO"}`;
    sigEl.style.background = sig ? "#14532d" : "#7f1d1d";
  }
  if (vidEl) {
    vidEl.textContent = `Video Lock: ${vid ? "LOCKED" : "NO"}`;
    vidEl.style.background = vid ? "#14532d" : "#7f1d1d";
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
  if (!deviceConnected) {
    ctx.fillStyle = "#94a3b8";
    ctx.font = "13px monospace";
    ctx.fillText("No SDR device connected —", 16, h / 2 - 10);
    ctx.fillText("connect WebUSB or local SDR for live video feed", 16, h / 2 + 12);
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

async function connectLocalSdr() {
  const statusEl = document.getElementById("webusb-status");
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
  document.getElementById("webusb-btn")?.addEventListener("click", () => void connectWebUsb());
  document.getElementById("log-refresh-btn")?.addEventListener("click", () => void refreshLogs());
  document.getElementById("log-clear-btn")?.addEventListener("click", async () => {
    await api("/api/logs/clear", {});
    await refreshLogs();
  });
  document.getElementById("log-filter")?.addEventListener("change", () => void refreshLogs());
  let specTimer = null;
  const resetSpecTimer = () => {
    if (specTimer !== null) {
      clearInterval(specTimer);
      specTimer = null;
    }
    const chk = document.getElementById("spec-auto-chk");
    const ms = Math.max(50, Number(document.getElementById("spec-interval-input")?.value) || 250);
    if (chk?.checked) {
      specTimer = setInterval(async () => {
        const st = await api("/api/step", {});
        renderSpectralAnalyzer(st.telemetry?.spectral, Boolean(st.sdrDevice?.connected));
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
  const resetVideoTimer = () => {
    if (videoTimer !== null) {
      clearInterval(videoTimer);
      videoTimer = null;
    }
    const chk = document.getElementById("video-auto-chk");
    const ms = Math.max(50, Number(document.getElementById("video-interval-input")?.value) || 250);
    if (chk?.checked) {
      videoTimer = setInterval(async () => {
        const st = await api("/api/step", {});
        renderWgpuVideoFeed(st);
        const tel = document.getElementById("telemetry");
        if (tel) tel.textContent = JSON.stringify(st.telemetry, null, 2);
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
