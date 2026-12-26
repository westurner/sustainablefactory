---
title: "simultr Rust API Reference (rustdoc)"
description: "Auto-generated rustdoc HTML API reference for signals-simultr and signals-numerical-adapter, plus complete wasm-bindgen export catalog."
---

(simultr-api-rust)=
# Rust API Reference (`signals-simultr` & `signals-numerical-adapter`)

During `make -C docs html`, `docs/conf.py` builds cached `rustdoc` HTML (`cargo doc --no-deps`) for both `signals-simultr` (`--features "server sqlite media arrow hdf5 vortex"`) and `signals-numerical-adapter`, and publishes the unified cross-crate tree to `simultr-rust-api/`.

<p>
  <a href="../simultr-rust-api/signals_simultr/index.html"><strong>Open <code>signals_simultr</code> rustdoc</strong></a>
  &nbsp;|&nbsp;
  <a href="../simultr-rust-api/signals_numerical_adapter/index.html"><strong>Open <code>signals_numerical_adapter</code> rustdoc</strong></a>
  &nbsp;|&nbsp;
  <a href="../simultr-rust-api/cannon_mask_cad/index.html"><strong>Open <code>cannon_mask_cad</code> rustdoc</strong></a>
</p>

## `signals_simultr` Crate Modules

| Module | Feature Gate | Responsibility | Local `rustdoc` |
| :--- | :--- | :--- | :--- |
| `catalog` | always | 11 clustered simulator entries (`A1`–`D1`) and 20 `particlewavefluid` keys | <a href="../simultr-rust-api/signals_simultr/catalog/index.html">catalog</a> |
| `engine` | always | `SimultrEngine`, `SimultrParams`, `run_unified_audit`, `optical_bands_dto` | <a href="../simultr-rust-api/signals_simultr/engine/index.html">engine</a> |
| `storage` | always (`hdf5`/`vortex`/`arrow` gates) | `StorageCapabilities`, `samples_to_arrow_batch`, `write_f32_vortex_async`, `inspect_hdf5_file` | <a href="../simultr-rust-api/signals_simultr/storage/index.html">storage</a> |
| `db` | `sqlite` | `SimultrDb` (`rusqlite` bundled, WAL mode) & `SimulationRunRecord` | <a href="../simultr-rust-api/signals_simultr/db/index.html">db</a> |
| `media` | `media` | `RgbaImage`, `OxideAvMediaIo` (`oxideav 0.0.7`), PPM/WAV/Y4M helpers | <a href="../simultr-rust-api/signals_simultr/media/index.html">media</a> |
| `server` | `server` | `SharedSimultrApp`, `build_simultr_router`, all 12 route registrations (13 method handlers) & `web/index.html` | <a href="../simultr-rust-api/signals_simultr/server/index.html">server</a> |
| `wgpu_pipeline` | `server` | `Plucker6Gpu`, `WgpuPluckerPipeline` (`grassmann_simultr.wgsl` + CPU fallback) | <a href="../simultr-rust-api/signals_simultr/wgpu_pipeline/index.html">wgpu_pipeline</a> |
| `wasm_api` | `wasm` | 22 `#[wasm_bindgen]` exports targeting `wasm32-unknown-unknown` (listed below) | See table below |

*(Note: `cannon_mask_cad` is the companion binary crate inside `signals-numerical-adapter` for KiCAD/GDSII/`.kicad_vol` mask synthesis, sharing the same `rustdoc` search index.)*

## Core `signals_numerical_adapter` Modules Used by `simultr`

| Module | Cluster / Role | Local `rustdoc` |
| :--- | :--- | :--- |
| `soliton_bus_arch` | `A3`: 7-stage Soliton Bus, `M0`–`M8` taps, pure-Rust JSON | <a href="../simultr-rust-api/signals_numerical_adapter/soliton_bus_arch/index.html">soliton_bus_arch</a> |
| `phase_retrieval` | 6 phase retrieval methods, zero-mean `OSID` `TIE`/`iGPE`, 4 `OAM` recovery methods | <a href="../simultr-rust-api/signals_numerical_adapter/phase_retrieval/index.html">phase_retrieval</a> |
| `stratton_chu_fdtd` | `C3`: 3D `Stratton–Chu`, Kottler/Franz, square self-term, 2×2 CN–Bateman Drude/ENZ, `CFS-CPML`, $E_{\mathrm{rel}}\to 0$ ladder | <a href="../simultr-rust-api/signals_numerical_adapter/stratton_chu_fdtd/index.html">stratton_chu_fdtd</a> |
| `turner_model_19` | `C4`: Turner Models `-19a-19b-` scalar diffraction, `tan²(θ/2)`, chiral slip, 3-4-5 `DDF` | <a href="../simultr-rust-api/signals_numerical_adapter/turner_model_19/index.html">turner_model_19</a> |
| `turner_model_18` | Turner Models `18a`/`18b` tangential swirl & admissibility | <a href="../simultr-rust-api/signals_numerical_adapter/turner_model_18/index.html">turner_model_18</a> |
| `grassmannian_circuit_sim` | Hybrid MNA DC, `RTD-NDR`/`SA`, CNC periodic repeaters, unified audit | <a href="../simultr-rust-api/signals_numerical_adapter/grassmannian_circuit_sim/index.html">grassmannian_circuit_sim</a> |
| `grassmannian_circuit_sim_ext` | Sparse `CSC`/`BTreeMap` LU, SPICE `.op`/`.ac`/`.subckt`, `TR-BDF2`, Redheffer S-params, batched `QFIM` | <a href="../simultr-rust-api/signals_numerical_adapter/grassmannian_circuit_sim_ext/index.html">grassmannian_circuit_sim_ext</a> |
| `lhat` | `LHAT-v3`–`v5`, `Fredkin`/`CSWAP`, full adder, all-optical `LIF`, WDM channels | <a href="../simultr-rust-api/signals_numerical_adapter/lhat/index.html">lhat</a> |
| `tequila_simulator` | `A1`: `RustFastCircuit`, sparse Plücker, Rydberg, Kerr, causal `do(X)` | <a href="../simultr-rust-api/signals_numerical_adapter/tequila_simulator/index.html">tequila_simulator</a> |
| `carbon_qc_tc` | `A2`: `rGO-polyCBD` PTC/DTC `k`-gap & `LHAT-v2` `SHG-OPA` | <a href="../simultr-rust-api/signals_numerical_adapter/carbon_qc_tc/index.html">carbon_qc_tc</a> |
| `welding_3d` | `B1`: 3D Cattaneo–Vernotte thermo-magnetic reactor | <a href="../simultr-rust-api/signals_numerical_adapter/welding_3d/index.html">welding_3d</a> |
| `fusion_reactor_3d` | `B2`: 3D `FRC`/Tokamak/Mirror confinement | <a href="../simultr-rust-api/signals_numerical_adapter/fusion_reactor_3d/index.html">fusion_reactor_3d</a> |
| `wakefield_reactor` | `B3`: 3D wakefield plasma & triple-Schubert `QFIM` | <a href="../simultr-rust-api/signals_numerical_adapter/wakefield_reactor/index.html">wakefield_reactor</a> |
| `time_crystals` | `C1`: Segal (2026) 1D Yee FDTD optical time-reflection | <a href="../simultr-rust-api/signals_numerical_adapter/time_crystals/index.html">time_crystals</a> |
| `superradiance` | `C2`: `CP¹`/ENZ Maxwell–Bloch `2π` SIT & superabsorption | <a href="../simultr-rust-api/signals_numerical_adapter/superradiance/index.html">superradiance</a> |
| `navier_stokes` | Dual-Schubert QFIM incompressible & compressible NS/NSK | <a href="../simultr-rust-api/signals_numerical_adapter/navier_stokes/index.html">navier_stokes</a> |
| `sato_grassmannian` | `PlabicGrKNSolver`, `KP-II`, `AKNS`, `BA` Lax pair | <a href="../simultr-rust-api/signals_numerical_adapter/sato_grassmannian/index.html">sato_grassmannian</a> |
| `bio` | `D1`: `Gr24RepressilatorSim`, Jeffrey Klein quadric | <a href="../simultr-rust-api/signals_numerical_adapter/bio/index.html">bio</a> |

## `wasm_api` Exports (`--features wasm`, 22 Functions)

| Export | Signature |
| :--- | :--- |
| `simultr_mna_divider_dc` | `(v_in: f64, r1: f64, r2: f64) -> f64` |
| `simultr_mna_rtd_sa_node_json` | `(v_supply: f64, r_series: f64, g_pos: f64, g_ndr: f64, g_load: f64, alpha_ns: f64, q0: f64, i_pulse: f64, i_sat: f64) -> String` |
| `simultr_catalog_json` | `() -> String` |
| `simultr_optical_bands_json` | `() -> String` |
| `simultr_integrated_audit_json` | `() -> String` |
| `simultr_turner_model_18_audit_json` | `() -> String` |
| `simultr_admissible_swirl` | `(branch: &str, mode: &str) -> bool` |
| `simultr_geometric_swirl_modes_json` | `() -> String` |
| `simultr_ns_incompressible_step_bateman_if4_json` | `(n: usize, u0: f64, nu: f64, k_mode: f64, dt: f64, steps: usize) -> String` |
| `simultr_ns_compressible_nsk_step_json` | `(n: usize, cs: f64, kappa_k: f64, nu_bd: f64, zeta: f64, dt: f64, steps: usize) -> String` |
| `simultr_ns_dual_schubert_audit_json` | `() -> String` |
| `simultr_orbit_batch_step_json` | `(bodies_json: &str, mode: &str, dt: f64, steps: usize, gm_scale: f64, alpha_qg: f64, kappa_ir: f64) -> String` |
| `simultr_sato_plabic_kn_kp2_json` | `(x: f64, y: f64, t: f64) -> String` |
| `simultr_sato_akns_solitons_json` | `(amp: f64, x: f64, t: f64) -> String` |
| `simultr_lhat_soliton_bus_audit_json` | `() -> String` |
| `simultr_stratton_chu_fdtd_audit_json` | `() -> String` |
| `simultr_e_rel_zero_ladder_json` | `() -> String` |
| `simultr_turner_model_19_audit_json` | `() -> String` |
| `simultr_circuit_sim_phase23_audit_json` | `() -> String` |
| `simultr_spice_solve_dc_json` | `(netlist: &str) -> String` |
| `simultr_soliton_bus_json` | `(params_json: &str) -> String` |
| `simultr_oam_and_noisy_osid_audit_json` | `() -> String` |

## Rebuild Commands

```bash
# Build unified rustdoc manually (same target dir used by Sphinx conf.py)
cargo doc --no-deps --manifest-path src/signals-simultr/Cargo.toml \
  --features "server sqlite media arrow hdf5 vortex" --target-dir .tmp/simultr-rustdoc
cargo doc --no-deps --manifest-path src/signals/numerical_adapter/Cargo.toml \
  --target-dir .tmp/simultr-rustdoc

# Force Sphinx to rebuild rustdoc
SIMULTR_RUSTDOC_FORCE_REBUILD=1 make -C docs html
```

## Embedded `rustdoc` Preview

<iframe
  src="../simultr-rust-api/signals_simultr/index.html"
  title="signals_simultr Rust API Documentation"
  style="width: 100%; height: 680px; border: 1px solid #cbd5e1; border-radius: 6px; background: #fff;"
></iframe>
