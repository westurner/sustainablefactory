---
applyTo: "src/signals/**,docs/grassmannian-*.md,docs/dual-schubert-*.md,sustainablefactory/*riemann*,sustainablefactory/*navier*"
description: >-
  Domain-specific Signals/Lean model contracts, epistemic boundaries, and theorem
  maps for GPE, atmospheric scavenging, antennas/CW modes, nondestructive
  measurement, Hawking decoding, LVP imaging, Quantum Causal Inference, and
  Dual-Schubert QFIM Navier–Stokes.
---

# Signals Domain Model Contracts & Epistemic Boundaries

> For Lean build/style rules and **Dilatant Dark Fluid (DDF) Modeling**, see
> [`src/signals/AGENTS.md`](../../src/signals/AGENTS.md).
> Always verify exact symbol names in the owning `.lean`, `.rs`, or `.py` file
> before citing or extending them.

## GPE Terminology

The Signals Pending model uses distinct records for the three meanings that
have been abbreviated as “iGPE” in the research chats:

- `InverseGPEPoint` is an inverse GPE record. It reconstructs the potential
  from a nonzero wavefunction and supplied derivative data.
- `InhomogeneousGPEPoint` is an inhomogeneous GPE record. It includes an
  explicit external source term in the local balance.
- `InteractiveGPEPoint` is the nonlinear interactive GPE record. The existing
  `IGPEPoint` name is retained as a compatibility alias for this record.

The shared role tag is `GPEVariant`. These are normalized pointwise model
records, not claims that a particular physical medium realizes the equations.
Use the definitions and accessor lemmas in
[`src/signals/Signals/Pending.lean`](../../src/signals/Signals/Pending.lean)
when adding tests or extending the SQG model.

## Atmospheric Scavenging and Panel Plumes

The atmospheric-scavenging proposal is represented as Pending model data in
[`src/signals/Signals/Pending.lean`](../../src/signals/Signals/Pending.lean).
`AtmosphericSpecies`, `TensorGaussianSplat`, and `AtmosphericMixture` preserve
species-dependent mass, partial density, temperature, and covariance.
`AtmosphericScavenging` uses bounded acceptance factors to represent a finite
normalized gate-overlap approximation.

`PhaseSlipHomogenization` makes common output velocity and collapsed output
covariance explicit assumptions. They must not be described as experimentally
verified homogenization of air. `SquarePanelPlume.edgeShearIndicator` is a
classical residual edge-shear risk proxy: apodization can lower the proxy, but
the model does not establish zero turbulence, zero acoustic output, or zero
shock formation. Extend these records with dimensioned conservation laws,
compressible-flow validation, and measured boundary conditions before making
performance claims. `DimensionedScavengingFlow` and `ClassicalControlVolume`
provide the first dimension-labeled calibration and conservation boundary.
`FlowBoundaryCondition` and `FlowBoundaryObservation` provide pressure,
heat-flux, and vector-velocity residuals. Do not treat any of these records as
evidence that phase-slip homogenization or a turbulence-free plume exists;
connect them to measured or compressible-flow data first.

## Dielectric Waveguides and CW Modes

`Signals.Antennas` contains the generic classical envelope: Lignin-Vitrimer
dielectric inputs, directional broadband antenna kinematics with
volume-distributed polarization currents, separate phase-pattern/group/
information speeds, passive power accounting, CW resonator enhancement and
loss, Rydberg-EIT Stark-response metrology, and a `CWApplication` requirement
matrix for the application families in the IQ Myst document.
`CWApplicationReadiness` records the explicit active-mask, convergent-beam,
range-modulation, and causal-envelope conditions.

`LightSlingerProcaCoupling` and `CWProcaEmissionHypothesis` in
[`src/signals/Signals/Pending.lean`](../../src/signals/Signals/Pending.lean)
are conditional interfaces. They require explicit frequency matching, positive
Proca mass, longitudinal mode labeling, and nonzero coupling. CW operation,
resonance, a longitudinal field component, or a superluminal phase/spot speed
must not be described as evidence of massive-mode generation, FTL information,
SQG, or vacuum fracture. Promote none of these interpretations without
polarization-resolved measurements, mode-conversion efficiency, power/loss
accounting, and causal waveform controls.

## Nondestructive Measurement and Testing

`Signals.NonDestructive` distinguishes non-destructive inspection from stronger
quantum and reversible-operation claims. `InspectionMethod` and
`InspectionRecord` cover THz, mmWave, resonant-frequency,
optical-interferometry, ultrasonic, eddy-current, thermal, fiber, acoustic,
infrared, and RFID inspection paths. `PhaseFingerprint` and `DispersiveReadout`
preserve their respective modeled state and energy invariants, while the phase
fingerprint also preserves target polarization and zero absorbed target energy,
and the readout records signal-energy preservation, zero absorbed signal and
probe energy, and a coupled probe phase response. `DispersivePhaseFingerprint`
links the fingerprint phase to that readout. `CalibrationRecord` supports an
affine calibration while retaining the raw value. `ReversibleOperation`
identifies the vitrimer operation kind and its restoration law.
`InSituRemediation` records a non-decreasing integrity bound, and
`NonDestructiveRecovery` records source-preserving recovery.

### Homodyne, MHD, Argon, and QND Parity

- `Signals.Homodyne` is the verified finite classical layer for
  local-oscillator conversion, normalized 50:50 mixing, detector currents,
  differential photocurrent, detector calibration/noise/CMRR, dual traces,
  spatial grids, and typed runtime trace samples.
  `QuantumQuadratureAssumption`, `TwoModeSqueezedVacuum`,
  `CVBellStateMeasurement`, `CVTeleportationBookkeeping`, `KerrInteraction`, and
  `HomodyneHardwareReadiness` remain Pending records for quantum-state,
  protocol, nonlinear-coupling, or integrated-hardware assumptions.
- `Signals.MHD` is the verified classical layer for conductive Argon flow,
  Faraday loading, kinetic input, passive total-input efficiency, and
  closed-loop energy accounting. `MHDOperatingCosts` records pump, ionization,
  magnetic-field, and cooling power for plant-level accounting. It does not
  establish that neutral Argon is an MHD working fluid, that a Proca field
  supplies motive energy, or that vacuum energy is available.
  `ProcaControlField` and `ProcaMHDHypothesis` in `Signals.Pending` are
  conditional and keep optical/control power separate from motive input; a
  control-only ratio is not an efficiency.
- `AtmosphericArgonSource` in `Signals.Pending` represents Earth/Mars Argon
  abundance as a molar feed fraction. Abundance can reduce feedstock scarcity
  but does not remove compression, separation, ionization, pumping, field,
  cooling, or plasma-sustainment costs. Treat the abundance values as explicit
  inputs until local atmospheric composition and capture-throughput measurements
  are available.
- `QuantumNonDemolitionParity` in `Signals.Pending` is a Pending OAM/QND
  hypothesis. Do not describe a phase shift, homodyne output, zero absorbed
  probe energy, or a preserved test fixture as proof of zero backaction,
  repeatability, or physical QND behavior. Its detector-loss, repeatability,
  disturbance, and absorption fields are evidence boundaries, not proofs. Add
  detector calibration, Hamiltonian/commutation assumptions, and measured
  disturbance data before making those claims. `absorbedProbeEnergy` uses
  `Energy` and must be interpreted in joules, not watts.

### Hawking-like Decoding

`PreparedModulation`, `ObservedHomodyneTensor`,
`ObservedQuadratureHomodyneTensor`, `FiniteIQFT`, `ALSRank`,
`ALSDecomposition`, `HawkingRadiationDecoding`, `HawkingDecodeRegime`, and
`HawkingGrassmannianSynthesisContract` in `Signals.Pending` connect to
[`src/signals/Signals/HawkingRadiation.lean`](../../src/signals/Signals/HawkingRadiation.lean)
and
[`docs/grassmannian-hawking-radiation-decoding-paper.md`](../../docs/grassmannian-hawking-radiation-decoding-paper.md).
They preserve known input, dual-quadrature tensor recovery
(`homodyne_pi_div_two_phase_sweep_recovers_quadrature`), shared-state GPE/iGPE
and continuum Madelung potential inversion
(`InverseGPEPoint.potential_eq_interactive_of_shared_state`,
`HawkingGrassmannianSynthesisContract.madelung_and_pointwise_igpe_potential_bridge`),
2-point Hadamard transform/involution (`finiteInverseQFT_two_hadamard`,
`finiteInverseQFT_two_involution`), Grassmannian row-sum slice projection
(`HawkingRadiationDecoding.als_observed_slice_eq_weighted_recovered`), CP
factors, rank bounds, iteration limits, residuals, and the Page-curve
bond-dimension bound
(`HawkingGrassmannianSynthesisContract.als_rank_lt_page_bond_dimension`).
They do not prove Hawking radiation, SQG, cryptographic recovery, quantum
Fourier-transform semantics, physical iGPE inversion, or Amplituhedron
scattering. Treat rank 2--10 as a configured search range and require external
numerical or measured controls before describing convergence or information
recovery.

### LVP & Multi-Modal Sub-Surface Imaging

`LVPProcess`, `LigninVitrimerPerovskite`, `LVPPhotovoltaicObservation`,
`LVPDirectConversionImaging`, `LVPProcaImagingHypothesis`, and
`MultiModalSubSurfaceImagingHypothesis` connect to
[`src/signals/Signals/MultiArrayImaging.lean`](../../src/signals/Signals/MultiArrayImaging.lean),
[`src/signals/numerical_adapter/src/multi_array_imaging.rs`](../../src/signals/numerical_adapter/src/multi_array_imaging.rs),
and
[`docs/grassmannian-multispectral-hubble-medical-nanoimaging-paper.md`](../../docs/grassmannian-multispectral-hubble-medical-nanoimaging-paper.md).
These preserve LVP composition, roll-to-roll process telemetry, photovoltaic and
direct-conversion X-ray calibration, Hubble $2\times$ CCD mosaic Grassmannian
subspaces ($\mathrm{Gr}_{\mathbb{R}}(4, N_{\mathrm{pixels}}) \times \mathrm{Gr}_{\mathbb{R}}(d, \Lambda)$),
8-connected cosmic-ray telemetry ($\epsilon_{\mathrm{eh}} = 3.65\text{ eV}$,
rotation-invariant $\det\Sigma_{\mathrm{cluster}}$, 3D silicon
$\mathrm{d}E/\mathrm{d}x$), classical `LIFU`/`AOT`/`TRUE` sub-surface optical
focusing, $< 1\text{ nm}$ convergent nanoimaging, and the speculative Proca
phase-contrast branch. Do not describe the composition law or fixture values as
proof of perovskite crystallization, self-healing, moisture resistance, high
efficiency, reduced patient dose, sub-angstrom resolution, Proca propagation,
or clinical safety. Require external materials, device, dosimetry, phantom, and
clinical validation data before making those claims.

### Quantum Causal Inference, Mpemba, Bundle-Transformer, NCM & Materials

Owning modules:
- [`src/signals/Signals/QuantumCausalInference.lean`](../../src/signals/Signals/QuantumCausalInference.lean)
  and
  [`src/signals/numerical_adapter/src/quantum_causal_inference.rs`](../../src/signals/numerical_adapter/src/quantum_causal_inference.rs)
- [`src/signals/Signals/SolitonBus.lean`](../../src/signals/Signals/SolitonBus.lean)
  (`rGO-Vitrimer` metamaterials/displays, `Omni-Carbon Kinetic` batteries /
  `Q-Node` pseudocapacitors / DFT passivation, plasma-fluffed hemostatic
  gauze / `Sprout-Zero` / `Aero-Fleece` / `CAM` geotextiles / `FJH` quartzite
  tubes)
- [`src/signals/Signals/DFT.lean`](../../src/signals/Signals/DFT.lean) (layer-coded
  plabic graphs, complex VRC, `QCI-GXC`, `MADNESS` `src/madness/` & `Tequila`
  `src/tequila/` Rust/PyO3 `maturin` backend)
- `QuantumCausalMpembaSynthesisContract`,
  `QuantumCausalBundleVideoGenHypothesis`, and
  `QuantumCausalSurgicalSplatGraphRAGHypothesis` in `Signals.Pending`.

Paper docs:
- [`docs/grassmannian-quantum-causal-inference-mpemba-paper.md`](../../docs/grassmannian-quantum-causal-inference-mpemba-paper.md)
- [`docs/grassmannian-quantum-causal-jev-bundle-transformer-videogen-paper.md`](../../docs/grassmannian-quantum-causal-jev-bundle-transformer-videogen-paper.md)
- [`docs/grassmannian-quantum-causal-splat-nanoimaging-surgical-graphrag-paper.md`](../../docs/grassmannian-quantum-causal-splat-nanoimaging-surgical-graphrag-paper.md)
- [`docs/grassmannian-quantum-causal-next-concept-modeling-pressed-llm-kicad-paper.md`](../../docs/grassmannian-quantum-causal-next-concept-modeling-pressed-llm-kicad-paper.md)
- [`docs/grassmannian-rgo-vitrimer-active-metamaterial-epaper-nanodiamond-displays-kicad-paper.md`](../../docs/grassmannian-rgo-vitrimer-active-metamaterial-epaper-nanodiamond-displays-kicad-paper.md)
- [`docs/grassmannian-omni-carbon-kinetic-batteries-supercapacitors-dft-biodegradable-components-kicad-paper.md`](../../docs/grassmannian-omni-carbon-kinetic-batteries-supercapacitors-dft-biodegradable-components-kicad-paper.md)
- [`docs/grassmannian-plasma-fluffed-gauze-diapers-fleece-geotextiles-quartzite-kicad-paper.md`](../../docs/grassmannian-plasma-fluffed-gauze-diapers-fleece-geotextiles-quartzite-kicad-paper.md)
- [`docs/grassmannian-madness-tequila-quantum-chemistry-plabic-vrc-paper.md`](../../docs/grassmannian-madness-tequila-quantum-chemistry-plabic-vrc-paper.md)
- [`docs/grassmannian-tequila-rust-pyo3-quantum-simulator-paper.md`](../../docs/grassmannian-tequila-rust-pyo3-quantum-simulator-paper.md)

Key epistemic guardrails:
- Scope includes Grassmannian causal transfer (`WeightedAcyclicNetwork.transfer_equation`),
  LGV/Trek d-separation, Pearl's $\operatorname{do}(X)$ surgery,
  $\mathrm{Gr}_{\mathbb{C}}(2,4)$ lightcone/Quantum Switch/OCB bounds
  ($3/4 < (2+\sqrt{2})/4$), Landau vs. QRT Mpemba relaxation, Constructor Theory
  tasks, `del Rio et al. (2011)` conditional Landauer heat + Werner visibility
  critique ($p_* \approx 0.747614 \mapsto F_* \approx 0.810710$,
  $-0.750\text{ }\mu\text{W}$ audit of `lignolux_entropy_siphon_sim.py`),
  JEV vs. $\operatorname{do}$-calculus vs. QCDT, Jevons rebound, Zhang (2025,
  `arXiv:2512.19428`) Plücker bilinear collapse, De Clercq (2026)
  `Bundle-Transformer`/RoPE/VideoGen, $>6{,}400\times$ volumetric attention
  speedup (overhead-inclusive $6{,}553.6\times$), Jeffrey's Kinematic Engine,
  3D Normed Tensor Gaussian Splats, Semantic GraphRAG, and `QCI-NCM` (Kumbong
  et al. 2026, `arXiv:2610.14162`).
- Keep any hardware "entropy siphoning" refrigeration, QFT/QRAM soliton
  associative speedup, or autonomous surgical margin decision claim in
  `Signals.Pending` with explicit closed-loop observer-memory reset
  ($Q_{\mathrm{closed}} \ge k_B T \ln 2$), $O(L)$ QRAM state-preparation
  overhead ($T_{\mathrm{prep}} < T_{\mathrm{total}}$), unentangled
  $\operatorname{do}(F=0)$ control subtraction, bolometer/Kapitza calibration,
  phantom/fiducial registration, and clinician-in-the-loop sign-off.

## Dual-Schubert QFIM Compressible & Incompressible Navier–Stokes

`Signals.NavierStokes`
([`src/signals/Signals/NavierStokes.lean`](../../src/signals/Signals/NavierStokes.lean),
modules `PluckerFrame`, `Incompressible`, `Compressible`, paired with
[`src/signals/numerical_adapter/src/navier_stokes.rs`](../../src/signals/numerical_adapter/src/navier_stokes.rs),
[`sustainablefactory/navier_stokes.py`](../../sustainablefactory/navier_stokes.py),
[`docs/dual-schubert-qfim-navier-stokes-plan.md`](../../docs/dual-schubert-qfim-navier-stokes-plan.md),
and
[`docs/grassmannian-dual-schubert-qfim-navier-stokes-compressible-incompressible-paper.md`](../../docs/grassmannian-dual-schubert-qfim-navier-stokes-compressible-incompressible-paper.md))
formalizes the Three-Channel Plücker–Madelung & Six-Channel Dual-Schubert QFIM
($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$) framework across incompressible
($\nabla\rho = \mathbf{0} \implies \text{Ch. 2} = 0$, 2D Taylor–Green, 2D
Lamb–Oseen heat/curl, plane Poiseuille, ISF spin-tension gap, 3D Beltrami/ABC)
and compressible NS/NSK ($\Phi_{\mathrm{visc}} \ge 0$, full-calculus Korteweg
capillary stress divergence, Bresch–Desjardins Dual-Schubert velocity
equivalence, unified Bogoliubov–Korteweg–Stokes dispersion bridging to
`Signals.DDF.standardBogoliubovPhaseVelSq`, Rankine–Hugoniot jump, and
Cole–Hopf moving Burgers shocks), repairing the $4\times 2$ Stiefel frame shape
and Hermitian off-diagonal viscous operator defects in
`bohmian-mechanics-and-navier-stokes-and-nonlinearity.md`.
`DualSchubertNavierStokesPendingBoundary` in `Signals.Pending` isolates Clay
Millennium 3D global regularity, general 3D non-integrability, turbulence
closure, and physical laboratory velocimetry calibration as open gates.
