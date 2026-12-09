---
title: "Field-Reversed Configuration (FRC) Applied Fusion: High-Beta Equilibrium, Pulsed Cermet–Sendust Electromagnets, Neutron Scattering Trajectories, Direct Inductive Recovery, and Quantum Causal Plasma Control"
description: "An arXiv-ready MyST Markdown formal verification and applied fusion engineering paper modeling Field-Reversed Configuration (FRC) plasma equilibrium (Barnes-Seyler-Anderson average beta, 3D adiabatic compression), direct inductive energy recovery, Lignolux Cermet-Z / Sendust / Fe16N2 / D-Vitrimer pulsed electromagnets, neutron elastic scattering moderation trajectories, and Quantum Causal Inference plasma control in Lean 4, Rust, and Python/SymPy."
---

(grassmannian-frc-plasma-fusion-scattering-qci-paper)=
# Field-Reversed Configuration (FRC) Applied Fusion: High-$\beta$ Equilibrium, Pulsed Cermet–Sendust Electromagnets, Neutron Scattering Trajectories, Direct Inductive Recovery, and Quantum Causal Plasma Control

- **Authors:** Wes Turner
- **Subjects:**
  - Plasma Physics (`physics.plasm-ph`); Applied Physics (`physics.app-ph`); Nuclear Theory (`nucl-th`); Logic & Formal Verification (`cs.LO`)
- **Epistemic Status & Scope Declaration:**
  - **Verified Mathematical & Computational Core (`Signals.NuclearFusion`, `Signals.MHD`, Rust, SymPy, 45-digit `mpmath`):** Formalized in {download}`src/signals/Signals/NuclearFusion.lean <../src/signals/Signals/NuclearFusion.lean>` (`frc_equilibrium_adiabatic_bias_and_recovery_identities`, `neutron_moderation_and_causal_b10_zoning`), cross-checked in {download}`src/signals/numerical_adapter/src/nuclear_fusion.rs <../src/signals/numerical_adapter/src/nuclear_fusion.rs>` and {download}`sustainablefactory/nuclear_fusion.py <../sustainablefactory/nuclear_fusion.py>`.
  - **Open Experimental & Materials Boundary (`Signals.Pending.AppliedFusionBreederPendingBoundary`):** Experimental FRC energy confinement time $\tau_E$, tilt/rotational MHD stability, $>99\%$ inductive recovery claims, Cermet-Z $12\text{–}15\text{ T}$ hoop-stress/AC-loss calorimetry, and $\mathrm{Fe}_{16}\mathrm{N}_2$ $1\text{ Hz}$ thermal cycling are explicitly isolated in {download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>`.
- **Primary Chat & Scholarly Provenance:**
  - {download}`data/chats/Lignolux Enhances Fusion Production Design .md <../data/chats/Lignolux Enhances Fusion Production Design .md>` (lines 34–68, 4234–4272: Helion Polaris/Orion pulsed FRC architecture, Cermet-Z SWCNT/Red Mud conductor, Sendust zero-magnetostriction flux concentrator, $\mathrm{Fe}_{16}\mathrm{N}_2$ permanent bias inserts, D-Vitrimer Lignolux potting, $200\,\mu\mathrm{m}$ gyroid $\mathrm{sCO}_2$ cooling, and ZnO SIL-3 acoustic telemetry) {cite:p}`chat_lignolux_fusion_2026`.
  - Scholarly references: {cite:p}`steinhauer2011review,slough2011creation,bosch1992improved,lawson1957some`.
  - Companion documents: [Research Plan](standard-model-applied-frc-fusion-breeder-research-plan.md), [Paper 1: Standard Model & Ten Fusion Fuel Cycles](grassmannian-standard-model-nuclear-fusion-mechanics-paper.md), [Paper 3: Hybrid $^6\mathrm{Li}$–$^{10}\mathrm{B}$–$^{11}\mathrm{B}$–VA-CNT Tritium Breeder Loop](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md).

---

## Abstract

A Field-Reversed Configuration (FRC) is a compact, elongated, purely poloidal-field plasmoid whose volume-averaged plasma beta obeys the Barnes–Seyler–Anderson relation $\langle\beta\rangle = 1 - x_s^2 / 2 \in [1/2, 1]$ {cite:p}`steinhauer2011review`. Because fusion power density scales as $\beta^2 B^4$ and synchrotron radiation drops sharply inside a high-$\beta$ magnetic null, colliding and magnetically compressed FRC plasmoids {cite:p}`slough2011creation` are uniquely suited for compact pulsed reactors targeting $\mathrm{D\text{-}^3He}$ and $\mathrm{D\text{-}T}$ regimes with direct inductive energy recovery. We formalize the FRC radial equilibrium, 3D adiabatic compression scaling ($n \propto B^{6/5}$, $T \propto B^{4/5}$), passive $\mathrm{Fe}_{16}\mathrm{N}_2$ bias-field coil energy savings ($29.44\%$ at $2.4\text{ T}$ on $15\text{ T}$), direct inductive recovery net-energy balance, elastic neutron slowing-down trajectories ($\alpha(A)$, $\xi(A)$), and Quantum Causal Inference ($\operatorname{do}$-intervention) coil/fuel control, while auditing the Lignolux Cermet-Z / Sendust pulsed electromagnet proposal against explicit `Signals.Pending` engineering gates.

---

## 1. High-$\beta$ FRC Equilibrium & 3D Adiabatic Compression

In an elongated FRC enclosed by a flux-conserving wall of radius $r_w$ with separatrix radius $r_s$ ($x_s = r_s / r_w \in [0, 1]$), radial force balance $p(r) + B(r)^2 / (2\mu_0) = B_e^2 / (2\mu_0)$ combines with axial tension balance to yield the exact Barnes–Seyler–Anderson volume-averaged beta {cite:p}`steinhauer2011review`:

$$
\langle \beta \rangle = 1 - \frac{x_s^2}{2} \in \left[\frac{1}{2}, 1\right]
$$

At $x_s = 0.5$, $\langle\beta\rangle = 7/8 = 0.875$ (nearly $10\times$ higher than conventional tokamaks). When an external pulsed solenoid compresses the FRC from $B_0$ to $B$ adiabatically in 3D ($\gamma = 5/3$, $p \propto n^{5/3}$, $p \propto B^2$), `Signals.NuclearFusion.frc_equilibrium_adiabatic_bias_and_recovery_identities` proves:

$$
\frac{n}{n_0} = \left(\frac{B}{B_0}\right)^{6/5}, \qquad \frac{T}{T_0} = \left(\frac{B}{B_0}\right)^{4/5}, \qquad \left(\frac{n}{n_0}\right)\left(\frac{T}{T_0}\right) = \left(\frac{B}{B_0}\right)^2
$$

Thus a $4\times$ magnetic-field compression ($B / B_0 = 4$) raises plasma density by $5.278\times$, ion temperature by $3.031\times$, and plasma pressure by exactly $16\times$ (verified to $< 10^{-12}$ closure in `nuclear_fusion.rs` and exact symbolic identity in `nuclear_fusion.py`).

---

## 2. Direct Inductive Energy Recovery & Pulsed Cermet–Sendust–$\mathrm{Fe}_{16}\mathrm{N}_2$ Electromagnets

### 2.1 Direct Inductive Recovery Ledger

In a pulsed FRC (e.g., Helion Polaris/Orion architecture {cite:p}`chat_lignolux_fusion_2026`, lines 39–68, 4260–4263), expanding fusion-heated plasma pushes back against the confining magnetic field, directly inducing reverse current in the compression coils to recharge the capacitor bank. Modeling magnetic input $E_{\mathrm{mag}}$, fusion yield $E_{\mathrm{fus}}$, charged-particle fraction $f_{\mathrm{ch}}$, direct inductive recovery efficiency $\eta_{\mathrm{rec}}$, and thermal Brayton efficiency $\eta_{\mathrm{th}}$:

$$
E_{\mathrm{net}} = \eta_{\mathrm{rec}}\left(E_{\mathrm{mag}} + f_{\mathrm{ch}} E_{\mathrm{fus}}\right) + \eta_{\mathrm{th}}(1 - f_{\mathrm{ch}}) E_{\mathrm{fus}} - E_{\mathrm{mag}}
$$

In `frc_equilibrium_adiabatic_bias_and_recovery_identities`, we prove that $E_{\mathrm{net}}$ is strictly increasing in $\eta_{\mathrm{rec}}$. For a representative $\mathrm{D\text{-}^3He}$ pulse ($E_{\mathrm{mag}} = 10\text{ MJ}$, $E_{\mathrm{fus}} = 15\text{ MJ}$, $f_{\mathrm{ch}} = 0.85$, $\eta_{\mathrm{rec}} = 0.85$, $\eta_{\mathrm{th}} = 0.40$), $E_{\mathrm{net}} = +10.2375\text{ MJ}$ per pulse—whereas a $40\%$ thermal-only plant would require $Q_{\mathrm{plasma}} > 1.5$ just to break even.

*Epistemic Audit:* While the chat log proposes $>99\%$ inductive recovery via LIG/Boron geometric rectifiers (`Lignolux Enhances Fusion Production Design .md`, line 4262), real pulsed circuits incur resistive $I^2 R$, IGBT/solid-state switching, and eddy-current losses. Our `AppliedFusionBreederPendingBoundary` enforces $0 < \eta_{\mathrm{rec}} \le 1$ and requires full-circuit calorimetric calibration before promoting any $\eta_{\mathrm{rec}} > 0.90$ claim.

### 2.2 Passive $\mathrm{Fe}_{16}\mathrm{N}_2$ Bias-Field Savings & Lignolux Coil Stack

Per `Lignolux Enhances Fusion Production Design .md` (lines 4240–4272), the proposed $1\text{ Hz}$ pulsed coil stack combines:
- **Cermet-Z SWCNT / Red Mud conductor** (targeting $>1\text{ GPa}$ hoop yield strength and reduced $>10\text{ kHz}$ skin-effect loss),
- **Sendust ($\mathrm{Fe}\text{-}\mathrm{Si}\text{-}\mathrm{Al}$) sintered flux concentrator** (near-zero magnetostriction to damp $1\text{ Hz}$ mechanical fatigue),
- **Laser-programmed $\mathrm{Fe}_{16}\mathrm{N}_2$ 3D gyroid bias inserts** ($2.4\text{–}2.9\text{ T}$ passive background field),
- **D-Vitrimer Lignolux potting** ($T_v = 175^\circ\mathrm{C}$ self-healing + $^2\mathrm{H}$ moderation + $200\,\mu\mathrm{m}$ internal $\mathrm{sCO}_2$ quench channels keeping $\mathrm{Fe}_{16}\mathrm{N}_2$ below its $200^\circ\mathrm{C}$ decomposition limit), and
- **ZnO piezo-acoustic SIL-3 telemetry** ($22.4\text{ kHz}$ diagnostic ping between pulses, $100\text{ kHz}$ localized induction healing).

Using `biasFieldCoilEnergyFraction`, a passive bias field $B_{\mathrm{bias}}$ reduces the pulsed capacitor-bank energy fraction to $((B_{\mathrm{total}} - B_{\mathrm{bias}}) / B_{\mathrm{total}})^2$: for $B_{\mathrm{bias}} = 2.4\text{ T}$ on a $15\text{ T}$ peak pulse, pulsed bank energy drops by exactly $1 - (12.6/15)^2 = 29.44\%$, matching the chat's $25\text{–}30\%$ engineering target.

(frc-cascaded-recovery-loop)=
### 2.3 Optimized Four-Stage Split-Bus Cascaded Recovery Loop & $12.88\times$ Supercapacitor Mass Reduction

Auditing the multi-stage Halbach / Alphavoltaic / $\mathrm{sCO}_2$ / supercapacitor recovery architecture in {download}`data/chats/Argon-Plasma-Wave-Energy.md <../data/chats/Argon-Plasma-Wave-Energy.md>` (lines 1111–1340) {cite:p}`chat_argon_plasma_wave_2026` alongside `Lignolux Enhances Fusion Production Design .md` (lines 3523–3780, 4240–4272) and `IQ-Sampling-for-Signal-Phase.md` (line 2528) reveals two subtle accounting bugs that we correct in `Signals.NuclearFusion.cascaded_recovery_loop_and_split_bus_identities` and `audit_cascaded_recovery_loop()` (`nuclear_fusion.rs`):

1. **Zero-Double-Counting Cascaded Conservation Law ($\eta_{\mathrm{cascade}} = 93.565\%$):**
   The raw chat table (`Argon-Plasma-Wave-Energy.md`, lines 1134–1137, 1227–1236) applied $45\%$ $\mathrm{sCO}_2$ conversion to the full $45.6\text{ MW}$ residual without subtracting the alphavoltaic extraction, and assumed an aggressive $53.3\%$ alphavoltaic efficiency on residual ions. Enforcing exact sequential conservation without double-counting:

   $$
   \eta_{\mathrm{cascade}} = \eta_1 + (1 - \eta_1)\eta_2 + (1 - \eta_1)(1 - \eta_2)\eta_{\mathrm{th}} = 1 - (1 - \eta_1)(1 - \eta_2)(1 - \eta_{\mathrm{th}}) < 1
   $$

   with realistic wide-bandgap Diamond/BZO alphavoltaic efficiency $\eta_2 = 0.22$ and Carnot-compliant $20\text{ bar}$ $\mathrm{sCO}_2$ Brayton efficiency $\eta_{\mathrm{th}} = 0.45 < \eta_C(323\text{ K}, 823\text{ K}) = 60.75\%$ yields a physically consistent **$93.565\%$ cascaded recovery** on a $304\text{ MW}$ charged-particle core:

| Recovery Stage | Subsystem | Input (MW) | Stage $\eta$ | Extracted (MW) | Residual Thermal (MW) |
|---|---|---|---|---|---|
| **Stage 1** | Halbach / Direct Inductive AC Loops | $304.00$ | $85.0\%$ | $258.40$ (AC) | $45.60$ |
| **Stage 2** | Diamond / BZO Alphavoltaic Liner (on D-LDCF armor) | $45.60$ | $22.0\%$ | $10.03$ (DC) | $35.57$ |
| **Stage 3** | $20\text{ bar}$ $\mathrm{sCO}_2$ Brayton ($\dot{m} = 142.3\text{ kg/s}$, $\Delta T = 200\text{ K}$) | $35.57$ | $45.0\%$ | $16.01$ (AC) | $19.56$ (rejected) |
| **Total (Gross Stage)** | **Physically Consistent Cascaded Loop** | **$304.00$** | **$93.565\%$** | **$284.44\text{ MW}$** | **$19.56\text{ MW}$ (2nd Law)** |
| **Total (Grid-Net AC)** | **After Rectifier ($98.5\%$), Buffer ($94.5\%$), MPPT ($97\%$), & Inverter ($98.5\%$)** | **$304.00$** | **$86.35\%$** | **$262.51\text{ MW}$** | **$41.49\text{ MW}$ (incl. conditioning heat)** |

By `Signals.NuclearFusion.grid_net_cascaded_efficiency_lt_gross`, any realistic non-ideal power-electronics conditioning chain strictly lowers delivered grid efficiency below gross stage extraction ($\eta_{\mathrm{grid}} = 86.35\% < \eta_{\mathrm{cascade}} = 93.565\% < 1$); Diamond/BZO alphavoltaic radiation-damage lifetime and D-LDCF helium-blistering limits remain tracked under the 8th gate (`alphavoltaicAndLdcfErosionMeasured`) of `AppliedFusionBreederPendingBoundary`. For the complete 10-criterion peer-reviewed literature check-figure table (`FCR-01`–`FCR-10`, including Steinhauer $S^*/E \le 3.5$ and Dostal $\mathrm{sCO}_2$ Carnot compliance) and reproducible verification commands, see {ref}`fusion-literature-check-figures-table` in [Paper 1](grassmannian-standard-model-nuclear-fusion-mechanics-paper.md).

2. **$12.88\times$ Split-Bus OmniKinetic $\mathrm{Al}^{3+}$ Supercapacitor Mass Reduction:**
   Smoothing $\Delta E = 258.4\text{ MW} \times 0.099\text{ s} = 25.58\text{ MJ}$ directly on a $10\text{ kV}$ bus at $2\%$ ripple ($r_{\mathrm{tight}} = 0.98$) requires $C = 12.92\text{ F}$, whose total stored energy $\frac{1}{2} C V_{\max}^2 = 646\text{ MJ}$ weighs **$8{,}972\text{ kg}$** at $20\text{ Wh/kg}$ (correcting the chat's $350\text{–}450\text{ kg}$ estimate on line 1339). Decoupling the **OmniKinetic $\mathrm{Al}^{3+}$ / CNS bank** behind an active SiC / CNT-FET bidirectional buck-boost converter that allows a $30\%$ bank voltage swing ($r_{\mathrm{wide}} = 0.70$, utilizing $51.0\%$ of stored energy vs. $3.96\%$) while holding the grid DC bus within $\pm 1\%$ ripple cuts capacitance and bank mass by $(1 - 0.70^2)/(1 - 0.98^2) = \mathbf{12.88\times}$—down to **$1.003\text{ F}$ and $697\text{ kg}$**:

```{mermaid}
flowchart LR
    HAL["Stage 1: Halbach / Cermet-Z AC\n(258.4 MW pulsed)"] --> RECT["Fast IGBT / LIG Rectifier"]
    RECT --> BUS["Regulated 10 kV DC Bus\n(±1% Ripple)"]
    ALPHA["Stage 2: Diamond/BZO Alphavoltaics\n(10.03 MW DC on D-LDCF Armor)"] --> MPPT["Isolated MPPT Buck-Boost"]
    MPPT --> BUS
    BUS <-->|"Bidirectional Buck-Boost\n(30% Swing: 10 kV <-> 7 kV)"| OMNI["OmniKinetic Al3+ Bank\n1.003 F / 697 kg (12.88x lighter)"]
    BUS --> INV["PWM Grid Inverter + LC Filter\n(284.44 MW Combined AC)"]
    SCO2["Stage 3: 20 bar sCO2 Brayton\n(16.01 MW from 35.57 MW heat\n+ OmniKinetic Joule Heat)"] --> INV
```

---

## 3. Neutron Elastic Scattering Trajectories & Moderation Kinematics

Even in $\mathrm{D\text{-}^3He}$ FRC operation, $\mathrm{D\text{-}D}$ side reactions emit $2.45\text{ MeV}$ neutrons (and $\mathrm{D\text{-}T}$ operation emits $14.1\text{ MeV}$ neutrons). For isotropic center-of-mass elastic scattering off a nucleus of mass number $A$, `Signals.NuclearFusion.neutron_moderation_and_causal_b10_zoning` proves the minimum retained energy fraction and mean logarithmic energy decrement:

$$
\alpha(A) = \left(\frac{A - 1}{A + 1}\right)^2 \in [0, 1), \qquad \xi(A) = 1 + \frac{\alpha}{1 - \alpha}\ln\alpha, \qquad N_{\mathrm{th}} = \frac{\ln(E_0 / E_{\mathrm{th}})}{\xi(A)}
$$

Exact values computed by `nuclear_fusion.rs` and `nuclear_fusion.py` ($E_{\mathrm{th}} = 0.025\text{ eV}$):

| Moderator Nuclide | $A$ | $\alpha(A)$ | $\xi(A)$ | Collisions ($14.1\text{ MeV} \to 0.025\text{ eV}$) | Collisions ($2.45\text{ MeV} \to 0.025\text{ eV}$) | Role in Lignolux FRC Vault |
|---|---|---|---|---|---|---|
| $^1\mathrm{H}$ (Protium) | $1$ | $0.0000$ | $1.0000$ | $20.15$ | $18.40$ | High parasitic capture; avoided in D-Vitrimer |
| $^2\mathrm{H}$ (Deuterium) | $2$ | $0.1111$ | $0.7253$ | $27.78$ | $25.37$ | Primary moderator in D-Vitrimer potting (`~28` collisions) |
| $^6\mathrm{Li}$ | $6$ | $0.5102$ | $0.2989$ | $67.42$ | $61.56$ | Primary tritium breeder ($\sigma_{\mathrm{th}} = 940\text{ b}$) |
| $^{10}\mathrm{B}$ | $10$ | $0.6694$ | $0.1886$ | $106.84$ | $97.56$ | Outer thermal-neutron shield ($\sigma_{\mathrm{th}} = 3835\text{ b}$) |
| $^{11}\mathrm{B}$ | $11$ | $0.6944$ | $0.1727$ | $116.68$ | $106.54$ | Low-capture structural reflector ($\sigma_{\mathrm{th}} = 0.0055\text{ b}$) |
| $^{12}\mathrm{C}$ (VA-CNT) | $12$ | $0.7160$ | $0.1578$ | $127.72$ | $116.62$ | Low-absorption VA-CNT structural moderator & thermal bus |

---

## 4. Quantum Causal Inference ($\operatorname{do}$-Calculus) for Pulsed FRC Control

Framing the $1\text{ Hz}$ FRC pulse cycle as a causal DAG (`Signals.QuantumCausalInference`) connects four controllable interventions—$\operatorname{do}(B_{\mathrm{bias}})$, $\operatorname{do}(dB/dt)$, $\operatorname{do}(n_{\mathrm{D}}/n_{^3\mathrm{He}})$, and $\operatorname{do}(T_{\mathrm{quench}})$—to downstream observables ($E_{\mathrm{net}}$, neutron wall load $\Gamma_n$, and ZnO acoustic delamination residual). Separating confounded observational telemetry from causal $\operatorname{do}$-interventions prevents control-loop drift when coil inductance changes over multi-million-pulse operation, and directly extends to blanket isotope zoning in [Paper 3](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md).

---

## 5. Modeling Colliding FRC Fusion Plasmas with the Sato Grassmannian $N$-Soliton KP-II / KdV / AKNS Solver

In [Formalizing the Infinite-Dimensional Sato Grassmannian $\mathrm{Gr}_p(H)$, Plabic $\mathrm{Gr}_{\ge 0}(2,4)$ KP-II / KdV / AKNS Soliton PDE Solvers, Baker–Akhiezer Lax Pairs, and 6-Channel Dual-Schubert QFIM](grassmannian-sato-hilbert-space-kp-pde-solver-akns-qfim-paper.md), we developed an exact, overflow-proof log-sum-exp solver (`PlabicGr24Solver`, `PlabicGrKNSolver` in `sato_grassmannian.rs`) backed by zero-`sorry` Lean 4 proofs (`Signals.SatoGrassmannian.PDESolver`, `AKNS`, `DualSchubertQFIM`). Section 7 of `Signals.NuclearFusion` (`sato_kp2_fusion_plasma_qfim_and_nonthermal_identities`) and `audit_frc_kp2_soliton_fusion()` in `nuclear_fusion.rs` directly apply this stack to magnetized fusion plasmas:

1. **2D Magnetosonic & Ion-Acoustic KP-II Plasma Waves:**
   In weakly transverse magnetized plasma ($\partial_y \ll \partial_x$), reductive perturbation maps the normalized ion density and axial magnetic-flux perturbation $u(x,y,t) = 2\partial_x^2 \ln\tau(x,y,t)$ onto the KP-II PDE $\partial_x(4 u_t - u_{xxx} - 6 u u_x) - 3 u_{yy} = 0$, with exact linear dispersion $\omega_{\mathrm{KP}}(k_x, k_y) = \frac{1}{4}(k_x^3 + 3 k_y^2 / k_x)$ (verified symbolically in SymPy `sato_kp2_pde_qfim_and_nonthermal_sym_ok` and numerically to `< 1e-12` in `nuclear_fusion.rs`).
2. **Non-Singular Colliding FRC Plasmoid Webs on $\mathrm{Gr}_{\ge 0}(2,4)$ & $\mathrm{Gr}_{\ge 0}(k,n)$:**
   Because totally nonnegative Plabic weights ($\Delta_I > 0$) force $\tau(x,y,t) > 0$ globally (`Signals.SatoGrassmannian.PDESolver.kdvNSolitonTau_pos_and_y_invariant`, `solitonTauKN_pos_of_totallyNonneg`), 2-plasmoid X/Y-junction collisions (`PlabicGr24Solver`), 3-soliton KdV compression trains (`PlabicGrKNSolver::from_kdv_n_soliton_rust`), and $\mathrm{Gr}_{>0}(2,5)$ 2D transverse webs evaluate with zero density singularities (`kp2_residual < 1e-12`, Klein quadric residual `< 1e-14`) even at extreme spacetime coordinates.
3. **RF / ICRH / ECRH Heating Envelopes (AKNS) & Dual-Schubert QFIM Diagnostics:**
   Focusing NLS bright solitons (`akns_bright_nls_residual < 1e-14`) model localized RF heating wave packets, defocusing GPE dark solitons (`akns_dark_gpe_residual < 1e-14`) model separatrix ponderomotive density cavities, and the 6-channel Dual-Schubert QFIM ($F_Q = 4\,g_{\mathrm{FS}}$) establishes the exact Cramér–Rao variance floor $\operatorname{Var}(\hat{\theta}) \ge (M \cdot 4\,g_{\mathrm{FS}})^{-1}$ for multi-chord homodyne plasma density/flux interferometry.
4. **Non-Thermal $T_i > T_e$ Bremsstrahlung Suppression for Aneutronic $p\text{-}^{11}\mathrm{B}$:**
   Decoupling electron temperature below ion temperature ($0 < T_e < T_i$) reduces bremsstrahlung by $\sqrt{T_e / T_i} < 1$ (`nonThermalBremsstrahlungSuppression`): at $T_e = 100\text{ keV}$ and $T_i = 300\text{ keV}$, bremsstrahlung drops to $1/\sqrt{3} \approx 57.7\%$ of the thermal-equilibrium rate while preserving $p\text{-}^{11}\mathrm{B}$ ion reactivity. Combining proton-rich stoichiometry ($x_B = 0.20 \implies 9\times$ lower $n_e^2$), warm-electron Rider-limit drag reduction ($11.2\times$ at $50\text{ keV}$ vs. $10\text{ keV}$), $\alpha$-channeling, and our $86.35\%$ grid-net cascaded recovery cuts required $Q_{\mathrm{plasma}}$ from $6.14$ to **$1.90$** (proved in `Signals.WakefieldReactor.nonthermal_pb11_efficiency_levers_and_rider_guardrails` and [Paper 1](grassmannian-standard-model-nuclear-fusion-mechanics-paper.md) Sec. 4.1).

---

## 6. Advantage Matrix: `src/signals` Modules & External Solvers for Neutronic vs. Aneutronic Fusion

| Subsystem / Solver | Neutronic Fusion Value (D–T, D–D) | Aneutronic Fusion Value (D–$^3$He, p–$^{11}$B, $^3$He–$^3$He) |
|---|---|---|
| **`Signals.SatoGrassmannian`** | Exact non-singular KP-II/KdV magnetosonic benchmark (`< 1e-12` residual) | Colliding-FRC $\mathrm{Gr}_{\ge 0}(k,n)$ webs, AKNS RF heating envelopes, QFIM diagnostic bounds |
| **`Signals.NavierStokes` & `Signals.MHD`** | Rankine–Hugoniot shock heating, $\mathrm{sCO}_2$ Brayton thermal-hydraulics, Faraday MHD | 3D Beltrami Taylor-state equilibria & direct inductive recovery ($\eta_{\mathrm{rec}}$) for $f_{\mathrm{ch}} \to 1$ |
| **`Signals.Homodyne` & `Signals.NonDestructive`** | Multi-chord interferometry & ZnO SIL-3 pulsed-coil acoustic telemetry | Sub-millisecond $1\text{ Hz}$ FRC flux/density phase-fingerprint diagnostics |
| **`Signals.QuantumCausalInference`** | Pearl $\operatorname{do}(n_{^{10}\mathrm{B}})$ two-zone blanket TBR optimization ($0.267 \to 1.150$) | Causal $\operatorname{do}(T_i/T_e, n_1/n_2)$ control minimizing parasitic D–D / $^{11}\mathrm{B}(\alpha,n)$ neutrons |
| **`Signals.DFT` & `Signals.Plabic`** | VA-CNT & D-Vitrimer tritium adsorption, H/D/T isotope exchange, $14.1\text{ MeV}$ PMI | Low-$Z$ boron/lithium wall conditioning to minimize bremsstrahlung impurity $Z_{\mathrm{eff}}$ |
| **`Signals.TimeCrystals` & `Signals.Superradiance`** | Floquet $1\text{ Hz}$ pulsed thermal/mechanical stability & optical diagnostics | Cyclotron/synchrotron wall-reflectivity cavity reuse & time-modulated RF steering |
| **External Solvers (Open Gates)** | 3D Monte Carlo neutronics (`OpenMC`/`MCNP`), activation (`FISPACT-II`), free-boundary MHD (`NIMROD`) | Kinetic Vlasov–Fokker–Planck / gyrokinetic PIC (`WARPX`/`Gkeyll`) for $T_i > T_e$ & $\alpha$-channeling, atomic `ADAS`/`CYTRAN` |

---

## 7. Provable Grassmannian Plücker Advantages for Fusion Plasma & Diagnostics

In `Signals.NuclearFusion.grassmannian_plucker_fusion_advantages`, `audit_plucker_advantage_and_lawson()` (`nuclear_fusion.rs`), and SymPy (`grassmannian_plucker_fusion_advantages_sym_ok`), we isolate and prove **three concrete, quantitative advantages** of Grassmannian Plücker geometry over conventional vector/grid formulations:

1. **CFL-Free $\mathrm{Gr}_{\ge 0}(k,n)$ Analytical Query Speedup ($> 6.8 \times 10^5\times$):**
   Conventional 2D finite-difference KP-II / KdV solvers face severe dispersive CFL stiffness ($\Delta t \propto \Delta x^3$), requiring $O(N_x N_y N_t)$ operations to march to time $t$. The Plabic $\mathrm{Gr}_{\ge 0}(2,4)$ Hirota $\tau$-function evaluates the exact nonlinear 2-soliton colliding-FRC field at any $(x,y,t)$ in $O(\binom{4}{2}) = 6$ exponentials with zero time-stepping—giving a $64 \times 64 \times 1000 / 6 \approx 6.83 \times 10^5\times$ direct query speedup for real-time $1\text{ Hz}$ digital-twin control.
2. **Klein-Quadric Rank-2 vs. Rank-4 MHD Disruption Detector & $\mathrm{SL}(2)$ Gauge Invariance:**
   Projecting 4-chord homodyne interferometry onto $\mathrm{Gr}_{\mathbb{R}}(2,4)$ via Plücker minors $p_{ij} = v_i w_j - v_j w_i$ is **strictly invariant under $\mathrm{SL}(2)$ eigenmode mixing** (`sl2_gauge_invariance_err < 1e-14`) and satisfies the Klein quadric $K(p) = p_{01} p_{23} - p_{02} p_{13} + p_{03} p_{12} = 0$ identically (`< 1e-15`) for every coherent rank-2 FRC equilibrium. Any incoherent rank-4 MHD disruption ($n=2$ rotational instability or tilt turbulence) produces a strictly nonzero residual $|K(p)| > 0$, providing a single-shot geometric disruption trigger.
3. **Cauchy–Binet $2\times 2$ Plücker Blanket Selectivity:**
   For the 2-sink ($^6\mathrm{Li}$ breeding vs. $^{10}\mathrm{B}$ shielding) blanket transfer matrix, homogenous mixing collapses the $2\times 2$ Plücker minor to $\det M = 0$ (zero independent controllability), whereas two-zone spatial separation restores full rank-2 orthogonal selectivity ($\det M = a d > 0$), directly proving the necessity of the redesigned Three-Zone Tri-Mode architecture in [Paper 3](grassmannian-li6-b10-b11-vacnt-tritium-breeder-battery-loop-paper.md) (where Mode B captures `Semi-Cat-D` $2.45\text{ MeV}$ neutrons in Zone 1 $^6\mathrm{Li}$ for a **$2.95\times$ exothermic thermal multiplier** and $\mathrm{T} \to ^3\mathrm{He}$ FRC fuel replenishment).

---

## 8. 3-Channel vs. 6-Channel Dual-Schubert QFIM Across Our 3D Simulators

Both the **3-Channel Plücker–Madelung–QFIM** identity (`Signals.SatoGrassmannian.DualSchubertQFIM.three_channel_plucker_madelung_qfim`) and its **6-Channel Dual-Schubert** extension (`dual_schubert_six_channel_decomposition` on $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$) are exact orthogonal decompositions of the Plücker kinetic norm:

$$
\|\partial_\mu \Psi\|^2 = \underbrace{\rho\,(\operatorname{Im}\langle\hat{p}, \partial_\mu \hat{p}\rangle)^2}_{\text{Ch. 1: Phase / Weak-Value Flow}} + \underbrace{\frac{(\partial_\mu \rho)^2}{4\rho}}_{\text{Ch. 2: Density-Fisher / Osmotic}} + \underbrace{\rho\,\frac{F_{\mu\mu}}{4}}_{\text{Ch. 3: Projective QFIM } (F = 4 g^{\mathrm{FS}})},
$$

$$
\|\partial_\mu \Psi_+\|^2 + \|\partial_\mu \Psi_-\|^2 = (\text{Ch. }1_+ + \text{Ch. }1_-) + (\text{Ch. }2_+ + \text{Ch. }2_-) + (\text{Ch. }3_+ + \text{Ch. }3_-).
$$

**When 3-channel vs. 6-channel applies:**
- **3-Channel ($\mathrm{Gr}_{\mathbb{C}}(2,4)$)** governs a **single-sector** state (one particle species, one beam, or one field) where kinetic energy splits cleanly into (1) propagating phase flow, (2) evanescent/density-gradient osmotic motion, and (3) internal projective state rotation (Bloch/spin/waveguide clock).
- **6-Channel Dual-Schubert ($\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$)** governs **coupled two-sector or counter-propagating** dynamics—such as colliding left/right FRC plasmoids, two-temperature non-thermal ions + electrons ($T_i > T_e$), laser driver + witness beam in wakefield acceleration, or coupled magnetic + thermal splat fields—preserving exact bidirectional conservation ($j_+ + j_- = 0$ at stationary barriers while both sectors retain finite $v_{\mathrm{osm}} > 0$).

### 8.1 Channel-by-Channel Role Matrix Across Each 3D Simulator

| Channel | Mathematical Term | `FusionReactorSim3D` (FRC / Tokamak / Mirror) | `WakefieldReactorSim3D` (LWFA / PWFA + Halbach) | `CoupledThermoMagneticReactorSim` & 3D Welding |
|---|---|---|---|---|
| **Ch. $1_+$ (Primal Phase Flow)** | $\rho_+ (\operatorname{Im}\langle\hat{p}_+,\partial_\mu\hat{p}_+\rangle)^2$ | Propagating ion / $3.52\text{ MeV}$ $\alpha$ Boris-pushed orbits & left-moving colliding FRC plasmoid (`PlasmaSplat3D`) | Co-moving relativistic witness proton/electron flow regularized via `kahlerRegularizedWeakVelocity` (`QTF-03`) | Eddy-current / induction Poynting energy flux & free-magnet translational momentum |
| **Ch. $2_+$ (Primal Osmotic / Fisher)** | $(\partial_\mu\rho_+)^2 / (4\rho_+)$ | Sub-barrier Coulomb Gamow osmotic tunneling speed $v_{\mathrm{osm}} = \sqrt{2(V_C - E)/\mu}$ (`QTF-01`, Sharoglazova 2025) & FRC separatrix density gradient | Blowout-bubble sheath density ramp ($\nabla\rho_e$) & radial ponderomotive focusing force | Steep weld-zone thermal gradient ($\nabla T$ in `ThermalGaussianSplat3D`) & skin-depth attenuation $\delta$ |
| **Ch. $3_+$ (Primal Projective QFIM)** | $\rho_+ F_{\mu\mu}^+ / 4 = \rho_+ g_{\mu\mu}^{\mathrm{FS},+}$ | Spin-polarized D–T fuel Bloch meridian lock (`QTF-02`, $3/2$ `FCR-09` boost, $42.67\times$ Plücker compression) & 4-chord homodyne Cramér–Rao bound | Transverse betatron oscillation clock ($\omega_\beta = \omega_p / \sqrt{2\gamma}$, `WKF-08`) & Kähler phase saturation | Laser-programmed magnetic domain orientation ($\mathrm{Fe}_{16}\mathrm{N}_2$ / $\mathrm{MnBi}$) & vitrimer bond-exchange state |
| **Ch. $1_-$ (Dual Counter-Flow)** | $\rho_- (\operatorname{Im}\langle\hat{p}_-,\partial_\mu\hat{p}_-\rangle)^2$ | Counter-propagating right-moving FRC plasmoid during supersonic merge + electron return current ($T_e < T_i$) | Counter-streaming background plasma electron return current + pump-depleting laser driver envelope | Back-EMF / inductive recoil current in Halbach stator coils & reflected thermal wave (`G-DDF-TEM` Lord–Shulman) |
| **Ch. $2_-$ (Dual Osmotic / Fisher)** | $(\partial_\mu\rho_-)^2 / (4\rho_-)$ | Reflected/backward chiral tunneling subensemble ($j_+ + j_- = 0$) & Three-Zone $^6\mathrm{Li}$/$^{10}\mathrm{B}$ neutron attenuation gradient | Evanescent plasma-wall sheath & ENZ $4.4\text{ fs}$ optical driver rise-time envelope (`QTF-04`, $25\times$ compression) | Interfacial Kapitza / `G-TBC` thermal boundary jump across `Cu/TiC/diamond` & carbon-loaded weld seams |
| **Ch. $3_-$ (Dual Projective QFIM)** | $\rho_- F_{\mu\mu}^- / 4 = \rho_- g_{\mu\mu}^{\mathrm{FS},-}$ | Remote two-ion / cavity spin-entanglement concurrence ($\mathcal{C}_{\mathrm{EPR}}^2 = 4\|p_{23}\|^2$) & Klein-quadric MHD disruption sensor | Dual-beam / Rydberg-EIT nonlinear Kerr blockade saturation ($\phi_{\mathrm{sat}}^{(3)} = -2\pi$) & betatron X-ray polarization | Coupled demagnetization-risk sensitivity ($\partial M / \partial T$ near $200^\circ\mathrm{C}$ $\mathrm{Fe}_{16}\mathrm{N}_2$ ceiling) |

For the full machine-checked proofs and reproducible tri-language audits of these channels, see `Signals.SatoGrassmannian.DualSchubertQFIM`, `Signals.QuantumTrajectories`, `Signals.NuclearFusion` (Sections 14–15), and the [Quantum Trajectories $\leftrightarrow$ Fusion/Wakefield Integration Plan](quantum-trajectories-fusion-wakefield-integration-plan.md).
