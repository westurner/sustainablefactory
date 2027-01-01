import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import vm from "node:vm";
import { TextDecoder, TextEncoder } from "node:util";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SCRIPT_PATH = path.resolve(HERE, "../docs/_static/docindex-search.js");
const SCRIPT_SOURCE = fs.readFileSync(SCRIPT_PATH, "utf8");

class FakeElement {
  constructor(tag) {
    this.tagName = tag.toUpperCase();
    this.children = [];
    this.listeners = {};
    this._textContent = "";
    this.href = "";
    this.value = "";
    this.elements = {};
    this.attributes = {};
    this.className = "";
    this.hidden = false;
    this.id = "";
    this.type = "";
  }

  get textContent() {
    return this._textContent + this.children.map((child) => child.textContent).join("");
  }

  set textContent(value) {
    this._textContent = String(value);
    this.children = [];
  }

  appendChild(child) {
    this.children.push(child);
    return child;
  }

  replaceChildren(...nodes) {
    this._textContent = "";
    this.children = nodes;
  }

  setAttribute(name, value) {
    this.attributes[name] = String(value);
    if (name === "id") this.id = String(value);
  }

  getAttribute(name) {
    return Object.hasOwn(this.attributes, name) ? this.attributes[name] : null;
  }

  hasAttribute(name) {
    return Object.hasOwn(this.attributes, name);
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
  hasSidebar = true,
  hasExistingSidebarIndex = false,
  hasMainIndex = true,
  hasProgress = true,
  search = "",
  config = {},
  fetchImpl = null,
  workerClass = null,
  modelContext = null,
} = {}) {
  const form = new FakeElement("form");
  const input = new FakeElement("input");
  const output = new FakeElement("div");
  const sidebar = new FakeElement("div");
  form.elements.docindex_q = input;

  const indexDetails = new FakeElement("details");
  const indexCount = new FakeElement("span");
  const indexList = new FakeElement("ol");
  const progress = new FakeElement("div");
  progress.hidden = true;
  const progressCount = new FakeElement("span");
  const elements = {};
  if (hasForm) {
    Object.assign(elements, {
        "docindex-search-form": form,
        "docindex-search-query": input,
        "docindex-search-results": output,
      });
    if (hasMainIndex) {
      Object.assign(elements, {
        "docindex-search-index": indexDetails,
        "docindex-search-result-count": indexCount,
        "docindex-search-result-index": indexList,
      });
    }
    if (hasProgress) {
      elements["docindex-search-progress"] = progress;
      elements["docindex-search-progress-count"] = progressCount;
    }
    if (hasExistingSidebarIndex) {
      elements["docindex-search-sidebar-index"] = new FakeElement("section");
      elements["docindex-search-sidebar-count"] = new FakeElement("span");
      elements["docindex-search-sidebar-list"] = new FakeElement("ol");
    }
  }

  const docListeners = {};
  const windowListeners = {};
  const document = {
    readyState,
    modelContext,
    documentElement: {dataset: {content_root: "./"}},
    getElementById(id) {
      return elements[id] || null;
    },
    querySelector(selector) {
      return selector === "#sidebar-wrapper .sidebar" && hasSidebar ? sidebar : null;
    },
    createElement(tag) {
      return new FakeElement(tag);
    },
    addEventListener(name, handler) {
      docListeners[name] = handler;
    },
  };

  const window = {
    location: { search, href: "https://docs.example/search.html" },
    DOCINDEX_SEARCH_CONFIG: config,
    setTimeout,
    addEventListener(name, handler) {
      windowListeners[name] = handler;
    },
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
    URL,
    Uint8Array,
    TextDecoder,
    AbortController,
    fetch: fetchImpl || (async () => ({ ok: true, json: async () => ({ hits: [] }), text: async () => "" })),
  };
  if (workerClass) sandbox.Worker = workerClass;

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
    sidebar,
    elements,
    docListeners,
    windowListeners,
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

function resultRows(box) {
  const wrapper = box.output.children.find(
    (child) => child.className === "docindex-search-results-scroll"
  );
  if (!wrapper) return [];
  return wrapper.children[0].children[2].children;
}

function sidebarIndex(box) {
  const section = box.sidebar.children[0];
  return {
    count: section.children[0].children[0],
    list: section.children[1].children[0],
  };
}

test("initialize handles missing form and DOMContentLoaded", () => {
  const missing = makeSandbox({ hasForm: false });
  assert.equal(missing.registeredTools.length, 0);
  assert.equal(missing.form.dispatchEvent({type: "unhandled"}), undefined);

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

test("search tolerates optional sidebar, index, progress, and existing-index markup", async () => {
  const config = {
    docindex: {
      enabled: true,
      meilisearch: {enabled: true, url: "https://meili.example"},
    },
  };
  const fetchImpl = async () => ({
    ok: true,
    json: async () => ({hits: [{id: "one", title: "One", type: "chat"}]}),
  });
  const withoutComponents = makeSandbox({
    hasSidebar: false,
    hasMainIndex: false,
    hasProgress: false,
    config,
    fetchImpl,
  });

  await withoutComponents.submit("one");
  assert.equal(resultRows(withoutComponents).length, 1);
  assert.equal(withoutComponents.sidebar.children.length, 0);

  const existingIndex = makeSandbox({
    hasExistingSidebarIndex: true,
    config,
    fetchImpl,
  });
  await existingIndex.submit("one");
  assert.equal(existingIndex.elements["docindex-search-sidebar-count"].textContent, "1");
  assert.equal(existingIndex.elements["docindex-search-sidebar-list"].children.length, 1);
  assert.equal(existingIndex.sidebar.children.length, 0);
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
              { id: "1", title: "CNT", type: "sphinx_html", url: "/cnt.html", content_snippet: "Carbon nanotube" },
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
  assert.equal(ok.elements["docindex-search-index"].hasAttribute("open"), false);
  assert.deepEqual(resultRows(ok).map((row) => row.id), [
    "result-1",
    "result-no-url-md",
    "result-id-only",
  ]);
  assert.equal(resultRows(ok)[0].children[1].textContent, "sphinx_html");
  assert.equal(resultRows(ok)[2].children[0].children[0].href, "#result-id-only");
  assert.equal(ok.elements["docindex-search-result-count"].textContent, "3");
  assert.equal(sidebarIndex(ok).count.textContent, "3");
  assert.equal(sidebarIndex(ok).list.children[2].children[0].href, "#result-id-only");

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
  assert.match(errBox.output.children[0].textContent, /search failed/);
});

test("normalizes result IDs and types and rejects unsafe resource links", async () => {
  const box = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        meilisearch: {enabled: true, url: "https://meili.example"},
      },
    },
    fetchImpl: async () => ({
      ok: true,
      json: async () => ({
        hits: [
          {
            id: "shared",
            name: "Shared Resource",
            title: "Typed resource",
            type: {value: "https://schema.example/types#Widget"},
            url: "javascript:alert(1)",
            content: "x".repeat(400),
          },
          {
            id: "shared",
            name: "Shared Resource",
            title: "Array type",
            type: ["chat", "json"],
            url: "https://docs.example/array.html",
          },
          {
            id: "invalid-url",
            title: "Malformed URL",
            resource_type: "chat",
            url: "http://[",
          },
          {
            id: "summary",
            title: "URI type",
            "@type": "https://schema.example/types#Document",
            summary: "Short summary",
          },
          {
            id: "file-result",
            title: "File URL",
            type: "json",
            url: "file:///docs/file.json",
          },
        ],
      }),
    }),
  });

  await box.submit("typed");
  const rows = resultRows(box);
  assert.deepEqual(rows.map((row) => row.id), [
    "result-shared-resource",
    "result-shared-resource-2",
    "result-invalid-url",
    "result-summary",
    "result-file-result",
  ]);
  assert.equal(rows[0].children[1].textContent, "Widget");
  assert.equal(rows[0].children[0].children[0].href, "#result-shared-resource");
  assert.equal(rows[0].children[3].textContent.length, 360);
  assert.equal(rows[1].children[1].textContent, "chat, json");
  assert.equal(rows[2].children[1].textContent, "chat");
  assert.equal(rows[2].children[0].children[0].href, "#result-invalid-url");
  assert.equal(rows[3].children[1].textContent, "Document");
  assert.equal(rows[3].children[3].textContent, "Short summary");
  assert.equal(rows[4].children[0].children[0].href, "file:///docs/file.json");
});

test("oxirs url and oxirs-wasm backends cover query, HDT, NTriples, and error branches", async () => {
  const hdtModuleUrl =
    "data:text/javascript," +
    encodeURIComponent(
      "export async function loadHDT() { return { query: () => [{ id: 'w1', title: 'Wasm', type: 'sphinx_html', url: '/w', content: 'from hdt' }] }; }"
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
    fetchImpl: async (url, init) => {
      seen.push({url, query: new URLSearchParams(init.body).get("query")});
      return {
        ok: true,
        json: async () => ({
          results: {
            bindings: [
              {
                id: { value: "o1" },
                title: { value: "Oxirs" },
                url: { value: "/o" },
                type: { value: "chat" },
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
  assert.ok(resultRows(box).some((row) => row.children[1].textContent === "chat"));
  assert.ok(seen.some((call) => call.url === "https://oxirs.example/query"));
  assert.match(seen[0].query, /docindex:type \?type/);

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
  assert.equal(ntBox.output.children[0].textContent, "No results.");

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

test("results stream into both indexes and the sortable table while a backend is pending", async () => {
  let resolveMeili;
  const wasmModule =
    "data:text/javascript," +
    encodeURIComponent(
      "export function query(sparql) { return [{ id: '\"fast-resource\"', title: '\"Fast resource\"', type: '\"sphinx_html\"', url: '\"/fast.html\"', content: sparql }]; }"
    );
  const box = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        oxirs: {enabled: true, wasm_module: wasmModule},
        meilisearch: {enabled: true, url: "https://meili.example"},
      },
    },
    fetchImpl: () =>
      new Promise((resolve) => {
        resolveMeili = resolve;
      }),
  });

  const search = box.submit("resource");
  for (let attempt = 0; attempt < 20 && resultRows(box).length === 0; attempt += 1) {
    await flush();
  }
  assert.equal(resultRows(box).length, 1);
  assert.equal(resultRows(box)[0].id, "result-fast-resource");
  assert.equal(resultRows(box)[0].children[0].children[0].textContent, "Fast resource");
  assert.equal(resultRows(box)[0].children[1].textContent, "sphinx_html");
  assert.equal(resultRows(box)[0].children[0].children[0].href, "/fast.html");
  assert.equal(box.elements["docindex-search-result-count"].textContent, "1");
  assert.equal(sidebarIndex(box).count.textContent, "1");
  assert.equal(box.elements["docindex-search-progress"].hidden, false);
  assert.equal(box.output.getAttribute("aria-busy"), "true");
  assert.equal(
    box.elements["docindex-search-progress-count"].textContent,
    "1 results so far"
  );

  resolveMeili({
    ok: true,
    json: async () => [
      {id: "slow-resource", title: "Slow resource", type: "chat", url: "/slow.html"},
    ],
  });
  const searchResult = await search;
  assert.equal(resultRows(box).length, 2);
  assert.equal(box.elements["docindex-search-result-count"].textContent, "2");
  assert.equal(sidebarIndex(box).list.children.length, 2);
  assert.equal(box.elements["docindex-search-progress"].hidden, true);

  const table = box.output.children[0].children[0];
  const typeSortButton = table.children[1].children[0].children[1].children[0];
  typeSortButton.listeners.click({});
  assert.deepEqual(resultRows(box).map((row) => row.id), [
    "result-slow-resource",
    "result-fast-resource",
  ]);
  assert.equal(
    box.output.children[0].children[0].children[1].children[0].children[1].getAttribute("aria-sort"),
    "ascending"
  );
  assert.equal(sidebarIndex(box).list.children[0].children[0].href, "#result-slow-resource");
  box.output.children[0].children[0].children[1].children[0].children[1].children[0]
    .listeners.click({});
  assert.deepEqual(resultRows(box).map((row) => row.id), [
    "result-fast-resource",
    "result-slow-resource",
  ]);
  assert.equal(
    box.output.children[0].children[0].children[1].children[0].children[1].getAttribute("aria-sort"),
    "descending"
  );
  const wasmSparql = searchResult.groups[0].results[0].content;
  assert.match(wasmSparql, /regex\(\?content/);
  assert.doesNotMatch(wasmSparql, /regex\(str\(\?content/);
  assert.match(wasmSparql, /\?subject docindex:id \?id \. \?subject docindex:title/);
  assert.equal(box.output.getAttribute("aria-busy"), "false");
});

test("the WASM worker loads static data off the main thread and streams rows", async () => {
  class FakeWorker {
    constructor(url, options) {
      this.url = url;
      this.options = options;
      this.messages = [];
      this.listeners = {};
    }

    addEventListener(name, handler) {
      if (!this.listeners[name]) this.listeners[name] = [];
      this.listeners[name].push(handler);
    }

    removeEventListener(name, handler) {
      this.listeners[name] = (this.listeners[name] || []).filter(
        (listener) => listener !== handler
      );
    }

    emit(data) {
      for (const listener of this.listeners.message || []) listener({data});
    }

    postMessage(message) {
      this.messages.push(message);
      if (message.type === "init") {
        this.emit({type: "ready"});
      } else if (message.type === "search") {
        setImmediate(() => {
          this.emit({
            type: "result",
            requestId: message.requestId,
            result: {
              id: '"worker-result"',
              title: '"Worker result"',
              type: '"sphinx_html"',
              url: '"/worker.html"',
              content: '"sustainable worker result"',
            },
          });
          this.emit({type: "done", requestId: message.requestId});
        });
      }
    }

    terminate() {}
  }

  const workers = [];
  class TrackedWorker extends FakeWorker {
    constructor(url, options) {
      super(url, options);
      workers.push(this);
    }
  }
  let fetchCalls = 0;
  const box = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        index: "all",
        oxirs: {
          enabled: true,
          wasm_module: "_static/oxirs_wasm.js",
          static_data: "_static/docindex.nt",
        },
      },
    },
    workerClass: TrackedWorker,
    fetchImpl: async () => {
      fetchCalls += 1;
      throw new Error("WASM data should load in the worker");
    },
  });

  await box.submit("sustainable");
  assert.equal(fetchCalls, 0);
  assert.equal(workers.length, 1);
  assert.equal(workers[0].options.type, "module");
  assert.match(workers[0].url, /docindex-wasm-worker\.js$/);
  assert.equal(workers[0].messages[0].type, "init");
  assert.match(workers[0].messages[0].config.staticData, /_static\/docindex\.nt$/);
  assert.equal(workers[0].messages[1].type, "search");
  assert.match(workers[0].messages[1].sparql, /regex\(\?content/);
  assert.deepEqual(resultRows(box).map((row) => row.id), [
    "result-worker-result",
  ]);
  assert.equal(resultRows(box)[0].children[1].textContent, "sphinx_html");
  assert.equal(resultRows(box)[0].children[0].children[0].href, "/worker.html");
});

test("WASM worker initialization and query errors are surfaced", async () => {
  class WorkerBase {
    constructor() {
      this.listeners = {};
      this.terminated = false;
    }

    addEventListener(name, handler) {
      if (!this.listeners[name]) this.listeners[name] = [];
      this.listeners[name].push(handler);
    }

    removeEventListener(name, handler) {
      this.listeners[name] = (this.listeners[name] || []).filter(
        (listener) => listener !== handler
      );
    }

    emit(name, data) {
      for (const listener of this.listeners[name] || []) listener(data);
    }

    terminate() {
      this.terminated = true;
    }
  }

  const config = {
    docindex: {
      enabled: true,
      oxirs: {enabled: true, wasm_module: "_static/oxirs_wasm.js"},
    },
  };
  class InitFailureWorker extends WorkerBase {
    postMessage(message) {
      if (message.type === "init") {
        this.emit("message", {
          data: {type: "init-error", message: "worker init failed"},
        });
      }
    }
  }
  const initFailure = makeSandbox({
    config,
    workerClass: InitFailureWorker,
  });
  const initResult = await initFailure.submit("query");
  assert.match(initResult.error, /worker init failed/);

  class CrashedWorker extends WorkerBase {
    postMessage(message) {
      if (message.type === "init") {
        this.emit("error", {message: "worker crashed during init"});
      }
    }
  }
  const crashed = makeSandbox({config, workerClass: CrashedWorker});
  const crashResult = await crashed.submit("query");
  assert.match(crashResult.error, /worker crashed during init/);

  class SearchFailureWorker extends WorkerBase {
    postMessage(message) {
      if (message.type === "init") {
        this.emit("message", {data: {type: "ready"}});
      } else if (message.type === "search") {
        setImmediate(() => {
          this.emit("message", {
            data: {
              type: "search-error",
              requestId: message.requestId,
              message: "worker query failed",
            },
          });
        });
      }
    }
  }
  const searchFailure = makeSandbox({
    config,
    workerClass: SearchFailureWorker,
  });
  const searchResult = await searchFailure.submit("query");
  assert.match(searchResult.error, /worker query failed/);
});

test("NDJSON responses render each backend result before the stream completes", async () => {
  const encoder = new TextEncoder();
  const firstChunks = [
    Promise.resolve({
      value: encoder.encode('{"id":"one","title":"One",'),
      done: false,
    }),
    Promise.resolve({
      value: encoder.encode('"type":"chat"}\n'),
      done: false,
    }),
  ];
  let releaseSecond;
  const secondChunk = new Promise((resolve) => {
    releaseSecond = resolve;
  });
  const laterChunks = [
    secondChunk,
    Promise.resolve({
      value: encoder.encode('"type":"sphinx_html"}}'),
      done: false,
    }),
    Promise.resolve({done: true}),
  ];
  const reads = [...firstChunks, ...laterChunks];
  let readCount = 0;
  let lockReleased = false;
  const requests = [];
  const box = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        index: "docs",
        stream_url: "https://stream.example/search/stream",
        limit: 7,
        offset: 2,
      },
    },
    fetchImpl: async (url, init) => {
      requests.push({url, init});
      return {
        ok: true,
        body: {
          getReader() {
            return {
              read() {
                return reads[readCount++];
              },
              releaseLock() {
                lockReleased = true;
              },
            };
          },
        },
      };
    },
  });

  const search = box.submit("stream me");
  for (let attempt = 0; attempt < 20 && resultRows(box).length === 0; attempt += 1) {
    await flush();
  }
  assert.equal(resultRows(box).length, 1);
  assert.equal(resultRows(box)[0].id, "result-one");
  assert.equal(box.elements["docindex-search-result-count"].textContent, "1");
  assert.equal(box.elements["docindex-search-progress"].hidden, false);
  assert.equal(new URL(requests[0].url).searchParams.get("q"), "stream me");
  assert.equal(new URL(requests[0].url).searchParams.get("limit"), "7");
  assert.equal(requests[0].init.headers.Accept, "application/x-ndjson");

  releaseSecond({
    value: encoder.encode('{"result":{"id":"two","title":"Two",'),
    done: false,
  });
  await search;

  assert.deepEqual(resultRows(box).map((row) => row.id), [
    "result-one",
    "result-two",
  ]);
  assert.equal(box.elements["docindex-search-result-count"].textContent, "2");
  assert.equal(sidebarIndex(box).list.children.length, 2);
  assert.equal(box.elements["docindex-search-progress"].hidden, true);
  assert.equal(lockReleased, true);
});

test("NDJSON stream fallback and protocol errors are surfaced", async () => {
  const fallback = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        stream_url: "https://stream.example/search/stream",
      },
    },
    fetchImpl: async () => ({
      ok: true,
      body: null,
      json: async () => ({hits: [{id: "fallback", title: "Fallback"}]}),
    }),
  });
  await fallback.submit("fallback");
  assert.equal(resultRows(fallback)[0].id, "result-fallback");

  const encoder = new TextEncoder();
  const invalidLines = [
    ["not json\n", /invalid NDJSON/],
    ["[]\n", /non-object result/],
    ['{"error":"backend unavailable"}\n', /backend unavailable/],
  ];
  for (const [line, message] of invalidLines) {
    const broken = makeSandbox({
      config: {
        docindex: {
          enabled: true,
          stream_url: "https://stream.example/search/stream",
        },
      },
      fetchImpl: async () => {
        let sent = false;
        return {
          ok: true,
          body: {
            getReader() {
              return {
                async read() {
                  if (sent) return {done: true};
                  sent = true;
                  return {value: encoder.encode(line), done: false};
                },
                releaseLock() {},
              };
            },
          },
        };
      },
    });
    const result = await broken.submit("broken");
    assert.match(result.error, message);
  }

  const unavailable = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        stream_url: "https://stream.example/search/stream",
      },
    },
    fetchImpl: async () => ({ok: false, status: 503}),
  });
  const failure = await unavailable.submit("offline");
  assert.match(failure.error, /DocIndex stream returned 503/);
});

test("a newer search ignores results from an older pending request", async () => {
  const resolvers = [];
  const box = makeSandbox({
    config: {
      docindex: {
        enabled: true,
        meilisearch: {enabled: true, url: "https://meili.example"},
      },
    },
    fetchImpl: () =>
      new Promise((resolve) => {
        resolvers.push(resolve);
      }),
  });

  const olderSearch = box.submit("old");
  await flush();
  const newerSearch = box.submit("new");
  await flush();
  assert.equal(resolvers.length, 2);

  resolvers[1]({
    ok: true,
    json: async () => ({hits: [{id: "new-result", title: "New result"}]}),
  });
  await newerSearch;
  resolvers[0]({
    ok: true,
    json: async () => ({hits: [{id: "old-result", title: "Old result"}]}),
  });
  assert.equal((await olderSearch).stale, true);
  assert.deepEqual(resultRows(box).map((row) => row.id), ["result-new-result"]);
});

test("URL query parameter auto-submits and WebMCP registers docindex.search tool", async () => {
  const calls = [];
  const box = makeSandbox({
    search: "?docindex_q=IOF&q=native",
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

  await new Promise((resolve) => setTimeout(resolve, 10));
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

  const nativeOnly = makeSandbox({
    search: "?q=IOF",
    config: {
      docindex: {
        enabled: true,
        meilisearch: {enabled: true, url: "https://meili.example"},
      },
    },
    fetchImpl: async () => {
      calls.push(true);
      return {ok: true, json: async () => ({hits: [{title: "IOF"}]})};
    },
  });
  await flush();
  assert.equal(nativeOnly.input.value, "");
  assert.equal(calls.length, 2);

  const afterLoadCalls = [];
  const afterLoad = makeSandbox({
    readyState: "loading",
    search: "?docindex_q=after-load",
    config: {
      docindex: {
        enabled: true,
        meilisearch: {enabled: true, url: "https://meili.example"},
      },
    },
    fetchImpl: async () => {
      afterLoadCalls.push(true);
      return {ok: true, json: async () => ({hits: [{title: "After load"}]})};
    },
  });
  afterLoad.docListeners.DOMContentLoaded();
  assert.equal(afterLoadCalls.length, 0);
  afterLoad.windowListeners.load();
  await new Promise((resolve) => setTimeout(resolve, 10));
  await flush();
  assert.equal(afterLoadCalls.length, 1);

  const explicitDocindexQuery = makeSandbox({
    search: "?docindex_q=docindex&q=native",
    config: {docindex: {enabled: false}},
  });
  assert.equal(explicitDocindexQuery.input.value, "docindex");
});
