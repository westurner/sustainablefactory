import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SCRIPT_PATH = path.resolve(HERE, "../docs/_static/docindex-search.js");
const SCRIPT_SOURCE = fs.readFileSync(SCRIPT_PATH, "utf8");

class FakeElement {
  constructor(tag) {
    this.tagName = tag.toUpperCase();
    this.children = [];
    this.listeners = {};
    this.textContent = "";
    this.href = "";
    this.value = "";
    this.elements = {};
  }

  appendChild(child) {
    this.children.push(child);
    return child;
  }

  replaceChildren(...nodes) {
    this.children = nodes;
  }

  addEventListener(name, handler) {
    this.listeners[name] = handler;
  }

  dispatchEvent(event) {
    event.currentTarget = this;
    const handler = this.listeners[event.type];
    if (handler) {
      return handler(event);
    }
    return undefined;
  }
}

function normalize(value) {
  return JSON.parse(JSON.stringify(value));
}

function makeSandbox({
  readyState = "complete",
  hasForm = true,
  search = "",
  config = {},
  fetchImpl = null,
  modelContext = null,
} = {}) {
  const form = new FakeElement("form");
  const input = new FakeElement("input");
  const output = new FakeElement("div");
  form.elements.docindex_q = input;

  const elements = hasForm
    ? {
        "docindex-search-form": form,
        "docindex-search-query": input,
        "docindex-search-results": output,
      }
    : {};

  const docListeners = {};
  const document = {
    readyState,
    modelContext,
    getElementById(id) {
      return elements[id] || null;
    },
    createElement(tag) {
      return new FakeElement(tag);
    },
    addEventListener(name, handler) {
      docListeners[name] = handler;
    },
  };

  const window = {
    location: { search },
    DOCINDEX_SEARCH_CONFIG: config,
  };

  const registeredTools = [];
  if (modelContext && typeof modelContext.registerTool === "function") {
    const orig = modelContext.registerTool;
    modelContext.registerTool = (tool, opts) => {
      registeredTools.push({ tool, opts });
      return orig.call(modelContext, tool, opts);
    };
  }

  const sandbox = {
    document,
    window,
    URLSearchParams,
    Event: class FakeEvent {
      constructor(type, opts = {}) {
        this.type = type;
        this.cancelable = Boolean(opts.cancelable);
        this.defaultPrevented = false;
      }
      preventDefault() {
        this.defaultPrevented = true;
      }
    },
    Promise,
    JSON,
    Error,
    TypeError,
    Array,
    Object,
    fetch: fetchImpl || (async () => ({ ok: true, json: async () => ({ hits: [] }), text: async () => "" })),
  };

  const context = vm.createContext(sandbox);
  const script = new vm.Script(SCRIPT_SOURCE, {
    filename: SCRIPT_PATH,
    importModuleDynamically: vm.constants.USE_MAIN_CONTEXT_DEFAULT_LOADER,
  });
  script.runInContext(context);

  return {
    form,
    input,
    output,
    docListeners,
    registeredTools,
    submit(query) {
      input.value = query;
      return form.dispatchEvent(new sandbox.Event("submit", { cancelable: true }));
    },
  };
}

function flush() {
  return new Promise((resolve) => setImmediate(resolve));
}

test("initialize handles missing form and DOMContentLoaded", () => {
  const missing = makeSandbox({ hasForm: false });
  assert.equal(missing.registeredTools.length, 0);

  const loading = makeSandbox({ readyState: "loading", modelContext: null });
  assert.equal(typeof loading.docListeners.DOMContentLoaded, "function");
  loading.docListeners.DOMContentLoaded();
  assert.equal(typeof loading.form.listeners.submit, "function");
});

test("executeSearch covers empty, disabled, and unconfigured branches", async () => {
  const empty = makeSandbox();
  const emptyRes = await empty.submit("   ");
  assert.deepEqual(normalize(emptyRes), { query: "", groups: [] });

  const disabled = makeSandbox({ config: { docindex: { enabled: false } } });
  const disabledRes = await disabled.submit("nanotube");
  assert.equal(disabledRes.disabled, true);
  assert.equal(disabled.output.children[0].textContent, "DocIndex search is disabled.");

  const noConfig = makeSandbox({ config: undefined });
  const noConfigRes = await noConfig.submit("nanotube");
  assert.equal(noConfigRes.disabled, true);

  const unconfigured = makeSandbox({ config: { docindex: { enabled: true } } });
  const unconfiguredRes = await unconfigured.submit("nanotube");
  assert.equal(unconfiguredRes.unconfigured, true);
  assert.equal(
    unconfigured.output.children[0].textContent,
    "No DocIndex backend is configured."
  );
});

test("meilisearch backend handles array, hits, API key, custom URL, and errors", async () => {
  const calls = [];
  const ok = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        index: "docs",
        meilisearch: {
          enabled: true,
          url: "https://meili.example/",
          public_api_key: "pub-key",
          limit: 5,
        },
      },
    },
    fetchImpl: async (url, init) => {
      calls.push({ url, init });
      return {
        ok: true,
        json: async () => ({
          hits: [
            { id: "1", title: "CNT", url: "/cnt.html", content_snippet: "Carbon nanotube" },
            { filename: "no-url.md", content: "Fallback text" },
            { id: "id-only" },
          ],
        }),
      };
    },
  });

  const res = await ok.submit("CNT");
  assert.equal(calls[0].url, "https://meili.example/indexes/docs/search");
  assert.equal(calls[0].init.headers.Authorization, "Bearer pub-key");
  assert.equal(res.groups[0].name, "meilisearch");
  assert.equal(res.groups[0].results.length, 3);
  assert.equal(ok.output.children[0].textContent, "DocIndex: Meilisearch");
  assert.equal(ok.output.children[1].tagName, "UL");
  assert.equal(ok.output.children[1].children[2].children[0].href, "#");
  assert.equal(ok.output.children[1].children[2].children[0].textContent, "id-only");

  const customUrl = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        meilisearch: {
          enabled: true,
          url: "https://meili.example",
          search_url: "https://custom.example/search",
        },
      },
    },
    fetchImpl: async (url, init) => {
      assert.equal(url, "https://custom.example/search");
      assert.equal(init.headers.Authorization, undefined);
      return { ok: true, json: async () => [{ title: "ArrayHit", source_uri: "/a" }] };
    },
  });
  const arrRes = await customUrl.submit("hit");
  assert.equal(arrRes.groups[0].results[0].title, "ArrayHit");

  const errBox = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        meilisearch: { enabled: true, url: "https://meili.example" },
      },
    },
    fetchImpl: async () => ({ ok: false, status: 503 }),
  });
  const errRes = await errBox.submit("boom");
  assert.match(errRes.error, /Meilisearch returned 503/);
  assert.match(errBox.output.children[0].textContent, /DocIndex search failed/);
});

test("oxirs url and oxirs-wasm backends cover query, HDT, NTriples, and error branches", async () => {
  const hdtModuleUrl =
    "data:text/javascript," +
    encodeURIComponent(
      "export async function loadHDT() { return { query: () => [{ id: 'w1', title: 'Wasm', url: '/w', content: 'from hdt' }] }; }"
    );
  const seen = [];
  const box = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        index: "all",
        oxirs: {
          enabled: true,
          url: "https://oxirs.example/sparql",
          query_url: "https://oxirs.example/query",
          hdt_enabled: true,
          hdt_module: hdtModuleUrl,
          static_hdt: "_static/docindex.hdt",
        },
      },
    },
    fetchImpl: async (url) => {
      seen.push(url);
      return {
        ok: true,
        json: async () => ({
          results: {
            bindings: [
              {
                id: { value: "o1" },
                title: { value: "Oxirs" },
                url: { value: "/o" },
                content: { value: "from url" },
              },
            ],
          },
        }),
      };
    },
  });

  const res = await box.submit("cnt carbon");
  assert.deepEqual(normalize(res.groups.map((g) => g.name)), ["oxirs-wasm", "oxirs"]);
  assert.equal(box.output.children[0].textContent, "DocIndex: OxiRS WASM");
  assert.equal(box.output.children[2].textContent, "DocIndex: OxiRS URL");
  assert.ok(seen.includes("https://oxirs.example/query"));

  // No HDT module -> falls back to wasm_module with init() + NTriples load
  const wasmNtModuleUrl =
    "data:text/javascript," +
    encodeURIComponent(
      "export async function init() {} export class OxiRSStore { loadNTriples(data) { this.loaded = data; } query() { return []; } }"
    );
  const ntBox = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        oxirs: {
          enabled: true,
          wasm_module: wasmNtModuleUrl,
          static_data: "_static/docindex.nt",
        },
      },
    },
    fetchImpl: async () => ({ ok: true, text: async () => "<s> <p> <o> .\n" }),
  });

  const ntRes = await ntBox.submit("missing");
  assert.equal(ntRes.groups[0].results.length, 0);
  assert.equal(ntBox.output.children[1].textContent, "No results.");

  // OxiRS URL error branch
  const directWasmUrl =
    "data:text/javascript," +
    encodeURIComponent("export function query() { return []; }");
  const urlErr = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        oxirs: {
          enabled: true,
          url: "https://oxirs.example/query",
          wasm_module: directWasmUrl,
        },
      },
    },
    fetchImpl: async () => ({ ok: false, status: 500 }),
  });
  const urlErrRes = await urlErr.submit("x");
  assert.match(urlErrRes.error, /OxiRS returned 500/);

  // Non-matching payload returns empty results
  const weirdPayload = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        meilisearch: { enabled: true, url: "https://meili.example" },
      },
    },
    fetchImpl: async () => ({ ok: true, json: async () => ({ unexpected: true }) }),
  });
  const weirdRes = await weirdPayload.submit("x");
  assert.deepEqual(normalize(weirdRes.groups[0].results), []);
});

test("URL query parameter auto-submits and WebMCP registers docindex.search tool", async () => {
  const calls = [];
  const box = makeSandbox({
    search: "?docindex_q=IOF",
    config: {
      docindex: {
        enabled: true,
        meilisearch: { enabled: true, url: "https://meili.example" },
      },
    },
    fetchImpl: async () => {
      calls.push(true);
      return { ok: true, json: async () => ({ hits: [{ title: "IOF" }] }) };
    },
    modelContext: {
      registerTool() {
        return Promise.resolve();
      },
    },
  });

  await flush();
  assert.equal(box.input.value, "IOF");
  assert.equal(calls.length, 1);
  assert.equal(box.registeredTools.length, 1);

  const tool = box.registeredTools[0].tool;
  assert.equal(tool.name, "docindex.search");
  await assert.rejects(() => tool.execute({}), TypeError);
  await assert.rejects(() => tool.execute({ query: "   " }), TypeError);

  const execRes = await tool.execute({ query: "CNT" });
  assert.equal(box.input.value, "CNT");
  assert.equal(execRes.query, "CNT");
  assert.equal(execRes.groups[0].results[0].title, "IOF");
});
