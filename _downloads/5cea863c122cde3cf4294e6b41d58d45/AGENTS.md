# Signals Project Guidance

## Scope

This project formalizes signal-processing and physics statements.
It is maintained as a downstream research project under the sustainablefactory repository and
is intended to eventually produce focused PRs for Physlib or Mathlib.

Normally, the instructions would be:

> Do not encode unsupported experimental claims as definitions with hidden
> semantics, `axiom` declarations, or `sorry` proofs. A theorem may describe a
> conditional model, but its assumptions must be visible and documented.

Here we're working toward a more complete model; starting from an exploratory research chat and attempting to use Lean to model the domain (although there are limits to what Lean can do and what we need a sim and/or an experiment for)

## Dependencies

- Use the Mathlib revision pinned in `lakefile.toml` for general mathematics.
- Use the sibling `../physlib` checkout for physics definitions and results.
- Keep Lean and Mathlib aligned through the Signals project pins, and validate
  the selected Physlib sources against that toolchain.
- Do not modify either dependency checkout from this project.

## Code Style

- Put reusable mathematics in the narrowest appropriate module.
- Give every public definition and important lemma a docstring.
- Prefer `lemma` for ordinary established consequences.
- Make sign, phase, coordinate, and unit conventions explicit.
- Keep source files free of trailing whitespace.

## Validation

The normal task from the repository root is:

```text
make signals_build
```

It attempts to download available Mathlib/Physlib Lake artifacts and then
builds the Signals library. A cache miss or an unavailable cache for a local
fork is reported and the local build continues. From inside `src/signals`, use
the equivalent commands:

```text
make lean-cache
make lean-build
```

If the container does not yet have Elan, install the pinned project toolchain
with:

```text
make -C src/signals install-elan
```

GitHub Actions runs the same `make signals_build` build after checking out
compatible mathlib and Physlib revisions.

For long Lean builds, report the final Lake job total and first failing module
after the command exits instead of polling or emitting per-job progress. The
QECLean Layer target completed successfully on 2026-10-04 at 3,147/3,147 jobs;
an earlier run failed at 3,141/3,147 in `Codespace.lean` and
`LogicalGateGroup.lean`. This is a shared workspace build-graph observation,
not a Signals build result or a build-time benchmark.

## Container Workflow

The devcontainer mounts the repository at `/workspaces/sustainablefactory` and
persists `src/signals/.lake` in the named volume
`sustainablefactory-${localWorkspaceFolderBasename}-signals-lake`.
The E2E Make task also persists Elan toolchains in
`sustainablefactory-${localWorkspaceFolderBasename}-elan-toolchains`, mounted
at `/home/appuser/.elan/toolchains`; this prevents Lake from downloading the
workspace-selected Lean toolchain again after its first successful install.

After the container is created, run the build from the workspace root:

```text
make signals_build
```

If the current directory is `src/signals`, the equivalent command is:

```text
make
```

To run the same build in the E2E image with the devcontainer workspace,
Podman socket, and persistent `.lake` volume, run from the repository root:

```text
make signals_build_e2e
```

This task mounts both persistent volumes. Override the Elan toolchain volume
with `SIGNALS_ELAN_TOOLCHAINS_VOLUME=...` when sharing a cache between related
workspaces.

The default image is `sustainablefactory-e2e-lean`. If that image is missing,
the task builds it from `Dockerfile.e2e` first. Override the image when using a
different tag:

```text
make signals_build_e2e SIGNALS_E2E_IMAGE=localhost/my-e2e-image:latest
```

To build the image explicitly without running Lean, use
`make signals_build_e2e_build_image` (or alias `make signals_e2e_image`).

The target expects the rootless Podman socket at
`$XDG_RUNTIME_DIR/podman/podman.sock`, matching the devcontainer mount. Start
it on the host with `systemctl --user enable --now podman.socket` when needed.
It uses the `podman` executable directly by default; override it with
`SIGNALS_CONTAINER_RUNTIME` if the container runtime is installed elsewhere.

Do not compile Signals in `Dockerfile.e2e`; that image installs the Lean
toolchain only. Mathlib, Physlib, and Signals compilation belongs in the
mounted workspace so the persistent `.lake` volume can be reused.

## Dilatant Dark Fluid (DDF) Modeling

[Signals/DDF.lean](Signals/DDF.lean) formalizes the two-component quantum-hydrodynamic
substrate from Fedi (2026, SSRN 7406660):
- `Signals.DDF.DDFSubstrate` defines the coherent superfluid $\phi$ and heavier dispersed
  $\varphi$ phases, deriving the emergent transverse-phonon speed $c = (\varrho_{\max}^\varphi j_{\min}^\varphi)^{-1/2}$.
- `Signals.DDF.MovingSheath` models the body-induced dilatant sheath, proving the profile
  closure theorem for the Lorentz jamming factor $\gamma_\varphi(v) = (1 - v^2/c^2)^{-1/2}$,
  reversible kinetic energy $K_D(v) = mc^2(\gamma_\varphi(v) - 1)$, and the operational
  Minkowski interval $c^2 d\tau_D^2 = c^2 dt^2 - (v dt)^2$.
- `Signals.DDF.RiverExterior` models Painlevé-Gullstrand river superflow $v_r = -\sqrt{2GM/r}$,
  recovering the Bernoulli/Newtonian potential $\Phi_\phi = -GM/r$, acoustic event horizon
  at $r_H = 2GM/c^2$, and Kerr-Lense-Thirring swirl.
- `Signals.DDF.IsothermalGalacticRegime` proves the flat rotation velocity plateau
  $v_{\text{flat}} = \sqrt{q_\rho} c_\phi$ (and $v_{\text{flat}} = \sqrt{2} c_\phi$ for $q_\rho = 2$)
  from the outer-disk isothermal barotrope.
- `Signals.DDF.ActiveRadiationSourcing` models the experimental discriminator between GR
  ($\eta_{\text{act}}^\gamma = 1$) and DDF ($\eta_{\text{act}}^\gamma = 0$), proving that
  the mutual gravitational deflection of non-co-propagating laser beams vanishes
  identically in DDF.
- `quantized_vortex_circulation`, `plaquette_coboundary_zero`, `plaquette_phase_slip_syndrome`,
  `bogoliubov_phase_velocity_sq_ge_cs_sq`, `subcritical_no_dissipation`, and
  `supercritical_excitation_onset` formalize continuous Madelung circulation quantization,
  discrete 2D plaquette coboundaries, and the Bogoliubov Landau critical velocity threshold.
- Section 30 of [Signals/DDF.lean](Signals/DDF.lean)
  ([numerical_adapter/src/madelung_lagrangian.rs](numerical_adapter/src/madelung_lagrangian.rs),
  [docs/grassmannian-complex-gpe-igpe-plucker-madelung-paper.md](../../docs/grassmannian-complex-gpe-igpe-plucker-madelung-paper.md))
  formalizes the Complex Grassmannian $Gr_{\mathbb{C}}(2,4)$ Fubini–Study Gross–Pitaevskii
  Equation, Dual-Schubert $Gr_{\mathbb{C}}(2,4)\times Gr_{\mathbb{C}}(2,4)^\vee$ `iGPE`,
  Homogeneous Plücker Madelung Hydrodynamics on the Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$
  (`PluckerVec`, `OnKleinQuadric`, `pluckerHermitianNormal_annihilates_projector`,
  `kahlerDetFactor_eq_pluckerNormSq_affineChart`, `dualGrassmannianNoetherConservation`,
  `pluckerInversePotentialReconstruction`, `pluckerBohmPotential_eq_weyl_plus_scalar_curvature`,
  `deborahShearFractureInstability_iff`), revised Turner (2026) Models 6/14a/14b,
  and Integrated Turner Models 15a (Without DDF) & 15b (With DDF) in Section 30.7
  (paired with Section 11 of [Signals/RiemannSpectral.lean](Signals/RiemannSpectral.lean),
  [numerical_adapter/src/riemann_spectral.rs](numerical_adapter/src/riemann_spectral.rs),
  [sustainablefactory/riemann_rh_bridges.py](../../sustainablefactory/riemann_rh_bridges.py), and
  [docs/grassmannian-celestial-holography-graviton-turner-riemann-paper.md](../../docs/grassmannian-celestial-holography-graviton-turner-riemann-paper.md)).
- `ComplexGrassmannianIGPEPluckerContract` and `ToupinCelestialMillenniumPendingBoundary`
  in [Signals/Pending.lean](Signals/Pending.lean) isolate speculative chiral baryogenesis,
  dark-sector vacuum, and infinite-dimensional Millennium-Prize claims with explicit controls.
  Wakefield, Halbach, centrifugal thermosyphon, Bohm-Gross, and Landau growth/damping
  identities live in [Signals/MHD.lean](Signals/MHD.lean), while `TwistorMomentumSinkHypothesis`,
  `PulsedWakefieldHalbachHypothesis`, `DDFPhaseSlipHullStressHypothesis`, and
  `CryogenicSpoolAMBHypothesis` in [Signals/Pending.lean](Signals/Pending.lean) enforce
  momentum conservation, Dawson cavity energy ceilings, external drive-power accounting,
  and `He-3` supercritical/solidification phase boundaries.

Do not treat DDF as empirical evidence of a preferred material ether or a disproof
of general relativity. The Lean proofs verify the mathematical consistency of the
constitutive equations and discriminator predictions, but testing whether $\eta_{\text{act}}^\gamma = 0$
requires high-sensitivity laboratory beam-deflection experiments.

## Upstreaming

Before proposing a change to Physlib or Mathlib, add a focused local proof,
record the source or textbook reference, remove unnecessary application
vocabulary, and verify that the result is useful outside Signals. Submit
separate pull requests for physics-specific results and general mathematics.
