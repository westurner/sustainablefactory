---
title: "simultr Lean 4 API Reference (Signals / doc-gen4)"
description: "Index and embedded doc-gen4 API documentation for all Lean 4 Signals modules backing signals-simultr."
---

(simultr-api-lean)=
# Lean 4 API Reference (`Signals` / `doc-gen4`)

The Lean 4 formalization backing `signals-simultr` is built automatically into `signals-blueprint/signals-api/` during `make -C docs html` (via `make -C src/signals blueprint` and `doc-gen4`), cached by `.lake/build/sphinx-blueprint-inputs.sha256`.

<p>
  <a href="../signals-blueprint/signals-api/Signals.html"><strong>Open full <code>doc-gen4</code> Signals API tree</strong></a>
  &nbsp;|&nbsp;
  <a href="../signals-blueprint/index.html"><strong>Open Lean Blueprint &amp; dependency graph</strong></a>
</p>

## `simultr`-Backing Lean 4 Modules

| Module | Role in `signals-simultr` | Local `doc-gen4` API | GitHub Source |
| :--- | :--- | :--- | :--- |
| `Signals.SolitonBus` | Routing, `Fredkin`/`CSWAP`, `Yang–Baxter`, `CROW`, `QNIC`, `LUT+CORDIC`, `PWM`, `LHAT-v3`–`v5` | <a href="../signals-blueprint/signals-api/Signals/SolitonBus.html">SolitonBus.html</a> | [SolitonBus.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/SolitonBus.lean) |
| `Signals.GrassmannianCircuitSim` | Hybrid MNA, `RTD-NDR`, `SA`, CNC repeater chain contracts | <a href="../signals-blueprint/signals-api/Signals/GrassmannianCircuitSim.html">GrassmannianCircuitSim.html</a> | [GrassmannianCircuitSim.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/GrassmannianCircuitSim.lean) |
| `Signals.PhaseRetrieval` | Gauge/Blaschke non-uniqueness, `TIE` uniqueness (`HasDerivAt`), `GS`, `SPIDER`, `I/Q`, `iGPE` | <a href="../signals-blueprint/signals-api/Signals/PhaseRetrieval.html">PhaseRetrieval.html</a> | [PhaseRetrieval.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/PhaseRetrieval.lean) |
| `Signals.VectorStrattonChu` | Klein-quadric 3D `Stratton–Chu`, Kottler/Franz, square self-term, Drude/ENZ `ADE`, chiral $F_+$ | <a href="../signals-blueprint/signals-api/Signals/VectorStrattonChu.html">VectorStrattonChu.html</a> | [VectorStrattonChu.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/VectorStrattonChu.lean) |
| `Signals.DFT` | Sec. 26–28 EM invariants, `oamSuperpositionQfimPhi = 4ℓ²` (L. 9897), `QCI-GXC` | <a href="../signals-blueprint/signals-api/Signals/DFT.html">DFT.html</a> | [DFT.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/DFT.lean) |
| `Signals.IQ` | Complex I/Q sample representation, phase, height conversion | <a href="../signals-blueprint/signals-api/Signals/IQ.html">IQ.html</a> | [IQ.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/IQ.lean) |
| `Signals.Homodyne` | Dual-quadrature homodyne mixing, CMRR, rotated quadratures | <a href="../signals-blueprint/signals-api/Signals/Homodyne.html">Homodyne.html</a> | [Homodyne.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/Homodyne.lean) |
| `Signals.NavierStokes` | Dual-Schubert QFIM compressible & incompressible NS/NSK | <a href="../signals-blueprint/signals-api/Signals/NavierStokes.html">NavierStokes.html</a> | [NavierStokes.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/NavierStokes.lean) |
| `Signals.SatoGrassmannian` | Infinite-dimensional `KP-II`, `AKNS`, Lax pairs, `SchubertQFIM` | <a href="../signals-blueprint/signals-api/Signals/SatoGrassmannian.html">SatoGrassmannian.html</a> | [SatoGrassmannian.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/SatoGrassmannian.lean) |
| `Signals.SatoGrassmannian.MetaplecticTautochrone` | Quarter-period tautochrone focus, quartic semi-Dirac compensation, `CdGM` margin | <a href="../signals-blueprint/signals-api/Signals/SatoGrassmannian/MetaplecticTautochrone.html">MetaplecticTautochrone.html</a> | [MetaplecticTautochrone.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/SatoGrassmannian/MetaplecticTautochrone.lean) |
| `Signals.DissipativeSymplectic` | Bateman doubling, symplectic-dissipative integrators | <a href="../signals-blueprint/signals-api/Signals/DissipativeSymplectic.html">DissipativeSymplectic.html</a> | [DissipativeSymplectic.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/DissipativeSymplectic.lean) |
| `Signals.TimeCrystals` | Optical time-reflection, Floquet PTC/DTC `k`-gaps | <a href="../signals-blueprint/signals-api/Signals/TimeCrystals.html">TimeCrystals.html</a> | [TimeCrystals.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/TimeCrystals.lean) |
| `Signals.Superradiance` | `CP¹`/ENZ Maxwell–Bloch `2π` SIT & Dicke superabsorption | <a href="../signals-blueprint/signals-api/Signals/Superradiance.html">Superradiance.html</a> | [Superradiance.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/Superradiance.lean) |
| `Signals.CarbonMaterialsQCTC` | `rGO-polyCBD` PTC/DTC & carbon material models | <a href="../signals-blueprint/signals-api/Signals/CarbonMaterialsQCTC.html">CarbonMaterialsQCTC.html</a> | [CarbonMaterialsQCTC.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/CarbonMaterialsQCTC.lean) |
| `Signals.WakefieldReactor` | 3D wakefield plasma & triple-Schubert `QFIM` | <a href="../signals-blueprint/signals-api/Signals/WakefieldReactor.html">WakefieldReactor.html</a> | [WakefieldReactor.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/WakefieldReactor.lean) |
| `Signals.NuclearFusion` | `FRC` / Tokamak / Mirror confinement models | <a href="../signals-blueprint/signals-api/Signals/NuclearFusion.html">NuclearFusion.html</a> | [NuclearFusion.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/NuclearFusion.lean) |
| `Signals.MagneticsAndMetals` | Halbach dipoles, magnetics, and metallurgy | <a href="../signals-blueprint/signals-api/Signals/MagneticsAndMetals.html">MagneticsAndMetals.html</a> | [MagneticsAndMetals.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/MagneticsAndMetals.lean) |
| `Signals.Nanolithography` | `405`/`532 nm` holographic masks & `.kicad_vol` | <a href="../signals-blueprint/signals-api/Signals/Nanolithography.html">Nanolithography.html</a> | [Nanolithography.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/Nanolithography.lean) |
| `Signals.Bio` | Bio-circuit repressilator, Jeffrey Klein quadric, superradiant bio | <a href="../signals-blueprint/signals-api/Signals/Bio.html">Bio.html</a> | [Bio.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/Bio.lean) |
| `Signals.QuantumGravitySufficiency` | Turner Models `3`–`19b` sufficiency & bounds | <a href="../signals-blueprint/signals-api/Signals/QuantumGravitySufficiency.html">QuantumGravitySufficiency.html</a> | [QuantumGravitySufficiency.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/QuantumGravitySufficiency.lean) |
| `Signals.Pending` | Explicit unverified hardware / physical boundary contracts | <a href="../signals-blueprint/signals-api/Signals/Pending.html">Pending.html</a> | [Pending.lean](https://github.com/westurner/sustainablefactory/blob/main/src/signals/Signals/Pending.lean) |

## Rebuild Commands

```bash
# Build Lean 4 Signals library
make signals_build

# Rebuild doc-gen4 HTML + Blueprint (or force-refresh Sphinx cache)
SIGNALS_API_FORCE_REBUILD=1 make -C docs html

# Extract blueprint JSON directly
cd src/signals && lake build :blueprint && lake build :blueprintJson
```

## Embedded `doc-gen4` Preview

<iframe
  src="../signals-blueprint/signals-api/Signals.html"
  title="Signals Lean 4 doc-gen4 API Reference"
  style="width: 100%; height: 680px; border: 1px solid #cbd5e1; border-radius: 6px; background: #fff;"
></iframe>
