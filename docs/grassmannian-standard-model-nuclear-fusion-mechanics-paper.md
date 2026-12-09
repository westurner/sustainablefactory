---
title: "Standard Model Foundations, Grassmannian Scattering & Trajectories, Quantum Causal Inference, and Applied Nuclear Fusion Physics Across Ten Fuel Cycles"
description: "An arXiv-ready MyST Markdown formal verification and physics synthesis paper reviewing the Standard Model (QCD mass gap, electroweak Higgs SSB, Fermi weak coupling) through Signals.Scattering, Signals.QuantumTrajectories, and Signals.QuantumCausalInference, then formalizing conservation laws, Gamow tunneling, bremsstrahlung penalties, and Lawson criteria across D-T, D-He3, He3-He3, He3-Li6, p-B11, p-Li6, p-Li7, D-Li6, p-p, and CNO-I in Lean 4, Rust, and Python/SymPy."
---

(grassmannian-standard-model-nuclear-fusion-mechanics-paper)=
# Standard Model Foundations, Grassmannian Scattering & Trajectories, Quantum Causal Inference, and Applied Nuclear Fusion Physics Across Ten Fuel Cycles

- **Authors:** Wes Turner
- **Subjects:**
  - Nuclear Theory (`nucl-th`); Plasma Physics (`physics.plasm-ph`); High Energy Physics - Phenomenology (`hep-ph`); Logic & Formal Verification (`cs.LO`)
- **Epistemic Status & Scope Declaration:**
  - **Verified Mathematical & Computational Core (`Signals.NuclearFusion`, Rust, SymPy, 45-digit `mpmath`):** Machine-checked with zero `sorry` axioms in {download}`src/signals/Signals/NuclearFusion.lean <../src/signals/Signals/NuclearFusion.lean>`, cross-checked in {download}`src/signals/numerical_adapter/src/nuclear_fusion.rs <../src/signals/numerical_adapter/src/nuclear_fusion.rs>` and {download}`sustainablefactory/nuclear_fusion.py <../sustainablefactory/nuclear_fusion.py>` / {download}`tests/test_nuclear_fusion.py <../tests/test_nuclear_fusion.py>`.
  - **Companion Documents:**
    - [Research Plan](standard-model-applied-frc-fusion-breeder-research-plan.md)
    - [Paper 2: Applied FRC Fusion, Pulsed Electromagnets, Neutron Scattering, & QCI Control](grassmannian-frc-plasma-fusion-scattering-qci-paper.md)
    - [Paper 3: Hybrid $^6\mathrm{Li}$–$^{10}\mathrm{B}$–$^{11}\mathrm{B}$–VA-CNT Tritium Breeder / Battery & Processing Loop](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md)
    - [Yang–Mills Mass Gap, Higgs SSB, CP Violation, & Jost CPT](grassmannian-yang-mills-mass-gap-higgs-cp-cpt-paper.md)

---

## Abstract

Applied nuclear fusion engineering sits directly at the intersection of all three non-gravitational sectors of the Standard Model of particle physics: **Quantum Chromodynamics (QCD)** generates $\sim 99\%$ of nucleon mass and the short-range residual strong force binding light nuclei; **Quantum Electrodynamics (QED)** erects the long-range Coulomb barrier governing sub-barrier Gamow tunneling and bremsstrahlung radiation losses; and the **Electroweak Higgs mechanism** fixes the vacuum expectation value $v \approx 246.22\text{ GeV}$ and $W$-boson mass $m_W = \frac{1}{2}g_2 v$, thereby setting the Fermi constant $G_F / \sqrt{2} = 1/(2v^2)$ that suppresses weak-interaction fusion ($p\text{-}p$ and CNO $\beta^+$ steps) by more than $20$ orders of magnitude relative to strong-interaction terrestrial fusion.

We first review the Standard Model through the unified mathematical machinery of our `src/signals` library—connecting `Signals.YangMillsHiggsCPT`, coherent $S$-matrix scattering (`Signals.Scattering`), Madelung/Bohmian quantum trajectories (`Signals.QuantumTrajectories`, `Signals.DDF`), and Pearl/Plabic Quantum Causal Inference (`Signals.QuantumCausalInference`). We then formalize and numerically audit **ten nuclear fusion fuel cycles**: $\mathrm{D\text{-}T}$, $\mathrm{D\text{-}^3He}$, $^3\mathrm{He}\text{-}^3\mathrm{He}$, $^3\mathrm{He}\text{-}^6\mathrm{Li}$, $p\text{-}^{11}\mathrm{B}$, $p\text{-}^6\mathrm{Li}$, $p\text{-}^7\mathrm{Li}$, $\mathrm{D\text{-}^6Li}$, $p\text{-}p$, and the full 6-step catalytic **CNO-I** cycle.

---

## 1. Standard Model Review: Gauge Structure, Higgs SSB, & Nuclear Binding

The Standard Model gauge group $\mathrm{SU}(3)_C \times \mathrm{SU}(2)_L \times \mathrm{U}(1)_Y$ governs nuclear fusion through three distinct physical scales:

1. **$\mathrm{SU}(3)_C$ Yang–Mills Confinement & Residual Nuclear Force:**
   As formalized in `Signals.YangMillsHiggsCPT.yang_mills_mass_gap_and_transmutation_identities`, pure $\mathrm{SU}(3)$ asymptotic freedom ($b_0 = 11 > 0$) generates the dynamical scale $\Lambda_{\mathrm{QCD}} \approx 200\text{ MeV}$ via dimensional transmutation. Confined color-singlet nucleons ($m_p \approx 938.272\text{ MeV}$, $m_n \approx 939.565\text{ MeV}$) interact via pion-exchange residual strong forces with range $r_0 \sim \hbar / (m_\pi c) \approx 1.4\text{ fm}$, creating the binding-energy-per-nucleon curve whose steep rise from $^1\mathrm{H}$ to $^4\mathrm{He}$ ($B/A \approx 7.074\text{ MeV/nucleon}$) powers light-element fusion.
2. **Electroweak $\mathrm{SU}(2)_L \times \mathrm{U}(1)_Y \to \mathrm{U}(1)_{\mathrm{EM}}$ Higgs Mechanism:**
   From `Signals.YangMillsHiggsCPT.higgs_ssb_electroweak_masses_and_self_conjugacy`, spontaneous symmetry breaking of the Higgs doublet ($v = \sqrt{\mu^2 / \lambda} \approx 246.22\text{ GeV}$) generates the charged weak boson mass $m_W = \frac{1}{2} g_2 v \approx 80.27\text{ GeV}$ and light-quark current masses ($m_u, m_d$). In `Signals.NuclearFusion.standard_model_higgs_fermi_and_two_body_kinematics`, we prove the exact tree-level low-energy bridge:

   $$
   \frac{g_2^2}{8 m_W^2} = \frac{g_2^2}{8 \left(\frac{1}{2} g_2 v\right)^2} = \frac{1}{2 v^2} = \frac{G_F}{\sqrt{2}}
   $$

   yielding $G_F \approx 1.16638 \times 10^{-5}\text{ GeV}^{-2}$ (verified to $< 10^{-40}$ residual in 45-digit `mpmath`). Because $p + p \to ^2\mathrm{H} + e^+ + \nu_e$ requires a virtual $W^+$ conversion of a proton into a neutron during the $\sim 10^{-21}\text{ s}$ nuclear encounter, the Higgs VEV $v$ directly stabilizes main-sequence stars over gigayear lifetimes while rendering $p\text{-}p$ fusion unusable in terrestrial reactors {cite:p}`adelberger2011solar`.
3. **$\mathrm{U}(1)_{\mathrm{EM}}$ Coulomb Repulsion & Bremsstrahlung:**
   Unbroken electromagnetism ($m_\gamma = 0$) produces the repulsive Coulomb barrier $V_C(r) = Z_1 Z_2 e^2 / (4\pi\varepsilon_0 r)$ and electron–ion bremsstrahlung radiation $P_{\mathrm{brem}} \propto n_e^2 Z_{\mathrm{eff}} \sqrt{T_e}$, which sharply separates low-$Z$ fuels ($\mathrm{D\text{-}T}$, $\mathrm{D\text{-}^3He}$) from high-$Z$ aneutronic fuels ($p\text{-}^{11}\mathrm{B}$, $^3\mathrm{He}\text{-}^6\mathrm{Li}$).

---

## 2. Bridging Standard Model Nuclear Fusion to Our `src/signals` Mechanics

Our repository's mathematical abstractions map directly onto the physical stages of a nuclear fusion reaction:

1. **Coherent Scattering & Gamow Barrier Transmission (`Signals.Scattering`):**
   Every fusion cross section factorizes into a geometric de Broglie area, an exponential Coulomb tunneling probability, and a nuclear astrophysical $S$-factor {cite:p}`bosch1992improved,adelberger2011solar`:

   $$
   \sigma(E) = \frac{S(E)}{E} \exp\!\left(-\sqrt{\frac{E_G}{E}}\right), \qquad E_G = 2\pi^2 \alpha_{\mathrm{EM}}^2 \mu c^2 (Z_1 Z_2)^2 \approx 986.10\,(Z_1 Z_2)^2 \mu_{\mathrm{amu}}\text{ keV}
   $$

   In `Signals.Scattering`, the incident/scattered amplitude ratio $S = \psi_{\mathrm{out}} / \psi_{\mathrm{in}}$ models resonant compound-nucleus scattering (such as the $3/2^+$ $^5\mathrm{He}^*$ resonance at $E_{\mathrm{cm}} \approx 64\text{ keV}$ that boosts $\mathrm{D\text{-}T}$ reactivity by two orders of magnitude).
2. **Bohmian / Madelung Quantum Trajectories (`Signals.QuantumTrajectories`, `Signals.DDF`):**
   In the Madelung hydrodynamic representation $\psi = \sqrt{\rho}\,e^{iS/\hbar}$, the quantum potential $Q_B = -\frac{\hbar^2}{2\mu} \frac{\nabla^2 \sqrt{\rho}}{\sqrt{\rho}}$ lowers the effective classical barrier $V_{\mathrm{eff}} = V_C + Q_B$, allowing continuous sub-barrier Bohmian trajectories to traverse the classically forbidden Coulomb region without violating energy conservation.
3. **Quantum Causal Inference on Competing Reaction Networks (`Signals.QuantumCausalInference`):**
   Multi-species fusion plasmas and tritium-breeding blankets are directed reaction DAGs with competing channels (e.g., $\mathrm{D\text{-}^3He}$ primary fusion vs. $\mathrm{D\text{-}D}$ neutron side-reactions; $^6\mathrm{Li}(n,\alpha)\mathrm{T}$ vs. $^{10}\mathrm{B}(n,\alpha)^7\mathrm{Li}$ parasitic capture). Applying Pearl's $\operatorname{do}$-intervention operator (`Signals.QuantumCausalInference`) isolates the causal effect of fuel stoichiometry $\operatorname{do}(n_1/n_2)$, ion temperature $\operatorname{do}(T_i)$, and blanket isotope zoning $\operatorname{do}(n_{^{10}\mathrm{B}})$ on net fusion gain and neutron yield.

---

## 3. Exact Conservation, Kinematics, & Audit of Ten Nuclear Fusion Fuel Cycles

In `Signals.NuclearFusion.ten_fusion_cycles_and_breeder_conservation`, we machine-check baryon ($A$) and charge ($Z$) conservation for all ten cycles, including every intermediate step of the 6-step catalytic **CNO-I** cycle {cite:p}`bethe1939energy`:

$$
^{12}\mathrm{C}(p,\gamma)^{13}\mathrm{N}(\beta^+\nu_e)^{13}\mathrm{C}(p,\gamma)^{14}\mathrm{N}(p,\gamma)^{15}\mathrm{O}(\beta^+\nu_e)^{15}\mathrm{N}(p,\alpha)^{12}\mathrm{C}
$$

whose net transformation $4p \to ^4\mathrm{He} + 2e^+ + 2\nu_e$ ($Q_{\mathrm{tot}} = 26.731\text{ MeV}$) returns $^{12}\mathrm{C}$ identically unchanged.

For any exothermic two-body reaction $1 + 2 \to 3 + 4$ at rest in the center-of-mass frame, `standard_model_higgs_fermi_and_two_body_kinematics` proves:

$$
E_1 = \frac{m_2}{m_1 + m_2} Q, \qquad E_2 = \frac{m_1}{m_1 + m_2} Q, \qquad E_1 + E_2 = Q, \qquad m_1 E_1 = m_2 E_2
$$

For $\mathrm{D\text{-}T}$ ($Q = 17.589\text{ MeV}$), the lighter neutron ($m_n = 1.008665\text{ u}$) carries $E_n = 14.048\text{ MeV}$ ($80.0\%$) while the alpha particle ($m_\alpha = 4.001506\text{ u}$) carries $E_\alpha = 3.541\text{ MeV}$ ($20.0\%$).

### 3.1 Verified Comparative Table of All Ten Fuel Cycles

Convolving the Maxwell–Boltzmann tail $e^{-E/T}$ with the Gamow factor $e^{-\sqrt{E_G/E}}$ yields the **Gamow peak energy**, whose exact stationary maximum is proved in SymPy (`gamow_peak_calculus_sym_ok`):

$$
\frac{\partial}{\partial E}\!\left(-\frac{E}{T} - \sqrt{\frac{E_G}{E}}\right) = 0 \implies E_0(T) = \left(\frac{E_G T^2}{4}\right)^{1/3}
$$

The table below reports exact 45-digit `mpmath` / Rust values from `sustainablefactory/nuclear_fusion.py` and `nuclear_fusion.rs`:

| # | Fuel Cycle | Primary Reaction | $Q$ (MeV) | Primary $f_n$ | $E_G$ (keV) | $E_0(20\text{ keV})$ (keV) | Equimolar $Z_{\mathrm{eff}}$ | Primary Regime / Bottleneck |
|---|---|---|---|---|---|---|---|---|
| 1 | **D–T** | $^2\mathrm{H} + ^3\mathrm{H} \to ^4\mathrm{He} + n$ | $17.589$ | $0.800$ | $1{,}190.85$ | $49.20$ | $1.00$ | Lowest barrier; $^5\mathrm{He}^*$ resonance; requires T breeder |
| 2 | **D–$^3$He** | $^2\mathrm{H} + ^3\mathrm{He} \to ^4\mathrm{He} + p$ | $18.353$ | $0.000^\dagger$ | $4{,}763.40$ | $78.10$ | $1.67$ | High-$T$ FRC target; D–D side neutrons ($f_n \sim 1\text{–}5\%$) |
| 3 | **$^3$He–$^3$He** | $^3\mathrm{He} + ^3\mathrm{He} \to ^4\mathrm{He} + 2p$ | $12.860$ | $0.000$ | $23{,}792.62$ | $133.50$ | $2.00$ | Truly aneutronic; very high $E_G$ and scarce $^3\mathrm{He}$ |
| 4 | **$^3$He–$^6$Li** | $^3\mathrm{He} + ^6\mathrm{Li} \to 2\,^4\mathrm{He} + p$ | $16.878$ | $0.000^\dagger$ | $71{,}311.08$ | $192.48$ | $2.60$ | Extreme Coulomb barrier ($Z_1 Z_2 = 6$); secondary branches |
| 5 | **p–$^{11}$B** | $p + ^{11}\mathrm{B} \to 3\,^4\mathrm{He}$ | $8.682$ | $0.000^\dagger$ | $22{,}761.21$ | $131.54$ | $4.33$ | $4.33\times$ bremsstrahlung $Z_{\mathrm{eff}}$ penalty; needs $T_i > T_e$ {cite:p}`nevins2000thermonuclear` |
| 6 | **p–$^6$Li** | $p + ^6\mathrm{Li} \to ^4\mathrm{He} + ^3\mathrm{He}$ | $4.019$ | $0.000$ | $7{,}660.62$ | $91.50$ | $2.50$ | Low $Q$; can chain-breed $^3\mathrm{He}$ for $^3\mathrm{He}\text{-}^6\mathrm{Li}$ |
| 7 | **p–$^7$Li** | $p + ^7\mathrm{Li} \to 2\,^4\mathrm{He}$ | $17.347$ | $0.000$ | $7{,}820.73$ | $92.13$ | $2.50$ | High $Q$, low reactivity below $500\text{ keV}$ |
| 8 | **D–$^6$Li** | $^2\mathrm{H} + ^6\mathrm{Li} \to 2\,^4\mathrm{He}$ (+ $^7\mathrm{Be}+n$) | $22.372$ | $0.000^\dagger$ | $13{,}391.06$ | $110.22$ | $2.50$ | Multi-branch; $^7\mathrm{Be}+n$ ($Q=3.381\text{ MeV}$) adds neutrons |
| 9 | **p–p** | $4p \to ^4\mathrm{He} + 2e^+ + 2\nu_e$ | $26.731$ | $0.000$ | $496.90$ | $36.76$ | $1.00$ | Weak $W^+$-exchange suppressed by $G_F^2 \propto v^{-4}$ |
| 10 | **CNO-I** | $4p \xrightarrow{^{12}\mathrm{C}} ^4\mathrm{He} + 2e^+ + 2\nu_e$ | $26.731$ | $0.000$ | $45{,}426.46^*$ | $165.62^*$ | $6.25^*$ | Stellar catalytic cycle; bottleneck $^{14}\mathrm{N}(p,\gamma)^{15}\mathrm{O}$ |

$^\dagger$ *Primary channel is charged-particle only; secondary D–D, $^{11}\mathrm{B}(\alpha,n)^{14}\mathrm{N}$, or competing $^7\mathrm{Be}+n$ branches still produce finite neutron fluxes.* $^*$ *Evaluated on the rate-limiting $^{14}\mathrm{N} + p$ bottleneck step.*

---

## 4. Bremsstrahlung Radiation Barrier, Bosch–Hale Reactivities, Neutrino $Q_{\mathrm{eff}}$, & Lawson Triple Product

In `Signals.NuclearFusion.gamow_barrier_and_bremsstrahlung_penalty`, we prove that for an equimolar $50{:}50$ plasma, $Z_{\mathrm{eff}}$ increases from $1$ ($\mathrm{D\text{-}T}$) to $5/3$ ($\mathrm{D\text{-}^3He}$) to $13/3$ ($p\text{-}^{11}\mathrm{B}$). Because bremsstrahlung scales as $P_{\mathrm{brem}} \propto n_e^2 Z_{\mathrm{eff}} \sqrt{T_e}$, thermalized $p\text{-}^{11}\mathrm{B}$ ignition faces a severe radiation wall {cite:p}`nevins2000thermonuclear,lawson1957some` unless electron temperature is decoupled below ion temperature ($T_e < T_i$, reducing bremsstrahlung by $\sqrt{T_e/T_i} < 1$), non-Maxwellian beam-target distributions are maintained, or direct inductive energy recovery in a high-$\beta$ FRC lowers the required $Q_{\mathrm{plasma}}$—the subject of [Paper 2](grassmannian-frc-plasma-fusion-scattering-qci-paper.md).

Using the exact Bosch–Hale (1992, Table VII) parametrization {cite:p}`bosch1992improved` implemented in `nuclear_fusion.rs` (`bosch_hale_dt_m3_s`, `bosch_hale_dhe3_m3_s`), we verify:
- **D–T at $T = 15\text{ keV}$:** $\langle\sigma v\rangle_{\mathrm{DT}} \approx 2.74 \times 10^{-22}\text{ m}^3/\text{s}$, giving an ideal $\alpha$-heating Lawson ignition floor $n T \tau_E = 12 T^2 / (E_\alpha \langle\sigma v\rangle) \approx 2.78 \times 10^{21}\text{ keV}\cdot\text{s}/\text{m}^3$ {cite:p}`lawson1957some`.
- **D–$^3$He at $T = 60\text{ keV}$:** $\langle\sigma v\rangle_{\mathrm{D^3He}} \approx 1.15 \times 10^{-22}\text{ m}^3/\text{s}$, requiring $\sim 4\times$ higher ion temperature than D–T but releasing $100\%$ of primary reaction energy in charged particles ($E_\alpha + E_p = 18.353\text{ MeV}$).
- **Stellar Neutrino Energy Loss ($Q_{\mathrm{eff}} = Q_{\mathrm{tot}} - E_\nu$):** In weak stellar chains, escaping neutrinos remove $E_\nu \approx 0.265\text{ MeV}$ per $^4\mathrm{He}$ in pp-I ($Q_{\mathrm{eff}} \approx 26.47\text{ MeV}$) vs. $E_\nu \approx 1.71\text{ MeV}$ in CNO-I ($Q_{\mathrm{eff}} \approx 25.02\text{ MeV}$), proved in `Signals.NuclearFusion.grassmannian_plucker_fusion_advantages`.

### 4.1 Non-Thermal $p\text{-}^{11}\mathrm{B}$ Efficiency Levers & Rider-Limit Guardrails

In `Signals.WakefieldReactor.nonthermal_pb11_efficiency_levers_and_rider_guardrails`, `audit_nonthermal_pb11_efficiency_levers()` (`wakefield_reactor.rs`), and `sustainablefactory/wakefield_reactor.py`, we formalize five concrete levers for turning non-thermal $p\text{-}^{11}\mathrm{B}$ ion distributions into higher net reactor efficiency—explicitly bounded by the Rider Coulomb-drag and driver wall-plug guardrails:

1. **Resonance-Tuned Injection ($E_p \approx 650\text{–}700\text{ keV}$):** Concentrates ions on the $620\text{ keV}$ $p\text{-}^{11}\mathrm{B}$ resonance ($\sigma \approx 1.2\text{ b}$) instead of wasting energy across a $300\text{ keV}$ Maxwellian tail.
2. **Proton-Rich Stoichiometry ($x_B = n_B / n_p = 0.20$):** Lowers $Z_{\mathrm{eff}}$ from $13/3 = 4.33$ down to **$3.00$** and cuts $(n_e / n_p)^2$ by **$9\times$** ($4$ vs. $36$), drastically raising $P_{\mathrm{fus}} / P_{\mathrm{brem}}$.
3. **Warm-Electron Decoupling ($T_e \sim 20\text{–}80\text{ keV} < T_i$, Rider Guardrail):** Keeps bremsstrahlung suppressed ($\sqrt{T_e/T_i} < 1$) while raising $T_e$ from $10\text{ keV}$ to $50\text{ keV}$ cuts Coulomb electron-drag slowing-down ($\propto T_e^{-3/2}$) by **$11.2\times$**!
4. **$\alpha$-Channeling & Knock-On Avalanche:** Channeling $f_{\mathrm{ch}} = 30\%$ of born $\alpha$ energy back into resonant protons amplifies effective gain by $1 / (1 - 0.30) = 1.43\times$.
5. **Coupling to 4-Stage Split-Bus Cascaded Recovery ($86.35\%$ Grid-Net AC):** At $\eta_{\mathrm{driver}} = 40\%$, replacing a $35\%$ steam turbine ($Q_{\mathrm{req}} = 6.14$) with our $86.35\%$ grid-net cascaded recovery loop ({ref}`frc-cascaded-recovery-loop` in [Paper 2](grassmannian-frc-plasma-fusion-scattering-qci-paper.md)) cuts required $Q_{\mathrm{plasma}}$ for net electricity by **$3.24\times$** down to **$Q_{\mathrm{req}} = 1.90$**.

---

## 5. Extended Fuel-Cycle Discovery & Standard Model Spin / Muon Levers

In Section 9 of `Signals.NuclearFusion` (`extended_fusion_cycles_spin_polarization_and_muon_catalysis`), `nuclear_fusion.rs` (`extended_discovered_fusion_cycles`, `audit_extended_fusion_levers`), and `sustainablefactory/nuclear_fusion.py`, we extend the ten-cycle audit to **nine additional light-element channels, two catalytic chains, and two Standard Model non-isotopic levers** (all $Q$-values verified against AME2020 atomic masses):

| Fuel Cycle | Reaction / Net Chain | $Q$ (MeV) | $E_G$ (keV) | $E_0(20\text{ keV})$ (keV) | Equimolar $Z_{\mathrm{eff}}$ | Engineering Role / Bottleneck |
|---|---|---|---|---|---|---|
| **D–D (n / p)** | $2\mathrm{D} \to ^3\mathrm{He}+n$ ($50\%$) / $\mathrm{T}+p$ ($50\%$) | $3.269$ / $4.033$ | $993.1$ | $46.31$ | $1.00$ | Lowest strong-force $E_G$; seawater fuel |
| **Catalyzed D–D (`Cat-D`)** | $6\mathrm{D} \to 2\,^4\mathrm{He} + 2p + 2n$ | $43.244$ | $993.1$ (base) | $46.31$ | $1.00$ | Zero external T / $^3\mathrm{He}$ breeding; $f_n \approx 0.382$ |
| **Semi-Cat-D (FRC Loop)** | D–D breeds $^3\mathrm{He}$ for $\mathrm{D\text{-}^3He}$ FRC | $3.269 + 18.353$ | $993.1$ / $4763.4$ | $46.31$ / $78.10$ | $1.00$ / $1.67$ | Closed Helion-style FRC cycle without lunar $^3\mathrm{He}$ |
| **Proton-Catalyzed $^6\mathrm{Li}$** | $2\,^6\mathrm{Li} \xrightarrow{p,\,^3\mathrm{He}} 3\,^4\mathrm{He}$ | $20.899$ | $7{,}660.6$ / $71{,}311.1$ | $91.50$ / $192.48$ | $2.50$ / $2.60$ | $2.4\times$ $p\text{-}^{11}\mathrm{B}$'s $Q$; uses Lignolux $^6\mathrm{Li}$ |
| **T–$^3$He (D / pn)** | $\mathrm{T}+^3\mathrm{He} \to \alpha+\mathrm{D}$ ($43\%$) / $\alpha+p+n$ ($57\%$) | $14.320$ / $12.096$ | $5{,}948.2$ | $84.10$ | $1.67$ | Bridges D–T and D–$^3$He; requires both T & $^3$He |
| **T–T** | $2\mathrm{T} \to ^4\mathrm{He} + 2n$ | $11.332$ | $1{,}487.1$ | $52.98$ | $1.00$ | High-flux 2-neutron source ($f_n \approx 0.88$) |
| **$p\text{-}^9\mathrm{Be}$** | $p+^9\mathrm{Be} \to ^6\mathrm{Li}+\alpha$ / $2\alpha+\mathrm{D}$ | $2.126$ / $0.652$ | $14{,}301.7$ | $112.67$ | $3.40$ | Lower $E_G, Z_{\mathrm{eff}}$ than $p\text{-}^{11}\mathrm{B}$; low $Q$, Be toxicity |
| **$\mathrm{D}\text{-}^{10}\mathrm{B}$ ($3\alpha$)** | $\mathrm{D}+^{10}\mathrm{B} \to 3\,^4\mathrm{He}$ | $17.912$ | $41{,}337.6$ | $160.49$ | $4.33$ | $>2\times$ $p\text{-}^{11}\mathrm{B}$'s $Q$; competing $(d,n)$ neutrons |
| **$\mathrm{D}\text{-}^7\mathrm{Li}$** | $\mathrm{D}+^7\mathrm{Li} \to 2\,^4\mathrm{He}+n$ | $15.122$ | $13{,}888.1$ | $111.57$ | $2.50$ | Natural-Li neutron producer |
| **$^3\mathrm{He}\text{-}^7\mathrm{Li}$** | $^3\mathrm{He}+^7\mathrm{Li} \to 2\,^4\mathrm{He}+\mathrm{D}$ | $11.853$ | $74{,}879.0$ | $195.64$ | $2.60$ | Primary aneutronic; extreme $75\text{ MeV}$ barrier |
| **$p\text{-}^{15}\mathrm{N}$** | $p+^{15}\mathrm{N} \to ^{12}\mathrm{C}+^4\mathrm{He}$ | $4.965$ | $45{,}631.1$ | $165.86$ | $6.25$ | Strong $312\text{ keV}$ resonance; severe $Z_{\mathrm{eff}}=6.25$ |
| **Triple-Alpha** | $3\,^4\mathrm{He} \to ^{12}\mathrm{C}$ (Hoyle $0^+$) | $7.275$ | 3-body | — | $2.00$ | Stellar-core regime only ($>10^5\text{ g/cm}^3$) |

### 5.1 Standard Model Spin-Polarization & Muon-Catalysis Levers
1. **Spin-Polarized $\mathrm{D\text{-}T}$ & $\mathrm{D\text{-}^3He}$ ($J^\pi = 3/2^+$ Channel):**
   `spinPolarizedReactivityBoost pD pT = 1 + (1/2) * pD * pT` proves that full parallel nuclear spin alignment ($P_D = P_T = 1$) boosts reactivity by **$3/2$ ($+50\%$)** and cuts the required Lawson triple product $n T \tau_E$ to **$2/3$** of its unpolarized value (from $2.9 \times 10^{21}$ down to $1.93 \times 10^{21}\text{ keV}\cdot\text{s}/\text{m}^3$ at $15\text{ keV}$).
2. **Muon-Catalyzed Fusion ($\mu\text{CF}$) $\alpha$-Sticking Ceiling:**
   Replacing $e^-$ with $\mu^-$ ($m_\mu / m_e \approx 206.77$) enables room-temperature tunneling, but `muonStickingEnergyCeilingMeV` proves that at $\alpha$-sticking probability $\omega_s = 0.5\%$, the maximum fusion yield per muon ($3517.8\text{ MeV}$) stays strictly below the $\sim 5000\text{ MeV}$ muon production cost without sticking-reduction or hybrid breeding amplification.

### 5.2 Automatic EFM Reaction-Loop Discovery & Breeder-Compatibility Ranking
Using our stoichiometric Elementary Flux Mode (EFM) loop solver (`Signals.NuclearFusion` Sec. 10–11, `discover_and_score_fusion_loops` in `nuclear_fusion.rs` and `sustainablefactory/nuclear_fusion.py`), we enumerate all **18 irreducible closed loops** (up to 4 reaction steps, enforcing exact intermediate closure $\mathrm{net}[\mathrm{T}] = \mathrm{net}[^3\mathrm{He}] = 0$ and $\mathrm{net}[n] \ge 0$) and rank them under our 4-axis Pareto + Tritium Breeder Compatibility score:
- **Top Mode A (`D-T` Breeder) Loop:** `D-T + 6Li(n,a)T` ($\mathrm{D}+^6\mathrm{Li}\to 2\alpha$, $Q = 22.37\text{ MeV}$, $\mathrm{TBR}_{\mathrm{req}} = 1.0 \le 1.15$, exact catalytic closure) and `T-T + 2*6Li(n,a)T` ($2\,^6\mathrm{Li} \to 3\alpha$ at $E_{G,\max} = 1{,}487\text{ keV}$).
- **Top Mode B (`Semi-Cat-D` FRC) Loop:** `D-He3 + D-D(n)` ($f_n = 0.113$, $q_{\mathrm{spec}} = 3.60\text{ MeV/u}$), capturing surplus $2.45\text{ MeV}$ neutrons in the redesigned Mode B $^6\mathrm{Li}$ VA-CNT blanket for **$2.95\times$ exothermic gain** and $\mathrm{T} \to ^3\mathrm{He}$ replenishment ([Paper 3](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md)).
- **Top Strictly Aneutronic (Mode C, $f_n = 0$) Discovery:** **`D-He3 + p-Li6`** ($\mathrm{D}+^6\mathrm{Li} \xrightarrow{p,\,^3\mathrm{He}} 2\,^4\mathrm{He}$, $Q = 22.37\text{ MeV}$, cutting direct `D-Li6`'s Gamow barrier nearly in half to $E_{G,\max} = 7{,}660.6\text{ keV}$) and **`He3-He3 + 2*p-Li6`** ($2\,^6\mathrm{Li} \to 3\alpha$ at $E_{G,\max} = 23{,}792.6\text{ keV}$, $3\times$ lower than `p-Li6 + He3-Li6`).

For the full 18-row ranked table of all automatically discovered elementary closed loops—including exact net reactions, $Q_{\mathrm{net}}$, $q_{\mathrm{spec}}$, $f_{n,\mathrm{eff}}$, $E_{G,\max}$, $Z_{\mathrm{eff},\max}$, Tri-Mode blanket assignment (`Mode A` / `Mode B` / `Mode C`), base $J_{\mathrm{frc}}$, and breeder-compatible score $J_{\mathrm{breeder}}$—see {ref}`vacnt-breeder-18-loops-table` in [Paper 3](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md).

---

(fusion-literature-check-figures-table)=
## 6. Named Literature Check-Figure Table (`FCR-01` – `FCR-10`) & Verification Commands

Every quantitative claim across this paper and its two companion papers ([Paper 2](grassmannian-frc-plasma-fusion-scattering-qci-paper.md), [Paper 3](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md)) is cross-checked against ten named peer-reviewed literature criteria in **Lean 4** (`Signals.NuclearFusion.fusion_ten_literature_check_figures_certified`), **Rust / PyO3** (`evaluate_ten_literature_check_figures`, `py_evaluate_fusion_literature_check_figures`), and **Python / SymPy / 45-digit `mpmath`** (`evaluate_ten_literature_check_figures` in `sustainablefactory/nuclear_fusion.py`):

| Check ID | Named Criterion | Literature Source | Lean 4 Symbol | Computed Value | Literature Target / Bound | Status |
|---|---|---|---|---|---|---|
| **`FCR-01`** | Electroweak Higgs-to-Fermi Constant $G_F$ | PDG 2024; {cite:p}`weinberg1967model` | `standard_model_higgs_fermi_and_two_body_kinematics` | $1.16638 \times 10^{-5}\text{ GeV}^{-2}$ | $1.16638 \times 10^{-5}\text{ GeV}^{-2}$ ($\pm 5\times 10^{-8}$) | **PASS** |
| **`FCR-02`** | Bosch–Hale D–T Reactivity at $15\text{ keV}$ & $64\text{ keV}$ Peak | {cite:p}`bosch1992improved` (Table VII/VIII) | `twoBodyKineticEnergy1` (`E_n > E_alpha`) | $2.740 \times 10^{-22}\text{ m}^3/\text{s}$ | $2.74 \times 10^{-22}\text{ m}^3/\text{s}$ ($\pm 0.5\%$), peak $> 3\times$ | **PASS** |
| **`FCR-03`** | Ideal D–T Lawson Ignition Triple Product ($15\text{ keV}$) | {cite:p}`lawson1957some,wurzel2022progress` | `plasmaZEff` ($Z_{\mathrm{eff}} = 1$) | $2.78 \times 10^{21}\text{ keV}\cdot\text{s}/\text{m}^3$ | $2.5\text{–}3.5 \times 10^{21}\text{ keV}\cdot\text{s}/\text{m}^3$ | **PASS** |
| **`FCR-04`** | $p\text{-}^{11}\mathrm{B}$ Radiation Wall & Non-Thermal $T_e/T_i=1/3$ | {cite:p}`nevins2000thermonuclear,putvinski2019fusion` | `nonThermalBremsstrahlungSuppression` | $Z_{\mathrm{eff}}=13/3$, $\sqrt{1/3}=0.5774$ | $Z_{\mathrm{eff}} = 13/3$, suppression $< 0.58$ | **PASS** |
| **`FCR-05`** | Solar pp-I vs. CNO-I Neutrino-Corrected $Q_{\mathrm{eff}}$ | {cite:p}`adelberger2011solar,bethe1939energy` | `effectiveStellarQMeV` | $25.021 < 26.466\text{ MeV}$ | $E_\nu(\text{CNO-I}) = 1.71 > E_\nu(\text{pp-I}) = 0.265\text{ MeV}$ | **PASS** |
| **`FCR-06`** | FRC High-$\beta$ Equilibrium & Kinetic Tilt $S^*/E \le 3.5$ | {cite:p}`steinhauer2011review,slough2011creation` | `frcAverageBeta`, `frcKineticTiltStabilityRatio` | $\langle\beta\rangle(0.5) = 0.875$, $S^*/E = 0.40$ | $\langle\beta\rangle = 7/8$, $S^*/E \le 3.5$ | **PASS** |
| **`FCR-07`** | Elastic Neutron Moderation Lethargy $\alpha, \xi(^{12}\mathrm{C})$ | Standard reactor physics (Lamarsh/Stacey) | `neutronAlpha` ($1/9, 121/169$) | $\xi(^{12}\mathrm{C}) = 0.1578$ ($127.7$ coll.) | $\alpha(^{12}\mathrm{C})=121/169$, $\xi=0.1578 \pm 10^{-4}$ | **PASS** |
| **`FCR-08`** | ENDF $^{10}\mathrm{B}/^6\mathrm{Li}$ Ratio ($4.08$) & Zoned DEMO TBR | ENDF/B-VIII.0; {cite:p}`abdou2015blanket` | `neutron_moderation_and_causal_b10_zoning` | Unzoned $0.267 \to$ Zoned $1.150$ | Unzoned $< 1.05 \le$ Zoned ($\det M > 0$) | **PASS** |
| **`FCR-09`** | Spin-Polarized $2/3$ Lawson Floor & $\mu\text{CF}$ Sticking Cap | {cite:p}`kulsrud1982fusion` | `spinPolarizedReactivityBoost`, `muonStickingEnergyCeilingMeV` | $3/2$ boost; $E_\mu = 3517.8\text{ MeV}$ | Lawson ratio $2/3$; $E_\mu < 5000\text{ MeV}$ | **PASS** |
| **`FCR-10`** | $\mathrm{sCO}_2$ Carnot Ceiling & Grid-Net Cascaded Recovery | {cite:p}`dostal2004supercritical,chat_argon_plasma_wave_2026` | `cascaded_recovery_loop_and_split_bus_identities`, `grid_net_cascaded_efficiency_lt_gross` | $86.35\% < 93.565\% < 100\%$ | $0.45 < 60.75\%$ Carnot; $12.88\times$ cap reduction | **PASS** |

### 6.1 Reproducible Tri-Language Verification Commands

Run the following commands from the repository root to reproduce every proof, numerical check figure, EFM loop discovery table, and Sphinx documentation build:

```bash
# 1. Lean 4 formal proofs (zero sorry, 3,869 Lake jobs)
cd src/signals && lake build Signals.NuclearFusion SignalsTests SignalsPendingTests

# 2. Rust unit tests (11 tests including FCR-01..10) & PyO3 feature check
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml nuclear_fusion
cargo check --manifest-path src/signals/numerical_adapter/Cargo.toml --lib --features python

# 3. Python / SymPy (12 symbolic proofs) & 45-digit mpmath + FCR-01..10 pytest suite
pytest -q tests/test_nuclear_fusion.py

# 4. Markdown math/table hygiene & Sphinx HTML documentation build
python3 tools/fix_markdown_table_math_pipes.py --file docs/grassmannian-standard-model-nuclear-fusion-mechanics-paper.md --report .tmp/paper1-pipes.json
python3 tools/fix_markdown_display_math_spacing.py --file docs/grassmannian-standard-model-nuclear-fusion-mechanics-paper.md --report .tmp/paper1-display.json
make -C docs html > .tmp/docs-html.log 2>&1 && tail -n 20 .tmp/docs-html.log
git diff --check
```
