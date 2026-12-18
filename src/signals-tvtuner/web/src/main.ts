async function api<T>(path: string, body?: unknown): Promise<T> {
  const res = await fetch(path, {
    method: body === undefined ? "GET" : "POST",
    headers: { "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  return (await res.json()) as T;
}

export async function refreshTuner() {
  const state = await api<any>("/api/state");
  const list = document.getElementById("channel-list");
  if (list) {
    list.innerHTML = state.channels
      .map(
        (c: any) =>
          `<button data-rf="${c.rfChannel}" data-maj="${c.virtualMajor}" data-min="${c.virtualMinor}">` +
          `${c.virtualMajor}.${c.virtualMinor} ${c.callsign} (RF ${c.rfChannel}, ${c.snrDb.toFixed(1)} dB)` +
          `</button>`
      )
      .join(" ");
  }
  const tel = document.getElementById("telemetry");
  if (tel) {
    tel.textContent = JSON.stringify(state.telemetry, null, 2);
  }
}

window.addEventListener("DOMContentLoaded", () => {
  void refreshTuner();
  document.getElementById("scan-btn")?.addEventListener("click", () => void api("/api/scan", {}).then(refreshTuner));
  document.getElementById("mute-btn")?.addEventListener("click", () => void api("/api/mute", {}).then(refreshTuner));
  document.getElementById("step-btn")?.addEventListener("click", () => void api("/api/step", {}).then(refreshTuner));
  document.getElementById("webusb-btn")?.addEventListener("click", () => void connectWebUsb());
});

async function connectWebUsb() {
  const statusEl = document.getElementById("webusb-status");
  const navUsb = (navigator as unknown as { usb?: { requestDevice: (opts: unknown) => Promise<any> } }).usb;
  if (!navUsb) {
    if (statusEl) statusEl.textContent = "WebUSB not supported in this browser.";
    return;
  }
  const device = await navUsb.requestDevice({
    filters: [
      { vendorId: 0x0bda, productId: 0x2838 },
      { vendorId: 0x0bda, productId: 0x2832 },
      { vendorId: 0x1d50, productId: 0x6089 },
      { vendorId: 0x1d50, productId: 0x60a1 },
    ],
  });
  await device.open();
  await device.selectConfiguration(1);
  await device.claimInterface(0);
  if (statusEl) statusEl.textContent = `Connected WebUSB: ${device.productName ?? "SDR"}`;
  const transfer = await device.transferIn(1, 1664);
  if (transfer.data) {
    const bytes = Array.from(new Uint8Array(transfer.data.buffer));
    await api("/api/iq/cu8", { samplesCu8: bytes });
    await refreshTuner();
  }
}
