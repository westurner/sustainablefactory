"use strict";

(function () {
  function byId(id) {
    return document.getElementById(id);
  }

  function addText(parent, text, className) {
    var node = document.createElement("p");
    if (className) node.className = className;
    node.textContent = text;
    parent.appendChild(node);
  }

  function extractResults(payload) {
    if (Array.isArray(payload)) return payload;
    if (payload && Array.isArray(payload.hits)) return payload.hits;
    if (payload && payload.results && Array.isArray(payload.results.bindings)) {
      return payload.results.bindings.map(function (binding) {
        return {
          id: binding.id && binding.id.value,
          title: binding.title && binding.title.value,
          url: binding.url && binding.url.value,
          type: binding.type && binding.type.value,
          content: binding.content && binding.content.value
        };
      });
    }
    return [];
  }

  function searchMeilisearch(config, query, index, signal) {
    var base = (config.url || "").replace(/\/$/, "");
    var endpoint = config.search_url || base + "/indexes/" +
      encodeURIComponent(config.index || index || "all") + "/search";
    var headers = {"Content-Type": "application/json"};
    if (config.public_api_key) {
      headers.Authorization = "Bearer " + config.public_api_key;
    }
    return fetch(endpoint, {
      method: "POST",
      headers: headers,
      body: JSON.stringify({q: query, limit: config.limit || 20}),
      signal: signal
    }).then(function (response) {
      if (!response.ok) throw new Error("Meilisearch returned " + response.status);
      return response.json();
    });
  }

  function searchOxirs(config, query, index, signal) {
    var terms = query.trim().split(/\s+/).filter(Boolean).map(function (term) {
      var escaped = term.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
      return '(regex(str(?content), ' + JSON.stringify(escaped) + ', "i") || ' +
        'regex(str(?title), ' + JSON.stringify(escaped) + ', "i"))';
    });
    var graph = config.graph || config.index || index || "all";
    var namespace = "http://westurner.github.io/sustainablefactory/docindex/#";
    var queryText = "PREFIX docindex: <" + namespace + ">\n" +
      "SELECT ?id ?title ?url ?type ?content WHERE { GRAPH <" +
      "http://westurner.github.io/sustainablefactory/docindex/graph/" + graph +
      "> { ?subject docindex:id ?id ; docindex:title ?title ; " +
      "docindex:content ?content . OPTIONAL { ?subject docindex:url ?url } " +
      "OPTIONAL { ?subject docindex:type ?type } " +
      (terms.length ? "FILTER (" + terms.join(" && ") + ") " : "") +
      "} } LIMIT " + (config.limit || 20);
    var body = new URLSearchParams({query: queryText});
    return fetch(config.query_url || config.url, {
      method: "POST",
      headers: {
        "Content-Type": "application/x-www-form-urlencoded",
        Accept: "application/sparql-results+json"
      },
      body: body,
      signal: signal
    }).then(function (response) {
      if (!response.ok) throw new Error("OxiRS returned " + response.status);
      return response.json();
    });
  }

  var wasmStorePromise;
  var wasmWorkerState;

  function getWasmStore(config) {
    if (!wasmStorePromise) {
      var moduleUrl = documentationAssetUrl(
        config.wasm_module || "_static/oxirs_wasm.js"
      );
      var hdtUrl = config.hdt_enabled && config.hdt_module
        ? documentationAssetUrl(config.hdt_module)
        : "";
      wasmStorePromise = (hdtUrl ? import(hdtUrl) : Promise.resolve(null)).then(function (hdt) {
        if (hdt && typeof hdt.loadHDT === "function") {
          return hdt.loadHDT(
            documentationAssetUrl(config.static_hdt || "_static/docindex.hdt")
          );
        }
        return import(moduleUrl);
      }).then(function (module) {
        if (module && typeof module.query === "function") return module;
        return Promise.resolve(module.init()).then(function () {
          return fetch(
            documentationAssetUrl(config.static_data || "_static/docindex.nt")
          )
            .then(function (response) {
              if (!response.ok) throw new Error("Static OxiRS data returned " + response.status);
              return response.text();
            })
            .then(function (data) {
              var store = new module.OxiRSStore();
              store.loadNTriples(data);
              return store;
            });
        });
      });
    }
    return wasmStorePromise;
  }

  function normalizeWasmValue(value) {
    var text = String(value);
    if (text.length >= 2 && text[0] === '"' && text[text.length - 1] === '"') {
      try {
        return JSON.parse(text);
      } catch (error) {
        return text.slice(1, -1);
      }
    }
    return text;
  }

  function wasmWorkerConfig(config) {
    return {
      wasmModule: documentationAssetUrl(
        config.wasm_module || "_static/oxirs_wasm.js"
      ),
      staticData: documentationAssetUrl(
        config.static_data || "_static/docindex.nt"
      ),
      hdtEnabled: Boolean(config.hdt_enabled),
      hdtModule: config.hdt_module
        ? documentationAssetUrl(config.hdt_module)
        : "",
      staticHdt: documentationAssetUrl(
        config.static_hdt || "_static/docindex.hdt"
      )
    };
  }

  function getWasmWorker(config) {
    if (wasmWorkerState) return wasmWorkerState.ready;

    var workerUrl = documentationAssetUrl(
      config.worker_url || "_static/docindex-wasm-worker.js"
    );
    var worker = new Worker(workerUrl, {type: "module"});
    var state = {
      worker: worker,
      nextRequestId: 0,
      ready: null
    };
    wasmWorkerState = state;
    state.ready = new Promise(function (resolve, reject) {
      function removeInitializationListeners() {
        worker.removeEventListener("message", onMessage);
        worker.removeEventListener("error", onError);
      }

      function fail(error) {
        removeInitializationListeners();
        worker.terminate();
        if (wasmWorkerState === state) wasmWorkerState = null;
        reject(error);
      }

      function onMessage(event) {
        if (event.data.type === "ready") {
          removeInitializationListeners();
          resolve(state);
        } else if (event.data.type === "init-error") {
          fail(new Error(event.data.message || "OxiRS WASM worker initialization failed."));
        }
      }

      function onError(event) {
        fail(new Error(event.message || "OxiRS WASM worker failed to initialize."));
      }

      worker.addEventListener("message", onMessage);
      worker.addEventListener("error", onError);
      try {
        worker.postMessage({type: "init", config: wasmWorkerConfig(config)});
      } catch (error) {
        fail(error);
      }
    });
    return state.ready;
  }

  function createWasmWorkerResultQueue(state, requestId) {
    var buffered = [];
    var waiters = [];
    var completed = false;
    var failure = null;

    function settleWaiters() {
      while (waiters.length) {
        if (buffered.length) {
          waiters.shift().resolve({value: buffered.shift(), done: false});
        } else if (failure) {
          waiters.shift().reject(failure);
        } else if (completed) {
          waiters.shift().resolve({done: true});
        } else {
          return;
        }
      }
    }

    function onMessage(event) {
      var message = event.data || {};
      if (message.requestId !== requestId) return;
      if (message.type === "result") buffered.push(message.result);
      else if (message.type === "done") completed = true;
      else if (message.type === "search-error") {
        failure = new Error(
          message.message || "OxiRS WASM worker search failed."
        );
        completed = true;
      }
      settleWaiters();
    }

    function onError(event) {
      failure = new Error(event.message || "OxiRS WASM worker failed.");
      completed = true;
      settleWaiters();
    }

    state.worker.addEventListener("message", onMessage);
    state.worker.addEventListener("error", onError);
    return {
      next: function () {
        if (buffered.length) {
          return Promise.resolve({value: buffered.shift(), done: false});
        }
        if (failure) return Promise.reject(failure);
        if (completed) return Promise.resolve({done: true});
        return new Promise(function (resolve, reject) {
          waiters.push({resolve: resolve, reject: reject});
        });
      },
      fail: function (error) {
        failure = error;
        completed = true;
        settleWaiters();
      },
      close: function () {
        state.worker.removeEventListener("message", onMessage);
        state.worker.removeEventListener("error", onError);
      }
    };
  }

  function buildOxirsWasmQuery(config, query, index) {
    var namespace = "http://westurner.github.io/sustainablefactory/docindex/#";
    var terms = query.trim().split(/\s+/).filter(Boolean).map(function (term) {
      var escaped = term.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
      return '(regex(?content, ' + JSON.stringify(escaped) + ', "i") || ' +
        'regex(?title, ' + JSON.stringify(escaped) + ', "i"))';
    });
    var sparql = "PREFIX docindex: <" + namespace + "> SELECT ?id ?title ?url ?type ?content WHERE { " +
      "?subject docindex:id ?id . ?subject docindex:title ?title . " +
      "?subject docindex:content ?content . " +
      "OPTIONAL { ?subject docindex:url ?url } OPTIONAL { ?subject docindex:type ?type } " +
      "FILTER (" + terms.join(" && ") + ") } LIMIT " +
      (config.limit || 20);
    return sparql;
  }

  async function* streamOxirsWasmWorker(config, query, index, signal) {
    var state = await getWasmWorker(config);
    var requestId = ++state.nextRequestId;
    var queue = createWasmWorkerResultQueue(state, requestId);
    var onAbort = function () {
      state.worker.postMessage({type: "cancel", requestId: requestId});
      queue.fail(new Error("Search aborted."));
    };

    if (signal) signal.addEventListener("abort", onAbort, {once: true});
    try {
      if (signal && signal.aborted) onAbort();
      else {
        state.worker.postMessage({
          type: "search",
          requestId: requestId,
          sparql: buildOxirsWasmQuery(config, query, index)
        });
      }
      while (true) {
        var result = await queue.next();
        if (result.done) return;
        yield normalizeWasmRow(result.value);
      }
    } finally {
      if (signal) signal.removeEventListener("abort", onAbort);
      queue.close();
    }
  }

  function normalizeWasmRow(row) {
    return Object.keys(row).reduce(function (result, key) {
      result[key] = normalizeWasmValue(row[key]);
      return result;
    }, {});
  }

  function searchOxirsWasm(config, query, index) {
    var sparql = buildOxirsWasmQuery(config, query, index);
    return getWasmStore(config).then(function (store) {
      return {results: {bindings: store.query(sparql).map(function (row) {
        return Object.keys(row).reduce(function (binding, key) {
          binding[key] = {value: normalizeWasmValue(row[key])};
          return binding;
        }, {});
      })}};
    });
  }

  function searchBackend(name, config, query, index, signal) {
    if (name === "oxirs-wasm") return searchOxirsWasm(config, query, index);
    if (name === "meilisearch") return searchMeilisearch(config, query, index, signal);
    if (name === "oxirs") return searchOxirs(config, query, index, signal);
    return Promise.reject(new Error("Unsupported docindex backend: " + name));
  }

  function documentationAssetUrl(resource) {
    var contentRoot = document.documentElement &&
      document.documentElement.dataset &&
      document.documentElement.dataset.content_root || "./";
    return new URL(resource, new URL(contentRoot, window.location.href)).href;
  }

  function parseStreamLine(line) {
    var result;
    try {
      result = JSON.parse(line);
    } catch (error) {
      throw new Error("DocIndex stream returned invalid NDJSON.");
    }
    if (result && typeof result === "object" && result.error) {
      throw new Error(String(result.error));
    }
    if (!result || typeof result !== "object" || Array.isArray(result)) {
      throw new Error("DocIndex stream returned a non-object result.");
    }
    return result.result && typeof result.result === "object" ? result.result : result;
  }

  async function* streamDocindexResults(config, query, index, signal) {
    var endpoint = new URL(config.stream_url, window.location.href);
    endpoint.searchParams.set("q", query);
    endpoint.searchParams.set("index", config.index || index || "all");
    endpoint.searchParams.set("limit", String(config.limit || 20));
    endpoint.searchParams.set("offset", String(config.offset || 0));
    var response = await fetch(endpoint.toString(), {
      headers: {Accept: "application/x-ndjson"},
      signal: signal
    });
    if (!response.ok) throw new Error("DocIndex stream returned " + response.status);

    if (!response.body || typeof response.body.getReader !== "function") {
      var payload = await response.json();
      var fallbackResults = extractResults(payload);
      for (var fallbackIndex = 0; fallbackIndex < fallbackResults.length; fallbackIndex += 1) {
        yield fallbackResults[fallbackIndex];
      }
      return;
    }

    var reader = response.body.getReader();
    var decoder = new TextDecoder("utf-8");
    var buffered = "";
    var finished = false;
    try {
      while (!finished) {
        var chunk = await reader.read();
        buffered += decoder.decode(chunk.value || new Uint8Array(), {
          stream: !chunk.done
        });
        var lines = buffered.split(/\r?\n/);
        buffered = lines.pop();
        for (var lineIndex = 0; lineIndex < lines.length; lineIndex += 1) {
          if (lines[lineIndex].trim()) yield parseStreamLine(lines[lineIndex]);
        }
        finished = chunk.done;
      }
      if (buffered.trim()) yield parseStreamLine(buffered);
    } finally {
      reader.releaseLock();
    }
  }

  async function* backendResultStream(name, config, query, index, signal) {
    if (name === "docindex-stream") {
      yield* streamDocindexResults(config, query, index, signal);
      return;
    }
    if (name === "oxirs-wasm" && typeof Worker === "function") {
      yield* streamOxirsWasmWorker(config, query, index, signal);
      return;
    }
    var payload = await searchBackend(name, config, query, index, signal);
    var results = extractResults(payload);
    for (var resultIndex = 0; resultIndex < results.length; resultIndex += 1) {
      yield results[resultIndex];
    }
  }

  function configuredBackends(docindex) {
    if (docindex.stream_url) return ["docindex-stream"];
    var backends = [];
    if (docindex.oxirs && docindex.oxirs.enabled) {
      backends.push("oxirs-wasm");
      if (docindex.oxirs.query_url || docindex.oxirs.url) backends.push("oxirs");
    }
    if (docindex.meilisearch && docindex.meilisearch.enabled && docindex.meilisearch.url) {
      backends.push("meilisearch");
    }
    return backends;
  }

  function backendLabel(name) {
    if (name === "docindex-stream") return "stream";
    if (name === "oxirs-wasm") return "OxiRS WASM";
    if (name === "oxirs") return "OxiRS URL";
    if (name === "meilisearch") return "Meilisearch";
    return name;
  }

  function makeResultRecord(result, backend, index, usedNames) {
    result = result && typeof result === "object" ? result : {title: String(result)};
    var identity = result.name || result.id || result.url || result.source_uri ||
      result.filename || result.title;
    var name = String(identity || "result-" + (index + 1)).slice(0, 120);
    if (typeof name.normalize === "function") name = name.normalize("NFKD");
    name = name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");
    if (!name) name = "result-" + (index + 1);
    var baseName = name;
    var suffix = 2;
    while (usedNames[name]) {
      name = baseName + "-" + suffix;
      suffix += 1;
    }
    usedNames[name] = true;

    var type = result.type || result.resource_type || result["@type"];
    if (type && typeof type === "object" && type.value) type = type.value;
    if (Array.isArray(type)) type = type.join(", ");
    type = type == null || !String(type).trim() ? "Unknown" : String(type).trim();
    if (type.indexOf("#") !== -1 || type.indexOf("/") !== -1) {
      type = type.substring(Math.max(type.lastIndexOf("#"), type.lastIndexOf("/")) + 1);
    }

    var snippet = result.content_snippet || result.content || result.summary || "";
    snippet = String(snippet);
    if (snippet.length > 360) snippet = snippet.slice(0, 357) + "...";

    return {
      name: name,
      title: String(result.title || result.filename || result.id || "Result " + (index + 1)),
      type: type,
      backend: backendLabel(backend),
      snippet: snippet,
      url: result.url || result.source_uri || ""
    };
  }

  function makeSidebarIndex() {
    var sidebar = document.querySelector("#sidebar-wrapper .sidebar");
    if (!sidebar) return null;

    var existing = byId("docindex-search-sidebar-index");
    if (existing) {
      return {
        count: byId("docindex-search-sidebar-count"),
        list: byId("docindex-search-sidebar-list")
      };
    }

    var section = document.createElement("section");
    section.id = "docindex-search-sidebar-index";
    section.className = "docindex-search-sidebar-index";
    var heading = document.createElement("h3");
    heading.textContent = "Search Result Index (";
    var count = document.createElement("span");
    count.id = "docindex-search-sidebar-count";
    count.textContent = "0";
    heading.appendChild(count);
    var suffix = document.createElement("span");
    suffix.textContent = " results)";
    heading.appendChild(suffix);

    var nav = document.createElement("nav");
    nav.setAttribute("aria-label", "Search result index");
    var list = document.createElement("ol");
    list.id = "docindex-search-sidebar-list";
    nav.appendChild(list);
    section.appendChild(heading);
    section.appendChild(nav);
    sidebar.appendChild(section);
    return {count: count, list: list};
  }

  function updateIndexes(indexes, records) {
    indexes.forEach(function (index) {
      if (!index || !index.list) return;
      index.list.replaceChildren();
      records.forEach(function (record) {
        var item = document.createElement("li");
        var link = document.createElement("a");
        link.href = "#result-" + record.name;
        link.textContent = record.title;
        item.appendChild(link);
        index.list.appendChild(item);
      });
      if (index.count) index.count.textContent = String(records.length);
    });
  }

  function createSearchIndexes() {
    var main = {
      count: byId("docindex-search-result-count"),
      list: byId("docindex-search-result-index")
    };
    var sidebar = makeSidebarIndex();
    return [main, sidebar].filter(Boolean);
  }

  function updateProgress(ui, searching, resultCount) {
    if (ui.progress) ui.progress.hidden = !searching;
    if (ui.progressCount) {
      ui.progressCount.textContent = resultCount + " results so far";
    }
  }

  function safeResultHref(record) {
    if (!record.url) return "#result-" + record.name;
    try {
      var url = new URL(record.url, window.location.href);
      if (["http:", "https:", "file:"].indexOf(url.protocol) !== -1) {
        return record.url;
      }
    } catch (error) {
      return "#result-" + record.name;
    }
    return "#result-" + record.name;
  }

  function renderSearchResults(output, records, state, failures, completed, ui) {
    var visibleRecords = records.slice();
    if (state.key) {
      visibleRecords.sort(function (left, right) {
        var comparison = left[state.key].localeCompare(right[state.key], undefined, {
          sensitivity: "base"
        });
        return comparison * state.direction;
      });
    }

    output.replaceChildren();
    output.setAttribute("aria-busy", String(!completed));
    if (visibleRecords.length) {
      var wrapper = document.createElement("div");
      wrapper.className = "docindex-search-results-scroll";
      var table = document.createElement("table");
      table.className = "docindex-search-results-table";
      var caption = document.createElement("caption");
      caption.textContent = "DocIndex search results";
      table.appendChild(caption);

      var columns = [
        {key: "title", label: "Resource"},
        {key: "type", label: "Type"},
        {key: "backend", label: "Source"},
        {key: "snippet", label: "Snippet"}
      ];
      var head = document.createElement("thead");
      var headerRow = document.createElement("tr");
      columns.forEach(function (column) {
        var header = document.createElement("th");
        header.setAttribute("scope", "col");
        header.setAttribute(
          "aria-sort",
          state.key === column.key
            ? (state.direction === 1 ? "ascending" : "descending")
            : "none"
        );
        var button = document.createElement("button");
        button.type = "button";
        button.className = "docindex-search-sort-button";
        button.textContent = column.label;
        button.addEventListener("click", function () {
          if (state.key === column.key) state.direction *= -1;
          else {
            state.key = column.key;
            state.direction = 1;
          }
          renderSearchResults(output, records, state, failures, completed, ui);
        });
        header.appendChild(button);
        headerRow.appendChild(header);
      });
      head.appendChild(headerRow);
      table.appendChild(head);

      var body = document.createElement("tbody");
      visibleRecords.forEach(function (record) {
        var row = document.createElement("tr");
        row.id = "result-" + record.name;

        var resource = document.createElement("td");
        var link = document.createElement("a");
        link.href = safeResultHref(record);
        link.textContent = record.title;
        resource.appendChild(link);
        row.appendChild(resource);

        ["type", "backend", "snippet"].forEach(function (key) {
          var cell = document.createElement("td");
          cell.textContent = record[key];
          row.appendChild(cell);
        });
        body.appendChild(row);
      });
      table.appendChild(body);
      wrapper.appendChild(table);
      output.appendChild(wrapper);
    }

    failures.forEach(function (failure) {
      addText(output, failure, "docindex-search-error");
    });
    if (completed && !visibleRecords.length && !failures.length) {
      addText(output, "No results.");
    }
    updateIndexes(ui.indexes, visibleRecords);
  }

  var activeSearchId = 0;
  var activeSearchController = null;

  function executeSearch(query, output, ui) {
    var searchId = ++activeSearchId;
    if (activeSearchController) activeSearchController.abort();
    activeSearchController = typeof AbortController === "function"
      ? new AbortController()
      : null;
    var sortState = {key: "", direction: 1};
    var usedNames = Object.create(null);
    var records = [];
    var failures = [];
    var groups = [];
    var config = window.DOCINDEX_SEARCH_CONFIG || {};
    var docindex = config.docindex || {};
    output.replaceChildren();
    output.setAttribute("aria-busy", "false");
    updateProgress(ui, false, 0);
    updateIndexes(ui.indexes, []);
    if (!query) {
      activeSearchController = null;
      return Promise.resolve({query: "", groups: []});
    }
    if (!docindex.enabled) {
      activeSearchController = null;
      addText(output, "DocIndex search is disabled.");
      return Promise.resolve({query: query, disabled: true, groups: []});
    }

    var backends = configuredBackends(docindex);
    if (!backends.length) {
      activeSearchController = null;
      addText(output, "No DocIndex backend is configured.");
      return Promise.resolve({query: query, unconfigured: true, groups: []});
    }

    updateProgress(ui, true, 0);
    output.setAttribute("aria-busy", "true");
    var pending = backends.map(function (name, backendIndex) {
      var backendConfig = name === "docindex-stream" ? docindex :
        (name === "oxirs-wasm" ? docindex.oxirs : docindex[name]);
      var group = {name: name, results: [], pending: true};
      groups[backendIndex] = group;
      var signal = activeSearchController ? activeSearchController.signal : undefined;
      return (async function () {
        var iterator = backendResultStream(
          name,
          backendConfig,
          query,
          docindex.index,
          signal
        )[Symbol.asyncIterator]();
        while (true) {
          var step;
          try {
            step = await iterator.next();
          } catch (error) {
            group.pending = false;
            group.error = error && error.message ? error.message : String(error);
            failures.push(
              "DocIndex " + backendLabel(name) + " search failed: " + group.error
            );
            if (searchId === activeSearchId) {
              renderSearchResults(output, records, sortState, failures, false, ui);
              updateProgress(ui, true, records.length);
            }
            return group;
          }
          if (step.done) {
            group.pending = false;
            return group;
          }
          group.results.push(step.value);
          records.push(makeResultRecord(step.value, name, records.length, usedNames));
          if (searchId === activeSearchId) {
            renderSearchResults(output, records, sortState, failures, false, ui);
            updateProgress(ui, true, records.length);
          }
        }
      })();
    });

    return Promise.all(pending).then(function () {
      if (searchId !== activeSearchId) {
        return {query: query, groups: groups, stale: true};
      }
      renderSearchResults(output, records, sortState, failures, true, ui);
      updateProgress(ui, false, records.length);
      activeSearchController = null;
      var result = {query: query, groups: groups};
      if (failures.length) result.error = failures[0];
      return result;
    });
  }

  function runSearch(event) {
    event.preventDefault();
    var form = event.currentTarget;
    var query = form.elements.docindex_q.value.trim();
    var output = byId("docindex-search-results");
    return executeSearch(query, output, form.docindexSearchUi);
  }

  function registerWebMcpTools(input, output, ui) {
    if (!document.modelContext || typeof document.modelContext.registerTool !== "function") {
      return;
    }
    document.modelContext.registerTool({
      name: "docindex.search",
      title: "Search DocIndex",
      description: "Search configured DocIndex OxiRS WASM, OxiRS URL, and Meilisearch backends.",
      inputSchema: {
        type: "object",
        properties: {
          query: {type: "string", minLength: 1}
        },
        required: ["query"]
      },
      annotations: {readOnlyHint: true, untrustedContentHint: true},
      execute: function (params) {
        if (!params || typeof params.query !== "string" || !params.query.trim()) {
          return Promise.reject(new TypeError("query must be a non-empty string"));
        }
        var query = params.query.trim();
        if (input) input.value = query;
        return executeSearch(query, output, ui);
      }
    });
  }

  function initialize() {
    var form = byId("docindex-search-form");
    if (!form) return;
    form.addEventListener("submit", runSearch);

    var query = new URLSearchParams(window.location.search).get("docindex_q") || "";
    var input = byId("docindex-search-query");
    var output = byId("docindex-search-results");
    var ui = {
      indexes: createSearchIndexes(),
      progress: byId("docindex-search-progress"),
      progressCount: byId("docindex-search-progress-count")
    };
    form.docindexSearchUi = ui;
    input.value = query;
    registerWebMcpTools(input, output, ui);
    if (query) {
      var submitInitialSearch = function () {
        form.dispatchEvent(new Event("submit", {cancelable: true}));
      };
      var scheduleInitialSearch = function () {
        window.setTimeout(submitInitialSearch, 0);
      };
      if (document.readyState === "complete") {
        scheduleInitialSearch();
      } else {
        window.addEventListener("load", scheduleInitialSearch, {once: true});
      }
    }
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", initialize);
  } else {
    initialize();
  }
}());
