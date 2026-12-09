---
title: "Red-Mud Carbothermic Reduction, Hydrogen Plasma Deoxidation, Induction Heating, and Rare-Earth-Free Permanent Magnet Precursor Processes in Lean 4, Rust, and SymPy"
description: "An arXiv-ready MyST Markdown formal verification and metallurgical process paper modeling Ellingham carbothermic reduction thermodynamics, Hydrogen Plasma Smelting Reduction (HPSR) vs. cold plasma deoxidation of bauxite residue (Red Mud), dual-frequency induction skin-depth control, and rare-earth-free magnet precursors (Fe16N2, MnBi, L10-FeNi, Sendust) in Lean 4, Rust/PyO3, and SymPy."
---

(grassmannian-red-mud-carbothermic-hpr-induction-magnet-processes-paper)=
# Red-Mud Carbothermic Reduction, Hydrogen Plasma Deoxidation, Induction Heating, and Rare-Earth-Free Permanent Magnet Precursor Processes in Lean 4, Rust, and SymPy

- **Authors:** Wes Turner
- **Subjects:**
  - Materials Science (`cond-mat.mtrl-sci`); Applied Physics (`physics.app-ph`); Logic & Formal Verification (`cs.LO`)
- **Epistemic Status & Scope Declaration:**
  - **Verified Mathematical & Thermodynamic Core (`Signals.MagneticsAndMetals`, Rust/PyO3, SymPy):** Machine-checked in {download}`src/signals/Signals/MagneticsAndMetals.lean <../src/signals/Signals/MagneticsAndMetals.lean>` (`ellingham_spontaneity_and_hpr_bounds`, `induction_skin_depth_sq_decreasing_in_freq`), cross-checked in {download}`src/signals/numerical_adapter/src/magnetics_and_metals.rs <../src/signals/numerical_adapter/src/magnetics_and_metals.rs>` and {download}`sustainablefactory/magnetics_and_metals.py <../sustainablefactory/magnetics_and_metals.py>`.
  - **Open Pilot & Materials Validation Boundary (`Signals.Pending.MagneticsAndMetalsPendingBoundary`):** Pilot kinetics at $800^\circ\mathrm{C}$, HPSR energy balance, and bulk $\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$ phase purity remain isolated in {download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>`.
- **Primary Chat & Scholarly Provenance:**
  - {download}`data/chats/_MetalPlantB Bauxite Reduction Temperatures  .md <../data/chats/_MetalPlantB Bauxite Reduction Temperatures  .md>` (lines 7–26) {cite:p}`chat_metalplantb_bauxite_2026`,
  - {download}`data/chats/_Hydrogen Plasma for Bauxite Deoxidation .md <../data/chats/_Hydrogen Plasma for Bauxite Deoxidation .md>` (lines 32–64) {cite:p}`chat_hpr_bauxite_2026`,
  - {download}`data/chats/Rare Earth-Free Permanent Magnet Alternatives .md <../data/chats/Rare Earth-Free Permanent Magnet Alternatives .md>` (lines 15–173) {cite:p}`chat_rare_earth_free_magnets_2026`,
  - {download}`data/chats/_Ball Milling Metal Under Protective Gas .md <../data/chats/_Ball Milling Metal Under Protective Gas .md>` (lines 522–920) {cite:p}`chat_ball_milling_magnets_2026`.
  - Companion documents: [Research Plan](metals-magnets-laser-domains-halbach-fusion-electronics-plan.md), [Paper B: Laser-Programmed Domains, Halbach Arrays, & Fusion Electronics](grassmannian-laser-programmed-magnets-halbach-fusion-electronics-paper.md), [Paper 4: Lignolux Carbon Cables & Integrated Plant](grassmannian-lignolux-carbon-cables-recovery-loop-tri-mode-fusion-plant-paper.md).

---

## Abstract

Building gigawatt-scale Field-Reversed Configuration (FRC) fusion power plants without rare-earth supply-chain bottlenecks requires sovereign, low-carbon metallurgical pathways from industrial waste streams such as bauxite residue (Red Mud) to high-saturation iron nitride ($\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$), zero-magnetostriction Sendust ($\mathrm{Fe}_{85}\mathrm{Si}_{9.5}\mathrm{Al}_{5.5}$), and manganese bismuth ($\mathrm{MnBi}$) magnet precursors. We formalize the Ellingham carbothermic reduction thermodynamics ($\Delta G(T) = \Delta H - T\Delta S$), Hydrogen Plasma Smelting Reduction (HPSR) stoichiometry and Hydrogen Utilization Efficiency (HUE) bounds, dual-frequency induction heating skin depth ($\delta = \sqrt{\rho / (\pi f \mu_0 \mu_r)}$), and rare-earth-free phase stability boundaries in Lean 4, Rust/PyO3, and SymPy.

---

## 1. Carbothermic Ellingham Thermodynamics & Hydrogen Plasma Reduction (HPR)

For direct carbothermic reduction of hematite in bauxite residue ($\mathrm{Fe}_2\mathrm{O}_3 + 3\mathrm{C} \to 2\mathrm{Fe} + 3\mathrm{CO}$, $\Delta H^\circ \approx +492.7\text{ kJ/mol}$, $\Delta S^\circ \approx +0.5426\text{ kJ/(mol}\cdot\text{K)}$), `Signals.MagneticsAndMetals.ellingham_spontaneity_and_hpr_bounds` proves that $\Delta G(T) = \Delta H - T\Delta S$ crosses zero at $T_{\mathrm{eq}} = \Delta H / \Delta S \approx 908\text{ K}$ ($635^\circ\mathrm{C}$) and is strictly negative ($\Delta G \approx -89.6\text{ kJ/mol}$) at the MetalPlantB lower operating bound of $800^\circ\mathrm{C}$ ($1073\text{ K}$) {cite:p}`chat_metalplantb_bauxite_2026`. Operating in the $800\text{–}1450^\circ\mathrm{C}$ induction window preserves nanostructured metallic iron powders without full blast-furnace smelting ($>1500^\circ\mathrm{C}$).

Comparing Hydrogen Plasma Reduction ($\mathrm{Fe}_2\mathrm{O}_3 + 3\mathrm{H}_2 \to 2\mathrm{Fe} + 3\mathrm{H}_2\mathrm{O}$) against traditional carbothermic coke {cite:p}`chat_hpr_bauxite_2026`:
- **Stoichiometric Mass Advantage:** $3\,\mathrm{H}_2 / (2\,\mathrm{Fe}) = 54.15\text{ kg }\mathrm{H}_2/\text{t Fe}$ vs. $\sim 320\text{ kg C}/\text{t Fe}$ ($< 1/5$ mass).
- **HPSR vs. Cold Plasma Regime:** Thermal Hydrogen Plasma Smelting Reduction ($>1600^\circ\mathrm{C}$) achieves $40\text{–}60\%$ HUE, requiring $1 / \eta_{\mathrm{HUE}} \in [1.67\times, 2.50\times]$ stoichiometric $\mathrm{H}_2$ ($108.3\text{ kg/t}$ at $50\%$ HUE), whereas non-equilibrium cold plasma ($600\text{–}800^\circ\mathrm{C}$) is surface-limited to $150\text{–}500\text{ \AA}$ penetration depth and must be paired with ultrasonic/ball-milling surface renewal (`RBPM` / `RAPCR`, {cite:p}`chat_ball_milling_magnets_2026`, line 668).

---

## 2. Dual-Frequency Induction Heating & Skin-Depth Selectivity

In `Signals.MagneticsAndMetals.induction_skin_depth_sq_decreasing_in_freq`, we prove that $\delta^2(f) = \rho / (\pi f \mu_0 \mu_r)$ strictly decreases with frequency $f$: for metallic iron precursors ($\rho = 10^{-7}\,\Omega\cdot\text{m}$, $\mu_r = 200$), raising frequency from $10\text{ kHz}$ ($\delta = 0.1125\text{ mm}$) to $100\text{ kHz}$ ($\delta = 0.0356\text{ mm}$) reduces penetration depth by exactly $1/\sqrt{10}$, enabling low-frequency bulk reduction/sintering and high-frequency localized surface vitrimer healing ($T_v = 175^\circ\mathrm{C}$) or cermet skin welding without bulk overheating.

---

## 3. Rare-Earth-Free Permanent & Soft Magnet Precursor Matrix

| Material | Composition / Origin | Key Magnetic Property | Critical Thermal / Synthesis Window | Fusion Plant Role |
|---|---|---|---|---|
| **$\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$** | Red-Mud Fe + $\mathrm{NH}_3$ / urea nitriding | High theoretical $B_s \approx 2.4\text{–}2.9\text{ T}$ {cite:p}`coey2010magnetism` | Metastable: decomposes above $T_{\mathrm{decomp}} \approx 200^\circ\mathrm{C}$ (must stay $<200^\circ\mathrm{C}$) | Pulsed FRC passive bias & vitrimer-aligned Halbach gyroids |
| **$\mathrm{MnBi}$** | Manganese–Bismuth low-temp phase | Positive $dH_c/dT$ up to $200^\circ\mathrm{C}$; $BH_{\max} \approx 7\text{–}12\text{ MGOe}$ | $T_C \approx 355^\circ\mathrm{C}$; FuseRing solid-state induction-kinetic joining {cite:p}`chat_rare_earth_free_magnets_2026` | High-temperature Curie-programmable rotor/actuator magnets |
| **Sendust** | $\mathrm{Fe}_{85}\mathrm{Si}_{9.5}\mathrm{Al}_{5.5}$ from HPR slag | Near-zero magnetostriction ($\lambda_s \approx 0$), low $10\text{ kHz}$ core loss | Sintered powder core; zero $1\text{ Hz}$ acoustic hum | Pulsed FRC flux concentrators & power-delivery transformers |
| **$L1_0\text{-FeNi}$** | Ordered Tetrataenite | Projected $20\text{–}30\text{ MGOe}$ | Requires severe plastic deformation / shear-induced ordering | Long-horizon rare-earth-free high-$T_C$ alternative |
