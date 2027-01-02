import * as bindings from "./oxirs_wasm_bg.js";

const wasmUrl = new URL("./oxirs_wasm_bg.wasm", import.meta.url);
const response = await fetch(wasmUrl);
if (!response.ok) {
    throw new Error("OxiRS WASM asset returned " + response.status);
}
const result = await WebAssembly.instantiate(await response.arrayBuffer(), {
    "./oxirs_wasm_bg.js": bindings
});
bindings.__wbg_set_wasm(result.instance.exports);
result.instance.exports.__wbindgen_start();

export {
    OxiRSStore, QueryResult, Triple, WasmSparqlStore, init, log, version
} from "./oxirs_wasm_bg.js";
