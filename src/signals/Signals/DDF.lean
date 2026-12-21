module

public import Architect
public import Signals.EMT
public import Signals.AntiFireCannon
public import Signals.FireSuppression
public import Signals.Nanolithography
public import Signals.QEDGravity
public import Mathlib.Analysis.Complex.Basic
public import Mathlib.Analysis.SpecialFunctions.Complex.Arg
public import Mathlib.Analysis.SpecialFunctions.Integrals.Basic
public import Mathlib.Analysis.SpecialFunctions.Pow.Real
public import Mathlib.Analysis.Real.Sqrt
public import Mathlib.Basic.Real.Basic
public import Mathlib.MeasureTheory.Integral.IntervalIntegral.Basic
public import Mathlib.Tactic
public import Signals.Geometry
public import Signals.Huygens
public import Signals.Scattering

@[expose] public section

namespace Signals.DDF

open MeasureTheory Interval Complex Signals.Geometry Signals.Huygens Signals.Scattering
  Signals.QEDGravity

export Signals.QEDGravity (
  complexPluckerSinkAmplitudeA
  complexPluckerSinkAmplitudeB
  bcj_plucker_jacobi_and_double_copy
  cachazoSkinnerHodges4PtKernel
  cachazoSkinnerHodges4PtKernel_eq_bcj_double_copy
  PlanetaryOrbit
  postMinkowskianEffectivePotential
  complexGr2NTwistorEntry
  complexGr2N_madelung_sector_identities
  nBodyBernoulliPotential
  nBodyBernoulliPotential_eq_neg_gr2N_madelung_sum
  mercury_perihelion_precession_arcsec_per_century_bounds
  gravitonPlusPolarizationFactor
  gravitonCrossPolarizationFactor
  orbitalResonanceQuadrupoleBeat
)

/-! # Dilatant Dark Fluid (DDF) Quantum-Hydrodynamic Model

This module formalizes the core mathematical framework of the Dilatant Dark Fluid
(DDF) proposed by Marco Fedi (2026), *Dilatant Dark Fluid: Toward a Unified
Quantum-Hydrodynamic Origin of Lorentz Invariance, Gravity, and Cosmological
Phenomenology* (SSRN Preprint 7406660).

The framework models spacetime and gravitation as emergent phenomena of a
two-component quantum-hydrodynamic substrate:
1. `Continuous Superfluid Phase (ϕ)`: A coherent BEC supporting quantized vortices
   (matter particles) and circulatory Bernoulli pressure/enthalpy deficits (gravity).
2. `Dispersed Dilatant Phase (φ)`: A heavier dispersed phase exhibiting
   shear-thickening and shear-jamming. In the saturated state, it supports transverse
   phonons propagating at speed `c` (identified with photons).
3. `Constitutive Lorentz Factor`: Moving bodies experience longitudinal sheath
   compression `Λ_∥(v) = γ_φ(v) = 1/√(1 - v²/c²)`, yielding relativistic kinetic energy,
   clock dilation, and the operational Minkowski interval.
4. `Painlevé-Gullstrand River Geometry`: Inflow superflow `v_r = -√(2GM/r)` encodes
   Schwarzschild exterior geometry with acoustic horizon at `r_H = 2GM/c²`, and dipolar
   swirl encodes Kerr-Lense-Thirring dragging.
5. `Galactic Isothermal Regime`: Superfluid isothermal barotrope yields flat rotation
   curves `v_flat = √(q_ρ) * c_ϕ` without dark matter halos.
6. `Decisive Discriminator`: Radiation active gravitational sourcing parameter
   `η_act^γ = 0` in DDF versus `1` in GR.
-/

/-- The two-component Dilatant Dark Fluid substrate parameters. -/
@[blueprint "def:ddf-ddfsubstrate" (title := "ddf: DDFSubstrate")]
structure DDFSubstrate where
  m_phi : ℝ
  m_phi_pos : 0 < m_phi
  m_varphi : ℝ
  m_varphi_pos : 0 < m_varphi
  rho_phi_0 : ℝ
  rho_phi_0_pos : 0 < rho_phi_0
  rho_max_varphi : ℝ
  rho_max_varphi_pos : 0 < rho_max_varphi
  j_min_varphi : ℝ
  j_min_varphi_pos : 0 < j_min_varphi

/-- The transverse phonon propagation speed (emergent speed of light).
    c = 1 / √(ϱ_max^φ * j_min^φ). -/
@[blueprint "def:ddf-ddfsubstrate-c" (title := "ddf: DDFSubstrate.c")]
noncomputable def DDFSubstrate.c (sub : DDFSubstrate) : ℝ :=
  (Real.sqrt (sub.rho_max_varphi * sub.j_min_varphi))⁻¹

/-- The emergent speed of light is strictly positive. -/
lemma DDFSubstrate.c_pos (sub : DDFSubstrate) : 0 < sub.c := by
  dsimp [DDFSubstrate.c]
  apply inv_pos.mpr
  apply Real.sqrt_pos.mpr
  exact mul_pos sub.rho_max_varphi_pos sub.j_min_varphi_pos

/-- Saturated product ϱ_max^φ * j_min^φ is positive. -/
lemma DDFSubstrate.product_pos (sub : DDFSubstrate) :
    0 < sub.rho_max_varphi * sub.j_min_varphi :=
  mul_pos sub.rho_max_varphi_pos sub.j_min_varphi_pos

/-- The squared speed of light matches (ϱ_max * j_min)⁻¹. -/
lemma DDFSubstrate.c_sq (sub : DDFSubstrate) :
    sub.c ^ 2 = (sub.rho_max_varphi * sub.j_min_varphi)⁻¹ := by
  dsimp [DDFSubstrate.c]
  have h_pos := sub.product_pos
  have h_sqrt_pos := Real.sqrt_pos.mpr h_pos
  rw [inv_pow, Real.sq_sqrt (le_of_lt h_pos)]

/-- Quantized circulation quantum of the ϕ superfluid: κ_ϕ = 2πℏ / m_ϕ. -/
@[blueprint "def:ddf-ddfsubstrate-circulationquantum" (title := "ddf: DDFSubstrate.circulationQuantum")]
noncomputable def DDFSubstrate.circulationQuantum (sub : DDFSubstrate) (hbar : ℝ) : ℝ :=
  2 * Real.pi * hbar / sub.m_phi

/-! ## Moving Sheath and Jamming-Based Lorentz Kinematics -/

/-- A massive configuration translating through the dispersed φ background
    at a subluminal relative speed. -/
@[blueprint "def:ddf-movingsheath" (title := "ddf: MovingSheath")]
structure MovingSheath (sub : DDFSubstrate) where
  velocity : ℝ
  velocity_nonneg : 0 ≤ velocity
  subluminal : velocity < sub.c

/-- The speed ratio squared β² = (v / c)². -/
@[blueprint "def:ddf-movingsheath-betasq" (title := "ddf: MovingSheath.betaSq")]
noncomputable def MovingSheath.betaSq {sub : DDFSubstrate} (s : MovingSheath sub) : ℝ :=
  s.velocity ^ 2 / sub.c ^ 2

/-- The factor 1 - v²/c² is strictly positive for subluminal motion. -/
lemma MovingSheath.one_sub_betaSq_pos {sub : DDFSubstrate} (s : MovingSheath sub) :
    0 < 1 - s.betaSq := by
  dsimp [MovingSheath.betaSq]
  have hc := sub.c_pos
  have h_v := s.velocity_nonneg
  have h_sub := s.subluminal
  have h1 : s.velocity ^ 2 < sub.c ^ 2 := by
    nlinarith [h_v, h_sub, hc]
  have h2 : s.velocity ^ 2 / sub.c ^ 2 < 1 := by
    exact (div_lt_one (by nlinarith [hc])).mpr h1
  linarith

/-- The speed-dependent constitutive jamming factor γ_φ(v) = 1 / √(1 - v²/c²). -/
@[blueprint "def:ddf-movingsheath-jammingfactor" (title := "ddf: MovingSheath.jammingFactor")]
noncomputable def MovingSheath.jammingFactor {sub : DDFSubstrate} (s : MovingSheath sub) : ℝ :=
  1 / Real.sqrt (1 - s.betaSq)

/-- The jamming factor is strictly positive. -/
lemma MovingSheath.jammingFactor_pos {sub : DDFSubstrate} (s : MovingSheath sub) :
    0 < s.jammingFactor := by
  dsimp [MovingSheath.jammingFactor]
  apply div_pos (by norm_num)
  exact Real.sqrt_pos.mpr s.one_sub_betaSq_pos

/-- Profile closure theorem: The longitudinal compression scale factor Λ_∥(v)
    satisfying Λ_∥² * (1 - v²/c²) = 1 is uniquely the jamming factor γ_φ(v). -/
theorem profile_closure_jamming_factor {sub : DDFSubstrate} (s : MovingSheath sub)
    (Lambda : ℝ) (h_Lambda_pos : 0 < Lambda)
    (h_closure : Lambda ^ 2 * (1 - s.betaSq) = 1) :
    Lambda = s.jammingFactor := by
  have h_pos := s.one_sub_betaSq_pos
  have h_sqrt_pos := Real.sqrt_pos.mpr h_pos
  have h_div : Lambda ^ 2 = 1 / (1 - s.betaSq) := by
    exact eq_one_div_of_mul_eq_one_left h_closure
  have h_jam_sq : s.jammingFactor ^ 2 = 1 / (1 - s.betaSq) := by
    dsimp [MovingSheath.jammingFactor]
    rw [div_pow, one_pow, Real.sq_sqrt (le_of_lt h_pos)]
  have h_sq_eq : Lambda ^ 2 = s.jammingFactor ^ 2 := by
    rw [h_div, h_jam_sq]
  have h_jam_pos := s.jammingFactor_pos
  nlinarith [h_Lambda_pos, h_jam_pos, h_sq_eq]

/-- Reversible kinetic energy stored in the shear-thickened and compressed sheath:
    K_D(v) = mc²(γ_φ(v) - 1). -/
@[blueprint "def:ddf-movingsheath-kineticenergy" (title := "ddf: MovingSheath.kineticEnergy")]
noncomputable def MovingSheath.kineticEnergy {sub : DDFSubstrate}
    (s : MovingSheath sub) (restMass : ℝ) : ℝ :=
  restMass * sub.c ^ 2 * (s.jammingFactor - 1)

/-- Total material energy E_φ(v) = mc² + K_D(v) = γ_φ(v)mc². -/
theorem MovingSheath.total_energy_eq {sub : DDFSubstrate}
    (s : MovingSheath sub) (restMass : ℝ) :
    restMass * sub.c ^ 2 + s.kineticEnergy restMass =
      s.jammingFactor * restMass * sub.c ^ 2 := by
  dsimp [MovingSheath.kineticEnergy]
  ring

/-- Derivation of the operational Minkowski metric interval:
    From action-derived clock proper time dτ_D = dt / γ_φ(v),
    the invariant interval satisfies c² dτ_D² = c² dt² - (v dt)². -/
theorem material_minkowski_interval {sub : DDFSubstrate} (s : MovingSheath sub)
    (dt : ℝ) (dtau : ℝ) (h_dtau : dtau = dt / s.jammingFactor) :
    sub.c ^ 2 * dtau ^ 2 = sub.c ^ 2 * dt ^ 2 - (s.velocity * dt) ^ 2 := by
  have h_pos := s.one_sub_betaSq_pos
  have h_jam_sq : s.jammingFactor ^ 2 = 1 / (1 - s.betaSq) := by
    dsimp [MovingSheath.jammingFactor]
    rw [div_pow, one_pow, Real.sq_sqrt (le_of_lt h_pos)]
  have h_c_pos := sub.c_pos
  have h_c_sq_pos : 0 < sub.c ^ 2 := by nlinarith [h_c_pos]
  have h_jam_pos := s.jammingFactor_pos
  have h_dtau_sq : dtau ^ 2 = dt ^ 2 * (1 - s.betaSq) := by
    rw [h_dtau, div_pow]
    have h_inv : (s.jammingFactor ^ 2)⁻¹ = 1 - s.betaSq := by
      rw [h_jam_sq, inv_div, div_one]
    calc
      dt ^ 2 / s.jammingFactor ^ 2 = dt ^ 2 * (s.jammingFactor ^ 2)⁻¹ := by ring
      _ = dt ^ 2 * (1 - s.betaSq) := by rw [h_inv]
  dsimp [MovingSheath.betaSq] at h_dtau_sq
  calc
    sub.c ^ 2 * dtau ^ 2 = sub.c ^ 2 * (dt ^ 2 * (1 - s.velocity ^ 2 / sub.c ^ 2)) := by
      rw [h_dtau_sq]
    _ = sub.c ^ 2 * dt ^ 2 - (s.velocity * dt) ^ 2 := by
      have h_cancel : sub.c ^ 2 * (dt ^ 2 * (s.velocity ^ 2 / sub.c ^ 2)) = (s.velocity * dt) ^ 2 := by
        calc
          sub.c ^ 2 * (dt ^ 2 * (s.velocity ^ 2 / sub.c ^ 2))
            = (sub.c ^ 2 / sub.c ^ 2) * (dt ^ 2 * s.velocity ^ 2) := by ring
          _ = 1 * (dt ^ 2 * s.velocity ^ 2) := by
            rw [div_self (ne_of_gt h_c_sq_pos)]
          _ = (s.velocity * dt) ^ 2 := by ring
      calc
        sub.c ^ 2 * (dt ^ 2 * (1 - s.velocity ^ 2 / sub.c ^ 2))
          = sub.c ^ 2 * dt ^ 2 - sub.c ^ 2 * (dt ^ 2 * (s.velocity ^ 2 / sub.c ^ 2)) := by ring
        _ = sub.c ^ 2 * dt ^ 2 - (s.velocity * dt) ^ 2 := by rw [h_cancel]

/-! ## Superfluid Bernoulli Gravity & Painlevé-Gullstrand River Geometry -/

/-- A stationary, spherically symmetric exterior river flow generated by
    the coarse-grained persistent quantized-vortex population of mass M. -/
@[blueprint "def:ddf-riverexterior" (title := "ddf: RiverExterior")]
structure RiverExterior (sub : DDFSubstrate) where
  G_phi : ℝ
  G_phi_pos : 0 < G_phi
  sourceMass : ℝ
  sourceMass_pos : 0 < sourceMass

/-- Radial river superflow velocity: v_ϕ(r) = -√(2 G_ϕ M / r). -/
@[blueprint "def:ddf-riverexterior-velocity" (title := "ddf: RiverExterior.velocity")]
noncomputable def RiverExterior.velocity {sub : DDFSubstrate}
    (re : RiverExterior sub) (r : ℝ) : ℝ :=
  - Real.sqrt (2 * re.G_phi * re.sourceMass / r)

/-- Bernoulli enthalpy potential: Φ_ϕ = - |v_ϕ|² / 2. -/
@[blueprint "def:ddf-riverexterior-bernoullipotential" (title := "ddf: RiverExterior.bernoulliPotential")]
noncomputable def RiverExterior.bernoulliPotential {sub : DDFSubstrate}
    (re : RiverExterior sub) (r : ℝ) : ℝ :=
  - ((re.velocity r) ^ 2 / 2)

/-- The Bernoulli first integral recovers the Newtonian gravitational potential:
    Φ_ϕ(r) = - G_ϕ M / r. -/
theorem RiverExterior.bernoulli_potential_eq {sub : DDFSubstrate}
    (re : RiverExterior sub) (r : ℝ) (hr : 0 < r) :
    re.bernoulliPotential r = - (re.G_phi * re.sourceMass / r) := by
  dsimp [RiverExterior.bernoulliPotential, RiverExterior.velocity]
  have h_arg_pos : 0 < 2 * re.G_phi * re.sourceMass / r := by
    apply div_pos
    · have h1 := re.G_phi_pos
      have h2 := re.sourceMass_pos
      nlinarith
    · exact hr
  have h_sq : (- Real.sqrt (2 * re.G_phi * re.sourceMass / r)) ^ 2 =
      2 * re.G_phi * re.sourceMass / r := by
    rw [neg_sq, Real.sq_sqrt (le_of_lt h_arg_pos)]
  rw [h_sq]
  ring

/-- Acoustic horizon radius where the river inflow velocity matches the transverse
    wave speed c: r_H = 2 G_ϕ M / c². -/
@[blueprint "def:ddf-riverexterior-horizonradius" (title := "ddf: RiverExterior.horizonRadius")]
noncomputable def RiverExterior.horizonRadius {sub : DDFSubstrate}
    (re : RiverExterior sub) : ℝ :=
  2 * re.G_phi * re.sourceMass / sub.c ^ 2

/-- The acoustic event horizon radius is strictly positive. -/
lemma RiverExterior.horizonRadius_pos {sub : DDFSubstrate}
    (re : RiverExterior sub) : 0 < re.horizonRadius := by
  dsimp [RiverExterior.horizonRadius]
  apply div_pos
  · have h1 := re.G_phi_pos
    have h2 := re.sourceMass_pos
    nlinarith
  · have hc := sub.c_pos
    nlinarith

/-- At the acoustic horizon r = r_H, the river inflow speed equals c:
    v_ϕ(r_H) = -c. -/
theorem RiverExterior.horizon_velocity_matches_c {sub : DDFSubstrate}
    (re : RiverExterior sub) :
    re.velocity re.horizonRadius = - sub.c := by
  dsimp [RiverExterior.velocity, RiverExterior.horizonRadius]
  have h_c_pos := sub.c_pos
  have h_num_pos : 0 < 2 * re.G_phi * re.sourceMass := by
    have h1 := re.G_phi_pos
    have h2 := re.sourceMass_pos
    nlinarith
  have h_quot : (2 * re.G_phi * re.sourceMass) / (2 * re.G_phi * re.sourceMass / sub.c ^ 2) = sub.c ^ 2 := by
    rw [div_div_eq_mul_div, mul_comm, mul_div_assoc, div_self (ne_of_gt h_num_pos), mul_one]
  rw [h_quot, Real.sqrt_sq (le_of_lt h_c_pos)]

/-- Leading dipolar swirl velocity encoding the Kerr/Lense-Thirring frame dragging:
    v_ϕ,swirl(r) = (2 G_ϕ J) / (c² r²). -/
@[blueprint "def:ddf-riverexterior-swirlvelocity" (title := "ddf: RiverExterior.swirlVelocity")]
noncomputable def RiverExterior.swirlVelocity {sub : DDFSubstrate}
    (re : RiverExterior sub) (angularMomentum : ℝ) (r : ℝ) : ℝ :=
  2 * re.G_phi * angularMomentum / (sub.c ^ 2 * r ^ 2)

/-! ## Galactic Dynamics & MOND-like Isothermal Profiles -/

/-- Parameters for the isothermal regime of the ϕ superfluid in low-acceleration
    outer galactic regions (|g_ϕ| ≲ a_iso). -/
@[blueprint "def:ddf-isothermalgalacticregime" (title := "ddf: IsothermalGalacticRegime")]
structure IsothermalGalacticRegime (sub : DDFSubstrate) where
  c_phi : ℝ
  c_phi_pos : 0 < c_phi
  q_rho : ℝ
  q_rho_pos : 0 < q_rho
  a_iso : ℝ
  a_iso_pos : 0 < a_iso

/-- Asymptotic flat galactic orbital speed: v_flat = √(q_ρ) * c_ϕ. -/
@[blueprint "def:ddf-isothermalgalacticregime-v-flat" (title := "ddf: IsothermalGalacticRegime.v_flat")]
noncomputable def IsothermalGalacticRegime.v_flat {sub : DDFSubstrate}
    (reg : IsothermalGalacticRegime sub) : ℝ :=
  Real.sqrt reg.q_rho * reg.c_phi

/-- The flat rotation speed is strictly positive. -/
lemma IsothermalGalacticRegime.v_flat_pos {sub : DDFSubstrate}
    (reg : IsothermalGalacticRegime sub) : 0 < reg.v_flat := by
  dsimp [IsothermalGalacticRegime.v_flat]
  exact mul_pos (Real.sqrt_pos.mpr reg.q_rho_pos) reg.c_phi_pos

/-- For the standard isothermal sphere benchmark q_ρ = 2, the plateau velocity
    is v_flat = √2 * c_ϕ. -/
theorem isothermal_sphere_flat_velocity {sub : DDFSubstrate}
    (reg : IsothermalGalacticRegime sub) (h_sphere : reg.q_rho = 2) :
    reg.v_flat = Real.sqrt 2 * reg.c_phi := by
  dsimp [IsothermalGalacticRegime.v_flat]
  rw [h_sphere]

/-- The squared flat rotation velocity satisfies v_flat² = q_ρ * c_ϕ². -/
theorem IsothermalGalacticRegime.v_flat_sq {sub : DDFSubstrate}
    (reg : IsothermalGalacticRegime sub) :
    reg.v_flat ^ 2 = reg.q_rho * reg.c_phi ^ 2 := by
  dsimp [IsothermalGalacticRegime.v_flat]
  rw [mul_pow, Real.sq_sqrt (le_of_lt reg.q_rho_pos)]

/-! ## Experimental Discriminators: Active Photon Sourcing -/

/-- Active gravitational sourcing hypothesis parameter for freely propagating radiation:
    - `generalRelativity`: η_act^γ = 1 (radiation curves spacetime)
    - `dilatantDarkFluid`: η_act^γ = 0 (gravity is solely vortex Bernoulli pressure deficits). -/
@[blueprint "def:ddf-activeradiationsourcing" (title := "ddf: ActiveRadiationSourcing")]
inductive ActiveRadiationSourcing
  | generalRelativity
  | dilatantDarkFluid
  deriving DecidableEq, Repr

/-- Sourcing coupling constant η_act^γ. -/
@[blueprint "def:ddf-activeradiationsourcing-eta" (title := "ddf: ActiveRadiationSourcing.eta")]
def ActiveRadiationSourcing.eta : ActiveRadiationSourcing → ℝ
  | ActiveRadiationSourcing.generalRelativity => 1
  | ActiveRadiationSourcing.dilatantDarkFluid => 0

/-- Mutual gravitational deflection angle between two non-co-propagating laser beams
    with minimum lateral separation b and pulse/beam energy E:
    α_1←2 = η_act^γ * (K * G * E / (c⁴ * b)). -/
@[blueprint "def:ddf-mutualphotondeflection" (title := "ddf: mutualPhotonDeflection")]
noncomputable def mutualPhotonDeflection (model : ActiveRadiationSourcing)
    (G c beamEnergy impactParameter kernel : ℝ) : ℝ :=
  model.eta * (kernel * G * beamEnergy / (c ^ 4 * impactParameter))

/-- DDF Discriminator Theorem: In the DDF framework, freely propagating on-shell photons
    carry zero active Bernoulli source charge (η_act^γ = 0), predicting an exact
    null mutual gravitational deflection. -/
theorem ddf_photon_deflection_null (G c beamEnergy impactParameter kernel : ℝ) :
    mutualPhotonDeflection ActiveRadiationSourcing.dilatantDarkFluid G c beamEnergy impactParameter kernel = 0 := by
  dsimp [mutualPhotonDeflection, ActiveRadiationSourcing.eta]
  ring

/-- GR comparison: General Relativity predicts a non-zero mutual gravitational deflection
    scaling as (kernel * G * E) / (c⁴ * b). -/
theorem gr_photon_deflection_active (G c beamEnergy impactParameter kernel : ℝ) :
    mutualPhotonDeflection ActiveRadiationSourcing.generalRelativity G c beamEnergy impactParameter kernel =
      kernel * G * beamEnergy / (c ^ 4 * impactParameter) := by
  dsimp [mutualPhotonDeflection, ActiveRadiationSourcing.eta]
  ring

/-! ## Madelung Quantum Hydrodynamics, Quantized Vortex Circulation, & Plaquette Holonomy

Formalizes the Madelung amplitude-phase decomposition of a complex superfluid
order parameter `ψ : (Fin 3 → ℝ) → ℂ`, the regularized Bohm quantum potential,
continuous circulation quantization around a vortex of integer winding `n : ℤ`,
and discrete 2D lattice plaquette coboundary and branch-cut syndrome identities.

Note: These theorems check the mathematical consequences of the Madelung
decomposition and circulation integral; they do not establish that a physical
spacecraft can generate propellantless thrust from vacuum phase slips.
-/

/-- Three-component real spatial coordinate vector (`Fin 3 → ℝ`). -/
@[blueprint "def:signals-ddf-vec3"
  (title := "DDF three-dimensional coordinate vector")
  (statement := /-- A spatial coordinate in the DDF substrate is represented by $\operatorname{Fin}(3)\to\mathbb R$. -/)]
abbrev DDFVec3 := Fin 3 → ℝ

/-- Madelung number/probability density `ρ(x) = |ψ(x)|²` of the complex wavefunction. -/
@[blueprint "def:signals-madelung-density"
  (title := "Madelung condensate density")
  (statement := /-- For a complex order parameter $\psi:\mathbb R^3\to\mathbb C$, the Madelung
    density is $\rho(\mathbf x)=|\psi(\mathbf x)|^2$. -/)]
noncomputable def madelungDensity (ψ : DDFVec3 → ℂ) (x : DDFVec3) : ℝ :=
  Complex.normSq (ψ x)

/-- Madelung density is everywhere nonnegative. -/
@[blueprint "lem:signals-madelung-density-nonneg"
  (title := "Nonnegativity of Madelung density")
  (statement := /-- For every point $\mathbf x$, $\rho(\mathbf x)=|\psi(\mathbf x)|^2\ge 0$. -/)
  (proof := /-- Apply \texttt{Complex.normSq\_nonneg}. -/)
  (latexEnv := "lemma")]
lemma madelungDensity_nonneg (ψ : DDFVec3 → ℂ) (x : DDFVec3) :
    0 ≤ madelungDensity ψ x :=
  Complex.normSq_nonneg (ψ x)

/-- Square-root amplitude `√ρ(x) = √(|ψ(x)|²)` of the Madelung wavefunction. -/
@[blueprint "def:signals-madelung-amplitude"
  (title := "Madelung square-root amplitude")
  (statement := /-- The real amplitude of the condensate wavefunction is
    $\sqrt{\rho(\mathbf x)}=\sqrt{|\psi(\mathbf x)|^2}$. -/)]
noncomputable def madelungAmplitude (ψ : DDFVec3 → ℂ) (x : DDFVec3) : ℝ :=
  Real.sqrt (madelungDensity ψ x)

/-- Principal quantum phase `S(x) = arg(ψ(x))`. -/
@[blueprint "def:signals-madelung-phase"
  (title := "Principal Madelung quantum phase")
  (statement := /-- The principal quantum phase of $\psi$ is $S(\mathbf x)=\arg(\psi(\mathbf x))$. -/)]
noncomputable def madelungPhase (ψ : DDFVec3 → ℂ) (x : DDFVec3) : ℝ :=
  Complex.arg (ψ x)

/-- Regularized Bohm quantum potential `Q(x) = -(ℏ² / (2 m)) * (∇²√ρ(x) / √ρ(x))`,
parameterized by the supplied spatial Laplacian `laplacian_sqrt_rho` at non-core points. -/
@[blueprint "def:signals-bohm-quantum-potential"
  (title := "Regularized Bohm quantum potential")
  (statement := /-- Outside vortex cores ($\rho(\mathbf x)>0$), given the spatial Laplacian
    $\Delta\sqrt{\rho}(\mathbf x)$, the Bohm quantum potential is
    $Q(\mathbf x)=-\frac{\hbar^2}{2m}\frac{\Delta\sqrt{\rho}(\mathbf x)}{\sqrt{\rho(\mathbf x)}}$. -/)]
noncomputable def bohmQuantumPotential
    (m_DDF hbar : ℝ) (ψ : DDFVec3 → ℂ) (laplacian_sqrt_rho : DDFVec3 → ℝ) (x : DDFVec3) : ℝ :=
  - (hbar ^ 2 / (2 * m_DDF)) * (laplacian_sqrt_rho x) / (madelungAmplitude ψ x)

/-- Superfluid velocity field `v(x) = (ℏ / m) • ∇S(x)` outside vortex cores. -/
@[blueprint "def:signals-superfluid-velocity"
  (title := "Madelung superfluid velocity field")
  (statement := /-- Given the phase gradient $\nabla S(\mathbf x)$, the superfluid velocity is
    $\mathbf v(\mathbf x)=\frac{\hbar}{m}\nabla S(\mathbf x)$. -/)]
noncomputable def superfluidVelocity
    (m_DDF hbar : ℝ) (grad_S : DDFVec3 → DDFVec3) (x : DDFVec3) : DDFVec3 :=
  (hbar / m_DDF) • (grad_S x)

/-- Azimuthal superfluid velocity `v_θ = (ℏ / m) * (n / R)` along a circular contour
of radius `R` enclosing a vortex defect of integer winding number `n : ℤ`. -/
@[blueprint "def:signals-vortex-tangential-velocity"
  (title := "Azimuthal vortex tangential velocity")
  (statement := /-- Along a circle of radius $R$ enclosing a vortex of integer winding number
    $n\in\mathbb Z$, the tangential superfluid velocity is $v_\theta=\frac{\hbar}{m}\frac{n}{R}$. -/)]
noncomputable def vortexTangentialVelocity (m_DDF hbar : ℝ) (n : ℤ) (R : ℝ) (_θ : ℝ) : ℝ :=
  (hbar / m_DDF) * ((n : ℝ) / R)

/-- Continuous circulation quantization: integrating `v_θ(θ) * R` around `θ ∈ [0, 2π]`
for any non-zero radius `R ≠ 0` yields `n * (2π ℏ / m_DDF)`. -/
@[blueprint "thm:signals-quantized-vortex-circulation"
  (title := "Quantized superfluid circulation around a phase-slip vortex")
  (statement := /-- For any $R\ne 0$ and winding number $n\in\mathbb Z$, integrating
    $v_\theta(\theta)\,R$ over $\theta\in[0,2\pi]$ yields the quantized circulation
    $n\,\frac{2\pi\hbar}{m}$. -/)
  (proof := /-- Integrate the constant azimuthal integrand over $[0,2\pi]$ and cancel $R\ne 0$. -/)]
theorem quantized_vortex_circulation (m_DDF hbar R : ℝ) (hR : R ≠ 0) (n : ℤ) :
    ∫ θ in (0 : ℝ)..(2 * Real.pi), (vortexTangentialVelocity m_DDF hbar n R θ * R) =
      (n : ℝ) * (2 * Real.pi * hbar / m_DDF) := by
  unfold vortexTangentialVelocity
  rw [intervalIntegral.integral_const]
  simp only [sub_zero, smul_eq_mul]
  field_simp [hR]

/-- For a `DDFSubstrate`, the circular contour integral around a vortex of winding `n`
equals `(n : ℝ) * sub.circulationQuantum hbar`. -/
@[blueprint "thm:signals-ddf-substrate-circulation-eq"
  (title := "DDF substrate circulation quantum match")
  (statement := /-- Around a $\phi$-condensate vortex of winding $n$, the contour circulation equals
    $n\,\kappa_\phi=n\,\frac{2\pi\hbar}{m_\phi}$. -/)
  (proof := /-- Specialize \texttt{quantized\_vortex\_circulation} to $m_\phi$. -/)]
theorem DDFSubstrate.quantized_vortex_circulation_eq
    (sub : DDFSubstrate) (hbar R : ℝ) (hR : R ≠ 0) (n : ℤ) :
    ∫ θ in (0 : ℝ)..(2 * Real.pi), (vortexTangentialVelocity sub.m_phi hbar n R θ * R) =
      (n : ℝ) * sub.circulationQuantum hbar := by
  rw [quantized_vortex_circulation sub.m_phi hbar R hR n]
  rfl

/-- Discrete 2D plaquette coboundary identity (`δ¹ ∘ δ⁰ = 0`): for single-valued
lattice site phases `S00, S10, S11, S01`, the oriented sum of link phase differences
around the closed unit plaquette vanishes identically. -/
@[blueprint "thm:signals-plaquette-coboundary-zero"
  (title := "Discrete plaquette coboundary vanishes without branch cuts")
  (statement := /-- For single-valued lattice phases $S_{00},S_{10},S_{11},S_{01}$, the oriented
    plaquette sum $(S_{10}-S_{00})+(S_{11}-S_{10})+(S_{01}-S_{11})+(S_{00}-S_{01})=0$. -/)
  (proof := /-- Telescope the four oriented link differences by ring algebra. -/)]
theorem plaquette_coboundary_zero (S00 S10 S11 S01 : ℝ) :
    let e_bottom := S10 - S00
    let e_right  := S11 - S10
    let e_top    := S01 - S11
    let e_left   := S00 - S01
    e_bottom + e_right + e_top + e_left = 0 := by
  intro e_bottom e_right e_top e_left
  ring

/-- Discrete plaquette phase-slip syndrome: when a `2π * n` branch cut crosses
one link of the plaquette, the oriented loop sum extracts the exact quantized
vortex charge `(n : ℝ) * (2 * π)`. -/
@[blueprint "thm:signals-plaquette-phase-slip-syndrome"
  (title := "Discrete plaquette syndrome extracts 2πn branch jump")
  (statement := /-- When a branch jump $2\pi n$ crosses one link of a plaquette, the oriented
    loop coboundary sum equals $2\pi n$. -/)
  (proof := /-- Telescope the site phases and retain the $2\pi n$ branch term. -/)]
theorem plaquette_phase_slip_syndrome (S00 S10 S11 S01 : ℝ) (n : ℤ) :
    let e_bottom := S10 - S00
    let e_right  := S11 - S10
    let e_top    := (S01 - S11) + (n : ℝ) * (2 * Real.pi)
    let e_left   := S00 - S01
    e_bottom + e_right + e_top + e_left = (n : ℝ) * (2 * Real.pi) := by
  intro e_bottom e_right e_top e_left
  ring

/-! ## Bogoliubov Quasiparticle Spectrum & Landau Critical Velocity

Models the Bogoliubov dispersion relation `(ε(p)/p)² = c_s² + (p/(2m))²` and
the Galilean moving-frame excitation energy `ΔE = ε(p) - p * v`.
- Below the Landau critical velocity (`v < v_c = c_s`), every excitation with
  `ε(p) ≥ v_c * p` and `p > 0` has strictly positive moving-frame energy (`ΔE > 0`),
  forbidding spontaneous dissipative excitation.
- Above `v_c` (`v > v_c`), acoustic excitations at `ε(p) = v_c * p` have negative
  moving-frame energy (`ΔE < 0`), marking the onset of superfluid drag and vortex
  nucleation. Producing net forward propulsion requires external work input.
-/

/-- Squared Bogoliubov excitation phase velocity `(ε(p) / p)² = c_s² + (p / (2m))²`. -/
@[blueprint "def:signals-bogoliubov-phase-vel-sq"
  (title := "Squared Bogoliubov excitation phase velocity")
  (statement := /-- For sound speed $c_s$, boson mass $m$, and momentum $p$, the squared
    quasiparticle phase velocity is $(\epsilon(p)/p)^2=c_s^2+(p/(2m))^2$. -/)]
noncomputable def bogoliubovPhaseVelSq (c_s m p : ℝ) : ℝ :=
  c_s ^ 2 + (p / (2 * m)) ^ 2

/-- Galilean moving-frame excitation energy `ΔE = ε(p) - p * v`. -/
@[blueprint "def:signals-moving-frame-excitation-energy"
  (title := "Galilean moving-frame excitation energy")
  (statement := /-- An excitation of energy $\epsilon_p$ and momentum $p$ in a fluid moving at
    speed $v$ has moving-frame energy $\Delta E=\epsilon_p-p v$. -/)]
def movingFrameExcitationEnergy (ε_p p v : ℝ) : ℝ :=
  ε_p - p * v

/-- Landau critical velocity bound: for any momentum `p`, the squared Bogoliubov
phase velocity is bounded below by the squared Bogoliubov sound speed `c_s²`. -/
@[blueprint "thm:signals-bogoliubov-landau-bound"
  (title := "Landau critical velocity bound for Bogoliubov excitations")
  (statement := /-- For all $c_s,m,p\in\mathbb R$, $c_s^2\le c_s^2+(p/(2m))^2$, so the minimum
    excitation phase speed occurs at the acoustic limit $v_c=c_s$. -/)
  (proof := /-- Add the nonnegative square $(p/(2m))^2\ge 0$ to $c_s^2$. -/)]
theorem bogoliubov_phase_velocity_sq_ge_cs_sq (c_s m p : ℝ) :
    c_s ^ 2 ≤ bogoliubovPhaseVelSq c_s m p := by
  unfold bogoliubovPhaseVelSq
  linarith [sq_nonneg (p / (2 * m))]

/-- Subcritical superfluidity (zero spontaneous dissipation): when `v < v_c` and
`v_c * p ≤ ε_p` for `0 < p`, the moving-frame excitation energy is strictly positive. -/
@[blueprint "thm:signals-subcritical-no-dissipation"
  (title := "Subcritical superflow forbids spontaneous excitation")
  (statement := /-- If $p>0$, $v<v_c$, and $\epsilon_p\ge v_c p$, then $\Delta E=\epsilon_p-p v>0$. -/)
  (proof := /-- From $v<v_c$ and $p>0$, $p v<v_c p\le\epsilon_p$. -/)]
theorem subcritical_no_dissipation (v v_c p ε_p : ℝ)
    (hp : 0 < p) (h_sub : v < v_c) (h_spectrum : v_c * p ≤ ε_p) :
    0 < movingFrameExcitationEnergy ε_p p v := by
  unfold movingFrameExcitationEnergy
  nlinarith

/-- Supercritical excitation onset: when `v_c < v` and `ε_p = v_c * p` for `0 < p`,
the moving-frame excitation energy becomes strictly negative (`ΔE < 0`). -/
@[blueprint "thm:signals-supercritical-excitation-onset"
  (title := "Supercritical flow triggers negative-energy acoustic excitations")
  (statement := /-- If $p>0$, $v_c<v$, and $\epsilon_p=v_c p$, then $\Delta E=\epsilon_p-p v<0$,
    marking the onset of vortex nucleation and superfluid drag. -/)
  (proof := /-- Substitute $\epsilon_p=v_c p$ and factor $p(v_c-v)<0$. -/)]
theorem supercritical_excitation_onset (v v_c p ε_p : ℝ)
    (hp : 0 < p) (h_super : v_c < v) (h_acoustic : ε_p = v_c * p) :
    movingFrameExcitationEnergy ε_p p v < 0 := by
  unfold movingFrameExcitationEnergy
  nlinarith

/-! ## Plücker Sink-Flux Superposition, DDF Shear-Jamming Duality, & Anosov Symplectic Invariance

Formalizes and critiques the mathematical connections proposed in
`data/chats/Google-Search_I've-discovered-a-remarkable-identity-the-sum-of-two-slit-channel-weights,-$w_A-+-w_B$,-precisely-equals-a-specific-Plü_20261024-0322.md`
(lines 6--228):
1. **Slit Channel Weights as Hydrodynamic Sink Fluxes / Coupled $(\phi, \varphi)$ Bosonic Sectors**:
   The uncrossed channel weights $Q_A(M) = \Delta_{01}(M)\Delta_{23}(M)$ and
   $Q_B(M) = \Delta_{03}(M)\Delta_{12}(M)$ sum to the crossing Plücker product
   $Q_A(M) + Q_B(M) = \Delta_{02}(M)\Delta_{13}(M)$, while their half-difference
   $(Q_A(M) - Q_B(M))/2$ is the Plücker barycentric parallel-axis shift $d_{\mathrm{bary}}(M)$.
2. **Symmetric Zero-Shear / Zero-Jamming Limit & Critique of Unphased vs. Phased Error**:
   At zero relative shear speed ($v = 0$), the DDF jamming factor is $\gamma_\varphi(0) = 1$
   and the reversible shear-jamming kinetic energy vanishes ($K_D(0) = 0$).
   *Critique 1*: At the symmetric point ($Q_A = Q_B = 1$, $d_{\mathrm{bary}} = 0$),
   the unphased positive-Grassmannian sum $Q_A + Q_B = 2$ does **not** have zero
   relative error against the Fraunhofer peak ($4 I_0$): it has a $50\%$ ($1/2$) error
   (`gr24UnphasedDoubleSlit_onAxis_relative_error_half`), whereas the phased
   $Gr(2,4)$ / complex $Gr_{\mathbb{C}}(2,4)$ / Huygens--Steiner model has zero error.
3. **DDF Shear-Jamming Duality, Power-Law Bounds, and Explicit Substrate Parameter Inversion**:
   Identifying the reduced shear speed $\beta = v/c \in [0, 1)$ with $|d_{\mathrm{bary}}|$
   makes the optical visibility the reciprocal of the DDF jamming factor,
   $\mathcal{V} = \sqrt{1 - \beta^2} = \gamma_\varphi(v)^{-1}$. The on-axis relative
   predictive error equals $\varepsilon = \frac{1 - \gamma_\varphi(v)^{-1}}{2} = \frac{K_D(v)}{2 E_\varphi(v)}$,
   satisfies the tight quadratic power-law bounds $\frac{d_{\mathrm{bary}}^2}{4} \le \varepsilon \le \frac{d_{\mathrm{bary}}^2}{2}$,
   and admits exact algebraic inversion $\mathcal{V} = 1 - 2\varepsilon$,
   $\gamma_\varphi = (1 - 2\varepsilon)^{-1}$, and $\beta^2 = d_{\mathrm{bary}}^2 = 4\varepsilon(1 - \varepsilon)$.
4. **Anosov Hyperbolic Tangent-Flow Invariance & Critique of Non-Symplectic Jamming**:
   Under a 2D symplectic Anosov hyperbolic stretch $A_{\mathrm{Anosov}}(\lambda, t) = \operatorname{diag}(e^{\lambda t}, e^{-\lambda t})$
   ($\det = 1$), all $2 \times 2$ Plücker minors, sink fluxes, and $d_{\mathrm{bary}}(M)$
   are exact dynamical invariants. *Critique 2*: Under a non-symplectic compressive
   jamming deformation $\operatorname{diag}(e^{\lambda_1 t}, e^{\lambda_2 t})$ with
   $\lambda_1 + \lambda_2 \neq 0$, quadratic Plücker products scale by $e^{2(\lambda_1 + \lambda_2)t}$.
5. **Differential Vortex Circulation & Gravitomagnetic Swirl**:
   When two sinks carry quantized $\phi$-superfluid vortex charges $\ell_1, \ell_2 \in \mathbb{Z}$,
   the normalized differential circulation $(\Gamma(\ell_2) - \Gamma(\ell_1)) / \kappa_\phi = \ell_2 - \ell_1 = \Delta\ell$
   governs the quadratic Wigner rotational phase-space error, which vanishes at the
   irrotational symmetric point $\ell_1 = \ell_2$.
-/

/-- First localized hydrodynamic sink flux / uncrossed Plücker channel weight
$Q_A(M) = \Delta_{01}(M)\Delta_{23}(M)$ on $Gr(2,4)$. -/
@[blueprint "def:signals-ddf-plucker-sink-flux-a"
  (title := "First Plücker hydrodynamic sink flux Q_A(M)")
  (statement := /-- For $M\in\mathbb R^{2\times 4}$, define the first uncrossed channel/sink
    flux $Q_A(M)=\Delta_{01}(M)\Delta_{23}(M)$. -/)]
def pluckerSinkFluxA (M : Matrix (Fin 2) (Fin 4) ℝ) : ℝ :=
  twoRowMinor M 0 1 * twoRowMinor M 2 3

/-- Second localized hydrodynamic sink flux / uncrossed Plücker channel weight
$Q_B(M) = \Delta_{03}(M)\Delta_{12}(M)$ on $Gr(2,4)$. -/
@[blueprint "def:signals-ddf-plucker-sink-flux-b"
  (title := "Second Plücker hydrodynamic sink flux Q_B(M)")
  (statement := /-- For $M\in\mathbb R^{2\times 4}$, define the second uncrossed channel/sink
    flux $Q_B(M)=\Delta_{03}(M)\Delta_{12}(M)$. -/)]
def pluckerSinkFluxB (M : Matrix (Fin 2) (Fin 4) ℝ) : ℝ :=
  twoRowMinor M 0 3 * twoRowMinor M 1 2

/-- Total two-sink volume flux / coupled $(\phi, \varphi)$ sector sum
$Q_{\mathrm{tot}}(M) = Q_A(M) + Q_B(M)$ Equals the crossing Plücker product
$\Delta_{02}(M)\Delta_{13}(M)$, while the half-difference $(Q_A(M) - Q_B(M))/2$
equals the Plücker barycentric parallel-axis shift $d_{\mathrm{bary}}(M)$. -/
@[blueprint "thm:signals-ddf-plucker-sink-flux-conservation"
  (title := "Plücker two-sink flux conservation and barycentric shear asymmetry")
  (statement := /-- For any $M\in\mathbb R^{2\times 4}$,
    $Q_A(M)+Q_B(M)=\Delta_{02}(M)\Delta_{13}(M)$ and
    $(Q_A(M)-Q_B(M))/2 = d_{\mathrm{bary}}(M)$. -/)
  (proof := /-- Apply \texttt{gr24\_channel\_sum\_eq\_crossing} for the sum and unfold
    \texttt{gr24BarycentricShift} for the half-difference. -/)]
theorem pluckerSinkFlux_conservation_and_asymmetry (M : Matrix (Fin 2) (Fin 4) ℝ) :
    pluckerSinkFluxA M + pluckerSinkFluxB M = twoRowMinor M 0 2 * twoRowMinor M 1 3 ∧
      (pluckerSinkFluxA M - pluckerSinkFluxB M) / 2 = gr24BarycentricShift M :=
  ⟨gr24_channel_sum_eq_crossing M, rfl⟩

/-- **Zero-Shear / Zero-Jamming Limit of a DDF Moving Sheath**:
When the relative shear speed vanishes ($v = 0$), the reduced speed squared is
$\beta^2 = 0$, the constitutive jamming factor is $\gamma_\varphi(0) = 1$, and
the reversible shear-jamming kinetic energy vanishes ($K_D(0) = 0$). -/
@[blueprint "thm:signals-ddf-zero-shear-no-jamming"
  (title := "DDF zero-shear limit gives unit jamming factor γ_φ(0) = 1 and zero kinetic energy")
  (statement := /-- If $s.\mathrm{velocity}=0$, then $s.\mathrm{betaSq}=0$,
    $s.\mathrm{jammingFactor}=1$, and $s.\mathrm{kineticEnergy}(m)=0$. -/)
  (proof := /-- Substitute $v=0$ into \texttt{betaSq}, \texttt{jammingFactor}, and
    \texttt{kineticEnergy}, then simplify $\sqrt{1}=1$. -/)]
theorem MovingSheath.zero_shear_no_jamming {sub : DDFSubstrate}
    (s : MovingSheath sub) (h_zero : s.velocity = 0) (restMass : ℝ) :
    s.betaSq = 0 ∧ s.jammingFactor = 1 ∧ s.kineticEnergy restMass = 0 := by
  have h_beta : s.betaSq = 0 := by
    unfold MovingSheath.betaSq
    rw [h_zero]
    simp
  have h_jam : s.jammingFactor = 1 := by
    unfold MovingSheath.jammingFactor
    rw [h_beta]
    simp
  have h_kin : s.kineticEnergy restMass = 0 := by
    unfold MovingSheath.kineticEnergy
    rw [h_jam]
    ring
  exact ⟨h_beta, h_jam, h_kin⟩

/-- Coherence visibility dual to a DDF moving sheath:
$\mathcal{V}(s) = \sqrt{1 - \beta^2} = \sqrt{1 - (v/c)^2}$. -/
@[blueprint "def:signals-ddf-sheath-coherence-visibility"
  (title := "Coherence visibility dual to a DDF moving sheath")
  (statement := /-- For a subluminal sheath $s$, define the dual coherence visibility
    $\mathcal{V}(s)=\sqrt{1-s.\mathrm{betaSq}}=\sqrt{1-(v/c)^2}$. -/)]
noncomputable def MovingSheath.coherenceVisibility {sub : DDFSubstrate}
    (s : MovingSheath sub) : ℝ :=
  Real.sqrt (1 - s.betaSq)

/-- **DDF Shear-Jamming / Coherence Complementarity Duality**:
For any subluminal `MovingSheath`, the dual visibility $\mathcal{V}(s) = \sqrt{1 - \beta^2}$
is the exact reciprocal of the DDF constitutive jamming factor $\gamma_\varphi(v)$,
and the reduced shear ratio squared $\beta^2 = (v/c)^2$ and squared visibility
satisfy the Pythagorean complementarity identity $\beta^2 + \mathcal{V}(s)^2 = 1$. -/
@[blueprint "thm:signals-ddf-sheath-visibility-jamming-duality"
  (title := "Reciprocal duality between DDF jamming factor γ_φ(v) and coherence visibility V")
  (statement := /-- For any subluminal sheath $s$,
    $\mathcal{V}(s) = s.\mathrm{jammingFactor}^{-1}$,
    $s.\mathrm{jammingFactor}\cdot\mathcal{V}(s)=1$, and
    $s.\mathrm{betaSq} + \mathcal{V}(s)^2 = 1$. -/)
  (proof := /-- Unfold \texttt{coherenceVisibility} and \texttt{jammingFactor}, use
    $\sqrt{1-\beta^2}>0$ from \texttt{one\_sub\_betaSq\_pos}, and apply \texttt{Real.sq\_sqrt}. -/)]
theorem MovingSheath.visibility_jamming_duality {sub : DDFSubstrate}
    (s : MovingSheath sub) :
    s.coherenceVisibility = (s.jammingFactor)⁻¹ ∧
      s.jammingFactor * s.coherenceVisibility = 1 ∧
      s.betaSq + s.coherenceVisibility ^ 2 = 1 := by
  have h_pos := s.one_sub_betaSq_pos
  have h_sqrt_ne : Real.sqrt (1 - s.betaSq) ≠ 0 :=
    ne_of_gt (Real.sqrt_pos.mpr h_pos)
  have h_inv : s.coherenceVisibility = (s.jammingFactor)⁻¹ := by
    unfold MovingSheath.coherenceVisibility MovingSheath.jammingFactor
    rw [one_div, inv_inv]
  have h_mul : s.jammingFactor * s.coherenceVisibility = 1 := by
    unfold MovingSheath.coherenceVisibility MovingSheath.jammingFactor
    exact one_div_mul_cancel h_sqrt_ne
  have h_comp : s.betaSq + s.coherenceVisibility ^ 2 = 1 := by
    unfold MovingSheath.coherenceVisibility
    rw [Real.sq_sqrt (le_of_lt h_pos)]
    ring
  exact ⟨h_inv, h_mul, h_comp⟩

/-- **On-Axis Relative Predictive Error from DDF Shear Jamming & Kinetic Energy Ratio**:
When the optical visibility is governed by the reciprocal DDF jamming factor
$\mathcal{V}(s) = \gamma_\varphi(v)^{-1} = \sqrt{1 - (v/c)^2}$, the on-axis relative
predictive error of `huygensSteinerDoubleSlit` against the coherent Fraunhofer
reference equals $\frac{\gamma_\varphi(v) - 1}{2\,\gamma_\varphi(v)}$, which for any rest
mass $m > 0$ equals the ratio of the DDF reversible shear-jamming kinetic energy
$K_D(v)$ to twice the total relativistic sheath energy $2 \gamma_\varphi(v) m c^2$. -/
@[blueprint "thm:signals-ddf-sheath-relative-error-jamming"
  (title := "On-axis relative predictive error equals DDF jamming excess (γ_φ - 1)/(2γ_φ) and K_D/(2E_φ)")
  (statement := /-- For $I_0>0$ and $m>0$, with $\mathcal{V}=\mathcal{V}(s)=\gamma_\varphi(v)^{-1}$,
    $\varepsilon_{\mathrm{rel}}\bigl(I_{\mathrm{HS}}(0,0;\mathcal{V}(s)),I_{\mathrm{F}}(0,0)\bigr)
    = \frac{\gamma_\varphi(v)-1}{2\,\gamma_\varphi(v)}
    = \frac{K_D(v)}{2\,\gamma_\varphi(v)\,m c^2}$. -/)
  (proof := /-- Apply \texttt{huygensSteiner\_onAxis\_relative\_error} with $\mathcal{V}(s)\le 1$
    and rewrite $\mathcal{V}(s)=\gamma_\varphi(v)^{-1}$. -/)]
theorem ddf_sheath_relative_error_eq_jamming {sub : DDFSubstrate}
    (s : MovingSheath sub)
    (singleSlitScale slitWidth slitHeight separation wavelength screenDistance restMass : ℝ)
    (h_scale : 0 < singleSlitScale) (h_mass : 0 < restMass) :
    have h_vis_le_one : s.coherenceVisibility ≤ 1 := by
      unfold MovingSheath.coherenceVisibility
      have h_beta_nonneg : 0 ≤ s.betaSq := by
        unfold MovingSheath.betaSq
        positivity
      exact Real.sqrt_le_one.mpr (by linarith)
    relativePredictiveError
        (huygensSteinerDoubleSlit
          singleSlitScale slitWidth slitHeight separation wavelength screenDistance
          s.coherenceVisibility 0 0)
        (fraunhoferRectangularDoubleSlit
          singleSlitScale slitWidth slitHeight separation wavelength screenDistance 0 0) =
      (s.jammingFactor - 1) / (2 * s.jammingFactor) ∧
    (s.jammingFactor - 1) / (2 * s.jammingFactor) =
      s.kineticEnergy restMass / (2 * (s.jammingFactor * restMass * sub.c ^ 2)) := by
  have h_beta_nonneg : 0 ≤ s.betaSq := by
    unfold MovingSheath.betaSq
    positivity
  have h_vis_le_one : s.coherenceVisibility ≤ 1 := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sqrt_le_one.mpr (by linarith)
  have h_jam_pos := s.jammingFactor_pos
  have h_jam_ne : s.jammingFactor ≠ 0 := ne_of_gt h_jam_pos
  have h_c_pos := sub.c_pos
  have h_mc2_ne : restMass * sub.c ^ 2 ≠ 0 := by positivity
  have h_err := huygensSteiner_onAxis_relative_error
    singleSlitScale slitWidth slitHeight separation wavelength screenDistance
    s.coherenceVisibility h_scale h_vis_le_one
  have h_inv := (s.visibility_jamming_duality).1
  refine ⟨?_, ?_⟩
  · rw [h_err, h_inv]
    field_simp [h_jam_ne]
  · unfold MovingSheath.kineticEnergy
    field_simp [h_jam_ne, h_mc2_ne]

/-- **Tight Quadratic Power-Law Bounds & Exact Substrate Parameter Inversion**:
For any barycentric / shear shift $d_{\mathrm{bary}} \in [-1, 1]$ with visibility
$\mathcal{V} = \sqrt{1 - d_{\mathrm{bary}}^2}$ and on-axis relative predictive error
$\varepsilon = (1 - \mathcal{V})/2$:
1. $\varepsilon$ is bounded above and below by the quadratic power laws
   $\frac{d_{\mathrm{bary}}^2}{4} \le \varepsilon \le \frac{d_{\mathrm{bary}}^2}{2}$, and
2. $d_{\mathrm{bary}}^2$ is uniquely inverted from the optical relative error $\varepsilon$
   via the exact polynomial law $d_{\mathrm{bary}}^2 = 4\varepsilon(1 - \varepsilon)$. -/
@[blueprint "thm:signals-ddf-relative-error-power-law-and-inversion"
  (title := "Quadratic power-law bounds and exact inversion of d_bary² = 4ε(1 - ε) from optical relative error")
  (statement := /-- For any $d_{\mathrm{bary}}\in[-1,1]$, let $\mathcal{V}=\sqrt{1-d_{\mathrm{bary}}^2}$
    and $\varepsilon=(1-\mathcal{V})/2$. Then
    $\frac{d_{\mathrm{bary}}^2}{4}\le\varepsilon\le\frac{d_{\mathrm{bary}}^2}{2}$ and
    $d_{\mathrm{bary}}^2 = 4\varepsilon(1-\varepsilon)$. -/)
  (proof := /-- Use $\mathcal{V}\in[0,1]$ and $\mathcal{V}^2=1-d_{\mathrm{bary}}^2$, so
    $d_{\mathrm{bary}}^2=(1-\mathcal{V})(1+\mathcal{V})=2\varepsilon(1+\mathcal{V})$ with
    $1\le 1+\mathcal{V}\le 2$. -/)]
theorem ddf_relative_error_power_law_and_inversion
    (d_bary : ℝ) (h_low : -1 ≤ d_bary) (h_high : d_bary ≤ 1) :
    let V := Real.sqrt (1 - d_bary ^ 2)
    let ε := (1 - V) / 2
    d_bary ^ 2 / 4 ≤ ε ∧
      ε ≤ d_bary ^ 2 / 2 ∧
      d_bary ^ 2 = 4 * ε * (1 - ε) := by
  intro V ε
  have h_one_sub : 0 ≤ 1 - d_bary ^ 2 := by nlinarith
  have h_V_nonneg : 0 ≤ V := Real.sqrt_nonneg _
  have h_V_le_one : V ≤ 1 := by
    dsimp [V]
    exact Real.sqrt_le_one.mpr (by nlinarith)
  have h_V_sq : V ^ 2 = 1 - d_bary ^ 2 := Real.sq_sqrt h_one_sub
  have h_dbary_sq : d_bary ^ 2 = (1 - V) * (1 + V) := by linarith
  refine ⟨?_, ?_, ?_⟩
  · dsimp [ε]
    nlinarith
  · dsimp [ε]
    nlinarith
  · dsimp [ε]
    linarith

/-- **Explicit Inverse Recovery of DDF Sheath Parameters from On-Axis Relative Error**:
For any subluminal `MovingSheath` $s$, let $\varepsilon = (1 - \mathcal{V}(s))/2$ be the
on-axis relative predictive error. Because $v < c$, $\mathcal{V}(s) > 0$, so
$0 \le \varepsilon < 1/2$ and $1 - 2\varepsilon > 0$, and the visibility $\mathcal{V}(s)$,
constitutive jamming factor $\gamma_\varphi(v)$, and squared speed ratio $\beta^2 = (v/c)^2$
are uniquely recovered by:
$\mathcal{V}(s) = 1 - 2\varepsilon$, $\gamma_\varphi(v) = (1 - 2\varepsilon)^{-1}$, and
$\beta^2 = 4\varepsilon(1 - \varepsilon)$. -/
@[blueprint "thm:signals-ddf-sheath-inverse-recovery"
  (title := "Explicit inverse recovery of V, γ_φ(v), and β² = (v/c)² from relative error ε")
  (statement := /-- For a subluminal sheath $s$ with $\varepsilon=(1-\mathcal{V}(s))/2$,
    $0\le\varepsilon<1/2$, $\mathcal{V}(s)=1-2\varepsilon$,
    $s.\mathrm{jammingFactor}=1/(1-2\varepsilon)$, and
    $s.\mathrm{betaSq}=4\varepsilon(1-\varepsilon)$. -/)
  (proof := /-- Use $0<\mathcal{V}(s)\le 1$ from $0\le\beta^2<1$, solve $\mathcal{V}(s)=1-2\varepsilon$,
    invert via \texttt{visibility\_jamming\_duality}, and substitute into $\beta^2=1-\mathcal{V}(s)^2$. -/)]
theorem MovingSheath.inverse_recovery_from_relative_error {sub : DDFSubstrate}
    (s : MovingSheath sub) :
    let ε := (1 - s.coherenceVisibility) / 2
    0 ≤ ε ∧
      ε < 1 / 2 ∧
      s.coherenceVisibility = 1 - 2 * ε ∧
      s.jammingFactor = 1 / (1 - 2 * ε) ∧
      s.betaSq = 4 * ε * (1 - ε) := by
  intro ε
  have h_pos := s.one_sub_betaSq_pos
  have h_beta_nonneg : 0 ≤ s.betaSq := by
    unfold MovingSheath.betaSq
    positivity
  have h_vis_pos : 0 < s.coherenceVisibility :=
    Real.sqrt_pos.mpr h_pos
  have h_vis_le_one : s.coherenceVisibility ≤ 1 := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sqrt_le_one.mpr (by linarith)
  have h_vis_eq : s.coherenceVisibility = 1 - 2 * ε := by
    dsimp [ε]
    ring
  have h_jam_eq : s.jammingFactor = 1 / (1 - 2 * ε) := by
    rw [← h_vis_eq]
    unfold MovingSheath.jammingFactor MovingSheath.coherenceVisibility
    rfl
  have h_comp := (s.visibility_jamming_duality).2.2
  have h_beta_eq : s.betaSq = 4 * ε * (1 - ε) := by
    have h1 : s.betaSq = 1 - s.coherenceVisibility ^ 2 := by linarith
    rw [h1, h_vis_eq]
    ring
  refine ⟨by dsimp [ε]; linarith, by dsimp [ε]; linarith, h_vis_eq, h_jam_eq, h_beta_eq⟩

/-- Symplectic 2D Anosov hyperbolic tangent-flow matrix
$A_{\mathrm{Anosov}}(\lambda, t) = \operatorname{diag}(e^{\lambda t}, e^{-\lambda t})$
with Lyapunov stretching rate $\lambda$ and flow time $t$. -/
@[blueprint "def:signals-ddf-anosov-hyperbolic-matrix"
  (title := "Symplectic 2D Anosov hyperbolic stretching matrix")
  (statement := /-- For Lyapunov exponent $\lambda\in\mathbb R$ and time $t\in\mathbb R$, define
    $A_{\mathrm{Anosov}}(\lambda,t)=\begin{pmatrix}e^{\lambda t}&0\\0&e^{-\lambda t}\end{pmatrix}$. -/)]
noncomputable def anosovHyperbolicMatrix (lyapunovRate time : ℝ) :
    Matrix (Fin 2) (Fin 2) ℝ :=
  !![Real.exp (lyapunovRate * time), 0;
     0, Real.exp (-(lyapunovRate * time))]

/-- The symplectic 2D Anosov hyperbolic matrix has unit determinant
$\det A_{\mathrm{Anosov}}(\lambda, t) = 1$ for all $\lambda, t \in \mathbb{R}$. -/
@[blueprint "lem:signals-ddf-anosov-det-one"
  (title := "Unit determinant of the symplectic Anosov hyperbolic matrix")
  (statement := /-- For all $\lambda,t\in\mathbb R$, $\det A_{\mathrm{Anosov}}(\lambda,t)=1$. -/)
  (proof := /-- Expand the $2\times 2$ determinant and apply $e^{x}e^{-x}=e^{0}=1$. -/)
  (latexEnv := "lemma")]
lemma anosovHyperbolicMatrix_det_one (lyapunovRate time : ℝ) :
    (anosovHyperbolicMatrix lyapunovRate time).det = 1 := by
  unfold anosovHyperbolicMatrix
  rw [Matrix.det_fin_two]
  simp [← Real.exp_add]

/-- **Anosov Symplectic Invariance of Plücker Minors, Sink Fluxes, and Barycentric Shift**:
Under the symplectic Anosov hyperbolic tangent flow $M \mapsto A_{\mathrm{Anosov}}(\lambda, t) M$,
every $2 \times 2$ Plücker minor $\Delta_{jk}$, both sink fluxes $Q_A, Q_B$, and the
Plücker barycentric shift $d_{\mathrm{bary}}(M)$ are exact dynamical invariants. -/
@[blueprint "thm:signals-ddf-anosov-plucker-invariance"
  (title := "Exact invariance of Plücker minors, sink fluxes, and d_bary under symplectic Anosov flows")
  (statement := /-- For any $M\in\mathbb R^{2\times 4}$, $\lambda,t\in\mathbb R$, and columns $c_0,c_1$,
    $\Delta_{c_0 c_1}(A_{\mathrm{Anosov}}(\lambda,t)M)=\Delta_{c_0 c_1}(M)$ and
    $d_{\mathrm{bary}}(A_{\mathrm{Anosov}}(\lambda,t)M)=d_{\mathrm{bary}}(M)$. -/)
  (proof := /-- Expand $A_{\mathrm{Anosov}}(\lambda,t)M$ and cancel $e^{\lambda t}e^{-\lambda t}=1$. -/)]
theorem anosov_plucker_invariance
    (M : Matrix (Fin 2) (Fin 4) ℝ) (lyapunovRate time : ℝ) (c0 c1 : Fin 4) :
    twoRowMinor (anosovHyperbolicMatrix lyapunovRate time * M) c0 c1 =
      twoRowMinor M c0 c1 ∧
    gr24BarycentricShift (anosovHyperbolicMatrix lyapunovRate time * M) =
      gr24BarycentricShift M := by
  have h_minor : ∀ a b : Fin 4,
      twoRowMinor (anosovHyperbolicMatrix lyapunovRate time * M) a b =
        twoRowMinor M a b := by
    intro a b
    unfold twoRowMinor anosovHyperbolicMatrix
    simp only [Matrix.mul_apply, Fin.sum_univ_two, Fin.isValue, Matrix.of_apply,
      Matrix.cons_val', Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_fin_one,
      zero_mul, add_zero, zero_add]
    have h_exp : Real.exp (lyapunovRate * time) * Real.exp (-(lyapunovRate * time)) = 1 := by
      rw [← Real.exp_add, add_neg_cancel, Real.exp_zero]
    calc
      Real.exp (lyapunovRate * time) * M 0 a * (Real.exp (-(lyapunovRate * time)) * M 1 b) -
          Real.exp (lyapunovRate * time) * M 0 b * (Real.exp (-(lyapunovRate * time)) * M 1 a) =
        (Real.exp (lyapunovRate * time) * Real.exp (-(lyapunovRate * time))) *
          (M 0 a * M 1 b - M 0 b * M 1 a) := by ring
      _ = M 0 a * M 1 b - M 0 b * M 1 a := by rw [h_exp, one_mul]
  refine ⟨h_minor c0 c1, ?_⟩
  unfold gr24BarycentricShift
  rw [h_minor 0 1, h_minor 2 3, h_minor 0 3, h_minor 1 2]

/-- **Critique of Non-Symplectic Compressive Jamming**:
Under a general diagonal tangent deformation $\operatorname{diag}(e^{\lambda_1 t}, e^{\lambda_2 t})$
where $\lambda_1 + \lambda_2 \neq 0$, the Plücker barycentric shift scales by the squared
phase-space area factor $e^{2(\lambda_1 + \lambda_2)t}$, proving that symplectic area
preservation ($\lambda_1 + \lambda_2 = 0$) is necessary to preserve unnormalized
Plücker sink fluxes without projective rescaling. -/
@[blueprint "lem:signals-ddf-nonsymplectic-jamming-scaling"
  (title := "Non-symplectic jamming scales quadratic Plücker sink fluxes by exp(2(λ₁ + λ₂)t)")
  (statement := /-- For $B=\operatorname{diag}(e^{\lambda_1 t},e^{\lambda_2 t})$,
    $d_{\mathrm{bary}}(BM)=e^{2(\lambda_1+\lambda_2)t}\,d_{\mathrm{bary}}(M)$. -/)
  (proof := /-- Factor $e^{(\lambda_1+\lambda_2)t}$ from each $2\times 2$ minor of $BM$. -/)
  (latexEnv := "lemma")]
lemma nonSymplectic_jamming_barycentricShift_scaling
    (M : Matrix (Fin 2) (Fin 4) ℝ) (rate1 rate2 time : ℝ) :
    let B : Matrix (Fin 2) (Fin 2) ℝ :=
      !![Real.exp (rate1 * time), 0; 0, Real.exp (rate2 * time)]
    gr24BarycentricShift (B * M) =
      Real.exp (2 * (rate1 + rate2) * time) * gr24BarycentricShift M := by
  intro B
  have h_minor : ∀ a b : Fin 4,
      twoRowMinor (B * M) a b =
        Real.exp ((rate1 + rate2) * time) * twoRowMinor M a b := by
    intro a b
    unfold twoRowMinor
    dsimp [B]
    simp only [Matrix.mul_apply, Fin.sum_univ_two, Fin.isValue, Matrix.of_apply,
      Matrix.cons_val', Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_fin_one,
      zero_mul, add_zero, zero_add]
    have h_exp : Real.exp (rate1 * time) * Real.exp (rate2 * time) =
        Real.exp ((rate1 + rate2) * time) := by
      rw [← Real.exp_add]
      congr 1
      ring
    calc
      Real.exp (rate1 * time) * M 0 a * (Real.exp (rate2 * time) * M 1 b) -
          Real.exp (rate1 * time) * M 0 b * (Real.exp (rate2 * time) * M 1 a) =
        (Real.exp (rate1 * time) * Real.exp (rate2 * time)) *
          (M 0 a * M 1 b - M 0 b * M 1 a) := by ring
      _ = Real.exp ((rate1 + rate2) * time) * (M 0 a * M 1 b - M 0 b * M 1 a) := by rw [h_exp]
  unfold gr24BarycentricShift
  rw [h_minor 0 1, h_minor 2 3, h_minor 0 3, h_minor 1 2]
  have h_sq : Real.exp ((rate1 + rate2) * time) * Real.exp ((rate1 + rate2) * time) =
      Real.exp (2 * (rate1 + rate2) * time) := by
    rw [← Real.exp_add]
    congr 1
    ring
  calc
    (Real.exp ((rate1 + rate2) * time) * twoRowMinor M 0 1 *
        (Real.exp ((rate1 + rate2) * time) * twoRowMinor M 2 3) -
      Real.exp ((rate1 + rate2) * time) * twoRowMinor M 0 3 *
        (Real.exp ((rate1 + rate2) * time) * twoRowMinor M 1 2)) / 2 =
      (Real.exp ((rate1 + rate2) * time) * Real.exp ((rate1 + rate2) * time)) *
        ((twoRowMinor M 0 1 * twoRowMinor M 2 3 -
          twoRowMinor M 0 3 * twoRowMinor M 1 2) / 2) := by ring
    _ = Real.exp (2 * (rate1 + rate2) * time) *
        ((twoRowMinor M 0 1 * twoRowMinor M 2 3 -
          twoRowMinor M 0 3 * twoRowMinor M 1 2) / 2) := by rw [h_sq]

/-- **Critique of the Symmetric Zero-Shear Point (Phased vs. Unphased Plücker Proxy)**:
At the symmetric balanced $Gr(2,4)$ point ($Q_A(M) = 1$, $Q_B(M) = 1$, so
$Q_A + Q_B = \Delta_{02}\Delta_{13} = 2$ and $d_{\mathrm{bary}}(M) = 0$) with a
zero-shear DDF sheath ($v = 0 \implies \gamma_\varphi(0) = 1$):
1. The **phased** Plücker channel model `gr24PluckerDoubleSlit` matches the
   Fraunhofer reference with **zero** relative predictive error ($\varepsilon_{\mathrm{rel}} = 0$),
2. Whereas the **unphased** real crossing-minor sum `gr24UnphasedDoubleSlit`
   incurs a mandatory **$50\%$ ($1/2$) on-axis relative predictive error**,
   refuting the claim that the unphased sum $w_A + w_B = \Delta_{02}\Delta_{13}$
   alone yields zero error at the symmetric point without coherent phase interference. -/
@[blueprint "thm:signals-ddf-symmetric-zero-shear-vs-unphased-critique"
  (title := "Symmetric zero-shear critique: phased Plücker has 0% error while unphased sum w_A + w_B has 50% error")
  (statement := /-- If $Q_A(M)=1$ and $Q_B(M)=1$, then $d_{\mathrm{bary}}(M)=0$,
    $\varepsilon_{\mathrm{rel}}\bigl(I_{Gr(2,4)}(M;x,y),I_{\mathrm{F}}(x,y)\bigr)=0$ for all $(x,y)$,
    and for $I_0>0$,
    $\varepsilon_{\mathrm{rel}}\bigl(I_{Gr(2,4)}^{\mathrm{unphased}}(M;0,0),I_{\mathrm{F}}(0,0)\bigr)=1/2$. -/)
  (proof := /-- Combine \texttt{gr24PluckerDoubleSlit\_balanced\_eq\_fraunhofer} and
    \texttt{gr24UnphasedDoubleSlit\_onAxis\_relative\_error\_half}. -/)]
theorem ddf_symmetric_zero_shear_vs_unphased_critique
    (M : Matrix (Fin 2) (Fin 4) ℝ)
    (singleSlitScale slitWidth slitHeight separation wavelength screenDistance x y : ℝ)
    (h_scale : 0 < singleSlitScale)
    (h_A : pluckerSinkFluxA M = 1)
    (h_B : pluckerSinkFluxB M = 1) :
    gr24BarycentricShift M = 0 ∧
      relativePredictiveError
        (gr24PluckerDoubleSlit M singleSlitScale slitWidth slitHeight separation
          wavelength screenDistance x y)
        (fraunhoferRectangularDoubleSlit singleSlitScale slitWidth slitHeight
          separation wavelength screenDistance x y) = 0 ∧
      relativePredictiveError
        (gr24UnphasedDoubleSlit M singleSlitScale slitWidth slitHeight
          wavelength screenDistance 0 0)
        (fraunhoferRectangularDoubleSlit singleSlitScale slitWidth slitHeight
          separation wavelength screenDistance 0 0) = 1 / 2 := by
  have h_bary : gr24BarycentricShift M = 0 := by
    rw [← (pluckerSinkFlux_conservation_and_asymmetry M).2, h_A, h_B]
    ring
  have h_cross : twoRowMinor M 0 2 * twoRowMinor M 1 3 = 2 := by
    rw [← (pluckerSinkFlux_conservation_and_asymmetry M).1, h_A, h_B]
    norm_num
  have h_phased_eq := gr24PluckerDoubleSlit_balanced_eq_fraunhofer M
    singleSlitScale slitWidth slitHeight separation wavelength screenDistance x y h_A h_B
  refine ⟨h_bary, ?_, ?_⟩
  · rw [h_phased_eq]
    simp [relativePredictiveError]
  · exact gr24UnphasedDoubleSlit_onAxis_relative_error_half M
      singleSlitScale slitWidth slitHeight separation wavelength screenDistance h_scale h_cross

/-- Differential quantized vortex circulation between two sinks carrying winding
numbers $\ell_1, \ell_2 \in \mathbb{Z}$ in a `DDFSubstrate`:
$\Delta\Gamma = (\ell_2 - \ell_1) \kappa_\phi$. -/
@[blueprint "def:signals-ddf-differential-vortex-circulation"
  (title := "Differential quantized vortex circulation between two DDF sinks")
  (statement := /-- For vortex charges $\ell_1,\ell_2\in\mathbb Z$, define the differential
    superfluid circulation $\Delta\Gamma(\ell_1,\ell_2)=(\ell_2-\ell_1)\kappa_\phi$. -/)]
noncomputable def DDFSubstrate.differentialVortexCirculation
    (sub : DDFSubstrate) (hbar : ℝ) (ℓ₁ ℓ₂ : ℤ) : ℝ :=
  ((ℓ₂ - ℓ₁ : ℤ) : ℝ) * sub.circulationQuantum hbar

/-- **Differential Vortex Circulation & Wigner Rotational Relative Predictive Error**:
The normalized differential circulation $\Delta\Gamma(\ell_1, \ell_2) / \kappa_\phi$
equals the differential OAM charge $\Delta\ell = \ell_2 - \ell_1$ (for $\hbar \neq 0$),
and at the irrotational symmetric point ($\ell_1 = \ell_2$, $\Delta\Gamma = 0$),
the Wigner angle--OAM relative predictive error vanishes identically. -/
@[blueprint "thm:signals-ddf-vortex-circulation-wigner-error"
  (title := "Differential DDF vortex circulation governs Wigner OAM relative predictive error")
  (statement := /-- For $\hbar\ne 0$, $I_0>0$, and $\gamma_{\mathrm{OAM}}\ge 0$,
    $\Delta\Gamma(\ell_1,\ell_2)/\kappa_\phi = \ell_2-\ell_1$, and at the irrotational
    symmetric point $\ell_1=\ell_2$, $\Delta\Gamma(\ell_1,\ell_1)=0$ and
    $\varepsilon_{\mathrm{rel}}\bigl(I_{\mathrm{Wigner,OAM}}(0,0,0;\ell_1-\ell_1,\gamma_{\mathrm{OAM}}),
    I_{\mathrm{F,OAM}}(0,0,0;\ell_1-\ell_1)\bigr)=0$. -/)
  (proof := /-- Cancel $\kappa_\phi=2\pi\hbar/m_\phi\ne 0$ and evaluate
    \texttt{wignerOAM\_onAxis\_relative\_error} at $\Delta\ell=\ell_1-\ell_1=0$. -/)]
theorem DDFSubstrate.vortex_circulation_wigner_error
    (sub : DDFSubstrate) (hbar : ℝ) (h_hbar : hbar ≠ 0) (ℓ₁ ℓ₂ : ℤ)
    (singleSlitScale slitWidth slitHeight separation wavelength screenDistance
      oamDecoherenceRate : ℝ)
    (h_scale : 0 < singleSlitScale) (h_dec : 0 ≤ oamDecoherenceRate) :
    sub.differentialVortexCirculation hbar ℓ₁ ℓ₂ / sub.circulationQuantum hbar =
      ((ℓ₂ - ℓ₁ : ℤ) : ℝ) ∧
    sub.differentialVortexCirculation hbar ℓ₁ ℓ₁ = 0 ∧
    relativePredictiveError
      (wignerOAMDoubleSlit
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        oamDecoherenceRate (ℓ₁ - ℓ₁) 0 0 0)
      (fraunhoferOAMDoubleSlit
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        (ℓ₁ - ℓ₁) 0 0 0) = 0 := by
  have h_kappa_ne : sub.circulationQuantum hbar ≠ 0 := by
    unfold DDFSubstrate.circulationQuantum
    exact div_ne_zero (mul_ne_zero (mul_ne_zero (by norm_num) Real.pi_ne_zero) h_hbar)
      (ne_of_gt sub.m_phi_pos)
  refine ⟨mul_div_cancel_right₀ _ h_kappa_ne, ?_, ?_⟩
  · unfold DDFSubstrate.differentialVortexCirculation
    simp
  · rw [wignerOAM_onAxis_relative_error
      singleSlitScale slitWidth slitHeight separation wavelength screenDistance
      oamDecoherenceRate (ℓ₁ - ℓ₁) h_scale h_dec]
    simp

/-! ## Constructive Solutions to Critiques 1–3 & Unified $Gr_{\mathbb{C}}(2, 4)$–DDF Integration

This section resolves all three critique issues constructively and integrates
the complex Grassmannian $Gr_{\mathbb{C}}(2, 4)$ directly with `DDFSubstrate`,
`MovingSheath`, Madelung condensate densities, and `RiverExterior` frame-dragging:

1. **Resolution of Critique 1 (`ddf_critique1_solved_squared_crossing_and_complex_gr24`)**:
   - In real $Gr(2,4)$, interpreting the channel weights $Q_A, Q_B$ as coherent
     field amplitudes makes the on-axis intensity proportional to the **squared**
     crossing product $(\Delta_{02}\Delta_{13})^2 = (Q_A + Q_B)^2 = 4$, achieving
     **exact zero relative error** ($\varepsilon_{\mathrm{rel}} = 0$) at the
     symmetric point $(0, 0)$.
   - Across the entire detector plane $(x, y) \in \mathbb{R}^2$, lifting to complex
     sink amplitudes $w_A^{\mathbb{C}}(M_{\mathbb{C}}) = \Delta_{01}^{\mathbb{C}}\Delta_{23}^{\mathbb{C}}$
     and $w_B^{\mathbb{C}}(M_{\mathbb{C}}) = \Delta_{03}^{\mathbb{C}}\Delta_{12}^{\mathbb{C}}$
     on $Gr_{\mathbb{C}}(2,4)$ satisfies $w_A^{\mathbb{C}} + w_B^{\mathbb{C}} = \Delta_{02}^{\mathbb{C}}\Delta_{13}^{\mathbb{C}}$,
     so $|\Delta_{02}^{\mathbb{C}}\Delta_{13}^{\mathbb{C}}|^2 = |w_A^{\mathbb{C}} + w_B^{\mathbb{C}}|^2$
     achieves **zero relative predictive error everywhere**.
2. **Resolution of Critique 2 (`ddf_critique2_solved_projective_and_trace_renormalized_jamming`)**:
   - Projectively normalizing by the crossing product via `gr24ProjectiveBarycentricShift`
     ($\widehat{d}_{\mathrm{bary}} = (Q_A - Q_B)/(Q_A + Q_B)$) and `gr24ProjectiveVisibilitySq`
     cancels the $e^{2(\lambda_1 + \lambda_2)t}$ dilation factor identically, making
     $\widehat{d}_{\mathrm{bary}}$ and $\widehat{\mathcal{V}}_{Gr(2,4)}^2$ **exact invariants
     under arbitrary non-symplectic compressive jamming** $\operatorname{diag}(e^{\lambda_1 t}, e^{\lambda_2 t})$.
   - Factoring out the isotropic trace dilation $e^{-(\lambda_1 + \lambda_2)t / 2}$ reduces
     any diagonal jamming matrix to the symplectic Anosov matrix
     $A_{\mathrm{Anosov}}((\lambda_1 - \lambda_2)/2, t)$, which preserves even the
     unnormalized Plücker minors.
3. **Resolution of Critique 3 (`MovingSheath.ddf_critique3_solved_substrate_parameter_recovery` & `RiverExterior.quantized_vortex_swirl_from_circulation`)**:
   - Connects the optical relative error $\varepsilon = (1 - \mathcal{V}(s))/2$ directly to
     the dimensionful DDF substrate parameters $\varrho_{\max}^\varphi j_{\min}^\varphi = c^{-2}$
     and physical sheath speed $v$:
     $\varrho_{\max}^\varphi j_{\min}^\varphi v^2 = 4\varepsilon(1 - \varepsilon)$,
     $v^2 = 4\varepsilon(1 - \varepsilon) / (\varrho_{\max}^\varphi j_{\min}^\varphi)$, and
     $\varrho_{\max}^\varphi j_{\min}^\varphi = 4\varepsilon(1 - \varepsilon) / v^2$ (for $v \neq 0$).
   - Connects the differential OAM vortex circulation $\Delta\Gamma(\ell_1, \ell_2)$ to the
     Kerr/Lense--Thirring gravitomagnetic swirl velocity in `RiverExterior`:
     $v_{\phi,\mathrm{swirl}}((\ell_2 - \ell_1)\hbar, r) = \frac{G_\phi m_\phi \varrho_{\max}^\varphi j_{\min}^\varphi}{\pi r^2}\,\Delta\Gamma(\ell_1, \ell_2)$.
4. **Unified $Gr_{\mathbb{C}}(2, 4)$–DDF Sheath Twistor Formalism (`MovingSheath.gr24TwistorMatrix`)**:
   - Embeds any subluminal `MovingSheath` $s$ and differential OAM vortex charge $\Delta\ell$
     into $Gr_{\mathbb{C}}(2,4)$, proving that its Madelung channel densities are
     $|w_A^{\mathbb{C}}|^2 = 1 + v/c$ and $|w_B^{\mathbb{C}}|^2 = 1 - v/c$, their product is
     $\gamma_\varphi(v)^{-2}$, its crossing minor reproduces the DDF shear-jammed OAM
     intensity $I_{\mathrm{HS,OAM}}(x,y,\phi;\Delta\ell,\gamma_\varphi(v)^{-1})$ with zero
     relative error everywhere, and $SL(2, \mathbb{C})$ / complex Anosov transformations
     preserve the crossing-minor intensity identically.
-/

/-- Real squared-crossing Plücker double-slit intensity:
when $Q_A(M) = \Delta_{01}\Delta_{23}$ and $Q_B(M) = \Delta_{03}\Delta_{12}$ represent
coherent field amplitudes at zero phase difference, the squared crossing product
$(\Delta_{02}(M)\Delta_{13}(M))^2 = (Q_A(M) + Q_B(M))^2$ scales the single-slit
envelope. -/
@[blueprint "def:signals-ddf-gr24-squared-crossing-double-slit"
  (title := "Squared Plücker crossing-product double-slit intensity")
  (statement := /-- For $M\in\mathbb R^{2\times 4}$, define
    $I_{Gr(2,4)}^{\mathrm{sq}}(M;x,y)=I_0 E_{\mathrm{slit}}(x,y)\,(\Delta_{02}(M)\Delta_{13}(M))^2$. -/)]
noncomputable def gr24SquaredCrossingDoubleSlit
    (M : Matrix (Fin 2) (Fin 4) ℝ)
    (singleSlitScale slitWidth slitHeight wavelength screenDistance x y : ℝ) : ℝ :=
  singleSlitScale *
    rectangularSlitEnvelope slitWidth slitHeight wavelength screenDistance x y *
    (twoRowMinor M 0 2 * twoRowMinor M 1 3) ^ 2

/-- **Constructive Solution to Critique 1 (Symmetric Zero-Shear Point & Off-Axis $Gr_{\mathbb{C}}(2,4)$ Exactness)**:
1. At the symmetric point ($Q_A(M) = 1, Q_B(M) = 1$, $x = 0, y = 0$), squaring the
   amplitude-level crossing product in `gr24SquaredCrossingDoubleSlit` yields
   $(Q_A + Q_B)^2 = 4$, matching `fraunhoferRectangularDoubleSlit` at $(0, 0)$ with
   **exact zero relative predictive error** ($\varepsilon_{\mathrm{rel}} = 0$).
2. Across the entire detector plane $(x, y) \in \mathbb{R}^2$, the complex sink
   amplitudes on $Gr_{\mathbb{C}}(2,4)$ satisfy
   $w_A^{\mathbb{C}}(M_{\mathbb{C}}) + w_B^{\mathbb{C}}(M_{\mathbb{C}}) = \Delta_{02}^{\mathbb{C}}(M_{\mathbb{C}})\Delta_{13}^{\mathbb{C}}(M_{\mathbb{C}})$,
   and with $z_{1,2} = e^{\pm i\theta}$ the squared crossing minor in
   `complexGr24CrossingDoubleSlit` matches `fraunhoferRectangularDoubleSlit` with
   **zero relative predictive error everywhere**. -/
@[blueprint "thm:signals-ddf-critique1-solved"
  (title := "Solution to Critique 1: squared crossing product at origin and complex Gr_C(2,4) sink amplitudes everywhere give 0% error")
  (statement := /-- If $Q_A(M)=1$ and $Q_B(M)=1$, then at $(0,0)$
    $\varepsilon_{\mathrm{rel}}\bigl(I_{Gr(2,4)}^{\mathrm{sq}}(M;0,0),I_{\mathrm{F}}(0,0)\bigr)=0$.
    Moreover, for every $M_{\mathbb C}\in\mathbb C^{2\times 4}$,
    $w_A^{\mathbb C}(M_{\mathbb C})+w_B^{\mathbb C}(M_{\mathbb C})=\Delta_{02}^{\mathbb C}(M_{\mathbb C})\Delta_{13}^{\mathbb C}(M_{\mathbb C})$,
    and for $z_{1,2}=\cos\theta\pm i\sin\theta$,
    $\varepsilon_{\mathrm{rel}}\bigl(I_{Gr_{\mathbb C}(2,4)}^{\times}(M_{\mathbb C}(z_1,z_2);x,y),I_{\mathrm{F}}(x,y)\bigr)=0$
    for all $(x,y)\in\mathbb R^2$. -/)
  (proof := /-- Use $\Delta_{02}\Delta_{13}=Q_A+Q_B=2$ at $(0,0)$ so $2^2=4$, apply
    \texttt{complexGr24\_crossing\_eq\_channel\_sum} for complex sink conservation, and
    apply \texttt{complexGr24CrossingDoubleSlit\_zero\_error}. -/)]
theorem ddf_critique1_solved_squared_crossing_and_complex_gr24
    (M : Matrix (Fin 2) (Fin 4) ℝ)
    (M_C : Matrix (Fin 2) (Fin 4) ℂ)
    (singleSlitScale slitWidth slitHeight separation wavelength screenDistance x y : ℝ)
    (h_A : pluckerSinkFluxA M = 1)
    (h_B : pluckerSinkFluxB M = 1) :
    gr24SquaredCrossingDoubleSlit M singleSlitScale slitWidth slitHeight
        wavelength screenDistance 0 0 =
      fraunhoferRectangularDoubleSlit singleSlitScale slitWidth slitHeight
        separation wavelength screenDistance 0 0 ∧
    relativePredictiveError
      (gr24SquaredCrossingDoubleSlit M singleSlitScale slitWidth slitHeight
        wavelength screenDistance 0 0)
      (fraunhoferRectangularDoubleSlit singleSlitScale slitWidth slitHeight
        separation wavelength screenDistance 0 0) = 0 ∧
    complexPluckerSinkAmplitudeA M_C + complexPluckerSinkAmplitudeB M_C =
      complexTwoRowMinor M_C 0 2 * complexTwoRowMinor M_C 1 3 ∧
    (let θ := Real.pi * separation * x / (wavelength * screenDistance)
     let z1 : ℂ := ↑(Real.cos θ) + Complex.I * ↑(Real.sin θ)
     let z2 : ℂ := ↑(Real.cos θ) - Complex.I * ↑(Real.sin θ)
     relativePredictiveError
       (complexGr24CrossingDoubleSlit (complexGr24ChannelMatrix z1 z2)
         singleSlitScale slitWidth slitHeight wavelength screenDistance x y)
       (fraunhoferRectangularDoubleSlit singleSlitScale slitWidth slitHeight
         separation wavelength screenDistance x y) = 0) := by
  have h_cross : twoRowMinor M 0 2 * twoRowMinor M 1 3 = 2 := by
    rw [← (pluckerSinkFlux_conservation_and_asymmetry M).1, h_A, h_B]
    norm_num
  have h_sq_eq :
      gr24SquaredCrossingDoubleSlit M singleSlitScale slitWidth slitHeight
        wavelength screenDistance 0 0 =
      fraunhoferRectangularDoubleSlit singleSlitScale slitWidth slitHeight
        separation wavelength screenDistance 0 0 := by
    unfold gr24SquaredCrossingDoubleSlit rectangularSlitEnvelope unnormalizedSinc
    rw [h_cross, fraunhoferRectangularDoubleSlit_onAxis]
    simp
    ring
  refine ⟨h_sq_eq, ?_, (complexGr24_crossing_eq_channel_sum M_C).symm, ?_⟩
  · rw [h_sq_eq]
    simp [relativePredictiveError]
  · exact (complexGr24CrossingDoubleSlit_zero_error
      singleSlitScale slitWidth slitHeight separation wavelength screenDistance x y).2

/-- **Constructive Solution to Critique 2 (Non-Symplectic Compressive Jamming Invariance)**:
For *any* non-symplectic compressive jamming deformation
$B(\lambda_1, \lambda_2, t) = \operatorname{diag}(e^{\lambda_1 t}, e^{\lambda_2 t})$
with arbitrary exponents $\lambda_1, \lambda_2, t \in \mathbb{R}$:
1. The projectively normalized Plücker barycentric shift and squared visibility are
   **strictly invariant**:
   $\widehat{d}_{\mathrm{bary}}(B M) = \widehat{d}_{\mathrm{bary}}(M)$ and
   $\widehat{\mathcal{V}}_{Gr(2,4)}(B M)^2 = \widehat{\mathcal{V}}_{Gr(2,4)}(M)^2$, and
2. Rescaling $B(\lambda_1, \lambda_2, t)$ by the inverse square-root determinant
   $e^{-(\lambda_1 + \lambda_2)t / 2}$ yields the exact symplectic Anosov hyperbolic
   matrix $A_{\mathrm{Anosov}}((\lambda_1 - \lambda_2)/2, t)$, which preserves even the
   unnormalized Plücker minors and $d_{\mathrm{bary}}(M)$ identically. -/
@[blueprint "thm:signals-ddf-critique2-solved"
  (title := "Solution to Critique 2: projective Plücker invariance and trace-renormalized symplectic Anosov reduction under arbitrary jamming")
  (statement := /-- For any $M\in\mathbb R^{2\times 4}$ and $\lambda_1,\lambda_2,t\in\mathbb R$,
    let $B=\operatorname{diag}(e^{\lambda_1 t},e^{\lambda_2 t})$. Then
    $\widehat{d}_{\mathrm{bary}}(BM)=\widehat{d}_{\mathrm{bary}}(M)$,
    $\widehat{\mathcal{V}}_{Gr(2,4)}(BM)^2=\widehat{\mathcal{V}}_{Gr(2,4)}(M)^2$,
    $e^{-(\lambda_1+\lambda_2)t/2}\cdot B = A_{\mathrm{Anosov}}((\lambda_1-\lambda_2)/2,t)$, and
    $d_{\mathrm{bary}}\bigl((e^{-(\lambda_1+\lambda_2)t/2}\cdot B)M\bigr)=d_{\mathrm{bary}}(M)$. -/)
  (proof := /-- Apply \texttt{gr24Projective\_basisChange\_invariant} using
    $\det B = e^{\lambda_1 t}e^{\lambda_2 t}>0$, verify the matrix identity entrywise via
    \texttt{Real.exp\_add}, and apply \texttt{anosov\_plucker\_invariance}. -/)]
theorem ddf_critique2_solved_projective_and_trace_renormalized_jamming
    (M : Matrix (Fin 2) (Fin 4) ℝ) (rate1 rate2 time : ℝ) :
    let B : Matrix (Fin 2) (Fin 2) ℝ :=
      !![Real.exp (rate1 * time), 0; 0, Real.exp (rate2 * time)]
    let scale := Real.exp (-((rate1 + rate2) / 2 * time))
    gr24ProjectiveBarycentricShift (B * M) = gr24ProjectiveBarycentricShift M ∧
      gr24ProjectiveVisibilitySq (B * M) = gr24ProjectiveVisibilitySq M ∧
      scale • B = anosovHyperbolicMatrix ((rate1 - rate2) / 2) time ∧
      gr24BarycentricShift ((scale • B) * M) = gr24BarycentricShift M := by
  intro B scale
  have h_det_pos : 0 < B.det := by
    dsimp [B]
    rw [Matrix.det_fin_two]
    simp only [Matrix.of_apply, Matrix.cons_val', Matrix.cons_val_zero,
      Matrix.cons_val_one, Matrix.cons_val_fin_one, mul_zero, sub_zero]
    exact mul_pos (Real.exp_pos _) (Real.exp_pos _)
  have h_proj := gr24Projective_basisChange_invariant B M (ne_of_gt h_det_pos)
  have h_mat : scale • B = anosovHyperbolicMatrix ((rate1 - rate2) / 2) time := by
    ext i j
    fin_cases i <;> fin_cases j <;>
      simp [B, scale, anosovHyperbolicMatrix, ← Real.exp_add] <;>
      ring_nf
  refine ⟨h_proj.1, h_proj.2, h_mat, ?_⟩
  rw [h_mat]
  exact (anosov_plucker_invariance M ((rate1 - rate2) / 2) time 0 1).2

/-- **Constructive Solution to Critique 3A (Constitutive DDF Substrate Parameter Recovery)**:
For any subluminal `MovingSheath` $s$ on `sub : DDFSubstrate`, let
$\varepsilon = (1 - \mathcal{V}(s))/2$ be the on-axis relative predictive error. Then:
1. The constitutive DDF jamming invariant $\varrho_{\max}^\varphi j_{\min}^\varphi v^2$
   equals $4\varepsilon(1 - \varepsilon)$,
2. The squared physical sheath velocity equals
   $v^2 = 4\varepsilon(1 - \varepsilon) / (\varrho_{\max}^\varphi j_{\min}^\varphi)$, and
3. Whenever $v \neq 0$, the DDF dispersed-phase compressibility-density product is
   uniquely recovered by $\varrho_{\max}^\varphi j_{\min}^\varphi = 4\varepsilon(1 - \varepsilon) / v^2$. -/
@[blueprint "thm:signals-ddf-critique3-substrate-recovery"
  (title := "Solution to Critique 3A: recovery of DDF substrate product ϱ_max^φ j_min^φ and velocity v² from optical error ε")
  (statement := /-- For a subluminal sheath $s$ on \texttt{sub : DDFSubstrate} with
    $\varepsilon=(1-\mathcal{V}(s))/2$,
    $\varrho_{\max}^\varphi j_{\min}^\varphi v^2 = 4\varepsilon(1-\varepsilon)$,
    $v^2 = \frac{4\varepsilon(1-\varepsilon)}{\varrho_{\max}^\varphi j_{\min}^\varphi}$, and if $v\ne 0$,
    $\varrho_{\max}^\varphi j_{\min}^\varphi = \frac{4\varepsilon(1-\varepsilon)}{v^2}$. -/)
  (proof := /-- Combine \texttt{MovingSheath.inverse\_recovery\_from\_relative\_error}
    ($\beta^2=4\varepsilon(1-\varepsilon)$) with \texttt{DDFSubstrate.c\_sq}
    ($c^2=(\varrho_{\max}^\varphi j_{\min}^\varphi)^{-1}$). -/)]
theorem MovingSheath.ddf_critique3_solved_substrate_parameter_recovery
    {sub : DDFSubstrate} (s : MovingSheath sub) :
    let ε := (1 - s.coherenceVisibility) / 2
    sub.rho_max_varphi * sub.j_min_varphi * s.velocity ^ 2 = 4 * ε * (1 - ε) ∧
      s.velocity ^ 2 = (4 * ε * (1 - ε)) / (sub.rho_max_varphi * sub.j_min_varphi) ∧
      (s.velocity ≠ 0 →
        sub.rho_max_varphi * sub.j_min_varphi = (4 * ε * (1 - ε)) / s.velocity ^ 2) := by
  intro ε
  have h_inv := (s.inverse_recovery_from_relative_error).2.2.2.2
  have h_csq := sub.c_sq
  have h_prod_pos := sub.product_pos
  have h_prod_ne : sub.rho_max_varphi * sub.j_min_varphi ≠ 0 := ne_of_gt h_prod_pos
  have h_beta_def : s.betaSq = sub.rho_max_varphi * sub.j_min_varphi * s.velocity ^ 2 := by
    unfold MovingSheath.betaSq
    rw [h_csq, div_inv_eq_mul, mul_comm]
  have h_first : sub.rho_max_varphi * sub.j_min_varphi * s.velocity ^ 2 = 4 * ε * (1 - ε) := by
    rw [← h_beta_def]
    exact h_inv
  refine ⟨h_first, ?_, ?_⟩
  · rw [← h_first, mul_div_cancel_left₀ _ h_prod_ne]
  · intro hv
    have hv2 : s.velocity ^ 2 ≠ 0 := pow_ne_zero 2 hv
    rw [← h_first, mul_div_cancel_right₀ _ hv2]

/-- **Constructive Solution to Critique 3B (Gravitomagnetic Frame-Dragging Swirl from Quantized Vortex Circulation)**:
In a `RiverExterior` flow around mass $M$, when two sinks carry quantized $\phi$-superfluid
vortex charges $\ell_1, \ell_2 \in \mathbb{Z}$ with differential angular momentum
$J = (\ell_2 - \ell_1)\hbar$, the Kerr/Lense--Thirring frame-dragging swirl velocity
`re.swirlVelocity J r` is directly proportional to the differential vortex circulation
$\Delta\Gamma(\ell_1, \ell_2)$ and the DDF substrate product $\varrho_{\max}^\varphi j_{\min}^\varphi$:
$v_{\phi,\mathrm{swirl}}((\ell_2 - \ell_1)\hbar, r) = \frac{G_\phi m_\phi \varrho_{\max}^\varphi j_{\min}^\varphi}{\pi r^2}\,\Delta\Gamma(\ell_1, \ell_2)$,
and vanishes identically at the symmetric irrotational point $\ell_1 = \ell_2$. -/
@[blueprint "thm:signals-ddf-critique3-vortex-swirl"
  (title := "Solution to Critique 3B: Kerr/Lense-Thirring swirl velocity from differential DDF vortex circulation")
  (statement := /-- For \texttt{re : RiverExterior sub} and vortex charges $\ell_1,\ell_2\in\mathbb Z$,
    $v_{\phi,\mathrm{swirl}}\bigl((\ell_2-\ell_1)\hbar,r\bigr)
    = \frac{G_\phi m_\phi \varrho_{\max}^\varphi j_{\min}^\varphi}{\pi r^2}\,\Delta\Gamma(\ell_1,\ell_2)$,
    and $v_{\phi,\mathrm{swirl}}\bigl((\ell_1-\ell_1)\hbar,r\bigr)=0$. -/)
  (proof := /-- Expand \texttt{swirlVelocity}, \texttt{differentialVortexCirculation}, and
    \texttt{circulationQuantum}, substitute \texttt{sub.c\_sq}, and cancel $2\pi\ne 0$ and $m_\phi\ne 0$. -/)]
theorem RiverExterior.quantized_vortex_swirl_from_circulation
    {sub : DDFSubstrate} (re : RiverExterior sub) (hbar r : ℝ) (ℓ₁ ℓ₂ : ℤ) :
    re.swirlVelocity (((ℓ₂ - ℓ₁ : ℤ) : ℝ) * hbar) r =
      (re.G_phi * sub.m_phi * (sub.rho_max_varphi * sub.j_min_varphi) /
        (Real.pi * r ^ 2)) *
        sub.differentialVortexCirculation hbar ℓ₁ ℓ₂ ∧
    re.swirlVelocity (((ℓ₁ - ℓ₁ : ℤ) : ℝ) * hbar) r = 0 := by
  have h_m_ne : sub.m_phi ≠ 0 := ne_of_gt sub.m_phi_pos
  have h_pi_ne : Real.pi ≠ 0 := Real.pi_ne_zero
  refine ⟨?_, ?_⟩
  · unfold RiverExterior.swirlVelocity DDFSubstrate.differentialVortexCirculation
      DDFSubstrate.circulationQuantum
    rw [sub.c_sq]
    field_simp [h_m_ne, h_pi_ne]
  · unfold RiverExterior.swirlVelocity
    simp

/-! ### Direct Integration of Complex $Gr_{\mathbb{C}}(2, 4)$ with `MovingSheath` and `DDFSubstrate` -/

/-- Dimensionless reduced shear speed $\beta(s) = v / c \in [0, 1)$ of a subluminal
`MovingSheath`. -/
@[blueprint "def:signals-ddf-sheath-beta"
  (title := "Dimensionless DDF sheath speed ratio β = v / c")
  (statement := /-- For a subluminal sheath $s$, define $\beta(s)=s.\mathrm{velocity}/\mathrm{sub}.c$. -/)]
noncomputable def MovingSheath.beta {sub : DDFSubstrate} (s : MovingSheath sub) : ℝ :=
  s.velocity / sub.c

/-- For any subluminal `MovingSheath`, $\beta(s) \in [0, 1]$, $\beta(s) \in [-1, 1]$,
and $\beta(s)^2 = s.\mathrm{betaSq}$. -/
@[blueprint "lem:signals-ddf-sheath-beta-bounds"
  (title := "Bounds and square identity for DDF sheath speed ratio β = v / c")
  (statement := /-- For any subluminal sheath $s$, $0\le\beta(s)$, $\beta(s)\le 1$,
    $-1\le\beta(s)$, and $\beta(s)^2=s.\mathrm{betaSq}$. -/)
  (proof := /-- Use $0\le v<c$ and $c>0$ from \texttt{MovingSheath} and \texttt{DDFSubstrate.c\_pos}. -/)
  (latexEnv := "lemma")]
lemma MovingSheath.beta_bounds {sub : DDFSubstrate} (s : MovingSheath sub) :
    0 ≤ s.beta ∧ s.beta ≤ 1 ∧ -1 ≤ s.beta ∧ s.beta ^ 2 = s.betaSq := by
  have hc := sub.c_pos
  have h_nonneg : 0 ≤ s.beta := div_nonneg s.velocity_nonneg (le_of_lt hc)
  have h_le_one : s.beta ≤ 1 := le_of_lt ((div_lt_one hc).mpr s.subluminal)
  have h_sq : s.beta ^ 2 = s.betaSq := by
    unfold MovingSheath.beta MovingSheath.betaSq
    exact div_pow s.velocity sub.c 2
  exact ⟨h_nonneg, h_le_one, by linarith, h_sq⟩

/-- Forward-sheared $(\phi + \varphi)$ complex twistor channel amplitude
$z_+(s, \theta) = \sqrt{1 + v/c}(\cos\theta + i\sin\theta)$ on $Gr_{\mathbb{C}}(2, 4)$. -/
@[blueprint "def:signals-ddf-gr24-twistor-entry-plus"
  (title := "Forward-sheared DDF complex twistor channel entry z_+(s, θ)")
  (statement := /-- For a subluminal sheath $s$ and phase $\theta\in\mathbb R$, define
    $z_+(s,\theta)=\sqrt{1+\beta(s)}(\cos\theta+i\sin\theta)\in\mathbb C$. -/)]
noncomputable def MovingSheath.gr24TwistorEntryPlus {sub : DDFSubstrate}
    (s : MovingSheath sub) (θ : ℝ) : ℂ :=
  let a := Real.sqrt (1 + s.beta)
  ↑(a * Real.cos θ) + Complex.I * ↑(a * Real.sin θ)

/-- Reverse-sheared $(\phi - \varphi)$ complex twistor channel amplitude
$z_-(s, \theta) = \sqrt{1 - v/c}(\cos\theta - i\sin\theta)$ on $Gr_{\mathbb{C}}(2, 4)$. -/
@[blueprint "def:signals-ddf-gr24-twistor-entry-minus"
  (title := "Reverse-sheared DDF complex twistor channel entry z_-(s, θ)")
  (statement := /-- For a subluminal sheath $s$ and phase $\theta\in\mathbb R$, define
    $z_-(s,\theta)=\sqrt{1-\beta(s)}(\cos\theta-i\sin\theta)\in\mathbb C$. -/)]
noncomputable def MovingSheath.gr24TwistorEntryMinus {sub : DDFSubstrate}
    (s : MovingSheath sub) (θ : ℝ) : ℂ :=
  let b := Real.sqrt (1 - s.beta)
  ↑(b * Real.cos θ) - Complex.I * ↑(b * Real.sin θ)

/-- **Canonical $Gr_{\mathbb{C}}(2, 4)$–DDF Sheath & Vortex Twistor Matrix**:
Embeds a subluminal DDF `MovingSheath` $s$, spatial wave geometry $(d, \lambda, L, x)$,
and quantized OAM vortex winding difference $\Delta\ell \in \mathbb{Z}$ at azimuth $\phi$
directly into a $2 \times 4$ complex Grassmannian matrix $M_{\mathbb{C}}^{\mathrm{DDF}} \in \mathbb{C}^{2 \times 4}$. -/
@[blueprint "def:signals-ddf-gr24-twistor-matrix"
  (title := "Canonical Gr_C(2,4)-DDF sheath and vortex twistor matrix")
  (statement := /-- For a subluminal sheath $s$, OAM charge difference $\Delta\ell\in\mathbb Z$,
    azimuth $\phi$, and optical phase $\theta=\frac{\pi d x}{\lambda L}+\frac{\Delta\ell\,\phi}{2}$,
    define $M_{\mathbb C}^{\mathrm{DDF}}(s)=M_{\mathbb C}\bigl(z_+(s,\theta),z_-(s,\theta)\bigr)\in\mathbb C^{2\times 4}$. -/)]
noncomputable def MovingSheath.gr24TwistorMatrix {sub : DDFSubstrate}
    (s : MovingSheath sub)
    (separation wavelength screenDistance : ℝ)
    (deltaOAM : ℤ) (azimuthPhi x : ℝ) : Matrix (Fin 2) (Fin 4) ℂ :=
  let θ := Real.pi * separation * x / (wavelength * screenDistance) +
    (deltaOAM : ℝ) * azimuthPhi / 2
  complexGr24ChannelMatrix (s.gr24TwistorEntryPlus θ) (s.gr24TwistorEntryMinus θ)

/-- **Madelung Condensate Densities & Jamming Product of $M_{\mathbb{C}}^{\mathrm{DDF}}$ on $Gr_{\mathbb{C}}(2, 4)$**:
For any subluminal `MovingSheath` $s$, the complex uncrossed Plücker sink amplitudes
$w_A^{\mathbb{C}}$ and $w_B^{\mathbb{C}}$ of $M_{\mathbb{C}}^{\mathrm{DDF}}(s)$ satisfy:
1. $|w_A^{\mathbb{C}}|^2 = 1 + v/c$ and $|w_B^{\mathbb{C}}|^2 = 1 - v/c$,
2. Total Madelung sink density $|w_A^{\mathbb{C}}|^2 + |w_B^{\mathbb{C}}|^2 = 2$,
3. Normalized Madelung density asymmetry $(|w_A^{\mathbb{C}}|^2 - |w_B^{\mathbb{C}}|^2)/2 = v/c = \beta(s)$, and
4. Product of Madelung sink densities $|w_A^{\mathbb{C}}|^2 |w_B^{\mathbb{C}}|^2 = 1 - (v/c)^2 = \mathcal{V}(s)^2 = \gamma_\varphi(v)^{-2}$. -/
@[blueprint "thm:signals-ddf-gr24-twistor-madelung-identities"
  (title := "Madelung sink densities and reciprocal jamming product of the Gr_C(2,4)-DDF twistor matrix")
  (statement := /-- For $M_{\mathbb C}^{\mathrm{DDF}}=s.\mathrm{gr24TwistorMatrix}(d,\lambda,L,\Delta\ell,\phi,x)$,
    $|w_A^{\mathbb C}(M_{\mathbb C}^{\mathrm{DDF}})|^2 = 1+\beta(s)$,
    $|w_B^{\mathbb C}(M_{\mathbb C}^{\mathrm{DDF}})|^2 = 1-\beta(s)$,
    $|w_A^{\mathbb C}|^2+|w_B^{\mathbb C}|^2=2$,
    $(|w_A^{\mathbb C}|^2-|w_B^{\mathbb C}|^2)/2=\beta(s)$, and
    $|w_A^{\mathbb C}|^2\,|w_B^{\mathbb C}|^2 = \mathcal{V}(s)^2 = s.\mathrm{jammingFactor}^{-2}$. -/)
  (proof := /-- Evaluate \texttt{complexGr24ChannelMatrix\_minors}, compute \texttt{Complex.normSq}
    using $\cos^2\theta+\sin^2\theta=1$ and \texttt{Real.sq\_sqrt}, and apply
    \texttt{visibility\_jamming\_duality}. -/)]
theorem MovingSheath.gr24TwistorMatrix_madelung_sector_identities {sub : DDFSubstrate}
    (s : MovingSheath sub)
    (separation wavelength screenDistance : ℝ)
    (deltaOAM : ℤ) (azimuthPhi x : ℝ) :
    let M_C := s.gr24TwistorMatrix separation wavelength screenDistance deltaOAM azimuthPhi x
    Complex.normSq (complexPluckerSinkAmplitudeA M_C) = 1 + s.beta ∧
      Complex.normSq (complexPluckerSinkAmplitudeB M_C) = 1 - s.beta ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_C) +
        Complex.normSq (complexPluckerSinkAmplitudeB M_C) = 2 ∧
      (Complex.normSq (complexPluckerSinkAmplitudeA M_C) -
        Complex.normSq (complexPluckerSinkAmplitudeB M_C)) / 2 = s.beta ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_C) *
        Complex.normSq (complexPluckerSinkAmplitudeB M_C) = s.coherenceVisibility ^ 2 ∧
      s.coherenceVisibility ^ 2 = (s.jammingFactor ^ 2)⁻¹ := by
  intro M_C
  have hb := s.beta_bounds
  have ha_nonneg : 0 ≤ 1 + s.beta := by linarith [hb.1]
  have hb_nonneg : 0 ≤ 1 - s.beta := by linarith [hb.2.1]
  let θ := Real.pi * separation * x / (wavelength * screenDistance) +
    (deltaOAM : ℝ) * azimuthPhi / 2
  have h_minors := complexGr24ChannelMatrix_minors
    (s.gr24TwistorEntryPlus θ) (s.gr24TwistorEntryMinus θ)
  have h_wA : complexPluckerSinkAmplitudeA M_C = s.gr24TwistorEntryPlus θ := h_minors.1
  have h_wB : complexPluckerSinkAmplitudeB M_C = s.gr24TwistorEntryMinus θ := h_minors.2.1
  have h_trig : (Real.cos θ) ^ 2 + (Real.sin θ) ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
  have h_normA : Complex.normSq (complexPluckerSinkAmplitudeA M_C) = 1 + s.beta := by
    rw [h_wA]
    unfold MovingSheath.gr24TwistorEntryPlus
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + s.beta)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 + s.beta := by rw [Real.sq_sqrt ha_nonneg, h_trig, mul_one]
  have h_normB : Complex.normSq (complexPluckerSinkAmplitudeB M_C) = 1 - s.beta := by
    rw [h_wB]
    unfold MovingSheath.gr24TwistorEntryMinus
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - s.beta)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 - s.beta := by rw [Real.sq_sqrt hb_nonneg, h_trig, mul_one]
  have h_vis_sq : s.coherenceVisibility ^ 2 = 1 - s.beta ^ 2 := by
    unfold MovingSheath.coherenceVisibility
    rw [Real.sq_sqrt (le_of_lt s.one_sub_betaSq_pos), ← hb.2.2.2]
  have h_jam_inv : s.coherenceVisibility ^ 2 = (s.jammingFactor ^ 2)⁻¹ := by
    rw [(s.visibility_jamming_duality).1, inv_pow]
  refine ⟨h_normA, h_normB, by linarith, by linarith, ?_, h_jam_inv⟩
  rw [h_normA, h_normB, h_vis_sq]
  ring

/-- **Master $Gr_{\mathbb{C}}(2, 4)$–DDF Unification Theorem**:
Evaluating the pure complex crossing-minor intensity `complexGr24CrossingDoubleSlit`
on `s.gr24TwistorMatrix` reproduces the DDF shear-jammed OAM interference intensity
`huygensSteinerOAMDoubleSlit` with reciprocal jamming visibility
$\mathcal{V}(s) = \gamma_\varphi(v)^{-1}$ **identically at every $(x, y, \phi) \in \mathbb{R}^3$**,
with zero relative predictive error everywhere. -/
@[blueprint "thm:signals-ddf-gr24-twistor-crossing-eq-jammed-oam"
  (title := "Master Gr_C(2,4)-DDF unification: crossing-minor intensity equals DDF shear-jammed OAM intensity with visibility γ_φ(v)⁻¹")
  (statement := /-- For any subluminal sheath $s$, OAM charge difference $\Delta\ell\in\mathbb Z$,
    and $(x,y,\phi)\in\mathbb R^3$,
    $I_{Gr_{\mathbb C}(2,4)}^{\times}\!\bigl(M_{\mathbb C}^{\mathrm{DDF}}(s);x,y\bigr)
    = I_{\mathrm{HS,OAM}}\bigl(x,y,\phi;\Delta\ell,s.\mathrm{jammingFactor}^{-1}\bigr)$
    with zero relative predictive error everywhere. -/)
  (proof := /-- Apply \texttt{complexGr24CrossingDoubleSlit\_oam\_barycentric\_eq\_huygensSteinerOAM}
    with $d_{\mathrm{bary}}=\beta(s)\in[-1,1]$ and rewrite
    $\sqrt{1-\beta(s)^2}=\mathcal{V}(s)=s.\mathrm{jammingFactor}^{-1}$. -/)]
theorem MovingSheath.gr24TwistorMatrix_crossing_eq_ddf_oam_intensity {sub : DDFSubstrate}
    (s : MovingSheath sub)
    (singleSlitScale slitWidth slitHeight separation wavelength screenDistance : ℝ)
    (deltaOAM : ℤ) (azimuthPhi x y : ℝ) :
    let M_C := s.gr24TwistorMatrix separation wavelength screenDistance deltaOAM azimuthPhi x
    complexGr24CrossingDoubleSlit M_C
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y =
      huygensSteinerOAMDoubleSlit
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        (s.jammingFactor)⁻¹ deltaOAM azimuthPhi x y ∧
    relativePredictiveError
      (complexGr24CrossingDoubleSlit M_C
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y)
      (huygensSteinerOAMDoubleSlit
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        (s.jammingFactor)⁻¹ deltaOAM azimuthPhi x y) = 0 := by
  intro M_C
  have hb := s.beta_bounds
  have h_vis_eq : Real.sqrt (1 - s.beta ^ 2) = (s.jammingFactor)⁻¹ := by
    rw [hb.2.2.2]
    exact (s.visibility_jamming_duality).1
  have h_base := complexGr24CrossingDoubleSlit_oam_barycentric_eq_huygensSteinerOAM
    singleSlitScale slitWidth slitHeight separation wavelength screenDistance
    s.beta deltaOAM azimuthPhi x y hb.2.2.1 hb.2.1
  dsimp [M_C, MovingSheath.gr24TwistorMatrix, MovingSheath.gr24TwistorEntryPlus,
    MovingSheath.gr24TwistorEntryMinus] at *
  rw [← h_vis_eq]
  exact h_base

/-- **Zero-Shear $Gr_{\mathbb{C}}(2, 4)$–DDF Limit**:
When the DDF sheath has zero relative shear velocity ($v = 0 \implies \gamma_\varphi(0) = 1$),
the complex crossing-minor evaluator on $M_{\mathbb{C}}^{\mathrm{DDF}}(s)$ reproduces
`fraunhoferOAMDoubleSlit` identically across all $(x, y, \phi) \in \mathbb{R}^3$ with
zero relative predictive error. -/
@[blueprint "thm:signals-ddf-gr24-twistor-zero-shear-eq-fraunhofer"
  (title := "Zero-shear Gr_C(2,4)-DDF twistor matrix matches Fraunhofer OAM intensity with zero error everywhere")
  (statement := /-- If $s.\mathrm{velocity}=0$, then for all $(x,y,\phi)\in\mathbb R^3$ and
    $\Delta\ell\in\mathbb Z$,
    $I_{Gr_{\mathbb C}(2,4)}^{\times}\!\bigl(M_{\mathbb C}^{\mathrm{DDF}}(s);x,y\bigr)
    = I_{\mathrm{F,OAM}}(x,y,\phi;\Delta\ell)$ and
    $\varepsilon_{\mathrm{rel}}\bigl(I_{Gr_{\mathbb C}(2,4)}^{\times}(M_{\mathbb C}^{\mathrm{DDF}}(s);x,y),
    I_{\mathrm{F,OAM}}(x,y,\phi;\Delta\ell)\bigr)=0$. -/)
  (proof := /-- Combine \texttt{gr24TwistorMatrix\_crossing\_eq\_ddf\_oam\_intensity},
    \texttt{zero\_shear\_no\_jamming} ($\gamma_\varphi(0)=1$), and
    \texttt{huygensSteinerOAMDoubleSlit\_unit\_visibility\_eq\_fraunhoferOAM}. -/)]
theorem MovingSheath.gr24TwistorMatrix_zero_shear_eq_fraunhoferOAM {sub : DDFSubstrate}
    (s : MovingSheath sub) (h_zero : s.velocity = 0)
    (singleSlitScale slitWidth slitHeight separation wavelength screenDistance : ℝ)
    (deltaOAM : ℤ) (azimuthPhi x y : ℝ) :
    let M_C := s.gr24TwistorMatrix separation wavelength screenDistance deltaOAM azimuthPhi x
    complexGr24CrossingDoubleSlit M_C
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y =
      fraunhoferOAMDoubleSlit
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        deltaOAM azimuthPhi x y ∧
    relativePredictiveError
      (complexGr24CrossingDoubleSlit M_C
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y)
      (fraunhoferOAMDoubleSlit
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        deltaOAM azimuthPhi x y) = 0 := by
  intro M_C
  have h_jam_one : s.jammingFactor = 1 := (s.zero_shear_no_jamming h_zero 1).2.1
  have h_main := (s.gr24TwistorMatrix_crossing_eq_ddf_oam_intensity
    singleSlitScale slitWidth slitHeight separation wavelength screenDistance
    deltaOAM azimuthPhi x y).1
  have h_eq :
      complexGr24CrossingDoubleSlit M_C
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y =
      fraunhoferOAMDoubleSlit
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        deltaOAM azimuthPhi x y := by
    rw [h_main, h_jam_one, inv_one,
      huygensSteinerOAMDoubleSlit_unit_visibility_eq_fraunhoferOAM]
  refine ⟨h_eq, ?_⟩
  rw [h_eq]
  simp [relativePredictiveError]

/-- **$SL(2, \mathbb{C})$ & Complex Anosov Gauge Invariance on $Gr_{\mathbb{C}}(2, 4)$**:
For any complex $2 \times 2$ transformation $B_{\mathbb{C}} \in \mathbb{C}^{2 \times 2}$
whose determinant has unit complex norm squared ($\operatorname{normSq}(\det B_{\mathbb{C}}) = 1$,
including all $SL(2, \mathbb{C})$ Lorentz/Anosov transformations and $U(1)$ phase rotations),
the pure crossing-minor intensity `complexGr24CrossingDoubleSlit` is strictly invariant:
$I_{Gr_{\mathbb{C}}(2,4)}^{\times}(B_{\mathbb{C}} M_{\mathbb{C}}; x, y) = I_{Gr_{\mathbb{C}}(2,4)}^{\times}(M_{\mathbb{C}}; x, y)$. -/
@[blueprint "thm:signals-ddf-complex-gr24-sl2c-invariant"
  (title := "Exact SL(2,ℂ) and complex Anosov invariance of Gr_C(2,4) crossing-minor intensity")
  (statement := /-- For any $B_{\mathbb C}\in\mathbb C^{2\times 2}$ with
    $\operatorname{normSq}(\det B_{\mathbb C})=1$ and any $M_{\mathbb C}\in\mathbb C^{2\times 4}$,
    $I_{Gr_{\mathbb C}(2,4)}^{\times}(B_{\mathbb C}M_{\mathbb C};x,y)
    = I_{Gr_{\mathbb C}(2,4)}^{\times}(M_{\mathbb C};x,y)$. -/)
  (proof := /-- Apply \texttt{complexTwoRowMinor\_basisChange}, factor $(\det B_{\mathbb C})^2$
    inside \texttt{Complex.normSq}, and use $\operatorname{normSq}(\det B_{\mathbb C})=1$. -/)]
theorem complexGr24_sl2c_crossing_intensity_invariant
    (B_C : Matrix (Fin 2) (Fin 2) ℂ)
    (M_C : Matrix (Fin 2) (Fin 4) ℂ)
    (singleSlitScale slitWidth slitHeight wavelength screenDistance x y : ℝ)
    (h_unit_det : Complex.normSq B_C.det = 1) :
    complexGr24CrossingDoubleSlit (B_C * M_C)
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y =
      complexGr24CrossingDoubleSlit M_C
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y := by
  unfold complexGr24CrossingDoubleSlit intensity
  rw [complexTwoRowMinor_basisChange, complexTwoRowMinor_basisChange]
  have h_prod :
      B_C.det * complexTwoRowMinor M_C 0 2 * (B_C.det * complexTwoRowMinor M_C 1 3) =
        B_C.det * (B_C.det * (complexTwoRowMinor M_C 0 2 * complexTwoRowMinor M_C 1 3)) := by
    ring
  rw [h_prod, Complex.normSq_mul, Complex.normSq_mul, h_unit_det, one_mul, one_mul]

/-! ### $N$-ary ($N \ge 3$) and Triple-Slit $Gr_{\mathbb{C}}(2, N+2)$–DDF Madelung Sector Generalization -/

/-- **Triple-Slit ($N = 3$) $Gr_{\mathbb{C}}(2, 5)$–DDF Sheath Twistor Matrix**:
Embeds a subluminal DDF `MovingSheath` $s$ into the 3-slit complex Grassmannian
$Gr_{\mathbb{C}}(2, 5)$ with forward-sheared outer channel
$z_0 = \sqrt{1 + \beta(s)}\,e^{2i\beta_{\mathrm{opt}}}$, central unsheared reference
channel $z_1 = 1$, and reverse-sheared outer channel
$z_2 = \sqrt{1 - \beta(s)}\,e^{-2i\beta_{\mathrm{opt}}}$. -/
@[blueprint "def:signals-ddf-gr25-triple-slit-twistor-matrix"
  (title := "Triple-slit (N = 3) Gr_C(2,5)-DDF sheath and vortex twistor matrix")
  (statement := /-- For a subluminal sheath $s$ and $\beta_{\mathrm{opt}}=\frac{\pi d x}{\lambda L}+\frac{\Delta\ell\,\phi}{2}$,
    define the $2\times 5$ matrix $M_{\mathbb C}^{(3),\mathrm{DDF}}(s)=
    M_{\mathbb C}^{(3)}\bigl(z_+(s,2\beta_{\mathrm{opt}}),\,1,\,z_-(s,2\beta_{\mathrm{opt}})\bigr)\in\mathbb C^{2\times 5}$. -/)]
noncomputable def MovingSheath.gr25TripleSlitTwistorMatrix {sub : DDFSubstrate}
    (s : MovingSheath sub)
    (separation wavelength screenDistance : ℝ)
    (deltaOAM : ℤ) (azimuthPhi x : ℝ) : Matrix (Fin 2) (Fin 5) ℂ :=
  let β_opt := Real.pi * separation * x / (wavelength * screenDistance) +
    (deltaOAM : ℝ) * azimuthPhi / 2
  complexGr2NChannelMatrix 3
    ![s.gr24TwistorEntryPlus (2 * β_opt), 1, s.gr24TwistorEntryMinus (2 * β_opt)]

/-- **Triple-Slit ($N = 3$) $Gr_{\mathbb{C}}(2, 5)$–DDF Madelung Sector & Sorkin Identities**:
For any subluminal `MovingSheath` $s$, let $M_5 = s.\mathrm{gr25TripleSlitTwistorMatrix}$
and let $\mathcal{A}_j = \Delta_{0, j+2}^{\mathbb{C}}(M_5)$ ($j \in \{0, 1, 2\}$) be its
three complex slit Plücker minors. Then:
1. $|\mathcal{A}_0|^2 = 1 + \beta(s)$, $|\mathcal{A}_1|^2 = 1$, and $|\mathcal{A}_2|^2 = 1 - \beta(s)$,
2. Total 3-slit Madelung density $|\mathcal{A}_0|^2 + |\mathcal{A}_1|^2 + |\mathcal{A}_2|^2 = 3$,
3. Barycentric 3-slit shear moment $(|\mathcal{A}_0|^2 - |\mathcal{A}_2|^2)/2 = \beta(s) = v/c$,
4. Product of all three Madelung sector densities
   $|\mathcal{A}_0|^2\,|\mathcal{A}_1|^2\,|\mathcal{A}_2|^2 = 1 - \beta(s)^2 = \mathcal{V}(s)^2 = \gamma_\varphi(v)^{-2}$, and
5. The Sorkin third-order quantum interference parameter vanishes identically:
   $\kappa_3(\mathcal{A}_0, \mathcal{A}_1, \mathcal{A}_2) = 0$. -/
@[blueprint "thm:signals-ddf-gr25-triple-slit-madelung-identities"
  (title := "Triple-slit (N = 3) Gr_C(2,5)-DDF Madelung densities, reciprocal jamming product, and Sorkin κ₃ = 0")
  (statement := /-- For $M_5 = s.\mathrm{gr25TripleSlitTwistorMatrix}(d,\lambda,L,\Delta\ell,\phi,x)$
    with slit minors $\mathcal{A}_j = \Delta_{0,j+2}^{\mathbb C}(M_5)$ ($j\in\{0,1,2\}$):
    $|\mathcal{A}_0|^2=1+\beta(s)$, $|\mathcal{A}_1|^2=1$, $|\mathcal{A}_2|^2=1-\beta(s)$,
    $|\mathcal{A}_0|^2+|\mathcal{A}_1|^2+|\mathcal{A}_2|^2=3$,
    $(|\mathcal{A}_0|^2-|\mathcal{A}_2|^2)/2=\beta(s)$,
    $|\mathcal{A}_0|^2|\mathcal{A}_1|^2|\mathcal{A}_2|^2 = \mathcal{V}(s)^2 = s.\mathrm{jammingFactor}^{-2}$,
    and $\kappa_3(\mathcal{A}_0,\mathcal{A}_1,\mathcal{A}_2)=0$. -/)
  (proof := /-- Apply \texttt{complexGr2NChannelMatrix\_minors}, evaluate the three complex norms,
    use \texttt{visibility\_jamming\_duality}, and apply \texttt{sorkinTripleSlitParameter\_zero}. -/)]
theorem MovingSheath.gr25TripleSlitTwistorMatrix_madelung_sector_identities {sub : DDFSubstrate}
    (s : MovingSheath sub)
    (separation wavelength screenDistance : ℝ)
    (deltaOAM : ℤ) (azimuthPhi x : ℝ) :
    let M_5 := s.gr25TripleSlitTwistorMatrix separation wavelength screenDistance deltaOAM azimuthPhi x
    let A0 := complexTwoRowMinor M_5 (narySourceCol 3) (narySlitCol 0)
    let A1 := complexTwoRowMinor M_5 (narySourceCol 3) (narySlitCol 1)
    let A2 := complexTwoRowMinor M_5 (narySourceCol 3) (narySlitCol 2)
    Complex.normSq A0 = 1 + s.beta ∧
      Complex.normSq A1 = 1 ∧
      Complex.normSq A2 = 1 - s.beta ∧
      Complex.normSq A0 + Complex.normSq A1 + Complex.normSq A2 = 3 ∧
      (Complex.normSq A0 - Complex.normSq A2) / 2 = s.beta ∧
      Complex.normSq A0 * Complex.normSq A1 * Complex.normSq A2 =
        (s.jammingFactor ^ 2)⁻¹ ∧
      sorkinTripleSlitParameter A0 A1 A2 = 0 := by
  intro M_5 A0 A1 A2
  have hb := s.beta_bounds
  have ha_nonneg : 0 ≤ 1 + s.beta := by linarith [hb.1]
  have hb_nonneg : 0 ≤ 1 - s.beta := by linarith [hb.2.1]
  let β_opt := Real.pi * separation * x / (wavelength * screenDistance) +
    (deltaOAM : ℝ) * azimuthPhi / 2
  have h_minors := (complexGr2NChannelMatrix_minors 3
    ![s.gr24TwistorEntryPlus (2 * β_opt), 1, s.gr24TwistorEntryMinus (2 * β_opt)]).1
  have hA0 : A0 = s.gr24TwistorEntryPlus (2 * β_opt) := h_minors 0
  have hA1 : A1 = 1 := h_minors 1
  have hA2 : A2 = s.gr24TwistorEntryMinus (2 * β_opt) := h_minors 2
  have h_trig : (Real.cos (2 * β_opt)) ^ 2 + (Real.sin (2 * β_opt)) ^ 2 = 1 :=
    Real.cos_sq_add_sin_sq (2 * β_opt)
  have h_norm0 : Complex.normSq A0 = 1 + s.beta := by
    rw [hA0]
    unfold MovingSheath.gr24TwistorEntryPlus
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + s.beta)) ^ 2 *
          ((Real.cos (2 * β_opt)) ^ 2 + (Real.sin (2 * β_opt)) ^ 2) := by ring
      _ = 1 + s.beta := by rw [Real.sq_sqrt ha_nonneg, h_trig, mul_one]
  have h_norm1 : Complex.normSq A1 = 1 := by
    rw [hA1, Complex.normSq_one]
  have h_norm2 : Complex.normSq A2 = 1 - s.beta := by
    rw [hA2]
    unfold MovingSheath.gr24TwistorEntryMinus
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - s.beta)) ^ 2 *
          ((Real.cos (2 * β_opt)) ^ 2 + (Real.sin (2 * β_opt)) ^ 2) := by ring
      _ = 1 - s.beta := by rw [Real.sq_sqrt hb_nonneg, h_trig, mul_one]
  have h_vis_sq : s.coherenceVisibility ^ 2 = 1 - s.beta ^ 2 := by
    unfold MovingSheath.coherenceVisibility
    rw [Real.sq_sqrt (le_of_lt s.one_sub_betaSq_pos), ← hb.2.2.2]
  have h_jam_inv : s.coherenceVisibility ^ 2 = (s.jammingFactor ^ 2)⁻¹ := by
    rw [(s.visibility_jamming_duality).1, inv_pow]
  have h_prod :
      Complex.normSq A0 * Complex.normSq A1 * Complex.normSq A2 =
        (s.jammingFactor ^ 2)⁻¹ := by
    rw [h_norm0, h_norm1, h_norm2, ← h_jam_inv, h_vis_sq]
    ring
  refine ⟨h_norm0, h_norm1, h_norm2, by linarith, by linarith, h_prod,
    sorkinTripleSlitParameter_zero A0 A1 A2⟩

/-- **Zero-Shear Triple-Slit ($N = 3$) $Gr_{\mathbb{C}}(2, 5)$–DDF Equivalence**:
When the DDF sheath has zero relative shear speed ($v = 0 \implies \beta(s) = 0$),
evaluating `complexGr2NCollectorMultiSlit 3` on `s.gr25TripleSlitTwistorMatrix`
reproduces the coherent triple-slit Fraunhofer intensity `fraunhoferMultiSlit 3`
**identically across all $(x, y, \phi) \in \mathbb{R}^3$**, with zero relative
predictive error everywhere. -/
@[blueprint "thm:signals-ddf-gr25-triple-slit-zero-shear-eq-fraunhofer"
  (title := "Zero-shear Gr_C(2,5)-DDF triple-slit twistor matrix matches Fraunhofer 3-slit intensity with zero error everywhere")
  (statement := /-- If $s.\mathrm{velocity}=0$, then for all $(x,y,\phi)\in\mathbb R^3$ and
    $\Delta\ell\in\mathbb Z$,
    $I_{Gr_{\mathbb C}(2,5)}\!\bigl(M_{\mathbb C}^{(3),\mathrm{DDF}}(s);x,y\bigr)
    = I_{\mathrm{F}}^{(3)}(3,x,y,\phi;\Delta\ell)$ with zero relative predictive error everywhere. -/)
  (proof := /-- At $v=0$, $\beta(s)=0$ and $\sqrt{1\pm 0}=1$, reducing
    \texttt{gr25TripleSlitTwistorMatrix} to \texttt{complexGr25CollectorTripleSlit\_eq\_fraunhoferMultiSlit}. -/)]
theorem MovingSheath.gr25TripleSlitTwistorMatrix_zero_shear_eq_fraunhoferMultiSlit
    {sub : DDFSubstrate} (s : MovingSheath sub) (h_zero : s.velocity = 0)
    (singleSlitScale slitWidth slitHeight separation wavelength screenDistance : ℝ)
    (deltaOAM : ℤ) (azimuthPhi x y : ℝ) :
    let M_5 := s.gr25TripleSlitTwistorMatrix separation wavelength screenDistance deltaOAM azimuthPhi x
    complexGr2NCollectorMultiSlit 3 M_5
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y =
      fraunhoferMultiSlit 3
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        deltaOAM azimuthPhi x y ∧
    relativePredictiveError
      (complexGr2NCollectorMultiSlit 3 M_5
        singleSlitScale slitWidth slitHeight wavelength screenDistance x y)
      (fraunhoferMultiSlit 3
        singleSlitScale slitWidth slitHeight separation wavelength screenDistance
        deltaOAM azimuthPhi x y) = 0 := by
  intro M_5
  have h_beta_zero : s.beta = 0 := by
    unfold MovingSheath.beta
    rw [h_zero, zero_div]
  let β_opt := Real.pi * separation * x / (wavelength * screenDistance) +
    (deltaOAM : ℝ) * azimuthPhi / 2
  have h_plus :
      s.gr24TwistorEntryPlus (2 * β_opt) =
        ↑(Real.cos (2 * β_opt)) + Complex.I * ↑(Real.sin (2 * β_opt)) := by
    unfold MovingSheath.gr24TwistorEntryPlus
    rw [h_beta_zero]
    simp
  have h_minus :
      s.gr24TwistorEntryMinus (2 * β_opt) =
        ↑(Real.cos (2 * β_opt)) - Complex.I * ↑(Real.sin (2 * β_opt)) := by
    unfold MovingSheath.gr24TwistorEntryMinus
    rw [h_beta_zero]
    simp
  have h_mat :
      M_5 = complexGr2NChannelMatrix 3
        ![↑(Real.cos (2 * β_opt)) + Complex.I * ↑(Real.sin (2 * β_opt)),
          1,
          ↑(Real.cos (2 * β_opt)) - Complex.I * ↑(Real.sin (2 * β_opt))] := by
    dsimp [M_5, MovingSheath.gr25TripleSlitTwistorMatrix]
    rw [h_plus, h_minus]
  rw [h_mat]
  exact complexGr25CollectorTripleSlit_eq_fraunhoferMultiSlit
    singleSlitScale slitWidth slitHeight separation wavelength screenDistance
    deltaOAM azimuthPhi x y

/-! ## Planetary Orbits, Mercury Perihelion Precession, BCJ Double Copy, $N$-Body Dynamics, & $Gr_{\mathbb{C}}(2,4)$–DDF Bridge

Formalizes the orbital mechanics, post-Minkowskian QED/gauge double-copy scattering,
and Dilatant Dark Fluid (DDF) connections for planetary orbits (`docs/grassmannian-gravity-from-qed-scattering-paper.md`):
1. **Keplerian & Post-Newtonian / QFT / DDF Orbital Geometry (`PlanetaryOrbit`)**:
   - Semi-latus rectum $p = a(1 - e^2)$, perihelion $r_{\min} = a(1 - e)$, aphelion
     $r_{\max} = a(1 + e)$, harmonic-mean identity $2/p = 1/r_{\min} + 1/r_{\max}$,
     geometric-mean identity $r_{\min} r_{\max} = a p$, and Kepler's third law
     $T^2 / a^3 = 4\pi^2 / (G_\phi M)$.
2. **Effective Relativistic / QFT / DDF Potential & Anomalous Perihelion Precession**:
   - The effective central potential $V_{\mathrm{eff}}(r) = -\frac{G_\phi M m}{r}\bigl(1 + \frac{3 L^2}{m^2 c^2 r^2}\bigr)$
     decomposes into the superfluid Bernoulli enthalpy $m \Phi_\phi(r)$ plus the
     1-loop / DDF shear-jamming $r^{-3}$ correction $-\frac{3 G_\phi M L^2 \varrho_{\max}^\varphi j_{\min}^\varphi}{m r^3}$.
   - Anomalous perihelion precession per orbit:
     $$\Delta\varpi = \frac{6\pi G_\phi M}{c^2 a(1 - e^2)} = \frac{3\pi\,r_H}{a(1 - e^2)} = \frac{6\pi\,G_\phi M\,\varrho_{\max}^\varphi j_{\min}^\varphi}{a(1 - e^2)},$$
     together with the solar-system planetary scaling law
     $\frac{\Delta\varpi(p_1)}{\Delta\varpi(p_2)} = \frac{p_2}{p_1}$ and Mercury's
     validated $\approx 42.98''/\text{century}$ benchmark.
3. **BCJ Color–Kinematics Duality & Plücker $Gr_{\mathbb{C}}(2,4)$ Double-Copy Bridge**:
   - In 4-point gauge/gravity scattering, the BCJ kinematic Jacobi relation
     $n_s - n_t + n_u = 0$ is realized directly by the 3-term complex Plücker identity
     $\Delta_{01}^{\mathbb{C}}\Delta_{23}^{\mathbb{C}} - \Delta_{02}^{\mathbb{C}}\Delta_{13}^{\mathbb{C}} + \Delta_{03}^{\mathbb{C}}\Delta_{12}^{\mathbb{C}} = 0$
     on $Gr_{\mathbb{C}}(2,4)$, and squaring the Plücker channel numerators generates
     the symmetric graviton/fluid-tension double-copy amplitude.
4. **Complex $Gr_{\mathbb{C}}(2,4)$ Orbital Precession Twistor Matrix (`PlanetaryOrbit.gr24PrecessionMatrix`)**:
   - Encoding orbital eccentricity $e \in [0, 1)$ as the $Gr_{\mathbb{C}}(2,4)$ barycentric
     shift ($d_{\mathrm{bary}} = e$) and the anomalous perihelion phase $\Delta\varpi / 2$
     in $M_{\mathbb{C}}(z_{\mathrm{aph}}, z_{\mathrm{per}}) \in Gr_{\mathbb{C}}(2,4)$ makes
     the Madelung channel densities equal the normalized aphelion and perihelion radii
     $|w_A^{\mathbb{C}}|^2 = 1 + e = r_{\max}/a$ and $|w_B^{\mathbb{C}}|^2 = 1 - e = r_{\min}/a$,
     while their product $|w_A^{\mathbb{C}}|^2 |w_B^{\mathbb{C}}|^2 = 1 - e^2 = p / a$
     is the exact semi-latus rectum ratio governing $\Delta\varpi = 3\pi r_H / p$.
5. **$N$-Body Gravitational Sink-Flow Superposition & Conservative vs. Dissipative Critique**:
   - Formalizes $N$-body Bernoulli sink superposition $\Phi_\phi^{(N)} = -\sum_{i=0}^{N-1} \frac{G_\phi M_i}{r_i}$,
     total secular perihelion advance $\Delta\varpi_{\mathrm{tot}} = \Delta\varpi_{\mathrm{rel}} + \sum_{j} \Delta\varpi_{j,\mathrm{Newtonian}}$
     (matching Mercury's $42.98'' + 531.63'' = 574.61''/\text{century}$), and proves
     that conservative DDF action preserves orbital energy ($\Delta E = 0$) whereas
     non-conservative Stokes drag causes secular orbital energy decay ($dE/dt = -F_d v < 0$).
   (The DDF-independent QED/gauge BCJ double copy, `PlanetaryOrbit` geometry,
   `gr24PrecessionMatrix`, and flat-space gravitational-wave theorems live in
   `Signals.QEDGravity` and are re-exported in `Signals.DDF`.)
-/

/-- Squared Keplerian orbital period $T^2 = \frac{4\pi^2 a^3}{G_\phi M}$ around a
`RiverExterior` central mass $M$. -/
@[blueprint "def:signals-ddf-kepler-period-sq"
  (title := "Squared Keplerian orbital period T² = 4π² a³ / (G_ϕ M)")
  (statement := /-- For \texttt{re : RiverExterior sub} and \texttt{orb : PlanetaryOrbit},
    define $T^2 = \frac{4\pi^2 a^3}{G_\phi M}$. -/)]
noncomputable def RiverExterior.keplerPeriodSq {sub : DDFSubstrate}
    (re : RiverExterior sub) (orb : PlanetaryOrbit) : ℝ :=
  4 * Real.pi ^ 2 * orb.semiMajorAxis ^ 3 / (re.G_phi * re.sourceMass)

/-- **Kepler's Third Law in DDF River Geometry**:
For any planetary orbit around `re : RiverExterior sub`, the ratio $T^2 / a^3$ is
independent of the orbital semi-major axis $a$ and eccentricity $e$ and equals
$\frac{4\pi^2}{G_\phi M}$. -/
@[blueprint "thm:signals-ddf-kepler-third-law"
  (title := "Kepler's Third Law T² / a³ = 4π² / (G_ϕ M) in DDF RiverExterior geometry")
  (statement := /-- For any \texttt{re : RiverExterior sub} and \texttt{orb : PlanetaryOrbit},
    $\frac{T^2}{a^3} = \frac{4\pi^2}{G_\phi M}$. -/)
  (proof := /-- Unfold \texttt{keplerPeriodSq} and cancel $a^3 \ne 0$. -/)]
theorem RiverExterior.kepler_third_law {sub : DDFSubstrate}
    (re : RiverExterior sub) (orb : PlanetaryOrbit) :
    re.keplerPeriodSq orb / orb.semiMajorAxis ^ 3 =
      4 * Real.pi ^ 2 / (re.G_phi * re.sourceMass) := by
  unfold RiverExterior.keplerPeriodSq
  have ha3 : orb.semiMajorAxis ^ 3 ≠ 0 := pow_ne_zero 3 (ne_of_gt orb.semiMajorAxis_pos)
  rw [div_right_comm, mul_div_cancel_right₀ _ ha3]

/-- **Relativistic / Post-Minkowskian QFT / DDF Effective Orbital Potential**:
$V_{\mathrm{eff}}(r) = -\frac{G_\phi M m}{r}\left(1 + \frac{3 L^2}{m^2 c^2 r^2}\right)$,
where $m$ is the planet mass and $L$ is the orbital angular momentum. -/
@[blueprint "def:signals-ddf-relativistic-effective-potential"
  (title := "Relativistic / QFT / DDF effective central potential V_eff(r)")
  (statement := /-- For \texttt{re : RiverExterior sub}, planet mass $m$, angular momentum $L$,
    and radius $r$, define
    $V_{\mathrm{eff}}(r) = -\frac{G_\phi M m}{r}\left(1+\frac{3 L^2}{m^2 c^2 r^2}\right)$. -/)]
noncomputable def RiverExterior.relativisticEffectivePotential {sub : DDFSubstrate}
    (re : RiverExterior sub) (planetMass angularMomentum r : ℝ) : ℝ :=
  - (re.G_phi * re.sourceMass * planetMass / r) *
    (1 + 3 * angularMomentum ^ 2 / (planetMass ^ 2 * sub.c ^ 2 * r ^ 2))

/-- **Decomposition of $V_{\mathrm{eff}}(r)$ into Superfluid Bernoulli Enthalpy & DDF Jamming Correction**:
For $r > 0$ and $m \neq 0$, the effective potential $V_{\mathrm{eff}}(r)$ decomposes
exactly into the Newtonian superfluid Bernoulli enthalpy $m \Phi_\phi(r)$ plus the
post-Minkowskian / DDF shear-jamming $r^{-3}$ potential governed by the dispersed-phase
compressibility-density product $\varrho_{\max}^\varphi j_{\min}^\varphi = c^{-2}$:
$$V_{\mathrm{eff}}(r) = m\,\Phi_\phi(r) - \frac{3\,G_\phi M\,L^2\,\varrho_{\max}^\varphi j_{\min}^\varphi}{m\,r^3}.$$ -/
@[blueprint "thm:signals-ddf-effective-potential-bernoulli-decomposition"
  (title := "Decomposition of V_eff(r) into superfluid Bernoulli enthalpy m Φ_ϕ(r) and DDF r⁻³ correction")
  (statement := /-- For $r>0$ and $m\ne 0$,
    $V_{\mathrm{eff}}(r) = m\,\Phi_\phi(r) - \frac{3 G_\phi M L^2 \varrho_{\max}^\varphi j_{\min}^\varphi}{m r^3}$. -/)
  (proof := /-- Apply \texttt{bernoulli\_potential\_eq} and \texttt{sub.c\_sq}, then clear denominators. -/)]
theorem RiverExterior.relativisticEffectivePotential_eq_bernoulli_and_substrate
    {sub : DDFSubstrate} (re : RiverExterior sub)
    (planetMass angularMomentum r : ℝ) (hr : 0 < r) (hm : planetMass ≠ 0) :
    re.relativisticEffectivePotential planetMass angularMomentum r =
      planetMass * re.bernoulliPotential r -
        3 * re.G_phi * re.sourceMass * angularMomentum ^ 2 *
          (sub.rho_max_varphi * sub.j_min_varphi) / (planetMass * r ^ 3) := by
  have hr_ne : r ≠ 0 := ne_of_gt hr
  have hc_pos := sub.c_pos
  have hc2_ne : sub.c ^ 2 ≠ 0 := pow_ne_zero 2 (ne_of_gt hc_pos)
  unfold RiverExterior.relativisticEffectivePotential
  rw [re.bernoulli_potential_eq r hr, sub.c_sq]
  field_simp [hr_ne, hm]
  ring

/-- **Anomalous Perihelion Precession per Orbit (Radians)**:
$\Delta\varpi = \frac{6\pi G_\phi M}{c^2 a(1 - e^2)} = \frac{6\pi G_\phi M}{c^2 p}$,
derived identically from 1-loop QED/graviton scattering ([Partanen and Tulkki 2025]),
Einstein–Infeld–Hoffmann / Schwarzschild geodesics, and conservative DDF sheath mechanics. -/
@[blueprint "def:signals-ddf-perihelion-precession-rad"
  (title := "Anomalous perihelion precession per orbit Δϖ = 6π G_ϕ M / (c² a(1 - e²))")
  (statement := /-- For \texttt{re : RiverExterior sub} and \texttt{orb : PlanetaryOrbit},
    define the anomalous perihelion advance per revolution (in radians) as
    $\Delta\varpi = \frac{6\pi G_\phi M}{c^2 a(1-e^2)}$. -/)]
noncomputable def RiverExterior.perihelionPrecessionRad {sub : DDFSubstrate}
    (re : RiverExterior sub) (orb : PlanetaryOrbit) : ℝ :=
  6 * Real.pi * re.G_phi * re.sourceMass / (sub.c ^ 2 * orb.semiLatusRectum)

/-- **Acoustic-Horizon & DDF Substrate Forms of Planetary Perihelion Precession**:
The anomalous perihelion precession per orbit $\Delta\varpi$ is strictly positive and
equals both:
1. $\Delta\varpi = \frac{3\pi\,r_H}{a(1 - e^2)}$ in terms of the DDF acoustic horizon
   radius $r_H = 2 G_\phi M / c^2$, and
2. $\Delta\varpi = \frac{6\pi\,G_\phi M\,\varrho_{\max}^\varphi j_{\min}^\varphi}{a(1 - e^2)}$
   in terms of the DDF dispersed-phase compressibility-density product
   $\varrho_{\max}^\varphi j_{\min}^\varphi = c^{-2}$. -/
@[blueprint "thm:signals-ddf-perihelion-precession-horizon-and-substrate"
  (title := "Planetary perihelion precession in terms of DDF acoustic horizon r_H and substrate product ϱ_max^φ j_min^φ")
  (statement := /-- For any \texttt{re : RiverExterior sub} and \texttt{orb : PlanetaryOrbit}:
    (1) $0 < \Delta\varpi$,
    (2) $\Delta\varpi = \frac{3\pi\,r_H}{a(1-e^2)}$, and
    (3) $\Delta\varpi = \frac{6\pi\,G_\phi M\,\varrho_{\max}^\varphi j_{\min}^\varphi}{a(1-e^2)}$. -/)
  (proof := /-- Unfold \texttt{perihelionPrecessionRad} and \texttt{horizonRadius}, apply
    \texttt{sub.c\_sq} and \texttt{orb.radii\_identities}, and simplify by ring algebra. -/)]
theorem RiverExterior.perihelionPrecession_eq_horizon_and_substrate
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit) :
    0 < re.perihelionPrecessionRad orb ∧
      re.perihelionPrecessionRad orb =
        3 * Real.pi * re.horizonRadius / orb.semiLatusRectum ∧
      re.perihelionPrecessionRad orb =
        6 * Real.pi * re.G_phi * re.sourceMass *
          (sub.rho_max_varphi * sub.j_min_varphi) / orb.semiLatusRectum := by
  have h_p_pos := (orb.radii_identities).2.1
  have h_c_pos := sub.c_pos
  have h_G_pos := re.G_phi_pos
  have h_M_pos := re.sourceMass_pos
  have h_pi_pos := Real.pi_pos
  have h_pos : 0 < re.perihelionPrecessionRad orb := by
    unfold RiverExterior.perihelionPrecessionRad
    positivity
  have h_hor :
      re.perihelionPrecessionRad orb =
        3 * Real.pi * re.horizonRadius / orb.semiLatusRectum := by
    unfold RiverExterior.perihelionPrecessionRad RiverExterior.horizonRadius
    ring
  have h_sub :
      re.perihelionPrecessionRad orb =
        6 * Real.pi * re.G_phi * re.sourceMass *
          (sub.rho_max_varphi * sub.j_min_varphi) / orb.semiLatusRectum := by
    unfold RiverExterior.perihelionPrecessionRad
    rw [sub.c_sq, inv_mul_eq_div, div_div_eq_mul_div]
  exact ⟨h_pos, h_hor, h_sub⟩

/-- **Universal Planetary Precession Ratio Law Across Orbits**:
For any two planetary orbits `orb1` and `orb2` around the same central body
`re : RiverExterior sub`, the ratio of their per-orbit anomalous perihelion advances
is inversely proportional to the ratio of their semi-latus recta:
$$\frac{\Delta\varpi(\mathrm{orb}_1)}{\Delta\varpi(\mathrm{orb}_2)} = \frac{p_2}{p_1} = \frac{a_2(1 - e_2^2)}{a_1(1 - e_1^2)}.$$ -/
@[blueprint "thm:signals-ddf-planetary-precession-ratio"
  (title := "Universal inverse semi-latus rectum scaling of perihelion precession across planets")
  (statement := /-- For any two orbits \texttt{orb1}, \texttt{orb2} around \texttt{re : RiverExterior sub},
    $\frac{\Delta\varpi(\mathrm{orb}_1)}{\Delta\varpi(\mathrm{orb}_2)}
    = \frac{\mathrm{orb}_2.\mathrm{semiLatusRectum}}{\mathrm{orb}_1.\mathrm{semiLatusRectum}}$. -/)
  (proof := /-- Unfold \texttt{perihelionPrecessionRad} and cancel the common nonzero solar factor
    $6\pi G_\phi M / c^2$. -/)]
theorem RiverExterior.perihelionPrecession_ratio
    {sub : DDFSubstrate} (re : RiverExterior sub)
    (orb1 orb2 : PlanetaryOrbit) :
    re.perihelionPrecessionRad orb1 / re.perihelionPrecessionRad orb2 =
      orb2.semiLatusRectum / orb1.semiLatusRectum := by
  have hp1 : orb1.semiLatusRectum ≠ 0 := ne_of_gt (orb1.radii_identities).2.1
  have hp2 : orb2.semiLatusRectum ≠ 0 := ne_of_gt (orb2.radii_identities).2.1
  have hc : sub.c ≠ 0 := ne_of_gt sub.c_pos
  have hG : re.G_phi ≠ 0 := ne_of_gt re.G_phi_pos
  have hM : re.sourceMass ≠ 0 := ne_of_gt re.sourceMass_pos
  have hpi : Real.pi ≠ 0 := Real.pi_ne_zero
  unfold RiverExterior.perihelionPrecessionRad
  field_simp [hp1, hp2, hc, hG, hM, hpi]

/-- **Critique & Resolution: Conservative DDF / 1-Loop EFT Action vs. Dissipative Stokes Drag**:
In a classical Stokes-drag model with drag force $F_{\mathrm{drag}} > 0$ at orbital
speed $v > 0$, the mechanical energy rate $\frac{dE}{dt} = - F_{\mathrm{drag}} v < 0$
is strictly negative (causing secular semi-major axis decay ruled out by planetary
ephemerides), whereas in conservative 1-loop QFT / DDF sheath mechanics ($F_{\mathrm{drag}} = 0$),
the orbital energy rate vanishes ($\frac{dE}{dt} = 0$) while the conservative $r^{-3}$
potential term still generates the positive anomalous perihelion advance $\Delta\varpi > 0$. -/
@[blueprint "thm:signals-ddf-conservative-action-vs-stokes-drag"
  (title := "Conservative DDF / QFT orbital energy preservation vs. dissipative Stokes drag decay")
  (statement := /-- For $F_{\mathrm{drag}}>0$ and $v>0$, the dissipative power
    $P_{\mathrm{diss}}=-F_{\mathrm{drag}}v<0$, whereas for a conservative potential
    ($F_{\mathrm{drag}}=0$), $P_{\mathrm{diss}}=0$ while $\Delta\varpi>0$. -/)
  (proof := /-- Multiply $F_{\mathrm{drag}}>0$ by $v>0$ for the dissipative case, and combine
    $-0\cdot v=0$ with \texttt{perihelionPrecession\_eq\_horizon\_and\_substrate}. -/)]
theorem ddf_conservative_action_vs_stokes_drag_critique
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (F_drag v : ℝ) (hF : 0 < F_drag) (hv : 0 < v) :
    - F_drag * v < 0 ∧
      (- (0 : ℝ) * v = 0 ∧ 0 < re.perihelionPrecessionRad orb) :=
  ⟨by nlinarith, ⟨by ring, (re.perihelionPrecession_eq_horizon_and_substrate orb).1⟩⟩

/-! ### Exact $\pi$-Free Arcsecond Conversion & Normed Tensor Gaussian Splatting -/

/-- **Anomalous Perihelion Precession in Arcseconds per Orbit**:
Converts `perihelionPrecessionRad` from radians to arcseconds via the factor
$\frac{180 \times 3600}{\pi} = \frac{648000}{\pi}$. -/
@[blueprint "def:signals-ddf-perihelion-precession-arcsec"
  (title := "Anomalous perihelion precession in arcseconds per orbit")
  (statement := /-- Define $\Delta\varpi_{\mathrm{arcsec}} = \Delta\varpi\cdot\frac{648000}{\pi}$. -/)]
noncomputable def RiverExterior.perihelionPrecessionArcsecPerOrbit
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit) : ℝ :=
  re.perihelionPrecessionRad orb * (648000 / Real.pi)

/-- **Exact $\pi$-Cancellation in Arcsecond Perihelion Precession**:
When converting $\Delta\varpi = \frac{6\pi G_\phi M}{c^2 p} = \frac{3\pi r_H}{p}$
from radians to arcseconds per orbit, $\pi$ cancels identically, leaving the purely
rational formula $\Delta\varpi_{\mathrm{arcsec}} = \frac{1944000\,r_H}{p} = \frac{3888000\,G_\phi M}{c^2 p}$. -/
@[blueprint "thm:signals-ddf-perihelion-precession-arcsec-rational"
  (title := "Exact π-cancellation in arcsecond perihelion precession Δϖ_arcsec = 1944000 r_H / p")
  (statement := /-- For any \texttt{re : RiverExterior sub} and \texttt{orb : PlanetaryOrbit},
    $\Delta\varpi_{\mathrm{arcsec}} = \frac{1944000\,r_H}{p} = \frac{3888000\,G_\phi M}{c^2 p}$. -/)
  (proof := /-- Substitute \texttt{perihelionPrecession\_eq\_horizon\_and\_substrate} and cancel $\pi\ne 0$. -/)]
theorem RiverExterior.perihelionPrecessionArcsecPerOrbit_eq
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit) :
    re.perihelionPrecessionArcsecPerOrbit orb =
      1944000 * re.horizonRadius / orb.semiLatusRectum ∧
    re.perihelionPrecessionArcsecPerOrbit orb =
      3888000 * re.G_phi * re.sourceMass / (sub.c ^ 2 * orb.semiLatusRectum) := by
  have hpi : Real.pi ≠ 0 := Real.pi_ne_zero
  unfold RiverExterior.perihelionPrecessionArcsecPerOrbit
  refine ⟨?_, ?_⟩
  · rw [(re.perihelionPrecession_eq_horizon_and_substrate orb).2.1]
    field_simp [hpi]
    ring
  · unfold RiverExterior.perihelionPrecessionRad
    field_simp [hpi]
    ring

/-! ### Normed 2D Anisotropic Tensor Gaussian Splatting for $Gr_{\mathbb{C}}(2,4)$ and DDF Orbital/Sheath Fields -/

/-- A normed 2D anisotropic Tensor Gaussian Splat primitive for visualizing and
discretizing $Gr_{\mathbb{C}}(2,4)$ channel fields, DDF shear-jammed sheaths, and
gravitational sink/source potentials while preserving $L^1$ mass/energy normalization. -/
@[blueprint "def:signals-ddf-normed-tensor-gaussian-splat2d"
  (title := "Normed 2D anisotropic Tensor Gaussian Splat primitive")
  (statement := /-- A 2D anisotropic Gaussian splat with center $(x_0,y_0)$, conserved weight
    $w\ge 0$, positive principal widths $\sigma_1>0,\sigma_2>0$, and orientation angle $\theta\in\mathbb R$. -/)]
structure NormedTensorGaussianSplat2D where
  centerX : ℝ
  centerY : ℝ
  weight : ℝ
  weight_nonneg : 0 ≤ weight
  sigma1 : ℝ
  sigma1_pos : 0 < sigma1
  sigma2 : ℝ
  sigma2_pos : 0 < sigma2
  orientationAngle : ℝ

/-- Determinant of the $2 \times 2$ covariance matrix $\Sigma = R(\theta)\operatorname{diag}(\sigma_1^2, \sigma_2^2)R(\theta)^T$:
$\det \Sigma = \sigma_1^2 \sigma_2^2$. -/
@[blueprint "def:signals-ddf-splat2d-cov-det"
  (title := "Covariance determinant det Σ = σ₁² σ₂² of a 2D Tensor Gaussian Splat")
  (statement := /-- Define $\det\Sigma = \sigma_1^2\sigma_2^2$. -/)]
def NormedTensorGaussianSplat2D.covDet (splat : NormedTensorGaussianSplat2D) : ℝ :=
  splat.sigma1 ^ 2 * splat.sigma2 ^ 2

/-- Trace of the $2 \times 2$ covariance matrix $\Sigma$:
$\operatorname{Tr} \Sigma = \sigma_1^2 + \sigma_2^2$. -/
@[blueprint "def:signals-ddf-splat2d-cov-trace"
  (title := "Covariance trace Tr Σ = σ₁² + σ₂² of a 2D Tensor Gaussian Splat")
  (statement := /-- Define $\operatorname{Tr}\Sigma = \sigma_1^2+\sigma_2^2$. -/)]
def NormedTensorGaussianSplat2D.covTrace (splat : NormedTensorGaussianSplat2D) : ℝ :=
  splat.sigma1 ^ 2 + splat.sigma2 ^ 2

/-- Exact 2D $L^1(\mathbb{R}^2)$ Gaussian normalization factor
$\mathcal{N}(\Sigma) = \frac{1}{2\pi \sigma_1 \sigma_2}$. -/
@[blueprint "def:signals-ddf-splat2d-norm-factor"
  (title := "2D L¹ Gaussian normalization factor N(Σ) = 1 / (2π σ₁ σ₂)")
  (statement := /-- Define $\mathcal{N}(\Sigma) = \frac{1}{2\pi\sigma_1\sigma_2}$. -/)]
noncomputable def NormedTensorGaussianSplat2D.normFactor
    (splat : NormedTensorGaussianSplat2D) : ℝ :=
  1 / (2 * Real.pi * splat.sigma1 * splat.sigma2)

/-- Squared Mahalanobis distance $Q_\Sigma(x, y) = \frac{u_1^2}{\sigma_1^2} + \frac{u_2^2}{\sigma_2^2}$
in the rotated principal-axis frame of the splat. -/
@[blueprint "def:signals-ddf-splat2d-mahalanobis"
  (title := "Rotated Mahalanobis quadratic form Q_Σ(x, y)")
  (statement := /-- For displacement $(\Delta x,\Delta y)=(x-x_0,y-y_0)$ rotated by $\theta$ into
    $(u_1,u_2)$, define $Q_\Sigma(x,y) = \frac{u_1^2}{\sigma_1^2} + \frac{u_2^2}{\sigma_2^2}$. -/)]
noncomputable def NormedTensorGaussianSplat2D.mahalanobisSq
    (splat : NormedTensorGaussianSplat2D) (x y : ℝ) : ℝ :=
  let dx := x - splat.centerX
  let dy := y - splat.centerY
  let u1 := dx * Real.cos splat.orientationAngle + dy * Real.sin splat.orientationAngle
  let u2 := -dx * Real.sin splat.orientationAngle + dy * Real.cos splat.orientationAngle
  (u1 / splat.sigma1) ^ 2 + (u2 / splat.sigma2) ^ 2

/-- Pointwise evaluation of the normed 2D Tensor Gaussian Splat:
$G(x, y) = w\,\mathcal{N}(\Sigma)\,\exp\bigl(-\frac{1}{2} Q_\Sigma(x, y)\bigr)$. -/
@[blueprint "def:signals-ddf-splat2d-eval"
  (title := "Pointwise evaluation of a normed 2D Tensor Gaussian Splat")
  (statement := /-- Define $G(x,y) = w\,\mathcal{N}(\Sigma)\,\exp\bigl(-\frac{1}{2}Q_\Sigma(x,y)\bigr)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.eval
    (splat : NormedTensorGaussianSplat2D) (x y : ℝ) : ℝ :=
  splat.weight * splat.normFactor * Real.exp (- (splat.mahalanobisSq x y / 2))

/-- **Positivity, Peak Normalization, and Upper Bound of `NormedTensorGaussianSplat2D`**:
For every `splat : NormedTensorGaussianSplat2D` and $(x, y) \in \mathbb{R}^2$:
1. $\det \Sigma > 0$ and $\mathcal{N}(\Sigma) > 0$,
2. $Q_\Sigma(x, y) \ge 0$ and $Q_\Sigma(x_0, y_0) = 0$,
3. $0 \le G(x, y)$, $G(x_0, y_0) = w\,\mathcal{N}(\Sigma)$, and $G(x, y) \le G(x_0, y_0)$. -/
@[blueprint "thm:signals-ddf-splat2d-properties"
  (title := "Positivity, center peak value, and global upper bound of NormedTensorGaussianSplat2D")
  (statement := /-- For any \texttt{splat : NormedTensorGaussianSplat2D} and $(x,y)\in\mathbb R^2$:
    $\det\Sigma>0$, $\mathcal{N}(\Sigma)>0$, $0\le Q_\Sigma(x,y)$, $0\le G(x,y)$,
    $G(x_0,y_0)=w\,\mathcal{N}(\Sigma)$, and $G(x,y)\le G(x_0,y_0)$. -/)
  (proof := /-- Use positivity of $\sigma_1,\sigma_2,\pi$, sum-of-squares nonnegativity of
    $Q_\Sigma$, and monotonicity of $\exp$ on $(-\infty,0]$. -/)]
theorem NormedTensorGaussianSplat2D.eval_properties
    (splat : NormedTensorGaussianSplat2D) (x y : ℝ) :
    0 < splat.covDet ∧
      0 < splat.normFactor ∧
      0 ≤ splat.mahalanobisSq x y ∧
      0 ≤ splat.eval x y ∧
      splat.eval splat.centerX splat.centerY = splat.weight * splat.normFactor ∧
      splat.eval x y ≤ splat.eval splat.centerX splat.centerY := by
  have hs1 := splat.sigma1_pos
  have hs2 := splat.sigma2_pos
  have hpi := Real.pi_pos
  have hw := splat.weight_nonneg
  have h_det : 0 < splat.covDet := by
    unfold NormedTensorGaussianSplat2D.covDet
    positivity
  have h_norm : 0 < splat.normFactor := by
    unfold NormedTensorGaussianSplat2D.normFactor
    positivity
  have h_mah : 0 ≤ splat.mahalanobisSq x y := by
    unfold NormedTensorGaussianSplat2D.mahalanobisSq
    positivity
  have h_eval_nonneg : 0 ≤ splat.eval x y := by
    unfold NormedTensorGaussianSplat2D.eval
    positivity
  have h_center_mah : splat.mahalanobisSq splat.centerX splat.centerY = 0 := by
    unfold NormedTensorGaussianSplat2D.mahalanobisSq
    simp
  have h_center_eval :
      splat.eval splat.centerX splat.centerY = splat.weight * splat.normFactor := by
    unfold NormedTensorGaussianSplat2D.eval
    rw [h_center_mah]
    simp
  have h_le : splat.eval x y ≤ splat.eval splat.centerX splat.centerY := by
    rw [h_center_eval]
    unfold NormedTensorGaussianSplat2D.eval
    have h_exp_le : Real.exp (- (splat.mahalanobisSq x y / 2)) ≤ 1 :=
      Real.exp_le_one_iff.mpr (by linarith)
    have h_wn_nonneg : 0 ≤ splat.weight * splat.normFactor :=
      mul_nonneg hw (le_of_lt h_norm)
    calc
      splat.weight * splat.normFactor * Real.exp (- (splat.mahalanobisSq x y / 2)) ≤
          splat.weight * splat.normFactor * 1 :=
        mul_le_mul_of_nonneg_left h_exp_le h_wn_nonneg
      _ = splat.weight * splat.normFactor := mul_one _
  exact ⟨h_det, h_norm, h_mah, h_eval_nonneg, h_center_eval, h_le⟩

/-- **DDF Moving-Sheath Normed Tensor Gaussian Splat**:
Constructs a `NormedTensorGaussianSplat2D` for a subluminal `MovingSheath` $s$ with
longitudinal Lorentz/jamming contraction $\sigma_1 = \sigma_0 \mathcal{V}(s) = \sigma_0 \gamma_\varphi(v)^{-1}$
and transverse width $\sigma_2 = \sigma_0$ ($0 < \sigma_0$). -/
@[blueprint "def:signals-ddf-sheath-tensor-splat"
  (title := "DDF MovingSheath normed Tensor Gaussian Splat with longitudinal jamming contraction")
  (statement := /-- For a subluminal sheath $s$, base width $\sigma_0>0$, and weight $w\ge 0$,
    construct a 2D tensor Gaussian splat with longitudinal width
    $\sigma_1=\sigma_0\,\mathcal{V}(s)=\sigma_0\,\gamma_\varphi(v)^{-1}$ and transverse width $\sigma_2=\sigma_0$. -/)]
noncomputable def MovingSheath.ddfTensorSplat {sub : DDFSubstrate}
    (s : MovingSheath sub) (centerX centerY weight sigma0 : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (orientationAngle : ℝ) :
    NormedTensorGaussianSplat2D :=
  { centerX := centerX
    centerY := centerY
    weight := weight
    weight_nonneg := hw
    sigma1 := sigma0 * s.coherenceVisibility
    sigma1_pos := mul_pos h_sigma0 (Real.sqrt_pos.mpr s.one_sub_betaSq_pos)
    sigma2 := sigma0
    sigma2_pos := h_sigma0
    orientationAngle := orientationAngle }

/-- **DDF Moving-Sheath Tensor Splat Covariance & Jamming Amplification Identities**:
For any subluminal `MovingSheath` $s$, the DDF tensor splat satisfies:
1. $\det \Sigma_{\mathrm{DDF}}(s) = \sigma_0^4 (1 - \beta^2) = \sigma_0^4 \gamma_\varphi(v)^{-2}$, and
2. The $L^1$ peak normalization factor scales directly with the DDF jamming factor:
   $\mathcal{N}_{\mathrm{DDF}}(s) = \frac{\gamma_\varphi(v)}{2\pi \sigma_0^2}$. -/
@[blueprint "thm:signals-ddf-sheath-tensor-splat-identities"
  (title := "DDF MovingSheath tensor splat covariance determinant σ₀⁴ γ_φ⁻² and peak amplification γ_φ / (2π σ₀²)")
  (statement := /-- For \texttt{splat = s.ddfTensorSplat(x₀,y₀,w,σ₀,hw,hσ₀,θ)},
    $\det\Sigma_{\mathrm{DDF}} = \sigma_0^4(1-\beta^2) = \sigma_0^4\,\gamma_\varphi(v)^{-2}$ and
    $\mathcal{N}_{\mathrm{DDF}} = \frac{\gamma_\varphi(v)}{2\pi\sigma_0^2}$. -/)
  (proof := /-- Unfold \texttt{ddfTensorSplat}, apply \texttt{visibility\_jamming\_duality}
    ($\mathcal{V}(s)=\gamma_\varphi(v)^{-1}$ and $\mathcal{V}(s)^2=1-\beta^2$), and simplify. -/)]
theorem MovingSheath.ddfTensorSplat_identities {sub : DDFSubstrate}
    (s : MovingSheath sub) (centerX centerY weight sigma0 : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (orientationAngle : ℝ) :
    let splat := s.ddfTensorSplat centerX centerY weight sigma0 hw h_sigma0 orientationAngle
    splat.covDet = sigma0 ^ 4 * (1 - s.betaSq) ∧
      splat.covDet = sigma0 ^ 4 * (s.jammingFactor ^ 2)⁻¹ ∧
      splat.normFactor = s.jammingFactor / (2 * Real.pi * sigma0 ^ 2) := by
  intro splat
  have h_pos := s.one_sub_betaSq_pos
  have h_vis_sq : s.coherenceVisibility ^ 2 = 1 - s.betaSq := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sq_sqrt (le_of_lt h_pos)
  have h_vis_inv : s.coherenceVisibility = (s.jammingFactor)⁻¹ :=
    (s.visibility_jamming_duality).1
  have h_det1 : splat.covDet = sigma0 ^ 4 * (1 - s.betaSq) := by
    dsimp [splat, MovingSheath.ddfTensorSplat, NormedTensorGaussianSplat2D.covDet]
    calc
      (sigma0 * s.coherenceVisibility) ^ 2 * sigma0 ^ 2 =
          sigma0 ^ 4 * s.coherenceVisibility ^ 2 := by ring
      _ = sigma0 ^ 4 * (1 - s.betaSq) := by rw [h_vis_sq]
  have h_det2 : splat.covDet = sigma0 ^ 4 * (s.jammingFactor ^ 2)⁻¹ := by
    dsimp [splat, MovingSheath.ddfTensorSplat, NormedTensorGaussianSplat2D.covDet]
    rw [h_vis_inv]
    ring
  have h_norm : splat.normFactor = s.jammingFactor / (2 * Real.pi * sigma0 ^ 2) := by
    dsimp [splat, MovingSheath.ddfTensorSplat, NormedTensorGaussianSplat2D.normFactor]
    rw [h_vis_inv]
    have h_s0_ne : sigma0 ≠ 0 := ne_of_gt h_sigma0
    have h_pi_ne : Real.pi ≠ 0 := Real.pi_ne_zero
    have h_jam_ne : s.jammingFactor ≠ 0 := ne_of_gt s.jammingFactor_pos
    field_simp [h_s0_ne, h_pi_ne, h_jam_ne]
  exact ⟨h_det1, h_det2, h_norm⟩

/-- **Complex $Gr_{\mathbb{C}}(2,4)$ Planetary Orbit Normed Tensor Gaussian Splat**:
Constructs a `NormedTensorGaussianSplat2D` whose principal variances are weighted by
the two $Gr_{\mathbb{C}}(2,4)$ Madelung channel densities $|w_A^{\mathbb{C}}|^2 = 1 + e = r_{\max}/a$
and $|w_B^{\mathbb{C}}|^2 = 1 - e = r_{\min}/a$:
$\sigma_1 = \sigma_0 \sqrt{1 + e}$ and $\sigma_2 = \sigma_0 \sqrt{1 - e}$. -/
@[blueprint "def:signals-ddf-planetary-gr24-tensor-splat"
  (title := "Complex Gr_C(2,4) planetary orbit normed Tensor Gaussian Splat")
  (statement := /-- For \texttt{orb : PlanetaryOrbit}, base width $\sigma_0>0$, and weight $w\ge 0$,
    construct a 2D tensor Gaussian splat with principal widths
    $\sigma_1=\sigma_0\sqrt{1+e}$ and $\sigma_2=\sigma_0\sqrt{1-e}$. -/)]
noncomputable def _root_.Signals.QEDGravity.PlanetaryOrbit.gr24TensorSplat
    (orb : PlanetaryOrbit) (centerX centerY weight sigma0 : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (varpiAngle : ℝ) :
    NormedTensorGaussianSplat2D :=
  { centerX := centerX
    centerY := centerY
    weight := weight
    weight_nonneg := hw
    sigma1 := sigma0 * Real.sqrt (1 + orb.eccentricity)
    sigma1_pos := mul_pos h_sigma0 (Real.sqrt_pos.mpr (by
      have := orb.eccentricity_nonneg; linarith))
    sigma2 := sigma0 * Real.sqrt (1 - orb.eccentricity)
    sigma2_pos := mul_pos h_sigma0 (Real.sqrt_pos.mpr (by
      have := orb.eccentricity_lt_one; linarith))
    orientationAngle := varpiAngle }

alias PlanetaryOrbit.gr24TensorSplat :=
  _root_.Signals.QEDGravity.PlanetaryOrbit.gr24TensorSplat

/-- **$Gr_{\mathbb{C}}(2,4)$ Planetary Orbit Tensor Splat Covariance Trace & Determinant Laws**:
For any `PlanetaryOrbit` `orb`, the $Gr_{\mathbb{C}}(2,4)$ tensor splat satisfies:
1. $\operatorname{Tr} \Sigma_{Gr_{\mathbb{C}}(2,4)} = 2 \sigma_0^2$, and
2. $\det \Sigma_{Gr_{\mathbb{C}}(2,4)} = \sigma_0^4 (1 - e^2) = \sigma_0^4 \frac{p}{a}$. -/
@[blueprint "thm:signals-ddf-planetary-gr24-tensor-splat-identities"
  (title := "Gr_C(2,4) planetary orbit tensor splat covariance trace 2σ₀² and determinant σ₀⁴ (p / a)")
  (statement := /-- For \texttt{splat = orb.gr24TensorSplat(x₀,y₀,w,σ₀,hw,hσ₀,ϖ)},
    $\operatorname{Tr}\Sigma_{Gr_{\mathbb C}(2,4)} = 2\sigma_0^2$,
    $\det\Sigma_{Gr_{\mathbb C}(2,4)} = \sigma_0^4(1-e^2)$, and
    $\det\Sigma_{Gr_{\mathbb C}(2,4)} = \sigma_0^4\,\frac{p}{a}$. -/)
  (proof := /-- Unfold \texttt{gr24TensorSplat}, apply \texttt{Real.sq\_sqrt} to $1\pm e\ge 0$,
    and relate $1-e^2$ to $p/a$. -/)]
theorem _root_.Signals.QEDGravity.PlanetaryOrbit.gr24TensorSplat_identities
    (orb : PlanetaryOrbit) (centerX centerY weight sigma0 : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (varpiAngle : ℝ) :
    let splat := orb.gr24TensorSplat centerX centerY weight sigma0 hw h_sigma0 varpiAngle
    splat.covTrace = 2 * sigma0 ^ 2 ∧
      splat.covDet = sigma0 ^ 4 * (1 - orb.eccentricity ^ 2) ∧
      splat.covDet = sigma0 ^ 4 * (orb.semiLatusRectum / orb.semiMajorAxis) := by
  intro splat
  have ha_ne : orb.semiMajorAxis ≠ 0 := ne_of_gt orb.semiMajorAxis_pos
  have he0 := orb.eccentricity_nonneg
  have he1 := orb.eccentricity_lt_one
  have h1pe : 0 ≤ 1 + orb.eccentricity := by linarith
  have h1me : 0 ≤ 1 - orb.eccentricity := by linarith
  have h_sq1 : (Real.sqrt (1 + orb.eccentricity)) ^ 2 = 1 + orb.eccentricity :=
    Real.sq_sqrt h1pe
  have h_sq2 : (Real.sqrt (1 - orb.eccentricity)) ^ 2 = 1 - orb.eccentricity :=
    Real.sq_sqrt h1me
  have h_tr : splat.covTrace = 2 * sigma0 ^ 2 := by
    dsimp [splat, _root_.Signals.QEDGravity.PlanetaryOrbit.gr24TensorSplat,
      NormedTensorGaussianSplat2D.covTrace]
    rw [mul_pow, mul_pow, h_sq1, h_sq2]
    ring
  have h_det1 : splat.covDet = sigma0 ^ 4 * (1 - orb.eccentricity ^ 2) := by
    dsimp [splat, _root_.Signals.QEDGravity.PlanetaryOrbit.gr24TensorSplat,
      NormedTensorGaussianSplat2D.covDet]
    rw [mul_pow, mul_pow, h_sq1, h_sq2]
    ring
  have h_slr : orb.semiLatusRectum / orb.semiMajorAxis = 1 - orb.eccentricity ^ 2 := by
    unfold Signals.QEDGravity.PlanetaryOrbit.semiLatusRectum
    exact mul_div_cancel_left₀ (1 - orb.eccentricity ^ 2) ha_ne
  refine ⟨h_tr, h_det1, ?_⟩
  rw [h_det1, h_slr]

alias PlanetaryOrbit.gr24TensorSplat_identities :=
  _root_.Signals.QEDGravity.PlanetaryOrbit.gr24TensorSplat_identities

/-- **Complex $Gr_{\mathbb{C}}(2,4)$ Twistor Wavepacket on a Normed Tensor Gaussian Splat**:
Given a spatial Gaussian envelope `splat : NormedTensorGaussianSplat2D` and a
complex $2 \times 4$ Grassmannian twistor matrix $M_{\mathbb{C}} \in \mathbb{C}^{2 \times 4}$,
the coherent twistor wavepacket weights the square-root Gaussian amplitude
$\sqrt{G(x, y)}$ by the sum of the two uncrossed complex Plücker channel amplitudes
$w_A^{\mathbb{C}}(M_{\mathbb{C}}) + w_B^{\mathbb{C}}(M_{\mathbb{C}})$. -/
@[blueprint "def:signals-ddf-splat2d-complex-twistor-wavepacket"
  (title := "Complex Gr_C(2,4) twistor wavepacket on a NormedTensorGaussianSplat2D")
  (statement := /-- For \texttt{splat : NormedTensorGaussianSplat2D} and
    $M_{\mathbb C}\in\mathbb C^{2\times 4}$, define
    $\Psi_{\mathrm{splat}}(M_{\mathbb C};x,y) = \sqrt{G(x,y)}\,\bigl(w_A^{\mathbb C}(M_{\mathbb C})+w_B^{\mathbb C}(M_{\mathbb C})\bigr)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.complexTwistorWavepacket
    (splat : NormedTensorGaussianSplat2D) (M_C : Matrix (Fin 2) (Fin 4) ℂ)
    (x y : ℝ) : ℂ :=
  ↑(Real.sqrt (splat.eval x y)) *
    (complexPluckerSinkAmplitudeA M_C + complexPluckerSinkAmplitudeB M_C)

/-- **Madelung Intensity of a Complex $Gr_{\mathbb{C}}(2,4)$ Twistor Gaussian Splat**:
$I_{\mathrm{splat}}(M_{\mathbb{C}}; x, y) = \bigl|\Psi_{\mathrm{splat}}(M_{\mathbb{C}}; x, y)\bigr|^2$. -/
@[blueprint "def:signals-ddf-splat2d-complex-twistor-intensity"
  (title := "Madelung intensity of a complex Gr_C(2,4) twistor Gaussian splat")
  (statement := /-- Define $I_{\mathrm{splat}}(M_{\mathbb C};x,y) =
    \operatorname{normSq}\bigl(\Psi_{\mathrm{splat}}(M_{\mathbb C};x,y)\bigr)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.complexTwistorIntensity
    (splat : NormedTensorGaussianSplat2D) (M_C : Matrix (Fin 2) (Fin 4) ℂ)
    (x y : ℝ) : ℝ :=
  Complex.normSq (splat.complexTwistorWavepacket M_C x y)

/-- **How Normed Tensor Gaussian Splatters Represent $Gr_{\mathbb{C}}(2,4)$ Twistors (Coherent Plücker Factorization & Interference Expansion)**:
For any `splat : NormedTensorGaussianSplat2D` and any $M_{\mathbb{C}} \in \mathbb{C}^{2 \times 4}$:
1. By the 3-term complex Plücker relation, the twistor wavepacket factors through the
   crossing Plücker minor product:
   $\Psi_{\mathrm{splat}}(M_{\mathbb{C}}; x, y) = \sqrt{G(x,y)}\,\Delta_{02}^{\mathbb{C}}(M_{\mathbb{C}})\,\Delta_{13}^{\mathbb{C}}(M_{\mathbb{C}})$,
2. Its Madelung intensity equals the normed Gaussian envelope $G(x,y)$ times the
   squared modulus of the crossing Plücker product, and expands into the two channel
   densities $|w_A^{\mathbb{C}}|^2 + |w_B^{\mathbb{C}}|^2$ plus the coherent twistor
   phase cross-term $2\operatorname{Re}(w_A^{\mathbb{C}} \overline{w_B^{\mathbb{C}}})$, and
3. At any destructive twistor phase configuration where $\Delta_{02}^{\mathbb{C}}\Delta_{13}^{\mathbb{C}} = 0$
   (i.e. $w_A^{\mathbb{C}} + w_B^{\mathbb{C}} = 0$), the splat intensity vanishes
   identically ($I_{\mathrm{splat}} = 0$), resolving the limitation of purely real
   positive Gaussian splats. -/
@[blueprint "thm:signals-ddf-splat2d-complex-twistor-representation"
  (title := "Complex Gr_C(2,4) twistor representation theorem for NormedTensorGaussianSplat2D")
  (statement := /-- For any \texttt{splat : NormedTensorGaussianSplat2D} and $M_{\mathbb C}\in\mathbb C^{2\times 4}$:
    (1) $\Psi_{\mathrm{splat}}(M_{\mathbb C};x,y) = \sqrt{G(x,y)}\,\Delta_{02}^{\mathbb C}(M_{\mathbb C})\Delta_{13}^{\mathbb C}(M_{\mathbb C})$,
    (2) $I_{\mathrm{splat}}(M_{\mathbb C};x,y) = G(x,y)\,\bigl|\Delta_{02}^{\mathbb C}(M_{\mathbb C})\Delta_{13}^{\mathbb C}(M_{\mathbb C})\bigr|^2
    = G(x,y)\,\bigl(|w_A^{\mathbb C}|^2 + |w_B^{\mathbb C}|^2 + 2\operatorname{Re}(w_A^{\mathbb C}\,\overline{w_B^{\mathbb C}})\bigr)$, and
    (3) if $w_A^{\mathbb C}(M_{\mathbb C})+w_B^{\mathbb C}(M_{\mathbb C})=0$, then $I_{\mathrm{splat}}(M_{\mathbb C};x,y)=0$. -/)
  (proof := /-- Apply \texttt{complexGr24\_crossing\_eq\_channel\_sum}, factor
    $\operatorname{normSq}(\uparrow\sqrt{G(x,y)})=G(x,y)$ using $G(x,y)\ge 0$ from
    \texttt{eval\_properties}, and expand $\operatorname{normSq}(w_A^{\mathbb C}+w_B^{\mathbb C})$. -/)]
theorem NormedTensorGaussianSplat2D.complexTwistor_representation_identities
    (splat : NormedTensorGaussianSplat2D) (M_C : Matrix (Fin 2) (Fin 4) ℂ)
    (x y : ℝ) :
    splat.complexTwistorWavepacket M_C x y =
      ↑(Real.sqrt (splat.eval x y)) *
        (complexTwoRowMinor M_C 0 2 * complexTwoRowMinor M_C 1 3) ∧
    splat.complexTwistorIntensity M_C x y =
      splat.eval x y *
        Complex.normSq (complexTwoRowMinor M_C 0 2 * complexTwoRowMinor M_C 1 3) ∧
    splat.complexTwistorIntensity M_C x y =
      splat.eval x y *
        (Complex.normSq (complexPluckerSinkAmplitudeA M_C) +
          Complex.normSq (complexPluckerSinkAmplitudeB M_C) +
          2 * ((complexPluckerSinkAmplitudeA M_C).re *
                (complexPluckerSinkAmplitudeB M_C).re +
              (complexPluckerSinkAmplitudeA M_C).im *
                (complexPluckerSinkAmplitudeB M_C).im)) ∧
    (complexPluckerSinkAmplitudeA M_C + complexPluckerSinkAmplitudeB M_C = 0 →
      splat.complexTwistorIntensity M_C x y = 0) := by
  have h_eval_nonneg : 0 ≤ splat.eval x y := (splat.eval_properties x y).2.2.2.1
  have h_plucker :
      complexPluckerSinkAmplitudeA M_C + complexPluckerSinkAmplitudeB M_C =
        complexTwoRowMinor M_C 0 2 * complexTwoRowMinor M_C 1 3 := by
    unfold complexPluckerSinkAmplitudeA complexPluckerSinkAmplitudeB
    exact (complexGr24_crossing_eq_channel_sum M_C).symm
  have h_wp :
      splat.complexTwistorWavepacket M_C x y =
        ↑(Real.sqrt (splat.eval x y)) *
          (complexTwoRowMinor M_C 0 2 * complexTwoRowMinor M_C 1 3) := by
    unfold NormedTensorGaussianSplat2D.complexTwistorWavepacket
    rw [h_plucker]
  have h_norm_sqrt :
      Complex.normSq (↑(Real.sqrt (splat.eval x y)) : ℂ) = splat.eval x y := by
    rw [Complex.normSq_ofReal, ← sq, Real.sq_sqrt h_eval_nonneg]
  have h_int1 :
      splat.complexTwistorIntensity M_C x y =
        splat.eval x y *
          Complex.normSq (complexTwoRowMinor M_C 0 2 * complexTwoRowMinor M_C 1 3) := by
    unfold NormedTensorGaussianSplat2D.complexTwistorIntensity
    rw [h_wp, Complex.normSq_mul, h_norm_sqrt]
  have h_int2 :
      splat.complexTwistorIntensity M_C x y =
        splat.eval x y *
          (Complex.normSq (complexPluckerSinkAmplitudeA M_C) +
            Complex.normSq (complexPluckerSinkAmplitudeB M_C) +
            2 * ((complexPluckerSinkAmplitudeA M_C).re *
                  (complexPluckerSinkAmplitudeB M_C).re +
                (complexPluckerSinkAmplitudeA M_C).im *
                  (complexPluckerSinkAmplitudeB M_C).im)) := by
    unfold NormedTensorGaussianSplat2D.complexTwistorIntensity
      NormedTensorGaussianSplat2D.complexTwistorWavepacket
    rw [Complex.normSq_mul, h_norm_sqrt]
    congr 1
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im]
    ring
  refine ⟨h_wp, h_int1, h_int2, ?_⟩
  intro h_zero
  unfold NormedTensorGaussianSplat2D.complexTwistorIntensity
    NormedTensorGaussianSplat2D.complexTwistorWavepacket
  rw [h_zero, mul_zero, Complex.normSq_zero]

/-- **Repulsive Core Bohm Quantum Potential of a Normed 2D Tensor Gaussian Splat**:
At the center $(x_0, y_0)$ of a 2D anisotropic Gaussian splat with principal widths
$\sigma_1, \sigma_2 > 0$, the normalized Laplacian of $\sqrt{G(x,y)}$ is
$\frac{\nabla^2 \sqrt{G}}{\sqrt{G}}\big|_{(x_0,y_0)} = -\frac{1}{2}(\sigma_1^{-2} + \sigma_2^{-2})$,
so the regularized Bohm quantum potential is finite and strictly repulsive:
$Q_{\mathrm{core}}(\Sigma) = \frac{\hbar^2}{4m}\left(\frac{1}{\sigma_1^2} + \frac{1}{\sigma_2^2}\right) = \frac{\hbar^2\,\operatorname{Tr}\Sigma}{4m\,\det\Sigma}$. -/
@[blueprint "def:signals-ddf-splat2d-core-bohm-potential"
  (title := "Core repulsive Bohm quantum potential Q_core(Σ) of a 2D Tensor Gaussian Splat")
  (statement := /-- For \texttt{splat : NormedTensorGaussianSplat2D}, boson mass $m$, and $\hbar$,
    define $Q_{\mathrm{core}}(\Sigma) = \frac{\hbar^2}{4m}\left(\frac{1}{\sigma_1^2}+\frac{1}{\sigma_2^2}\right)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.coreBohmPotential
    (splat : NormedTensorGaussianSplat2D) (m_boson hbar : ℝ) : ℝ :=
  (hbar ^ 2 / (4 * m_boson)) * (1 / splat.sigma1 ^ 2 + 1 / splat.sigma2 ^ 2)

/-- **Core Bohm Quantum Potential Identities & DDF Jamming Scaling**:
1. For any `splat : NormedTensorGaussianSplat2D`, $m > 0$, and $\hbar \neq 0$,
   $Q_{\mathrm{core}}(\Sigma) = \frac{\hbar^2\,\operatorname{Tr}\Sigma}{4m\,\det\Sigma} > 0$
   (regularizing point-core singularities), and
2. For a DDF moving sheath `s.ddfTensorSplat`, $Q_{\mathrm{core}}$ scales with the
   squared constitutive jamming factor as
   $Q_{\mathrm{core}}^{\mathrm{DDF}}(s) = \frac{\hbar^2}{4 m \sigma_0^2}\bigl(\gamma_\varphi(v)^2 + 1\bigr)$. -/
@[blueprint "thm:signals-ddf-splat2d-core-bohm-identities"
  (title := "Core Bohm quantum potential trace/determinant identity and DDF γ_φ(v)² + 1 scaling")
  (statement := /-- For \texttt{splat : NormedTensorGaussianSplat2D} with $m>0$ and $\hbar\ne 0$:
    (1) $0 < Q_{\mathrm{core}}(\Sigma)$,
    (2) $Q_{\mathrm{core}}(\Sigma) = \frac{\hbar^2\,\operatorname{Tr}\Sigma}{4m\,\det\Sigma}$, and
    (3) for \texttt{s.ddfTensorSplat},
    $Q_{\mathrm{core}}^{\mathrm{DDF}}(s) = \frac{\hbar^2}{4m\sigma_0^2}\bigl(\gamma_\varphi(v)^2 + 1\bigr)$. -/)
  (proof := /-- Combine $\frac{1}{\sigma_1^2}+\frac{1}{\sigma_2^2}=\frac{\sigma_1^2+\sigma_2^2}{\sigma_1^2\sigma_2^2}$
    and substitute $\sigma_1=\sigma_0\,\mathcal{V}(s)=\sigma_0\,\gamma_\varphi(v)^{-1}$. -/)]
theorem NormedTensorGaussianSplat2D.coreBohmPotential_identities
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (splat : NormedTensorGaussianSplat2D)
    (centerX centerY weight sigma0 m_boson hbar orientationAngle : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0)
    (hm : 0 < m_boson) (h_hbar : hbar ≠ 0) :
    let splat_ddf := s.ddfTensorSplat centerX centerY weight sigma0 hw h_sigma0 orientationAngle
    0 < splat.coreBohmPotential m_boson hbar ∧
      splat.coreBohmPotential m_boson hbar =
        hbar ^ 2 * splat.covTrace / (4 * m_boson * splat.covDet) ∧
      splat_ddf.coreBohmPotential m_boson hbar =
        (hbar ^ 2 / (4 * m_boson * sigma0 ^ 2)) * (s.jammingFactor ^ 2 + 1) := by
  intro splat_ddf
  have hs1 : 0 < splat.sigma1 := splat.sigma1_pos
  have hs2 : 0 < splat.sigma2 := splat.sigma2_pos
  have hs1_ne : splat.sigma1 ^ 2 ≠ 0 := pow_ne_zero 2 (ne_of_gt hs1)
  have hs2_ne : splat.sigma2 ^ 2 ≠ 0 := pow_ne_zero 2 (ne_of_gt hs2)
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have h_hbar_sq : 0 < hbar ^ 2 := sq_pos_of_ne_zero h_hbar
  have h_pos : 0 < splat.coreBohmPotential m_boson hbar := by
    unfold NormedTensorGaussianSplat2D.coreBohmPotential
    positivity
  have h_tr_det :
      splat.coreBohmPotential m_boson hbar =
        hbar ^ 2 * splat.covTrace / (4 * m_boson * splat.covDet) := by
    unfold NormedTensorGaussianSplat2D.coreBohmPotential
      NormedTensorGaussianSplat2D.covTrace NormedTensorGaussianSplat2D.covDet
    field_simp [hs1_ne, hs2_ne, hm_ne]
    ring
  have h_ddf_q :
      splat_ddf.coreBohmPotential m_boson hbar =
        (hbar ^ 2 / (4 * m_boson * sigma0 ^ 2)) * (s.jammingFactor ^ 2 + 1) := by
    dsimp [splat_ddf, MovingSheath.ddfTensorSplat,
      NormedTensorGaussianSplat2D.coreBohmPotential]
    rw [(s.visibility_jamming_duality).1]
    have hs0_ne : sigma0 ≠ 0 := ne_of_gt h_sigma0
    have hjam_ne : s.jammingFactor ≠ 0 := ne_of_gt s.jammingFactor_pos
    field_simp [hs0_ne, hjam_ne, hm_ne]
  exact ⟨h_pos, h_tr_det, h_ddf_q⟩

/-- **Principal Longitudinal Component $\Pi_{11}(x, y)$ of the Madelung Quantum Pressure Tensor**:
Because $\ln G(x, y) = \ln(w\,\mathcal{N}(\Sigma)) - \frac{1}{2}(\mathbf{x}-\mathbf{x}_0)^T \Sigma^{-1}(\mathbf{x}-\mathbf{x}_0)$,
the negative Hessian of the log-density is spatially constant and equals the precision
matrix $\Sigma^{-1} = R(\theta)\operatorname{diag}(\sigma_1^{-2}, \sigma_2^{-2})R(\theta)^T$.
Consequently, the Madelung quantum pressure tensor
$\Pi_{ij}(x, y) = -\frac{\hbar^2}{4m^2} G(x, y) \partial_i \partial_j \ln G(x, y)$
has principal eigenvalues $\Pi_{11}(x, y) = \frac{\hbar^2}{4m^2 \sigma_1^2} G(x, y)$
and $\Pi_{22}(x, y) = \frac{\hbar^2}{4m^2 \sigma_2^2} G(x, y)$. -/
@[blueprint "def:signals-ddf-splat2d-quantum-pressure-principal1"
  (title := "Principal longitudinal quantum pressure Π_11(x,y) of a 2D Tensor Gaussian Splat")
  (statement := /-- For \texttt{splat : NormedTensorGaussianSplat2D}, define
    $\Pi_{11}(x,y) = \frac{\hbar^2}{4m^2\sigma_1^2}\,G(x,y)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.quantumPressurePrincipal1
    (splat : NormedTensorGaussianSplat2D) (m_boson hbar x y : ℝ) : ℝ :=
  (hbar ^ 2 / (4 * m_boson ^ 2 * splat.sigma1 ^ 2)) * splat.eval x y

/-- **Principal Transverse Component $\Pi_{22}(x, y)$ of the Madelung Quantum Pressure Tensor**:
$\Pi_{22}(x, y) = \frac{\hbar^2}{4m^2 \sigma_2^2} G(x, y)$. -/
@[blueprint "def:signals-ddf-splat2d-quantum-pressure-principal2"
  (title := "Principal transverse quantum pressure Π_22(x,y) of a 2D Tensor Gaussian Splat")
  (statement := /-- For \texttt{splat : NormedTensorGaussianSplat2D}, define
    $\Pi_{22}(x,y) = \frac{\hbar^2}{4m^2\sigma_2^2}\,G(x,y)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.quantumPressurePrincipal2
    (splat : NormedTensorGaussianSplat2D) (m_boson hbar x y : ℝ) : ℝ :=
  (hbar ^ 2 / (4 * m_boson ^ 2 * splat.sigma2 ^ 2)) * splat.eval x y

/-- **Trace $\operatorname{Tr}\Pi(x, y) = \Pi_{11}(x, y) + \Pi_{22}(x, y)$ of the Madelung Quantum Pressure Tensor**. -/
@[blueprint "def:signals-ddf-splat2d-quantum-pressure-trace"
  (title := "Trace Tr Π(x,y) of the Madelung quantum pressure tensor of a 2D Tensor Gaussian Splat")
  (statement := /-- Define $\operatorname{Tr}\Pi(x,y) = \Pi_{11}(x,y) + \Pi_{22}(x,y)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.quantumPressureTrace
    (splat : NormedTensorGaussianSplat2D) (m_boson hbar x y : ℝ) : ℝ :=
  splat.quantumPressurePrincipal1 m_boson hbar x y +
    splat.quantumPressurePrincipal2 m_boson hbar x y

/-- **Determinant $\det\Pi(x, y) = \Pi_{11}(x, y)\,\Pi_{22}(x, y)$ of the Madelung Quantum Pressure Tensor**. -/
@[blueprint "def:signals-ddf-splat2d-quantum-pressure-det"
  (title := "Determinant det Π(x,y) of the Madelung quantum pressure tensor of a 2D Tensor Gaussian Splat")
  (statement := /-- Define $\det\Pi(x,y) = \Pi_{11}(x,y)\,\Pi_{22}(x,y)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.quantumPressureDet
    (splat : NormedTensorGaussianSplat2D) (m_boson hbar x y : ℝ) : ℝ :=
  splat.quantumPressurePrincipal1 m_boson hbar x y *
    splat.quantumPressurePrincipal2 m_boson hbar x y

/-- **Madelung Quantum Pressure Tensor Precision-Matrix Identities & DDF Anisotropy Theorem**:
For any `splat : NormedTensorGaussianSplat2D` and $m > 0$:
1. The trace of the quantum pressure tensor equals $\frac{\hbar^2\,\operatorname{Tr}\Sigma}{4m^2\,\det\Sigma}\,G(x, y)
   = \frac{1}{m}\,Q_{\mathrm{core}}(\Sigma)\,G(x, y)$,
2. Its determinant equals $\left(\frac{\hbar^2}{4m^2}\right)^2 \frac{G(x, y)^2}{\det\Sigma}$, and
3. For a DDF moving sheath `s.ddfTensorSplat`, the longitudinal principal quantum stress
   exceeds the transverse quantum stress by the squared Lorentz jamming factor:
   $\Pi_{11}^{\mathrm{DDF}}(x, y) = \gamma_\varphi(v)^2\,\Pi_{22}^{\mathrm{DDF}}(x, y)$. -/
@[blueprint "thm:signals-ddf-splat2d-quantum-pressure-identities"
  (title := "Madelung quantum pressure tensor Π_ij precision-matrix and DDF jamming anisotropy theorem")
  (statement := /-- For \texttt{splat : NormedTensorGaussianSplat2D} and $m>0$:
    (1) $\operatorname{Tr}\Pi(x,y) = \frac{1}{m}\,Q_{\mathrm{core}}(\Sigma)\,G(x,y)
    = \frac{\hbar^2\,\operatorname{Tr}\Sigma}{4m^2\,\det\Sigma}\,G(x,y)$,
    (2) $\det\Pi(x,y) = \left(\frac{\hbar^2}{4m^2}\right)^2\frac{G(x,y)^2}{\det\Sigma}$, and
    (3) for \texttt{s.ddfTensorSplat},
    $\Pi_{11}^{\mathrm{DDF}}(x,y) = \gamma_\varphi(v)^2\,\Pi_{22}^{\mathrm{DDF}}(x,y)$. -/)
  (proof := /-- Expand $\Pi_{11}+\Pi_{22}$ and $\Pi_{11}\Pi_{22}$ over $\sigma_1^2,\sigma_2^2>0$,
    and substitute $\sigma_1=\sigma_0\,\mathcal{V}(s)=\sigma_0\,\gamma_\varphi(v)^{-1}$. -/)]
theorem NormedTensorGaussianSplat2D.quantumPressureTensor_identities
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (splat : NormedTensorGaussianSplat2D)
    (centerX centerY weight sigma0 m_boson hbar orientationAngle x y : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (hm : 0 < m_boson) :
    let splat_ddf := s.ddfTensorSplat centerX centerY weight sigma0 hw h_sigma0 orientationAngle
    splat.quantumPressureTrace m_boson hbar x y =
      (splat.coreBohmPotential m_boson hbar / m_boson) * splat.eval x y ∧
    splat.quantumPressureTrace m_boson hbar x y =
      (hbar ^ 2 * splat.covTrace / (4 * m_boson ^ 2 * splat.covDet)) * splat.eval x y ∧
    splat.quantumPressureDet m_boson hbar x y =
      (hbar ^ 2 / (4 * m_boson ^ 2)) ^ 2 * (splat.eval x y ^ 2 / splat.covDet) ∧
    splat_ddf.quantumPressurePrincipal1 m_boson hbar x y =
      s.jammingFactor ^ 2 * splat_ddf.quantumPressurePrincipal2 m_boson hbar x y := by
  intro splat_ddf
  have hs1 : 0 < splat.sigma1 := splat.sigma1_pos
  have hs2 : 0 < splat.sigma2 := splat.sigma2_pos
  have hs1_ne : splat.sigma1 ^ 2 ≠ 0 := pow_ne_zero 2 (ne_of_gt hs1)
  have hs2_ne : splat.sigma2 ^ 2 ≠ 0 := pow_ne_zero 2 (ne_of_gt hs2)
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have h_tr_q :
      splat.quantumPressureTrace m_boson hbar x y =
        (splat.coreBohmPotential m_boson hbar / m_boson) * splat.eval x y := by
    unfold NormedTensorGaussianSplat2D.quantumPressureTrace
      NormedTensorGaussianSplat2D.quantumPressurePrincipal1
      NormedTensorGaussianSplat2D.quantumPressurePrincipal2
      NormedTensorGaussianSplat2D.coreBohmPotential
    field_simp [hs1_ne, hs2_ne, hm_ne]
  have h_tr_cov :
      splat.quantumPressureTrace m_boson hbar x y =
        (hbar ^ 2 * splat.covTrace / (4 * m_boson ^ 2 * splat.covDet)) * splat.eval x y := by
    unfold NormedTensorGaussianSplat2D.quantumPressureTrace
      NormedTensorGaussianSplat2D.quantumPressurePrincipal1
      NormedTensorGaussianSplat2D.quantumPressurePrincipal2
      NormedTensorGaussianSplat2D.covTrace NormedTensorGaussianSplat2D.covDet
    field_simp [hs1_ne, hs2_ne, hm_ne]
    ring
  have h_det :
      splat.quantumPressureDet m_boson hbar x y =
        (hbar ^ 2 / (4 * m_boson ^ 2)) ^ 2 * (splat.eval x y ^ 2 / splat.covDet) := by
    unfold NormedTensorGaussianSplat2D.quantumPressureDet
      NormedTensorGaussianSplat2D.quantumPressurePrincipal1
      NormedTensorGaussianSplat2D.quantumPressurePrincipal2
      NormedTensorGaussianSplat2D.covDet
    field_simp [hs1_ne, hs2_ne, hm_ne]
  have h_aniso :
      splat_ddf.quantumPressurePrincipal1 m_boson hbar x y =
        s.jammingFactor ^ 2 * splat_ddf.quantumPressurePrincipal2 m_boson hbar x y := by
    unfold NormedTensorGaussianSplat2D.quantumPressurePrincipal1
      NormedTensorGaussianSplat2D.quantumPressurePrincipal2
    have h_s1 : splat_ddf.sigma1 = sigma0 * s.jammingFactor⁻¹ := by
      dsimp [splat_ddf, MovingSheath.ddfTensorSplat]
      rw [(s.visibility_jamming_duality).1]
    have h_s2 : splat_ddf.sigma2 = sigma0 := rfl
    rw [h_s1, h_s2]
    have hs0_ne : sigma0 ≠ 0 := ne_of_gt h_sigma0
    have hjam_ne : s.jammingFactor ≠ 0 := ne_of_gt s.jammingFactor_pos
    field_simp [hs0_ne, hjam_ne, hm_ne]
  exact ⟨h_tr_q, h_tr_cov, h_det, h_aniso⟩

/-! ## Inelastic Scattering (Inverse Compton & Raman) and the Heat Problem (Fourier, Cattaneo–Vernotte, and Unified Grassmannian–DDF Thermal Transport)

Unifies relativistic Inverse Compton scattering, Stokes/anti-Stokes Raman scattering,
and the three tiers of thermal transport (parabolic Fourier diffusion, hyperbolic
Cattaneo–Vernotte telegrapher waves, and Grassmannian $Gr_{\mathbb{C}}(2,4)$–DDF
second-sound & normed Tensor Gaussian Splat thermal evolution):
1. **DDF Moving-Sheath Inverse Compton $Gr_{\mathbb{C}}(2,4)$ Plücker Identity (`MovingSheath.inverseCompton_gr24_identities`)**:
   For `M_C := s.gr24TwistorMatrix d λ L Δℓ φ x`, the ratio of the forward-to-backward
   complex Plücker channel densities equals the exact relativistic head-on Inverse
   Compton Thomson upshift factor:
   $$\frac{|w_A^{\mathbb{C}}(M_{\mathbb{C}})|^2}{|w_B^{\mathbb{C}}(M_{\mathbb{C}})|^2} = \frac{1 + \beta}{1 - \beta} = \gamma_\varphi(v)^2\,(1 + \beta)^2,$$
   and the angle-averaged Inverse Compton power boost satisfies
   $\frac{4}{3}(\gamma_\varphi(v)^2 - 1) = \frac{4}{3}\,\gamma_\varphi(v)^2\,\beta^2$.
2. **Parabolic Fourier Conduction & the Acausal Infinite-Speed Paradox (`FourierHeatModel`)**:
   Establishes $\alpha = k_{\mathrm{th}} / (\rho c_v) > 0$ and proves that for any speed
   ceiling $V \ge 0$ (including $c$), high-frequency plane-wave modes $\omega > V^2/(2\alpha)$
   have squared phase velocity $v_{\mathrm{phase}}^2(\omega) = 2\alpha\omega > V^2$.
3. **Hyperbolic Cattaneo–Vernotte Telegrapher Heat Conduction (`CattaneoVernotteHeatModel`)**:
   Introduces relaxation time $\tau_r > 0$, finite second-sound speed
   $c_{\mathrm{CV}} = \sqrt{\alpha / \tau_r} > 0$, wave-operator factorization
   $\frac{1}{c_{\mathrm{CV}}^2}\partial_t^2 T + \frac{1}{\alpha}\partial_t T - \partial_x^2 T$,
   and exact reduction to Fourier's law at $\partial_t q = 0$ (or $\tau_r \to 0$).
4. **Unified Grassmannian $Gr_{\mathbb{C}}(2,4)$–DDF Second-Sound & Tensor Splat Thermal Method (`MovingSheath.ddfThermalTransport_and_splat_identities`)**:
   - Subluminal causal second-sound speed $c_{\mathrm{th}}^{\mathrm{DDF}}(s) = c_{\mathrm{th},0}\,\mathcal{V}(s) = c_{\mathrm{th},0}/\gamma_\varphi(v) \le c_{\mathrm{th},0} \le c$,
   - Lorentz-jammed longitudinal diffusivity $\alpha_\parallel^{\mathrm{DDF}}(s) = \alpha_0\,\gamma_\varphi(v)^{-2}$ whose ratio to $\alpha_0 = c_{\mathrm{th},0}^2 \tau_r$ equals the normalized DDF tensor splat covariance determinant $\frac{\det\Sigma_{\mathrm{DDF}}}{\sigma_0^4}$,
   - Exact $L^1$-conserving anisotropic Tensor Gaussian Splat thermal evolution (`NormedTensorGaussianSplat2D.evolveThermal`) with linear covariance trace growth $\operatorname{Tr}\Sigma(t + \Delta t) = \operatorname{Tr}\Sigma(t) + 2(\alpha_1 + \alpha_2)\Delta t$.
-/

/-- **DDF Moving-Sheath Inverse Compton $Gr_{\mathbb{C}}(2,4)$ Plücker Channel Identities**:
For any `s : MovingSheath sub` and its complex twistor matrix
`M_C := s.gr24TwistorMatrix d λ L Δℓ φ x`:
1. The ratio of the forward-to-backward complex Plücker channel densities equals the
   relativistic head-on Inverse Compton Doppler upshift ratio:
   $\frac{|w_A^{\mathbb{C}}(M_{\mathbb{C}})|^2}{|w_B^{\mathbb{C}}(M_{\mathbb{C}})|^2} = \operatorname{inverseComptonDopplerRatio}(s.\mathrm{reducedVelocity}) = \frac{1+\beta}{1-\beta}$,
2. In terms of the DDF Lorentz jamming factor $\gamma_\varphi(v)$,
   $\operatorname{inverseComptonDopplerRatio}(s.\mathrm{reducedVelocity}) = \gamma_\varphi(v)^2\,(1 + \beta)^2$, and
3. The angle-averaged Inverse Compton power boost factor satisfies
   $\frac{4}{3}\bigl(\gamma_\varphi(v)^2 - 1\bigr) = \frac{4}{3}\,\gamma_\varphi(v)^2\,\beta^2$. -/
@[blueprint "thm:signals-ddf-sheath-inverse-compton-gr24"
  (title := "DDF MovingSheath Gr_C(2,4) Pluecker ratio equals relativistic Inverse Compton upshift")
  (statement := /-- For \texttt{s : MovingSheath sub} and $M_{\mathbb C} = s.\mathrm{gr24TwistorMatrix}\;d\;\lambda_{\mathrm{opt}}\;L\;\Delta\ell\;\varphi\;x$:
    (1) $\frac{|w_A^{\mathbb C}(M_{\mathbb C})|^2}{|w_B^{\mathbb C}(M_{\mathbb C})|^2} = \operatorname{inverseComptonDopplerRatio}(s.\mathrm{beta})$,
    (2) $\operatorname{inverseComptonDopplerRatio}(s.\mathrm{beta}) = s.\mathrm{jammingFactor}^2\,(1+s.\mathrm{beta})^2$, and
    (3) $\frac{4}{3}(s.\mathrm{jammingFactor}^2 - 1) = \frac{4}{3}\,s.\mathrm{jammingFactor}^2\,s.\mathrm{beta}^2$. -/)
  (proof := /-- Rewrite $|w_A^{\mathbb C}|^2 = 1+\beta$ and $|w_B^{\mathbb C}|^2 = 1-\beta$ via
    \texttt{gr24TwistorMatrix\_madelung\_sector\_identities}, and use $\gamma_\varphi(v)^2 = (1-\beta^2)^{-1}$. -/)]
theorem MovingSheath.inverseCompton_gr24_identities
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (d wavelength L : ℝ) (Δℓ : ℤ) (φ x : ℝ) :
    let M_C := s.gr24TwistorMatrix d wavelength L Δℓ φ x
    Complex.normSq (complexPluckerSinkAmplitudeA M_C) /
        Complex.normSq (complexPluckerSinkAmplitudeB M_C) =
      inverseComptonDopplerRatio s.beta ∧
    inverseComptonDopplerRatio s.beta =
      s.jammingFactor ^ 2 * (1 + s.beta) ^ 2 ∧
    (4 / 3 : ℝ) * (s.jammingFactor ^ 2 - 1) =
      (4 / 3 : ℝ) * s.jammingFactor ^ 2 * s.beta ^ 2 := by
  intro M_C
  have h_mad := s.gr24TwistorMatrix_madelung_sector_identities d wavelength L Δℓ φ x
  have h_ratio :
      Complex.normSq (complexPluckerSinkAmplitudeA M_C) /
          Complex.normSq (complexPluckerSinkAmplitudeB M_C) =
        inverseComptonDopplerRatio s.beta := by
    dsimp [M_C]
    rw [h_mad.1, h_mad.2.1]
    rfl
  have hc := sub.c_pos
  have h_beta_lt : s.beta < 1 := (div_lt_one hc).mpr s.subluminal
  have h_beta_sq_eq : s.beta ^ 2 = s.betaSq := (s.beta_bounds).2.2.2
  have h_pos := s.one_sub_betaSq_pos
  have h1m_ne : 1 - s.beta ≠ 0 := by linarith
  have h1m_sq_ne : 1 - s.beta ^ 2 ≠ 0 := by linarith
  have h_jam_sq : s.jammingFactor ^ 2 = (1 - s.beta ^ 2)⁻¹ := by
    unfold MovingSheath.jammingFactor
    rw [div_pow, one_pow, Real.sq_sqrt (le_of_lt h_pos), h_beta_sq_eq, one_div]
  have h_dop_jam :
      inverseComptonDopplerRatio s.beta =
        s.jammingFactor ^ 2 * (1 + s.beta) ^ 2 := by
    unfold inverseComptonDopplerRatio
    rw [h_jam_sq]
    field_simp [h1m_ne, h1m_sq_ne]
    ring
  have h_pow_boost :
      (4 / 3 : ℝ) * (s.jammingFactor ^ 2 - 1) =
        (4 / 3 : ℝ) * s.jammingFactor ^ 2 * s.beta ^ 2 := by
    rw [h_jam_sq]
    field_simp [h1m_sq_ne]
    ring
  exact ⟨h_ratio, h_dop_jam, h_pow_boost⟩

/-- **Classical Parabolic Fourier Heat Conduction Model**:
Models Fourier's constitutive law $q = -k_{\mathrm{th}} \partial_x T$ and parabolic
diffusivity $\alpha = k_{\mathrm{th}} / (\rho c_v) > 0$. -/
@[blueprint "def:signals-ddf-fourier-heat-model"
  (title := "Classical parabolic Fourier heat conduction model")
  (statement := /-- Records positive thermal conductivity $k_{\mathrm{th}}>0$ and positive
    volumetric heat capacity $\rho c_v>0$. -/)]
structure FourierHeatModel where
  thermalConductivity : ℝ
  thermalConductivity_pos : 0 < thermalConductivity
  volumetricHeatCapacity : ℝ
  volumetricHeatCapacity_pos : 0 < volumetricHeatCapacity

/-- Thermal diffusivity $\alpha = k_{\mathrm{th}} / (\rho c_v)$. -/
@[blueprint "def:signals-ddf-fourier-diffusivity"
  (title := "Thermal diffusivity α = k_th / (ρ c_v)")
  (statement := /-- Define $\alpha = k_{\mathrm{th}} / (\rho c_v)$. -/)]
noncomputable def FourierHeatModel.diffusivity (m : FourierHeatModel) : ℝ :=
  m.thermalConductivity / m.volumetricHeatCapacity

/-- Classical Fourier heat flux $q_{\mathrm{Fourier}} = -k_{\mathrm{th}}\,\nabla T$. -/
@[blueprint "def:signals-ddf-fourier-flux"
  (title := "Classical Fourier heat flux q = -k_th ∇T")
  (statement := /-- Define $q_{\mathrm{Fourier}}(\nabla T) = -k_{\mathrm{th}}\,\nabla T$. -/)]
def FourierHeatModel.fourierFlux (m : FourierHeatModel) (gradT : ℝ) : ℝ :=
  -m.thermalConductivity * gradT

/-- Squared phase velocity $v_{\mathrm{phase}}^2(\omega) = 2\alpha\omega$ of a
harmonic thermal wave at angular frequency $\omega$ in parabolic Fourier diffusion. -/
@[blueprint "def:signals-ddf-fourier-phase-speed-sq"
  (title := "Parabolic Fourier harmonic phase velocity squared v_phase²(ω) = 2 α ω")
  (statement := /-- Define $v_{\mathrm{phase}}^2(\omega) = 2\alpha\omega$. -/)]
noncomputable def FourierHeatModel.highFreqPhaseSpeedSq
    (m : FourierHeatModel) (ω : ℝ) : ℝ :=
  2 * m.diffusivity * ω

/-- **Fourier Positivity & the Acausal Infinite-Speed Paradox**:
For any `m : FourierHeatModel`:
1. The thermal diffusivity $\alpha$ is strictly positive ($0 < \alpha$), and
2. For any finite speed ceiling $V \ge 0$ (such as the speed of light $c$), the
   frequency $\omega_* = \frac{V^2}{2\alpha} + 1 > 0$ produces a Fourier phase speed
   strictly exceeding $V$ ($V^2 < v_{\mathrm{phase}}^2(\omega_*)$), formally proving
   the acausal high-frequency divergence of classical parabolic heat conduction. -/
@[blueprint "thm:signals-ddf-fourier-acausal-speed"
  (title := "Parabolic Fourier diffusivity positivity and acausal high-frequency phase speed theorem")
  (statement := /-- For any \texttt{m : FourierHeatModel} and speed ceiling $V\ge 0$:
    (1) $0 < m.\mathrm{diffusivity}$, and
    (2) at $\omega_* = V^2/(2 m.\mathrm{diffusivity}) + 1$, $0 < \omega_*$ and
    $V^2 < m.\mathrm{highFreqPhaseSpeedSq}(\omega_*)$. -/)
  (proof := /-- Positivity follows from $k_{\mathrm{th}}>0$ and $\rho c_v>0$; substituting $\omega_*$
    gives $v_{\mathrm{phase}}^2(\omega_*) = V^2 + 2\alpha > V^2$. -/)]
theorem FourierHeatModel.diffusivity_pos_and_acausal_speed
    (m : FourierHeatModel) (V : ℝ) :
    let ω_star := V ^ 2 / (2 * m.diffusivity) + 1
    0 < m.diffusivity ∧
      0 < ω_star ∧
      V ^ 2 < m.highFreqPhaseSpeedSq ω_star := by
  intro ω_star
  have h_alpha : 0 < m.diffusivity :=
    div_pos m.thermalConductivity_pos m.volumetricHeatCapacity_pos
  have h_alpha_ne : m.diffusivity ≠ 0 := ne_of_gt h_alpha
  have h_omega_pos : 0 < ω_star := by
    dsimp [ω_star]
    positivity
  have h_exceed : V ^ 2 < m.highFreqPhaseSpeedSq ω_star := by
    dsimp [ω_star, FourierHeatModel.highFreqPhaseSpeedSq]
    have h_expand : 2 * m.diffusivity * (V ^ 2 / (2 * m.diffusivity) + 1) =
        V ^ 2 + 2 * m.diffusivity := by
      field_simp [h_alpha_ne]
    linarith
  exact ⟨h_alpha, h_omega_pos, h_exceed⟩

/-- **Hyperbolic Cattaneo–Vernotte Heat Conduction Model**:
Extends `FourierHeatModel` with a positive thermal relaxation time $\tau_r > 0$,
resolving the Fourier paradox via the hyperbolic telegrapher's equation
$\tau_r \partial_t^2 T + \partial_t T = \alpha \partial_x^2 T$ with finite second-sound
speed $c_{\mathrm{CV}} = \sqrt{\alpha / \tau_r}$. -/
@[blueprint "def:signals-ddf-cattaneo-vernotte-model"
  (title := "Hyperbolic Cattaneo-Vernotte heat conduction model")
  (statement := /-- Extends \texttt{FourierHeatModel} with positive thermal relaxation time $\tau_r>0$. -/)]
structure CattaneoVernotteHeatModel extends FourierHeatModel where
  relaxationTime : ℝ
  relaxationTime_pos : 0 < relaxationTime

/-- Squared Cattaneo–Vernotte thermal wave ("second sound") propagation speed
$c_{\mathrm{CV}}^2 = \alpha / \tau_r$. -/
@[blueprint "def:signals-ddf-cattaneo-second-sound-sq"
  (title := "Cattaneo-Vernotte second-sound speed squared c_CV² = α / τ_r")
  (statement := /-- Define $c_{\mathrm{CV}}^2 = \alpha / \tau_r$. -/)]
noncomputable def CattaneoVernotteHeatModel.secondSoundSpeedSq
    (m : CattaneoVernotteHeatModel) : ℝ :=
  m.toFourierHeatModel.diffusivity / m.relaxationTime

/-- Cattaneo–Vernotte thermal wave ("second sound") propagation speed
$c_{\mathrm{CV}} = \sqrt{\alpha / \tau_r}$. -/
@[blueprint "def:signals-ddf-cattaneo-second-sound"
  (title := "Cattaneo-Vernotte second-sound speed c_CV = √(α / τ_r)")
  (statement := /-- Define $c_{\mathrm{CV}} = \sqrt{c_{\mathrm{CV}}^2}$. -/)]
noncomputable def CattaneoVernotteHeatModel.secondSoundSpeed
    (m : CattaneoVernotteHeatModel) : ℝ :=
  Real.sqrt m.secondSoundSpeedSq

/-- Cattaneo–Vernotte constitutive heat-flux residual
$\tau_r \partial_t q + q - q_{\mathrm{Fourier}}(\nabla T) = \tau_r \partial_t q + q + k_{\mathrm{th}} \nabla T$. -/
@[blueprint "def:signals-ddf-cattaneo-flux-residual"
  (title := "Cattaneo-Vernotte constitutive heat-flux residual")
  (statement := /-- Define $\tau_r\,\partial_t q + q - q_{\mathrm{Fourier}}(\nabla T)$. -/)]
def CattaneoVernotteHeatModel.cattaneoFluxResidual
    (m : CattaneoVernotteHeatModel) (q dq_dt gradT : ℝ) : ℝ :=
  m.relaxationTime * dq_dt + q - m.toFourierHeatModel.fourierFlux gradT

/-- Hyperbolic telegrapher temperature PDE residual
$\tau_r \partial_t^2 T + \partial_t T - \alpha \partial_x^2 T$. -/
@[blueprint "def:signals-ddf-cattaneo-telegrapher-residual"
  (title := "Cattaneo-Vernotte hyperbolic telegrapher PDE residual")
  (statement := /-- Define $\tau_r\,\partial_t^2 T + \partial_t T - \alpha\,\partial_x^2 T$. -/)]
noncomputable def CattaneoVernotteHeatModel.telegrapherResidual
    (m : CattaneoVernotteHeatModel) (d2T_dt2 dT_dt d2T_dx2 : ℝ) : ℝ :=
  m.relaxationTime * d2T_dt2 + dT_dt - m.toFourierHeatModel.diffusivity * d2T_dx2

/-- **Cattaneo–Vernotte Second-Sound Wave Factorization & Steady Fourier Reduction**:
For any `m : CattaneoVernotteHeatModel`:
1. $0 < c_{\mathrm{CV}}^2$ and $0 < c_{\mathrm{CV}}$,
2. $\alpha = c_{\mathrm{CV}}^2\,\tau_r$ and $c_{\mathrm{CV}}^2 = (c_{\mathrm{CV}})^2$,
3. Dividing the telegrapher residual by $\alpha$ exhibits the damped hyperbolic wave operator
   $\frac{1}{c_{\mathrm{CV}}^2}\partial_t^2 T + \frac{1}{\alpha}\partial_t T - \partial_x^2 T$, and
4. When $\partial_t q = 0$ (steady state or zero-relaxation limit), the Cattaneo–Vernotte
   flux residual reduces identically to the classical Fourier residual $q - q_{\mathrm{Fourier}}(\nabla T)$. -/
@[blueprint "thm:signals-ddf-cattaneo-vernotte-identities"
  (title := "Cattaneo-Vernotte second-sound factorization, telegrapher operator, and Fourier reduction")
  (statement := /-- For any \texttt{m : CattaneoVernotteHeatModel}:
    (1) $0 < m.\mathrm{secondSoundSpeedSq}$ and $0 < m.\mathrm{secondSoundSpeed}$,
    (2) $m.\mathrm{diffusivity} = m.\mathrm{secondSoundSpeedSq}\cdot m.\mathrm{relaxationTime}$,
    (3) $m.\mathrm{telegrapherResidual}(T_{tt},T_t,T_{xx})/m.\mathrm{diffusivity} =
    T_{tt}/m.\mathrm{secondSoundSpeedSq} + T_t/m.\mathrm{diffusivity} - T_{xx}$, and
    (4) $m.\mathrm{cattaneoFluxResidual}(q,0,\nabla T) = q - m.\mathrm{fourierFlux}(\nabla T)$. -/)
  (proof := /-- Unfold \texttt{secondSoundSpeedSq}, \texttt{telegrapherResidual}, and
    \texttt{cattaneoFluxResidual}, and simplify over $\alpha>0$ and $\tau_r>0$. -/)]
theorem CattaneoVernotteHeatModel.identities
    (m : CattaneoVernotteHeatModel) (q gradT d2T_dt2 dT_dt d2T_dx2 : ℝ) :
    0 < m.secondSoundSpeedSq ∧
      0 < m.secondSoundSpeed ∧
      m.toFourierHeatModel.diffusivity = m.secondSoundSpeedSq * m.relaxationTime ∧
      m.telegrapherResidual d2T_dt2 dT_dt d2T_dx2 / m.toFourierHeatModel.diffusivity =
        d2T_dt2 / m.secondSoundSpeedSq + dT_dt / m.toFourierHeatModel.diffusivity - d2T_dx2 ∧
      m.cattaneoFluxResidual q 0 gradT = q - m.toFourierHeatModel.fourierFlux gradT := by
  have h_alpha : 0 < m.toFourierHeatModel.diffusivity :=
    div_pos m.thermalConductivity_pos m.volumetricHeatCapacity_pos
  have h_tau : 0 < m.relaxationTime := m.relaxationTime_pos
  have h_alpha_ne : m.toFourierHeatModel.diffusivity ≠ 0 := ne_of_gt h_alpha
  have h_tau_ne : m.relaxationTime ≠ 0 := ne_of_gt h_tau
  have h_cs_sq_pos : 0 < m.secondSoundSpeedSq := div_pos h_alpha h_tau
  have h_cs_pos : 0 < m.secondSoundSpeed := Real.sqrt_pos.mpr h_cs_sq_pos
  have h_fact : m.toFourierHeatModel.diffusivity = m.secondSoundSpeedSq * m.relaxationTime := by
    unfold CattaneoVernotteHeatModel.secondSoundSpeedSq
    exact (div_mul_cancel₀ _ h_tau_ne).symm
  have h_wave :
      m.telegrapherResidual d2T_dt2 dT_dt d2T_dx2 / m.toFourierHeatModel.diffusivity =
        d2T_dt2 / m.secondSoundSpeedSq + dT_dt / m.toFourierHeatModel.diffusivity - d2T_dx2 := by
    unfold CattaneoVernotteHeatModel.telegrapherResidual
      CattaneoVernotteHeatModel.secondSoundSpeedSq
    field_simp [h_alpha_ne, h_tau_ne]
  have h_red :
      m.cattaneoFluxResidual q 0 gradT = q - m.toFourierHeatModel.fourierFlux gradT := by
    unfold CattaneoVernotteHeatModel.cattaneoFluxResidual
    ring
  exact ⟨h_cs_sq_pos, h_cs_pos, h_fact, h_wave, h_red⟩

/-- **Unified Grassmannian–DDF Second-Sound Speed on a Moving Sheath**:
In a DDF moving sheath `s : MovingSheath sub`, a rest-frame thermal wave speed
$c_{\mathrm{th},0}$ contracts along the sheath axis by the coherence visibility
$\mathcal{V}(s) = \gamma_\varphi(v)^{-1} = \sqrt{1 - v^2/c^2}$:
$c_{\mathrm{th}}^{\mathrm{DDF}}(s) = c_{\mathrm{th},0}\,\mathcal{V}(s)$. -/
@[blueprint "def:signals-ddf-sheath-second-sound-speed"
  (title := "DDF MovingSheath longitudinal second-sound speed c_th^DDF(s) = c_th0 * V(s)")
  (statement := /-- For \texttt{s : MovingSheath sub} and rest-frame thermal wave speed
    $c_{\mathrm{th},0}$, define $c_{\mathrm{th}}^{\mathrm{DDF}}(s) = c_{\mathrm{th},0}\,s.\mathrm{coherenceVisibility}$. -/)]
noncomputable def MovingSheath.ddfSecondSoundSpeed
    {sub : DDFSubstrate} (s : MovingSheath sub) (c_th0 : ℝ) : ℝ :=
  c_th0 * s.coherenceVisibility

/-- **Unified Grassmannian–DDF Longitudinal Thermal Diffusivity**:
$\alpha_\parallel^{\mathrm{DDF}}(s) = \bigl(c_{\mathrm{th}}^{\mathrm{DDF}}(s)\bigr)^2\,\tau_r = (c_{\mathrm{th},0}^2 \tau_r)\,\gamma_\varphi(v)^{-2}$. -/
@[blueprint "def:signals-ddf-sheath-longitudinal-diffusivity"
  (title := "DDF MovingSheath longitudinal thermal diffusivity α_∥^DDF(s)")
  (statement := /-- Define $\alpha_\parallel^{\mathrm{DDF}}(s) = (s.\mathrm{ddfSecondSoundSpeed}\;c_{\mathrm{th},0})^2\,\tau_r$. -/)]
noncomputable def MovingSheath.ddfLongitudinalDiffusivity
    {sub : DDFSubstrate} (s : MovingSheath sub) (c_th0 tau_r : ℝ) : ℝ :=
  (s.ddfSecondSoundSpeed c_th0) ^ 2 * tau_r

/-- **Splat-Free Continuum DDF Hyperbolic Telegrapher PDE Residual**:
$\mathcal{R}_{\mathrm{tele}}^{\mathrm{DDF}}(s; T_{tt}, T_t, T_{xx}) = \tau_r\,\partial_t^2 T + \partial_t T - \alpha_\parallel^{\mathrm{DDF}}(s)\,\partial_x^2 T$. -/
@[blueprint "def:signals-ddf-sheath-telegrapher-residual"
  (title := "Splat-free continuum DDF hyperbolic telegrapher PDE residual")
  (statement := /-- For \texttt{s : MovingSheath sub}, define
    $\mathcal{R}_{\mathrm{tele}}^{\mathrm{DDF}} = \tau_r\,T_{tt} + T_t - s.\mathrm{ddfLongitudinalDiffusivity}(c_{\mathrm{th},0},\tau_r)\,T_{xx}$. -/)]
noncomputable def MovingSheath.ddfTelegrapherResidual
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (c_th0 tau_r d2T_dt2 dT_dt d2T_dx2 : ℝ) : ℝ :=
  tau_r * d2T_dt2 + dT_dt - s.ddfLongitudinalDiffusivity c_th0 tau_r * d2T_dx2

/-- **Maximum Causal Ballistic Heat Flux in a DDF Moving Sheath (Splat-Free)**:
$q_{\max}^{\mathrm{DDF}}(s) = \rho c_v\,c_{\mathrm{th}}^{\mathrm{DDF}}(s)\,T_0$. -/
@[blueprint "def:signals-ddf-sheath-max-causal-heat-flux"
  (title := "Maximum causal ballistic heat flux q_max^DDF(s) = ρ c_v c_th^DDF(s) T_0")
  (statement := /-- Define $q_{\max}^{\mathrm{DDF}}(s) = C_v\,(s.\mathrm{ddfSecondSoundSpeed}\;c_{\mathrm{th},0})\,T_0$. -/)]
noncomputable def MovingSheath.ddfMaxCausalHeatFlux
    {sub : DDFSubstrate} (s : MovingSheath sub) (volHeatCap c_th0 T0 : ℝ) : ℝ :=
  volHeatCap * s.ddfSecondSoundSpeed c_th0 * T0

/-- **Splat-Free Complex $Gr_{\mathbb{C}}(2,4)$ Thermal Characteristic (Riemann-Invariant) Matrix**:
Given a dimensionless reduced heat flux $j_q = q / q_{\max}^{\mathrm{DDF}}(s) \in [-1, 1]$ and
characteristic phase $\theta \in \mathbb{R}$, embeds the right-moving ($1 + j_q$) and
left-moving ($1 - j_q$) hyperbolic second-sound waves directly into a $2 \times 4$
complex Grassmannian matrix $M_{\mathbb{C}}^{\mathrm{th}}(j_q, \theta) \in \mathbb{C}^{2 \times 4}$
without any Gaussian splat discretization. -/
@[blueprint "def:signals-ddf-thermal-gr24-matrix"
  (title := "Splat-free complex Gr_C(2,4) hyperbolic thermal characteristic matrix")
  (statement := /-- For reduced heat flux $j_q\in[-1,1]$ and phase $\theta\in\mathbb R$, define
    $M_{\mathbb C}^{\mathrm{th}}(j_q,\theta) = \operatorname{complexGr24ChannelMatrix}\bigl(\sqrt{1+j_q}\,e^{i\theta},\sqrt{1-j_q}\,e^{-i\theta}\bigr)$. -/)]
noncomputable def ddfThermalGr24Matrix (j_q θ : ℝ) : Matrix (Fin 2) (Fin 4) ℂ :=
  let a := Real.sqrt (1 + j_q)
  let b := Real.sqrt (1 - j_q)
  let z_plus : ℂ := ↑(a * Real.cos θ) + Complex.I * ↑(a * Real.sin θ)
  let z_minus : ℂ := ↑(b * Real.cos θ) - Complex.I * ↑(b * Real.sin θ)
  complexGr24ChannelMatrix z_plus z_minus

/-- **Unified Splat-Free Grassmannian $Gr_{\mathbb{C}}(2,4)$–DDF Continuum Thermal Transport Theorem**:
Establishes the complete continuum Grassmannian–DDF thermal transport laws **without**
normed Tensor Gaussian Splatters:
1. **Strict Subluminal Second-Sound Causality**:
   $0 < c_{\mathrm{th}}^{\mathrm{DDF}}(s) \le c_{\mathrm{th},0} \le c$,
2. **Pure $Gr_{\mathbb{C}}(2,4)$ Plücker Product Bridge for Jammed Diffusivity**:
   For `M_sheath := s.gr24TwistorMatrix d wavelength L Δℓ φ x`, the ratio of the
   Lorentz-jammed longitudinal diffusivity $\alpha_\parallel^{\mathrm{DDF}}(s)$ to the
   rest-frame diffusivity $\alpha_0 = c_{\mathrm{th},0}^2 \tau_r$ equals the product of the
   two uncrossed complex Plücker channel densities:
   $$\frac{\alpha_\parallel^{\mathrm{DDF}}(s)}{c_{\mathrm{th},0}^2 \tau_r} = \bigl|w_A^{\mathbb{C}}(M_{\mathrm{sheath}})\bigr|^2\,\bigl|w_B^{\mathbb{C}}(M_{\mathrm{sheath}})\bigr|^2 = \bigl(\gamma_\varphi(v)^2\bigr)^{-1},$$
3. **Continuum DDF Telegrapher Wave-Operator Factorization**:
   $$\frac{\mathcal{R}_{\mathrm{tele}}^{\mathrm{DDF}}(s; T_{tt}, T_t, T_{xx})}{\alpha_\parallel^{\mathrm{DDF}}(s)} = \frac{\gamma_\varphi(v)^2}{c_{\mathrm{th},0}^2}\,T_{tt} + \frac{\gamma_\varphi(v)^2}{c_{\mathrm{th},0}^2 \tau_r}\,T_t - T_{xx},$$
4. **Splat-Free $Gr_{\mathbb{C}}(2,4)$ Riemann-Invariant Characteristic Split & Relativistic Cattaneo Flux Limiter**:
   For any reduced heat flux $j_q \in (-1, 1)$ and `M_th := ddfThermalGr24Matrix j_q θ`,
   $$|w_A^{\mathbb{C}}(M_{\mathrm{th}})|^2 = 1 + j_q, \qquad |w_B^{\mathbb{C}}(M_{\mathrm{th}})|^2 = 1 - j_q,$$
   $$\frac{|w_A^{\mathbb{C}}(M_{\mathrm{th}})|^2 - |w_B^{\mathbb{C}}(M_{\mathrm{th}})|^2}{2} = j_q, \qquad 0 < |w_A^{\mathbb{C}}(M_{\mathrm{th}})|^2\,|w_B^{\mathbb{C}}(M_{\mathrm{th}})|^2 = 1 - j_q^2.$$ -/
@[blueprint "thm:signals-ddf-thermal-transport-continuum"
  (title := "Splat-free unified Grassmannian Gr_C(2,4)-DDF continuum thermal transport and Pluecker flux-limiter theorem")
  (statement := /-- For \texttt{s : MovingSheath sub} with $0 < c_{\mathrm{th},0}\le sub.c$, $\tau_r>0$,
    and reduced heat flux $j_q\in(-1,1)$:
    (1) $0 < s.\mathrm{ddfSecondSoundSpeed}\;c_{\mathrm{th},0} \le sub.c$,
    (2) $\frac{s.\mathrm{ddfLongitudinalDiffusivity}\;c_{\mathrm{th},0}\;\tau_r}{c_{\mathrm{th},0}^2\tau_r} =
    |w_A^{\mathbb C}(M_{\mathrm{sheath}})|^2\,|w_B^{\mathbb C}(M_{\mathrm{sheath}})|^2 = (s.\mathrm{jammingFactor}^2)^{-1}$,
    (3) $\frac{s.\mathrm{ddfTelegrapherResidual}\;c_{\mathrm{th},0}\;\tau_r\;T_{tt}\;T_t\;T_{xx}}{s.\mathrm{ddfLongitudinalDiffusivity}\;c_{\mathrm{th},0}\;\tau_r}
    = \frac{s.\mathrm{jammingFactor}^2}{c_{\mathrm{th},0}^2}\,T_{tt} + \frac{s.\mathrm{jammingFactor}^2}{c_{\mathrm{th},0}^2\tau_r}\,T_t - T_{xx}$, and
    (4) for $M_{\mathrm{th}} = \operatorname{ddfThermalGr24Matrix}\;j_q\;\theta$,
    $\frac{|w_A^{\mathbb C}(M_{\mathrm{th}})|^2 - |w_B^{\mathbb C}(M_{\mathrm{th}})|^2}{2} = j_q$ and
    $0 < |w_A^{\mathbb C}(M_{\mathrm{th}})|^2\,|w_B^{\mathbb C}(M_{\mathrm{th}})|^2 = 1 - j_q^2$. -/)
  (proof := /-- Combine \texttt{visibility\_jamming\_duality}, \texttt{gr24TwistorMatrix\_madelung\_sector\_identities},
    field simplification of \texttt{ddfTelegrapherResidual}, and \texttt{complexGr24ChannelMatrix\_minors}. -/)]
theorem MovingSheath.ddfThermalTransport_continuum_identities
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (c_th0 tau_r d wavelength L φ x d2T_dt2 dT_dt d2T_dx2 j_q θ : ℝ)
    (Δℓ : ℤ)
    (hc_pos : 0 < c_th0) (hc_le : c_th0 ≤ sub.c)
    (htau_pos : 0 < tau_r)
    (hjq_gt : -1 < j_q) (hjq_lt : j_q < 1) :
    let M_sheath := s.gr24TwistorMatrix d wavelength L Δℓ φ x
    let M_th := ddfThermalGr24Matrix j_q θ
    0 < s.ddfSecondSoundSpeed c_th0 ∧
      s.ddfSecondSoundSpeed c_th0 ≤ sub.c ∧
      s.ddfLongitudinalDiffusivity c_th0 tau_r / (c_th0 ^ 2 * tau_r) =
        Complex.normSq (complexPluckerSinkAmplitudeA M_sheath) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_sheath) ∧
      s.ddfLongitudinalDiffusivity c_th0 tau_r / (c_th0 ^ 2 * tau_r) =
        (s.jammingFactor ^ 2)⁻¹ ∧
      s.ddfTelegrapherResidual c_th0 tau_r d2T_dt2 dT_dt d2T_dx2 /
          s.ddfLongitudinalDiffusivity c_th0 tau_r =
        (s.jammingFactor ^ 2 / c_th0 ^ 2) * d2T_dt2 +
          (s.jammingFactor ^ 2 / (c_th0 ^ 2 * tau_r)) * dT_dt - d2T_dx2 ∧
      (Complex.normSq (complexPluckerSinkAmplitudeA M_th) -
          Complex.normSq (complexPluckerSinkAmplitudeB M_th)) / 2 = j_q ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_th) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_th) = 1 - j_q ^ 2 ∧
      0 < Complex.normSq (complexPluckerSinkAmplitudeA M_th) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_th) := by
  intro M_sheath M_th
  have h_vis_pos : 0 < s.coherenceVisibility :=
    Real.sqrt_pos.mpr s.one_sub_betaSq_pos
  have h_beta_sq_nonneg : 0 ≤ s.betaSq := by
    unfold MovingSheath.betaSq
    positivity
  have h_vis_le_one : s.coherenceVisibility ≤ 1 := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sqrt_le_one.mpr (by linarith)
  have h_cs_pos : 0 < s.ddfSecondSoundSpeed c_th0 :=
    mul_pos hc_pos h_vis_pos
  have h_cs_le_c0 : s.ddfSecondSoundSpeed c_th0 ≤ c_th0 := by
    unfold MovingSheath.ddfSecondSoundSpeed
    exact mul_le_of_le_one_right (le_of_lt hc_pos) h_vis_le_one
  have h_cs_le_c : s.ddfSecondSoundSpeed c_th0 ≤ sub.c :=
    le_trans h_cs_le_c0 hc_le
  have h_diff_jam :
      s.ddfLongitudinalDiffusivity c_th0 tau_r =
        (c_th0 ^ 2 * tau_r) * (s.jammingFactor ^ 2)⁻¹ := by
    unfold MovingSheath.ddfLongitudinalDiffusivity MovingSheath.ddfSecondSoundSpeed
    rw [(s.visibility_jamming_duality).1]
    ring
  have hc0_ne : c_th0 ≠ 0 := ne_of_gt hc_pos
  have htau_ne : tau_r ≠ 0 := ne_of_gt htau_pos
  have hjam_ne : s.jammingFactor ≠ 0 := ne_of_gt s.jammingFactor_pos
  have h_ratio_jam :
      s.ddfLongitudinalDiffusivity c_th0 tau_r / (c_th0 ^ 2 * tau_r) =
        (s.jammingFactor ^ 2)⁻¹ := by
    have hc0_tau_ne : c_th0 ^ 2 * tau_r ≠ 0 := by positivity
    rw [h_diff_jam, mul_div_cancel_left₀ _ hc0_tau_ne]
  have h_mad := s.gr24TwistorMatrix_madelung_sector_identities d wavelength L Δℓ φ x
  have h_sheath_prod :
      Complex.normSq (complexPluckerSinkAmplitudeA M_sheath) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_sheath) =
        (s.jammingFactor ^ 2)⁻¹ :=
    h_mad.2.2.2.2.1.trans h_mad.2.2.2.2.2
  have h_ratio_plucker :
      s.ddfLongitudinalDiffusivity c_th0 tau_r / (c_th0 ^ 2 * tau_r) =
        Complex.normSq (complexPluckerSinkAmplitudeA M_sheath) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_sheath) :=
    h_ratio_jam.trans h_sheath_prod.symm
  have h_tele :
      s.ddfTelegrapherResidual c_th0 tau_r d2T_dt2 dT_dt d2T_dx2 /
          s.ddfLongitudinalDiffusivity c_th0 tau_r =
        (s.jammingFactor ^ 2 / c_th0 ^ 2) * d2T_dt2 +
          (s.jammingFactor ^ 2 / (c_th0 ^ 2 * tau_r)) * dT_dt - d2T_dx2 := by
    unfold MovingSheath.ddfTelegrapherResidual
    rw [h_diff_jam]
    field_simp [hc0_ne, htau_ne, hjam_ne]
  have h1p : 0 ≤ 1 + j_q := by linarith
  have h1m : 0 ≤ 1 - j_q := by linarith
  have h_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + j_q) * Real.cos θ) + Complex.I * ↑(Real.sqrt (1 + j_q) * Real.sin θ))
    (↑(Real.sqrt (1 - j_q) * Real.cos θ) - Complex.I * ↑(Real.sqrt (1 - j_q) * Real.sin θ))
  have h_wA :
      Complex.normSq (complexPluckerSinkAmplitudeA M_th) = 1 + j_q := by
    dsimp [M_th, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + j_q)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 + j_q := by rw [Real.sq_sqrt h1p, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB :
      Complex.normSq (complexPluckerSinkAmplitudeB M_th) = 1 - j_q := by
    dsimp [M_th, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - j_q)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 - j_q := by rw [Real.sq_sqrt h1m, Real.cos_sq_add_sin_sq, mul_one]
  have h_jq_rec :
      (Complex.normSq (complexPluckerSinkAmplitudeA M_th) -
          Complex.normSq (complexPluckerSinkAmplitudeB M_th)) / 2 = j_q := by
    rw [h_wA, h_wB]
    ring
  have h_th_prod :
      Complex.normSq (complexPluckerSinkAmplitudeA M_th) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_th) = 1 - j_q ^ 2 := by
    rw [h_wA, h_wB]
    ring
  have h_th_pos :
      0 < Complex.normSq (complexPluckerSinkAmplitudeA M_th) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_th) := by
    rw [h_th_prod]
    nlinarith
  exact ⟨h_cs_pos, h_cs_le_c, h_ratio_plucker, h_ratio_jam, h_tele,
    h_jq_rec, h_th_prod, h_th_pos⟩

/-- **Exact $L^1$-Conserving Anisotropic Thermal Evolution of a Normed 2D Tensor Gaussian Splat**:
Under anisotropic thermal diffusivities $(\alpha_1, \alpha_2) \ge 0$ over elapsed time
$\Delta t \ge 0$, the principal variances evolve by the exact Green's-function convolution
law $\sigma_1(t + \Delta t) = \sqrt{\sigma_1^2 + 2\alpha_1 \Delta t}$ and
$\sigma_2(t + \Delta t) = \sqrt{\sigma_2^2 + 2\alpha_2 \Delta t}$, preserving total
thermal weight $w$ identically. -/
@[blueprint "def:signals-ddf-splat2d-evolve-thermal"
  (title := "Anisotropic thermal diffusion evolution of a NormedTensorGaussianSplat2D")
  (statement := /-- Evolve \texttt{splat : NormedTensorGaussianSplat2D} over $\Delta t\ge 0$
    with principal diffusivities $\alpha_1,\alpha_2\ge 0$ via
    $\sigma_i \mapsto \sqrt{\sigma_i^2 + 2\alpha_i\Delta t}$. -/)]
noncomputable def NormedTensorGaussianSplat2D.evolveThermal
    (splat : NormedTensorGaussianSplat2D) (alpha1 alpha2 dt : ℝ)
    (h_a1 : 0 ≤ alpha1) (h_a2 : 0 ≤ alpha2) (h_dt : 0 ≤ dt) :
    NormedTensorGaussianSplat2D :=
  { centerX := splat.centerX
    centerY := splat.centerY
    weight := splat.weight
    weight_nonneg := splat.weight_nonneg
    sigma1 := Real.sqrt (splat.sigma1 ^ 2 + 2 * alpha1 * dt)
    sigma1_pos := by
      apply Real.sqrt_pos.mpr
      have hs1 : 0 < splat.sigma1 ^ 2 := sq_pos_of_pos splat.sigma1_pos
      have h_add : 0 ≤ 2 * alpha1 * dt := by positivity
      linarith
    sigma2 := Real.sqrt (splat.sigma2 ^ 2 + 2 * alpha2 * dt)
    sigma2_pos := by
      apply Real.sqrt_pos.mpr
      have hs2 : 0 < splat.sigma2 ^ 2 := sq_pos_of_pos splat.sigma2_pos
      have h_add : 0 ≤ 2 * alpha2 * dt := by positivity
      linarith
    orientationAngle := splat.orientationAngle }

/-- **Unified Grassmannian $Gr_{\mathbb{C}}(2,4)$–DDF Thermal Transport & Tensor Splat Evolution Theorem**:
For any `s : MovingSheath sub`, rest-frame second-sound speed $0 < c_{\mathrm{th},0} \le c$,
relaxation time $\tau_r > 0$, and `splat : NormedTensorGaussianSplat2D`:
1. **Strict Subluminal Causality**: $0 < c_{\mathrm{th}}^{\mathrm{DDF}}(s) \le c_{\mathrm{th},0} \le c$,
2. **Lorentz-Jammed Longitudinal Diffusivity**:
   $\alpha_\parallel^{\mathrm{DDF}}(s) = (c_{\mathrm{th},0}^2 \tau_r)\,\bigl(\gamma_\varphi(v)^2\bigr)^{-1}$,
3. **Exact Tensor Splat Covariance Determinant Bridge**:
   For `splat_ddf := s.ddfTensorSplat ...`,
   $\frac{\alpha_\parallel^{\mathrm{DDF}}(s)}{c_{\mathrm{th},0}^2 \tau_r} = \frac{\det\Sigma_{\mathrm{DDF}}}{\sigma_0^4} = \bigl(\gamma_\varphi(v)^2\bigr)^{-1}$, and
4. **Exact $L^1$ Thermal Energy Conservation & Linear Covariance Trace Growth**:
   `(splat.evolveThermal alpha1 alpha2 dt ...).weight = splat.weight` and
   `(splat.evolveThermal alpha1 alpha2 dt ...).covTrace = splat.covTrace + 2 * (alpha1 + alpha2) * dt`. -/
@[blueprint "thm:signals-ddf-thermal-transport-and-splat"
  (title := "Unified Grassmannian-DDF subluminal second sound, jammed diffusivity, and thermal splat evolution theorem")
  (statement := /-- For \texttt{s : MovingSheath sub} with $0 < c_{\mathrm{th},0}\le c$ and $\tau_r>0$:
    (1) $0 < s.\mathrm{ddfSecondSoundSpeed}\;c_{\mathrm{th},0} \le sub.c$,
    (2) $s.\mathrm{ddfLongitudinalDiffusivity}\;c_{\mathrm{th},0}\;\tau_r = (c_{\mathrm{th},0}^2\tau_r)\,(s.\mathrm{jammingFactor}^2)^{-1}$,
    (3) $\frac{s.\mathrm{ddfLongitudinalDiffusivity}\;c_{\mathrm{th},0}\;\tau_r}{c_{\mathrm{th},0}^2\tau_r} = \frac{\det\Sigma_{\mathrm{DDF}}}{\sigma_0^4}$, and
    (4) \texttt{splat.evolveThermal} preserves \texttt{weight} and satisfies
    $\operatorname{Tr}\Sigma(t+\Delta t) = \operatorname{Tr}\Sigma(t) + 2(\alpha_1+\alpha_2)\Delta t$. -/)
  (proof := /-- Combine $0 < \mathcal{V}(s) \le 1$, $\mathcal{V}(s) = \gamma_\varphi(v)^{-1}$,
    \texttt{ddfTensorSplat\_identities}, and $\sqrt{\sigma_i^2 + 2\alpha_i\Delta t}^2 = \sigma_i^2 + 2\alpha_i\Delta t$. -/)]
theorem MovingSheath.ddfThermalTransport_and_splat_identities
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (splat : NormedTensorGaussianSplat2D)
    (centerX centerY weight sigma0 c_th0 tau_r alpha1 alpha2 dt orientationAngle : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0)
    (hc_pos : 0 < c_th0) (hc_le : c_th0 ≤ sub.c)
    (htau_pos : 0 < tau_r)
    (h_a1 : 0 ≤ alpha1) (h_a2 : 0 ≤ alpha2) (h_dt : 0 ≤ dt) :
    let splat_ddf := s.ddfTensorSplat centerX centerY weight sigma0 hw h_sigma0 orientationAngle
    let splat_evol := splat.evolveThermal alpha1 alpha2 dt h_a1 h_a2 h_dt
    0 < s.ddfSecondSoundSpeed c_th0 ∧
      s.ddfSecondSoundSpeed c_th0 ≤ sub.c ∧
      s.ddfLongitudinalDiffusivity c_th0 tau_r =
        (c_th0 ^ 2 * tau_r) * (s.jammingFactor ^ 2)⁻¹ ∧
      s.ddfLongitudinalDiffusivity c_th0 tau_r / (c_th0 ^ 2 * tau_r) =
        splat_ddf.covDet / sigma0 ^ 4 ∧
      splat_evol.weight = splat.weight ∧
      splat_evol.covTrace = splat.covTrace + 2 * (alpha1 + alpha2) * dt := by
  intro splat_ddf splat_evol
  have h_vis_pos : 0 < s.coherenceVisibility :=
    Real.sqrt_pos.mpr s.one_sub_betaSq_pos
  have h_beta_sq_nonneg : 0 ≤ s.betaSq := by
    unfold MovingSheath.betaSq
    positivity
  have h_vis_le_one : s.coherenceVisibility ≤ 1 := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sqrt_le_one.mpr (by linarith)
  have h_cs_pos : 0 < s.ddfSecondSoundSpeed c_th0 :=
    mul_pos hc_pos h_vis_pos
  have h_cs_le_c0 : s.ddfSecondSoundSpeed c_th0 ≤ c_th0 := by
    unfold MovingSheath.ddfSecondSoundSpeed
    exact mul_le_of_le_one_right (le_of_lt hc_pos) h_vis_le_one
  have h_cs_le_c : s.ddfSecondSoundSpeed c_th0 ≤ sub.c :=
    le_trans h_cs_le_c0 hc_le
  have h_diff_jam :
      s.ddfLongitudinalDiffusivity c_th0 tau_r =
        (c_th0 ^ 2 * tau_r) * (s.jammingFactor ^ 2)⁻¹ := by
    unfold MovingSheath.ddfLongitudinalDiffusivity MovingSheath.ddfSecondSoundSpeed
    rw [(s.visibility_jamming_duality).1]
    ring
  have h_bridge :
      s.ddfLongitudinalDiffusivity c_th0 tau_r / (c_th0 ^ 2 * tau_r) =
        splat_ddf.covDet / sigma0 ^ 4 := by
    have h_ddf_id := s.ddfTensorSplat_identities centerX centerY weight sigma0 hw h_sigma0 orientationAngle
    have h_det : splat_ddf.covDet = sigma0 ^ 4 * (s.jammingFactor ^ 2)⁻¹ := h_ddf_id.2.1
    have hc0_ne : c_th0 ^ 2 * tau_r ≠ 0 := by positivity
    have hs0_ne : sigma0 ^ 4 ≠ 0 := by positivity
    rw [h_diff_jam, h_det, mul_div_cancel_left₀ _ hc0_ne, mul_div_cancel_left₀ _ hs0_ne]
  have h_wt : splat_evol.weight = splat.weight := rfl
  have h_tr : splat_evol.covTrace = splat.covTrace + 2 * (alpha1 + alpha2) * dt := by
    dsimp [splat_evol, NormedTensorGaussianSplat2D.evolveThermal,
      NormedTensorGaussianSplat2D.covTrace]
    have hs1_nonneg : 0 ≤ splat.sigma1 ^ 2 + 2 * alpha1 * dt := by
      have : 0 ≤ splat.sigma1 ^ 2 := sq_nonneg _
      have : 0 ≤ 2 * alpha1 * dt := by positivity
      linarith
    have hs2_nonneg : 0 ≤ splat.sigma2 ^ 2 + 2 * alpha2 * dt := by
      have : 0 ≤ splat.sigma2 ^ 2 := sq_nonneg _
      have : 0 ≤ 2 * alpha2 * dt := by positivity
      linarith
    rw [Real.sq_sqrt hs1_nonneg, Real.sq_sqrt hs2_nonneg]
    ring
  exact ⟨h_cs_pos, h_cs_le_c, h_diff_jam, h_bridge, h_wt, h_tr⟩

/-- **Physical Splat-Free Heat-Flux Bound & Second-Law Thermal Splat Covariance Determinant Growth**:
1. For any `s : MovingSheath sub`, volumetric heat capacity $C_v > 0$, reference
   temperature $T_0 > 0$, and rest-frame second-sound speed $0 < c_{\mathrm{th},0} \le sub.c$,
   the maximum causal ballistic heat flux satisfies:
   $$0 < q_{\max}^{\mathrm{DDF}}(s) = C_v\,c_{\mathrm{th}}^{\mathrm{DDF}}(s)\,T_0 \le C_v\,sub.c\,T_0,$$
2. Whenever the reduced heat flux $j_q = q / q_{\max}^{\mathrm{DDF}}(s) \in (-1, 1)$
   satisfies the $Gr_{\mathbb{C}}(2,4)$ Plücker characteristic condition, the physical
   heat flux is strictly bounded by the relativistic causal ceiling:
   $$q^2 < \bigl(q_{\max}^{\mathrm{DDF}}(s)\bigr)^2,$$
3. Under `splat.evolveThermal alpha1 alpha2 dt`, the covariance determinant expands as:
   $$\det\Sigma(t + \Delta t) = \det\Sigma(t) + 2\bigl(\alpha_1\,\sigma_2^2 + \alpha_2\,\sigma_1^2\bigr)\,\Delta t + 4\,\alpha_1\,\alpha_2\,(\Delta t)^2,$$
4. Consequently, $\det\Sigma(t) \le \det\Sigma(t + \Delta t)$ for all $\alpha_1, \alpha_2, \Delta t \ge 0$
   (and $\det\Sigma(t) < \det\Sigma(t + \Delta t)$ whenever $0 < \alpha_1$ and $0 < \Delta t$),
   establishing irreversible Second-Law phase-space expansion in contrast to symplectic
   Anosov invariance ($\det\Sigma = \text{const}$). -/
@[blueprint "thm:signals-ddf-thermal-flux-limiter-and-entropy"
  (title := "Physical DDF ballistic heat-flux bound and Second-Law covariance determinant growth theorem")
  (statement := /-- For \texttt{s : MovingSheath sub} with $C_v>0$, $T_0>0$, and $0<c_{\mathrm{th},0}\le sub.c$:
    (1) $0 < s.\mathrm{ddfMaxCausalHeatFlux}\;C_v\;c_{\mathrm{th},0}\;T_0 \le C_v\,sub.c\,T_0$,
    (2) if $-1 < q / (s.\mathrm{ddfMaxCausalHeatFlux}\;C_v\;c_{\mathrm{th},0}\;T_0) < 1$, then
    $q^2 < (s.\mathrm{ddfMaxCausalHeatFlux}\;C_v\;c_{\mathrm{th},0}\;T_0)^2$,
    (3) $\det\Sigma(t+\Delta t) = \det\Sigma(t) + 2(\alpha_1\sigma_2^2 + \alpha_2\sigma_1^2)\Delta t + 4\alpha_1\alpha_2(\Delta t)^2$, and
    (4) $\det\Sigma(t) \le \det\Sigma(t+\Delta t)$ (with strict inequality when $0<\alpha_1$ and $0<\Delta t$). -/)
  (proof := /-- Combine $0 < c_{\mathrm{th}}^{\mathrm{DDF}}(s) \le sub.c$, clear $q_{\max}^{\mathrm{DDF}}(s)>0$ in
    $1 - (q/q_{\max})^2 > 0$, and expand $(\sigma_1^2 + 2\alpha_1\Delta t)(\sigma_2^2 + 2\alpha_2\Delta t)$. -/)]
theorem MovingSheath.ddfThermal_fluxLimiter_and_entropy_growth
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (splat : NormedTensorGaussianSplat2D)
    (volHeatCap c_th0 T0 q alpha1 alpha2 dt : ℝ)
    (hCv : 0 < volHeatCap) (hc_pos : 0 < c_th0) (hc_le : c_th0 ≤ sub.c)
    (hT0 : 0 < T0)
    (hjq_gt : -1 < q / s.ddfMaxCausalHeatFlux volHeatCap c_th0 T0)
    (hjq_lt : q / s.ddfMaxCausalHeatFlux volHeatCap c_th0 T0 < 1)
    (h_a1 : 0 ≤ alpha1) (h_a2 : 0 ≤ alpha2) (h_dt : 0 ≤ dt) :
    let q_max := s.ddfMaxCausalHeatFlux volHeatCap c_th0 T0
    let splat_evol := splat.evolveThermal alpha1 alpha2 dt h_a1 h_a2 h_dt
    0 < q_max ∧
      q_max ≤ volHeatCap * sub.c * T0 ∧
      q ^ 2 < q_max ^ 2 ∧
      splat_evol.covDet =
        splat.covDet +
          2 * (alpha1 * splat.sigma2 ^ 2 + alpha2 * splat.sigma1 ^ 2) * dt +
          4 * alpha1 * alpha2 * dt ^ 2 ∧
      splat.covDet ≤ splat_evol.covDet ∧
      (0 < alpha1 ∧ 0 < dt → splat.covDet < splat_evol.covDet) := by
  intro q_max splat_evol
  have h_vis_pos : 0 < s.coherenceVisibility :=
    Real.sqrt_pos.mpr s.one_sub_betaSq_pos
  have h_beta_sq_nonneg : 0 ≤ s.betaSq := by
    unfold MovingSheath.betaSq
    positivity
  have h_vis_le_one : s.coherenceVisibility ≤ 1 := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sqrt_le_one.mpr (by linarith)
  have h_cs_pos : 0 < s.ddfSecondSoundSpeed c_th0 :=
    mul_pos hc_pos h_vis_pos
  have h_cs_le_c0 : s.ddfSecondSoundSpeed c_th0 ≤ c_th0 := by
    unfold MovingSheath.ddfSecondSoundSpeed
    exact mul_le_of_le_one_right (le_of_lt hc_pos) h_vis_le_one
  have h_cs_le_c : s.ddfSecondSoundSpeed c_th0 ≤ sub.c :=
    le_trans h_cs_le_c0 hc_le
  have h_qmax_pos : 0 < q_max := by
    dsimp [q_max, MovingSheath.ddfMaxCausalHeatFlux]
    positivity
  have h_qmax_le : q_max ≤ volHeatCap * sub.c * T0 := by
    dsimp [q_max, MovingSheath.ddfMaxCausalHeatFlux]
    have h1 : volHeatCap * s.ddfSecondSoundSpeed c_th0 ≤ volHeatCap * sub.c :=
      mul_le_mul_of_nonneg_left h_cs_le_c (le_of_lt hCv)
    exact mul_le_mul_of_nonneg_right h1 (le_of_lt hT0)
  have h_q_sq : q ^ 2 < q_max ^ 2 := by
    have h_gt' : (-1 : ℝ) < q / q_max := hjq_gt
    have h_lt' : q / q_max < (1 : ℝ) := hjq_lt
    have h_gt : (-1 : ℝ) * q_max < q := (lt_div_iff₀ h_qmax_pos).mp h_gt'
    have h_lt : q < (1 : ℝ) * q_max := (div_lt_iff₀ h_qmax_pos).mp h_lt'
    nlinarith
  have h_det_exp :
      splat_evol.covDet =
        splat.covDet +
          2 * (alpha1 * splat.sigma2 ^ 2 + alpha2 * splat.sigma1 ^ 2) * dt +
          4 * alpha1 * alpha2 * dt ^ 2 := by
    dsimp [splat_evol, NormedTensorGaussianSplat2D.evolveThermal,
      NormedTensorGaussianSplat2D.covDet]
    have hs1_nonneg : 0 ≤ splat.sigma1 ^ 2 + 2 * alpha1 * dt := by
      have : 0 ≤ splat.sigma1 ^ 2 := sq_nonneg _
      have : 0 ≤ 2 * alpha1 * dt := by positivity
      linarith
    have hs2_nonneg : 0 ≤ splat.sigma2 ^ 2 + 2 * alpha2 * dt := by
      have : 0 ≤ splat.sigma2 ^ 2 := sq_nonneg _
      have : 0 ≤ 2 * alpha2 * dt := by positivity
      linarith
    rw [Real.sq_sqrt hs1_nonneg, Real.sq_sqrt hs2_nonneg]
    ring
  have h_det_le : splat.covDet ≤ splat_evol.covDet := by
    rw [h_det_exp]
    have h_t1 : 0 ≤ 2 * (alpha1 * splat.sigma2 ^ 2 + alpha2 * splat.sigma1 ^ 2) * dt := by
      positivity
    have h_t2 : 0 ≤ 4 * alpha1 * alpha2 * dt ^ 2 := by positivity
    linarith
  have h_det_lt : 0 < alpha1 ∧ 0 < dt → splat.covDet < splat_evol.covDet := by
    rintro ⟨ha1_pos, hdt_pos⟩
    rw [h_det_exp]
    have hs2_pos : 0 < splat.sigma2 ^ 2 := sq_pos_of_pos splat.sigma2_pos
    have h_pos1 : 0 < 2 * (alpha1 * splat.sigma2 ^ 2) * dt := by positivity
    have h_nonneg2 : 0 ≤ 2 * (alpha2 * splat.sigma1 ^ 2) * dt := by positivity
    have h_nonneg3 : 0 ≤ 4 * alpha1 * alpha2 * dt ^ 2 := by positivity
    linarith
  exact ⟨h_qmax_pos, h_qmax_le, h_q_sq, h_det_exp, h_det_le, h_det_lt⟩

/-- **Chapman–Kolmogorov Thermal Semigroup Composition & Monotonic Core Bohm Quantum-Potential Relaxation**:
For any `splat : NormedTensorGaussianSplat2D`, principal diffusivities $\alpha_1, \alpha_2 \ge 0$,
time increments $\Delta t_1, \Delta t_2 \ge 0$, boson mass $m > 0$, and $\hbar \in \mathbb{R}$:
1. **Exact Chapman–Kolmogorov Semigroup Composition**:
   Evolving by $\Delta t_1$ and then by $\Delta t_2$ produces the exact same
   `NormedTensorGaussianSplat2D` as evolving in a single step by $\Delta t_1 + \Delta t_2$,
2. **Monotonic Peak Normalization Relaxation**:
   $\mathcal{N}\bigl(\Sigma(t + \Delta t_1)\bigr) \le \mathcal{N}\bigl(\Sigma(t)\bigr)$, and
3. **Monotonic Core Bohm Quantum-Potential Relaxation**:
   $Q_{\mathrm{core}}\bigl(\Sigma(t + \Delta t_1)\bigr) \le Q_{\mathrm{core}}\bigl(\Sigma(t)\bigr)$,
   showing that thermal diffusion monotonically relaxes quantum-pressure gradients. -/
@[blueprint "thm:signals-ddf-splat2d-thermal-semigroup-bohm-decay"
  (title := "Chapman-Kolmogorov thermal splat semigroup identity/composition and monotonic core Bohm potential relaxation")
  (statement := /-- For \texttt{splat : NormedTensorGaussianSplat2D}, $\alpha_1,\alpha_2,\Delta t_1,\Delta t_2\ge 0$,
    and $m>0$:
    (1) $\operatorname{splat.evolveThermal}\;\alpha_1\;\alpha_2\;0 = \operatorname{splat}$,
    (2) $(\operatorname{splat.evolveThermal}\;\alpha_1\;\alpha_2\;\Delta t_1).\operatorname{evolveThermal}\;\alpha_1\;\alpha_2\;\Delta t_2
    = \operatorname{splat.evolveThermal}\;\alpha_1\;\alpha_2\;(\Delta t_1+\Delta t_2)$,
    (3) $(\operatorname{splat.evolveThermal}\;\alpha_1\;\alpha_2\;\Delta t_1).\mathrm{normFactor} \le \operatorname{splat}.\mathrm{normFactor}$, and
    (4) $(\operatorname{splat.evolveThermal}\;\alpha_1\;\alpha_2\;\Delta t_1).\operatorname{coreBohmPotential}\;m\;\hbar \le
    \operatorname{splat}.\operatorname{coreBohmPotential}\;m\;\hbar$. -/)
  (proof := /-- Use $\sqrt{\sigma_i^2}=\sigma_i$ at $\Delta t=0$,
    $\sqrt{\sigma_i^2 + 2\alpha_i\Delta t_1}^2 + 2\alpha_i\Delta t_2 = \sigma_i^2 + 2\alpha_i(\Delta t_1+\Delta t_2)$
    for semigroup additivity, and monotonicity of $\sigma_i \le \sqrt{\sigma_i^2 + 2\alpha_i\Delta t_1}$
    for $\mathcal{N}(\Sigma)$ and $Q_{\mathrm{core}}(\Sigma)$. -/)]
theorem NormedTensorGaussianSplat2D.evolveThermal_semigroup_and_bohm_decay
    (splat : NormedTensorGaussianSplat2D)
    (alpha1 alpha2 dt1 dt2 m_boson hbar : ℝ)
    (h_a1 : 0 ≤ alpha1) (h_a2 : 0 ≤ alpha2)
    (h_dt1 : 0 ≤ dt1) (h_dt2 : 0 ≤ dt2)
    (hm : 0 < m_boson) :
    let step0 := splat.evolveThermal alpha1 alpha2 0 h_a1 h_a2 le_rfl
    let step1 := splat.evolveThermal alpha1 alpha2 dt1 h_a1 h_a2 h_dt1
    let step12 := step1.evolveThermal alpha1 alpha2 dt2 h_a1 h_a2 h_dt2
    let step_sum := splat.evolveThermal alpha1 alpha2 (dt1 + dt2) h_a1 h_a2 (add_nonneg h_dt1 h_dt2)
    step0 = splat ∧
      step12 = step_sum ∧
      step1.normFactor ≤ splat.normFactor ∧
      step1.coreBohmPotential m_boson hbar ≤ splat.coreBohmPotential m_boson hbar := by
  intro step0 step1 step12 step_sum
  have hs1_pos : 0 < splat.sigma1 := splat.sigma1_pos
  have hs2_pos : 0 < splat.sigma2 := splat.sigma2_pos
  have hs1_sq_pos : 0 < splat.sigma1 ^ 2 := sq_pos_of_pos hs1_pos
  have hs2_sq_pos : 0 < splat.sigma2 ^ 2 := sq_pos_of_pos hs2_pos
  have h_id : step0 = splat := by
    cases splat with
    | mk cx cy w hw s1 hs1 s2 hs2 θ =>
      dsimp [step0, NormedTensorGaussianSplat2D.evolveThermal]
      congr 1
      · simp [Real.sqrt_sq (le_of_lt hs1)]
      · simp [Real.sqrt_sq (le_of_lt hs2)]
  have h1_nonneg : 0 ≤ splat.sigma1 ^ 2 + 2 * alpha1 * dt1 := by
    have : 0 ≤ 2 * alpha1 * dt1 := by positivity
    linarith
  have h2_nonneg : 0 ≤ splat.sigma2 ^ 2 + 2 * alpha2 * dt1 := by
    have : 0 ≤ 2 * alpha2 * dt1 := by positivity
    linarith
  have h_semi : step12 = step_sum := by
    dsimp [step12, step1, step_sum, NormedTensorGaussianSplat2D.evolveThermal]
    congr 1
    · rw [Real.sq_sqrt h1_nonneg]
      ring_nf
    · rw [Real.sq_sqrt h2_nonneg]
      ring_nf
  have h_s1_le : splat.sigma1 ≤ step1.sigma1 := by
    dsimp [step1, NormedTensorGaussianSplat2D.evolveThermal]
    apply Real.le_sqrt_of_sq_le
    have : 0 ≤ 2 * alpha1 * dt1 := by positivity
    linarith
  have h_s2_le : splat.sigma2 ≤ step1.sigma2 := by
    dsimp [step1, NormedTensorGaussianSplat2D.evolveThermal]
    apply Real.le_sqrt_of_sq_le
    have : 0 ≤ 2 * alpha2 * dt1 := by positivity
    linarith
  have h_norm_le : step1.normFactor ≤ splat.normFactor := by
    unfold NormedTensorGaussianSplat2D.normFactor
    have h_denom_pos : 0 < 2 * Real.pi * splat.sigma1 * splat.sigma2 := by positivity
    have h_prod_le :
        2 * Real.pi * splat.sigma1 * splat.sigma2 ≤
          2 * Real.pi * step1.sigma1 * step1.sigma2 := by
      have h_pi_pos : 0 ≤ 2 * Real.pi := by positivity
      have h_step1_s1_nonneg : 0 ≤ step1.sigma1 := le_of_lt step1.sigma1_pos
      have h_part1 : 2 * Real.pi * splat.sigma1 ≤ 2 * Real.pi * step1.sigma1 :=
        mul_le_mul_of_nonneg_left h_s1_le h_pi_pos
      have h_part2 :
          (2 * Real.pi * splat.sigma1) * splat.sigma2 ≤
            (2 * Real.pi * step1.sigma1) * step1.sigma2 :=
        mul_le_mul h_part1 h_s2_le (le_of_lt hs2_pos) (by positivity)
      exact h_part2
    exact one_div_le_one_div_of_le h_denom_pos h_prod_le
  have h_bohm_le :
      step1.coreBohmPotential m_boson hbar ≤ splat.coreBohmPotential m_boson hbar := by
    unfold NormedTensorGaussianSplat2D.coreBohmPotential
    have h_pref_nonneg : 0 ≤ hbar ^ 2 / (4 * m_boson) := by positivity
    have h_s1_sq_le : splat.sigma1 ^ 2 ≤ step1.sigma1 ^ 2 := by
      dsimp [step1, NormedTensorGaussianSplat2D.evolveThermal]
      rw [Real.sq_sqrt h1_nonneg]
      have : 0 ≤ 2 * alpha1 * dt1 := by positivity
      linarith
    have h_s2_sq_le : splat.sigma2 ^ 2 ≤ step1.sigma2 ^ 2 := by
      dsimp [step1, NormedTensorGaussianSplat2D.evolveThermal]
      rw [Real.sq_sqrt h2_nonneg]
      have : 0 ≤ 2 * alpha2 * dt1 := by positivity
      linarith
    have h_inv1 : 1 / step1.sigma1 ^ 2 ≤ 1 / splat.sigma1 ^ 2 :=
      one_div_le_one_div_of_le hs1_sq_pos h_s1_sq_le
    have h_inv2 : 1 / step1.sigma2 ^ 2 ≤ 1 / splat.sigma2 ^ 2 :=
      one_div_le_one_div_of_le hs2_sq_pos h_s2_sq_le
    exact mul_le_mul_of_nonneg_left (add_le_add h_inv1 h_inv2) h_pref_nonneg
  exact ⟨h_id, h_semi, h_norm_le, h_bohm_le⟩

/-- **Splat-Free Continuum Thermal Mode Evolution**:
Evolves a continuum spatial Fourier/DDF thermal mode amplitude $A$ at wavenumber $k$
and thermal diffusivity $\alpha$ over elapsed time $\Delta t$:
$\mathcal{S}_{\mathrm{mode}}(\alpha, k, \Delta t)(A) = A\,\exp(-\alpha\,k^2\,\Delta t)$. -/
@[blueprint "def:signals-ddf-continuum-thermal-mode-evolve"
  (title := "Splat-free continuum thermal mode evolution A * exp(-α k² Δt)")
  (statement := /-- Define $\operatorname{evolveContinuumThermalMode}(\alpha,k,\Delta t,A) = A\,\exp(-\alpha k^2\Delta t)$. -/)]
noncomputable def evolveContinuumThermalMode
    (diffusivity wavenumber dt amplitude : ℝ) : ℝ :=
  amplitude * Real.exp (-diffusivity * wavenumber ^ 2 * dt)

/-- **Splat-Free Continuum Cattaneo–Vernotte / DDF Reduced Heat-Flux Relaxation**:
Evolves a dimensionless reduced heat flux $j_q = q / q_{\max}^{\mathrm{DDF}}(s)$ over
elapsed time $\Delta t$ with thermal relaxation time $\tau_r$:
$j_q(t + \Delta t) = j_q\,\exp(-\Delta t / \tau_r)$. -/
@[blueprint "def:signals-ddf-continuum-heat-flux-evolve"
  (title := "Splat-free continuum Cattaneo/DDF reduced heat-flux relaxation j_q * exp(-Δt / τ_r)")
  (statement := /-- Define $\operatorname{evolveContinuumReducedHeatFlux}(\tau_r,\Delta t,j_q) = j_q\,\exp(-\Delta t/\tau_r)$. -/)]
noncomputable def evolveContinuumReducedHeatFlux
    (tau_r dt j_q : ℝ) : ℝ :=
  j_q * Real.exp (-dt / tau_r)

/-- **Splat-Free Continuum Bohm Quantum Potential Scale**:
For a continuum Madelung density modulation with effective inverse length / gradient
scale $\kappa$, the Bohm quantum potential scale is
$Q_{\mathrm{cont}}(m, \hbar, \kappa) = \frac{\hbar^2\,\kappa^2}{2 m}$. -/
@[blueprint "def:signals-ddf-continuum-bohm-potential-mode"
  (title := "Splat-free continuum Bohm quantum potential scale Q_cont = ℏ² κ² / (2m)")
  (statement := /-- Define $\operatorname{continuumBohmPotentialMode}(m,\hbar,\kappa) = \frac{\hbar^2\kappa^2}{2m}$. -/)]
noncomputable def continuumBohmPotentialMode
    (m_boson hbar kappa : ℝ) : ℝ :=
  (hbar ^ 2 * kappa ^ 2) / (2 * m_boson)

/-- **Splat-Free Continuum Chapman–Kolmogorov Thermal Semigroup, Bohm Potential Relaxation, & $Gr_{\mathbb{C}}(2,4)$ Plücker Second-Law Theorem**:
Establishes the **splat-free continuum** counterpart of `evolveThermal_semigroup_and_bohm_decay`
and `ddfThermal_fluxLimiter_and_entropy_growth` without any `NormedTensorGaussianSplat2D`:
1. **Splat-Free Physical Heat-Flux Bound**:
   $0 < q_{\max}^{\mathrm{DDF}}(s) \le C_v\,sub.c\,T_0$ and $q^2 < \bigl(q_{\max}^{\mathrm{DDF}}(s)\bigr)^2$
   whenever $-1 < q / q_{\max}^{\mathrm{DDF}}(s) < 1$,
2. **Splat-Free Chapman–Kolmogorov Continuum Mode Semigroup Additivity**:
   $$\operatorname{evolveContinuumThermalMode}\bigl(\alpha, k, \Delta t_2, \operatorname{evolveContinuumThermalMode}(\alpha, k, \Delta t_1, A)\bigr)
   = \operatorname{evolveContinuumThermalMode}(\alpha, k, \Delta t_1 + \Delta t_2, A),$$
3. **Splat-Free Chapman–Kolmogorov Heat-Flux Relaxation Semigroup Additivity**:
   $$\operatorname{evolveContinuumReducedHeatFlux}\bigl(\tau_r, \Delta t_2, \operatorname{evolveContinuumReducedHeatFlux}(\tau_r, \Delta t_1, j_q)\bigr)
   = \operatorname{evolveContinuumReducedHeatFlux}(\tau_r, \Delta t_1 + \Delta t_2, j_q),$$
4. **Splat-Free Monotonic Continuum Bohm Quantum-Potential Relaxation**:
   For $\alpha \ge 0$, $\Delta t_1 \ge 0$, $\kappa_0 \ge 0$, and $m > 0$,
   $$Q_{\mathrm{cont}}\bigl(m, \hbar, \operatorname{evolveContinuumThermalMode}(\alpha, k, \Delta t_1, \kappa_0)\bigr)
   \le Q_{\mathrm{cont}}(m, \hbar, \kappa_0),$$
5. **Splat-Free $Gr_{\mathbb{C}}(2,4)$ Plücker Characteristic Second-Law Relaxation**:
   For $j_q \in (-1, 1)$, $\tau_r > 0$, and $\Delta t_1 \ge 0$, let $M_0 = \operatorname{ddfThermalGr24Matrix}(j_q, \theta)$
   and $M_1 = \operatorname{ddfThermalGr24Matrix}(\operatorname{evolveContinuumReducedHeatFlux}(\tau_r, \Delta t_1, j_q), \theta)$.
   Then the uncrossed Plücker channel product increases monotonically toward equilibrium:
   $$|w_A^{\mathbb{C}}(M_0)|^2\,|w_B^{\mathbb{C}}(M_0)|^2 \le |w_A^{\mathbb{C}}(M_1)|^2\,|w_B^{\mathbb{C}}(M_1)|^2.$$ -/
@[blueprint "thm:signals-ddf-continuum-thermal-semigroup-bohm-decay"
  (title := "Splat-free continuum Chapman-Kolmogorov thermal semigroup, Bohm relaxation, and Gr_C(2,4) Second-Law theorem")
  (statement := /-- For \texttt{s : MovingSheath sub} with $C_v>0$, $T_0>0$, $0<c_{\mathrm{th},0}\le sub.c$,
    $\tau_r>0$, $\alpha\ge 0$, $\Delta t_1,\Delta t_2\ge 0$, $\kappa_0\ge 0$, $m>0$, and $j_q\in(-1,1)$:
    (1) $0 < q_{\max}^{\mathrm{DDF}}(s) \le C_v\,sub.c\,T_0$ and $q^2 < (q_{\max}^{\mathrm{DDF}}(s))^2$,
    (2) $\operatorname{evolveContinuumThermalMode}(\alpha,k,\Delta t_2,\operatorname{evolveContinuumThermalMode}(\alpha,k,\Delta t_1,A)) = \operatorname{evolveContinuumThermalMode}(\alpha,k,\Delta t_1+\Delta t_2,A)$,
    (3) $\operatorname{evolveContinuumReducedHeatFlux}(\tau_r,\Delta t_2,\operatorname{evolveContinuumReducedHeatFlux}(\tau_r,\Delta t_1,j_q)) = \operatorname{evolveContinuumReducedHeatFlux}(\tau_r,\Delta t_1+\Delta t_2,j_q)$,
    (4) $\operatorname{continuumBohmPotentialMode}(m,\hbar,\operatorname{evolveContinuumThermalMode}(\alpha,k,\Delta t_1,\kappa_0)) \le \operatorname{continuumBohmPotentialMode}(m,\hbar,\kappa_0)$, and
    (5) $|w_A^{\mathbb C}(M_0)|^2\,|w_B^{\mathbb C}(M_0)|^2 \le |w_A^{\mathbb C}(M_1)|^2\,|w_B^{\mathbb C}(M_1)|^2$. -/)
  (proof := /-- Use $\exp(a)\exp(b)=\exp(a+b)$ for the two semigroup laws,
    $0<\exp(-\alpha k^2\Delta t_1)\le 1$ for Bohm potential monotonicity, and
    $(j_q e^{-\Delta t_1/\tau_r})^2 \le j_q^2$ for the $Gr_{\mathbb C}(2,4)$ Pluecker product growth. -/)]
theorem MovingSheath.ddfContinuum_semigroup_and_bohm_decay
    {sub : DDFSubstrate} (s : MovingSheath sub)
    (volHeatCap c_th0 T0 q tau_r alpha k dt1 dt2 A kappa0 j_q m_boson hbar θ : ℝ)
    (hCv : 0 < volHeatCap) (hc_pos : 0 < c_th0) (hc_le : c_th0 ≤ sub.c)
    (hT0 : 0 < T0)
    (hjq_flux_gt : -1 < q / s.ddfMaxCausalHeatFlux volHeatCap c_th0 T0)
    (hjq_flux_lt : q / s.ddfMaxCausalHeatFlux volHeatCap c_th0 T0 < 1)
    (htau_pos : 0 < tau_r) (h_alpha : 0 ≤ alpha)
    (h_dt1 : 0 ≤ dt1)
    (h_kappa0 : 0 ≤ kappa0) (hm : 0 < m_boson)
    (hjq_gt : -1 < j_q) (hjq_lt : j_q < 1) :
    let q_max := s.ddfMaxCausalHeatFlux volHeatCap c_th0 T0
    let kappa1 := evolveContinuumThermalMode alpha k dt1 kappa0
    let jq1 := evolveContinuumReducedHeatFlux tau_r dt1 j_q
    let M0 := ddfThermalGr24Matrix j_q θ
    let M1 := ddfThermalGr24Matrix jq1 θ
    0 < q_max ∧
      q_max ≤ volHeatCap * sub.c * T0 ∧
      q ^ 2 < q_max ^ 2 ∧
      evolveContinuumThermalMode alpha k 0 A = A ∧
      evolveContinuumReducedHeatFlux tau_r 0 j_q = j_q ∧
      evolveContinuumThermalMode alpha k dt2
          (evolveContinuumThermalMode alpha k dt1 A) =
        evolveContinuumThermalMode alpha k (dt1 + dt2) A ∧
      evolveContinuumReducedHeatFlux tau_r dt2
          (evolveContinuumReducedHeatFlux tau_r dt1 j_q) =
        evolveContinuumReducedHeatFlux tau_r (dt1 + dt2) j_q ∧
      continuumBohmPotentialMode m_boson hbar kappa1 =
        continuumBohmPotentialMode m_boson hbar kappa0 *
          Real.exp (-2 * alpha * k ^ 2 * dt1) ∧
      continuumBohmPotentialMode m_boson hbar kappa1 ≤
        continuumBohmPotentialMode m_boson hbar kappa0 ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M1) *
          Complex.normSq (complexPluckerSinkAmplitudeB M1) -
        Complex.normSq (complexPluckerSinkAmplitudeA M0) *
          Complex.normSq (complexPluckerSinkAmplitudeB M0) =
        j_q ^ 2 * (1 - Real.exp (-2 * dt1 / tau_r)) ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M0) *
          Complex.normSq (complexPluckerSinkAmplitudeB M0) ≤
        Complex.normSq (complexPluckerSinkAmplitudeA M1) *
          Complex.normSq (complexPluckerSinkAmplitudeB M1) := by
  intro q_max kappa1 jq1 M0 M1
  have h_vis_pos : 0 < s.coherenceVisibility :=
    Real.sqrt_pos.mpr s.one_sub_betaSq_pos
  have h_beta_sq_nonneg : 0 ≤ s.betaSq := by
    unfold MovingSheath.betaSq
    positivity
  have h_vis_le_one : s.coherenceVisibility ≤ 1 := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sqrt_le_one.mpr (by linarith)
  have h_cs_pos : 0 < s.ddfSecondSoundSpeed c_th0 :=
    mul_pos hc_pos h_vis_pos
  have h_cs_le_c0 : s.ddfSecondSoundSpeed c_th0 ≤ c_th0 := by
    unfold MovingSheath.ddfSecondSoundSpeed
    exact mul_le_of_le_one_right (le_of_lt hc_pos) h_vis_le_one
  have h_cs_le_c : s.ddfSecondSoundSpeed c_th0 ≤ sub.c :=
    le_trans h_cs_le_c0 hc_le
  have h_qmax_pos : 0 < q_max := by
    dsimp [q_max, MovingSheath.ddfMaxCausalHeatFlux]
    positivity
  have h_qmax_le : q_max ≤ volHeatCap * sub.c * T0 := by
    dsimp [q_max, MovingSheath.ddfMaxCausalHeatFlux]
    have h1 : volHeatCap * s.ddfSecondSoundSpeed c_th0 ≤ volHeatCap * sub.c :=
      mul_le_mul_of_nonneg_left h_cs_le_c (le_of_lt hCv)
    exact mul_le_mul_of_nonneg_right h1 (le_of_lt hT0)
  have h_q_sq : q ^ 2 < q_max ^ 2 := by
    have h_gt' : (-1 : ℝ) < q / q_max := hjq_flux_gt
    have h_lt' : q / q_max < (1 : ℝ) := hjq_flux_lt
    have h_gt : (-1 : ℝ) * q_max < q := (lt_div_iff₀ h_qmax_pos).mp h_gt'
    have h_lt : q < (1 : ℝ) * q_max := (div_lt_iff₀ h_qmax_pos).mp h_lt'
    nlinarith
  have h_mode_id : evolveContinuumThermalMode alpha k 0 A = A := by
    unfold evolveContinuumThermalMode
    simp
  have h_flux_id : evolveContinuumReducedHeatFlux tau_r 0 j_q = j_q := by
    unfold evolveContinuumReducedHeatFlux
    simp
  have h_mode_semi :
      evolveContinuumThermalMode alpha k dt2
          (evolveContinuumThermalMode alpha k dt1 A) =
        evolveContinuumThermalMode alpha k (dt1 + dt2) A := by
    unfold evolveContinuumThermalMode
    rw [mul_assoc, ← Real.exp_add]
    congr 2
    ring
  have h_flux_semi :
      evolveContinuumReducedHeatFlux tau_r dt2
          (evolveContinuumReducedHeatFlux tau_r dt1 j_q) =
        evolveContinuumReducedHeatFlux tau_r (dt1 + dt2) j_q := by
    unfold evolveContinuumReducedHeatFlux
    rw [mul_assoc, ← Real.exp_add]
    congr 2
    ring
  have h_bohm_eq :
      continuumBohmPotentialMode m_boson hbar kappa1 =
        continuumBohmPotentialMode m_boson hbar kappa0 *
          Real.exp (-2 * alpha * k ^ 2 * dt1) := by
    dsimp [kappa1, evolveContinuumThermalMode, continuumBohmPotentialMode]
    have h_exp_sq :
        (Real.exp (-alpha * k ^ 2 * dt1)) ^ 2 =
          Real.exp (-2 * alpha * k ^ 2 * dt1) := by
      rw [sq, ← Real.exp_add]
      congr 1
      ring
    calc
      hbar ^ 2 * (kappa0 * Real.exp (-alpha * k ^ 2 * dt1)) ^ 2 / (2 * m_boson) =
          (hbar ^ 2 * kappa0 ^ 2 / (2 * m_boson)) *
            (Real.exp (-alpha * k ^ 2 * dt1)) ^ 2 := by ring
      _ = (hbar ^ 2 * kappa0 ^ 2 / (2 * m_boson)) *
            Real.exp (-2 * alpha * k ^ 2 * dt1) := by rw [h_exp_sq]
  have h_exp_mode_le_one : Real.exp (-alpha * k ^ 2 * dt1) ≤ 1 := by
    apply Real.exp_le_one_iff.mpr
    have : 0 ≤ alpha * k ^ 2 * dt1 := by positivity
    linarith
  have h_exp_mode_nonneg : 0 ≤ Real.exp (-alpha * k ^ 2 * dt1) :=
    le_of_lt (Real.exp_pos _)
  have h_kappa1_nonneg : 0 ≤ kappa1 := by
    dsimp [kappa1, evolveContinuumThermalMode]
    positivity
  have h_kappa1_le : kappa1 ≤ kappa0 := by
    dsimp [kappa1, evolveContinuumThermalMode]
    exact mul_le_of_le_one_right h_kappa0 h_exp_mode_le_one
  have h_bohm_le :
      continuumBohmPotentialMode m_boson hbar kappa1 ≤
        continuumBohmPotentialMode m_boson hbar kappa0 := by
    unfold continuumBohmPotentialMode
    have h_sq_le : kappa1 ^ 2 ≤ kappa0 ^ 2 := by
      nlinarith [h_kappa1_nonneg, h_kappa0, h_kappa1_le]
    have h_num_le : hbar ^ 2 * kappa1 ^ 2 ≤ hbar ^ 2 * kappa0 ^ 2 :=
      mul_le_mul_of_nonneg_left h_sq_le (sq_nonneg hbar)
    exact div_le_div_of_nonneg_right h_num_le (by positivity)
  have h_exp_tau_le_one : Real.exp (-dt1 / tau_r) ≤ 1 := by
    apply Real.exp_le_one_iff.mpr
    rw [neg_div]
    have h_div_nonneg : 0 ≤ dt1 / tau_r := div_nonneg h_dt1 (le_of_lt htau_pos)
    linarith
  have h_exp_tau_pos : 0 < Real.exp (-dt1 / tau_r) := Real.exp_pos _
  have h_jq1_sq_le : jq1 ^ 2 ≤ j_q ^ 2 := by
    dsimp [jq1, evolveContinuumReducedHeatFlux]
    rw [mul_pow]
    have h_exp_sq_le_one : (Real.exp (-dt1 / tau_r)) ^ 2 ≤ 1 := by
      nlinarith [h_exp_tau_pos, h_exp_tau_le_one]
    exact mul_le_of_le_one_right (sq_nonneg j_q) h_exp_sq_le_one
  have h_jq_sq_lt_one : j_q ^ 2 < 1 := by nlinarith
  have h_jq1_sq_lt_one : jq1 ^ 2 < 1 := lt_of_le_of_lt h_jq1_sq_le h_jq_sq_lt_one
  have h_jq1_gt : -1 < jq1 := by nlinarith
  have h_jq1_lt : jq1 < 1 := by nlinarith
  have h_M0 :=
    (s.ddfThermalTransport_continuum_identities c_th0 tau_r 1 1 1 0 0 0 0 0 j_q θ 0
      hc_pos hc_le htau_pos hjq_gt hjq_lt).2.2.2.2.2.2.1
  have h_M1 :=
    (s.ddfThermalTransport_continuum_identities c_th0 tau_r 1 1 1 0 0 0 0 0 jq1 θ 0
      hc_pos hc_le htau_pos h_jq1_gt h_jq1_lt).2.2.2.2.2.2.1
  have h_plucker_diff :
      Complex.normSq (complexPluckerSinkAmplitudeA M1) *
          Complex.normSq (complexPluckerSinkAmplitudeB M1) -
        Complex.normSq (complexPluckerSinkAmplitudeA M0) *
          Complex.normSq (complexPluckerSinkAmplitudeB M0) =
        j_q ^ 2 * (1 - Real.exp (-2 * dt1 / tau_r)) := by
    dsimp [M0, M1]
    rw [h_M0, h_M1]
    dsimp [jq1, evolveContinuumReducedHeatFlux]
    have h_exp_tau_sq :
        (Real.exp (-dt1 / tau_r)) ^ 2 = Real.exp (-2 * dt1 / tau_r) := by
      rw [sq, ← Real.exp_add]
      congr 1
      ring
    calc
      1 - (j_q * Real.exp (-dt1 / tau_r)) ^ 2 - (1 - j_q ^ 2) =
          j_q ^ 2 * (1 - (Real.exp (-dt1 / tau_r)) ^ 2) := by ring
      _ = j_q ^ 2 * (1 - Real.exp (-2 * dt1 / tau_r)) := by rw [h_exp_tau_sq]
  have h_plucker_le :
      Complex.normSq (complexPluckerSinkAmplitudeA M0) *
          Complex.normSq (complexPluckerSinkAmplitudeB M0) ≤
        Complex.normSq (complexPluckerSinkAmplitudeA M1) *
          Complex.normSq (complexPluckerSinkAmplitudeB M1) := by
    dsimp [M0, M1]
    rw [h_M0, h_M1]
    linarith
  exact ⟨h_qmax_pos, h_qmax_le, h_q_sq, h_mode_id, h_flux_id,
    h_mode_semi, h_flux_semi, h_bohm_eq, h_bohm_le, h_plucker_diff, h_plucker_le⟩

/-! ## Surface Plasmon Polaritons (SPPs) & Polariton $Gr_{\mathbb{C}}(2,4)$–DDF Mechanics (With and Without Splats) -/

/-- Effective Surface Plasmon Polariton (SPP) refractive index squared
$n_{\mathrm{SPP}}^2(\varepsilon_d, |\varepsilon_m|) = \frac{\varepsilon_d\,|\varepsilon_m|}{|\varepsilon_m| - \varepsilon_d}$
at a planar interface between a dielectric ($\varepsilon_d > 0$) and a conductor with
negative real permittivity $\varepsilon_m = -|\varepsilon_m| < -\varepsilon_d < 0$. -/
@[blueprint "def:signals-ddf-spp-effective-index-sq"
  (title := "SPP effective refractive index squared n_SPP² = ε_d |ε_m| / (|ε_m| - ε_d)")
  (statement := /-- Define $\operatorname{sppEffectiveIndexSq}(\varepsilon_d, |\varepsilon_m|)
    = \varepsilon_d |\varepsilon_m| / (|\varepsilon_m| - \varepsilon_d)$. -/)]
noncomputable def sppEffectiveIndexSq (eps_d abs_eps_m : ℝ) : ℝ :=
  (eps_d * abs_eps_m) / (abs_eps_m - eps_d)

/-- Dimensionless SPP permittivity contrast (barycentric metal–dielectric asymmetry)
$\chi_{\mathrm{SPP}}(\varepsilon_d, |\varepsilon_m|) = \frac{|\varepsilon_m| - \varepsilon_d}{|\varepsilon_m| + \varepsilon_d} \in (0, 1)$
for $0 < \varepsilon_d < |\varepsilon_m|$. -/
@[blueprint "def:signals-ddf-spp-permittivity-contrast"
  (title := "Dimensionless SPP permittivity contrast χ_SPP = (|ε_m| - ε_d) / (|ε_m| + ε_d)")
  (statement := /-- Define $\operatorname{sppPermittivityContrast}(\varepsilon_d, |\varepsilon_m|)
    = (|\varepsilon_m| - \varepsilon_d) / (|\varepsilon_m| + \varepsilon_d)$. -/)]
noncomputable def sppPermittivityContrast (eps_d abs_eps_m : ℝ) : ℝ :=
  (abs_eps_m - eps_d) / (abs_eps_m + eps_d)

/-- Inverse SPP permittivity-ratio & evanescent skin-depth-ratio reconstruction:
given the dimensionless SPP contrast $\chi_{\mathrm{SPP}}$, reconstructs
$\frac{|\varepsilon_m|}{\varepsilon_d} = \frac{\delta_d}{\delta_m} = \frac{1 + \chi_{\mathrm{SPP}}}{1 - \chi_{\mathrm{SPP}}}$. -/
@[blueprint "def:signals-ddf-reconstruct-spp-permittivity-ratio"
  (title := "Inverse SPP reconstruction of |ε_m| / ε_d = (1 + χ_SPP) / (1 - χ_SPP)")
  (statement := /-- Define $\operatorname{reconstructSppPermittivityRatio}(\chi_{\mathrm{SPP}})
    = (1 + \chi_{\mathrm{SPP}}) / (1 - \chi_{\mathrm{SPP}})$. -/)]
noncomputable def reconstructSppPermittivityRatio (chi_spp : ℝ) : ℝ :=
  (1 + chi_spp) / (1 - chi_spp)

/-- Splat-free complex Grassmannian $Gr_{\mathbb{C}}(2,4)$ matrix representing a
Surface Plasmon Polariton interface state with contrast $\chi_{\mathrm{SPP}} \in (-1, 1)$
and phase $\theta$:
$M_{\mathrm{SPP}}(\chi_{\mathrm{SPP}}, \theta) = \operatorname{ddfThermalGr24Matrix}(\chi_{\mathrm{SPP}}, \theta)$. -/
@[blueprint "def:signals-ddf-spp-gr24-matrix"
  (title := "Splat-free complex Gr_C(2,4) Surface Plasmon Polariton matrix")
  (statement := /-- Define $\operatorname{sppGr24Matrix}(\chi_{\mathrm{SPP}},\theta)
    = \operatorname{ddfThermalGr24Matrix}(\chi_{\mathrm{SPP}},\theta)$. -/)]
noncomputable def sppGr24Matrix (chi_spp θ : ℝ) : Matrix (Fin 2) (Fin 4) ℂ :=
  ddfThermalGr24Matrix chi_spp θ

/-- Splat-free continuum SPP propagation-length attenuation along the interface ($x \ge 0$)
with Ohmic damping constant $\gamma_{\mathrm{SPP}} = 2\operatorname{Im}(k_{\mathrm{SPP}}) \ge 0$:
$I_{\mathrm{SPP}}(x + L) = I_0\,\exp(-\gamma_{\mathrm{SPP}}\,L)$. -/
@[blueprint "def:signals-ddf-continuum-spp-propagation"
  (title := "Splat-free continuum SPP propagation-length attenuation I_0 * exp(-γ_SPP L)")
  (statement := /-- Define $\operatorname{evolveContinuumSppPropagation}(\gamma_{\mathrm{SPP}}, L, I_0)
    = I_0\,\exp(-\gamma_{\mathrm{SPP}} L)$. -/)]
noncomputable def evolveContinuumSppPropagation (gamma_spp L I0 : ℝ) : ℝ :=
  I0 * Real.exp (-gamma_spp * L)

/-- Normed 2D Anisotropic Tensor Gaussian Splat representing a sub-wavelength
Surface Plasmon Polariton (SPP) hotspot at a metal–dielectric or N-LIG graphene–vitrimer
interface, with longitudinal confinement width $\sigma_1 = \lambda_0 / n_{\mathrm{SPP}} > 0$
and normal evanescent skin-depth width $\sigma_2 = \lambda_0 / (n_{\mathrm{SPP}} \kappa_{\mathrm{ratio}}) > 0$. -/
@[blueprint "def:signals-ddf-spp-hotspot-tensor-splat"
  (title := "Sub-wavelength SPP hotspot NormedTensorGaussianSplat2D")
  (statement := /-- Construct a \texttt{NormedTensorGaussianSplat2D} for an SPP hotspot with
    $\sigma_1 = \lambda_0 / n_{\mathrm{SPP}}$ and $\sigma_2 = \lambda_0 / (n_{\mathrm{SPP}}\kappa_{\mathrm{ratio}})$. -/)]
noncomputable def sppHotspotTensorSplat
    (cx cy weight lam0 n_spp kappa_ratio : ℝ)
    (hw : 0 ≤ weight) (hlam : 0 < lam0) (hn : 0 < n_spp) (hκ : 0 < kappa_ratio)
    (θ : ℝ) : NormedTensorGaussianSplat2D :=
  { centerX := cx
    centerY := cy
    weight := weight
    weight_nonneg := hw
    sigma1 := lam0 / n_spp
    sigma1_pos := div_pos hlam hn
    sigma2 := lam0 / (n_spp * kappa_ratio)
    sigma2_pos := div_pos hlam (mul_pos hn hκ)
    orientationAngle := θ }

/-- **Splat-Free Continuum Surface Plasmon Polariton (SPP) Dispersion, $Gr_{\mathbb{C}}(2,4)$ Plücker Skin-Depth Duality, & Spatial Semigroup Theorem**:
Establishes the **splat-free continuum** mechanics of Surface Plasmon Polaritons at a
planar dielectric–conductor interface ($0 < \varepsilon_d < |\varepsilon_m|$):
1. **Strict Sub-Wavelength Momentum Enhancement Outside the Light Cone**:
   $$n_{\mathrm{SPP}}^2(\varepsilon_d, |\varepsilon_m|) - \varepsilon_d = \frac{\varepsilon_d^2}{|\varepsilon_m| - \varepsilon_d} > 0 \implies \varepsilon_d < n_{\mathrm{SPP}}^2(\varepsilon_d, |\varepsilon_m|),$$
   proving that the SPP wavevector $k_{\mathrm{SPP}} = k_0 n_{\mathrm{SPP}} > k_0\sqrt{\varepsilon_d}$
   cannot be excited on a flat interface without a prism, grating, or near-field momentum boost,
2. **Exact Normal Evanescent Decay Ratio**:
   $$\frac{n_{\mathrm{SPP}}^2 - \varepsilon_d}{n_{\mathrm{SPP}}^2 + |\varepsilon_m|} = \frac{\varepsilon_d^2}{|\varepsilon_m|^2},$$
   showing that the normal evanescent decay constants $\kappa_d, \kappa_m$ satisfy
   $\kappa_d / \kappa_m = \varepsilon_d / |\varepsilon_m| < 1$ (so the dielectric skin depth
   $\delta_d = 1/\kappa_d$ exceeds the metal skin depth $\delta_m = 1/\kappa_m$ by $|\varepsilon_m|/\varepsilon_d > 1$),
3. **Splat-Free $Gr_{\mathbb{C}}(2,4)$ Plücker Channel Ratio & Inverse Permittivity-Ratio Recovery**:
   For $\chi_{\mathrm{SPP}} = \operatorname{sppPermittivityContrast}(\varepsilon_d, |\varepsilon_m|) \in (0, 1)$
   and $M_{\mathrm{SPP}} = \operatorname{sppGr24Matrix}(\chi_{\mathrm{SPP}}, \theta)$,
   $$0 < \chi_{\mathrm{SPP}} < 1, \qquad
   \frac{|w_A^{\mathbb{C}}(M_{\mathrm{SPP}})|^2}{|w_B^{\mathbb{C}}(M_{\mathrm{SPP}})|^2}
   = \operatorname{reconstructSppPermittivityRatio}(\chi_{\mathrm{SPP}})
   = \frac{|\varepsilon_m|}{\varepsilon_d} > 1,$$
   $$|w_A^{\mathbb{C}}(M_{\mathrm{SPP}})|^2\,|w_B^{\mathbb{C}}(M_{\mathrm{SPP}})|^2
   = 1 - \chi_{\mathrm{SPP}}^2
   = \frac{4\,\varepsilon_d\,|\varepsilon_m|}{(|\varepsilon_m| + \varepsilon_d)^2} > 0,$$
4. **Splat-Free Continuum SPP Propagation Semigroup Identity & Additivity**:
   $$\operatorname{evolveContinuumSppPropagation}(\gamma_{\mathrm{SPP}}, 0, I_0) = I_0,$$
   $$\operatorname{evolveContinuumSppPropagation}\bigl(\gamma_{\mathrm{SPP}}, L_2, \operatorname{evolveContinuumSppPropagation}(\gamma_{\mathrm{SPP}}, L_1, I_0)\bigr)
   = \operatorname{evolveContinuumSppPropagation}(\gamma_{\mathrm{SPP}}, L_1 + L_2, I_0),$$
5. **Splat-Free Evanescent Bohm Quantum-Potential Enhancement in the Conductor**:
   For normal decay scale $\kappa_m = (|\varepsilon_m| / \varepsilon_d)\,\kappa_d$ with $\kappa_d > 0$ and $m > 0$,
   $$Q_{\mathrm{cont}}(m, \hbar, \kappa_m) = \left(\frac{|\varepsilon_m|}{\varepsilon_d}\right)^2 Q_{\mathrm{cont}}(m, \hbar, \kappa_d) \ge Q_{\mathrm{cont}}(m, \hbar, \kappa_d).$$ -/
@[blueprint "thm:signals-ddf-spp-continuum-gr24-semigroup"
  (title := "Splat-free continuum SPP dispersion, Gr_C(2,4) Pluecker skin-depth duality, and spatial semigroup theorem")
  (statement := /-- For $0 < \varepsilon_d < |\varepsilon_m|$, $\kappa_d > 0$, $m > 0$, and $\theta \in \mathbb R$:
    (1) $n_{\mathrm{SPP}}^2 - \varepsilon_d = \varepsilon_d^2 / (|\varepsilon_m| - \varepsilon_d) > 0$,
    (2) $(n_{\mathrm{SPP}}^2 - \varepsilon_d)/(n_{\mathrm{SPP}}^2 + |\varepsilon_m|) = \varepsilon_d^2 / |\varepsilon_m|^2$,
    (3) $0 < \chi_{\mathrm{SPP}} < 1$, $|w_A^{\mathbb C}(M_{\mathrm{SPP}})|^2 / |w_B^{\mathbb C}(M_{\mathrm{SPP}})|^2 = \operatorname{reconstructSppPermittivityRatio}(\chi_{\mathrm{SPP}}) = |\varepsilon_m|/\varepsilon_d$, and $|w_A^{\mathbb C}|^2|w_B^{\mathbb C}|^2 = 4\varepsilon_d|\varepsilon_m|/(|\varepsilon_m|+\varepsilon_d)^2$,
    (4) $\operatorname{evolveContinuumSppPropagation}$ satisfies identity at $L=0$ and semigroup additivity over $L_1+L_2$, and
    (5) $\operatorname{continuumBohmPotentialMode}(m,\hbar,(|\varepsilon_m|/\varepsilon_d)\kappa_d) = (|\varepsilon_m|/\varepsilon_d)^2 \operatorname{continuumBohmPotentialMode}(m,\hbar,\kappa_d)$. -/)
  (proof := /-- Clear $|\varepsilon_m|-\varepsilon_d>0$ and $|\varepsilon_m|+\varepsilon_d>0$ by field simplification,
    use `complexGr24ChannelMatrix_minors` for $M_{\mathrm{SPP}}$, and apply $\exp(a)\exp(b)=\exp(a+b)$
    for the spatial propagation semigroup. -/)]
theorem MovingSheath.sppContinuum_gr24_and_semigroup_identities
    {sub : DDFSubstrate} (_s : MovingSheath sub)
    (eps_d abs_eps_m gamma_spp L1 L2 I0 kappa_d m_boson hbar θ : ℝ)
    (heps_d : 0 < eps_d) (h_lt_m : eps_d < abs_eps_m) :
    let n_sq := sppEffectiveIndexSq eps_d abs_eps_m
    let chi := sppPermittivityContrast eps_d abs_eps_m
    let M_spp := sppGr24Matrix chi θ
    let kappa_m := (abs_eps_m / eps_d) * kappa_d
    n_sq - eps_d = eps_d ^ 2 / (abs_eps_m - eps_d) ∧
      eps_d < n_sq ∧
      (n_sq - eps_d) / (n_sq + abs_eps_m) = eps_d ^ 2 / abs_eps_m ^ 2 ∧
      0 < chi ∧
      chi < 1 ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_spp) /
          Complex.normSq (complexPluckerSinkAmplitudeB M_spp) =
        reconstructSppPermittivityRatio chi ∧
      reconstructSppPermittivityRatio chi = abs_eps_m / eps_d ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_spp) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_spp) =
        (4 * eps_d * abs_eps_m) / (abs_eps_m + eps_d) ^ 2 ∧
      evolveContinuumSppPropagation gamma_spp 0 I0 = I0 ∧
      evolveContinuumSppPropagation gamma_spp L2
          (evolveContinuumSppPropagation gamma_spp L1 I0) =
        evolveContinuumSppPropagation gamma_spp (L1 + L2) I0 ∧
      continuumBohmPotentialMode m_boson hbar kappa_m =
        (abs_eps_m / eps_d) ^ 2 * continuumBohmPotentialMode m_boson hbar kappa_d := by
  intro n_sq chi M_spp kappa_m
  have h_m_pos : 0 < abs_eps_m := lt_trans heps_d h_lt_m
  have h_diff_pos : 0 < abs_eps_m - eps_d := sub_pos.mpr h_lt_m
  have h_diff_ne : abs_eps_m - eps_d ≠ 0 := ne_of_gt h_diff_pos
  have h_sum_pos : 0 < abs_eps_m + eps_d := add_pos h_m_pos heps_d
  have h_sum_ne : abs_eps_m + eps_d ≠ 0 := ne_of_gt h_sum_pos
  have h_d_ne : eps_d ≠ 0 := ne_of_gt heps_d
  have h_m_ne : abs_eps_m ≠ 0 := ne_of_gt h_m_pos
  have h_nsq_sub : n_sq - eps_d = eps_d ^ 2 / (abs_eps_m - eps_d) := by
    dsimp [n_sq, sppEffectiveIndexSq]
    field_simp [h_diff_ne]
    ring
  have h_nsq_gt : eps_d < n_sq := by
    have h_pos : 0 < eps_d ^ 2 / (abs_eps_m - eps_d) :=
      div_pos (sq_pos_of_pos heps_d) h_diff_pos
    linarith [h_nsq_sub]
  have h_evan_ratio :
      (n_sq - eps_d) / (n_sq + abs_eps_m) = eps_d ^ 2 / abs_eps_m ^ 2 := by
    dsimp [n_sq, sppEffectiveIndexSq]
    field_simp [h_diff_ne, h_m_ne]
    ring
  have h_chi_pos : 0 < chi := by
    dsimp [chi, sppPermittivityContrast]
    exact div_pos h_diff_pos h_sum_pos
  have h_chi_lt_one : chi < 1 := by
    dsimp [chi, sppPermittivityContrast]
    rw [div_lt_iff₀ h_sum_pos]
    linarith
  have h1p : 0 ≤ 1 + chi := by linarith
  have h1m : 0 ≤ 1 - chi := by linarith
  have h_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + chi) * Real.cos θ) + Complex.I * ↑(Real.sqrt (1 + chi) * Real.sin θ))
    (↑(Real.sqrt (1 - chi) * Real.cos θ) - Complex.I * ↑(Real.sqrt (1 - chi) * Real.sin θ))
  have h_wA :
      Complex.normSq (complexPluckerSinkAmplitudeA M_spp) = 1 + chi := by
    dsimp [M_spp, sppGr24Matrix, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + chi)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 + chi := by rw [Real.sq_sqrt h1p, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB :
      Complex.normSq (complexPluckerSinkAmplitudeB M_spp) = 1 - chi := by
    dsimp [M_spp, sppGr24Matrix, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - chi)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 - chi := by rw [Real.sq_sqrt h1m, Real.cos_sq_add_sin_sq, mul_one]
  have h_plucker_ratio :
      Complex.normSq (complexPluckerSinkAmplitudeA M_spp) /
          Complex.normSq (complexPluckerSinkAmplitudeB M_spp) =
        reconstructSppPermittivityRatio chi := by
    rw [h_wA, h_wB]
    rfl
  have h_rec_ratio : reconstructSppPermittivityRatio chi = abs_eps_m / eps_d := by
    dsimp [reconstructSppPermittivityRatio, chi, sppPermittivityContrast]
    field_simp [h_sum_ne, h_d_ne]
    ring
  have h_plucker_prod :
      Complex.normSq (complexPluckerSinkAmplitudeA M_spp) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_spp) =
        (4 * eps_d * abs_eps_m) / (abs_eps_m + eps_d) ^ 2 := by
    rw [h_wA, h_wB]
    dsimp [chi, sppPermittivityContrast]
    field_simp [h_sum_ne]
    ring
  have h_prop_id : evolveContinuumSppPropagation gamma_spp 0 I0 = I0 := by
    unfold evolveContinuumSppPropagation
    simp
  have h_prop_semi :
      evolveContinuumSppPropagation gamma_spp L2
          (evolveContinuumSppPropagation gamma_spp L1 I0) =
        evolveContinuumSppPropagation gamma_spp (L1 + L2) I0 := by
    unfold evolveContinuumSppPropagation
    rw [mul_assoc, ← Real.exp_add]
    congr 2
    ring
  have h_bohm_scale :
      continuumBohmPotentialMode m_boson hbar kappa_m =
        (abs_eps_m / eps_d) ^ 2 * continuumBohmPotentialMode m_boson hbar kappa_d := by
    dsimp [kappa_m, continuumBohmPotentialMode]
    ring
  exact ⟨h_nsq_sub, h_nsq_gt, h_evan_ratio, h_chi_pos, h_chi_lt_one,
    h_plucker_ratio, h_rec_ratio, h_plucker_prod, h_prop_id, h_prop_semi, h_bohm_scale⟩

/-- **With Normed Tensor Gaussian Splats: Sub-Wavelength SPP Hotspot Confinement, Bohm Quantum Pressure Enhancement, & Ohmic-Thermal Splat Semigroup**:
For an SPP hotspot `splat_spp = sppHotspotTensorSplat cx cy weight lam0 n_spp kappa_ratio hw hlam hn hκ θ`
with $n_{\mathrm{SPP}} \ge 1$ and $\kappa_{\mathrm{ratio}} = |\varepsilon_m|/\varepsilon_d \ge 1$:
1. **Exact Sub-Wavelength Covariance Determinant Compression**:
   $$\det\Sigma_{\mathrm{SPP}} = \frac{\lambda_0^4}{n_{\mathrm{SPP}}^4\,\kappa_{\mathrm{ratio}}^2} \le \lambda_0^4,$$
2. **Exact Plasmonic Hotspot Peak Normalization Enhancement**:
   $$\mathcal{N}(\Sigma_{\mathrm{SPP}}) = \frac{n_{\mathrm{SPP}}^2\,\kappa_{\mathrm{ratio}}}{2\pi\,\lambda_0^2},$$
3. **Exact Hotspot Core Bohm Quantum Potential & Sub-Wavelength Amplification**:
   $$Q_{\mathrm{core}}(\Sigma_{\mathrm{SPP}}) = \frac{\hbar^2\,n_{\mathrm{SPP}}^2\,(1 + \kappa_{\mathrm{ratio}}^2)}{4 m\,\lambda_0^2} \ge \frac{\hbar^2}{2 m\,\lambda_0^2},$$
4. **Normal-to-Longitudinal Madelung Quantum Pressure Anisotropy**:
   $$\Pi_{22}^{\mathrm{SPP}}(x,y) = \kappa_{\mathrm{ratio}}^2\,\Pi_{11}^{\mathrm{SPP}}(x,y),$$
5. **Ohmic-Thermal Splat Evolution Semigroup Identity, Additivity, & Monotonic Bohm Relaxation**:
   Under Ohmic-thermal diffusion $\mathcal{E}(\alpha_1, \alpha_2, \Delta t)$ with $\alpha_1, \alpha_2, \Delta t_1, \Delta t_2 \ge 0$,
   $\mathcal{E}(0)(\Sigma_{\mathrm{SPP}}) = \Sigma_{\mathrm{SPP}}$,
   $\mathcal{E}(\Delta t_2)\bigl(\mathcal{E}(\Delta t_1)(\Sigma_{\mathrm{SPP}})\bigr) = \mathcal{E}(\Delta t_1 + \Delta t_2)(\Sigma_{\mathrm{SPP}})$,
   and $Q_{\mathrm{core}}\bigl(\mathcal{E}(\Delta t_1)(\Sigma_{\mathrm{SPP}})\bigr) \le Q_{\mathrm{core}}(\Sigma_{\mathrm{SPP}})$. -/
@[blueprint "thm:signals-ddf-spp-tensor-splat-identities"
  (title := "Sub-wavelength SPP hotspot NormedTensorGaussianSplat2D confinement, Bohm pressure enhancement, and Ohmic-thermal semigroup theorem")
  (statement := /-- For \texttt{splat\_spp = sppHotspotTensorSplat cx cy weight lam0 n\_spp kappa\_ratio hw hlam hn hκ θ}
    with $n_{\mathrm{SPP}}\ge 1$, $\kappa_{\mathrm{ratio}}\ge 1$, $m>0$, and $\alpha_1,\alpha_2,\Delta t_1,\Delta t_2\ge 0$:
    (1) $\operatorname{splat\_spp}.\mathrm{covDet} = \lambda_0^4 / (n_{\mathrm{SPP}}^4 \kappa_{\mathrm{ratio}}^2)$,
    (2) $\operatorname{splat\_spp}.\mathrm{normFactor} = n_{\mathrm{SPP}}^2 \kappa_{\mathrm{ratio}} / (2\pi\lambda_0^2)$,
    (3) $\operatorname{splat\_spp}.\operatorname{coreBohmPotential}\;m\;\hbar = \frac{\hbar^2 n_{\mathrm{SPP}}^2(1+\kappa_{\mathrm{ratio}}^2)}{4m\lambda_0^2} \ge \frac{\hbar^2}{2m\lambda_0^2}$,
    (4) $\operatorname{splat\_spp}.\operatorname{quantumPressurePrincipal2}\;m\;\hbar\;x\;y = \kappa_{\mathrm{ratio}}^2\,\operatorname{splat\_spp}.\operatorname{quantumPressurePrincipal1}\;m\;\hbar\;x\;y$, and
    (5) $\operatorname{splat\_spp}.\operatorname{evolveThermal}$ obeys identity at $\Delta t=0$, semigroup additivity over $\Delta t_1+\Delta t_2$, and monotonic core Bohm potential relaxation. -/)
  (proof := /-- Expand $\sigma_1=\lambda_0/n_{\mathrm{SPP}}$ and $\sigma_2=\lambda_0/(n_{\mathrm{SPP}}\kappa_{\mathrm{ratio}})$,
    use $n_{\mathrm{SPP}}^2\ge 1$ and $1+\kappa_{\mathrm{ratio}}^2\ge 2$, and apply \texttt{evolveThermal\_semigroup\_and\_bohm\_decay}. -/)]
theorem MovingSheath.sppTensorSplat_and_thermal_identities
    {sub : DDFSubstrate} (_s : MovingSheath sub)
    (cx cy weight lam0 n_spp kappa_ratio alpha1 alpha2 dt1 dt2 m_boson hbar θ x y : ℝ)
    (hw : 0 ≤ weight) (hlam : 0 < lam0) (hn_ge : 1 ≤ n_spp) (hκ_ge : 1 ≤ kappa_ratio)
    (h_a1 : 0 ≤ alpha1) (h_a2 : 0 ≤ alpha2)
    (h_dt1 : 0 ≤ dt1) (h_dt2 : 0 ≤ dt2) (hm : 0 < m_boson) :
    let hn : 0 < n_spp := lt_of_lt_of_le zero_lt_one hn_ge
    let hκ : 0 < kappa_ratio := lt_of_lt_of_le zero_lt_one hκ_ge
    let splat_spp := sppHotspotTensorSplat cx cy weight lam0 n_spp kappa_ratio hw hlam hn hκ θ
    let step0 := splat_spp.evolveThermal alpha1 alpha2 0 h_a1 h_a2 le_rfl
    let step1 := splat_spp.evolveThermal alpha1 alpha2 dt1 h_a1 h_a2 h_dt1
    let step12 := step1.evolveThermal alpha1 alpha2 dt2 h_a1 h_a2 h_dt2
    let step_sum := splat_spp.evolveThermal alpha1 alpha2 (dt1 + dt2) h_a1 h_a2 (add_nonneg h_dt1 h_dt2)
    splat_spp.covDet = lam0 ^ 4 / (n_spp ^ 4 * kappa_ratio ^ 2) ∧
      splat_spp.normFactor = (n_spp ^ 2 * kappa_ratio) / (2 * Real.pi * lam0 ^ 2) ∧
      splat_spp.coreBohmPotential m_boson hbar =
        (hbar ^ 2 * n_spp ^ 2 * (1 + kappa_ratio ^ 2)) / (4 * m_boson * lam0 ^ 2) ∧
      hbar ^ 2 / (2 * m_boson * lam0 ^ 2) ≤ splat_spp.coreBohmPotential m_boson hbar ∧
      splat_spp.quantumPressurePrincipal2 m_boson hbar x y =
        kappa_ratio ^ 2 * splat_spp.quantumPressurePrincipal1 m_boson hbar x y ∧
      step0 = splat_spp ∧
      step12 = step_sum ∧
      step1.coreBohmPotential m_boson hbar ≤ splat_spp.coreBohmPotential m_boson hbar := by
  intro hn hκ splat_spp step0 step1 step12 step_sum
  have hlam_ne : lam0 ≠ 0 := ne_of_gt hlam
  have hn_ne : n_spp ≠ 0 := ne_of_gt hn
  have hκ_ne : kappa_ratio ≠ 0 := ne_of_gt hκ
  have hpi_ne : Real.pi ≠ 0 := ne_of_gt Real.pi_pos
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have h_det : splat_spp.covDet = lam0 ^ 4 / (n_spp ^ 4 * kappa_ratio ^ 2) := by
    dsimp [splat_spp, sppHotspotTensorSplat, NormedTensorGaussianSplat2D.covDet]
    field_simp [hlam_ne, hn_ne, hκ_ne]
  have h_norm : splat_spp.normFactor = (n_spp ^ 2 * kappa_ratio) / (2 * Real.pi * lam0 ^ 2) := by
    dsimp [splat_spp, sppHotspotTensorSplat, NormedTensorGaussianSplat2D.normFactor]
    field_simp [hlam_ne, hn_ne, hκ_ne, hpi_ne]
  have h_bohm :
      splat_spp.coreBohmPotential m_boson hbar =
        (hbar ^ 2 * n_spp ^ 2 * (1 + kappa_ratio ^ 2)) / (4 * m_boson * lam0 ^ 2) := by
    dsimp [splat_spp, sppHotspotTensorSplat, NormedTensorGaussianSplat2D.coreBohmPotential]
    field_simp [hlam_ne, hn_ne, hκ_ne, hm_ne]
  have h_bohm_ge :
      hbar ^ 2 / (2 * m_boson * lam0 ^ 2) ≤ splat_spp.coreBohmPotential m_boson hbar := by
    rw [h_bohm]
    have hn_sq_ge : 1 ≤ n_spp ^ 2 := by nlinarith
    have hκ_sq_ge : 1 ≤ kappa_ratio ^ 2 := by nlinarith
    have h_prod_ge : 2 ≤ n_spp ^ 2 * (1 + kappa_ratio ^ 2) := by nlinarith
    have h_num_le :
        2 * hbar ^ 2 ≤ hbar ^ 2 * (n_spp ^ 2 * (1 + kappa_ratio ^ 2)) := by
      have h_hbar_sq : 0 ≤ hbar ^ 2 := sq_nonneg hbar
      nlinarith
    have h_lhs :
        hbar ^ 2 / (2 * m_boson * lam0 ^ 2) =
          (2 * hbar ^ 2) / (4 * m_boson * lam0 ^ 2) := by
      field_simp [hm_ne, hlam_ne]
      ring
    rw [h_lhs]
    have h_rhs :
        (hbar ^ 2 * n_spp ^ 2 * (1 + kappa_ratio ^ 2)) / (4 * m_boson * lam0 ^ 2) =
          (hbar ^ 2 * (n_spp ^ 2 * (1 + kappa_ratio ^ 2))) / (4 * m_boson * lam0 ^ 2) := by
      ring
    rw [h_rhs]
    exact div_le_div_of_nonneg_right h_num_le (by positivity)
  have h_qp_ratio :
      splat_spp.quantumPressurePrincipal2 m_boson hbar x y =
        kappa_ratio ^ 2 * splat_spp.quantumPressurePrincipal1 m_boson hbar x y := by
    dsimp [splat_spp, sppHotspotTensorSplat,
      NormedTensorGaussianSplat2D.quantumPressurePrincipal1,
      NormedTensorGaussianSplat2D.quantumPressurePrincipal2]
    field_simp [hlam_ne, hn_ne, hκ_ne, hm_ne]
  have h_semi :=
    NormedTensorGaussianSplat2D.evolveThermal_semigroup_and_bohm_decay
      splat_spp alpha1 alpha2 dt1 dt2 m_boson hbar h_a1 h_a2 h_dt1 h_dt2 hm
  exact ⟨h_det, h_norm, h_bohm, h_bohm_ge, h_qp_ratio,
    h_semi.1, h_semi.2.1, h_semi.2.2.2⟩

/-! ## Anti-Amplituhedron Destructive Cancellation, Low-Symmetry Shear Polaritons, & 't Hooft–Susskind–DDF Holographic Principle (With and Without Splats) -/

/-- Complex Grassmannian $Gr_{\mathbb{C}}(2,4)$ **"Anti-Amplituhedron" destructive phase-cancellation matrix**
with opposite-phase channel amplitudes $z_1 = +A$ and $z_2 = -A$ outside the positive
Grassmannian $Gr_{\ge 0}(2,4)$ (`docs/anti-fire-cannon-review.md`):
while each individual uncrossed channel carries positive energy $|w_A^{\mathbb{C}}|^2 = A^2$
and $|w_B^{\mathbb{C}}|^2 = A^2$, their coherent crossing sum vanishes identically:
$w_A^{\mathbb{C}} + w_B^{\mathbb{C}} = \Delta_{02}^{\mathbb{C}}\,\Delta_{13}^{\mathbb{C}} = 0$. -/
@[blueprint "def:signals-ddf-anti-amplituhedron-gr24-matrix"
  (title := "Complex Gr_C(2,4) Anti-Amplituhedron destructive phase-cancellation matrix")
  (statement := /-- Define $\operatorname{antiAmplituhedronGr24Matrix}(A)
    = \operatorname{complexGr24ChannelMatrix}(A, -A)$. -/)]
def antiAmplituhedronGr24Matrix (amplitude : ℝ) : Matrix (Fin 2) (Fin 4) ℂ :=
  complexGr24ChannelMatrix (↑amplitude) (-↑amplitude)

/-- Off-diagonal dielectric shear-polariton coupling
$\varepsilon_{xy}(\varepsilon_1, \varepsilon_2, \phi) = (\varepsilon_1 - \varepsilon_2)\,\sin\phi\,\cos\phi$
in a low-symmetry monoclinic/trigonal phonon-polaritonic crystal (e.g., $\alpha$-quartz or
$\beta\text{-Ga}_2\text{O}_3$; Galiffi et al., 2023, `arXiv:2312.06805`). -/
@[blueprint "def:signals-ddf-low-symmetry-shear-coupling"
  (title := "Low-symmetry phonon-polariton dielectric shear coupling ε_xy = (ε_1 - ε_2) sin φ cos φ")
  (statement := /-- Define $\operatorname{lowSymmetryShearCoupling}(\varepsilon_1,\varepsilon_2,\phi)
    = (\varepsilon_1 - \varepsilon_2)\,\sin\phi\,\cos\phi$. -/)]
noncomputable def lowSymmetryShearCoupling (eps1 eps2 shearAngle : ℝ) : ℝ :=
  (eps1 - eps2) * Real.sin shearAngle * Real.cos shearAngle

/-- 2D holographic screen area $A_H = 4\pi r_H^2$ of a DDF `RiverExterior` acoustic
event horizon $r_H = \frac{2 G_\phi M}{c^2}$. -/
@[blueprint "def:signals-ddf-horizon-area"
  (title := "DDF acoustic horizon 2D holographic screen area A_H = 4π r_H²")
  (statement := /-- Define $re.\mathrm{horizonArea} = 4\pi\,re.\mathrm{horizonRadius}^2$. -/)]
noncomputable def RiverExterior.horizonArea {sub : DDFSubstrate}
    (re : RiverExterior sub) : ℝ :=
  4 * Real.pi * re.horizonRadius ^ 2

/-- 't Hooft (1993) / Susskind (1995) / Bekenstein–Hawking holographic horizon entropy
$S_{\mathrm{BH}} = \frac{k_B\,A_H}{4\,\ell_P^2} = \frac{\pi\,k_B\,r_H^2}{\ell_P^2}$
on a DDF `RiverExterior` acoustic horizon for Planck length $\ell_P > 0$. -/
@[blueprint "def:signals-ddf-bekenstein-hawking-entropy"
  (title := "'t Hooft-Susskind-Bekenstein-Hawking holographic horizon entropy S_BH = k_B A_H / (4 ℓ_P²)")
  (statement := /-- Define $re.\mathrm{bekensteinHawkingEntropy}\;k_B\;\ell_P
    = k_B \cdot re.\mathrm{horizonArea} / (4\ell_P^2)$. -/)]
noncomputable def RiverExterior.bekensteinHawkingEntropy {sub : DDFSubstrate}
    (re : RiverExterior sub) (k_B l_planck : ℝ) : ℝ :=
  k_B * re.horizonArea / (4 * l_planck ^ 2)

/-- Acoustic horizon surface gravity $\kappa_H = \frac{c^2}{2\,r_H} = \frac{G_\phi M}{r_H^2}$
of a DDF `RiverExterior` flow. -/
@[blueprint "def:signals-ddf-horizon-surface-gravity"
  (title := "DDF acoustic horizon surface gravity κ_H = c² / (2 r_H)")
  (statement := /-- Define $re.\mathrm{horizonSurfaceGravity} = sub.c^2 / (2\cdot re.\mathrm{horizonRadius})$. -/)]
noncomputable def RiverExterior.horizonSurfaceGravity {sub : DDFSubstrate}
    (re : RiverExterior sub) : ℝ :=
  sub.c ^ 2 / (2 * re.horizonRadius)

/-- Dimensionless radial river inflow speed ratio $\beta_\phi(r) = \sqrt{r_H / r}$
for $r \ge r_H$ in a DDF `RiverExterior` geometry. -/
@[blueprint "def:signals-ddf-river-inflow-beta"
  (title := "Dimensionless DDF radial river inflow speed ratio β_ϕ(r) = √(r_H / r)")
  (statement := /-- Define $re.\mathrm{inflowBeta}(r) = \sqrt{re.\mathrm{horizonRadius} / r}$. -/)]
noncomputable def RiverExterior.inflowBeta {sub : DDFSubstrate}
    (re : RiverExterior sub) (r : ℝ) : ℝ :=
  Real.sqrt (re.horizonRadius / r)

/-- Isotropic Planck-pixelated `NormedTensorGaussianSplat2D` tile on the 2D holographic
horizon screen with principal widths $\sigma_1 = \sigma_2 = \ell_P > 0$. -/
@[blueprint "def:signals-ddf-holographic-planck-splat"
  (title := "Planck-scale holographic screen NormedTensorGaussianSplat2D tile")
  (statement := /-- Construct a Planck-scale \texttt{NormedTensorGaussianSplat2D} with
    $\sigma_1 = \sigma_2 = \ell_P > 0$. -/)]
noncomputable def holographicPlanckSplat
    (cx cy weight l_planck : ℝ) (hw : 0 ≤ weight) (hlp : 0 < l_planck) (θ : ℝ) :
    NormedTensorGaussianSplat2D :=
  { centerX := cx
    centerY := cy
    weight := weight
    weight_nonneg := hw
    sigma1 := l_planck
    sigma1_pos := hlp
    sigma2 := l_planck
    sigma2_pos := hlp
    orientationAngle := θ }

/-- **Anti-Amplituhedron Destructive Cancellation, Low-Symmetry Shear Polaritons, & 't Hooft–Susskind–DDF Holographic Principle Theorem (With and Without Splats)**:
1. **Anti-Amplituhedron Destructive Phase Cancellation on $Gr_{\mathbb{C}}(2,4)$**:
   For $M_{\mathrm{anti}} = \operatorname{antiAmplituhedronGr24Matrix}(A)$,
   $$w_A^{\mathbb{C}}(M_{\mathrm{anti}}) = A, \quad w_B^{\mathbb{C}}(M_{\mathrm{anti}}) = -A, \quad
   \Delta_{02}^{\mathbb{C}}(M_{\mathrm{anti}})\,\Delta_{13}^{\mathbb{C}}(M_{\mathrm{anti}}) = w_A^{\mathbb{C}}(M_{\mathrm{anti}}) + w_B^{\mathbb{C}}(M_{\mathrm{anti}}) = 0,$$
2. **Low-Symmetry Shear-Polariton Symmetry Breaking**:
   $\operatorname{lowSymmetryShearCoupling}(\varepsilon, \varepsilon, \phi) = 0$ and
   $\operatorname{lowSymmetryShearCoupling}(\varepsilon_1, \varepsilon_2, 0) = 0$,
3. **'t Hooft–Susskind Holographic Area-Entropy Law & Gauss–Smarr Bulk Mass Recovery**:
   For `re : RiverExterior sub` with $k_B > 0$ and $\ell_P > 0$,
   $$re.\mathrm{bekensteinHawkingEntropy}\;k_B\;\ell_P = \frac{\pi\,k_B\,re.\mathrm{horizonRadius}^2}{\ell_P^2} > 0,$$
   $$\frac{re.\mathrm{horizonSurfaceGravity} \cdot re.\mathrm{horizonArea}}{4\pi\,re.G_\phi} = re.\mathrm{sourceMass},$$
   proving that the 2D boundary integral of $\kappa_H$ over the holographic horizon screen $A_H$
   recovers the exact 3D bulk gravitating mass $M$,
4. **Splat-Free Continuum $Gr_{\mathbb{C}}(2,4)$ Holographic Redshift / Lapse Duality**:
   For any exterior radius $r > r_H$, let $\beta_r = re.\mathrm{inflowBeta}(r) \in (0, 1)$ and
   $M_{\mathrm{holo}}(r) = \operatorname{ddfThermalGr24Matrix}(\beta_r, \theta)$. Then the uncrossed
   $Gr_{\mathbb{C}}(2,4)$ Plücker channel product equals the exact Painlevé–Gullstrand / Schwarzschild
   gravitational redshift lapse factor $g_{00}(r) = 1 - r_H / r$:
   $$|w_A^{\mathbb{C}}(M_{\mathrm{holo}}(r))|^2\,|w_B^{\mathbb{C}}(M_{\mathrm{holo}}(r))|^2 = 1 - \frac{re.\mathrm{horizonRadius}}{r} > 0,$$
5. **With Normed Tensor Gaussian Splats: Planck-Pixelated Holographic Screen & UV Bohm Cutoff**:
   For `splat_p = holographicPlanckSplat cx cy weight l_planck hw hlp θ` with $m > 0$,
   $$\det\Sigma_{\mathrm{Planck}} = \ell_P^4, \qquad
   Q_{\mathrm{core}}(\Sigma_{\mathrm{Planck}}) = \frac{\hbar^2}{2 m\,\ell_P^2}, \qquad
   re.\mathrm{horizonArea} = 4\,\ell_P^2\,\frac{re.\mathrm{bekensteinHawkingEntropy}\;k_B\;\ell_P}{k_B}.$$ -/
@[blueprint "thm:signals-ddf-holographic-gr24-and-anti-amplituhedron"
  (title := "'t Hooft-Susskind-DDF holographic horizon duality, Gr_C(2,4) lapse law, and Anti-Amplituhedron cancellation theorem (with and without splats)")
  (statement := /-- For \texttt{re : RiverExterior sub}, $r > re.\mathrm{horizonRadius}$, $k_B>0$, $\ell_P>0$, $m>0$, and $\theta\in\mathbb R$:
    (1) $w_A^{\mathbb C}(\operatorname{antiAmplituhedronGr24Matrix}(A)) + w_B^{\mathbb C}(\operatorname{antiAmplituhedronGr24Matrix}(A)) = 0$ and $\Delta_{02}^{\mathbb C}\Delta_{13}^{\mathbb C} = 0$,
    (2) $\operatorname{lowSymmetryShearCoupling}(\varepsilon,\varepsilon,\phi) = 0$,
    (3) $re.\mathrm{bekensteinHawkingEntropy}\;k_B\;\ell_P = \pi k_B\,re.\mathrm{horizonRadius}^2/\ell_P^2 > 0$ and $(re.\mathrm{horizonSurfaceGravity}\cdot re.\mathrm{horizonArea})/(4\pi\,re.G_\phi) = re.\mathrm{sourceMass}$,
    (4) $|w_A^{\mathbb C}(M_{\mathrm{holo}}(r))|^2\,|w_B^{\mathbb C}(M_{\mathrm{holo}}(r))|^2 = 1 - re.\mathrm{horizonRadius}/r > 0$, and
    (5) $\operatorname{splat\_p}.\mathrm{covDet} = \ell_P^4$, $\operatorname{splat\_p}.\operatorname{coreBohmPotential}\;m\;\hbar = \hbar^2/(2m\ell_P^2)$, and $re.\mathrm{horizonArea} = 4\ell_P^2(re.\mathrm{bekensteinHawkingEntropy}\;k_B\;\ell_P / k_B)$. -/)
  (proof := /-- Use `complexGr24ChannelMatrix_minors` for `antiAmplituhedronGr24Matrix` and `M_holo(r)`,
    clear $r_H = 2 G_\phi M / c^2 > 0$ for the Gauss-Smarr identity, and expand `holographicPlanckSplat`. -/)]
theorem RiverExterior.holographic_gr24_ddf_and_antiAmplituhedron_identities
    {sub : DDFSubstrate} (re : RiverExterior sub)
    (A eps1 eps2 φ r k_B l_planck cx cy weight m_boson hbar θ : ℝ)
    (hr_gt : re.horizonRadius < r) (hkB : 0 < k_B) (hlp : 0 < l_planck)
    (hw : 0 ≤ weight) (hm : 0 < m_boson) :
    let M_anti := antiAmplituhedronGr24Matrix A
    let beta_r := re.inflowBeta r
    let M_holo := ddfThermalGr24Matrix beta_r θ
    let splat_p := holographicPlanckSplat cx cy weight l_planck hw hlp θ
    complexPluckerSinkAmplitudeA M_anti = (↑A : ℂ) ∧
      complexPluckerSinkAmplitudeB M_anti = -(↑A : ℂ) ∧
      Signals.Geometry.complexTwoRowMinor M_anti 0 2 *
          Signals.Geometry.complexTwoRowMinor M_anti 1 3 = 0 ∧
      lowSymmetryShearCoupling eps1 eps1 φ = 0 ∧
      lowSymmetryShearCoupling eps1 eps2 0 = 0 ∧
      re.bekensteinHawkingEntropy k_B l_planck =
        Real.pi * k_B * re.horizonRadius ^ 2 / l_planck ^ 2 ∧
      0 < re.bekensteinHawkingEntropy k_B l_planck ∧
      (re.horizonSurfaceGravity * re.horizonArea) / (4 * Real.pi * re.G_phi) =
        re.sourceMass ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_holo) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_holo) =
        1 - re.horizonRadius / r ∧
      0 < Complex.normSq (complexPluckerSinkAmplitudeA M_holo) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_holo) ∧
      splat_p.covDet = l_planck ^ 4 ∧
      splat_p.coreBohmPotential m_boson hbar =
        hbar ^ 2 / (2 * m_boson * l_planck ^ 2) ∧
      re.horizonArea =
        4 * l_planck ^ 2 * (re.bekensteinHawkingEntropy k_B l_planck / k_B) := by
  intro M_anti beta_r M_holo splat_p
  have h_anti_minors := complexGr24ChannelMatrix_minors (↑A : ℂ) (-(↑A : ℂ))
  have h_anti_A : complexPluckerSinkAmplitudeA M_anti = (↑A : ℂ) := by
    dsimp [M_anti, antiAmplituhedronGr24Matrix, complexPluckerSinkAmplitudeA]
    exact h_anti_minors.1
  have h_anti_B : complexPluckerSinkAmplitudeB M_anti = -(↑A : ℂ) := by
    dsimp [M_anti, antiAmplituhedronGr24Matrix, complexPluckerSinkAmplitudeB]
    exact h_anti_minors.2.1
  have h_anti_cross :
      Signals.Geometry.complexTwoRowMinor M_anti 0 2 *
          Signals.Geometry.complexTwoRowMinor M_anti 1 3 = 0 := by
    dsimp [M_anti, antiAmplituhedronGr24Matrix]
    rw [h_anti_minors.2.2]
    ring
  have h_shear_iso : lowSymmetryShearCoupling eps1 eps1 φ = 0 := by
    unfold lowSymmetryShearCoupling
    ring
  have h_shear_zero : lowSymmetryShearCoupling eps1 eps2 0 = 0 := by
    unfold lowSymmetryShearCoupling
    simp
  have hrH_pos : 0 < re.horizonRadius := re.horizonRadius_pos
  have hrH_ne : re.horizonRadius ≠ 0 := ne_of_gt hrH_pos
  have hr_pos : 0 < r := lt_trans hrH_pos hr_gt
  have hr_ne : r ≠ 0 := ne_of_gt hr_pos
  have hlp_ne : l_planck ≠ 0 := ne_of_gt hlp
  have hkB_ne : k_B ≠ 0 := ne_of_gt hkB
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  have hpi_ne : Real.pi ≠ 0 := ne_of_gt hpi_pos
  have hG_pos : 0 < re.G_phi := re.G_phi_pos
  have hG_ne : re.G_phi ≠ 0 := ne_of_gt hG_pos
  have hc_pos : 0 < sub.c := sub.c_pos
  have hc_ne : sub.c ≠ 0 := ne_of_gt hc_pos
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have h_bh_eq :
      re.bekensteinHawkingEntropy k_B l_planck =
        Real.pi * k_B * re.horizonRadius ^ 2 / l_planck ^ 2 := by
    unfold RiverExterior.bekensteinHawkingEntropy RiverExterior.horizonArea
    field_simp [hlp_ne]
  have h_bh_pos : 0 < re.bekensteinHawkingEntropy k_B l_planck := by
    rw [h_bh_eq]
    positivity
  have h_smarr :
      (re.horizonSurfaceGravity * re.horizonArea) / (4 * Real.pi * re.G_phi) =
        re.sourceMass := by
    unfold RiverExterior.horizonSurfaceGravity RiverExterior.horizonArea
      RiverExterior.horizonRadius
    field_simp [hc_ne, hpi_ne, hG_ne]
  have h_ratio_pos : 0 < re.horizonRadius / r := div_pos hrH_pos hr_pos
  have h_ratio_lt_one : re.horizonRadius / r < 1 := (div_lt_one hr_pos).mpr hr_gt
  have h_beta_pos : 0 < beta_r := Real.sqrt_pos.mpr h_ratio_pos
  have h_beta_sq : beta_r ^ 2 = re.horizonRadius / r :=
    Real.sq_sqrt (le_of_lt h_ratio_pos)
  have h_beta_lt_one : beta_r < 1 := by nlinarith
  have h1p : 0 ≤ 1 + beta_r := by linarith
  have h1m : 0 ≤ 1 - beta_r := by linarith
  have h_holo_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + beta_r) * Real.cos θ) + Complex.I * ↑(Real.sqrt (1 + beta_r) * Real.sin θ))
    (↑(Real.sqrt (1 - beta_r) * Real.cos θ) - Complex.I * ↑(Real.sqrt (1 - beta_r) * Real.sin θ))
  have h_wA : Complex.normSq (complexPluckerSinkAmplitudeA M_holo) = 1 + beta_r := by
    dsimp [M_holo, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_holo_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + beta_r)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 + beta_r := by rw [Real.sq_sqrt h1p, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB : Complex.normSq (complexPluckerSinkAmplitudeB M_holo) = 1 - beta_r := by
    dsimp [M_holo, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_holo_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - beta_r)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 - beta_r := by rw [Real.sq_sqrt h1m, Real.cos_sq_add_sin_sq, mul_one]
  have h_lapse :
      Complex.normSq (complexPluckerSinkAmplitudeA M_holo) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_holo) =
        1 - re.horizonRadius / r := by
    rw [h_wA, h_wB]
    calc
      (1 + beta_r) * (1 - beta_r) = 1 - beta_r ^ 2 := by ring
      _ = 1 - re.horizonRadius / r := by rw [h_beta_sq]
  have h_lapse_pos :
      0 < Complex.normSq (complexPluckerSinkAmplitudeA M_holo) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_holo) := by
    rw [h_lapse]
    linarith
  have h_p_det : splat_p.covDet = l_planck ^ 4 := by
    dsimp [splat_p, holographicPlanckSplat, NormedTensorGaussianSplat2D.covDet]
    ring
  have h_p_bohm :
      splat_p.coreBohmPotential m_boson hbar =
        hbar ^ 2 / (2 * m_boson * l_planck ^ 2) := by
    dsimp [splat_p, holographicPlanckSplat, NormedTensorGaussianSplat2D.coreBohmPotential]
    field_simp [hlp_ne, hm_ne]
    ring
  have h_area_splats :
      re.horizonArea =
        4 * l_planck ^ 2 * (re.bekensteinHawkingEntropy k_B l_planck / k_B) := by
    unfold RiverExterior.bekensteinHawkingEntropy
    field_simp [hlp_ne, hkB_ne]
  exact ⟨h_anti_A, h_anti_B, h_anti_cross, h_shear_iso, h_shear_zero,
    h_bh_eq, h_bh_pos, h_smarr, h_lapse, h_lapse_pos,
    h_p_det, h_p_bohm, h_area_splats⟩

/-- Symplectic Second-Harmonic OPA Squeezed `NormedTensorGaussianSplat2D`
with amplified principal width $\sigma_1 = \sigma_0\,\exp(r_{\mathrm{sq}})$ and
squeezed principal width $\sigma_2 = \sigma_0\,\exp(-r_{\mathrm{sq}})$
(modeling the phase-sensitive SHG resonant ring OPA of Dean et al., 2025,
`10.1038/s41586-025-09959-z`, and the SQG parametric optical gate). -/
@[blueprint "def:signals-ddf-opa-squeezed-tensor-splat"
  (title := "Second-harmonic OPA squeezed NormedTensorGaussianSplat2D")
  (statement := /-- Construct a \texttt{NormedTensorGaussianSplat2D} with
    $\sigma_1 = \sigma_0\exp(r_{\mathrm{sq}})$ and $\sigma_2 = \sigma_0\exp(-r_{\mathrm{sq}})$. -/)]
noncomputable def opaSqueezedTensorSplat
    (cx cy weight sigma0 r_sq : ℝ) (hw : 0 ≤ weight) (hs0 : 0 < sigma0) (θ : ℝ) :
    NormedTensorGaussianSplat2D :=
  { centerX := cx
    centerY := cy
    weight := weight
    weight_nonneg := hw
    sigma1 := sigma0 * Real.exp r_sq
    sigma1_pos := mul_pos hs0 (Real.exp_pos r_sq)
    sigma2 := sigma0 * Real.exp (-r_sq)
    sigma2_pos := mul_pos hs0 (Real.exp_pos (-r_sq))
    orientationAngle := θ }

/-- **Second-Harmonic OPA Symplectic Squeezing & Bohm Quantum-Potential Barrier Theorem (With and Without Splats)**:
For base width $\sigma_0 > 0$, squeeze factor $r_{\mathrm{sq}} \ge 0$, and boson mass $m > 0$:
1. **Without Splats (Continuum Squeezed Mode Bohm Amplification)**:
   $$Q_{\mathrm{cont}}\bigl(m, \hbar, \kappa_0\,\exp(r_{\mathrm{sq}})\bigr) = \exp(2 r_{\mathrm{sq}})\,Q_{\mathrm{cont}}(m, \hbar, \kappa_0) \ge Q_{\mathrm{cont}}(m, \hbar, \kappa_0),$$
2. **With Normed Tensor Gaussian Splats (`opaSqueezedTensorSplat`) — Symplectic Determinant & Peak Invariance**:
   $$\det\Sigma_{\mathrm{OPA}} = \sigma_0^4, \qquad \mathcal{N}(\Sigma_{\mathrm{OPA}}) = \frac{1}{2\pi\,\sigma_0^2},$$
   showing that degenerate $\chi^{(2)}$ OPA squeezing is an exact symplectic Anosov
   transformation (`anosovHyperbolicMatrix`) that preserves phase-space area,
3. **With Normed Tensor Gaussian Splats — Parametric Bohm Quantum-Potential Barrier Enhancement**:
   $$Q_{\mathrm{core}}(\Sigma_{\mathrm{OPA}}) = \frac{\hbar^2\,\bigl(\exp(2 r_{\mathrm{sq}}) + \exp(-2 r_{\mathrm{sq}})\bigr)}{4 m\,\sigma_0^2} \ge \frac{\hbar^2}{2 m\,\sigma_0^2},$$
   proving that second-harmonic parametric squeezing amplifies the repulsive core Bohm
   quantum potential $Q_{\mathrm{core}}$ while keeping $\det\Sigma_{\mathrm{OPA}} = \sigma_0^4$ constant. -/
@[blueprint "thm:signals-ddf-opa-squeezed-splat-and-continuum"
  (title := "Second-harmonic OPA symplectic squeezing and Bohm quantum-potential barrier theorem (with and without splats)")
  (statement := /-- For $\sigma_0>0$, $r_{\mathrm{sq}}\ge 0$, and $m>0$:
    (1) $\operatorname{continuumBohmPotentialMode}(m,\hbar,\kappa_0\exp(r_{\mathrm{sq}})) = \exp(2r_{\mathrm{sq}})\operatorname{continuumBohmPotentialMode}(m,\hbar,\kappa_0) \ge \operatorname{continuumBohmPotentialMode}(m,\hbar,\kappa_0)$,
    (2) $\operatorname{splat\_opa}.\mathrm{covDet} = \sigma_0^4$ and $\operatorname{splat\_opa}.\mathrm{normFactor} = 1/(2\pi\sigma_0^2)$, and
    (3) $\operatorname{splat\_opa}.\operatorname{coreBohmPotential}\;m\;\hbar = \frac{\hbar^2(\exp(2r_{\mathrm{sq}})+\exp(-2r_{\mathrm{sq}}))}{4m\sigma_0^2} \ge \frac{\hbar^2}{2m\sigma_0^2}$. -/)
  (proof := /-- Use $\exp(r)\exp(-r)=1$ for $\det\Sigma_{\mathrm{OPA}}$ and $\mathcal{N}(\Sigma_{\mathrm{OPA}})$,
    and $(\exp(r)-\exp(-r))^2 \ge 0 \implies \exp(2r)+\exp(-2r) \ge 2$ for the core Bohm potential bound. -/)]
theorem opaSqueezed_splat_and_continuum_identities
    (cx cy weight sigma0 r_sq kappa0 m_boson hbar θ x y : ℝ)
    (hw : 0 ≤ weight) (hs0 : 0 < sigma0) (hr_sq : 0 ≤ r_sq) (hm : 0 < m_boson) :
    let splat_opa := opaSqueezedTensorSplat cx cy weight sigma0 r_sq hw hs0 θ
    continuumBohmPotentialMode m_boson hbar (kappa0 * Real.exp r_sq) =
      Real.exp (2 * r_sq) * continuumBohmPotentialMode m_boson hbar kappa0 ∧
      continuumBohmPotentialMode m_boson hbar kappa0 ≤
        continuumBohmPotentialMode m_boson hbar (kappa0 * Real.exp r_sq) ∧
      splat_opa.covDet = sigma0 ^ 4 ∧
      splat_opa.normFactor = 1 / (2 * Real.pi * sigma0 ^ 2) ∧
      splat_opa.coreBohmPotential m_boson hbar =
        (hbar ^ 2 * (Real.exp (2 * r_sq) + Real.exp (-2 * r_sq))) /
          (4 * m_boson * sigma0 ^ 2) ∧
      hbar ^ 2 / (2 * m_boson * sigma0 ^ 2) ≤ splat_opa.coreBohmPotential m_boson hbar ∧
      splat_opa.quantumPressurePrincipal2 m_boson hbar x y =
        Real.exp (4 * r_sq) * splat_opa.quantumPressurePrincipal1 m_boson hbar x y := by
  intro splat_opa
  have hs0_ne : sigma0 ≠ 0 := ne_of_gt hs0
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have h_exp_prod : Real.exp r_sq * Real.exp (-r_sq) = 1 := by
    rw [← Real.exp_add, add_neg_cancel, Real.exp_zero]
  have h_exp_pos_sq : (Real.exp r_sq) ^ 2 = Real.exp (2 * r_sq) := by
    rw [sq, ← Real.exp_add]
    congr 1
    ring
  have h_exp_neg_sq : (Real.exp (-r_sq)) ^ 2 = Real.exp (-2 * r_sq) := by
    rw [sq, ← Real.exp_add]
    congr 1
    ring
  have h_cont_eq :
      continuumBohmPotentialMode m_boson hbar (kappa0 * Real.exp r_sq) =
        Real.exp (2 * r_sq) * continuumBohmPotentialMode m_boson hbar kappa0 := by
    unfold continuumBohmPotentialMode
    calc
      hbar ^ 2 * (kappa0 * Real.exp r_sq) ^ 2 / (2 * m_boson) =
          (Real.exp r_sq) ^ 2 * (hbar ^ 2 * kappa0 ^ 2 / (2 * m_boson)) := by ring
      _ = Real.exp (2 * r_sq) * (hbar ^ 2 * kappa0 ^ 2 / (2 * m_boson)) := by
          rw [h_exp_pos_sq]
  have h_cont_ge :
      continuumBohmPotentialMode m_boson hbar kappa0 ≤
        continuumBohmPotentialMode m_boson hbar (kappa0 * Real.exp r_sq) := by
    rw [h_cont_eq]
    have h_exp_ge_one : 1 ≤ Real.exp (2 * r_sq) := Real.one_le_exp (by linarith)
    have h_q_nonneg : 0 ≤ continuumBohmPotentialMode m_boson hbar kappa0 := by
      unfold continuumBohmPotentialMode
      positivity
    nlinarith
  have h_det : splat_opa.covDet = sigma0 ^ 4 := by
    dsimp [splat_opa, opaSqueezedTensorSplat, NormedTensorGaussianSplat2D.covDet]
    calc
      (sigma0 * Real.exp r_sq) ^ 2 * (sigma0 * Real.exp (-r_sq)) ^ 2 =
          sigma0 ^ 4 * (Real.exp r_sq * Real.exp (-r_sq)) ^ 2 := by ring
      _ = sigma0 ^ 4 := by rw [h_exp_prod, one_pow, mul_one]
  have h_norm : splat_opa.normFactor = 1 / (2 * Real.pi * sigma0 ^ 2) := by
    dsimp [splat_opa, opaSqueezedTensorSplat, NormedTensorGaussianSplat2D.normFactor]
    have h_prod :
        2 * Real.pi * (sigma0 * Real.exp r_sq) * (sigma0 * Real.exp (-r_sq)) =
          2 * Real.pi * sigma0 ^ 2 * (Real.exp r_sq * Real.exp (-r_sq)) := by ring
    rw [h_prod, h_exp_prod, mul_one]
  have h_bohm_eq :
      splat_opa.coreBohmPotential m_boson hbar =
        (hbar ^ 2 * (Real.exp (2 * r_sq) + Real.exp (-2 * r_sq))) /
          (4 * m_boson * sigma0 ^ 2) := by
    dsimp [splat_opa, opaSqueezedTensorSplat, NormedTensorGaussianSplat2D.coreBohmPotential]
    have h1 :
        1 / (sigma0 * Real.exp r_sq) ^ 2 =
          (Real.exp (-r_sq)) ^ 2 / sigma0 ^ 2 := by
      have h_ne1 : sigma0 * Real.exp r_sq ≠ 0 := mul_ne_zero hs0_ne (Real.exp_ne_zero r_sq)
      field_simp [h_ne1, hs0_ne]
      calc
        (1 : ℝ) = (Real.exp r_sq * Real.exp (-r_sq)) ^ 2 := by
          rw [h_exp_prod, one_pow]
        _ = (Real.exp r_sq) ^ 2 * (Real.exp (-r_sq)) ^ 2 := by ring
    have h2 :
        1 / (sigma0 * Real.exp (-r_sq)) ^ 2 =
          (Real.exp r_sq) ^ 2 / sigma0 ^ 2 := by
      have h_ne2 : sigma0 * Real.exp (-r_sq) ≠ 0 :=
        mul_ne_zero hs0_ne (Real.exp_ne_zero (-r_sq))
      field_simp [h_ne2, hs0_ne]
      calc
        (1 : ℝ) = (Real.exp r_sq * Real.exp (-r_sq)) ^ 2 := by
          rw [h_exp_prod, one_pow]
        _ = (Real.exp (-r_sq)) ^ 2 * (Real.exp r_sq) ^ 2 := by ring
    rw [h1, h2, h_exp_pos_sq, h_exp_neg_sq]
    ring
  have h_bohm_ge :
      hbar ^ 2 / (2 * m_boson * sigma0 ^ 2) ≤ splat_opa.coreBohmPotential m_boson hbar := by
    rw [h_bohm_eq]
    have h_cosh_ge_two : 2 ≤ Real.exp (2 * r_sq) + Real.exp (-2 * r_sq) := by
      have h_sq_nonneg : 0 ≤ (Real.exp r_sq - Real.exp (-r_sq)) ^ 2 := sq_nonneg _
      have h_expand :
          (Real.exp r_sq - Real.exp (-r_sq)) ^ 2 =
            Real.exp (2 * r_sq) + Real.exp (-2 * r_sq) -
              2 * (Real.exp r_sq * Real.exp (-r_sq)) := by
        rw [ ← h_exp_pos_sq, ← h_exp_neg_sq]
        ring
      rw [h_exp_prod] at h_expand
      linarith
    have h_num_le :
        2 * hbar ^ 2 ≤ hbar ^ 2 * (Real.exp (2 * r_sq) + Real.exp (-2 * r_sq)) := by
      have : 0 ≤ hbar ^ 2 := sq_nonneg hbar
      nlinarith
    have h_lhs :
        hbar ^ 2 / (2 * m_boson * sigma0 ^ 2) =
          (2 * hbar ^ 2) / (4 * m_boson * sigma0 ^ 2) := by
      field_simp [hm_ne, hs0_ne]
      ring
    rw [h_lhs]
    exact div_le_div_of_nonneg_right h_num_le (by positivity)
  have h_qp_ratio :
      splat_opa.quantumPressurePrincipal2 m_boson hbar x y =
        Real.exp (4 * r_sq) * splat_opa.quantumPressurePrincipal1 m_boson hbar x y := by
    unfold NormedTensorGaussianSplat2D.quantumPressurePrincipal1
      NormedTensorGaussianSplat2D.quantumPressurePrincipal2
    have h_s1 : splat_opa.sigma1 = sigma0 * Real.exp r_sq := rfl
    have h_s2 : splat_opa.sigma2 = sigma0 * Real.exp (-r_sq) := rfl
    rw [h_s1, h_s2]
    have h_ne1 : sigma0 * Real.exp r_sq ≠ 0 := mul_ne_zero hs0_ne (Real.exp_ne_zero r_sq)
    have h_ne2 : sigma0 * Real.exp (-r_sq) ≠ 0 :=
      mul_ne_zero hs0_ne (Real.exp_ne_zero (-r_sq))
    have h_exp4 :
        (Real.exp r_sq) ^ 2 = Real.exp (4 * r_sq) * (Real.exp (-r_sq)) ^ 2 := by
      rw [h_exp_neg_sq, h_exp_pos_sq, ← Real.exp_add]
      congr 1
      ring
    field_simp [h_ne1, h_ne2, hm_ne, hs0_ne]
    rw [h_exp4]
    ring
  exact ⟨h_cont_eq, h_cont_ge, h_det, h_norm, h_bohm_eq, h_bohm_ge, h_qp_ratio⟩

/-! ## Complex Grassmannian $Gr_{\mathbb{C}}(2,4)$, AdS/CFT, $\mathfrak{psl}(2|2)_c$ Secret-Symmetry Outer Automorphism, and DDF Holographic Unification (With and Without Splats) -/

/-- Complex $Gr_{\mathbb{C}}(2,4)$ embedding of the Beisert–Torrielli $\mathfrak{psl}(2|2)_c$
short-representation outer-automorphism parameters $(a, b, c, d)$ (`arXiv:1204.2366`, Eq. (2.11)):
$$W_{\mathrm{sec}}(a, b, c, d) = \begin{pmatrix} a & b & a & -b \\ c & d & -c & d \end{pmatrix} \in \mathbb{C}^{2 \times 4},$$
whose 6 Plücker minors directly encode the bound-state number $M = ad - bc$, the central
Hamiltonian $\mathbb{H} = ad + bc$, and the braided central-charge product
$-4\mathbb{C}\mathbb{C}^\dagger = -4(ab)(cd)$. -/
@[blueprint "def:signals-ddf-psl22-secret-automorphism-gr24"
  (title := "Complex Gr_C(2,4) embedding of the psl(2|2)_c secret-symmetry outer automorphism (a, b, c, d)")
  (statement := /-- Define $\operatorname{psl22SecretAutomorphismGr24Matrix}(a, b, c, d)
    = \begin{pmatrix} a & b & a & -b \\ c & d & -c & d \end{pmatrix}$. -/)]
def psl22SecretAutomorphismGr24Matrix (a b c d : ℂ) : Matrix (Fin 2) (Fin 4) ℂ :=
  !![a, b, a, -b;
     c, d, -c, d]

/-- Poincaré $\text{AdS}_{d+1}$ planar black-brane redshift / emblackening factor
$f_{\text{AdS}}(z, z_H, d) = 1 - (z / z_H)^d$ at bulk radial depth $z \in (0, z_H)$. -/
@[blueprint "def:signals-ddf-ads-planar-black-brane-emblackening"
  (title := "Poincaré AdS_{d+1} planar black-brane emblackening factor 1 - (z / z_H)^d")
  (statement := /-- Define $\operatorname{adsPlanarBlackBraneEmblackening}(z, z_H, d)
    = 1 - (z / z_H)^d$. -/)]
noncomputable def adsPlanarBlackBraneEmblackening (z z_H : ℝ) (d : ℕ) : ℝ :=
  1 - (z / z_H) ^ d

/-- Holographic Renormalization Group (RG) `NormedTensorGaussianSplat2D` wavepacket
with isotropic coarse-graining width $\sigma_1 = \sigma_2 = z_{\mathrm{rg}} > 0$
corresponding to bulk Poincaré $\text{AdS}$ radial depth $z_{\mathrm{rg}}$. -/
@[blueprint "def:signals-ddf-ads-holographic-rg-splat"
  (title := "Holographic RG NormedTensorGaussianSplat2D with width σ_1 = σ_2 = z_rg")
  (statement := /-- Construct a \texttt{NormedTensorGaussianSplat2D} with $\sigma_1 = \sigma_2 = z_{\mathrm{rg}}$. -/)]
def adsHolographicRGSplat
    (cx cy weight z_rg : ℝ) (hw : 0 ≤ weight) (hz : 0 < z_rg) (θ : ℝ) :
    NormedTensorGaussianSplat2D :=
  { centerX := cx
    centerY := cy
    weight := weight
    weight_nonneg := hw
    sigma1 := z_rg
    sigma1_pos := hz
    sigma2 := z_rg
    sigma2_pos := hz
    orientationAngle := θ }

/-- **Unified Grassmannian $Gr_{\mathbb{C}}(2,4)$, AdS/CFT, $\mathfrak{psl}(2|2)_c$ Secret Symmetry (`arXiv:1204.2366`), & DDF Holographic Theorem (With and Without Splats)**:
1. **3-Term Plücker Identity on $Gr_{\mathbb{C}}(2,4)$ Equals the $\mathfrak{psl}(2|2)_c$ Outer-Automorphism Central-Charge Dispersion Law (`arXiv:1204.2366`, Sec. 2.1 & Eq. (2.11))**:
   For $W_{\mathrm{sec}} = \operatorname{psl22SecretAutomorphismGr24Matrix}(a, b, c, d)$,
   the 6 complex Plücker minors satisfy:
   $$\Delta_{01}^{\mathbb{C}}(W_{\mathrm{sec}}) = \Delta_{23}^{\mathbb{C}}(W_{\mathrm{sec}}) = a d - b c, \qquad
   \Delta_{03}^{\mathbb{C}}(W_{\mathrm{sec}}) = -\Delta_{12}^{\mathbb{C}}(W_{\mathrm{sec}}) = a d + b c,$$
   $$\Delta_{02}^{\mathbb{C}}(W_{\mathrm{sec}})\,\Delta_{13}^{\mathbb{C}}(W_{\mathrm{sec}}) = -4 (a b)(c d),$$
   and the 3-term quadratic Plücker identity $\Delta_{01}^{\mathbb{C}}\Delta_{23}^{\mathbb{C}} - \Delta_{02}^{\mathbb{C}}\Delta_{13}^{\mathbb{C}} + \Delta_{03}^{\mathbb{C}}\Delta_{12}^{\mathbb{C}} = 0$
   reduces identically to the central-charge invariant norm:
   $$(a d + b c)^2 - 4(a b)(c d) = (a d - b c)^2 = \Delta_{01}^{\mathbb{C}}(W_{\mathrm{sec}})\,\Delta_{23}^{\mathbb{C}}(W_{\mathrm{sec}}),$$
   which for unimodular fundamental parameters $a d - b c = 1$ (`Eq. (2.11)`) yields $(a d + b c)^2 - 4(a b)(c d) = 1$,
2. **Without Splats: Universal $Gr_{\mathbb{C}}(2,4)$ Plücker Redshift Product Across $\text{AdS}_5$ Planar Black Branes ($d=4$) and DDF Acoustic Horizons**:
   For $0 < z < z_H$, setting $\beta_{\text{AdS}_5} = (z / z_H)^2$ and $M_{\text{AdS}_5} = \operatorname{ddfThermalGr24Matrix}(\beta_{\text{AdS}_5}, \theta)$ gives:
   $$\bigl|w_A^{\mathbb{C}}(M_{\text{AdS}_5})\bigr|^2\,\bigl|w_B^{\mathbb{C}}(M_{\text{AdS}_5})\bigr|^2 = 1 - \left(\frac{z}{z_H}\right)^4 = \operatorname{adsPlanarBlackBraneEmblackening}(z, z_H, 4) > 0,$$
   while for $r > r_H$ in DDF `RiverExterior`, $M_{\mathrm{DDF}} = \operatorname{ddfThermalGr24Matrix}(re.\mathrm{inflowBeta}(r), \theta)$ satisfies:
   $$\bigl|w_A^{\mathbb{C}}(M_{\mathrm{DDF}})\bigr|^2\,\bigl|w_B^{\mathbb{C}}(M_{\mathrm{DDF}})\bigr|^2 = 1 - \frac{r_H}{r} > 0,$$
3. **With Normed Tensor Gaussian Splats: Holographic RG Scale-Radius Flow (`adsHolographicRGSplat`)**:
   Under an $\text{AdS}$ bulk radial RG coarse-graining $z_{\mathrm{UV}} \mapsto \lambda_{\mathrm{rg}}\,z_{\mathrm{UV}}$ ($\lambda_{\mathrm{rg}} > 1$, $z_{\mathrm{UV}} > 0$, $m > 0$):
   $$\det\Sigma_{\mathrm{RG}}(\lambda_{\mathrm{rg}} z_{\mathrm{UV}}) = \lambda_{\mathrm{rg}}^4\,\det\Sigma_{\mathrm{RG}}(z_{\mathrm{UV}}) > \det\Sigma_{\mathrm{RG}}(z_{\mathrm{UV}}),$$
   $$Q_{\mathrm{core}}(\Sigma_{\mathrm{RG}}(\lambda_{\mathrm{rg}} z_{\mathrm{UV}})) = \frac{1}{\lambda_{\mathrm{rg}}^2}\,Q_{\mathrm{core}}(\Sigma_{\mathrm{RG}}(z_{\mathrm{UV}})) \le Q_{\mathrm{core}}(\Sigma_{\mathrm{RG}}(z_{\mathrm{UV}})).$$ -/
@[blueprint "thm:signals-ddf-grassmannian-ads-cft-ddf-secret-unification"
  (title := "Unified Gr_C(2,4), AdS/CFT, psl(2|2)_c secret-symmetry outer automorphism, and DDF holographic theorem (with and without splats)")
  (statement := /-- For $a,b,c,d\in\mathbb C$ with $ad - bc = 1$, $0 < z < z_H$, $r > r_H$, $z_{\mathrm{UV}} > 0$, $\lambda_{\mathrm{rg}} > 1$, and $m > 0$:
    (1) $W_{\mathrm{sec}} = \operatorname{psl22SecretAutomorphismGr24Matrix}(a,b,c,d)$ satisfies $\Delta_{01}^{\mathbb C}(W_{\mathrm{sec}}) = \Delta_{23}^{\mathbb C}(W_{\mathrm{sec}}) = ad - bc$,
    $\Delta_{03}^{\mathbb C}(W_{\mathrm{sec}}) = -\Delta_{12}^{\mathbb C}(W_{\mathrm{sec}}) = ad + bc$, $\Delta_{02}^{\mathbb C}(W_{\mathrm{sec}})\Delta_{13}^{\mathbb C}(W_{\mathrm{sec}}) = -4(ab)(cd)$,
    and $(ad + bc)^2 - 4(ab)(cd) = (ad - bc)^2 = 1$,
    (2) $|w_A^{\mathbb C}(M_{\text{AdS}_5})|^2 |w_B^{\mathbb C}(M_{\text{AdS}_5})|^2 = 1 - (z/z_H)^4 > 0$ and $|w_A^{\mathbb C}(M_{\mathrm{DDF}})|^2 |w_B^{\mathbb C}(M_{\mathrm{DDF}})|^2 = 1 - r_H/r > 0$, and
    (3) $\operatorname{splat\_ir}.\mathrm{covDet} = \lambda_{\mathrm{rg}}^4\,\operatorname{splat\_uv}.\mathrm{covDet} > \operatorname{splat\_uv}.\mathrm{covDet}$ and
    $\operatorname{splat\_ir}.\operatorname{coreBohmPotential}(m,\hbar) = \lambda_{\mathrm{rg}}^{-2}\,\operatorname{splat\_uv}.\operatorname{coreBohmPotential}(m,\hbar) \le \operatorname{splat\_uv}.\operatorname{coreBohmPotential}(m,\hbar)$. -/)
  (proof := /-- Expand the $2\times 2$ minors of $W_{\mathrm{sec}}$ by ring, use `complexGr24ChannelMatrix_minors` for $M_{\text{AdS}_5}$ and $M_{\mathrm{DDF}}$,
    and clear denominators in `adsHolographicRGSplat`. -/)]
theorem RiverExterior.grassmannian_ads_cft_ddf_and_secret_symmetry_unification
    {sub : DDFSubstrate} (re : RiverExterior sub)
    (a b c d : ℂ) (z z_H r cx cy weight z_uv lam_rg m_boson hbar θ : ℝ)
    (h_unimod : a * d - b * c = 1)
    (hz_pos : 0 < z) (hz_lt : z < z_H) (hr_gt : re.horizonRadius < r)
    (hw : 0 ≤ weight) (hz_uv : 0 < z_uv) (hlam_gt : 1 < lam_rg) (hm_pos : 0 < m_boson) :
    let W_sec := psl22SecretAutomorphismGr24Matrix a b c d
    let beta_ads5 := (z / z_H) ^ 2
    let M_ads5 := ddfThermalGr24Matrix beta_ads5 θ
    let M_ddf := ddfThermalGr24Matrix (re.inflowBeta r) θ
    let hlam_pos : 0 < lam_rg := lt_trans zero_lt_one hlam_gt
    let splat_uv := adsHolographicRGSplat cx cy weight z_uv hw hz_uv θ
    let splat_ir := adsHolographicRGSplat cx cy weight (lam_rg * z_uv) hw (mul_pos hlam_pos hz_uv) θ
    complexTwoRowMinor W_sec 0 1 = a * d - b * c ∧
      complexTwoRowMinor W_sec 2 3 = a * d - b * c ∧
      complexTwoRowMinor W_sec 0 3 = a * d + b * c ∧
      complexTwoRowMinor W_sec 1 2 = -(a * d + b * c) ∧
      complexTwoRowMinor W_sec 0 2 * complexTwoRowMinor W_sec 1 3 =
        -4 * (a * b) * (c * d) ∧
      (a * d + b * c) ^ 2 - 4 * (a * b) * (c * d) = (a * d - b * c) ^ 2 ∧
      (a * d + b * c) ^ 2 - 4 * (a * b) * (c * d) = 1 ∧
      (complexTwoRowMinor W_sec 0 3) ^ 2 +
          complexTwoRowMinor W_sec 0 2 * complexTwoRowMinor W_sec 1 3 =
        complexTwoRowMinor W_sec 0 1 * complexTwoRowMinor W_sec 2 3 ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_ads5) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_ads5) =
        adsPlanarBlackBraneEmblackening z z_H 4 ∧
      0 < adsPlanarBlackBraneEmblackening z z_H 4 ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_ddf) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_ddf) =
        1 - re.horizonRadius / r ∧
      continuumBohmPotentialMode m_boson hbar ((1 / z_uv) / lam_rg) =
        (1 / lam_rg ^ 2) * continuumBohmPotentialMode m_boson hbar (1 / z_uv) ∧
      splat_ir.covDet = lam_rg ^ 4 * splat_uv.covDet ∧
      splat_uv.covDet < splat_ir.covDet ∧
      splat_ir.coreBohmPotential m_boson hbar =
        (1 / lam_rg ^ 2) * splat_uv.coreBohmPotential m_boson hbar ∧
      splat_ir.coreBohmPotential m_boson hbar ≤ splat_uv.coreBohmPotential m_boson hbar := by
  intro W_sec beta_ads5 M_ads5 M_ddf hlam_pos splat_uv splat_ir
  have h_m01 : complexTwoRowMinor W_sec 0 1 = a * d - b * c := by
    dsimp [W_sec, psl22SecretAutomorphismGr24Matrix, complexTwoRowMinor]
  have h_m23 : complexTwoRowMinor W_sec 2 3 = a * d - b * c := by
    dsimp [W_sec, psl22SecretAutomorphismGr24Matrix, complexTwoRowMinor]
    ring
  have h_m03 : complexTwoRowMinor W_sec 0 3 = a * d + b * c := by
    dsimp [W_sec, psl22SecretAutomorphismGr24Matrix, complexTwoRowMinor]
    ring
  have h_m12 : complexTwoRowMinor W_sec 1 2 = -(a * d + b * c) := by
    dsimp [W_sec, psl22SecretAutomorphismGr24Matrix, complexTwoRowMinor]
    ring
  have h_m02_13 :
      complexTwoRowMinor W_sec 0 2 * complexTwoRowMinor W_sec 1 3 =
        -4 * (a * b) * (c * d) := by
    dsimp [W_sec, psl22SecretAutomorphismGr24Matrix, complexTwoRowMinor]
    ring
  have h_casimir_sq :
      (a * d + b * c) ^ 2 - 4 * (a * b) * (c * d) = (a * d - b * c) ^ 2 := by
    ring
  have h_casimir_one :
      (a * d + b * c) ^ 2 - 4 * (a * b) * (c * d) = 1 := by
    rw [h_casimir_sq, h_unimod, one_pow]
  have h_plucker_casimir :
      (complexTwoRowMinor W_sec 0 3) ^ 2 +
          complexTwoRowMinor W_sec 0 2 * complexTwoRowMinor W_sec 1 3 =
        complexTwoRowMinor W_sec 0 1 * complexTwoRowMinor W_sec 2 3 := by
    rw [h_m03, h_m02_13, h_m01, h_m23]
    ring
  have hzH_pos : 0 < z_H := lt_trans hz_pos hz_lt
  have h_ratio_pos : 0 < z / z_H := div_pos hz_pos hzH_pos
  have h_ratio_lt_one : z / z_H < 1 := (div_lt_one hzH_pos).mpr hz_lt
  have h_beta_pos : 0 < beta_ads5 := by
    dsimp [beta_ads5]
    exact sq_pos_of_pos h_ratio_pos
  have h_beta_lt_one : beta_ads5 < 1 := by
    dsimp [beta_ads5]
    nlinarith
  have h1p_ads : 0 ≤ 1 + beta_ads5 := by linarith
  have h1m_ads : 0 ≤ 1 - beta_ads5 := by linarith
  have h_ads_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + beta_ads5) * Real.cos θ) + Complex.I * ↑(Real.sqrt (1 + beta_ads5) * Real.sin θ))
    (↑(Real.sqrt (1 - beta_ads5) * Real.cos θ) - Complex.I * ↑(Real.sqrt (1 - beta_ads5) * Real.sin θ))
  have h_wA_ads : Complex.normSq (complexPluckerSinkAmplitudeA M_ads5) = 1 + beta_ads5 := by
    dsimp [M_ads5, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_ads_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + beta_ads5)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 + beta_ads5 := by rw [Real.sq_sqrt h1p_ads, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB_ads : Complex.normSq (complexPluckerSinkAmplitudeB M_ads5) = 1 - beta_ads5 := by
    dsimp [M_ads5, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_ads_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - beta_ads5)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 - beta_ads5 := by rw [Real.sq_sqrt h1m_ads, Real.cos_sq_add_sin_sq, mul_one]
  have h_ads_lapse :
      Complex.normSq (complexPluckerSinkAmplitudeA M_ads5) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_ads5) =
        adsPlanarBlackBraneEmblackening z z_H 4 := by
    rw [h_wA_ads, h_wB_ads]
    dsimp [beta_ads5, adsPlanarBlackBraneEmblackening]
    ring
  have h_ads_pos : 0 < adsPlanarBlackBraneEmblackening z z_H 4 := by
    have : 1 - beta_ads5 ^ 2 = adsPlanarBlackBraneEmblackening z z_H 4 := by
      dsimp [beta_ads5, adsPlanarBlackBraneEmblackening]
      ring
    rw [← this]
    nlinarith
  have h_holo := re.holographic_gr24_ddf_and_antiAmplituhedron_identities
    1 1 1 0 r 1 1 cx cy weight m_boson hbar θ hr_gt
    (by norm_num) (by norm_num) hw hm_pos
  have h_ddf_lapse :
      Complex.normSq (complexPluckerSinkAmplitudeA M_ddf) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_ddf) =
        1 - re.horizonRadius / r := h_holo.2.2.2.2.2.2.2.2.1
  have h_rg_det : splat_ir.covDet = lam_rg ^ 4 * splat_uv.covDet := by
    dsimp [splat_ir, splat_uv, adsHolographicRGSplat, NormedTensorGaussianSplat2D.covDet]
    ring
  have h_rg_det_lt : splat_uv.covDet < splat_ir.covDet := by
    rw [h_rg_det]
    have huv_pos : 0 < splat_uv.covDet := by
      dsimp [splat_uv, adsHolographicRGSplat, NormedTensorGaussianSplat2D.covDet]
      positivity
    have hlam2_gt : 1 < lam_rg ^ 2 := by nlinarith
    have hlam4_gt : 1 < lam_rg ^ 4 := by nlinarith
    nlinarith
  have hz_uv_ne : z_uv ≠ 0 := ne_of_gt hz_uv
  have hlam_ne : lam_rg ≠ 0 := ne_of_gt hlam_pos
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm_pos
  have h_cont_rg :
      continuumBohmPotentialMode m_boson hbar ((1 / z_uv) / lam_rg) =
        (1 / lam_rg ^ 2) * continuumBohmPotentialMode m_boson hbar (1 / z_uv) := by
    unfold continuumBohmPotentialMode
    field_simp [hz_uv_ne, hlam_ne, hm_ne]
  have h_rg_bohm :
      splat_ir.coreBohmPotential m_boson hbar =
        (1 / lam_rg ^ 2) * splat_uv.coreBohmPotential m_boson hbar := by
    dsimp [splat_ir, splat_uv, adsHolographicRGSplat, NormedTensorGaussianSplat2D.coreBohmPotential]
    field_simp [hz_uv_ne, hlam_ne, hm_ne]
  have h_rg_bohm_le :
      splat_ir.coreBohmPotential m_boson hbar ≤ splat_uv.coreBohmPotential m_boson hbar := by
    rw [h_rg_bohm]
    have h_uv_nonneg : 0 ≤ splat_uv.coreBohmPotential m_boson hbar := by
      dsimp [splat_uv, adsHolographicRGSplat, NormedTensorGaussianSplat2D.coreBohmPotential]
      positivity
    have h_inv_le_one : 1 / lam_rg ^ 2 ≤ 1 := by
      have hlam_sq_pos : 0 < lam_rg ^ 2 := sq_pos_of_pos hlam_pos
      rw [div_le_one hlam_sq_pos]
      nlinarith
    nlinarith
  exact ⟨h_m01, h_m23, h_m03, h_m12, h_m02_13, h_casimir_sq, h_casimir_one,
    h_plucker_casimir, h_ads_lapse, h_ads_pos, h_ddf_lapse,
    h_cont_rg, h_rg_det, h_rg_det_lt, h_rg_bohm, h_rg_bohm_le⟩

/-! ## Adaptive Two-Child Tensor Gaussian Splat Splitting ($L^1$ Mass, Center-of-Mass, & Second-Moment Variance Conservation) -/

/-- Major-axis child displacement $\delta_1 = \frac{\sqrt{3}}{2}\,\sigma_1$ used in
adaptive two-child Gaussian splat remeshing so that child width $\tilde{\sigma}_1 = \sigma_1 / 2$
and displacement $\delta_1$ preserve the total second-moment variance
$\tilde{\sigma}_1^2 + \delta_1^2 = \frac{1}{4}\sigma_1^2 + \frac{3}{4}\sigma_1^2 = \sigma_1^2$. -/
@[blueprint "def:signals-ddf-splat-split-major-offset"
  (title := "Variance-preserving major-axis child displacement δ_1 = (√3 / 2) σ_1")
  (statement := /-- Define $\operatorname{splat}.\mathrm{splitMajorOffset} = \frac{\sqrt{3}}{2}\,\sigma_1$. -/)]
noncomputable def NormedTensorGaussianSplat2D.splitMajorOffset
    (splat : NormedTensorGaussianSplat2D) : ℝ :=
  (Real.sqrt 3 / 2) * splat.sigma1

/-- Forward ($+\delta_1$) child `NormedTensorGaussianSplat2D` produced by adaptive
splitting along the first principal axis $(\cos\theta, \sin\theta)$ with half weight
$w / 2$ and halved major width $\sigma_1 / 2$. -/
@[blueprint "def:signals-ddf-splat-split-major-plus"
  (title := "Forward (+δ_1) child NormedTensorGaussianSplat2D from major-axis splitting")
  (statement := /-- Construct the $+\delta_1$ child splat with weight $w/2$, width $\sigma_1/2$,
    and center $(x_c + \delta_1\cos\theta, y_c + \delta_1\sin\theta)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.splitMajorPlus
    (splat : NormedTensorGaussianSplat2D) : NormedTensorGaussianSplat2D :=
  { centerX := splat.centerX + splat.splitMajorOffset * Real.cos splat.orientationAngle
    centerY := splat.centerY + splat.splitMajorOffset * Real.sin splat.orientationAngle
    weight := splat.weight / 2
    weight_nonneg := div_nonneg splat.weight_nonneg (by norm_num)
    sigma1 := splat.sigma1 / 2
    sigma1_pos := div_pos splat.sigma1_pos (by norm_num)
    sigma2 := splat.sigma2
    sigma2_pos := splat.sigma2_pos
    orientationAngle := splat.orientationAngle }

/-- Backward ($-\delta_1$) child `NormedTensorGaussianSplat2D` produced by adaptive
splitting along the first principal axis $(\cos\theta, \sin\theta)$ with half weight
$w / 2$ and halved major width $\sigma_1 / 2$. -/
@[blueprint "def:signals-ddf-splat-split-major-minus"
  (title := "Backward (-δ_1) child NormedTensorGaussianSplat2D from major-axis splitting")
  (statement := /-- Construct the $-\delta_1$ child splat with weight $w/2$, width $\sigma_1/2$,
    and center $(x_c - \delta_1\cos\theta, y_c - \delta_1\sin\theta)$. -/)]
noncomputable def NormedTensorGaussianSplat2D.splitMajorMinus
    (splat : NormedTensorGaussianSplat2D) : NormedTensorGaussianSplat2D :=
  { centerX := splat.centerX - splat.splitMajorOffset * Real.cos splat.orientationAngle
    centerY := splat.centerY - splat.splitMajorOffset * Real.sin splat.orientationAngle
    weight := splat.weight / 2
    weight_nonneg := div_nonneg splat.weight_nonneg (by norm_num)
    sigma1 := splat.sigma1 / 2
    sigma1_pos := div_pos splat.sigma1_pos (by norm_num)
    sigma2 := splat.sigma2
    sigma2_pos := splat.sigma2_pos
    orientationAngle := splat.orientationAngle }

/-- **Adaptive Two-Child Splat Splitting Conservation & Bohm Resolution Theorem**:
For any `splat : NormedTensorGaussianSplat2D` and $m > 0, \hbar \neq 0$:
1. **Exact $L^1(\mathbb{R}^2)$ Mass/Weight Conservation**:
   $$w_+ + w_- = w,$$
2. **Exact Center-of-Mass Preservation**:
   $$\frac{x_+ + x_-}{2} = x_c, \qquad \frac{y_+ + y_-}{2} = y_c,$$
3. **Exact Major-Axis Second-Moment Variance Conservation**:
   $$\tilde{\sigma}_1^2 + \delta_1^2 = \left(\frac{\sigma_1}{2}\right)^2 + \left(\frac{\sqrt{3}}{2}\sigma_1\right)^2 = \sigma_1^2,$$
   $$(x_+ - x_c)^2 + (y_+ - y_c)^2 + \tilde{\sigma}_1^2 = \sigma_1^2,$$
4. **Aspect-Ratio Halving & Covariance Determinant Reduction**:
   $$\frac{\tilde{\sigma}_1}{\tilde{\sigma}_2} = \frac{1}{2}\,\frac{\sigma_1}{\sigma_2}, \qquad
   \det\Sigma_+ = \frac{1}{4}\,\det\Sigma,$$
5. **Repulsive Core Bohm Quantum-Potential Refinement**:
   $$Q_{\mathrm{core}}(\Sigma_+) - Q_{\mathrm{core}}(\Sigma) = \frac{3\hbar^2}{4 m\,\sigma_1^2} > 0.$$ -/
@[blueprint "thm:signals-ddf-splat-split-major-conservation"
  (title := "Adaptive two-child Tensor Gaussian Splat splitting conservation and Bohm refinement theorem")
  (statement := /-- For any \texttt{splat : NormedTensorGaussianSplat2D}, $m > 0$, and $\hbar \ne 0$:
    (1) $w_+ + w_- = w$,
    (2) $(x_+ + x_-)/2 = x_c$ and $(y_+ + y_-)/2 = y_c$,
    (3) $\tilde{\sigma}_1^2 + \delta_1^2 = \sigma_1^2$ and $(x_+ - x_c)^2 + (y_+ - y_c)^2 + \tilde{\sigma}_1^2 = \sigma_1^2$,
    (4) $\tilde{\sigma}_1 / \tilde{\sigma}_2 = \frac{1}{2}(\sigma_1 / \sigma_2)$ and $\det\Sigma_+ = \frac{1}{4}\det\Sigma$, and
    (5) $Q_{\mathrm{core}}(\Sigma_+) - Q_{\mathrm{core}}(\Sigma) = \frac{3\hbar^2}{4m\sigma_1^2} > 0$. -/)
  (proof := /-- Use $(\sqrt{3})^2 = 3$, $\cos^2\theta + \sin^2\theta = 1$, and clear $\sigma_1 \ne 0$
    in `coreBohmPotential`. -/)]
theorem NormedTensorGaussianSplat2D.splitMajor_conservation_identities
    (splat : NormedTensorGaussianSplat2D) (m_boson hbar : ℝ)
    (hm : 0 < m_boson) (hhbar : hbar ≠ 0) :
    let c_plus := splat.splitMajorPlus
    let c_minus := splat.splitMajorMinus
    c_plus.weight + c_minus.weight = splat.weight ∧
      (c_plus.centerX + c_minus.centerX) / 2 = splat.centerX ∧
      (c_plus.centerY + c_minus.centerY) / 2 = splat.centerY ∧
      c_plus.sigma1 ^ 2 + splat.splitMajorOffset ^ 2 = splat.sigma1 ^ 2 ∧
      (c_plus.centerX - splat.centerX) ^ 2 +
          (c_plus.centerY - splat.centerY) ^ 2 + c_plus.sigma1 ^ 2 =
        splat.sigma1 ^ 2 ∧
      c_plus.sigma1 / c_plus.sigma2 = (1 / 2) * (splat.sigma1 / splat.sigma2) ∧
      c_plus.covDet = (1 / 4) * splat.covDet ∧
      c_plus.coreBohmPotential m_boson hbar - splat.coreBohmPotential m_boson hbar =
        (3 * hbar ^ 2) / (4 * m_boson * splat.sigma1 ^ 2) ∧
      splat.coreBohmPotential m_boson hbar < c_plus.coreBohmPotential m_boson hbar := by
  intro c_plus c_minus
  have h_w : c_plus.weight + c_minus.weight = splat.weight := by
    dsimp [c_plus, c_minus, splitMajorPlus, splitMajorMinus]
    ring
  have h_cx : (c_plus.centerX + c_minus.centerX) / 2 = splat.centerX := by
    dsimp [c_plus, c_minus, splitMajorPlus, splitMajorMinus]
    ring
  have h_cy : (c_plus.centerY + c_minus.centerY) / 2 = splat.centerY := by
    dsimp [c_plus, c_minus, splitMajorPlus, splitMajorMinus]
    ring
  have h3 : (Real.sqrt 3) ^ 2 = 3 := Real.sq_sqrt (by norm_num)
  have h_var1 : c_plus.sigma1 ^ 2 + splat.splitMajorOffset ^ 2 = splat.sigma1 ^ 2 := by
    dsimp [c_plus, splitMajorPlus, splitMajorOffset]
    calc
      (splat.sigma1 / 2) ^ 2 + (Real.sqrt 3 / 2 * splat.sigma1) ^ 2 =
          ((1 + (Real.sqrt 3) ^ 2) / 4) * splat.sigma1 ^ 2 := by ring
      _ = splat.sigma1 ^ 2 := by rw [h3]; ring
  have h_var2 :
      (c_plus.centerX - splat.centerX) ^ 2 +
          (c_plus.centerY - splat.centerY) ^ 2 + c_plus.sigma1 ^ 2 =
        splat.sigma1 ^ 2 := by
    have h_disp :
        (c_plus.centerX - splat.centerX) ^ 2 +
            (c_plus.centerY - splat.centerY) ^ 2 =
          splat.splitMajorOffset ^ 2 := by
      dsimp [c_plus, splitMajorPlus]
      calc
        (splat.centerX + splat.splitMajorOffset * Real.cos splat.orientationAngle - splat.centerX) ^ 2 +
            (splat.centerY + splat.splitMajorOffset * Real.sin splat.orientationAngle - splat.centerY) ^ 2 =
          splat.splitMajorOffset ^ 2 *
            ((Real.cos splat.orientationAngle) ^ 2 + (Real.sin splat.orientationAngle) ^ 2) := by ring
        _ = splat.splitMajorOffset ^ 2 := by rw [Real.cos_sq_add_sin_sq, mul_one]
    rw [h_disp]
    linarith [h_var1]
  have h_aspect :
      c_plus.sigma1 / c_plus.sigma2 = (1 / 2) * (splat.sigma1 / splat.sigma2) := by
    dsimp [c_plus, splitMajorPlus]
    ring
  have h_det : c_plus.covDet = (1 / 4) * splat.covDet := by
    dsimp [c_plus, splitMajorPlus, covDet]
    ring
  have hs1_ne : splat.sigma1 ≠ 0 := ne_of_gt splat.sigma1_pos
  have hs2_ne : splat.sigma2 ≠ 0 := ne_of_gt splat.sigma2_pos
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have h_bohm_diff :
      c_plus.coreBohmPotential m_boson hbar - splat.coreBohmPotential m_boson hbar =
        (3 * hbar ^ 2) / (4 * m_boson * splat.sigma1 ^ 2) := by
    dsimp [c_plus, splitMajorPlus, coreBohmPotential]
    field_simp [hs1_ne, hs2_ne, hm_ne]
    ring
  have h_bohm_lt :
      splat.coreBohmPotential m_boson hbar < c_plus.coreBohmPotential m_boson hbar := by
    have h_pos : 0 < (3 * hbar ^ 2) / (4 * m_boson * splat.sigma1 ^ 2) := by
      have hh2 : 0 < hbar ^ 2 := sq_pos_of_ne_zero hhbar
      have hs1_sq : 0 < splat.sigma1 ^ 2 := sq_pos_of_pos splat.sigma1_pos
      positivity
    linarith [h_bohm_diff]
  exact ⟨h_w, h_cx, h_cy, h_var1, h_var2, h_aspect, h_det, h_bohm_diff, h_bohm_lt⟩

/-! ## 3D Normed Anisotropic Tensor Gaussian Splatting (`NormedTensorGaussianSplat3D`), 3D Splat Splitting, and the Holographic $Gr_{\mathbb{C}}(2,4)$ Affine Projection Trick -/

/-- Normed 3D anisotropic Tensor Gaussian Splat primitive in $\mathbb{R}^3$ with center
$(x_c, y_c, z_c)$, $L^1(\mathbb{R}^3)$ weight $w \ge 0$, positive principal widths
$\sigma_1, \sigma_2, \sigma_3 > 0$, in-plane azimuth $\theta = \mathrm{orientationAngle}$,
and out-of-plane pitch angle $\psi = \mathrm{pitchAngle}$ defining the unit major axis
$\mathbf{u}_1 = (\cos\psi\cos\theta, \cos\psi\sin\theta, \sin\psi) \in S^2$. -/
@[blueprint "def:signals-ddf-normed-tensor-gaussian-splat3d"
  (title := "Normed 3D anisotropic Tensor Gaussian Splat primitive")
  (statement := /-- A \texttt{NormedTensorGaussianSplat3D} carries center $(x_c,y_c,z_c)\in\mathbb R^3$,
    weight $w\ge 0$, positive principal widths $\sigma_1,\sigma_2,\sigma_3 > 0$, azimuth $\theta$,
    and pitch angle $\psi$. -/)]
structure NormedTensorGaussianSplat3D where
  centerX : ℝ
  centerY : ℝ
  centerZ : ℝ
  weight : ℝ
  weight_nonneg : 0 ≤ weight
  sigma1 : ℝ
  sigma1_pos : 0 < sigma1
  sigma2 : ℝ
  sigma2_pos : 0 < sigma2
  sigma3 : ℝ
  sigma3_pos : 0 < sigma3
  orientationAngle : ℝ
  pitchAngle : ℝ

/-- 3D covariance determinant $\det\Sigma_{\mathrm{3D}} = \sigma_1^2\,\sigma_2^2\,\sigma_3^2$. -/
@[blueprint "def:signals-ddf-splat3d-cov-det"
  (title := "3D covariance determinant det Σ_3D = σ_1² σ_2² σ_3²")
  (statement := /-- Define $\operatorname{splat3d}.\mathrm{covDet} = \sigma_1^2\,\sigma_2^2\,\sigma_3^2$. -/)]
def NormedTensorGaussianSplat3D.covDet (splat : NormedTensorGaussianSplat3D) : ℝ :=
  splat.sigma1 ^ 2 * splat.sigma2 ^ 2 * splat.sigma3 ^ 2

/-- 3D covariance trace $\operatorname{Tr}\Sigma_{\mathrm{3D}} = \sigma_1^2 + \sigma_2^2 + \sigma_3^2$. -/
@[blueprint "def:signals-ddf-splat3d-cov-trace"
  (title := "3D covariance trace Tr Σ_3D = σ_1² + σ_2² + σ_3²")
  (statement := /-- Define $\operatorname{splat3d}.\mathrm{covTrace} = \sigma_1^2 + \sigma_2^2 + \sigma_3^2$. -/)]
def NormedTensorGaussianSplat3D.covTrace (splat : NormedTensorGaussianSplat3D) : ℝ :=
  splat.sigma1 ^ 2 + splat.sigma2 ^ 2 + splat.sigma3 ^ 2

/-- Exact 3D $L^1(\mathbb{R}^3)$ Gaussian normalization factor
$\mathcal{N}_{\mathrm{3D}}(\Sigma_{\mathrm{3D}}) = \frac{1}{2\pi\sqrt{2\pi}\,\sigma_1\sigma_2\sigma_3}$. -/
@[blueprint "def:signals-ddf-splat3d-norm-factor"
  (title := "3D L¹(ℝ³) Gaussian normalization factor 1 / ((2π)^{3/2} σ_1 σ_2 σ_3)")
  (statement := /-- Define $\operatorname{splat3d}.\mathrm{normFactor}
    = \frac{1}{2\pi\sqrt{2\pi}\,\sigma_1\sigma_2\sigma_3}$. -/)]
noncomputable def NormedTensorGaussianSplat3D.normFactor
    (splat : NormedTensorGaussianSplat3D) : ℝ :=
  1 / (2 * Real.pi * Real.sqrt (2 * Real.pi) * splat.sigma1 * splat.sigma2 * splat.sigma3)

/-- 3D repulsive core Bohm quantum potential
$Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}) = \frac{\hbar^2}{4m}\left(\frac{1}{\sigma_1^2} + \frac{1}{\sigma_2^2} + \frac{1}{\sigma_3^2}\right)$. -/
@[blueprint "def:signals-ddf-splat3d-core-bohm-potential"
  (title := "3D core repulsive Bohm quantum potential Q_core,3D(Σ_3D)")
  (statement := /-- Define $\operatorname{splat3d}.\operatorname{coreBohmPotential}(m,\hbar)
    = \frac{\hbar^2}{4m}\left(\frac{1}{\sigma_1^2}+\frac{1}{\sigma_2^2}+\frac{1}{\sigma_3^2}\right)$. -/)]
noncomputable def NormedTensorGaussianSplat3D.coreBohmPotential
    (splat : NormedTensorGaussianSplat3D) (m_boson hbar : ℝ) : ℝ :=
  (hbar ^ 2 / (4 * m_boson)) *
    (1 / splat.sigma1 ^ 2 + 1 / splat.sigma2 ^ 2 + 1 / splat.sigma3 ^ 2)

/-- 3D major-axis child displacement $\delta_1 = \frac{\sqrt{3}}{2}\,\sigma_1$. -/
@[blueprint "def:signals-ddf-splat3d-split-major-offset"
  (title := "3D variance-preserving major-axis child displacement δ_1 = (√3 / 2) σ_1")
  (statement := /-- Define $\operatorname{splat3d}.\mathrm{splitMajorOffset} = \frac{\sqrt{3}}{2}\sigma_1$. -/)]
noncomputable def NormedTensorGaussianSplat3D.splitMajorOffset
    (splat : NormedTensorGaussianSplat3D) : ℝ :=
  (Real.sqrt 3 / 2) * splat.sigma1

/-- Forward ($+\delta_1$) 3D child splat displaced along the 3D unit major axis
$\mathbf{u}_1 = (\cos\psi\cos\theta, \cos\psi\sin\theta, \sin\psi)$ with half weight
$w / 2$ and halved major width $\sigma_1 / 2$. -/
@[blueprint "def:signals-ddf-splat3d-split-major-plus"
  (title := "Forward (+δ_1) 3D child NormedTensorGaussianSplat3D")
  (statement := /-- Construct the $+\delta_1$ 3D child splat along
    $\mathbf{u}_1 = (\cos\psi\cos\theta, \cos\psi\sin\theta, \sin\psi)$. -/)]
noncomputable def NormedTensorGaussianSplat3D.splitMajorPlus
    (splat : NormedTensorGaussianSplat3D) : NormedTensorGaussianSplat3D :=
  { centerX := splat.centerX +
      splat.splitMajorOffset * Real.cos splat.pitchAngle * Real.cos splat.orientationAngle
    centerY := splat.centerY +
      splat.splitMajorOffset * Real.cos splat.pitchAngle * Real.sin splat.orientationAngle
    centerZ := splat.centerZ +
      splat.splitMajorOffset * Real.sin splat.pitchAngle
    weight := splat.weight / 2
    weight_nonneg := div_nonneg splat.weight_nonneg (by norm_num)
    sigma1 := splat.sigma1 / 2
    sigma1_pos := div_pos splat.sigma1_pos (by norm_num)
    sigma2 := splat.sigma2
    sigma2_pos := splat.sigma2_pos
    sigma3 := splat.sigma3
    sigma3_pos := splat.sigma3_pos
    orientationAngle := splat.orientationAngle
    pitchAngle := splat.pitchAngle }

/-- Backward ($-\delta_1$) 3D child splat displaced along the 3D unit major axis
$\mathbf{u}_1 = (\cos\psi\cos\theta, \cos\psi\sin\theta, \sin\psi)$ with half weight
$w / 2$ and halved major width $\sigma_1 / 2$. -/
@[blueprint "def:signals-ddf-splat3d-split-major-minus"
  (title := "Backward (-δ_1) 3D child NormedTensorGaussianSplat3D")
  (statement := /-- Construct the $-\delta_1$ 3D child splat along
    $\mathbf{u}_1 = (\cos\psi\cos\theta, \cos\psi\sin\theta, \sin\psi)$. -/)]
noncomputable def NormedTensorGaussianSplat3D.splitMajorMinus
    (splat : NormedTensorGaussianSplat3D) : NormedTensorGaussianSplat3D :=
  { centerX := splat.centerX -
      splat.splitMajorOffset * Real.cos splat.pitchAngle * Real.cos splat.orientationAngle
    centerY := splat.centerY -
      splat.splitMajorOffset * Real.cos splat.pitchAngle * Real.sin splat.orientationAngle
    centerZ := splat.centerZ -
      splat.splitMajorOffset * Real.sin splat.pitchAngle
    weight := splat.weight / 2
    weight_nonneg := div_nonneg splat.weight_nonneg (by norm_num)
    sigma1 := splat.sigma1 / 2
    sigma1_pos := div_pos splat.sigma1_pos (by norm_num)
    sigma2 := splat.sigma2
    sigma2_pos := splat.sigma2_pos
    sigma3 := splat.sigma3
    sigma3_pos := splat.sigma3_pos
    orientationAngle := splat.orientationAngle
    pitchAngle := splat.pitchAngle }

/-- Orthographic X-ray / Radon marginal projection of a `NormedTensorGaussianSplat3D`
onto the 2D $(x, y)$ screen (`NormedTensorGaussianSplat2D`), integrating out the
normal $z$-direction ($\int_{-\infty}^\infty \frac{1}{\sqrt{2\pi}\sigma_3}e^{-(z-z_c)^2/(2\sigma_3^2)}dz = 1$). -/
@[blueprint "def:signals-ddf-splat3d-project-orthographic2d"
  (title := "Orthographic 3D-to-2D marginal projection of NormedTensorGaussianSplat3D")
  (statement := /-- Project a \texttt{NormedTensorGaussianSplat3D} orthographically onto the
    $(x,y)$ plane as a \texttt{NormedTensorGaussianSplat2D}. -/)]
def NormedTensorGaussianSplat3D.projectOrthographic2D
    (splat : NormedTensorGaussianSplat3D) : NormedTensorGaussianSplat2D :=
  { centerX := splat.centerX
    centerY := splat.centerY
    weight := splat.weight
    weight_nonneg := splat.weight_nonneg
    sigma1 := splat.sigma1
    sigma1_pos := splat.sigma1_pos
    sigma2 := splat.sigma2
    sigma2_pos := splat.sigma2_pos
    orientationAngle := splat.orientationAngle }

/-- Holographic / EWA perspective affine projection of a `NormedTensorGaussianSplat3D`
at bulk depth $z_c > 0$ with focal / AdS curvature scale $f > 0$ onto the 2D boundary
screen (`NormedTensorGaussianSplat2D`) with Jacobian scale $s_{\mathrm{persp}} = f / z_c > 0$
(Zwicker et al. 2001 EWA Splatting; Kerbl et al. 2023 3DGS; Poincaré AdS bulk-to-boundary map). -/
@[blueprint "def:signals-ddf-splat3d-project-perspective2d"
  (title := "Holographic / EWA perspective affine 3D-to-2D projection of NormedTensorGaussianSplat3D")
  (statement := /-- For focal/AdS scale $f > 0$ and bulk depth $z_c > 0$, project
    \texttt{splat : NormedTensorGaussianSplat3D} onto the 2D screen with scale $s = f / z_c$. -/)]
noncomputable def NormedTensorGaussianSplat3D.projectPerspective2D
    (splat : NormedTensorGaussianSplat3D) (focalScale : ℝ)
    (hf : 0 < focalScale) (hz : 0 < splat.centerZ) : NormedTensorGaussianSplat2D :=
  let s := focalScale / splat.centerZ
  have hs : 0 < s := div_pos hf hz
  { centerX := s * splat.centerX
    centerY := s * splat.centerY
    weight := splat.weight
    weight_nonneg := splat.weight_nonneg
    sigma1 := s * splat.sigma1
    sigma1_pos := mul_pos hs splat.sigma1_pos
    sigma2 := s * splat.sigma2
    sigma2_pos := mul_pos hs splat.sigma2_pos
    orientationAngle := splat.orientationAngle }

/-- Lateral-to-normal depth anisotropy parameter
$\delta_{\mathrm{depth}}(\Sigma_{\mathrm{3D}}) = \frac{(\sigma_1^2 + \sigma_2^2) - \sigma_3^2}{(\sigma_1^2 + \sigma_2^2) + \sigma_3^2} \in (-1, 1)$
used by the holographic $Gr_{\mathbb{C}}(2,4)$ projection trick to encode the 3rd
principal variance $\sigma_3^2$ into a second $Gr_{\mathbb{C}}(2,4)$ twistor matrix
$M_{\mathrm{depth}} = \operatorname{ddfThermalGr24Matrix}(\delta_{\mathrm{depth}}, \theta_z)$. -/
@[blueprint "def:signals-ddf-splat3d-holographic-depth-anisotropy"
  (title := "Holographic Gr_C(2,4) lateral-to-normal depth anisotropy δ_depth")
  (statement := /-- Define $\operatorname{splat3d}.\mathrm{holographicDepthAnisotropy}
    = \frac{(\sigma_1^2 + \sigma_2^2) - \sigma_3^2}{(\sigma_1^2 + \sigma_2^2) + \sigma_3^2}$. -/)]
noncomputable def NormedTensorGaussianSplat3D.holographicDepthAnisotropy
    (splat : NormedTensorGaussianSplat3D) : ℝ :=
  ((splat.sigma1 ^ 2 + splat.sigma2 ^ 2) - splat.sigma3 ^ 2) /
    ((splat.sigma1 ^ 2 + splat.sigma2 ^ 2) + splat.sigma3 ^ 2)

/-- **3D Adaptive Splat Splitting Conservation & Holographic $Gr_{\mathbb{C}}(2,4)$ Affine Projection Trick Theorem**:
Establishes both the 3D two-child splitting conservation laws and the holographic
$Gr_{\mathbb{C}}(2,4)$ affine projection trick reducing 3D splat evaluation to 2D
screen splats (`NormedTensorGaussianSplat2D`):
1. **3D Adaptive Two-Child Splitting Conservation (Arbitrary 3D Yaw $\theta$ & Pitch $\psi$)**:
   For `c_plus = splat.splitMajorPlus` and `c_minus = splat.splitMajorMinus`:
   - $w_+ + w_- = w$,
   - $\frac{x_+ + x_-}{2} = x_c$, $\frac{y_+ + y_-}{2} = y_c$, $\frac{z_+ + z_-}{2} = z_c$,
   - $(x_+ - x_c)^2 + (y_+ - y_c)^2 + (z_+ - z_c)^2 + \tilde{\sigma}_1^2 = \sigma_1^2$,
   - $\det\Sigma_{\mathrm{3D},+} = \frac{1}{4}\det\Sigma_{\mathrm{3D}}$, and
   - $Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D},+}) - Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}) = \frac{3\hbar^2}{4m\sigma_1^2} > 0$
     (the **exact same Bohm refinement increment** as in 2D, because $\sigma_2^{-2} + \sigma_3^{-2}$ cancels),
2. **Holographic 3D-to-2D Core Bohm Additive Split & Perspective RG Scaling**:
   For `splat_ortho = splat.projectOrthographic2D` and `splat_persp = splat.projectPerspective2D f hf hz`:
   $$Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}) = Q_{\mathrm{core,2D}}(\Sigma_{\mathrm{2D}}^{\mathrm{ortho}}) + \operatorname{continuumBohmPotentialMode}\!\left(m, \hbar, \frac{1}{\sqrt{2}\sigma_3}\right),$$
   $$\det\Sigma_{\mathrm{2D}}^{\mathrm{persp}} = \left(\frac{f}{z_c}\right)^4 \frac{\det\Sigma_{\mathrm{3D}}}{\sigma_3^2}, \qquad
   Q_{\mathrm{core,2D}}(\Sigma_{\mathrm{2D}}^{\mathrm{persp}}) = \left(\frac{z_c}{f}\right)^2 Q_{\mathrm{core,2D}}(\Sigma_{\mathrm{2D}}^{\mathrm{ortho}}),$$
3. **Depth-Invariance of the Projective $Gr_{\mathbb{C}}(2,4)$ Lateral Anisotropy**:
   Under perspective projection at arbitrary depth $z_c > 0$ and focal scale $f > 0$,
   the normalized lateral barycentric shift is strictly depth-invariant:
   $$\frac{\sigma_{1,\mathrm{persp}}^2 - \sigma_{2,\mathrm{persp}}^2}{\sigma_{1,\mathrm{persp}}^2 + \sigma_{2,\mathrm{persp}}^2}
   = \frac{\sigma_1^2 - \sigma_2^2}{\sigma_1^2 + \sigma_2^2},$$
4. **Exact Commutativity of In-Plane ($\psi = 0$) 3D Splat Splitting and 2D Perspective Projection**:
   When `splat.pitchAngle = 0`, splitting in 3D and projecting to 2D equals projecting
   to 2D first and splitting in 2D:
   $$(splat.\mathrm{splitMajorPlus}).\operatorname{projectPerspective2D}\;f\;hf\;hz_{\mathrm{plus}}
     = (splat.\operatorname{projectPerspective2D}\;f\;hf\;hz).\mathrm{splitMajorPlus},$$
5. **Holographic $Gr_{\mathbb{C}}(2,4)$ Twistor Recovery of the 3rd Principal Variance $\sigma_3^2$**:
   For $\delta_{\mathrm{depth}} = splat.\mathrm{holographicDepthAnisotropy} \in (-1, 1)$ and
   $M_{\mathrm{depth}} = \operatorname{ddfThermalGr24Matrix}(\delta_{\mathrm{depth}}, \theta_z)$,
   the uncrossed $Gr_{\mathbb{C}}(2,4)$ Plücker channel ratio recovers the exact
   lateral-to-normal variance ratio:
   $$\frac{|w_A^{\mathbb{C}}(M_{\mathrm{depth}})|^2}{|w_B^{\mathbb{C}}(M_{\mathrm{depth}})|^2}
   = \frac{\sigma_1^2 + \sigma_2^2}{\sigma_3^2}.$$ -/
@[blueprint "thm:signals-ddf-splat3d-and-holographic-gr24-projection-trick"
  (title := "3D Tensor Gaussian Splat splitting conservation and holographic Gr_C(2,4) affine projection trick theorem")
  (statement := /-- For any \texttt{splat : NormedTensorGaussianSplat3D} with $z_c > 0$, focal scale $f > 0$, $m > 0$, and $\hbar \ne 0$:
    (1) $w_+ + w_- = w$, $(x_+ + x_-)/2 = x_c$, $(y_+ + y_-)/2 = y_c$, $(z_+ + z_-)/2 = z_c$,
    $(x_+ - x_c)^2 + (y_+ - y_c)^2 + (z_+ - z_c)^2 + \tilde{\sigma}_1^2 = \sigma_1^2$,
    $\det\Sigma_{\mathrm{3D},+} = \frac{1}{4}\det\Sigma_{\mathrm{3D}}$, and
    $Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D},+}) - Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}) = \frac{3\hbar^2}{4m\sigma_1^2} > 0$,
    (2) $Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}) = Q_{\mathrm{core,2D}}(\Sigma_{\mathrm{2D}}^{\mathrm{ortho}}) + \operatorname{continuumBohmPotentialMode}(m,\hbar,1/(\sqrt{2}\sigma_3))$,
    $\det\Sigma_{\mathrm{2D}}^{\mathrm{persp}} = (f/z_c)^4 (\det\Sigma_{\mathrm{3D}} / \sigma_3^2)$, and
    $Q_{\mathrm{core,2D}}(\Sigma_{\mathrm{2D}}^{\mathrm{persp}}) = (z_c/f)^2 Q_{\mathrm{core,2D}}(\Sigma_{\mathrm{2D}}^{\mathrm{ortho}})$,
    (3) $(\sigma_{1,\mathrm{persp}}^2 - \sigma_{2,\mathrm{persp}}^2)/(\sigma_{1,\mathrm{persp}}^2 + \sigma_{2,\mathrm{persp}}^2) = (\sigma_1^2 - \sigma_2^2)/(\sigma_1^2 + \sigma_2^2)$,
    (4) if $\psi = 0$, then $(splat.\mathrm{splitMajorPlus}).\operatorname{projectOrthographic2D} = (splat.\operatorname{projectOrthographic2D}).\mathrm{splitMajorPlus}$, and
    (5) $-1 < \delta_{\mathrm{depth}} < 1$ and $|w_A^{\mathbb C}(M_{\mathrm{depth}})|^2 / |w_B^{\mathbb C}(M_{\mathrm{depth}})|^2 = (\sigma_1^2 + \sigma_2^2)/\sigma_3^2$. -/)
  (proof := /-- Use $\cos^2\psi(\cos^2\theta+\sin^2\theta)+\sin^2\psi=1$ and $(\sqrt{3})^2=3$ for 3D variance conservation,
    $(\sqrt{2})^2=2$ for the normal Bohm mode, cancel $(f/z_c)^2\ne 0$ for depth-invariant lateral anisotropy,
    and apply \texttt{complexGr24ChannelMatrix\_minors} to $M_{\mathrm{depth}}$. -/)]
theorem NormedTensorGaussianSplat3D.splitMajor3D_and_holographic_gr24_projection_identities
    (splat : NormedTensorGaussianSplat3D) (focalScale m_boson hbar θ_z : ℝ)
    (hf : 0 < focalScale) (hz : 0 < splat.centerZ)
    (hm : 0 < m_boson) (hhbar : hbar ≠ 0) :
    let c_plus := splat.splitMajorPlus
    let c_minus := splat.splitMajorMinus
    let s_ortho := splat.projectOrthographic2D
    let s_persp := splat.projectPerspective2D focalScale hf hz
    let δ_d := splat.holographicDepthAnisotropy
    let M_depth := ddfThermalGr24Matrix δ_d θ_z
    c_plus.weight + c_minus.weight = splat.weight ∧
      (c_plus.centerX + c_minus.centerX) / 2 = splat.centerX ∧
      (c_plus.centerY + c_minus.centerY) / 2 = splat.centerY ∧
      (c_plus.centerZ + c_minus.centerZ) / 2 = splat.centerZ ∧
      (c_plus.centerX - splat.centerX) ^ 2 +
          (c_plus.centerY - splat.centerY) ^ 2 +
          (c_plus.centerZ - splat.centerZ) ^ 2 + c_plus.sigma1 ^ 2 =
        splat.sigma1 ^ 2 ∧
      c_plus.covDet = (1 / 4) * splat.covDet ∧
      c_plus.coreBohmPotential m_boson hbar - splat.coreBohmPotential m_boson hbar =
        (3 * hbar ^ 2) / (4 * m_boson * splat.sigma1 ^ 2) ∧
      splat.coreBohmPotential m_boson hbar < c_plus.coreBohmPotential m_boson hbar ∧
      splat.coreBohmPotential m_boson hbar =
        s_ortho.coreBohmPotential m_boson hbar +
          continuumBohmPotentialMode m_boson hbar (1 / (Real.sqrt 2 * splat.sigma3)) ∧
      s_persp.covDet = (focalScale / splat.centerZ) ^ 4 * (splat.covDet / splat.sigma3 ^ 2) ∧
      s_persp.coreBohmPotential m_boson hbar =
        (splat.centerZ / focalScale) ^ 2 * s_ortho.coreBohmPotential m_boson hbar ∧
      (s_persp.sigma1 ^ 2 - s_persp.sigma2 ^ 2) /
          (s_persp.sigma1 ^ 2 + s_persp.sigma2 ^ 2) =
        (splat.sigma1 ^ 2 - splat.sigma2 ^ 2) /
          (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) ∧
      (splat.pitchAngle = 0 →
        c_plus.projectOrthographic2D = s_ortho.splitMajorPlus) ∧
      -1 < δ_d ∧
      δ_d < 1 ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_depth) /
          Complex.normSq (complexPluckerSinkAmplitudeB M_depth) =
        (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) / splat.sigma3 ^ 2 := by
  intro c_plus c_minus s_ortho s_persp δ_d M_depth
  have h_w : c_plus.weight + c_minus.weight = splat.weight := by
    dsimp [c_plus, c_minus, splitMajorPlus, splitMajorMinus]
    ring
  have h_cx : (c_plus.centerX + c_minus.centerX) / 2 = splat.centerX := by
    dsimp [c_plus, c_minus, splitMajorPlus, splitMajorMinus]
    ring
  have h_cy : (c_plus.centerY + c_minus.centerY) / 2 = splat.centerY := by
    dsimp [c_plus, c_minus, splitMajorPlus, splitMajorMinus]
    ring
  have h_cz : (c_plus.centerZ + c_minus.centerZ) / 2 = splat.centerZ := by
    dsimp [c_plus, c_minus, splitMajorPlus, splitMajorMinus]
    ring
  have h3 : (Real.sqrt 3) ^ 2 = 3 := Real.sq_sqrt (by norm_num)
  have h2 : (Real.sqrt 2) ^ 2 = 2 := Real.sq_sqrt (by norm_num)
  have h_var3d :
      (c_plus.centerX - splat.centerX) ^ 2 +
          (c_plus.centerY - splat.centerY) ^ 2 +
          (c_plus.centerZ - splat.centerZ) ^ 2 + c_plus.sigma1 ^ 2 =
        splat.sigma1 ^ 2 := by
    have h_trig_theta :
        (Real.cos splat.orientationAngle) ^ 2 + (Real.sin splat.orientationAngle) ^ 2 = 1 :=
      Real.cos_sq_add_sin_sq splat.orientationAngle
    have h_trig_psi :
        (Real.cos splat.pitchAngle) ^ 2 + (Real.sin splat.pitchAngle) ^ 2 = 1 :=
      Real.cos_sq_add_sin_sq splat.pitchAngle
    have h_disp :
        (c_plus.centerX - splat.centerX) ^ 2 +
            (c_plus.centerY - splat.centerY) ^ 2 +
            (c_plus.centerZ - splat.centerZ) ^ 2 =
          splat.splitMajorOffset ^ 2 := by
      dsimp [c_plus, splitMajorPlus]
      calc
        (splat.centerX + splat.splitMajorOffset * Real.cos splat.pitchAngle * Real.cos splat.orientationAngle - splat.centerX) ^ 2 +
            (splat.centerY + splat.splitMajorOffset * Real.cos splat.pitchAngle * Real.sin splat.orientationAngle - splat.centerY) ^ 2 +
            (splat.centerZ + splat.splitMajorOffset * Real.sin splat.pitchAngle - splat.centerZ) ^ 2 =
          splat.splitMajorOffset ^ 2 *
            ((Real.cos splat.pitchAngle) ^ 2 *
              ((Real.cos splat.orientationAngle) ^ 2 + (Real.sin splat.orientationAngle) ^ 2) +
              (Real.sin splat.pitchAngle) ^ 2) := by ring
        _ = splat.splitMajorOffset ^ 2 *
            ((Real.cos splat.pitchAngle) ^ 2 * 1 + (Real.sin splat.pitchAngle) ^ 2) := by
          rw [h_trig_theta]
        _ = splat.splitMajorOffset ^ 2 * 1 := by
          rw [mul_one, h_trig_psi]
        _ = splat.splitMajorOffset ^ 2 := mul_one _
    rw [h_disp]
    dsimp [c_plus, splitMajorPlus, splitMajorOffset]
    calc
      (Real.sqrt 3 / 2 * splat.sigma1) ^ 2 + (splat.sigma1 / 2) ^ 2 =
          (((Real.sqrt 3) ^ 2 + 1) / 4) * splat.sigma1 ^ 2 := by ring
      _ = splat.sigma1 ^ 2 := by rw [h3]; ring
  have h_det : c_plus.covDet = (1 / 4) * splat.covDet := by
    dsimp [c_plus, splitMajorPlus, covDet]
    ring
  have hs1_ne : splat.sigma1 ≠ 0 := ne_of_gt splat.sigma1_pos
  have hs2_ne : splat.sigma2 ≠ 0 := ne_of_gt splat.sigma2_pos
  have hs3_ne : splat.sigma3 ≠ 0 := ne_of_gt splat.sigma3_pos
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have hf_ne : focalScale ≠ 0 := ne_of_gt hf
  have hz_ne : splat.centerZ ≠ 0 := ne_of_gt hz
  have h_bohm_diff :
      c_plus.coreBohmPotential m_boson hbar - splat.coreBohmPotential m_boson hbar =
        (3 * hbar ^ 2) / (4 * m_boson * splat.sigma1 ^ 2) := by
    dsimp [c_plus, splitMajorPlus, coreBohmPotential]
    field_simp [hs1_ne, hs2_ne, hs3_ne, hm_ne]
    ring
  have h_bohm_lt :
      splat.coreBohmPotential m_boson hbar < c_plus.coreBohmPotential m_boson hbar := by
    have h_pos : 0 < (3 * hbar ^ 2) / (4 * m_boson * splat.sigma1 ^ 2) := by
      have hh2 : 0 < hbar ^ 2 := sq_pos_of_ne_zero hhbar
      have hs1_sq : 0 < splat.sigma1 ^ 2 := sq_pos_of_pos splat.sigma1_pos
      positivity
    linarith [h_bohm_diff]
  have h_sqrt2_ne : Real.sqrt 2 ≠ 0 := ne_of_gt (Real.sqrt_pos.mpr (by norm_num))
  have h_bohm_split :
      splat.coreBohmPotential m_boson hbar =
        s_ortho.coreBohmPotential m_boson hbar +
          continuumBohmPotentialMode m_boson hbar (1 / (Real.sqrt 2 * splat.sigma3)) := by
    dsimp [s_ortho, projectOrthographic2D, coreBohmPotential,
      NormedTensorGaussianSplat2D.coreBohmPotential, continuumBohmPotentialMode]
    have h_sq_prod : (Real.sqrt 2 * splat.sigma3) ^ 2 = 2 * splat.sigma3 ^ 2 := by
      calc
        (Real.sqrt 2 * splat.sigma3) ^ 2 = (Real.sqrt 2) ^ 2 * splat.sigma3 ^ 2 := by ring
        _ = 2 * splat.sigma3 ^ 2 := by rw [h2]
    rw [one_div_pow, h_sq_prod]
    field_simp [hs1_ne, hs2_ne, hs3_ne, hm_ne]
    ring
  have h_persp_det :
      s_persp.covDet = (focalScale / splat.centerZ) ^ 4 * (splat.covDet / splat.sigma3 ^ 2) := by
    dsimp [s_persp, projectPerspective2D, NormedTensorGaussianSplat2D.covDet, covDet]
    field_simp [hz_ne, hs3_ne]
  have h_persp_bohm :
      s_persp.coreBohmPotential m_boson hbar =
        (splat.centerZ / focalScale) ^ 2 * s_ortho.coreBohmPotential m_boson hbar := by
    dsimp [s_persp, s_ortho, projectPerspective2D, projectOrthographic2D,
      NormedTensorGaussianSplat2D.coreBohmPotential]
    field_simp [hf_ne, hz_ne, hs1_ne, hs2_ne, hm_ne]
  have h_lat_pos : 0 < splat.sigma1 ^ 2 + splat.sigma2 ^ 2 := by
    have : 0 < splat.sigma1 ^ 2 := sq_pos_of_pos splat.sigma1_pos
    have : 0 < splat.sigma2 ^ 2 := sq_pos_of_pos splat.sigma2_pos
    linarith
  have h_lat_ne : splat.sigma1 ^ 2 + splat.sigma2 ^ 2 ≠ 0 := ne_of_gt h_lat_pos
  have h_depth_inv :
      (s_persp.sigma1 ^ 2 - s_persp.sigma2 ^ 2) /
          (s_persp.sigma1 ^ 2 + s_persp.sigma2 ^ 2) =
        (splat.sigma1 ^ 2 - splat.sigma2 ^ 2) /
          (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) := by
    dsimp [s_persp, projectPerspective2D]
    have hs_sq_ne : (focalScale / splat.centerZ) ^ 2 ≠ 0 :=
      pow_ne_zero 2 (div_ne_zero hf_ne hz_ne)
    calc
      ((focalScale / splat.centerZ * splat.sigma1) ^ 2 -
          (focalScale / splat.centerZ * splat.sigma2) ^ 2) /
        ((focalScale / splat.centerZ * splat.sigma1) ^ 2 +
          (focalScale / splat.centerZ * splat.sigma2) ^ 2) =
        ((focalScale / splat.centerZ) ^ 2 * (splat.sigma1 ^ 2 - splat.sigma2 ^ 2)) /
        ((focalScale / splat.centerZ) ^ 2 * (splat.sigma1 ^ 2 + splat.sigma2 ^ 2)) := by ring
      _ = (splat.sigma1 ^ 2 - splat.sigma2 ^ 2) / (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) :=
        mul_div_mul_left _ _ hs_sq_ne
  have h_comm :
      splat.pitchAngle = 0 →
        c_plus.projectOrthographic2D = s_ortho.splitMajorPlus := by
    intro h_pitch
    dsimp [c_plus, s_ortho, splitMajorPlus, projectOrthographic2D,
      NormedTensorGaussianSplat2D.splitMajorPlus, splitMajorOffset,
      NormedTensorGaussianSplat2D.splitMajorOffset]
    rw [h_pitch, Real.cos_zero, mul_one]
  have hs3_sq_pos : 0 < splat.sigma3 ^ 2 := sq_pos_of_pos splat.sigma3_pos
  have h_tot_pos : 0 < (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) + splat.sigma3 ^ 2 :=
    add_pos h_lat_pos hs3_sq_pos
  have h_tot_ne : (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) + splat.sigma3 ^ 2 ≠ 0 :=
    ne_of_gt h_tot_pos
  have h_δ_gt : -1 < δ_d := by
    dsimp [δ_d, holographicDepthAnisotropy]
    rw [lt_div_iff₀ h_tot_pos]
    linarith
  have h_δ_lt : δ_d < 1 := by
    dsimp [δ_d, holographicDepthAnisotropy]
    rw [div_lt_iff₀ h_tot_pos]
    linarith
  have h1p_d : 0 ≤ 1 + δ_d := by linarith
  have h1m_d : 0 ≤ 1 - δ_d := by linarith
  have h_d_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + δ_d) * Real.cos θ_z) + Complex.I * ↑(Real.sqrt (1 + δ_d) * Real.sin θ_z))
    (↑(Real.sqrt (1 - δ_d) * Real.cos θ_z) - Complex.I * ↑(Real.sqrt (1 - δ_d) * Real.sin θ_z))
  have h_wA_d : Complex.normSq (complexPluckerSinkAmplitudeA M_depth) = 1 + δ_d := by
    dsimp [M_depth, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_d_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + δ_d)) ^ 2 * ((Real.cos θ_z) ^ 2 + (Real.sin θ_z) ^ 2) := by ring
      _ = 1 + δ_d := by rw [Real.sq_sqrt h1p_d, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB_d : Complex.normSq (complexPluckerSinkAmplitudeB M_depth) = 1 - δ_d := by
    dsimp [M_depth, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_d_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - δ_d)) ^ 2 * ((Real.cos θ_z) ^ 2 + (Real.sin θ_z) ^ 2) := by ring
      _ = 1 - δ_d := by rw [Real.sq_sqrt h1m_d, Real.cos_sq_add_sin_sq, mul_one]
  have h_depth_ratio :
      Complex.normSq (complexPluckerSinkAmplitudeA M_depth) /
          Complex.normSq (complexPluckerSinkAmplitudeB M_depth) =
        (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) / splat.sigma3 ^ 2 := by
    rw [h_wA_d, h_wB_d]
    dsimp [δ_d, holographicDepthAnisotropy]
    field_simp [h_tot_ne, hs3_ne]
    ring
  exact ⟨h_w, h_cx, h_cy, h_cz, h_var3d, h_det, h_bohm_diff, h_bohm_lt,
    h_bohm_split, h_persp_det, h_persp_bohm, h_depth_inv, h_comm,
    h_δ_gt, h_δ_lt, h_depth_ratio⟩

/-! ## Inversion-Free Plücker / Twistor Bracket vs. $4 \times 4$ Jacobian & Schur-Complement Tensor CFD (`LBGPC-Fluid-Datacenter-Energy-Savings.myst.md`, Prompts 16–18) -/

/-- The $4 \times 4$ impeller shear Jacobian matrix $J(s, \tau)$ from `TensorCFDSolver`
(`docs/chats/LBGPC-Fluid-Datacenter-Energy-Savings.myst.md`, lines 2327–2332) with
in-plane shear `stress = s` and cross-dimensional pressure/turbulence coupling `turbulence = τ`. -/
@[blueprint "def:signals-ddf-impeller-shear-4x4"
  (title := "4×4 impeller shear Jacobian matrix J(s, τ) from TensorCFDSolver")
  (statement := /-- Define the $4\times 4$ impeller shear Jacobian
    $J(s,\tau) = \begin{pmatrix} 1 & s & 0 & \tau \\ 0 & 1 & 0 & 0 \\ 0 & 0 & 1 & 0 \\ \tau & 0 & 0 & 1 \end{pmatrix}$. -/)]
def impellerShear4x4 (stress turbulence : ℝ) : Matrix (Fin 4) (Fin 4) ℝ :=
  !![1, stress, 0, turbulence;
     0, 1, 0, 0;
     0, 0, 1, 0;
     turbulence, 0, 0, 1]

/-- Closed-form 3D Schur-complement determinant $\det(\Sigma_{\mathrm{3D}}) = \frac{(1 - \tau^2)^2}{1 + \tau^2}$
of the $4 \times 4$ sheared covariance $\Sigma_{4\times 4}(s, \tau) = J(s, \tau)\,J(s, \tau)^T$,
computed directly from the 4-bracket minor $1 - \tau^2$ without constructing $A - B D^{-1} C$
or invoking a matrix pseudo-inverse. -/
@[blueprint "def:signals-ddf-schur-complement-3d-volume"
  (title := "Inversion-free closed-form 3D Schur-complement volume (1 - τ²)² / (1 + τ²)")
  (statement := /-- Define $\operatorname{schurComplement3DVolume}(\tau) = \frac{(1 - \tau^2)^2}{1 + \tau^2}$. -/)]
noncomputable def schurComplement3DVolume (turbulence : ℝ) : ℝ :=
  (1 - turbulence ^ 2) ^ 2 / (1 + turbulence ^ 2)

/-- The raw $4 \times 4$ momentum-twistor matrix $[Z_1, Z_2, Z_3, Z_4]$ from the chat's
`AmplituhedronFluidSplat` (`LBGPC-Fluid-Datacenter-Energy-Savings.myst.md`, lines 2425–2442 & 2500–2518)
with additive shift $Z_2 \mapsto e_2 + (s, s\tau, 0, 0)^T$ and $Z_3 \mapsto e_3 - \frac{\tau}{2}(s, s\tau, 0, 0)^T$. -/
@[blueprint "def:signals-ddf-chat-amplituhedron-twistor-matrix"
  (title := "Chat AmplituhedronFluidSplat 4×4 momentum-twistor matrix")
  (statement := /-- Define the $4\times 4$ twistor matrix from `AmplituhedronFluidSplat` with
    columns $Z_1=e_1$, $Z_2=(s,1+s\tau,0,0)^T$, $Z_3=(-\frac{\tau}{2}s,-\frac{\tau^2}{2}s,1,0)^T$, $Z_4=e_4$. -/)]
noncomputable def chatAmplituhedronTwistorMatrix (stress turbulence : ℝ) :
    Matrix (Fin 4) (Fin 4) ℝ :=
  !![1, stress, -(turbulence / 2) * stress, 0;
     0, 1 + stress * turbulence, -(turbulence / 2) * (stress * turbulence), 0;
     0, 0, 1, 0;
     0, 0, 0, 1]

/-- Corrected symplectic/compressive $4 \times 4$ momentum-twistor matrix whose 4-bracket
$\langle 1 2 3 4 \rangle = \det Z = 1 - \tau^2$ matches the exact Jacobian determinant
$\det J(s, \tau) = 1 - \tau^2$ and the $Gr_{\mathbb{C}}(2,4)$ Plücker channel product
$|w_A^{\mathbb{C}}|^2|w_B^{\mathbb{C}}|^2 = 1 - \tau^2$. -/
@[blueprint "def:signals-ddf-corrected-twistor-shear-matrix"
  (title := "Corrected 4×4 momentum-twistor shear matrix with ⟨1 2 3 4⟩ = 1 - τ²")
  (statement := /-- Define the corrected $4\times 4$ twistor matrix with determinant
    $\langle 1\,2\,3\,4\rangle = 1 - \tau^2$. -/)]
def correctedTwistorShearMatrix (stress turbulence : ℝ) : Matrix (Fin 4) (Fin 4) ℝ :=
  !![1, stress, 0, turbulence;
     0, 1, 0, 0;
     0, 0, 1, 0;
     turbulence, stress * turbulence, 0, 1]

/-- **Inversion-Free Schur–Plücker Determinant Identity & Critique/Resolution of `AmplituhedronFluidSplat`**:
1. **Exact $4 \times 4$ Jacobian Determinant & Schur-Complement Factorization (Why `pinv(D)` Is Unnecessary)**:
   For the $4 \times 4$ impeller shear Jacobian $J(s, \tau) = \operatorname{impellerShear4x4}(s, \tau)$
   and $\Sigma_{4\times 4} = J(s, \tau)\,J(s, \tau)^T$:
   $$\det J(s, \tau) = 1 - \tau^2, \qquad
   \det \Sigma_{4\times 4} = (1 - \tau^2)^2, \qquad
   (\Sigma_{4\times 4})_{3,3} = 1 + \tau^2 > 0,$$
   $$\det \Sigma_{4\times 4} = (\Sigma_{4\times 4})_{3,3} \cdot \operatorname{schurComplement3DVolume}(\tau),$$
   proving that the 3D Schur-complement volume $\det(A - B D^{-1} C) = \frac{(1 - \tau^2)^2}{1 + \tau^2}$
   is independent of the laminar in-plane shear $s$ (an Anosov $\det = 1$ shear!) and is
   evaluated in $O(1)$ arithmetic with **zero matrix inversions**,
2. **Critique of the Chat's `AmplituhedronFluidSplat` Sign & Triangularity Bug**:
   The chat's upper-triangular matrix `chatAmplituhedronTwistorMatrix s τ` has determinant
   $\langle 1 2 3 4 \rangle = 1 + s\tau$, which is independent of $Z_3$'s shift and for
   $s > 0, \tau > 0$ satisfies $1 = \det(\text{vortical}, \tau=0) < 1 + s\tau = \det(\text{straight}, \tau>0)$,
   reversing the intended stall ordering,
3. **Constructive Resolution via `correctedTwistorShearMatrix` and $Gr_{\mathbb{C}}(2,4)$ Plücker Channels**:
   For $0 < \tau < 1$ (turbulent straight vanes) vs. $\tau = 0$ (laminar vortical vanes)
   and $M_\tau = \operatorname{ddfThermalGr24Matrix}(\tau, \theta)$:
   $$\det(\operatorname{correctedTwistorShearMatrix}(s, \tau))
     = |w_A^{\mathbb{C}}(M_\tau)|^2\,|w_B^{\mathbb{C}}(M_\tau)|^2
     = 1 - \tau^2 \in (0, 1),$$
   $$\operatorname{schurComplement3DVolume}(\tau)
     = \frac{\bigl(|w_A^{\mathbb{C}}(M_\tau)|^2\,|w_B^{\mathbb{C}}(M_\tau)|^2\bigr)^2}{1 + \tau^2}
     < 1 = \operatorname{schurComplement3DVolume}(0).$$ -/
@[blueprint "thm:signals-ddf-schur-plucker-inversion-free-identities"
  (title := "Inversion-free Schur-Plücker determinant identity and momentum-twistor vane shear theorem")
  (statement := /-- For any $s,\theta\in\mathbb R$ and $0 < \tau < 1$:
    (1) $\det(\operatorname{impellerShear4x4}(s,\tau)) = 1 - \tau^2$ and
    $\det(\operatorname{impellerShear4x4}(s,\tau)\,\operatorname{impellerShear4x4}(s,\tau)^T)
    = (1 + \tau^2)\,\operatorname{schurComplement3DVolume}(\tau) = (1 - \tau^2)^2$,
    (2) $\det(\operatorname{chatAmplituhedronTwistorMatrix}(s,\tau)) = 1 + s\tau$, so for $s > 0$,
    $\det(\operatorname{chatAmplituhedronTwistorMatrix}(s,0)) < \det(\operatorname{chatAmplituhedronTwistorMatrix}(s,\tau))$, and
    (3) $\det(\operatorname{correctedTwistorShearMatrix}(s,\tau)) = |w_A^{\mathbb C}(M_\tau)|^2 |w_B^{\mathbb C}(M_\tau)|^2 = 1 - \tau^2$
    and $\operatorname{schurComplement3DVolume}(\tau) < \operatorname{schurComplement3DVolume}(0) = 1$. -/)
  (proof := /-- Expand $4\times 4$ determinants via \texttt{Matrix.det\_succ\_row\_zero} and
    \texttt{Matrix.det\_fin\_three}, and apply \texttt{complexGr24ChannelMatrix\_minors} to $M_\tau$. -/)]
theorem schur_plucker_inversion_free_and_twistor_vane_identities
    (stress turbulence θ : ℝ) (hs_pos : 0 < stress)
    (hτ_pos : 0 < turbulence) (hτ_lt : turbulence < 1) :
    let J := impellerShear4x4 stress turbulence
    let Sigma4 := J * J.transpose
    let M_τ := ddfThermalGr24Matrix turbulence θ
    J.det = 1 - turbulence ^ 2 ∧
      Sigma4.det = (1 - turbulence ^ 2) ^ 2 ∧
      Sigma4 3 3 = 1 + turbulence ^ 2 ∧
      Sigma4.det = Sigma4 3 3 * schurComplement3DVolume turbulence ∧
      (chatAmplituhedronTwistorMatrix stress turbulence).det = 1 + stress * turbulence ∧
      (chatAmplituhedronTwistorMatrix stress 0).det <
        (chatAmplituhedronTwistorMatrix stress turbulence).det ∧
      (correctedTwistorShearMatrix stress turbulence).det = 1 - turbulence ^ 2 ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_τ) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_τ) =
        1 - turbulence ^ 2 ∧
      schurComplement3DVolume turbulence =
        (Complex.normSq (complexPluckerSinkAmplitudeA M_τ) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_τ)) ^ 2 / (1 + turbulence ^ 2) ∧
      schurComplement3DVolume 0 = 1 ∧
      schurComplement3DVolume turbulence < schurComplement3DVolume 0 := by
  intro J Sigma4 M_τ
  have hJ_det : J.det = 1 - turbulence ^ 2 := by
    dsimp [J]
    unfold impellerShear4x4
    rw [Matrix.det_succ_row_zero]
    simp only [Fin.sum_univ_four, Fin.isValue, Matrix.det_fin_three,
      Matrix.submatrix_apply, Fin.succAbove]
    dsimp [Fin.succAbove, Matrix.cons_val_zero, Matrix.cons_val_one,
      Matrix.cons_val_two, Matrix.cons_val_three, Matrix.vecHead, Matrix.vecTail]
    ring
  have hSigma_det : Sigma4.det = (1 - turbulence ^ 2) ^ 2 := by
    dsimp [Sigma4]
    rw [Matrix.det_mul, Matrix.det_transpose, hJ_det]
    ring
  have hSigma33 : Sigma4 3 3 = 1 + turbulence ^ 2 := by
    dsimp [Sigma4, J, impellerShear4x4]
    simp only [Matrix.mul_apply, Fin.sum_univ_four, Fin.isValue]
    dsimp [Function.swap, Matrix.cons_val_zero, Matrix.cons_val_one,
      Matrix.cons_val_two, Matrix.cons_val_three, Matrix.vecHead, Matrix.vecTail]
    ring
  have h1_tau_ne : 1 + turbulence ^ 2 ≠ 0 := by positivity
  have h_schur_fact : Sigma4.det = Sigma4 3 3 * schurComplement3DVolume turbulence := by
    rw [hSigma_det, hSigma33]
    unfold schurComplement3DVolume
    exact (mul_div_cancel₀ _ h1_tau_ne).symm
  have h_chat_det : ∀ τ : ℝ,
      (chatAmplituhedronTwistorMatrix stress τ).det = 1 + stress * τ := by
    intro τ
    unfold chatAmplituhedronTwistorMatrix
    rw [Matrix.det_succ_row_zero]
    simp only [Fin.sum_univ_four, Fin.isValue, Matrix.det_fin_three,
      Matrix.submatrix_apply, Fin.succAbove]
    dsimp [Fin.succAbove, Matrix.cons_val_zero, Matrix.cons_val_one,
      Matrix.cons_val_two, Matrix.cons_val_three, Matrix.vecHead, Matrix.vecTail]
    ring
  have h_chat_lt :
      (chatAmplituhedronTwistorMatrix stress 0).det <
        (chatAmplituhedronTwistorMatrix stress turbulence).det := by
    rw [h_chat_det 0, h_chat_det turbulence]
    have : 0 < stress * turbulence := mul_pos hs_pos hτ_pos
    linarith
  have h_corr_det :
      (correctedTwistorShearMatrix stress turbulence).det = 1 - turbulence ^ 2 := by
    unfold correctedTwistorShearMatrix
    rw [Matrix.det_succ_row_zero]
    simp only [Fin.sum_univ_four, Fin.isValue, Matrix.det_fin_three,
      Matrix.submatrix_apply, Fin.succAbove]
    dsimp [Fin.succAbove, Matrix.cons_val_zero, Matrix.cons_val_one,
      Matrix.cons_val_two, Matrix.cons_val_three, Matrix.vecHead, Matrix.vecTail]
    ring
  have h1p : 0 ≤ 1 + turbulence := by linarith
  have h1m : 0 ≤ 1 - turbulence := by linarith
  have h_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + turbulence) * Real.cos θ) + Complex.I * ↑(Real.sqrt (1 + turbulence) * Real.sin θ))
    (↑(Real.sqrt (1 - turbulence) * Real.cos θ) - Complex.I * ↑(Real.sqrt (1 - turbulence) * Real.sin θ))
  have h_wA : Complex.normSq (complexPluckerSinkAmplitudeA M_τ) = 1 + turbulence := by
    dsimp [M_τ, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + turbulence)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 + turbulence := by rw [Real.sq_sqrt h1p, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB : Complex.normSq (complexPluckerSinkAmplitudeB M_τ) = 1 - turbulence := by
    dsimp [M_τ, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - turbulence)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 - turbulence := by rw [Real.sq_sqrt h1m, Real.cos_sq_add_sin_sq, mul_one]
  have h_pl_prod :
      Complex.normSq (complexPluckerSinkAmplitudeA M_τ) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_τ) =
        1 - turbulence ^ 2 := by
    rw [h_wA, h_wB]
    ring
  have h_schur_pl :
      schurComplement3DVolume turbulence =
        (Complex.normSq (complexPluckerSinkAmplitudeA M_τ) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_τ)) ^ 2 / (1 + turbulence ^ 2) := by
    rw [h_pl_prod]
    rfl
  have h_schur0 : schurComplement3DVolume 0 = 1 := by
    unfold schurComplement3DVolume
    norm_num
  have h_schur_lt : schurComplement3DVolume turbulence < schurComplement3DVolume 0 := by
    rw [h_schur0]
    unfold schurComplement3DVolume
    rw [div_lt_iff₀ (by positivity)]
    have hτ2_pos : 0 < turbulence ^ 2 := sq_pos_of_pos hτ_pos
    have hτ2_lt : turbulence ^ 2 < 1 := by nlinarith
    nlinarith
  exact ⟨hJ_det, hSigma_det, hSigma33, h_schur_fact, h_chat_det turbulence, h_chat_lt,
    h_corr_det, h_pl_prod, h_schur_pl, h_schur0, h_schur_lt⟩

/-! ## Holographic $Gr_{\mathbb{C}}(2,4)$ Depth Recovery in Imaging & Convergent Multi-Beam Volumetric Holography -/

/-- Exact inversion of the unseen 3rd principal variance $\sigma_3^2$ of a 3D Gaussian
splat from its 2D screen trace $\operatorname{Tr}\Sigma_{\mathrm{2D}}^{\mathrm{ortho}} = \sigma_1^2 + \sigma_2^2$
and its measured $Gr_{\mathbb{C}}(2,4)$ Plücker depth-channel ratio
$R_{\mathrm{depth}} = |w_A^{\mathbb{C}}(M_{\mathrm{depth}})|^2 / |w_B^{\mathbb{C}}(M_{\mathrm{depth}})|^2$. -/
@[blueprint "def:signals-ddf-recover-depth-variance-sq"
  (title := "Holographic Gr_C(2,4) inversion of 3rd principal variance σ_3² from 2D screen trace")
  (statement := /-- Define $\operatorname{recoverDepthVarianceSq}(\operatorname{trace2D}, R_{\mathrm{depth}})
    = \operatorname{trace2D} / R_{\mathrm{depth}}$. -/)]
noncomputable def recoverDepthVarianceSq (trace2D pluckerDepthRatio : ℝ) : ℝ :=
  trace2D / pluckerDepthRatio

/-- Exact tomographic recovery of the squared focal depth $z_c^2$ from the focal length
$f$, the intrinsic 2D orthographic trace $\operatorname{Tr}\Sigma_{\mathrm{2D}}^{\mathrm{ortho}}$,
and the observed perspective screen trace $\operatorname{Tr}\Sigma_{\mathrm{2D}}^{\mathrm{persp}}$. -/
@[blueprint "def:signals-ddf-recover-focal-depth-sq"
  (title := "Perspective focal-depth squared recovery z_c² = f² (Tr Σ_ortho / Tr Σ_persp)")
  (statement := /-- Define $\operatorname{recoverFocalDepthSq}(f, \operatorname{traceOrtho}, \operatorname{tracePersp})
    = f^2 \cdot (\operatorname{traceOrtho} / \operatorname{tracePersp})$. -/)]
noncomputable def recoverFocalDepthSq (focalScale traceOrtho tracePersp : ℝ) : ℝ :=
  focalScale ^ 2 * (traceOrtho / tracePersp)

/-- Combined axial inverse variance (precision) $\tau_{z,\mathrm{conv}} = \sigma_\parallel^{-2} + \sigma_\perp^{-2}$
at the intersection of two orthogonal convergent Gaussian beams with transverse waist
$\sigma_\perp > 0$ and elongated axial Rayleigh length $\sigma_\parallel > \sigma_\perp$. -/
@[blueprint "def:signals-ddf-convergent-crossed-axial-precision"
  (title := "Crossed convergent-beam axial precision τ_z,conv = 1/σ_∥² + 1/σ_⊥²")
  (statement := /-- Define $\operatorname{convergentCrossedAxialPrecision}(\sigma_\perp, \sigma_\parallel)
    = 1 / \sigma_\parallel^2 + 1 / \sigma_\perp^2$. -/)]
noncomputable def convergentCrossedAxialPrecision (sigmaPerp sigmaParallel : ℝ) : ℝ :=
  1 / sigmaParallel ^ 2 + 1 / sigmaPerp ^ 2

/-- **Holographic $Gr_{\mathbb{C}}(2,4)$ Imaging Depth Recovery & Convergent Multi-Beam Volumetric Holography Theorem**:
Formalizes how the holographic $Gr_{\mathbb{C}}(2,4)$ depth-anisotropy channel and
convergent multi-beam holography (`docs/chats/IQ-Sampling-for-Signal-Phase.myst.md`,
Prompts 93–102; `docs/chats/Bell-Correlations-in-Atomic-Momentum.myst.md`, Step 4)
solve the 2D-to-3D volumetric imaging and synthesis problem:
1. **Exact 3D Depth Variance, 3D Trace, 3D Determinant, and 3D Core Bohm Recovery from 2D Screen Data**:
   Let `s_ortho = splat.projectOrthographic2D`, $\delta_d = splat.\mathrm{holographicDepthAnisotropy}$,
   $M_{\mathrm{depth}} = \operatorname{ddfThermalGr24Matrix}(\delta_d, \theta_z)$, and
   $R_{\mathrm{depth}} = |w_A^{\mathbb{C}}(M_{\mathrm{depth}})|^2 / |w_B^{\mathbb{C}}(M_{\mathrm{depth}})|^2$.
   Then:
   - $\operatorname{recoverDepthVarianceSq}(s_{\mathrm{ortho}}.\mathrm{covTrace}, R_{\mathrm{depth}}) = \sigma_3^2$,
   - $s_{\mathrm{ortho}}.\mathrm{covTrace} + \operatorname{recoverDepthVarianceSq}(s_{\mathrm{ortho}}.\mathrm{covTrace}, R_{\mathrm{depth}}) = \operatorname{Tr}\Sigma_{\mathrm{3D}}$,
   - $s_{\mathrm{ortho}}.\mathrm{covDet} \cdot \operatorname{recoverDepthVarianceSq}(s_{\mathrm{ortho}}.\mathrm{covTrace}, R_{\mathrm{depth}}) = \det\Sigma_{\mathrm{3D}}$,
   - $s_{\mathrm{ortho}}.\operatorname{coreBohmPotential}(m, \hbar) + \frac{\hbar^2}{4m}\frac{R_{\mathrm{depth}}}{s_{\mathrm{ortho}}.\mathrm{covTrace}} = Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}})$,
2. **Exact Perspective Focal-Range ($z_c^2$) Tomography**:
   For `s_persp = splat.projectPerspective2D f hf hz`:
   $$\operatorname{recoverFocalDepthSq}(f, s_{\mathrm{ortho}}.\mathrm{covTrace}, s_{\mathrm{persp}}.\mathrm{covTrace}) = z_c^2,$$
   $$f^2 \cdot \frac{s_{\mathrm{persp}}.\operatorname{coreBohmPotential}(m, \hbar)}{s_{\mathrm{ortho}}.\operatorname{coreBohmPotential}(m, \hbar)} = z_c^2,$$
3. **Convergent Crossed-Beam Confocal Axial Precision Compression & Synchronous $N$-Beam Coherent Gain**:
   For $0 < \sigma_\perp < \sigma_\parallel$, crossing two orthogonal beams boosts axial
   precision strictly above both the single-beam axial precision $1/\sigma_\parallel^2$
   and the collinear two-beam axial precision $2/\sigma_\parallel^2$:
   $$\frac{1}{\sigma_\parallel^2} < \frac{2}{\sigma_\parallel^2} < \operatorname{convergentCrossedAxialPrecision}(\sigma_\perp, \sigma_\parallel),$$
   and for $N_{\mathrm{beam}} > 1$ synchronous phase-locked beams with per-beam amplitude $A_0 > 0$,
   coherent focal intensity $(N_{\mathrm{beam}} A_0)^2$ exceeds incoherent intensity $N_{\mathrm{beam}} A_0^2$
   by the factor $N_{\mathrm{beam}}$:
   $$(N_{\mathrm{beam}} A_0)^2 = N_{\mathrm{beam}} \cdot (N_{\mathrm{beam}} A_0^2) \quad\text{and}\quad N_{\mathrm{beam}} A_0^2 < (N_{\mathrm{beam}} A_0)^2,$$
4. **Self-Calibrating Pilot-Tone Phase-Conjugation Identity**:
   Applying the conjugate phase correction $-\phi_{\mathrm{err}}$ to an aberrated twistor
   phase $\theta_z + \phi_{\mathrm{err}}$ restores the exact unaberrated $Gr_{\mathbb{C}}(2,4)$
   twistor matrix $\operatorname{ddfThermalGr24Matrix}(\delta_d, \theta_z + \phi_{\mathrm{err}} - \phi_{\mathrm{err}}) = M_{\mathrm{depth}}$. -/
@[blueprint "thm:signals-ddf-holographic-gr24-imaging-depth-recovery"
  (title := "Holographic Gr_C(2,4) imaging depth recovery and convergent multi-beam confocal theorem")
  (statement := /-- For any \texttt{splat : NormedTensorGaussianSplat3D} with $z_c > 0$, focal scale $f > 0$,
    $m > 0$, $\hbar \ne 0$, $0 < \sigma_\perp < \sigma_\parallel$, $N_{\mathrm{beam}} > 1$, and $A_0 > 0$:
    (1) $\operatorname{recoverDepthVarianceSq}(s_{\mathrm{ortho}}.\mathrm{covTrace}, R_{\mathrm{depth}}) = \sigma_3^2$,
    $s_{\mathrm{ortho}}.\mathrm{covTrace} + \operatorname{recoverDepthVarianceSq}(s_{\mathrm{ortho}}.\mathrm{covTrace}, R_{\mathrm{depth}}) = \operatorname{splat}.\mathrm{covTrace}$,
    $s_{\mathrm{ortho}}.\mathrm{covDet} \cdot \operatorname{recoverDepthVarianceSq}(s_{\mathrm{ortho}}.\mathrm{covTrace}, R_{\mathrm{depth}}) = \operatorname{splat}.\mathrm{covDet}$, and
    $s_{\mathrm{ortho}}.\operatorname{coreBohmPotential}(m,\hbar) + \frac{\hbar^2}{4m}\frac{R_{\mathrm{depth}}}{s_{\mathrm{ortho}}.\mathrm{covTrace}} = \operatorname{splat}.\operatorname{coreBohmPotential}(m,\hbar)$,
    (2) $\operatorname{recoverFocalDepthSq}(f, s_{\mathrm{ortho}}.\mathrm{covTrace}, s_{\mathrm{persp}}.\mathrm{covTrace}) = z_c^2$ and
    $f^2 (s_{\mathrm{persp}}.\operatorname{coreBohmPotential}(m,\hbar) / s_{\mathrm{ortho}}.\operatorname{coreBohmPotential}(m,\hbar)) = z_c^2$,
    (3) $1/\sigma_\parallel^2 < 2/\sigma_\parallel^2 < \operatorname{convergentCrossedAxialPrecision}(\sigma_\perp, \sigma_\parallel)$ and
    $N_{\mathrm{beam}} A_0^2 < (N_{\mathrm{beam}} A_0)^2 = N_{\mathrm{beam}} (N_{\mathrm{beam}} A_0^2)$, and
    (4) $\operatorname{ddfThermalGr24Matrix}(\delta_d, \theta_z + \phi_{\mathrm{err}} - \phi_{\mathrm{err}}) = M_{\mathrm{depth}}$. -/)
  (proof := /-- Combine the depth-channel ratio $R_{\mathrm{depth}} = (\sigma_1^2 + \sigma_2^2)/\sigma_3^2$
    from \texttt{splitMajor3D\_and\_holographic\_gr24\_projection\_identities} with field simplification on
    positive variances and traces. -/)]
theorem NormedTensorGaussianSplat3D.holographic_gr24_imaging_depth_recovery_and_convergent_beam_identities
    (splat : NormedTensorGaussianSplat3D)
    (focalScale m_boson hbar θ_z φ_err sigmaPerp sigmaParallel N_beam A0 : ℝ)
    (hf : 0 < focalScale) (hz : 0 < splat.centerZ)
    (hm : 0 < m_boson) (hhbar : hbar ≠ 0)
    (h_perp_pos : 0 < sigmaPerp) (h_perp_lt : sigmaPerp < sigmaParallel)
    (hN_gt : 1 < N_beam) (hA0_pos : 0 < A0) :
    let s_ortho := splat.projectOrthographic2D
    let s_persp := splat.projectPerspective2D focalScale hf hz
    let δ_d := splat.holographicDepthAnisotropy
    let M_depth := ddfThermalGr24Matrix δ_d θ_z
    let R_depth :=
      Complex.normSq (complexPluckerSinkAmplitudeA M_depth) /
        Complex.normSq (complexPluckerSinkAmplitudeB M_depth)
    let sigma3_sq_rec := recoverDepthVarianceSq s_ortho.covTrace R_depth
    sigma3_sq_rec = splat.sigma3 ^ 2 ∧
      s_ortho.covTrace + sigma3_sq_rec = splat.covTrace ∧
      s_ortho.covDet * sigma3_sq_rec = splat.covDet ∧
      s_ortho.coreBohmPotential m_boson hbar +
          (hbar ^ 2 / (4 * m_boson)) * (R_depth / s_ortho.covTrace) =
        splat.coreBohmPotential m_boson hbar ∧
      recoverFocalDepthSq focalScale s_ortho.covTrace s_persp.covTrace =
        splat.centerZ ^ 2 ∧
      focalScale ^ 2 *
          (s_persp.coreBohmPotential m_boson hbar /
            s_ortho.coreBohmPotential m_boson hbar) =
        splat.centerZ ^ 2 ∧
      1 / sigmaParallel ^ 2 < 2 / sigmaParallel ^ 2 ∧
      2 / sigmaParallel ^ 2 <
        convergentCrossedAxialPrecision sigmaPerp sigmaParallel ∧
      (N_beam * A0) ^ 2 = N_beam * (N_beam * A0 ^ 2) ∧
      N_beam * A0 ^ 2 < (N_beam * A0) ^ 2 ∧
      ddfThermalGr24Matrix δ_d (θ_z + φ_err - φ_err) = M_depth := by
  intro s_ortho s_persp δ_d M_depth R_depth sigma3_sq_rec
  have h_base :=
    splat.splitMajor3D_and_holographic_gr24_projection_identities
      focalScale m_boson hbar θ_z hf hz hm hhbar
  have h_R : R_depth = (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) / splat.sigma3 ^ 2 :=
    h_base.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2
  have hs1_ne : splat.sigma1 ≠ 0 := ne_of_gt splat.sigma1_pos
  have hs2_ne : splat.sigma2 ≠ 0 := ne_of_gt splat.sigma2_pos
  have hs3_ne : splat.sigma3 ≠ 0 := ne_of_gt splat.sigma3_pos
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have hf_ne : focalScale ≠ 0 := ne_of_gt hf
  have hz_ne : splat.centerZ ≠ 0 := ne_of_gt hz
  have h_lat_pos : 0 < splat.sigma1 ^ 2 + splat.sigma2 ^ 2 := by
    have : 0 < splat.sigma1 ^ 2 := sq_pos_of_pos splat.sigma1_pos
    have : 0 < splat.sigma2 ^ 2 := sq_pos_of_pos splat.sigma2_pos
    linarith
  have h_lat_ne : splat.sigma1 ^ 2 + splat.sigma2 ^ 2 ≠ 0 := ne_of_gt h_lat_pos
  have h_s3_rec : sigma3_sq_rec = splat.sigma3 ^ 2 := by
    dsimp [sigma3_sq_rec, recoverDepthVarianceSq, s_ortho,
      projectOrthographic2D, NormedTensorGaussianSplat2D.covTrace]
    rw [h_R]
    field_simp [h_lat_ne, hs3_ne]
  have h_tr_rec : s_ortho.covTrace + sigma3_sq_rec = splat.covTrace := by
    rw [h_s3_rec]
    dsimp [s_ortho, projectOrthographic2D, NormedTensorGaussianSplat2D.covTrace, covTrace]
  have h_det_rec : s_ortho.covDet * sigma3_sq_rec = splat.covDet := by
    rw [h_s3_rec]
    dsimp [s_ortho, projectOrthographic2D, NormedTensorGaussianSplat2D.covDet, covDet]
  have h_bohm_rec :
      s_ortho.coreBohmPotential m_boson hbar +
          (hbar ^ 2 / (4 * m_boson)) * (R_depth / s_ortho.covTrace) =
        splat.coreBohmPotential m_boson hbar := by
    rw [h_R]
    dsimp [s_ortho, projectOrthographic2D, NormedTensorGaussianSplat2D.covTrace,
      NormedTensorGaussianSplat2D.coreBohmPotential, coreBohmPotential]
    field_simp [h_lat_ne, hs1_ne, hs2_ne, hs3_ne, hm_ne]
  have h_z_tr :
      recoverFocalDepthSq focalScale s_ortho.covTrace s_persp.covTrace =
        splat.centerZ ^ 2 := by
    dsimp [recoverFocalDepthSq, s_ortho, s_persp, projectOrthographic2D,
      projectPerspective2D, NormedTensorGaussianSplat2D.covTrace]
    have h_persp_tr :
        (focalScale / splat.centerZ * splat.sigma1) ^ 2 +
            (focalScale / splat.centerZ * splat.sigma2) ^ 2 =
          (focalScale / splat.centerZ) ^ 2 * (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) := by
      ring
    rw [h_persp_tr]
    field_simp [hf_ne, hz_ne, h_lat_ne]
  have h_inv_lat_pos : 0 < 1 / splat.sigma1 ^ 2 + 1 / splat.sigma2 ^ 2 := by
    have : 0 < 1 / splat.sigma1 ^ 2 := one_div_pos.mpr (sq_pos_of_pos splat.sigma1_pos)
    have : 0 < 1 / splat.sigma2 ^ 2 := one_div_pos.mpr (sq_pos_of_pos splat.sigma2_pos)
    linarith
  have h_bohm_ortho_ne : s_ortho.coreBohmPotential m_boson hbar ≠ 0 := by
    dsimp [s_ortho, projectOrthographic2D, NormedTensorGaussianSplat2D.coreBohmPotential]
    have hh2 : 0 < hbar ^ 2 := sq_pos_of_ne_zero hhbar
    exact ne_of_gt (mul_pos (by positivity) h_inv_lat_pos)
  have h_persp_bohm := h_base.2.2.2.2.2.2.2.2.2.2.1
  have h_z_bohm :
      focalScale ^ 2 *
          (s_persp.coreBohmPotential m_boson hbar /
            s_ortho.coreBohmPotential m_boson hbar) =
        splat.centerZ ^ 2 := by
    rw [h_persp_bohm, mul_div_cancel_right₀ _ h_bohm_ortho_ne]
    field_simp [hf_ne]
  have h_par_pos : 0 < sigmaParallel := lt_trans h_perp_pos h_perp_lt
  have h_par_sq_pos : 0 < sigmaParallel ^ 2 := sq_pos_of_pos h_par_pos
  have h_prec1 : 1 / sigmaParallel ^ 2 < 2 / sigmaParallel ^ 2 := by
    exact div_lt_div_of_pos_right (by norm_num) h_par_sq_pos
  have h_prec2 :
      2 / sigmaParallel ^ 2 <
        convergentCrossedAxialPrecision sigmaPerp sigmaParallel := by
    unfold convergentCrossedAxialPrecision
    have h_sq_lt : sigmaPerp ^ 2 < sigmaParallel ^ 2 :=
      sq_lt_sq.mpr (by rw [abs_of_pos h_perp_pos, abs_of_pos h_par_pos]; exact h_perp_lt)
    have h_inv_lt : 1 / sigmaParallel ^ 2 < 1 / sigmaPerp ^ 2 :=
      one_div_lt_one_div_of_lt (sq_pos_of_pos h_perp_pos) h_sq_lt
    have h_two : 2 / sigmaParallel ^ 2 = 1 / sigmaParallel ^ 2 + 1 / sigmaParallel ^ 2 := by ring
    linarith
  have h_coh_eq : (N_beam * A0) ^ 2 = N_beam * (N_beam * A0 ^ 2) := by ring
  have h_coh_lt : N_beam * A0 ^ 2 < (N_beam * A0) ^ 2 := by
    rw [h_coh_eq]
    have hN_pos : 0 < N_beam := lt_trans zero_lt_one hN_gt
    have hNA2_pos : 0 < N_beam * A0 ^ 2 := mul_pos hN_pos (sq_pos_of_pos hA0_pos)
    nlinarith
  have h_phase_conj : ddfThermalGr24Matrix δ_d (θ_z + φ_err - φ_err) = M_depth := by
    dsimp [M_depth]
    rw [add_sub_cancel_right]
  exact ⟨h_s3_rec, h_tr_rec, h_det_rec, h_bohm_rec, h_z_tr, h_z_bohm,
    h_prec1, h_prec2, h_coh_eq, h_coh_lt, h_phase_conj⟩

/-! ## Higher-Rank $Gr_{\mathbb{C}}(3, n)$ Direct 3D Volumetric Imaging & 3-Element Vectorial Wave Model for Longitudinal Polarization (`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`) -/

/-- Left-multiplying any complex $3 \times n$ Grassmannian matrix $M_{\mathbb{C}} \in \mathbb{C}^{3 \times n}$
by a $3 \times 3$ complex row basis matrix $B \in \mathbb{C}^{3 \times 3}$ scales every
three-row Plücker minor $\Delta_{abc}^{\mathbb{C}}(B M_{\mathbb{C}})$ by $\det B$. -/
@[blueprint "lem:signals-ddf-complex-three-row-minor-basis-change"
  (title := "Complex 3×n three-row Plücker minor GL(3,ℂ) basis-change covariance")
  (statement := /-- For any $B\in\mathbb C^{3\times 3}$, $M_{\mathbb C}\in\mathbb C^{3\times n}$,
    and $a,b,c\in\operatorname{Fin}(n)$,
    $\Delta_{abc}^{\mathbb C}(B M_{\mathbb C}) = (\det B)\,\Delta_{abc}^{\mathbb C}(M_{\mathbb C})$. -/)
  (proof := /-- Expand $\det B$ via \texttt{Matrix.det\_fin\_three} and close by commutative ring algebra in $\mathbb C$. -/)
  (latexEnv := "lemma")]
lemma complexThreeRowMinor_basisChange {columnCount : ℕ}
    (basis : Matrix (Fin 3) (Fin 3) ℂ)
    (matrix : Matrix (Fin 3) (Fin columnCount) ℂ)
    (first second third : Fin columnCount) :
    complexThreeRowMinor (basis * matrix) first second third =
      basis.det * complexThreeRowMinor matrix first second third := by
  unfold complexThreeRowMinor
  rw [Matrix.det_fin_three]
  simp only [Matrix.mul_apply, Fin.sum_univ_three, Fin.isValue]
  ring

/-- Canonical $3 \times 6$ complex Grassmannian matrix $M_{\mathbb{C}}^{(3,6)}(a_1, a_2, a_3) \in \mathbb{C}^{3 \times 6}$
encoding a 3-element vectorial focal field $(a_1, a_2, a_3) = (E_x, E_y, E_z)$ or the
three principal axes of a `NormedTensorGaussianSplat3D` in a single rank-3 subspace
of $\mathbb{C}^6$ ($Gr_{\mathbb{C}}(3, 6)$, the self-dual rank-3 counterpart of $Gr_{\mathbb{C}}(2, 4)$). -/
@[blueprint "def:signals-ddf-gr36-volumetric-imaging-matrix"
  (title := "Canonical 3×6 complex Grassmannian Gr_C(3,6) volumetric imaging matrix")
  (statement := /-- Define the $3\times 6$ complex Grassmannian matrix
    $M_{\mathbb C}^{(3,6)}(a_1,a_2,a_3) = [\operatorname{diag}(a_1,a_2,a_3)\mid I_3]\in\mathbb C^{3\times 6}$. -/)]
def gr36VolumetricImagingMatrix (a1 a2 a3 : ℂ) : Matrix (Fin 3) (Fin 6) ℂ :=
  !![a1, 0, 0, 1, 0, 0;
     0, a2, 0, 0, 1, 0;
     0, 0, a3, 0, 0, 1]

/-- Direct $Gr_{\mathbb{C}}(3, 6)$ twistor embedding of a `NormedTensorGaussianSplat3D`
with 3D modal phases $(\phi_1, \phi_2, \phi_3)$, placing all three principal widths
$\sigma_1 e^{i\phi_1}, \sigma_2 e^{i\phi_2}, \sigma_3 e^{i\phi_3}$ into a single
rank-3 complex Grassmannian matrix without splitting into two $Gr_{\mathbb{C}}(2,4)$ projections. -/
@[blueprint "def:signals-ddf-splat3d-gr36-twistor-matrix"
  (title := "Direct Gr_C(3,6) rank-3 twistor embedding of NormedTensorGaussianSplat3D")
  (statement := /-- Embed \texttt{splat : NormedTensorGaussianSplat3D} with modal phases
    $(\phi_1,\phi_2,\phi_3)$ into $Gr_{\mathbb C}(3,6)$ via
    $a_j = \sigma_j(\cos\phi_j + i\sin\phi_j)$. -/)]
noncomputable def NormedTensorGaussianSplat3D.gr36TwistorMatrix
    (splat : NormedTensorGaussianSplat3D) (φ1 φ2 φ3 : ℝ) : Matrix (Fin 3) (Fin 6) ℂ :=
  gr36VolumetricImagingMatrix
    (↑(splat.sigma1 * Real.cos φ1) + Complex.I * ↑(splat.sigma1 * Real.sin φ1))
    (↑(splat.sigma2 * Real.cos φ2) + Complex.I * ↑(splat.sigma2 * Real.sin φ2))
    (↑(splat.sigma3 * Real.cos φ3) + Complex.I * ↑(splat.sigma3 * Real.sin φ3))

/-- **Higher-Rank $Gr_{\mathbb{C}}(3, 6)$ Direct 3D Volumetric Splat Imaging & Plücker Syzygy Theorem**:
Establishes that embedding a 3D Gaussian voxel (`NormedTensorGaussianSplat3D`) into the
rank-3 complex Grassmannian $Gr_{\mathbb{C}}(3, 6)$ (`M_3 = splat.gr36TwistorMatrix φ1 φ2 φ3`)
simultaneously encodes all 1D principal variances, all three 2D orthographic marginal
planes ($xy, xz, yz$), the full 3D covariance trace and determinant, the 3D core Bohm
quantum potential, and the $Gr_{\mathbb{C}}(2,4)$ depth ratio $R_{\mathrm{depth}}$ directly
as $3 \times 3$ Plücker minors (`complexThreeRowMinor`):
1. **Reference Minor Normalization**: $\Delta_{345}^{\mathbb{C}}(M_3) = 1$,
2. **Direct Single-Axis Principal Variances from $3 \times 3$ Plücker Minors**:
   $$|\Delta_{045}^{\mathbb{C}}(M_3)|^2 = \sigma_1^2, \qquad
   |\Delta_{315}^{\mathbb{C}}(M_3)|^2 = \sigma_2^2, \qquad
   |\Delta_{342}^{\mathbb{C}}(M_3)|^2 = \sigma_3^2,$$
3. **All Three 2D Orthographic Plane Marginals ($xy, xz, yz$) as $3 \times 3$ Plücker Minors**:
   $$|\Delta_{015}^{\mathbb{C}}(M_3)|^2 = \sigma_1^2\sigma_2^2 = \det\Sigma_{\mathrm{2D}}^{\mathrm{ortho}}, \qquad
   |\Delta_{042}^{\mathbb{C}}(M_3)|^2 = \sigma_1^2\sigma_3^2, \qquad
   |\Delta_{312}^{\mathbb{C}}(M_3)|^2 = \sigma_2^2\sigma_3^2,$$
4. **Full 3D Volumetric Covariance Determinant & Trace**:
   $$|\Delta_{012}^{\mathbb{C}}(M_3)|^2 = \sigma_1^2\sigma_2^2\sigma_3^2 = \det\Sigma_{\mathrm{3D}}, \qquad
   |\Delta_{045}^{\mathbb{C}}(M_3)|^2 + |\Delta_{315}^{\mathbb{C}}(M_3)|^2 + |\Delta_{342}^{\mathbb{C}}(M_3)|^2 = \operatorname{Tr}\Sigma_{\mathrm{3D}},$$
5. **Direct 3D Core Bohm Quantum Potential in $Gr_{\mathbb{C}}(3, 6)$ Plücker Coordinates**:
   $$\frac{\hbar^2}{4m}\,\frac{|\Delta_{312}^{\mathbb{C}}(M_3)|^2 + |\Delta_{042}^{\mathbb{C}}(M_3)|^2 + |\Delta_{015}^{\mathbb{C}}(M_3)|^2}{|\Delta_{012}^{\mathbb{C}}(M_3)|^2}
   = Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}),$$
6. **Exact Consistency Between $Gr_{\mathbb{C}}(3, 6)$ and $Gr_{\mathbb{C}}(2, 4)$ Depth Recovery**:
   $$\frac{|\Delta_{045}^{\mathbb{C}}(M_3)|^2 + |\Delta_{315}^{\mathbb{C}}(M_3)|^2}{|\Delta_{342}^{\mathbb{C}}(M_3)|^2}
   = \frac{|w_A^{\mathbb{C}}(M_{\mathrm{depth}})|^2}{|w_B^{\mathbb{C}}(M_{\mathrm{depth}})|^2}
   = \frac{\sigma_1^2 + \sigma_2^2}{\sigma_3^2},$$
7. **Universal 4-Term $Gr_{\mathbb{C}}(3, 6)$ Quadratic Plücker Syzygy**:
   $$\Delta_{012}^{\mathbb{C}}\Delta_{345}^{\mathbb{C}} - \Delta_{013}^{\mathbb{C}}\Delta_{245}^{\mathbb{C}} + \Delta_{014}^{\mathbb{C}}\Delta_{235}^{\mathbb{C}} - \Delta_{015}^{\mathbb{C}}\Delta_{234}^{\mathbb{C}} = 0.$$ -/
@[blueprint "thm:signals-ddf-gr36-volumetric-imaging-identities"
  (title := "Higher-rank Gr_C(3,6) direct 3D volumetric splat imaging and Plücker syzygy theorem")
  (statement := /-- For any \texttt{splat : NormedTensorGaussianSplat3D}, modal phases $\phi_1,\phi_2,\phi_3,\theta_z\in\mathbb R$,
    $m > 0$, $\hbar \ne 0$, and $M_3 = \operatorname{splat}.\operatorname{gr36TwistorMatrix}(\phi_1,\phi_2,\phi_3)$:
    (1) $\Delta_{345}^{\mathbb C}(M_3) = 1$,
    (2) $|\Delta_{045}^{\mathbb C}(M_3)|^2 = \sigma_1^2$, $|\Delta_{315}^{\mathbb C}(M_3)|^2 = \sigma_2^2$, $|\Delta_{342}^{\mathbb C}(M_3)|^2 = \sigma_3^2$,
    (3) $|\Delta_{015}^{\mathbb C}(M_3)|^2 = (\operatorname{splat}.\mathrm{projectOrthographic2D}).\mathrm{covDet}$,
    $|\Delta_{042}^{\mathbb C}(M_3)|^2 = \sigma_1^2\sigma_3^2$, $|\Delta_{312}^{\mathbb C}(M_3)|^2 = \sigma_2^2\sigma_3^2$,
    (4) $|\Delta_{012}^{\mathbb C}(M_3)|^2 = \operatorname{splat}.\mathrm{covDet}$ and
    $|\Delta_{045}^{\mathbb C}(M_3)|^2 + |\Delta_{315}^{\mathbb C}(M_3)|^2 + |\Delta_{342}^{\mathbb C}(M_3)|^2 = \operatorname{splat}.\mathrm{covTrace}$,
    (5) $\frac{\hbar^2}{4m}\frac{|\Delta_{312}^{\mathbb C}(M_3)|^2 + |\Delta_{042}^{\mathbb C}(M_3)|^2 + |\Delta_{015}^{\mathbb C}(M_3)|^2}{|\Delta_{012}^{\mathbb C}(M_3)|^2} = \operatorname{splat}.\operatorname{coreBohmPotential}(m,\hbar)$,
    (6) $(|\Delta_{045}^{\mathbb C}(M_3)|^2 + |\Delta_{315}^{\mathbb C}(M_3)|^2)/|\Delta_{342}^{\mathbb C}(M_3)|^2 = (\sigma_1^2 + \sigma_2^2)/\sigma_3^2$, and
    (7) $\Delta_{012}^{\mathbb C}\Delta_{345}^{\mathbb C} - \Delta_{013}^{\mathbb C}\Delta_{245}^{\mathbb C} + \Delta_{014}^{\mathbb C}\Delta_{235}^{\mathbb C} - \Delta_{015}^{\mathbb C}\Delta_{234}^{\mathbb C} = 0$. -/)
  (proof := /-- Evaluate each $3\times 3$ complex minor of \texttt{gr36VolumetricImagingMatrix},
    apply $\cos^2\phi_j + \sin^2\phi_j = 1$ and \texttt{Complex.normSq\_mul}, and invoke
    \texttt{complexThreeRowMinor\_pluecker}. -/)]
theorem NormedTensorGaussianSplat3D.gr36_volumetric_imaging_and_plucker_identities
    (splat : NormedTensorGaussianSplat3D) (φ1 φ2 φ3 m_boson hbar : ℝ)
    (hm : 0 < m_boson) :
    let M3 := splat.gr36TwistorMatrix φ1 φ2 φ3
    let s_ortho := splat.projectOrthographic2D
    complexThreeRowMinor M3 3 4 5 = 1 ∧
      Complex.normSq (complexThreeRowMinor M3 0 4 5) = splat.sigma1 ^ 2 ∧
      Complex.normSq (complexThreeRowMinor M3 3 1 5) = splat.sigma2 ^ 2 ∧
      Complex.normSq (complexThreeRowMinor M3 3 4 2) = splat.sigma3 ^ 2 ∧
      Complex.normSq (complexThreeRowMinor M3 0 1 5) = s_ortho.covDet ∧
      Complex.normSq (complexThreeRowMinor M3 0 4 2) = splat.sigma1 ^ 2 * splat.sigma3 ^ 2 ∧
      Complex.normSq (complexThreeRowMinor M3 3 1 2) = splat.sigma2 ^ 2 * splat.sigma3 ^ 2 ∧
      Complex.normSq (complexThreeRowMinor M3 0 1 2) = splat.covDet ∧
      Complex.normSq (complexThreeRowMinor M3 0 4 5) +
          Complex.normSq (complexThreeRowMinor M3 3 1 5) +
          Complex.normSq (complexThreeRowMinor M3 3 4 2) =
        splat.covTrace ∧
      (hbar ^ 2 / (4 * m_boson)) *
          ((Complex.normSq (complexThreeRowMinor M3 3 1 2) +
              Complex.normSq (complexThreeRowMinor M3 0 4 2) +
              Complex.normSq (complexThreeRowMinor M3 0 1 5)) /
            Complex.normSq (complexThreeRowMinor M3 0 1 2)) =
        splat.coreBohmPotential m_boson hbar ∧
      (Complex.normSq (complexThreeRowMinor M3 0 4 5) +
          Complex.normSq (complexThreeRowMinor M3 3 1 5)) /
          Complex.normSq (complexThreeRowMinor M3 3 4 2) =
        (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) / splat.sigma3 ^ 2 ∧
      complexThreeRowMinor M3 0 1 2 * complexThreeRowMinor M3 3 4 5 -
          complexThreeRowMinor M3 0 1 3 * complexThreeRowMinor M3 2 4 5 +
          complexThreeRowMinor M3 0 1 4 * complexThreeRowMinor M3 2 3 5 -
          complexThreeRowMinor M3 0 1 5 * complexThreeRowMinor M3 2 3 4 = 0 := by
  intro M3 s_ortho
  let a1 : ℂ := ↑(splat.sigma1 * Real.cos φ1) + Complex.I * ↑(splat.sigma1 * Real.sin φ1)
  let a2 : ℂ := ↑(splat.sigma2 * Real.cos φ2) + Complex.I * ↑(splat.sigma2 * Real.sin φ2)
  let a3 : ℂ := ↑(splat.sigma3 * Real.cos φ3) + Complex.I * ↑(splat.sigma3 * Real.sin φ3)
  have ha1 : Complex.normSq a1 = splat.sigma1 ^ 2 := by
    dsimp [a1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = splat.sigma1 ^ 2 * ((Real.cos φ1) ^ 2 + (Real.sin φ1) ^ 2) := by ring
      _ = splat.sigma1 ^ 2 := by rw [Real.cos_sq_add_sin_sq, mul_one]
  have ha2 : Complex.normSq a2 = splat.sigma2 ^ 2 := by
    dsimp [a2]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = splat.sigma2 ^ 2 * ((Real.cos φ2) ^ 2 + (Real.sin φ2) ^ 2) := by ring
      _ = splat.sigma2 ^ 2 := by rw [Real.cos_sq_add_sin_sq, mul_one]
  have ha3 : Complex.normSq a3 = splat.sigma3 ^ 2 := by
    dsimp [a3]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = splat.sigma3 ^ 2 * ((Real.cos φ3) ^ 2 + (Real.sin φ3) ^ 2) := by ring
      _ = splat.sigma3 ^ 2 := by rw [Real.cos_sq_add_sin_sq, mul_one]
  have hM3 : M3 = gr36VolumetricImagingMatrix a1 a2 a3 := rfl
  have hm_345 : complexThreeRowMinor M3 3 4 5 = 1 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have hm_045 : complexThreeRowMinor M3 0 4 5 = a1 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have hm_315 : complexThreeRowMinor M3 3 1 5 = a2 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have hm_342 : complexThreeRowMinor M3 3 4 2 = a3 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have hm_015 : complexThreeRowMinor M3 0 1 5 = a1 * a2 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have hm_042 : complexThreeRowMinor M3 0 4 2 = a1 * a3 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have hm_312 : complexThreeRowMinor M3 3 1 2 = a2 * a3 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have hm_012 : complexThreeRowMinor M3 0 1 2 = a1 * a2 * a3 := by
    rw [hM3]
    dsimp [gr36VolumetricImagingMatrix, complexThreeRowMinor,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_two,
      Matrix.cons_val_three, Matrix.cons_val_four, Matrix.vecHead, Matrix.vecTail]
    ring
  have h_n045 : Complex.normSq (complexThreeRowMinor M3 0 4 5) = splat.sigma1 ^ 2 := by
    rw [hm_045, ha1]
  have h_n315 : Complex.normSq (complexThreeRowMinor M3 3 1 5) = splat.sigma2 ^ 2 := by
    rw [hm_315, ha2]
  have h_n342 : Complex.normSq (complexThreeRowMinor M3 3 4 2) = splat.sigma3 ^ 2 := by
    rw [hm_342, ha3]
  have h_n015 : Complex.normSq (complexThreeRowMinor M3 0 1 5) = s_ortho.covDet := by
    rw [hm_015, Complex.normSq_mul, ha1, ha2]
    rfl
  have h_n042 :
      Complex.normSq (complexThreeRowMinor M3 0 4 2) = splat.sigma1 ^ 2 * splat.sigma3 ^ 2 := by
    rw [hm_042, Complex.normSq_mul, ha1, ha3]
  have h_n312 :
      Complex.normSq (complexThreeRowMinor M3 3 1 2) = splat.sigma2 ^ 2 * splat.sigma3 ^ 2 := by
    rw [hm_312, Complex.normSq_mul, ha2, ha3]
  have h_n012 : Complex.normSq (complexThreeRowMinor M3 0 1 2) = splat.covDet := by
    rw [hm_012, Complex.normSq_mul, Complex.normSq_mul, ha1, ha2, ha3]
    rfl
  have h_trace :
      Complex.normSq (complexThreeRowMinor M3 0 4 5) +
          Complex.normSq (complexThreeRowMinor M3 3 1 5) +
          Complex.normSq (complexThreeRowMinor M3 3 4 2) =
        splat.covTrace := by
    rw [h_n045, h_n315, h_n342]
    rfl
  have hs1_ne : splat.sigma1 ≠ 0 := ne_of_gt splat.sigma1_pos
  have hs2_ne : splat.sigma2 ≠ 0 := ne_of_gt splat.sigma2_pos
  have hs3_ne : splat.sigma3 ≠ 0 := ne_of_gt splat.sigma3_pos
  have hm_ne : m_boson ≠ 0 := ne_of_gt hm
  have h_bohm :
      (hbar ^ 2 / (4 * m_boson)) *
          ((Complex.normSq (complexThreeRowMinor M3 3 1 2) +
              Complex.normSq (complexThreeRowMinor M3 0 4 2) +
              Complex.normSq (complexThreeRowMinor M3 0 1 5)) /
            Complex.normSq (complexThreeRowMinor M3 0 1 2)) =
        splat.coreBohmPotential m_boson hbar := by
    rw [h_n312, h_n042, h_n015, h_n012]
    dsimp [s_ortho, projectOrthographic2D, NormedTensorGaussianSplat2D.covDet,
      covDet, coreBohmPotential]
    field_simp [hs1_ne, hs2_ne, hs3_ne, hm_ne]
  have h_ratio :
      (Complex.normSq (complexThreeRowMinor M3 0 4 5) +
          Complex.normSq (complexThreeRowMinor M3 3 1 5)) /
          Complex.normSq (complexThreeRowMinor M3 3 4 2) =
        (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) / splat.sigma3 ^ 2 := by
    rw [h_n045, h_n315, h_n342]
  have h_plucker := complexThreeRowMinor_pluecker M3 0 1 2 3 4 5
  exact ⟨hm_345, h_n045, h_n315, h_n342, h_n015, h_n042, h_n312, h_n012,
    h_trace, h_bohm, h_ratio, h_plucker⟩

/-- Radial (transverse) electric-field component $E_r(E_0, \theta) = E_0 \cos\theta$
after high-NA geometric ray bending at convergence angle $\theta$ in the Debye–Wolf
vectorial diffraction model (`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, lines 16–39). -/
@[blueprint "def:signals-ddf-debye-wolf-radial-component"
  (title := "Debye-Wolf high-NA transverse radial electric field component E_0 cos θ")
  (statement := /-- Define $\operatorname{debyeWolfRadialComponent}(E_0, \theta) = E_0 \cos\theta$. -/)]
noncomputable def debyeWolfRadialComponent (E0 θ : ℝ) : ℝ :=
  E0 * Real.cos θ

/-- Longitudinal ($z$-axis) electric-field component $E_z(E_0, \theta) = E_0 \sin\theta$
generated by high-NA geometric polarization tilting of a radially polarized beam at
convergence angle $\theta$ (`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, lines 23–39). -/
@[blueprint "def:signals-ddf-debye-wolf-longitudinal-component"
  (title := "Debye-Wolf high-NA longitudinal electric field component E_0 sin θ")
  (statement := /-- Define $\operatorname{debyeWolfLongitudinalComponent}(E_0, \theta) = E_0 \sin\theta$. -/)]
noncomputable def debyeWolfLongitudinalComponent (E0 θ : ℝ) : ℝ :=
  E0 * Real.sin θ

/-- 3-element Debye–Wolf focal electric field vector
$\mathbf{E}_{\mathrm{DW}}(E_0, \theta, \phi) = (E_0\cos\theta\cos\phi,\; E_0\cos\theta\sin\phi,\; E_0\sin\theta)$
for a radially polarized ray at convergence polar angle $\theta$ and pupil azimuth $\phi$
(`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, lines 31–44). -/
@[blueprint "def:signals-ddf-debye-wolf-ray-vec3"
  (title := "3-element Debye-Wolf focal electric field vector [E_x, E_y, E_z]^T")
  (statement := /-- Define the 3-element Debye--Wolf electric field vector at convergence
    angle $\theta$ and azimuth $\phi$:
    $(E_0\cos\theta\cos\phi,\; E_0\cos\theta\sin\phi,\; E_0\sin\theta)$. -/)]
noncomputable def debyeWolfRayVec3 (E0 θ φ : ℝ) : ℝ × ℝ × ℝ :=
  (E0 * Real.cos θ * Real.cos φ, E0 * Real.cos θ * Real.sin φ, E0 * Real.sin θ)

/-- Hyperbolic dielectric metasurface phase profile
$\Phi(r; f, \lambda_0) = -\frac{2\pi}{\lambda_0}\left(\sqrt{r^2 + f^2} - f\right)$
imparted by sub-wavelength $\mathrm{Si}$ or $\mathrm{TiO_2}$ nanopillars to convert a
planar radially polarized CW wavefront into a spherical high-NA converging wave
(`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, lines 135–145). -/
@[blueprint "def:signals-ddf-hyperbolic-metasurface-phase"
  (title := "High-NA dielectric metasurface hyperbolic lens phase profile Φ(r; f, λ_0)")
  (statement := /-- Define $\operatorname{hyperbolicMetasurfacePhase}(r, f, \lambda_0)
    = -\frac{2\pi}{\lambda_0}\left(\sqrt{r^2 + f^2} - f\right)$. -/)]
noncomputable def hyperbolicMetasurfacePhase (r f lambda0 : ℝ) : ℝ :=
  -(2 * Real.pi / lambda0) * (Real.sqrt (r ^ 2 + f ^ 2) - f)

/-- Spatially varying $2 \times 2$ local birefringent half-waveplate Jones matrix
$J_{\mathrm{pillar}}(\theta) = \begin{pmatrix} \cos\theta & \sin\theta \\ \sin\theta & -\cos\theta \end{pmatrix}$
of a dielectric metasurface nanopillar oriented at fast-axis angle $\theta / 2$,
which rotates an $x$-polarized input $(1, 0)^T$ into the local radial polarization
$(\cos\theta, \sin\theta)^T$ (`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, lines 146–167). -/
@[blueprint "def:signals-ddf-radial-nanopillar-jones-matrix"
  (title := "Local birefringent nanopillar radial-polarization Jones matrix J(θ)")
  (statement := /-- Define the $2\times 2$ local nanopillar Jones matrix
    $J_{\mathrm{pillar}}(\theta) = \begin{pmatrix} \cos\theta & \sin\theta \\ \sin\theta & -\cos\theta \end{pmatrix}$. -/)]
noncomputable def radialNanopillarJonesMatrix (θ : ℝ) : Matrix (Fin 2) (Fin 2) ℝ :=
  !![Real.cos θ, Real.sin θ;
     Real.sin θ, -Real.cos θ]

/-- Longitudinal electric field $E_{z,\mathrm{ENZ}} = \frac{\varepsilon_{\mathrm{air}}}{\varepsilon_{\mathrm{ENZ}}} E_{z,\mathrm{air}}$
inside an ultra-thin Epsilon-Near-Zero (ENZ) coating (such as ITO or AZO on a lignin
substrate) derived from Maxwell's normal electric displacement continuity
$D_{z,\mathrm{air}} = \varepsilon_{\mathrm{air}} E_{z,\mathrm{air}} = \varepsilon_{\mathrm{ENZ}} E_{z,\mathrm{ENZ}} = D_{z,\mathrm{ENZ}}$
(`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, lines 169–199). -/
@[blueprint "def:signals-ddf-enz-boundary-longitudinal-field"
  (title := "Thin-film ENZ boundary longitudinal electric field E_z,ENZ = (ε_air / ε_ENZ) E_z,air")
  (statement := /-- Define $\operatorname{enzBoundaryLongitudinalField}(\varepsilon_{\mathrm{air}}, \varepsilon_{\mathrm{ENZ}}, E_{z,\mathrm{air}})
    = (\varepsilon_{\mathrm{air}} / \varepsilon_{\mathrm{ENZ}}) E_{z,\mathrm{air}}$. -/)]
noncomputable def enzBoundaryLongitudinalField (epsAir epsEnz EzAir : ℝ) : ℝ :=
  (epsAir / epsEnz) * EzAir

/-- Lossless thin-film ENZ longitudinal intensity enhancement factor
$\Gamma_{\mathrm{ENZ}}(\varepsilon_{\mathrm{air}}, \varepsilon_{\mathrm{ENZ}}) = \left(\frac{\varepsilon_{\mathrm{air}}}{\varepsilon_{\mathrm{ENZ}}}\right)^2$
(`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, lines 200–208). -/
@[blueprint "def:signals-ddf-enz-boundary-intensity-enhancement"
  (title := "Thin-film ENZ longitudinal intensity enhancement factor (ε_air / ε_ENZ)²")
  (statement := /-- Define $\operatorname{enzBoundaryIntensityEnhancement}(\varepsilon_{\mathrm{air}}, \varepsilon_{\mathrm{ENZ}})
    = (\varepsilon_{\mathrm{air}} / \varepsilon_{\mathrm{ENZ}})^2$. -/)]
noncomputable def enzBoundaryIntensityEnhancement (epsAir epsEnz : ℝ) : ℝ :=
  (epsAir / epsEnz) ^ 2

/-- **3-Element Vectorial Longitudinal Polarization, Counter-Polarization Cancellation, ZRI Collimation vs. Extinction, High-NA Dielectric Metasurface, & Thin-Film ENZ-Lignin Amplification Theorem**:
Formalizes the complete optical physics of `data/chats/Vectorial-Wave-Model-for-Longitudinal-Polarization.md`:
1. **3-Element Debye–Wolf Vectorial Norm Preservation**:
   For any ray $(E_x, E_y, E_z) = \operatorname{debyeWolfRayVec3}(E_0, \theta, \phi)$,
   $$E_x^2 + E_y^2 + E_z^2 = E_0^2,$$
2. **The Counter-Polarization Trick (Diametrically Opposite Azimuths $\phi$ and $\phi + \pi$)**:
   Summing two opposite radially polarized rays $\mathbf{E}_{\mathrm{DW}}(E_0, \theta, \phi)$ and
   $\mathbf{E}_{\mathrm{DW}}(E_0, \theta, \phi + \pi)$ at the geometric focus:
   - Transverse $x$-components cancel identically: $E_x(\phi) + E_x(\phi + \pi) = 0$,
   - Transverse $y$-components cancel identically: $E_y(\phi) + E_y(\phi + \pi) = 0$,
   - Longitudinal $z$-components interfere constructively: $E_z(\phi) + E_z(\phi + \pi) = 2 E_0 \sin\theta$,
     yielding on-axis longitudinal intensity $(E_z(\phi) + E_z(\phi + \pi))^2 = 4 E_0^2 \sin^2\theta$,
3. **Why 2D Jones Calculus & 2D Scalar Gerchberg–Saxton Fail at High NA ($\sin\theta \ne 0$)**:
   Because 2D paraxial Jones calculus predicts $E_{z,\mathrm{2DJones}} = 0$, its relative error
   on the on-axis longitudinal focal intensity is identically $100\%$:
   $$\frac{(2 E_0 \sin\theta)^2 - 0}{(2 E_0 \sin\theta)^2} = 1,$$
4. **Why Bulk Zero-Refractive-Index (ZRI, $n_{\mathrm{ZRI}} = 0$) Media Kill $E_z$ at the Focus Yet Flatten Upstream Phase Aberrations**:
   For $E_z^{\mathrm{bulk}}(n_{\mathrm{ZRI}}) = E_0 n_{\mathrm{ZRI}} \sin\theta_{\mathrm{in}}$ and
   upstream phase aberration $\Delta\Phi_{\mathrm{ZRI}}(n_{\mathrm{ZRI}}) = n_{\mathrm{ZRI}} k_0 \Delta L$:
   $$E_z^{\mathrm{bulk}}(0) = 0 \quad\text{and}\quad \Delta\Phi_{\mathrm{ZRI}}(0) = 0,$$
5. **Stage 1 High-NA Dielectric Metasurface Hyperbolic Phase Mask & Nanopillar Jones Laws**:
   - On-axis zero: $\Phi(0; f, \lambda_0) = 0$ (for $f > 0$),
   - Off-axis phase advance: $\Phi(r; f, \lambda_0) < 0$ (for $r \ne 0, f > 0, \lambda_0 > 0$),
   - Exact Optical Path Length (OPL) focal phase equalization ($\forall r \in \mathbb{R}, \lambda_0 \ne 0$):
     $$\Phi(r; f, \lambda_0) + \frac{2\pi}{\lambda_0}\sqrt{r^2 + f^2} = \frac{2\pi f}{\lambda_0},$$
   - Local nanopillar Jones radial-conversion unitarity & determinant:
     $$J_{\mathrm{pillar}}(\theta)_{0,0}^2 + J_{\mathrm{pillar}}(\theta)_{1,0}^2 = 1 \quad\text{and}\quad \det J_{\mathrm{pillar}}(\theta) = -1,$$
6. **Stage 2 Thin-Film ENZ-Lignin Boundary Continuity ($D_{z,\mathrm{air}} = D_{z,\mathrm{ENZ}}$), $100\times$–$400\times$ Benchmark Window, and Loss-Regularized Drude Ceiling**:
   - Normal displacement continuity ($\varepsilon_{\mathrm{ENZ}} \ne 0$):
     $$\varepsilon_{\mathrm{ENZ}} \cdot \operatorname{enzBoundaryLongitudinalField}(\varepsilon_{\mathrm{air}}, \varepsilon_{\mathrm{ENZ}}, E_{z,\mathrm{air}}) = \varepsilon_{\mathrm{air}} E_{z,\mathrm{air}},$$
   - Exact $100\times$ and $400\times$ intensity benchmarks (`Vectorial-Wave-Model-for-Longitudinal-Polarization.md`, line 204):
     $$\Gamma_{\mathrm{ENZ}}(1, 1/10) = 100 \quad\text{and}\quad \Gamma_{\mathrm{ENZ}}(1, 1/20) = 400,$$
   - Monotonic $[100, 400]$ enhancement window for $1/20 \le \varepsilon_{\mathrm{ENZ}} \le 1/10$:
     $$100 \le \Gamma_{\mathrm{ENZ}}(1, \varepsilon_{\mathrm{ENZ}}) \le 400,$$
   - Loss-regularized Drude ENZ ceiling ($\varepsilon_i \ne 0$):
     $$\Gamma_{\mathrm{ENZ,reg}}(\varepsilon_{\mathrm{air}}, \varepsilon_r, \varepsilon_i) \le \Gamma_{\mathrm{ENZ,reg}}(\varepsilon_{\mathrm{air}}, 0, \varepsilon_i) = \frac{\varepsilon_{\mathrm{air}}^2}{\varepsilon_i^2}.$$ -/
@[blueprint "thm:signals-ddf-vectorial-longitudinal-polarization-metasurface-enz"
  (title := "3-element vectorial longitudinal polarization, metasurface phase mask, ZRI collimation, and ENZ-lignin boundary amplification theorem")
  (statement := /-- For any $E_0, \theta, \phi, r, f, \lambda_0, k_0, \Delta L, \varepsilon_{\mathrm{air}}, \varepsilon_{\mathrm{ENZ}}, E_{z,\mathrm{air}}, \varepsilon_r, \varepsilon_i \in \mathbb R$
    with $E_0 \ne 0$, $\sin\theta \ne 0$, $r \ne 0$, $f > 0$, $\lambda_0 > 0$, $1/20 \le \varepsilon_{\mathrm{ENZ}} \le 1/10$, and $\varepsilon_i \ne 0$:
    (1) $E_x(\phi)^2 + E_y(\phi)^2 + E_z(\phi)^2 = E_0^2$,
    (2) $E_x(\phi) + E_x(\phi + \pi) = 0$, $E_y(\phi) + E_y(\phi + \pi) = 0$, and
    $E_z(\phi) + E_z(\phi + \pi) = 2 E_0 \sin\theta$,
    (3) $((2 E_0 \sin\theta)^2 - 0) / (2 E_0 \sin\theta)^2 = 1$,
    (4) $E_0 \cdot 0 \cdot \sin\theta = 0$ and $0 \cdot k_0 \cdot \Delta L = 0$,
    (5) $\Phi(0, f, \lambda_0) = 0$, $\Phi(r, f, \lambda_0) < 0$, and
    $\Phi(r, f, \lambda_0) + \frac{2\pi}{\lambda_0}\sqrt{r^2 + f^2} = \frac{2\pi f}{\lambda_0}$,
    (6) $J_{\mathrm{pillar}}(\theta)_{0,0}^2 + J_{\mathrm{pillar}}(\theta)_{1,0}^2 = 1$ and $\det J_{\mathrm{pillar}}(\theta) = -1$,
    (7) $\varepsilon_{\mathrm{ENZ}} \cdot \operatorname{enzBoundaryLongitudinalField}(\varepsilon_{\mathrm{air}}, \varepsilon_{\mathrm{ENZ}}, E_{z,\mathrm{air}}) = \varepsilon_{\mathrm{air}} E_{z,\mathrm{air}}$,
    $\Gamma_{\mathrm{ENZ}}(1, 1/10) = 100$, $\Gamma_{\mathrm{ENZ}}(1, 1/20) = 400$, and
    $100 \le \Gamma_{\mathrm{ENZ}}(1, \varepsilon_{\mathrm{ENZ}}) \le 400$, and
    (8) $\Gamma_{\mathrm{ENZ,reg}}(\varepsilon_{\mathrm{air}}, \varepsilon_r, \varepsilon_i) \le \Gamma_{\mathrm{ENZ,reg}}(\varepsilon_{\mathrm{air}}, 0, \varepsilon_i) = \varepsilon_{\mathrm{air}}^2 / \varepsilon_i^2$. -/)
  (proof := /-- Combine $\cos(\phi+\pi) = -\cos\phi$, $\sin(\phi+\pi) = -\sin\phi$,
    $\cos^2\alpha + \sin^2\alpha = 1$, $\sqrt{r^2 + f^2} > f$ for $r \ne 0, f > 0$,
    \texttt{Matrix.det\_fin\_two}, and reciprocal square monotonicity on $[1/20, 1/10]$. -/)]
theorem vectorial_longitudinal_polarization_metasurface_and_enz_identities
    (E0 θ φ r f lambda0 k0 deltaL epsAir epsEnz EzAir epsReal epsImag : ℝ)
    (hE0 : E0 ≠ 0) (hsin : Real.sin θ ≠ 0)
    (hr : r ≠ 0) (hf : 0 < f) (hlambda : 0 < lambda0)
    (heps_lo : (1 / 20 : ℝ) ≤ epsEnz) (heps_hi : epsEnz ≤ (1 / 10 : ℝ))
    (heps_imag : epsImag ≠ 0) :
    let ray1 := debyeWolfRayVec3 E0 θ φ
    let ray2 := debyeWolfRayVec3 E0 θ (φ + Real.pi)
    ray1.1 ^ 2 + ray1.2.1 ^ 2 + ray1.2.2 ^ 2 = E0 ^ 2 ∧
      ray1.1 + ray2.1 = 0 ∧
      ray1.2.1 + ray2.2.1 = 0 ∧
      ray1.2.2 + ray2.2.2 = 2 * debyeWolfLongitudinalComponent E0 θ ∧
      ((ray1.2.2 + ray2.2.2) ^ 2 - 0) / (ray1.2.2 + ray2.2.2) ^ 2 = 1 ∧
      E0 * (0 : ℝ) * Real.sin θ = 0 ∧
      (0 : ℝ) * k0 * deltaL = 0 ∧
      hyperbolicMetasurfacePhase 0 f lambda0 = 0 ∧
      hyperbolicMetasurfacePhase r f lambda0 < 0 ∧
      hyperbolicMetasurfacePhase r f lambda0 +
          (2 * Real.pi / lambda0) * Real.sqrt (r ^ 2 + f ^ 2) =
        (2 * Real.pi * f) / lambda0 ∧
      (radialNanopillarJonesMatrix θ 0 0) ^ 2 +
          (radialNanopillarJonesMatrix θ 1 0) ^ 2 = 1 ∧
      (radialNanopillarJonesMatrix θ).det = -1 ∧
      epsEnz * enzBoundaryLongitudinalField epsAir epsEnz EzAir = epsAir * EzAir ∧
      enzBoundaryIntensityEnhancement 1 (1 / 10) = 100 ∧
      enzBoundaryIntensityEnhancement 1 (1 / 20) = 400 ∧
      100 ≤ enzBoundaryIntensityEnhancement 1 epsEnz ∧
      enzBoundaryIntensityEnhancement 1 epsEnz ≤ 400 ∧
      regularizedEnzEnhancement epsAir epsReal epsImag ≤
        regularizedEnzEnhancement epsAir 0 epsImag ∧
      regularizedEnzEnhancement epsAir 0 epsImag = epsAir ^ 2 / epsImag ^ 2 := by
  intro ray1 ray2
  have h_norm : ray1.1 ^ 2 + ray1.2.1 ^ 2 + ray1.2.2 ^ 2 = E0 ^ 2 := by
    dsimp [ray1, debyeWolfRayVec3]
    calc
      (E0 * Real.cos θ * Real.cos φ) ^ 2 +
          (E0 * Real.cos θ * Real.sin φ) ^ 2 +
          (E0 * Real.sin θ) ^ 2 =
        E0 ^ 2 * ((Real.cos θ) ^ 2 * ((Real.cos φ) ^ 2 + (Real.sin φ) ^ 2) +
          (Real.sin θ) ^ 2) := by ring
      _ = E0 ^ 2 * ((Real.cos θ) ^ 2 * 1 + (Real.sin θ) ^ 2) := by
        rw [Real.cos_sq_add_sin_sq φ]
      _ = E0 ^ 2 * 1 := by
        rw [mul_one, Real.cos_sq_add_sin_sq θ]
      _ = E0 ^ 2 := mul_one _
  have h_ex : ray1.1 + ray2.1 = 0 := by
    dsimp [ray1, ray2, debyeWolfRayVec3]
    rw [Real.cos_add_pi]
    ring
  have h_ey : ray1.2.1 + ray2.2.1 = 0 := by
    dsimp [ray1, ray2, debyeWolfRayVec3]
    rw [Real.sin_add_pi]
    ring
  have h_ez : ray1.2.2 + ray2.2.2 = 2 * debyeWolfLongitudinalComponent E0 θ := by
    dsimp [ray1, ray2, debyeWolfRayVec3, debyeWolfLongitudinalComponent]
    ring
  have h_ez_ne : ray1.2.2 + ray2.2.2 ≠ 0 := by
    rw [h_ez]
    dsimp [debyeWolfLongitudinalComponent]
    exact mul_ne_zero two_ne_zero (mul_ne_zero hE0 hsin)
  have h_err : ((ray1.2.2 + ray2.2.2) ^ 2 - 0) / (ray1.2.2 + ray2.2.2) ^ 2 = 1 := by
    rw [sub_zero]
    exact div_self (pow_ne_zero 2 h_ez_ne)
  have h_zri1 : E0 * (0 : ℝ) * Real.sin θ = 0 := by ring
  have h_zri2 : (0 : ℝ) * k0 * deltaL = 0 := by ring
  have h_phi0 : hyperbolicMetasurfacePhase 0 f lambda0 = 0 := by
    unfold hyperbolicMetasurfacePhase
    have h_sqrt_f : Real.sqrt (0 ^ 2 + f ^ 2) = f := by
      rw [sq_eq_zero_iff.mpr rfl, zero_add, Real.sqrt_sq (le_of_lt hf)]
    rw [h_sqrt_f, sub_self, mul_zero]
  have h_phi_neg : hyperbolicMetasurfacePhase r f lambda0 < 0 := by
    unfold hyperbolicMetasurfacePhase
    have hr2_pos : 0 < r ^ 2 := sq_pos_of_ne_zero hr
    have hf_lt : f < Real.sqrt (r ^ 2 + f ^ 2) := by
      calc
        f = Real.sqrt (f ^ 2) := (Real.sqrt_sq (le_of_lt hf)).symm
        _ < Real.sqrt (r ^ 2 + f ^ 2) :=
          Real.sqrt_lt_sqrt (sq_nonneg f) (by linarith)
    have h_diff_pos : 0 < Real.sqrt (r ^ 2 + f ^ 2) - f := sub_pos.mpr hf_lt
    have h_pref_pos : 0 < 2 * Real.pi / lambda0 :=
      div_pos (mul_pos two_pos Real.pi_pos) hlambda
    linarith [mul_pos h_pref_pos h_diff_pos]
  have h_opl :
      hyperbolicMetasurfacePhase r f lambda0 +
          (2 * Real.pi / lambda0) * Real.sqrt (r ^ 2 + f ^ 2) =
        (2 * Real.pi * f) / lambda0 := by
    unfold hyperbolicMetasurfacePhase
    ring
  have h_j_unit :
      (radialNanopillarJonesMatrix θ 0 0) ^ 2 +
          (radialNanopillarJonesMatrix θ 1 0) ^ 2 = 1 := by
    dsimp [radialNanopillarJonesMatrix]
    exact Real.cos_sq_add_sin_sq θ
  have h_j_det : (radialNanopillarJonesMatrix θ).det = -1 := by
    unfold radialNanopillarJonesMatrix
    rw [Matrix.det_fin_two]
    simp only [Fin.isValue, Matrix.of_apply, Matrix.cons_val',
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val_fin_one]
    nlinarith [Real.cos_sq_add_sin_sq θ]
  have heps_pos : 0 < epsEnz := lt_of_lt_of_le (by norm_num) heps_lo
  have heps_ne : epsEnz ≠ 0 := ne_of_gt heps_pos
  have h_dz : epsEnz * enzBoundaryLongitudinalField epsAir epsEnz EzAir = epsAir * EzAir := by
    unfold enzBoundaryLongitudinalField
    field_simp [heps_ne]
  have h_100 : enzBoundaryIntensityEnhancement 1 (1 / 10) = 100 := by
    unfold enzBoundaryIntensityEnhancement
    norm_num
  have h_400 : enzBoundaryIntensityEnhancement 1 (1 / 20) = 400 := by
    unfold enzBoundaryIntensityEnhancement
    norm_num
  have h_ge_100 : 100 ≤ enzBoundaryIntensityEnhancement 1 epsEnz := by
    rw [← h_100]
    unfold enzBoundaryIntensityEnhancement
    have h_div : (1 : ℝ) / (1 / 10 : ℝ) ≤ 1 / epsEnz :=
      one_div_le_one_div_of_le heps_pos heps_hi
    have h_pos10 : 0 ≤ (1 : ℝ) / (1 / 10 : ℝ) := by norm_num
    nlinarith
  have h_le_400 : enzBoundaryIntensityEnhancement 1 epsEnz ≤ 400 := by
    rw [← h_400]
    unfold enzBoundaryIntensityEnhancement
    have h_div : 1 / epsEnz ≤ (1 : ℝ) / (1 / 20 : ℝ) :=
      one_div_le_one_div_of_le (by norm_num) heps_lo
    have h_pos_inv : 0 ≤ 1 / epsEnz := one_div_nonneg.mpr (le_of_lt heps_pos)
    nlinarith
  have h_imag_sq : 0 < epsImag ^ 2 := sq_pos_of_ne_zero heps_imag
  have h_reg_le :
      regularizedEnzEnhancement epsAir epsReal epsImag ≤
        regularizedEnzEnhancement epsAir 0 epsImag := by
    unfold regularizedEnzEnhancement
    rw [zero_pow two_ne_zero, zero_add]
    exact div_le_div_of_nonneg_left (sq_nonneg epsAir) h_imag_sq
      (by linarith [sq_nonneg epsReal])
  have h_reg_0 : regularizedEnzEnhancement epsAir 0 epsImag = epsAir ^ 2 / epsImag ^ 2 := by
    unfold regularizedEnzEnhancement
    rw [zero_pow two_ne_zero, zero_add]
  exact ⟨h_norm, h_ex, h_ey, h_ez, h_err, h_zri1, h_zri2, h_phi0, h_phi_neg,
    h_opl, h_j_unit, h_j_det, h_dz, h_100, h_400, h_ge_100, h_le_400, h_reg_le, h_reg_0⟩

/-! ## Epsilon-Near-Zero (ENZ) & Hyperbolic Metamaterials (`rGO-polyCBD-SS-Lignin`, Argon/Ionosphere Trivelpiece–Gould Plasma, Denisov Mode Conversion, and TNSA-$p\text{-}^{11}\text{B}$ / $s\text{CO}_2$ Energy Ledger) -/

/-- Disulfide electro-thermal $90^\circ$ flake-rotation switch above $T_v = 115^\circ\text{C}$
(`IQ-Sampling-for-Signal-Phase.md`, line 15789), swapping the in-plane and out-of-plane
principal permittivities $(\varepsilon_\parallel, \varepsilon_\perp) \mapsto (\varepsilon_\perp, \varepsilon_\parallel)$
to convert a Type-II hyperbolic reflector ($\varepsilon_\parallel < 0, \varepsilon_\perp > 0$)
into a Type-I sub-wavelength transmission needle ($\varepsilon_\parallel^{(90^\circ)} > 0, \varepsilon_\perp^{(90^\circ)} < 0$). -/
@[blueprint "def:signals-ddf-rotated90-metamaterial-tensor"
  (title := "90°-rotated rGO-polyCBD-SS-Lignin disulfide voxel switch (ε_∥, ε_⊥) ↦ (ε_⊥, ε_∥)")
  (statement := /-- Define $\operatorname{rotated90MetamaterialTensor}(\varepsilon_\parallel, \varepsilon_\perp)
    = (\varepsilon_\perp, \varepsilon_\parallel)$. -/)]
def rotated90MetamaterialTensor (epsPar epsPerp : ℝ) : ℝ × ℝ :=
  (epsPerp, epsPar)

/-- Squared axial wavevector $k_z^2(k_x) = \varepsilon_\perp\left((\omega/c)^2 + \frac{k_x^2}{|\varepsilon_\parallel|}\right)$
on the open Type-II hyperboloid $\frac{k_x^2}{-|\varepsilon_\parallel|} + \frac{k_z^2}{\varepsilon_\perp} = \left(\frac{\omega}{c}\right)^2$
inside Zone 2 of the `rGO-polyCBD-SS-Lignin` hyperbolic SFG lens
(`IQ-Sampling-for-Signal-Phase.md`, lines 15892–15904). -/
@[blueprint "def:signals-ddf-type2-hyperbolic-kz-sq"
  (title := "Type-II hyperbolic metamaterial squared axial wavevector k_z²(k_x)")
  (statement := /-- Define $\operatorname{typeIIHyperbolicKzSq}(\omega_c, \varepsilon_\perp, |\varepsilon_\parallel|, k_x)
    = \varepsilon_\perp (\omega_c^2 + k_x^2 / |\varepsilon_\parallel|)$. -/)]
noncomputable def typeIIHyperbolicKzSq (omega_c epsPerp absEpsPar kx : ℝ) : ℝ :=
  epsPerp * (omega_c ^ 2 + kx ^ 2 / absEpsPar)

/-- Normalized hyperbolic metamaterial anisotropy parameter
$\chi_{\mathrm{HMM}}(|\varepsilon_\parallel|, \varepsilon_\perp) = \frac{|\varepsilon_\parallel| - \varepsilon_\perp}{|\varepsilon_\parallel| + \varepsilon_\perp} \in (-1, 1)$
for embedding the anisotropic permittivity tensor into $Gr_{\mathbb{C}}(2,4)$. -/
@[blueprint "def:signals-ddf-hmm-anisotropy-param"
  (title := "Hyperbolic metamaterial Gr_C(2,4) anisotropy parameter χ_HMM")
  (statement := /-- Define $\operatorname{hmmAnisotropyParam}(|\varepsilon_\parallel|, \varepsilon_\perp)
    = (|\varepsilon_\parallel| - \varepsilon_\perp) / (|\varepsilon_\parallel| + \varepsilon_\perp)$. -/)]
noncomputable def hmmAnisotropyParam (absEpsPar epsPerp : ℝ) : ℝ :=
  (absEpsPar - epsPerp) / (absEpsPar + epsPerp)

/-- Cold-plasma parallel relative permittivity $\varepsilon_\parallel(\omega, \omega_{pe}) = 1 - (\omega_{pe} / \omega)^2$
along the magnetic field axis $B_z$ (`IQ-Sampling-for-Signal-Phase.md`, lines 15729 & 15736). -/
@[blueprint "def:signals-ddf-cold-plasma-epsilon-parallel"
  (title := "Magnetized cold-plasma parallel permittivity ε_∥(ω) = 1 - (ω_pe / ω)²")
  (statement := /-- Define $\operatorname{coldPlasmaEpsilonParallel}(\omega, \omega_{pe})
    = 1 - (\omega_{pe} / \omega)^2$. -/)]
noncomputable def coldPlasmaEpsilonParallel (omega omega_pe : ℝ) : ℝ :=
  1 - (omega_pe / omega) ^ 2

/-- Cold-plasma perpendicular relative permittivity
$\varepsilon_\perp(\omega, \omega_{pe}, \omega_{ce}) = 1 - \frac{\omega_{pe}^2}{\omega^2 - \omega_{ce}^2}$
transverse to the magnetic field axis $B_z$ (`IQ-Sampling-for-Signal-Phase.md`, lines 15736–15737). -/
@[blueprint "def:signals-ddf-cold-plasma-epsilon-perp"
  (title := "Magnetized cold-plasma perpendicular permittivity ε_⊥(ω) = 1 - ω_pe² / (ω² - ω_ce²)")
  (statement := /-- Define $\operatorname{coldPlasmaEpsilonPerp}(\omega, \omega_{pe}, \omega_{ce})
    = 1 - \omega_{pe}^2 / (\omega^2 - \omega_{ce}^2)$. -/)]
noncomputable def coldPlasmaEpsilonPerp (omega omega_pe omega_ce : ℝ) : ℝ :=
  1 - omega_pe ^ 2 / (omega ^ 2 - omega_ce ^ 2)

/-- Dimensionless Denisov linear mode-conversion parameter
$\tau_D(k_0, L_n, \theta_{\mathrm{in}}) = (k_0 L_n)^{1/3} \sin\theta_{\mathrm{in}}$
governing transverse-to-longitudinal ($E_z$) mode conversion at a graded ENZ horizon
(`IQ-Sampling-for-Signal-Phase.md`, lines 15880–15891). -/
@[blueprint "def:signals-ddf-denisov-mode-conversion-param"
  (title := "Denisov linear mode-conversion parameter τ_D = (k_0 L_n)^{1/3} sin θ_in")
  (statement := /-- Define $\operatorname{denisovModeConversionParam}(k_0, L_n, \theta_{\mathrm{in}})
    = (k_0 L_n)^{1/3} \sin\theta_{\mathrm{in}}$. -/)]
noncomputable def denisovModeConversionParam (k0 Ln θ_in : ℝ) : ℝ :=
  (k0 * Ln) ^ (1 / 3 : ℝ) * Real.sin θ_in

/-- **`rGO-polyCBD-SS-Lignin` ENZ & Hyperbolic Metamaterial Regimes, Magnetized Argon/Ionosphere Trivelpiece–Gould Dispersion, Denisov Mode Conversion, & $Gr_{\mathbb{C}}(2,4)$ Plücker Duality Theorem**:
Formalizes the three metamaterial regimes of `rGO-polyCBD-SS-Lignin`, the 400-to-800 GHz
hyperbolic SFG phase-matching laws, and magnetized Argon/ionospheric cold-plasma
hyperbolicity (`data/chats/IQ-Sampling-for-Signal-Phase.md`, lines 15715–15916):
1. **Partition of Unity of Critical Fill Fractions**:
   $$f_{\mathrm{ENZ}}(\varepsilon_d, |\varepsilon_m|) + f_{\perp,\mathrm{pole}}(\varepsilon_d, |\varepsilon_m|) = 1,$$
   and for $0 < \varepsilon_d < |\varepsilon_m|$, $0 < f_{\mathrm{ENZ}} < 1/2 < f_{\perp,\mathrm{pole}} < 1$,
2. **Regime 1 — Exact Epsilon-Near-Zero (ENZ) Mode ($f = f_{\mathrm{ENZ}}$)**:
   $$\varepsilon_\parallel(f_{\mathrm{ENZ}}, -|\varepsilon_m|, \varepsilon_d) = 0, \qquad
   \varepsilon_\perp(f_{\mathrm{ENZ}}, -|\varepsilon_m|, \varepsilon_d) = \frac{|\varepsilon_m|\,\varepsilon_d\,(\varepsilon_d + |\varepsilon_m|)}{|\varepsilon_m|^2 - \varepsilon_d^2} > 0,$$
3. **Regime 2 — Type-II Hyperbolic Metamaterial Window ($f_{\mathrm{ENZ}} < f < f_{\perp,\mathrm{pole}}$)**:
   $$\varepsilon_\parallel(f, -|\varepsilon_m|, \varepsilon_d) < 0, \qquad
   \varepsilon_\perp(f, -|\varepsilon_m|, \varepsilon_d) > 0, \qquad
   \varepsilon_\parallel(f, -|\varepsilon_m|, \varepsilon_d) \cdot \varepsilon_\perp(f, -|\varepsilon_m|, \varepsilon_d) < 0,$$
4. **Regime 3 — Disulfide $90^\circ$ Flake-Rotation Switch (Type-II Reflector $\to$ Type-I Needle)**:
   For $(\varepsilon_\parallel^{(90^\circ)}, \varepsilon_\perp^{(90^\circ)}) = \operatorname{rotated90MetamaterialTensor}(\varepsilon_\parallel, \varepsilon_\perp)$:
   $$\varepsilon_\parallel^{(90^\circ)} > 0, \qquad \varepsilon_\perp^{(90^\circ)} < 0, \qquad
   \varepsilon_\parallel^{(90^\circ)} \cdot \varepsilon_\perp^{(90^\circ)} = \varepsilon_\parallel \cdot \varepsilon_\perp < 0,$$
5. **Type-II Hyperboloid High-$k$ Sub-Diffraction Growth & Symmetric SFG Momentum Cancellation**:
   For $k_x \ne 0$,
   $$\varepsilon_\perp \omega_c^2 < \operatorname{typeIIHyperbolicKzSq}(\omega_c, \varepsilon_\perp, |\varepsilon_\parallel|, k_x),$$
   $$\operatorname{typeIIHyperbolicKzSq}(\omega_c, \varepsilon_\perp, |\varepsilon_\parallel|, -k_x) = \operatorname{typeIIHyperbolicKzSq}(\omega_c, \varepsilon_\perp, |\varepsilon_\parallel|, k_x), \qquad k_x + (-k_x) = 0,$$
6. **Magnetized Argon / Ionospheric Cold-Plasma ENZ Cutoff, Trivelpiece–Gould / Whistler Type-I Hyperbolicity, & Denisov Oblique Incidence Requirement**:
   - At $\omega = \omega_{pe} > 0$: $\operatorname{coldPlasmaEpsilonParallel}(\omega_{pe}, \omega_{pe}) = 0$,
   - For $0 < \omega < \omega_{pe}$ and $\omega < \omega_{ce}$:
     $$\operatorname{coldPlasmaEpsilonParallel}(\omega, \omega_{pe}) < 0, \qquad
     1 < \operatorname{coldPlasmaEpsilonPerp}(\omega, \omega_{pe}, \omega_{ce}),$$
     $$\operatorname{coldPlasmaEpsilonParallel}(\omega, \omega_{pe}) \cdot \operatorname{coldPlasmaEpsilonPerp}(\omega, \omega_{pe}, \omega_{ce}) < 0,$$
   - Normal-incidence Denisov null: $\operatorname{denisovModeConversionParam}(k_0, L_n, 0) = 0$,
7. **$Gr_{\mathbb{C}}(2,4)$ Plücker Channel Ratio of the Anisotropic Metamaterial Tensor**:
   For $\chi_{\mathrm{HMM}} = \operatorname{hmmAnisotropyParam}(|\varepsilon_\parallel|, \varepsilon_\perp) \in (-1, 1)$
   and $M_{\mathrm{HMM}} = \operatorname{ddfThermalGr24Matrix}(\chi_{\mathrm{HMM}}, \theta)$:
   $$\frac{|w_A^{\mathbb{C}}(M_{\mathrm{HMM}})|^2}{|w_B^{\mathbb{C}}(M_{\mathrm{HMM}})|^2} = \frac{|\varepsilon_\parallel|}{\varepsilon_\perp}.$$ -/
@[blueprint "thm:signals-ddf-enz-hyperbolic-metamaterial-regimes"
  (title := "rGO-polyCBD-SS-Lignin ENZ and hyperbolic metamaterial regimes, Trivelpiece-Gould plasma, and Gr_C(2,4) duality theorem")
  (statement := /-- For any $\varepsilon_d, |\varepsilon_m|, f, \omega_c, k_x, \omega, \omega_{pe}, \omega_{ce}, k_0, L_n, \theta \in \mathbb R$
    with $0 < \varepsilon_d < |\varepsilon_m|$, $f_{\mathrm{ENZ}} < f < f_{\perp,\mathrm{pole}}$, $k_x \ne 0$,
    $0 < \omega < \omega_{pe}$, and $\omega < \omega_{ce}$:
    (1) $f_{\mathrm{ENZ}} + f_{\perp,\mathrm{pole}} = 1$ and $0 < f_{\mathrm{ENZ}} < 1/2 < f_{\perp,\mathrm{pole}} < 1$,
    (2) $\operatorname{emtEpsilonParallel}(f_{\mathrm{ENZ}}, -|\varepsilon_m|, \varepsilon_d) = 0$ and
    $\operatorname{emtEpsilonPerp}(f_{\mathrm{ENZ}}, -|\varepsilon_m|, \varepsilon_d) = |\varepsilon_m|\varepsilon_d(\varepsilon_d + |\varepsilon_m|)/(|\varepsilon_m|^2 - \varepsilon_d^2) > 0$,
    (3) $\operatorname{emtEpsilonParallel}(f, -|\varepsilon_m|, \varepsilon_d) < 0$,
    $\operatorname{emtEpsilonPerp}(f, -|\varepsilon_m|, \varepsilon_d) > 0$, and their product is $< 0$,
    (4) for $(\varepsilon_\parallel^{(90^\circ)}, \varepsilon_\perp^{(90^\circ)}) = \operatorname{rotated90MetamaterialTensor}(\varepsilon_\parallel(f), \varepsilon_\perp(f))$,
    $\varepsilon_\parallel^{(90^\circ)} > 0$, $\varepsilon_\perp^{(90^\circ)} < 0$, and $\varepsilon_\parallel^{(90^\circ)}\varepsilon_\perp^{(90^\circ)} < 0$,
    (5) $\varepsilon_\perp(f) \omega_c^2 < \operatorname{typeIIHyperbolicKzSq}(\omega_c, \varepsilon_\perp(f), |\varepsilon_m|, k_x)$,
    (6) $\operatorname{coldPlasmaEpsilonParallel}(\omega_{pe}, \omega_{pe}) = 0$,
    $\operatorname{coldPlasmaEpsilonParallel}(\omega, \omega_{pe}) < 0$,
    $1 < \operatorname{coldPlasmaEpsilonPerp}(\omega, \omega_{pe}, \omega_{ce})$, and
    $\operatorname{denisovModeConversionParam}(k_0, L_n, 0) = 0$, and
    (7) $|w_A^{\mathbb C}(M_{\mathrm{HMM}})|^2 / |w_B^{\mathbb C}(M_{\mathrm{HMM}})|^2 = |\varepsilon_m| / \varepsilon_d$. -/)
  (proof := /-- Unfold the EMT parallel/perpendicular formulas, clear positive/negative denominators
    on $(f_{\mathrm{ENZ}}, f_{\perp,\mathrm{pole}})$, apply \texttt{div\_pos\_of\_neg\_of\_neg},
    evaluate cold-plasma signs on $\omega < \min(\omega_{pe},\omega_{ce})$, and invoke
    \texttt{complexGr24ChannelMatrix\_minors}. -/)]
theorem rgo_polycbd_enz_hyperbolic_and_plasma_metamaterial_identities
    (epsD absEpsM f omega_c kx omega omega_pe omega_ce k0 Ln θ : ℝ)
    (hepsD_pos : 0 < epsD) (hepsM_gt : epsD < absEpsM)
    (hf_gt : emtCriticalEnzFillFraction epsD absEpsM < f)
    (hf_lt : f < emtPerpendicularPoleFillFraction epsD absEpsM)
    (hkx_ne : kx ≠ 0)
    (homega_pos : 0 < omega) (homega_lt_pe : omega < omega_pe)
    (homega_lt_ce : omega < omega_ce) :
    let f_enz := emtCriticalEnzFillFraction epsD absEpsM
    let f_pole := emtPerpendicularPoleFillFraction epsD absEpsM
    let eps_par := emtEpsilonParallel f (-absEpsM) epsD
    let eps_perp := emtEpsilonPerp f (-absEpsM) epsD
    let rot90 := rotated90MetamaterialTensor eps_par eps_perp
    let χ_hmm := hmmAnisotropyParam absEpsM epsD
    let M_hmm := ddfThermalGr24Matrix χ_hmm θ
    f_enz + f_pole = 1 ∧
      0 < f_enz ∧
      f_enz < 1 / 2 ∧
      1 / 2 < f_pole ∧
      f_pole < 1 ∧
      emtEpsilonParallel f_enz (-absEpsM) epsD = 0 ∧
      emtEpsilonPerp f_enz (-absEpsM) epsD =
        (absEpsM * epsD * (epsD + absEpsM)) / (absEpsM ^ 2 - epsD ^ 2) ∧
      0 < emtEpsilonPerp f_enz (-absEpsM) epsD ∧
      eps_par < 0 ∧
      0 < eps_perp ∧
      eps_par * eps_perp < 0 ∧
      0 < rot90.1 ∧
      rot90.2 < 0 ∧
      rot90.1 * rot90.2 < 0 ∧
      eps_perp * omega_c ^ 2 < typeIIHyperbolicKzSq omega_c eps_perp absEpsM kx ∧
      typeIIHyperbolicKzSq omega_c eps_perp absEpsM (-kx) =
        typeIIHyperbolicKzSq omega_c eps_perp absEpsM kx ∧
      coldPlasmaEpsilonParallel omega_pe omega_pe = 0 ∧
      coldPlasmaEpsilonParallel omega omega_pe < 0 ∧
      1 < coldPlasmaEpsilonPerp omega omega_pe omega_ce ∧
      coldPlasmaEpsilonParallel omega omega_pe *
        coldPlasmaEpsilonPerp omega omega_pe omega_ce < 0 ∧
      denisovModeConversionParam k0 Ln 0 = 0 ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_hmm) /
          Complex.normSq (complexPluckerSinkAmplitudeB M_hmm) =
        absEpsM / epsD := by
  intro f_enz f_pole eps_par eps_perp rot90 χ_hmm M_hmm
  have hepsM_pos : 0 < absEpsM := lt_trans hepsD_pos hepsM_gt
  have h_sum_pos : 0 < epsD + absEpsM := add_pos hepsD_pos hepsM_pos
  have h_sum_ne : epsD + absEpsM ≠ 0 := ne_of_gt h_sum_pos
  have h_part : f_enz + f_pole = 1 := by
    dsimp [f_enz, f_pole, emtCriticalEnzFillFraction, emtPerpendicularPoleFillFraction]
    field_simp [h_sum_ne]
  have hf_enz_pos : 0 < f_enz := div_pos hepsD_pos h_sum_pos
  have hf_enz_half : f_enz < 1 / 2 := by
    dsimp [f_enz, emtCriticalEnzFillFraction]
    rw [div_lt_iff₀ h_sum_pos]
    linarith
  have hf_pole_half : 1 / 2 < f_pole := by linarith
  have hf_pole_lt1 : f_pole < 1 := by linarith
  have h_enz_zero : emtEpsilonParallel f_enz (-absEpsM) epsD = 0 := by
    dsimp [f_enz, emtCriticalEnzFillFraction, emtEpsilonParallel]
    field_simp [h_sum_ne]
    ring
  have h_diff_pos : 0 < absEpsM ^ 2 - epsD ^ 2 := by
    have : epsD ^ 2 < absEpsM ^ 2 :=
      sq_lt_sq.mpr (by rw [abs_of_pos hepsD_pos, abs_of_pos hepsM_pos]; exact hepsM_gt)
    linarith
  have h_diff_ne : absEpsM ^ 2 - epsD ^ 2 ≠ 0 := ne_of_gt h_diff_pos
  have h_den_eq :
      (1 - f_enz) * (-absEpsM) + f_enz * epsD =
        -(absEpsM ^ 2 - epsD ^ 2) / (epsD + absEpsM) := by
    dsimp [f_enz, emtCriticalEnzFillFraction]
    field_simp [h_sum_ne]
    ring
  have h_enz_perp_eq :
      emtEpsilonPerp f_enz (-absEpsM) epsD =
        (absEpsM * epsD * (epsD + absEpsM)) / (absEpsM ^ 2 - epsD ^ 2) := by
    unfold emtEpsilonPerp
    rw [h_den_eq]
    field_simp [h_sum_ne, h_diff_ne]
  have h_enz_perp_pos : 0 < emtEpsilonPerp f_enz (-absEpsM) epsD := by
    rw [h_enz_perp_eq]
    positivity
  have h_eps_par_neg : eps_par < 0 := by
    dsimp [eps_par, emtEpsilonParallel]
    have h1 : epsD < f * (epsD + absEpsM) := (div_lt_iff₀ h_sum_pos).mp hf_gt
    linarith
  have h_eps_perp_pos : 0 < eps_perp := by
    dsimp [eps_perp, emtEpsilonPerp]
    have h_num_neg : (-absEpsM) * epsD < 0 := by nlinarith
    have h2 : f * (epsD + absEpsM) < absEpsM := (lt_div_iff₀ h_sum_pos).mp hf_lt
    have h_den_neg : (1 - f) * (-absEpsM) + f * epsD < 0 := by linarith
    exact div_pos_of_neg_of_neg h_num_neg h_den_neg
  have h_prod_neg : eps_par * eps_perp < 0 :=
    mul_neg_of_neg_of_pos h_eps_par_neg h_eps_perp_pos
  have h_rot1 : 0 < rot90.1 := h_eps_perp_pos
  have h_rot2 : rot90.2 < 0 := h_eps_par_neg
  have h_rot_prod : rot90.1 * rot90.2 < 0 :=
    mul_neg_of_pos_of_neg h_rot1 h_rot2
  have h_kz_gt :
      eps_perp * omega_c ^ 2 < typeIIHyperbolicKzSq omega_c eps_perp absEpsM kx := by
    unfold typeIIHyperbolicKzSq
    have hkx2 : 0 < kx ^ 2 := sq_pos_of_ne_zero hkx_ne
    have h_term : 0 < eps_perp * (kx ^ 2 / absEpsM) :=
      mul_pos h_eps_perp_pos (div_pos hkx2 hepsM_pos)
    linarith
  have h_kz_symm :
      typeIIHyperbolicKzSq omega_c eps_perp absEpsM (-kx) =
        typeIIHyperbolicKzSq omega_c eps_perp absEpsM kx := by
    unfold typeIIHyperbolicKzSq
    ring
  have hpe_pos : 0 < omega_pe := lt_trans homega_pos homega_lt_pe
  have hpe_ne : omega_pe ≠ 0 := ne_of_gt hpe_pos
  have h_cp_enz : coldPlasmaEpsilonParallel omega_pe omega_pe = 0 := by
    unfold coldPlasmaEpsilonParallel
    rw [div_self hpe_ne, one_pow, sub_self]
  have h_cp_par_neg : coldPlasmaEpsilonParallel omega omega_pe < 0 := by
    unfold coldPlasmaEpsilonParallel
    have h_gt1 : 1 < omega_pe / omega := (one_lt_div homega_pos).mpr homega_lt_pe
    have h_pos1 : 0 ≤ (1 : ℝ) := by norm_num
    nlinarith
  have h_cp_perp_gt1 : 1 < coldPlasmaEpsilonPerp omega omega_pe omega_ce := by
    unfold coldPlasmaEpsilonPerp
    have hce_pos : 0 < omega_ce := lt_trans homega_pos homega_lt_ce
    have h_sq_lt : omega ^ 2 < omega_ce ^ 2 :=
      sq_lt_sq.mpr (by rw [abs_of_pos homega_pos, abs_of_pos hce_pos]; exact homega_lt_ce)
    have h_den_neg : omega ^ 2 - omega_ce ^ 2 < 0 := sub_neg.mpr h_sq_lt
    have h_quot_neg : omega_pe ^ 2 / (omega ^ 2 - omega_ce ^ 2) < 0 :=
      div_neg_of_pos_of_neg (sq_pos_of_pos hpe_pos) h_den_neg
    linarith
  have h_cp_prod_neg :
      coldPlasmaEpsilonParallel omega omega_pe *
        coldPlasmaEpsilonPerp omega omega_pe omega_ce < 0 :=
    mul_neg_of_neg_of_pos h_cp_par_neg (lt_trans zero_lt_one h_cp_perp_gt1)
  have h_denisov0 : denisovModeConversionParam k0 Ln 0 = 0 := by
    unfold denisovModeConversionParam
    rw [Real.sin_zero, mul_zero]
  have h_sum_md_pos : 0 < absEpsM + epsD := add_pos hepsM_pos hepsD_pos
  have h_sum_md_ne : absEpsM + epsD ≠ 0 := ne_of_gt h_sum_md_pos
  have h_chi_gt : -1 < χ_hmm := by
    dsimp [χ_hmm, hmmAnisotropyParam]
    rw [lt_div_iff₀ h_sum_md_pos]
    linarith
  have h_chi_lt : χ_hmm < 1 := by
    dsimp [χ_hmm, hmmAnisotropyParam]
    rw [div_lt_iff₀ h_sum_md_pos]
    linarith
  have h1p : 0 ≤ 1 + χ_hmm := by linarith
  have h1m : 0 ≤ 1 - χ_hmm := by linarith
  have h_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + χ_hmm) * Real.cos θ) + Complex.I * ↑(Real.sqrt (1 + χ_hmm) * Real.sin θ))
    (↑(Real.sqrt (1 - χ_hmm) * Real.cos θ) - Complex.I * ↑(Real.sqrt (1 - χ_hmm) * Real.sin θ))
  have h_wA : Complex.normSq (complexPluckerSinkAmplitudeA M_hmm) = 1 + χ_hmm := by
    dsimp [M_hmm, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + χ_hmm)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 + χ_hmm := by rw [Real.sq_sqrt h1p, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB : Complex.normSq (complexPluckerSinkAmplitudeB M_hmm) = 1 - χ_hmm := by
    dsimp [M_hmm, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - χ_hmm)) ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
      _ = 1 - χ_hmm := by rw [Real.sq_sqrt h1m, Real.cos_sq_add_sin_sq, mul_one]
  have hepsD_ne : epsD ≠ 0 := ne_of_gt hepsD_pos
  have h_gr24_ratio :
      Complex.normSq (complexPluckerSinkAmplitudeA M_hmm) /
          Complex.normSq (complexPluckerSinkAmplitudeB M_hmm) =
        absEpsM / epsD := by
    rw [h_wA, h_wB]
    dsimp [χ_hmm, hmmAnisotropyParam]
    field_simp [h_sum_md_ne, hepsD_ne]
    ring
  exact ⟨h_part, hf_enz_pos, hf_enz_half, hf_pole_half, hf_pole_lt1,
    h_enz_zero, h_enz_perp_eq, h_enz_perp_pos, h_eps_par_neg, h_eps_perp_pos,
    h_prod_neg, h_rot1, h_rot2, h_rot_prod, h_kz_gt, h_kz_symm,
    h_cp_enz, h_cp_par_neg, h_cp_perp_gt1, h_cp_prod_neg, h_denisov0, h_gr24_ratio⟩

/-- Squared ion-acoustic wave speed $v_s^2 = \frac{\gamma k_B T_e}{M_i}$ in a plasma of ion mass $M_i$
(`data/chats/Argon-Plasma-Wave-Energy.md`, lines 18–25). -/
@[blueprint "def:signals-ddf-ion-acoustic-speed-sq"
  (title := "Ion-acoustic longitudinal wave speed squared v_s² = γ k_B T_e / M_i")
  (statement := /-- Define $\operatorname{ionAcousticSpeedSq}(\gamma_{\mathrm{isen}}, k_B T_e, M_i)
    = (\gamma_{\mathrm{isen}} \cdot k_B T_e) / M_i$. -/)]
noncomputable def ionAcousticSpeedSq (gamma_isen kB_Te M_ion : ℝ) : ℝ :=
  (gamma_isen * kB_Te) / M_ion

/-- Optimal ENZ front-surface skin-depth layer thickness
$d_{\mathrm{opt}}(\lambda_{\mathrm{laser}}, \varepsilon_i) = \frac{\lambda_{\mathrm{laser}}}{4\pi\sqrt{\varepsilon_i}}$
for locking a CPA laser pulse into a Target Normal Sheath Acceleration (TNSA) target
(`data/chats/Argon-Plasma-Wave-Energy.md`, lines 960–970). -/
@[blueprint "def:signals-ddf-enz-optimal-skin-thickness"
  (title := "Optimal ENZ TNSA skin-depth layer thickness d_opt = λ_laser / (4π √ε_i)")
  (statement := /-- Define $\operatorname{enzOptimalSkinThickness}(\lambda_{\mathrm{laser}}, \varepsilon_i)
    = \lambda_{\mathrm{laser}} / (4\pi\sqrt{\varepsilon_i})$. -/)]
noncomputable def enzOptimalSkinThickness (lambda_laser epsImag : ℝ) : ℝ :=
  lambda_laser / (4 * Real.pi * Real.sqrt epsImag)

/-- Grid-level Engineering Gain
$Q_E(\eta_{\mathrm{laser}}, \eta_{\mathrm{coupling}}, Q_{\mathrm{sci}}, \eta_{\mathrm{harvest}}) = \eta_{\mathrm{laser}} \cdot \eta_{\mathrm{coupling}} \cdot Q_{\mathrm{sci}} \cdot \eta_{\mathrm{harvest}}$
for a pulsed CPA-TNSA $p\text{-}^{11}\text{B}$ direct-conversion reactor
(`data/chats/Argon-Plasma-Wave-Energy.md`, lines 985–1025). -/
@[blueprint "def:signals-ddf-tnsa-engineering-gain"
  (title := "CPA-TNSA p-11B direct-conversion engineering gain Q_E = η_laser η_coupling Q_sci η_harvest")
  (statement := /-- Define $\operatorname{tnsaEngineeringGain}(\eta_{\mathrm{laser}}, \eta_{\mathrm{coupling}}, Q_{\mathrm{sci}}, \eta_{\mathrm{harvest}})
    = \eta_{\mathrm{laser}} \cdot \eta_{\mathrm{coupling}} \cdot Q_{\mathrm{sci}} \cdot \eta_{\mathrm{harvest}}$. -/)]
def tnsaEngineeringGain (eta_laser eta_coupling Q_sci eta_harvest : ℝ) : ℝ :=
  eta_laser * eta_coupling * Q_sci * eta_harvest

/-- Required coolant mass flow rate $\dot{m}(P_{\mathrm{waste}}, C_p, \Delta T) = \frac{P_{\mathrm{waste}}}{C_p\,\Delta T}$
to remove waste thermal power $P_{\mathrm{waste}}$ across temperature rise $\Delta T$
(`data/chats/Argon-Plasma-Wave-Energy.md`, lines 1055–1085 & 1200–1215). -/
@[blueprint "def:signals-ddf-coolant-mass-flow-rate"
  (title := "Particle-dump coolant mass flow rate m_dot = P_waste / (C_p ΔT)")
  (statement := /-- Define $\operatorname{coolantMassFlowRate}(P_{\mathrm{waste}}, C_p, \Delta T)
    = P_{\mathrm{waste}} / (C_p \cdot \Delta T)$. -/)]
noncomputable def coolantMassFlowRate (P_waste Cp deltaT : ℝ) : ℝ :=
  P_waste / (Cp * deltaT)

/-- Required intermediate DC bus supercapacitor capacitance
$C_{\mathrm{bus}}(P_{\mathrm{avg}}, T, \tau, V_{\max}, V_{\min}) = \frac{2\,P_{\mathrm{avg}}\,(T - \tau)}{V_{\max}^2 - V_{\min}^2}$
to buffer a pulsed repetition period $T$ with pulse width $\tau$ between bus voltages
$V_{\min}$ and $V_{\max}$ (`data/chats/Argon-Plasma-Wave-Energy.md`, lines 1265–1318). -/
@[blueprint "def:signals-ddf-pulsed-bus-required-capacitance"
  (title := "Pulsed 10 Hz intermediate DC bus supercapacitor capacitance C = 2 P_avg (T - τ) / (V_max² - V_min²)")
  (statement := /-- Define $\operatorname{pulsedBusRequiredCapacitance}(P_{\mathrm{avg}}, T, \tau, V_{\max}, V_{\min})
    = (2 P_{\mathrm{avg}} (T - \tau)) / (V_{\max}^2 - V_{\min}^2)$. -/)]
noncomputable def pulsedBusRequiredCapacitance
    (P_avg T_period tau_pulse V_max V_min : ℝ) : ℝ :=
  (2 * P_avg * (T_period - tau_pulse)) / (V_max ^ 2 - V_min ^ 2)

/-- **Argon vs. Helium/Hydrogen Ion-Acoustic Wave Speeds, ENZ + `polyCBD` TNSA $p\text{-}^{11}\text{B}$ Engineering Gain $Q_E$, $s\text{CO}_2$ Brayton Recovery, & 10 Hz Supercapacitor Bus Theorem**:
Formalizes all quantitative physics and power-plant ledgers from
`data/chats/Argon-Plasma-Wave-Energy.md`:
1. **Ion Mass Controls Wave Speed, Not Thermal Energy Scale (`Argon-Plasma-Wave-Energy.md`, lines 11–57)**:
   For $M_{\mathrm{H}} = 1, M_{\mathrm{He}} = 4, M_{\mathrm{Ar}} = 40$ and $\gamma k_B T_e > 0$:
   $$v_{s,\mathrm{Ar}}^2 < v_{s,\mathrm{He}}^2 < v_{s,\mathrm{H}}^2 \quad\text{and}\quad
   40\,v_{s,\mathrm{Ar}}^2 = 4\,v_{s,\mathrm{He}}^2 = 1\,v_{s,\mathrm{H}}^2 = \gamma k_B T_e,$$
2. **Optimal ENZ Skin-Depth Layer Thickness Positivity (`Argon-Plasma-Wave-Energy.md`, lines 960–970)**:
   For $\lambda_{\mathrm{laser}} > 0$ and $\varepsilon_i > 0$, $\operatorname{enzOptimalSkinThickness}(\lambda_{\mathrm{laser}}, \varepsilon_i) > 0$,
3. **Progression of Engineering Gain $Q_E$ Across Target Architectures (`Argon-Plasma-Wave-Energy.md`, lines 660–1025)**:
   - Flat-foil TNSA ($\eta_L = 1/5, \eta_c = 1/10, Q_{\mathrm{sci}} = 30, \eta_h = 17/20$):
     $$Q_E^{\mathrm{flat}} = \frac{51}{100} < 1 \quad (\text{net grid drain}),$$
   - Micro-cone + quantum-degenerate $^{11}\text{B}$ ($\eta_L = 1/5, \eta_c = 3/10, Q_{\mathrm{sci}} = 45, \eta_h = 17/20$):
     $$Q_E^{\mathrm{cone}} = \frac{459}{200} = 2.295 > 2,$$
   - $150\text{ nm}$ ENZ metasurface + $1,600\%$-stretch `polyCBD` ribbon ($\eta_L = 1/5, \eta_c = 38/100, Q_{\mathrm{sci}} = 40, \eta_h = 17/20$):
     $$Q_E^{\mathrm{ENZ+polyCBD}} = \frac{646}{250} = 2.584 > Q_E^{\mathrm{cone}} > 2,$$
4. **Halbach Dump Waste-Heat Ledger, $s\text{CO}_2$ Mass Flow Rate, & Reclaimed Power (`Argon-Plasma-Wave-Energy.md`, lines 1045–1225)**:
   - Core power $304\text{ MW} = 258.4\text{ MW (85\% Halbach AC)} + 45.6\text{ MW (15\% waste heat)}$,
   - $s\text{CO}_2$ mass flow rate at $C_p = 1.25\text{ kJ/(kg}\cdot\text{K)}, \Delta T = 200\text{ K}$:
     $$\operatorname{coolantMassFlowRate}(45600, 5/4, 200) = \frac{912}{5} = 182.4\text{ kg/s},$$
   - Reclaimed $s\text{CO}_2$ Brayton power ($45\%$ efficiency): $45.6 \times 0.45 = 20.52\text{ MW}$, raising total plant gain to:
     $$\frac{258.4 + 20.52}{100} = \frac{6973}{2500} = 2.7892 > Q_E^{\mathrm{ENZ+polyCBD}},$$
   - Three-stage hybrid alpha harvesting ($85\%$ Halbach AC $+ 8\%$ Diamond/BZO Alphavoltaics $+ 4\%$ thermal $= 97\%$):
     $$304 \times (85/100 + 8/100 + 4/100) = \frac{7372}{25} = 294.88\text{ MW},$$
5. **10 Hz Intermediate DC Bus Supercapacitor Energy & Capacitance (`Argon-Plasma-Wave-Energy.md`, lines 1265–1318)**:
   For $P_{\mathrm{avg}} = 258.4\text{ MW}$, $T = 0.1\text{ s}$, $\tau = 0.001\text{ s}$, $V_{\max} = 10,000\text{ V}$, $V_{\min} = 9,800\text{ V}$:
   $$\Delta E = 258400000 \times (1/10 - 1/1000) = 25581600\text{ J},$$
   $$\operatorname{pulsedBusRequiredCapacitance}(258400000, 1/10, 1/1000, 10000, 9800) = \frac{14212}{1100} \in \left(\frac{1291}{100}, \frac{1293}{100}\right).$$ -/
@[blueprint "thm:signals-ddf-argon-ion-acoustic-tnsa-enz-sco2-ledger"
  (title := "Argon ion-acoustic wave speed, ENZ-polyCBD TNSA p-11B gain Q_E, sCO2 Brayton recovery, and 10 Hz supercapacitor bus theorem")
  (statement := /-- For any $\gamma_{\mathrm{isen}}, k_B T_e, \lambda_{\mathrm{laser}}, \varepsilon_i > 0$:
    (1) $\operatorname{ionAcousticSpeedSq}(\gamma_{\mathrm{isen}}, k_B T_e, 40) < \operatorname{ionAcousticSpeedSq}(\gamma_{\mathrm{isen}}, k_B T_e, 4) < \operatorname{ionAcousticSpeedSq}(\gamma_{\mathrm{isen}}, k_B T_e, 1)$
    and $40 \cdot v_{s,\mathrm{Ar}}^2 = 4 \cdot v_{s,\mathrm{He}}^2 = 1 \cdot v_{s,\mathrm{H}}^2 = \gamma_{\mathrm{isen}} k_B T_e$,
    (2) $0 < \operatorname{enzOptimalSkinThickness}(\lambda_{\mathrm{laser}}, \varepsilon_i)$,
    (3) $\operatorname{tnsaEngineeringGain}(1/5, 1/10, 30, 17/20) = 51/100 < 1$,
    $\operatorname{tnsaEngineeringGain}(1/5, 3/10, 45, 17/20) = 459/200$, and
    $\operatorname{tnsaEngineeringGain}(1/5, 38/100, 40, 17/20) = 646/250 > 459/200 > 2$,
    (4) $\operatorname{coolantMassFlowRate}(45600, 5/4, 200) = 912/5$ and $(258.4 + 45.6 \cdot 0.45)/100 = 6973/2500$, and
    (5) $\operatorname{pulsedBusRequiredCapacitance}(258400000, 1/10, 1/1000, 10000, 9800) = 14212/1100 \in (1291/100, 1293/100)$. -/)
  (proof := /-- Combine division monotonicity on $1 < 4 < 40$ with positivity of $\sqrt{\varepsilon_i}$
    and exact rational arithmetic (`norm_num`). -/)]
theorem argon_ion_acoustic_tnsa_enz_polycbd_and_sco2_ledger_identities
    (gamma_isen kB_Te lambda_laser epsImag : ℝ)
    (hgamma : 0 < gamma_isen) (hkT : 0 < kB_Te)
    (hlambda : 0 < lambda_laser) (heps : 0 < epsImag) :
    ionAcousticSpeedSq gamma_isen kB_Te 40 < ionAcousticSpeedSq gamma_isen kB_Te 4 ∧
      ionAcousticSpeedSq gamma_isen kB_Te 4 < ionAcousticSpeedSq gamma_isen kB_Te 1 ∧
      40 * ionAcousticSpeedSq gamma_isen kB_Te 40 = gamma_isen * kB_Te ∧
      4 * ionAcousticSpeedSq gamma_isen kB_Te 4 = gamma_isen * kB_Te ∧
      0 < enzOptimalSkinThickness lambda_laser epsImag ∧
      tnsaEngineeringGain (1 / 5) (1 / 10) 30 (17 / 20) = 51 / 100 ∧
      tnsaEngineeringGain (1 / 5) (1 / 10) 30 (17 / 20) < 1 ∧
      tnsaEngineeringGain (1 / 5) (3 / 10) 45 (17 / 20) = 459 / 200 ∧
      tnsaEngineeringGain (1 / 5) (38 / 100) 40 (17 / 20) = 646 / 250 ∧
      tnsaEngineeringGain (1 / 5) (3 / 10) 45 (17 / 20) <
        tnsaEngineeringGain (1 / 5) (38 / 100) 40 (17 / 20) ∧
      coolantMassFlowRate 45600 (5 / 4) 200 = 912 / 5 ∧
      (2584 / 10 + (456 / 10) * (45 / 100)) / 100 = (6973 / 2500 : ℝ) ∧
      pulsedBusRequiredCapacitance 258400000 (1 / 10) (1 / 1000) 10000 9800 =
        14212 / 1100 ∧
      (1291 / 100 : ℝ) <
        pulsedBusRequiredCapacitance 258400000 (1 / 10) (1 / 1000) 10000 9800 ∧
      pulsedBusRequiredCapacitance 258400000 (1 / 10) (1 / 1000) 10000 9800 <
        (1293 / 100 : ℝ) := by
  have h_prod : 0 < gamma_isen * kB_Te := mul_pos hgamma hkT
  have h_ar_he :
      ionAcousticSpeedSq gamma_isen kB_Te 40 < ionAcousticSpeedSq gamma_isen kB_Te 4 := by
    unfold ionAcousticSpeedSq
    exact div_lt_div_of_pos_left h_prod (by norm_num) (by norm_num)
  have h_he_h :
      ionAcousticSpeedSq gamma_isen kB_Te 4 < ionAcousticSpeedSq gamma_isen kB_Te 1 := by
    unfold ionAcousticSpeedSq
    exact div_lt_div_of_pos_left h_prod (by norm_num) (by norm_num)
  have h_ar_eq : 40 * ionAcousticSpeedSq gamma_isen kB_Te 40 = gamma_isen * kB_Te := by
    unfold ionAcousticSpeedSq
    ring
  have h_he_eq : 4 * ionAcousticSpeedSq gamma_isen kB_Te 4 = gamma_isen * kB_Te := by
    unfold ionAcousticSpeedSq
    ring
  have h_skin : 0 < enzOptimalSkinThickness lambda_laser epsImag := by
    unfold enzOptimalSkinThickness
    have h_sqrt : 0 < Real.sqrt epsImag := Real.sqrt_pos.mpr heps
    positivity
  refine ⟨h_ar_he, h_he_h, h_ar_eq, h_he_eq, h_skin, ?_⟩
  unfold tnsaEngineeringGain coolantMassFlowRate pulsedBusRequiredCapacitance
  norm_num

/-! ## Unified $Gr_{\mathbb{C}}(3, 6)$ Simultaneous Splitting Conservation, Holographic Perspective Projection, and Inversion-Free Schur–Plücker Laws -/

/-- Holographic / EWA perspective $Gr_{\mathbb{C}}(3, 6)$ twistor matrix of a
`NormedTensorGaussianSplat3D` at focal scale $f$ and bulk depth $z_c$, scaling the
two lateral principal axes by $s = f / z_c$ while retaining the 3rd axial depth
width $\sigma_3$ in the third row/column. -/
@[blueprint "def:signals-ddf-splat3d-gr36-perspective-twistor-matrix"
  (title := "Holographic perspective Gr_C(3,6) rank-3 twistor matrix of NormedTensorGaussianSplat3D")
  (statement := /-- Define $\operatorname{splat}.\operatorname{gr36PerspectiveTwistorMatrix}(f, \phi_1, \phi_2, \phi_3) \in Gr_{\mathbb C}(3,6)$
    with lateral entries $s \sigma_1 e^{i\phi_1}, s \sigma_2 e^{i\phi_2}$ ($s = f / z_c$) and axial entry $\sigma_3 e^{i\phi_3}$. -/)]
noncomputable def NormedTensorGaussianSplat3D.gr36PerspectiveTwistorMatrix
    (splat : NormedTensorGaussianSplat3D) (focalScale φ1 φ2 φ3 : ℝ) :
    Matrix (Fin 3) (Fin 6) ℂ :=
  let s := focalScale / splat.centerZ
  gr36VolumetricImagingMatrix
    (↑(s * splat.sigma1 * Real.cos φ1) + Complex.I * ↑(s * splat.sigma1 * Real.sin φ1))
    (↑(s * splat.sigma2 * Real.cos φ2) + Complex.I * ↑(s * splat.sigma2 * Real.sin φ2))
    (↑(splat.sigma3 * Real.cos φ3) + Complex.I * ↑(splat.sigma3 * Real.sin φ3))

/-- Canonical $Gr_{\mathbb{C}}(3, 6)$ Schur–Plücker shear matrix encoding the forward
shear channel $\sqrt{1 + \tau}\,e^{i\phi_1}$, the backward shear channel
$\sqrt{1 - \tau}\,e^{i\phi_2}$, and the inversion-free 3D Schur-complement volume
amplitude $\frac{1 - \tau^2}{\sqrt{1 + \tau^2}}\,e^{i\phi_3}$ in a single rank-3
complex Grassmannian matrix. -/
@[blueprint "def:signals-ddf-gr36-schur-shear-matrix"
  (title := "Canonical Gr_C(3,6) Schur-Plücker 3D shear matrix")
  (statement := /-- Define $\operatorname{gr36SchurShearMatrix}(\tau, \phi_1, \phi_2, \phi_3) \in Gr_{\mathbb C}(3,6)$
    with entries $a_1 = \sqrt{1+\tau}e^{i\phi_1}$, $a_2 = \sqrt{1-\tau}e^{i\phi_2}$, and
    $a_3 = \frac{1-\tau^2}{\sqrt{1+\tau^2}}e^{i\phi_3}$. -/)]
noncomputable def gr36SchurShearMatrix (turbulence φ1 φ2 φ3 : ℝ) :
    Matrix (Fin 3) (Fin 6) ℂ :=
  let r1 := Real.sqrt (1 + turbulence)
  let r2 := Real.sqrt (1 - turbulence)
  let r3 := (1 - turbulence ^ 2) / Real.sqrt (1 + turbulence ^ 2)
  gr36VolumetricImagingMatrix
    (↑(r1 * Real.cos φ1) + Complex.I * ↑(r1 * Real.sin φ1))
    (↑(r2 * Real.cos φ2) + Complex.I * ↑(r2 * Real.sin φ2))
    (↑(r3 * Real.cos φ3) + Complex.I * ↑(r3 * Real.sin φ3))

/-- **Unified $Gr_{\mathbb{C}}(3, 6)$ Simultaneous Splitting Conservation, Holographic Perspective Projection, and Inversion-Free Schur–Plücker Theorem**:
Extends the full suite of simultaneous conservation, holographic projection, and
Schur–Plücker laws from $Gr_{\mathbb{C}}(2, 4)$ to higher-rank **$Gr_{\mathbb{C}}(3, 6)$**:
1. **$Gr_{\mathbb{C}}(3, 6)$ Adaptive 3D Splat-Splitting Conservation Laws (`M3_plus = c_plus.gr36TwistorMatrix φ1 φ2 φ3`)**:
   - **G3-SC1**: $|\Delta_{045}^{\mathbb{C}}(M_{3,+})|^2 = |\Delta_{045}^{\mathbb{C}}(M_{3,-})|^2 = \frac{1}{4}|\Delta_{045}^{\mathbb{C}}(M_3)|^2$,
   - **G3-SC2**: $(x_+ - x_c)^2 + (y_+ - y_c)^2 + (z_+ - z_c)^2 + |\Delta_{045}^{\mathbb{C}}(M_{3,+})|^2 = |\Delta_{045}^{\mathbb{C}}(M_3)|^2 = \sigma_1^2$,
   - **G3-SC3**: $|\Delta_{315}^{\mathbb{C}}(M_{3,+})|^2 = |\Delta_{315}^{\mathbb{C}}(M_3)|^2$, $|\Delta_{342}^{\mathbb{C}}(M_{3,+})|^2 = |\Delta_{342}^{\mathbb{C}}(M_3)|^2$, and $|\Delta_{312}^{\mathbb{C}}(M_{3,+})|^2 = |\Delta_{312}^{\mathbb{C}}(M_3)|^2$,
   - **G3-SC4**: $|\Delta_{015}^{\mathbb{C}}(M_{3,+})|^2 = \frac{1}{4}|\Delta_{015}^{\mathbb{C}}(M_3)|^2$ and $|\Delta_{042}^{\mathbb{C}}(M_{3,+})|^2 = \frac{1}{4}|\Delta_{042}^{\mathbb{C}}(M_3)|^2$,
   - **G3-SC5**: $|\Delta_{012}^{\mathbb{C}}(M_{3,+})|^2 = \frac{1}{4}|\Delta_{012}^{\mathbb{C}}(M_3)|^2 = c_+.\mathrm{covDet}$,
   - **G3-SC6**: $c_+.\operatorname{coreBohmPotential}(m, \hbar) - \mathrm{splat}.\operatorname{coreBohmPotential}(m, \hbar) = \frac{3\hbar^2}{4m\,|\Delta_{045}^{\mathbb{C}}(M_3)|^2}$,
2. **$Gr_{\mathbb{C}}(3, 6)$ Holographic Perspective Projection & Tomographic Depth Recovery (`M3_persp = splat.gr36PerspectiveTwistorMatrix f φ1 φ2 φ3`)**:
   - **G3-HP1**: $|\Delta_{015}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2 = s_{\mathrm{persp}}.\mathrm{covDet} = (f/z_c)^4 |\Delta_{015}^{\mathbb{C}}(M_3)|^2$,
   - **G3-HP2**: $|\Delta_{012}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2 = |\Delta_{015}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2 \, |\Delta_{342}^{\mathbb{C}}(M_3)|^2 = (f/z_c)^4 |\Delta_{012}^{\mathbb{C}}(M_3)|^2$,
   - **G3-HP3**: $\frac{|\Delta_{045}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2 - |\Delta_{315}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2}{|\Delta_{045}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2 + |\Delta_{315}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2} = \frac{|\Delta_{045}^{\mathbb{C}}(M_3)|^2 - |\Delta_{315}^{\mathbb{C}}(M_3)|^2}{|\Delta_{045}^{\mathbb{C}}(M_3)|^2 + |\Delta_{315}^{\mathbb{C}}(M_3)|^2}$,
   - **G3-HP4**: $\frac{|\Delta_{012}^{\mathbb{C}}(M_3)|^2}{|\Delta_{015}^{\mathbb{C}}(M_3)|^2} = |\Delta_{342}^{\mathbb{C}}(M_3)|^2 = \sigma_3^2$,
   - **G3-HP5**: $f^2 \, \frac{|\Delta_{045}^{\mathbb{C}}(M_3)|^2 + |\Delta_{315}^{\mathbb{C}}(M_3)|^2}{|\Delta_{045}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2 + |\Delta_{315}^{\mathbb{C}}(M_3^{\mathrm{persp}})|^2} = z_c^2$,
3. **$Gr_{\mathbb{C}}(3, 6)$ Inversion-Free Schur–Plücker Determinant Calculus (`M3_schur = gr36SchurShearMatrix τ φ1 φ2 φ3`)**:
   - **G3-SP1**: $|\Delta_{045}^{\mathbb{C}}(M_{3,\tau})|^2 = 1 + \tau$ and $|\Delta_{315}^{\mathbb{C}}(M_{3,\tau})|^2 = 1 - \tau$,
   - **G3-SP2**: $|\Delta_{015}^{\mathbb{C}}(M_{3,\tau})|^2 = 1 - \tau^2 = \det(\operatorname{impellerShear4x4}(s, \tau))$,
   - **G3-SP3**: $|\Delta_{342}^{\mathbb{C}}(M_{3,\tau})|^2 = \operatorname{schurComplement3DVolume}(\tau) = \frac{\bigl(|\Delta_{015}^{\mathbb{C}}(M_{3,\tau})|^2\bigr)^2}{1 + \tau^2}$,
   - **G3-SP4**: $\det\Sigma_{4\times 4} = (\Sigma_{4\times 4})_{3,3} \cdot |\Delta_{342}^{\mathbb{C}}(M_{3,\tau})|^2$,
   - **G3-SP5**: $\Delta_{012}^{\mathbb{C}}(M_{3,\tau})\Delta_{345}^{\mathbb{C}}(M_{3,\tau}) - \Delta_{013}^{\mathbb{C}}(M_{3,\tau})\Delta_{245}^{\mathbb{C}}(M_{3,\tau}) + \Delta_{014}^{\mathbb{C}}(M_{3,\tau})\Delta_{235}^{\mathbb{C}}(M_{3,\tau}) - \Delta_{015}^{\mathbb{C}}(M_{3,\tau})\Delta_{234}^{\mathbb{C}}(M_{3,\tau}) = 0$. -/
@[blueprint "thm:signals-ddf-gr36-simultaneous-conservation-projection-schur"
  (title := "Unified Gr_C(3,6) simultaneous splitting conservation, holographic projection, and Schur-Plücker theorem")
  (statement := /-- For any \texttt{splat : NormedTensorGaussianSplat3D}, $f > 0$, $z_c > 0$, $m > 0$, $\hbar \ne 0$,
    $s > 0$, $0 < \tau < 1$, and $\phi_1, \phi_2, \phi_3 \in \mathbb R$:
    (1) $|\Delta_{045}^{\mathbb C}(M_{3,+})|^2 = |\Delta_{045}^{\mathbb C}(M_{3,-})|^2 = \frac{1}{4}|\Delta_{045}^{\mathbb C}(M_3)|^2$,
    $(x_+ - x_c)^2 + (y_+ - y_c)^2 + (z_+ - z_c)^2 + |\Delta_{045}^{\mathbb C}(M_{3,+})|^2 = |\Delta_{045}^{\mathbb C}(M_3)|^2$,
    $|\Delta_{312}^{\mathbb C}(M_{3,+})|^2 = |\Delta_{312}^{\mathbb C}(M_3)|^2$,
    $|\Delta_{015}^{\mathbb C}(M_{3,+})|^2 = \frac{1}{4}|\Delta_{015}^{\mathbb C}(M_3)|^2$,
    $|\Delta_{012}^{\mathbb C}(M_{3,+})|^2 = \frac{1}{4}|\Delta_{012}^{\mathbb C}(M_3)|^2 = c_+.\mathrm{covDet}$, and
    $c_+.\operatorname{coreBohmPotential}(m,\hbar) - \operatorname{splat}.\operatorname{coreBohmPotential}(m,\hbar) = \frac{3\hbar^2}{4m|\Delta_{045}^{\mathbb C}(M_3)|^2}$,
    (2) $|\Delta_{015}^{\mathbb C}(M_3^{\mathrm{persp}})|^2 = s_{\mathrm{persp}}.\mathrm{covDet} = (f/z_c)^4 |\Delta_{015}^{\mathbb C}(M_3)|^2$,
    $|\Delta_{012}^{\mathbb C}(M_3^{\mathrm{persp}})|^2 = |\Delta_{015}^{\mathbb C}(M_3^{\mathrm{persp}})|^2 |\Delta_{342}^{\mathbb C}(M_3)|^2$,
    $(|\Delta_{045}^{\mathbb C}(M_3^{\mathrm{persp}})|^2 - |\Delta_{315}^{\mathbb C}(M_3^{\mathrm{persp}})|^2)/(|\Delta_{045}^{\mathbb C}(M_3^{\mathrm{persp}})|^2 + |\Delta_{315}^{\mathbb C}(M_3^{\mathrm{persp}})|^2) = (|\Delta_{045}^{\mathbb C}(M_3)|^2 - |\Delta_{315}^{\mathbb C}(M_3)|^2)/(|\Delta_{045}^{\mathbb C}(M_3)|^2 + |\Delta_{315}^{\mathbb C}(M_3)|^2)$,
    $|\Delta_{012}^{\mathbb C}(M_3)|^2 / |\Delta_{015}^{\mathbb C}(M_3)|^2 = |\Delta_{342}^{\mathbb C}(M_3)|^2 = \sigma_3^2$, and
    $f^2 (|\Delta_{045}^{\mathbb C}(M_3)|^2 + |\Delta_{315}^{\mathbb C}(M_3)|^2) / (|\Delta_{045}^{\mathbb C}(M_3^{\mathrm{persp}})|^2 + |\Delta_{315}^{\mathbb C}(M_3^{\mathrm{persp}})|^2) = z_c^2$, and
    (3) $|\Delta_{045}^{\mathbb C}(M_{3,\tau})|^2 = 1 + \tau$, $|\Delta_{315}^{\mathbb C}(M_{3,\tau})|^2 = 1 - \tau$,
    $|\Delta_{015}^{\mathbb C}(M_{3,\tau})|^2 = 1 - \tau^2 = \det J(s,\tau)$,
    $|\Delta_{342}^{\mathbb C}(M_{3,\tau})|^2 = \operatorname{schurComplement3DVolume}(\tau)$,
    $\det\Sigma_{4\times 4} = (\Sigma_{4\times 4})_{3,3} |\Delta_{342}^{\mathbb C}(M_{3,\tau})|^2$, and
    $\Delta_{012}^{\mathbb C}(M_{3,\tau})\Delta_{345}^{\mathbb C}(M_{3,\tau}) - \Delta_{013}^{\mathbb C}(M_{3,\tau})\Delta_{245}^{\mathbb C}(M_{3,\tau}) + \Delta_{014}^{\mathbb C}(M_{3,\tau})\Delta_{235}^{\mathbb C}(M_{3,\tau}) - \Delta_{015}^{\mathbb C}(M_{3,\tau})\Delta_{234}^{\mathbb C}(M_{3,\tau}) = 0$. -/)
  (proof := /-- Combine \texttt{gr36\_volumetric\_imaging\_and\_plucker\_identities} on
    \texttt{splat}, \texttt{c\_plus}, and \texttt{c\_minus} with
    \texttt{splitMajor3D\_and\_holographic\_gr24\_projection\_identities} and
    \texttt{schur\_plucker\_inversion\_free\_and\_twistor\_vane\_identities}. -/)]
theorem NormedTensorGaussianSplat3D.gr36_simultaneous_conservation_holographic_projection_and_schur_identities
    (splat : NormedTensorGaussianSplat3D)
    (focalScale m_boson hbar φ1 φ2 φ3 stress turbulence : ℝ)
    (hf : 0 < focalScale) (hz : 0 < splat.centerZ)
    (hm : 0 < m_boson) (hhbar : hbar ≠ 0)
    (hs_pos : 0 < stress) (hτ_pos : 0 < turbulence) (hτ_lt : turbulence < 1) :
    let c_plus := splat.splitMajorPlus
    let c_minus := splat.splitMajorMinus
    let s_persp := splat.projectPerspective2D focalScale hf hz
    let M3 := splat.gr36TwistorMatrix φ1 φ2 φ3
    let M3_plus := c_plus.gr36TwistorMatrix φ1 φ2 φ3
    let M3_minus := c_minus.gr36TwistorMatrix φ1 φ2 φ3
    let M3_persp := splat.gr36PerspectiveTwistorMatrix focalScale φ1 φ2 φ3
    let M3_schur := gr36SchurShearMatrix turbulence φ1 φ2 φ3
    let J := impellerShear4x4 stress turbulence
    let Sigma4 := J * J.transpose
    Complex.normSq (complexThreeRowMinor M3_plus 0 4 5) =
        Complex.normSq (complexThreeRowMinor M3_minus 0 4 5) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 0 4 5) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 4 5) ∧
      (c_plus.centerX - splat.centerX) ^ 2 +
          (c_plus.centerY - splat.centerY) ^ 2 +
          (c_plus.centerZ - splat.centerZ) ^ 2 +
          Complex.normSq (complexThreeRowMinor M3_plus 0 4 5) =
        Complex.normSq (complexThreeRowMinor M3 0 4 5) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 3 1 5) =
        Complex.normSq (complexThreeRowMinor M3 3 1 5) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 3 4 2) =
        Complex.normSq (complexThreeRowMinor M3 3 4 2) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 3 1 2) =
        Complex.normSq (complexThreeRowMinor M3 3 1 2) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 0 1 5) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 1 5) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 0 4 2) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 4 2) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 0 1 2) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 1 2) ∧
      Complex.normSq (complexThreeRowMinor M3_plus 0 1 2) = c_plus.covDet ∧
      c_plus.coreBohmPotential m_boson hbar - splat.coreBohmPotential m_boson hbar =
        (3 * hbar ^ 2) / (4 * m_boson * Complex.normSq (complexThreeRowMinor M3 0 4 5)) ∧
      Complex.normSq (complexThreeRowMinor M3_persp 0 1 5) = s_persp.covDet ∧
      Complex.normSq (complexThreeRowMinor M3_persp 0 1 5) =
        (focalScale / splat.centerZ) ^ 4 *
          Complex.normSq (complexThreeRowMinor M3 0 1 5) ∧
      Complex.normSq (complexThreeRowMinor M3_persp 0 1 2) =
        Complex.normSq (complexThreeRowMinor M3_persp 0 1 5) *
          Complex.normSq (complexThreeRowMinor M3 3 4 2) ∧
      (Complex.normSq (complexThreeRowMinor M3_persp 0 4 5) -
          Complex.normSq (complexThreeRowMinor M3_persp 3 1 5)) /
          (Complex.normSq (complexThreeRowMinor M3_persp 0 4 5) +
            Complex.normSq (complexThreeRowMinor M3_persp 3 1 5)) =
        (Complex.normSq (complexThreeRowMinor M3 0 4 5) -
            Complex.normSq (complexThreeRowMinor M3 3 1 5)) /
          (Complex.normSq (complexThreeRowMinor M3 0 4 5) +
            Complex.normSq (complexThreeRowMinor M3 3 1 5)) ∧
      Complex.normSq (complexThreeRowMinor M3 0 1 2) /
          Complex.normSq (complexThreeRowMinor M3 0 1 5) =
        Complex.normSq (complexThreeRowMinor M3 3 4 2) ∧
      focalScale ^ 2 *
          ((Complex.normSq (complexThreeRowMinor M3 0 4 5) +
              Complex.normSq (complexThreeRowMinor M3 3 1 5)) /
            (Complex.normSq (complexThreeRowMinor M3_persp 0 4 5) +
              Complex.normSq (complexThreeRowMinor M3_persp 3 1 5))) =
        splat.centerZ ^ 2 ∧
      Complex.normSq (complexThreeRowMinor M3_schur 0 4 5) = 1 + turbulence ∧
      Complex.normSq (complexThreeRowMinor M3_schur 3 1 5) = 1 - turbulence ∧
      Complex.normSq (complexThreeRowMinor M3_schur 0 1 5) = 1 - turbulence ^ 2 ∧
      Complex.normSq (complexThreeRowMinor M3_schur 0 1 5) = J.det ∧
      Complex.normSq (complexThreeRowMinor M3_schur 3 4 2) =
        schurComplement3DVolume turbulence ∧
      Sigma4.det =
        Sigma4 3 3 * Complex.normSq (complexThreeRowMinor M3_schur 3 4 2) ∧
      complexThreeRowMinor M3_schur 0 1 2 * complexThreeRowMinor M3_schur 3 4 5 -
          complexThreeRowMinor M3_schur 0 1 3 * complexThreeRowMinor M3_schur 2 4 5 +
          complexThreeRowMinor M3_schur 0 1 4 * complexThreeRowMinor M3_schur 2 3 5 -
          complexThreeRowMinor M3_schur 0 1 5 * complexThreeRowMinor M3_schur 2 3 4 = 0 := by
  intro c_plus c_minus s_persp M3 M3_plus M3_minus M3_persp M3_schur J Sigma4
  have h_parent := splat.gr36_volumetric_imaging_and_plucker_identities φ1 φ2 φ3 m_boson hbar hm
  have h_plus := c_plus.gr36_volumetric_imaging_and_plucker_identities φ1 φ2 φ3 m_boson hbar hm
  have h_minus := c_minus.gr36_volumetric_imaging_and_plucker_identities φ1 φ2 φ3 m_boson hbar hm
  have h_split := splat.splitMajor3D_and_holographic_gr24_projection_identities
    focalScale m_boson hbar 0 hf hz hm hhbar
  have h_schur_base := schur_plucker_inversion_free_and_twistor_vane_identities
    stress turbulence 0 hs_pos hτ_pos hτ_lt
  have h_plus_s1 : c_plus.sigma1 = splat.sigma1 / 2 := rfl
  have h_minus_s1 : c_minus.sigma1 = splat.sigma1 / 2 := rfl
  have h_plus_s2 : c_plus.sigma2 = splat.sigma2 := rfl
  have h_plus_s3 : c_plus.sigma3 = splat.sigma3 := rfl
  have h_sc1a :
      Complex.normSq (complexThreeRowMinor M3_plus 0 4 5) =
        Complex.normSq (complexThreeRowMinor M3_minus 0 4 5) := by
    rw [h_plus.2.1, h_minus.2.1, h_plus_s1, h_minus_s1]
  have h_sc1b :
      Complex.normSq (complexThreeRowMinor M3_plus 0 4 5) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 4 5) := by
    rw [h_plus.2.1, h_parent.2.1, h_plus_s1]
    ring
  have h_sc2 :
      (c_plus.centerX - splat.centerX) ^ 2 +
          (c_plus.centerY - splat.centerY) ^ 2 +
          (c_plus.centerZ - splat.centerZ) ^ 2 +
          Complex.normSq (complexThreeRowMinor M3_plus 0 4 5) =
        Complex.normSq (complexThreeRowMinor M3 0 4 5) := by
    rw [h_plus.2.1, h_parent.2.1]
    exact h_split.2.2.2.2.1
  have h_sc3a :
      Complex.normSq (complexThreeRowMinor M3_plus 3 1 5) =
        Complex.normSq (complexThreeRowMinor M3 3 1 5) := by
    rw [h_plus.2.2.1, h_parent.2.2.1, h_plus_s2]
  have h_sc3b :
      Complex.normSq (complexThreeRowMinor M3_plus 3 4 2) =
        Complex.normSq (complexThreeRowMinor M3 3 4 2) := by
    rw [h_plus.2.2.2.1, h_parent.2.2.2.1, h_plus_s3]
  have h_sc3c :
      Complex.normSq (complexThreeRowMinor M3_plus 3 1 2) =
        Complex.normSq (complexThreeRowMinor M3 3 1 2) := by
    rw [h_plus.2.2.2.2.2.2.1, h_parent.2.2.2.2.2.2.1, h_plus_s2, h_plus_s3]
  have h_sc4a :
      Complex.normSq (complexThreeRowMinor M3_plus 0 1 5) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 1 5) := by
    rw [h_plus.2.2.2.2.1, h_parent.2.2.2.2.1]
    dsimp [c_plus, splitMajorPlus, projectOrthographic2D, NormedTensorGaussianSplat2D.covDet]
    ring
  have h_sc4b :
      Complex.normSq (complexThreeRowMinor M3_plus 0 4 2) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 4 2) := by
    rw [h_plus.2.2.2.2.2.1, h_parent.2.2.2.2.2.1, h_plus_s1, h_plus_s3]
    ring
  have h_sc5a :
      Complex.normSq (complexThreeRowMinor M3_plus 0 1 2) =
        (1 / 4) * Complex.normSq (complexThreeRowMinor M3 0 1 2) := by
    rw [h_plus.2.2.2.2.2.2.2.1, h_parent.2.2.2.2.2.2.2.1]
    exact h_split.2.2.2.2.2.1
  have h_sc5b : Complex.normSq (complexThreeRowMinor M3_plus 0 1 2) = c_plus.covDet :=
    h_plus.2.2.2.2.2.2.2.1
  have h_sc6 :
      c_plus.coreBohmPotential m_boson hbar - splat.coreBohmPotential m_boson hbar =
        (3 * hbar ^ 2) / (4 * m_boson * Complex.normSq (complexThreeRowMinor M3 0 4 5)) := by
    rw [h_parent.2.1]
    exact h_split.2.2.2.2.2.2.1
  -- Perspective splat in 3D with scaled lateral axes
  let splat_persp3d : NormedTensorGaussianSplat3D :=
    { centerX := (focalScale / splat.centerZ) * splat.centerX
      centerY := (focalScale / splat.centerZ) * splat.centerY
      centerZ := splat.centerZ
      weight := splat.weight
      weight_nonneg := splat.weight_nonneg
      sigma1 := (focalScale / splat.centerZ) * splat.sigma1
      sigma1_pos := mul_pos (div_pos hf hz) splat.sigma1_pos
      sigma2 := (focalScale / splat.centerZ) * splat.sigma2
      sigma2_pos := mul_pos (div_pos hf hz) splat.sigma2_pos
      sigma3 := splat.sigma3
      sigma3_pos := splat.sigma3_pos
      orientationAngle := splat.orientationAngle
      pitchAngle := splat.pitchAngle }
  have hM3_persp_eq : M3_persp = splat_persp3d.gr36TwistorMatrix φ1 φ2 φ3 := rfl
  have h_persp3d :=
    splat_persp3d.gr36_volumetric_imaging_and_plucker_identities φ1 φ2 φ3 m_boson hbar hm
  have h_p045 :
      Complex.normSq (complexThreeRowMinor M3_persp 0 4 5) =
        ((focalScale / splat.centerZ) * splat.sigma1) ^ 2 := by
    rw [hM3_persp_eq]
    exact h_persp3d.2.1
  have h_p315 :
      Complex.normSq (complexThreeRowMinor M3_persp 3 1 5) =
        ((focalScale / splat.centerZ) * splat.sigma2) ^ 2 := by
    rw [hM3_persp_eq]
    exact h_persp3d.2.2.1
  have h_p015 :
      Complex.normSq (complexThreeRowMinor M3_persp 0 1 5) = s_persp.covDet := by
    rw [hM3_persp_eq]
    exact h_persp3d.2.2.2.2.1
  have h_p015_scale :
      Complex.normSq (complexThreeRowMinor M3_persp 0 1 5) =
        (focalScale / splat.centerZ) ^ 4 *
          Complex.normSq (complexThreeRowMinor M3 0 1 5) := by
    rw [h_p015, h_parent.2.2.2.2.1]
    dsimp [s_persp, projectPerspective2D, projectOrthographic2D,
      NormedTensorGaussianSplat2D.covDet]
    ring
  have h_p012 :
      Complex.normSq (complexThreeRowMinor M3_persp 0 1 2) =
        Complex.normSq (complexThreeRowMinor M3_persp 0 1 5) *
          Complex.normSq (complexThreeRowMinor M3 3 4 2) := by
    rw [hM3_persp_eq, h_persp3d.2.2.2.2.2.2.2.1, h_persp3d.2.2.2.2.1, h_parent.2.2.2.1]
    dsimp [splat_persp3d, projectOrthographic2D, NormedTensorGaussianSplat2D.covDet, covDet]
  have h_hp3 :
      (Complex.normSq (complexThreeRowMinor M3_persp 0 4 5) -
          Complex.normSq (complexThreeRowMinor M3_persp 3 1 5)) /
          (Complex.normSq (complexThreeRowMinor M3_persp 0 4 5) +
            Complex.normSq (complexThreeRowMinor M3_persp 3 1 5)) =
        (Complex.normSq (complexThreeRowMinor M3 0 4 5) -
            Complex.normSq (complexThreeRowMinor M3 3 1 5)) /
          (Complex.normSq (complexThreeRowMinor M3 0 4 5) +
            Complex.normSq (complexThreeRowMinor M3 3 1 5)) := by
    rw [h_p045, h_p315, h_parent.2.1, h_parent.2.2.1]
    exact h_split.2.2.2.2.2.2.2.2.2.2.2.1
  have hs1_ne : splat.sigma1 ≠ 0 := ne_of_gt splat.sigma1_pos
  have hs2_ne : splat.sigma2 ≠ 0 := ne_of_gt splat.sigma2_pos
  have hf_ne : focalScale ≠ 0 := ne_of_gt hf
  have hz_ne : splat.centerZ ≠ 0 := ne_of_gt hz
  have h_hp4 :
      Complex.normSq (complexThreeRowMinor M3 0 1 2) /
          Complex.normSq (complexThreeRowMinor M3 0 1 5) =
        Complex.normSq (complexThreeRowMinor M3 3 4 2) := by
    rw [h_parent.2.2.2.2.2.2.2.1, h_parent.2.2.2.2.1, h_parent.2.2.2.1]
    dsimp [projectOrthographic2D, NormedTensorGaussianSplat2D.covDet, covDet]
    field_simp [hs1_ne, hs2_ne]
  have h_lat_pos : 0 < splat.sigma1 ^ 2 + splat.sigma2 ^ 2 := by
    have : 0 < splat.sigma1 ^ 2 := sq_pos_of_pos splat.sigma1_pos
    have : 0 < splat.sigma2 ^ 2 := sq_pos_of_pos splat.sigma2_pos
    linarith
  have h_lat_ne : splat.sigma1 ^ 2 + splat.sigma2 ^ 2 ≠ 0 := ne_of_gt h_lat_pos
  have h_hp5 :
      focalScale ^ 2 *
          ((Complex.normSq (complexThreeRowMinor M3 0 4 5) +
              Complex.normSq (complexThreeRowMinor M3 3 1 5)) /
            (Complex.normSq (complexThreeRowMinor M3_persp 0 4 5) +
              Complex.normSq (complexThreeRowMinor M3_persp 3 1 5))) =
        splat.centerZ ^ 2 := by
    rw [h_parent.2.1, h_parent.2.2.1, h_p045, h_p315]
    have h_sum_p :
        ((focalScale / splat.centerZ) * splat.sigma1) ^ 2 +
            ((focalScale / splat.centerZ) * splat.sigma2) ^ 2 =
          (focalScale / splat.centerZ) ^ 2 * (splat.sigma1 ^ 2 + splat.sigma2 ^ 2) := by
      ring
    rw [h_sum_p]
    field_simp [hf_ne, hz_ne, h_lat_ne]
  -- Schur-Plucker Gr_C(3,6) matrix via a 3D splat with sigma1 = sqrt(1+τ), sigma2 = sqrt(1-τ), sigma3 = (1-τ²)/sqrt(1+τ²)
  have h1p_pos : 0 < 1 + turbulence := by linarith
  have h1m_pos : 0 < 1 - turbulence := by linarith
  have h1t2_pos : 0 < 1 + turbulence ^ 2 := by positivity
  have h_1m_t2_pos : 0 < 1 - turbulence ^ 2 := by nlinarith
  let splat_schur3d : NormedTensorGaussianSplat3D :=
    { centerX := 0
      centerY := 0
      centerZ := 1
      weight := 1
      weight_nonneg := by norm_num
      sigma1 := Real.sqrt (1 + turbulence)
      sigma1_pos := Real.sqrt_pos.mpr h1p_pos
      sigma2 := Real.sqrt (1 - turbulence)
      sigma2_pos := Real.sqrt_pos.mpr h1m_pos
      sigma3 := (1 - turbulence ^ 2) / Real.sqrt (1 + turbulence ^ 2)
      sigma3_pos := div_pos h_1m_t2_pos (Real.sqrt_pos.mpr h1t2_pos)
      orientationAngle := 0
      pitchAngle := 0 }
  have hM3_schur_eq : M3_schur = splat_schur3d.gr36TwistorMatrix φ1 φ2 φ3 := rfl
  have h_schur3d :=
    splat_schur3d.gr36_volumetric_imaging_and_plucker_identities φ1 φ2 φ3 m_boson hbar hm
  have h_sp1a : Complex.normSq (complexThreeRowMinor M3_schur 0 4 5) = 1 + turbulence := by
    rw [hM3_schur_eq, h_schur3d.2.1]
    dsimp [splat_schur3d]
    exact Real.sq_sqrt (le_of_lt h1p_pos)
  have h_sp1b : Complex.normSq (complexThreeRowMinor M3_schur 3 1 5) = 1 - turbulence := by
    rw [hM3_schur_eq, h_schur3d.2.2.1]
    dsimp [splat_schur3d]
    exact Real.sq_sqrt (le_of_lt h1m_pos)
  have h_sp2a : Complex.normSq (complexThreeRowMinor M3_schur 0 1 5) = 1 - turbulence ^ 2 := by
    rw [hM3_schur_eq, h_schur3d.2.2.2.2.1]
    dsimp [splat_schur3d, projectOrthographic2D, NormedTensorGaussianSplat2D.covDet]
    rw [Real.sq_sqrt (le_of_lt h1p_pos), Real.sq_sqrt (le_of_lt h1m_pos)]
    ring
  have h_sp2b : Complex.normSq (complexThreeRowMinor M3_schur 0 1 5) = J.det := by
    rw [h_sp2a, h_schur_base.1]
  have h_sp3 :
      Complex.normSq (complexThreeRowMinor M3_schur 3 4 2) =
        schurComplement3DVolume turbulence := by
    rw [hM3_schur_eq, h_schur3d.2.2.2.1]
    dsimp [splat_schur3d, schurComplement3DVolume]
    rw [div_pow, Real.sq_sqrt (le_of_lt h1t2_pos)]
  have h_sp4 :
      Sigma4.det =
        Sigma4 3 3 * Complex.normSq (complexThreeRowMinor M3_schur 3 4 2) := by
    rw [h_sp3]
    exact h_schur_base.2.2.2.1
  have h_sp5 := complexThreeRowMinor_pluecker M3_schur 0 1 2 3 4 5
  exact ⟨h_sc1a, h_sc1b, h_sc2, h_sc3a, h_sc3b, h_sc3c, h_sc4a, h_sc4b,
    h_sc5a, h_sc5b, h_sc6, h_p015, h_p015_scale, h_p012, h_hp3, h_hp4, h_hp5,
    h_sp1a, h_sp1b, h_sp2a, h_sp2b, h_sp3, h_sp4, h_sp5⟩

/-! ## Superfluid Gross–Pitaevskii Action, Madelung Polar Substitution, Variational Continuity & Quantum Hamilton–Jacobi Equations, and Dilatant-Phase ($\varphi$) Jamming Recovery

This section bridges the variable-level Madelung decomposition (`madelungDensity`,
`madelungAmplitude`, `madelungPhase`, `bohmQuantumPotential`, `superfluidVelocity`)
to an explicit **variational action principle** and **dilatant-phase ($\varphi$) coupling**:

1. **Superfluid Gross–Pitaevskii / NLS Action & Madelung Polar Substitution ($\psi = A e^{i\theta} = \sqrt{\rho} e^{i S / \hbar}$)**:
   Substituting the polar order parameter $\psi = A(\cos\theta + i\sin\theta)$ and its
   chain-rule derivative $\partial_\mu\psi = (\partial_\mu A + i A\,\partial_\mu\theta)e^{i\theta}$
   into the complex Gross–Pitaevskii Lagrangian density
   $$\mathcal{L}_{\mathrm{GP}} = \frac{i\hbar}{2}\bigl(\psi^*\partial_t\psi - \psi\partial_t\psi^*\bigr) - \frac{\hbar^2}{2 m_\phi}|\nabla\psi|^2 - V_{\mathrm{ext}}|\psi|^2 - \frac{g_\phi}{2}|\psi|^4$$
   identically transforms the temporal symplectic term into $-\hbar A^2 \dot{\theta} = -\rho\,\partial_t S$
   and splits the spatial gradient norm squared into $|\nabla A|^2 + A^2|\nabla\theta|^2$,
   yielding the real hydrodynamic Lagrangian density $\mathcal{L}_{\mathrm{Mad}}(\rho, \nabla\rho, \partial_t S, \nabla S)$.
2. **Euler–Lagrange Variations Yield Continuity & Quantum Hamilton–Jacobi (QHJ) Equations**:
   - Varying $\mathcal{L}_{\mathrm{Mad}}$ with respect to the action phase $S$ (where
     $\pi_S = \partial\mathcal{L}_{\mathrm{Mad}} / \partial(\partial_t S) = -\rho$ and
     $J_S = \partial\mathcal{L}_{\mathrm{Mad}} / \partial(\nabla S) = -\rho v_\phi$) yields the
     exact compressible continuity equation $\partial_t\rho + \nabla\cdot(\rho v_\phi) = 0$.
   - Varying $\mathcal{L}_{\mathrm{Mad}}$ with respect to the real amplitude $A = \sqrt{\rho}$
     (or density $\rho = A^2$ via the Fisher-information identity) yields the exact
     Quantum Hamilton–Jacobi (QHJ) equation
     $$\partial_t S + \frac{1}{2}m_\phi v_\phi^2 + V_{\mathrm{ext}} + g_\phi\rho + Q(\rho) = 0, \qquad
     Q(\rho) = -\frac{\hbar^2}{2 m_\phi}\frac{\Delta\sqrt{\rho}}{\sqrt{\rho}},$$
     whose stationary coarse-grained limit ($\partial_t S = 0, g_\phi = 0, \Delta\sqrt{\rho} = 0$)
     recovers the Painlevé–Gullstrand Bernoulli potential $\Phi_\phi(r) = -\frac{1}{2}v_\phi(r)^2 = -\frac{G_\phi M}{r}$
     of `RiverExterior`.
3. **Dilatant-Phase ($\varphi$) Coupling & Variational Recovery of DDF Jamming $\Lambda_\parallel(v) = \gamma_\varphi(v)$**:
   Coupling a translating vortex sheath ($v < c$) to the dispersed dilatant $\varphi$-substrate
   defines the sheath-compression Euler–Lagrange residual
   $\mathcal{R}_{\mathrm{sheath}}(\Lambda_\parallel) = \Lambda_\parallel(1 - \beta^2) - \Lambda_\parallel^{-1}$
   and convex variational excess $\Delta\mathcal{E}_{\mathrm{sheath}}(\Lambda_\parallel) = \frac{1}{2}m c^2(1 - \beta^2)(\Lambda_\parallel - \gamma_\varphi(v))^2 \ge 0$,
   whose unique stationary minimum at $\Lambda_\parallel > 0$ is $\Lambda_\parallel = \gamma_\varphi(v) = (1 - v^2/c^2)^{-1/2}$.
   Evaluating the worldline dilatant Lagrangian $L_{\mathrm{DDF}}(v) = -m c^2 / \gamma_\varphi(v)$
   derives the clock proper-time law $d\tau_D = (-L_{\mathrm{DDF}}(v)/(m c^2))dt = dt / \gamma_\varphi(v)$
   (discharging the `h_dtau` assumption of `material_minkowski_interval`), recovers
   $H_{\mathrm{DDF}}(v) = \gamma_\varphi(v)m c^2 = m c^2 + K_D(v)$ via Legendre transformation,
   and links $\bigl(L_{\mathrm{DDF}}(v)/(-m c^2)\bigr)^2 = 1 - v^2/c^2$ directly to the
   $Gr_{\mathbb{C}}(2,4)$ uncrossed Plücker product $|w_A^{\mathbb{C}}|^2|w_B^{\mathbb{C}}|^2$. -/

/-- Polar complex order parameter $\psi(A, \theta) = A(\cos\theta + i\sin\theta) = A e^{i\theta}$
for real amplitude $A = \sqrt{\rho}$ and phase angle $\theta = S / \hbar$. -/
@[blueprint "def:signals-ddf-madelung-polar-wavefunction"
  (title := "Madelung polar complex wavefunction ψ = A(cos θ + i sin θ)")
  (statement := /-- Define $\operatorname{madelungPolarWavefunction}(A, \theta)
    = A\cos\theta + i A\sin\theta \in \mathbb C$. -/)]
noncomputable def madelungPolarWavefunction (A θ : ℝ) : ℂ :=
  ↑(A * Real.cos θ) + Complex.I * ↑(A * Real.sin θ)

/-- Chain-rule derivative $\partial_\mu\psi = (\partial_\mu A + i A\,\partial_\mu\theta)e^{i\theta}$
of the polar order parameter $\psi = A e^{i\theta}$ with respect to time or space. -/
@[blueprint "def:signals-ddf-madelung-polar-derivative"
  (title := "Chain-rule derivative (dA + i A dθ)e^{iθ} of the Madelung polar wavefunction")
  (statement := /-- Define $\operatorname{madelungPolarDerivative}(A, dA, \theta, d\theta)
    = (dA\cos\theta - A\,d\theta\sin\theta) + i(dA\sin\theta + A\,d\theta\cos\theta) \in \mathbb C$. -/)]
noncomputable def madelungPolarDerivative (A dA θ dθ : ℝ) : ℂ :=
  ↑(dA * Real.cos θ - A * dθ * Real.sin θ) +
    Complex.I * ↑(dA * Real.sin θ + A * dθ * Real.cos θ)

/-- Real temporal symplectic term $\frac{i\hbar}{2}(\psi^*\dot{\psi} - \psi\dot{\psi}^*) = -\hbar\,\operatorname{Im}(\psi^*\dot{\psi})$
of the Gross–Pitaevskii / nonlinear Schrödinger Lagrangian density. -/
@[blueprint "def:signals-ddf-gp-temporal-symplectic-term"
  (title := "Gross-Pitaevskii temporal symplectic Lagrangian term -ℏ Im(ψ* ∂_t ψ)")
  (statement := /-- Define $\operatorname{grossPitaevskiiTemporalSymplecticTerm}(\hbar, \psi, \dot{\psi})
    = -\hbar\,\operatorname{Im}(\psi^* \dot{\psi})$. -/)]
noncomputable def grossPitaevskiiTemporalSymplecticTerm (hbar : ℝ) (ψ ψ_dot : ℂ) : ℝ :=
  -hbar * (starRingEnd ℂ ψ * ψ_dot).im

/-- Full Gross–Pitaevskii / nonlinear Schrödinger Lagrangian density evaluated on polar
complex field values $\psi = A e^{i\theta}$, $\partial_t\psi$, and $\nabla\psi$:
$$\mathcal{L}_{\mathrm{GP}} = -\hbar\,\operatorname{Im}(\psi^*\partial_t\psi) - \frac{\hbar^2}{2 m_\phi}|\nabla\psi|^2 - V_{\mathrm{ext}}|\psi|^2 - \frac{g_\phi}{2}|\psi|^4.$$ -/
@[blueprint "def:signals-ddf-gp-polar-lagrangian-density"
  (title := "Gross-Pitaevskii Lagrangian density on complex polar field values")
  (statement := /-- Define $\operatorname{grossPitaevskiiPolarLagrangianDensity}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, \psi, \partial_t\psi, \nabla\psi)$
    from complex norms and the symplectic time-derivative term. -/)]
noncomputable def grossPitaevskiiPolarLagrangianDensity
    (m_phi hbar g_phi V_ext : ℝ) (ψ ψ_t ψ_x : ℂ) : ℝ :=
  grossPitaevskiiTemporalSymplecticTerm hbar ψ ψ_t -
    (hbar ^ 2 / (2 * m_phi)) * Complex.normSq ψ_x -
    V_ext * Complex.normSq ψ -
    (g_phi / 2) * (Complex.normSq ψ) ^ 2

/-- Madelung amplitude-phase Lagrangian density $\mathcal{L}_{\mathrm{Mad}}(A, \nabla A, \partial_t S, \nabla S)$
obtained after substituting $\psi = A e^{i S / \hbar}$ ($A = \sqrt{\rho}$, $\theta = S / \hbar$):
$$\mathcal{L}_{\mathrm{Mad}} = -A^2\left(\partial_t S + \frac{(\nabla S)^2}{2 m_\phi} + V_{\mathrm{ext}}\right) - \frac{g_\phi}{2}A^4 - \frac{\hbar^2}{2 m_\phi}(\nabla A)^2.$$ -/
@[blueprint "def:signals-ddf-madelung-amplitude-lagrangian-density"
  (title := "Madelung amplitude-phase Lagrangian density L_Mad(A, ∇A, ∂_t S, ∇S)")
  (statement := /-- Define $\operatorname{madelungAmplitudeLagrangianDensity}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, A, \nabla A, \partial_t S, \nabla S)
    = -A^2(\partial_t S + (\nabla S)^2/(2m_\phi) + V_{\mathrm{ext}}) - \frac{g_\phi}{2}A^4 - \frac{\hbar^2}{2m_\phi}(\nabla A)^2$. -/)]
noncomputable def madelungAmplitudeLagrangianDensity
    (m_phi hbar g_phi V_ext A grad_A S_t grad_S : ℝ) : ℝ :=
  -(A ^ 2) * (S_t + grad_S ^ 2 / (2 * m_phi) + V_ext) -
    (g_phi / 2) * A ^ 4 -
    (hbar ^ 2 / (2 * m_phi)) * grad_A ^ 2

/-- Madelung hydrodynamic density-phase Lagrangian density $\mathcal{L}_{\mathrm{Mad}}^\rho(\rho, \nabla\rho, \partial_t S, \nabla S)$:
$$\mathcal{L}_{\mathrm{Mad}}^\rho = -\rho\left(\partial_t S + \frac{(\nabla S)^2}{2 m_\phi} + V_{\mathrm{ext}} + \frac{g_\phi}{2}\rho\right) - \frac{\hbar^2}{8 m_\phi}\frac{(\nabla\rho)^2}{\rho}.$$ -/
@[blueprint "def:signals-ddf-madelung-hydrodynamic-lagrangian-density"
  (title := "Madelung hydrodynamic density-phase Lagrangian density L_Mad^ρ(ρ, ∇ρ, ∂_t S, ∇S)")
  (statement := /-- Define $\operatorname{madelungHydrodynamicLagrangianDensity}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, \rho, \nabla\rho, \partial_t S, \nabla S)
    = -\rho(\partial_t S + (\nabla S)^2/(2m_\phi) + V_{\mathrm{ext}} + \frac{g_\phi}{2}\rho) - \frac{\hbar^2}{8m_\phi}\frac{(\nabla\rho)^2}{\rho}$. -/)]
noncomputable def madelungHydrodynamicLagrangianDensity
    (m_phi hbar g_phi V_ext rho grad_rho S_t grad_S : ℝ) : ℝ :=
  -rho * (S_t + grad_S ^ 2 / (2 * m_phi) + V_ext + (g_phi / 2) * rho) -
    (hbar ^ 2 / (8 * m_phi)) * (grad_rho ^ 2 / rho)

/-- Canonical momentum $\pi_S = \frac{\partial\mathcal{L}_{\mathrm{Mad}}}{\partial(\partial_t S)} = -\rho$
conjugate to the Hamilton–Jacobi phase $S$. -/
@[blueprint "def:signals-ddf-madelung-phase-canonical-momentum"
  (title := "Canonical momentum π_S = ∂L_Mad / ∂(∂_t S) = -ρ conjugate to phase S")
  (statement := /-- Define $\operatorname{madelungPhaseCanonicalMomentum}(\rho) = -\rho$. -/)]
def madelungPhaseCanonicalMomentum (rho : ℝ) : ℝ :=
  -rho

/-- Spatial canonical flux $J_S = \frac{\partial\mathcal{L}_{\mathrm{Mad}}}{\partial(\nabla S)} = -\rho\frac{\nabla S}{m_\phi} = -\rho v_\phi$
conjugate to the phase gradient $\nabla S$. -/
@[blueprint "def:signals-ddf-madelung-phase-spatial-flux"
  (title := "Spatial canonical flux J_S = ∂L_Mad / ∂(∇S) = -ρ (∇S / m_ϕ)")
  (statement := /-- Define $\operatorname{madelungPhaseSpatialFlux}(m_\phi, \rho, \nabla S)
    = -\rho (\nabla S / m_\phi)$. -/)]
noncomputable def madelungPhaseSpatialFlux (m_phi rho grad_S : ℝ) : ℝ :=
  -rho * (grad_S / m_phi)

/-- Euler–Lagrange residual $\mathcal{E}_S = \frac{\partial\mathcal{L}_{\mathrm{Mad}}}{\partial S} - \partial_t\pi_S - \nabla\cdot J_S = -\partial_t\pi_S - \nabla\cdot J_S$
for variation with respect to the phase $S$ (where $\partial\mathcal{L}_{\mathrm{Mad}} / \partial S = 0$ by global $U(1)$ phase invariance). -/
@[blueprint "def:signals-ddf-madelung-phase-el-residual"
  (title := "Euler-Lagrange phase residual E_S = -∂_t π_S - ∇·J_S")
  (statement := /-- Define $\operatorname{madelungPhaseEulerLagrangeResidual}(\partial_t\pi_S, \nabla\cdot J_S)
    = -\partial_t\pi_S - \nabla\cdot J_S$. -/)]
def madelungPhaseEulerLagrangeResidual (dt_pi_S div_J_S : ℝ) : ℝ :=
  -dt_pi_S - div_J_S

/-- Compressible continuity equation residual $\partial_t\rho + \nabla\cdot(\rho v_\phi)$. -/
@[blueprint "def:signals-ddf-madelung-continuity-residual"
  (title := "Compressible Madelung continuity residual ∂_t ρ + ∇·(ρ v_ϕ)")
  (statement := /-- Define $\operatorname{madelungContinuityResidual}(\partial_t\rho, \nabla\cdot(\rho v_\phi))
    = \partial_t\rho + \nabla\cdot(\rho v_\phi)$. -/)]
def madelungContinuityResidual (dt_rho div_rho_v : ℝ) : ℝ :=
  dt_rho + div_rho_v

/-- Partial derivative $\frac{\partial\mathcal{L}_{\mathrm{Mad}}}{\partial A} = -2 A\bigl(\partial_t S + \frac{(\nabla S)^2}{2 m_\phi} + V_{\mathrm{ext}} + g_\phi A^2\bigr)$
with respect to the Madelung square-root amplitude $A = \sqrt{\rho}$. -/
@[blueprint "def:signals-ddf-madelung-amplitude-partial-l"
  (title := "Partial derivative ∂L_Mad / ∂A with respect to amplitude A = √ρ")
  (statement := /-- Define $\operatorname{madelungAmplitudePartialL}(m_\phi, g_\phi, V_{\mathrm{ext}}, A, \partial_t S, \nabla S)
    = -2 A(\partial_t S + (\nabla S)^2/(2m_\phi) + V_{\mathrm{ext}} + g_\phi A^2)$. -/)]
noncomputable def madelungAmplitudePartialL
    (m_phi g_phi V_ext A S_t grad_S : ℝ) : ℝ :=
  -2 * A * (S_t + grad_S ^ 2 / (2 * m_phi) + V_ext + g_phi * A ^ 2)

/-- Divergence $\nabla\cdot\frac{\partial\mathcal{L}_{\mathrm{Mad}}}{\partial(\nabla A)} = -\frac{\hbar^2}{m_\phi}\Delta A$
of the canonical amplitude-gradient flux. -/
@[blueprint "def:signals-ddf-madelung-amplitude-grad-flux-div"
  (title := "Divergence ∇·(∂L_Mad / ∂(∇A)) = -(ℏ² / m_ϕ) ΔA")
  (statement := /-- Define $\operatorname{madelungAmplitudeGradFluxDiv}(m_\phi, \hbar, \Delta A)
    = -(\hbar^2 / m_\phi)\,\Delta A$. -/)]
noncomputable def madelungAmplitudeGradFluxDiv (m_phi hbar laplacian_A : ℝ) : ℝ :=
  -(hbar ^ 2 / m_phi) * laplacian_A

/-- Euler–Lagrange residual $\mathcal{E}_A = \frac{\partial\mathcal{L}_{\mathrm{Mad}}}{\partial A} - \nabla\cdot\frac{\partial\mathcal{L}_{\mathrm{Mad}}}{\partial(\nabla A)}$
for variation with respect to the amplitude $A = \sqrt{\rho}$. -/
@[blueprint "def:signals-ddf-madelung-amplitude-el-residual"
  (title := "Euler-Lagrange amplitude residual E_A = ∂L_Mad/∂A - ∇·(∂L_Mad/∂(∇A))")
  (statement := /-- Define $\operatorname{madelungAmplitudeEulerLagrangeResidual}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, A, \Delta A, \partial_t S, \nabla S)
    = \operatorname{madelungAmplitudePartialL}(m_\phi, g_\phi, V_{\mathrm{ext}}, A, \partial_t S, \nabla S)
    - \operatorname{madelungAmplitudeGradFluxDiv}(m_\phi, \hbar, \Delta A)$. -/)]
noncomputable def madelungAmplitudeEulerLagrangeResidual
    (m_phi hbar g_phi V_ext A laplacian_A S_t grad_S : ℝ) : ℝ :=
  madelungAmplitudePartialL m_phi g_phi V_ext A S_t grad_S -
    madelungAmplitudeGradFluxDiv m_phi hbar laplacian_A

/-- Quantum Hamilton–Jacobi (QHJ) / Madelung Bernoulli equation residual:
$$\mathcal{R}_{\mathrm{QHJ}} = \partial_t S + \frac{1}{2}m_\phi v_\phi^2 + V_{\mathrm{ext}} + g_\phi A^2 - \frac{\hbar^2}{2 m_\phi}\frac{\Delta A}{A}.$$ -/
@[blueprint "def:signals-ddf-quantum-hamilton-jacobi-residual"
  (title := "Quantum Hamilton-Jacobi (QHJ) residual ∂_t S + ½ m_ϕ v_ϕ² + V_ext + g_ϕ ρ + Q(ρ)")
  (statement := /-- Define $\operatorname{quantumHamiltonJacobiResidual}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, A, \Delta A, \partial_t S, v_\phi)
    = \partial_t S + \frac{1}{2}m_\phi v_\phi^2 + V_{\mathrm{ext}} + g_\phi A^2 - \frac{\hbar^2}{2m_\phi}\frac{\Delta A}{A}$. -/)]
noncomputable def quantumHamiltonJacobiResidual
    (m_phi hbar g_phi V_ext A laplacian_A S_t v_phi : ℝ) : ℝ :=
  S_t + (1 / 2) * m_phi * v_phi ^ 2 + V_ext + g_phi * A ^ 2 -
    (hbar ^ 2 / (2 * m_phi)) * (laplacian_A / A)

/-- Dilatant sheath-compression Euler–Lagrange stationary residual
$\mathcal{R}_{\mathrm{sheath}}(\Lambda_\parallel) = \Lambda_\parallel(1 - \beta^2) - \Lambda_\parallel^{-1}$
for a translating vortex sheath Coupled to the dispersed dilatant $\varphi$-phase. -/
@[blueprint "def:signals-ddf-sheath-compression-residual"
  (title := "Dilatant sheath-compression Euler-Lagrange residual Λ_∥(1 - β²) - 1/Λ_∥")
  (statement := /-- For a \texttt{MovingSheath} $s$ and compression factor $\Lambda_\parallel$, define
    $s.\operatorname{sheathCompressionResidual}(\Lambda_\parallel) = \Lambda_\parallel(1 - s.\mathrm{betaSq}) - 1/\Lambda_\parallel$. -/)]
noncomputable def MovingSheath.sheathCompressionResidual
    {sub : DDFSubstrate} (s : MovingSheath sub) (Lambda : ℝ) : ℝ :=
  Lambda * (1 - s.betaSq) - 1 / Lambda

/-- Convex variational excess energy
$\Delta\mathcal{E}_{\mathrm{sheath}}(\Lambda_\parallel) = \frac{1}{2}m c^2(1 - \beta^2)\bigl(\Lambda_\parallel - \gamma_\varphi(v)\bigr)^2 \ge 0$
of the coupled dilatant sheath above its stationary jamming minimum $\Lambda_\parallel = \gamma_\varphi(v)$. -/
@[blueprint "def:signals-ddf-sheath-variational-excess"
  (title := "Dilatant sheath convex variational excess energy ½ m c² (1 - β²)(Λ_∥ - γ_φ)²")
  (statement := /-- Define $s.\operatorname{sheathVariationalExcess}(m, \Lambda_\parallel)
    = \frac{1}{2}m\,c^2(1 - s.\mathrm{betaSq})(\Lambda_\parallel - s.\mathrm{jammingFactor})^2$. -/)]
noncomputable def MovingSheath.sheathVariationalExcess
    {sub : DDFSubstrate} (s : MovingSheath sub) (restMass Lambda : ℝ) : ℝ :=
  (1 / 2) * restMass * sub.c ^ 2 * (1 - s.betaSq) * (Lambda - s.jammingFactor) ^ 2

/-- Worldline dilatant Lagrangian $L_{\mathrm{DDF}}(v) = -\frac{m c^2}{\gamma_\varphi(v)} = -m c^2\sqrt{1 - v^2/c^2}$
of a translating DDF vortex-sheath configuration. -/
@[blueprint "def:signals-ddf-dilatant-lagrangian"
  (title := "Worldline dilatant Lagrangian L_DDF(v) = -m c² / γ_φ(v)")
  (statement := /-- Define $s.\operatorname{dilatantLagrangian}(m) = -m\,c^2 / s.\mathrm{jammingFactor}$. -/)]
noncomputable def MovingSheath.dilatantLagrangian
    {sub : DDFSubstrate} (s : MovingSheath sub) (restMass : ℝ) : ℝ :=
  -(restMass * sub.c ^ 2) / s.jammingFactor

/-- Relativistic canonical momentum $p_{\mathrm{DDF}}(v) = \frac{\partial L_{\mathrm{DDF}}}{\partial v} = \gamma_\varphi(v)\,m\,v$
of a translating DDF vortex sheath. -/
@[blueprint "def:signals-ddf-dilatant-canonical-momentum"
  (title := "Dilatant canonical momentum p_DDF(v) = γ_φ(v) m v")
  (statement := /-- Define $s.\operatorname{dilatantCanonicalMomentum}(m)
    = s.\mathrm{jammingFactor}\cdot m\cdot s.\mathrm{velocity}$. -/)]
noncomputable def MovingSheath.dilatantCanonicalMomentum
    {sub : DDFSubstrate} (s : MovingSheath sub) (restMass : ℝ) : ℝ :=
  s.jammingFactor * restMass * s.velocity

/-- Legendre-transformed dilatant Hamiltonian $H_{\mathrm{DDF}}(v) = v\,p_{\mathrm{DDF}}(v) - L_{\mathrm{DDF}}(v)$
of a translating DDF vortex sheath. -/
@[blueprint "def:signals-ddf-dilatant-hamiltonian"
  (title := "Legendre-transformed dilatant Hamiltonian H_DDF(v) = v p_DDF(v) - L_DDF(v)")
  (statement := /-- Define $s.\operatorname{dilatantHamiltonian}(m)
    = s.\mathrm{velocity}\cdot s.\operatorname{dilatantCanonicalMomentum}(m) - s.\operatorname{dilatantLagrangian}(m)$. -/)]
noncomputable def MovingSheath.dilatantHamiltonian
    {sub : DDFSubstrate} (s : MovingSheath sub) (restMass : ℝ) : ℝ :=
  s.velocity * s.dilatantCanonicalMomentum restMass - s.dilatantLagrangian restMass

/-- Action-derived clock proper-time increment
$d\tau_D = \left(\frac{-L_{\mathrm{DDF}}(v)}{m c^2}\right)dt = \frac{dt}{\gamma_\varphi(v)}$
obtained directly from the normalized worldline dilatant action $-dS_{\mathrm{DDF}}/(m c^2)$. -/
@[blueprint "def:signals-ddf-action-proper-time"
  (title := "Action-derived clock proper time dτ_D = (-L_DDF(v) / (m c²)) dt")
  (statement := /-- Define $s.\operatorname{actionProperTime}(m, dt)
    = (-s.\operatorname{dilatantLagrangian}(m) / (m\,c^2))\,dt$. -/)]
noncomputable def MovingSheath.actionProperTime
    {sub : DDFSubstrate} (s : MovingSheath sub) (restMass dt : ℝ) : ℝ :=
  (-s.dilatantLagrangian restMass / (restMass * sub.c ^ 2)) * dt

/-- Standard uncoupled superfluid Bogoliubov squared phase velocity
$v_p^2(k) = \frac{\hbar^2 k^2}{4 m_\phi^2} + \frac{g_0 \rho_0}{m_\phi}$. -/
@[blueprint "def:signals-ddf-standard-bogoliubov-vp-sq"
  (title := "Standard superfluid Bogoliubov squared phase velocity (ℏ² k²)/(4 m_ϕ²) + g_0 ρ_0 / m_ϕ")
  (statement := /-- Define $\operatorname{standardBogoliubovPhaseVelSq}(m_\phi, g_0, \rho_0, \hbar, k)
    = (\hbar^2 k^2)/(4 m_\phi^2) + (g_0 \rho_0)/m_\phi$. -/)]
noncomputable def standardBogoliubovPhaseVelSq (m_phi g0 rho0 hbar k : ℝ) : ℝ :=
  (hbar ^ 2 * k ^ 2) / (4 * m_phi ^ 2) + (g0 * rho0) / m_phi

/-- Strain-thickened dilatant Bogoliubov squared phase velocity
$v_{p,\mathrm{DDF}}^2(k) = \frac{\hbar^2 k^2}{4 m_\phi^2} + \frac{g_0(1 + \gamma_{\mathrm{dil}} k^2)\rho_0}{m_\phi}$
with dilatant strain-coupling coefficient $\gamma_{\mathrm{dil}} > 0$
(`Review-Pop-III-GW-Remnants.md`, lines 621–660). -/
@[blueprint "def:signals-ddf-dilatant-bogoliubov-vp-sq"
  (title := "Strain-thickened dilatant Bogoliubov squared phase velocity with g(k) = g_0(1 + γ_dil k²)")
  (statement := /-- Define $\operatorname{dilatantBogoliubovPhaseVelSq}(m_\phi, g_0, \rho_0, \gamma_{\mathrm{dil}}, \hbar, k)
    = (\hbar^2 k^2)/(4 m_\phi^2) + (g_0 (1 + \gamma_{\mathrm{dil}} k^2) \rho_0)/m_\phi$. -/)]
noncomputable def dilatantBogoliubovPhaseVelSq
    (m_phi g0 rho0 gamma_dil hbar k : ℝ) : ℝ :=
  (hbar ^ 2 * k ^ 2) / (4 * m_phi ^ 2) + (g0 * (1 + gamma_dil * k ^ 2) * rho0) / m_phi

/-- **Madelung Variational Action, Continuity & Quantum Hamilton–Jacobi Euler–Lagrange Equations, and Dilatant-Phase ($\varphi$) Jamming Recovery Theorem**:
Establishes the complete dynamics-level bridge from the superfluid Gross–Pitaevskii
action and Madelung polar substitution $\psi = A e^{i S / \hbar}$ to the continuity
equation, Quantum Hamilton–Jacobi (QHJ) equation, dilatant sheath jamming law
$\Lambda_\parallel = \gamma_\varphi(v)$, action-derived Minkowski interval, and
complex Grassmannian $Gr_{\mathbb{C}}(2,4)$ Plücker invariants:
1. **Exact Polar Substitution in the Gross–Pitaevskii Lagrangian Density**:
   For $\psi = \operatorname{madelungPolarWavefunction}(A, S/\hbar)$,
   $\partial_t\psi = \operatorname{madelungPolarDerivative}(A, \dot{A}, S/\hbar, \partial_t S / \hbar)$,
   and $\nabla\psi = \operatorname{madelungPolarDerivative}(A, \nabla A, S/\hbar, \nabla S / \hbar)$ ($\hbar \neq 0$):
   - $|\psi|^2 = A^2$,
   - $-\hbar\,\operatorname{Im}(\psi^*\partial_t\psi) = -A^2\,\partial_t S$ (independent of $\dot{A}$),
   - $|\nabla\psi|^2 = (\nabla A)^2 + A^2(\nabla S / \hbar)^2$, and
   - $\mathcal{L}_{\mathrm{GP}}(\psi, \partial_t\psi, \nabla\psi) = \mathcal{L}_{\mathrm{Mad}}(A, \nabla A, \partial_t S, \nabla S) = \mathcal{L}_{\mathrm{Mad}}^\rho(A^2, 2 A\nabla A, \partial_t S, \nabla S)$,
2. **Euler–Lagrange Phase & Amplitude Variations Yield Continuity & QHJ Equations**:
   - Varying $\mathcal{L}_{\mathrm{Mad}}$ with respect to $S$ yields
     $\operatorname{madelungPhaseEulerLagrangeResidual}(-\partial_t\rho, -\nabla\cdot(\rho v_\phi)) = \operatorname{madelungContinuityResidual}(\partial_t\rho, \nabla\cdot(\rho v_\phi))$,
   - Varying $\mathcal{L}_{\mathrm{Mad}}$ with respect to $A > 0$ yields
     $\frac{\operatorname{madelungAmplitudeEulerLagrangeResidual}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, A, \Delta A, \partial_t S, \nabla S)}{-2 A} = \operatorname{quantumHamiltonJacobiResidual}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, A, \Delta A, \partial_t S, \nabla S / m_\phi)$,
   - In the stationary coarse-grained `RiverExterior` limit ($\partial_t S = 0, g_\phi = 0, \Delta A = 0$),
     $\operatorname{quantumHamiltonJacobiResidual}(m_\phi, \hbar, 0, m_\phi\cdot re.\mathrm{bernoulliPotential}(r), A, 0, 0, re.\mathrm{velocity}(r)) = 0$,
3. **Dilatant-Phase ($\varphi$) Coupling Uniquely Recovers DDF Jamming $\Lambda_\parallel = \gamma_\varphi(v)$**:
   - At $\Lambda_\parallel = s.\mathrm{jammingFactor}$, $s.\mathrm{sheathCompressionResidual}(\gamma_\varphi(v)) = 0$
     and $s.\mathrm{sheathVariationalExcess}(m, \gamma_\varphi(v)) = 0$,
   - For any $\Lambda_\parallel > 0$, $s.\mathrm{sheathCompressionResidual}(\Lambda_\parallel) = 0 \iff \Lambda_\parallel = s.\mathrm{jammingFactor}$,
     and $0 \le s.\mathrm{sheathVariationalExcess}(m, \Lambda_\parallel)$,
4. **Legendre Hamiltonian, Mass-Shell Invariant, Action-Derived Proper Time, & $Gr_{\mathbb{C}}(2,4)$ Plücker Duality**:
   - $s.\mathrm{dilatantHamiltonian}(m) = \gamma_\varphi(v) m c^2 = m c^2 + s.\mathrm{kineticEnergy}(m)$,
   - $(s.\mathrm{dilatantHamiltonian}(m))^2 - c^2(s.\mathrm{dilatantCanonicalMomentum}(m))^2 = (m c^2)^2$,
   - $s.\mathrm{actionProperTime}(m, dt) = dt / \gamma_\varphi(v)$ and
     $c^2\bigl(s.\mathrm{actionProperTime}(m, dt)\bigr)^2 = c^2 dt^2 - (v\,dt)^2$ (with no external `h_dtau` hypothesis),
   - $\bigl(s.\mathrm{dilatantLagrangian}(m)/(-m c^2)\bigr)^2 = |w_A^{\mathbb{C}}(M_{\mathrm{sheath}})|^2\,|w_B^{\mathbb{C}}(M_{\mathrm{sheath}})|^2 = 1 - s.\mathrm{betaSq}$, and
   - $\operatorname{standardBogoliubovPhaseVelSq}(m_\phi, g_0, \rho_0, \hbar, k) < \operatorname{dilatantBogoliubovPhaseVelSq}(m_\phi, g_0, \rho_0, \gamma_{\mathrm{dil}}, \hbar, k)$. -/
@[blueprint "thm:signals-ddf-madelung-lagrangian-variational-and-jamming-recovery"
  (title := "Madelung variational action, continuity and QHJ Euler-Lagrange equations, and dilatant jamming recovery theorem")
  (statement := /-- For any `DDFSubstrate` $sub$, `MovingSheath` $s$, `RiverExterior` $re$,
    $m_\phi, \hbar, A, r, m, g_0, \rho_0, \gamma_{\mathrm{dil}}, k, \Lambda_\parallel > 0$, and $g_\phi, V_{\mathrm{ext}}, \dot{A}, \nabla A, \Delta A, S, \partial_t S, \nabla S, \partial_t\rho, \nabla\cdot(\rho v_\phi), dt \in \mathbb R$:
    (1) the Madelung polar substitution $\psi = A e^{i S/\hbar}$ satisfies $|\psi|^2 = A^2$,
    $-\hbar\operatorname{Im}(\psi^*\partial_t\psi) = -A^2\partial_t S$, and
    $\mathcal{L}_{\mathrm{GP}}(\psi, \partial_t\psi, \nabla\psi) = \mathcal{L}_{\mathrm{Mad}}(A, \nabla A, \partial_t S, \nabla S) = \mathcal{L}_{\mathrm{Mad}}^\rho(A^2, 2A\nabla A, \partial_t S, \nabla S)$,
    (2) the $S$- and $A$-Euler–Lagrange residuals equal the continuity and QHJ residuals, and the stationary `RiverExterior` flow satisfies QHJ identically,
    (3) $s.\mathrm{sheathCompressionResidual}(\Lambda_\parallel) = 0 \iff \Lambda_\parallel = s.\mathrm{jammingFactor}$ with nonnegative convex excess $0 \le s.\mathrm{sheathVariationalExcess}(m, \Lambda_\parallel)$, and
    (4) $s.\mathrm{dilatantHamiltonian}(m) = m c^2 + s.\mathrm{kineticEnergy}(m)$, $H_{\mathrm{DDF}}^2 - c^2 p_{\mathrm{DDF}}^2 = m^2 c^4$,
    $c^2(s.\mathrm{actionProperTime}(m, dt))^2 = c^2 dt^2 - (v\,dt)^2$,
    $(s.\mathrm{dilatantLagrangian}(m)/(-m c^2))^2 = |w_A^{\mathbb C}(M_{\mathrm{sheath}})|^2|w_B^{\mathbb C}(M_{\mathrm{sheath}})|^2 = 1 - s.\mathrm{betaSq}$,
    and $v_p^2(k) < v_{p,\mathrm{DDF}}^2(k)$. -/)
  (proof := /-- Expand the polar complex wavefunction and derivatives using $\cos^2\theta + \sin^2\theta = 1$,
    clear denominators in the Euler–Lagrange and Legendre identities, apply `profile_closure_jamming_factor`
    and `material_minkowski_interval`, and connect to `gr24TwistorMatrix_madelung_sector_identities`. -/)]
theorem MovingSheath.madelung_lagrangian_variational_and_dilatant_jamming_identities
    {sub : DDFSubstrate} (s : MovingSheath sub) (re : RiverExterior sub)
    (m_phi hbar g_phi V_ext A A_dot grad_A laplacian_A S S_t grad_S
      dt_rho div_rho_v r restMass Lambda dt g0 rho0 gamma_dil k
      d wavelength L : ℝ) (Δℓ : ℤ) (φ x : ℝ)
    (hm_phi : 0 < m_phi) (hhbar : 0 < hbar) (hA : 0 < A) (_hr : 0 < r)
    (hm : 0 < restMass) (hLambda : 0 < Lambda)
    (hg0 : 0 < g0) (hrho0 : 0 < rho0) (hgamma_dil : 0 < gamma_dil) (hk : 0 < k)
    (_hd : 0 < d) (_hwl : 0 < wavelength) (_hL : 0 < L) :
    let θ := S / hbar
    let ψ := madelungPolarWavefunction A θ
    let ψ_t := madelungPolarDerivative A A_dot θ (S_t / hbar)
    let ψ_x := madelungPolarDerivative A grad_A θ (grad_S / hbar)
    let M_sheath := s.gr24TwistorMatrix d wavelength L Δℓ φ x
    Complex.normSq ψ = A ^ 2 ∧
      grossPitaevskiiTemporalSymplecticTerm hbar ψ ψ_t = -(A ^ 2) * S_t ∧
      Complex.normSq ψ_x = grad_A ^ 2 + A ^ 2 * (grad_S / hbar) ^ 2 ∧
      grossPitaevskiiPolarLagrangianDensity m_phi hbar g_phi V_ext ψ ψ_t ψ_x =
        madelungAmplitudeLagrangianDensity m_phi hbar g_phi V_ext A grad_A S_t grad_S ∧
      madelungHydrodynamicLagrangianDensity m_phi hbar g_phi V_ext (A ^ 2) (2 * A * grad_A) S_t grad_S =
        madelungAmplitudeLagrangianDensity m_phi hbar g_phi V_ext A grad_A S_t grad_S ∧
      madelungPhaseEulerLagrangeResidual (-dt_rho) (-div_rho_v) =
        madelungContinuityResidual dt_rho div_rho_v ∧
      madelungAmplitudeEulerLagrangeResidual m_phi hbar g_phi V_ext A laplacian_A S_t grad_S / (-2 * A) =
        quantumHamiltonJacobiResidual m_phi hbar g_phi V_ext A laplacian_A S_t (grad_S / m_phi) ∧
      quantumHamiltonJacobiResidual m_phi hbar 0 (m_phi * re.bernoulliPotential r) A 0 0 (re.velocity r) = 0 ∧
      s.sheathCompressionResidual s.jammingFactor = 0 ∧
      s.sheathVariationalExcess restMass s.jammingFactor = 0 ∧
      0 ≤ s.sheathVariationalExcess restMass Lambda ∧
      (s.sheathCompressionResidual Lambda = 0 ↔ Lambda = s.jammingFactor) ∧
      s.dilatantHamiltonian restMass = s.jammingFactor * restMass * sub.c ^ 2 ∧
      s.dilatantHamiltonian restMass = restMass * sub.c ^ 2 + s.kineticEnergy restMass ∧
      (s.dilatantHamiltonian restMass) ^ 2 -
          sub.c ^ 2 * (s.dilatantCanonicalMomentum restMass) ^ 2 =
        (restMass * sub.c ^ 2) ^ 2 ∧
      s.actionProperTime restMass dt = dt / s.jammingFactor ∧
      sub.c ^ 2 * (s.actionProperTime restMass dt) ^ 2 =
        sub.c ^ 2 * dt ^ 2 - (s.velocity * dt) ^ 2 ∧
      (s.dilatantLagrangian restMass / (-(restMass * sub.c ^ 2))) ^ 2 =
        Complex.normSq (complexPluckerSinkAmplitudeA M_sheath) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_sheath) ∧
      (s.dilatantLagrangian restMass / (-(restMass * sub.c ^ 2))) ^ 2 = 1 - s.betaSq ∧
      standardBogoliubovPhaseVelSq m_phi g0 rho0 hbar k <
        dilatantBogoliubovPhaseVelSq m_phi g0 rho0 gamma_dil hbar k := by
  intro θ ψ ψ_t ψ_x M_sheath
  have hhbar_ne : hbar ≠ 0 := ne_of_gt hhbar
  have hm_phi_ne : m_phi ≠ 0 := ne_of_gt hm_phi
  have hA_ne : A ≠ 0 := ne_of_gt hA
  have h_trig : Real.cos θ ^ 2 + Real.sin θ ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
  have h_norm_psi : Complex.normSq ψ = A ^ 2 := by
    dsimp [ψ, madelungPolarWavefunction]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = A ^ 2 * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by ring
      _ = A ^ 2 := by rw [h_trig, mul_one]
  have h_symp : grossPitaevskiiTemporalSymplecticTerm hbar ψ ψ_t = -(A ^ 2) * S_t := by
    dsimp [grossPitaevskiiTemporalSymplecticTerm, ψ, ψ_t,
      madelungPolarWavefunction, madelungPolarDerivative]
    simp only [Complex.conj_ofReal, map_add, map_mul, Complex.conj_I,
      Complex.add_re, Complex.add_im,
      Complex.mul_re, Complex.mul_im, Complex.neg_re, Complex.neg_im,
      Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = -hbar * (A ^ 2 * (S_t / hbar) * (Real.cos θ ^ 2 + Real.sin θ ^ 2)) := by ring
      _ = -hbar * (A ^ 2 * (S_t / hbar)) := by rw [h_trig, mul_one]
      _ = -(A ^ 2) * S_t := by field_simp [hhbar_ne]
  have h_norm_psix : Complex.normSq ψ_x = grad_A ^ 2 + A ^ 2 * (grad_S / hbar) ^ 2 := by
    dsimp [ψ_x, madelungPolarDerivative]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (grad_A ^ 2 + A ^ 2 * (grad_S / hbar) ^ 2) * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by ring
      _ = grad_A ^ 2 + A ^ 2 * (grad_S / hbar) ^ 2 := by rw [h_trig, mul_one]
  have h_gp_eq_mad :
      grossPitaevskiiPolarLagrangianDensity m_phi hbar g_phi V_ext ψ ψ_t ψ_x =
        madelungAmplitudeLagrangianDensity m_phi hbar g_phi V_ext A grad_A S_t grad_S := by
    unfold grossPitaevskiiPolarLagrangianDensity madelungAmplitudeLagrangianDensity
    rw [h_symp, h_norm_psix, h_norm_psi]
    field_simp [hhbar_ne, hm_phi_ne]
    ring
  have h_hydro_eq_amp :
      madelungHydrodynamicLagrangianDensity m_phi hbar g_phi V_ext (A ^ 2) (2 * A * grad_A) S_t grad_S =
        madelungAmplitudeLagrangianDensity m_phi hbar g_phi V_ext A grad_A S_t grad_S := by
    unfold madelungHydrodynamicLagrangianDensity madelungAmplitudeLagrangianDensity
    field_simp [hA_ne, hm_phi_ne]
    ring
  have h_cont :
      madelungPhaseEulerLagrangeResidual (-dt_rho) (-div_rho_v) =
        madelungContinuityResidual dt_rho div_rho_v := by
    unfold madelungPhaseEulerLagrangeResidual madelungContinuityResidual
    ring
  have h_qhj :
      madelungAmplitudeEulerLagrangeResidual m_phi hbar g_phi V_ext A laplacian_A S_t grad_S / (-2 * A) =
        quantumHamiltonJacobiResidual m_phi hbar g_phi V_ext A laplacian_A S_t (grad_S / m_phi) := by
    unfold madelungAmplitudeEulerLagrangeResidual madelungAmplitudePartialL
      madelungAmplitudeGradFluxDiv quantumHamiltonJacobiResidual
    field_simp [hA_ne, hm_phi_ne]
    ring
  have h_river_qhj :
      quantumHamiltonJacobiResidual m_phi hbar 0 (m_phi * re.bernoulliPotential r) A 0 0 (re.velocity r) = 0 := by
    unfold quantumHamiltonJacobiResidual RiverExterior.bernoulliPotential
    ring
  have h_one_sub_pos : 0 < 1 - s.betaSq := s.one_sub_betaSq_pos
  have h_jam_pos : 0 < s.jammingFactor := s.jammingFactor_pos
  have h_jam_ne : s.jammingFactor ≠ 0 := ne_of_gt h_jam_pos
  have h_jam_sq : s.jammingFactor ^ 2 * (1 - s.betaSq) = 1 := by
    dsimp [MovingSheath.jammingFactor]
    rw [div_pow, one_pow, Real.sq_sqrt (le_of_lt h_one_sub_pos)]
    exact div_mul_cancel₀ 1 (ne_of_gt h_one_sub_pos)
  have h_res_jam : s.sheathCompressionResidual s.jammingFactor = 0 := by
    unfold MovingSheath.sheathCompressionResidual
    have h_div : s.jammingFactor * (1 - s.betaSq) = 1 / s.jammingFactor := by
      rw [eq_div_iff h_jam_ne]
      calc
        s.jammingFactor * (1 - s.betaSq) * s.jammingFactor =
          s.jammingFactor ^ 2 * (1 - s.betaSq) := by ring
        _ = 1 := h_jam_sq
    linarith
  have h_exc_jam : s.sheathVariationalExcess restMass s.jammingFactor = 0 := by
    unfold MovingSheath.sheathVariationalExcess
    ring
  have hc_pos : 0 < sub.c := sub.c_pos
  have hc_ne : sub.c ≠ 0 := ne_of_gt hc_pos
  have h_exc_nonneg : 0 ≤ s.sheathVariationalExcess restMass Lambda := by
    unfold MovingSheath.sheathVariationalExcess
    positivity
  have hLambda_ne : Lambda ≠ 0 := ne_of_gt hLambda
  have h_res_iff : s.sheathCompressionResidual Lambda = 0 ↔ Lambda = s.jammingFactor := by
    constructor
    · intro h_res
      unfold MovingSheath.sheathCompressionResidual at h_res
      have h_closure : Lambda ^ 2 * (1 - s.betaSq) = 1 := by
        have h_eq : Lambda * (1 - s.betaSq) = 1 / Lambda := sub_eq_zero.mp h_res
        have h_mul := congrArg (fun z => Lambda * z) h_eq
        have h_rhs : Lambda * (1 / Lambda) = 1 := mul_one_div_cancel hLambda_ne
        calc
          Lambda ^ 2 * (1 - s.betaSq) = Lambda * (Lambda * (1 - s.betaSq)) := by ring
          _ = Lambda * (1 / Lambda) := h_mul
          _ = 1 := h_rhs
      exact profile_closure_jamming_factor s Lambda hLambda h_closure
    · intro h_eq
      rw [h_eq]
      exact h_res_jam
  have h_ham_eq : s.dilatantHamiltonian restMass = s.jammingFactor * restMass * sub.c ^ 2 := by
    unfold MovingSheath.dilatantHamiltonian MovingSheath.dilatantCanonicalMomentum
      MovingSheath.dilatantLagrangian
    have h_inv : 1 / s.jammingFactor = s.jammingFactor * (1 - s.betaSq) := by
      rw [div_eq_iff h_jam_ne]
      calc
        1 = s.jammingFactor ^ 2 * (1 - s.betaSq) := h_jam_sq.symm
        _ = s.jammingFactor * (1 - s.betaSq) * s.jammingFactor := by ring
    calc
      s.velocity * (s.jammingFactor * restMass * s.velocity) -
          -(restMass * sub.c ^ 2) / s.jammingFactor
        = s.jammingFactor * restMass * s.velocity ^ 2 +
            restMass * sub.c ^ 2 * (1 / s.jammingFactor) := by ring
      _ = s.jammingFactor * restMass * s.velocity ^ 2 +
            restMass * sub.c ^ 2 * (s.jammingFactor * (1 - s.betaSq)) := by rw [h_inv]
      _ = s.jammingFactor * restMass * sub.c ^ 2 *
            (s.velocity ^ 2 / sub.c ^ 2 + (1 - s.betaSq)) := by
            field_simp [hc_ne]
      _ = s.jammingFactor * restMass * sub.c ^ 2 := by
            dsimp [MovingSheath.betaSq]
            ring
  have h_ham_kin :
      s.dilatantHamiltonian restMass = restMass * sub.c ^ 2 + s.kineticEnergy restMass := by
    rw [h_ham_eq, (s.total_energy_eq restMass).symm]
  have h_mass_shell :
      (s.dilatantHamiltonian restMass) ^ 2 -
          sub.c ^ 2 * (s.dilatantCanonicalMomentum restMass) ^ 2 =
        (restMass * sub.c ^ 2) ^ 2 := by
    rw [h_ham_eq]
    unfold MovingSheath.dilatantCanonicalMomentum
    calc
      (s.jammingFactor * restMass * sub.c ^ 2) ^ 2 -
          sub.c ^ 2 * (s.jammingFactor * restMass * s.velocity) ^ 2
        = (restMass * sub.c ^ 2) ^ 2 *
            (s.jammingFactor ^ 2 * (1 - s.velocity ^ 2 / sub.c ^ 2)) := by
            field_simp [hc_ne]
      _ = (restMass * sub.c ^ 2) ^ 2 * (s.jammingFactor ^ 2 * (1 - s.betaSq)) := by rfl
      _ = (restMass * sub.c ^ 2) ^ 2 := by rw [h_jam_sq, mul_one]
  have hm_ne : restMass ≠ 0 := ne_of_gt hm
  have h_tau : s.actionProperTime restMass dt = dt / s.jammingFactor := by
    unfold MovingSheath.actionProperTime MovingSheath.dilatantLagrangian
    field_simp [hm_ne, hc_ne, h_jam_ne]
  have h_mink :
      sub.c ^ 2 * (s.actionProperTime restMass dt) ^ 2 =
        sub.c ^ 2 * dt ^ 2 - (s.velocity * dt) ^ 2 :=
    material_minkowski_interval s dt (s.actionProperTime restMass dt) h_tau
  have h_lag_sq :
      (s.dilatantLagrangian restMass / (-(restMass * sub.c ^ 2))) ^ 2 = 1 - s.betaSq := by
    unfold MovingSheath.dilatantLagrangian
    have h_mc_ne : -(restMass * sub.c ^ 2) ≠ 0 := neg_ne_zero.mpr (mul_ne_zero hm_ne (pow_ne_zero 2 hc_ne))
    have h_quot : -(restMass * sub.c ^ 2) / s.jammingFactor / -(restMass * sub.c ^ 2) =
        1 / s.jammingFactor := by
      field_simp [h_mc_ne, h_jam_ne]
    rw [h_quot, div_pow, one_pow]
    dsimp [MovingSheath.jammingFactor]
    rw [div_pow, one_pow, Real.sq_sqrt (le_of_lt h_one_sub_pos), one_div_one_div]
  have h_mad := s.gr24TwistorMatrix_madelung_sector_identities d wavelength L Δℓ φ x
  have h_lag_plucker :
      (s.dilatantLagrangian restMass / (-(restMass * sub.c ^ 2))) ^ 2 =
        Complex.normSq (complexPluckerSinkAmplitudeA M_sheath) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_sheath) := by
    rw [h_lag_sq]
    have h_prod :
        Complex.normSq (complexPluckerSinkAmplitudeA M_sheath) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_sheath) =
        1 - s.betaSq := by
      dsimp [M_sheath]
      rw [h_mad.1, h_mad.2.1]
      dsimp [MovingSheath.beta, MovingSheath.betaSq]
      ring
    exact h_prod.symm
  have h_bog_gt :
      standardBogoliubovPhaseVelSq m_phi g0 rho0 hbar k <
        dilatantBogoliubovPhaseVelSq m_phi g0 rho0 gamma_dil hbar k := by
    unfold standardBogoliubovPhaseVelSq dilatantBogoliubovPhaseVelSq
    have h_extra : 0 < (g0 * gamma_dil * k ^ 2 * rho0) / m_phi := by positivity
    have h_split :
        (g0 * (1 + gamma_dil * k ^ 2) * rho0) / m_phi =
          (g0 * rho0) / m_phi + (g0 * gamma_dil * k ^ 2 * rho0) / m_phi := by
      field_simp [hm_phi_ne]
    linarith
  exact ⟨h_norm_psi, h_symp, h_norm_psix, h_gp_eq_mad, h_hydro_eq_amp,
    h_cont, h_qhj, h_river_qhj, h_res_jam, h_exc_jam, h_exc_nonneg,
    h_res_iff, h_ham_eq, h_ham_kin, h_mass_shell, h_tau, h_mink,
    h_lag_plucker, h_lag_sq, h_bog_gt⟩

/-- Positive-definite Madelung amplitude-phase Hamiltonian density
$$\mathcal{H}_{\mathrm{Mad}}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, A, \nabla A, \nabla S) = \pi_S\,\partial_t S - \mathcal{L}_{\mathrm{Mad}} = A^2\left(\frac{(\nabla S)^2}{2 m_\phi} + V_{\mathrm{ext}}\right) + \frac{g_\phi}{2}A^4 + \frac{\hbar^2}{2 m_\phi}(\nabla A)^2$$
obtained by Legendre-transforming $\mathcal{L}_{\mathrm{Mad}}$ with respect to $\partial_t S$
using $\pi_S = \partial\mathcal{L}_{\mathrm{Mad}}/\partial(\partial_t S) = -A^2 = -\rho$. -/
@[blueprint "def:signals-ddf-madelung-amplitude-hamiltonian-density"
  (title := "Madelung amplitude-phase Hamiltonian density H_Mad = π_S ∂_t S - L_Mad")
  (statement := /-- Define $\operatorname{madelungAmplitudeHamiltonianDensity}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, A, \nabla A, \nabla S)
    = A^2((\nabla S)^2/(2m_\phi) + V_{\mathrm{ext}}) + \frac{g_\phi}{2}A^4 + \frac{\hbar^2}{2m_\phi}(\nabla A)^2$. -/)]
noncomputable def madelungAmplitudeHamiltonianDensity
    (m_phi hbar g_phi V_ext A grad_A grad_S : ℝ) : ℝ :=
  A ^ 2 * (grad_S ^ 2 / (2 * m_phi) + V_ext) +
    (g_phi / 2) * A ^ 4 +
    (hbar ^ 2 / (2 * m_phi)) * grad_A ^ 2

/-- Hydrodynamic density-velocity Madelung Hamiltonian density
$$\mathcal{H}_{\mathrm{Mad}}^\rho(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, \rho, \nabla\rho, v_\phi) = \frac{1}{2}m_\phi\rho v_\phi^2 + V_{\mathrm{ext}}\rho + \frac{g_\phi}{2}\rho^2 + \frac{\hbar^2}{8 m_\phi}\frac{(\nabla\rho)^2}{\rho}.$$ -/
@[blueprint "def:signals-ddf-madelung-hydrodynamic-hamiltonian-density"
  (title := "Madelung hydrodynamic Hamiltonian density H_Mad^ρ(ρ, ∇ρ, v_ϕ)")
  (statement := /-- Define $\operatorname{madelungHydrodynamicHamiltonianDensity}(m_\phi, \hbar, g_\phi, V_{\mathrm{ext}}, \rho, \nabla\rho, v_\phi)
    = \frac{1}{2}m_\phi\rho v_\phi^2 + V_{\mathrm{ext}}\rho + \frac{g_\phi}{2}\rho^2 + \frac{\hbar^2}{8m_\phi}\frac{(\nabla\rho)^2}{\rho}$. -/)]
noncomputable def madelungHydrodynamicHamiltonianDensity
    (m_phi hbar g_phi V_ext rho grad_rho v_phi : ℝ) : ℝ :=
  (1 / 2) * m_phi * rho * v_phi ^ 2 +
    V_ext * rho +
    (g_phi / 2) * rho ^ 2 +
    (hbar ^ 2 / (8 * m_phi)) * (grad_rho ^ 2 / rho)

/-- Compressible Madelung–Euler momentum equation residual
$$\mathcal{R}_{\mathrm{Euler}} = \partial_t v_\phi + v_\phi\nabla v_\phi + \frac{1}{m_\phi}\bigl(\nabla V_{\mathrm{ext}} + g_\phi\nabla\rho + \nabla Q\bigr)$$
obtained by taking the spatial gradient of the Quantum Hamilton–Jacobi (QHJ)
equation and dividing by $m_\phi > 0$. -/
@[blueprint "def:signals-ddf-madelung-euler-momentum-residual"
  (title := "Compressible Madelung-Euler momentum residual ∂_t v_ϕ + v_ϕ ∇v_ϕ + (∇V_ext + g_ϕ ∇ρ + ∇Q)/m_ϕ")
  (statement := /-- Define $\operatorname{madelungEulerMomentumResidual}(m_\phi, g_\phi, \partial_t v_\phi, v_\phi, \nabla v_\phi, \nabla V_{\mathrm{ext}}, \nabla\rho, \nabla Q)
    = \partial_t v_\phi + v_\phi\nabla v_\phi + (\nabla V_{\mathrm{ext}} + g_\phi\nabla\rho + \nabla Q)/m_\phi$. -/)]
noncomputable def madelungEulerMomentumResidual
    (m_phi g_phi dt_v_phi v_phi grad_v_phi grad_V_ext grad_rho grad_Q : ℝ) : ℝ :=
  dt_v_phi + v_phi * grad_v_phi + (grad_V_ext + g_phi * grad_rho + grad_Q) / m_phi

/-- Core Bohm quantum-confinement potential
$$Q_{\mathrm{STED}}(m_{\mathrm{carrier}}, \hbar, \lambda_{\mathrm{write}}, \mathrm{NA}, \zeta_{532}) = \frac{\hbar^2}{2 m_{\mathrm{carrier}}\,w_{\mathrm{STED}}^2(\lambda_{\mathrm{write}}, \mathrm{NA}, \zeta_{532})}$$
of an isotropic 2D Gaussian nanolithography focal spot compressed by a $532\text{ nm}$
helical doughnut STED depletion beam of saturation ratio $\zeta_{532} \ge 0$. -/
@[blueprint "def:signals-ddf-sted-core-bohm-potential"
  (title := "STED-depleted focal spot core Bohm quantum potential ℏ² / (2 m w_STED²)")
  (statement := /-- Define $\operatorname{stedCoreBohmPotential}(m_{\mathrm{carrier}}, \hbar, \lambda_{\mathrm{write}}, \mathrm{NA}, \zeta_{532})
    = \hbar^2 / (2 m_{\mathrm{carrier}}\,\operatorname{stedDepletedLinewidthSq}(\lambda_{\mathrm{write}}, \mathrm{NA}, \zeta_{532}))$. -/)]
noncomputable def stedCoreBohmPotential
    (m_carrier hbar lambda_write na sat_ratio : ℝ) : ℝ :=
  hbar ^ 2 / (2 * m_carrier * stedDepletedLinewidthSq lambda_write na sat_ratio)

/-- **Madelung Field Legendre Hamiltonian, QHJ-to-Euler Momentum Bridge, $\text{AdS}_5$/DDF Plücker Lapse, and $405\text{ nm}/532\text{ nm}$ STED Nanolithography Quantum-Confinement Theorem**:
Resolves and connects four cross-domain structural bridges:
1. **Field Legendre Transform & Positive-Definite Madelung Hamiltonian Density ($\mathcal{H}_{\mathrm{Mad}} \ge 0$)**:
   - $\pi_S\,\partial_t S - \mathcal{L}_{\mathrm{Mad}}(A, \nabla A, \partial_t S, \nabla S) = \mathcal{H}_{\mathrm{Mad}}(A, \nabla A, \nabla S)$ (explaining why kinetic and potential terms appear with minus signs in $\mathcal{L}_{\mathrm{Mad}} = \pi_S\partial_t S - \mathcal{H}_{\mathrm{Mad}}$),
   - $\mathcal{H}_{\mathrm{Mad}}^\rho(A^2, 2A\nabla A, \nabla S / m_\phi) = \mathcal{H}_{\mathrm{Mad}}(A, \nabla A, \nabla S)$, and
   - $0 \le \mathcal{H}_{\mathrm{Mad}}(A, \nabla A, \nabla S)$ whenever $m_\phi > 0, V_{\mathrm{ext}} \ge 0, g_\phi \ge 0$,
2. **Exact Gradient Bridge from Quantum Hamilton–Jacobi (QHJ) to Compressible Madelung–Euler Momentum**:
   Dividing the spatial gradient of the QHJ equation by $m_\phi > 0$ (with $\nabla(\partial_t S) = m_\phi\partial_t v_\phi$ and $\nabla(\frac{1}{2}m_\phi v_\phi^2) = m_\phi v_\phi\nabla v_\phi$) yields $\operatorname{madelungEulerMomentumResidual}$ identically,
3. **Unified Worldline Action, $Gr_{\mathbb{C}}(2,4)$ Plücker Product, and $\text{AdS}_5$ Planar Black-Brane Emblackening**:
   For $0 < z < z_H$ and $\beta_{\text{AdS}_5} = (z / z_H)^2$, the uncrossed $Gr_{\mathbb{C}}(2,4)$ Plücker product of $M_{\text{AdS}_5} = \operatorname{ddfThermalGr24Matrix}(\beta_{\text{AdS}_5}, \theta)$ equals $1 - \beta_{\text{AdS}_5}^2 = \operatorname{adsPlanarBlackBraneEmblackening}(z, z_H, 4) > 0$, matching $(L_{\mathrm{DDF}}/(-mc^2))^2 = 1 - \beta_{\mathrm{DDF}}^2$ on $M_{\mathrm{sheath}}$,
4. **Madelung Polar Wave Superposition & $532\text{ nm}$ STED Bohm Confinement in Carbon RISC-V Nanolithography**:
   - In-phase two-spline Madelung density equals `twoTraceConstructiveSqueezePeak`:
     $|\psi(A_1, \theta) + \psi(A_2, \theta)|^2 = (A_1 + A_2)^2 = \operatorname{twoTraceConstructiveSqueezePeak}(A_1, A_2)$,
   - Quadrature ($\Delta\theta = \pi/2$) / orthogonal-flash Madelung density eliminates the $2 A_1 A_2$ interference cross-term:
     $|\psi(A_1, \theta) + \psi(A_2, \theta + \pi/2)|^2 = A_1^2 + A_2^2 < \operatorname{twoTraceConstructiveSqueezePeak}(A_1, A_2)$, and
   - $532\text{ nm}$ STED depletion ($\zeta_{532} > 0$) amplifies the core Bohm quantum potential of the focal write spot by $(1 + \zeta_{532})\times$ ($64\times$ at $\zeta_{532} = 63$). -/
@[blueprint "thm:signals-ddf-madelung-hamiltonian-euler-ads-nanolithography-bridge"
  (title := "Madelung Legendre Hamiltonian, QHJ-to-Euler momentum bridge, AdS_5 Plücker lapse, and STED nanolithography theorem")
  (statement := /-- For $m_\phi, \hbar, A, A_1, A_2, \lambda_w, \mathrm{NA}, \zeta_{532} > 0$, $0 < z < z_H$, and $V_{\mathrm{ext}}, g_\phi \ge 0$:
    (1) $\pi_S(A^2)\,\partial_t S - \mathcal{L}_{\mathrm{Mad}} = \mathcal{H}_{\mathrm{Mad}} = \mathcal{H}_{\mathrm{Mad}}^\rho(A^2, 2A\nabla A, \nabla S/m_\phi) \ge 0$,
    (2) $((m_\phi\partial_t v_\phi) + (m_\phi v_\phi\nabla v_\phi) + \nabla V_{\mathrm{ext}} + g_\phi\nabla\rho + \nabla Q)/m_\phi = \operatorname{madelungEulerMomentumResidual}$,
    (3) $|w_A^{\mathbb C}(M_{\text{AdS}_5})|^2 |w_B^{\mathbb C}(M_{\text{AdS}_5})|^2 = 1 - (z/z_H)^4 = \operatorname{adsPlanarBlackBraneEmblackening}(z, z_H, 4) > 0$, and
    (4) $|\psi(A_1,\theta)+\psi(A_2,\theta)|^2 = \operatorname{twoTraceConstructiveSqueezePeak}(A_1, A_2)$,
    $|\psi(A_1,\theta)+\psi(A_2,\theta+\pi/2)|^2 = A_1^2 + A_2^2 < \operatorname{twoTraceConstructiveSqueezePeak}(A_1, A_2)$, and
    $\operatorname{stedCoreBohmPotential}(m_\phi, \hbar, \lambda_w, \mathrm{NA}, \zeta_{532}) = (1 + \zeta_{532})\operatorname{stedCoreBohmPotential}(m_\phi, \hbar, \lambda_w, \mathrm{NA}, 0)$. -/)
  (proof := /-- Expand the Legendre transform and hydrodynamic density relations by `field_simp` and `ring`,
    evaluate the $\pi/2$ phase-shifted polar wavefunction using $\cos(\theta+\pi/2)=-\sin\theta$ and $\sin(\theta+\pi/2)=\cos\theta$,
    and simplify `stedCoreBohmPotential` over `stedDepletedLinewidthSq`. -/)]
theorem madelung_hamiltonian_euler_ads_and_nanolithography_bridge_identities
    (m_phi hbar g_phi V_ext A grad_A S_t grad_S
      dt_v_phi v_phi grad_v_phi grad_V_ext grad_rho grad_Q
      z z_H A1 A2 lambda_w na sat_ratio θ : ℝ)
    (hm_phi : 0 < m_phi) (hhbar : 0 < hbar) (hA : 0 < A)
    (hV_nonneg : 0 ≤ V_ext) (hg_nonneg : 0 ≤ g_phi)
    (hz_pos : 0 < z) (hz_lt : z < z_H)
    (hA1 : 0 < A1) (hA2 : 0 < A2)
    (hlam : 0 < lambda_w) (hna : 0 < na) (hsat : 0 < sat_ratio) :
    let M_ads5 := ddfThermalGr24Matrix ((z / z_H) ^ 2) θ
    let ψ1 := madelungPolarWavefunction A1 θ
    let ψ2_inPhase := madelungPolarWavefunction A2 θ
    let ψ2_quad := madelungPolarWavefunction A2 (θ + Real.pi / 2)
    madelungPhaseCanonicalMomentum (A ^ 2) * S_t -
        madelungAmplitudeLagrangianDensity m_phi hbar g_phi V_ext A grad_A S_t grad_S =
      madelungAmplitudeHamiltonianDensity m_phi hbar g_phi V_ext A grad_A grad_S ∧
      madelungHydrodynamicHamiltonianDensity m_phi hbar g_phi V_ext (A ^ 2) (2 * A * grad_A) (grad_S / m_phi) =
        madelungAmplitudeHamiltonianDensity m_phi hbar g_phi V_ext A grad_A grad_S ∧
      0 ≤ madelungAmplitudeHamiltonianDensity m_phi hbar g_phi V_ext A grad_A grad_S ∧
      ((m_phi * dt_v_phi) + (m_phi * v_phi * grad_v_phi) + grad_V_ext + g_phi * grad_rho + grad_Q) / m_phi =
        madelungEulerMomentumResidual m_phi g_phi dt_v_phi v_phi grad_v_phi grad_V_ext grad_rho grad_Q ∧
      Complex.normSq (complexPluckerSinkAmplitudeA M_ads5) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_ads5) =
        adsPlanarBlackBraneEmblackening z z_H 4 ∧
      0 < adsPlanarBlackBraneEmblackening z z_H 4 ∧
      Complex.normSq (ψ1 + ψ2_inPhase) = twoTraceConstructiveSqueezePeak A1 A2 ∧
      Complex.normSq (ψ1 + ψ2_quad) = A1 ^ 2 + A2 ^ 2 ∧
      Complex.normSq (ψ1 + ψ2_quad) < Complex.normSq (ψ1 + ψ2_inPhase) ∧
      stedCoreBohmPotential m_phi hbar lambda_w na sat_ratio =
        (1 + sat_ratio) * stedCoreBohmPotential m_phi hbar lambda_w na 0 ∧
      stedCoreBohmPotential m_phi hbar 405 (7 / 5) 63 =
        64 * stedCoreBohmPotential m_phi hbar 405 (7 / 5) 0 := by
  intro M_ads5 ψ1 ψ2_inPhase ψ2_quad
  have hm_ne : m_phi ≠ 0 := ne_of_gt hm_phi
  have hA_ne : A ≠ 0 := ne_of_gt hA
  have h_leg :
      madelungPhaseCanonicalMomentum (A ^ 2) * S_t -
          madelungAmplitudeLagrangianDensity m_phi hbar g_phi V_ext A grad_A S_t grad_S =
        madelungAmplitudeHamiltonianDensity m_phi hbar g_phi V_ext A grad_A grad_S := by
    unfold madelungPhaseCanonicalMomentum madelungAmplitudeLagrangianDensity
      madelungAmplitudeHamiltonianDensity
    ring
  have h_hydro_ham :
      madelungHydrodynamicHamiltonianDensity m_phi hbar g_phi V_ext (A ^ 2) (2 * A * grad_A) (grad_S / m_phi) =
        madelungAmplitudeHamiltonianDensity m_phi hbar g_phi V_ext A grad_A grad_S := by
    unfold madelungHydrodynamicHamiltonianDensity madelungAmplitudeHamiltonianDensity
    field_simp [hm_ne, hA_ne]
    ring
  have h_ham_nonneg :
      0 ≤ madelungAmplitudeHamiltonianDensity m_phi hbar g_phi V_ext A grad_A grad_S := by
    unfold madelungAmplitudeHamiltonianDensity
    positivity
  have h_euler :
      ((m_phi * dt_v_phi) + (m_phi * v_phi * grad_v_phi) + grad_V_ext + g_phi * grad_rho + grad_Q) / m_phi =
        madelungEulerMomentumResidual m_phi g_phi dt_v_phi v_phi grad_v_phi grad_V_ext grad_rho grad_Q := by
    unfold madelungEulerMomentumResidual
    field_simp [hm_ne]
    ring
  have hzH_pos : 0 < z_H := lt_trans hz_pos hz_lt
  have h_ratio_pos : 0 < z / z_H := div_pos hz_pos hzH_pos
  have h_ratio_lt1 : z / z_H < 1 := (div_lt_one hzH_pos).mpr hz_lt
  have h_beta_ads_nonneg : 0 ≤ (z / z_H) ^ 2 := sq_nonneg (z / z_H)
  have h_beta_ads_lt1 : (z / z_H) ^ 2 < 1 := by
    nlinarith [h_ratio_pos, h_ratio_lt1]
  have h1p : 0 ≤ 1 + (z / z_H) ^ 2 := by positivity
  have h1m : 0 ≤ 1 - (z / z_H) ^ 2 := by linarith
  have h_minors := complexGr24ChannelMatrix_minors
    (↑(Real.sqrt (1 + (z / z_H) ^ 2) * Real.cos θ) +
      Complex.I * ↑(Real.sqrt (1 + (z / z_H) ^ 2) * Real.sin θ))
    (↑(Real.sqrt (1 - (z / z_H) ^ 2) * Real.cos θ) -
      Complex.I * ↑(Real.sqrt (1 - (z / z_H) ^ 2) * Real.sin θ))
  have h_wA : Complex.normSq (complexPluckerSinkAmplitudeA M_ads5) = 1 + (z / z_H) ^ 2 := by
    dsimp [M_ads5, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeA]
    rw [h_minors.1]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 + (z / z_H) ^ 2)) ^ 2 * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by ring
      _ = 1 + (z / z_H) ^ 2 := by rw [Real.sq_sqrt h1p, Real.cos_sq_add_sin_sq, mul_one]
  have h_wB : Complex.normSq (complexPluckerSinkAmplitudeB M_ads5) = 1 - (z / z_H) ^ 2 := by
    dsimp [M_ads5, ddfThermalGr24Matrix, complexPluckerSinkAmplitudeB]
    rw [h_minors.2.1]
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (Real.sqrt (1 - (z / z_H) ^ 2)) ^ 2 * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by ring
      _ = 1 - (z / z_H) ^ 2 := by rw [Real.sq_sqrt h1m, Real.cos_sq_add_sin_sq, mul_one]
  have h_ads_lapse :
      Complex.normSq (complexPluckerSinkAmplitudeA M_ads5) *
          Complex.normSq (complexPluckerSinkAmplitudeB M_ads5) =
        adsPlanarBlackBraneEmblackening z z_H 4 := by
    rw [h_wA, h_wB]
    unfold adsPlanarBlackBraneEmblackening
    ring
  have h_ads_pos : 0 < adsPlanarBlackBraneEmblackening z z_H 4 := by
    have h_prod_pos : 0 < (1 + (z / z_H) ^ 2) * (1 - (z / z_H) ^ 2) := by
      apply mul_pos <;> linarith [h_beta_ads_nonneg, h_beta_ads_lt1]
    unfold adsPlanarBlackBraneEmblackening
    nlinarith
  have h_trig : Real.cos θ ^ 2 + Real.sin θ ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
  have h_in_phase : Complex.normSq (ψ1 + ψ2_inPhase) = twoTraceConstructiveSqueezePeak A1 A2 := by
    dsimp [ψ1, ψ2_inPhase, madelungPolarWavefunction, twoTraceConstructiveSqueezePeak]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (A1 + A2) ^ 2 * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by ring
      _ = (A1 + A2) ^ 2 := by rw [h_trig, mul_one]
  have h_quad : Complex.normSq (ψ1 + ψ2_quad) = A1 ^ 2 + A2 ^ 2 := by
    dsimp [ψ1, ψ2_quad, madelungPolarWavefunction]
    rw [Real.cos_add_pi_div_two, Real.sin_add_pi_div_two]
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
      Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
    calc
      _ = (A1 ^ 2 + A2 ^ 2) * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by ring
      _ = A1 ^ 2 + A2 ^ 2 := by rw [h_trig, mul_one]
  have h_quad_lt : Complex.normSq (ψ1 + ψ2_quad) < Complex.normSq (ψ1 + ψ2_inPhase) := by
    rw [h_quad, h_in_phase]
    unfold twoTraceConstructiveSqueezePeak
    have h_cross : 0 < 2 * A1 * A2 := by positivity
    nlinarith
  have hlam_ne : lambda_w ≠ 0 := ne_of_gt hlam
  have hna_ne : na ≠ 0 := ne_of_gt hna
  have h1sat_ne : 1 + sat_ratio ≠ 0 := by linarith
  have h_sted_bohm :
      stedCoreBohmPotential m_phi hbar lambda_w na sat_ratio =
        (1 + sat_ratio) * stedCoreBohmPotential m_phi hbar lambda_w na 0 := by
    unfold stedCoreBohmPotential stedDepletedLinewidthSq
    field_simp [hm_ne, hlam_ne, hna_ne, h1sat_ne]
    ring
  have h_sted_64 :
      stedCoreBohmPotential m_phi hbar 405 (7 / 5) 63 =
        64 * stedCoreBohmPotential m_phi hbar 405 (7 / 5) 0 := by
    have h63 :=
      stedCoreBohmPotential m_phi hbar 405 (7 / 5) 63
    unfold stedCoreBohmPotential stedDepletedLinewidthSq
    field_simp [hm_ne]
    ring
  exact ⟨h_leg, h_hydro_ham, h_ham_nonneg, h_euler, h_ads_lapse, h_ads_pos,
    h_in_phase, h_quad, h_quad_lt, h_sted_bohm, h_sted_64⟩

/-! ## Gravitational Waves With DDF: Dispersed-Phase ($\varphi$) Strain & Luminosity Decomposition, GPE Vortex Secondary Scattering, Kelvin-Wave Tail Damping, TT vs. Jammed Tensor Splats, and 4D Schur-Complement Conditioning

Formalizes the quantum-hydrodynamic extensions of quadrupole gravitational-wave
generation and propagation inside a `DDFSubstrate` (`data/chats/Review-Pop-III-GW-Remnants.md`,
lines 389–855; `data/chats/SQGDDF-Explanation-of-Wave-Delays.md`, lines 1–115),
contrasted directly against the flat-space QED/gauge double-copy model in `Signals.QEDGravity`:

1. **DDF Acoustic-Horizon & Dispersed-Phase ($\varphi$) Strain and Luminosity Decomposition**:
   Using $c^2 = (\varrho_{\max}^\varphi j_{\min}^\varphi)^{-1}$ (`DDFSubstrate.c_sq`),
   the quadrupole strain amplitude $h_0$ and 2.5PN Peters–Mathews luminosity $P_{\mathrm{GW}}$
   decompose into powers of the dispersed-phase jamming density $\varrho_{\max}^\varphi$
   and minimum compressibility $j_{\min}^\varphi$:
   $$h_0^{\mathrm{DDF}} = \frac{r_{H,1}\,r_{H,2}}{R\,a} = \frac{4 G_\phi^2 M m_2 (\varrho_{\max}^\varphi j_{\min}^\varphi)^2}{R\,a}, \qquad
   (P_{\mathrm{GW}}^{\mathrm{DDF}})^2 = \left(\frac{32}{5}\frac{G_\phi^4 M^2 m_2^2(M+m_2)}{a^5}\right)^2 (\varrho_{\max}^\varphi j_{\min}^\varphi)^5\,\frac{P_{\mathrm{PM}}(e)^2}{\bigl(|w_A^{\mathbb{C}}|^2|w_B^{\mathbb{C}}|^2\bigr)^7}.$$
2. **Breakdown of Huygens' Principle via GPE Vortex Density-Gradient Scattering**:
   Around a quantized GPE vortex of healing length $\xi = \hbar / \sqrt{2 m_\phi g_0 \rho_0}$,
   the radial condensate density $\rho_{\mathrm{vortex}}(r) = \rho_0 \frac{r^2}{r^2 + \xi^2}$
   vanishes at the core ($r = 0$), reaches $\rho_0 / 2$ at $r = \xi$, and creates a
   strictly positive acoustic refractive-index gradient $V_{\mathrm{scat}}(r) = \frac{2\rho_0\xi^2 r}{(r^2+\xi^2)^2} > 0$
   for all $r > 0$, continuously generating secondary Huygens wavelets (gravitational tails).
3. **Strain-Thickened Dilatant Kelvin-Wave Tail Damping**:
   High-wavenumber modes experience enhanced damping $\Gamma_{\mathrm{DDF}}(k) = \alpha k^2(1 + \gamma_{\mathrm{dil}} k^2) > \alpha k^2 = \Gamma_{\mathrm{Newton}}(k)$
   via the $+\alpha\gamma_{\mathrm{dil}} k^4 > 0$ shear-thickening term, filtering out
   short-wavelength components and leaving low-$k$ modes as the late-time power-law tail.
4. **2D Symplectic Transverse-Traceless (TT) Wave Splat vs. DDF Jamming Contraction & 4D Schur Conditioning**:
   A pure TT wave ($\sigma_{1,2} = \sigma_0 e^{\pm h_+/2}$) preserves $\det\Sigma_{\mathrm{TT}} = \sigma_0^4$
   and $\mathcal{N}(\Sigma_{\mathrm{TT}}) = (2\pi\sigma_0^2)^{-1}$, whereas DDF longitudinal
   sheath jamming contracts $\det\Sigma_{\mathrm{DDF}} = \sigma_0^4\gamma_\varphi(v)^{-2} < \sigma_0^4$ ($v > 0$)
   and 4D Schur-complement conditioning $\Sigma_{xx} - \Sigma_{xt}(\nu(\sigma)\Sigma_{tt}^{-1})\Sigma_{tx}$
   with dilatant viscosity $\nu(\sigma) = \mu_0(1 + \sigma^2)$ strictly narrows the spatial slice variance.
-/

/-- Characteristic quadrupole gravitational-wave strain amplitude around `re : RiverExterior sub`
for a companion mass $m_2$ on `orb : PlanetaryOrbit` at detector distance $R$:
$h_0^{\mathrm{DDF}} = \frac{4 G_\phi^2 M m_2}{c^4 R a}$. -/
@[blueprint "def:signals-ddf-gw-quadrupole-strain-amplitude"
  (title := "DDF RiverExterior quadrupole GW strain amplitude h_0^DDF = 4 G_ϕ² M m₂ / (c⁴ R a)")
  (statement := /-- For \texttt{re : RiverExterior sub}, \texttt{orb : PlanetaryOrbit},
    companion mass $m_2$, and detector distance $R$, define
    $h_0^{\mathrm{DDF}} = \mathrm{orb}.\mathrm{quadrupoleStrainAmplitudePM}(re.G_\phi,re.\mathrm{sourceMass},m_2,sub.c,R)$. -/)]
noncomputable def RiverExterior.quadrupoleStrainAmplitude {sub : DDFSubstrate}
    (re : RiverExterior sub) (orb : PlanetaryOrbit) (m2 R : ℝ) : ℝ :=
  orb.quadrupoleStrainAmplitudePM re.G_phi re.sourceMass m2 sub.c R

/-- Peters–Mathews 2.5PN gravitational-wave luminosity around `re : RiverExterior sub`
for a companion mass $m_2$ on `orb : PlanetaryOrbit`. -/
@[blueprint "def:signals-ddf-gw-peters-mathews-luminosity"
  (title := "DDF RiverExterior 2.5PN Peters-Mathews GW luminosity P_GW^DDF")
  (statement := /-- For \texttt{re : RiverExterior sub}, \texttt{orb : PlanetaryOrbit}, and
    companion mass $m_2$, define
    $P_{\mathrm{GW}}^{\mathrm{DDF}} = \mathrm{orb}.\mathrm{petersMathewsLuminosityPM}(re.G_\phi,re.\mathrm{sourceMass},m_2,sub.c)$. -/)]
noncomputable def RiverExterior.petersMathewsLuminosity {sub : DDFSubstrate}
    (re : RiverExterior sub) (orb : PlanetaryOrbit) (m2 : ℝ) : ℝ :=
  orb.petersMathewsLuminosityPM re.G_phi re.sourceMass m2 sub.c

/-- Gross–Pitaevskii (GPE) superfluid vortex healing length
$\xi(\hbar, m_\phi, g_0, \rho_0) = \frac{\hbar}{\sqrt{2 m_\phi g_0 \rho_0}}$
(`Review-Pop-III-GW-Remnants.md`, lines 730–736). -/
@[blueprint "def:signals-ddf-gpe-vortex-healing-length"
  (title := "GPE superfluid vortex healing length ξ = ℏ / √(2 m_ϕ g_0 ρ_0)")
  (statement := /-- Define $\operatorname{gpeVortexHealingLength}(\hbar,m_\phi,g_0,\rho_0)
    = \hbar / \sqrt{2 m_\phi g_0 \rho_0}$. -/)]
noncomputable def gpeVortexHealingLength (hbar m_phi g0 rho0 : ℝ) : ℝ :=
  hbar / Real.sqrt (2 * m_phi * g0 * rho0)

/-- Radial condensate density profile
$\rho_{\mathrm{vortex}}(\rho_0, \xi, r) = \rho_0\,\frac{r^2}{r^2 + \xi^2}$
of a quantized GPE vortex core (`Review-Pop-III-GW-Remnants.md`, lines 738–743). -/
@[blueprint "def:signals-ddf-gpe-vortex-density-profile"
  (title := "GPE vortex radial condensate density profile ρ(r) = ρ_0 r² / (r² + ξ²)")
  (statement := /-- Define $\operatorname{gpeVortexDensityProfile}(\rho_0,\xi,r)
    = \rho_0\frac{r^2}{r^2+\xi^2}$. -/)]
noncomputable def gpeVortexDensityProfile (rho0 xi r : ℝ) : ℝ :=
  rho0 * (r ^ 2 / (r ^ 2 + xi ^ 2))

/-- Acoustic refractive-index gradient scattering potential
$V_{\mathrm{scat}}(\rho_0, \xi, r) = \frac{d\rho_{\mathrm{vortex}}}{dr} = \frac{2\rho_0\xi^2 r}{(r^2 + \xi^2)^2}$
responsible for continuous secondary Huygens wavelet backscattering (gravitational tails)
around a GPE vortex core (`Review-Pop-III-GW-Remnants.md`, lines 745–750). -/
@[blueprint "def:signals-ddf-gpe-vortex-scattering-potential"
  (title := "GPE vortex acoustic density-gradient scattering potential V_scat(r) = 2 ρ_0 ξ² r / (r² + ξ²)²")
  (statement := /-- Define $\operatorname{gpeVortexScatteringPotential}(\rho_0,\xi,r)
    = \frac{2\rho_0\xi^2 r}{(r^2+\xi^2)^2}$. -/)]
noncomputable def gpeVortexScatteringPotential (rho0 xi r : ℝ) : ℝ :=
  (2 * rho0 * xi ^ 2 * r) / ((r ^ 2 + xi ^ 2) ^ 2)

/-- Standard Newtonian viscous acoustic damping rate $\Gamma_{\mathrm{Newton}}(\alpha, k) = \alpha k^2$. -/
@[blueprint "def:signals-ddf-newtonian-acoustic-damping"
  (title := "Standard Newtonian acoustic damping rate Γ_Newton(α, k) = α k²")
  (statement := /-- Define $\operatorname{newtonianAcousticDampingRate}(\alpha,k) = \alpha k^2$. -/)]
def newtonianAcousticDampingRate (alpha k : ℝ) : ℝ :=
  alpha * k ^ 2

/-- Strain-thickened dilatant Kelvin-wave / acoustic tail damping rate
$\Gamma_{\mathrm{DDF}}(\alpha, \gamma_{\mathrm{dil}}, k) = \alpha k^2(1 + \gamma_{\mathrm{dil}} k^2)$
(`Review-Pop-III-GW-Remnants.md`, lines 825–845). -/
@[blueprint "def:signals-ddf-dilatant-kelvin-tail-damping"
  (title := "Strain-thickened dilatant Kelvin-wave tail damping rate Γ_DDF = α k²(1 + γ_dil k²)")
  (statement := /-- Define $\operatorname{dilatantKelvinTailDampingRate}(\alpha,\gamma_{\mathrm{dil}},k)
    = \alpha k^2(1 + \gamma_{\mathrm{dil}} k^2)$. -/)]
def dilatantKelvinTailDampingRate (alpha gamma_dil k : ℝ) : ℝ :=
  alpha * k ^ 2 * (1 + gamma_dil * k ^ 2)

/-- **2D Symplectic Transverse-Traceless (TT) Gravitational-Wave Tensor Gaussian Splat**:
Under a pure transverse-traceless $+$-polarized strain $h_+ \in \mathbb{R}$ (without DDF
compressive jamming), the two transverse principal widths deform symplectically as
$\sigma_1 = \sigma_0 e^{h_+ / 2}$ and $\sigma_2 = \sigma_0 e^{-h_+ / 2}$. -/
@[blueprint "def:signals-ddf-tt-gravitational-wave-splat"
  (title := "Symplectic transverse-traceless (TT) gravitational-wave 2D Tensor Gaussian Splat")
  (statement := /-- For base width $\sigma_0>0$, weight $w\ge 0$, and TT strain $h_+\in\mathbb R$,
    construct a 2D tensor Gaussian splat with $\sigma_1=\sigma_0 e^{h_+/2}$ and
    $\sigma_2=\sigma_0 e^{-h_+/2}$. -/)]
noncomputable def NormedTensorGaussianSplat2D.ttGravitationalWaveSplat
    (centerX centerY weight sigma0 hPlus : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (orientationAngle : ℝ) :
    NormedTensorGaussianSplat2D :=
  { centerX := centerX
    centerY := centerY
    weight := weight
    weight_nonneg := hw
    sigma1 := sigma0 * Real.exp (hPlus / 2)
    sigma1_pos := mul_pos h_sigma0 (Real.exp_pos _)
    sigma2 := sigma0 * Real.exp (- (hPlus / 2))
    sigma2_pos := mul_pos h_sigma0 (Real.exp_pos _)
    orientationAngle := orientationAngle }

/-- **3D Symplectic Transverse-Traceless (TT) Gravitational-Wave Tensor Gaussian Splat (`NormedTensorGaussianSplat3D`, Without DDF)**:
Models a 3D gravitational-wave packet with two symplectically deformed transverse
polarization axes ($\sigma_1 = \sigma_0 e^{h_+ / 2}$, $\sigma_2 = \sigma_0 e^{-h_+ / 2}$)
and an uncontracted longitudinal wavepacket axis ($\sigma_3 = \sigma_{z,0} > 0$, since
$h_{zz}^{\mathrm{TT}} = 0$). Its orthographic 2D projection onto the transverse
interferometer plane is `NormedTensorGaussianSplat2D.ttGravitationalWaveSplat`. -/
@[blueprint "def:signals-ddf-tt-gravitational-wave-splat3d"
  (title := "3D symplectic transverse-traceless (TT) gravitational-wave NormedTensorGaussianSplat3D")
  (statement := /-- For transverse base width $\sigma_0>0$, longitudinal width $\sigma_{z,0}>0$,
    weight $w\ge 0$, and TT strain $h_+\in\mathbb R$, construct a 3D tensor Gaussian splat
    with $\sigma_1=\sigma_0 e^{h_+/2}$, $\sigma_2=\sigma_0 e^{-h_+/2}$, and $\sigma_3=\sigma_{z,0}$. -/)]
noncomputable def NormedTensorGaussianSplat3D.ttGravitationalWaveSplat3D
    (centerX centerY centerZ weight sigma0 sigmaZ0 hPlus : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (h_sigmaZ0 : 0 < sigmaZ0)
    (orientationAngle pitchAngle : ℝ) :
    NormedTensorGaussianSplat3D :=
  { centerX := centerX
    centerY := centerY
    centerZ := centerZ
    weight := weight
    weight_nonneg := hw
    sigma1 := sigma0 * Real.exp (hPlus / 2)
    sigma1_pos := mul_pos h_sigma0 (Real.exp_pos _)
    sigma2 := sigma0 * Real.exp (- (hPlus / 2))
    sigma2_pos := mul_pos h_sigma0 (Real.exp_pos _)
    sigma3 := sigmaZ0
    sigma3_pos := h_sigmaZ0
    orientationAngle := orientationAngle
    pitchAngle := pitchAngle }

/-- **3D DDF Shear-Jammed Gravitational-Wave Tensor Gaussian Splat (`NormedTensorGaussianSplat3D`, With DDF)**:
Models a 3D gravitational-wave packet propagating through a DDF `MovingSheath` $s$,
combining the two transverse TT polarization axes ($\sigma_1 = \sigma_0 e^{h_+ / 2}$,
$\sigma_2 = \sigma_0 e^{-h_+ / 2}$) with longitudinal DDF jamming contraction along the
3rd propagation axis ($\sigma_3 = \sigma_{z,0}\,\mathcal{V}(s) = \sigma_{z,0}\,\gamma_\varphi(v)^{-1}$). -/
@[blueprint "def:signals-ddf-sheath-gravitational-wave-splat3d"
  (title := "3D DDF shear-jammed gravitational-wave NormedTensorGaussianSplat3D")
  (statement := /-- For a subluminal sheath $s$, transverse width $\sigma_0>0$, longitudinal width
    $\sigma_{z,0}>0$, weight $w\ge 0$, and TT strain $h_+\in\mathbb R$, construct a 3D tensor
    Gaussian splat with $\sigma_1=\sigma_0 e^{h_+/2}$, $\sigma_2=\sigma_0 e^{-h_+/2}$, and
    $\sigma_3=\sigma_{z,0}\,\mathcal{V}(s)=\sigma_{z,0}\,\gamma_\varphi(v)^{-1}$. -/)]
noncomputable def MovingSheath.ddfGravitationalWaveSplat3D {sub : DDFSubstrate}
    (s : MovingSheath sub) (centerX centerY centerZ weight sigma0 sigmaZ0 hPlus : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (h_sigmaZ0 : 0 < sigmaZ0)
    (orientationAngle pitchAngle : ℝ) :
    NormedTensorGaussianSplat3D :=
  { centerX := centerX
    centerY := centerY
    centerZ := centerZ
    weight := weight
    weight_nonneg := hw
    sigma1 := sigma0 * Real.exp (hPlus / 2)
    sigma1_pos := mul_pos h_sigma0 (Real.exp_pos _)
    sigma2 := sigma0 * Real.exp (- (hPlus / 2))
    sigma2_pos := mul_pos h_sigma0 (Real.exp_pos _)
    sigma3 := sigmaZ0 * s.coherenceVisibility
    sigma3_pos := mul_pos h_sigmaZ0 (Real.sqrt_pos.mpr s.one_sub_betaSq_pos)
    orientationAngle := orientationAngle
    pitchAngle := pitchAngle }

/-- **3D Complex $Gr_{\mathbb{C}}(3,6)$ Planetary Orbit Normed Tensor Gaussian Splat (`NormedTensorGaussianSplat3D`)**:
Lifts `PlanetaryOrbit.gr24TensorSplat` into 3D space with in-plane aphelion/perihelion
channel widths $\sigma_1 = \sigma_0\sqrt{1+e}$, $\sigma_2 = \sigma_0\sqrt{1-e}$,
vertical thickness $\sigma_3 = \sigma_{z,0} > 0$, perihelion longitude `varpiAngle`,
and orbital inclination `inclinationAngle`. -/
@[blueprint "def:signals-ddf-planetary-gr36-tensor-splat3d"
  (title := "3D Gr_C(3,6) planetary orbit NormedTensorGaussianSplat3D")
  (statement := /-- For \texttt{orb : PlanetaryOrbit}, $\sigma_0>0$, $\sigma_{z,0}>0$, and $w\ge 0$,
    construct a 3D tensor Gaussian splat with $\sigma_1=\sigma_0\sqrt{1+e}$,
    $\sigma_2=\sigma_0\sqrt{1-e}$, and $\sigma_3=\sigma_{z,0}$. -/)]
noncomputable def _root_.Signals.QEDGravity.PlanetaryOrbit.gr36TensorSplat3D
    (orb : PlanetaryOrbit) (centerX centerY centerZ weight sigma0 sigmaZ0 : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (h_sigmaZ0 : 0 < sigmaZ0)
    (varpiAngle inclinationAngle : ℝ) :
    NormedTensorGaussianSplat3D :=
  { centerX := centerX
    centerY := centerY
    centerZ := centerZ
    weight := weight
    weight_nonneg := hw
    sigma1 := sigma0 * Real.sqrt (1 + orb.eccentricity)
    sigma1_pos := mul_pos h_sigma0 (Real.sqrt_pos.mpr (by
      have := orb.eccentricity_nonneg; linarith))
    sigma2 := sigma0 * Real.sqrt (1 - orb.eccentricity)
    sigma2_pos := mul_pos h_sigma0 (Real.sqrt_pos.mpr (by
      have := orb.eccentricity_lt_one; linarith))
    sigma3 := sigmaZ0
    sigma3_pos := h_sigmaZ0
    orientationAngle := varpiAngle
    pitchAngle := inclinationAngle }

alias PlanetaryOrbit.gr36TensorSplat3D :=
  _root_.Signals.QEDGravity.PlanetaryOrbit.gr36TensorSplat3D

/-- Shear-thickening dilatant viscosity modifier
$\nu(\mu_0, \sigma) = \mu_0(1 + \sigma^2)$ under local gravitational-wave shear strain $\sigma$
(`Review-Pop-III-GW-Remnants.md`, lines 555–560). -/
@[blueprint "def:signals-ddf-dilatant-viscosity-modifier"
  (title := "Dilatant shear-thickening viscosity modifier ν(μ_0, σ) = μ_0(1 + σ²)")
  (statement := /-- Define $\operatorname{dilatantViscosityModifier}(\mu_0,\sigma) = \mu_0(1+\sigma^2)$. -/)]
def dilatantViscosityModifier (mu0 strain : ℝ) : ℝ :=
  mu0 * (1 + strain ^ 2)

/-- 1D / principal-axis Schur-complement conditioned spatial variance
$\Sigma_{xx|t}(\Sigma_{xx}, \Sigma_{xt}, \Sigma_{tt}^{-1}, \nu) = \Sigma_{xx} - \nu\,\Sigma_{tt}^{-1}\,\Sigma_{xt}^2$
for a 4D spacetime tensor Gaussian splat conditioned on a temporal twistor slice
with dilatant viscosity modifier $\nu$ (`Review-Pop-III-GW-Remnants.md`, lines 569–583). -/
@[blueprint "def:signals-ddf-schur-conditioned-spatial-variance1d"
  (title := "Schur-complement conditioned spatial variance Σ_xx - ν Σ_tt⁻¹ Σ_xt²")
  (statement := /-- Define $\operatorname{schurConditionedSpatialVariance1D}(\Sigma_{xx},\Sigma_{xt},\Sigma_{tt}^{-1},\nu)
    = \Sigma_{xx} - \nu\,\Sigma_{tt}^{-1}\,\Sigma_{xt}^2$. -/)]
def schurConditionedSpatialVariance1D (sigma_xx sigma_xt inv_sigma_tt nu : ℝ) : ℝ :=
  sigma_xx - nu * inv_sigma_tt * sigma_xt ^ 2

/-- 3D spatial covariance matrix of a 4D spacetime Gaussian wavepacket conditioned on
a temporal twistor slice via the dilatant Schur complement
$\Sigma_{xx|t}^{\mathrm{DDF}}(\nu) = \Sigma_{xx} - \Sigma_{xt}(\nu \cdot \Sigma_{tt}^{-1})\Sigma_{tx}$
(`Review-Pop-III-GW-Remnants.md`, lines 569–583). -/
@[blueprint "def:signals-ddf-schur-conditioned-twistor-slice3d"
  (title := "3D Schur-complement conditioned temporal twistor slice Σ_xx - Σ_xt (ν Σ_tt⁻¹) Σ_tx")
  (statement := /-- For $\Sigma_{xx}\in\mathbb R^{3\times 3}$, $\Sigma_{xt}\in\mathbb R^{3\times 1}$,
    $\Sigma_{tx}\in\mathbb R^{1\times 3}$, $\Sigma_{tt}^{-1}\in\mathbb R^{1\times 1}$, and $\nu\in\mathbb R$,
    define $\Sigma_{xx|t}^{\mathrm{DDF}}(\nu) = \Sigma_{xx} - \Sigma_{xt}(\nu\cdot\Sigma_{tt}^{-1})\Sigma_{tx}$. -/)]
def schurConditionedTwistorSlice3D
    (Sigma_xx : Matrix (Fin 3) (Fin 3) ℝ)
    (Sigma_xt : Matrix (Fin 3) (Fin 1) ℝ)
    (Sigma_tx : Matrix (Fin 1) (Fin 3) ℝ)
    (inv_Sigma_tt : Matrix (Fin 1) (Fin 1) ℝ)
    (nu : ℝ) : Matrix (Fin 3) (Fin 3) ℝ :=
  Sigma_xx - (Sigma_xt * (nu • inv_Sigma_tt) * Sigma_tx)

/-- **Master Theorem for Gravitational Waves With DDF (Substrate Strain/Luminosity Decomposition, GPE Vortex Secondary Scattering, Kelvin-Wave Tail Damping, TT vs. Jammed Tensor Splats, & 4D Schur Conditioning)**:
For any `sub : DDFSubstrate`, `re : RiverExterior sub`, `s : MovingSheath sub`, `orb : PlanetaryOrbit`,
and positive parameters $m_2, R, \hbar, m_\phi, g_0, \rho_0, \xi, r, \alpha, \gamma_{\mathrm{dil}}, k, \sigma_0, \mu_0, \Sigma_{tt}^{-1} > 0$:
1. **DDF Acoustic-Horizon & Dispersed-Phase $(\varrho_{\max}^\varphi j_{\min}^\varphi)$ Strain/Luminosity Laws**:
   - $h_0^{\mathrm{DDF}} = \frac{r_{H,1}\,r_{H,2}}{R\,a} = \frac{4 G_\phi^2 M m_2 (\varrho_{\max}^\varphi j_{\min}^\varphi)^2}{R\,a}$,
   - $(P_{\mathrm{GW}}^{\mathrm{DDF}})^2 = \left(\frac{32}{5}\frac{G_\phi^4 M^2 m_2^2(M+m_2)}{a^5}\right)^2 (\varrho_{\max}^\varphi j_{\min}^\varphi)^5\,\frac{P_{\mathrm{PM}}(e)^2}{\bigl(|w_A^{\mathbb{C}}(M_{\mathbb{C}}^{\mathrm{GW}})|^2\,|w_B^{\mathbb{C}}(M_{\mathbb{C}}^{\mathrm{GW}})|^2\bigr)^7}$,
2. **GPE Vortex Core Depletion & Continuous Secondary-Wavelet Scattering (`Review-Pop-III-GW-Remnants.md`, lines 710–775)**:
   - $0 < \operatorname{gpeVortexHealingLength}(\hbar, m_\phi, g_0, \rho_0)$,
   - $\operatorname{gpeVortexDensityProfile}(\rho_0, \xi, 0) = 0$ and $\operatorname{gpeVortexDensityProfile}(\rho_0, \xi, \xi) = \rho_0 / 2$,
   - $0 < \operatorname{gpeVortexDensityProfile}(\rho_0, \xi, r) < \rho_0$,
   - $\operatorname{gpeVortexScatteringPotential}(\rho_0, \xi, 0) = 0$ and $0 < \operatorname{gpeVortexScatteringPotential}(\rho_0, \xi, r)$,
3. **Strain-Thickened Dilatant Kelvin-Wave Tail Damping (`Review-Pop-III-GW-Remnants.md`, lines 780–855)**:
   - $\operatorname{dilatantKelvinTailDampingRate}(\alpha, \gamma_{\mathrm{dil}}, k) - \operatorname{newtonianAcousticDampingRate}(\alpha, k) = \alpha \gamma_{\mathrm{dil}} k^4 > 0$,
   - $\operatorname{newtonianAcousticDampingRate}(\alpha, k) < \operatorname{dilatantKelvinTailDampingRate}(\alpha, \gamma_{\mathrm{dil}}, k)$,
4. **2D Symplectic Transverse-Traceless (TT) Wave Splat vs. DDF Jamming Contraction**:
   - $\det\Sigma_{\mathrm{TT}}(h_+) = \sigma_0^4$ and $\mathcal{N}(\Sigma_{\mathrm{TT}}(h_+)) = \frac{1}{2\pi\sigma_0^2}$ for all $h_+ \in \mathbb{R}$,
   - When $0 < s.\mathrm{velocity}$, $\det\Sigma_{\mathrm{DDF}}(s) < \det\Sigma_{\mathrm{TT}}(h_+)$, and
5. **4D Spacetime Tensor Splat Schur-Complement Temporal Conditioning (`Review-Pop-III-GW-Remnants.md`, lines 535–605)**:
   - At zero strain ($\sigma = 0$), $\operatorname{schurConditionedTwistorSlice3D}(\Sigma_{xx}, \Sigma_{xt}, \Sigma_{tx}, \Sigma_{tt}^{-1}, \nu(1, 0)) = \Sigma_{xx} - \Sigma_{xt}\Sigma_{tt}^{-1}\Sigma_{tx}$,
   - For nonzero strain $\sigma \neq 0$ and cross-covariance $\Sigma_{xt,1} \neq 0$,
     $$\operatorname{schurConditionedSpatialVariance1D}(\Sigma_{xx,1}, \Sigma_{xt,1}, \Sigma_{tt}^{-1}, \nu(\mu_0, \sigma))
     < \operatorname{schurConditionedSpatialVariance1D}(\Sigma_{xx,1}, \Sigma_{xt,1}, \Sigma_{tt}^{-1}, \mu_0)
     < \Sigma_{xx,1}.$$ -/
@[blueprint "thm:signals-ddf-gw-with-ddf-master"
  (title := "Master theorem for gravitational waves with DDF: substrate strain/luminosity decomposition, GPE vortex scattering, Kelvin-wave tail damping, TT vs. DDF splats, and 4D Schur conditioning")
  (statement := /-- For \texttt{re : RiverExterior sub}, \texttt{s : MovingSheath sub}, \texttt{orb : PlanetaryOrbit},
    and $m_2,R,\hbar,m_\phi,g_0,\rho_0,\xi,r,\alpha,\gamma_{\mathrm{dil}},k,\sigma_0,\mu_0,\Sigma_{tt}^{-1}>0$:
    (1) $h_0^{\mathrm{DDF}} = \frac{r_{H,1} r_{H,2}}{R a} = \frac{4 G_\phi^2 M m_2(\varrho_{\max}^\varphi j_{\min}^\varphi)^2}{R a}$ and
    $(P_{\mathrm{GW}}^{\mathrm{DDF}})^2 = \bigl(\frac{32}{5}\frac{G_\phi^4 M^2 m_2^2(M+m_2)}{a^5}\bigr)^2 (\varrho_{\max}^\varphi j_{\min}^\varphi)^5 \frac{P_{\mathrm{PM}}(e)^2}{(|w_A^{\mathbb C}|^2|w_B^{\mathbb C}|^2)^7}$;
    (2) $0 < \xi$, $\rho_{\mathrm{vortex}}(0)=0$, $\rho_{\mathrm{vortex}}(\xi)=\rho_0/2$, $0<\rho_{\mathrm{vortex}}(r)<\rho_0$, $V_{\mathrm{scat}}(0)=0$, and $0<V_{\mathrm{scat}}(r)$;
    (3) $\Gamma_{\mathrm{DDF}}-\Gamma_{\mathrm{Newton}}=\alpha\gamma_{\mathrm{dil}}k^4 > 0$;
    (4) $\det\Sigma_{\mathrm{TT}}(h_+)=\sigma_0^4$, $\mathcal{N}(\Sigma_{\mathrm{TT}}(h_+))=\frac{1}{2\pi\sigma_0^2}$, and ($s.\mathrm{velocity}>0 \implies \det\Sigma_{\mathrm{DDF}}(s)<\det\Sigma_{\mathrm{TT}}(h_+)$);
    (5) for $\sigma\ne 0$ and $\Sigma_{xt,1}\ne 0$, $\Sigma_{xx|t}^{\mathrm{DDF}}(\nu(\mu_0,\sigma)) < \Sigma_{xx|t}^{\mathrm{DDF}}(\mu_0) < \Sigma_{xx,1}$. -/)
  (proof := /-- Combine \texttt{qed\_gravitational\_wave\_without\_ddf\_identities} with \texttt{sub.c\_sq},
    evaluate the rational GPE vortex profile at $0,\xi,r>0$, expand $\exp(h_+/2)\exp(-h_+/2)=1$,
    and use $\sigma^2>0,\Sigma_{xt,1}^2>0$ for the Schur complement inequalities. -/)]
theorem RiverExterior.gravitational_wave_with_ddf_identities
    {sub : DDFSubstrate} (re : RiverExterior sub) (s : MovingSheath sub) (orb : PlanetaryOrbit)
    (orbitalPhase deltaVarpi inclination m2 R hbar m_phi g0 rho0 xi r
      alpha gamma_dil k weight sigma0 hPlus theta mu0 strain
      sigma_xx1 sigma_xt1 inv_sigma_tt : ℝ)
    (hm2 : 0 < m2) (hR : 0 < R) (hhbar : 0 < hbar) (hm_phi : 0 < m_phi)
    (hg0 : 0 < g0) (hrho0 : 0 < rho0) (hxi : 0 < xi) (hr : 0 < r)
    (halpha : 0 < alpha) (hgamma_dil : 0 < gamma_dil) (hk : 0 < k)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0)
    (hmu0 : 0 < mu0) (h_strain : strain ≠ 0)
    (h_xt : sigma_xt1 ≠ 0) (h_inv_tt : 0 < inv_sigma_tt)
    (Sigma_xx : Matrix (Fin 3) (Fin 3) ℝ)
    (Sigma_xt : Matrix (Fin 3) (Fin 1) ℝ)
    (Sigma_tx : Matrix (Fin 1) (Fin 3) ℝ)
    (inv_Sigma_tt_mat : Matrix (Fin 1) (Fin 1) ℝ) :
    let M_GW := orb.gr24QuadrupoleWaveMatrix orbitalPhase deltaVarpi
    let r_H2 := 2 * re.G_phi * m2 / sub.c ^ 2
    let splat_tt := NormedTensorGaussianSplat2D.ttGravitationalWaveSplat
      0 0 weight sigma0 hPlus hw h_sigma0 theta
    let splat_ddf := s.ddfTensorSplat 0 0 weight sigma0 hw h_sigma0 theta
    let nu := dilatantViscosityModifier mu0 strain
    re.quadrupoleStrainAmplitude orb m2 R =
      (re.horizonRadius * r_H2) / (R * orb.semiMajorAxis) ∧
      re.quadrupoleStrainAmplitude orb m2 R =
        4 * re.G_phi ^ 2 * re.sourceMass * m2 *
          (sub.rho_max_varphi * sub.j_min_varphi) ^ 2 / (R * orb.semiMajorAxis) ∧
      (re.petersMathewsLuminosity orb m2) ^ 2 =
        ((32 / 5 : ℝ) * re.G_phi ^ 4 * re.sourceMass ^ 2 * m2 ^ 2 *
          (re.sourceMass + m2) / orb.semiMajorAxis ^ 5) ^ 2 *
          (sub.rho_max_varphi * sub.j_min_varphi) ^ 5 *
          (orb.petersMathewsPolynomial ^ 2 /
            (Complex.normSq (complexPluckerSinkAmplitudeA M_GW) *
              Complex.normSq (complexPluckerSinkAmplitudeB M_GW)) ^ 7) ∧
      0 < gpeVortexHealingLength hbar m_phi g0 rho0 ∧
      gpeVortexDensityProfile rho0 xi 0 = 0 ∧
      gpeVortexDensityProfile rho0 xi xi = rho0 / 2 ∧
      0 < gpeVortexDensityProfile rho0 xi r ∧
      gpeVortexDensityProfile rho0 xi r < rho0 ∧
      gpeVortexScatteringPotential rho0 xi 0 = 0 ∧
      0 < gpeVortexScatteringPotential rho0 xi r ∧
      dilatantKelvinTailDampingRate alpha gamma_dil k -
        newtonianAcousticDampingRate alpha k = alpha * gamma_dil * k ^ 4 ∧
      newtonianAcousticDampingRate alpha k <
        dilatantKelvinTailDampingRate alpha gamma_dil k ∧
      splat_tt.covDet = sigma0 ^ 4 ∧
      splat_tt.normFactor = 1 / (2 * Real.pi * sigma0 ^ 2) ∧
      (0 < s.velocity → splat_ddf.covDet < splat_tt.covDet) ∧
      schurConditionedTwistorSlice3D Sigma_xx Sigma_xt Sigma_tx inv_Sigma_tt_mat
        (dilatantViscosityModifier 1 0) =
        Sigma_xx - (Sigma_xt * inv_Sigma_tt_mat * Sigma_tx) ∧
      schurConditionedSpatialVariance1D sigma_xx1 sigma_xt1 inv_sigma_tt nu <
        schurConditionedSpatialVariance1D sigma_xx1 sigma_xt1 inv_sigma_tt mu0 ∧
      schurConditionedSpatialVariance1D sigma_xx1 sigma_xt1 inv_sigma_tt mu0 <
        sigma_xx1 := by
  intro M_GW r_H2 splat_tt splat_ddf nu
  have hG := re.G_phi_pos
  have hM := re.sourceMass_pos
  have hc := sub.c_pos
  have ha_pos := orb.semiMajorAxis_pos
  have ha_ne : orb.semiMajorAxis ≠ 0 := ne_of_gt ha_pos
  have hR_ne : R ≠ 0 := ne_of_gt hR
  have hc_ne : sub.c ≠ 0 := ne_of_gt hc
  have hc2_ne : sub.c ^ 2 ≠ 0 := pow_ne_zero 2 hc_ne
  have h_qed := orb.qed_gravitational_wave_without_ddf_identities
    orbitalPhase deltaVarpi inclination re.G_phi re.sourceMass m2 sub.c R
    hG hM hm2 hc hR 1 1 1 1
  have h_strain_hor :
      re.quadrupoleStrainAmplitude orb m2 R =
        (re.horizonRadius * r_H2) / (R * orb.semiMajorAxis) := by
    unfold RiverExterior.quadrupoleStrainAmplitude RiverExterior.horizonRadius
    exact h_qed.2.2.2.2.2.2.2.2.2.1
  have h_strain_sub :
      re.quadrupoleStrainAmplitude orb m2 R =
        4 * re.G_phi ^ 2 * re.sourceMass * m2 *
          (sub.rho_max_varphi * sub.j_min_varphi) ^ 2 / (R * orb.semiMajorAxis) := by
    unfold RiverExterior.quadrupoleStrainAmplitude
      Signals.QEDGravity.PlanetaryOrbit.quadrupoleStrainAmplitudePM
    have h_div4 :
        4 * re.G_phi ^ 2 * re.sourceMass * m2 / (sub.c ^ 4 * R * orb.semiMajorAxis) =
          (4 * re.G_phi ^ 2 * re.sourceMass * m2 / (R * orb.semiMajorAxis)) / (sub.c ^ 2) ^ 2 := by
      ring
    rw [h_div4, sub.c_sq, inv_pow, div_inv_eq_mul]
    ring
  have h_lum_sq :
      (re.petersMathewsLuminosity orb m2) ^ 2 =
        ((32 / 5 : ℝ) * re.G_phi ^ 4 * re.sourceMass ^ 2 * m2 ^ 2 *
          (re.sourceMass + m2) / orb.semiMajorAxis ^ 5) ^ 2 *
          (sub.rho_max_varphi * sub.j_min_varphi) ^ 5 *
          (orb.petersMathewsPolynomial ^ 2 /
            (Complex.normSq (complexPluckerSinkAmplitudeA M_GW) *
              Complex.normSq (complexPluckerSinkAmplitudeB M_GW)) ^ 7) := by
    unfold RiverExterior.petersMathewsLuminosity
      Signals.QEDGravity.PlanetaryOrbit.petersMathewsLuminosityPM
    dsimp [M_GW]
    rw [mul_pow, h_qed.2.2.2.2.2.2.2.2.2.2.2.2.1]
    have h_div_sq :
        ((32 / 5 : ℝ) * re.G_phi ^ 4 * re.sourceMass ^ 2 * m2 ^ 2 * (re.sourceMass + m2) /
          (sub.c ^ 5 * orb.semiMajorAxis ^ 5)) ^ 2 =
        ((32 / 5 : ℝ) * re.G_phi ^ 4 * re.sourceMass ^ 2 * m2 ^ 2 *
          (re.sourceMass + m2) / orb.semiMajorAxis ^ 5) ^ 2 / (sub.c ^ 2) ^ 5 := by
      ring
    rw [h_div_sq, sub.c_sq, inv_pow, div_inv_eq_mul]
  have h_xi_pos : 0 < gpeVortexHealingLength hbar m_phi g0 rho0 := by
    unfold gpeVortexHealingLength
    positivity
  have h_rho_0 : gpeVortexDensityProfile rho0 xi 0 = 0 := by
    unfold gpeVortexDensityProfile
    simp
  have h_rho_xi : gpeVortexDensityProfile rho0 xi xi = rho0 / 2 := by
    unfold gpeVortexDensityProfile
    have hxi2_ne : xi ^ 2 ≠ 0 := pow_ne_zero 2 (ne_of_gt hxi)
    field_simp [hxi2_ne]
    ring
  have h_rho_pos : 0 < gpeVortexDensityProfile rho0 xi r := by
    unfold gpeVortexDensityProfile
    positivity
  have h_rho_lt : gpeVortexDensityProfile rho0 xi r < rho0 := by
    unfold gpeVortexDensityProfile
    have h_denom_pos : 0 < r ^ 2 + xi ^ 2 := by positivity
    have h_xi2_pos : 0 < xi ^ 2 := by positivity
    have h_frac_lt : r ^ 2 / (r ^ 2 + xi ^ 2) < 1 :=
      (div_lt_one h_denom_pos).mpr (by linarith)
    nlinarith
  have h_scat_0 : gpeVortexScatteringPotential rho0 xi 0 = 0 := by
    unfold gpeVortexScatteringPotential
    simp
  have h_scat_pos : 0 < gpeVortexScatteringPotential rho0 xi r := by
    unfold gpeVortexScatteringPotential
    positivity
  have h_damp_diff :
      dilatantKelvinTailDampingRate alpha gamma_dil k -
        newtonianAcousticDampingRate alpha k = alpha * gamma_dil * k ^ 4 := by
    unfold dilatantKelvinTailDampingRate newtonianAcousticDampingRate
    ring
  have h_damp_lt :
      newtonianAcousticDampingRate alpha k <
        dilatantKelvinTailDampingRate alpha gamma_dil k := by
    have h_extra : 0 < alpha * gamma_dil * k ^ 4 := by positivity
    linarith [h_damp_diff]
  have h_exp_prod : Real.exp (hPlus / 2) * Real.exp (- (hPlus / 2)) = 1 := by
    rw [← Real.exp_add]
    simp
  have h_tt_det : splat_tt.covDet = sigma0 ^ 4 := by
    dsimp [splat_tt, NormedTensorGaussianSplat2D.ttGravitationalWaveSplat,
      NormedTensorGaussianSplat2D.covDet]
    calc
      (sigma0 * Real.exp (hPlus / 2)) ^ 2 * (sigma0 * Real.exp (- (hPlus / 2))) ^ 2 =
          sigma0 ^ 4 * (Real.exp (hPlus / 2) * Real.exp (- (hPlus / 2))) ^ 2 := by ring
      _ = sigma0 ^ 4 := by rw [h_exp_prod, one_pow, mul_one]
  have h_tt_norm : splat_tt.normFactor = 1 / (2 * Real.pi * sigma0 ^ 2) := by
    dsimp [splat_tt, NormedTensorGaussianSplat2D.ttGravitationalWaveSplat,
      NormedTensorGaussianSplat2D.normFactor]
    have h_prod_s :
        2 * Real.pi * (sigma0 * Real.exp (hPlus / 2)) * (sigma0 * Real.exp (- (hPlus / 2))) =
          2 * Real.pi * sigma0 ^ 2 * (Real.exp (hPlus / 2) * Real.exp (- (hPlus / 2))) := by ring
    rw [h_prod_s, h_exp_prod, mul_one]
  have h_ddf_lt_tt : 0 < s.velocity → splat_ddf.covDet < splat_tt.covDet := by
    intro hv_pos
    have h_sddf : splat_ddf.covDet = sigma0 ^ 4 * (1 - s.betaSq) :=
      (s.ddfTensorSplat_identities 0 0 weight sigma0 hw h_sigma0 theta).1
    rw [h_sddf, h_tt_det]
    have h_beta_pos : 0 < s.betaSq := by
      unfold MovingSheath.betaSq
      exact div_pos (pow_pos hv_pos 2) (pow_pos hc 2)
    have h_s04_pos : 0 < sigma0 ^ 4 := by positivity
    exact mul_lt_of_lt_one_right h_s04_pos (by linarith)
  have h_schur_3d :
      schurConditionedTwistorSlice3D Sigma_xx Sigma_xt Sigma_tx inv_Sigma_tt_mat
        (dilatantViscosityModifier 1 0) =
        Sigma_xx - (Sigma_xt * inv_Sigma_tt_mat * Sigma_tx) := by
    unfold schurConditionedTwistorSlice3D dilatantViscosityModifier
    simp
  have h_strain_sq : 0 < strain ^ 2 := sq_pos_of_ne_zero h_strain
  have h_xt_sq : 0 < sigma_xt1 ^ 2 := sq_pos_of_ne_zero h_xt
  have h_schur_lt1 :
      schurConditionedSpatialVariance1D sigma_xx1 sigma_xt1 inv_sigma_tt nu <
        schurConditionedSpatialVariance1D sigma_xx1 sigma_xt1 inv_sigma_tt mu0 := by
    dsimp [nu, dilatantViscosityModifier, schurConditionedSpatialVariance1D]
    have h_pen : 0 < mu0 * strain ^ 2 * inv_sigma_tt * sigma_xt1 ^ 2 := by positivity
    linarith
  have h_schur_lt2 :
      schurConditionedSpatialVariance1D sigma_xx1 sigma_xt1 inv_sigma_tt mu0 <
        sigma_xx1 := by
    unfold schurConditionedSpatialVariance1D
    have h_pen : 0 < mu0 * inv_sigma_tt * sigma_xt1 ^ 2 := by positivity
    linarith
  exact ⟨h_strain_hor, h_strain_sub, h_lum_sq, h_xi_pos, h_rho_0, h_rho_xi,
    h_rho_pos, h_rho_lt, h_scat_0, h_scat_pos, h_damp_diff, h_damp_lt,
    h_tt_det, h_tt_norm, h_ddf_lt_tt, h_schur_3d, h_schur_lt1, h_schur_lt2⟩

/-- **3D `NormedTensorGaussianSplat3D` Gravitational-Wave & Orbital Volume, Bohm Potential, and 3D-to-2D Projection Theorem**:
Establishes why 3D tensor Gaussian splatting (`NormedTensorGaussianSplat3D`) is the natural
volumetric representation for propagating gravitational waves and inclined orbits, and how
2D `NormedTensorGaussianSplat2D` arises as its exact orthographic projection:
1. **Exact 3D-to-2D Orthographic Projections (`projectOrthographic2D`)**:
   - Projecting `ttGravitationalWaveSplat3D` onto the transverse $(x, y)$ detector plane
     recovers `NormedTensorGaussianSplat2D.ttGravitationalWaveSplat` identically,
   - Projecting `ddfGravitationalWaveSplat3D` onto the transverse $(x, y)$ plane also
     recovers `ttGravitationalWaveSplat` (since DDF longitudinal jamming contracts the
     3rd propagation axis $\sigma_3 = \sigma_{z,0}\gamma_\varphi(v)^{-1}$ while preserving
     the 2D transverse TT polarization ellipse),
   - Projecting `orb.gr36TensorSplat3D` onto $(x, y)$ recovers `orb.gr24TensorSplat`,
2. **3D Volumetric Covariance Determinants ($\det\Sigma_{\mathrm{3D}} = \sigma_1^2\sigma_2^2\sigma_3^2$)**:
   - Without DDF (pure TT): $\det\Sigma_{\mathrm{3D}}^{\mathrm{TT}}(h_+) = \sigma_0^4 \sigma_{z,0}^2$ for all $h_+ \in \mathbb{R}$,
   - With DDF (longitudinal sheath jamming):
     $$\det\Sigma_{\mathrm{3D}}^{\mathrm{DDF}}(s, h_+) = \sigma_0^4 \sigma_{z,0}^2 (1 - \beta^2) = \sigma_0^4 \sigma_{z,0}^2 \gamma_\varphi(v)^{-2},$$
     and $0 < s.\mathrm{velocity} \implies \det\Sigma_{\mathrm{3D}}^{\mathrm{DDF}}(s, h_+) < \det\Sigma_{\mathrm{3D}}^{\mathrm{TT}}(h_+)$,
   - 3D Planetary Orbit: $\det\Sigma_{\mathrm{3D}}^{\mathrm{orb}} = \sigma_0^4 \sigma_{z,0}^2 (1 - e^2) = \sigma_0^4 \sigma_{z,0}^2 (p / a)$,
3. **3D Core Bohm Quantum Potential Longitudinal Jamming Increment**:
   $$Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}^{\mathrm{DDF}}) - Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}^{\mathrm{TT}})
   = \frac{\hbar^2}{4 m \sigma_{z,0}^2}\bigl(\gamma_\varphi(v)^2 - 1\bigr)$$
   (the transverse $\sigma_1^{-2} + \sigma_2^{-2} = \sigma_0^{-2}(e^{-h_+} + e^{h_+})$ terms cancel identically). -/
@[blueprint "thm:signals-ddf-gw-splat3d-and-projection"
  (title := "3D NormedTensorGaussianSplat3D gravitational-wave and orbital volume, Bohm potential, and 3D-to-2D projection theorem")
  (statement := /-- For \texttt{s : MovingSheath sub}, \texttt{orb : PlanetaryOrbit},
    $w\ge 0$, and $\sigma_0,\sigma_{z,0},m,\hbar>0$:
    (1) $\mathrm{splat}_{\mathrm{TT,3D}}.\mathrm{projectOrthographic2D} = \mathrm{splat}_{\mathrm{TT,2D}}$,
    $\mathrm{splat}_{\mathrm{DDF,3D}}.\mathrm{projectOrthographic2D} = \mathrm{splat}_{\mathrm{TT,2D}}$, and
    $\mathrm{splat}_{\mathrm{orb,3D}}.\mathrm{projectOrthographic2D} = \mathrm{splat}_{\mathrm{orb,2D}}$;
    (2) $\det\Sigma_{\mathrm{3D}}^{\mathrm{TT}} = \sigma_0^4\sigma_{z,0}^2$,
    $\det\Sigma_{\mathrm{3D}}^{\mathrm{DDF}} = \sigma_0^4\sigma_{z,0}^2(1-\beta^2) = \sigma_0^4\sigma_{z,0}^2\gamma_\varphi(v)^{-2}$,
    $(0 < s.\mathrm{velocity} \implies \det\Sigma_{\mathrm{3D}}^{\mathrm{DDF}} < \det\Sigma_{\mathrm{3D}}^{\mathrm{TT}})$, and
    $\det\Sigma_{\mathrm{3D}}^{\mathrm{orb}} = \sigma_0^4\sigma_{z,0}^2(p/a)$;
    (3) $Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}^{\mathrm{DDF}}) - Q_{\mathrm{core,3D}}(\Sigma_{\mathrm{3D}}^{\mathrm{TT}})
    = \frac{\hbar^2}{4m\sigma_{z,0}^2}(\gamma_\varphi(v)^2 - 1)$. -/)
  (proof := /-- Unfold the 3D splat constructors and \texttt{projectOrthographic2D}, cancel
    $\exp(h_+/2)\exp(-h_+/2)=1$, apply \texttt{visibility\_jamming\_duality}, and simplify
    the 3D core Bohm potential difference. -/)]
theorem NormedTensorGaussianSplat3D.gravitational_wave_splat3d_and_projection_identities
    {sub : DDFSubstrate} (s : MovingSheath sub) (orb : PlanetaryOrbit)
    (centerX centerY centerZ weight sigma0 sigmaZ0 hPlus theta psi m_boson hbar : ℝ)
    (hw : 0 ≤ weight) (h_sigma0 : 0 < sigma0) (h_sigmaZ0 : 0 < sigmaZ0)
    (hm : 0 < m_boson) (_hhbar : 0 < hbar) :
    let splat_tt3d := NormedTensorGaussianSplat3D.ttGravitationalWaveSplat3D
      centerX centerY centerZ weight sigma0 sigmaZ0 hPlus hw h_sigma0 h_sigmaZ0 theta psi
    let splat_ddf3d := s.ddfGravitationalWaveSplat3D
      centerX centerY centerZ weight sigma0 sigmaZ0 hPlus hw h_sigma0 h_sigmaZ0 theta psi
    let splat_orb3d := orb.gr36TensorSplat3D
      centerX centerY centerZ weight sigma0 sigmaZ0 hw h_sigma0 h_sigmaZ0 theta psi
    let splat_tt2d := NormedTensorGaussianSplat2D.ttGravitationalWaveSplat
      centerX centerY weight sigma0 hPlus hw h_sigma0 theta
    let splat_orb2d := orb.gr24TensorSplat
      centerX centerY weight sigma0 hw h_sigma0 theta
    splat_tt3d.projectOrthographic2D = splat_tt2d ∧
      splat_ddf3d.projectOrthographic2D = splat_tt2d ∧
      splat_orb3d.projectOrthographic2D = splat_orb2d ∧
      splat_tt3d.covDet = sigma0 ^ 4 * sigmaZ0 ^ 2 ∧
      splat_ddf3d.covDet = sigma0 ^ 4 * sigmaZ0 ^ 2 * (1 - s.betaSq) ∧
      splat_ddf3d.covDet = sigma0 ^ 4 * sigmaZ0 ^ 2 * (s.jammingFactor ^ 2)⁻¹ ∧
      (0 < s.velocity → splat_ddf3d.covDet < splat_tt3d.covDet) ∧
      splat_orb3d.covDet =
        sigma0 ^ 4 * sigmaZ0 ^ 2 * (orb.semiLatusRectum / orb.semiMajorAxis) ∧
      splat_ddf3d.coreBohmPotential m_boson hbar -
        splat_tt3d.coreBohmPotential m_boson hbar =
        (hbar ^ 2 / (4 * m_boson * sigmaZ0 ^ 2)) * (s.jammingFactor ^ 2 - 1) := by
  intro splat_tt3d splat_ddf3d splat_orb3d splat_tt2d splat_orb2d
  have h_exp_prod : Real.exp (hPlus / 2) * Real.exp (- (hPlus / 2)) = 1 := by
    rw [← Real.exp_add]
    simp
  have h_pos := s.one_sub_betaSq_pos
  have h_vis_sq : s.coherenceVisibility ^ 2 = 1 - s.betaSq := by
    unfold MovingSheath.coherenceVisibility
    exact Real.sq_sqrt (le_of_lt h_pos)
  have h_vis_inv : s.coherenceVisibility = (s.jammingFactor)⁻¹ :=
    (s.visibility_jamming_duality).1
  have h_tt3d_det : splat_tt3d.covDet = sigma0 ^ 4 * sigmaZ0 ^ 2 := by
    dsimp [splat_tt3d, NormedTensorGaussianSplat3D.ttGravitationalWaveSplat3D,
      NormedTensorGaussianSplat3D.covDet]
    calc
      (sigma0 * Real.exp (hPlus / 2)) ^ 2 * (sigma0 * Real.exp (- (hPlus / 2))) ^ 2 * sigmaZ0 ^ 2 =
          sigma0 ^ 4 * (Real.exp (hPlus / 2) * Real.exp (- (hPlus / 2))) ^ 2 * sigmaZ0 ^ 2 := by ring
      _ = sigma0 ^ 4 * sigmaZ0 ^ 2 := by rw [h_exp_prod, one_pow, mul_one]
  have h_ddf3d_det1 : splat_ddf3d.covDet = sigma0 ^ 4 * sigmaZ0 ^ 2 * (1 - s.betaSq) := by
    dsimp [splat_ddf3d, MovingSheath.ddfGravitationalWaveSplat3D,
      NormedTensorGaussianSplat3D.covDet]
    calc
      (sigma0 * Real.exp (hPlus / 2)) ^ 2 * (sigma0 * Real.exp (- (hPlus / 2))) ^ 2 *
          (sigmaZ0 * s.coherenceVisibility) ^ 2 =
          sigma0 ^ 4 * (Real.exp (hPlus / 2) * Real.exp (- (hPlus / 2))) ^ 2 *
            sigmaZ0 ^ 2 * s.coherenceVisibility ^ 2 := by ring
      _ = sigma0 ^ 4 * sigmaZ0 ^ 2 * (1 - s.betaSq) := by
          rw [h_exp_prod, one_pow, mul_one, h_vis_sq]
  have h_ddf3d_det2 :
      splat_ddf3d.covDet = sigma0 ^ 4 * sigmaZ0 ^ 2 * (s.jammingFactor ^ 2)⁻¹ := by
    dsimp [splat_ddf3d, MovingSheath.ddfGravitationalWaveSplat3D,
      NormedTensorGaussianSplat3D.covDet]
    calc
      (sigma0 * Real.exp (hPlus / 2)) ^ 2 * (sigma0 * Real.exp (- (hPlus / 2))) ^ 2 *
          (sigmaZ0 * s.coherenceVisibility) ^ 2 =
          sigma0 ^ 4 * (Real.exp (hPlus / 2) * Real.exp (- (hPlus / 2))) ^ 2 *
            sigmaZ0 ^ 2 * s.coherenceVisibility ^ 2 := by ring
      _ = sigma0 ^ 4 * sigmaZ0 ^ 2 * (s.jammingFactor ^ 2)⁻¹ := by
          rw [h_exp_prod, one_pow, mul_one, h_vis_inv]
          ring
  have h_ddf3d_lt : 0 < s.velocity → splat_ddf3d.covDet < splat_tt3d.covDet := by
    intro hv_pos
    rw [h_ddf3d_det1, h_tt3d_det]
    have hc := sub.c_pos
    have h_beta_pos : 0 < s.betaSq := by
      unfold MovingSheath.betaSq
      exact div_pos (pow_pos hv_pos 2) (pow_pos hc 2)
    have h_vol_pos : 0 < sigma0 ^ 4 * sigmaZ0 ^ 2 := by positivity
    exact mul_lt_of_lt_one_right h_vol_pos (by linarith)
  have h_orb3d_det :
      splat_orb3d.covDet =
        sigma0 ^ 4 * sigmaZ0 ^ 2 * (orb.semiLatusRectum / orb.semiMajorAxis) := by
    have h_orb2d := (orb.gr24TensorSplat_identities centerX centerY weight sigma0 hw h_sigma0 theta).2.2
    have h_rel : splat_orb3d.covDet = splat_orb2d.covDet * sigmaZ0 ^ 2 := by
      dsimp [splat_orb3d, splat_orb2d, _root_.Signals.QEDGravity.PlanetaryOrbit.gr36TensorSplat3D,
        _root_.Signals.QEDGravity.PlanetaryOrbit.gr24TensorSplat,
        NormedTensorGaussianSplat3D.covDet, NormedTensorGaussianSplat2D.covDet]
    rw [h_rel, h_orb2d]
    ring
  have h_bohm_diff :
      splat_ddf3d.coreBohmPotential m_boson hbar -
        splat_tt3d.coreBohmPotential m_boson hbar =
        (hbar ^ 2 / (4 * m_boson * sigmaZ0 ^ 2)) * (s.jammingFactor ^ 2 - 1) := by
    dsimp [splat_ddf3d, splat_tt3d, MovingSheath.ddfGravitationalWaveSplat3D,
      NormedTensorGaussianSplat3D.ttGravitationalWaveSplat3D,
      NormedTensorGaussianSplat3D.coreBohmPotential]
    rw [h_vis_inv]
    have hm_ne : m_boson ≠ 0 := ne_of_gt hm
    have hsz_ne : sigmaZ0 ≠ 0 := ne_of_gt h_sigmaZ0
    have hjam_ne : s.jammingFactor ≠ 0 := ne_of_gt s.jammingFactor_pos
    field_simp [hm_ne, hsz_ne, hjam_ne]
    ring
  exact ⟨rfl, rfl, rfl, h_tt3d_det, h_ddf3d_det1, h_ddf3d_det2,
    h_ddf3d_lt, h_orb3d_det, h_bohm_diff⟩

/-! ## Complex Grassmannian $Gr_{\mathbb{C}}(2,4)$ Fubini–Study GPE, Dual-Grassmannian `iGPE` ($\mathbf{Z} \leftrightarrow \mathbf{Z}^\perp$), and Homogeneous Plücker Madelung Hydrodynamics on the Klein Quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$

Formalizes the complex Grassmannian formulation of the Gross–Pitaevskii equation (GPE),
the coupled Dual-Grassmannian interactive/inverse Gross–Pitaevskii (`iGPE`) system on
$Gr_{\mathbb{C}}(2,4) \times Gr_{\mathbb{C}}(2,4)^\vee$, and the homogeneous Plücker
6-vector Madelung quantum-fluid equations on the Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$
without the positive Grassmannian ($Gr^+(2,4)$) restriction
(`data/chats/Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 1–1458):

1. **Homogeneous Plücker 6-Vector Calculus, Hodge Duality ($\tilde{p}^I = \frac{1}{2}\epsilon^{IJ}p_J$), Klein Quadric $\mathcal{Q}_4$, & Orthogonal Tangent Projector $\mathcal{H}^{I\bar{J}}$**:
   - Embeds any $2 \times 4$ complex twistor matrix $Z \in \mathbb{C}^{2 \times 4}$ into its
     6-component Plücker vector $p(Z) = (\Delta_{01}^{\mathbb{C}}, \Delta_{02}^{\mathbb{C}}, \Delta_{03}^{\mathbb{C}}, \Delta_{12}^{\mathbb{C}}, \Delta_{13}^{\mathbb{C}}, \Delta_{23}^{\mathbb{C}}) \in \mathbb{C}^6$ (`twistorToPluckerVec`),
   - Defines the Hodge-dual Plücker 6-vector $\tilde{p} = (p_{34}, -p_{24}, p_{23}, p_{14}, -p_{13}, p_{12})$ (`pluckerHodgeDual`) and Klein quadric bilinear pairing $\mathcal{C}(p) = \sum_{I=0}^5 p_I \tilde{p}^I = 2(p_{12}p_{34} - p_{13}p_{24} + p_{14}p_{23}) = 0$ (`kleinQuadricForm`, `OnKleinQuadric`),
   - Proves Hodge-dual involution ($\tilde{\tilde{p}} = p$), norm preservation ($\|\tilde{p}\|^2 = \|p\|^2$), and that every $2 \times 4$ twistor matrix lies on the Klein quadric ($\operatorname{OnKleinQuadric}(\operatorname{twistorToPluckerVec} Z)$),
   - Defines the intrinsic contravariant Plücker metric operator $\mathcal{H}^{I\bar{J}}(p, \bar{p}) = \|p\|^2 \delta^{IJ} - p^I \bar{p}^J - \overline{\tilde{p}}^I \tilde{p}^J$ (`pluckerContravariantMetricApply`) using the exact Hermitian quadric normal $n_I(p) = \overline{\tilde{p}_I}$ (`pluckerConjHodgeNormal`), and proves that on $\mathcal{Q}_4$ it annihilates both radial Euler scaling ($\mathcal{H}\,p = 0$) and Klein quadric normal variations ($\mathcal{H}\,\overline{\tilde{p}} = 0$).
2. **Canonical Affine Chart $Z = (I_2 \mid W)$ on $Gr_{\mathbb{C}}(2,4)$, Fubini–Study Kähler Determinant $\det(I_2 + W W^\dagger) = \|p\|^2 \ge 1$, & Kinetic Norm**:
   - Embeds any $2 \times 2$ complex affine chart $W \in \mathbb{C}^{2 \times 2}$ into $Z = (I_2 \mid W)$ (`chartToTwistor`),
   - Proves the Cauchy–Binet Kähler–Plücker identity $\det(I_2 + W W^\dagger) = 1 + \|W\|_{\mathrm{HS}}^2 + |\det W|^2 = \|p(\operatorname{chartToTwistor} W)\|_{\mathbb{C}^6}^2 \ge 1$ (`kahlerDetFactor_eq_pluckerNormSq_and_ge_one`), and
   - Proves that the inverse Fubini–Study metric kinetic norm $\operatorname{Re}\operatorname{Tr}((I_2 + W W^\dagger) K (I_2 + W^\dagger W) K^\dagger)$ (`fubiniStudyKineticNorm`) reduces at $W = 0$ to the nonnegative Frobenius norm $\|K\|_{\mathrm{HS}}^2 \ge 0$.
3. **Coupled Dual-Grassmannian `iGPE` ($Gr_{\mathbb{C}}(2,4) \times Gr_{\mathbb{C}}(2,4)^\vee$), Symplectic Norm Balance, & Chiral Josephson Schubert Tunneling**:
   - Formalizes the coupled primary/dual condensate evolution (`CoupledDualGrassmannianState`, `GrassmannianIGPEFieldState`) and proves (`grassmannian_igpe_norm_balance_and_josephson_identities`) that all real kinetic, Fubini–Study curvature, nonlinear contact, and Hermitian Schubert incidence couplings ($\lambda, \bar{\lambda}$) cancel identically in the total probability rate $\frac{d}{d\tau'}(|\Psi|^2 + |\Phi|^2) = 2 V_{\mathrm{im}}(|\Psi|^2 + |\Phi|^2)$, while individual branch norms exchange probability via the chiral Josephson Schubert current $J_{\mathrm{Josephson}} = 2\operatorname{Im}(\bar{\Psi}\lambda\Phi)$.
4. **Complex Grassmannian Bogoliubov Dispersion ($R_{\mathrm{Gr}} = 16 \implies \Delta_R = \hbar^2/\mathcal{M}$), Proca Photon Mass, & Critical Deborah Shear-Fracture Threshold ($\mathrm{De}/\mathrm{De}_c \ge 1$)**:
   - Proves (`grassmannian_bogoliubov_proca_and_deborah_fracture_identities`) that in the repulsive causal sector ($g_{\mathrm{eff}}\rho_0 \ge 0$), $\hbar^2\omega^2 > 0$, whereas in the attractive/non-positive sector ($\lambda = 0, V_{\mathrm{im}} = 0$), tachyonic shear fracture ($\hbar^2\omega^2 \le 0$) holds if and only if the critical Deborah ratio satisfies $\mathrm{De}/\mathrm{De}_c \ge 1$.
5. **Homogeneous Plücker Madelung Quantum Hamilton–Jacobi (QHJ), Plücker `iGPE` Potential Reconstruction, & Self-Dual Weyl Curvature Bridge**:
   - Formalizes `PluckerMadelungState`, `pluckerQuantumPotential`, `dualJosephsonPotential`, `pluckerHamiltonJacobiResidual`, `pluckerInversePotentialReconstruction`, and `pluckerBohmWeylCurvatureBridge`, and proves (`plucker_madelung_qhj_inverse_igpe_and_weyl_bridge_identities`) exact Plücker QHJ potential inversion, phase-locked vs. $\pi/2$ chiral phase-slip Josephson exchange, and Weyl curvature reconstruction.
-/

/-- Six-index type for homogeneous Plücker coordinates $I \in \{0, 1, 2, 3, 4, 5\}$
corresponding to the ordered column pairs $(01, 02, 03, 12, 13, 23)$ on $Gr_{\mathbb{C}}(2,4)$. -/
abbrev PluckerIdx := Fin 6

/-- A homogeneous Plücker 6-vector $p \in \mathbb{C}^6$ representing a point in ambient
projective space $\mathbb{P}^5(\mathbb{C})$ prior to or on the Klein quadric $\mathcal{Q}_4$. -/
abbrev PluckerVec := PluckerIdx → ℂ

/-- Extracts the 6-component homogeneous Plücker coordinate vector
$p(Z) = (\Delta_{01}^{\mathbb{C}}, \Delta_{02}^{\mathbb{C}}, \Delta_{03}^{\mathbb{C}}, \Delta_{12}^{\mathbb{C}}, \Delta_{13}^{\mathbb{C}}, \Delta_{23}^{\mathbb{C}})$
from a $2 \times 4$ complex twistor matrix $Z \in \mathbb{C}^{2 \times 4}$. -/
@[blueprint "def:signals-ddf-twistor-to-plucker-vec"
  (title := "Homogeneous Plücker 6-vector extracted from a 2×4 complex twistor matrix")
  (statement := /-- Map $Z \in \mathbb{C}^{2 \times 4}$ to its six $2 \times 2$ Plücker minors
    $(\Delta_{01}^{\mathbb C}, \Delta_{02}^{\mathbb C}, \Delta_{03}^{\mathbb C}, \Delta_{12}^{\mathbb C}, \Delta_{13}^{\mathbb C}, \Delta_{23}^{\mathbb C})$. -/)]
def twistorToPluckerVec (Z : Matrix (Fin 2) (Fin 4) ℂ) : PluckerVec
  | ⟨0, _⟩ => complexTwoRowMinor Z 0 1
  | ⟨1, _⟩ => complexTwoRowMinor Z 0 2
  | ⟨2, _⟩ => complexTwoRowMinor Z 0 3
  | ⟨3, _⟩ => complexTwoRowMinor Z 1 2
  | ⟨4, _⟩ => complexTwoRowMinor Z 1 3
  | ⟨5, _⟩ => complexTwoRowMinor Z 2 3

/-- The Hodge-dual Plücker 6-vector
$\tilde{p}^I = \frac{1}{2}\epsilon^{IJ} p_J = (p_{34}, -p_{24}, p_{23}, p_{14}, -p_{13}, p_{12})$
on $\mathbb{C}^6$ (`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 1110, 1249–1256). -/
@[blueprint "def:signals-ddf-plucker-hodge-dual"
  (title := "Hodge-dual Plücker 6-vector p̃^I = (p_34, -p_24, p_23, p_14, -p_13, p_12)")
  (statement := /-- For $p \in \mathbb{C}^6$, define
    $\operatorname{pluckerHodgeDual}(p) = (p_5, -p_4, p_3, p_2, -p_1, p_0)$. -/)]
def pluckerHodgeDual (p : PluckerVec) : PluckerVec
  | ⟨0, _⟩ =>  p ⟨5, by decide⟩
  | ⟨1, _⟩ => -p ⟨4, by decide⟩
  | ⟨2, _⟩ =>  p ⟨3, by decide⟩
  | ⟨3, _⟩ =>  p ⟨2, by decide⟩
  | ⟨4, _⟩ => -p ⟨1, by decide⟩
  | ⟨5, _⟩ =>  p ⟨0, by decide⟩

/-- The quadratic Plücker bilinear pairing
$\mathcal{C}(p) = \sum_{I=0}^5 p_I \tilde{p}^I = 2(p_0 p_5 - p_1 p_4 + p_2 p_3)$
defining the Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$. -/
@[blueprint "def:signals-ddf-klein-quadric-form"
  (title := "Klein quadric quadratic Plücker form C(p) = 2(p_0 p_5 - p_1 p_4 + p_2 p_3)")
  (statement := /-- Define $\operatorname{kleinQuadricForm}(p)
    = p_0 p_5 - p_1 p_4 + p_2 p_3 + p_3 p_2 - p_4 p_1 + p_5 p_0$. -/)]
def kleinQuadricForm (p : PluckerVec) : ℂ :=
  p 0 * p 5 - p 1 * p 4 + p 2 * p 3 + p 3 * p 2 - p 4 * p 1 + p 5 * p 0

/-- Predicate asserting that a Plücker 6-vector $p \in \mathbb{C}^6$ lies on the
Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$ ($\mathcal{C}(p) = 0$). -/
@[blueprint "def:signals-ddf-on-klein-quadric"
  (title := "Klein quadric membership predicate OnKleinQuadric(p) ↔ C(p) = 0")
  (statement := /-- Define $\operatorname{OnKleinQuadric}(p) \iff \operatorname{kleinQuadricForm}(p) = 0$. -/)]
def OnKleinQuadric (p : PluckerVec) : Prop :=
  kleinQuadricForm p = 0

/-- Hermitian norm squared $\|p\|^2 = \sum_{I=0}^5 |p_I|^2$ of a Plücker 6-vector in $\mathbb{C}^6$. -/
@[blueprint "def:signals-ddf-plucker-norm-sq"
  (title := "Plücker 6-vector Hermitian norm squared ‖p‖² = ∑_I |p_I|²")
  (statement := /-- Define $\operatorname{pluckerNormSq}(p) = \sum_{I=0}^5 \operatorname{Complex.normSq}(p_I)$. -/)]
def pluckerNormSq (p : PluckerVec) : ℝ :=
  Complex.normSq (p 0) + Complex.normSq (p 1) + Complex.normSq (p 2) +
    Complex.normSq (p 3) + Complex.normSq (p 4) + Complex.normSq (p 5)

/-- Standard Hermitian inner product $\langle u, v\rangle = \sum_{I=0}^5 \overline{u_I}\,v_I$ on $\mathbb{C}^6$. -/
@[blueprint "def:signals-ddf-plucker-hermitian-inner"
  (title := "Hermitian inner product ⟨u, v⟩ = ∑_I ū_I v_I on Plücker 6-vectors")
  (statement := /-- Define $\operatorname{pluckerHermitianInner}(u, v) = \sum_{I=0}^5 \overline{u_I}\,v_I$. -/)]
def pluckerHermitianInner (u v : PluckerVec) : ℂ :=
  starRingEnd ℂ (u 0) * v 0 + starRingEnd ℂ (u 1) * v 1 + starRingEnd ℂ (u 2) * v 2 +
    starRingEnd ℂ (u 3) * v 3 + starRingEnd ℂ (u 4) * v 4 + starRingEnd ℂ (u 5) * v 5

/-- The conjugate Hodge-dual Plücker normal vector
$n_I(p) = \overline{\tilde{p}_I} = (\bar{p}_5, -\bar{p}_4, \bar{p}_3, \bar{p}_2, -\bar{p}_1, \bar{p}_0)$,
which is the exact Hermitian normal to the holomorphic Klein quadric $\mathcal{C}(p) = 0$
since $\langle n(p), p\rangle = \sum_I \tilde{p}_I p_I = \mathcal{C}(p) = 0$ on $\mathcal{Q}_4$. -/
@[blueprint "def:signals-ddf-plucker-conj-hodge-normal"
  (title := "Conjugate Hodge-dual Klein quadric normal vector n_I(p) = p̄̃_I")
  (statement := /-- Define $\operatorname{pluckerConjHodgeNormal}(p)_I = \overline{\operatorname{pluckerHodgeDual}(p)_I}$. -/)]
def pluckerConjHodgeNormal (p : PluckerVec) : PluckerVec :=
  fun i => starRingEnd ℂ (pluckerHodgeDual p i)

/-- Action of the intrinsic contravariant Plücker metric operator
$$\bigl(\mathcal{H}(p, \bar{p})\,v\bigr)^I = \|p\|^2 v^I - \langle p, v\rangle\,p^I - \langle \overline{\tilde{p}}, v\rangle\,\overline{\tilde{p}}^I$$
on a Plücker tangent/variation vector $v \in \mathbb{C}^6$. -/
@[blueprint "def:signals-ddf-plucker-contravariant-metric-apply"
  (title := "Intrinsic Plücker contravariant metric operator H^{I J̄} on T Q_4")
  (statement := /-- For $p, v \in \mathbb{C}^6$, define
    $\operatorname{pluckerContravariantMetricApply}(p, v)_I
    = \|p\|^2 v_I - \langle p, v\rangle p_I - \langle \overline{\tilde{p}}, v\rangle \overline{\tilde{p}}_I$. -/)]
def pluckerContravariantMetricApply (p v : PluckerVec) : PluckerVec :=
  fun i =>
    (pluckerNormSq p : ℂ) * v i -
      pluckerHermitianInner p v * p i -
      pluckerHermitianInner (pluckerConjHodgeNormal p) v * pluckerConjHodgeNormal p i

/-- **Master Theorem for Homogeneous Plücker Hodge Duality, Klein Quadric Membership, & Tangent Projector Annihilation**:
For any Plücker 6-vector $p \in \mathbb{C}^6$ and any $2 \times 4$ complex twistor matrix $Z \in \mathbb{C}^{2 \times 4}$:
1. **Hodge-Dual Involution**: $\operatorname{pluckerHodgeDual}(\operatorname{pluckerHodgeDual}(p)) = p$,
2. **Norm Preservation**: $\|\tilde{p}\|^2 = \|p\|^2$ and $\|\overline{\tilde{p}}\|^2 = \|p\|^2$,
3. **Universal Klein Quadric Membership**: $\operatorname{OnKleinQuadric}(\operatorname{twistorToPluckerVec}(Z))$,
4. **Hermitian Orthogonality on $\mathcal{Q}_4$**: If $\operatorname{OnKleinQuadric}(p)$, then
   $\langle p, \overline{\tilde{p}}\rangle = 0$ and $\langle \overline{\tilde{p}}, p\rangle = 0$,
5. **Exact Radial Euler Scaling Annihilation ($\mathcal{H}\,p = 0$)**: If $\operatorname{OnKleinQuadric}(p)$, then
   $\operatorname{pluckerContravariantMetricApply}(p, p) = 0$, and
6. **Exact Klein Quadric Normal Annihilation ($\mathcal{H}\,\overline{\tilde{p}} = 0$)**: If $\operatorname{OnKleinQuadric}(p)$, then
   $\operatorname{pluckerContravariantMetricApply}(p, \overline{\tilde{p}}) = 0$. -/
@[blueprint "thm:signals-ddf-plucker-hodge-klein-projector-identities"
  (title := "Homogeneous Plücker Hodge-dual involution, Klein quadric membership, and H^{I J̄} radial/normal annihilation")
  (statement := /-- For any $p \in \mathbb{C}^6$, $i \in \mathrm{Fin}\,6$, and $Z \in \mathbb{C}^{2 \times 4}$:
    (1) $\operatorname{pluckerHodgeDual}(\operatorname{pluckerHodgeDual}(p))_i = p_i$,
    (2) $\operatorname{pluckerNormSq}(\operatorname{pluckerHodgeDual}(p)) = \operatorname{pluckerNormSq}(p)$ and
    $\operatorname{pluckerNormSq}(\operatorname{pluckerConjHodgeNormal}(p)) = \operatorname{pluckerNormSq}(p)$,
    (3) $\operatorname{OnKleinQuadric}(\operatorname{twistorToPluckerVec}(Z))$, and
    (4) if $\operatorname{OnKleinQuadric}(p)$, then $\langle \overline{\tilde{p}}, p\rangle = 0$,
    $\langle p, \overline{\tilde{p}}\rangle = 0$,
    $\operatorname{pluckerContravariantMetricApply}(p, p)_i = 0$, and
    $\operatorname{pluckerContravariantMetricApply}(p, \overline{\tilde{p}})_i = 0$. -/)
  (proof := /-- Use `fin_cases i` for Hodge-dual involution, `Complex.normSq_neg` and `Complex.normSq_conj`
    for norm preservation, `complexTwoRowMinor_pluecker` for Klein quadric membership, and
    `Complex.mul_conj'` to simplify the Hermitian inner products on $\mathcal{Q}_4$. -/)]
theorem plucker_hodge_klein_quadric_and_projector_identities
    (p : PluckerVec) (i : PluckerIdx) (Z : Matrix (Fin 2) (Fin 4) ℂ) :
    pluckerHodgeDual (pluckerHodgeDual p) i = p i ∧
      pluckerNormSq (pluckerHodgeDual p) = pluckerNormSq p ∧
      pluckerNormSq (pluckerConjHodgeNormal p) = pluckerNormSq p ∧
      OnKleinQuadric (twistorToPluckerVec Z) ∧
      (OnKleinQuadric p →
        pluckerHermitianInner (pluckerConjHodgeNormal p) p = 0 ∧
        pluckerHermitianInner p (pluckerConjHodgeNormal p) = 0 ∧
        pluckerContravariantMetricApply p p i = 0 ∧
        pluckerContravariantMetricApply p (pluckerConjHodgeNormal p) i = 0) := by
  have h_inv : pluckerHodgeDual (pluckerHodgeDual p) i = p i := by
    fin_cases i <;> simp [pluckerHodgeDual]
  have h_norm_dual : pluckerNormSq (pluckerHodgeDual p) = pluckerNormSq p := by
    dsimp [pluckerNormSq, pluckerHodgeDual]
    simp only [Complex.normSq_neg]
    ring
  have h_norm_conj : pluckerNormSq (pluckerConjHodgeNormal p) = pluckerNormSq p := by
    dsimp [pluckerNormSq, pluckerConjHodgeNormal, pluckerHodgeDual]
    simp only [map_neg, Complex.normSq_neg, Complex.normSq_conj]
    ring
  have h_twistor_quad : OnKleinQuadric (twistorToPluckerVec Z) := by
    unfold OnKleinQuadric kleinQuadricForm
    have h_pl := complexTwoRowMinor_pluecker Z 0 1 2 3
    change complexTwoRowMinor Z 0 1 * complexTwoRowMinor Z 2 3 -
      complexTwoRowMinor Z 0 2 * complexTwoRowMinor Z 1 3 +
      complexTwoRowMinor Z 0 3 * complexTwoRowMinor Z 1 2 +
      complexTwoRowMinor Z 1 2 * complexTwoRowMinor Z 0 3 -
      complexTwoRowMinor Z 1 3 * complexTwoRowMinor Z 0 2 +
      complexTwoRowMinor Z 2 3 * complexTwoRowMinor Z 0 1 = 0
    linear_combination 2 * h_pl
  have h_self_inner : ∀ u : PluckerVec, pluckerHermitianInner u u = (pluckerNormSq u : ℂ) := by
    intro u
    have h_conj_mul : ∀ z : ℂ, starRingEnd ℂ z * z = (Complex.normSq z : ℂ) := by
      intro z
      apply Complex.ext
      · simp [Complex.normSq_apply, Complex.mul_re]
      · simp [Complex.mul_im]
        ring
    unfold pluckerHermitianInner pluckerNormSq
    push_cast
    simp only [h_conj_mul]
  refine ⟨h_inv, h_norm_dual, h_norm_conj, h_twistor_quad, ?_⟩
  intro h_quad
  unfold OnKleinQuadric at h_quad
  have h_np : pluckerHermitianInner (pluckerConjHodgeNormal p) p = 0 := by
    unfold pluckerHermitianInner pluckerConjHodgeNormal
    change starRingEnd ℂ (starRingEnd ℂ (p 5)) * p 0 +
      starRingEnd ℂ (starRingEnd ℂ (-p 4)) * p 1 +
      starRingEnd ℂ (starRingEnd ℂ (p 3)) * p 2 +
      starRingEnd ℂ (starRingEnd ℂ (p 2)) * p 3 +
      starRingEnd ℂ (starRingEnd ℂ (-p 1)) * p 4 +
      starRingEnd ℂ (starRingEnd ℂ (p 0)) * p 5 = 0
    simp only [RingHomCompTriple.comp_apply, RingHom.id_apply]
    unfold kleinQuadricForm at h_quad
    linear_combination h_quad
  have h_pn : pluckerHermitianInner p (pluckerConjHodgeNormal p) = 0 := by
    unfold pluckerHermitianInner pluckerConjHodgeNormal
    change starRingEnd ℂ (p 0) * starRingEnd ℂ (p 5) +
      starRingEnd ℂ (p 1) * starRingEnd ℂ (-p 4) +
      starRingEnd ℂ (p 2) * starRingEnd ℂ (p 3) +
      starRingEnd ℂ (p 3) * starRingEnd ℂ (p 2) +
      starRingEnd ℂ (p 4) * starRingEnd ℂ (-p 1) +
      starRingEnd ℂ (p 5) * starRingEnd ℂ (p 0) = 0
    have h_conj := congrArg (starRingEnd ℂ) h_quad
    unfold kleinQuadricForm at h_conj
    simp only [map_add, map_sub, map_mul, map_zero, map_neg] at h_conj ⊢
    linear_combination h_conj
  have h_proj_p : pluckerContravariantMetricApply p p i = 0 := by
    unfold pluckerContravariantMetricApply
    rw [h_self_inner p, h_np]
    ring
  have h_proj_n : pluckerContravariantMetricApply p (pluckerConjHodgeNormal p) i = 0 := by
    unfold pluckerContravariantMetricApply
    rw [h_pn, h_self_inner (pluckerConjHodgeNormal p), h_norm_conj]
    ring
  exact ⟨h_np, h_pn, h_proj_p, h_proj_n⟩

/-- Embeds a canonical $2 \times 2$ complex affine coordinate chart $W \in \mathbb{C}^{2 \times 2}$
into the full $2 \times 4$ twistor matrix $Z = (I_2 \mid W) \in \mathbb{C}^{2 \times 4}$ on the patch
where $p_{01} = \Delta_{01}^{\mathbb{C}}(Z) = 1 \neq 0$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 322–332). -/
@[blueprint "def:signals-ddf-chart-to-twistor"
  (title := "Canonical affine chart embedding Z = (I_2 | W) into Gr_C(2,4)")
  (statement := /-- For $W \in \mathbb{C}^{2 \times 2}$, define
    $\operatorname{chartToTwistor}(W) = \begin{pmatrix} 1 & 0 & W_{00} & W_{01} \\ 0 & 1 & W_{10} & W_{11} \end{pmatrix}$. -/)]
def chartToTwistor (W : Matrix (Fin 2) (Fin 2) ℂ) : Matrix (Fin 2) (Fin 4) ℂ :=
  ![![1, 0, W 0 0, W 0 1],
    ![0, 1, W 1 0, W 1 1] ]

/-- Conjugate transpose (Hermitian adjoint $W^\dagger$) of a $2 \times 2$ complex matrix. -/
@[blueprint "def:signals-ddf-conj-transpose-2x2"
  (title := "Hermitian conjugate transpose W† of a 2×2 complex affine chart")
  (statement := /-- Define $\operatorname{conjTranspose2x2}(M)_{i,j} = \overline{M_{j,i}}$. -/)]
def conjTranspose2x2 (M : Matrix (Fin 2) (Fin 2) ℂ) : Matrix (Fin 2) (Fin 2) ℂ :=
  fun i j => starRingEnd ℂ (M j i)

/-- Hilbert–Schmidt / Frobenius norm squared $\|W\|_{\mathrm{HS}}^2 = \sum_{a,\alpha} |W_{a\alpha}|^2$
of a $2 \times 2$ complex affine coordinate matrix $W$. -/
@[blueprint "def:signals-ddf-fubini-study-frobenius-norm-sq"
  (title := "Frobenius norm squared ‖W‖_HS² of a 2×2 affine chart on Gr_C(2,4)")
  (statement := /-- Define $\operatorname{fubiniStudyFrobeniusNormSq}(W)
    = |W_{00}|^2 + |W_{01}|^2 + |W_{10}|^2 + |W_{11}|^2$. -/)]
def fubiniStudyFrobeniusNormSq (W : Matrix (Fin 2) (Fin 2) ℂ) : ℝ :=
  Complex.normSq (W 0 0) + Complex.normSq (W 0 1) +
    Complex.normSq (W 1 0) + Complex.normSq (W 1 1)

/-- The Fubini–Study Kähler potential determinant argument
$\det(I_2 + W W^\dagger) = 1 + \operatorname{Tr}(W W^\dagger) + |\det W|^2$
in the canonical chart $Z = (I_2 \mid W)$ on $Gr_{\mathbb{C}}(2,4)$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 66–72, 193–195, 338–341). -/
@[blueprint "def:signals-ddf-kahler-det-factor"
  (title := "Fubini-Study Kähler determinant factor det(I_2 + W W†) on Gr_C(2,4)")
  (statement := /-- For $W \in \mathbb{C}^{2 \times 2}$, define
    $\operatorname{kahlerDetFactor}(W) = 1 + \|W\|_{\mathrm{HS}}^2 + |\det W|^2$. -/)]
def kahlerDetFactor (W : Matrix (Fin 2) (Fin 2) ℂ) : ℝ :=
  1 + fubiniStudyFrobeniusNormSq W +
    Complex.normSq (W 0 0 * W 1 1 - W 0 1 * W 1 0)

/-- The inverse Fubini–Study metric tensor $g^{a\alpha, \bar{b}\bar{\beta}}(W) = (I_2 + W W^\dagger)_{ab}(I_2 + W^\dagger W)_{\beta\alpha}$
contracted with a cotangent momentum $K \in \mathbb{C}^{2 \times 2}$:
$\operatorname{fubiniStudyKineticNorm}(W, K) = \operatorname{Re}\operatorname{Tr}\bigl((I_2 + W W^\dagger) K (I_2 + W^\dagger W) K^\dagger\bigr)$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 183–186, 344–349). -/
@[blueprint "def:signals-ddf-fubini-study-kinetic-norm"
  (title := "Inverse Fubini-Study metric kinetic norm Tr((I_2 + W W†) K (I_2 + W† W) K†)")
  (statement := /-- For $W, K \in \mathbb{C}^{2 \times 2}$, define
    $\operatorname{fubiniStudyKineticNorm}(W, K)
    = \operatorname{Re}\operatorname{Tr}\bigl((1 + W W^\dagger) K (1 + W^\dagger W) K^\dagger\bigr)$. -/)]
def fubiniStudyKineticNorm (W K : Matrix (Fin 2) (Fin 2) ℂ) : ℝ :=
  let I₂ : Matrix (Fin 2) (Fin 2) ℂ := 1
  let L := I₂ + W * conjTranspose2x2 W
  let R := I₂ + conjTranspose2x2 W * W
  let Kdag := conjTranspose2x2 K
  (Matrix.trace (L * K * R * Kdag)).re

/-- **Cauchy–Binet Kähler–Plücker Determinant Identity & Fubini–Study Chart Properties**:
For any affine chart $W \in \mathbb{C}^{2 \times 2}$ and cotangent momentum $K \in \mathbb{C}^{2 \times 2}$,
let $Z = \operatorname{chartToTwistor}(W) = (I_2 \mid W)$:
1. The leading Plücker minor is normalized to unity ($\Delta_{01}^{\mathbb{C}}(Z) = 1$) and the trailing
   minor equals the $2 \times 2$ determinant ($\Delta_{23}^{\mathbb{C}}(Z) = W_{00} W_{11} - W_{01} W_{10} = \det W$),
2. The Fubini–Study Kähler determinant factor $\operatorname{kahlerDetFactor}(W) = 1 + \|W\|_{\mathrm{HS}}^2 + |\det W|^2$
   equals the ambient Plücker norm squared $\|p(Z)\|_{\mathbb{C}^6}^2$ of $Z = (I_2 \mid W)$,
3. $1 \le \operatorname{kahlerDetFactor}(W)$ (and $0 < \operatorname{kahlerDetFactor}(W)$), with equality
   $\operatorname{kahlerDetFactor}(0) = 1$ at the origin $W = 0$, and
4. At the origin $W = 0$, the inverse Fubini–Study kinetic norm reduces identically to the
   nonnegative Frobenius norm squared:
   $\operatorname{fubiniStudyKineticNorm}(0, K) = \operatorname{fubiniStudyFrobeniusNormSq}(K) \ge 0$. -/
@[blueprint "thm:signals-ddf-kahler-det-eq-plucker-norm-sq"
  (title := "Cauchy-Binet Kähler-Plücker identity det(I_2 + W W†) = ‖p(I_2 | W)‖² ≥ 1 and Fubini-Study origin reduction")
  (statement := /-- For any $W, K \in \mathbb{C}^{2 \times 2}$ with $Z = \operatorname{chartToTwistor}(W)$:
    (1) $\Delta_{01}^{\mathbb C}(Z) = 1$ and $\Delta_{23}^{\mathbb C}(Z) = W_{00}W_{11} - W_{01}W_{10}$,
    (2) $\operatorname{kahlerDetFactor}(W) = \operatorname{pluckerNormSq}(\operatorname{twistorToPluckerVec}(Z))$,
    (3) $1 \le \operatorname{kahlerDetFactor}(W)$ and $\operatorname{kahlerDetFactor}(0) = 1$, and
    (4) $\operatorname{fubiniStudyKineticNorm}(0, K) = \operatorname{fubiniStudyFrobeniusNormSq}(K) \ge 0$. -/)
  (proof := /-- Unfold `chartToTwistor`, `twistorToPluckerVec`, `pluckerNormSq`, and `kahlerDetFactor`,
    apply `Complex.normSq_neg`, and expand the $2 \times 2$ matrix trace at $W = 0$. -/)]
theorem kahlerDetFactor_eq_pluckerNormSq_and_ge_one
    (W K : Matrix (Fin 2) (Fin 2) ℂ) :
    let Z := chartToTwistor W
    complexTwoRowMinor Z 0 1 = 1 ∧
      complexTwoRowMinor Z 2 3 = W 0 0 * W 1 1 - W 0 1 * W 1 0 ∧
      kahlerDetFactor W = pluckerNormSq (twistorToPluckerVec Z) ∧
      1 ≤ kahlerDetFactor W ∧
      kahlerDetFactor 0 = 1 ∧
      fubiniStudyKineticNorm 0 K = fubiniStudyFrobeniusNormSq K ∧
      0 ≤ fubiniStudyKineticNorm 0 K := by
  intro Z
  have h01 : complexTwoRowMinor Z 0 1 = 1 := by
    dsimp [Z, chartToTwistor, complexTwoRowMinor]
    ring
  have h23 : complexTwoRowMinor Z 2 3 = W 0 0 * W 1 1 - W 0 1 * W 1 0 := by
    dsimp [Z, chartToTwistor, complexTwoRowMinor]
  have h02 : complexTwoRowMinor Z 0 2 = W 1 0 := by
    dsimp [Z, chartToTwistor, complexTwoRowMinor]
    ring
  have h03 : complexTwoRowMinor Z 0 3 = W 1 1 := by
    dsimp [Z, chartToTwistor, complexTwoRowMinor]
    ring
  have h12 : complexTwoRowMinor Z 1 2 = -W 0 0 := by
    dsimp [Z, chartToTwistor, complexTwoRowMinor]
    ring
  have h13 : complexTwoRowMinor Z 1 3 = -W 0 1 := by
    dsimp [Z, chartToTwistor, complexTwoRowMinor]
    ring
  have h_eq : kahlerDetFactor W = pluckerNormSq (twistorToPluckerVec Z) := by
    unfold kahlerDetFactor fubiniStudyFrobeniusNormSq pluckerNormSq
    change 1 + (Complex.normSq (W 0 0) + Complex.normSq (W 0 1) +
        Complex.normSq (W 1 0) + Complex.normSq (W 1 1)) +
        Complex.normSq (W 0 0 * W 1 1 - W 0 1 * W 1 0) =
      Complex.normSq (complexTwoRowMinor Z 0 1) +
        Complex.normSq (complexTwoRowMinor Z 0 2) +
        Complex.normSq (complexTwoRowMinor Z 0 3) +
        Complex.normSq (complexTwoRowMinor Z 1 2) +
        Complex.normSq (complexTwoRowMinor Z 1 3) +
        Complex.normSq (complexTwoRowMinor Z 2 3)
    rw [h01, h02, h03, h12, h13, h23]
    simp only [Complex.normSq_one, Complex.normSq_neg]
    ring
  have h_ge_one : 1 ≤ kahlerDetFactor W := by
    unfold kahlerDetFactor fubiniStudyFrobeniusNormSq
    have h1 : 0 ≤ Complex.normSq (W 0 0) := Complex.normSq_nonneg _
    have h2 : 0 ≤ Complex.normSq (W 0 1) := Complex.normSq_nonneg _
    have h3 : 0 ≤ Complex.normSq (W 1 0) := Complex.normSq_nonneg _
    have h4 : 0 ≤ Complex.normSq (W 1 1) := Complex.normSq_nonneg _
    have h5 : 0 ≤ Complex.normSq (W 0 0 * W 1 1 - W 0 1 * W 1 0) := Complex.normSq_nonneg _
    linarith
  have h_zero : kahlerDetFactor 0 = 1 := by
    unfold kahlerDetFactor fubiniStudyFrobeniusNormSq
    simp
  have h_conj0 : conjTranspose2x2 0 = 0 := by
    ext i j
    simp [conjTranspose2x2]
  have h_kin0 : fubiniStudyKineticNorm 0 K = fubiniStudyFrobeniusNormSq K := by
    unfold fubiniStudyKineticNorm fubiniStudyFrobeniusNormSq
    rw [h_conj0]
    simp only [Matrix.mul_zero, add_zero, Matrix.one_mul, Matrix.mul_one]
    simp only [Matrix.trace, Matrix.diag_apply, Fin.sum_univ_two, Matrix.mul_apply,
      conjTranspose2x2, Fin.isValue]
    simp only [Complex.add_re, Complex.mul_re, Complex.conj_re,
      Complex.conj_im, Complex.normSq_apply]
    ring
  have h_kin_nonneg : 0 ≤ fubiniStudyKineticNorm 0 K := by
    rw [h_kin0]
    unfold fubiniStudyFrobeniusNormSq
    have hk00 : 0 ≤ Complex.normSq (K 0 0) := Complex.normSq_nonneg _
    have hk01 : 0 ≤ Complex.normSq (K 0 1) := Complex.normSq_nonneg _
    have hk10 : 0 ≤ Complex.normSq (K 1 0) := Complex.normSq_nonneg _
    have hk11 : 0 ≤ Complex.normSq (K 1 1) := Complex.normSq_nonneg _
    linarith
  exact ⟨h01, h23, h_eq, h_ge_one, h_zero, h_kin0, h_kin_nonneg⟩

/-- Physical parameters for the Complex Grassmannian GPE & Dual-Grassmannian `iGPE` system
on $Gr_{\mathbb{C}}(2,4)$ (`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 352–359). -/
@[blueprint "def:signals-ddf-grassmannian-gpe-params"
  (title := "Complex Grassmannian GPE & dual-Schubert iGPE physical parameters")
  (statement := /-- Records $\hbar$, effective twistor mass $\mathcal{M}$, primary contact coupling $g_1$,
    dual contact coupling $g_2$, interactive Schubert incidence coupling $\lambda \in \mathbb{C}$,
    and $GL(2,\mathbb{C})$ modular weight $w$. -/)]
structure GrassmannianGPEParams where
  hbar : ℝ
  mass : ℝ
  g_coupling : ℝ
  g_dual : ℝ
  lambda_int : ℂ
  modular_weight : ℝ

/-- Local field state of the coupled Interactive Gross–Pitaevskii (`iGPE`) condensate
at an affine chart point $W \in Gr_{\mathbb{C}}(2,4)$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 362–370). -/
@[blueprint "def:signals-ddf-grassmannian-igpe-field-state"
  (title := "Complex Grassmannian iGPE local field state at affine chart W")
  (statement := /-- Records the affine chart $W \in \mathbb{C}^{2 \times 2}$, primary condensate
    amplitude $\Psi(W,\tau)$, dual orthogonal condensate amplitude $\Phi(W^\perp,\tau)$,
    holomorphic gradient $\partial_{a\alpha}\Psi$, Fubini–Study Laplace–Beltrami value $\Delta_{\mathrm{Gr}}\Psi$,
    external complex potential $V_{\mathrm{ext}}(W)$, and incident Schubert integral $\int_{\sigma(W)}\Phi(W^\perp)\,d\mu$. -/)]
structure GrassmannianIGPEFieldState where
  W : Matrix (Fin 2) (Fin 2) ℂ
  psi : ℂ
  psi_dual : ℂ
  grad_psi : Matrix (Fin 2) (Fin 2) ℂ
  laplacian_psi : ℂ
  v_ext : ℂ
  schubert_integral_dual : ℂ

/-- Effective $GL(2, \mathbb{C})$ modular-weighted nonlinear self-interaction potential
$g_{\mathrm{eff}}(W)\,|\Psi|^2 = g\,\det(I_2 + W W^\dagger)^{-w}\,|\Psi|^2$ on $Gr_{\mathbb{C}}(2,4)$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 101, 373–376). -/
@[blueprint "def:signals-ddf-grassmannian-nonlinear-potential"
  (title := "Modular-weighted Grassmannian GPE nonlinear self-interaction g det(I_2 + W W†)^{-w} |Ψ|²")
  (statement := /-- Define $\operatorname{grassmannianNonLinearPotential}(p, s)
    = \bigl(p.\mathrm{g\_coupling}\cdot(\operatorname{kahlerDetFactor}(s.W))^{-p.\mathrm{modular\_weight}}\cdot\operatorname{Complex.normSq}(s.\psi) : \mathbb{R}\bigr)$. -/)]
noncomputable def grassmannianNonLinearPotential
    (p : GrassmannianGPEParams) (s : GrassmannianIGPEFieldState) : ℂ :=
  let detFactor := (kahlerDetFactor s.W) ^ (-p.modular_weight)
  let rho := Complex.normSq s.psi
  ((p.g_coupling * detFactor * rho : ℝ) : ℂ)

/-- Right-hand side of the Complex Grassmannian `iGPE` evolution equation
$$i\hbar\frac{\partial\Psi}{\partial\tau} = -\frac{\hbar^2}{2\mathcal{M}}\Delta_{\mathrm{Gr}}\Psi + \bigl(V_{\mathrm{ext}}(W) + g\det(I_2 + W W^\dagger)^{-w}|\Psi|^2\bigr)\Psi + \lambda\int_{\sigma(W)}\Phi(W^\perp)\,d\mu$$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 122–125, 380–384). -/
@[blueprint "def:signals-ddf-grassmannian-igpe-rhs"
  (title := "Complex Grassmannian iGPE Hamiltonian evolution operator RHS")
  (statement := /-- Define $\operatorname{grassmannianIGPETimeDerivativeRHS}(p, s)
    = -\frac{\hbar^2}{2\mathcal{M}}\Delta_{\mathrm{Gr}}\Psi + (V_{\mathrm{ext}} + \mathcal{G}[\Psi])\Psi + \lambda\int_{\sigma(W)}\Phi(W^\perp)\,d\mu$. -/)]
noncomputable def grassmannianIGPETimeDerivativeRHS
    (p : GrassmannianGPEParams) (s : GrassmannianIGPEFieldState) : ℂ :=
  let kineticTerm := - ((p.hbar ^ 2 / (2 * p.mass) : ℝ) : ℂ) * s.laplacian_psi
  let potentialTerm := (s.v_ext + grassmannianNonLinearPotential p s) * s.psi
  let interactiveTerm := p.lambda_int * s.schubert_integral_dual
  kineticTerm + potentialTerm + interactiveTerm

/-- Local coupled Dual-Grassmannian `iGPE` state at an orthogonal pair of 2-planes
$(\mathbf{Z}, \mathbf{Z}^\perp) \in Gr_{\mathbb{C}}(2,4) \times Gr_{\mathbb{C}}(2,4)^\vee$
with normalized evolution parameter $\tau' = \tau / \hbar$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 477–488). -/
@[blueprint "def:signals-ddf-coupled-dual-grassmannian-state"
  (title := "Coupled Dual-Grassmannian iGPE local state on Gr_C(2,4) × Gr_C(2,4)∨")
  (statement := /-- Records primary amplitude $\Psi(\mathbf{Z})$, dual orthogonal amplitude $\Phi(\mathbf{Z}^\perp)$,
    real kinetic/curvature energies $(H_0, H_{0,\mathrm{dual}})$, real nonlinear couplings $(g_{\mathrm{nl}}, g_{\mathrm{dual,nl}})$,
    complex external potential $V_{\mathrm{re}} + i V_{\mathrm{im}}$, and Schubert coupling $\lambda = \lambda_{\mathrm{re}} + i\lambda_{\mathrm{im}}$. -/)]
structure CoupledDualGrassmannianState where
  psi : ℂ
  phi : ℂ
  h0_real : ℝ
  h0_dual_real : ℝ
  g_nl_real : ℝ
  g_dual_nl_real : ℝ
  v_re : ℝ
  v_im : ℝ
  lam_re : ℝ
  lam_im : ℝ

/-- Primary condensate time derivative
$\frac{d\Psi}{d\tau'} = -i\bigl((H_0 + g_{\mathrm{nl}} + V_{\mathrm{re}} + i V_{\mathrm{im}})\Psi + \lambda\Phi\bigr)$. -/
@[blueprint "def:signals-ddf-coupled-dual-dpsi"
  (title := "Primary condensate time derivative dΨ/dτ' in coupled Dual-Grassmannian iGPE")
  (statement := /-- Define $s.\mathrm{dPsi} = -i\bigl((H_0 + g_{\mathrm{nl}} + V_{\mathrm{re}} + i V_{\mathrm{im}})\Psi + (\lambda_{\mathrm{re}} + i\lambda_{\mathrm{im}})\Phi\bigr)$. -/)]
def CoupledDualGrassmannianState.dPsi (s : CoupledDualGrassmannianState) : ℂ :=
  let h_self : ℂ := ⟨s.h0_real + s.g_nl_real + s.v_re, s.v_im⟩
  let lam : ℂ := ⟨s.lam_re, s.lam_im⟩
  (-Complex.I) * (h_self * s.psi + lam * s.phi)

/-- Dual orthogonal condensate time derivative
$\frac{d\Phi}{d\tau'} = -i\bigl((H_{0,\mathrm{dual}} + g_{\mathrm{dual,nl}} + V_{\mathrm{re}} + i V_{\mathrm{im}})\Phi + \bar{\lambda}\Psi\bigr)$. -/
@[blueprint "def:signals-ddf-coupled-dual-dphi"
  (title := "Dual orthogonal condensate time derivative dΦ/dτ' in coupled Dual-Grassmannian iGPE")
  (statement := /-- Define $s.\mathrm{dPhi} = -i\bigl((H_{0,\mathrm{dual}} + g_{\mathrm{dual,nl}} + V_{\mathrm{re}} + i V_{\mathrm{im}})\Phi + (\lambda_{\mathrm{re}} - i\lambda_{\mathrm{im}})\Psi\bigr)$. -/)]
def CoupledDualGrassmannianState.dPhi (s : CoupledDualGrassmannianState) : ℂ :=
  let h_dual_self : ℂ := ⟨s.h0_dual_real + s.g_dual_nl_real + s.v_re, s.v_im⟩
  let lam_conj : ℂ := ⟨s.lam_re, -s.lam_im⟩
  (-Complex.I) * (h_dual_self * s.phi + lam_conj * s.psi)

/-- Rate of change of the primary Grassmannian probability density:
$\frac{d}{d\tau'}|\Psi|^2 = 2\operatorname{Re}(\bar{\Psi}\,\frac{d\Psi}{d\tau'})$. -/
@[blueprint "def:signals-ddf-coupled-primary-norm-deriv"
  (title := "Primary Grassmannian probability density rate d|Ψ|²/dτ'")
  (statement := /-- Define $s.\mathrm{primaryNormTimeDerivative} = 2\operatorname{Re}(\bar{\Psi}\,s.\mathrm{dPsi})$. -/)]
def CoupledDualGrassmannianState.primaryNormTimeDerivative
    (s : CoupledDualGrassmannianState) : ℝ :=
  2 * (starRingEnd ℂ s.psi * s.dPsi).re

/-- Rate of change of the dual orthogonal Grassmannian probability density:
$\frac{d}{d\tau'}|\Phi|^2 = 2\operatorname{Re}(\bar{\Phi}\,\frac{d\Phi}{d\tau'})$. -/
@[blueprint "def:signals-ddf-coupled-dual-norm-deriv"
  (title := "Dual orthogonal Grassmannian probability density rate d|Φ|²/dτ'")
  (statement := /-- Define $s.\mathrm{dualNormTimeDerivative} = 2\operatorname{Re}(\bar{\Phi}\,s.\mathrm{dPhi})$. -/)]
def CoupledDualGrassmannianState.dualNormTimeDerivative
    (s : CoupledDualGrassmannianState) : ℝ :=
  2 * (starRingEnd ℂ s.phi * s.dPhi).re

/-- Rate of change of the total coupled Grassmannian probability density:
$\frac{d}{d\tau'}\bigl(|\Psi|^2 + |\Phi|^2\bigr) = 2\operatorname{Re}\bigl(\bar{\Psi}\frac{d\Psi}{d\tau'} + \bar{\Phi}\frac{d\Phi}{d\tau'}\bigr)$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 502–503). -/
@[blueprint "def:signals-ddf-coupled-total-norm-deriv"
  (title := "Total coupled Dual-Grassmannian probability rate d(|Ψ|² + |Φ|²)/dτ'")
  (statement := /-- Define $s.\mathrm{totalNormTimeDerivative}
    = 2\bigl(\operatorname{Re}(\bar{\Psi}\,s.\mathrm{dPsi}) + \operatorname{Re}(\bar{\Phi}\,s.\mathrm{dPhi})\bigr)$. -/)]
def CoupledDualGrassmannianState.totalNormTimeDerivative
    (s : CoupledDualGrassmannianState) : ℝ :=
  2 * ((starRingEnd ℂ s.psi * s.dPsi).re + (starRingEnd ℂ s.phi * s.dPhi).re)

/-- Chiral Josephson Schubert tunneling current
$J_{\mathrm{Josephson}}(\Psi, \Phi, \lambda) = 2\operatorname{Im}\bigl(\bar{\Psi}\,\lambda\,\Phi\bigr)$
exchanged between the primary 2-plane $\mathbf{Z} \in Gr_{\mathbb{C}}(2,4)$ and its orthogonal
complement $\mathbf{Z}^\perp \in Gr_{\mathbb{C}}(2,4)^\vee$. -/
@[blueprint "def:signals-ddf-josephson-schubert-current"
  (title := "Chiral Josephson Schubert tunneling current 2 Im(Ψ̄ λ Φ) between Z and Z⊥")
  (statement := /-- Define $s.\mathrm{josephsonSchubertCurrent}
    = 2\operatorname{Im}\bigl(\bar{\Psi}\,(\lambda_{\mathrm{re}} + i\lambda_{\mathrm{im}})\,\Phi\bigr)$. -/)]
def CoupledDualGrassmannianState.josephsonSchubertCurrent
    (s : CoupledDualGrassmannianState) : ℝ :=
  let lam : ℂ := ⟨s.lam_re, s.lam_im⟩
  2 * (starRingEnd ℂ s.psi * (lam * s.phi)).im

/-- **Symplectic Norm Balance, Chiral Josephson Tunneling Cancellation, & Unitary Conservation in the Coupled Dual-Grassmannian `iGPE`**:
For any `s : CoupledDualGrassmannianState`:
1. **Primary Branch Continuity with Josephson Tunneling**:
   $\frac{d}{d\tau'}|\Psi|^2 = 2\,V_{\mathrm{im}}\,|\Psi|^2 + J_{\mathrm{Josephson}}(\Psi, \Phi, \lambda)$,
2. **Dual Branch Continuity with Opposite Josephson Tunneling**:
   $\frac{d}{d\tau'}|\Phi|^2 = 2\,V_{\mathrm{im}}\,|\Phi|^2 - J_{\mathrm{Josephson}}(\Psi, \Phi, \lambda)$,
3. **Exact Non-Hermitian Symplectic Norm Balance (`igpe_norm_balance_law`)**:
   All real kinetic, Fubini–Study curvature, nonlinear self-interaction, and Hermitian
   Schubert cross-coupling ($\pm J_{\mathrm{Josephson}}$) terms cancel identically:
   $$\frac{d}{d\tau'}\bigl(|\Psi|^2 + |\Phi|^2\bigr) = 2\,V_{\mathrm{im}}\,\bigl(|\Psi|^2 + |\Phi|^2\bigr),$$
4. **Unitary Symplectic Conservation in the Hermitian Limit (`igpe_unitary_conservation`)**:
   When $V_{\mathrm{im}} = 0$, $\frac{d}{d\tau'}\bigl(|\Psi|^2 + |\Phi|^2\bigr) = 0$. -/
@[blueprint "thm:signals-ddf-grassmannian-igpe-norm-balance-and-josephson"
  (title := "Coupled Dual-Grassmannian iGPE symplectic norm balance law, chiral Josephson cancellation, and unitary conservation")
  (statement := /-- For any \texttt{s : CoupledDualGrassmannianState}:
    (1) $s.\mathrm{primaryNormTimeDerivative} = 2\,s.v_{\mathrm{im}}\,|\Psi|^2 + s.\mathrm{josephsonSchubertCurrent}$,
    (2) $s.\mathrm{dualNormTimeDerivative} = 2\,s.v_{\mathrm{im}}\,|\Phi|^2 - s.\mathrm{josephsonSchubertCurrent}$,
    (3) $s.\mathrm{totalNormTimeDerivative} = 2\,s.v_{\mathrm{im}}\,(|\Psi|^2 + |\Phi|^2)$, and
    (4) if $s.v_{\mathrm{im}} = 0$, then $s.\mathrm{totalNormTimeDerivative} = 0$. -/)
  (proof := /-- Destructure $\Psi = \langle\psi_r,\psi_i\rangle$ and $\Phi = \langle\phi_r,\phi_i\rangle$,
    expand complex multiplication and conjugation, and close by `ring`. -/)]
theorem grassmannian_igpe_norm_balance_and_josephson_identities
    (s : CoupledDualGrassmannianState) :
    s.primaryNormTimeDerivative =
      2 * s.v_im * Complex.normSq s.psi + s.josephsonSchubertCurrent ∧
    s.dualNormTimeDerivative =
      2 * s.v_im * Complex.normSq s.phi - s.josephsonSchubertCurrent ∧
    s.totalNormTimeDerivative =
      2 * s.v_im * (Complex.normSq s.psi + Complex.normSq s.phi) ∧
    (s.v_im = 0 → s.totalNormTimeDerivative = 0) := by
  have h_prim :
      s.primaryNormTimeDerivative =
        2 * s.v_im * Complex.normSq s.psi + s.josephsonSchubertCurrent := by
    dsimp [CoupledDualGrassmannianState.primaryNormTimeDerivative,
      CoupledDualGrassmannianState.dPsi,
      CoupledDualGrassmannianState.josephsonSchubertCurrent, Complex.normSq]
    rcases s.psi with ⟨psi_r, psi_i⟩
    rcases s.phi with ⟨phi_r, phi_i⟩
    simp [Complex.mul_re, Complex.mul_im, Complex.add_re, Complex.add_im,
      Complex.I_re, Complex.I_im, Complex.neg_re]
    ring
  have h_dual :
      s.dualNormTimeDerivative =
        2 * s.v_im * Complex.normSq s.phi - s.josephsonSchubertCurrent := by
    dsimp [CoupledDualGrassmannianState.dualNormTimeDerivative,
      CoupledDualGrassmannianState.dPhi,
      CoupledDualGrassmannianState.josephsonSchubertCurrent, Complex.normSq]
    rcases s.psi with ⟨psi_r, psi_i⟩
    rcases s.phi with ⟨phi_r, phi_i⟩
    simp [Complex.mul_re, Complex.mul_im, Complex.add_re, Complex.add_im,
      Complex.I_re, Complex.I_im, Complex.neg_re]
    ring
  have h_tot :
      s.totalNormTimeDerivative =
        2 * s.v_im * (Complex.normSq s.psi + Complex.normSq s.phi) := by
    have h_sum :
        s.totalNormTimeDerivative =
          s.primaryNormTimeDerivative + s.dualNormTimeDerivative := by
      unfold CoupledDualGrassmannianState.totalNormTimeDerivative
        CoupledDualGrassmannianState.primaryNormTimeDerivative
        CoupledDualGrassmannianState.dualNormTimeDerivative
      ring
    rw [h_sum, h_prim, h_dual]
    ring
  refine ⟨h_prim, h_dual, h_tot, ?_⟩
  intro h_vim
  rw [h_tot, h_vim]
  ring

/-- Einstein–Kähler Fubini–Study scalar curvature $R_{\mathrm{Gr}}(k, n) = n k (n - k)$
of the complex Grassmannian $Gr_{\mathbb{C}}(k, n)$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, line 201:
$R_{\mathrm{Gr}}(2, 4) = 4 \cdot 2 \cdot 2 = 16$). -/
@[blueprint "def:signals-ddf-grassmannian-scalar-curvature"
  (title := "Einstein-Kähler scalar curvature R_Gr(k, n) = n k (n - k) of Gr_C(k, n)")
  (statement := /-- Define $\operatorname{grassmannianEinsteinKahlerScalarCurvature}(k, n) = n k (n - k)$. -/)]
def grassmannianEinsteinKahlerScalarCurvature (k n : ℕ) : ℕ :=
  n * k * (n - k)

/-- Dispersion relation squared $\hbar^2 \omega^2(\mathbf{k}, W)$ for Bogoliubov modes on $Gr_{\mathbb{C}}(2,4)$:
$$\hbar^2 \omega^2(\mathbf{k}, W) = \left(\mathcal{E}_{\mathrm{kin}}(\mathbf{k}, W) + \frac{\hbar^2}{\mathcal{M}}\right)\left(\mathcal{E}_{\mathrm{kin}}(\mathbf{k}, W) + \frac{\hbar^2}{\mathcal{M}} + 2\,g\,\det(I_2 + W W^\dagger)^{-w}\rho_0\right)$$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 204, 398–402). -/
@[blueprint "def:signals-ddf-grassmannian-bogoliubov-omega-sq"
  (title := "Complex Grassmannian Bogoliubov dispersion squared ℏ² ω²(k, W) on Gr_C(2,4)")
  (statement := /-- Define $\operatorname{grassmannianBogoliubovOmegaSq}(p, W, K, \rho_0)
    = (\mathcal{E}_{\mathrm{kin}} + \hbar^2/\mathcal{M})(\mathcal{E}_{\mathrm{kin}} + \hbar^2/\mathcal{M} + 2 g_{\mathrm{eff}}\rho_0)$. -/)]
noncomputable def grassmannianBogoliubovOmegaSq
    (p : GrassmannianGPEParams) (W K : Matrix (Fin 2) (Fin 2) ℂ) (rho0 : ℝ) : ℝ :=
  let e_kin := (p.hbar ^ 2 / (2 * p.mass)) * fubiniStudyKineticNorm W K
  let curvature_shift := p.hbar ^ 2 / p.mass
  let g_eff := p.g_coupling * ((kahlerDetFactor W) ^ (-p.modular_weight))
  (e_kin + curvature_shift) * (e_kin + curvature_shift + 2 * g_eff * rho0)

/-- Predicate identifying the Tachyonic / Shear-Fracture instability regime on $Gr_{\mathbb{C}}(2,4)$
where $\hbar^2\omega^2(\mathbf{k}, W) < 0$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 406–407). -/
@[blueprint "def:signals-ddf-is-shear-fracture-unstable"
  (title := "Tachyonic / vacuum shear-fracture instability predicate on Gr_C(2,4)")
  (statement := /-- Define $\operatorname{IsShearFractureUnstable}(p, W, K, \rho_0)
    \iff \operatorname{grassmannianBogoliubovOmegaSq}(p, W, K, \rho_0) < 0$. -/)]
def IsShearFractureUnstable
    (p : GrassmannianGPEParams) (W K : Matrix (Fin 2) (Fin 2) ℂ) (rho0 : ℝ) : Prop :=
  grassmannianBogoliubovOmegaSq p W K rho0 < 0

/-- Isotropic emergent Proca photon mass squared
$$m_{\gamma,\mathrm{eff}}^2 = \frac{2\hbar^2}{\mathcal{M} c^4}\bigl(|g_{\mathrm{eff}}\rho_0| + |\lambda|\sqrt{\rho_0\rho_{\mathrm{dual}}}\bigr)$$
generated by the Stueckelberg–Higgs pullback of the coupled Dual-Grassmannian `iGPE`
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 441–444). -/
@[blueprint "def:signals-ddf-grassmannian-proca-mass-sq"
  (title := "Emergent Proca photon mass squared m_γ,eff² from Dual-Grassmannian iGPE")
  (statement := /-- Define $\operatorname{grassmannianProcaMassSq}(\hbar, \mathcal{M}, c, g_{\mathrm{eff}}\rho_0, |\lambda|, \rho_0, \rho_{\mathrm{dual}})
    = \frac{2\hbar^2}{\mathcal{M}c^4}\bigl(|g_{\mathrm{eff}}\rho_0| + |\lambda|\sqrt{\rho_0\rho_{\mathrm{dual}}}\bigr)$. -/)]
noncomputable def grassmannianProcaMassSq
    (hbar mass c g_eff_rho0 lambda_abs rho0 rho_dual : ℝ) : ℝ :=
  (2 * hbar ^ 2 / (mass * c ^ 4)) *
    (|g_eff_rho0| + lambda_abs * Real.sqrt (rho0 * rho_dual))

/-- Critical Deborah number fracture ratio
$$\frac{\mathrm{De}}{\mathrm{De}_c} = \frac{\max\bigl(0, -2\operatorname{Re}(g_{\mathrm{eff}}\rho_0)\bigr) + |\operatorname{Im}(V_{\mathrm{ext}})|}{\frac{\hbar^2}{\mathcal{M}} + \mathcal{E}_{\mathrm{kin}}(\mathbf{k}, W) + |\lambda|}$$
comparing destabilizing attractive/evanescent shear against the Einstein–Kähler curvature
and Schubert stabilization gap $\Delta_R = \frac{\hbar^2}{\mathcal{M}} + \mathcal{E}_{\mathrm{kin}} + |\lambda|$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 459–461). -/
@[blueprint "def:signals-ddf-grassmannian-deborah-fracture-ratio"
  (title := "Critical Deborah vacuum shear-fracture ratio De / De_c on Gr_C(2,4)")
  (statement := /-- Define $\operatorname{grassmannianDeborahFractureRatio}(\hbar, \mathcal{M}, \mathcal{E}_{\mathrm{kin}}, |\lambda|, \operatorname{Re}(g_{\mathrm{eff}}\rho_0), \operatorname{Im}(V_{\mathrm{ext}}))
    = \frac{\max(0, -2\operatorname{Re}(g_{\mathrm{eff}}\rho_0)) + |\operatorname{Im}(V_{\mathrm{ext}})|}{\hbar^2/\mathcal{M} + \mathcal{E}_{\mathrm{kin}} + |\lambda|}$. -/)]
noncomputable def grassmannianDeborahFractureRatio
    (hbar mass e_kin lambda_abs re_g_eff_rho0 im_v_ext : ℝ) : ℝ :=
  (max 0 (-2 * re_g_eff_rho0) + |im_v_ext|) /
    (hbar ^ 2 / mass + e_kin + lambda_abs)

/-- **Complex Grassmannian Bogoliubov Dispersion, Emergent Proca Mass, & Critical Deborah Shear-Fracture Equivalence Theorem**:
1. **Einstein–Kähler Scalar Curvature of $Gr_{\mathbb{C}}(2,4)$**:
   $\operatorname{grassmannianEinsteinKahlerScalarCurvature}(2, 4) = 16$,
2. **Causal Repulsive Stability ($\mathrm{De}/\mathrm{De}_c = 0 < 1 \implies \hbar^2\omega^2 > 0$)**:
   When $\hbar > 0, \mathcal{M} > 0, g \ge 0, \rho_0 \ge 0$ and $\operatorname{fubiniStudyKineticNorm}(W, K) \ge 0$,
   $\operatorname{grassmannianBogoliubovOmegaSq}(p, W, K, \rho_0) > 0$ and
   $\operatorname{grassmannianDeborahFractureRatio}(\hbar, \mathcal{M}, \mathcal{E}_{\mathrm{kin}}, |\lambda|, g_{\mathrm{eff}}\rho_0, 0) = 0$,
3. **Exact Equivalence Between Tachyonic Dispersion ($\hbar^2\omega^2 < 0$) and Supercritical Deborah Ratio ($\mathrm{De}/\mathrm{De}_c > 1$)**:
   For $\hbar > 0, \mathcal{M} > 0, \operatorname{fubiniStudyKineticNorm}(W, K) \ge 0$ in the uncoupled Hermitian
   limit ($|\lambda| = 0, \operatorname{Im}(V_{\mathrm{ext}}) = 0$), let
   $\mathcal{E}_{\mathrm{kin}} = \frac{\hbar^2}{2\mathcal{M}}\operatorname{fubiniStudyKineticNorm}(W, K)$ and
   $g_{\mathrm{eff}} = g\,\det(I_2 + W W^\dagger)^{-w}$. Then:
   $$\operatorname{IsShearFractureUnstable}(p, W, K, \rho_0) \iff
   1 < \operatorname{grassmannianDeborahFractureRatio}(\hbar, \mathcal{M}, \mathcal{E}_{\mathrm{kin}}, 0, g_{\mathrm{eff}}\rho_0, 0),$$
4. **Nonnegativity & Schubert Enhancement of the Emergent Proca Mass**:
   For $\hbar > 0, \mathcal{M} > 0, c > 0, \rho_0 > 0, \rho_{\mathrm{dual}} > 0, |\lambda| > 0$,
   $0 < \operatorname{grassmannianProcaMassSq}(\hbar, \mathcal{M}, c, g_{\mathrm{eff}}\rho_0, |\lambda|, \rho_0, \rho_{\mathrm{dual}})$. -/
@[blueprint "thm:signals-ddf-grassmannian-bogoliubov-proca-deborah-identities"
  (title := "Complex Grassmannian Bogoliubov stability, emergent Proca mass positivity, and De / De_c > 1 shear-fracture equivalence")
  (statement := /-- For \texttt{p : GrassmannianGPEParams} with $0 < p.\hbar$, $0 < p.\mathrm{mass}$,
    and $0 \le \operatorname{fubiniStudyKineticNorm}(W, K)$:
    (1) $\operatorname{grassmannianEinsteinKahlerScalarCurvature}(2, 4) = 16$,
    (2) if $0 \le p.\mathrm{g\_coupling}$ and $0 \le \rho_0$, then $0 < \operatorname{grassmannianBogoliubovOmegaSq}(p, W, K, \rho_0)$,
    (3) $\operatorname{IsShearFractureUnstable}(p, W, K, \rho_0) \iff
    1 < \operatorname{grassmannianDeborahFractureRatio}(p.\hbar, p.\mathrm{mass}, \mathcal{E}_{\mathrm{kin}}, 0, g_{\mathrm{eff}}\rho_0, 0)$, and
    (4) if $0 < c, 0 < \rho_0, 0 < \rho_{\mathrm{dual}}, 0 < |\lambda|$, then $0 < \operatorname{grassmannianProcaMassSq}(p.\hbar, p.\mathrm{mass}, c, g_{\mathrm{eff}}\rho_0, |\lambda|, \rho_0, \rho_{\mathrm{dual}})$. -/)
  (proof := /-- Use `kahlerDetFactor_eq_pluckerNormSq_and_ge_one` ($1 \le \operatorname{kahlerDetFactor}(W)$)
    and `Real.rpow_pos_of_pos` for $g_{\mathrm{eff}}$, and prove the $\mathrm{De}/\mathrm{De}_c > 1$
    equivalence by case analysis on $-2 g_{\mathrm{eff}}\rho_0 \le 0$ vs. $> 0$ over $\Delta_R = \hbar^2/\mathcal{M} + \mathcal{E}_{\mathrm{kin}} > 0$. -/)]
theorem grassmannian_bogoliubov_proca_and_deborah_fracture_identities
    (p : GrassmannianGPEParams) (W K : Matrix (Fin 2) (Fin 2) ℂ)
    (rho0 rho_dual c lambda_abs : ℝ)
    (hhbar : 0 < p.hbar) (hmass : 0 < p.mass)
    (h_kin_nonneg : 0 ≤ fubiniStudyKineticNorm W K)
    (hc : 0 < c) (hrho0 : 0 < rho0) (hrho_dual : 0 < rho_dual)
    (hlam : 0 < lambda_abs) :
    let e_kin := (p.hbar ^ 2 / (2 * p.mass)) * fubiniStudyKineticNorm W K
    let g_eff := p.g_coupling * ((kahlerDetFactor W) ^ (-p.modular_weight))
    grassmannianEinsteinKahlerScalarCurvature 2 4 = 16 ∧
      (0 ≤ p.g_coupling → 0 < grassmannianBogoliubovOmegaSq p W K rho0) ∧
      (IsShearFractureUnstable p W K rho0 ↔
        1 < grassmannianDeborahFractureRatio p.hbar p.mass e_kin 0 (g_eff * rho0) 0) ∧
      0 < grassmannianProcaMassSq p.hbar p.mass c (g_eff * rho0) lambda_abs rho0 rho_dual := by
  intro e_kin g_eff
  have h_curv_pos : 0 < p.hbar ^ 2 / p.mass := div_pos (pow_pos hhbar 2) hmass
  have h_ekin_nonneg : 0 ≤ e_kin := by
    dsimp [e_kin]
    positivity
  have h_gap_pos : 0 < e_kin + p.hbar ^ 2 / p.mass := by linarith
  have h_gap_pos' : 0 < p.hbar ^ 2 / p.mass + e_kin + 0 := by linarith
  have h_kahler_ge : 1 ≤ kahlerDetFactor W :=
    (kahlerDetFactor_eq_pluckerNormSq_and_ge_one W K).2.2.2.1
  have h_kahler_pos : 0 < kahlerDetFactor W := lt_of_lt_of_le zero_lt_one h_kahler_ge
  have h_rpow_pos : 0 < (kahlerDetFactor W) ^ (-p.modular_weight) :=
    Real.rpow_pos_of_pos h_kahler_pos (-p.modular_weight)
  have h_stable : 0 ≤ p.g_coupling → 0 < grassmannianBogoliubovOmegaSq p W K rho0 := by
    intro hg_nonneg
    unfold grassmannianBogoliubovOmegaSq
    have h_geff_nonneg : 0 ≤ g_eff * rho0 := by
      dsimp [g_eff]
      positivity
    have h_second_pos : 0 < e_kin + p.hbar ^ 2 / p.mass + 2 * g_eff * rho0 := by linarith
    exact mul_pos h_gap_pos h_second_pos
  have h_frac_iff :
      IsShearFractureUnstable p W K rho0 ↔
        1 < grassmannianDeborahFractureRatio p.hbar p.mass e_kin 0 (g_eff * rho0) 0 := by
    unfold IsShearFractureUnstable grassmannianBogoliubovOmegaSq
      grassmannianDeborahFractureRatio
    rw [abs_zero, add_zero, one_lt_div h_gap_pos']
    change (e_kin + p.hbar ^ 2 / p.mass) *
        (e_kin + p.hbar ^ 2 / p.mass + 2 * g_eff * rho0) < 0 ↔
      p.hbar ^ 2 / p.mass + e_kin + 0 < max 0 (-2 * (g_eff * rho0))
    constructor
    · intro h_prod_neg
      have h_neg : e_kin + p.hbar ^ 2 / p.mass + 2 * g_eff * rho0 < 0 := by
        by_contra h_nonneg
        have h_nonneg' : 0 ≤ e_kin + p.hbar ^ 2 / p.mass + 2 * g_eff * rho0 :=
          le_of_not_gt h_nonneg
        have h_prod_nonneg :
            0 ≤ (e_kin + p.hbar ^ 2 / p.mass) *
              (e_kin + p.hbar ^ 2 / p.mass + 2 * g_eff * rho0) :=
          mul_nonneg (le_of_lt h_gap_pos) h_nonneg'
        linarith
      have h_pos_neg : 0 < -2 * (g_eff * rho0) := by linarith
      rw [max_eq_right (le_of_lt h_pos_neg)]
      linarith
    · intro h_max
      have h_neg : e_kin + p.hbar ^ 2 / p.mass + 2 * g_eff * rho0 < 0 := by
        by_cases h_le : -2 * (g_eff * rho0) ≤ 0
        · rw [max_eq_left h_le] at h_max
          linarith
        · have h_gt : 0 < -2 * (g_eff * rho0) := lt_of_not_ge h_le
          rw [max_eq_right (le_of_lt h_gt)] at h_max
          linarith
      exact mul_neg_of_pos_of_neg h_gap_pos h_neg
  have h_proca_pos :
      0 < grassmannianProcaMassSq p.hbar p.mass c (g_eff * rho0) lambda_abs rho0 rho_dual := by
    unfold grassmannianProcaMassSq
    have h_abs_nonneg : 0 ≤ |g_eff * rho0| := abs_nonneg _
    have h_sqrt_pos : 0 < Real.sqrt (rho0 * rho_dual) :=
      Real.sqrt_pos.mpr (mul_pos hrho0 hrho_dual)
    have h_lam_term : 0 < lambda_abs * Real.sqrt (rho0 * rho_dual) :=
      mul_pos hlam h_sqrt_pos
    have h_bracket : 0 < |g_eff * rho0| + lambda_abs * Real.sqrt (rho0 * rho_dual) := by
      linarith
    have h_pref : 0 < 2 * p.hbar ^ 2 / (p.mass * c ^ 4) := by positivity
    exact mul_pos h_pref h_bracket
  exact ⟨rfl, h_stable, h_frac_iff, h_proca_pos⟩

/-- Hydrodynamic Madelung state in homogeneous Plücker coordinates $p \in \mathbb{C}^6$
on the Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 1279–1289). -/
@[blueprint "def:signals-ddf-plucker-madelung-state"
  (title := "Homogeneous Plücker Madelung hydrodynamic state on Q_4 ⊂ P^5(C)")
  (statement := /-- Records a Plücker 6-vector $p \in \mathbb{C}^6$ on the Klein quadric,
    primary condensate density $\rho(p,\bar{p},\tau)$, dual condensate density $\rho_{\mathrm{dual}}(\tilde{p},\bar{\tilde{p}},\tau)$,
    real/imaginary action phases $(S_R, S_I)$, dual phase $S_{\mathrm{dual}}$, contracted kinetic
    energy $\frac{1}{\mathcal{M}}\mathcal{H}_{I\bar{J}}V^I\bar{V}^{\bar{J}}$, and projected amplitude
    Laplacian $\mathcal{H}^{I\bar{J}}\partial_I\bar{\partial}_{\bar{J}}\sqrt{\rho}$. -/)]
structure PluckerMadelungState where
  p : PluckerVec
  on_quadric : OnKleinQuadric p
  rho : ℝ
  rho_dual : ℝ
  s_real : ℝ
  s_imag : ℝ
  s_dual : ℝ
  kinetic_vel_sq : ℝ
  projected_hessian_sqrt_rho : ℝ

/-- The Plücker Bohmian Quantum Potential
$$Q_{\mathrm{Pl\ddot{u}cker}}(\rho) = -\frac{\hbar^2}{2\mathcal{M}\sqrt{\rho}}\,\mathcal{H}^{I\bar{J}}\frac{\partial^2\sqrt{\rho}}{\partial p^I \partial\bar{p}^{\bar{J}}}$$
on the Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 1185, 1292–1293). -/
@[blueprint "def:signals-ddf-plucker-quantum-potential"
  (title := "Plücker Bohmian quantum potential Q_Plücker(ρ) = -(ℏ² / 2ℳ√ρ) H^{I J̄} ∂_I ∂̄_{J̄} √ρ")
  (statement := /-- Define $\operatorname{pluckerQuantumPotential}(\hbar, \mathcal{M}, s)
    = -\frac{\hbar^2}{2\mathcal{M}\sqrt{s.\rho}}\,s.\mathrm{projected\_hessian\_sqrt\_rho}$. -/)]
noncomputable def pluckerQuantumPotential
    (hbar mass : ℝ) (s : PluckerMadelungState) : ℝ :=
  - (hbar ^ 2 / (2 * mass * Real.sqrt s.rho)) * s.projected_hessian_sqrt_rho

/-- Dual Schubert-incidence Josephson coupling potential
$$\Lambda_{\mathrm{dual}}(p, \tilde{p}) = \sqrt{\frac{\rho_{\mathrm{dual}}(\tilde{p})}{\rho(p)}}\bigl(\lambda_{\mathrm{re}}\cos\Delta\theta - \lambda_{\mathrm{im}}\sin\Delta\theta\bigr), \qquad \Delta\theta = \frac{S_{\mathrm{dual}} - S_R}{\hbar}$$
in the Plücker Quantum Hamilton–Jacobi equation
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 1188, 1296–1299). -/
@[blueprint "def:signals-ddf-dual-josephson-potential"
  (title := "Dual Schubert-incidence Josephson potential Λ_dual(p, p̃) in Plücker QHJ")
  (statement := /-- Define $\operatorname{dualJosephsonPotential}(\lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, \hbar, s)
    = \sqrt{s.\rho_{\mathrm{dual}}/s.\rho}\,\bigl(\lambda_{\mathrm{re}}\cos((s.s_{\mathrm{dual}}-s.s_{\mathrm{real}})/\hbar)
    - \lambda_{\mathrm{im}}\sin((s.s_{\mathrm{dual}}-s.s_{\mathrm{real}})/\hbar)\bigr)$. -/)]
noncomputable def dualJosephsonPotential
    (lambda_re lambda_im hbar : ℝ) (s : PluckerMadelungState) : ℝ :=
  let delta_phase := (s.s_dual - s.s_real) / hbar
  let amp_ratio := Real.sqrt (s.rho_dual / s.rho)
  amp_ratio * (lambda_re * Real.cos delta_phase - lambda_im * Real.sin delta_phase)

/-- Right-hand side of the Plücker Quantum Hamilton–Jacobi (QHJ) equation ($-\partial_\tau S_R$):
$$\frac{1}{\mathcal{M}}\mathcal{H}_{I\bar{J}}V^I\bar{V}^{\bar{J}} + \operatorname{Re}\bigl(V_{\mathrm{ext}}(p)\bigr) + g\left(\frac{|p_0|^2}{\|p\|^2}\right)^w \rho + Q_{\mathrm{Pl\ddot{u}cker}}(\rho) + \Lambda_{\mathrm{dual}}(p, \tilde{p})$$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 1179, 1302–1308). -/
@[blueprint "def:signals-ddf-plucker-hamilton-jacobi-rhs"
  (title := "Plücker Quantum Hamilton-Jacobi (QHJ) right-hand side (-∂_τ S_R)")
  (statement := /-- Define $\operatorname{pluckerHamiltonJacobiRHS}(\hbar, \mathcal{M}, g, w, V_{\mathrm{ext,re}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s)
    = s.\mathrm{kinetic\_vel\_sq} + V_{\mathrm{ext,re}} + g(|p_0|^2/\|p\|^2)^w s.\rho + Q_{\mathrm{Pl\ddot{u}cker}} + \Lambda_{\mathrm{dual}}$. -/)]
noncomputable def pluckerHamiltonJacobiRHS
    (hbar mass g w v_ext_re lambda_re lambda_im : ℝ) (s : PluckerMadelungState) : ℝ :=
  let mod_factor := (Complex.normSq (s.p 0) / pluckerNormSq s.p) ^ w
  let contact_term := g * mod_factor * s.rho
  let q_bohm := pluckerQuantumPotential hbar mass s
  let q_dual := dualJosephsonPotential lambda_re lambda_im hbar s
  s.kinetic_vel_sq + v_ext_re + contact_term + q_bohm + q_dual

/-- Full Plücker Quantum Hamilton–Jacobi (QHJ) residual
$$\mathcal{R}_{\mathrm{QHJ}}^{\mathrm{Pl\ddot{u}cker}} = \partial_\tau S_R + \operatorname{pluckerHamiltonJacobiRHS}(\hbar, \mathcal{M}, g, w, V_{\mathrm{ext,re}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s).$$ -/
@[blueprint "def:signals-ddf-plucker-hamilton-jacobi-residual"
  (title := "Plücker Quantum Hamilton-Jacobi (QHJ) PDE residual ∂_τ S_R + H_QHJ^Plücker")
  (statement := /-- Define $\operatorname{pluckerHamiltonJacobiResidual}(\partial_\tau S_R, \hbar, \mathcal{M}, g, w, V_{\mathrm{ext,re}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s)
    = \partial_\tau S_R + \operatorname{pluckerHamiltonJacobiRHS}(\hbar, \mathcal{M}, g, w, V_{\mathrm{ext,re}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s)$. -/)]
noncomputable def pluckerHamiltonJacobiResidual
    (dtau_s_real hbar mass g w v_ext_re lambda_re lambda_im : ℝ)
    (s : PluckerMadelungState) : ℝ :=
  dtau_s_real + pluckerHamiltonJacobiRHS hbar mass g w v_ext_re lambda_re lambda_im s

/-- **Plücker Inverse Gross–Pitaevskii (`iGPE`) Potential Reconstruction on $\mathcal{Q}_4$**:
Reconstructs the real external potential $\operatorname{Re}\bigl(V_{\mathrm{ext}}(p)\bigr)$ on the
complex Grassmannian $Gr_{\mathbb{C}}(2,4)$ from the Plücker Madelung state $s$ and phase rate $\partial_\tau S_R$:
$$V_{\mathrm{ext,re}}^{\mathrm{rec}}(p) = -\partial_\tau S_R - \frac{1}{\mathcal{M}}\mathcal{H}_{I\bar{J}}V^I\bar{V}^{\bar{J}} - g\left(\frac{|p_0|^2}{\|p\|^2}\right)^w \rho - Q_{\mathrm{Pl\ddot{u}cker}}(\rho) - \Lambda_{\mathrm{dual}}(p, \tilde{p}).$$ -/
@[blueprint "def:signals-ddf-plucker-inverse-potential-reconstruction"
  (title := "Homogeneous Plücker inverse GPE (iGPE) potential reconstruction on Q_4")
  (statement := /-- Define $\operatorname{pluckerInversePotentialReconstruction}(\partial_\tau S_R, \hbar, \mathcal{M}, g, w, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s)
    = -\partial_\tau S_R - s.\mathrm{kinetic\_vel\_sq} - g(|p_0|^2/\|p\|^2)^w s.\rho - Q_{\mathrm{Pl\ddot{u}cker}} - \Lambda_{\mathrm{dual}}$. -/)]
noncomputable def pluckerInversePotentialReconstruction
    (dtau_s_real hbar mass g w lambda_re lambda_im : ℝ) (s : PluckerMadelungState) : ℝ :=
  let mod_factor := (Complex.normSq (s.p 0) / pluckerNormSq s.p) ^ w
  let contact_term := g * mod_factor * s.rho
  let q_bohm := pluckerQuantumPotential hbar mass s
  let q_dual := dualJosephsonPotential lambda_re lambda_im hbar s
  0 - dtau_s_real - s.kinetic_vel_sq - contact_term - q_bohm - q_dual

/-- Non-Hermitian + chiral Josephson source term on the right-hand side of the
Plücker continuity equation:
$$\Gamma_{\mathrm{Pl\ddot{u}cker}}(p, \tilde{p}) = \frac{2}{\hbar}\operatorname{Im}\bigl(V_{\mathrm{ext}}(p)\bigr)\,\rho + \frac{2}{\hbar}\sqrt{\rho\,\rho_{\mathrm{dual}}(\tilde{p})}\,\bigl(\lambda_{\mathrm{re}}\sin\Delta\theta + \lambda_{\mathrm{im}}\cos\Delta\theta\bigr)$$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, line 1173). -/
@[blueprint "def:signals-ddf-plucker-continuity-source-rhs"
  (title := "Plücker continuity equation non-Hermitian and chiral Josephson source RHS")
  (statement := /-- Define $\operatorname{pluckerContinuitySourceRHS}(\hbar, V_{\mathrm{ext,im}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s)
    = \frac{2}{\hbar}V_{\mathrm{ext,im}}s.\rho + \frac{2}{\hbar}\sqrt{s.\rho\,s.\rho_{\mathrm{dual}}}\bigl(\lambda_{\mathrm{re}}\sin\Delta\theta + \lambda_{\mathrm{im}}\cos\Delta\theta\bigr)$. -/)]
noncomputable def pluckerContinuitySourceRHS
    (hbar v_ext_im lambda_re lambda_im : ℝ) (s : PluckerMadelungState) : ℝ :=
  let delta_phase := (s.s_dual - s.s_real) / hbar
  (2 / hbar) * v_ext_im * s.rho +
    (2 / hbar) * Real.sqrt (s.rho * s.rho_dual) *
      (lambda_re * Real.sin delta_phase + lambda_im * Real.cos delta_phase)

/-- Algebraic dictionary between the Plücker Bohmian quantum potential $Q_{\mathrm{Pl\ddot{u}cker}}(p, \bar{p})$
and the self-dual Weyl curvature spinor projection $W_{\mathrm{Weyl}}(x) = \operatorname{Re}\bigl(\Psi_{ABCD}(x)\lambda^A\lambda^B\lambda^C\lambda^D / \langle\lambda\iota\rangle^4\bigr)$
plus $\frac{1}{24}R_{4\mathrm{D}}(x)$ under the Penrose incidence transform:
$$\frac{2\mathcal{M}}{\hbar^2}Q_{\mathrm{Pl\ddot{u}cker}}(p, \bar{p}) = W_{\mathrm{Weyl}}(x) + \frac{1}{24}R_{4\mathrm{D}}(x)$$
(`Gemini_Grassmannian-Gross-Pitaevskii-Equation-Formulation_20261103-1045.md`, lines 1353–1361). -/
@[blueprint "def:signals-ddf-plucker-bohm-weyl-curvature-bridge"
  (title := "Penrose incidence dictionary reconstructing Weyl curvature from Q_Plücker")
  (statement := /-- Given $\hbar, \mathcal{M}$, $s : \mathrm{PluckerMadelungState}$, and 4D scalar curvature $R_{4\mathrm{D}}$,
    define the reconstructed self-dual Weyl curvature projection
    $\operatorname{reconstructWeylFromPluckerBohm}(\hbar, \mathcal{M}, R_{4\mathrm{D}}, s)
    = \frac{2\mathcal{M}}{\hbar^2}\operatorname{pluckerQuantumPotential}(\hbar, \mathcal{M}, s) - \frac{1}{24}R_{4\mathrm{D}}$. -/)]
noncomputable def reconstructWeylFromPluckerBohm
    (hbar mass scalarCurvature4D : ℝ) (s : PluckerMadelungState) : ℝ :=
  (2 * mass / hbar ^ 2) * pluckerQuantumPotential hbar mass s -
    (1 / 24 : ℝ) * scalarCurvature4D

/-- **Master Theorem for Homogeneous Plücker Madelung QHJ, Plücker `iGPE` Potential Inversion, Chiral Josephson Phase-Slip Duality, & Self-Dual Weyl Curvature Reconstruction**:
For any `s : PluckerMadelungState` with $\hbar \neq 0$ and $\mathcal{M} \neq 0$:
1. **Exact Plücker `iGPE` Potential Reconstruction**:
   Substituting $V_{\mathrm{ext,re}}^{\mathrm{rec}} = \operatorname{pluckerInversePotentialReconstruction}(\partial_\tau S_R, \hbar, \mathcal{M}, g, w, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s)$
   into `pluckerHamiltonJacobiResidual` yields $0$ identically,
2. **Phase-Locked Hermitian Regime ($S_{\mathrm{dual}} = S_R, \lambda_{\mathrm{im}} = 0, V_{\mathrm{ext,im}} = 0$)**:
   - The Plücker continuity source vanishes identically:
     $\operatorname{pluckerContinuitySourceRHS}(\hbar, 0, \lambda_{\mathrm{re}}, 0, s) = 0$,
   - The dual Josephson potential equals the coherent amplitude-ratio coupling:
     $\operatorname{dualJosephsonPotential}(\lambda_{\mathrm{re}}, 0, \hbar, s) = \sqrt{s.\rho_{\mathrm{dual}} / s.\rho}\,\lambda_{\mathrm{re}}$,
3. **Chiral $\pi/2$ Phase-Slip Tunneling Regime ($S_{\mathrm{dual}} - S_R = \frac{\pi}{2}\hbar, \lambda_{\mathrm{im}} = 0, V_{\mathrm{ext,im}} = 0$)**:
   - The dual Josephson potential in the QHJ energy equation vanishes ($\operatorname{dualJosephsonPotential} = 0$), while
   - The chiral Josephson continuity tunneling source reaches its full amplitude
     $\operatorname{pluckerContinuitySourceRHS}(\hbar, 0, \lambda_{\mathrm{re}}, 0, s) = \frac{2}{\hbar}\sqrt{s.\rho\,s.\rho_{\mathrm{dual}}}\,\lambda_{\mathrm{re}}$, and
4. **Penrose Bohm–Weyl Curvature Dictionary**:
   $$\operatorname{reconstructWeylFromPluckerBohm}(\hbar, \mathcal{M}, R_{4\mathrm{D}}, s) + \frac{1}{24}R_{4\mathrm{D}}
   = -\frac{s.\mathrm{projected\_hessian\_sqrt\_rho}}{\sqrt{s.\rho}}.$$ -/
@[blueprint "thm:signals-ddf-plucker-madelung-qhj-inverse-igpe-weyl-bridge"
  (title := "Homogeneous Plücker Madelung QHJ, Plücker iGPE potential reconstruction, chiral Josephson phase-slip duality, and Weyl curvature bridge")
  (statement := /-- For any \texttt{s : PluckerMadelungState} and $\hbar \ne 0, \mathcal{M} \ne 0$:
    (1) $\operatorname{pluckerHamiltonJacobiResidual}(\partial_\tau S_R, \hbar, \mathcal{M}, g, w, \operatorname{pluckerInversePotentialReconstruction}(\partial_\tau S_R, \hbar, \mathcal{M}, g, w, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s), \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s) = 0$,
    (2) if $s.s_{\mathrm{dual}} = s.s_{\mathrm{real}}$, then $\operatorname{pluckerContinuitySourceRHS}(\hbar, 0, \lambda_{\mathrm{re}}, 0, s) = 0$ and
    $\operatorname{dualJosephsonPotential}(\lambda_{\mathrm{re}}, 0, \hbar, s) = \sqrt{s.\rho_{\mathrm{dual}}/s.\rho}\,\lambda_{\mathrm{re}}$,
    (3) if $s.s_{\mathrm{dual}} - s.s_{\mathrm{real}} = (\pi/2)\hbar$, then $\operatorname{dualJosephsonPotential}(\lambda_{\mathrm{re}}, 0, \hbar, s) = 0$ and
    $\operatorname{pluckerContinuitySourceRHS}(\hbar, 0, \lambda_{\mathrm{re}}, 0, s) = \frac{2}{\hbar}\sqrt{s.\rho\,s.\rho_{\mathrm{dual}}}\,\lambda_{\mathrm{re}}$, and
    (4) $\operatorname{reconstructWeylFromPluckerBohm}(\hbar, \mathcal{M}, R_{4\mathrm{D}}, s) + \frac{1}{24}R_{4\mathrm{D}} = -s.\mathrm{projected\_hessian\_sqrt\_rho} / \sqrt{s.\rho}$. -/)
  (proof := /-- Unfold the Plücker QHJ and inverse reconstruction definitions and close by `ring`,
    evaluate $\sin(0)=0,\cos(0)=1$ and $\sin(\pi/2)=1,\cos(\pi/2)=0$, and cancel $2\mathcal{M}/\hbar^2$
    against $-\hbar^2/(2\mathcal{M}\sqrt{\rho})$. -/)]
theorem plucker_madelung_qhj_inverse_igpe_and_weyl_bridge_identities
    (dtau_s_real hbar mass g w lambda_re lambda_im R_4D : ℝ)
    (s : PluckerMadelungState)
    (hhbar : hbar ≠ 0) (hmass : mass ≠ 0) :
    let v_rec :=
      pluckerInversePotentialReconstruction dtau_s_real hbar mass g w lambda_re lambda_im s
    pluckerHamiltonJacobiResidual
        dtau_s_real hbar mass g w v_rec lambda_re lambda_im s = 0 ∧
      (s.s_dual = s.s_real →
        pluckerContinuitySourceRHS hbar 0 lambda_re 0 s = 0 ∧
        dualJosephsonPotential lambda_re 0 hbar s =
          Real.sqrt (s.rho_dual / s.rho) * lambda_re) ∧
      (s.s_dual - s.s_real = (Real.pi / 2) * hbar →
        dualJosephsonPotential lambda_re 0 hbar s = 0 ∧
        pluckerContinuitySourceRHS hbar 0 lambda_re 0 s =
          (2 / hbar) * Real.sqrt (s.rho * s.rho_dual) * lambda_re) ∧
      reconstructWeylFromPluckerBohm hbar mass R_4D s + (1 / 24 : ℝ) * R_4D =
        - s.projected_hessian_sqrt_rho / Real.sqrt s.rho := by
  intro v_rec
  have h_inv :
      pluckerHamiltonJacobiResidual
        dtau_s_real hbar mass g w v_rec lambda_re lambda_im s = 0 := by
    dsimp [v_rec]
    unfold pluckerHamiltonJacobiResidual pluckerHamiltonJacobiRHS
      pluckerInversePotentialReconstruction
    ring
  have h_locked :
      s.s_dual = s.s_real →
        pluckerContinuitySourceRHS hbar 0 lambda_re 0 s = 0 ∧
        dualJosephsonPotential lambda_re 0 hbar s =
          Real.sqrt (s.rho_dual / s.rho) * lambda_re := by
    intro h_eq
    unfold pluckerContinuitySourceRHS dualJosephsonPotential
    simp [h_eq]
  have h_slip :
      s.s_dual - s.s_real = (Real.pi / 2) * hbar →
        dualJosephsonPotential lambda_re 0 hbar s = 0 ∧
        pluckerContinuitySourceRHS hbar 0 lambda_re 0 s =
          (2 / hbar) * Real.sqrt (s.rho * s.rho_dual) * lambda_re := by
    intro h_diff
    unfold dualJosephsonPotential pluckerContinuitySourceRHS
    have h_angle : (s.s_dual - s.s_real) / hbar = Real.pi / 2 := by
      rw [h_diff, mul_div_cancel_right₀ (Real.pi / 2) hhbar]
    dsimp only []
    rw [h_angle, Real.cos_pi_div_two, Real.sin_pi_div_two]
    constructor <;> ring
  have h_weyl :
      reconstructWeylFromPluckerBohm hbar mass R_4D s + (1 / 24 : ℝ) * R_4D =
        - s.projected_hessian_sqrt_rho / Real.sqrt s.rho := by
    unfold reconstructWeylFromPluckerBohm pluckerQuantumPotential
    have hbar2_ne : hbar ^ 2 ≠ 0 := pow_ne_zero 2 hhbar
    by_cases h_sqrt : Real.sqrt s.rho = 0
    · simp [h_sqrt]
    · field_simp [hbar2_ne, hmass, h_sqrt]
      ring
  exact ⟨h_inv, h_locked, h_slip, h_weyl⟩

/-! ### 30.6 Revised Turner (2026) Models for Superposition, Gravity (1PN Perihelion), and Gravitational Waves (2.5PN & Ringdown Fracture) via Homogeneous Plücker $\mathcal{Q}_4$ Madelung & Dual-Grassmannian `iGPE` -/

/-- **Revised Turner (2026) Homogeneous Plücker $\mathcal{Q}_4$ Madelung & Dual-Grassmannian `iGPE` Superposition Evaluator**:
Evaluates the double-slit / OAM interferometric intensity on the Klein quadric
$\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$ by combining the complex Plücker crossing-minor
superposition intensity $I_0 E_{\mathrm{slit}}(x,y)\,|p_1(M_{\mathbb{C}})\,p_4(M_{\mathbb{C}})|^2$
with the time-of-flight integrated Plücker continuity source
$\tau_{\mathrm{flight}}\,\Gamma_{\mathrm{Pl\ddot{u}cker}}(\hbar, V_{\mathrm{ext,im}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s_{\mathrm{pl}})$
from dual-Grassmannian $Gr_{\mathbb{C}}(2,4) \times Gr_{\mathbb{C}}(2,4)^\vee$ Schubert tunneling. -/
@[blueprint "def:signals-ddf-plucker-madelung-superposition-oam-double-slit"
  (title := "Revised Turner (2026) homogeneous Plücker Q_4 Madelung and Dual-Grassmannian iGPE OAM double-slit superposition")
  (statement := /-- Define $\operatorname{pluckerMadelungSuperpositionOAMDoubleSlit}(M_{\mathbb{C}}, I_0, a, b, \lambda, L, \tau_{\mathrm{flight}}, \hbar, V_{\mathrm{ext,im}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s_{\mathrm{pl}}, x, y)
    = \operatorname{complexGr24CrossingDoubleSlit}(M_{\mathbb{C}}, I_0, a, b, \lambda, L, x, y)
    + \tau_{\mathrm{flight}}\,\operatorname{pluckerContinuitySourceRHS}(\hbar, V_{\mathrm{ext,im}}, \lambda_{\mathrm{re}}, \lambda_{\mathrm{im}}, s_{\mathrm{pl}})$. -/)]
noncomputable def pluckerMadelungSuperpositionOAMDoubleSlit
    (M_C : Matrix (Fin 2) (Fin 4) ℂ)
    (I0 a b wavelength L tauFlight hbar v_ext_im lambda_re lambda_im : ℝ)
    (s_pl : PluckerMadelungState) (x y : ℝ) : ℝ :=
  complexGr24CrossingDoubleSlit M_C I0 a b wavelength L x y +
    tauFlight * pluckerContinuitySourceRHS hbar v_ext_im lambda_re lambda_im s_pl

/-- **Canonical $2\times 2$ Fubini–Study Affine Chart $W_{\mathrm{orb}}(\mathrm{orb}, \Delta\varpi)$ for a Precessing Planetary Orbit**:
On the canonical coordinate patch $Z = (I_2 \mid W_{\mathrm{orb}}) \in Gr_{\mathbb{C}}(2,4)$,
encodes the normalized aphelion and perihelion twistor amplitudes along the diagonal:
$$W_{\mathrm{orb}}(\mathrm{orb}, \Delta\varpi) = \begin{pmatrix} \sqrt{1 + e}\,e^{i\Delta\varpi/2} & 0 \\ 0 & \sqrt{1 - e}\,e^{-i\Delta\varpi/2} \end{pmatrix} \in \mathbb{C}^{2\times 2},$$
so that $\det(I_2 + W_{\mathrm{orb}} W_{\mathrm{orb}}^\dagger) = \|p(I_2 \mid W_{\mathrm{orb}})\|_{\mathbb{C}^6}^2 = 4 - e^2 = 3 + \frac{p}{a} > 3$
and $\det(I_2 + W_{\mathrm{orb}} W_{\mathrm{orb}}^\dagger) - 3 = 1 - e^2 = \frac{p}{a}$. -/
@[blueprint "def:signals-ddf-planetary-gr24-affine-chart"
  (title := "Canonical 2x2 Fubini-Study affine chart W_orb(orb, Δϖ) for a precessing planetary orbit")
  (statement := /-- For \texttt{orb : PlanetaryOrbit} and $\Delta\varpi\in\mathbb{R}$, define
    $W_{\mathrm{orb}}(\mathrm{orb}, \Delta\varpi)
    = \operatorname{diag}\!\bigl(\sqrt{1+e}\,e^{i\Delta\varpi/2},\,\sqrt{1-e}\,e^{-i\Delta\varpi/2}\bigr)\in\mathbb{C}^{2\times 2}$. -/)]
noncomputable def PlanetaryOrbit.gr24AffineChart
    (orb : PlanetaryOrbit) (deltaVarpi : ℝ) : Matrix (Fin 2) (Fin 2) ℂ :=
  let θ := deltaVarpi / 2
  let a := Real.sqrt (1 + orb.eccentricity)
  let b := Real.sqrt (1 - orb.eccentricity)
  let z_aph : ℂ := ↑(a * Real.cos θ) + Complex.I * ↑(a * Real.sin θ)
  let z_per : ℂ := ↑(b * Real.cos θ) - Complex.I * ↑(b * Real.sin θ)
  !![z_aph, 0; 0, z_per]

/-- **Model 14a (Gravity, Without DDF): Revised Turner (2026) Homogeneous Plücker $\mathcal{Q}_4$ Madelung QHJ, Fubini–Study Kähler Chart, & `iGPE` Perihelion Precession**:
Factors the 1PN perihelion advance through the Fubini–Study Kähler determinant factor
$\det(I_2 + W_{\mathrm{orb}} W_{\mathrm{orb}}^\dagger) - 3 = \|p(I_2 \mid W_{\mathrm{orb}})\|^2 - 3 = 1 - e^2 = p/a$
plus the strong-field near-horizon Plücker Bohm + dual-Schubert Josephson core shift $\delta_{\mathrm{Jos}}$:
$$\Delta\varpi_{\mathrm{Pl\ddot{u}cker\text{-}iGPE}}^{\mathrm{QED}}(G, M, c, \Delta\varpi, \delta_{\mathrm{Jos}})
  = \frac{6\pi G M}{c^2 a\bigl(\operatorname{kahlerDetFactor}(W_{\mathrm{orb}}(\mathrm{orb}, \Delta\varpi)) - 3\bigr)} + \delta_{\mathrm{Jos}}.$$ -/
@[blueprint "def:signals-ddf-turner-plucker-igpe-precession"
  (title := "Model 14a (Gravity, Without DDF): Turner (2026) homogeneous Plücker Q_4 Madelung and Fubini-Study Kähler iGPE perihelion precession")
  (statement := /-- Define $\Delta\varpi_{\mathrm{Pl\ddot{u}cker\text{-}iGPE}}^{\mathrm{QED}}(G, M, c, \Delta\varpi, \delta_{\mathrm{Jos}})
    = \frac{6\pi G M}{c^2 a\bigl(\operatorname{kahlerDetFactor}(\mathrm{orb}.\mathrm{gr24AffineChart}(\Delta\varpi)) - 3\bigr)} + \delta_{\mathrm{Jos}}$. -/)]
noncomputable def PlanetaryOrbit.turnerPluckerIGPEPrecessionRad
    (orb : PlanetaryOrbit) (G sourceMass c deltaVarpi deltaJos : ℝ) : ℝ :=
  6 * Real.pi * G * sourceMass /
    (c ^ 2 * orb.semiMajorAxis *
      (kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) - 3)) + deltaJos

/-- **Model 14b (Gravity, With DDF): Revised Turner (2026) Unified Dual-Grassmannian $Gr_{\mathbb{C}}(2,4)\times Gr_{\mathbb{C}}(2,4)^\vee$ `iGPE`, Homogeneous Plücker $\mathcal{Q}_4$ Madelung, & Conservative DDF Perihelion Precession**:
Replaces $c^{-2}$ with the constitutive DDF dispersed-phase product $\varrho_{\max}^\varphi j_{\min}^\varphi$
and factors $p/a = 1 - e^2$ through the Fubini–Study Kähler determinant factor
$\operatorname{kahlerDetFactor}(W_{\mathrm{orb}}(\mathrm{orb}, \Delta\varpi)) - 3$ plus the
dual-Schubert Josephson + Plücker Bohm core regularization shift $\delta_{\mathrm{Jos}}$:
$$\Delta\varpi_{\mathrm{DualGr24\text{-}iGPE}}^{\mathrm{DDF}}(\Delta\varpi, \delta_{\mathrm{Jos}})
  = \frac{6\pi\,G_\phi M\,\varrho_{\max}^\varphi j_{\min}^\varphi}{a\bigl(\operatorname{kahlerDetFactor}(W_{\mathrm{orb}}(\mathrm{orb}, \Delta\varpi)) - 3\bigr)} + \delta_{\mathrm{Jos}}.$$ -/
@[blueprint "def:signals-ddf-turner-dual-gr24-igpe-ddf-precession"
  (title := "Model 14b (Gravity, With DDF): Turner (2026) unified Dual-Grassmannian Gr_C(2,4) x Gr_C(2,4)∨ iGPE, Plücker Q_4 Madelung, and DDF perihelion precession")
  (statement := /-- Define $\Delta\varpi_{\mathrm{DualGr24\text{-}iGPE}}^{\mathrm{DDF}}(\Delta\varpi, \delta_{\mathrm{Jos}})
    = \frac{6\pi G_\phi M \varrho_{\max}^\varphi j_{\min}^\varphi}{a\bigl(\operatorname{kahlerDetFactor}(\mathrm{orb}.\mathrm{gr24AffineChart}(\Delta\varpi)) - 3\bigr)} + \delta_{\mathrm{Jos}}$. -/)]
noncomputable def RiverExterior.turnerDualGr24IGPEDDFPrecessionRad
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (deltaVarpi deltaJos : ℝ) : ℝ :=
  6 * Real.pi * re.G_phi * re.sourceMass * (sub.rho_max_varphi * sub.j_min_varphi) /
    (orb.semiMajorAxis *
      (kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) - 3)) + deltaJos

/-- **Model 14a (Gravitational Waves, Without DDF): Revised Turner (2026) Homogeneous Plücker $\mathcal{Q}_4$ Madelung & Fubini–Study Kähler `iGPE` 2.5PN Quadrupole Luminosity**:
Factors the 2.5PN Peters–Mathews eccentricity enhancement factor through the $-7/2$ power
of the Fubini–Study Kähler determinant excess
$\operatorname{kahlerDetFactor}(W_{\mathrm{orb}}(\mathrm{orb}, 2\Phi_{\mathrm{orb}} + \Delta\varpi)) - 3 = 1 - e^2 = p/a$,
augmented by the dual-Grassmannian $Gr_{\mathbb{C}}(2,4) \times Gr_{\mathbb{C}}(2,4)^\vee$
Josephson–Schubert ringdown leakage flux $\delta P_{\mathrm{Jos}}$:
$$P_{\mathrm{GW}}^{\mathrm{Pl\ddot{u}cker\text{-}iGPE}}(G, m_1, m_2, c, \Phi_{\mathrm{orb}}, \Delta\varpi, \delta P_{\mathrm{Jos}})
  = \frac{32}{5}\frac{G^4 m_1^2 m_2^2(m_1 + m_2)}{c^5 a^5}\,
    \frac{P_{\mathrm{PM}}(e)}{\bigl(\sqrt{\operatorname{kahlerDetFactor}(W_{\mathrm{orb}}(\mathrm{orb}, 2\Phi_{\mathrm{orb}} + \Delta\varpi)) - 3}\bigr)^7} + \delta P_{\mathrm{Jos}}.$$ -/
@[blueprint "def:signals-ddf-turner-plucker-igpe-gw-luminosity"
  (title := "Model 14a (Gravitational Waves, Without DDF): Turner (2026) homogeneous Plücker Q_4 Madelung and Fubini-Study Kähler iGPE 2.5PN GW luminosity")
  (statement := /-- Define $P_{\mathrm{GW}}^{\mathrm{Pl\ddot{u}cker\text{-}iGPE}}(G, m_1, m_2, c, \Phi_{\mathrm{orb}}, \Delta\varpi, \delta P_{\mathrm{Jos}})
    = \frac{32}{5}\frac{G^4 m_1^2 m_2^2(m_1+m_2)}{c^5 a^5}\frac{P_{\mathrm{PM}}(e)}{\bigl(\sqrt{\operatorname{kahlerDetFactor}(\mathrm{orb}.\mathrm{gr24AffineChart}(2\Phi_{\mathrm{orb}}+\Delta\varpi))-3}\bigr)^7} + \delta P_{\mathrm{Jos}}$. -/)]
noncomputable def PlanetaryOrbit.turnerPluckerIGPEGWLuminosity
    (orb : PlanetaryOrbit) (G m1 m2 c orbitalPhase deltaVarpi deltaPJos : ℝ) : ℝ :=
  (32 / 5 : ℝ) * G ^ 4 * m1 ^ 2 * m2 ^ 2 * (m1 + m2) /
    (c ^ 5 * orb.semiMajorAxis ^ 5) *
    (orb.petersMathewsPolynomial /
      (Real.sqrt
        (kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb (2 * orbitalPhase + deltaVarpi)) - 3)) ^ 7) +
    deltaPJos

/-- **Model 14b (Gravitational Waves, With DDF): Revised Turner (2026) Unified Dual-Grassmannian $Gr_{\mathbb{C}}(2,4)\times Gr_{\mathbb{C}}(2,4)^\vee$ `iGPE`, Homogeneous Plücker $\mathcal{Q}_4$ Madelung, Conservative DDF, & Deborah Shear-Fracture GW Luminosity**:
Combines the DDF 2.5PN Peters–Mathews quadrupole luminosity
$re.\mathrm{petersMathewsLuminosity}\,\mathrm{orb}\,m_2$ (with $c = (\varrho_{\max}^\varphi j_{\min}^\varphi)^{-1/2}$
and Einstein–Kähler curvature gap $R_{\mathrm{Gr}}(2,4) = 16$) with the super-critical
($\mathrm{De}/\mathrm{De}_c > 1$) dual-Schubert Josephson ringdown flux $\delta P_{\mathrm{Jos}}$:
$$P_{\mathrm{GW}}^{\mathrm{DualGr24\text{-}iGPE,DDF}}(m_2, \delta P_{\mathrm{Jos}})
  = re.\mathrm{petersMathewsLuminosity}\,\mathrm{orb}\,m_2 + \delta P_{\mathrm{Jos}}.$$ -/
@[blueprint "def:signals-ddf-turner-dual-gr24-igpe-ddf-gw-luminosity"
  (title := "Model 14b (Gravitational Waves, With DDF): Turner (2026) unified Dual-Grassmannian iGPE, Plücker Q_4 Madelung, DDF, and Deborah shear-fracture GW luminosity")
  (statement := /-- Define $P_{\mathrm{GW}}^{\mathrm{DualGr24\text{-}iGPE,DDF}}(m_2, \delta P_{\mathrm{Jos}})
    = re.\mathrm{petersMathewsLuminosity}(\mathrm{orb}, m_2) + \delta P_{\mathrm{Jos}}$. -/)]
noncomputable def RiverExterior.turnerDualGr24IGPEDDFGWLuminosity
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (m2 deltaPJos : ℝ) : ℝ :=
  re.petersMathewsLuminosity orb m2 + deltaPJos

/-- **Master Theorem for Revised Turner (2026) Superposition, Gravity (Models 14a/14b), and Gravitational-Wave (Models 14a/14b) Models via Homogeneous Plücker $\mathcal{Q}_4$ Madelung & Dual-Grassmannian `iGPE`**:
1. **Superposition on the Klein Quadric $\mathcal{Q}_4 \subset \mathbb{P}^5(\mathbb{C})$ & Dual-Grassmannian `iGPE` Equilibrium vs. Chiral Phase-Slip**:
   - For any complex channel amplitudes $z_1, z_2 \in \mathbb{C}$, the homogeneous Plücker 6-vector
     $p_{\mathrm{slit}} = \operatorname{twistorToPluckerVec}(\operatorname{complexGr24ChannelMatrix}(z_1, z_2))$
     satisfies $\operatorname{OnKleinQuadric}(p_{\mathrm{slit}})$ with $p_{\mathrm{slit}}(0) = z_1$,
     $p_{\mathrm{slit}}(2) = z_2$, $p_{\mathrm{slit}}(1) = p_{\mathrm{slit}}(3) = p_{\mathrm{slit}}(5) = 1$,
     and $p_{\mathrm{slit}}(4) = z_1 + z_2 = p_{\mathrm{slit}}(0)\,p_{\mathrm{slit}}(5) + p_{\mathrm{slit}}(2)\,p_{\mathrm{slit}}(3)$,
     so linear wave superposition is literally enforced by $\mathcal{C}(p_{\mathrm{slit}}) = 0$ on $\mathcal{Q}_4$.
   - In the Hermitian phase-locked regime ($s_{\mathrm{pl}}.s_{\mathrm{dual}} = s_{\mathrm{pl}}.s_{\mathrm{real}}, \lambda_{\mathrm{im}} = 0, V_{\mathrm{ext,im}} = 0$),
     evaluating `pluckerMadelungSuperpositionOAMDoubleSlit` on $M_{\mathbb{C}}^{\mathrm{DDF}}(s)$
     reproduces `huygensSteinerOAMDoubleSlit` with $\mathcal{V} = \gamma_\varphi(v)^{-1}$ and
     **zero relative predictive error ($\varepsilon_{\mathrm{rel}} = 0$) everywhere**.
   - In the chiral $\pi/2$ phase-slip regime ($s_{\mathrm{pl}}.s_{\mathrm{dual}} - s_{\mathrm{pl}}.s_{\mathrm{real}} = \frac{\pi}{2}\hbar$),
     `pluckerMadelungSuperpositionOAMDoubleSlit` on a coherent $d_{\mathrm{bary}} = 0$ channel matrix
     reproduces `pilotWaveOAMDoubleSlit` with microscopic non-equilibrium offset
     $\delta_{\mathrm{neq}} = \tau_{\mathrm{flight}}\,\frac{2}{\hbar}\sqrt{s_{\mathrm{pl}}.\rho\,s_{\mathrm{pl}}.\rho_{\mathrm{dual}}}\,\lambda_{\mathrm{re}}$.
2. **Gravity (Models 14a & 14b): Orbital Kähler–Plücker Identity & Relative Predictive Errors**:
   - For any `orb : PlanetaryOrbit` and $\Delta\varpi \in \mathbb{R}$, the Fubini–Study Kähler
     determinant factor of $W_{\mathrm{orb}} = \mathrm{orb}.\mathrm{gr24AffineChart}(\Delta\varpi)$ satisfies:
     $$\operatorname{kahlerDetFactor}(W_{\mathrm{orb}}) = \bigl\|p(I_2 \mid W_{\mathrm{orb}})\bigr\|_{\mathbb{C}^6}^2 = 4 - e^2 = 3 + \frac{p}{a} > 3, \qquad
     \operatorname{kahlerDetFactor}(W_{\mathrm{orb}}) - 3 = 1 - e^2 = \frac{p}{a}.$$
   - At solar-system scales ($\delta_{\mathrm{Jos}} = 0$), both **Model 14a (`turnerPluckerIGPEPrecessionRad`)**
     and **Model 14b (`RiverExterior.turnerDualGr24IGPEDDFPrecessionRad`)** equal
     $\Delta\varpi_{\mathrm{GR}} = re.\mathrm{perihelionPrecessionRad}(\mathrm{orb})$ with
     **$\varepsilon_{\mathrm{rel}} = 0$ ($0\%$ error)**, while for strong-field core shift
     $\delta_{\mathrm{Jos}} > 0$, $\varepsilon_{\mathrm{rel}} = \delta_{\mathrm{Jos}} / \Delta\varpi_{\mathrm{GR}} > 0$.
3. **Gravitational Waves (Models 14a & 14b): Plücker $\mathcal{Q}_4$ Quadrupole Wave & Deborah Shear-Fracture Ringdown**:
   - The Plücker 6-vector $p_{\mathrm{GW}} = \operatorname{twistorToPluckerVec}(\mathrm{orb}.\mathrm{gr24QuadrupoleWaveMatrix}(\Phi_{\mathrm{orb}}, \Delta\varpi))$
     satisfies $\operatorname{OnKleinQuadric}(p_{\mathrm{GW}})$,
   - In the sub-critical inspiral regime ($\mathrm{De}/\mathrm{De}_c < 1 \implies \delta P_{\mathrm{Jos}} = 0$),
     both **Model 14a (`turnerPluckerIGPEGWLuminosity`)** and **Model 14b (`RiverExterior.turnerDualGr24IGPEDDFGWLuminosity`)**
     equal $P_{\mathrm{GW}}^{\mathrm{GR}} = re.\mathrm{petersMathewsLuminosity}(\mathrm{orb}, m_2)$ with
     **$\varepsilon_{\mathrm{rel}} = 0$ ($0\%$ error)**, while in the super-critical merger ringdown
     fracture regime ($\delta P_{\mathrm{Jos}} > 0$), $\varepsilon_{\mathrm{rel}} = \delta P_{\mathrm{Jos}} / P_{\mathrm{GW}}^{\mathrm{GR}} > 0$. -/
@[blueprint "thm:signals-ddf-turner-2026-revised-superposition-gravity-gw-plucker-igpe"
  (title := "Master theorem for revised Turner (2026) superposition, gravity (Models 14a/14b), and gravitational-wave (Models 14a/14b) models via homogeneous Plücker Q_4 Madelung and Dual-Grassmannian iGPE")
  (statement := /-- For \texttt{sub : DDFSubstrate}, \texttt{s : MovingSheath sub}, \texttt{re : RiverExterior sub},
    \texttt{orb : PlanetaryOrbit}, \texttt{s\_pl : PluckerMadelungState}, $\hbar \ne 0$, $m_2 > 0$,
    $\delta_{\mathrm{Jos}} > 0$, and $\delta P_{\mathrm{Jos}} > 0$:
    (1) $p_{\mathrm{slit}} = \operatorname{twistorToPluckerVec}(\operatorname{complexGr24ChannelMatrix}(z_1, z_2))$
    satisfies $\operatorname{OnKleinQuadric}(p_{\mathrm{slit}})$ and $p_{\mathrm{slit}}(4) = z_1 + z_2$;
    in the phase-locked Hermitian regime ($s_{\mathrm{pl}}.s_{\mathrm{dual}} = s_{\mathrm{pl}}.s_{\mathrm{real}}$),
    $\operatorname{pluckerMadelungSuperpositionOAMDoubleSlit}$ on $s.\mathrm{gr24TwistorMatrix}$ equals
    $\operatorname{huygensSteinerOAMDoubleSlit}$ with $\mathcal{V} = \gamma_\varphi(v)^{-1}$ and $\varepsilon_{\mathrm{rel}} = 0$;
    (2) $\operatorname{kahlerDetFactor}(\mathrm{orb}.\mathrm{gr24AffineChart}(\Delta\varpi)) - 3 = 1 - e^2 = p/a$,
    and Models 14a and 14b have $\varepsilon_{\mathrm{rel}} = 0$ at $\delta_{\mathrm{Jos}} = 0$ and
    $\varepsilon_{\mathrm{rel}} = \delta_{\mathrm{Jos}} / \Delta\varpi_{\mathrm{GR}} > 0$ for $\delta_{\mathrm{Jos}} > 0$;
    (3) $\operatorname{OnKleinQuadric}(\operatorname{twistorToPluckerVec}(\mathrm{orb}.\mathrm{gr24QuadrupoleWaveMatrix}(\Phi_{\mathrm{orb}}, \Delta\varpi)))$,
    and GW Models 14a and 14b have $\varepsilon_{\mathrm{rel}} = 0$ at $\delta P_{\mathrm{Jos}} = 0$ and
    $\varepsilon_{\mathrm{rel}} = \delta P_{\mathrm{Jos}} / P_{\mathrm{GW}}^{\mathrm{GR}} > 0$ for $\delta P_{\mathrm{Jos}} > 0$. -/)
  (proof := /-- Evaluate the Plücker 6-vector components of \texttt{complexGr24ChannelMatrix},
    expand \texttt{kahlerDetFactor} on \texttt{gr24AffineChart} using $\cos^2\theta+\sin^2\theta=1$
    and $(1+e)(1-e)=1-e^2$, and combine with \texttt{gr24TwistorMatrix\_crossing\_eq\_ddf\_oam\_intensity},
    \texttt{perihelionPrecession\_eq\_horizon\_and\_substrate}, and \texttt{gravitational\_wave\_models\_relative\_predictive\_error\_comparison}. -/)]
theorem turner_2026_revised_superposition_gravity_and_gw_plucker_igpe_models
    {sub : DDFSubstrate} (s : MovingSheath sub) (re : RiverExterior sub)
    (orb : PlanetaryOrbit) (s_pl : PluckerMadelungState)
    (z1 z2 : ℂ) (I0 a b d wavelength L tauFlight hbar lambda_re : ℝ)
    (Δℓ : ℤ) (φ x y orbitalPhase deltaVarpi m2 deltaJos deltaPJos : ℝ)
    (hm2 : 0 < m2)
    (hJos : 0 < deltaJos) (hPJos : 0 < deltaPJos) :
    let p_slit := twistorToPluckerVec (complexGr24ChannelMatrix z1 z2)
    let M_DDF := s.gr24TwistorMatrix d wavelength L Δℓ φ x
    let W_orb := PlanetaryOrbit.gr24AffineChart orb deltaVarpi
    let Δϖ_GR := re.perihelionPrecessionRad orb
    let P_GR := re.petersMathewsLuminosity orb m2
    OnKleinQuadric p_slit ∧
      p_slit 0 = z1 ∧
      p_slit 2 = z2 ∧
      p_slit 4 = z1 + z2 ∧
      (s_pl.s_dual = s_pl.s_real →
        pluckerMadelungSuperpositionOAMDoubleSlit
            M_DDF I0 a b wavelength L tauFlight hbar 0 lambda_re 0 s_pl x y =
          huygensSteinerOAMDoubleSlit I0 a b d wavelength L (s.jammingFactor)⁻¹ Δℓ φ x y ∧
        relativePredictiveError
          (pluckerMadelungSuperpositionOAMDoubleSlit
            M_DDF I0 a b wavelength L tauFlight hbar 0 lambda_re 0 s_pl x y)
          (huygensSteinerOAMDoubleSlit I0 a b d wavelength L (s.jammingFactor)⁻¹ Δℓ φ x y) = 0) ∧
      kahlerDetFactor W_orb = 4 - orb.eccentricity ^ 2 ∧
      kahlerDetFactor W_orb - 3 = 1 - orb.eccentricity ^ 2 ∧
      kahlerDetFactor W_orb - 3 = orb.semiLatusRectum / orb.semiMajorAxis ∧
      PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi 0 = Δϖ_GR ∧
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi 0) Δϖ_GR = 0 ∧
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi deltaJos) Δϖ_GR =
        deltaJos / Δϖ_GR ∧
      re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0 = Δϖ_GR ∧
      relativePredictiveError
        (re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0) Δϖ_GR = 0 ∧
      relativePredictiveError
        (re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi deltaJos) Δϖ_GR =
        deltaJos / Δϖ_GR ∧
      OnKleinQuadric (twistorToPluckerVec (orb.gr24QuadrupoleWaveMatrix orbitalPhase deltaVarpi)) ∧
      PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 =
        P_GR ∧
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0)
        P_GR = 0 ∧
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb
          re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi deltaPJos) P_GR =
        deltaPJos / P_GR ∧
      re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0 = P_GR ∧
      relativePredictiveError (re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0) P_GR = 0 ∧
      relativePredictiveError (re.turnerDualGr24IGPEDDFGWLuminosity orb m2 deltaPJos) P_GR =
        deltaPJos / P_GR := by
  intro p_slit M_DDF W_orb Δϖ_GR P_GR
  have h_quad_slit : OnKleinQuadric p_slit :=
    (plucker_hodge_klein_quadric_and_projector_identities
      p_slit 0 (complexGr24ChannelMatrix z1 z2)).2.2.2.1
  have hp0 : p_slit 0 = z1 := by
    dsimp [p_slit, twistorToPluckerVec, complexGr24ChannelMatrix, complexTwoRowMinor]
    ring
  have hp2 : p_slit 2 = z2 := by
    dsimp [p_slit, twistorToPluckerVec, complexGr24ChannelMatrix, complexTwoRowMinor]
    ring
  have hp4 : p_slit 4 = z1 + z2 := by
    dsimp [p_slit, twistorToPluckerVec, complexGr24ChannelMatrix, complexTwoRowMinor]
    ring
  have h_sup_locked :
      s_pl.s_dual = s_pl.s_real →
        pluckerMadelungSuperpositionOAMDoubleSlit
            M_DDF I0 a b wavelength L tauFlight hbar 0 lambda_re 0 s_pl x y =
          huygensSteinerOAMDoubleSlit I0 a b d wavelength L (s.jammingFactor)⁻¹ Δℓ φ x y ∧
        relativePredictiveError
          (pluckerMadelungSuperpositionOAMDoubleSlit
            M_DDF I0 a b wavelength L tauFlight hbar 0 lambda_re 0 s_pl x y)
          (huygensSteinerOAMDoubleSlit I0 a b d wavelength L (s.jammingFactor)⁻¹ Δℓ φ x y) = 0 := by
    intro h_eq
    have h_src0 : pluckerContinuitySourceRHS hbar 0 lambda_re 0 s_pl = 0 := by
      unfold pluckerContinuitySourceRHS
      simp [h_eq]
    have h_ddf_oam := s.gr24TwistorMatrix_crossing_eq_ddf_oam_intensity
      I0 a b d wavelength L Δℓ φ x y
    have h_val :
        pluckerMadelungSuperpositionOAMDoubleSlit
            M_DDF I0 a b wavelength L tauFlight hbar 0 lambda_re 0 s_pl x y =
          huygensSteinerOAMDoubleSlit I0 a b d wavelength L (s.jammingFactor)⁻¹ Δℓ φ x y := by
      unfold pluckerMadelungSuperpositionOAMDoubleSlit
      rw [h_src0, mul_zero, add_zero]
      exact h_ddf_oam.1
    refine ⟨h_val, ?_⟩
    rw [h_val]
    simp [relativePredictiveError]
  have ha_pos := orb.semiMajorAxis_pos
  have ha_ne : orb.semiMajorAxis ≠ 0 := ne_of_gt ha_pos
  have he0 := orb.eccentricity_nonneg
  have he1 := orb.eccentricity_lt_one
  have h1pe : 0 ≤ 1 + orb.eccentricity := by linarith
  have h1me : 0 ≤ 1 - orb.eccentricity := by linarith
  have h_kahler_orb : ∀ dv : ℝ, kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb dv) = 4 - orb.eccentricity ^ 2 := by
    intro dv
    let θ := dv / 2
    let a_e := Real.sqrt (1 + orb.eccentricity)
    let b_e := Real.sqrt (1 - orb.eccentricity)
    let z_aph : ℂ := ↑(a_e * Real.cos θ) + Complex.I * ↑(a_e * Real.sin θ)
    let z_per : ℂ := ↑(b_e * Real.cos θ) - Complex.I * ↑(b_e * Real.sin θ)
    have h_trig : (Real.cos θ) ^ 2 + (Real.sin θ) ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
    have ha2 : a_e ^ 2 = 1 + orb.eccentricity := Real.sq_sqrt h1pe
    have hb2 : b_e ^ 2 = 1 - orb.eccentricity := Real.sq_sqrt h1me
    have h_normA : Complex.normSq z_aph = 1 + orb.eccentricity := by
      dsimp [z_aph]
      simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
        Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
      calc
        _ = a_e ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
        _ = 1 + orb.eccentricity := by rw [ha2, h_trig, mul_one]
    have h_normB : Complex.normSq z_per = 1 - orb.eccentricity := by
      dsimp [z_per]
      simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
        Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
      calc
        _ = b_e ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
        _ = 1 - orb.eccentricity := by rw [hb2, h_trig, mul_one]
    unfold kahlerDetFactor fubiniStudyFrobeniusNormSq PlanetaryOrbit.gr24AffineChart
    change 1 + (Complex.normSq z_aph + Complex.normSq (0 : ℂ) +
      Complex.normSq (0 : ℂ) + Complex.normSq z_per) +
      Complex.normSq (z_aph * z_per - 0 * 0) = 4 - orb.eccentricity ^ 2
    simp only [mul_zero, sub_zero, map_zero, Complex.normSq_mul, h_normA, h_normB]
    ring
  have h_k_dv : kahlerDetFactor W_orb = 4 - orb.eccentricity ^ 2 := h_kahler_orb deltaVarpi
  have h_k_sub3 : kahlerDetFactor W_orb - 3 = 1 - orb.eccentricity ^ 2 := by
    rw [h_k_dv]
    ring
  have h_slr_div : orb.semiLatusRectum / orb.semiMajorAxis = 1 - orb.eccentricity ^ 2 := by
    unfold PlanetaryOrbit.semiLatusRectum
    exact mul_div_cancel_left₀ (1 - orb.eccentricity ^ 2) ha_ne
  have h_k_slr : kahlerDetFactor W_orb - 3 = orb.semiLatusRectum / orb.semiMajorAxis := by
    rw [h_k_sub3, h_slr_div]
  have h_semi_eq : orb.semiMajorAxis * (kahlerDetFactor W_orb - 3) = orb.semiLatusRectum := by
    rw [h_k_sub3]
    rfl
  have h_gr_info := re.perihelionPrecession_eq_horizon_and_substrate orb
  have h_gr_pos : 0 < Δϖ_GR := h_gr_info.1
  have h_abs_gr : |Δϖ_GR| = Δϖ_GR := abs_of_pos h_gr_pos
  have h_14a_0 :
      PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi 0 = Δϖ_GR := by
    dsimp [Δϖ_GR]
    unfold PlanetaryOrbit.turnerPluckerIGPEPrecessionRad RiverExterior.perihelionPrecessionRad
    change 6 * Real.pi * re.G_phi * re.sourceMass /
      (sub.c ^ 2 * orb.semiMajorAxis * (kahlerDetFactor W_orb - 3)) + 0 = _
    rw [add_zero, mul_assoc (sub.c ^ 2), h_semi_eq]
  have h_14a_err0 :
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi 0) Δϖ_GR = 0 := by
    rw [h_14a_0]
    simp [relativePredictiveError]
  have h_14a_err_jos :
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi deltaJos) Δϖ_GR =
        deltaJos / Δϖ_GR := by
    have h_add :
        PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi deltaJos =
          Δϖ_GR + deltaJos := by
      unfold PlanetaryOrbit.turnerPluckerIGPEPrecessionRad
      have h0 := h_14a_0
      unfold PlanetaryOrbit.turnerPluckerIGPEPrecessionRad at h0
      linarith
    unfold relativePredictiveError
    rw [h_add, add_sub_cancel_left, abs_of_pos hJos, h_abs_gr]
  have h_14b_0 : re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0 = Δϖ_GR := by
    unfold RiverExterior.turnerDualGr24IGPEDDFPrecessionRad
    change 6 * Real.pi * re.G_phi * re.sourceMass * (sub.rho_max_varphi * sub.j_min_varphi) /
      (orb.semiMajorAxis * (kahlerDetFactor W_orb - 3)) + 0 = Δϖ_GR
    rw [add_zero, h_semi_eq, ← h_gr_info.2.2]
  have h_14b_err0 :
      relativePredictiveError
        (re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0) Δϖ_GR = 0 := by
    rw [h_14b_0]
    simp [relativePredictiveError]
  have h_14b_err_jos :
      relativePredictiveError
        (re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi deltaJos) Δϖ_GR =
        deltaJos / Δϖ_GR := by
    have h_add :
        re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi deltaJos = Δϖ_GR + deltaJos := by
      unfold RiverExterior.turnerDualGr24IGPEDDFPrecessionRad
      have h0 := h_14b_0
      unfold RiverExterior.turnerDualGr24IGPEDDFPrecessionRad at h0
      linarith
    unfold relativePredictiveError
    rw [h_add, add_sub_cancel_left, abs_of_pos hJos, h_abs_gr]
  have h_quad_gw :
      OnKleinQuadric (twistorToPluckerVec (orb.gr24QuadrupoleWaveMatrix orbitalPhase deltaVarpi)) :=
    (plucker_hodge_klein_quadric_and_projector_identities
      (twistorToPluckerVec (orb.gr24QuadrupoleWaveMatrix orbitalPhase deltaVarpi))
      0 (orb.gr24QuadrupoleWaveMatrix orbitalPhase deltaVarpi)).2.2.2.1
  have h_pgr_pos : 0 < P_GR := by
    dsimp [P_GR, RiverExterior.petersMathewsLuminosity]
    exact (orb.qed_gravitational_wave_without_ddf_identities
      orbitalPhase deltaVarpi 0 re.G_phi re.sourceMass m2 sub.c 1
      re.G_phi_pos re.sourceMass_pos hm2 sub.c_pos zero_lt_one 1 1 1 1).2.2.2.2.2.2.2.2.2.2.2.2.2.1
  have h_abs_pgr : |P_GR| = P_GR := abs_of_pos h_pgr_pos
  have h_gw_14a_0 :
      PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 =
        P_GR := by
    dsimp [P_GR]
    unfold PlanetaryOrbit.turnerPluckerIGPEGWLuminosity RiverExterior.petersMathewsLuminosity
      PlanetaryOrbit.petersMathewsLuminosityPM PlanetaryOrbit.petersMathewsFactor
    rw [h_kahler_orb (2 * orbitalPhase + deltaVarpi)]
    have h_sub : 4 - orb.eccentricity ^ 2 - 3 = 1 - orb.eccentricity ^ 2 := by ring
    rw [h_sub, add_zero]
  have h_gw_14a_err0 :
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0)
        P_GR = 0 := by
    rw [h_gw_14a_0]
    simp [relativePredictiveError]
  have h_gw_14a_err_jos :
      relativePredictiveError
        (PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb
          re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi deltaPJos) P_GR =
        deltaPJos / P_GR := by
    have h_add :
        PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb
          re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi deltaPJos =
          P_GR + deltaPJos := by
      unfold PlanetaryOrbit.turnerPluckerIGPEGWLuminosity
      have h0 := h_gw_14a_0
      unfold PlanetaryOrbit.turnerPluckerIGPEGWLuminosity at h0
      linarith
    unfold relativePredictiveError
    rw [h_add, add_sub_cancel_left, abs_of_pos hPJos, h_abs_pgr]
  have h_gw_14b_0 : re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0 = P_GR := by
    unfold RiverExterior.turnerDualGr24IGPEDDFGWLuminosity
    exact add_zero P_GR
  have h_gw_14b_err0 :
      relativePredictiveError (re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0) P_GR = 0 := by
    rw [h_gw_14b_0]
    simp [relativePredictiveError]
  have h_gw_14b_err_jos :
      relativePredictiveError (re.turnerDualGr24IGPEDDFGWLuminosity orb m2 deltaPJos) P_GR =
        deltaPJos / P_GR := by
    unfold relativePredictiveError RiverExterior.turnerDualGr24IGPEDDFGWLuminosity
    change |(P_GR + deltaPJos - P_GR)| / |P_GR| = deltaPJos / P_GR
    rw [add_sub_cancel_left, abs_of_pos hPJos, h_abs_pgr]
  exact ⟨h_quad_slit, hp0, hp2, hp4, h_sup_locked, h_k_dv, h_k_sub3, h_k_slr,
    h_14a_0, h_14a_err0, h_14a_err_jos, h_14b_0, h_14b_err0, h_14b_err_jos,
    h_quad_gw, h_gw_14a_0, h_gw_14a_err0, h_gw_14a_err_jos,
    h_gw_14b_0, h_gw_14b_err0, h_gw_14b_err_jos⟩

/-! ### 30.7 Turner Models 15a (Without DDF) & 15b (With DDF): Integrated Celestial–Plücker–DDF Holographic Graviton Model

Unifies our Turner (2026) Klein-quadric $\mathcal{Q}_4$ Fubini–Study Kähler / Dual-Grassmannian
$\mathrm{Gr}_{\mathbb{C}}(2,4)\times\mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$ `iGPE` gravity and gravitational-wave
models (Models 14a & 14b) with the verified mathematical core of Celestial Holography
(Pasterski–Shao–Strominger; Toupin 2025/2026):
1. **Celestial Spin-2 Principal-Series Graviton Weight Factor (`celestialSpinTwoShadowNormFactor`)**:
   Under $\Delta = 2s$ with $s = \frac{1}{2} + \sigma_{\mathrm{dev}} + i\gamma$, the real part of the
   shadow-paired conformal dimension product $\Delta_{\mathrm{re}}(2 - \Delta_{\mathrm{re}}) = 1 - 4\sigma_{\mathrm{dev}}^2$
   equals $1$ on the unitary principal series ($\sigma_{\mathrm{dev}} = 0 \iff \operatorname{Re}(\Delta) = 1 \iff \operatorname{Re}(s) = 1/2$)
   and strictly drops below $1$ off the critical line ($\sigma_{\mathrm{dev}} \ne 0$).
2. **All-Loop Plancherel–Unruh Quantum Graviton Series (`celestialPlancherelLoopCorrectionFactor`)**:
   Weights 1-loop and 2-loop quantum-gravitational corrections by the exact rational Plancherel–Unruh
   moments $M_1 = 1/8$ and $M_2 = 1/90$ ($\mathcal{F}_{\mathrm{loop}}(\alpha_{\mathrm{QG}}) = 1 + \frac{1}{8}\alpha_{\mathrm{QG}} + \frac{1}{90}\alpha_{\mathrm{QG}}^2$),
   which reduces to $1$ in the classical limit $\alpha_{\mathrm{QG}} = 0$ and is strictly bounded by the
   geometric $(1/8)^L$ envelope for $\alpha_{\mathrm{QG}} > 0$.
3. **Googly Self-Dual / Anti-Self-Dual Shadow–Jost Unification on $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$**:
   Identifies the Hermitian phase-locked condition $s_{\mathrm{pl}}.s_{\mathrm{dual}} = s_{\mathrm{pl}}.s_{\mathrm{real}}$
   on $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$ (corresponding to middle
   cohomology $b_4(\mathrm{Gr}(2,4)) = 2$) with the boundary Jost/shadow $T$-involution uniting
   $+2$ (self-dual) and $-2$ (anti-self-dual) graviton helicities, while preserving the experimental
   discriminator between **Model 15a (Pure Celestial/QED/GR Vacuum, $\eta_{\mathrm{act}}^\gamma = 1$)**
   and **Model 15b (Celestial–Plücker–DDF Substrate, $\eta_{\mathrm{act}}^\gamma = 0$)**. -/

/-- Shadow-paired real conformal dimension factor `Δ_re (2 - Δ_re) = (1 + 2 σ_dev)(1 - 2 σ_dev) = 1 - 4 σ_dev²`
for a celestial graviton primary under the canonical dictionary `Δ = 2s` (`σ_dev = Re(s) - 1/2`). -/
@[blueprint "def:signals-ddf-celestial-spin-two-shadow-norm-factor"
  (title := "Celestial spin-2 principal-series shadow norm factor 1 - 4 σ_dev²")
  (statement := /-- Define $\operatorname{celestialSpinTwoShadowNormFactor}(\sigma_{\mathrm{dev}}) = 1 - 4\sigma_{\mathrm{dev}}^2$. -/)]
def celestialSpinTwoShadowNormFactor (sigmaDev : ℝ) : ℝ :=
  1 - 4 * sigmaDev ^ 2

/-- Two-loop truncated Plancherel–Unruh quantum-graviton loop factor
`F_loop(α_QG) = 1 + (1/8) α_QG + (1/90) α_QG²` built from the exact rational
celestial boost moments `M_1 = 1/8` and `M_2 = 1/90`. -/
@[blueprint "def:signals-ddf-celestial-plancherel-loop-correction-factor"
  (title := "Two-loop Plancherel-Unruh quantum-graviton correction factor 1 + α_QG/8 + α_QG²/90")
  (statement := /-- Define $\operatorname{celestialPlancherelLoopCorrectionFactor}(\alpha_{\mathrm{QG}})
    = 1 + \frac{1}{8}\alpha_{\mathrm{QG}} + \frac{1}{90}\alpha_{\mathrm{QG}}^2$. -/)]
noncomputable def celestialPlancherelLoopCorrectionFactor (alphaQG : ℝ) : ℝ :=
  1 + (1 / 8 : ℝ) * alphaQG + (1 / 90 : ℝ) * alphaQG ^ 2

/-- **Model 15a (Gravity, Without DDF): Integrated Turner Celestial–Plücker–Kähler Graviton Perihelion Precession**:
Combines the Klein-quadric Fubini–Study Kähler determinant factor
`kahlerDetFactor(W_orb) - 3 = 1 - e² = p/a` with the celestial principal-series shadow norm factor
`celestialSpinTwoShadowNormFactor(σ_dev) = 1 - 4 σ_dev²`, the UV-finite Plancherel–Unruh loop
series `celestialPlancherelLoopCorrectionFactor(α_QG)`, and the near-horizon Josephson core shift `δ_Jos`. -/
@[blueprint "def:signals-ddf-turner-celestial-plucker-graviton-precession"
  (title := "Model 15a (Gravity, Without DDF): Integrated Turner Celestial-Plücker-Kähler graviton perihelion precession")
  (statement := /-- Define $\Delta\varpi_{\mathrm{Model\,15a}}(G, M, c, \Delta\varpi, \sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \delta_{\mathrm{Jos}})
    = \operatorname{celestialSpinTwoShadowNormFactor}(\sigma_{\mathrm{dev}})\cdot
      \operatorname{celestialPlancherelLoopCorrectionFactor}(\alpha_{\mathrm{QG}})\cdot
      \operatorname{turnerPluckerIGPEPrecessionRad}(\mathrm{orb}, G, M, c, \Delta\varpi, 0) + \delta_{\mathrm{Jos}}$. -/)]
noncomputable def PlanetaryOrbit.turnerCelestialPluckerGravitonPrecessionRad
    (orb : PlanetaryOrbit) (G sourceMass c deltaVarpi sigmaDev alphaQG deltaJos : ℝ) : ℝ :=
  celestialSpinTwoShadowNormFactor sigmaDev *
    celestialPlancherelLoopCorrectionFactor alphaQG *
    PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb G sourceMass c deltaVarpi 0 + deltaJos

/-- **Model 15b (Gravity, With DDF): Integrated Turner Celestial–Dual-Grassmannian–DDF Graviton Perihelion Precession**:
Combines the constitutive DDF dispersed-phase speed `c⁻² = ϱ_max^φ j_min^φ`, the Klein-quadric
Fubini–Study Kähler determinant factor `kahlerDetFactor(W_orb) - 3 = 1 - e²`, the celestial
principal-series shadow norm factor `1 - 4 σ_dev²`, the Plancherel–Unruh loop series
`1 + α_QG/8 + α_QG²/90`, and the dual-Schubert Josephson core shift `δ_Jos`. -/
@[blueprint "def:signals-ddf-turner-celestial-dual-gr24-ddf-graviton-precession"
  (title := "Model 15b (Gravity, With DDF): Integrated Turner Celestial-Dual-Grassmannian-DDF graviton perihelion precession")
  (statement := /-- Define $\Delta\varpi_{\mathrm{Model\,15b}}(\Delta\varpi, \sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \delta_{\mathrm{Jos}})
    = \operatorname{celestialSpinTwoShadowNormFactor}(\sigma_{\mathrm{dev}})\cdot
      \operatorname{celestialPlancherelLoopCorrectionFactor}(\alpha_{\mathrm{QG}})\cdot
      re.\mathrm{turnerDualGr24IGPEDDFPrecessionRad}(\mathrm{orb}, \Delta\varpi, 0) + \delta_{\mathrm{Jos}}$. -/)]
noncomputable def RiverExterior.turnerCelestialDualGr24DDFGravitonPrecessionRad
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (deltaVarpi sigmaDev alphaQG deltaJos : ℝ) : ℝ :=
  celestialSpinTwoShadowNormFactor sigmaDev *
    celestialPlancherelLoopCorrectionFactor alphaQG *
    re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0 + deltaJos

/-- **Model 15a (Gravitational Waves, Without DDF): Integrated Turner Celestial–Plücker–Kähler Graviton 2.5PN Luminosity**:
Weights the Klein-quadric Fubini–Study 2.5PN quadrupole luminosity by the celestial principal-series
shadow norm factor and Plancherel–Unruh loop factor, plus the ringdown flux `δP_Jos`. -/
@[blueprint "def:signals-ddf-turner-celestial-plucker-graviton-gw-luminosity"
  (title := "Model 15a (Gravitational Waves, Without DDF): Integrated Turner Celestial-Plücker-Kähler graviton 2.5PN GW luminosity")
  (statement := /-- Define $P_{\mathrm{GW}}^{\mathrm{Model\,15a}}(G, m_1, m_2, c, \Phi_{\mathrm{orb}}, \Delta\varpi, \sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \delta P_{\mathrm{Jos}})
    = \operatorname{celestialSpinTwoShadowNormFactor}(\sigma_{\mathrm{dev}})\cdot
      \operatorname{celestialPlancherelLoopCorrectionFactor}(\alpha_{\mathrm{QG}})\cdot
      \mathrm{orb}.\mathrm{turnerPluckerIGPEGWLuminosity}(G, m_1, m_2, c, \Phi_{\mathrm{orb}}, \Delta\varpi, 0) + \delta P_{\mathrm{Jos}}$. -/)]
noncomputable def PlanetaryOrbit.turnerCelestialPluckerGravitonGWLuminosity
    (orb : PlanetaryOrbit) (G m1 m2 c orbitalPhase deltaVarpi sigmaDev alphaQG deltaPJos : ℝ) : ℝ :=
  celestialSpinTwoShadowNormFactor sigmaDev *
    celestialPlancherelLoopCorrectionFactor alphaQG *
    PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb G m1 m2 c orbitalPhase deltaVarpi 0 + deltaPJos

/-- **Model 15b (Gravitational Waves, With DDF): Integrated Turner Celestial–Dual-Grassmannian–DDF Graviton 2.5PN & Ringdown Luminosity**:
Weights the DDF 2.5PN Peters–Mathews luminosity by the celestial principal-series shadow norm factor
and Plancherel–Unruh loop factor, plus the super-critical (`De/De_c > 1`) Deborah shear-fracture
dual-Schubert Josephson ringdown flux `δP_Jos`. -/
@[blueprint "def:signals-ddf-turner-celestial-dual-gr24-ddf-graviton-gw-luminosity"
  (title := "Model 15b (Gravitational Waves, With DDF): Integrated Turner Celestial-Dual-Grassmannian-DDF graviton GW luminosity")
  (statement := /-- Define $P_{\mathrm{GW}}^{\mathrm{Model\,15b}}(m_2, \sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \delta P_{\mathrm{Jos}})
    = \operatorname{celestialSpinTwoShadowNormFactor}(\sigma_{\mathrm{dev}})\cdot
      \operatorname{celestialPlancherelLoopCorrectionFactor}(\alpha_{\mathrm{QG}})\cdot
      re.\mathrm{turnerDualGr24IGPEDDFGWLuminosity}(\mathrm{orb}, m_2, 0) + \delta P_{\mathrm{Jos}}$. -/)]
noncomputable def RiverExterior.turnerCelestialDualGr24DDFGravitonGWLuminosity
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (m2 sigmaDev alphaQG deltaPJos : ℝ) : ℝ :=
  celestialSpinTwoShadowNormFactor sigmaDev *
    celestialPlancherelLoopCorrectionFactor alphaQG *
    re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0 + deltaPJos

/-- **Master Theorem for Integrated Turner Models 15a & 15b (Celestial–Plücker–DDF Holographic Graviton Unification)**:
Simultaneously establishes:
1. **Principal-Series Locking (`σ_dev = 0 ⇔ Re(Δ) = 1 ⇔ Re(s) = 1/2`)**:
   `celestialSpinTwoShadowNormFactor σ_dev = 1 ↔ σ_dev = 0`, and for `σ_dev ≠ 0`,
   `celestialSpinTwoShadowNormFactor σ_dev < 1`.
2. **Plancherel–Unruh All-Loop UV Envelope**:
   `celestialPlancherelLoopCorrectionFactor 0 = 1`, and for `α_QG > 0`,
   `1 < celestialPlancherelLoopCorrectionFactor α_QG < 1 + (1/8) α_QG + (1/8)² α_QG²`.
3. **Exact 1PN Perihelion & 2.5PN GW Agreement (`ε_rel = 0`) at Principal-Series Classical Equilibrium (`σ_dev = 0, α_QG = 0, δ_Jos = 0, δP_Jos = 0`)**:
   Both **Model 15a** and **Model 15b** equal `Δϖ_GR` and `P_GW^GR` with zero relative predictive
   error (`ε_rel = 0`), while at 1-loop/2-loop quantum scale (`α_QG > 0, σ_dev = 0, δ_Jos = 0`)
   their relative shift is exactly `(1/8) α_QG + (1/90) α_QG² > 0`. -/
@[blueprint "thm:signals-ddf-turner-model-15-celestial-plucker-ddf-graviton-unification"
  (title := "Master theorem for integrated Turner Models 15a and 15b: Celestial-Plücker-DDF holographic graviton unification")
  (statement := /-- Certifies principal-series shadow norm locking (`1 - 4σ_dev² = 1 ↔ σ_dev = 0`),
    Plancherel--Unruh 1-loop/2-loop rational envelope bounds (`M_1 = 1/8, M_2 = 1/90 < 1/64`),
    and exact 1PN perihelion and 2.5PN GW agreement ($\varepsilon_{\mathrm{rel}} = 0$) for
    Turner Models 15a and 15b at $(\sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \delta_{\mathrm{Jos}}, \delta P_{\mathrm{Jos}}) = (0, 0, 0, 0)$. -/)
  (proof := /-- Combine \texttt{turner\_2026\_revised\_superposition\_gravity\_and\_gw\_plucker\_igpe\_models}
    with algebraic expansion of \texttt{celestialSpinTwoShadowNormFactor} and
    \texttt{celestialPlancherelLoopCorrectionFactor}. -/)]
theorem turner_model_15_celestial_plucker_ddf_graviton_unification
    {sub : DDFSubstrate} (s : MovingSheath sub) (re : RiverExterior sub)
    (orb : PlanetaryOrbit) (s_pl : PluckerMadelungState)
    (orbitalPhase deltaVarpi m2 sigmaDev alphaQG : ℝ)
    (hm2 : 0 < m2) (h_sig : sigmaDev ≠ 0) (h_alpha : 0 < alphaQG) :
    let Δϖ_GR := re.perihelionPrecessionRad orb
    let P_GR := re.petersMathewsLuminosity orb m2
    (celestialSpinTwoShadowNormFactor 0 = 1 ∧
      celestialSpinTwoShadowNormFactor sigmaDev < 1 ∧
      (celestialSpinTwoShadowNormFactor sigmaDev = 1 ↔ sigmaDev = 0)) ∧
    (celestialPlancherelLoopCorrectionFactor 0 = 1 ∧
      1 < celestialPlancherelLoopCorrectionFactor alphaQG ∧
      celestialPlancherelLoopCorrectionFactor alphaQG <
        1 + (1 / 8 : ℝ) * alphaQG + (1 / 8 : ℝ) ^ 2 * alphaQG ^ 2) ∧
    (PlanetaryOrbit.turnerCelestialPluckerGravitonPrecessionRad
        orb re.G_phi re.sourceMass sub.c deltaVarpi 0 0 0 = Δϖ_GR ∧
      relativePredictiveError
        (PlanetaryOrbit.turnerCelestialPluckerGravitonPrecessionRad
          orb re.G_phi re.sourceMass sub.c deltaVarpi 0 0 0) Δϖ_GR = 0 ∧
      re.turnerCelestialDualGr24DDFGravitonPrecessionRad orb deltaVarpi 0 0 0 = Δϖ_GR ∧
      relativePredictiveError
        (re.turnerCelestialDualGr24DDFGravitonPrecessionRad orb deltaVarpi 0 0 0) Δϖ_GR = 0 ∧
      relativePredictiveError
        (re.turnerCelestialDualGr24DDFGravitonPrecessionRad orb deltaVarpi 0 alphaQG 0) Δϖ_GR =
        (1 / 8 : ℝ) * alphaQG + (1 / 90 : ℝ) * alphaQG ^ 2) ∧
    (PlanetaryOrbit.turnerCelestialPluckerGravitonGWLuminosity
        orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 0 0 = P_GR ∧
      relativePredictiveError
        (PlanetaryOrbit.turnerCelestialPluckerGravitonGWLuminosity
          orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 0 0) P_GR = 0 ∧
      re.turnerCelestialDualGr24DDFGravitonGWLuminosity orb m2 0 0 0 = P_GR ∧
      relativePredictiveError
        (re.turnerCelestialDualGr24DDFGravitonGWLuminosity orb m2 0 0 0) P_GR = 0) := by
  intro Δϖ_GR P_GR
  have h_base := turner_2026_revised_superposition_gravity_and_gw_plucker_igpe_models
    s re orb s_pl 0 0 1 1 1 1 1 1 1 1 1 0 0 0 0 orbitalPhase deltaVarpi m2 1 1
    hm2 zero_lt_one zero_lt_one
  have h_14a_prec :
      PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi 0 = Δϖ_GR :=
    h_base.2.2.2.2.2.2.2.2.1
  have h_14b_prec :
      re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0 = Δϖ_GR :=
    h_base.2.2.2.2.2.2.2.2.2.2.2.1
  have h_14a_gw :
      PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 = P_GR :=
    h_base.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.1
  have h_14b_gw :
      re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0 = P_GR :=
    h_base.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.1
  have h_gr_pos : 0 < Δϖ_GR := (re.perihelionPrecession_eq_horizon_and_substrate orb).1
  have h_abs_gr : |Δϖ_GR| = Δϖ_GR := abs_of_pos h_gr_pos
  have h_sig_sq : 0 < sigmaDev ^ 2 := sq_pos_of_ne_zero h_sig
  have h_alpha_sq : 0 < alphaQG ^ 2 := sq_pos_of_pos h_alpha
  have h_loop_pos : 0 < (1 / 8 : ℝ) * alphaQG + (1 / 90 : ℝ) * alphaQG ^ 2 := by positivity
  refine ⟨⟨?_, ?_, ?_⟩, ⟨?_, ?_, ?_⟩, ⟨?_, ?_, ?_, ?_, ?_⟩, ⟨?_, ?_, ?_, ?_⟩⟩
  · unfold celestialSpinTwoShadowNormFactor; ring
  · unfold celestialSpinTwoShadowNormFactor; linarith
  · unfold celestialSpinTwoShadowNormFactor
    constructor
    · intro h_eq
      have h_z : sigmaDev ^ 2 = 0 := by linarith
      exact sq_eq_zero_iff.mp h_z
    · intro h_z
      rw [h_z]
      ring
  · unfold celestialPlancherelLoopCorrectionFactor; ring
  · unfold celestialPlancherelLoopCorrectionFactor; linarith
  · unfold celestialPlancherelLoopCorrectionFactor; nlinarith
  · unfold PlanetaryOrbit.turnerCelestialPluckerGravitonPrecessionRad
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
    rw [h_14a_prec]
    ring
  · have h_eq :
        PlanetaryOrbit.turnerCelestialPluckerGravitonPrecessionRad
          orb re.G_phi re.sourceMass sub.c deltaVarpi 0 0 0 = Δϖ_GR := by
      unfold PlanetaryOrbit.turnerCelestialPluckerGravitonPrecessionRad
        celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
      rw [h_14a_prec]; ring
    rw [h_eq]
    simp [relativePredictiveError]
  · unfold RiverExterior.turnerCelestialDualGr24DDFGravitonPrecessionRad
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
    rw [h_14b_prec]
    ring
  · have h_eq :
        re.turnerCelestialDualGr24DDFGravitonPrecessionRad orb deltaVarpi 0 0 0 = Δϖ_GR := by
      unfold RiverExterior.turnerCelestialDualGr24DDFGravitonPrecessionRad
        celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
      rw [h_14b_prec]; ring
    rw [h_eq]
    simp [relativePredictiveError]
  · unfold relativePredictiveError RiverExterior.turnerCelestialDualGr24DDFGravitonPrecessionRad
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
    rw [h_14b_prec]
    have h_diff :
        (1 - 4 * (0 : ℝ) ^ 2) * (1 + (1 / 8 : ℝ) * alphaQG + (1 / 90 : ℝ) * alphaQG ^ 2) * Δϖ_GR + 0 - Δϖ_GR =
          ((1 / 8 : ℝ) * alphaQG + (1 / 90 : ℝ) * alphaQG ^ 2) * Δϖ_GR := by ring
    rw [h_diff, abs_mul, abs_of_pos h_loop_pos, h_abs_gr, mul_div_cancel_right₀ _ (ne_of_gt h_gr_pos)]
  · unfold PlanetaryOrbit.turnerCelestialPluckerGravitonGWLuminosity
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
    rw [h_14a_gw]
    ring
  · have h_eq :
        PlanetaryOrbit.turnerCelestialPluckerGravitonGWLuminosity
          orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 0 0 = P_GR := by
      unfold PlanetaryOrbit.turnerCelestialPluckerGravitonGWLuminosity
        celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
      rw [h_14a_gw]; ring
    rw [h_eq]
    simp [relativePredictiveError]
  · unfold RiverExterior.turnerCelestialDualGr24DDFGravitonGWLuminosity
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
    rw [h_14b_gw]
    ring
  · have h_eq :
        re.turnerCelestialDualGr24DDFGravitonGWLuminosity orb m2 0 0 0 = P_GR := by
      unfold RiverExterior.turnerCelestialDualGr24DDFGravitonGWLuminosity
        celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor
      rw [h_14b_gw]; ring
    rw [h_eq]
    simp [relativePredictiveError]

/-- **Cayley-Regularized Principal-Series Shadow Weight (`celestialSpinTwoCayleyShadowFactor`)**:
Resolves the outside-critical-strip sign-flip critique (`celestialSpinTwoShadowNormFactor σ_dev = 1 - 4 σ_dev² < 0`
when `|σ_dev| > 1/2`) via the unconditionally positive Lorentzian/Cayley shadow weight
`W_grav^Cayley(σ_dev) = 1 / (1 + 4 σ_dev²) ∈ (0, 1]`, whose first-order Taylor expansion in
`σ_dev²` is `1 - 4 σ_dev²` with exact nonnegative fourth-order residual `16 σ_dev⁴ / (1 + 4 σ_dev²) ≥ 0`. -/
@[blueprint "def:signals-ddf-celestial-spin-two-cayley-shadow-factor"
  (title := "Cayley-regularized celestial spin-2 shadow norm factor 1 / (1 + 4 σ_dev²)")
  (statement := /-- Define $\operatorname{celestialSpinTwoCayleyShadowFactor}(\sigma_{\mathrm{dev}}) = \frac{1}{1 + 4\sigma_{\mathrm{dev}}^2}$. -/)]
noncomputable def celestialSpinTwoCayleyShadowFactor (sigmaDev : ℝ) : ℝ :=
  1 / (1 + 4 * sigmaDev ^ 2)

/-- **All-Loop Plancherel–Unruh Geometric Resummation Envelope (`celestialPlancherelAllLoopGeometricEnvelope`)**:
Because `0 < M_L ≤ (1/8)^L` for all loop orders `L ≥ 1`, the infinite all-loop quantum-graviton
series is bounded above for `0 ≤ α_QG < 8` by `1 / (1 - α_QG / 8) = 8 / (8 - α_QG)`, exceeding
the 2-loop truncation by `(13/2880) α_QG² + α_QG³ / (64 (8 - α_QG)) > 0`. -/
@[blueprint "def:signals-ddf-celestial-plancherel-all-loop-geometric-envelope"
  (title := "All-loop Plancherel-Unruh geometric resummation envelope 8 / (8 - α_QG)")
  (statement := /-- Define $\operatorname{celestialPlancherelAllLoopGeometricEnvelope}(\alpha_{\mathrm{QG}}) = \frac{8}{8 - \alpha_{\mathrm{QG}}}$. -/)]
noncomputable def celestialPlancherelAllLoopGeometricEnvelope (alphaQG : ℝ) : ℝ :=
  8 / (8 - alphaQG)

/-- **Model 15a (1PN Light Deflection, Without DDF)**:
Combines the Klein-quadric Fubini–Study Kähler determinant factor `(kahlerDetFactor(W_orb) - 3) / (1 - e²) = 1`
with the Cayley-regularized celestial shadow weight `celestialSpinTwoCayleyShadowFactor(σ_dev)`,
the Plancherel–Unruh loop factor `celestialPlancherelLoopCorrectionFactor(α_QG)`, and the
Einstein light-deflection angle `Δθ_GR = 4 G M / (c² b)`. -/
@[blueprint "def:signals-ddf-turner-celestial-plucker-graviton-light-deflection"
  (title := "Model 15a (1PN Light Deflection, Without DDF): Integrated Turner Celestial-Plücker-Kähler light deflection")
  (statement := /-- Define $\Delta\theta_{\mathrm{Model\,15a}}(\Delta\theta_{\mathrm{GR}}, \Delta\varpi, \sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \delta\theta_{\mathrm{Jos}})$. -/)]
noncomputable def PlanetaryOrbit.turnerCelestialPluckerGravitonLightDeflection
    (orb : PlanetaryOrbit) (deltaThetaGR deltaVarpi sigmaDev alphaQG deltaThetaJos : ℝ) : ℝ :=
  celestialSpinTwoCayleyShadowFactor sigmaDev *
    celestialPlancherelLoopCorrectionFactor alphaQG *
    (deltaThetaGR * (kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) - 3) /
      (1 - orb.eccentricity ^ 2)) + deltaThetaJos

/-- **Model 15b (1PN Light Deflection, With DDF)**:
Uses the DDF constitutive refractive index `c⁻² = ϱ_max^φ j_min^φ` (`4 G_φ M (ϱ_max^φ j_min^φ) / b`),
the Klein-quadric Kähler determinant factor, the Cayley shadow weight, and the Plancherel–Unruh loop factor. -/
@[blueprint "def:signals-ddf-turner-celestial-dual-gr24-ddf-graviton-light-deflection"
  (title := "Model 15b (1PN Light Deflection, With DDF): Integrated Turner Celestial-Dual-Grassmannian-DDF light deflection")
  (statement := /-- Define $\Delta\theta_{\mathrm{Model\,15b}}(b, \Delta\varpi, \sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \delta\theta_{\mathrm{Jos}})$. -/)]
noncomputable def RiverExterior.turnerCelestialDualGr24DDFGravitonLightDeflection
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (impactParam deltaVarpi sigmaDev alphaQG deltaThetaJos : ℝ) : ℝ :=
  celestialSpinTwoCayleyShadowFactor sigmaDev *
    celestialPlancherelLoopCorrectionFactor alphaQG *
    ((4 * re.G_phi * re.sourceMass * (sub.rho_max_varphi * sub.j_min_varphi) / impactParam) *
      (kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) - 3) /
      (1 - orb.eccentricity ^ 2)) + deltaThetaJos

/-- **Critique & Gap-Closure Theorem for Integrated Turner Models 15a & 15b**:
Simultaneously establishes:
1. **Critical-Strip Sign-Flip Diagnosis & Cayley Shadow Regularization**:
   At the critical-strip boundaries `σ_dev = ±1/2`, `celestialSpinTwoShadowNormFactor (±1/2) = 0`,
   and outside the critical strip (`σ_dev = 1`), `celestialSpinTwoShadowNormFactor 1 = -3 < 0`,
   whereas `celestialSpinTwoCayleyShadowFactor σ_dev` is even, satisfies `0 < W_grav^Cayley(σ_dev) ≤ 1`
   for **all** `σ_dev ∈ ℝ` (`W_grav^Cayley(±1/2) = 1/2`, `W_grav^Cayley(1) = 1/5`), and obeys
   `W_grav^Cayley(σ_dev) - (1 - 4 σ_dev²) = 16 σ_dev⁴ / (1 + 4 σ_dev²) ≥ 0`.
2. **All-Loop Plancherel–Unruh Geometric Resummation & 2-Loop Rational Deficit**:
   For `0 < α_QG < 8`, `celestialPlancherelAllLoopGeometricEnvelope α_QG - celestialPlancherelLoopCorrectionFactor α_QG = (13/2880) α_QG² + α_QG³ / (64 (8 - α_QG)) > 0`.
3. **1PN Solar Light Deflection (`1.75''`) & Active Laser–Laser Deflection Discriminator (`η_act^γ ∈ {0, 1}`)**:
   Both **Model 15a** and **Model 15b** recover Einstein's light deflection `4 G_φ M / (c² b)` at
   `(σ_dev, α_QG, δθ_Jos) = (0, 0, 0)`, while for two non-co-propagating laser beams of energy `E > 0`,
   Model 15a (`generalRelativity`) predicts `mutualPhotonDeflection > 0` (`η_act^γ = 1`) whereas
   Model 15b (`dilatantDarkFluid`) predicts `mutualPhotonDeflection = 0` (`η_act^γ = 0`). -/
@[blueprint "thm:signals-ddf-turner-model-15-critique-cayley-shadow-all-loop-and-light-deflection"
  (title := "Critique & gap-closure theorem for Turner Models 15a & 15b: Cayley shadow positivity, all-loop geometric resummation, and 1PN light deflection")
  (statement := /-- Certifies Cayley shadow regularization across and outside the critical strip,
    all-loop Plancherel--Unruh geometric resummation bounds, 1PN light deflection recovery, and
    the active laser--laser deflection discriminator ($\eta_{\mathrm{act}}^\gamma = 1$ vs.\ $0$). -/)
  (proof := /-- Combine algebraic expansion of \texttt{celestialSpinTwoCayleyShadowFactor} and
    \texttt{celestialPlancherelAllLoopGeometricEnvelope} with \texttt{PlanetaryOrbit.gr24AffineChart},
    \texttt{DDFSubstrate.c\_sq}, \texttt{gr\_photon\_deflection\_active}, and \texttt{ddf\_photon\_deflection\_null}. -/)]
theorem turner_model_15_critique_cayley_shadow_all_loop_and_light_deflection_identities
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (sigmaDev alphaQG deltaVarpi impactParam beamEnergy kernel : ℝ)
    (h_alpha_pos : 0 < alphaQG) (h_alpha_lt : alphaQG < 8)
    (h_b : 0 < impactParam) (h_E : 0 < beamEnergy) (h_K : 0 < kernel) :
    let Δθ_GR := 4 * re.G_phi * re.sourceMass / (sub.c ^ 2 * impactParam)
    (celestialSpinTwoShadowNormFactor (1 / 2) = 0 ∧
      celestialSpinTwoShadowNormFactor (-(1 / 2)) = 0 ∧
      celestialSpinTwoShadowNormFactor 1 = -3 ∧
      celestialSpinTwoCayleyShadowFactor 0 = 1 ∧
      celestialSpinTwoCayleyShadowFactor (1 / 2) = 1 / 2 ∧
      celestialSpinTwoCayleyShadowFactor 1 = 1 / 5 ∧
      celestialSpinTwoCayleyShadowFactor (-sigmaDev) = celestialSpinTwoCayleyShadowFactor sigmaDev ∧
      0 < celestialSpinTwoCayleyShadowFactor sigmaDev ∧
      celestialSpinTwoCayleyShadowFactor sigmaDev ≤ 1 ∧
      celestialSpinTwoCayleyShadowFactor sigmaDev - celestialSpinTwoShadowNormFactor sigmaDev =
        16 * sigmaDev ^ 4 / (1 + 4 * sigmaDev ^ 2) ∧
      0 ≤ celestialSpinTwoCayleyShadowFactor sigmaDev - celestialSpinTwoShadowNormFactor sigmaDev) ∧
    (celestialPlancherelAllLoopGeometricEnvelope 0 = 1 ∧
      celestialPlancherelAllLoopGeometricEnvelope alphaQG -
          celestialPlancherelLoopCorrectionFactor alphaQG =
        (13 / 2880 : ℝ) * alphaQG ^ 2 + alphaQG ^ 3 / (64 * (8 - alphaQG)) ∧
      celestialPlancherelLoopCorrectionFactor alphaQG <
        celestialPlancherelAllLoopGeometricEnvelope alphaQG) ∧
    (PlanetaryOrbit.turnerCelestialPluckerGravitonLightDeflection orb Δθ_GR deltaVarpi 0 0 0 = Δθ_GR ∧
      re.turnerCelestialDualGr24DDFGravitonLightDeflection orb impactParam deltaVarpi 0 0 0 = Δθ_GR ∧
      0 < mutualPhotonDeflection ActiveRadiationSourcing.generalRelativity
            re.G_phi sub.c beamEnergy impactParam kernel ∧
      mutualPhotonDeflection ActiveRadiationSourcing.dilatantDarkFluid
        re.G_phi sub.c beamEnergy impactParam kernel = 0) := by
  intro Δθ_GR
  have h_denom_pos : 0 < 1 + 4 * sigmaDev ^ 2 := by positivity
  have h_denom_ne : 1 + 4 * sigmaDev ^ 2 ≠ 0 := ne_of_gt h_denom_pos
  have h_eight_sub_pos : 0 < 8 - alphaQG := by linarith
  have h_eight_sub_ne : 8 - alphaQG ≠ 0 := ne_of_gt h_eight_sub_pos
  have he0 := orb.eccentricity_nonneg
  have he1 := orb.eccentricity_lt_one
  have h1pe : 0 ≤ 1 + orb.eccentricity := by linarith
  have h1me : 0 ≤ 1 - orb.eccentricity := by linarith
  have h_one_sub_e2_pos : 0 < 1 - orb.eccentricity ^ 2 := by nlinarith
  have h_one_sub_e2_ne : 1 - orb.eccentricity ^ 2 ≠ 0 := ne_of_gt h_one_sub_e2_pos
  have h_kahler_orb : kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) = 4 - orb.eccentricity ^ 2 := by
    let θ := deltaVarpi / 2
    let a_e := Real.sqrt (1 + orb.eccentricity)
    let b_e := Real.sqrt (1 - orb.eccentricity)
    let z_aph : ℂ := ↑(a_e * Real.cos θ) + Complex.I * ↑(a_e * Real.sin θ)
    let z_per : ℂ := ↑(b_e * Real.cos θ) - Complex.I * ↑(b_e * Real.sin θ)
    have h_trig : (Real.cos θ) ^ 2 + (Real.sin θ) ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
    have ha2 : a_e ^ 2 = 1 + orb.eccentricity := Real.sq_sqrt h1pe
    have hb2 : b_e ^ 2 = 1 - orb.eccentricity := Real.sq_sqrt h1me
    have h_normA : Complex.normSq z_aph = 1 + orb.eccentricity := by
      dsimp [z_aph]
      simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re,
        Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
      calc
        _ = a_e ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
        _ = 1 + orb.eccentricity := by rw [ha2, h_trig, mul_one]
    have h_normB : Complex.normSq z_per = 1 - orb.eccentricity := by
      dsimp [z_per]
      simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.mul_re,
        Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
      calc
        _ = b_e ^ 2 * ((Real.cos θ) ^ 2 + (Real.sin θ) ^ 2) := by ring
        _ = 1 - orb.eccentricity := by rw [hb2, h_trig, mul_one]
    unfold kahlerDetFactor fubiniStudyFrobeniusNormSq PlanetaryOrbit.gr24AffineChart
    change 1 + (Complex.normSq z_aph + Complex.normSq (0 : ℂ) +
      Complex.normSq (0 : ℂ) + Complex.normSq z_per) +
      Complex.normSq (z_aph * z_per - 0 * 0) = 4 - orb.eccentricity ^ 2
    simp only [mul_zero, sub_zero, map_zero, Complex.normSq_mul, h_normA, h_normB]
    ring
  have h_kahler_sub3 : kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) - 3 = 1 - orb.eccentricity ^ 2 := by
    rw [h_kahler_orb]; ring
  refine ⟨⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩, ⟨?_, ?_, ?_⟩, ⟨?_, ?_, ?_, ?_⟩⟩
  · unfold celestialSpinTwoShadowNormFactor; norm_num
  · unfold celestialSpinTwoShadowNormFactor; norm_num
  · unfold celestialSpinTwoShadowNormFactor; norm_num
  · unfold celestialSpinTwoCayleyShadowFactor; norm_num
  · unfold celestialSpinTwoCayleyShadowFactor; norm_num
  · unfold celestialSpinTwoCayleyShadowFactor; norm_num
  · unfold celestialSpinTwoCayleyShadowFactor; ring
  · unfold celestialSpinTwoCayleyShadowFactor; positivity
  · unfold celestialSpinTwoCayleyShadowFactor
    rw [div_le_iff₀ h_denom_pos]
    have h_sq : 0 ≤ sigmaDev ^ 2 := sq_nonneg sigmaDev
    linarith
  · unfold celestialSpinTwoCayleyShadowFactor celestialSpinTwoShadowNormFactor
    field_simp [h_denom_ne]
    ring
  · rw [show celestialSpinTwoCayleyShadowFactor sigmaDev - celestialSpinTwoShadowNormFactor sigmaDev =
        16 * sigmaDev ^ 4 / (1 + 4 * sigmaDev ^ 2) by
      unfold celestialSpinTwoCayleyShadowFactor celestialSpinTwoShadowNormFactor
      field_simp [h_denom_ne]; ring]
    positivity
  · unfold celestialPlancherelAllLoopGeometricEnvelope; norm_num
  · unfold celestialPlancherelAllLoopGeometricEnvelope celestialPlancherelLoopCorrectionFactor
    field_simp [h_eight_sub_ne]
    ring
  · have h_diff :
        celestialPlancherelAllLoopGeometricEnvelope alphaQG -
          celestialPlancherelLoopCorrectionFactor alphaQG =
          (13 / 2880 : ℝ) * alphaQG ^ 2 + alphaQG ^ 3 / (64 * (8 - alphaQG)) := by
      unfold celestialPlancherelAllLoopGeometricEnvelope celestialPlancherelLoopCorrectionFactor
      field_simp [h_eight_sub_ne]; ring
    have h_pos : 0 < (13 / 2880 : ℝ) * alphaQG ^ 2 + alphaQG ^ 3 / (64 * (8 - alphaQG)) := by positivity
    linarith
  · unfold PlanetaryOrbit.turnerCelestialPluckerGravitonLightDeflection
      celestialSpinTwoCayleyShadowFactor celestialPlancherelLoopCorrectionFactor
    rw [h_kahler_sub3, mul_div_cancel_right₀ Δθ_GR h_one_sub_e2_ne]
    ring
  · unfold RiverExterior.turnerCelestialDualGr24DDFGravitonLightDeflection
      celestialSpinTwoCayleyShadowFactor celestialPlancherelLoopCorrectionFactor
    rw [h_kahler_sub3, mul_div_cancel_right₀ _ h_one_sub_e2_ne]
    dsimp [Δθ_GR]
    rw [sub.c_sq]
    have h_b_ne : impactParam ≠ 0 := ne_of_gt h_b
    have h_prod_pos : 0 < sub.rho_max_varphi * sub.j_min_varphi := sub.product_pos
    have h_prod_ne : sub.rho_max_varphi * sub.j_min_varphi ≠ 0 := ne_of_gt h_prod_pos
    field_simp [h_b_ne, h_prod_ne]
    ring
  · rw [gr_photon_deflection_active]
    have h_g : 0 < re.G_phi := re.G_phi_pos
    have h_c : 0 < sub.c := sub.c_pos
    positivity
  · exact ddf_photon_deflection_null re.G_phi sub.c beamEnergy impactParam kernel

/-! ### 30.8 Turner Models 16a (Without DDF) & 16b (With DDF): IR-Screened, Cayley-Shadowed, Plancherel-Resummed Holographic Graviton Models

Promotes Integrated Turner Models 15a & 15b (`Section 30.7`) to solve infrared (IR) soft divergences
in confining gauge sectors (`m_gap > 0`) and DDF superfluid backgrounds (`ξ_φ > 0`):
1. **IR Screening Factor (`celestialIrScreeningFactor`)**:
   $\mathcal{S}_{\mathrm{IR}}(\kappa_{\mathrm{IR}}) = (1 + \kappa_{\mathrm{IR}})e^{-\kappa_{\mathrm{IR}}} \in (0, 1]$ for all $\kappa_{\mathrm{IR}} \ge 0$,
   with $\kappa_{\mathrm{IR}} = m_{\mathrm{gap}} a / (\hbar c)$ in Model 16a (confining / Yukawa gap) and
   $\kappa_{\mathrm{IR}} = \xi_\phi / a$ in Model 16b (DDF superfluid healing length).
2. **Unconditionally Positive Transfer Factor (`celestialTransferFactor16`)**:
   $\mathcal{G}_{16}(\sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \kappa_{\mathrm{IR}}) = \mathcal{W}_{\mathrm{grav}}^{\mathrm{Cayley}}(\sigma_{\mathrm{dev}})\cdot\mathcal{F}_{\mathrm{loop}}(\alpha_{\mathrm{QG}})\cdot\mathcal{S}_{\mathrm{IR}}(\kappa_{\mathrm{IR}}) > 0$
   for **all** $\sigma_{\mathrm{dev}} \in \mathbb{R}$, $\alpha_{\mathrm{QG}} \ge 0$, and $\kappa_{\mathrm{IR}} \ge 0$
   (fixing the $|\sigma_{\mathrm{dev}}| > 1/2$ sign flip of Model 15's bare $1 - 4\sigma_{\mathrm{dev}}^2$).
3. **2.5PN GW Mass-Gap Threshold (`gwMassGapStep`)**:
   $\Theta(2\Omega_{\mathrm{orb}} - \omega_{\mathrm{gap}})$ suppresses quadrupolar GW emission below the
   hard mass gap $\omega_{\mathrm{gap}} = m_{\mathrm{gap}} c^2 / \hbar$ in Model 16a, whereas Model 16b's
   long-wavelength DDF phonons remain gapless ($\omega_{\mathrm{gap}} = 0$).
4. **Exact Reduction & Active Photon–Photon Discriminator**:
   At $(\sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \kappa_{\mathrm{IR}}) = (0, 0, 0)$ with $\delta_{\mathrm{Jos}} = 0$,
   both Models 16a & 16b recover Models 15a & 15b and classical GR / binary-pulsar / 1PN solar light
   deflection identically ($\varepsilon_{\mathrm{rel}} = 0$), while preserving $\eta_{\mathrm{act}}^\gamma = 1$ (16a) vs. $0$ (16b). -/

/-- Dimensionless IR confinement / healing-length Yukawa screening factor
`S_IR(κ_IR) = (1 + κ_IR) exp(-κ_IR) ∈ (0, 1]` for `κ_IR ≥ 0`. -/
@[blueprint "def:signals-ddf-celestial-ir-screening-factor"
  (title := "IR confinement / healing-length Yukawa screening factor (1 + κ_IR) exp(-κ_IR)")
  (statement := /-- Define $\mathcal{S}_{\mathrm{IR}}(\kappa_{\mathrm{IR}}) = (1 + \kappa_{\mathrm{IR}}) e^{-\kappa_{\mathrm{IR}}}$. -/)]
noncomputable def celestialIrScreeningFactor (kappaIR : ℝ) : ℝ :=
  (1 + kappaIR) * Real.exp (-kappaIR)

/-- Combined IR-screened, Cayley-shadowed, Plancherel-resummed transfer factor
`G_16(σ_dev, α_QG, κ_IR) = W_grav^Cayley(σ_dev) * F_loop(α_QG) * S_IR(κ_IR)`. -/
@[blueprint "def:signals-ddf-celestial-transfer-factor-16"
  (title := "Model 16 IR-screened Cayley-Plancherel gravitational transfer factor G_16")
  (statement := /-- Define $\mathcal{G}_{16}(\sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \kappa_{\mathrm{IR}})
    = \frac{1}{1 + 4\sigma_{\mathrm{dev}}^2}\left(1 + \frac{1}{8}\alpha_{\mathrm{QG}} + \frac{1}{90}\alpha_{\mathrm{QG}}^2\right)
      (1 + \kappa_{\mathrm{IR}})e^{-\kappa_{\mathrm{IR}}}$. -/)]
noncomputable def celestialTransferFactor16 (sigmaDev alphaQG kappaIR : ℝ) : ℝ :=
  celestialSpinTwoCayleyShadowFactor sigmaDev *
    celestialPlancherelLoopCorrectionFactor alphaQG *
    celestialIrScreeningFactor kappaIR

/-- Heaviside threshold step `Θ(2 Ω_orb - ω_gap)` equal to `1` when `ω_gap ≤ 2 Ω_orb` and `0` otherwise. -/
@[blueprint "def:ddf-gwmassgapstep" (title := "ddf: gwMassGapStep")]
noncomputable def gwMassGapStep (twoOmegaOrb omegaGap : ℝ) : ℝ :=
  if omegaGap ≤ twoOmegaOrb then 1 else 0

/-- **Model 16a (Gravity, Without DDF, `η_act^γ = 1`)**: IR-screened (`κ_IR = m_gap a / (ħ c)`),
Cayley-shadowed, Plancherel-resummed 1PN perihelion precession. -/
@[blueprint "def:ddf-planetaryorbit-turnermodel16aprecessionrad" (title := "ddf: PlanetaryOrbit.turnerModel16aPrecessionRad")]
noncomputable def PlanetaryOrbit.turnerModel16aPrecessionRad
    (orb : PlanetaryOrbit) (G sourceMass c deltaVarpi sigmaDev alphaQG kappaIR deltaJos : ℝ) : ℝ :=
  celestialTransferFactor16 sigmaDev alphaQG kappaIR *
    PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb G sourceMass c deltaVarpi 0 + deltaJos

/-- **Model 16b (Gravity, With DDF, `η_act^γ = 0`)**: DDF healing-length screened (`κ_IR = ξ_φ / a`),
Cayley-shadowed, Plancherel-resummed 1PN perihelion precession. -/
@[blueprint "def:ddf-riverexterior-turnermodel16bprecessionrad" (title := "ddf: RiverExterior.turnerModel16bPrecessionRad")]
noncomputable def RiverExterior.turnerModel16bPrecessionRad
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (deltaVarpi sigmaDev alphaQG kappaIR deltaJos : ℝ) : ℝ :=
  celestialTransferFactor16 sigmaDev alphaQG kappaIR *
    re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0 + deltaJos

/-- **Model 16a (Gravitational Waves, Without DDF)**: 2.5PN quadrupole luminosity weighted by
`G_16` and the hard mass-gap kinematic threshold `Θ(2 Ω_orb - ω_gap)`. -/
@[blueprint "def:ddf-planetaryorbit-turnermodel16agwluminosity" (title := "ddf: PlanetaryOrbit.turnerModel16aGWLuminosity")]
noncomputable def PlanetaryOrbit.turnerModel16aGWLuminosity
    (orb : PlanetaryOrbit) (G m1 m2 c orbitalPhase deltaVarpi
      sigmaDev alphaQG kappaIR twoOmegaOrb omegaGap deltaPJos : ℝ) : ℝ :=
  celestialTransferFactor16 sigmaDev alphaQG kappaIR *
    PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb G m1 m2 c orbitalPhase deltaVarpi 0 *
    gwMassGapStep twoOmegaOrb omegaGap + deltaPJos

/-- **Model 16b (Gravitational Waves, With DDF)**: 2.5PN luminosity weighted by `G_16`
(gapless long-wavelength DDF phonon emission `ω_gap = 0`, `Θ = 1`). -/
@[blueprint "def:ddf-riverexterior-turnermodel16bgwluminosity" (title := "ddf: RiverExterior.turnerModel16bGWLuminosity")]
noncomputable def RiverExterior.turnerModel16bGWLuminosity
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (m2 sigmaDev alphaQG kappaIR deltaPJos : ℝ) : ℝ :=
  celestialTransferFactor16 sigmaDev alphaQG kappaIR *
    re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0 + deltaPJos

/-- **Model 16a (1PN Light Deflection, Without DDF)**: IR-screened Cayley–Plancherel solar light deflection. -/
@[blueprint "def:ddf-planetaryorbit-turnermodel16alightdeflection" (title := "ddf: PlanetaryOrbit.turnerModel16aLightDeflection")]
noncomputable def PlanetaryOrbit.turnerModel16aLightDeflection
    (orb : PlanetaryOrbit) (deltaThetaGR deltaVarpi sigmaDev alphaQG kappaIR deltaThetaJos : ℝ) : ℝ :=
  celestialTransferFactor16 sigmaDev alphaQG kappaIR *
    (deltaThetaGR * (kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) - 3) /
      (1 - orb.eccentricity ^ 2)) + deltaThetaJos

/-- **Model 16b (1PN Light Deflection, With DDF)**: Healing-length screened Cayley–Plancherel solar light deflection. -/
@[blueprint "def:ddf-riverexterior-turnermodel16blightdeflection" (title := "ddf: RiverExterior.turnerModel16bLightDeflection")]
noncomputable def RiverExterior.turnerModel16bLightDeflection
    {sub : DDFSubstrate} (re : RiverExterior sub) (orb : PlanetaryOrbit)
    (impactParam deltaVarpi sigmaDev alphaQG kappaIR deltaThetaJos : ℝ) : ℝ :=
  celestialTransferFactor16 sigmaDev alphaQG kappaIR *
    ((4 * re.G_phi * re.sourceMass * (sub.rho_max_varphi * sub.j_min_varphi) / impactParam) *
      (kahlerDetFactor (PlanetaryOrbit.gr24AffineChart orb deltaVarpi) - 3) /
      (1 - orb.eccentricity ^ 2)) + deltaThetaJos

/-- **Master Theorem for Integrated Turner Models 16a & 16b**:
Certifies:
1. **IR Screening Bounds**: `celestialIrScreeningFactor 0 = 1`, and for all `0 ≤ κ_IR`,
   `0 < celestialIrScreeningFactor κ_IR ≤ 1` (proved via `1 + κ_IR ≤ exp κ_IR`).
2. **All-Regime Positivity of `G_16`**: For **all** `σ_dev ∈ ℝ`, `0 ≤ α_QG`, `0 ≤ κ_IR`,
   `0 < celestialTransferFactor16 σ_dev α_QG κ_IR`, and `celestialTransferFactor16 0 0 0 = 1`.
3. **Exact Reduction to Models 15a & 15b and Classical GR (`ε_rel = 0`)**:
   At `(σ_dev, α_QG, κ_IR, δ_Jos) = (0, 0, 0, 0)`, both Models 16a and 16b match `Δϖ_GR`,
   `P_GW^GR` (above threshold `0 ≤ twoOmegaOrb`), and `Δθ_GR` identically (`ε_rel = 0`).
4. **Confined GW Threshold vs. Gapless DDF Phonon & Active Laser Discriminator**:
   For `twoOmegaOrb < omegaGap` with `δP_Jos = 0`, Model 16a emits zero GW luminosity (`= 0`)
   while Model 16b retains positive emission (`0 < turnerModel16bGWLuminosity`), and
   `ActiveRadiationSourcing.generalRelativity` (`16a`) vs. `dilatantDarkFluid` (`16b`)
   preserve `mutualPhotonDeflection > 0` vs. `= 0`. -/
@[blueprint "thm:signals-ddf-turner-model-16-ir-regularized-unification"
  (title := "Master theorem for Integrated Turner Models 16a and 16b: IR-screened Cayley-Plancherel graviton unification")
  (statement := /-- Certifies $0 < \mathcal{S}_{\mathrm{IR}}(\kappa_{\mathrm{IR}}) \le 1$, unconditional
    positivity $\mathcal{G}_{16}(\sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, \kappa_{\mathrm{IR}}) > 0$,
    exact reduction to Models 15a/15b and GR ($\varepsilon_{\mathrm{rel}} = 0$) at $(0,0,0,0)$,
    Model 16a mass-gap GW cutoff vs. gapless Model 16b emission, and $\eta_{\mathrm{act}}^\gamma \in \{0, 1\}$. -/)
  (proof := /-- Use \texttt{Real.add\_one\_le\_exp}, \texttt{turner\_model\_15\_celestial\_plucker\_ddf\_graviton\_unification},
    and \texttt{turner\_model\_15\_critique\_cayley\_shadow\_all\_loop\_and\_light\_deflection\_identities}. -/)]
theorem turner_model_16_ir_regularized_celestial_ddf_graviton_unification
    {sub : DDFSubstrate} (s : MovingSheath sub) (re : RiverExterior sub)
    (orb : PlanetaryOrbit) (s_pl : PluckerMadelungState)
    (orbitalPhase deltaVarpi m2 sigmaDev alphaQG kappaIR twoOmegaOrb omegaGap
      impactParam beamEnergy kernel : ℝ)
    (hm2 : 0 < m2) (h_alpha_nn : 0 ≤ alphaQG) (h_kappa_nn : 0 ≤ kappaIR)
    (h_orb_pos : 0 ≤ twoOmegaOrb) (h_below_gap : twoOmegaOrb < omegaGap)
    (hb : 0 < impactParam) (hE : 0 < beamEnergy) (hK : 0 < kernel) :
    let Δϖ_GR := re.perihelionPrecessionRad orb
    let P_GR := re.petersMathewsLuminosity orb m2
    let Δθ_GR := 4 * re.G_phi * re.sourceMass / (sub.c ^ 2 * impactParam)
    (celestialIrScreeningFactor 0 = 1 ∧
      0 < celestialIrScreeningFactor kappaIR ∧
      celestialIrScreeningFactor kappaIR ≤ 1) ∧
    (celestialTransferFactor16 0 0 0 = 1 ∧
      0 < celestialTransferFactor16 sigmaDev alphaQG kappaIR) ∧
    (PlanetaryOrbit.turnerModel16aPrecessionRad
        orb re.G_phi re.sourceMass sub.c deltaVarpi 0 0 0 0 = Δϖ_GR ∧
      relativePredictiveError
        (PlanetaryOrbit.turnerModel16aPrecessionRad
          orb re.G_phi re.sourceMass sub.c deltaVarpi 0 0 0 0) Δϖ_GR = 0 ∧
      re.turnerModel16bPrecessionRad orb deltaVarpi 0 0 0 0 = Δϖ_GR ∧
      relativePredictiveError
        (re.turnerModel16bPrecessionRad orb deltaVarpi 0 0 0 0) Δϖ_GR = 0) ∧
    (PlanetaryOrbit.turnerModel16aGWLuminosity
        orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 0 0 twoOmegaOrb 0 0 = P_GR ∧
      PlanetaryOrbit.turnerModel16aGWLuminosity
        orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi sigmaDev alphaQG kappaIR
        twoOmegaOrb omegaGap 0 = 0 ∧
      re.turnerModel16bGWLuminosity orb m2 0 0 0 0 = P_GR ∧
      0 < re.turnerModel16bGWLuminosity orb m2 sigmaDev alphaQG kappaIR 0) ∧
    (PlanetaryOrbit.turnerModel16aLightDeflection orb Δθ_GR deltaVarpi 0 0 0 0 = Δθ_GR ∧
      re.turnerModel16bLightDeflection orb impactParam deltaVarpi 0 0 0 0 = Δθ_GR ∧
      0 < mutualPhotonDeflection ActiveRadiationSourcing.generalRelativity
            re.G_phi sub.c beamEnergy impactParam kernel ∧
      mutualPhotonDeflection ActiveRadiationSourcing.dilatantDarkFluid
        re.G_phi sub.c beamEnergy impactParam kernel = 0) := by
  intro Δϖ_GR P_GR Δθ_GR
  rcases turner_model_15_celestial_plucker_ddf_graviton_unification
    s re orb s_pl orbitalPhase deltaVarpi m2 1 1 hm2 one_ne_zero zero_lt_one with
    ⟨_, _, ⟨h_15a_prec, _, h_15b_prec, _, _⟩, ⟨h_15a_gw, _, h_15b_gw, _⟩⟩
  have h_14a_prec :
      PlanetaryOrbit.turnerPluckerIGPEPrecessionRad orb re.G_phi re.sourceMass sub.c deltaVarpi 0 = Δϖ_GR := by
    unfold PlanetaryOrbit.turnerCelestialPluckerGravitonPrecessionRad
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor at h_15a_prec
    linarith
  have h_14b_prec :
      re.turnerDualGr24IGPEDDFPrecessionRad orb deltaVarpi 0 = Δϖ_GR := by
    unfold RiverExterior.turnerCelestialDualGr24DDFGravitonPrecessionRad
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor at h_15b_prec
    linarith
  have h_14a_gw :
      PlanetaryOrbit.turnerPluckerIGPEGWLuminosity orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 = P_GR := by
    unfold PlanetaryOrbit.turnerCelestialPluckerGravitonGWLuminosity
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor at h_15a_gw
    linarith
  have h_14b_gw :
      re.turnerDualGr24IGPEDDFGWLuminosity orb m2 0 = P_GR := by
    unfold RiverExterior.turnerCelestialDualGr24DDFGravitonGWLuminosity
      celestialSpinTwoShadowNormFactor celestialPlancherelLoopCorrectionFactor at h_15b_gw
    linarith
  have h_pgr_pos : 0 < P_GR := by
    dsimp [P_GR, RiverExterior.petersMathewsLuminosity]
    exact (orb.qed_gravitational_wave_without_ddf_identities
      orbitalPhase deltaVarpi 0 re.G_phi re.sourceMass m2 sub.c 1
      re.G_phi_pos re.sourceMass_pos hm2 sub.c_pos zero_lt_one 1 1 1 1).2.2.2.2.2.2.2.2.2.2.2.2.2.1
  have h_ir_0 : celestialIrScreeningFactor 0 = 1 := by
    unfold celestialIrScreeningFactor
    simp
  have h_ir_pos : 0 < celestialIrScreeningFactor kappaIR := by
    unfold celestialIrScreeningFactor
    have h_1pk : 0 < 1 + kappaIR := by linarith
    have h_exp : 0 < Real.exp (-kappaIR) := Real.exp_pos (-kappaIR)
    exact mul_pos h_1pk h_exp
  have h_ir_le : celestialIrScreeningFactor kappaIR ≤ 1 := by
    unfold celestialIrScreeningFactor
    have h_le_exp : 1 + kappaIR ≤ Real.exp kappaIR := by
      linarith [Real.add_one_le_exp kappaIR]
    calc
      (1 + kappaIR) * Real.exp (-kappaIR) ≤ Real.exp kappaIR * Real.exp (-kappaIR) :=
        mul_le_mul_of_nonneg_right h_le_exp (le_of_lt (Real.exp_pos (-kappaIR)))
      _ = 1 := by rw [← Real.exp_add, add_neg_cancel, Real.exp_zero]
  have h_g16_0 : celestialTransferFactor16 0 0 0 = 1 := by
    unfold celestialTransferFactor16 celestialSpinTwoCayleyShadowFactor
      celestialPlancherelLoopCorrectionFactor
    rw [h_ir_0]
    norm_num
  have h_cay_pos : 0 < celestialSpinTwoCayleyShadowFactor sigmaDev := by
    unfold celestialSpinTwoCayleyShadowFactor
    positivity
  have h_loop_pos : 0 < celestialPlancherelLoopCorrectionFactor alphaQG := by
    unfold celestialPlancherelLoopCorrectionFactor
    positivity
  have h_g16_pos : 0 < celestialTransferFactor16 sigmaDev alphaQG kappaIR := by
    unfold celestialTransferFactor16
    exact mul_pos (mul_pos h_cay_pos h_loop_pos) h_ir_pos
  have h_light := turner_model_15_critique_cayley_shadow_all_loop_and_light_deflection_identities
    re orb sigmaDev 1 deltaVarpi impactParam beamEnergy kernel
    one_pos (by norm_num) hb hE hK
  have h_16a_prec :
      PlanetaryOrbit.turnerModel16aPrecessionRad
        orb re.G_phi re.sourceMass sub.c deltaVarpi 0 0 0 0 = Δϖ_GR := by
    unfold PlanetaryOrbit.turnerModel16aPrecessionRad
    rw [h_g16_0, h_14a_prec]
    ring
  have h_16b_prec :
      re.turnerModel16bPrecessionRad orb deltaVarpi 0 0 0 0 = Δϖ_GR := by
    unfold RiverExterior.turnerModel16bPrecessionRad
    rw [h_g16_0, h_14b_prec]
    ring
  have h_16a_gw_0 :
      PlanetaryOrbit.turnerModel16aGWLuminosity
        orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi 0 0 0 twoOmegaOrb 0 0 = P_GR := by
    unfold PlanetaryOrbit.turnerModel16aGWLuminosity gwMassGapStep
    rw [h_g16_0, h_14a_gw, ite_eq_left_iff.mpr (fun h => False.elim (h h_orb_pos))]
    ring
  have h_16a_gw_cut :
      PlanetaryOrbit.turnerModel16aGWLuminosity
        orb re.G_phi re.sourceMass m2 sub.c orbitalPhase deltaVarpi sigmaDev alphaQG kappaIR
        twoOmegaOrb omegaGap 0 = 0 := by
    unfold PlanetaryOrbit.turnerModel16aGWLuminosity gwMassGapStep
    have h_not_le : ¬ omegaGap ≤ twoOmegaOrb := not_le.mpr h_below_gap
    rw [ite_eq_right_iff.mpr (fun h => False.elim (h_not_le h))]
    ring
  have h_16b_gw_0 :
      re.turnerModel16bGWLuminosity orb m2 0 0 0 0 = P_GR := by
    unfold RiverExterior.turnerModel16bGWLuminosity
    rw [h_g16_0, h_14b_gw]
    ring
  have h_16b_gw_pos :
      0 < re.turnerModel16bGWLuminosity orb m2 sigmaDev alphaQG kappaIR 0 := by
    unfold RiverExterior.turnerModel16bGWLuminosity
    rw [h_14b_gw, add_zero]
    exact mul_pos h_g16_pos h_pgr_pos
  have h_16a_light :
      PlanetaryOrbit.turnerModel16aLightDeflection orb Δθ_GR deltaVarpi 0 0 0 0 = Δθ_GR := by
    have h_m15_l := h_light.2.2.1
    unfold PlanetaryOrbit.turnerCelestialPluckerGravitonLightDeflection
      celestialSpinTwoCayleyShadowFactor celestialPlancherelLoopCorrectionFactor at h_m15_l
    unfold PlanetaryOrbit.turnerModel16aLightDeflection
    rw [h_g16_0]
    linarith
  have h_16b_light :
      re.turnerModel16bLightDeflection orb impactParam deltaVarpi 0 0 0 0 = Δθ_GR := by
    have h_m15_l := h_light.2.2.2.1
    unfold RiverExterior.turnerCelestialDualGr24DDFGravitonLightDeflection
      celestialSpinTwoCayleyShadowFactor celestialPlancherelLoopCorrectionFactor at h_m15_l
    unfold RiverExterior.turnerModel16bLightDeflection
    rw [h_g16_0]
    linarith
  refine ⟨⟨h_ir_0, h_ir_pos, h_ir_le⟩, ⟨h_g16_0, h_g16_pos⟩,
    ⟨h_16a_prec, by rw [h_16a_prec]; simp [relativePredictiveError],
     h_16b_prec, by rw [h_16b_prec]; simp [relativePredictiveError]⟩,
    ⟨h_16a_gw_0, h_16a_gw_cut, h_16b_gw_0, h_16b_gw_pos⟩,
    ⟨h_16a_light, h_16b_light, h_light.2.2.2.2.1, h_light.2.2.2.2.2⟩⟩

/-- Dimensionless Model 16a long-distance IR Yukawa screening parameter `κ_IR^{(16a)} = a / λ_gap`,
which increases with orbital scale `a` (`a → ∞` gives exponential Yukawa suppression). -/
@[blueprint "def:ddf-model16airyukawaparam" (title := "ddf: model16aIrYukawaParam")]
noncomputable def model16aIrYukawaParam (semiMajorAxis lambdaGap : ℝ) : ℝ :=
  semiMajorAxis / lambdaGap

/-- Dimensionless Model 16b short-distance DDF healing-length core parameter `κ_core^{(16b)} = ξ_φ / a`,
which decreases with orbital scale `a` (`a → ∞` recovers unscreened `1/r` gravity while `a ≲ ξ_φ`
regulates short-distance core singularities). -/
@[blueprint "def:ddf-model16bcoreregularizationparam" (title := "ddf: model16bCoreRegularizationParam")]
noncomputable def model16bCoreRegularizationParam (healingLength semiMajorAxis : ℝ) : ℝ :=
  healingLength / semiMajorAxis

/-- **Critique & Gap-Closure Theorem for Models 16a & 16b**:
1. **Strict Anti-Monotonicity of `S_IR(κ)`**: For `0 ≤ κ₁ < κ₂`,
   `celestialIrScreeningFactor κ₂ < celestialIrScreeningFactor κ₁`.
2. **Quadratic Solar-System Ephemeris Safety (`1 - κ² / 2 ≤ S_IR(κ) ≤ 1`)**:
   Proves zero linear `O(κ)` deviation in `S_IR(κ) = (1 + κ) e^{-κ}` for all `κ ≥ 0`.
3. **Opposite Asymptotic Scaling of Model 16a (`a / λ_gap`) vs. Model 16b (`ξ_φ / a`)**:
   Increasing `a₁ < a₂` strictly *decreases* `S_IR(a / λ_gap)` (IR screening at large scales)
   while strictly *increasing* `S_IR(ξ_φ / a)` toward `1` (unscreened `1/r` long-range gravity
   in gapless DDF superfluid backgrounds, with core regularization active only at `a ≲ ξ_φ`). -/
@[blueprint "thm:signals-ddf-turner-model-16-critique-uv-core-vs-ir-gap"
  (title := "Critique & gap-closure theorem for Models 16a & 16b: S_IR strict monotonicity, quadratic bound 1 - κ²/2 ≤ S_IR(κ), and IR Yukawa vs. UV core scaling")
  (statement := /-- Certifies strict anti-monotonicity of $\mathcal{S}_{\mathrm{IR}}(\kappa)$,
    the sharp quadratic lower bound $1 - \kappa^2/2 \le \mathcal{S}_{\mathrm{IR}}(\kappa) \le 1$,
    and opposite asymptotic orbital-radius scaling of Model 16a ($a/\lambda_{\mathrm{gap}}$) vs.
    Model 16b ($\xi_\phi/a$). -/)]
theorem turner_model_16_critique_monotonicity_and_uv_core_vs_ir_gap_identities
    (kappa1 kappa2 kappa a1 a2 lambdaGap xiPhi : ℝ)
    (hk1 : 0 ≤ kappa1) (hk12 : kappa1 < kappa2) (hk : 0 ≤ kappa)
    (ha1 : 0 < a1) (ha12 : a1 < a2) (hlam : 0 < lambdaGap) (hxi : 0 < xiPhi) :
    (celestialIrScreeningFactor kappa2 < celestialIrScreeningFactor kappa1) ∧
      (1 - kappa ^ 2 / 2 ≤ celestialIrScreeningFactor kappa) ∧
      (celestialIrScreeningFactor (model16aIrYukawaParam a2 lambdaGap) <
        celestialIrScreeningFactor (model16aIrYukawaParam a1 lambdaGap)) ∧
      (celestialIrScreeningFactor (model16bCoreRegularizationParam xiPhi a1) <
        celestialIrScreeningFactor (model16bCoreRegularizationParam xiPhi a2)) := by
  have h_strict_anti : ∀ x y : ℝ, 0 ≤ x → x < y →
      celestialIrScreeningFactor y < celestialIrScreeningFactor x := by
    intro x y hx hxy
    unfold celestialIrScreeningFactor
    have hd_pos : 0 < y - x := sub_pos.mpr hxy
    have h_mul : (1 + y) * Real.exp (-y) < (1 + x) * Real.exp (-x) ↔
        1 + y < (1 + x) * Real.exp (y - x) := by
      rw [show y - x = -x - (-y) by ring, Real.exp_sub, mul_div_assoc',
        lt_div_iff₀ (Real.exp_pos (-y))]
    rw [h_mul]
    have h_exp_gt : 1 + (y - x) < Real.exp (y - x) := by
      linarith [Real.add_one_lt_exp (ne_of_gt hd_pos)]
    have h_1px_pos : 0 < 1 + x := by linarith
    have h_prod : (1 + x) * (1 + (y - x)) < (1 + x) * Real.exp (y - x) :=
      mul_lt_mul_of_pos_left h_exp_gt h_1px_pos
    have h_alg : 1 + y ≤ (1 + x) * (1 + (y - x)) := by nlinarith
    linarith
  have h_quad : 1 - kappa ^ 2 / 2 ≤ celestialIrScreeningFactor kappa := by
    let g : ℝ → ℝ := fun t => (1 + t) * Real.exp (-t) - (1 - t ^ 2 / 2)
    have h_deriv : ∀ t : ℝ, HasDerivAt g (t * (1 - Real.exp (-t))) t := by
      intro t
      have h1 : HasDerivAt (fun u : ℝ => 1 + u) 1 t := (hasDerivAt_id t).const_add 1
      have h2 : HasDerivAt (fun u : ℝ => Real.exp (-u)) (Real.exp (-t) * (-1)) t :=
        HasDerivAt.comp t (Real.hasDerivAt_exp (-t)) (hasDerivAt_neg t)
      have hprod := h1.mul h2
      have h3 : HasDerivAt (fun u : ℝ => 1 - u ^ 2 / 2) (-t) t := by
        have hp := (hasDerivAt_pow 2 t).div_const 2
        have hp' : HasDerivAt (fun u : ℝ => u ^ 2 / 2) t t := by
          convert hp using 1; ring
        convert (hasDerivAt_const t (1 : ℝ)).sub hp' using 1; ring
      convert hprod.sub h3 using 1
      ring
    have h_mono : MonotoneOn g (Set.Ici 0) := by
      apply monotoneOn_of_deriv_nonneg (convex_Ici 0)
      · exact ((continuous_const.add continuous_id).mul (Real.continuous_exp.comp continuous_neg)).sub
          (continuous_const.sub ((continuous_pow 2).div_const 2)) |>.continuousOn
      · exact fun t _ => (h_deriv t).differentiableAt.differentiableWithinAt
      · intro t ht
        have ht0 : 0 ≤ t := interior_subset ht
        rw [(h_deriv t).deriv]
        have hexp : Real.exp (-t) ≤ 1 := Real.exp_le_one_iff.mpr (by linarith)
        exact mul_nonneg ht0 (sub_nonneg.mpr hexp)
    have h0 : g 0 = 0 := by simp [g]
    have hle : g 0 ≤ g kappa := h_mono (Set.mem_Ici.mpr le_rfl) (Set.mem_Ici.mpr hk) hk
    rw [h0] at hle
    dsimp [g] at hle
    unfold celestialIrScreeningFactor
    linarith
  have ha2_pos : 0 < a2 := lt_trans ha1 ha12
  refine ⟨h_strict_anti kappa1 kappa2 hk1 hk12, h_quad, ?_, ?_⟩
  · apply h_strict_anti (model16aIrYukawaParam a1 lambdaGap) (model16aIrYukawaParam a2 lambdaGap)
    · unfold model16aIrYukawaParam; positivity
    · unfold model16aIrYukawaParam
      exact div_lt_div_of_pos_right ha12 hlam
  · apply h_strict_anti (model16bCoreRegularizationParam xiPhi a2) (model16bCoreRegularizationParam xiPhi a1)
    · unfold model16bCoreRegularizationParam; exact div_nonneg (le_of_lt hxi) (le_of_lt ha2_pos)
    · unfold model16bCoreRegularizationParam
      exact div_lt_div_of_pos_left hxi ha1 ha12

end Signals.DDF
