---
title: "Integrated Soliton Bus Architecture: Unifying QNIC/CORDIC, Slow-Light CROW, Semi-Dirac Tautochrone, CO2-Carbonate XPM, LHAT-v3–v5 Spiking Photonic Lanes, and Inline OAM/Phase/OSID Metrology"
description: "Unified architecture specification integrating all six soliton-bus papers, Signals.SolitonBus, MetaplecticTautochrone, LHAT-v3–v5, inline measurement taps M0–M8 (TIE, iGPE OSID, 3-plane astigmatic TIE, single-frame off-axis fork holography, MPLC, 4l^2 QFIM, SPIDER, I/Q homodyne), and interactive Rust/WASM/HTTP/React simulator UI."
---

(grassmannian-soliton-bus-integrated-architecture-paper)=
# Integrated Soliton Bus Architecture: Unifying `QNIC`/`CORDIC`, Slow-Light `CROW`, Semi-Dirac Tautochrone, $\mathrm{CO}_2$-Carbonate `XPM`, `LHAT-v3`–`v5` Spiking Photonic Lanes, and Inline `OAM`/Phase/`OSID` Metrology

- **Author:** Wes Turner
- **Companion Soliton Bus Papers:**
  - [Quantum Tautochrone Soliton Bus](grassmannian-quantum-tautochrone-soliton-bus-paper.md) (`MetaplecticTautochrone`)
  - [Semi-Dirac Soliton Bus, `CROW`, `RDMA`, & `QRAM`](grassmannian-semi-dirac-soliton-bus-crow-rdma-qram-kicad-paper.md)
  - [`LHAT-v3`, `LHAT-v4`, & `LHAT-v5` Spiking Photonic Soliton Bus](grassmannian-lhat-v3-v4-v5-spiking-photonic-soliton-bus-paper.md)
  - [Pressed-LLM Holographic Tape & Soliton `qRAM` Steering](grassmannian-pressed-llm-holographic-tape-soliton-qram-steering-kicad-paper.md)
  - [Maxwell EM, Twistors, $E_z$, `OAM` Solitons, & Gravity Models](grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md)
  - [Photoelectric Effect, `QCI-GXC`, Twistors, Solitons, & `QFIM`](grassmannian-photoelectric-effect-qci-gxc-twistors-solitons-qfim-paper.md)
- **Measurement & Simulator Papers:**
  - [Phase Retrieval from Intensity Over Time](grassmannian-phase-retrieval-from-intensity-over-time-paper.md) (`M0`–`M8` + `OAM` + `OSID`)
  - [Hybrid Circuit Simulator Build/Buy Spec](grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md) (`C3`/`C4`, sparse `CSC`, `TR-BDF2`, `RTD-NDR`)
  - [Holographic Imaging Depth Recovery](grassmannian-holographic-imaging-depth-recovery-paper.md)
- **Executable Implementation (Cluster `A3`):**
  - Lean 4: `src/signals/Signals/SolitonBus.lean` (classical/quantum routing, `Fredkin`/`CSWAP`, `Yang–Baxter`, `CROW`, `QNIC`, `LUT+CORDIC`, `PWM`, `LHAT-v3`–`v5`) and `src/signals/Signals/DFT.lean` (`oamSuperpositionQfimPhi = 4ℓ²`, line 9897)
  - Rust/PyO3: `src/signals/numerical_adapter/src/soliton_bus_arch.rs` (`simulate_soliton_bus`, `py_soliton_bus_simulate`)
  - WASM / HTTP: `src/signals-simultr/src/wasm_api.rs` (`simultr_soliton_bus_json`, `simultr_oam_and_noisy_osid_audit_json`), `src/signals-simultr/src/server.rs` (`/api/sim/soliton-bus`, `/api/sim/oam-osid`), and `src/signals-simultr/web/index.html`
  - React/Vite Workbench: `src/particlewavefluid/src/subwaysim2/src/SolitonBusCircuitSim.jsx` (`id: 'solitonbuscircuitsim'`)

---

## 1. Unified 7-Stage Soliton Bus Topology

```{mermaid}
flowchart LR
    S0["Stage 0: 300 K QNIC\n128 -> 64b strip\nTap M0: Blaschke gate"]
    S1["Stage 1: LUT+CORDIC\n12 cyc @ 0.5 GHz (24 ns)\nTap M1: KK / Bode"]
    S2["Stage 2: Slow-Light CROW\n4.8 m -> 24 mm (n_g=300)\nTap M2: OSID TIE (97.1x)"]
    S3["Stage 3: SD-Tautochrone\nT_arr=0.425 ps, R_Klein=101\nTap M3: 3-plane astig. TIE"]
    S4["Stage 4: CO2-Carbonate XPM\n5x chi^(3), L_0 / 5\nTap M7: OSID iGPE (172.1x)"]
    S5["Stage 5: LHAT+RTD-NDR/LIF\n240 layers, 48x600=28,800\nTap M5: MPLC demux"]
    S6["Stage 6: Readout\nI/Q Fork + 4l^2 QFIM\nTaps M4 / M6 / M8"]

    S0 -->|"64b meta"| S1
    S0 -->|"optical"| S2
    S1 -->|"dtheta"| S3
    S2 -->|"24 mm"| S3
    S3 -->|"T_arr"| S4
    S4 -->|"VRC/OAM"| S6
    S3 -->|"SA tap"| S5
    S5 -->|"SPIKE/leak"| S6
```

Each stage pairs **data-plane transport** (classical/quantum solitons, dispersion-locked routing, reversible `Fredkin` logic, or spiking `SA`/`RTD-NDR`/`LIF` gating) with a **matched inline metrology tap** (`M0`–`M8`) whose exact identifiability boundary is explicitly enforced:

| Stage | Subsystem | Key Verified Parameter / Check Figure | Inline Tap | Verified Benchmark | Epistemic Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **0** | 300 K `QNIC` Ingress | `tieredQnicStrippedPayloadBits(128, 64) = 64` | **`M0`**: Blaschke / Gauge Gate | `0.0` mag / $\pi/2$ phase slip | Verified model (flags modulus-only ambiguity) |
| **1** | RFSoC `LUT + CORDIC` | `12` cyc @ `0.5 GHz` = `24.0 ns`; $\ell\theta_{\mathrm{LUT}}+\ell\Delta\theta=\ell\theta$ | **`M1`**: Kramers–Kronig / Bode | `5.805e-4 rad` causal phase | Verified model (assumes minimum-phase) |
| **2** | Slow-Light `N-LIG` `CROW` | `4.8 m` ($n_g=1.5$) $\to$ **`24.0 mm`** ($n_g=300$, **`200×`**) | **`M2`**: Weak-Form `OSID` `TIE` | **`97.14×`** zero-mean noise gain (`σ=0.02`) | Verified model |
| **3** | Semi-Dirac Tautochrone Core | $T_{\mathrm{arr}} = 0.425\text{ ps}$, $\mathcal{R}_{\mathrm{Klein}}=101$, $<15\text{ fs} \ll 32.91\text{ ps}$ `CdGM` | **`M3`**: 3-Plane Astigmatic `TIE` | **`5.965e-9`** signed $\ell = \pm 2$ (`40×40` 2D DFT) | `TautochroneSolitonBusPendingBoundary` |
| **4** | $\mathrm{CO}_2$-Carbonate `5× χ⁽³⁾` `XPM` | $L_{\mathrm{CPHASE}} / 5$ (`80%` power reduction) | **`M7`**: Weak-Form `OSID` `iGPE` | **`172.09×`** zero-mean noise gain (`σ=0.005`) | `Pending` hardware |
| **5** | `LHAT` + `RTD-NDR` / `SA` / `LIF` | `240` layers, `16× OPA × 4× EOD = 1.0×`, `48 × 600 = 28,800` lanes | **`M5`**: `MPLC` Unitary Demux | **`2.776e-16`** complex (`\|c_\ell\|^2` drops phase) | `LhatV3V4/V5PendingBoundary` |
| **6** | Coherent `I/Q` + `QFIM` Readout | `QCRB` = $1 / (N \cdot 4\ell^2)$; `250`-node `37.5%` PWM = **`105.47 mW < 110 mW`** | **`M4`/`M6`/`M8`**: Fork `I/Q`, `4ℓ²`, `SPIDER` | `7/7` fork (`8.88e-16`), `4/36/100`, `4.44e-15/16` | Verified model (needs LO / 3 steps) |

---

## 2. Measurement Plane Epistemic Rules

1. **No free lunch on raw single-pixel $I(t)$:** Tap **`M0`** records that modulus-only measurements cannot break global phase gauge or Blaschke all-pass zeros.
2. **Astigmatic symmetry breaking is mandatory for signed `OAM` in `TIE`:** Pure axisymmetric Laguerre–Gaussian intensity $I(r,z)$ is identical for $+\ell$ and $-\ell$. Tap **`M3`** inserts a known astigmatic lens $\exp(i\alpha x y)$ and recovers signed $\ell$ from 3 intensity planes via

   $$
   \ell = -\frac{k_0^2}{4\alpha P}\iint (x^2 - y^2)\,\partial_z^2 I\,dx\,dy.
   $$

3. **Single-frame spatial off-axis fork demodulation beats multi-step scanning:** Tap **`M4`** multiplies ONE 2D interferogram $I(x,y)=\|E_{\mathrm{LG}} + E_{\mathrm{LO}}e^{ik_cx}\|^2$ by $e^{+ik_cx}$ (centering $E_{\mathrm{LG}}E_{\mathrm{LO}}^*$), applies a 2D low-pass filter, and integrates the azimuthal winding to recover all 7 charges $\ell\in[-3,+3]$ to `8.882e-16`.
4. **Zero-mean weak-form `G-SHP-OSID` noise suppression:** Both **`M2`** (`TIE`) and **`M7`** (`iGPE`) use even compact $C^3$ weights $w_m(x)=\cos^4(\frac{\pi x}{2L})\cos(\frac{m\pi x}{L})$ evaluated live in `soliton_bus_arch.rs` when `noise_sigma > 0`.

---

## 3. Reproducible Commands & Interactive UI Workbenches

```bash
# Rust unit tests for Cluster A3 & signals-simultr HTTP/WASM router
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib soliton_bus_arch
cargo test --manifest-path src/signals-simultr/Cargo.toml

# Rebuild PyO3 bindings and run Python soliton/phase-retrieval tests
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  /home/appuser/.venv/bin/maturin develop --release \
  --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
/home/appuser/.venv/bin/pytest -v tests/test_phase_retrieval_sympy_pyo3.py

# Run particlewavefluid unit/parity tests & production Vite build
cd src/particlewavefluid/src/subwaysim2 && npx vitest run && npm run build
```

Both UI workbenches expose **live params**, an **animated HTML5 Canvas**, a **live HUD**, and **hover tooltips + click-to-pin point inspector overlays** covering every stage, circuit node, and measurement tap (`M0`–`M8`):
- Standalone Rust/HTTP workbench: `src/signals-simultr/web/index.html` (served by `signals-simultr`)
- React/Vite workbench: `src/particlewavefluid/src/subwaysim2/src/SolitonBusCircuitSim.jsx` (`/sim/solitonbuscircuitsim`)
