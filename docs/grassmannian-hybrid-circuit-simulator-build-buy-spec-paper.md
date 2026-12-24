---
title: "Build/Buy Specification & Architecture for a Hybrid Grassmannian Multi-Physics Circuit Simulator (ngspice, Rust/PyO3 MNA, QCI-GXC DFT, 3m-Schubert QFIM, LHAT-v5 Soliton Bus, Semi-Dirac Devices, Carbon Qudits, & Multipartite Entanglement)"
description: "An arXiv-ready MyST Markdown build/buy engineering specification comparing MIT/BSD/Apache-2.0, copyleft, and source-available Rust/C++/Python SPICE and photonic circuit simulators (verified licenses as of 2026-12-22) and defining the Apache-2.0 Hybrid Grassmannian Multi-Physics Circuit Simulator reusing Signals Lean 4, Rust/PyO3, and SymPy/ngspice."
---

(grassmannian-hybrid-circuit-simulator-build-buy-spec-paper)=
# Build/Buy Specification & Architecture for a Hybrid Grassmannian Multi-Physics Circuit Simulator

- **Authors:** Wes Turner
- **Subjects:**
  - Hardware Architecture (`cs.AR`); Mathematical Software (`cs.MS`); Emerging Technologies (`cs.ET`); Quantum Physics (`quant-ph`); Optics (`physics.optics`); Mesoscale and Nanoscale Physics (`cond-mat.mes-hall`)
- **Formal Verification & Prototype Artifacts:**
  - `Signals` Lean 4 Library (`leanprover/lean4:v4.36.0`, [../src/signals/Signals/GrassmannianCircuitSim.lean](../src/signals/Signals/GrassmannianCircuitSim.lean), [../src/signals/Signals/VectorStrattonChu.lean](../src/signals/Signals/VectorStrattonChu.lean), [../src/signals/Signals/QuantumGravity/Model19a19bOptics.lean](../src/signals/Signals/QuantumGravity/Model19a19bOptics.lean))
  - `signals-numerical-adapter` Rust/PyO3 Engine (`Apache-2.0`, [../src/signals/numerical_adapter/src/grassmannian_circuit_sim.rs](../src/signals/numerical_adapter/src/grassmannian_circuit_sim.rs), reusing `lhat.rs`, `dft_plabic_vrc.rs`, `multipartite_entanglement.rs`, `tequila_simulator.rs`, `stratton_chu_fdtd.rs`, `turner_model_19.rs`, and `signals_numerical_adapter.RustFastCircuit` backing [../sustainablefactory/tequila_signals_backend.py](../sustainablefactory/tequila_signals_backend.py))
  - Python Symbolic + Live `ngspice-42` Co-Simulation Bridge ([../sustainablefactory/grassmannian_circuit_sim.py](../sustainablefactory/grassmannian_circuit_sim.py), directly reusing `ComplexPlabicVRC`, `SpinPolarizedGrassmannianGXC`, and `SemiDiracAndSU4WittenUnificationEngine` from [../sustainablefactory/qci_grassmannian_dft.py](../sustainablefactory/qci_grassmannian_dft.py); [../tests/test_grassmannian_circuit_sim_sympy_pyo3.py](../tests/test_grassmannian_circuit_sim_sympy_pyo3.py))
  - Idempotent `ngspice` Installer ([../scripts/install_ngspice.sh](../scripts/install_ngspice.sh), wired into [../Dockerfile.e2e](../Dockerfile.e2e) and [../.devcontainer/devcontainer.json](../.devcontainer/devcontainer.json))
- **Companion Papers Simulated:**
  - [`LHAT-v3`, `LHAT-v4`, & `LHAT-v5` Spiking Photonic Soliton Bus](grassmannian-lhat-v3-v4-v5-spiking-photonic-soliton-bus-paper.md)
  - [Semi-Dirac Apps 1–3: Klein Diode/Transistor, Hyperbolic THz Bolometer, & Orthogonal `ZT`](grassmannian-semi-dirac-klein-transistor-hyperbolic-thz-thermoelectric-kicad-paper.md)
  - [Semi-Dirac App 4: Etch-Free `MZM`, $\mathbb{Z}_6$ Parafermions, $\mathrm{Gr}_{\mathbb{C}}(2,6)$, & Phase-Lased Helical `N-LIG` OAM Carbon Qudits](grassmannian-semi-dirac-topological-qudit-waveguides-phase-lasing-kicad-paper.md)
  - [$3m$-Channel `SchubertQFIM`, Rank Lifting, & `G-SHP`/`G-SHP-OSID`](grassmannian-multi-channel-schubert-qfim-rank-lift-g-shp-osid-simulators-paper.md)
  - [Multi-Photon & Multipartite Entanglement, $\mathrm{ER}=\mathrm{EPR}$, & Non-Destructive Readout](grassmannian-multiphoton-entanglement-wormholes-nondestructive-entropy-siphoning-paper.md)
  - [Optical-Amplification Device Suite (8 Papers)](grassmannian-polariton-spp-mechanics-paper.md): [`rGO-polyCBD` / `RTG` / `RPG` / `LCS` Time Crystals](grassmannian-rgo-polycbd-rtg-rpg-lcs-qc-time-crystals-paper.md), [`VortexVia` / `StarVortexVia` / `SHG-OPA` / `AQM`](grassmannian-vortex-vias-shg-opa-aqm-nanolithography-kicad-paper.md), [`rGO-Vitrimer` Metamaterials / E-Paper / Nanodiamond Displays](grassmannian-rgo-vitrimer-active-metamaterial-epaper-nanodiamond-displays-kicad-paper.md), [Multi-Band `1550 nm` / `CNC` Repeaters / `c-BAs` Homodyne](grassmannian-multiband-1550nm-photonics-cnc-repeaters-cbas-homodyne-kicad-paper.md), [Superradiance / Superabsorption / `GSA` / Zel'dovich](grassmannian-superradiance-zeldovich-cw-lasers-paper.md), [`SHG-OPA` / Iodine Battery / `LHAT-v2` / `Super-HPBH`](grassmannian-superradiant-superabsorptive-shg-opa-iodine-lhat-heatpump-paper.md), and [`LHAT-v1` `720 TB` Archival Tape](grassmannian-lhat-holographic-archival-tape-classical-quantum-kicad-paper.md)
  - [Quantum Trajectories, Bohmian Weak & Nonlinear Optics](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md), [`QCI-GXC` DFT Sec. 4.3 (`NDM` / Skyrmions / `MZMs`)](grassmannian-kohn-sham-dft-complex-plabic-vrc-paper.md), & [Quantum Causal Splat Nanoimaging & Jeffrey Kinematics](grassmannian-quantum-causal-splat-nanoimaging-surgical-graphrag-paper.md)
  - [Klein-Quadric Vector `Stratton–Chu` Diffraction & Symplectic–Bateman Yee `FDTD`](grassmannian-vector-stratton-chu-symplectic-bateman-fdtd-paper.md) & [Turner Models `-19a-19b-`: Scalar Optical Diffraction Reference Hierarchy](grassmannian-turner-models-19a-19b-optics-paper.md)

---

## Abstract

Standard electrical SPICE engines (`ngspice`, `LTspice`, `Xyce`) excel at lumped-element `RLC`/MOSFET Modified Nodal Analysis (MNA) for KiCad design reviews, yet they cannot natively represent **manifold-valued state variables** such as complex Grassmannian 2-planes $\mathrm{Gr}_{\mathbb{C}}(k,n)$, unrestricted Kohn–Sham spin-polarized product manifolds $\mathrm{Gr}_{\mathbb{C}}(N_\alpha, M) \times \mathrm{Gr}_{\mathbb{C}}(N_\beta, M)$, $3m$-channel `SchubertQFIM` kinetic decompositions ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$), nonlinear optical soliton-collision gates (`Fredkin`, `allOpticalLifStep`), carbon-based $d=6/15/100$ qudits, or multipartite entanglement witnesses (`CKW` 3-tangle and Werner conditional entropy).

Here we present a **license-verified build/buy specification** (preferring **MIT / BSD / Apache-2.0**) and deliver an initial working **Apache-2.0 Hybrid Grassmannian Multi-Physics Circuit Simulator** reusing `src/signals` across **Lean 4**, **Rust/PyO3**, and **Python/SymPy**, co-simulated live against **`ngspice-42` (Modified BSD core)**.

---

## 1. Executive Build/Buy Decision

**Recommendation: Hybrid `Adopt + Build` (Permissive `Apache-2.0` / `BSD-3-Clause` Stack).**

1. **Adopt `ngspice` (Modified BSD core, `apt install ngspice`)** as the external batch oracle for standard electrical subcircuits (`kicad-happy`'s `spice` skill, RC/LC/divider/PDN/EMC checks).
2. **Optionally adopt `gdsfactory/sax` (`Apache-2.0`, JAX/XLA)** for linear frequency-domain photonic S-parameter netlists.
3. **Do NOT fork** `BetterSPICE` (`AGPL-3.0 + Commons Clause`), `RSpice` (custom commercial-restricted `RSpice License v2.0`), `Xyce` (`GPL-3.0`), `OpenVAF` (`GPL-3.0`), or `photontorch` (`AGPL-3.0`) into our `Apache-2.0` `signals-numerical-adapter` crate.
4. **Build the core multi-physics MNA + Grassmannian stamp engine directly inside `signals-numerical-adapter` (`Apache-2.0`)**, reusing existing `Signals` Lean 4 proofs, Rust kernels (`lhat.rs`, `dft_plabic_vrc.rs`, `multipartite_entanglement.rs`), and SymPy/45-digit `mpmath` verification.

---

## 2. Verified Simulator Landscape & License Matrix (Checked 2026-12-22)

Every license below was verified directly from its upstream GitHub repository API metadata or `COPYING`/`LICENSE` file on 2026-12-22:

| Project | Lang | Verified License | Permissive (MIT/BSD/Apache-2.0)? | Key Capabilities | Build/Buy Verdict |
| :--- | :--- | :--- | :---: | :--- | :--- |
| **`ngspice`** (`ngspice/ngspice`) | C | **Modified BSD core** (MIT `sparse`, MPL-2.0 `osdi`, PD `xspice`; optional `KLU`/`tclspice`/`numparam` LGPLv2, `icm/table` GPLv2+) | **Yes (core)** | Industry-standard SPICE3f5, `kicad-happy` default, KLU solver (`ngspice-42`) | **ADOPT** (CLI co-sim oracle) |
| **`gdsfactory/sax`** | Python/JAX | **`Apache-2.0`** | **Yes** | Differentiable S-parameter photonic circuits on XLA | **ADOPT (optional)** (linear photonic S-params) |
| **`Voidheart88/splice`** | Rust | **`Apache-2.0`** | **Yes** | Compact Rust SPICE simulator (active, pushed 2026-12-19, small/young) | **Reference / Borrow MNA patterns** |
| **`Harnesser/tiny-spice-rs`** | Rust | **`Unlicense`** (public domain) | **Yes** | Minimal Rust MNA SPICE reference | **Reference only** |
| **`MoleSir/ycspice`** | Rust | **`MIT`** | **Yes** | Minimal Rust SPICE starter (pushed 2025-09) | **Reference only** |
| **`Xyce`** (`Xyce/Xyce`) | C++ | `GPL-3.0` | No (copyleft) | Large-scale MPI parallel SPICE | Reject as library dependency |
| **`OpenVAF`** (`pascalkuthe/OpenVAF`) | Rust | `GPL-3.0` | No (copyleft) | Verilog-A compiler (last pushed 2024-08) | Optional external compiler only |
| **`arwidcool/BetterSPICE`** | Rust/Tauri/WASM | `AGPL-3.0` + Commons Clause v1.0 | **No** | Live UI, KiCad/LTspice import, MCP server | **Reject** (forbids selling/SaaS/redistribution) |
| **`JaimeHW/RSpice`** | Rust/WebGPU | Custom `RSpice License v2.0` | **No** | Analog/RF + Verilog-A/AMS (restricted >250 emp or >$10M rev) | **Reject** (not OSI permissive) |
| **`flaport/photontorch`** | Python/PyTorch | `AGPL-3.0` | No (copyleft) | Time/freq photonic circuits (last pushed 2022-06) | Reject |
| **`LTspice`** | C++ (bin) | Proprietary freeware | No | Desktop GUI SPICE (Windows/macOS, Wine on Linux) | Optional user desktop tool |

---

## 3. Architecture of the Hybrid Grassmannian Circuit Simulator

```{mermaid}
flowchart TB
    KICAD["KiCad / GDSII / .kicad_vol Netlists\n(LHAT-v5, Semi-Dirac Apps 1–4, QCI-NCM)"]
    NG["ngspice-42 (Modified BSD)\nStandard RLC / PDN / EMC / DC-AC-Tran Oracle"]
    SAX["gdsfactory/sax (Apache-2.0, Optional)\nLinear Photonic S-Parameter Networks"]
    RUST["signals-numerical-adapter (Apache-2.0 Rust/PyO3)\ngrassmannian_circuit_sim.rs\n• MNA DC & Backward-Euler Transient Solver\n• Custom Multi-Physics Stamp Registry"]

    subgraph ExistingSignals["Reused Existing src/signals Modules"]
        LHAT["lhat.rs & Signals.SolitonBus\nLHAT-v1..v5, SA, RTD-NDR, PCM, Dicke N²,\nFredkin, 8-Row Adder, All-Optical LIF"]
        DFT["dft_plabic_vrc.rs & Signals.DFT\nQCI-GXC Spin-Polarized Kohn-Sham VRC DFT,\nCayley Retraction, McWeeny Purification"]
        QFIM["SchubertQFIM.lean\nGr_C(2,4) × Gr_C(2,4)^∨ & 3m-Channel\nF_μν = 4 g_FS^μν Kinetic Decomposition"]
        SD["Signals.Nanolithography\nSemi-Dirac Apps 1–3 (Klein, THz, ZT)\n& App 4 (MZM, Z₆, Gr_C(2,6), OAM d=100)"]
        MPE["multipartite_entanglement.rs\nCKW 3-Tangle (GHZ vs W), Werner S(A|O),\nDispersive Zero-Absorption Readout"]
        TEQ["tequila_simulator.rs & RustFastCircuit\nadd_swap (Fredkin), Rydberg Blockade, Kerr,\nCausal do(X), Sparse Plücker GHZ, QFIM QNG"]
        OPT["carbon_qc_tc.rs, polariton_spp.rs,\nsuperradiance.rs, & cannon_mask_cad.rs\n8 Optical-Amplification Device Papers"]
        QTT["quantum_trajectories.rs & quantum_causal_inference.rs\nQTT, Homodyne LO Lock, NDM/MZM/Skyrmions,\n& Quantum Jeffrey–Lüders Sensor Updates"]
        SIM3D["Integrated 3D & Multi-Domain Rust Simulators\nCoupledThermoMagneticReactorSim, FusionReactorSim3D,\nWakefieldReactorSim3D, FDTD, CP¹ MB, PTC/DTC, Gr₂₄ Bio"]
    end

    LEAN["Signals.GrassmannianCircuitSim (Lean 4)\nMachine-Checked Algebraic Invariants"]
    PY["sustainablefactory/grassmannian_circuit_sim.py\nSymPy + qci_grassmannian_dft.py + ngspice -b"]

    KICAD --> NG
    KICAD --> SAX
    KICAD --> RUST
    RUST --> LHAT
    RUST --> DFT
    RUST --> QFIM
    RUST --> SD
    RUST --> MPE
    RUST --> TEQ
    RUST --> OPT
    RUST --> QTT
    RUST --> SIM3D
    LEAN -. verifies .-> RUST
    PY <--> RUST
    PY <--> NG
```

---

## 4. Table of Grassmannians & Required Simulator Mechanics

| Manifold / Algebra | Real Dim / Plücker Coords | Simulator State Representation | Physical Mechanics Modeled | Owning `Signals` Module |
| :--- | :--- | :--- | :--- | :--- |
| **$\mathrm{Gr}_{\mathbb{R}}(1,2)$** | $1$ / $2$ | Slow-mode projection vector | Strong Mpemba orthogonal projection ($a_{2,\mathrm{hot}} = 0$) | `Signals.QuantumCausalInference` |
| **$\mathrm{Gr}_{\mathbb{C}}(2,4)$** ($\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$) | $8$ / $\binom{4}{2}=6$ | Complex 6-vector `Plucker6` | Lightcone causality, `Quantum Switch`, `Plücker–Madelung` soliton, `VRC` $x_X=-1$ | `Signals.SatoGrassmannian.SchubertQFIM`, `Signals.SolitonBus` |
| **$\mathrm{Gr}_{\mathbb{C}}(2,4)\times\mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$** | $16$ / $6+6$ | Primal + Hodge-dual pair | 6-channel Dual-Schubert `QFIM`, `iGPE` potential inversion, `Bresch–Desjardins` NS | `Signals.SatoGrassmannian.SchubertQFIM`, `Signals.NavierStokes` |
| **$\prod_{j=1}^{m}\mathrm{Gr}_{\mathbb{C}}(2,4)$** | $8m$ / $6m$ | $m$-sector `Plucker6` array | $3m$-channel `SchubertQFIM` ($m=1,2,3,4$ closure err $<10^{-12}$) | `SchubertQFIM.multi_sector_three_m_channel_qfim_decomposition` |
| **$\mathrm{Gr}_{\mathbb{C}}(2,6)$ (`GrC(2,6)`)** | $16$ / $\binom{6}{2}=15$ | 15-coord Plücker spinor | `RTG` Semi-Dirac Tier-3 qudit ($d=15$, $15^4 = 50{,}625$), `G-MGS` pairing | `Signals.Nanolithography`, `Signals.DFT` |
| **$\mathrm{Gr}_{\mathbb{C}}(2,10)$** | $32$ / $\binom{10}{2}=45$ | 45-coord Plücker spinor | `RPG` pentalayer graphene `FQAH`/`SC` topological waveguide host | `Signals.Nanolithography`, `Signals.DFT` |
| **$\mathrm{Gr}_{\mathbb{C}}(3,6)$** | $18$ / $\binom{6}{3}=20$ | Rank-3 minor vector | 3-photon Rydberg blockade saturation (`MPE-02`), 3D tensor splat volume | `Signals.MultipartiteEntanglement`, `Signals.Geometry` |
| **$\mathrm{Gr}_{\mathbb{C}}(N_\alpha, M)\times\mathrm{Gr}_{\mathbb{C}}(N_\beta, M)$** | $2(N_\alpha(M-N_\alpha)+N_\beta(M-N_\beta))$ | Dual-spin occupied orbitals | `QCI-GXC` unrestricted Kohn–Sham DFT, Cayley retraction, McWeeny purification | `dft_plabic_vrc.rs`, `Signals.DFT` |
| **$\mathrm{Gr}^+(2, d)$ ($d=6,15,100$)** | $2(d-2)$ | Positive Plücker chart | Phase-lased helical `N-LIG` OAM soliton qudits ($100^{10} > 2^{66}$) | `Signals.Nanolithography`, `Signals.Plabic` |
| **$\mathrm{Gr}_{\mathrm{res}}(\mathcal{H})$** | $\infty$ (truncated) | Tau-function / mode cutoff | Sato `KP-II` / `KdV` / `AKNS` multi-soliton PDE bus dynamics | `Signals.SatoGrassmannian` |

### 4.1 Coverage of Required Device & Entanglement Papers

1. **Semi-Dirac Apps 1–3** ([paper](grassmannian-semi-dirac-klein-transistor-hyperbolic-thz-thermoelectric-kicad-paper.md)): Ballistic Klein rectification (`R_Klein(10) = 101`), natural hyperbolic THz window (`tan^2 θ_canal = 1/4`, `C_THz = 9/11` across `400–800 GHz`), and orthogonal-axis `ZT` gain (`3.0×` example).
2. **Semi-Dirac App 4 & Carbon Qudits** ([paper](grassmannian-semi-dirac-topological-qudit-waveguides-phase-lasing-kicad-paper.md)): Etch-free `D_it` coherence gain (`100×`), monolithic `SPP` step height (`3100 nm` at `1550 nm`), `CP` rank-`R` compression (`20,000/3`), and strict 4-tier Hilbert hierarchy (`2^4 = 16 < 6^4 = 1,296 < 15^4 = 50,625 < 100^4 = 10^8`, `100^10 > 2^66`).
3. **Multipartite Entanglement** ([paper](grassmannian-multiphoton-entanglement-wormholes-nondestructive-entropy-siphoning-paper.md)): `CKW` 3-tangle dichotomy (`GHZ = 1.0`, `W = 0.0`), Werner conditional entropy crossing (`p* ≈ 0.747614, F* ≈ 0.810710`), non-destructive dispersive readout (`absorbed = 0 J`), and closed-loop Landauer Second Law (`Q_closed >= k_B T ln 2`).
4. **`LHAT-v5` & Spiking Soliton Bus** ([paper](grassmannian-lhat-v3-v4-v5-spiking-photonic-soliton-bus-paper.md)): `SA` bleaching, `RTD-NDR` negative conductance stamp, `PCM` contrast (`1000×`), Dicke `N²` (`10,000×`), `Fredkin` involution + Hamming conservation, 8-row full adder, and bounded all-optical `LIF`.

### 4.2 Coverage Matrix for the Eight Optical-Amplification Device Papers

All eight papers matching `optical amplification` under `docs/grass*` are now integrated via `run_optical_amplification_devices_audit()` (`py_optical_amplification_devices_audit`) and `Signals.GrassmannianCircuitSim.optical_amplification_devices_simulator_master`, reusing existing Lean 4 and Rust modules with zero duplicated formulas:

| # | Device Paper | Key Optical-Amplification & Device Mechanics Modeled | Reused Rust Module | Owning Lean Module |
| :---: | :--- | :--- | :--- | :--- |
| **1** | [`rGO-polyCBD`, `RTG`/`RPG`, `LCS`, & Time Crystals](grassmannian-rgo-polycbd-rtg-rpg-lcs-qc-time-crystals-paper.md) | `EMT` `ENZ` threshold (`f_ENZ ≈ 2.50%`), `2.001×` blue shift, `4 ns` `A-CNT` reset, `18.08 nm` `LCS`-`STED`, `RTG`/`RPG` flat-band narrowing | `carbon_qc_tc.rs` (`evaluate_carbon_qc_tc_audit`) | `Signals.CarbonMaterialsQCTC`, `Signals.TimeCrystals` |
| **2** | [`VortexVia`, `StarVortexVia`, `SHG-OPA`, & `AQM`](grassmannian-vortex-vias-shg-opa-aqm-nanolithography-kicad-paper.md) | Helical `VortexVia` OAM step (`ℓ+1`) & arc factor (`>1`), `AQM` 4-wire Kelvin `V²=u_P R` & `CBF` clamp (`< T_g=85°C`), `SHG-OPA` `4×`/`0.25×` & `Δk=2g` gate | `polariton_spp.rs` (`SecondHarmonicResonantOpaModel`) | `Signals.SolitonBus`, `Signals.DDF` |
| **3** | [`rGO-Vitrimer` Metamaterials, E-Paper, & Nanodiamond Displays](grassmannian-rgo-vitrimer-active-metamaterial-epaper-nanodiamond-displays-kicad-paper.md) | `400 nm` Nyquist pitch, Pauli-blocked `α=0`, `3×` `GTE` phase boost (`|r|²=1`), `C²=10⁻⁶` speckle, `25 ms` e-paper, `rGO-Bio-TPU` failsafe (`0.92`/`0`), `540 nm` `CNC` Bragg, `590 nm` `SHG`, `280 MHz` `NV` `ODMR` | `cannon_mask_cad.rs` (`rgo_*`, `gires_tournois_*`, `epaper_*`, `cnc_chiral_*`, `nanodiamond_shg_*`, `nv_diamond_odmr_*`) | `Signals.SolitonBus`, `Signals.EMT` |
| **4** | [Multi-Band `1550 nm` Photonics, `CNC` Repeaters, & `c-BAs` Homodyne](grassmannian-multiband-1550nm-photonics-cnc-repeaters-cbas-homodyne-kicad-paper.md) | `10 m` periodic `CNC` `χ²` boosters (`0 dB` net link loss over `10 km`), `c-BAs` Fresnel (`1089/9025 ≈ 12.07%`) vs. `1.5%` scarf taper, `590 nm` `NV` Purcell (`F_P ≈ 75.99`) | `grassmannian_circuit_sim.rs` | `Signals.SolitonBus` |
| **5** | [Superradiance, Superabsorption, `GSA`, Penrose, & Zel'dovich](grassmannian-superradiance-zeldovich-cw-lasers-paper.md) | Penrose extremal efficiency (`29.29%`), Zel'dovich `|R|² > 1`, Yang `EOD` ratio (`357/37 ≈ 9.65×`), classical `GSA` half-bleach | `superradiance.rs` (`evaluate_superradiance_and_zeldovich_audit`) | `Signals.Superradiance` |
| **6** | [`SHG-OPA`, Iodine Battery, `LHAT-v2`, & `Super-HPBH`](grassmannian-superradiant-superabsorptive-shg-opa-iodine-lhat-heatpump-paper.md) | `LHAT-v2` (`1,440 TB` raw / `960 TB` usable, `1.0×` recovery), iodine dark-state shelving (`>85%`), anti-Stokes `COP` (`N=20`), `Super-HPBH` (`COP_HP = 3.0525 < 5.55`) | `superradiance.rs` (`evaluate_shg_opa_iodine_lhat_heatpump_audit`) | `Signals.Superradiance`, `Signals.ActiveOptics` |
| **7** | [`LHAT-v1` `720 TB` Holographic Archival Tape](grassmannian-lhat-holographic-archival-tape-classical-quantum-kicad-paper.md) | `3,000×` mux (`2×5×10×30`), `720 TB` raw / `480 TB` usable, `100 ps` (`10 GHz`) canonical `VACNT` Kapitza reset (`carbon_qc_tc.rs` / `SolitonBus`), `635 nm` `QFT-RK` (`ΔT = 31.75–34.8°C < 60°C`) | `carbon_qc_tc.rs`, `grassmannian_circuit_sim.rs` | `Signals.SolitonBus` |
| **8** | [Polaritons & Surface Plasmon Polaritons (`SPP`)](grassmannian-polariton-spp-mechanics-paper.md) | Hopfield–Rabi anticrossing & exact inverse `g²` reconstruction, `SPP` `n_eff² > ε_d`, `Gr_C(2,4)` skin-depth duality `|ε_m|/ε_d = (1+χ)/(1-χ)` | `polariton_spp.rs` (`PolaritonHopfieldModel`, `SurfacePlasmonPolaritonModel`) | `Signals.Scattering`, `Signals.DDF` |

### 4.3 Do Polaritons & SPPs Matter More Than Quantum Trajectories and Turner Models `17a`/`17b` (UV/IR) in Circuit Simulations?

**Yes — dramatically more for practical circuit simulations**, with a sharp three-tier hierarchy (`stage_a_polariton_vs_qg_and_datacenter_hpc_bands_master`):

| Simulation Layer | Energy / Scale | Magnitude at `1550 nm` (`0.8 eV`) | Role in Circuit Simulation |
| :--- | :--- | :--- | :--- |
| **Polaritons & SPPs** ([paper](grassmannian-polariton-spp-mechanics-paper.md)) | `meV–eV` (`400–800 GHz`, `1550 nm`) | **$O(1)$** (`Ω_eff ~ 0.1–0.3 eV`, `n_SPP² > ε_d`, `κ_m/κ_d ~ 49×`) | **Primary (Mandatory)** — sets impedance, slow-light confinement, anticrossing gap, slot reflection, and Ohmic heating |
| **Open-System `QuantumTrajectories` (`MCWF` / Lindblad)** | `meV–eV` (loss `κ`, `T₁`, `T₂`) | $O(\kappa/\omega_0) \sim 10^{-5}\text{–}10^{-2}$ | **Secondary (Quantum Circuits)** — governs photon loss, `QND` readout fidelity, and decoherence |
| **Turner Models `17a` & `17b` (UV/IR Quantum Gravity)** ([blueprint](grassmannian-turner-models-17a-17b-formal-blueprint-paper.md)) | $M_P = 1.22 \times 10^{19}\text{ GeV}$ (UV) vs. $\Lambda_{\mathrm{IR}}$ (IR) | $(E/M_P)^2 \approx \mathbf{4.3 \times 10^{-57}} \ll \epsilon_{\mathrm{f64}} \approx 2.22 \times 10^{-16}$ | **Negligible** — `>40` orders of magnitude below IEEE-754 `f64` precision (and `GW170817` `|Δc|/c ≤ 3×10⁻¹⁵` bounds Lorentz violation) |

### 4.4 Telecom (`1550 nm`), Datacenter, & HPC Optical Bus Wavelengths + Parametric `CNC` Repeater Spacing (`{todo:n}` Resolved)

`standard_optical_bands()` integrates **10 canonical optical bands** spanning short-reach datacenter `SR`, `O-band` `CWDM4`/`FR4`/`DR4` HPC buses, `1550 nm` C-band telecom/soliton links, and `L-band` DCI:

| Wavelength (nm) | Photon Energy (eV) | Domain | Standard / Role |
| ---: | ---: | :--- | :--- |
| **`850`** | $1.459$ | Datacenter `SR` | `100G/400G/800G-SR` MMF VCSEL |
| **`980`** | $1.265$ | Optical pump | `EDFA` pump / short-reach experimental |
| **`1030`** | $1.204$ | `HPC` interposer | Yb-fiber / chip-scale optical bus |
| **`1271 / 1291 / 1311 / 1331`** | $0.975\text{–}0.932$ | Datacenter `CWDM4` | `CWDM4` / `FR4` `O-band` 4-lane WDM |
| **`1310`** | $0.946$ | `HPC` `O-band` bus | Zero-dispersion `O-band` `HPC`/`DR4` bus |
| **`1550`** | $0.800$ | Telecom C-band | Long-reach DCI & `N-LIG` soliton bus |
| **`1590`** | $0.780$ | Datacenter L-band | L-band coherent DCI / `HPC` pod link |

**Parametric `CNC` Repeater Spacing (`d_CNC = G_CNC,dB / α_dB/m`, `plan_cnc_periodic_repeaters`):**
Rather than hard-coding `{todo:n}` meters, maximum spacing is determined exactly by waveguide loss $\alpha_{\mathrm{dB/m}}$ and per-station `SHG-OPA` gain $G_{\mathrm{CNC,dB}}$ (with ceiling $17.25\text{ dB}$ from Dean et al. 2025), achieving exact zero net link attenuation:

| Run Length $L$ | Loss $\alpha$ (dB/m) | Gain Ceiling $G$ (dB) | Max Spacing $d_{\mathrm{CNC}}$ (m) | Stations $\lceil L/d_{\mathrm{CNC}} \rceil$ | Rationale |
| ---: | ---: | ---: | ---: | ---: | :--- |
| $10{,}000\text{ m}$ | $0.005$ | $0.05$ | **`10.0 m`** | `1,000` | Ultra-small $r_{\mathrm{sq}} \ll 1$, `QGT` reset |
| $10{,}000\text{ m}$ | $0.005$ | $0.50$ | **`100.0 m`** | `100` | Low-complexity R2R checkpoint grid |
| $10{,}000\text{ m}$ | $0.005$ | $12.00$ | **`2,400.0 m`** | `5` | Minimum station count (low-loss `N-LIG`) |
| $1{,}000\text{ m}$ | $0.500$ | $12.00$ | **`24.0 m`** | `42` | Conventional etched SiN/Si loss budget |
| $1{,}000\text{ m}$ | $0.500$ | $17.25$ | **`34.5 m`** | `29` | Dean et al. (2025) single-stage ceiling |

### 4.5 Laser Production Processes & Holographic / Nanolithography Devices (`nanolith|holo`, 5 Papers)

All five holographic and nanolithography laser production papers are verified via `laser_holo_nanolithography_devices_master` (`Signals.GrassmannianCircuitSim`), `run_laser_holo_nanolith_audit()` (`py_laser_holo_nanolith_audit`), and `sympy_laser_holo_nanolith_identities()`:

| # | Laser Production / Device Paper | Laser Process & Device Mechanics Modeled | Reused Rust / Lean Module |
| :---: | :--- | :--- | :--- |
| **1** | [Holographic `Gr_C(2,4)` Depth Recovery & Convergent Volumetric Imaging](grassmannian-holographic-imaging-depth-recovery-paper.md) | Axial variance inversion (`σ₃² = TrΣ₂D / R_depth = 5`), focal range tomography (`z_c² = 6,250`), crossed-beam axial precision (`τ_z > 2/σ_∥²`) | `Signals.DDF` (`recoverDepthVarianceSq`, `recoverFocalDepthSq`, `convergentCrossedAxialPrecision`) |
| **2** | [`LHAT-v1` `720 TB` Holographic Archival Tape](grassmannian-lhat-holographic-archival-tape-classical-quantum-kicad-paper.md) | `532 nm` Bragg write, `635 nm` `QFT-RK` selective erase (`ΔT = 31.75°C < 60°C`), `100 ps` canonical `VACNT` reset (`10 GHz`), `3,000×` mux (`720 TB` raw / `480 TB` usable) | `Signals.SolitonBus`, `carbon_qc_tc.rs` |
| **3** | [Pressed / Mask-Locked 1T-Parameter LLM on `LHAT` + LoRA Steering](grassmannian-pressed-llm-holographic-tape-soliton-qram-steering-kicad-paper.md) | `480` 1T-parameter models per `480 TB` cartridge, zero-HBM passive Bragg `MVM`, exact `N-LIG`/`B-LIG` LoRA residual (`Y - Wx = α v`), in-situ `635 nm` `QFT-RK` re-pressing | `Signals.SolitonBus.pressedLlmSteeredActivation` |
| **4** | [Holographic `405/532 nm` Carbon Nanolithography, `CVA6`/`Ibex` RISC-V, & Radical Recombination](grassmannian-riscv-holographic-nanolithography-kicad-paper.md) | `405/532 nm` STED (`w_STED = 2025/112 ≈ 18.08 nm < 20 nm`), `532 nm` `LCS` Bragg period (`167.30 nm`), volumetric DRC (`3 → 0` multi-flash `sp³` hazards), radical recombination (`-395` at 1 cycle vs. `+541 kJ/mol` at 10 cycles) | `cannon_mask_cad.rs` (`verify_volumetric_metric_interference_drc`), `Signals.Nanolithography`, `Signals.FireSuppression` |
| **5** | [`VortexVia` / `StarVortexVia`, `SHG-OPA`, & Kelvin+`CBF` `AQM`](grassmannian-vortex-vias-shg-opa-aqm-nanolithography-kicad-paper.md) | Helical `VortexVia` OAM step (`ℓ+1`) & arc factor (`>1`), `AQM` 4-wire Kelvin `V² = u_P R` & `CBF` clamp (`< T_g = 85°C`), `SHG-OPA` `21 mW` doubly-resonant write/readout pump | `Signals.SolitonBus`, `polariton_spp.rs` |
| **6** | [`LCS` Laser Compression Shock & `sp³` Nanodiamond Synthesis](grassmannian-rgo-polycbd-rtg-rpg-lcs-qc-time-crystals-paper.md) | `PET` endogenous-oxygen shock diamond (`15 GPa` < `25 GPa` pure hydrocarbon), `500:1` atomic-$\mathrm{H}$ plasma $sp^2/sp^3$ etch selectivity, `LCS` critical merging strain (`gap = 0`) | `Signals.SolitonBus`, `Signals.CarbonMaterialsQCTC`, `carbon_qc_tc.rs` |
| **7** | [Multi-Feedstock `CO₂`-Scrubbed Carbon & `rGO-polyCBD` / `P-CQD` Photonics](grassmannian-nanodiamond-2dhg-biodegradable-carbon-photonics-kicad-paper.md) | Negative-cost $\mathrm{CO}_2$-scrubbed carbon (`< $0/kg C`), Teal Carbon (`$1/3 / kg C`), `rGO-polyCBD` critical `ENZ` fill (`2.82/112.82`), `P-CQD` Purcell lifetime (`0.1 ns`) | `Signals.SolitonBus`, `carbon_qc_tc.rs` |

### 4.6 Quantum Trajectories, Nondestructive Measurement (`Signals.NonDestructive`), Homodyne Readout, & Quantum Jeffrey–Lüders Sensors

Integrated via `quantum_trajectories_ndm_homodyne_jeffrey_master` (`Signals.GrassmannianCircuitSim`) and `run_qtt_ndm_jeffrey_audit()` (`py_qtt_ndm_jeffrey_audit`), reusing existing Lean and Rust modules with zero duplication:

| # | Companion Paper / Section | Mechanics Integrated into Hybrid Circuit Simulator | Reused Rust / Lean Module |
| :---: | :--- | :--- | :--- |
| **1** | [Quantum Trajectories, Bohmian Weak & Nonlinear Optics](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md) | Plücker–Lindblad compression (`256/6 = 42.67×`), homodyne meridian/equator LO lock, Bell concurrence (`1.0`), Sharoglazova–Klaers evanescent osmotic speed vs. `v_S = 0`, Tirole `31 THz` time-slit fringe, Drori `3`-photon blockade (`-2π` vs. `-3π`), Kähler Bohm cushion | `quantum_trajectories.rs`, `Signals.QuantumTrajectories` |
| **2** | [`QCI-GXC` DFT Sec. 4.3: Polaritons, Plasmons, Skyrmions, `MZMs`, & `NDM`](grassmannian-kohn-sham-dft-complex-plabic-vrc-paper.md) | Skyrmion Pontryagin charge (`Q = 1`), Kitaev `p`-wave `MZM` topological band (`|μ| < 2|t|`), dispersive parity contrast (`2χ = 0.5`) with zero absorbed probe/signal energy (`Signals.NonDestructive`) | `dft_plabic_vrc.rs`, `Signals.DFT`, `Signals.NonDestructive` |
| **3** | [Quantum Causal Splat Nanoimaging, Surgical Sensors, & Jeffrey Kinematics](grassmannian-quantum-causal-splat-nanoimaging-surgical-graphrag-paper.md) | Soft partition shift `jeffrey_kinematic_update` (`0.38`) and coherent `Lüders–Plücker` update `quantum_jeffrey_plucker_kinematic_update` (`> 0.38`) for noisy homodyne/OCT/dispersive sensor telemetry | `quantum_causal_inference.rs`, `Signals.QuantumCausalInference` |

### 4.7 Coupled Multi-Physics MNA Stamp (`RTD-NDR` + `SA` → `mna_solve_dc`)

To close the gap between standalone `Signals` evaluators and the nodal MNA solver, `mna_solve_spiking_rtd_sa_node()` (`py_mna_solve_spiking_rtd_sa_node`) stamps `lhat::rtd_ndr_effective_conductance(g_pos, g_ndr)` directly in parallel with a saturable-absorber-modulated load `g_load * lhat::photonic_sa_transmission(...)` inside `mna_solve_dc`. Under above-saturation optical excitation (`i_pulse = 2 i_sat`) and negative differential resistance (`g_pos < g_ndr`), net load conductance shifts negative relative to the passive branch while remaining nodally solvable (`g_series + g_total_load > 0`), raising `v_node2` strictly above the passive divider operating point.

### 4.8 Already-Integrated 3D & Multi-Domain Rust Simulators (Clustered, Renumbered, & `tauri-web` Overlap Matrix)

A repository-wide scan (`rg -i 'simulat|3D' src/signals/numerical_adapter/src/`) plus the new optics/EM extensions identified **ten Apache-2.0 simulator families**. All ten are **already integrated** and smoke-verified inside `signals-numerical-adapter` and `signals-simultr` (`catalog.rs`, `server.rs`, `wasm_api.rs`). To guide DRY consolidation into **`signals-simultr`** (`tauri-web` + `wgpu` + `wasm32`), **`signals-tvtuner`**, and **`particlewavefluid`** (`19` React 19 + Vite 7 + Three.js simulators), we cluster and renumber them below (`A`–`D`):

| ID | Cluster | Existing Rust File | Struct / Entry Point(s) | Integration Status | Domain & Overlap Target (`signals-simultr` / `particlewavefluid`) |
| :---: | :--- | :--- | :--- | :---: | :--- |
| **`A1`** | **A. Circuit / Quantum / Soliton** | `tequila_simulator.rs` | `RustFastCircuit`, `simulate_circuit_msb`, `simulate_noisy_density_msb`, `simulate_quantum_trajectories_mcwf_msb` | **Integrated** (Sec. 3) | Sparse Plücker, `Fredkin`/`CSWAP`, Rydberg blockade, Kerr, causal `do(X)`, `QFIM` QNG → replaces JS toy logic in `quantumcircuitsim`, `oamsolitonsim` |
| **`A2`** | **A. Circuit / Quantum / Soliton** | `carbon_qc_tc.rs` | `simulate_rgo_polycbd_ptc_and_rtg_floquet_dtc`, `simulate_lhat_v2_shg_opa_and_qci_ncm_oam_mbr` | **Integrated** (Sec. 4.8) | Carbon `PTC`/`DTC` `k`-gap + `A-CNT` margin + `LHAT-v2` `SHG-OPA` recovery & `QCI-NCM` `MBR` → feeds `quantumfluidsim`, `longitudinallasersim` |
| **`B1`** | **B. 3D Thermo-Magnetic & Plasma** | `welding_3d.rs` | `CoupledThermoMagneticReactorSim` (`HyperbolicCattaneoGddfTem`), `simulate_3d_welding_joint` | **Integrated** (Sec. 4.8) | **3D Thermo-Magnetic (`thermo`):** `ThermalGaussianSplat3D` (`T_v = 448.15 K`, `T_decomp = 473.15 K`) + Halbach torques → backs `thermalloopsim`, `railheatsim`, `halbachlinearmotor` |
| **`B2`** | **B. 3D Thermo-Magnetic & Plasma** | `fusion_reactor_3d.rs` | `FusionReactorSim3D` (`FrcCylinder`, `TokamakTorus`, `MagneticMirror`) | **Integrated** (Sec. 4.8) | **3D Magnetic-Confinement Plasma:** Halbach + colliding plasmoids + neutron/breeding zones → authoritative Rust core for `frcfusionsim` |
| **`B3`** | **B. 3D Thermo-Magnetic & Plasma** | `wakefield_reactor.rs` | `WakefieldReactorSim3D`, `simulate_wakefield_reactor_audit` | **Integrated** (Sec. 4.8) | **3D Wakefield Plasma & `9`-ch Triple-Schubert `QFIM`:** Witness protons, `p-B11` yield proxy, betatron clock → pairs with `spacetieaccelerator`, `frcfusionsim` |
| **`C1`** | **C. Wave / Optics / Time-Crystal** | `time_crystals.rs` | `simulate_segal_2026_time_reflection_fdtd`, `simulate_ptc_floquet_k_gap`, `simulate_ctc_and_dtc_cp1_dynamics` | **Integrated** (Sec. 4.8) | **1D Yee Leapfrog `(D, B)` FDTD:** Optical time-reflection, momentum conservation, Floquet `PTC` $k$-gap & `DTC` $\mathbb{CP}^1$ → backs `waveinterferencesim`, `phasesignalsim` |
| **`C2`** | **C. Wave / Optics / Time-Crystal** | `superradiance.rs` | `simulate_grassmannian_maxwell_bloch_sit_and_enz`, `simulate_nv_superradiant_mean_field`, `simulate_superabsorption_*` | **Integrated** (Sec. 4.8) | **$\mathbb{CP}^1$/`ENZ` Maxwell–Bloch:** `2π` `SIT` `sech` solitons, `10×` `ENZ` Rabi boost, `NV⁻` maser & superabsorption → backs `longitudinallasersim`, `twistorspinortrainer` |
| **`C3`** | **C. Wave / Optics / Time-Crystal** | `stratton_chu_fdtd.rs` | `run_stratton_chu_fdtd_audit`, `run_stratton_chu_extensions_audit`, `run_e_rel_zero_ladder` | **Integrated** (Sec. 4.9) | **3D Vector `Stratton–Chu` & Bateman–Yee `FDTD`:** Klein-quadric $\mathcal{C}(p_F)=c\,\mathbf{E}\cdot\mathbf{B}$, Kottler/Franz (`1.40e-16`), square self-term, 2×2 CN–Bateman Drude/ENZ `ADE`, chiral `F_±`/`F_+`, `GL-8×8` (`3.95e-12`), & `QCI-GXC` (`2.18e-16`) → backs `waveinterferencesim`, `longitudinallasersim` |
| **`C4`** | **C. Wave / Optics / Time-Crystal** | `turner_model_19.rs` | `run_turner_model_19_audit` | **Integrated** (Sec. 4.9) | **Turner Models `-19a-19b-` Scalar Optics:** `Fraunhofer`/`FK`/`RS-I`/`RS-II`, $\tan^2(\theta/2)$ error law, chiral $\pi$-complementarity, 3-4-5 `DDF` visibility → backs `waveinterferencesim`, `amplitudegravitysim` |
| **`D1`** | **D. Bio-Circuit Oscillator** | `bio/repressilator_plabic_vrc.rs` | `Gr24RepressilatorSim` (`step_rk4`, `apply_crispri_jeffrey`) | **Integrated** (Sec. 4.8) | **Bio-Circuit on $\mathrm{Gr}_{\mathbb{C}}(2,4)$:** 3-gene repressilator RK4 Hill-ODE + `CRISPRi` Lüders–Jeffrey conditioning (`Klein` & `Stiefel` $<10^{-9}$) → standalone `signals-simultr` tab |

#### Clustered Feature Overlap Matrix (Paper, `tauri-web`, `wasm32`, & Companion Components)

| Feature Cluster | `sustainablefactory/` (Python/SymPy) | `signals/numerical_adapter` (Rust + PyO3) | `signals-tvtuner` (`tauri-web` + `wgpu` + `oxideav`) | `signals-simultr` (Planned, `Apache-2.0`) | `particlewavefluid` (`React 19 + Vite 7`, `19` Sims) | `ngspice-42` (Modified BSD) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **A. Circuit MNA / Quantum / Soliton** | SymPy proofs + test harness | `grassmannian_circuit_sim.rs`, `tequila_simulator.rs`, `lhat.rs`, `carbon_qc_tc.rs` | — (`Q_4` / McWeeny DSP only) | **Primary host** (IPC + `wasm32`) | Partial JS (`quantumcircuitsim`, `oamsolitonsim`, `quantumfluidsim`) → **replace via WASM** | **Oracle** (`RLC`, `.op`, `.tran`) |
| **B. 3D Thermo-Magnetic / Plasma / Fluid** | Validation scripts & `navier_stokes.py` | `welding_3d.rs`, `fusion_reactor_3d.rs`, `wakefield_reactor.rs`, `navier_stokes.rs` | — | **Primary host** (`wgpu` + `wasm32`) | Partial JS (`subwaysim2`, `frcfusionsim`, `thermalloopsim`, `railheatsim`, `ftlelabsim`, `halbachlinearmotor`) → **compare via `model-comparison.js`** | Thermal-analog RC only |
| **C. RF / SDR / Broadcast / Media** | `atsc.py` + `tests/test_atsc_*` | `atsc/` (`fec`, `bch`, `stitch`, `cmaf_demux`) | **Primary host** (`axum`, `nusb`, `oxideav`) | Reuse `server.rs` / `tauri_cmds.rs` shell only | — (`phasesignalsim` JS only) | — |
| **D. Wave / Optics / Time-Crystal / Gravity** | `superradiance.py`, `carbon_qc_tc.py`, `qci_grassmannian_dft.py`, **`stratton_chu_fdtd.py`**, **`turner_model_19.py`** | `time_crystals.rs`, `superradiance.rs`, `polariton_spp.rs`, `cannon_mask_cad.rs`, **`stratton_chu_fdtd.rs`**, **`turner_model_19.rs`** | `grassmann_tuner.wgsl` (`Plücker Q_4` shader) | **Primary host** (`wgpu` + `/api/sim/{stratton-chu,e-rel-ladder,turner-19}` + `wasm32`) | Partial JS (`waveinterferencesim`, `longitudinallasersim`, `sqgblackholesim`, `ddfblackholesim`, `amplitudegravitysim`, `twistorspinortrainer`) → **compare via WASM** | — |
| **E. Bio-Circuit (`Gr_C(2,4)` VRC)** | — | `bio/repressilator_plabic_vrc.rs` | — | Planned simulator tab | — | — |
| **F. UI / JSON Schema / Desktop Transport** | CLI / `pytest` / Jupyter Book | PyO3 (`maturin`) + C-ABI/`wasm32` | `axum` HTTP/WS + optional `tauri = "2"` | Copy `signals-tvtuner` shell + `wasm-bindgen` | **Already has** `51`-key `subwaysim2` & `19`-sim JSON Schemas + `model-comparison.js` | Batch CLI (`-b`) |

*See companion plan [signals-simultr-plan.md](signals-simultr-plan.md) and synthesis paper [grassmannian-signals-simultr-unified-platform-paper.md](grassmannian-signals-simultr-unified-platform-paper.md) for the exact DRY integration architecture across all six components.*

### 4.9 Vector `Stratton–Chu` (`C3`), Kottler–Franz, Drude/ENZ `ADE`, `E_rel → 0` Ladder, & Turner Models `-19a-19b-` (`C4`)

Both standalone optics/electromagnetics papers—[Klein-Quadric Vector `Stratton–Chu` Diffraction & Symplectic–Bateman Yee `FDTD`](grassmannian-vector-stratton-chu-symplectic-bateman-fdtd-paper.md) and [Turner Models `-19a-19b-`: Scalar Optical Diffraction Reference Hierarchy](grassmannian-turner-models-19a-19b-optics-paper.md)—are now directly wired into **`signals-simultr`** over both HTTP (`GET /api/sim/stratton-chu`, `GET /api/sim/e-rel-ladder`, `GET /api/sim/turner-19`) and WASM (`simultr_stratton_chu_fdtd_audit_json`, `simultr_e_rel_zero_ladder_json`, `simultr_turner_model_19_audit_json`):

| Capability | Lean 4 / Rust Source | Verified Check Figure | Complexity / Work to Error $\varepsilon$ |
| :--- | :--- | :--- | :--- |
| **3D `Stratton–Chu` + Hertzian dipole** | `Signals.VectorStrattonChu`, `stratton_chu_fdtd.rs` | `0.096%` `E`/`H`/near err, `4.0007×` $O(h^2)$ | $O(MP)$, work $O(\varepsilon^{-1})$ |
| **Open-aperture Kottler vs. Franz** | `integrate_kottler_open_aperture_3d`, `integrate_franz_potential_3d` | **`1.40e-16`** `E` / **`8.84e-16`** `H` (`12.48%` w/o rim) | $O(MP + M\|\partial S\|)$ |
| **Square-patch self-term extraction** | `squarePatchStaticSelfTerm` | `0.280550` (`99.45%` of equal-area disk) | $O(1)$ per diagonal patch |
| **2×2 CN–Bateman Drude/ENZ `ADE`** | `drude_enz_zero_and_passive`, `run_drude_enz_bateman_yee_1d` | `ω_ENZ=0.988686`, `Re ε_r=2.22e-16`, `3.545 → 0.253` | $O(N N_t)$, unconditionally passive |
| **Chiral `F_±` / pure `F_+` fast path** | `circular_wave_annihilates_fminus`, `integrate_chiral_plus_stratton_chu_3d` | `0.0` `F_-` residual, `0.0` `F_+` err | `2×` fewer integrals (single helicity) |
| **`E_rel → 0` ladder (`GL-8×8`, `QCI-GXC`)** | `run_e_rel_zero_ladder` (`py_e_rel_zero_ladder`: `7.78 ms`) | `GL-8×8` `3×3`: **`3.95e-12`**, `QCI-GXC`: **`2.18e-16`** | $O((\log\varepsilon^{-1})^2)$ / $O(1)$ if $\Delta F=0$ |
| **Turner `-19a-19b-` scalar optics** | `Signals.QuantumGravity.Model19`, `turner_model_19.rs` | `tan²(θ/2)` err `1.11e-16`, `V(3/5)=4/5`, `19a=0.0%` vs `19b=81.6%` at $\Delta S=\pi/2$ | $O(1)$ per screen sample |

*(Python statement & branch coverage across `stratton_chu_fdtd.py` and `turner_model_19.py`: **`116/116` statements, `4/4` branches = `100%`**, `46/46` `pytest`.)*

---

## 5. Phased Implementation Roadmap & Epistemic Boundaries

- **Phase 1 (Complete):** Idempotent `scripts/install_ngspice.sh` (`ngspice-42` with KLU), Lean 4 master contract (`Signals.GrassmannianCircuitSim`), Apache-2.0 Rust MNA + multi-physics stamp audit (`grassmannian_circuit_sim.rs`), SymPy proofs, and live `ngspice -b` co-simulation parity tests.
- **Phase 2 (Complete — `grassmannian_circuit_sim_ext.rs`):** Pure-Rust sparse `CSC` MNA solver (`1,000`-node ladder, `nnz = 2,998`, density `0.300%`, max err **`1.688e-13`**, O(N) zero-fill-in Thomas fast path), SPICE netlist parser subset (`.op`/`.dc`/`.ac`/`.tran`, `.subckt`/`.ends`, `R/C/L/V/I/X`, SI + unit suffixes e.g. `10pF`/`10nH`/`4.7kohm`; `C`/`L` counted as reactive metadata in DC mode, verified live against **`ngspice-42`** on a `9 V` `.subckt` bridge: `n1 = 9.0 V`, `n2 = 4.5 V`), and adaptive `BDF2` stiff ODE integrator (`RC` rel err **`8.90e-6`** in `321` steps; `RTD-NDR` limit-point stable at `0.220035 V`).
- **Phase 3 (Complete — `grassmannian_circuit_sim_ext.rs` & `signals-simultr`):** Permissive Apache-2.0 linear photonic 2-port S-parameter Redheffer star-product engine (`MZI` unitarity err **`0.0`**, bar `1.0`, cross **`3.75e-33`**, `10 m` `CNC`-compensated fiber link $|S_{21}|^2 = \mathbf{1.0000000000000002}$), batched `3m`-`SchubertQFIM` sweep (`1,024` evals, max closure residual **`8.882e-16`**), and live WASM/HTTP exports (`simultr_circuit_sim_phase23_audit_json`, `simultr_spice_solve_dc_json`, `GET /api/sim/circuit-phase23`) bundled into the **`454K` `signals_simultr_bg.wasm`**. *(Optional future enhancement: external `gdsfactory/sax` XLA S-parameter import & `wgpu` compute dispatch for `> 10^6`-point sweeps.)*
- **Epistemic Boundary:** Matching `ngspice` on lumped `RLC`/divider/`.subckt` circuits verifies numerical correctness of the MNA/sparse/SPICE solver; physical validation of `480`-layer `LHAT-v5` crosstalk, Semi-Dirac `D_it` suppression, `QCI-GXC` barrier accuracy, and cryogenic `QND` backaction remains quarantined in `Signals.Pending`.

### 5.1 Phase 4 — Accuracy & Performance Hardening Plan (Baseline Audit: 2026-12-24)

Live release-mode PyO3 profiling established the baseline hotspots and numerical gaps:

| Baseline Benchmark / Metric | Measured Baseline | Identified Accuracy / Performance Gap |
| :--- | ---: | :--- |
| `py_circuit_sim_phase23_audit` | `0.14 ms` min / `0.20 ms` avg | `bdf2_rc` uses `BDF2 - BDF1` error (`sqrt`), taking `321` steps for `tol = 1e-4` (`>5×` oversampled) |
| `rtd_ndr_dc_residual` (`t = 6 ns`) | `-3.301e-3` | Mid-transient stop; Newton residual `\|f(v)\|` not exposed or verified against steady-state root |
| `CscMatrix::solve` (non-tridiagonal) | Dense $O(N^3)$ fallback | Any single `VoltageSource` or bridge resistor disables the $O(N)$ Thomas path (`O(N²)` RAM) |
| SPICE parser reactive devices | `C`/`L` metadata only | No complex `.ac` frequency-domain stamp ($i\omega C$, $1/i\omega L$); rejects `1e-3k` & Unicode `Ω` |
| `py_stratton_chu_fdtd_audit` | `2.89 ms` min / `3.35 ms` avg | Yee inner loops recompute `idx3(i,j,k,n)` `7×` per cell |
| `py_e_rel_zero_ladder` | `7.43 ms` min / `9.36 ms` avg | `helmholtz_green_grad_prime` recomputes `sqrt`/`sin`/`cos` `2×` per patch |

**Completed Results (`P4-1`–`P4-5`, All Verified):**
1. **`P4-1` — `TR-BDF2` Adaptive RC Integrator (`integrate_tr_bdf2_adaptive_rc`):** **`321 → 36` steps (`8.92×` fewer steps!)**, `rel_err = 4.57e-5` (`tol = 1e-4`).
2. **`P4-2` — `RTD-NDR` Newton Residual & Settled DC Equilibrium (`integrate_bdf2_rtd_ndr_with_residual`):** max Newton residual **`9.95e-15`**, settled DC residual **`5.74e-15`** (`5.75×10¹¹×` drop from mid-transient `-3.301e-3`).
3. **`P4-3` — Pure-Rust Sparse `BTreeMap` `LU` Solver (`CscMatrix::solve`):** eliminates the $O(N^3)$ dense fallback (`41×41` non-tridiagonal voltage-source ladder, `nnz = 120`, max error **`0.0`**).
4. **`P4-4` — Complex `.ac` SPICE Solver (`solve_spice_ac_netlist`) + Scientific/Unicode Suffixes:** parses `1e-3k`, `4.7kΩ`, `1.5e2u`; at $f_c = 159.154943\text{ Hz}$ on an RC low-pass filter gives **`-3.0102999566398116 dB`** and **`-45.0°`**, verified live against **`ngspice-42` `.ac`**.
5. **`P4-5` — Fused `helmholtz_green_and_grad_prime` & Stride-Hoisted 3D Yee Loops:** `py_stratton_chu_fdtd_audit` **`2.89 → 2.72 ms`** min (`3.35 → 3.09 ms` avg, **`-7.8%`**); `py_e_rel_zero_ladder` **`7.43 → 7.14 ms`** min (`9.36 → 8.20 ms` avg, **`-12.4%`**). *(Note: `py_circuit_sim_phase23_audit` stayed `0.14 → 0.18 ms` min due to the new `BTreeMap` sparse LU replacing dense elimination on the small `4×4` `.subckt` divider—net memory/scaling win for large non-tridiagonal netlists.)*

### 5.2 Cross-Algorithm Relative Accuracy & Performance Benchmarks (Live Rust/PyO3 vs. `ngspice-42`, 2026-12-24)

Measured directly against the compiled release-mode `signals_numerical_adapter` PyO3 wheel (`30–100` repetitions) and live `ngspice-42` batch CLI oracle (`10` repetitions):

#### A. Rust/PyO3 Kernel Latency

| Kernel / Suite | `min` (ms) | `p50` (ms) | `avg` (ms) | Workload Included |
| :--- | ---: | ---: | ---: | :--- |
| `py_mna_solve_divider_dc` | **`< 0.001`** | `< 0.001` | `< 0.001` | Exact 2-node MNA DC divider |
| `py_turner_model_19_audit` | **`0.002`** | `0.002` | `0.003` | `C4`: `Fraunhofer`/`FK`/`RS-I`/`RS-II`, $\tan^2(\theta/2)$, chiral slip, `DDF` |
| `py_phase4_accuracy_perf_audit` | **`0.049`** | `0.053` | `0.053` | `TR-BDF2` (`36` steps), `RTD-NDR` (`800 ns`), `41×41` sparse LU, `.ac` RC |
| `py_stratton_chu_extensions_audit` | **`0.127`** | `0.143` | `0.151` | Kottler vs. Franz, self-term, Drude/ENZ `ADE`, chiral `F_+` |
| `py_circuit_sim_phase23_audit` | **`0.140`** | `0.208` | `0.205` | `1,000`-node CSC, `.subckt`, `BDF2` (`321` steps), Redheffer, `1,024` `QFIM` |
| `py_stratton_chu_fdtd_audit` | **`3.033`** | `3.518` | `3.665` | 4-regime EM 2-form, SI, 1D Yee, Hertzian `n=8/16`, `24³` Yee `NFFFT` |
| `py_e_rel_zero_ladder` | **`6.716`** | `8.515` | `8.485` | All 5 ladder methods (`24³×40`, `30³×56`, `n=8/16`, Rich., `GL-8×8` `1×1`/`3×3`, `QCI-GXC`) |

#### B. Live Rust/PyO3 SPICE vs. `ngspice-42` Batch CLI Oracle

| Test Circuit | Rust/PyO3 (`min` / `p50`) | `ngspice-42` CLI (`min`) | Wall-Clock Ratio* | Relative Diff vs. `ngspice-42` |
| :--- | ---: | ---: | ---: | ---: |
| **DC `.subckt` bridge (`9 V` → `4.5 V`)** | **`0.0049 ms`** / `0.0055 ms` | `6.69 ms` | `1,371×`* | **`0.00e+00`** |
| **AC RC low-pass ($f_c = 159.15\text{ Hz}$)** | **`0.0015 ms`** / `0.0016 ms` | `7.01 ms` | `4,832×`* | **`2.66e-08`** (6-digit stdout rounding) |

*\*Benchmark caveat: `ngspice-42` was invoked as a batch CLI subprocess (`-b` + temp file I/O), so process startup dominates over `ngspice`'s internal solve time (`~1 ms`) on tiny circuits. In-process Rust/PyO3/WASM avoids that overhead completely.*

#### C. Relative Accuracy & Scaling Summary

| Algorithm Family | Relative Error / Residual | Scaling / Key Trade-off |
| :--- | :--- | :--- |
| **Sparse `CSC` `1,000`-node ladder (`nnz=2,998`, `0.30%`)** | **`1.688e-13`** | $O(N)$ zero-fill-in Thomas fast path |
| **Sparse `BTreeMap` LU (`41`-node V-source bridge, `nnz=120`)** | **`0.000e+00`** | Zero dense $N \times N$ allocation |
| **Adaptive `BDF2–BDF1` RC (`321` steps)** | `8.900e-06` | `8.92×` more steps than `TR-BDF2` |
| **Adaptive `TR-BDF2` RC (`36` steps)** | **`4.573e-05`** | **`8.92×` fewer steps** at `tol = 1e-4` |
| **`RTD-NDR` `BDF2`+Newton (`800 ns`)** | Newton **`9.955e-15`**, DC **`5.738e-15`** | Stiff cubic NDR settled to equilibrium |
| **Photonic Redheffer `MZI` / `CNC 10 m`** | Unitarity **`0.000e+00`**, $\|S_{21}\|^2-1$ = **`2.220e-16`** | Exact energy conservation / compensation |
| **Batched `3m`-`SchubertQFIM` (`1,024` evals)** | **`8.882e-16`** | Linear $O(m \cdot n_{\mathrm{pts}})$ |
| **EM 2-form Klein quadric / Love / SI $Z_0$** | **`0.0e+00`** / **`0.0e+00`** / **`0.0e+00`** | Exact algebraic / SI 2019 closure |
| **1D Yee magic $S=1$ / dispersion (`16→32 ppw`)** | **`1.266e-14`** / **`4.0072×`** | Exact zero dispersion at $S=1$; $O(\Delta z^2)$ |
| **3D `Stratton–Chu` Hertzian (`n=8 → 16`)** | `3.840e-03 →` **`9.600e-04`** (**`4.0007×`**) | $O(h^2)$ midpoint; work $O(\varepsilon^{-1})$ |
| **3D Yee `NFFFT` `24³` (PEC, `40` steps)** | `6.668e-01` (far `KQ = 8.014e-07`) | $O(N^4 + MP)$; wall/dispersion limited |
| **3D Yee + 1st-order Mur + scalar $k_{\mathrm{yee}}$ (`30³`)** | `9.479e-01` | Oblique Mur + cubic anisotropy floor |
| **3D Yee + `CFS-CPML` + `16 ppw` + $Z_{\mathrm{Yee}}$ (`32³`)** | **`5.697e-01`** (`far KQ = 5.994e-10`) | **`+39.88 dB` reflection drop** (`-16.65 → -56.53 dB`); **`1.66×` lower `E_rel` vs. Mur**; `E_z = 0.99999999999999` |
| **Chiral `F_±` midpoint (`n=8` / `n=16`)** | `3.508e-02` / `1.730e-03` | No $\varepsilon,\mu,\omega$; $O(P^{-1})$ |
| **Richardson $O(h^4)$ `(4 F₁₆ - F₈)/3`** | **`1.084e-04`** | `1.25×` of `n=16` cost; work $O(\varepsilon^{-1/2})$ |
| **Chiral `F_±` + `GL-8×8` (`1×1=384` / `3×3=3,456`)** | `3.071e-05` / **`3.946e-12`** | Work $O((\log\varepsilon^{-1})^2)$ (exponential) |
| **`QCI-GXC` residual (`ΔF=0` / `ΔF=1%`)** | **`2.180e-16`** / **`9.263e-13`** | $O(1)$ if `ΔF=0`; sparse $O(MP_\Delta)$ |
| **Open-aperture no-rim / Kottler vs. Franz (`E`/`H`)** | `1.248e-01` / **`1.397e-16`** / **`8.836e-16`** | Rim term drops error **`8.93×10¹⁴×`** |
| **Pure-helicity chiral `F_+` vs. dual `F_±`** | `F_-` = **`0.0e+00`**, err = **`0.0e+00`** | **`2×` fewer integrals** (circular wave) |
| **Turner `-19a-19b-` $\tan^2(\theta/2)$ / $\pi$-comp / $\mathcal{V}(3/5)$** | **`1.110e-16`** / **`2.220e-16`** / **`0.8`** | $O(1)$ per screen sample |

**Primary Bottleneck Update (CPML Completed):** Replacing 1st-order Mur with a **6-cell Roden–Gedney 3D `CFS-CPML`** (`run_3d_yee_cpml_core`, `py_cpml_3d_benchmark()`) cuts wall reflection by **`+39.88 dB`** (`-16.65 dB → -56.53 dB`, `9,729×` lower reflected power), drops the far-field Klein-quadric residual **`1,337×`** (`8.014e-7 → 5.994e-10`), reaches **`0.999999999999986`** pure $E_z$, and with Taflove's parameter-free $Z_{\mathrm{Yee}}$ scaling (`H * Z_yee`) + `16 ppw` reduces `E_rel` from `94.8%` (Mur) to **`57.0%`** (`1.66×`). Pushing pure 3D Yee below `< 1%` on the tiny `1.27%` `1/r²` on-axis component requires higher resolution (`≥ 32 ppw`, `wgpu` offload) and/or 3D anisotropic `Z_yee(θ,φ)` correction.

### 5.3 Can Our `OSID` Models (`QCI-OSID` / `G-SHP-OSID`) Improve Accuracy or Performance Here?

**Yes — selectively and dramatically on inverse, noisy-derivative, and multi-sweep tasks; no on raw single-pixel phase ambiguity or already-known forward operators.** Directly grounded in our four companion `OSID` papers:

| Task in This Stack | Does `OSID` Help? | Mechanism & Cited Evidence | Quantitative Gain / Honest Limit |
| :--- | :---: | :--- | :--- |
| **Unknown circuit / material ID** (`RTD-NDR` $g_1,g_3,g_5$, Drude/ENZ $\omega_p,\gamma$, `RLC`) | **Yes (major)** | Derivative-free weak-form `G-SHP-OSID` (polynomial B-splines $\tau_m(u)=u^m(1-u)^2$ + $\sin^4$ weights + `CPQR`) — [Sato/NS/Yoshida/`OSID`](grassmannian-sato-kp2-akns-navier-stokes-yoshida-splat-osid-paper.md) (L. 99, 117), [3+1D GR/`OSID`](grassmannian-g-shp-osid-3p1d-gr-collapse-yoshida-acceleration-paper.md) (L. 33, 147, 169) | **`31.3×–824×`** lower noisy error vs. strong-form FD; **`52.7×–53.3×`** sweep speedup & **`25×`** Landauer heat reduction vs. 25-run `RK4` sweeps |
| **Noisy `TIE` / `iGPE` phase retrieval** (Methods 2 & 6) | **Yes (major)** | Discrete-adjoint IBP $\langle\hat{W}_s f,\Delta_h\Phi\rangle=\langle\Delta_h(\hat{W}_s f),\Phi\rangle$ transfers $\partial_t\rho, \partial_x^2\sqrt{\rho}$ off noisy detector frames — [3+1D GR/`OSID`](grassmannian-g-shp-osid-3p1d-gr-collapse-yoshida-acceleration-paper.md) (L. 33) | Existing PDE benchmarks achieve **`65.5×`** on 1D `NSK` $\rho_{xxx}$ ([Sato/NS/Yoshida/`OSID`](grassmannian-sato-kp2-akns-navier-stokes-yoshida-splat-osid-paper.md), L. 99) and **`0.0082%`** noiseless on 3+1D GR collapse (L. 33); direct `TIE`/`iGPE` noisy benchmarks not yet measured |
| **3D Yee / stiff dynamics pruning & mode selection** | **Yes (moderate–major)** | Mahalanobis-pruned `Splat3D` (`Q_Σ ≤ 20`, [3+1D GR/`OSID`](grassmannian-g-shp-osid-3p1d-gr-collapse-yoshida-acceleration-paper.md) L. 33 & [Sato/NS/Yoshida/`OSID`](grassmannian-sato-kp2-akns-navier-stokes-yoshida-splat-osid-paper.md) L. 117), Lehmer–Mpemba slow-mode projection, & rank-lifted `PlabicGrKNSolver` ($m \le 3$, [Multi-Channel `G-SHP-OSID`](grassmannian-multi-channel-schubert-qfim-rank-lift-g-shp-osid-simulators-paper.md) L. 59–68, 130) | **`1.88×–4.57×`** voxel pruning; **`100×`** larger explicit $\Delta t$ on stiff modes; avoids $\binom{m}{2}$ cross-sector penalty |
| **Known forward `Stratton–Chu` / `MNA` / `AC` / `TR-BDF2`** | **No** | Operator coefficients are already known; `CPQR` identification adds overhead | Direct `GL-8×8` (`3.95e-12`), sparse `CSC` Thomas (`1.69e-13`), & `TR-BDF2` (`36` steps at `tol = 1e-4`) remain optimal |
| **Raw single-pixel $I(t)$ phase retrieval** | **No** | Zero-one law ([`QCI-OSID`](grassmannian-quantum-causal-one-shot-system-identification-paper.md), L. 24, 273) assumes linearly parameterized analytic operators on state data, not modulus-only $\|u(t)\|^2$ | Cannot break gauge / Blaschke ambiguity; single-mode probes also lie in $\mathcal{F}_{\mathrm{deg}}$ |
| **Sharp metallic corners / discontinuous `ENZ` slots** | **Partial** | Smooth `Splat3D` Galerkin (`0.66%–2.69%` err) misses singular edges | Full-wave 3D `CFS-CPML` Yee remains required for the geometry; `OSID` extracts effective $(\omega_p, \gamma)$ from its snapshots |

*(Epistemic boundary: per `GShpOsidSimulatorsPendingBoundary` and `OneShotQuantumSysIdPendingBoundary`, hardware-in-the-loop noisy `OSID` speedup and cyclic Landauer heat reductions remain `Pending` physical validation.)*

---

## 6. Reproducible Validation Commands

```bash
# 1. Install ngspice (idempotent; Modified BSD core)
bash scripts/install_ngspice.sh

# 2. Lean 4 master circuit-simulator verification
cd src/signals && lake build Signals.GrassmannianCircuitSim Signals

# 3. Rust unit tests (7 tests) + PyO3 extension rebuild
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib grassmannian_circuit_sim::tests
cd src/signals/numerical_adapter && VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp maturin develop --release --features extension-module

# 4. SymPy + PyO3 + live ngspice-42 co-simulation parity suite (19 tests incl. Phase 2/3 & .subckt)
/home/appuser/.venv/bin/pytest -v tests/test_circuit_sim_phase23_pyo3.py tests/test_grassmannian_circuit_sim_sympy_pyo3.py

# 5. signals-simultr server (10 clusters) + WASM exports (C3/C4, E_rel->0 ladder, & Phase 2/3)
cargo test --manifest-path src/signals-simultr/Cargo.toml --features "server sqlite media arrow hdf5 vortex"
cargo test --manifest-path src/signals-simultr/Cargo.toml --features wasm --lib wasm_api::tests
wasm-pack build --target web --release --out-dir src/particlewavefluid/src/subwaysim2/public/wasm/signals-simultr src/signals-simultr --no-default-features --features wasm
node --test src/particlewavefluid/src/subwaysim2/src/lib/signalsWasmParity.test.js src/particlewavefluid/src/subwaysim2/src/lib/detectorModelRanking.test.js

# 6. Vector Stratton-Chu & Turner Models -19a-19b- (100% branch coverage)
/home/appuser/.venv/bin/pytest -q --cov=sustainablefactory.stratton_chu_fdtd --cov=sustainablefactory.turner_model_19 --cov-branch tests/test_stratton_chu_fdtd_sympy_pyo3.py tests/test_turner_model_19_sympy_pyo3.py

# 7. Quick live latency & accuracy benchmark across all PyO3 kernels (Sec. 5.2)
/home/appuser/.venv/bin/python -c "import time, signals_numerical_adapter as s; [print(f'{n:34s} {min((lambda:(a:=time.perf_counter(),f(),time.perf_counter()-a)[2])() for _ in range(10))*1000:6.3f} ms') for n,f in [('py_turner_model_19_audit',s.py_turner_model_19_audit),('py_phase4_accuracy_perf_audit',s.py_phase4_accuracy_perf_audit),('py_stratton_chu_extensions_audit',s.py_stratton_chu_extensions_audit),('py_circuit_sim_phase23_audit',s.py_circuit_sim_phase23_audit),('py_stratton_chu_fdtd_audit',s.py_stratton_chu_fdtd_audit),('py_e_rel_zero_ladder',s.py_e_rel_zero_ladder)]]"

# 8. Markdown math/table hygiene
python3 tools/fix_markdown_table_math_pipes.py --file docs/grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md --report .tmp/hybrid-sim-pipes.json
python3 tools/fix_markdown_display_math_spacing.py --file docs/grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md --report .tmp/hybrid-sim-spacing.json
git diff --check
```

---

## 7. Glossary of Acronyms

```{glossary}
BDF2
   Second-order Backward Differentiation Formula stiff ODE integrator.

CKW
   Coffman–Kundu–Wootters multipartite entanglement monogamy inequality.

CBF
   Control Barrier Function thermal safety clamp ($T < T_g = 85^\circ\text{C}$).

CWDM4
   Coarse Wavelength-Division Multiplexing 4-lane O-band (`1271/1291/1311/1331 nm`) datacenter standard.

DCI
   Data Center Interconnect long-reach coherent optical link (`1550 nm` / `1590 nm`).

ENZ
   Epsilon-Near-Zero optical dispersion regime ($\operatorname{Re}\varepsilon \approx 0$).

GTE
   Gires–Tournois Etalon phase-multiplying resonant cavity mirror.

HPC
   High-Performance Computing optical bus interconnect (`1030 nm`, `1310 nm`).

KLU
   Sparse direct LU linear solver tailored to circuit MNA matrices.

LCS
   Laser Compression Shock (`532 nm`) uniaxial strain-locking process.

LHAT
   Lignin-Vitrimer Holographic Archival Tape (`LHAT-v1`..`LHAT-v5`).

LIF
   Leaky Integrate-and-Fire spiking neuron model.

MNA
   Modified Nodal Analysis circuit formulation combining node voltages and voltage-source branch currents.

MZM
   Majorana Zero Mode topological qubit carrier ($d=2$).

NDM
   Non-Destructive Measurement (`Signals.NonDestructive`, zero absorbed probe/signal energy).

OAM
   Orbital Angular Momentum spatial multiplexing mode / carbon qudit basis ($d=100$).

PDN
   Power Distribution Network impedance analysis.

QCI-GXC
   Quantum Causal Inference Grassmannian Exchange-Correlation Kohn–Sham DFT.

QFIM
   Quantum Fisher Information Metric ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$).

QFT-RK
   Photo-assisted transesterification selective erase beam (`635 nm`).

QGT
   Quantum Geometric Tensor (reset at periodic `CNC` checkpoints).

QND
   Quantum Non-Demolition dispersive readout.

QTT
   Quantum Trajectory Theory (`MCWF` / Lindblad unravelings).

RIE
   Reactive-Ion Etching (avoided via etch-free Semi-Dirac confinement).

SHG-OPA
   Second-Harmonic Resonant Optical Parametric Amplification.

SPP
   Context-dependent: **Surface Plasmon Polariton** (bound electromagnetic surface wave on a conductor/dielectric interface) in Section 4.2/4.3, or **Spiral Phase Plate** ($h_{\mathrm{SPP}} = \ell\lambda / (n - 1)$) in Semi-Dirac App 4 / Section 4.1.

SR
   Short-Reach multimode datacenter optical standard (`850 nm` VCSEL).

STED
   Stimulated Emission Depletion sub-diffraction lithography (`405/532 nm`, `18.08 nm`).

VACNT
   Vertically Aligned Carbon Nanotube thermal-quench cladding (`100 ps` canonical reset).

VRC
   Complex Plabic Vector-Relation Configuration ($(V, K)$ with $V K^\top = 0$).
```

### Scholarly References & Metadata

1. **Coffman, V., Kundu, J., & Wootters, W. K. (2000).** *Distributed entanglement*. *Phys. Rev. A* 61, 052306.
2. **del Rio, L., Åberg, J., Renner, R., Dahlsten, O., & Vedral, V. (2011).** *The thermodynamic meaning of negative entropy*. *Nature* 474, 61–63.
3. **Shao, Y., et al. (2024).** *Semi-Dirac fermions in a topological metal*. *Phys. Rev. X* 14, 041057.
4. **ngspice Team (2026).** *ngspice — Open Source Spice Simulator* (`Modified BSD` core). `https://ngspice.sourceforge.io`.

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Build/Buy Specification & Architecture for a Hybrid Grassmannian Multi-Physics Circuit Simulator",
  "author": { "@type": "Person", "name": "Wes Turner" },
  "dateModified": "2026-12-22"
}
```
