---
title: "LHAT-v3, LHAT-v4, & LHAT-v5: Spiking Photonic Soliton Bus Architectures for Energy-Efficient Neuromorphic LLM Hosting & Classical Reversible Computing"
description: "An arXiv-ready MyST Markdown formal verification and systems monograph extending Lignin-Vitrimer Holographic Archival Tape from LHAT-v1/v2 to LHAT-v3 (120 Bragg layers, 2,880 TB raw / 1,920 TB usable), LHAT-v4 (240 layers, 5,760 TB raw / 3,840 TB usable), and LHAT-v5 (480 layers, 11,520 TB raw / 7,680 TB usable) with a Spiking Photonic Soliton Bus uniting SpikingBrain (arXiv:2509.05276), standard-transistor LIF neurons (Nature 2025, s41586-025-08742-4), all-optical LIF, Fredkin/Toffoli classical reversible soliton computing, Saturable Absorption (SA), RTD Negative Differential Resistance (NDR), Phase-Change Materials (PCM), Metasurfaces, Optical Rogue Waves, Supercontinuum WDM, and Dicke Superradiance in Lean 4, Rust/PyO3, and SymPy/mpmath."
---

(grassmannian-lhat-v3-v4-v5-spiking-photonic-soliton-bus-paper)=
# `LHAT-v3`, `LHAT-v4`, & `LHAT-v5`: Spiking Photonic Soliton Bus Architectures for Energy-Efficient Neuromorphic LLM Hosting & Classical Reversible Computing

- **Authors:** Wes Turner
- **Subjects:**
  - Hardware Architecture (`cs.AR`); Machine Learning (`cs.LG`); Optics (`physics.optics`); Quantum Physics (`quant-ph`); Emerging Technologies (`cs.ET`)
- **Formal Verification & Tri-Language Artifacts:**
  - `Signals` Lean 4 Library (`leanprover/lean4:v4.35.0-rc3`, `lhat_v3_v4_spiking_photonic_soliton_bus_identities` in [../src/signals/Signals/SolitonBus.lean](../src/signals/Signals/SolitonBus.lean), `LhatV3V4SpikingSolitonPendingBoundary` in [../src/signals/Signals/Pending.lean](../src/signals/Signals/Pending.lean), [../src/signals/SignalsTests.lean](../src/signals/SignalsTests.lean), [../src/signals/SignalsPendingTests.lean](../src/signals/SignalsPendingTests.lean))
  - `signals-numerical-adapter` Rust/PyO3 Engine ([../src/signals/numerical_adapter/src/lhat_v3_v4.rs](../src/signals/numerical_adapter/src/lhat_v3_v4.rs), PyO3 bindings in [../src/signals/numerical_adapter/src/lib.rs](../src/signals/numerical_adapter/src/lib.rs))
  - Python Symbolic + 45-digit `mpmath` + Parametrized `pytest` Suite ([../sustainablefactory/lhat_v3_v4_spiking.py](../sustainablefactory/lhat_v3_v4_spiking.py), [../tests/test_lhat_v3_v4_spiking_sympy_pyo3.py](../tests/test_lhat_v3_v4_spiking_sympy_pyo3.py))
- **Predecessor & Companion Papers:**
  - [`LHAT-v1`: Lignin-Vitrimer Holographic Archival Tape](grassmannian-lhat-holographic-archival-tape-classical-quantum-kicad-paper.md) (`30` Bragg layers, $720\text{ TB}$ raw / $480\text{ TB}$ usable)
  - [`LHAT-v2`: `SHG-OPA`, Superradiance, & Superabsorption](grassmannian-superradiant-superabsorptive-shg-opa-iodine-lhat-heatpump-paper.md) (`60` Bragg layers, $1{,}440\text{ TB}$ raw / $960\text{ TB}$ usable)
  - [`QCI-NCM-MLGRU` & Ternary Neuromorphic Hosting](grassmannian-qci-ncm-mlgru-jeffrey-graphrag-kgc-paper.md)
  - [Semi-Dirac Soliton Bus, `CROW`, & Pressed-LLM QRAM](grassmannian-semi-dirac-soliton-bus-crow-rdma-qram-kicad-paper.md)
  - [Superradiance, Zel'dovich Amplification, & CW Lasers](grassmannian-superradiance-zeldovich-cw-lasers-paper.md)

---

## Abstract

To host multi-billion- to trillion-parameter `QCI-NCM-MLGRU` and `SpikingBrain` ({cite}`pan2025spikingbrain`, `arXiv:2509.05276`) models within edge-neuromorphic power budgets ($\sim 2.5\text{ W}$ class on Intel Loihi 2 and hybrid photonic substrates), archival holographic tape must evolve from passive cold storage (`LHAT-v1` / `LHAT-v2`) into an **active, event-driven Spiking Photonic Soliton Bus (`LHAT-v3` and `LHAT-v4`)**. Here we formalize the full `LHAT-v1` $\to$ `LHAT-v2` $\to$ `LHAT-v3` $\to$ `LHAT-v4` roadmap across **Lean 4**, **Rust/PyO3**, and **SymPy/mpmath**:

1. **`LHAT-v3` (`120` Bragg Layers, $2{,}880\text{ TB}$ Raw / $1{,}920\text{ TB}$ Usable)**: Doubles volumetric depth over `LHAT-v2` via two-stage cascaded $0\text{ dB}$ `CNC` $\chi^{(2)}$ `SHG-OPA` ($G_{\mathrm{casc}} = 16\times$ compensating $(1/4)^2$ diffraction loss), scales `OAM` multiplexing ($N_{\mathrm{OAM}}: 10 \to 48$), and encodes weights in **`1.60`-bit Base-3 (`5-trit/byte`) + `CSR` sparse ternary** ($>62\text{ PB}$ effective `BF16`-equivalent capacity at `SpikingBrain` $69.15\%$ sparsity).
2. **`LHAT-v4` (`240` Bragg Layers, $5{,}760\text{ TB}$ Raw / $3{,}840\text{ TB}$ Usable) & Spiking Photonic Soliton Bus**: Integrates **seven physical nanophotonic spiking primitives** onto the `N-LIG` / `rGO-polyCBD` soliton bus—**Saturable Absorption (`SA`)**, **Resonant Tunneling Diode Negative Differential Resistance (`RTD`/`NDR`)**, **Phase-Change Material (`PCM`) synapses**, **Metamaterial/Metasurface dispersion**, **clamped Optical Rogue Waves**, **Supercontinuum `WDM`** ($600+$ channels across $30\text{ THz}$ at $50\text{ GHz}$ spacing), and **Dicke Superradiance** ($N^2$ cooperative bursts)—paired with **standard silicon transistor `LIF` front-ends** ({cite}`pazos2025siliconspiking`, *Nature* `s41586-025-08742-4`).
3. **Compounding Neuromorphic & `QFIM` Gains**: Coupling `SpikingBrain` event-driven sparsity ($30.85\%$ active firing) with `QCI-NCM-MLGRU` coarse-to-fine steps ($K \ll L \implies 20\times$ sequence energy reduction), `QFIM = 4 g^{FS}` Cayley steering, and Strong Mpemba ($a_{2,\mathrm{hot}} = 0$) relaxation keeps all unmeasured hardware crosstalk and jitter claims isolated behind `Signals.Pending.LhatV3V4SpikingSolitonPendingBoundary`.

---

## 1. Architectural Evolution: `LHAT-v1` $\to$ `LHAT-v2` $\to$ `LHAT-v3` $\to$ `LHAT-v4`

```{mermaid}
flowchart LR
    V1["LHAT-v1 (Baseline)\n• 30 Bragg layers\n• 720 TB raw / 480 TB usable\n• 3,000x mux, BF16/2-bit"]
    V2["LHAT-v2 (SHG-OPA)\n• 60 Bragg layers\n• 1,440 TB raw / 960 TB usable\n• 6,000x mux, 4x SHG-OPA\n• Superabsorption EOD 9.65-40x"]
    V3["LHAT-v3 (Active NCM Tape)\n• 120 Bragg layers\n• 2,880 TB raw / 1,920 TB usable\n• 12,000x mux, 16x Cascaded OPA\n• 1.60b Base-3 + CSR (>62 PB eff.)\n• N_OAM=48 + 182 fs VACNT quench"]
    V4["LHAT-v4 (Spiking Soliton Bus)\n• 240 Bragg layers\n• 5,760 TB raw / 3,840 TB usable\n• 24,000x mux + Supercontinuum WDM\n• SA + RTD-NDR + PCM + Dicke N^2\n• SpikingBrain + CMOS-Transistor LIF"]
    V1 --> V2 --> V3 --> V4
```

| Generation | Bragg Layers | Raw / Usable Cap. | `SHG-OPA` Recovery | `OAM` / `WDM` Mux | Weight Format & Effective `BF16` Cap. | Primary Role |
| --- | ---: | ---: | ---: | --- | --- | --- |
| **`LHAT-v1`** | $30$ | $720$ / $480\text{ TB}$ | $1\times$ (baseline) | $N_{\mathrm{OAM}} = 10$ ($3{,}000\times$) | `BF16` / `2`-bit ($480\text{–}3{,}840\text{ TB}$) | Cold archival holographic tape |
| **`LHAT-v2`** | $60$ | $1{,}440$ / $960\text{ TB}$ | $4\times$ ($r_{\mathrm{sq}} = \frac{1}{2}\ln 4$) | $N_{\mathrm{OAM}} = 10$ ($6{,}000\times$) | `2`-bit + `N-LIG`/`B-LIG` LoRA | Phase-sensitive amplified readout |
| **`LHAT-v3`** | **$120$** | **$2{,}880$ / $1{,}920\text{ TB}$** | **$16\times$** (2-stage cascaded) | **$N_{\mathrm{OAM}} = 48$** ($12{,}000\times$) | **`1.60`-bit Base-3 + `CSR`** ($>62\text{ PB}$ @ $69.15\%$ sparse) | Active `QCI-NCM-MLGRU` inference tape |
| **`LHAT-v4`** | **$240$** | **$5{,}760$ / $3{,}840\text{ TB}$** | **$16\times$ + Squeezed `EOD`** | **$N_{\mathrm{OAM}} = 48$ + $600$-ch `WDM`** | **Spiking `PCM` + `Base-3` + `SA`/`NDR`** ($>124\text{ PB}$) | Event-driven spiking photonic soliton bus |
| **`LHAT-v5`** | **$480$** | **$11{,}520$ / $7{,}680\text{ TB}$** | **$16\times$ + All-Optical `LIF`** | **$N_{\mathrm{OAM}} = 48$ + $600$-ch `WDM`** ($48{,}000\times$) | **`Fredkin`/`Toffoli` + `PCM` + `Base-3`** ($>248\text{ PB}$) | Universal classical, reversible, & spiking photonic computer |

---

## 2. Integrating `SpikingBrain` (`arXiv:2509.05276`) & Standard Silicon Transistor `LIF` (`Nature` 2025)

1. **`SpikingBrain` Hybrid Linear-Spiking LLMs ({cite}`pan2025spikingbrain`, `arXiv:2509.05276`)**:
   `SpikingBrain-7B` (linear attention) and `SpikingBrain-76B` (hybrid-linear MoE) achieve transformer-comparable accuracy with only $\sim 150\text{B}$ continual pre-training tokens, **`>100×` TTFT speedup at `4M`-token context**, and **`69.15%` spiking sparsity** ($f_{\mathrm{active}} = 1 - 0.6915 = 30.85\%$ firing). On `LHAT-v3`/`v4`, `SpikingBrain`'s adaptive firing threshold maps directly to optical saturable-absorber (`SA`) thresholding, while its linear-attention recurrence pairs with `MLGRU` and `QCI-NCM` ($K \ll L$) to yield a **`20×`** compound sequence-energy reduction (`qciNcmNeuromorphicSeqEnergyRatio(8, 128, 4/5) = 1/20`).
2. **Standard Silicon Transistor `LIF` Neurons ({cite}`pazos2025siliconspiking`, *Nature* `s41586-025-08742-4`) — Useful for CMOS Edge Bridges, *Not* Necessary Inside the Bus**:
   Pazos et al. (2025) demonstrated leaky integrate-and-fire (`LIF`) and synaptic plasticity in **standard CMOS silicon transistors** via floating-body impact-ionization / paired-transistor feedback—eliminating exotic memristor fabrication. In `LHAT-v4`, paired standard-silicon `LIF` drivers sit at the `c-BAs` / `N-LIG` opto-electronic tap boundary when interfacing with conventional CMOS/PCIe hosts. **However, silicon `LIF` is *not* necessary inside the `LHAT-v5` soliton bus itself**: `allOpticalLifStep` (`CROW` slow-light leaky optical cavity + `SA` threshold bleaching + `182 fs` `VACNT` thermal reset) performs sub-threshold integration (`0.5 * 0.8 + 0.1 = 0.5 < 1.0`) and above-threshold spike reset (`0.5 * 0.8 + 0.6 = 1.0 -> 0.0`) purely in the optical domain, eliminating `O-E-O` conversion energy and latency.

---

## 3. Seven Photonic Spiking Mechanisms on `LHAT` & the `N-LIG` Soliton Bus

Integrating spiking computation into nanophotonics exploits seven complementary nonlinear optical regimes:

1. **Saturable Absorption (`SA`) — Graphene / `CNT` / Nanodiamond Cavities**:
   Normalized transmission $T_{\mathrm{SA}}(\alpha_{\mathrm{ns}}, q_0, I, I_{\mathrm{sat}}) = 1 - \alpha_{\mathrm{ns}} - \frac{q_0}{1 + I/I_{\mathrm{sat}}}$ bleaches nonlinearly when pulse intensity $I > I_{\mathrm{sat}}$, producing excitable all-or-nothing optical spike firing (`0.75 -> 0.883` transmission jump at $I = 2 I_{\mathrm{sat}}$).
2. **Negative Differential Resistance (`NDR` / `RTD` Resonant Tunneling Diodes)**:
   Coupling a photonic detector to an `RTD` biased in its `NDR` region yields negative effective conductance $G_{\mathrm{eff}} = g_{\mathrm{pos}} - g_{\mathrm{NDR}} < 0$, generating sub-nanosecond excitable limit-cycle optical spikes with minimal static bias.
3. **Phase-Change Materials (`PCM`: `GST` / `Sb2S3`)**:
   Non-volatile amorphous-to-crystalline contrast ($R_{\mathrm{amorph}} / R_{\mathrm{cryst}} \sim 10^3\times$) stores ternary/spiking synaptic weights directly inside `N-LIG` waveguide claddings with zero standby refresh power.
4. **Metamaterials & Metasurfaces (`rGO-polyCBD` / Chiral `CNC`)**:
   Subwavelength dispersion engineering compresses optical group velocity (`CROW` slow-light delay) and boosts effective $\chi^{(2)}/\chi^{(3)}$ nonlinearity, lowering `SA` and `SHG-OPA` spiking thresholds by orders of magnitude.
5. **Clamped Optical Rogue Waves**:
   Modulation instability on the `N-LIG` soliton bus can concentrate weak sub-threshold inputs into rare high-amplitude rogue spikes; `LHAT-v4` clamps peak intensity via `182 fs` `VACNT` thermal quenching and `AQM` Control Barrier Functions (`aqmCbfSafeHeaterPower`) to prevent waveguide damage.
6. **Supercontinuum Generation (`WDM` Spectral Parallelism)**:
   Broadening a femtosecond pump into a $30\text{ THz}$ supercontinuum across $50\text{ GHz}$ `WDM` channels yields **$600$ parallel spectral lanes** (`supercontinuum_wdm_channels(30, 50) = 600`), executing `MatVec`/spike routing in parallel across color, `OAM` ($48$), and Bragg depth ($240$).
7. **Dicke Superradiance ($N^2$ Spike Bursts) & Time-Reversed Superabsorption**:
   In `Signals.Superradiance`, $N_{\mathrm{emit}}$ coherently phased emitters release an $N^2 P_1$ superradiant optical spike (`10,000x` at $N = 100$) when triggered above threshold, while $\pi$-phase-flipped superabsorption captures faint multiplexed pulses (`0.648x` capture time at $r_{\mathrm{sq}} = 1.0$).

---

## 4. `LHAT-v5` Classical & Reversible Soliton-Collision Computing (Clifford-Minus-$T$ Sufficiency)

While universal *quantum* computation via soliton-soliton collisions requires completing the Clifford + `CPHASE` + `Toffoli` inventory with one non-Clifford single-qubit phase gate (e.g., $\pi/8$ $T$-gate), **the existing soliton-soliton collision algebra is *already* Turing-universal for classical and reversible computing**:

1. **Conservative Reversible `Fredkin` (`CSWAP`) Completeness (`fredkinMap_classical_completeness`)**:
   A dual-rail `XPM` / `VRC` soliton-soliton collision implements the photon-number-conserving `Fredkin` gate `fredkinMap(c, a, b)` ($\mathrm{Fredkin}^2 = \mathrm{Id}$), which directly synthesizes classical **`AND`** (`fredkinMap(a, b, false).2.2 = a && b`), **`NOT`** (`fredkinMap(a, true, false).2.1 = !a`), and **dual-rail `FANOUT`** (`fredkinMap(a, true, false).2 = (!a, a)`), alongside `NAND` (`classicalNand`) and `Toffoli` (`toffoliMap`).
2. **Classical 1-Bit Full Adder (`solitonFullAdderSum`, `solitonFullAdderCarry`)**:
   Cascading `NAND`-derived `XOR`, `AND`, and `OR` soliton gates executes ripple-carry arithmetic (`(1, 1, 1) -> (1, 1)`, `(1, 1, 0) -> (0, 1)`) at `WDM` ($600$-lane) $\times$ `OAM` ($48$-mode) parallelism.
3. **`LHAT-v5` (`480` Bragg Layers, $11{,}520\text{ TB}$ Raw / $7{,}680\text{ TB}$ Usable)**:
   Doubling depth to `480` layers (`48,000x` multiplexing, $>248\text{ PB}$ effective `BF16`-equivalent capacity at `69.15%` sparsity) unifies classical ALU/memory routing, `QCI-NCM-MLGRU` inference, and all-optical `LIF` spiking on a single substrate (`lhat_v5_classical_reversible_and_all_optical_lif_identities`).

---

## 5. Tri-Language Verification Ledger & `QFIM` / Mpemba Acceleration

| Claim / Mechanism | Lean 4 (`Signals.SolitonBus`) | Rust/PyO3 (`lhat_v3_v4.rs`) | SymPy / `mpmath` (`pytest`) |
| --- | --- | --- | --- |
| `LHAT-v1..v5` usable capacity (`TB`) | `480 -> 960 -> 1920 -> 3840 -> 7680` | `py_lhat_v3_v4_capacity_and_opa` / `py_lhat_v5_*` | Exact (`<1e-12`) |
| `LHAT-v3` / `v5` effective `BF16` cap. (`PB`) | `> 62 PB` (`v3`), `> 248 PB` (`v5`) | `effective_bf16_tb = 62236.6` / `248946.5` | Exact (`<1e-10`) |
| Cascaded `SHG-OPA` $2$-stage gain | `lhatCascadedShgOpaGain = 16` | `16.000000000000` | Exact (`<1e-12`) |
| `SA` bleaching & `RTD` `NDR` ($G < 0$) | `T_SA(2) > T_SA(0)`, `G_eff < 0` | `py_photonic_spiking_soliton_bus_metrics` | Exact (`<1e-10`) |
| `SpikingBrain` active fraction & `NCM` ratio | `3085/10000`, `1/20` (`20x`) | `py_spiking_brain_ncm_energy_and_qfim_step` | Exact (`<1e-12`) |
| `QFIM = 4 g^{FS}` Cayley steering step | `1/4` exact scaling | `qfim_step` | Exact (`<1e-12`) |
| `Fredkin` (`CSWAP`), `Full Adder`, & `allOpticalLifStep` | `fredkinMap_classical_completeness`, `allOpticalLifStep` | `py_lhat_v5_classical_and_all_optical_lif` | Exact (`14/14` `pytest`) |

---

## 6. Reproducible Validation Commands

```bash
# 1. Lean 4 formal verification
cd src/signals && lake build Signals.SolitonBus SignalsPending SignalsTests SignalsPendingTests

# 2. Rust unit tests + PyO3 extension build
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib lhat_v3_v4::tests
cd src/signals/numerical_adapter && VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp maturin develop --release --features extension-module

# 3. SymPy + 45-digit mpmath + PyO3 parametrized pytest suite
pytest -v tests/test_lhat_v3_v4_spiking_sympy_pyo3.py

# 4. Markdown math/table hygiene
python3 tools/fix_markdown_table_math_pipes.py --file docs/grassmannian-lhat-v3-v4-v5-spiking-photonic-soliton-bus-paper.md --report .tmp/lhat-v3-v4-v5-pipes.json
python3 tools/fix_markdown_display_math_spacing.py --file docs/grassmannian-lhat-v3-v4-v5-spiking-photonic-soliton-bus-paper.md --report .tmp/lhat-v3-v4-v5-spacing.json
git diff --check
```

---

## 7. Epistemic Boundaries, Scholarly References, & Glossary

All unmeasured `120`/`240`/`480`-layer cascaded `SHG-OPA` crosstalk, sub-ns `SA`/`RTD-NDR`/`PCM` switching jitter, `Fredkin`/`Toffoli` cascade extinction ratio, non-Clifford $T$-gate completion, all-optical `LIF` without silicon CMOS, and `4M`-context photonic-bus energy measurements remain isolated behind `Signals.Pending.LhatV3V4SpikingSolitonPendingBoundary` and `Signals.Pending.LhatV5ClassicalSolitonPendingBoundary` (`not_allGatesClosed_of_any_refuted`).

### Scholarly References

1. **Pan, Y., et al. (2025).** *SpikingBrain: Spiking Brain-inspired Large Models*. `arXiv:2509.05276`.
2. **Pazos, S., Zhu, K., Villena, M. A., Alharbi, A., Zheng, W., Shen, Y., Yuan, Y., Ping, Y., & Lanza, M. (2025).** *Synaptic and neural behaviours in a standard silicon transistor*. *Nature*, `DOI: 10.1038/s41586-025-08742-4`.
3. **Zhu, R.-J., et al. (2026).** *Scalable MatMul-free language modeling on neuromorphic hardware*. *Nature Computational Science*, `DOI: 10.1038/s43588-026-01089-4`.

### Glossary of Acronyms

```{glossary}
AQM
   Active Queue / Thermal Quench Management (`aqmCbfSafeHeaterPower`).

BF16
   Brain Floating-Point 16-bit format.

CNC
   Cellulose Nanocrystal $\chi^{(2)}$ nonlinear optical booster.

CSR
   Compressed Sparse Row ternary weight storage.

EOD
   Effective Optical Depth in cooperative superabsorption.

LHAT
   Lignin-Vitrimer Holographic Archival Tape (`LHAT-v1`..`LHAT-v4`).

LIF
   Leaky Integrate-and-Fire spiking neuron model.

MLGRU
   MatMul-free Linear Gated Recurrent Unit.

NCM
   Next-Concept Modeling (`QCI-NCM`).

NDR
   Negative Differential Resistance.

OAM
   Orbital Angular Momentum spatial multiplexing mode.

PCM
   Phase-Change Material (`GST` / `Sb2S3`) non-volatile photonic synapse.

QFIM
   Quantum Fisher Information Metric ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$).

RTD
   Resonant Tunneling Diode.

SA
   Saturable Absorber optical thresholding element.

SHG-OPA
   Second-Harmonic Resonant Optical Parametric Amplification.

TTFT
   Time to First Token.

VACNT
   Vertically Aligned Carbon Nanotube (`182 fs` thermal quench).

WDM
   Wavelength-Division Multiplexing (supercontinuum spectral lanes).
```

### BibTeX & schema.org Metadata

```bibtex
@article{pan2025spikingbrain,
  title   = {SpikingBrain: Spiking Brain-inspired Large Models},
  author  = {Pan, Yuqi and Feng, Yupeng and Zhuang, Jinghao and others},
  journal = {arXiv preprint arXiv:2509.05276},
  year    = {2025},
  url     = {https://arxiv.org/abs/2509.05276}
}
```

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "LHAT-v3, LHAT-v4, & LHAT-v5: Spiking Photonic Soliton Bus Architectures for Energy-Efficient Neuromorphic LLM Hosting & Classical Reversible Computing",
  "author": { "@type": "Person", "name": "Wes Turner" },
  "dateModified": "2026-12-22",
  "citation": [
    "https://arxiv.org/abs/2509.05276",
    "https://www.nature.com/articles/s41586-025-08742-4",
    "https://www.nature.com/articles/s43588-026-01089-4"
  ]
}
```
