---
title: "Research & Formalization Plan: Red-Mud Metals Reduction, Induction Heating, Rare-Earth-Free Magnets, Laser-Programmed Domains, Halbach Arrays, & Fusion Plant Electrical Components"
description: "Two-stage research, evidence-triage, and Lean 4 / Rust / SymPy formalization plan modeling (Stage A) carbothermic reduction, Hydrogen Plasma Reduction (HPR), and induction-heated magnet synthesis from red mud, followed by (Stage B) vitrimer-assisted laser-programmed Fe16N2 domains, Halbach multipole arrays, Sendust transformers, and Radial I-1 / LIG-Boron fusion plant electronics."
---

(metals-magnets-laser-domains-halbach-fusion-electronics-plan)=
# Research & Formalization Plan: Red-Mud Metals Reduction, Induction Heating, Rare-Earth-Free Magnets, Laser-Programmed Domains, Halbach Arrays, & Fusion Plant Electrical Components

- **Author:** Wes Turner
- **Verified Software Artifacts:**
  - **Lean 4:** {download}`src/signals/Signals/MagneticsAndMetals.lean <../src/signals/Signals/MagneticsAndMetals.lean>` + `MagneticsAndMetalsPendingBoundary` in {download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>`
  - **Rust / PyO3:** {download}`src/signals/numerical_adapter/src/magnetics_and_metals.rs <../src/signals/numerical_adapter/src/magnetics_and_metals.rs>` (`py_audit_magnetics_and_metals` in `lib.rs`)
  - **Python / SymPy:** {download}`sustainablefactory/magnetics_and_metals.py <../sustainablefactory/magnetics_and_metals.py>` & {download}`tests/test_magnetics_and_metals.py <../tests/test_magnetics_and_metals.py>`
- **Companion Papers Delivered by This Plan:**
  1. [Paper A (Stage 1 — Metals & Magnet Synthesis): Red-Mud Carbothermic Reduction, Hydrogen Plasma Deoxidation, Induction Heating, and Rare-Earth-Free Magnet Precursors](grassmannian-red-mud-carbothermic-hpr-induction-magnet-processes-paper.md)
  2. [Paper B (Stage 2 — Magnetics & Fusion Electronics): Vitrimer-Assisted Laser-Programmed Magnetic Domains, Halbach Multipole Arrays, Sendust Transformers, and Fusion Plant Power Electronics](grassmannian-laser-programmed-magnets-halbach-fusion-electronics-paper.md)
  3. [Paper C (Stage 3 — MetalPlantB Multi-Metal Extraction): Carbothermic Reduction of Aluminum, Steel, and Titanium with Pyrolyzed Lignin Carbon-Susceptor Induction Pre-Heating (`MCR-01`–`MCR-08`)](grassmannian-metalplantb-aluminum-steel-titanium-carbothermic-induction-paper.md)

---

## 1. Two-Stage Architecture & Chat Discovery

```{mermaid}
flowchart TB
    A["Stage A: Metals & Magnet Precursor Synthesis (Paper A)\n• Carbothermic Ellingham Delta G = Delta H - T Delta S (800-1450 C)\n• Hydrogen Plasma Reduction (HPR): 54 kg H2/t vs 320 kg C/t\n• Induction Skin Depth delta = sqrt(rho / (pi f mu_0 mu_r))\n• Precursors: alpha''-Fe16N2, MnBi, L1_0-FeNi, Sendust Fe85Si9.5Al5.5"]
    B["Stage B: Laser-Programmed Domains, Halbach & Fusion Electronics (Paper B)\n• Safe Vitrimer-Softening Window (175 < 185 < 200 < 540 C) fixing Fe16N2 Curie bug\n• Halbach Dipole B_in = B_r ln(R_out/R_in) & Quadrupole 2 B_r (1 - R_in/R_out)\n• Sendust Steinmetz Core Loss & Radial I-1 / LIG-Boron Power Electronics"]
    C["Integration with Fusion Plant Stack (Papers 1-4)\n• Cermet-Z / Sendust / Fe16N2 Pulsed FRC Coils\n• 4-Stage Split-Bus Cascaded Recovery (86.35% Grid-Net AC)"]

    A --> B --> C
```

---

## 2. Chat Corpus Discovery & Evidence Triage Table

| Claim / Subsystem | Primary Chat Source & Line Citations | Evidence Status | Owning Model | Missing Control / Next Check |
|---|---|---|---|---|
| MetalPlantB $800\text{–}1450^\circ\mathrm{C}$ induction carbothermic reduction of Red Mud $\mathrm{Fe}_2\mathrm{O}_3$ | `_MetalPlantB Bauxite Reduction Temperatures  .md:7-26` | `scholarly theory` (Ellingham $T_{\mathrm{eq}} \approx 908\text{ K}$) + `proposal` ($800^\circ\mathrm{C}$ kinetics) | `Signals.MagneticsAndMetals.ellingham_spontaneity_and_hpr_bounds` | Pilot residence time, CO/CO2 off-gas assay, & nanostructure XRD |
| HPSR ($40\text{–}60\%$ HUE, $1.67\text{–}2.5\times$ stoich.) vs. cold plasma ($150\text{–}500\text{ \AA}$ penetration) | `_Hydrogen Plasma for Bauxite Deoxidation .md:32-64` | `scholarly theory` (stoichiometry $54.15\text{ kg }\mathrm{H}_2/\text{t Fe}$) + `calibration-required` | `Signals.MagneticsAndMetals.hprGasMultiplier` | Pilot kWh/kg Fe & HUE calorimetry |
| Rare-earth-free magnets ($\alpha''\text{-}\mathrm{Fe}_{16}\mathrm{N}_2$, MnBi positive $dH_c/dT$, $L1_0\text{-FeNi}$, FuseRing solid-state joining) | `Rare Earth-Free Permanent Magnet Alternatives .md:15-173` | `scholarly theory` (phase windows) + `proposal` (FuseRing consolidation) | `Signals.MagneticsAndMetals` + `MagneticsAndMetalsPendingBoundary` | Bulk phase fraction ($>80\%$ $\alpha''$) & $BH_{\max}$ hysteresis loop |
| Laser-programmed $\mathrm{Fe}_{16}\mathrm{N}_2$ 3D gyroid Halbach arrays at $T \ge T_c$ | `_Ball Milling Metal Under Protective Gas .md:805-995` | `unsupported` (naive $T \ge T_C \approx 540^\circ\mathrm{C}$ decomposes $\mathrm{Fe}_{16}\mathrm{N}_2$ at $200^\circ\mathrm{C}$) $\to$ **Fixed** via $175 < 185 < 200^\circ\mathrm{C}$ vitrimer-rotation window | `Signals.MagneticsAndMetals.fe16n2_vitrimer_window_vs_curie_decomposition` | Experimental $185^\circ\mathrm{C}$ vitrimer torque-rotation remanence & SLM thermal-jump test |
| Ideal Halbach dipole & quadrupole cylinder flux concentration | `_Space-Helix-Power-and-Propulsion.md:684-743, 1043-1169`; `Twistors-and-Positive-Grassmannian-Interference.md:2449-3020` | `scholarly theory` {cite:p}`halbach1980design` | `Signals.MagneticsAndMetals.halbach_dipole_and_quadrupole_identities` | 3D finite-length end-effect & discrete-voxel harmonic map |
| Sendust ($\mathrm{Fe}_{85}\mathrm{Si}_{9.5}\mathrm{Al}_{5.5}$) low-loss cores & Radial I-1 / LIG-Boron fusion electronics | `_Ammonia-plasma,-membranes,-fertilizer,-nitrogenated-lignin.md:505-536`; `_Lignin-Vitrimer Material Design .md:1805-1920, 5009`; `Lignolux Enhances Fusion Production Design .md:3498, 4240-4272` | `scholarly theory` (Steinmetz loss) + `proposal` (Radial I-1 / LIG-Boron) | `Signals.MagneticsAndMetals.sendust_steinmetz_and_power_electronics_bounds` | $1\text{–}10\text{ kHz}$ hysteresis calorimetry & neutron/gamma SEU testing |
| MetalPlantB staged Aluminum (vacuum carbothermic vs. Hall–Héroult $13\text{–}15\text{ kWh/kg}$), Steel (Hadfield $11\text{–}14\%\text{ Mn}$), Titanium ($\mathrm{TiO}_2 \to \mathrm{TiC}$), & carbon-susceptor induction pre-heating | `_Aluminum Production_ Electrolytic vs. Plasma  .md:13-160`; `_Lignin-Biochar-for-TiO2-Carbothermic-Reduction.md:20-62`; `_Metallurgical-Concepts-Reduction,-Steel,-Railroads.md:17-90`; `_Carbothermic Reduction_ 2026 Developments  .md:35-205` | `scholarly theory` (`MCR-01`–`MCR-08`: Ellingham ladder, vacuum CO shift, $\delta = 35.6\text{ mm}$) + `proposal` (pilot kinetics) | `Signals.MagneticsAndMetals.metalplantb_al_steel_ti_carbothermic_mcr_identities` + [Paper C](grassmannian-metalplantb-aluminum-steel-titanium-carbothermic-induction-paper.md) | Vacuum $\mathrm{Al}_4\mathrm{C}_3$ suppression, Kroll/FFC-Cambridge Ti refining, & crucible coupling calorimetry |
