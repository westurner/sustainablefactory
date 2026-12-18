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
});
