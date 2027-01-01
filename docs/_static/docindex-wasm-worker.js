"use strict";

var store;
var cancelledRequests = new Set();

async function loadStore(config) {
  if (config.hdtEnabled && config.hdtModule) {
    const hdt = await import(config.hdtModule);
    if (hdt && typeof hdt.loadHDT === "function") {
      return hdt.loadHDT(config.staticHdt);
    }
  }

  const module = await import(config.wasmModule);
  if (module && typeof module.query === "function") return module;
  await module.init();

  const response = await fetch(config.staticData);
  if (!response.ok) {
    throw new Error("Static OxiRS data returned " + response.status);
  }
  const nextStore = new module.OxiRSStore();
  nextStore.loadNTriples(await response.text());
  return nextStore;
}

self.addEventListener("message", function (event) {
  const message = event.data || {};
  if (message.type === "init") {
    loadStore(message.config).then(function (loadedStore) {
      store = loadedStore;
      self.postMessage({type: "ready"});
    }, function (error) {
      self.postMessage({
        type: "init-error",
        message: error && error.message ? error.message : String(error)
      });
    });
    return;
  }

  if (message.type === "cancel") {
    cancelledRequests.add(message.requestId);
    return;
  }

  if (message.type === "search") {
    streamResults(message);
  }
});

async function streamResults(message) {
  try {
    if (!store || typeof store.query !== "function") {
      throw new Error("OxiRS WASM store is not initialized.");
    }
    const results = store.query(message.sparql);
    for (const result of results) {
      if (cancelledRequests.has(message.requestId)) break;
      self.postMessage({
        type: "result",
        requestId: message.requestId,
        result: result
      });
      await new Promise(resolve => setTimeout(resolve, 0));
    }
    self.postMessage({type: "done", requestId: message.requestId});
  } catch (error) {
    self.postMessage({
      type: "search-error",
      requestId: message.requestId,
      message: error && error.message ? error.message : String(error)
    });
  } finally {
    cancelledRequests.delete(message.requestId);
  }
}
