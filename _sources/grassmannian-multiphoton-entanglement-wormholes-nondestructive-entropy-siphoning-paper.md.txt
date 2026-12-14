---
title: "Multi-Photon & Multipartite Entanglement on Gr_C(k,n), Multipartite ER=EPR Wormholes, Non-Destructive Dispersive Readout, and Closed-Loop Conditional Landauer Entropy Siphoning in Lean 4, Rust/PyO3, and SymPy"
description: "Formal verification (Lean 4), Rust/PyO3, and Python/SymPy + 45-digit mpmath synthesis uniting Coffman-Kundu-Wootters (CKW) GHZ vs. W monogamy (MPE-01), 3-photon Rydberg blockade saturation on Gr_C(3,6) (MPE-02), multipartite ER=EPR wormhole throat ordering (MPE-03), Signals.NonDestructive zero-absorption dispersive parity readout (MPE-04), and del Rio et al. (2011) conditional Landauer entropy siphoning vs. the strict closed-loop Second Law (MPE-05)."
---

(grassmannian-multiphoton-entanglement-wormholes-nondestructive-entropy-siphoning-paper)=
# Multi-Photon & Multipartite Entanglement on $\mathrm{Gr}_{\mathbb{C}}(k,n)$, Multipartite $\mathrm{ER}=\mathrm{EPR}$ Wormholes, Non-Destructive Dispersive Readout, and Closed-Loop Conditional Landauer Entropy Siphoning in Lean 4, Rust/PyO3, and SymPy

- **Author:** Wes Turner
- **Formal Verification & Simulation Artifacts:**
  - **Lean 4:** `src/signals/Signals/MultipartiteEntanglement.lean` (`ckwThreeTangle`, `multipartiteWormholeThroatArea`, `closedLoopEntropySiphoningHeat`, `multipartite_entanglement_wormhole_nondestructive_entropy_siphoning_identities`), `src/signals/Signals/NonDestructive.lean` (`PhaseFingerprint`, `DispersiveReadout`), `src/signals/Signals/QuantumCausalInference.lean` (`delRioConditionalLandauerHeat`, `wernerFidelityFromVisibility`), `src/signals/Signals/Pending.lean` (`MultipartiteEntropySiphoningPendingBoundary`)
  - **Rust / PyO3:** `src/signals/numerical_adapter/src/multipartite_entanglement.rs`, `py_audit_multipartite_entanglement_and_entropy_siphoning` in `src/signals/numerical_adapter/src/lib.rs`
  - **Python / SymPy + 45-Digit `mpmath`:** `sustainablefactory/multipartite_entanglement.py`, `tests/test_multipartite_entanglement.py`
- **Companion Papers:**
  - [Grassmannian Quantum Causal Inference, Counterfactual Semantics, Quantum Switch, Mpemba Shortcuts, & Conditional Landauer Erasure](grassmannian-quantum-causal-inference-mpemba-paper.md)
  - [Quantum Trajectories in Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(k,n)$, Three-Channel Plücker–Madelung–QFIM, & Nonlinear Photon Vortices](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md)
  - [Formalizing the Infinite-Dimensional Sato Grassmannian $\mathrm{Gr}_p(H)$, Plabic $\mathrm{Gr}_{\ge 0}(2,4)$ KP-II / KdV / AKNS Soliton PDE Solvers, Baker–Akhiezer Lax Pairs, & 6-Channel Dual-Schubert QFIM](grassmannian-sato-hilbert-space-kp-pde-solver-akns-qfim-paper.md)
  - [3-, 6-, 9-, 12-, and $3m$-Channel Schubert–QFIM Decompositions, Grassmannian Rank Lifting for $N > 3$ Modes, & `G-SHP` / `G-SHP-OSID` Pipelines](grassmannian-multi-channel-schubert-qfim-rank-lift-g-shp-osid-simulators-paper.md)
  - [DDF Fracture-Based Communication vs. $\mathrm{ER}=\mathrm{EPR}$ Entanglement & Wormholes](grassmannian-ddf-fracture-communication-vs-er-epr-wormholes-paper.md)
  - [Quantum Gravity Sufficiency Audit & Turner Models `17a`/`17b`](grassmannian-quantum-gravity-sufficiency-turner-models-paper.md)
  - [A Rust/PyO3 (`maturin`) Quantum Simulation Backend for `Tequila`](grassmannian-tequila-rust-pyo3-quantum-simulator-paper.md)

---

## Abstract

How do **multi-photon entanglement**, **multipartite $\mathrm{ER}=\mathrm{EPR}$ wormhole throats**, **non-destructive dispersive readout** (`Signals.NonDestructive`), and **conditional Landauer erasure ("entropy siphoning")** fit together inside one mathematically consistent, thermodynamically honest framework?

In `Signals.MultipartiteEntanglement` (Lean 4, zero `sorry`), `multipartite_entanglement.rs` (Rust/PyO3, zero warnings), and `sustainablefactory/multipartite_entanglement.py` (SymPy + 45-digit `mpmath`), we unify and machine-check five check figures (`MPE-01` – `MPE-05`):

1. **CKW Monogamy & GHZ vs. W Multi-Photon Dichotomy (`MPE-01`):** Coffman–Kundu–Wootters (2000) monogamy separates genuine 3-photon GHZ entanglement ($\tau_3(\mathrm{GHZ}) = 1$, $\mathcal{C}_{AB}^2 = \mathcal{C}_{AC}^2 = 0$) from W-state pairwise entanglement ($\tau_3(W) = 0$, $\mathcal{C}_{AB}^2 = \mathcal{C}_{AC}^2 = 4/9$, $\tau_{A|BC} = 8/9$).
2. **3-Photon Rydberg Blockade Saturation on $\mathrm{Gr}_{\mathbb{C}}(3, 6)$ (`MPE-02`):** Reproduces the Drori et al. (*Science* 2023) blockade-saturated 3-photon phase $\phi_{\mathrm{sat}}^{(3)} = 2\phi_0^{(2)} = -2\pi$ ($0\%$ error vs. unsaturated pairwise Kerr $-3\pi$, $50\%$ error) and native `RydbergBlockadePhase` gates in our 128-bit `Tequila` simulator.
3. **Multipartite $\mathrm{ER}=\mathrm{EPR}$ Wormhole Throats (`MPE-03`):** Extends bipartite Bell throat area $A_{\mathrm{ER}} = 16\ell_P^2 S_{\max}|p_{23}|^2$ to 3-boundary shared throats, proving $A_{\mathrm{GHZ}} / A_W = 9/8 > 1$ while preserving exact boundary no-signaling (`erEprNoSignalingMarginalA`) and Horodecki's $2/3$ classical teleportation bound.
4. **Non-Destructive Dispersive Parity Readout (`MPE-04`):** Integrates `Signals.NonDestructive.DispersiveReadout` and `PhaseFingerprint` (preserving signal state, signal energy, polarization, and zero absorbed signal/probe energy) as the parity-syndrome interface coupling the multi-photon bus to observer memory $O$.
5. **Conditional Landauer Entropy Siphoning vs. Strict Closed-Loop Second Law (`MPE-05`):** Proves that entanglement fidelity $F \in (1/2, 1]$ (with exact 45-digit isotropic Werner threshold $p_* \approx 0.747614 \implies F_* \approx 0.810710$) yields strictly negative local erasure heat $Q_{\mathrm{local}}(F) = k_B T \ln 2 \cdot (1 - 2F) < 0$ ($-0.7464\text{ }\mu\text{W}$ at $300\text{ K}$ for $260$ qubits at $1\text{ THz}$ optical clock), while mandatory observer-memory reset ($Q_{\mathrm{reset}} \ge 2 F k_B T \ln 2$) enforces $Q_{\mathrm{closed}} = Q_{\mathrm{local}} + Q_{\mathrm{reset}} \ge +k_B T \ln 2 > 0$. Local entropy siphoning is a **causal quantum heat pump**, never a free-energy source.

---

## 1. Unified Four-Layer Architecture

```{mermaid}
flowchart LR
    MPE["1. Multi-Photon Entanglement\nGHZ (tau_3 = 1) vs. W (tau_3 = 0, C^2 = 4/9)\n+ Gr_C(3,6) Rydberg Blockade (phi_sat^(3) = -2 pi)\n(MPE-01, MPE-02)"] --> WH["2. Multipartite ER=EPR Throats\nA_GHZ / A_W = 9/8 > 1\nExact Boundary No-Signaling\n& Horodecki 2/3 Bound (MPE-03)"]
    WH --> NDM["3. Signals.NonDestructive Readout\nDispersiveReadout & PhaseFingerprint\nZero Absorbed Signal/Probe Energy\ndelta_phi_p = g * O_sig (MPE-04)"]
    NDM --> LAND["4. Conditional Landauer Heat Pump\nQ_local(F) = k_B T ln2 (1 - 2F) < 0 (F > F_*)\nStrict Closed-Loop Second Law:\nQ_closed = Q_local + Q_reset >= +k_B T ln2 > 0 (MPE-05)"]
```

---

## 2. Ten Verified Literature Check Figures (`MPE-01` – `MPE-10`)

| Check ID | Physical Law / Literature Criterion | Primary Reference | Exact Value / Bound (Lean 4, Rust, SymPy) |
|---|---|---|---|
| **`MPE-01`** | CKW Monogamy $\tau_3 = \tau_{A\|BC} - \mathcal{C}_{AB}^2 - \mathcal{C}_{AC}^2 \ge 0$ | [Coffman, Kundu, & Wootters (2000)](#ckw2000) | $\tau_3(\mathrm{GHZ}) = 1$; $\tau_3(W) = 0$ ($\mathcal{C}_{AB}^2 = \mathcal{C}_{AC}^2 = 4/9$) |
| **`MPE-02`** | 3-Photon Rydberg Blockade Saturation vs. Pairwise Kerr | [Drori et al. (2023)](#drori2023) | $3\phi_0 < 2\phi_0 < 0$ ($\phi_{\mathrm{sat}}^{(3)} = -2\pi$ vs. $-3\pi$) |
| **`MPE-03`** | Multipartite $\mathrm{ER}=\mathrm{EPR}$ Shared Throat Ordering | [Gao, Jafferis, & Wall (2017)](#gjw2017) | $A_W < A_{\mathrm{GHZ}}$ ($A_{\mathrm{GHZ}} / A_W = 9/8 = 1.125$) |
| **`MPE-04`** | Non-Destructive Dispersive Syndrome Readout | `Signals.NonDestructive.DispersiveReadout` | $E_{\mathrm{abs,sig}} = E_{\mathrm{abs,probe}} = 0$; $\Delta\phi_p = g\,O_{\mathrm{sig}}$ |
| **`MPE-05`** | Local Entropy Siphoning vs. Closed-Loop Second Law | [del Rio et al. (2011)](#delrio2011) | $p_* \approx 0.747614 \implies F_* \approx 0.810710$; $Q_{\mathrm{local}}(1) = -k_B T \ln 2$; $Q_{\mathrm{closed}} \ge +k_B T \ln 2$ |
| **`MPE-06`** | GJW Double-Trace Keying across `M1` / `M2` / `M3` & Throat Isolation | [Gao, Jafferis, & Wall (2017)](#gjw2017) | Unkeyed `M3` $= 0$; `M1+M3` $= 1$; `M2+M3` $= 1$; un-normalized `M1+M2+M3` $= 4/5$; `triModalWormholeThroatLoad 1000 1000 4 = 4` |
| **`MPE-07`** | GJW Keying $\leftrightarrow$ Conditional Landauer Causal Duality | [GJW (2017)](#gjw2017); [del Rio et al. (2011)](#delrio2011) | Unkeyed / blind ($F=0$): contrast $0$, $Q_{\mathrm{local}} = +k_B T \ln 2$; `M1`/`M2`-keyed ($F=1$): contrast $1$, $Q_{\mathrm{local}} = -k_B T \ln 2$, $Q_{\mathrm{closed}} \ge +k_B T \ln 2$ |
| **`MPE-08`** | Mermin & Svetlichny Genuine 3-Photon Nonlocality | [Mermin (1990)](#mermin1990); [Svetlichny (1987)](#svetlichny1987) | $\mathcal{M}_3^{\mathrm{LHV}} = 2 < 4 = \mathcal{M}_3^{\mathrm{GHZ}}$; $\mathcal{S}_3^{\mathrm{bisep}} = 4 < 4\sqrt{2} \approx 5.6569 = \mathcal{S}_3^{\mathrm{GHZ}}$ |
| **`MPE-09`** | Quantum Chaos Lyapunov Bound & GJW Probe Throughput Ceiling | [Maldacena, Shenker, & Stanford (2016)](#mss2016); [MSY (2017)](#msy2017) | $\lambda_L \le 2\pi / \beta$ (strictly decreasing in $\beta$); single-pulse GJW bits $N_{\mathrm{bits}} \ll S_{\mathrm{BH}}$ |
| **`MPE-10`** | Room-Temp Landauer Limit & Parasitic Readout Cooling Cutoff | [Landauer (1961)](#landauer1961); [Bérut et al. (2012)](#berut2012) | $k_B T \ln 2\big\|_{300\text{ K}} = 2.87093 \times 10^{-21}\text{ J}$; net local cooling iff $Q_{\mathrm{parasitic}} < k_B T \ln 2 \cdot (2F - 1)$ |

---

## 3. Why Non-Destructive Dispersive Readout and Closed-Loop Accounting Are Essential

1. **Zero-Absorption Parity Conditioning (`Signals.NonDestructive`):**
   If measuring the multi-photon entanglement parity absorbed the signal photons, the causal side-channel to observer memory $O$ would collapse before erasure. `DispersiveReadout` and `PhaseFingerprint` formalize the idealized classical/dispersive energy invariant ($E_{\mathrm{abs,sig}} = E_{\mathrm{abs,probe}} = 0$, signal state preserved, $\Delta\phi_p = g\,O_{\mathrm{sig}}$), while keeping real physical backaction and photon-loss limits explicitly separated in `Signals.Pending.QuantumNonDemolitionParity` and `MultipartiteEntropySiphoningPendingBoundary`.
2. **Closed-Loop Second-Law Conservation ("Entropy Siphoning" = Causal Heat Pump):**
   For a single qubit $A$ entangled with observer memory $O$ at fidelity $F > F_* \approx 0.810710$ (the exact isotropic 2-qubit Werner threshold where $S(A \mid O) = 0$, verified to `< 1e-35` in 45-digit `mpmath`), conditional erasure withdraws heat locally from qubit $A$'s bath:

$$
Q_{\mathrm{local}}(F) = k_B T \ln 2 \cdot (1 - 2F) < 0 \qquad (1/2 < F \le 1),
$$

   yielding $-0.7464\text{ }\mu\text{W}$ at $300\text{ K}$ for $260$ qubits cycled at $1\text{ THz}$ optical clock (`local_cooling_power_uw_1thz_260q`). However, to run cyclically, the entangled observer memory $O$ must be reset at a remote heat sink, costing at least $Q_{\mathrm{reset}} \ge 2 F k_B T \ln 2$:

$$
Q_{\mathrm{closed}} = Q_{\mathrm{local}}(F) + Q_{\mathrm{reset}} \ge k_B T \ln 2 \cdot (1 - 2F) + 2 F k_B T \ln 2 = +k_B T \ln 2 > 0.
$$

   Thus multi-photon entanglement + dispersive readout acts as a **reversible entropy siphon / quantum heat pump** shifting heat away from cold/sensitive qubits $A$ to a remote bath $O$ while strictly obeying the Second Law globally.

### 3.1 Multi-Vortex Synthesis Across Sato KP-II / AKNS, `G-SHP`, & Elimination of Latent Bohmian Nodal Singularities

Multi-photon vortices (`MPE-02`) share an exact geometric and analytic backbone with five other multi-vortex and nodal-regularization results across our companion papers:

| Multi-Vortex / Nodal Regime | Companion Paper(s) | Verified Lean 4 / Rust Engine | Key Resolution & `G-SHP` Connection |
|---|---|---|---|
| **Sato KP-II / KdV $N$-Soliton & Multi-Vortex Webs ($\mathrm{Gr}_{>0}(2,5)$, $\mathrm{Gr}_{>0}(3,6)$)** | [Sato KP-II / AKNS Paper](grassmannian-sato-hilbert-space-kp-pde-solver-akns-qfim-paper.md), [`G-SHP-OSID` Paper](grassmannian-multi-channel-schubert-qfim-rank-lift-g-shp-osid-simulators-paper.md) | `PlabicGrKNSolver`, `solitonTauKN_pos_of_totallyNonneg`, `brightSoliton_nls_pde`, `darkSoliton_gpe_pde` | Totally nonnegative Plabic weights guarantee $\tau(x,y,t) > 0$ globally (zero density blowup); `G-SHP` evaluates $N=4, 5$ KdV and 20-term $\mathrm{Gr}_{>0}(3,6)$ webs directly in $O(\binom{n}{k})$ (`KP-II residual < 5e-15`; AKNS NLS `2.48e-16`, dark GPE `2.29e-16`). |
| **Elimination of Latent Bohmian Nodal Singularities ($1/\rho_0^2 \to +\infty$) at Vortex Cores & Wormhole Waists** | [QG Sufficiency Paper](grassmannian-quantum-gravity-sufficiency-turner-models-paper.md) (Sec. 4.5), [Hawking Paper](grassmannian-hawking-radiation-decoding-paper.md), [DDF vs. ER=EPR Paper](grassmannian-ddf-fracture-communication-vs-er-epr-wormholes-paper.md) (Sec. 3.3.5) | `kahlerRegularizedBohmCushion`, `dualSchubertQfimWormholeCushion`, `qg_eng5_bohmian_nodal_singularity_free_core_audit` | Replaces singular scalar $\rho_0^2$ with the $\mathcal{Q}_4 = \mathrm{Gr}_{\mathbb{C}}(2,4)$ Kähler norm $(1 + \|W\|_{\mathrm{HS}}^2 + (\det W)^2)^2 \ge 1$, eliminating $1/\rho_0^2$ blowup at dark fringes, vortex cores, and wormhole waists while keeping 6-channel QFIM cushion strictly positive (`5.0 > 0`) at symmetric centers ($\partial_r\rho = 0$). |
| **3-Photon Rydberg Vortex Lines + Central Vortex Ring ($\mathrm{Gr}_{\mathbb{C}}(3,6)$)** | [Quantum Trajectories Paper](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md) | `Signals.QuantumTrajectories`, `RydbergBlockadePhase` (`tequila_simulator.rs`) | Reproduces $\phi_{\mathrm{sat}}^{(3)} = -2\pi$, $E_3 = 3 E_2$, $g_{c,\min}^{(3)} = -2.5 < 0$, and multi-mode vortex-core floor $g^{(2)} = 6/25 = 0.24 > 0$. |
| **2D Nonlinear Multi-Mode Vortex Pairs & Nonlocal Tubular OAM Soliton Stability** | [Navier–Stokes Paper](grassmannian-dual-schubert-qfim-navier-stokes-compressible-incompressible-paper.md), [Maxwell Twistors Paper](grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md) | `IncompressibleDualSchubertSolver2D`, `clebsch_berry_vorticity_nonzero`, `nonlocalStabilizedAzimuthalMiGain` | Clebsch spinor Berry curvature yields continuous multi-mode vortex pairs; nonlocal stabilization cures local-Kerr azimuthal modulational instability of tubular OAM vortices (`-798/101 < 0`). |
| **Supersolid Vortices in Rhombohedral & Moiré Graphene ($\mathrm{Gr}_{\mathbb{C}}(2,6)$, $\mathrm{Gr}_{\mathbb{C}}(2,10)$)** | [Rhombohedral Graphene Paper](grassmannian-rhombohedral-graphene-superconductivity-qc-paper.md) | `Signals.DFT` Sec. 18 (`G-MGS`) | Couples supersolid vortex lattices with $C = \pm 5$ QAHE, Jain FQAH, and $\mathbb{Z}_6$ parafermion topological QC. |

### 3.2 GJW Double-Trace Keying (`M1` / `M2` / `M3`) and Its Thermodynamic Duality with Conditional Landauer Entropy Siphoning

In [grassmannian-ddf-fracture-communication-vs-er-epr-wormholes-paper.md](grassmannian-ddf-fracture-communication-vs-er-epr-wormholes-paper.md) (`Signals.DFT` Section 25.2), Gao–Jafferis–Wall (`GJW`) double-trace keying ($e^{i g_{\mathrm{GJW}} \mathcal{O}_L \mathcal{O}_R}$) connects three physical channels: **`M1`** (exterior photons around the wormhole), **`M2`** (photons/phonons guided through a DDF fracture corridor around the wormhole), and **`M3`** (Semi-Dirac fermions / soft photons traversing the $\mathrm{ER}=\mathrm{EPR}$ throat). As proved in `Signals.MultipartiteEntanglement.gjw_keying_trimodal_m1_m2_m3_and_entropy_siphoning_identities` (`MPE-06`, `MPE-07`):

1. **Structural Identity Between Unkeyed `M3` and Blind Landauer Erasure:** Without a classical causal key ($g_{\mathrm{GJW}} = 0$, $x_{\mathrm{around}} = x_{\mathrm{frac}} = 0$), `M3` has **identically zero standalone signaling contrast** (`0`), just as blind erasure without observer-memory conditioning ($F = 0$) dumps $+k_B T \ln 2$ with zero local cooling.
2. **`M1`/`M2` Causal Keys Unlock Both Quantum Transfer & Local Entropy Siphoning Without Throat Overload:** Delivering the non-destructive dispersive parity syndrome ($\Delta\phi_p = g\,O_{\mathrm{sig}}$, `MPE-04`) over `M1` (`M1 + M3`) or `M2` (`M2 + M3`) unlocks exact unit Cayley-saturated contrast (`1`) while keeping high classical key power completely outside the fragile wormhole throat (`triModalWormholeThroatLoad 1000 1000 4 = 4`, `wormholeNetNullDefocusingFlux ≤ 0`). Thermodynamically, that same exterior `M1`/`M2` classical side-channel carries the observer conditioning needed for $Q_{\mathrm{local}}(1) = -k_B T \ln 2 < 0$ at target $A$, while exporting the mandatory Second-Law reset heat $Q_{\mathrm{reset}} \ge 2 k_B T \ln 2$ to the remote observer bath $O$ ($Q_{\mathrm{closed}} \ge +k_B T \ln 2$).
3. **Dual-Diversity `M1 + M2 + M3` Overdrive & AGC:** Naively summing two simultaneously healthy unit keys (`x_around = 1, x_frac = 1`) overshoots the Cayley peak to contrast `4 / 5`, which is why AGC-normalized `M1 + M2 + M3` (`triModalAgcDualKeyedErEprRxProbability`) is required to hold exact unit contrast while reducing single-channel outage probability to $p_1 p_2 < \min(p_1, p_2)$.

---

## 4. Epistemic Boundary (`MultipartiteEntropySiphoningPendingBoundary`)

All hardware and physical QND claims remain isolated in `Signals.Pending.MultipartiteEntropySiphoningPendingBoundary` (with falsifiability theorem `not_allGatesClosed_of_any_refuted`), requiring five open experimental gates:
1. `multiphotonFidelityAndBlockadeMeasured`: calibrated 3-photon GHZ/W fidelity ($F > F_*$) & Rydberg blockade yield.
2. `dispersiveQndBackactionAndLossMeasured`: measured dispersive readout backaction and photon-loss budget.
3. `bolometricThermometryAndZeroControlMeasured`: bolometric/Kapitza thermometry subtracting unentangled $F = 0$ controls.
4. `closedLoopObserverResetAccounted`: full closed-loop observer-memory reset heat budget ($Q_{\mathrm{closed}} \ge k_B T \ln 2$).
5. `multipartiteNoSignalingControlVerified`: multi-boundary no-signaling and noise control verification.

---

## 5. Reproducible Verification Commands

```bash
cd src/signals && lake build Signals.MultipartiteEntanglement Signals.Pending
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml multipartite_entanglement
cargo check --manifest-path src/signals/numerical_adapter/Cargo.toml --lib --features python
pytest -q tests/test_multipartite_entanglement.py
```

---

### Scholarly References

- <a id="ckw2000"></a> Coffman, V., Kundu, J., & Wootters, W. K. (2000). Distributed entanglement. *Physical Review A*, 61(5), 052306. DOI: `10.1103/PhysRevA.61.052306`.
- <a id="mermin1990"></a> Mermin, N. D. (1990). Extreme quantum entanglement in a superposition of macroscopically distinct states. *Physical Review Letters*, 65(15), 1838–1840. DOI: `10.1103/PhysRevLett.65.1838`.
- <a id="svetlichny1987"></a> Svetlichny, G. (1987). Distinguishing three-body from two-body nonseparability by a Bell-type inequality. *Physical Review D*, 35(10), 3066–3069. DOI: `10.1103/PhysRevD.35.3066`.
- <a id="drori2023"></a> Drori, L., Das, B. C., Zohar, T. D., Winer, G., Poem, E., Poddubny, A., & Firstenberg, O. (2023). Quantum vortices of strongly interacting photons. *Science*, 381(6654), 193–198. DOI: `10.1126/science.adh5315`.
- <a id="gjw2017"></a> Gao, P., Jafferis, D. L., & Wall, A. C. (2017). Traversable wormholes via a double trace deformation. *Journal of High Energy Physics*, 2017(12), 151. DOI: `10.1007/JHEP12(2017)151`.
- <a id="msy2017"></a> Maldacena, J., Stanford, D., & Yang, Z. (2017). Diving into traversable wormholes. *Fortschritte der Physik*, 65(5), 1700034. DOI: `10.1002/prop.201700034`.
- <a id="mss2016"></a> Maldacena, J., Shenker, S. H., & Stanford, D. (2016). A bound on chaos. *Journal of High Energy Physics*, 2016(8), 106. DOI: `10.1007/JHEP08(2016)106`.
- <a id="landauer1961"></a> Landauer, R. (1961). Irreversibility and heat generation in the computing process. *IBM Journal of Research and Development*, 5(3), 183–191. DOI: `10.1147/rd.53.0183`.
- <a id="delrio2011"></a> del Rio, L., Åberg, J., Renner, R., Dahlsten, O., & Vedral, V. (2011). The thermodynamic meaning of negative entropy. *Nature*, 474(7349), 61–63. DOI: `10.1038/nature10123`.
- <a id="berut2012"></a> Bérut, A., Arakelyan, A., Petrosyan, A., Ciliberto, S., Dillenschneider, R., & Lutz, E. (2012). Experimental verification of Landauer's principle linking information and thermodynamics. *Nature*, 483(7388), 187–189. DOI: `10.1038/nature10872`.
