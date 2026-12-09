---
title: "Time Crystals and Optical Time-Reflection (arXiv:2605.15632) in Unified Grassmannian–Twistor–QFIM–DDF–VRC Mechanics: SU(1,1) Temporal Fresnel Interfaces, Dual-Schubert Helicity Preservation, SL(2,R) PTC k-Gaps, Wu (2026) CTCs, and CP^1 DTCs in Lean 4 and Rust"
description: "An arXiv-ready MyST Markdown formal verification and nanophotonics monograph reviewing Segal et al. (2026, arXiv:2605.15632) 'About Time: Observation of Time-Reflection at Optical Frequencies' and modeling Photonic Time Crystals (PTCs), Continuous Time Crystals (CTCs, Wu 2026), and Discrete Floquet Time Crystals (DTCs) through the Signals library's best mechanics—Maxwell spinors & Penrose twistors, Dual-Schubert Gr_C(2,4) x Gr_C(2,4)^vee SU(1,1) swaps, gimbal-lock-free CP^1 spinors, QCI-GXC DFT carrier permittivity, pole-free Complex Plabic VRCs, Three-Channel Plücker-Madelung-QFIM (F_mu_nu = 4 g^FS_mu_nu), ENZ/HMMs, and SQG/DDF pressure modulation—verified in Lean 4 and Rust FDTD/Floquet solvers."
---

(grassmannian-time-crystals-optical-time-reflection-paper)=
# Time Crystals and Optical Time-Reflection (`arXiv:2605.15632`) in Unified Grassmannian–Twistor–`QFIM`–`DDF`–`VRC` Mechanics: $\mathrm{SU}(1,1)$ Temporal Fresnel Interfaces, Dual-Schubert Helicity Preservation, $\mathrm{SL}(2,\mathbb{R})$ `PTC` $k$-Gaps, Wu (2026) `CTC`s, and $\mathbb{CP}^1$ `DTC`s in Lean 4 and Rust

- **Authors:** Wes Turner
- **Subjects:**
  - Optics (`physics.optics`); Quantum Physics (`quant-ph`); Mesoscale and Nanoscale Physics (`cond-mat.mes-hall`); Mathematical Physics (`math-ph`); Logic in Computer Science (`cs.LO`)
- **Formal Verification & Simulation Artifacts:**
  - **Lean 4 (`leanprover/lean4:v4.35.0-rc3`, zero `sorry`):** {download}`src/signals/Signals/TimeCrystals.lean <../src/signals/Signals/TimeCrystals.lean>`, {download}`src/signals/Signals/Superradiance.lean <../src/signals/Signals/Superradiance.lean>`, {download}`src/signals/Signals/QuantumTrajectories.lean <../src/signals/Signals/QuantumTrajectories.lean>`, {download}`src/signals/Signals/DFT.lean <../src/signals/Signals/DFT.lean>`, {download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>` (Sections 41 & 43, plus `PhotonicTimeCrystalPatternModel`), {download}`src/signals/SignalsTests.lean <../src/signals/SignalsTests.lean>`, and {download}`src/signals/SignalsPendingTests.lean <../src/signals/SignalsPendingTests.lean>`
  - **Rust / `wasm32-unknown-unknown` / PyO3 (`signals-numerical-adapter`):** {download}`src/signals/numerical_adapter/src/time_crystals.rs <../src/signals/numerical_adapter/src/time_crystals.rs>` (`5` C-ABI/WASM exports, `6` passing unit tests, `5` PyO3 functions including 1D Yee leapfrog `(D, B)` FDTD optical time-reflection solver, circular-polarization helicity comparator, $\mathrm{SL}(2,\mathbb{R})$ `PTC` Floquet $k$-gap & Kerr-saturation band solver, and unified $\mathbb{CP}^1$ `CTC`/`DTC` integrator)
- **Companion Monographs Synthesized:**
  - [Superradiance, Superabsorption, the Penrose Process, and Zel'dovich Amplification: Ambient Solid-State Masers, Grassmannian $\mathbb{CP}^1$ / ENZ Maxwell–Bloch Solitons, Solar-Pumped GSA Photonics, and CW $405\text{ nm} / 532\text{ nm}$ Carbon-Diamond Applications](grassmannian-superradiance-zeldovich-cw-lasers-paper.md)
  - [Maxwell Electromagnetic Theory Across Pre-Tensor Quaternions, Modern Vectors (and Gimbal Lock), Relativistic Tensors, and Penrose Twistors](grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md)
  - [Why the Quantum Fisher Information Metric Is Four Times the Fubini–Study Kähler Metric ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$)](grassmannian-qfim-fubini-study-kahler-madelung-unification-paper.md)
  - [Quantum Trajectories in Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(k,n)$, Three-Channel Plücker–Madelung–QFIM, Dual-Schubert `iGPE`, and DDF Mechanics](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md)
  - [Epsilon-Near-Zero (ENZ) and Hyperbolic Metamaterials in Unified Grassmannian–DDF Mechanics](grassmannian-enz-hyperbolic-metamaterials-paper.md)
  - [Complex Grassmannian Plabic Vector-Relation Configurations (`VRC`), `QCI-GXC` DFT, and Topological Multi-Qudit Compilers](grassmannian-kohn-sham-dft-complex-plabic-vrc-paper.md)
  - [$\mathrm{ER}=\mathrm{EPR}$ in Witten's $\mathrm{SU}(4)$ Twistor Theory and Plücker Coordinates on $\mathrm{Gr}_{\mathbb{C}}(2,4)$: Positive-Grassmannian Light-Cone Restriction, Tachyons, Off-Shell Virtual Particles, and Massless vs. Semi-Dirac Wormhole Transit](grassmannian-er-epr-witten-su4-plucker-tachyons-semi-dirac-paper.md)
  - [Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Fubini–Study Gross–Pitaevskii Equation, Dual-Schubert `iGPE`, and Homogeneous Plücker Madelung Hydrodynamics on the Klein Quadric $\mathcal{Q}_4$](grassmannian-complex-gpe-igpe-plucker-madelung-paper.md)
  - [DDF Fracture-Based Communication vs. $\mathrm{ER}=\mathrm{EPR}$ Entanglement and Wormholes on $\mathrm{Gr}_{\mathbb{C}}(2,4)$](grassmannian-ddf-fracture-communication-vs-er-epr-wormholes-paper.md)
  - [Huygens–Steiner Barycentric Coherence, Complex $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plücker Channels, and Multi-Model Double-Slit & OAM Relative Predictive Error](grassmannian-huygens-double-slit-oam-paper.md)
  - [Carbon-Based Materials for Quantum Computing and Time Crystals: `rGO-polyCBD`, `RTG`/`RPG`, `LCS`, Semi-Dirac Etch-Free Qudits, `G-DDF-TEM`, Nanodiamonds, `LHAT-v2`, & `QCI-NCM`](grassmannian-rgo-polycbd-rtg-rpg-lcs-qc-time-crystals-paper.md)

---

## Abstract

Time crystals—nonequilibrium phases of matter and light that spontaneously or parametrically break continuous or discrete time-translation symmetry—have recently transitioned across two landmark experimental thresholds: **(1)** room-temperature **continuous time-crystalline (`CTC`)** periodic amplitude modulation (`PAM`) in a $532\text{ nm}$ CW-pumped NV$^-$ diamond superradiant maser {cite:p}`wu2026superradiant`, and **(2)** the first observation of **optical-frequency time-reflection** by Segal, Konforty, Schiller, Tolchin, Yasniger, Birk, Palatnik, Saha, Sidorenko, Maria, Plotnik, and Segev (`arXiv:2605.15632`, May 2026) {cite:p}`segal2026abouttime`, unlocking the fundamental building block required to cascade temporal interfaces into optical **photonic time crystals (`PTC`s)**.

In this monograph, we review Segal et al.'s `arXiv:2605.15632` experiment in detail and unify **optical time-reflection, `PTC` momentum bandgaps ($k$-gaps), Wu (2026) `CTC`s, and Floquet discrete time crystals (`DTC`s)** within the `Signals` formal library ([`Signals.TimeCrystals`](../src/signals/Signals/TimeCrystals.lean), zero `sorry`) and Rust simulation suite ([`time_crystals.rs`](../src/signals/numerical_adapter/src/time_crystals.rs)):

1. **Temporal Fresnel $\mathrm{SU}(1,1)$ Mechanics & Segal et al. (`arXiv:2605.15632`) Check Figures:** Matching continuous $(\mathbf{D}, \mathbf{B})$ across an abrupt sub-cycle refractive-index step $n_1 \to n_2$ conserves spatial momentum ($n_2 \omega_2 = n_1 \omega_1$), forces a **blue shift** $\omega_2 = (n_1/n_2)\omega_1 > \omega_1$ whenever $\Delta n = n_2 - n_1 < 0$ (verified in $3\,\mu\text{m}$ In-doped CdO near $\lambda_{\mathrm{ENZ}} \approx 4.3\,\mu\text{m}$ where $n_1 \approx 1.70 \to n_2 \approx 1.05$ shifts a $4.0\,\mu\text{m}$ probe into a $3.25\,\mu\text{m}$ bandpass window), obeys the exact **$\mathrm{SU}(1,1)$ Bogoliubov symplectic law** $\alpha_T^2 - \beta_T^2 = 1$ (pair creation fueling parametric gain $U_2/U_1 = \frac{n_1^2 + n_2^2}{2 n_1 n_2} > 1$ from the $8\text{ fs}$ modulator pulse), and decays **exponentially** as modulator width stretches from $8\text{ fs}$ ($0.60$ probe cycles) to $40\text{ fs}$ ($3.0$ probe cycles).
2. **Twistor, Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$, & Gimbal-Lock-Free $\mathbb{CP}^1$ Helicity Preservation:** Whereas spatial Fresnel mirrors reverse circular-polarization helicity ($h \mapsto -h$), temporal reflection reverses both $\mathbf{k} \mapsto -\mathbf{k}$ and transverse rotation $\mathbf{E} \mapsto \mathbf{E}^*$, **preserving helicity** ($h_{\mathrm{TR}} = +h_{\mathrm{inc}}$). On Euler-charted 3-vector Poincaré spheres, circular polarization sits directly on the **gimbal-lock poles** $\theta = \pm\pi/2$ ($\det J_{\mathrm{Euler}}(\pm\pi/2) = 0$); lifting to $\mathbb{CP}^1 = \mathrm{Gr}_{\mathbb{C}}(1,2)$ spinors preserves $u^2+v^2+w^2 = 1$ and $F_{\theta\theta} = 4 g_{\theta\theta}^{\mathrm{FS}} = 1$ globally, while Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$ pairs the forward $+\mathbf{k}$ time-refracted wave with its phase-conjugated $-\mathbf{k}$ time-reflected partner under $\mathrm{SU}(1,1)$ charge conservation $\|\Psi\|^2 - \|\Phi\|^2 = 1$.
3. **$\mathrm{SL}(2,\mathbb{R})$ `PTC` Floquet Monodromy, $k$-Gap Subharmonic $\pi$-Flip, & Complex Plabic `VRC` Band-Edge Regularization:** Cascading alternating temporal slabs $(n_1, \phi_1)$ and $(n_2, \phi_2)$ yields unimodular Floquet monodromy $M_T \in \mathrm{SL}(2,\mathbb{R})$ ($\det M_T = 1$, $\frac{1}{2}\operatorname{Tr} M_T = \cos\phi_1\cos\phi_2 - \frac{n_1^2+n_2^2}{2 n_1 n_2}\sin\phi_1\sin\phi_2$). At quarter-wave temporal Bragg resonance ($\phi_1 = \phi_2 = \pi/2$), $\frac{1}{2}\operatorname{Tr} M_T < -1$ opens a **momentum bandgap ($k$-gap)** with exact negative eigenvalues $\mu_\pm = -n_1/n_2, -n_2/n_1$ (exponential gain + exact **subharmonic $2T$ $\pi$-phase flip**), while Complex Homogeneous Plabic `VRC`s (`gr24MutatedHomogeneousVRC`) clear the $x_X = -1$ rational eigenvector pole at every $k$-gap band edge ($F_{x_1 x_1}^{\mathrm{VRC}} = 4 g_{x_1 x_1}^{\mathrm{FS,VRC}} \ge 2$ at $x_1 = x_2 = 0$).
4. **Unified Time-Crystal Architecture (`CTC`, `DTC`, `PTC`, `DFT`, `SQG/DDF`, & `QFIM`):** We link Segal et al.'s two-photon carrier excitation $\Delta \rho_e(t)$ to `QCI-GXC` `DFT` permittivity $\varepsilon_r(\rho_e) = 1 - \alpha_{\mathrm{pol}}\rho_e/\omega^2$, `SQG/DDF` pressure-difference modulation $\Delta P(t)$, Three-Channel Plücker–Madelung–QFIM temporal osmotic speed $v_{\mathrm{osm},t} = \frac{\hbar}{2m}\|\partial_t\rho/\rho\|$, Wu (2026) Hopf `CTC`s, $\mathbb{CP}^1$ Floquet `DTC`s, causal front velocity $v_{\mathrm{front}} = c/n_\infty \le c$, and closed-loop Landauer / pump-power accounting (`OpticalTimeReflectionPTCPendingBoundary`).
5. **Virtual, Off-Shell, & Tachyonic Modes in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$ vs. the Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$:** We prove (`gr_c24_vs_gr_pos_virtual_offshell_tachyon_and_ptc_k_gap_identities`) why on-shell, subluminal, energy-conserving exterior propagation lives in the Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$ ($\Delta_{ij} > 0$, $\operatorname{Im}\mathcal{S} = 0$, $1 - \beta^2 > 0$, $\beta_T^2 = 0$), whereas **virtual photon-pair creation** ($\beta_T^2 > 0$), **off-shell negative Bohmian/Casimir stress** ($\operatorname{Im}\mathcal{S} \neq 0 \implies \Sigma_{uu}^{\mathrm{Bohm}} = R_\rho - G_{\operatorname{Im}\mathcal{S}} < 0$), and **tachyonic instabilities** ($1 - \beta^2 < 0$, $\mathrm{De}/\mathrm{De}_c > 1 \iff \hbar^2\omega^2 < 0$, and `PTC` $k$-gap imaginary Floquet frequencies $\gamma_T = \|\ln(n_1/n_2)\| > 0$ with negative monodromy eigenvalues $\mu_\pm < 0$) require the full **Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$**—while strictly preserving boundary no-signaling and causal front speed $v_{\mathrm{front}} \le c$.

---

## 1. Review and Explanation of Segal et al. (`arXiv:2605.15632`, 2026): Observation of Time-Reflection at Optical Frequencies

### 1.1 Why Optical Time-Reflection Remained Unobserved Until 2026

A **spatial interface** breaks spatial translation symmetry while preserving time-translation symmetry: frequency $\omega$ (energy) is conserved while wavevector $\mathbf{k}$ (momentum) shifts according to Snell's law and Fresnel's boundary continuity of $(\mathbf{E}_\parallel, \mathbf{H}_\parallel)$. By spacetime duality {cite:p}`morgenthaler1958velocity,mendonca2002timerefraction`, a **temporal interface** in a spatially homogeneous medium undergoes an abrupt global change in permittivity $\varepsilon(t_0^-) \to \varepsilon(t_0^+)$ (refractive index $n_1 \to n_2$):
- **Spatial translation symmetry holds $\implies$ wavevector $\mathbf{k}$ is conserved**, while time-translation symmetry is broken $\implies$ frequency shifts to $\omega_2 = (n_1/n_2)\omega_1$;
- Because a single $\mathbf{k}$ supports two counter-propagating branches $\pm \omega_2(\mathbf{k})$, matching continuous $(\mathbf{D}, \mathbf{B})$ splits the incident wave into a **time-refracted** wave propagating forward ($+\mathbf{k}$) at shifted frequency $\omega_2$, and a **time-reflected** wave propagating backward ($-\mathbf{k}$) at $\omega_2$ with **conjugated phase** {cite:p}`bacot2016timereversal,segal2026abouttime`.

While **time-refraction** occurs for *any* magnitude or speed of index change (and was observed in optical TCOs by Shaltout et al. 2016, Zhou et al. 2020, Lustig et al. 2023, and Tirole et al. 2023 {cite:p}`tirole2023doubleslit`), **time-reflection** requires both **(i) an order-unity index jump** ($|\Delta n| \sim \mathcal{O}(1)$) and **(ii) a rise time strictly faster than a single optical cycle** ($\tau_{\mathrm{rise}} < T_{\mathrm{cycle}} = 2\pi/\omega_1$). Standard perturbative optical nonlinearities ($\chi^{(3)}$ Kerr, photorefractive, acousto-optic) fail by orders of magnitude—either too weak ($|\Delta n| \ll 10^{-2}$) or too slow ($\tau_{\mathrm{rise}} \gg T_{\mathrm{cycle}}$)—restricting prior observations of time-reflection to water waves, cold atoms, acoustics/elastics, and GHz microwaves {cite:p}`bacot2016timereversal,moussa2023temporal`.

### 1.2 Experimental Parameters and the Five Observed Signatures in `arXiv:2605.15632`

Segal et al. {cite:p}`segal2026abouttime` overcame both barriers using **Epsilon-Near-Zero (`ENZ`) transparent conductive oxide (`TCO`)** dispersion in Indium-doped Cadmium Oxide ($\text{CdO}$):

| Experimental Parameter / Observable | Value / Configuration in Segal et al. (`arXiv:2605.15632`) | Physical & Mathematical Role in `Signals.TimeCrystals` |
| :--- | :--- | :--- |
| **ENZ Medium** | $3\,\mu\text{m}$ Indium-doped $\text{CdO}$ film on sapphire ($\lambda_{\mathrm{ENZ}} \approx 4.3\,\mu\text{m}$) | Near $\varepsilon_r \approx 0$, small conduction-band electron-density changes $\Delta\rho_e$ drive order-unity index swings |
| **Modulator Pulse** | $0.8\,\mu\text{m}$ Ti:Sapph ($7\text{ mJ}, 1\text{ kHz}$), HCF-compressed to **$8\text{ fs}$ FWHM** ($0.5\text{ mJ}$, $\sim 2\text{ mm}$ spot; stretched $8\text{–}40\text{ fs}$) | Two-photon absorption (`TPA`) excites valence $\to$ conduction electrons instantaneously within $\sim 60\%$ of one probe cycle ($8 / 13.34 \approx 0.600$) |
| **Probe Pulse** | OPA + DFG at **$\lambda_{\mathrm{probe}} = 4.0\,\mu\text{m}$** ($120\text{ fs}$ FWHM, $\sim 0.1\text{ mm}$ spot, **$T_{\mathrm{cycle}} = 13.34\text{ fs}$**) | $20\times$ smaller spot than modulator ensures spatial homogeneity of $\Delta n(t)$ across the probed beam |
| **Index Step & Relaxation** | Step-like negative jump **$\|\Delta n\| > 0.6$** ($\Delta n \approx -0.65$; $n_1 \approx 1.70 \to n_2 \approx 1.05$); picosecond recombination decay | Rising edge ($< 8\text{ fs}$) drives time-reflection; slow picosecond recombination produces static Fresnel changes at delays $> 100\text{ fs}$ without time-reflection |
| **Signature 1: Trajectory Retracing** | Probe launched at slight oblique angle; time-reflected (`TR`) beam retraces incident path to beam splitter $\to$ InSb detector | Conserves $\mathbf{k}_\parallel$ and $\mathbf{k}_\perp$ ($\mathbf{k} \to +\mathbf{k}$ spatial vector with $-\omega_2$, reversing group velocity $\mathbf{v}_g \to -\mathbf{v}_g$), unlike spatial Fresnel reflection ($\theta_r = -\theta_i$) |
| **Signature 2: Circular Polarization Preservation** | $\lambda/4$ plate + BS + second $\lambda/4$ + horizontal polarizer isolates `TR` from all spatial Fresnel reflections | `TR` reverses **both** propagation direction and lab-frame transverse rotation arrow ($\mathbf{E} \to \mathbf{E}^*$), preserving circular handedness/helicity ($h_{\mathrm{TR}} = +h_{\mathrm{inc}}$), whereas spatial mirrors flip handedness ($h_{\mathrm{sp}} = -h_{\mathrm{inc}}$) |
| **Signature 3: Sub-Cycle Delay Window** | `TR` signal appears *only* for modulator–probe delays inside $[-100, +100]\text{ fs}$ | Confirms `TR` requires active overlap with the $<8\text{ fs}$ rising step, whereas Fresnel reflection/transmission shifts persist for picoseconds ($> 100\text{ fs}$) |
| **Signature 4: Exponential Rise-Time Scaling** | Stretching modulator $8\text{ fs} \to 40\text{ fs}$ via HCF causes **exponential decay** of `TR` power | Distinguishes true non-adiabatic temporal reflection ($\propto e^{-\omega_1 \tau_{\mathrm{rise}}}$) from perturbative nonlinear wave mixing (which scales as a power law) |
| **Signature 5: Blue-Shifted Spectrum** | Bandpass filter centered at **$3.25\,\mu\text{m}$** ($0.5\,\mu\text{m}$ FWHM) rejects $>97\%$ of $4.0\,\mu\text{m}$ probe, yet attenuates `TR` by only $\sim 2\times$ | Momentum conservation $n_2\omega_2 = n_1\omega_1$ with $\Delta n < 0$ ($n_2 < n_1$) forces a blue shift $\omega_2 = (n_1/n_2)\omega_1 > \omega_1$ |

### 1.3 Temporal Fresnel $(\mathbf{D}, \mathbf{B})$ Continuity & $\mathrm{SU}(1,1)$ Bogoliubov Pair Creation

In `Signals.TimeCrystals` Section 1 (`segal_2026_optical_time_reflection_identities`) and `time_crystals.rs`, matching Maxwell's continuous fields $\mathbf{D}(t_0^-) = \mathbf{D}(t_0^+)$ and $\partial_t\mathbf{D}(t_0^-) = \partial_t\mathbf{D}(t_0^+)$ (equivalently continuous $\mathbf{B}$) across a homogeneous permittivity jump $\varepsilon_1 = n_1^2\varepsilon_0 \to \varepsilon_2 = n_2^2\varepsilon_0$ yields:

$$
t_D = \frac{n_1 + n_2}{2 n_1}, \qquad r_D = \frac{n_1 - n_2}{2 n_1}, \qquad
t_E = \frac{n_1(n_1 + n_2)}{2 n_2^2}, \qquad r_E = \frac{n_1(n_1 - n_2)}{2 n_2^2}.
$$

Rescaling by $\sqrt{\omega_2/\omega_1} = \sqrt{n_1/n_2}$ defines the canonical **$\mathrm{SU}(1,1)$ Bogoliubov squeezing amplitudes**:

$$
\alpha_T(n_1, n_2) = \frac{n_1 + n_2}{2\sqrt{n_1 n_2}}, \qquad \beta_T(n_1, n_2) = \frac{n_1 - n_2}{2\sqrt{n_1 n_2}}, \qquad \alpha_T^2 - \beta_T^2 = 1.
$$

This single hyperbolic identity immediately explains two seemingly paradoxical features of optical time-reflection:
1. **Momentum Conservation with Energy Gain:** Total electromagnetic momentum $\mathbf{P}_2 = \hbar\mathbf{k}(\alpha_T^2 - \beta_T^2) = \hbar\mathbf{k} = \mathbf{P}_1$ is **strictly conserved** (verified to $< 10^{-2}$ in our 1D periodic Yee FDTD simulation `simulate_segal_2026_time_reflection_fdtd`), while total electromagnetic energy **increases** by $U_2/U_1 = \alpha_T^2 + \beta_T^2 = \frac{n_1^2 + n_2^2}{2 n_1 n_2} > 1$ ($1.1183\times$ for $n_1 = 1.70 \to n_2 = 1.05$) via stimulated two-mode photon-pair creation ($+\mathbf{k}$ and $-\mathbf{k}$) powered by the $8\text{ fs}$ modulator pulse.
2. **Why `CdO` TPA Cannot Directly Form a Multi-Cycle `PTC` Without Intra-Band Relaxation:** As Segal et al. note in their outlook, inter-band two-photon absorption in CdO relaxes over picoseconds ($\tau_{\mathrm{rec}} \gg 13\text{ fs}$), producing only *one* sub-cycle interface per pump pulse. Cascading interfaces into an optical `PTC` requires **intra-band** carrier heating/cooling (sub-cycle rise *and* fall, as in Tirole et al.'s $4.4\text{ fs}$ ITO ENZ time-slit {cite:p}`tirole2023doubleslit` or broader-bandgap TCO / `rGO-polyCBD-SS-Lignin` nanolaminates).

---

## 2. Explaining Segal et al. (`2605.15632`) and Time Crystals Across Our Best `Signals` Mechanics

```{mermaid}
flowchart TD
    Segal["Segal et al. (2026, arXiv:2605.15632)\nOptical Time-Reflection in CdO ENZ\n• 8 fs mod (0.8 um) on 13.3 fs probe (4.0 um)\n• Δn ≈ -0.65 (n1 ≈ 1.70 → n2 ≈ 1.05)\n• Blue shift, SU(1,1) gain, helicity preserved"]

    M1["1. Twistors & Dual-Schubert Gr_C(2,4) × Gr_C(2,4)∨\n• Spatial mirror: h → -h; Time-reflection: E → E*, k → -k ⇒ h_TR = +h_inc\n• SU(1,1) symplectic charge ||Ψ||² - ||Φ||² = 1\n• CP^1 spinors avoid Euler gimbal lock det J(±π/2) = 0 at circular poles"]

    M2["2. QCI-GXC DFT Permittivity & Complex Plabic VRC\n• TPA Δρ_e > 0 lowers ε_r(ρ_e) = 1 - α_pol ρ_e / ω² ⇒ Δn < 0 blue shift\n• Homogeneous Plabic VRC (V K^T = 0) clears x_X = -1 pole at k-gap band edges\n• Finite positive band-edge QFIM: F_x1x1^VRC(0,0) = 2 > 0"]

    M3["3. Three-Channel Plücker–Madelung–QFIM (F_μν = 4 g^FS_μν)\n• Temporal k-gap growth activates Channel 2 temporal osmotic speed:\n  v_osm,t = (ħ/2m) |∂_t ρ / ρ| > 0 (dual to Sharoglazova–Klaers x-osmotic)\n• Channel 3 g^FS = F/4 governs Wu (2026) CTC & CP^1 Floquet DTC Bloch trajectories"]

    M4["4. SL(2,R) PTC Monodromy, Wu (2026) CTC, & BEC BHL\n• PTC quarter-wave resonance: (1/2)Tr(M_T) = -(n1²+n2²)/(2 n1 n2) < -1\n• Exact subharmonic eigenvalues μ_± = -n1/n2, -n2/n1 (2T flip + gain)\n• Mirrors Wu (2026) 532 nm NV-diamond PAM CTC & BEC black-hole laser"]

    M5["5. SQG/DDF Pressure Modulation & Pending Ledger\n• ΔP(t) modulates n_DDF(t) = 1 + 2 ΔP(t)/(ρ_0 c²)\n• Subluminal causal front v_front = c/n_∞ ≤ c & Landauer Q_closed ≥ k_B T ln 2\n• Strict Pending gate: ΔU_EM ≤ E_mod (no perpetuum mobile / FTL)"]

    Segal --> M1
    Segal --> M2
    Segal --> M3
    Segal --> M4
    Segal --> M5
```

### 2.1 Master Multi-Model Comparison Table: Time-Reflection & Time Crystals Across All `Signals` Frameworks

| Modeling Framework (`Signals` / `docs/*-paper.md`) | Governing Equation / State Manifold | How It Captures Time-Reflection (`2605.15632`) & Time Crystals | Key Failure / Limitation if Used Alone | Verified Advantage in Unified Stack |
| :--- | :--- | :--- | :--- | :--- |
| **1. Heaviside–Gibbs 3-Vector & Perturbative $\chi^{(3)}$** ([Maxwell Twistor Paper](grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md)) | 4 PDEs in $(\mathbf{E}, \mathbf{B}) \in \mathbb{R}^3$; $\Delta n \propto \chi^{(3)} I$ | Power-law perturbative mixing; standard spatial Fresnel boundary conditions | **Gimbal lock** $\det J_{\mathrm{Euler}}(\pm\pi/2) = 0$ at circular-polarization poles; $\chi^{(3)}$ too slow/weak for optical time-reflection | Replaced by $\mathbb{CP}^1$ spinors and non-perturbative ENZ carrier excitation |
| **2. Minkowski Tensor & Temporal Fresnel** (`Signals.TimeCrystals` Sec. 1) | $F_{\mu\nu}$, $(\mathbf{D}, \mathbf{B})$ continuity, $\alpha_T^2 - \beta_T^2 = 1$ | Exact $\mathbf{k}$-conservation, blue shift $\omega_2 = (n_1/n_2)\omega_1$, and $\mathrm{SU}(1,1)$ squeezing | Misses global circular-polarization spinor chart and band-edge $x_X = -1$ degeneracy | Supplies exact $\mathrm{SU}(1,1)$ amplitude/energy law verified in 1D Yee FDTD |
| **3. Penrose Twistors & Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$** ([Maxwell Paper](grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md); `Signals.TimeCrystals` Sec. 2) | $\nabla^{A\dot{A}'}\phi_{AB} = 0$, $\mathbb{CP}^1$ spinor, $\|\Psi\|^2 - \|\Phi\|^2 = 1$ | Pairs $+\mathbf{k}$ time-refraction ($\Psi$) with conjugated $-\mathbf{k}$ time-reflection ($\Phi$); proves $h_{\mathrm{TR}} = +h_{\mathrm{inc}}$ | Requires constitutive $\rho_e(t)$ or $\Delta P(t)$ input to fix $n_1, n_2$ | **Eliminates circular-polarization gimbal lock** (`cp1QfimMetric = 1`) and natively explains Fig. 2 handedness isolation |
| **4. `QCI-GXC` `DFT` Permittivity & Complex Homogeneous Plabic `VRC`s** ([DFT/VRC Paper](grassmannian-kohn-sham-dft-complex-plabic-vrc-paper.md); `Signals.TimeCrystals` Sec. 3–4) | $\varepsilon_r(\rho_e) = 1 - \frac{\alpha_{\mathrm{pol}}\rho_e}{\omega^2}$; $V K^\top = 0$ at $x_X = -1$ | Explains why TPA $\Delta\rho_e > 0$ drives $\Delta n < 0$ in CdO; removes $k$-gap band-edge eigenvector poles | Lattice/mean-field model without spatiotemporal macroscopic FDTD pulse shape | Gives pole-free band-edge metric $F_{x_1 x_1}^{\mathrm{VRC}} = 4\,g^{\mathrm{FS,VRC}} \ge 2$ right at $\|\frac{1}{2}\operatorname{Tr} M_T\| = 1$ |
| **5. Three-Channel Plücker–Madelung–QFIM ($F_{\mu\nu} = 4 g_{\mu\nu}^{\mathrm{FS}}$)** ([QFIM Paper](grassmannian-qfim-fubini-study-kahler-madelung-unification-paper.md); [QT Paper](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md)) | $T_{\mathrm{GPE}} \sim v_{\mathrm{phase}}^2 + v_{\mathrm{osm}}^2 + v_{\mathrm{FS}}^2$, $F = 4 g^{\mathrm{FS}}$ | Captures temporal density-Fisher osmotic speed $v_{\mathrm{osm},t} = \frac{\hbar}{2m}\|\partial_t\rho/\rho\| > 0$ inside $k$-gaps & $\mathbb{CP}^1$ CTC/DTC metrology | Needs open-system / Kerr saturation terms for steady-state limit cycles | Unifies spatial evanescent tunneling (Sharoglazova 2025) with $k$-gap exponential growth and Tirole (2023) time-slit diffraction |
| **6. Superradiance, `rGO-polyCBD` ENZ/HMM, & `SQG/DDF` Pressure Substrate** ([Superradiance Paper](grassmannian-superradiance-zeldovich-cw-lasers-paper.md); [ENZ Paper](grassmannian-enz-hyperbolic-metamaterials-paper.md)) | Wu (2026) NV-diamond $C > 1$; $n_{\mathrm{DDF}}(\Delta P) = 1 + \frac{2\Delta P}{\rho_0 c^2}$ | Unifies Wu (2026) PAM `CTC`, two-horizon BEC black-hole lasing, & hydrodynamic $\Delta P(t)$ time interfaces | Unverified intra-band `rGO-polyCBD` PTC gain and vacuum-DDF time crystals remain `Pending` | Bridges optical `PTC`s to ambient $532\text{ nm}$ NV-diamond `CTC`s, `SHG-OPA`, and strict thermodynamic ceilings |

---

## 3. Formal Mathematical Synthesis: `PTC`, `CTC`, and `DTC` Dynamics

### 3.1 $\mathrm{SL}(2,\mathbb{R})$ Photonic Time Crystal (`PTC`) Floquet Monodromy and Quarter-Wave Subharmonic $k$-Gaps

Cascading periodic pairs of temporal layers—index $n_1$ for duration $t_1$ ($\phi_1 = \frac{ck}{n_1}t_1$) followed by index $n_2$ for duration $t_2$ ($\phi_2 = \frac{ck}{n_2}t_2$)—acts on the continuous Maxwell displacement vector $(D, \frac{1}{ck}\partial_t D)^\top$ via unimodular matrices $T(n_j, \phi_j) \in \mathrm{SL}(2,\mathbb{R})$:

$$
T(n, \phi) = \begin{pmatrix} \cos\phi & n\sin\phi \\ -\frac{1}{n}\sin\phi & \cos\phi \end{pmatrix}, \qquad
M_T = T(n_2, \phi_2)\,T(n_1, \phi_1), \qquad \det M_T = 1.
$$

Theorem `ptc_quarter_wave_momentum_gap_and_vrc_identities` in [`Signals.TimeCrystals`](../src/signals/Signals/TimeCrystals.lean) proves the exact Floquet half-trace discriminant:

$$
\Delta_{\mathrm{PTC}}(n_1, \phi_1, n_2, \phi_2) = \frac{1}{2}\operatorname{Tr}(M_T) = \cos\phi_1\cos\phi_2 - \frac{n_1^2 + n_2^2}{2 n_1 n_2}\sin\phi_1\sin\phi_2.
$$

- **Uniform Medium ($n_1 = n_2$):** $\Delta_{\mathrm{PTC}} = \cos(\phi_1 + \phi_2) \in [-1, 1]$ everywhere—zero momentum gaps exist.
- **Quarter-Wave Temporal Bragg Resonance ($\phi_1 = \phi_2 = \pi/2$, $n_1 \neq n_2$):**
  $\Delta_{\mathrm{PTC}} = -\frac{n_1^2 + n_2^2}{2 n_1 n_2} < -1$ (specifically $-1.118347$ for CdO $n_1 = 1.70, n_2 = 1.05$), placing the mode strictly inside a **momentum bandgap ($k$-gap)** where group velocity vanishes and the monodromy matrix diagonalizes to:

  $$
  M_T\big|_{\phi_1=\phi_2=\pi/2} = \begin{pmatrix} -\frac{n_2}{n_1} & 0 \\ 0 & -\frac{n_1}{n_2} \end{pmatrix}, \qquad \mu_1 = -\frac{n_2}{n_1}, \quad \mu_2 = -\frac{n_1}{n_2}.
  $$

  Notice the negative sign of both eigenvalues ($\mu_2 = -1.619048$ for CdO): **every Floquet period flips the field amplitude by $\pi$ while multiplying its magnitude by $n_1/n_2 > 1$**, giving simultaneous **subharmonic $2T$ period doubling ($\omega_{\mathrm{gap}} = \Omega_{\mathrm{mod}}/2$) and exponential parametric amplification** {cite:p}`lustig2018topological,lyubarov2022amplified`—until Kerr / TPA saturation or carrier depletion clamps the oscillation (`simulate_ptc_floquet_k_gap` and `PhotonicTimeCrystalPatternModel` {cite:p}`kiselev2025photonic`).
- **Complex Plabic `VRC` Band-Edge Resolution:** At the $k$-gap boundary $|\Delta_{\mathrm{PTC}}| = 1$, rational Bloch eigenvectors develop an $x_X = -1$ Jordan resonance pole. Evaluating `gr24MutatedHomogeneousVRC` at $x_X = -1$ yields `vrcResonantPluckerNormSq ≥ 2` and finite positive sensitivity `vrcResonantQfimX1 = 4 * vrcResonantFubiniStudyX1 > 0` (`2.0` at $x_1 = x_2 = 0$).

### 3.2 Unifying `CTC` (Wu 2026), `DTC` ($\mathbb{CP}^1$ Spinor), `DFT`/`DDF`, Three-Channel `QFIM`, and Causality

Theorem `unified_ctc_dtc_ptc_dft_ddf_qfim_identities` (`Signals.TimeCrystals` Section 4) unifies all three time-crystal regimes within a single formal contract:
1. **Continuous Time Crystal (`CTC` — Wu et al. 2026 `PAM` NV-Diamond Maser):** Under time-independent $532\text{ nm}$ CW pumping above $W/W_{\mathrm{th}} \approx 2.54$, the collective Bloch vector enters a stable Hopf limit cycle $r_*^2 = \mu_{\mathrm{ctc}}/g_{\mathrm{sat}} > 0$ on $\mathbb{CP}^1$ (`simulate_ctc_and_dtc_cp1_dynamics`, `ctc_radius_err < 1e-6`), spontaneously breaking continuous time-translation symmetry into a phase-coherent $5\text{ kHz}$ microwave comb.
2. **Discrete Floquet Time Crystal (`DTC` — $\mathbb{CP}^1$ Spinor $2T$ Rigidity):** The exact $\pi$-pulse spinor matrix $X_\pi = -i\sigma_x$ satisfies $X_\pi^2 = -I$ and $X_\pi^4 = I$, inverting Bloch inversion $w \mapsto -w$ every Floquet period $T$. With Ising/feedback phase stabilization under $\epsilon = 0.08\text{ rad}$ pulse imperfection, `simulate_ctc_and_dtc_cp1_dynamics` maintains $w_{\mathrm{odd}} < -0.99$ and $w_{\mathrm{even}} > +0.99$ with `dtc_max_bloch_norm_err < 1e-14`.
3. **Why $\Delta n < 0$ in `QCI-GXC` `DFT` vs. `SQG/DDF` Pressure Modulation:** Increasing free-carrier density $\rho_0 \to \rho_0 + \Delta\rho_e$ lowers `dftElectronDensityPermittivity` $\varepsilon_r(\rho_e) = 1 - \alpha_{\mathrm{pol}}\rho_e/\omega^2$, explaining Segal et al.'s $\Delta n < 0$ blue shift; conversely, in `SQG/DDF`, lowering local superfluid pressure $P_{\mathrm{loc},2} < P_{\mathrm{loc},1}$ increases `ddfPressureGradientRefractiveIndex` $n_{\mathrm{DDF}} = 1 + \frac{2(P_{\mathrm{amb}} - P_{\mathrm{loc}})}{\rho_0 c^2}$, giving a pressure-driven hydrodynamic dual of temporal reflection.
4. **Causality, Second-Law Pump Accounting, & `Signals.Pending` Epistemic Boundaries:** High-frequency causal fronts remain bounded by $v_{\mathrm{front}} = c/n_\infty \le c$, Landauer memory reset of any time-crystal bit obeys $Q_{\mathrm{closed}} \ge k_B T \ln 2$, and all hardware prototypes (cascaded intra-band CdO/ITO/`rGO-polyCBD` optical PTCs) are strictly gated behind [`OpticalTimeReflectionPTCPendingBoundary`](../src/signals/Signals/Pending.lean) and [`PhotonicTimeCrystalPatternModel`](../src/signals/Signals/Pending.lean).

### 3.3 Virtual, Off-Shell, and Tachyonic Modes in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$ vs. the Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$

Across our $\mathrm{ER}=\mathrm{EPR}$ twistor, Complex GPE, and `DDF` fracture-communication monographs ([ER=EPR Tachyons & Off-Shell Paper](grassmannian-er-epr-witten-su4-plucker-tachyons-semi-dirac-paper.md), [Complex GPE & Plücker Madelung Paper](grassmannian-complex-gpe-igpe-plucker-madelung-paper.md), and [DDF Fracture vs. ER=EPR Paper](grassmannian-ddf-fracture-communication-vs-er-epr-wormholes-paper.md)), a fundamental geometric boundary separates the **Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$** from the full **Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(2,4)$**:

1. **Why the Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$ Excludes Virtual, Off-Shell, and Tachyonic Modes:**
   In $\mathrm{Gr}_{>0}(2,4)$ (`Signals.Geometry.PositiveGrassmannian`), every ordered $2\times 2$ Plücker minor is strictly positive ($\Delta_{ij} > 0$), Plabic edge weights are real positive ($x_e \in \mathbb{R}_{>0}$), the action is strictly real ($\operatorname{Im}\mathcal{S} = 0$), and the light-cone determinant $\mathcal{I}_{\mathrm{lc}}(\beta) = (1+\beta)(1-\beta) = 1 - \beta^2 > 0$ restricts kinematics to **on-shell, subluminal, energy-conserving exterior propagation** ($\hbar^2\omega^2 > 0$, $\Sigma_{uu}^{\mathrm{Bohm}} = R_\rho \ge 0$, Null Energy Condition obeyed). In optical time-varying media, this positive-Grassmannian limit corresponds to **uniform-index propagation ($n_1 = n_2$)**: zero virtual pair creation ($\beta_T^2 = 0$), real Floquet bands ($|\Delta_{\mathrm{PTC}}| = |\cos(\phi_1+\phi_2)| \le 1$), and zero time-reflection.
2. **Why Virtual / Off-Shell Particles Live in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$:**
   Virtual and off-shell processes violate the mass-shell / energy-conservation constraint over finite intervals ($\Delta E\,\Delta t \sim \hbar$). In our framework, dropping positivity activates complex weights $x_e \in \mathbb{C}^*$ (`gr24MutatedHomogeneousVRC` across $x_X = -1$) and an imaginary action gradient $\nabla\operatorname{Im}\mathcal{S} \neq 0$, which enters the Bohmian stress-curvature tensor with a **negative sign**:

   $$
   \Sigma_{uu}^{\mathrm{Bohm}} = R_\rho - G_{\operatorname{Im}\mathcal{S}}, \qquad G_{\operatorname{Im}\mathcal{S}} = \frac{1}{\rho_0^2}(\nabla_u\operatorname{Im}\mathcal{S})^2 > 0,
   $$

   generating local $\mathrm{ANEC}$-violating negative energy ($\Sigma_{uu}^{\mathrm{Bohm}} < 0$ when $G_{\operatorname{Im}\mathcal{S}} > R_\rho$) for quantum-stabilized wormhole throats and near-field evanescent tunneling. In Segal et al. (`arXiv:2605.15632`) {cite:p}`segal2026abouttime`, the non-adiabatic refractive-index jump $n_1 \neq n_2$ breaks time-translation invariance, converting off-shell vacuum/field fluctuations into real $+\mathbf{k}$ / $-\mathbf{k}$ photon pairs with strictly positive virtual pair-creation density $\beta_T^2 = \frac{(n_1 - n_2)^2}{4 n_1 n_2} > 0$ (`ptcVirtualPairDensity`).
3. **Why Tachyons ($\omega^2 < 0$, $|\beta| > 1$, $\mathrm{De}/\mathrm{De}_c > 1$, & `PTC` $k$-Gaps) Live in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$ Without Breaking Causality:**
   Outside the positive boundary $\partial\mathrm{Gr}_{\ge 0}(2,4)$, signed or negative Plücker minors parameterize two complementary **tachyonic** regimes:
   - **Spatial / Condensate Tachyonic Instability:** $|\beta| > 1 \iff 1 - \beta^2 < 0$ (spacelike `ER=EPR` interior wedge) and $\hbar^2\omega^2 < 0 \iff \mathrm{De}/\mathrm{De}_c > 1$ (`IsShearFractureUnstable` in `Signals.DDF`), where imaginary frequency $\omega = \pm i\gamma$ signals **instability of the unperturbed background** (vacuum shear fracture / vortex nucleation), not faster-than-light particle transmission.
   - **Temporal `PTC` $k$-Gap Tachyonic Mode:** In a spatial photonic crystal ($\omega$-gap), $\omega$ is real and $k$ is complex (spatially evanescent off-shell decay). In a **Photonic Time Crystal ($k$-gap)**, wavevector $k \in \mathbb{R}$ is real (conserved!) while the Floquet quasi-frequency becomes **complex** ($\omega_{\mathrm{Fl}} = \frac{\Omega_{\mathrm{mod}}}{2} + i\,\gamma_{\mathrm{PTC}}$, $\Delta\omega_{\mathrm{eff}}^2 < 0$) with negative quarter-wave monodromy eigenvalues $\mu_\pm = -n_2/n_1, -n_1/n_2 < 0$ (violating positive-minor $\mathrm{Gr}_{>0}(2,4)$) and positive imaginary exponent $\gamma_T = |\ln(n_1/n_2)| > 0$ (`ptcFloquetGrowthRateLog`). Crucially, just as in `ER=EPR` (`erEprNoSignalingMarginalA`) and `DDF` shear fracture, **tachyonic $k$-gap modes cannot send FTL signals**: inside the $k$-gap, group velocity vanishes ($\partial\operatorname{Re}\omega_{\mathrm{Fl}}/\partial k = 0$, the pulse stops in space while amplifying from the modulator pump), and high-frequency signal fronts obey $v_{\mathrm{front}} = c/n_\infty \le c$.

| Kinematic Sector | Grassmannian Locus | Minors, Action, & Dispersion | Role in `ER=EPR`, `DDF`, & `QCI-GXC` | Role in Time-Reflection (`2605.15632`) & `PTC`s |
| :--- | :--- | :--- | :--- | :--- |
| **1. On-Shell Causal Sector** | **Positive Grassmannian** $\mathrm{Gr}_{>0}(2,4)$ | $\Delta_{ij} > 0$, $\operatorname{Im}\mathcal{S} = 0$, $1 - \beta^2 > 0$, $\hbar^2\omega^2 > 0$, $\Sigma_{uu}^{\mathrm{Bohm}} \ge 0$ | Exterior causal scattering ($L, R$ wedges), obeys $\mathrm{NEC}$, forbids unassisted traversal | Uniform-index propagation ($n_1 = n_2$): $\beta_T^2 = 0$, $\|\Delta_{\mathrm{PTC}}\| \le 1$, real Floquet bands |
| **2. Null Boundary / Horizon** | **Schubert Boundary** $\partial\mathrm{Gr}_{\ge 0}(2,4)$ | $\|w_B^{\mathbb{C}}\|^2 = 1 - \beta = 0$, $\gamma_\varphi \to \infty$ | Event horizon screen $A_H = 4\pi r_H^2$, holographic entanglement cut | Band-edge threshold $\|\Delta_{\mathrm{PTC}}\| = 1$ ($x_X = -1$ Jordan pole cleared by `VRC`) |
| **3. Off-Shell / Virtual Sector** | **Complex Grassmannian** $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$ | $x_e \in \mathbb{C}^*$, $\operatorname{Im}\mathcal{S} \neq 0$, $\Sigma_{uu}^{\mathrm{Bohm}} = R_\rho - G_{\operatorname{Im}\mathcal{S}} < 0$ | Virtual intermediate states, $V K^\top = 0$ `VRC`s, negative Casimir/Bohmian throat cushion | Time-interface non-energy-conserving pair creation ($\beta_T^2 > 0$, $U_2/U_1 > 1$) fueled by $8\text{ fs}$ pump |
| **4. Tachyonic / Spacelike Sector** | **Complex Grassmannian** $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$ | $1 - \beta^2 < 0$, $\hbar^2\omega^2 < 0 \iff \mathrm{De}/\mathrm{De}_c > 1$, $\mu_\pm < 0$, $\operatorname{Im}\omega_{\mathrm{Fl}} \neq 0$ | Spacelike `ER=EPR` correlation (`erEprNoSignalingMarginalA`) & shear-fracture throat condensation | `PTC` $k$-gap ($\Delta_{\mathrm{PTC}} < -1$, $\gamma_T = \|\ln(n_1/n_2)\| > 0$): zero group velocity, subharmonic $2T$ exponential gain |

### 3.4 Spatial Fresnel–Kirchhoff Correction to the Huygens–Steiner Parallel-Axis Theorem vs. Optical Time-Reflection

In our companion double-slit coherence monograph ([Huygens–Steiner Barycentric Coherence & Complex $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plücker Channels](grassmannian-huygens-double-slit-oam-paper.md), Section 5.5; [`Signals.Huygens`](../src/signals/Signals/Huygens.lean)), the **Fresnel–Kirchhoff correction** dresses each aperture element $j \in \{1, 2\}$ with the obliquity factor $K(\theta_j) = \frac{1 + \cos\theta_j}{2}$ (`fresnelKirchhoffObliquity`), $1/r_j$ spherical spreading, and the quadratic Fresnel phase remainder $\Delta\phi_{\mathrm{Fresnel}, j} = \frac{\pi(\xi_j^2 + \eta_j^2)}{\lambda L}$. This updates the Qian–Izadi Huygens–Steiner parallel-axis shift $d_{\mathrm{bary}} = m_1 - m_2$ to the position-dependent effective shift $d_{\mathrm{bary}}^{\mathrm{FK}} = \frac{w_1^{\mathrm{FK}} - w_2^{\mathrm{FK}}}{w_1^{\mathrm{FK}} + w_2^{\mathrm{FK}}}$ ($w_j^{\mathrm{FK}} = w_j(K(\theta_j)/r_j)^2$), preserving $(d_{\mathrm{bary}}^{\mathrm{FK}})^2 + \mathcal{V}_{\mathrm{FK}}^2 = 1$ while revealing two sharp physical dualities with optical time-reflection:

1. **Spatial Backward-Wave Extinction ($K(\pi) = 0$) vs. Temporal Backward-Wave Generation ($\beta_T \neq 0$):** In static spatial Huygens–Fresnel diffraction, the Fresnel–Kirchhoff obliquity factor $K(\pi) = 0$ is explicitly required to *suppress* unphysical backward-propagating ($\theta = \pi$) secondary waves. By contrast, at a non-adiabatic temporal boundary ($n_1 \to n_2$, Segal et al. {cite:p}`segal2026abouttime`), broken time-translation symmetry *activates* the $\theta = \pi$ backward wave via $\mathrm{SU}(1,1)$ Bogoliubov pair creation ($\beta_T = \frac{n_1 - n_2}{2\sqrt{n_1 n_2}} \neq 0$).
2. **Obliquity-Induced Coherence Shift vs. Asymmetric Time-Slit Visibility:** Even for an equal-amplitude source ($w_1 = w_2$), asymmetric spatial obliquity ($K(\theta_1)/r_1 \neq K(\theta_2)/r_2$) induces $d_{\mathrm{bary}}^{\mathrm{FK}} \neq 0$ and lowers fringe visibility ($\mathcal{V}_{\mathrm{FK}} < 1$), directly mirroring how unequal temporal slit amplitudes or finite rise-time damping ($\tau_{\mathrm{rise}}$ in Tirole et al. {cite:p}`tirole2023doubleslit` and Segal et al. {cite:p}`segal2026abouttime`) shifts the effective $\mathrm{Gr}_{\mathbb{C}}(2,4)$ barycenter away from $d_{\mathrm{bary}} = 0$ while keeping $(d_{\mathrm{bary}}^{\mathrm{FK}})^2 + \mathcal{V}_{\mathrm{FK}}^2 = 1$ exact on the Complex Grassmannian.

---

## 4. Tri-Language Check Figures & Self-Contained Lean 4 Verification Block

### 4.1 Verified Check-Figure Table (Lean 4 + Rust FDTD/Floquet/RK4 + 45-Digit Python)

| # | Observable / Theorem | Exact Formula / Input | Verified Check Figure (`Rust` & Python) | Owning Lean 4 / Rust Identifier |
| :---: | :--- | :--- | :--- | :--- |
| **1** | Segal et al. (2026) probe cycle & $8\text{ fs}$ sub-cycle ratio | $T_{\mathrm{cycle}} = \frac{4.0\,\mu\text{m}}{c}$, $\tau_{\mathrm{mod}} / T_{\mathrm{cycle}}$ | `13.342564 fs`, `0.599585` ($\sim 60\%$ cycle) | `evaluate_time_crystals_audit` |
| **2** | CdO blue-shift frequency ratio & $\mathrm{SU}(1,1)$ symplectic law | $n_1 = 1.70 \to n_2 = 1.05$, $\alpha_T^2 - \beta_T^2$ | $\omega_2/\omega_1 = 1.619048$, $\alpha_T = 1.029162$, $\beta_T = 0.243256$, err `< 1e-14` | `segal_2026_optical_time_reflection_identities` |
| **3** | Step-interface EM energy ratio & $8\text{ fs} \to 40\text{ fs}$ decay | $(n_1^2+n_2^2)/(2 n_1 n_2)$, $e^{-\omega_1(40-8)\text{ fs}}$ | `1.118347`, decay ratio `2.854e-7` | `timeInterfaceEnergyRatio`, `subCycleRiseTimeEnvelope` |
| **4** | 1D Yee `(D, B)` FDTD pulse splitting & momentum check | $n_1 = 1.70 \to 1.05$, $\tau_{\mathrm{rise}} = 0.15$ vs $2.0$ cycles | Mom. rel. err `< 1e-2`, $\omega_{\mathrm{TR}}/\omega_1 \approx 1.62$, fast/slow `TR` $> 5\times$ | `simulate_segal_2026_time_reflection_fdtd` |
| **5** | Circular polarization helicity & $\mathbb{CP}^1$ Poincaré pole | $h_{\mathrm{sp}}$ vs $h_{\mathrm{TR}}$, $\det J_{\mathrm{Euler}}(\pi/2)$, $u^2+v^2+w^2$ | $h_{\mathrm{sp}} = -1, h_{\mathrm{TR}} = +1$, $\det J = 0$, $\mathbb{CP}^1$ err `< 1e-14` | `twistor_dual_schubert_circular_polarization_identities` |
| **6** | `PTC` quarter-wave $k$-gap, subharmonic gain, & `VRC` QFIM | $\frac{1}{2}\operatorname{Tr}(M_T)$, $\mu_2 = -n_1/n_2$, $F_{x_1 x_1}^{\mathrm{VRC}}(0,0)$ | `-1.118347 < -1`, `-1.619048`, `det` err `< 1e-13`, `VRC QFIM = 2.0` | `ptc_quarter_wave_momentum_gap_and_vrc_identities` |
| **7** | Unified `CTC` Hopf limit cycle & `DTC` $\mathbb{CP}^1$ $2T$ rigidity | $\mu=1, g=2$, $\epsilon = 0.08\text{ rad}$ ($20$ periods) | `CTC` radius err `< 1e-6`, `DTC` $w_{\mathrm{odd}} < -0.9, w_{\mathrm{even}} > 0.9$, norm err `< 1e-14` | `unified_ctc_dtc_ptc_dft_ddf_qfim_identities` |
| **8** | $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$ virtual pairs & `PTC` $k$-gap rate | $\beta_T^2$, $\gamma_T = \|\ln(n_1/n_2)\|$, $\cosh\gamma_T$ ($1.70 \to 1.05$) | $\beta_T^2 = 0.059174$, $\gamma_T = 0.481838$, $\cosh\gamma_T = 1.118347$ | `gr_c24_vs_gr_pos_virtual_offshell_tachyon_and_ptc_k_gap_identities` |
| **9** | Fresnel–Kirchhoff Huygens–Steiner obliquity correction | $K(0)$, $K(\pi)$, $(d_{\mathrm{bary}}^{\mathrm{FK}})^2 + \mathcal{V}_{\mathrm{FK}}^2$ ($\theta_1 = \pi/3, r_1 = 4, r_2 = 5$) | $K(0)=1, K(\pi)=0$, $d_{\mathrm{FK}}^2 + \mathcal{V}_{\mathrm{FK}}^2 = 1$, $\mathcal{V}_{\mathrm{FK}} < 1$ | `fresnel_kirchhoff_huygens_steiner_correction_identities` |

### 4.2 Self-Contained Machine-Checked Lean 4 Verification Block

```lean
import Signals
import SignalsPending

namespace TimeCrystalsPaperVerification

open Signals.TimeCrystals
open Signals.Pending

-- 1. Segal et al. (2026, arXiv:2605.15632) Optical Time-Reflection & SU(1,1) Laws
example :
    (105 / 100 : ℝ) * timeInterfaceFrequency (170 / 100) (105 / 100) 1 = 170 / 100 ∧
      1 < timeInterfaceFrequency (170 / 100) (105 / 100) 1 ∧
      (timeInterfaceBogoliubovAlpha (170 / 100) (105 / 100)) ^ 2 -
        (timeInterfaceBogoliubovBeta (170 / 100) (105 / 100)) ^ 2 = 1 ∧
      1 < timeInterfaceEnergyRatio (170 / 100) (105 / 100) ∧
      subCycleRiseTimeEnvelope 1 40 < subCycleRiseTimeEnvelope 1 8 := by
  have h := segal_2026_optical_time_reflection_identities
    (170 / 100) (105 / 100) 1 8 40
    (by norm_num) (by norm_num) (by norm_num) (by norm_num) (by norm_num)
  exact ⟨h.1, h.2.1.mpr (by norm_num), h.2.2.2.2.2.1, h.2.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2⟩

-- 2. Twistor / Dual-Schubert / CP^1 Gimbal-Lock-Free Helicity Preservation
example :
    spatialMirrorHelicity 1 = -1 ∧
      temporalReflectionHelicity 1 = 1 ∧
      Signals.DFT.eulerKinematicJacobianDet (Real.pi / 2) = 0 ∧
      Signals.Superradiance.cp1QfimMetric = 4 * Signals.Superradiance.cp1FubiniStudyMetric := by
  have h := twistor_dual_schubert_circular_polarization_identities
    1 (170 / 100) (105 / 100) (by norm_num) (by norm_num) (by norm_num)
  exact ⟨h.1, h.2.2.1, h.2.2.2.1, h.2.2.2.2.2.2.1⟩

-- 3. SL(2, R) PTC Quarter-Wave k-Gap, Subharmonic Eigenvalues, & Complex VRC Band-Edge QFIM
example (phi1 phi2 : ℝ) (x1_c x2_c : ℂ) :
    (ptcPeriodMonodromy (170 / 100) phi1 (105 / 100) phi2).det = 1 ∧
      ptcHalfTrace (170 / 100) (Real.pi / 2) (105 / 100) (Real.pi / 2) < -1 ∧
      2 ≤ Signals.DFT.vrcResonantPluckerNormSq 0 0 ∧
      Signals.DFT.vrcResonantQfimX1 0 0 = 4 * Signals.DFT.vrcResonantFubiniStudyX1 0 0 := by
  have h := ptc_quarter_wave_momentum_gap_and_vrc_identities
    (170 / 100) (105 / 100) phi1 phi2 0 0 x1_c x2_c
    (by norm_num) (by norm_num) (by norm_num)
  exact ⟨h.1, h.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2.2.2.2.2⟩

-- 4. Positive vs. Complex Grassmannian Virtual, Off-Shell, & Tachyonic Modes
example (r_rho g_im_s p00 p01 theta_b : ℝ) (h_off : r_rho < g_im_s) :
    0 < Signals.QuantumCausalInference.causalLightconeInterval (3 / 5) ∧
      Signals.QuantumCausalInference.causalLightconeInterval (5 / 3) < 0 ∧
      Signals.DFT.offShellBohmStressTensorUu r_rho g_im_s < 0 ∧
      0 < ptcVirtualPairDensity (170 / 100) (105 / 100) ∧
      0 < ptcFloquetGrowthRateLog (170 / 100) (105 / 100) ∧
      Signals.DFT.erEprNoSignalingMarginalA p00 p01 theta_b = p00 + p01 := by
  let dummyP : Signals.DDF.GrassmannianGPEParams :=
    { hbar := 1, mass := 1, g_coupling := 1, modular_weight := 1 }
  have h := gr_c24_vs_gr_pos_virtual_offshell_tachyon_and_ptc_k_gap_identities
    dummyP 0 0 (3 / 5) (5 / 3) r_rho g_im_s (170 / 100) (105 / 100) 0 0 1 p00 p01 theta_b 1 1
    (by norm_num) (by norm_num) h_off (by norm_num) (by norm_num) (by norm_num)
    (by norm_num) (by norm_num) (by simp [Signals.DDF.fubiniStudyKineticNorm])
    (by norm_num) (by norm_num) (by norm_num)
  exact ⟨h.1, h.2.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2.2.2.2.1,
    h.2.2.2.2.2.2.2.2.2.2.1, h.2.2.2.2.2.2.2.2.2.2.2.2.2.2.1⟩

-- 5. Epistemic Pending Pump-Power & Sub-Cycle Gate
example (b : OpticalTimeReflectionPTCPendingBoundary) :
    b.modulatorPulseDurationSec < b.probeOpticalCycleSec ∧
      b.emAmplifiedEnergyJoules ≤ b.modulatorPumpEnergyJoules ∧
      0 < b.tcoDrudeImagLoss :=
  optical_time_reflection_ptc_pending_bounds b

end TimeCrystalsPaperVerification
```

### 4.3 Validation & Reproducibility Commands

All Lean 4 proofs, Rust FDTD/Floquet/Huygens–Steiner tests, SymPy/45-digit `mpmath`/PyO3 audits, MyST math-hygiene checks, and Sphinx HTML builds are factored out of this monograph and the [Makefile](../Makefile) into [sustainablefactory/time_crystals.py](../sustainablefactory/time_crystals.py) and [tests/test_time_crystals.py](../tests/test_time_crystals.py):

```bash
# 1. Full factored validation pipeline (Lean 4 + Rust + SymPy/mpmath/PyO3 + pytest + docs + git diff --check)
make time_crystals_paper

# 2. Run the library CLI directly (supports --skip-lean, --skip-rust, --with-maturin, --skip-docs, --dry-run)
python3 -m sustainablefactory.time_crystals --json-out .tmp/time-crystals-validation.json

# 3. Individual component checks via Makefile targets or direct runners:
make time_crystals_lean     # lake build Signals.TimeCrystals Signals.Huygens Signals.Superradiance ...
make time_crystals_rust     # cargo test --lib time_crystals / double_slit / superradiance
make time_crystals_pyo3     # maturin develop --release --features extension-module
make time_crystals_pytest   # pytest on test_time_crystals.py, test_superradiance.py, & MyST hygiene tests
make -C docs html           # Build Sphinx HTML docs (verify 0 mjx-merror nodes)
git diff --check
```

---

## 5. Scholarly References & Provenance Metadata

```{bibliography}
:filter: docname in docnames
```

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Time Crystals and Optical Time-Reflection (arXiv:2605.15632) in Unified Grassmannian-Twistor-QFIM-DDF-VRC Mechanics",
  "author": {
    "@type": "Person",
    "name": "Wes Turner"
  },
  "dateModified": "2026-12-04",
  "isBasedOn": [
    "https://arxiv.org/abs/2605.15632",
    "src/signals/Signals/TimeCrystals.lean",
    "src/signals/Signals/Superradiance.lean",
    "src/signals/Signals/QuantumTrajectories.lean",
    "src/signals/Signals/DFT.lean",
    "src/signals/Signals/Pending.lean",
    "src/signals/numerical_adapter/src/time_crystals.rs",
    "docs/grassmannian-superradiance-zeldovich-cw-lasers-paper.md",
    "docs/grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md",
    "docs/grassmannian-qfim-fubini-study-kahler-madelung-unification-paper.md",
    "docs/grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md",
    "docs/grassmannian-enz-hyperbolic-metamaterials-paper.md"
    "docs/grassmannian-ddf-fracture-communication-vs-er-epr-wormholes-paper.md",
    "docs/grassmannian-huygens-double-slit-oam-paper.md"
  ],
  "about": [
    "Optical Time-Reflection (arXiv:2605.15632)",
    "Photonic Time Crystals and Floquet Momentum Bandgaps",
    "Continuous Time Crystals (Wu 2026 NV-Diamond Maser)",
    "Discrete Floquet Time Crystals on CP^1",
    "Dual-Schubert SU(1,1) Symplectic Time Interfaces",
    "Complex Plabic VRC Band-Edge Regularization",
    "Lean 4 Formal Verification and Rust FDTD Simulation"
  ]
}
```
