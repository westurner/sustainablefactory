---
title: "Research Plan: Standard Model Foundations, Ten Nuclear Fusion Fuel Cycles, Applied FRC Plasma Mechanics, and the Hybrid Li-6 / B-10 / B-11 / VA-CNT Tritium Breeder & Processing Loop"
description: "Unified research, formal verification (Lean 4), numerical modeling (Rust), symbolic analysis (Python/SymPy/mpmath), and evidence-triage roadmap connecting Standard Model/Higgs mechanics, scattering, quantum trajectories, and Quantum Causal Inference to applied FRC nuclear fusion and the Lignolux VA-CNT tritium breeder / battery loop."
---

(standard-model-applied-frc-fusion-breeder-research-plan)=
# Research Plan: Standard Model Foundations, Ten Nuclear Fusion Fuel Cycles, Applied FRC Plasma Mechanics, and the Hybrid $^6\mathrm{Li}$ / $^{10}\mathrm{B}$ / $^{11}\mathrm{B}$ / VA-CNT Tritium Breeder & Processing Loop

- **Author:** Wes Turner
- **Primary Chat Provenance:** {download}`data/chats/Lignolux Enhances Fusion Production Design .md <../data/chats/Lignolux Enhances Fusion Production Design .md>` (lines 3523–3965, 4135–4285) {cite:p}`chat_lignolux_fusion_2026`
- **Verified Software Artifacts:**
  - **Lean 4:** {download}`src/signals/Signals/NuclearFusion.lean <../src/signals/Signals/NuclearFusion.lean>` + `AppliedFusionBreederPendingBoundary` in {download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>`
  - **Rust:** {download}`src/signals/numerical_adapter/src/nuclear_fusion.rs <../src/signals/numerical_adapter/src/nuclear_fusion.rs>`
  - **Python / SymPy / `mpmath`:** {download}`sustainablefactory/nuclear_fusion.py <../sustainablefactory/nuclear_fusion.py>` & {download}`tests/test_nuclear_fusion.py <../tests/test_nuclear_fusion.py>`
- **Companion Papers Delivered by This Plan:**
  1. [Paper 1: Standard Model Foundations, Grassmannian Scattering & Trajectories, Quantum Causal Inference, and Ten Nuclear Fusion Fuel Cycles](grassmannian-standard-model-nuclear-fusion-mechanics-paper.md)
  2. [Paper 2: Field-Reversed Configuration (FRC) Applied Fusion, Pulsed Cermet–Sendust Electromagnets, Neutron Scattering Moderation, and Quantum Causal Control](grassmannian-frc-plasma-fusion-scattering-qci-paper.md)
  3. [Paper 3: Hybrid $^6\mathrm{Li}$–$^{10}\mathrm{B}$–$^{11}\mathrm{B}$–VA-CNT Solid-State Tritium Breeder, Betavoltaic / OmniKinetic Energy Buffer, and Closed-Loop Processing Architecture](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md)

---

## 1. Research Objective & Scope

This research plan establishes an end-to-end, tri-language verified pipeline (Lean 4, Rust, and Python/SymPy/45-digit `mpmath`) bridging fundamental particle physics to applied Field-Reversed Configuration (FRC) nuclear fusion engineering and solid-state tritium breeding:

1. **Standard Model & Higgs-to-Nuclear Bridge:** Connect our existing Yang–Mills mass gap and electroweak Higgs spontaneous symmetry breaking formalization (`Signals.YangMillsHiggsCPT`) to nuclear binding, Fermi weak coupling ($G_F / \sqrt{2} = 1/(2v^2)$), and two-body nuclear reaction kinematics.
2. **Repository Mechanics Integration:** Express fusion tunneling, elastic neutron slowing-down, and isotope competition through our existing `Signals.Scattering`, `Signals.QuantumTrajectories`, `Signals.QuantumCausalInference`, `Signals.MHD`, and `Signals.DDF` abstractions.
3. **Ten-Cycle Nuclear Fusion Physics Audit:** Formally verify baryon ($A$) and charge ($Z$) conservation, $Q$-values, Gamow barriers $E_G$, Gamow peaks $E_0(T)$, equimolar bremsstrahlung $Z_{\mathrm{eff}}$ penalties, and neutron fractions $f_n$ across all ten requested cycles: **D–T**, **D–$^3$He**, **$^3$He–$^3$He**, **$^3$He–$^6$Li**, **p–$^{11}$B**, **p–$^6$Li**, **p–$^7$Li**, **D–$^6$Li**, **p–p**, and the full 6-step catalytic **CNO-I** cycle.
4. **Applied FRC & Pulsed Electromagnet Architecture:** Formalize Barnes–Seyler–Anderson high-$\beta$ equilibrium ($\langle\beta\rangle = 1 - x_s^2/2$), 3D adiabatic compression ($n \propto B^{6/5}$, $T \propto B^{4/5}$), direct inductive energy recovery, and passive $\mathrm{Fe}_{16}\mathrm{N}_2$ bias-field energy reduction ($25\text{–}30\%$) for Lignolux Cermet-Z / Sendust / D-Vitrimer pulsed coils.
5. **Hybrid $^6\mathrm{Li}$ / $^{10}\mathrm{B}$ / $^{11}\mathrm{B}$ / VA-CNT Tritium Breeder, Battery Buffer, & Processing Loop:** Audit the chat design with Pearl's $\operatorname{do}(n_{^{10}\mathrm{B}})$ causal intervention, demonstrating why unzoned $^{10}\mathrm{B}$ poisons $\mathrm{TBR}$ ($0.267 < 1$) while two-zone spatial separation restores $\mathrm{TBR} \approx 1.15 > 1$, alongside VA-CNT micro-capillary tritium inventory reduction, betavoltaic + OmniKinetic $\mathrm{Al}^{3+}$ energy buffering, D-Vitrimer permeation containment, and the simplified bulk-CNT $^4\mathrm{He}$ breeder variant.

---

## 2. Work Breakdown & Architecture

```{mermaid}
flowchart TB
    SM["Phase 1: Standard Model & Higgs Bridge\n• Signals.YangMillsHiggsCPT -> Signals.NuclearFusion\n• G_F / √2 = g_2² / (8 m_W²) = 1 / (2 v²)\n• QCD mass gap (~99% nucleon mass) + nuclear Q-value"]
    FUS["Phase 2: Ten Fusion Cycles + Scattering/Trajectories/QCI\n• D-T, D-He3, He3-He3, He3-Li6, p-B11,\n  p-Li6, p-Li7, D-Li6, p-p, CNO-I (6-step)\n• Gamow peak E_0 = (E_G T²/4)^(1/3), Z_eff brem penalty"]
    FRC["Phase 3: Applied FRC & Neutron Scattering\n• ⟨β⟩ = 1 - x_s²/2, n∝B^(6/5), T∝B^(4/5)\n• Direct inductive recovery & Fe16N2 bias savings\n• Elastic moderation α(A) = ((A-1)/(A+1))²"]
    BRD["Phase 4: Zoned 6Li / 10B / 11B / VA-CNT Breeder & Loop\n• Causal do(n_B10): Zone 1 (6Li+11B+VA-CNT) vs Zone 2 (10B)\n• Capillary low I_T + Betavoltaic + OmniKinetic Al3+ buffer\n• D-Vitrimer barrier + Passive 4He accumulate-and-vent variant"]
    PEN["Phase 5: Epistemic Boundary (Signals.Pending)\n• AppliedFusionBreederPendingBoundary\n• 7 open experimental/neutronics/materials gates"]

    SM --> FUS --> FRC --> BRD --> PEN
```

---

## 3. Evidence Triage & Epistemic Boundaries

Per our research evidence triage protocol, chat logs are design evidence and provenance—not experimental measurements. Every claim from {download}`data/chats/Lignolux Enhances Fusion Production Design .md <../data/chats/Lignolux Enhances Fusion Production Design .md>` is classified independently:

| Claim / Subsystem | Source Citation | Evidence Status | Owning Model | Missing Control / Next Check |
|---|---|---|---|---|
| $^6\mathrm{Li}(n,\alpha)\mathrm{T}$ ($Q=4.78\text{ MeV}$), $^{10}\mathrm{B}(n,\alpha)^7\mathrm{Li}$, $^7\mathrm{Li}(n,n'\alpha)\mathrm{T}$ nuclear channels | `Lignolux Enhances Fusion Production Design .md:4150-4156` | `scholarly theory` / `measured` (ENDF nuclear data) | `Signals.NuclearFusion.ten_fusion_cycles_and_breeder_conservation` | 3D OpenMC/MCNP transport with structural wall capture |
| Unzoned mixing of $^{10}\mathrm{B}$ with $^6\mathrm{Li}$ degrades TBR; spatial zoning restores $\mathrm{TBR} > 1.10$ | Derived audit of `Lignolux Enhances Fusion Production Design .md:4148-4156` | `scholarly theory` (exact cross-section branching) | `Signals.NuclearFusion.neutron_moderation_and_causal_b10_zoning` | Epithermal resonance self-shielding & $(n,2n)$ multiplier calibration |
| VA-CNT axial thermal transport to $20\text{ bar}$ $\mathrm{sCO}_2$ & vertical micro-capillary tritium extraction | `Lignolux Enhances Fusion Production Design .md:4160-4165` | `proposal` / `calibration-required` | `Signals.NuclearFusion.vacnt_breeder_inventory_doubling_and_buffer_identities` + `AppliedFusionBreederPendingBoundary` | $14.1\text{ MeV}$ dpa swelling, $k_\parallel(\mathrm{dpa})$, & measured tritium desorption $\tau_{\mathrm{res}}$ |
| Deuterated Vitrimer (`D-Vitrimer`, $T_v = 175^\circ\mathrm{C}$) tritium permeation barrier & in-situ healing | `Lignolux Enhances Fusion Production Design .md:3950-3965, 4171, 4247` | `proposal` / `calibration-required` | `AppliedFusionBreederPendingBoundary` | Measured tritium Permeation Reduction Factor (PRF) under neutron/gamma dose |
| Pulsed Cermet-Z / Sendust / $\mathrm{Fe}_{16}\mathrm{N}_2$ ($2.4\text{–}2.9\text{ T}$ bias, $12\text{–}15\text{ T}$ peak, $25\text{–}30\%$ bank energy reduction) | `Lignolux Enhances Fusion Production Design .md:4240-4258` | `scholarly theory` (bias scaling) + `proposal` (materials) | `Signals.NuclearFusion.biasFieldCoilEnergyFraction` + `AppliedFusionBreederPendingBoundary` | $1\text{ Hz}$ hoop-stress fatigue, AC skin-loss calorimetry, and $T < 200^\circ\mathrm{C}$ thermal quench test |
| Direct inductive recovery at $>99\%$ efficiency via LIG/Boron geometric rectifiers | `Lignolux Enhances Fusion Production Design .md:4262` | `unsupported` (uncalibrated $>99\%$ target) | `AppliedFusionBreederPendingBoundary` ($\eta_{\mathrm{rec}} \le 1$ passive bound) | Full-circuit resistive, switching, and eddy-current loss budget |
| OmniKinetic $\mathrm{Al}^{3+}$ $94.5\%$ round-trip $1\text{ Hz}$ buffer & ZnO piezo-acoustic SIL-3 shredding | `Lignolux Enhances Fusion Production Design .md:3529-3780` | `proposal` / `calibration-required` | `Signals.NuclearFusion.omnikineticRecoveredEnergy` + `AppliedFusionBreederPendingBoundary` | 20-year ($6.3\times 10^8$ pulse) degradation curve & SIL-3 fault-tree verification |
| Simplified bulk CNT/CNS + $^{10}\mathrm{B}_4\mathrm{C}$ + $^6\mathrm{Li}_2\mathrm{CO}_3$ passive $^4\mathrm{He}$ accumulate-and-vent breeder | `Lignolux Enhances Fusion Production Design .md:4185-4225` | `proposal` / `calibration-required` | Paper 3 + `AppliedFusionBreederPendingBoundary` | Residual tritium retention/decay inventory & vitrimer outgassing cycle stability |
| 97% Halbach + Diamond/BZO Alphavoltaics + $\mathrm{sCO}_2$ hybrid recovery | `Argon-Plasma-Wave-Energy.md:1130-1236` | `unsupported` (double-counted 45.6 MW residual) $\to$ audited to $93.565\%$ gross / $86.35\%$ grid-net | `Signals.NuclearFusion.cascaded_recovery_loop_and_split_bus_identities`, `grid_net_cascaded_efficiency_lt_gross` | Wide-bandgap Diamond/BZO radiation-damage lifetime & D-LDCF helium-blistering test (`alphavoltaicAndLdcfErosionMeasured`) |
| $12.92\text{ F}$ / $10\text{ kV}$ $10\text{ Hz}$ supercapacitor bank mass ($350\text{–}450\text{ kg}$ claim) | `Argon-Plasma-Wave-Energy.md:1334-1339` | `unsupported` (omitted $96\%$ ripple reserve: $8{,}972\text{ kg}$) $\to$ fixed via $12.88\times$ active split-bus buck-boost ($697\text{ kg}$) | `Signals.NuclearFusion.splitBusCapacitanceReduction` | Bidirectional SiC/CNT-FET buck-boost thermal & $10\text{ Hz}$ efficiency calorimetry |
| Lignolux lattice reverse-piezoelectric acoustic waste-heat recovery | `IQ-Sampling-for-Signal-Phase.md:2528` | `proposal` / `calibration-required` | `AppliedFusionBreederPendingBoundary` | Acoustic-to-DC electromechanical coupling $k_{33}^2$ calibration under thermal load |

---

## 4. Verification & Validation Matrix

| Layer | Command | Acceptance Criterion |
|---|---|---|
| **Lean 4 Proofs** | `cd src/signals && lake build Signals.NuclearFusion SignalsTests SignalsPendingTests` | Zero errors, zero `sorry`, zero warnings in `NuclearFusion.lean` |
| **Rust Numerics & WASM** | `cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml nuclear_fusion` & `cargo check --target wasm32-unknown-unknown` | All unit tests pass (`< 1e-12` closure) and `wasm32` target compiles cleanly |
| **Python / SymPy / `mpmath`** | `pytest -q tests/test_nuclear_fusion.py` | All symbolic SymPy identities + 45-digit `mpmath` checks pass |
| **Docs Hygiene & Sphinx** | `tools/fix_markdown_table_math_pipes.py`, `tools/fix_markdown_display_math_spacing.py`, `make -C docs html` | Zero math-pipe or display-math errors; clean Sphinx HTML build |

---

## 5. Modeling Neutronic & Aneutronic Fusion Plasma with the Sato Grassmannian $N$-Soliton KP-II Solver and the Full `src/signals` Ecosystem

### 5.1 Mapping Fusion Plasma Dynamics onto the Sato Grassmannian KP-II / KdV / AKNS Solver

In [Formalizing the Infinite-Dimensional Sato Grassmannian $\mathrm{Gr}_p(H)$, Plabic $\mathrm{Gr}_{\ge 0}(2,4)$ KP-II / KdV / AKNS Soliton PDE Solvers, Baker–Akhiezer Lax Pairs, and 6-Channel Dual-Schubert QFIM](grassmannian-sato-hilbert-space-kp-pde-solver-akns-qfim-paper.md), we formalized the exact KP-II PDE $\partial_x(4 u_t - u_{xxx} - 6 u u_x) - 3 u_{yy} = 0$, the Kodama–Williams totally nonnegative $\mathrm{Gr}_{\ge 0}(k,n)$ $N$-soliton web hierarchy (`Signals.SatoGrassmannian.PDESolver`), AKNS focusing NLS / defocusing GPE solitons (`Signals.SatoGrassmannian.AKNS`), and the overflow-proof log-sum-exp Rust/PyO3 solvers `PlabicGr24Solver` and `PlabicGrKNSolver` (`sato_grassmannian.rs`). These map directly onto four applied fusion plasma regimes:

1. **2D Weakly Transverse Ion-Acoustic & Magnetosonic Plasma Solitons (KP-II):**
   In a magnetized plasma with weak transverse diffraction ($\partial_y \ll \partial_x$), reductive perturbation of the two-fluid ion-continuity, momentum, and Poisson/Ampère equations reduces the normalized density and magnetic-flux perturbation $u(x,y,t) = 2\partial_x^2 \ln\tau(x,y,t)$ directly to the KP-II equation.
2. **Colliding & Merging FRC Plasmoids via Totally Nonnegative $\mathrm{Gr}_{\ge 0}(2,4)$ & $\mathrm{Gr}_{\ge 0}(k,n)$ Webs:**
   Helion-style colliding FRC plasmoids and multi-plasmoid compression trains map onto 2-soliton X-junction / Miles-resonant Y-junction webs in $\mathrm{Gr}_{\ge 0}(2,4)$ and $N$-soliton webs in $\mathrm{Gr}_{\ge 0}(k,n)$. Crucially, **total nonnegativity of the Plabic weights ($\Delta_I > 0$)** guarantees strict positivity $\tau(x,y,t) > 0$ everywhere (`solitonTau_pos_of_totallyNonneg`, `solitonTauKN_pos_of_totallyNonneg`), eliminating unphysical finite-time density singularities during supersonic plasmoid collision and reconnection.
3. **RF / ICRH / ECRH Heating Envelopes & Ponderomotive Cavities (AKNS NLS / GPE):**
   Focusing NLS bright solitons (`brightSoliton_nls_pde`) model localized high-power RF/helicon wave-packet propagation into the FRC core, while defocusing GPE dark solitons (`darkSoliton_gpe_pde`) model ponderomotive density depressions near the separatrix.
4. **Quantum-Limited Plasma Interferometry via 6-Channel Dual-Schubert QFIM ($F_Q = 4\,g_{\mathrm{FS}}$):**
   The Dual-Schubert QFIM (`Signals.SatoGrassmannian.DualSchubertQFIM`) sets the exact Cramér–Rao precision floor $\operatorname{Var}(\hat{\theta}) \ge (4\,g_{\mathrm{FS}})^{-1}$ for reconstructing line-integrated electron density $n_e$, separatrix radius $x_s$, and magnetic flux $\Phi_p$ from multi-chord homodyne/interferometric probes.

### 5.2 Advantage Matrix: What Else in `src/signals` Benefits Neutronic & Aneutronic Fusion Plasma

| `src/signals` Module | Neutronic Fusion Advantage (D–T, D–D) | Aneutronic Fusion Advantage (D–$^3$He, p–$^{11}$B, $^3$He–$^3$He) |
|---|---|---|
| **`Signals.SatoGrassmannian` (`PDESolver`, `AKNS`, `DualSchubertQFIM`)** | Exact non-singular 2D KP-II magnetosonic/ion-acoustic wave & multi-plasmoid collision benchmark (`< 1e-14` PDE residual) | Supersonic colliding-FRC merging webs ($\mathrm{Gr}_{\ge 0}(k,n)$), RF heating envelope solitons, and QFIM Cramér–Rao diagnostic bounds |
| **`Signals.NavierStokes` (`Compressible`, `Incompressible`, `PluckerFrame`)** | Compressible shock-heating (Rankine–Hugoniot), viscous dissipation $\Phi_{\mathrm{visc}} \ge 0$, and $20\text{ bar}$ $\mathrm{sCO}_2$ Brayton blanket thermal-hydraulics | 3D Beltrami/ABC force-free Taylor-state relaxed equilibria and compressible plasma-edge Korteweg dispersion |
| **`Signals.MHD`** | Faraday MHD channel power extraction, passive total-input efficiency, Halbach/wakefield flux compression, and plant operating-cost accounting | Direct inductive energy recovery ($\eta_{\mathrm{rec}}$) and Hall/Faraday loading optimization for high-charged-fraction ($f_{\mathrm{ch}} \to 1$) plasmas |
| **`Signals.Homodyne` & `Signals.NonDestructive`** | Multi-chord interferometry/polarimetry with CMRR/noise calibration and ZnO piezo-acoustic SIL-3 coil delamination monitoring | High-bandwidth sub-millisecond $1\text{ Hz}$ FRC density/flux phase-fingerprint readout without perturbing the plasmoid |
| **`Signals.QuantumCausalInference`** | Pearl $\operatorname{do}(n_{^{10}\mathrm{B}})$ blanket zoning (raising $\mathrm{TBR}$ from $0.267$ to $1.150$) and deconfounded burn-control DAGs | Causal $\operatorname{do}(T_i/T_e, n_1/n_2)$ optimization separating primary aneutronic yield from parasitic D–D / $^{11}\mathrm{B}(\alpha,n)$ neutron channels |
| **`Signals.DFT` & `Signals.Plabic`** | First-wall & VA-CNT plasma-material interaction (PMI): tritium adsorption barriers, H/D/T isotope exchange in D-Vitrimer, and $14.1\text{ MeV}$ defect energetics | Boron/lithium wall-conditioning surface chemistry and low-$Z$ sputter-yield reduction to suppress bremsstrahlung impurity $Z_{\mathrm{eff}}$ |
| **`Signals.TimeCrystals`** | Floquet periodic stability boundaries for $1\text{ Hz}$ pulsed-reactor thermal/mechanical cycles and sub-harmonic coil resonance avoidance | Time-modulated RF/magnetic pumping windows for non-thermal $T_i > T_e$ phase-space steering |
| **`Signals.Superradiance` & `Signals.QuantumCooling`** | Optical/IR diagnostic cavity modeling and thermal-management heat-pump COP ceilings | Cyclotron/synchrotron radiation trapping, wall-reflectivity cavity reuse, and non-thermal $\alpha$-channeling energy extraction boundaries |
| **`Signals.DDF`, `Signals.Scattering`, & `Signals.QuantumTrajectories`** | Compound-nucleus resonant scattering ($^5\mathrm{He}^*$ $3/2^+$) and Bohmian sub-barrier Gamow tunneling trajectories | Resonant $p\text{-}^{11}\mathrm{B}$ ($E_{\mathrm{cm}} \approx 148\text{ keV}, 620\text{ keV}$) scattering phase-shift & Madelung barrier-lowering diagnostics |

### 5.3 What Else *Beyond* `src/signals` Is Required for Full Reactor Fidelity

To close the remaining experimental and engineering gates in `AppliedFusionBreederPendingBoundary`, `src/signals` should be coupled to four specialized external solver classes (never conflated with analytic soliton identities):

1. **Kinetic Vlasov–Fokker–Planck & Gyrokinetic PIC Solvers** (e.g., `WARPX`, `Gkeyll`, `GENE`): Essential for aneutronic $p\text{-}^{11}\mathrm{B}$ where non-Maxwellian ion tails, $T_i > T_e$ decoupling, kinetic FRC tilt-mode stabilization (finite-Larmor-radius $S^*/E$ parameter), and $\alpha$-channeling determine net ignition margin.
2. **2D/3D Free-Boundary Grad–Shafranov & Extended Hall-MHD Solvers** (e.g., `NIMROD`, `M3D-C1`, `FreeGS`): Required for nonlinear 3D FRC formation, rotational $n=2$ instability, and exact inductive mutual-coupling waveforms with Cermet-Z / Sendust coils.
3. **3D Monte Carlo Neutronics & Activation Codes** (`OpenMC`, `MCNP`, `FISPACT-II`): Required for full 3D zoned $^6\mathrm{Li}/^{10}\mathrm{B}/^{11}\mathrm{B}/\mathrm{VA\text{-}CNT}$ TBR, $(n,2n)$ multiplication, $14.1\text{ MeV}$ dpa/He-appm damage profiles, and decay-heat inventories.
4. **Collisional-Radiative Atomic & Radiation-Transport Codes** (`ADAS`, `FLYCHK`, `CYTRAN`): Required for self-consistent relativistic bremsstrahlung, synchrotron self-absorption, and line-radiation losses from wall-sputtered impurities.

### 5.4 Implementation Roadmap (`KP-FUS-1` – `KP-FUS-5`)

- **`KP-FUS-1` (Lean 4):** Add Section 7 to `Signals.NuclearFusion` bridging directly to `Signals.SatoGrassmannian.PDESolver` (`solitonTau_pos_of_totallyNonneg`, `kdvNSolitonTau_pos_and_y_invariant`) and `Signals.SatoGrassmannian.DualSchubertQFIM` (`qfim_eq_four_fubiniStudy`), proving non-singular FRC KP-II soliton positivity, 6-channel QFIM diagnostic Cramér–Rao floor, and non-thermal $T_i > T_e$ bremsstrahlung suppression ($\sqrt{T_e / T_i} < 1$) for aneutronic $p\text{-}^{11}\mathrm{B}$.
- **`KP-FUS-2` (Rust / PyO3 / WASM):** Extend `nuclear_fusion.rs` to call `crate::sato_grassmannian::{PlabicGr24Solver, PlabicGrKNSolver, evaluate_akns_solitons, evaluate_dual_schubert_qfim}` for colliding FRC 2-soliton & 3-soliton KP-II webs (`kp2_residual < 1e-13`), expose PyO3 wrappers in `lib.rs`, verify `cargo test`, and verify `cargo check --target wasm32-unknown-unknown`.
- **`KP-FUS-3` (Python / SymPy / `mpmath`):** Extend `sustainablefactory/nuclear_fusion.py` and `tests/test_nuclear_fusion.py` with exact SymPy verification of the KP-II PDE on the $\mathrm{Gr}_{\ge 0}(2,4)$ 1- and 2-soliton Hirota $\tau$-function, QFIM Cramér–Rao bound, and $T_i > T_e$ aneutronic bremsstrahlung suppression.
- **`KP-FUS-4` (Paper Update):** Add the KP-II soliton fusion plasma modeling section and `src/signals` + external solver advantage matrix to [Paper 2](grassmannian-frc-plasma-fusion-scattering-qci-paper.md).
- **`KP-FUS-5` (Verification):** Run Lean build, Rust unit tests + `wasm32` check, `pytest`, Markdown math hygiene fixers, `make -C docs html`, and `git diff --check`.

---

## 6. Carbon Cables, Reduced-Activation Fusion Conductors, & `Lignolux 602` Recovery-Loop Integration

A dedicated audit of {download}`data/chats/Carbon Cables_ Method vs. Application .md <../data/chats/Carbon Cables_ Method vs. Application .md>` {cite:p}`chat_carbon_cables_2026` (`6,361` lines; Claims `Lignolux 001`–`028` / `101`–`605`) yields concrete product, process, cabling, and recovery-loop upgrades that plug directly into our FRC pulsed coils, 4-stage split-bus recovery loop ([Paper 2](grassmannian-frc-plasma-fusion-scattering-qci-paper.md) Sec. 2.3), and Tri-Mode blanket ([Paper 3](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md)):

### 6.1 Products, Processes, & Cabling Designs Audited from `Carbon Cables_ Method vs. Application .md`

| Product / Process / Claim ID | Source Citation (Line Ref) | Core Engineering Mechanism & Fusion Advantage | Evidence Status | Missing Control / Next Check |
|---|---|---|---|---|
| **Zebra-Ribbon Laminated Litz Conductor (`Lignolux 006`)** | `Carbon Cables_ Method vs. Application .md:548-614, 807-836, 934, 1044, 5409` | Flat Al-Sc core + flash-induced graphene/CNT cermet skin separated by lignin-vitrimer interlayers creates a printed "Litz wire" effect, eliminating high-frequency skin-effect dead zones during sub-millisecond pulsed FRC discharges. | `scholarly theory` (ribbon skin-depth geometry) + `proposal` (materials) | High-$dI/dt$ ($>10\text{ kHz}$) AC resistance calorimetry & winding bend-fatigue test |
| **Reduced-Activation Cermet Skin (`Lignolux 021`)** | `Carbon Cables_ Method vs. Application .md:5433` | Replaces Fe nanoparticles in the flash-cermet skin with **Vanadium (V) or Chromium (Cr)** nodules derived from red mud, suppressing long-lived $14.1\text{ MeV}$ neutron radioactivation in Mode A (D–T) fusion vaults. | `scholarly theory` (V/Cr low-activation nuclear physics) + `proposal` (FJH synthesis) | `FISPACT-II` $14.1\text{ MeV}$ activation & hands-on dose-rate decay curve |
| **Radial Vertical-Graphene / BNNT Jacket (`Lignolux 008`) & Vascular Hollow-Core Ribbon (`Lignolux 017/018/301`)** | `Carbon Cables_ Method vs. Application .md:1079-1145, 5413, 5430-5431, 5968` | Magnetically aligned radial graphene/BNNT pulls Joule heat radially out of insulated ribbons without shorting turns; extruded hollow-core Al-Sc/Ag vascular channels circulate internal $\mathrm{sCO}_2$ or cryogens directly inside the conductor. | `proposal` / `calibration-required` | Radial thermal conductivity $k_\perp$ vs. dielectric breakdown ($>10\text{ kV}$) & pressure-drop test |
| **"Neutron Phage" $^{10}\mathrm{B}$ Insulation (`Lignolux 020`) & Polymer-Free $>400^\circ\mathrm{C}$ TiC "Fusion-Magma" Armor (`Lignolux 022/023`)** | `Carbon Cables_ Method vs. Application .md:5432, 5434-5435` | $^{10}\mathrm{B}$-doped outer insulation aligns with our Zone 2 thermal-neutron shield (protecting coils outside Zone 1 without poisoning $^6\mathrm{Li}$ TBR); polymer-free carbothermic TiC + alumino-silicate shells withstand $>400^\circ\mathrm{C}$ first-wall/busbar heat and provide EMI armor. | `proposal` / `calibration-required` | $14.1\text{ MeV}$ radiation-induced conductivity (RIC) & $>400^\circ\mathrm{C}$ thermal-shock cycling |
| **HTS-Composite Fusion Tape (`Lignolux 016/403`)** | `Carbon Cables_ Method vs. Application .md:1973, 5429, 5969` | Al-Sc structural substrate + FJH TiC diffusion barrier + YBCO layer derived from red-mud precursors for steady-state background/guide-field coils. | `proposal` / `calibration-required` | Critical current $J_c(B, T)$ & strain tolerance under Lorentz hoop stress |
| **Red-Mud "Redux" HPR + FJH Multi-Stream Refinery (`Lignolux 001-005, 011, 028/601`)** | `Carbon Cables_ Method vs. Application .md:1675-2024, 5395-5403, 5421, 5444, 5993` | Single bauxite-residue (red mud) plasma-reduction + Flash Joule Heating stream yields Al-Sc alloy, Fe/V/Cr nodules, $\mathrm{Fe}_{16}\mathrm{N}_2$ magnets, TiC ceramic, and REE-scavenged alloys in-line; eliminates Cu mining bottleneck ($2\times$ global Cu deficit). | `proposal` / `calibration-required` | Mass/energy balance (kWh/kg) and trace-impurity assay for Sc/V/Cr/Fe separation |
| **Bast-Fiber Structural Supercapacitors (`Lignolux 012, 024-026, 501-503`)** | `Carbon Cables_ Method vs. Application .md:5423, 5436-5440, 5960-5975` | Pyrolyzed bast-fiber + hydrothermal carbon nanospheres + vitrimer solid-state electrolyte ("The Brick") provide load-bearing millisecond pulse buffering for both FJH manufacturing and $1\text{–}10\text{ Hz}$ FRC coil discharges. | `proposal` / `calibration-required` | Specific energy (Wh/kg), ESR at $10\text{ kV}$, and $10^8$-cycle degradation curve |
| **`Lignolux 602` Inductive Recovery Loop & `504/603` Factory-as-a-Battery DC Link** | `Carbon Cables_ Method vs. Application .md:5444, 5995-6000` | Facility-level inductive energy recovery circuit + shared thermal/DC structural-supercapacitor link tying pulsed plasma loads, FJH furnaces, and grid inverters together. | `proposal` (defensive publication target) | Full-circuit SPICE/switching loss budget integrated with our $86.35\%$ grid-net / $12.88\times$ split-bus model |
| **Laser Shockwave Compaction (LSC) vs. Extruded A-CNT Trade-Off** | `Carbon Cables_ Method vs. Application .md:212-336` | Explicitly rules out planar LSC on cylindrical wires (2D anvil/confinement mismatch & CNT unzipping brittleness); confines LSC to static flat graphene ribbons and selects laminated ribbon/vascular extrusion for dynamic coil windings. | `scholarly theory` (negative constraint) | Mechanical tensile vs. conductivity coupon benchmark |

### 6.2 Direct Architectural Upgrades to Our Fusion Recovery Loop & Cabling Stack

Integrating `Carbon Cables_ Method vs. Application .md` closes three practical hardware gaps in our FRC plant design:
1. **Low-Activation D–T Coil Cabling:** Adopt `Lignolux 021` (V/Cr reduced-activation cermet skin) + `Lignolux 022` (polymer-free TiC insulation) for Mode A ($14.1\text{ MeV}$ D–T) coils, reserving Fe-based cermet / D-Vitrimer for Mode B/C lower-neutron vaults.
2. **Eliminating Skin-Effect & Thermal Trapping Together:** Pair `Lignolux 006` (Zebra-Ribbon Litz-effect laminations) with `Lignolux 008` (radial vertical-graphene/BNNT thermal jacket) and `Lignolux 017/301` (internal hollow-core $\mathrm{sCO}_2$ vascular cooling) so pulsed FRC cables simultaneously suppress $>10\text{ kHz}$ current crowding and reject Joule heat directly into the $20\text{ bar}$ $\mathrm{sCO}_2$ Brayton loop.
3. **Unifying `Lignolux 602` with Our 4-Stage Split-Bus Recovery Loop:** Use `Lignolux 501`–`503` structural bast-fiber supercapacitors as the physical form factor of the **$1.003\text{ F} / 697\text{ kg}$ wide-swing ($30\%$) OmniKinetic buffer** behind the bidirectional buck-boost converter ([Paper 2](grassmannian-frc-plasma-fusion-scattering-qci-paper.md) Sec. 2.3), sharing the `504/603` facility DC link with onsite FJH/HPR manufacturing loads.
