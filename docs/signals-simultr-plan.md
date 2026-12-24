---
title: "Written Plan: signals-simultr (tauri-web + wgpu + wasm32) Unified Multi-Physics Simulator & particlewavefluid Integration"
description: "Phased DRY engineering plan for the Apache-2.0 signals-simultr Rust crate (copied from signals-tvtuner's tauri-web + wgpu + axum shell), compiling signals-numerical-adapter to wasm32-unknown-unknown for direct side-by-side integration with particlewavefluid (React 19 + Vite 7 + Three.js, 19 simulators + 51-key subwaysim2 JSON Schema)."
---

(signals-simultr-plan)=
# Written Plan: `signals-simultr` (`tauri-web` + `wgpu` + `wasm32`) Unified Multi-Physics Simulator & `particlewavefluid` Integration

- **Author:** Wes Turner
- **Owning Paper:** [Unified `Signals`–`simultr`–`tvtuner`–`particlewavefluid` Platform Architecture](grassmannian-signals-simultr-unified-platform-paper.md)
- **Predecessor Template Plan:** [`signals-tvtuner` (`tauri-web` + `wgpu` + `oxideav`) Plan](signals-tvtuner-plan.md)
- **Circuit Simulator Spec:** [Build/Buy Specification & Architecture for a Hybrid Grassmannian Multi-Physics Circuit Simulator](grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md)

---

## 1. Objectives & Core DRY Decision

Create **`src/signals-simultr/` (`Apache-2.0`)** as the single interactive shell over **`src/signals/numerical_adapter/`** by **copying the `tauri-web` (`axum` + `tokio`) + `wgpu = "24"` + optional `tauri-desktop` (`tauri = "2"`) scaffolding from `src/signals-tvtuner/`**—while **keeping `src/particlewavefluid/src/subwaysim2/` as React 19 + Vite 7 + Three.js** (NOT rewriting it into Next.js/OpenNext or mandating a Tauri+TanStack Start migration).

**Answer to "Do we need Tauri + TanStack Start (`kvnxiao/tauri-tanstack-start-react-template`, `MIT`)?"**
- **No for web/browser delivery:** `src/particlewavefluid/src/subwaysim2/package.json` is already **React 19.1.1 + Vite 7.1.3 + Three.js 0.182.0 + `@react-three/fiber` 9.3.0** (not Next.js/OpenNext). Compiling `signals-simultr`'s core bindings to **`wasm32-unknown-unknown` via `wasm-bindgen`** lets `particlewavefluid` call Lean-verified Rust physics **directly alongside its existing JS models** via `src/lib/model-comparison.js` with zero framework rewrite.
- **Optional for native desktop only:** If a native WebView desktop installer is later desired, `signals-simultr`'s optional `tauri-desktop` feature (`tauri = "2"`) can embed the Vite-built `particlewavefluid` `dist/` bundle directly—or adopt `MIT`-licensed `kvnxiao/tauri-tanstack-start-react-template` only if starting a new SSR/desktop frontend from scratch.

---

## 2. Six-Component Integration Scope & Reuse Boundaries

| Component | Path | Exact Role (DRY — Single Source of Truth) |
| :--- | :--- | :--- |
| **1. `sustainablefactory/` Python** | `sustainablefactory/*.py`, `tests/test_*.py` | SymPy exact proofs, 45-digit `mpmath` checks, `ngspice -b` co-sim oracle, parametrized `pytest` parity |
| **2. `signals/numerical_adapter/` Python** | `maturin develop --release --features extension-module` | PyO3 wheel (`signals_numerical_adapter`) exposing Rust kernels + `RustFastCircuit` to Python/Jupyter |
| **3. `signals/numerical_adapter/src/` Rust** | `src/signals/numerical_adapter/src/` | **Authoritative physics/MNA/3D/quantum kernel** (`grassmannian_circuit_sim.rs`, `welding_3d.rs`, `fusion_reactor_3d.rs`, `wakefield_reactor.rs`, `time_crystals.rs`, `superradiance.rs`, `carbon_qc_tc.rs`, `bio/repressilator_plabic_vrc.rs`, `tequila_simulator.rs`, `lhat.rs`, `dft_plabic_vrc.rs`, `polariton_spp.rs`, **`stratton_chu_fdtd.rs`**, **`turner_model_19.rs`**) |
| **4. `signals-tvtuner`** | `src/signals-tvtuner/` | Remains focused on RF/SDR/ATSC/DAB/DVB-T/WX + `oxideav` media; **donates** `server.rs`, `tauri_cmds.rs`, `wgpu_pipeline.rs`, and `grassmann_tuner.wgsl` scaffolding |
| **5. `signals-simultr`** | `src/signals-simultr/` (implemented) | **Unified thin shell:** `axum`/`tokio` `tauri-web` API + `wgpu` compute + optional `tauri-desktop` + `wasm32` `wasm-bindgen` (`0.2.130`) + optional features: `sqlite` (`rusqlite 0.32`), `hdf5` (`hdf5-pure 0.46.1`), `vortex` (`0.86.1`), `arrow` (`59.3.3`), `storage`, and `media` (`oxideav 0.0.7`) |
| **6. `signals-astrolaber`** | `src/signals-astrolaber/` (implemented) | **Astronomy & orbital app built on `signals-simultr`:** Hubble/JWST/NGR multispectral FITS processing, astrophotography colorification, cosmic-ray telemetry (`NGC 4151`), Morris–Thorne/DDF wormhole study, `amplitudegravitysim` in Rust + `wgpu` 3D (all 11 Turner models + `signals-ddf`), and optional `cubecl` (`0.11.4`) kernels |
| **7. `particlewavefluid`** | `src/particlewavefluid/src/subwaysim2/` (`c7e6915`) | Keeps **React 19 + Vite 7 + Three.js** UI, `19`-sim registry, `51`-key `subwaysim2` JSON Schema, and `parameter-schema-description.js`; integrates native `Signals` model options across all 19 simulators + `signalsSimultrWasmAdapter.js` |

---

## 3. Phased Implementation Plan

### Phase 1 — Schema-Driven Contract & `wasm32` Core Verification (Zero UI Rewrite)
1. **Consume existing `particlewavefluid` schemas directly** (generated by `scripts/export-subway-schema.js` and `scripts/export-simulator-schemas.js`):
   - `src/subwaysim2/docs/schemas/subwaysim2.defaults.json` (`51` top-level keys)
   - `src/subwaysim2/docs/schemas/subwaysim2.parameters.schema.json`
   - `src/subwaysim2/docs/schemas/simulators.defaults.json` (`19` simulators)
   - `src/subwaysim2/docs/schemas/simulators.parameters.schema.json`
   - Runtime UI helpers: `src/subwaysim2/src/lib/parameter-schema-description.js`, `parameter-schema-description.test.js`, `parameterDescriptions.jsx`
2. **Add `wasm` feature gate in `signals-simultr`** (excluding `pyo3`, `axum`, `tokio`, `nusb`, `rusqlite`) wrapping pure-Rust kernels from `signals-numerical-adapter` (`grassmannian_circuit_sim`, `welding_3d`, `fusion_reactor_3d`, `wakefield_reactor`, `time_crystals`, `superradiance`, `carbon_qc_tc`, `bio::repressilator_plabic_vrc`).
3. **Verify `cargo check --target wasm32-unknown-unknown --no-default-features --features wasm`**.

### Phase 2 — Copy `signals-tvtuner` `tauri-web` + `wgpu` Shell into `src/signals-simultr/`
1. Copy `server.rs`, `tauri_cmds.rs`, `wgpu_pipeline.rs`, and `src/shaders/grassmann_tuner.wgsl` from `src/signals-tvtuner/` (leaving `oxideav`/`nusb`/`rtl2832u_usb` behind in `signals-tvtuner`).
2. Expose uniform IPC/HTTP routes mirroring `signals-tvtuner`:
   - `GET /api/simulators` (returns the `19` + **`10`** clustered simulator catalog with JSON Schema metadata)
   - `POST /api/sim/params` (validates against `simulators.parameters.schema.json`)
   - `POST /api/sim/step` (runs one native Rust/`wgpu` step; optional `ngspice -b` oracle call for cluster `A` circuits)
   - `GET /api/sim/audit` (returns `run_integrated_3d_and_multidomain_simulators_audit()` JSON)
   - **`GET /api/sim/stratton-chu`** (returns cluster `C3`: Klein-quadric 3D `Stratton–Chu`, Kottler/Franz, square self-term, 2×2 CN–Bateman Drude/ENZ `ADE`, & single-helicity `F_+` audit JSON)
   - **`GET /api/sim/e-rel-ladder`** (returns the 5-method `E_rel → 0` convergence ladder JSON: `yee_24`, `yee_30_mur_kyee`, chiral `F_±` midpoint, Richardson `O(h⁴)`, `GL-8×8` `1×1`/`3×3`, & `QCI-GXC` residual)
   - **`GET /api/sim/turner-19`** (returns cluster `C4`: Turner Models `-19a-19b-` scalar diffraction, `tan²(θ/2)`, chiral `π`-complementarity, & 3-4-5 `DDF` visibility JSON)

### Phase 3 — Side-by-Side `particlewavefluid` WASM & Native Model-Selector Integration (All 19 Simulators)
1. Add `src/subwaysim2/src/lib/signalsSimultrWasmAdapter.js` loading the `signals-simultr` `.wasm` artifact with graceful fallback to existing JS models when WASM is unavailable, plus `SignalsBackendControl.jsx` for live telemetry and comparison via `src/lib/model-comparison.js`.
2. Wire domain-specific `Signals` library models **directly into each simulator's own authoritative model selector** (preserving every existing option index and automatically propagating enums through `simulatorParameterRegistry.js`):

| # | `particlewavefluid` Simulator | Owning File & Selector Constant | `Signals` Library Models Added | Authoritative Lean / Rust Source |
| :- | :--- | :--- | :--- | :--- |
| 1 | `amplitudegravitysim` | `mechanicsModels.js` (`FIELD_MODEL_OPTIONS`) + `amplitudeGravityModel.js` (`AMPLITUDE_GRAVITY_MODES`) | `signals-ddf`, `turner-3-6` .. `turner-17a` / `turner-17b` | `Signals.DDF`, `Signals.QuantumGravitySufficiency` |
| 2 | `simpleattractorsim` | `mechanicsModels.js` (`FIELD_MODEL_OPTIONS`) | `signals-ddf`, `turner-3-6` .. `turner-17a` / `turner-17b` | `Signals.DDF`, `Signals.QuantumGravitySufficiency` |
| 3 | `sqgblackholesim` | wraps `SimpleAttractorSim` (`FIELD_MODEL_OPTIONS`) | `signals-ddf`, `turner-3-6` .. `turner-17a` / `turner-17b` | `Signals.DDF.RiverExterior`, `Signals.QuantumGravitySufficiency` |
| 4 | `ddfblackholesim` | wraps `SimpleAttractorSim` (`FIELD_MODEL_OPTIONS`) | `signals-ddf`, `turner-3-6` .. `turner-17a` / `turner-17b` | `Signals.DDF.MovingSheath`, `Signals.QuantumGravitySufficiency` |
| 5 | `quantumcircuitsim` | `quantumCircuitModel.js` (`QUANTUM_CIRCUIT_MODELS`) | `rust-fast-circuit`, `mna-ngspice-oracle` | `tequila_simulator.rs` (`RustFastCircuit`), `grassmannian_circuit_sim.rs` |
| 6 | `oamsolitonsim` | `oamSolitonModel.js` (`OAM_OPERATOR_OPTIONS`) | `fredkin-cswap`, `all-optical-lif` | `lhat.rs` (`Signals.SolitonBus`), `grassmannian_circuit_sim.rs` |
| 7 | `quantumfluidsim` | `mechanicsModels.js` (`QUANTUM_TRANSPORT_OPTIONS`) | `plucker-3ch-qfim`, `rgo-polycbd-ptc` | `carbon_qc_tc.rs`, `time_crystals.rs` |
| 8 | `subwaysim2` | `mechanicsModels.js` (`FLUID_MODEL_OPTIONS`, `WAVE_EVOLUTION_OPTIONS`) | `dual-schubert-ns`, `signals-ptc-floquet` | `navier_stokes.rs`, `time_crystals.rs` |
| 9 | `frcfusionsim` | `frcModel.js` (`FRC_CONFIGURATIONS`) | `signalsFusionFrc3d`, `signalsFusionTokamak3d`, `signalsFusionMirror3d` | `fusion_reactor_3d.rs` (`FusionReactorSim3D`) |
| 10 | `thermalloopsim` | `thermalLoopModel.js` (`THERMAL_FLUIDS` / `THERMAL_FLUID_OPTIONS`) | `gddfTemCattaneo`, `superHpbhCop` | `welding_3d.rs`, `Signals.DDF` |
| 11 | `railheatsim` | `railHeatModel.js` (`RAIL_HEAT_MODELS`) | `signals-cattaneo-gddf-tem` | `welding_3d.rs` (`CoupledThermoMagneticReactorSim`) |
| 12 | `railtiesim` | `railTieModel.js` (`RAIL_TIE_FORMULATIONS`) | `d-vitrimer-cermet`, `fe16n2-magnet-tie` | `welding_3d.rs`, `magnetics_and_metals.rs` |
| 13 | `halbachlinearmotor` | `halbachMotorModel.js` (`HALBACH_ARRANGEMENT_OPTIONS`) | `halbach-cylinder-3d` | `magnetics_and_metals.rs` (`ReactorCylinderMagnetField`) |
| 14 | `spacetieaccelerator` | `spaceTieModel.js` (`SPACE_TIE_OPERATOR_OPTIONS`) | `wakefield-3d-qfim` | `wakefield_reactor.rs` (`WakefieldReactorSim3D`) |
| 15 | `waveinterferencesim` | `waveModel.js` (`WAVE_SIGNALS_MODELS`) + `detectorModelRanking.js` | `segal-2026-fdtd`, `ptc-floquet-k-gap`, **`rayleigh-sommerfeld-rs1`**, **`rayleigh-sommerfeld-rs2`**, **`turner-19a-superposition`**, **`turner-19b-superposition`**, **`signals-ddf`** | `time_crystals.rs`, **`stratton_chu_fdtd.rs`**, **`turner_model_19.rs`** |
| 16 | `ftlelabsim` | `ftleModel.js` (`FTLE_FLOW_PRESETS`) | `dual-schubert-qfim` | `navier_stokes.rs` (`Signals.SatoGrassmannian.SchubertQFIM`) |
| 17 | `phasesignalsim` | `phaseSignalModel.js` (`SIGNAL_EVENT_PRESETS`) | `murch-homodyne-lock` | `quantum_trajectories.rs` (`Signals.Homodyne`) |
| 18 | `twistorspinortrainer` | `twistorModel.js` (`TWISTOR_MODEL_OPTIONS`) | `penrose-incidence`, `cp1-qfim-bloch`, `gr24-vrc-plucker` | `superradiance.rs`, `Signals.SatoGrassmannian.SchubertQFIM` |
| 19 | `longitudinallasersim` | `LongitudinalLaserArraySim.jsx` (`CIRCUITS`) | `sted_405_532`, `enz_maxwell_bloch`, **`stratton-chu-kottler-franz`**, **`drude-enz-ade-bateman`**, **`chiral-rs-fplus`** | `cannon_mask_cad.rs`, `superradiance.rs`, **`stratton_chu_fdtd.rs`** |

### Phase 4 — Automated WASM Tooling, Storage, & `oxideav` Media Features (Completed)
1. **Idempotent WASM toolchain installer (`scripts/install_wasm_tools.sh`):** Ensures `wasm32-unknown-unknown`, exact `Cargo.lock`-matched `wasm-bindgen-cli 0.2.130`, and `wasm-pack 0.14.0` (wired into `Dockerfile.e2e`, `.devcontainer/devcontainer.json`, and `.github/workflows/rust.yml`). Generates a **`707K` `signals_simultr_bg.wasm`** + JS/TS glue (`wasm-bindgen --target web`), verified bit-for-bit against `signalsSimultrWasmAdapter.js`.
2. **Feature-gated persistence & media in `src/signals-simultr/`:**
   - `sqlite` (`db.rs`, `rusqlite 0.32` bundled): `SimultrDb` (`simulation_runs`, `scalar_telemetry`, WAL mode).
   - `hdf5` / `vortex` / `arrow` (`storage.rs`): `inspect_hdf5_file` (`hdf5-pure 0.46.1`), async-safe `write_f32_vortex_async` (`vortex 0.86.1`), and `samples_to_arrow_batch` (`arrow-array`/`arrow-schema 59.3.3`).
   - `media` (`media.rs`, `oxideav 0.0.7`): `OxideAvMediaIo` wrapping `RuntimeContext` plus lossless PPM (`P6`) images, mono 16-bit PCM WAV audio/sonification, BT.709 `rgba8_to_yuv420p`, and multi-frame `.y4m` video export.

### Phase 5 — `signals-astrolaber` Astronomy, Wormhole, Cosmic-Ray, & 3D Orbital App (Implemented)
Built directly on `signals-simultr` (`server`, `sqlite`, `media`), `signals-numerical-adapter` (`multi_array_imaging`), `wgpu = "24"`, and optional `cubecl = "0.11.4"`:

| Module | Capability | Authoritative Reuse / Model |
| :--- | :--- | :--- |
| `telescope.rs` | `HST ACS/WFC`, `HST WFC3/UVIS`, `JWST NIRCam`, `JWST MIRI`, `NGR WFI` catalog; single-plane & 3-band FITS cube ingestion (`NAXIS3 >= 3`); per-sensor 4-exposure CR coincidence; `.ppm`/`.wav`/`.y4m` export | `multi_array_imaging::{parse_fits_primary_hdu_f32, multispectral_grassmannian_subspace_project}`, `OxideAvMediaIo` |
| `colorify.rs` | `HubbleSho`, `HubbleHoo`, `JwstNirCam`, `NgrWideField`, `NaturalRgb` palettes; Lupton/asinh stretch (delegating to `cubecl_kernels`); radial brightness audio sonification | `cubecl_kernels::batch_asinh_stretch_cpu` |
| `cosmic_ray.rs` | 8-connected CCL `Dot`/`Worm`/`Streak` classification, parameterized $\epsilon_{\mathrm{eh}}$, $d_{\mathrm{Si}}$, and pixel-pitch $\mathrm{d}E/\mathrm{d}x$, $\det\Sigma_{\mathrm{cluster}}$, and diagnostic overlay | `multi_array_imaging::{analyze_cosmic_rays, cosmic_ray_deposited_energy_ev, cosmic_ray_let_ev_per_um}` |
| `wormhole.rs` | Geometric Morris–Thorne/Ellis–Bronnikov throat study ($b(r)=b_0^2/r$, flare-out, NEC violation flag, DDF $r_H = 2GM/c^2$ comparison; explicitly tagged as mathematical analog only) | `Signals.DDF.RiverExterior` |
| `orbital.rs` + `wgpu_orbit.rs` + `orbit_3d.wgsl` | Velocity-Verlet N-body re-implementation of `amplitudegravitysim` (`16` models incl. `signals-ddf` & all 11 Turner models `turner-3-6`..`turner-17b`), zero-alloc `model_has_ddf()`, `total_energy()` check, `wgpu` 3D shader + CPU fallback | `amplitudeGravityModel.js`, `Signals.QuantumGravitySufficiency` |
| `cubecl_kernels.rs` | Optional `#[cube(launch_unchecked)]` `cubecl_inverse_r3_kernel` (`--features cubecl`, `cubecl-cpu`, `cubecl-wgpu`) + deterministic CPU fallbacks | `cubecl = "0.11.4"` |
| `server.rs` + `web/index.html` | `tauri-web` HTTP API (`ASTROLABER_ADDR`, default `127.0.0.1:8788`), dynamic 16-model dropdown from `/api/orbit/models`, live canvas preview, and SQLite run logging with live timestamps | `signals_simultr::db::SimultrDb` |

**Closed Gaps & Remaining Hardware Notes:**
- **`wgpu_orbit.rs::step_batch` GPU dispatch implemented:** Storage/uniform buffers, `dispatch_workgroups`, `copy_buffer_to_buffer`, `map_async`, and `device.poll(wgpu::Maintain::Wait)` staging readback are wired in `dispatch_gpu()`, keeping `step_batch_cpu()` as the deterministic fallback when no GPU adapter is present.
- **`cubecl` (`0.11.4`) kernel status:** Both `--features cubecl` and **`--features cubecl-wgpu`** (`wgpu` + `vulkan` + `wgpu-spirv`, zero LLVM dependency) compile cleanly. A real `batch_inverse_r3_cubecl_cpu()` launcher is wired under `--features cubecl-cpu`; in this container, `cubecl-cpu` hits an upstream `pliron-llvm 0.19.0` vs. `llvm-sys 231.0.6` import mismatch (`LLVM_InitializeAllAsmParsers`).
- **`particlewavefluid` full browser E2E verified:** `npm install` (`134` packages), `npm run schema:simulators` & `npm run schema:subwaysim2` (`12/12` `simulatorParameterSchema.test.js` passed), `vite build` (`4.70s`, `733` modules), `npm test` (`388/389`; `1` pre-existing camera preset failure in `simulator-base.test.js:23`), and Playwright Chromium E2E (`e2e/tests/particlewavefluid-app.spec.ts`, `1/1` passed in `2.6s`).

### Phase 6 — Vector `Stratton–Chu` (`C3`), Kottler/Franz, Drude/ENZ `ADE`, `E_rel → 0` Ladder, & Turner Models `-19a-19b-` (`C4`) (Completed)
Integrates the two companion optics/EM papers directly into `src/signals-simultr/` (`catalog.rs`, `wasm_api.rs`, `server.rs`) with zero formula duplication:
- **Catalog clusters expanded (`8 → 10`):**
  - **`C3` (`stratton_chu_fdtd.rs`):** Klein-quadric 3D `Stratton–Chu` ($\mathcal{C}(p_F)=c\,\mathbf{E}\cdot\mathbf{B}=0$, $I_1 = -c^2 \mathcal{I}_1^{\mathrm{DFT}}$), open-aperture Kottler rim correction vs. divergence-free Franz potentials (`1.40e-16` `E` / `8.84e-16` `H` vs. `12.48%` without rim), exact square-patch static self-term $\frac{a}{\pi}\ln(1+\sqrt{2})$, unconditionally passive 2×2 Crank–Nicolson–Bateman Drude/ENZ `ADE` (`α = tanh(γΔt/2)`, `3.54491 → 0.25332`), single-helicity chiral `F_+` fast path (`0.0` residual), and 5-method `E_rel → 0` ladder (`GL-8×8` `3×3`: `3.95e-12`, `QCI-GXC` residual: `2.18e-16`).
  - **`C4` (`turner_model_19.rs`):** Turner Models `-19a-19b-` scalar diffraction reference hierarchy (`Fraunhofer`/`FK`/`RS-I`/`RS-II`), exact $(K_{\mathrm{FK}}-K_{\mathrm{RS1}})/K_{\mathrm{FK}} = \tan^2(\theta/2)$, chiral `π`-complementarity, Pythagorean 3-4-5 `DDF` visibility, and inherited `18a`/`18b` gravity bounds.
- **New WASM & HTTP exports:**
  - WASM (`wasm_api.rs`, rebuilt **`454K` `signals_simultr_bg.wasm`**): `simultr_stratton_chu_fdtd_audit_json()`, `simultr_e_rel_zero_ladder_json()`, `simultr_turner_model_19_audit_json()`, `simultr_circuit_sim_phase23_audit_json()`, `simultr_spice_solve_dc_json(netlist)`.
  - HTTP (`server.rs`): `GET /api/sim/stratton-chu`, `GET /api/sim/e-rel-ladder`, `GET /api/sim/turner-19`, `GET /api/sim/circuit-phase23`.
  - Frontend (`particlewavefluid`): 5 new JS adapter wrappers in `signalsSimultrWasmAdapter.js`, `C3` circuit presets (`stratton_chu_kottler_franz`, `drude_enz_ade_bateman`, `chiral_rs_fplus`) in `LongitudinalLaserArraySim.jsx`, and live Rust-in-WASM ↔ JS parity verified **`10/10` (`390 ms`, `0` skipped)** + Vite build (`737` modules, `5.90s`).
- **Companion papers:** [Klein-Quadric Vector `Stratton–Chu` & Symplectic–Bateman Yee `FDTD`](grassmannian-vector-stratton-chu-symplectic-bateman-fdtd-paper.md) and [Turner Models `-19a-19b-`](grassmannian-turner-models-19a-19b-optics-paper.md).

---

## 4. Verification Gates

1. `cargo test --manifest-path src/signals-simultr/Cargo.toml --features "server sqlite media arrow hdf5 vortex"` (`8/8` passed incl. async Vortex file write, SQLite, Arrow, `oxideav`).
2. `cargo test --manifest-path src/signals-simultr/Cargo.toml --features wasm --lib wasm_api::tests` (verifies `C3` Stratton–Chu/Kottler/Franz/Drude, `E_rel → 0` ladder, and `C4` Turner `-19a-19b-` WASM exports).
3. `cargo test --manifest-path src/signals-astrolaber/Cargo.toml` (`4/4` passed), `cargo check --features cubecl` & `cargo check --features cubecl-wgpu` (clean).
4. `bash scripts/install_wasm_tools.sh` (idempotent) + `wasm-bindgen --target web --out-dir .tmp/signals-simultr-pkg src/signals-simultr/target/wasm32-unknown-unknown/debug/signals_simultr.wasm` (`707K` `.wasm`, exact Rust-in-WASM ↔ JS parity).
5. `cd src/particlewavefluid/src/subwaysim2 && npm test && npm run build` (`388/389` passed; `1` pre-existing camera preset assertion in `simulator-base.test.js`; `vite build` `4.70s`).
6. `cd e2e && PW_EXECUTABLE_PATH=.../chrome SIMULTR_URL=http://127.0.0.1:18787 PW_PORT=8009 ./node_modules/.bin/playwright test tests/signals-simultr-platform.spec.ts` (`3/3` passed) and `PWF_URL=http://127.0.0.1:4173 ./node_modules/.bin/playwright test tests/particlewavefluid-app.spec.ts` (`1/1` passed).
7. `pytest -v --cov=sustainablefactory.stratton_chu_fdtd --cov=sustainablefactory.turner_model_19 --cov-branch tests/test_stratton_chu_fdtd_sympy_pyo3.py tests/test_turner_model_19_sympy_pyo3.py` (`46/46`, `100%` statement & branch coverage) and `pytest -v tests/test_grassmannian_circuit_sim_sympy_pyo3.py` (Rust/PyO3 + SymPy + live `ngspice-42`).
8. Markdown hygiene (`fix_markdown_table_math_pipes.py`, `fix_markdown_display_math_spacing.py`), `make -C docs html`, and `git diff --check`.
