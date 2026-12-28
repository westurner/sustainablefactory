---
title: "signals-simultr Documentation & Tri-Language API Reference"
description: "Sphinx documentation hub for signals-simultr uniting Lean 4 doc-gen4/blueprint API docs, Rust rustdoc API docs, and Python autodoc API docs."
---

(simultr-docs)=
# `signals-simultr` Documentation & API Reference

`signals-simultr` (`Apache-2.0`, `src/signals-simultr/`) is the unified multi-physics simulator shell combining:

- **Formal proofs (`Lean 4`)**: `Signals` library (`doc-gen4` API reference & dependency blueprint)
- **Compiled kernels (`Rust`)**: `signals-simultr` + `signals-numerical-adapter` (`rustdoc` API reference, `wgpu`, `axum`/`tokio` HTTP API, `wasm32` `wasm-bindgen`)
- **Symbolic & oracle layer (`Python`)**: `sustainablefactory.*` (`SymPy`, 45-digit `mpmath`, `ngspice-42` co-simulation) + `signals_numerical_adapter` PyO3 wheel (`sphinx.ext.autodoc`)
- **Interactive UIs**: standalone `src/signals-simultr/web/index.html` and the React/Vite quantum–OAM–soliton workbench (`QuantumSolitonWorkbench.jsx`), entered through the legacy `quantumcircuitsim`, `oamsolitonsim`, and `solitonbuscircuitsim` routes

```{mermaid}
flowchart LR
    L["Lean 4 (Signals)\ndoc-gen4 + Blueprint"] -. verifies .-> R["Rust (signals-numerical-adapter)\nrustdoc + cargo test"]
    R --> S["signals-simultr\naxum HTTP + wgpu + wasm32"]
    R --> P["PyO3 Wheel\nsignals_numerical_adapter"]
    P --> PY["Python (sustainablefactory)\nautodoc + SymPy + pytest"]
    S --> WEB["web/index.html\nParams / Canvas / HUD / Tooltips"]
    S --> PWF["particlewavefluid\nSolitonBusCircuitSim.jsx"]
```

The three legacy React routes open one workbench shell with **Quantum Circuit**, **OAM / Hybrid**, and **Soliton Bus** views. Qubit and OAM views publish versioned, typed circuit snapshots through `quantumSolitonIntegrationModel.js`; the explicit **Send output to bus** action carries the snapshot to the Stage 6 readout panel. This is a telemetry handoff, not a simulated physical coupling: bus dynamics and circuit dynamics remain separate model results until a validated coupling model is available.

## API Documentation

- [Lean 4 API Reference (`Signals` / `doc-gen4` / Blueprint)](api-lean.md)
- [Rust API Reference (`signals-simultr` / `signals-numerical-adapter` / `wasm_api`)](api-rust.md)
- [Python Autodoc API Reference (`sustainablefactory` & `signals_numerical_adapter`)](api-python.md)

## Quickstart & CLI

```bash
# CLI help & version
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --help
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --version

# Run headless tauri-web API server (default 127.0.0.1:8787 or $SIMULTR_ADDR)
cargo run --manifest-path src/signals-simultr/Cargo.toml -- --addr 127.0.0.1:8787

# Full feature-gated test suite
cargo test --manifest-path src/signals-simultr/Cargo.toml \
  --features "server sqlite media arrow hdf5 vortex"

# Install wasm32 target + wasm-bindgen-cli + wasm-pack (idempotent), then build WASM
bash scripts/install_wasm_tools.sh
wasm-pack build src/signals-simultr --target web --release \
  --out-dir ../particlewavefluid/src/subwaysim2/public/wasm/signals-simultr \
  -- --no-default-features --features wasm

# Rebuild PyO3 extension module
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  /home/appuser/.venv/bin/maturin develop --release \
  --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
```

## Cargo Feature Matrix

| Feature | Purpose |
| :--- | :--- |
| `server` *(default)* | `axum`/`tokio` HTTP API + `wgpu = "24"` Plücker $Q_4$ compute pipeline |
| `wasm` | `wasm-bindgen` exports targeting `wasm32-unknown-unknown` (22 `simultr_*` functions) |
| `tauri-desktop` | Optional native desktop WebView shell (`tauri = "2"`) |
| `sqlite` | `SimultrDb` (`rusqlite` bundled, WAL mode) for runs and scalar telemetry |
| `hdf5` | `inspect_hdf5_file` via `hdf5-pure` |
| `vortex` | Async-safe `write_f32_vortex_async` compressed columnar writer (`vortex 0.86.1`) |
| `arrow` | `samples_to_arrow_batch` (`arrow-array` / `arrow-schema 59.3.x`) |
| `storage` | Meta-feature enabling `sqlite`, `hdf5`, `vortex`, and `arrow` |
| `media` | `OxideAvMediaIo` (`oxideav 0.0.7`) plus lossless PPM (`P6`), PCM WAV, and `.y4m` video I/O |

## HTTP API Endpoints (`server.rs`, 12 Routes / 13 Handlers)

| Method | Route | Description |
| :--- | :--- | :--- |
| `GET` | `/` | Standalone interactive workbench (`web/index.html`) |
| `GET` | `/api/simulators` | 11 Rust clusters (`A1`–`D1`) and 20 `particlewavefluid` keys |
| `POST` | `/api/sim/params` | Update active `SimultrParams` on the engine state |
| `POST` | `/api/sim/step` | Advance one MNA + RTD-NDR/SA + CNC repeater step |
| `GET` | `/api/sim/audit` | Run unified multi-domain audit (`SimultrAuditResponse`) |
| `GET` | `/api/sim/bands` | Standard optical/RF band descriptors (`OpticalBandDto[]`) |
| `GET` | `/api/sim/stratton-chu` | Cluster `C3` Stratton–Chu, Kottler/Franz, Drude/ENZ, chiral $F_+$ |
| `GET` | `/api/sim/e-rel-ladder` | 5-method $E_{\mathrm{rel}} \to 0$ convergence ladder |
| `GET` | `/api/sim/turner-19` | Cluster `C4` Turner Models `-19a-19b-` scalar diffraction & chiral slip |
| `GET` | `/api/sim/circuit-phase23` | Sparse `CSC` 1,000-node ladder, SPICE `.subckt`, `BDF2`, Redheffer S-params, batched `QFIM` |
| `GET` / `POST` | `/api/sim/soliton-bus` | Cluster `A3` 7-stage Soliton Bus snapshot with inline `M0`–`M8` taps |
| `GET` | `/api/sim/oam-osid` | Zero-mean noisy `TIE`/`iGPE` `OSID` gains and all 4 `OAM` recovery methods |

## Clustered Simulator Catalog (`catalog.rs`, 11 Clusters)

| ID | Cluster | Rust Source | Entry Point | `particlewavefluid` Matches |
| :--- | :--- | :--- | :--- | :--- |
| `A1` | Circuit / Quantum / Soliton | `tequila_simulator.rs` | `RustFastCircuit` / `analyze_grassmann_qci_state` | `quantumcircuitsim`, `oamsolitonsim` |
| `A2` | Circuit / Quantum / Soliton | `carbon_qc_tc.rs` | `simulate_rgo_polycbd_ptc_and_rtg_floquet_dtc` | `quantumfluidsim`, `longitudinallasersim` |
| `A3` | Circuit / Quantum / Soliton | `soliton_bus_arch.rs` | `simulate_soliton_bus` | `solitonbuscircuitsim`, `oamsolitonsim`, `quantumcircuitsim` |
| `B1` | 3D Thermo-Magnetic & Plasma | `welding_3d.rs` | `CoupledThermoMagneticReactorSim` | `thermalloopsim`, `railheatsim`, `halbachlinearmotor` |
| `B2` | 3D Thermo-Magnetic & Plasma | `fusion_reactor_3d.rs` | `FusionReactorSim3D` | `frcfusionsim` |
| `B3` | 3D Thermo-Magnetic & Plasma | `wakefield_reactor.rs` | `WakefieldReactorSim3D` | `spacetieaccelerator`, `frcfusionsim` |
| `C1` | Wave / Optics / Time-Crystal | `time_crystals.rs` | `simulate_segal_2026_time_reflection_fdtd` | `waveinterferencesim`, `phasesignalsim` |
| `C2` | Wave / Optics / Time-Crystal | `superradiance.rs` | `simulate_grassmannian_maxwell_bloch_sit_and_enz` | `longitudinallasersim`, `twistorspinortrainer` |
| `C3` | Wave / Optics / Time-Crystal | `stratton_chu_fdtd.rs` | `run_stratton_chu_fdtd_audit` / `run_e_rel_zero_ladder` | `waveinterferencesim`, `longitudinallasersim` |
| `C4` | Wave / Optics / Time-Crystal | `turner_model_19.rs` | `run_turner_model_19_audit` | `waveinterferencesim`, `amplitudegravitysim` |
| `D1` | Bio-Circuit Oscillator | `bio/repressilator_plabic_vrc.rs` | `Gr24RepressilatorSim` | — |

## Related Design Papers & Plans

- [Written Plan: `signals-simultr`](../signals-simultr-plan.md)
- [Unified Multi-Physics Simulation Platform Architecture](../grassmannian-signals-simultr-unified-platform-paper.md)
- [Hybrid Grassmannian Circuit Simulator Build/Buy Spec](../grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md)
- [Integrated Soliton Bus Architecture (Cluster `A3`)](../grassmannian-soliton-bus-integrated-architecture-paper.md)
- [Phase Retrieval from Intensity Over Time](../grassmannian-phase-retrieval-from-intensity-over-time-paper.md)
