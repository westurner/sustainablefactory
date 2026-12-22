---
title: "Unified Multi-Physics Simulation Platform Architecture: DRY Integration of Lean 4 Signals, Rust/PyO3/WASM, signals-tvtuner, signals-simultr, and particlewavefluid"
description: "An arXiv-ready MyST Markdown systems architecture paper establishing a DRY, Apache-2.0 single-source-of-truth simulation platform spanning Lean 4 (Signals), Rust/PyO3 (signals-numerical-adapter), signals-tvtuner (tauri-web + wgpu + oxideav), signals-simultr (tauri-web + wgpu + wasm32), sustainablefactory/ Python (SymPy/mpmath/ngspice), and particlewavefluid (React 19 + Vite 7 + Three.js, 19 simulators & JSON Schemas)."
---

(grassmannian-signals-simultr-unified-platform-paper)=
# Unified Multi-Physics Simulation Platform Architecture: DRY Integration of Lean 4 `Signals`, Rust/PyO3/WASM, `signals-tvtuner`, `signals-simultr`, and `particlewavefluid`

- **Authors:** Wes Turner
- **Subjects:**
  - Software Engineering (`cs.SE`); Hardware Architecture (`cs.AR`); Mathematical Software (`cs.MS`); Computational Physics (`physics.comp-ph`); Optics (`physics.optics`)
- **Companion Plan & Specs:**
  - [Written Plan: `signals-simultr` (`tauri-web` + `wgpu` + `wasm32`) & `particlewavefluid` Integration](signals-simultr-plan.md)
  - [Build/Buy Specification: Hybrid Grassmannian Multi-Physics Circuit Simulator](grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md)
  - [Written Plan: `signals-tvtuner` (`tauri-web` + `wgpu` + `oxideav`)](signals-tvtuner-plan.md)

---

## Abstract

Our workspace has accumulated **six distinct simulation and verification layers** spanning formal Lean 4 proofs (`Signals`), compiled Rust/PyO3 kernels (`signals-numerical-adapter`, `Apache-2.0`), an interactive RF/SDR/ATSC application (`signals-tvtuner`, `tauri-web` + `wgpu` + `oxideav`), a Python symbolic/validation layer (`sustainablefactory/` + `ngspice-42`), and a **19-simulator browser visualization app (`particlewavefluid`, React 19 + Vite 7 + Three.js)**. Without a unifying boundary, physics formulas drift between hand-written JavaScript models in `particlewavefluid` and machine-checked Lean 4 / Rust implementations in `Signals`.

Here we formalize a **DRY, zero-rewrite integration architecture centered on `signals-simultr` (`Apache-2.0`)**:
1. **Keep `particlewavefluid` on React 19 + Vite 7 + Three.js** consuming `signals-simultr` compiled to **`wasm32-unknown-unknown`** directly alongside legacy JS models via its existing JSON-Schema registry and `model-comparison.js`.
2. **Copy only the generic `tauri-web` (`axum` + `tokio`) + `wgpu = "24"` shell from `signals-tvtuner` into `signals-simultr`**, keeping SDR/RF/media dependencies (`nusb`, `oxideav`, `rusqlite`) isolated in `signals-tvtuner`.
3. **Preserve `Signals` (Lean 4) and `signals-numerical-adapter` (Rust) as the sole source of mathematical truth**, serving Python (`PyO3`/`maturin`), native GPU (`wgpu`), and browser (`wasm32`) from one compiled codebase.

---

## 1. Unified Six-Component Architecture (Single Source of Truth)

```{mermaid}
flowchart TB
    LEAN["0. Signals (Lean 4, v4.36.0)\nExact Theorems, Blueprints, & Pending Gates"]
    RUST["3. signals/numerical_adapter/src/ (Apache-2.0 Rust Core)\ngrassmannian_circuit_sim, welding_3d, fusion_reactor_3d,\nwakefield_reactor, time_crystals, superradiance,\ncarbon_qc_tc, bio/repressilator_plabic_vrc, tequila_simulator"]

    PYO3["2. signals/numerical_adapter/ (PyO3 Wheel)\nmaturin develop --release (incl. RustFastCircuit)"]
    PY["1. sustainablefactory/ (Python)\nSymPy + 45-digit mpmath + ngspice-42 -b + pytest"]

    TV["4. signals-tvtuner (Apache-2.0)\nATSC 1.0/3.0 + DAB/DVB-T/WX + nusb + oxideav\nDonates: server.rs, tauri_cmds.rs, wgpu_pipeline.rs"]
    SIM["5. signals-simultr (Implemented, Apache-2.0)\n• Native: tauri-web (axum/tokio) + wgpu + ngspice\n• Features: sqlite, hdf5, vortex, arrow, storage, media (oxideav)\n• Browser: wasm32 (wasm-bindgen 0.2.130, 707K .wasm)"]
    ASTRO["6. signals-astrolaber (Implemented, Apache-2.0)\n• Hubble/JWST/NGR FITS + Colorification + Cosmic Rays\n• Wormhole Study + wgpu 3D Orbits (Turner 3/6–17b)\n• Optional cubecl (0.11.4, wgpu/vulkan/cpu)"]
    PWF["7. particlewavefluid (React 19 + Vite 7 + Three.js)\n19 Simulators (c7e6915) + 51-Key subwaysim2 JSON Schema\nnpm test 388/389 + Vite build + Playwright E2E"]

    LEAN -. verifies .-> RUST
    RUST --> PYO3 --> PY
    RUST --> TV
    RUST --> SIM
    SIM --> ASTRO
    TV -. "copy generic shell\n(no nusb/oxideav)" .-> SIM
    SIM -->|"wasm32 (.wasm)\nside-by-side JS vs Rust"| PWF
```

---

## 2. Fact Check & Framework Decision: `particlewavefluid` vs. Tauri / TanStack Start / Next.js

Inspecting `src/particlewavefluid/src/subwaysim2/package.json` directly establishes the actual frontend stack:

| Aspect | Actual `src/particlewavefluid/src/subwaysim2` | `kvnxiao/tauri-tanstack-start-react-template` (`MIT`) | `kvnxiao/tauri-nextjs-template` (SSG) | Recommended Path |
| :--- | :--- | :--- | :--- | :--- |
| **Framework** | **React `^19.1.1` + Vite `^7.1.3`** | TanStack Start + React + Vite + Tauri 2.0 | Next.js SSG + Tauri 2.0 | **Keep React 19 + Vite 7** |
| **3D Renderer** | **`three@0.182.0` + `@react-three/fiber@^9.3.0`** | Bring your own | Bring your own | **Keep R3F / Three.js** |
| **Schema Pipeline** | `simulators.defaults.json` (`19` sims), `subwaysim2.defaults.json` (`51` keys), `export-*.js`, `parameter-schema-description.js`, `parameterDescriptions.jsx` | None built-in | None built-in | **Reuse verbatim** |
| **Native Desktop?** | Browser SPA (Vite `dist/`) | Yes (WebView via Tauri 2.0) | Yes (WebView via Tauri 2.0) | **Optional** via `signals-simultr`'s `tauri-desktop` feature |
| **Signals Physics Access** | Legacy hand-coded JS models | Requires WASM or IPC anyway | Requires WASM or IPC anyway | **Compile `signals-simultr` to `wasm32`** |

**Conclusion:** **Do NOT rewrite `particlewavefluid` into Next.js/OpenNext or TanStack Start.** Compiling `signals-simultr`'s pure-Rust core to `wasm32-unknown-unknown` drops verified `Signals` kernels directly into the existing Vite 7 + React 19 app while keeping `model-comparison.js` honest with side-by-side legacy-JS vs. Lean-verified-Rust deltas.

---

## 3. Mapping All 19 `particlewavefluid` Simulators & Schema Assets

From `src/particlewavefluid/src/subwaysim2/docs/schemas/simulators.defaults.json` (`19` entries) and `subwaysim2.defaults.json` (`51` parameters):

| Cluster | `particlewavefluid` Simulator Keys | Authoritative `signals-numerical-adapter` Rust Target |
| :--- | :--- | :--- |
| **A. Circuit / Quantum / Soliton** | `quantumcircuitsim`, `oamsolitonsim`, `quantumfluidsim` | `tequila_simulator.rs` (`RustFastCircuit`), `lhat.rs`, `grassmannian_circuit_sim.rs`, `carbon_qc_tc.rs` |
| **B. 3D Thermo-Magnetic / Plasma / Fluid** | `subwaysim2` (`51` params), `frcfusionsim`, `thermalloopsim`, `railheatsim`, `railtiesim`, `halbachlinearmotor`, `ftlelabsim`, `spacetieaccelerator` | `welding_3d.rs` (`CoupledThermoMagneticReactorSim`), `fusion_reactor_3d.rs` (`FusionReactorSim3D`), `wakefield_reactor.rs` (`WakefieldReactorSim3D`), `navier_stokes.rs`, `magnetics_and_metals.rs` |
| **D. Wave / Optics / Gravity / Twistors** | `waveinterferencesim`, `longitudinallasersim`, `phasesignalsim`, `sqgblackholesim`, `ddfblackholesim`, `amplitudegravitysim`, `twistorspinortrainer`, `simpleattractorsim` | `time_crystals.rs`, `superradiance.rs`, `polariton_spp.rs`, `cannon_mask_cad.rs`, `quantum_trajectories.rs`, `quantum_gravity.rs` |

---

## 4. Schema-Driven UI & Epistemic Boundaries

1. **Preserve the Existing Schema Contract (`ad3b684..8dd36ac`):** Rather than duplicating UI parameter metadata in Rust strings, `signals-simultr` consumes `simulators.parameters.schema.json` and `subwaysim2.parameters.schema.json` directly, matching `parameter-schema-description.js` and `parameterDescriptions.jsx`.
2. **Epistemic Boundary:** Wrapping a `particlewavefluid` JS model in WASM-backed `Signals` equations enforces algebraic/numerical consistency with Lean 4 proofs and `ngspice-42` checks; physical laboratory calibration (e.g., `LHAT-v5` crosstalk, `FRC` confinement time, `D-Vitrimer` `T_v`) remains isolated in `Signals.Pending`.
3. **Browser Glue, Storage, & Media (`signals-simultr`):** `scripts/install_wasm_tools.sh` (idempotent; wired into `Dockerfile.e2e`, `.devcontainer/devcontainer.json`, and `.github/workflows/rust.yml`) installs `wasm-bindgen-cli 0.2.130` (matched to `Cargo.lock`) and `wasm-pack 0.14.0`. `wasm-bindgen --target web` emits a **`707K`** `signals_simultr_bg.wasm` bundle with exact IEEE-754 parity against `signalsSimultrWasmAdapter.js`. Optional crate features add `sqlite` (`rusqlite 0.32`), `hdf5` (`hdf5-pure 0.46.1`), `vortex` (`0.86.1` async writer), `arrow` (`59.3.3`), `storage`, and `media` (`oxideav 0.0.7` PPM/WAV/Y4M).
4. **Astronomy, Colorification, Wormhole, Cosmic-Ray, & 3D Orbital App (`signals-astrolaber`):** Built directly on `signals-simultr` and `Signals.MultiArrayImaging`, `src/signals-astrolaber/` provides **HST `ACS/WFC`**, **HST `WFC3/UVIS`**, **JWST `NIRCam`**, **JWST `MIRI`**, and **NGR `WFI`** processing (single-plane and `NAXIS3 >= 3` FITS cubes), Lupton/asinh colorification and radial audio sonification, parameterized `NGC 4151` cosmic-ray $\mathrm{d}E/\mathrm{d}x$ studies, Morris–Thorne/DDF throat geometry analogs, `amplitudegravitysim` re-implemented in Rust (`16` models incl. `signals-ddf` and all `11` Turner models `turner-3-6`–`turner-17b`) with wired `wgpu` compute dispatch + staging-buffer readback (`dispatch_gpu()` / `step_batch_cpu()`), and optional `cubecl` (`0.11.4`, `--features cubecl-wgpu` compiles cleanly; `--features cubecl-cpu` hits an upstream `pliron-llvm 0.19.0` vs. `llvm-sys 231.0.6` import mismatch in this container).

---

## 5. Reproducible Verification Commands

```bash
# 1. signals-simultr tests across all 6 optional features (sqlite, media, arrow, hdf5, vortex, server)
cargo test --manifest-path src/signals-simultr/Cargo.toml \
  --features "server sqlite media arrow hdf5 vortex"

# 2. signals-astrolaber tests + CubeCL wgpu feature check
cargo test --manifest-path src/signals-astrolaber/Cargo.toml
cargo check --manifest-path src/signals-astrolaber/Cargo.toml --features cubecl-wgpu

# 3. Install wasm-bindgen-cli / wasm-pack (idempotent) and build WebAssembly + JS glue (707K .wasm)
bash scripts/install_wasm_tools.sh
cargo build --manifest-path src/signals-simultr/Cargo.toml \
  --target wasm32-unknown-unknown --no-default-features --features wasm
wasm-bindgen --target web --out-dir .tmp/signals-simultr-pkg \
  src/signals-simultr/target/wasm32-unknown-unknown/debug/signals_simultr.wasm

# 4. Run headless tauri-web servers (simultr :8787, astrolaber :8788)
cargo run --manifest-path src/signals-simultr/Cargo.toml
cargo run --manifest-path src/signals-astrolaber/Cargo.toml

# 5. particlewavefluid schema sync, tests (388/389; 1 pre-existing camera preset test), & Vite build
cd src/particlewavefluid/src/subwaysim2 && \
  npm run schema:simulators && npm run schema:subwaysim2 && npm test && npm run build

# 6. Playwright Chromium E2E (Sphinx docs + live signals-simultr + live particlewavefluid)
cd e2e && PW_EXECUTABLE_PATH=/home/appuser/.cache/ms-playwright/chromium-1260/chrome-linux64/chrome \
  SIMULTR_URL=http://127.0.0.1:18787 PW_PORT=8009 \
  ./node_modules/.bin/playwright test tests/signals-simultr-platform.spec.ts
cd e2e && PW_EXECUTABLE_PATH=/home/appuser/.cache/ms-playwright/chromium-1260/chrome-linux64/chrome \
  PWF_URL=http://127.0.0.1:4173 PW_PORT=8011 \
  ./node_modules/.bin/playwright test tests/particlewavefluid-app.spec.ts

# 7. Python SymPy + Rust/PyO3 + live ngspice-42 parity suite (17 tests)
/home/appuser/.venv/bin/pytest -v tests/test_grassmannian_circuit_sim_sympy_pyo3.py

# 8. Lean 4 contract & Markdown math/table hygiene
cd src/signals && lake build Signals.GrassmannianCircuitSim Signals
python3 tools/fix_markdown_table_math_pipes.py \
  --file docs/grassmannian-signals-simultr-unified-platform-paper.md \
  --report .tmp/signals-simultr-paper-pipes.json
python3 tools/fix_markdown_display_math_spacing.py \
  --file docs/grassmannian-signals-simultr-unified-platform-paper.md \
  --report .tmp/signals-simultr-paper-spacing.json
git diff --check
```

### 5.1 Commands to Run Each Cargo Binary (`bin`)

All binaries live under the four Apache-2.0 Rust crates in `src/`:

```bash
# --- signals-numerical-adapter (5 binaries) ---
# 1. Default self-check binary (optional SIGNALS_PDEBENCH_SOD6=<path> with --features hdf5)
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml --bin signals-numerical-adapter

# 2. KiCad / GDSII / .kicad_vol / CBOM nanolithography mask generator
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml --bin cannon-mask-cad -- --help
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml --bin cannon-mask-cad -- \
  --out-dir .tmp/cad_out --forward-pitch --export-riscv-all --export-semi-dirac-all

# 3. Cylinder-wake FTLE analyzer (requires --features cylinder)
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --features cylinder --bin cylinder-ftle -- \
  --input <cylinder.bin> --output .tmp/cylinder_ftle.json [--start-frame 0] [--frame-count 10]

# 4. JHTDB cutout FTLE analyzer (requires --features jhtdb)
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --features jhtdb --bin jhtdb-ftle -- \
  --input <cutout.h5> --output .tmp/jhtdb_ftle.json [--substeps 2] [--spatial-stride 1]

# 5. JHTDB HDF5 -> Vortex exporter (requires --features "jhtdb vortex")
cargo run --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --features "jhtdb vortex" --bin jhtdb-vortex-export -- \
  --input <cutout.h5> --output .tmp/jhtdb.vortex --manifest .tmp/jhtdb_manifest.json

# --- signals-tvtuner (1 binary) ---
cargo run --manifest-path src/signals-tvtuner/Cargo.toml -- --help
cargo run --manifest-path src/signals-tvtuner/Cargo.toml -- --addr 127.0.0.1:3888 --log-level info

# --- signals-simultr (1 binary) ---
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --help
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --addr 127.0.0.1:8787

# --- signals-astrolaber (1 binary) ---
cargo run --manifest-path src/signals-astrolaber/Cargo.toml -- --help
cargo run --manifest-path src/signals-astrolaber/Cargo.toml -- --addr 127.0.0.1:8788
```

---

## 6. Glossary of Acronyms

```{glossary}
DRY
   Don't Repeat Yourself — single-source-of-truth physics in Lean 4 and Rust reused across Python, native `wgpu`, and `wasm32`.

FDTD
   Finite-Difference Time-Domain electromagnetic wave solver (`time_crystals.rs`).

IPC
   Inter-Process Communication (shared JSON-RPC command schema between `tauri-web` HTTP/WS and Tauri desktop).

R3F
   React Three Fiber (`@react-three/fiber@^9.3.0`), the existing 3D renderer in `particlewavefluid`.

SSG
   Static Site Generation (used by `tauri-nextjs-template`).

WASM
   WebAssembly (`wasm32-unknown-unknown` build target for browser execution inside `particlewavefluid`).
```

### Metadata

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Unified Multi-Physics Simulation Platform Architecture: DRY Integration of Lean 4 Signals, Rust/PyO3/WASM, signals-tvtuner, signals-simultr, and particlewavefluid",
  "author": { "@type": "Person", "name": "Wes Turner" },
  "dateModified": "2026-12-22"
}
```
