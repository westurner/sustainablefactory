---
title: "MetalPlantB Carbothermic Reduction of Aluminum, Steel, and Titanium with Pyrolyzed Lignin Carbon-Susceptor Induction Pre-Heating: Formal Verification and MCR-01..MCR-08 Check-Figure Validation"
description: "An arXiv-ready MyST Markdown metallurgical engineering and formal verification paper modeling staged MetalPlantB extraction of Steel (Fe2O3 / Hadfield Mn-steel), Titanium Carbide (TiO2 -> TiC via Magneli sub-oxides), and Aluminum (vacuum Al2O3 carbothermic reduction vs. Hall-Heroult) using pyrolyzed lignin carbon-susceptor induction pre-heating, validated against eight named check figures (MCR-01..MCR-08) in Lean 4, Rust, and Python/SymPy."
---

(grassmannian-metalplantb-aluminum-steel-titanium-carbothermic-induction-paper)=
# MetalPlantB Carbothermic Reduction of Aluminum, Steel, and Titanium with Pyrolyzed Lignin Carbon-Susceptor Induction Pre-Heating: Formal Verification and `MCR-01`–`MCR-08` Check-Figure Validation

- **Authors:** Wes Turner
- **Subjects:**
  - Materials Science (`cond-mat.mtrl-sci`); Applied Physics (`physics.app-ph`); Logic & Formal Verification (`cs.LO`)
- **Epistemic Status & Scope Declaration:**
  - **Verified Thermodynamic & Electromagnetic Core (`Signals.MagneticsAndMetals`, Rust, SymPy):** Machine-checked with zero `sorry` in {download}`src/signals/Signals/MagneticsAndMetals.lean <../src/signals/Signals/MagneticsAndMetals.lean>` (`metalplantb_al_steel_ti_carbothermic_mcr_identities`), cross-checked in {download}`src/signals/numerical_adapter/src/magnetics_and_metals.rs <../src/signals/numerical_adapter/src/magnetics_and_metals.rs>` (`evaluate_metalplantb_mcr_check_figures`) and {download}`sustainablefactory/magnetics_and_metals.py <../sustainablefactory/magnetics_and_metals.py>` / {download}`tests/test_magnetics_and_metals.py <../tests/test_magnetics_and_metals.py>`.
  - **Open Pilot & Kinetics Boundary (`Signals.Pending.MagneticsAndMetalsPendingBoundary`):** Pilot residence times, $\mathrm{Al}_4\mathrm{C}_3$ suppression kinetics in vacuum alumina reduction, Kroll/FFC-Cambridge downstream purification of metallic Ti from $\mathrm{TiC}_x\mathrm{O}_y$, and Hadfield Mn-steel HAZ weldability remain isolated in {download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>`.
- **Primary Chat Provenance:**
  - `data/chats/_Aluminum Production_ Electrolytic vs. Plasma  .md` (lines 13–160: Hall–Héroult $960^\circ\mathrm{C}$ / $13\text{–}15\text{ kWh/kg Al}$ vs. plasma/vacuum reduction & cold-plasma iron reduction),
  - {download}`data/chats/_Lignin-Biochar-for-TiO2-Carbothermic-Reduction.md <../data/chats/_Lignin-Biochar-for-TiO2-Carbothermic-Reduction.md>` & {download}`data/chats/pyrolyzed-lignin-for-carbothermic-reduction-of-tio2-powder.md <../data/chats/pyrolyzed-lignin-for-carbothermic-reduction-of-tio2-powder.md>` (lines 13–62: $\mathrm{TiO}_2 \to \text{Magnéli} \to \mathrm{TiC}_x\mathrm{O}_y \to \mathrm{TiC}$, fixed-carbon stoichiometry, organosolv vs. Kraft ash),
  - {download}`data/chats/_Metallurgical-Concepts-Reduction,-Steel,-Railroads.md <../data/chats/_Metallurgical-Concepts-Reduction,-Steel,-Railroads.md>` (lines 17–90: MetalPlantB bio-reductants, Hadfield $11\text{–}14\%\text{ Mn}$ steel, localized induction annealing),
  - `data/chats/_Carbothermic Reduction_ 2026 Developments  .md` (lines 35–205: vacuum carbothermic alumina, $10\text{ t}$ bauxite mass balance, $1.1\text{–}1.25\times$ carbon excess, cold-plasma carbon stripping $<200^\circ\mathrm{C}$),
  - {download}`data/chats/Carbon Cables_ Method vs. Application .md <../data/chats/Carbon Cables_ Method vs. Application .md>` (line 2762: inline induction pre-heater before FJH).
- **Companion Documents:**
  - [Research Plan](metals-magnets-laser-domains-halbach-fusion-electronics-plan.md)
  - [Paper A: Red-Mud Metals & Magnet Precursor Processes](grassmannian-red-mud-carbothermic-hpr-induction-magnet-processes-paper.md)
  - [Paper B: Laser-Programmed Magnetic Domains, Halbach Arrays, & Fusion Electronics](grassmannian-laser-programmed-magnets-halbach-fusion-electronics-paper.md)

---

## Abstract

Conventional smelting separates iron, titanium, and aluminum into energy-intensive, fossil-coke-driven silos: blast furnaces ($>1500^\circ\mathrm{C}$), the Kroll titanium process, and Hall–Héroult alumina electrolysis ($13\text{–}15\text{ kWh/kg Al}$ at $960^\circ\mathrm{C}$). In the **MetalPlantB** architecture, a single bauxite-residue (Red Mud) stream is co-blended with **pyrolyzed lignin hard-carbon biochar** that serves a dual physical role: **(1) electromagnetic induction susceptor** (lowering electrical resistivity so a $100\text{ kHz}$ induction coil couples volumetrically with $\delta \approx 35.6\text{ mm}$ into otherwise insulating oxides), and **(2) chemical carbothermic reductant**. We prove in Lean 4, Rust, and SymPy that the strict Ellingham crossover ladder $T_{\mathrm{eq}}(\mathrm{Fe}_2\mathrm{O}_3) = 908\text{ K} < T_{\mathrm{eq}}(\mathrm{TiO}_2 \to \mathrm{TiC}) = 1560\text{ K} < T_{\mathrm{eq}}(\mathrm{Al}_2\mathrm{O}_3) = 2318\text{ K}$—combined with dynamic vacuum CO evacuation ($P_{\mathrm{CO}} = 10^{-3}\text{ atm}$ lowering alumina's threshold by $>530\text{ K}$ to $1787\text{ K}$)—enables selective temperature-staged extraction of Steel/$\mathrm{Fe}_{16}\mathrm{N}_2$, $\mathrm{TiC}$ ceramic armor, and Aluminum, validated against eight named check figures (`MCR-01`–`MCR-08`).

---

## 1. Carbon-Susceptor Induction Pre-Heating & Three-Metal Staged Architecture

```{mermaid}
flowchart LR
    FEED["Bauxite Residue (Red Mud)\nFe2O3 + TiO2 + Al2O3\n+ Organosolv Pyrolyzed Lignin\n(Dual Susceptor & Reductant)"] --> IND["100 kHz Induction Pre-Heater\n• Carbon lowers rho -> delta ~ 35.6 mm\n• Volumetric heating of insulating oxides"]
    IND -->|"Stage 1: 800-1100 C\n(T_eq = 635 C)"| FE["Iron / Steel & Fe16N2 Stream\n• Hadfield Mn-Steel (11-14% Mn)\n• Cold-plasma C-strip (<200 C) -> Fe16N2"]
    IND -->|"Stage 2: 1300-1500 C\n(T_eq = 1287 C, Ar/Vac)"| TI["Titanium Carbide Stream\n• TiO2 + 3C -> TiC + 2CO\n• 0.602 kg biochar / kg TiO2 (75% FC)\n• Lignolux 022/023 >400 C TiC Armor"]
    IND -->|"Stage 3: 1550-1850 C\n(Vacuum P_CO=1e-3 atm)"| AL["Vacuum Carbothermic Al & Slag\n• T_eq drops 2318 K -> 1787 K\n• Bypasses 13-15 kWh/kg Hall-Heroult\n• Residual 3t/10t -> Lignocrete Blocks"]
```

---

## 2. Physics of Vacuum Le Chatelier Shifting & Carbon-Susceptor Coupling

1. **Vacuum Ellingham Reduction Shift (`MCR-02`):**
   In `Signals.MagneticsAndMetals.metalplantb_al_steel_ti_carbothermic_mcr_identities`, we prove that for any carbothermic reduction releasing $n_{\mathrm{CO}}$ moles of $\mathrm{CO}$ gas, lowering partial pressure $0 < P_{\mathrm{CO}} < P_0$ strictly reduces the thermodynamic crossover temperature:

   $$
   T_{\mathrm{eq}}(P_{\mathrm{CO}}) = \frac{\Delta H}{\Delta S - n_{\mathrm{CO}} R \ln(P_{\mathrm{CO}} / P_0)} < \frac{\Delta H}{\Delta S} = T_{\mathrm{eq}}(P_0)
   $$

   For alumina ($\mathrm{Al}_2\mathrm{O}_3 + 3\mathrm{C} \to 2\mathrm{Al} + 3\mathrm{CO}$, $\Delta H = 1344.2\text{ kJ/mol}$, $\Delta S = 0.580\text{ kJ/(mol}\cdot\text{K)}$), evacuating $P_{\mathrm{CO}}$ from $1\text{ atm}$ to $10^{-3}\text{ atm}$ drops $T_{\mathrm{eq}}$ from $2317.6\text{ K}$ ($2044^\circ\mathrm{C}$) down to **$1786.9\text{ K}$ ($1514^\circ\mathrm{C}$)**—a $530.7\text{ K}$ reduction.
2. **Dual-Role Carbon-Susceptor Induction Pre-Heating (`MCR-03`):**
   Because raw $\mathrm{Fe}_2\mathrm{O}_3$, $\mathrm{TiO}_2$, and $\mathrm{Al}_2\mathrm{O}_3$ are insulating ($\delta > 10\text{ m}$ at $100\text{ kHz}$), blending organosolv pyrolyzed lignin biochar ($\rho_C \approx 5\times 10^{-4}\,\Omega\cdot\text{m}$) reduces the skin depth to **$\delta = 35.6\text{ mm}$ at $100\text{ kHz}$**, matching pilot crucible radii for direct volumetric pre-heating before Flash Joule Heating (FJH) or plasma finishing.
3. **$\mathrm{TiO}_2 \to \mathrm{TiC}$ vs. Metallic Ti Boundary (`MCR-06`):**
   Per `_Lignin-Biochar-for-TiO2-Carbothermic-Reduction.md` (lines 20–54), carbothermic reduction of $\mathrm{TiO}_2$ progresses through Magnéli sub-oxides ($\mathrm{Ti}_n\mathrm{O}_{2n-1}$) to $\mathrm{TiC}_x\mathrm{O}_y$ and $\mathrm{TiC}$ ($\mathrm{TiO}_2 + 3\mathrm{C} \to \mathrm{TiC} + 2\mathrm{CO}$, requiring $0.4512\text{ kg C / kg }\mathrm{TiO}_2$, or $0.6016\text{ kg biochar / kg }\mathrm{TiO}_2$ at $75\%$ fixed carbon). Pure metallic $\mathrm{Ti}$ cannot be obtained by carbothermic reduction alone due to $\mathrm{Ti\text{-}O\text{-}C}$ solid-solution stability and requires downstream Kroll chlorination or FFC-Cambridge molten-salt electrolysis; however, $\mathrm{TiC}$ is directly valuable as our `Lignolux 022/023` $>400^\circ\mathrm{C}$ fusion insulation, EMI armor, and **$1.48\times$ `G-TBC` thermal-conductance bridge** (`Signals.DFT.gtbcCuTiCDiamondRatio`, integrated in Section 4 of [Paper B](grassmannian-laser-programmed-magnets-halbach-fusion-electronics-paper.md) alongside `QCI-GXC` SIE barrier restoration and `G-DDF-TEM` hyperbolic thermo-electro-magnetics).

---

(metalplantb-mcr-check-figures-table)=
## 3. Named Check-Figure Validation Table (`MCR-01` – `MCR-08`) & Verification Commands

| Check ID | Named Criterion | Source / Reference | Computed Value | Target / Bound | Status |
|---|---|---|---|---|---|
| **`MCR-01`** | Selective 3-Metal Ellingham Ladder ($\mathrm{Fe} < \mathrm{TiC} < \mathrm{Al}$) | NIST-JANAF; MetalPlantB Bauxite Temps | $908.0 < 1559.8 < 2317.6\text{ K}$ | Strict ordering, $T_{\mathrm{Fe}} \approx 908\text{ K}$ | **PASS** |
| **`MCR-02`** | Vacuum $\mathrm{Al}_2\mathrm{O}_3$ Carbothermic Shift ($P_{\mathrm{CO}} = 10^{-3}\text{ atm}$) | Le Chatelier; `_Carbothermic Reduction_ 2026:35` | $1786.9\text{ K}$ ($-530.7\text{ K}$) | $1700 < T_{\mathrm{vac}} < T_{1\mathrm{atm}} - 400\text{ K}$ | **PASS** |
| **`MCR-03`** | Lignin Carbon-Susceptor Induction Skin Depth ($100\text{ kHz}$) | Electromagnetic induction; `Carbon Cables:2762` | $35.59\text{ mm}$ | $20\text{ mm} < \delta < 50\text{ mm}$ | **PASS** |
| **`MCR-04`** | Hall–Héroult Thermodynamic Floor vs. Industrial $13\text{–}15\text{ kWh/kg}$ | `_Aluminum Production_:73` | $6.34 / 14 = 45.3\%$ eff. | $6.34 < 13\text{ kWh/kg}$ ($< 50\%$ eff.) | **PASS** |
| **`MCR-05`** | MetalPlantB $800^\circ\mathrm{C}$ Fe Spontaneity & Hadfield Mn-Steel | `_Metallurgical-Concepts:29` | $\Delta G(800^\circ\mathrm{C}) = -89.6\text{ kJ/mol}$ | $\Delta G < -80\text{ kJ/mol}$; $11\text{–}14\%\text{ Mn}$ | **PASS** |
| **`MCR-06`** | $\mathrm{TiO}_2 + 3\mathrm{C} \to \mathrm{TiC} + 2\mathrm{CO}$ Fixed-Carbon Ratio | `_Lignin-Biochar-for-TiO2:47-49` | $0.4512 \to 0.6016\text{ kg/kg}$ ($75\%$ FC) | $r_{\mathrm{biochar}} > r_{\mathrm{stoich}} = 0.4512$ | **PASS** |
| **`MCR-07`** | Cold-Plasma C-Stripping Below $200^\circ\mathrm{C}$ $\mathrm{Fe}_{16}\mathrm{N}_2$ Ceiling | `_Carbothermic Reduction_ 2026:167-182` | $185^\circ\mathrm{C}$ | $T_{\mathrm{plasma,gas}} < 200^\circ\mathrm{C}$ | **PASS** |
| **`MCR-08`** | $10\text{ t}$ Bauxite Carbon Excess ($1.15\times$) & $3\text{ t}$ Lignocrete | `_Carbothermic Reduction_ 2026:125-150` | $518.65\text{ kg C}$ | $500 < m_C < 570\text{ kg}$ ($1.1\text{–}1.25\times$) | **PASS** |

### 3.1 Reproducible Verification Commands

```bash
# 1. Lean 4 formal proofs (zero sorry, 3,870 Lake jobs)
cd src/signals && lake build Signals.MagneticsAndMetals SignalsTests SignalsPendingTests

# 2. Rust unit tests (3 tests including MCR-01..MCR-08) & PyO3 feature check
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml magnetics_and_metals
cargo check --manifest-path src/signals/numerical_adapter/Cargo.toml --lib --features python

# 3. Python / SymPy (6 symbolic proofs) & MCR-01..MCR-08 pytest suite
pytest -q tests/test_magnetics_and_metals.py

# 4. Sphinx HTML build & diff hygiene
make -C docs html > .tmp/docs-html.log 2>&1 && tail -n 15 .tmp/docs-html.log
git diff --check
```

---

## 4. Induction Welding & Material-Specific Carbon-Loading Schedule

In `Signals.MagneticsAndMetals.induction_welding_percolation_monotonicity` (Section 11), we formalize the 3D electrical percolation law $\sigma_{\mathrm{eff}}(p) = \sigma_0 (p - p_c)^t$ ($p > p_c$, $t \approx 2.0$) governing induction-welding susceptors in insulating matrices, paired with our chat audits (`Carbon Cables_ Method vs. Application .md:2523-3040, 4210, 5111`; `_Induction Welding, Rail, Rolllercoasters .md:73-110`; `_Metallurgical-Concepts-Reduction,-Steel,-Railroads.md:29-36`; `Rare Earth-Free Permanent Magnet Alternatives .md:141-173`). Critically, **optimal carbon loading is sharply material-dependent**: insulating vitrimers and oxides require carbon *above percolation* to couple to the induction field, whereas metallic cores and $\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$ must strictly **exclude** bulk interstitial carbon to avoid brittle carbides ($\mathrm{Al}_4\mathrm{C}_3$, $\mathrm{M}_3\mathrm{C}$, $\mathrm{TiC}$) or $\alpha''$ phase destabilization:

| Material / Component | Induction Welding / Joining Method | Optimal Carbon Loading (`wt%`) | Induction Frequency & Target Temp | Metallurgical Guardrail & Cost/Performance Benefit |
|---|---|---|---|---|
| **D-Vitrimer Lignolux & Cermet-Z Jacket (`Lignolux 013/015/027`)** | Direct susceptor induction seam welding & in-situ crack reflow | **$2\text{–}5\text{ wt\%}$ CNT/rGO** (or **$12\text{–}18\text{ wt\%}$ lignin CNS**) above $p_c \approx 0.5\text{–}1\text{ wt\%}$ | $100\text{–}300\text{ kHz}$; $T \approx 185\text{–}195^\circ\mathrm{C}$ ($> T_v = 175^\circ\mathrm{C}$) | Cuts cable joining cost from $\$2{,}000/\text{km}$ (crimps) to **$\$50/\text{km}$** (`Carbon Cables:2722`); stays $<200^\circ\mathrm{C}$ near $\mathrm{Fe}_{16}\mathrm{N}_2$. |
| **Al-Sc Core / Zebra-Ribbon Busbars (`Lignolux 013–015, 604/605`)** | Core induction fusion splice & superplastic forming (`Method A/B`) | **$0\text{ wt\%}$ in Al-Sc core**; **$1\text{–}3\text{ wt\%}$** turbostratic graphene strictly in outer cermet skin | $10\text{–}50\text{ kHz}$; $450^\circ\mathrm{C}$ (forming) / $660^\circ\mathrm{C}$ (core splice) | Zero bulk carbon prevents hydro-reactive $\mathrm{Al}_4\mathrm{C}_3$ formation; eliminates mechanical lug contact resistance. |
| **Structural Rail & Hadfield Mn-Steel** | **FuseRing** induction-kinetic solid-state welding + localized induction anneal | **$0.60\text{–}0.82\text{ wt\% C}$** (pearlitic rail); **$1.0\text{–}1.4\text{ wt\% C}$** + $11\text{–}14\text{ wt\% Mn}$ (Hadfield) | $1\text{–}10\text{ kHz}$; $1050^\circ\mathrm{C}$ + rapid water quench (Hadfield) | Replaces diesel flash-butt & thermite welding; rapid post-weld quench prevents brittle HAZ $\mathrm{M}_3\mathrm{C}$ carbides. |
| **$\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$ & $\mathrm{MnBi}$ Magnets** | Vitrimer-binder induction lock ($\mathrm{Fe}_{16}\mathrm{N}_2$) / **FuseRing** solid-state diffusion ($\mathrm{MnBi}$) | **$0\text{ wt\%}$ interstitial C** in ferrite core (cold $\mathrm{H}_2$ plasma stripped); **$1\text{–}3\text{ wt\%}$** external graphene shell | $100\text{ kHz}$ ($<190^\circ\mathrm{C}$ for $\mathrm{Fe}_{16}\mathrm{N}_2$); FuseRing $<300^\circ\mathrm{C}$ ($\mathrm{MnBi}$) | Prevents interstitial-C destabilization of bct $\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$; adhesive-free rotor ring assembly for $\mathrm{MnBi}$. |
| **$\mathrm{TiO}_2 \to \mathrm{TiC}$ Carbothermic Feedstock vs. Metallic Ti Welding** | Carbon-susceptor induction pre-heat + FJH ($\mathrm{TiC}$) vs. inert induction brazing (Ti metal) | **$31.1\text{ wt\%}$ fixed C** ($37.6\text{ wt\%}$ biochar at $75\%$ FC) for $\mathrm{TiC}$; **$<0.08\text{ wt\% C}$** for metallic Ti welds | $100\text{ kHz}$ ($\delta \approx 35.6\text{ mm}$); $1300\text{–}1550^\circ\mathrm{C}$ ($\mathrm{TiC}$) | Exact stoichiometric $3\mathrm{C}:\mathrm{TiO}_2$ drives clean $\mathrm{TiC}$; ASTM Grade 2 $<0.08\text{ wt\% C}$ prevents Ti weld embrittlement. |
| **$\mathrm{Al}_2\mathrm{O}_3$ Vacuum Carbothermic Charge** | Dual-role carbon-susceptor induction pre-heating before vacuum reduction | **$26.1\text{ wt\%}$ fixed C** stoichiometric (**$28\text{–}31\text{ wt\%}$** at $1.1\text{–}1.25\times$ excess) | $100\text{ kHz}$ ($\delta \approx 35.6\text{ mm}$); $1514\text{–}1850^\circ\mathrm{C}$ ($P_{\mathrm{CO}}=10^{-3}\text{ atm}$) | Converts insulating $\mathrm{Al}_2\mathrm{O}_3$ into a volumetrically coupled induction charge (`MCR-02`, `MCR-03`). |

*Epistemic Status & Validation Note:* **None of the numerical targets in the table above (carbon-loading $\mathrm{wt\%}$ ranges, percolation thresholds $p_c$, induction frequencies, weld temperatures, or the $\$50/\text{km}$ vs. $\$2{,}000/\text{km}$ joining-cost estimate) have been experimentally validated yet.** They represent theoretical stoichiometric bounds and chat-derived design proposals (`proposal` / `calibration-required`) whose empirical validation—measured percolation conductivity $\sigma_{\mathrm{eff}}(p)$, weld-joint tensile/fatigue strength, HAZ carbide/phase XRD ($\mathrm{M}_3\mathrm{C}$, $\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$, $\mathrm{Al}_4\mathrm{C}_3$ exclusion), contact resistance, and pilot cost accounting—is explicitly isolated in `Signals.Pending.InductionWeldingCarbonLoadingPendingBoundary` ({download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>`).
