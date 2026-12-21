module

public import Architect
public import Mathlib.Basic.Real.Basic
public import Mathlib.Tactic
public import Signals.Units

@[expose] public section

namespace Signals.Saser

open Signals.Units

/-! # SASER and phonon-source bookkeeping

Sound Amplification by Stimulated Emission of Radiation, with acoustic or
phonon-vortex output. These records preserve the modeled momentum and thrust
relations without treating them as demonstrated hardware performance.

See also `Signals.Lasers`
-/

/-- Modeled SASER source families. -/
@[blueprint "def:saser-saserkind" (title := "saser: SaserKind")]
inductive SaserKind
  | polaritonVortexRing
  | phononCavity
  | acousticCavity
  deriving DecidableEq, Repr

/-- Evidence boundary for a SASER model. -/
@[blueprint "def:saser-saserstatus" (title := "saser: SaserStatus")]
inductive SaserStatus
  | modeledOnly
  | calibrationRequired
  | experimentallyObserved
  deriving DecidableEq, Repr

/-- Planck action used by the normalized vortex-ring impulse model. -/
@[blueprint "def:saser-planckaction" (title := "saser: PlanckAction")]
structure PlanckAction where
  jouleSeconds : ℝ
  jouleSeconds_nonnegative : 0 ≤ jouleSeconds

/-- Parameters for the modeled vortex-ring SASER relation. -/
@[blueprint "def:saser-vortexringparameters" (title := "saser: VortexRingParameters")]
structure VortexRingParameters where
  numberDensity : ℝ
  numberDensity_nonnegative : 0 ≤ numberDensity
  planckAction : PlanckAction
  ringRadius : Length
  ringRadius_pos : 0 < ringRadius.meters
  emissionRate : Frequency
  emissionRate_nonnegative : 0 ≤ emissionRate.hz

/-- Momentum assigned to one emitted vortex ring in the normalized model. -/
@[blueprint "def:saser-vortexringparameters-ringimpulse" (title := "saser: VortexRingParameters.ringImpulse")]
noncomputable def VortexRingParameters.ringImpulse
    (parameters : VortexRingParameters) : ℝ :=
  Real.pi * parameters.numberDensity * parameters.planckAction.jouleSeconds *
    parameters.ringRadius.meters ^ 2

/-- Thrust assigned to a steady vortex-ring emission rate. -/
@[blueprint "def:saser-vortexringparameters-thrust" (title := "saser: VortexRingParameters.thrust")]
noncomputable def VortexRingParameters.thrust
    (parameters : VortexRingParameters) : ℝ :=
  parameters.emissionRate.hz * parameters.ringImpulse

/-- The normalized ring impulse is nonnegative. -/
@[blueprint "lem:saser-vortexringparameters-ringimpulse-nonnegative" (title := "saser: VortexRingParameters.ringImpulse_nonnegative")]
lemma VortexRingParameters.ringImpulse_nonnegative
    (parameters : VortexRingParameters) :
    0 ≤ parameters.ringImpulse := by
  unfold VortexRingParameters.ringImpulse
  have pi_nonnegative : 0 ≤ Real.pi := le_of_lt Real.pi_pos
  have radius_squared_nonnegative :
      0 ≤ parameters.ringRadius.meters ^ 2 := sq_nonneg _
  exact mul_nonneg
    (mul_nonneg
      (mul_nonneg pi_nonnegative parameters.numberDensity_nonnegative)
      parameters.planckAction.jouleSeconds_nonnegative)
    radius_squared_nonnegative

/-- The normalized SASER thrust is nonnegative. -/
@[blueprint "lem:saser-vortexringparameters-thrust-nonnegative" (title := "saser: VortexRingParameters.thrust_nonnegative")]
lemma VortexRingParameters.thrust_nonnegative
    (parameters : VortexRingParameters) :
    0 ≤ parameters.thrust := by
  unfold VortexRingParameters.thrust
  exact mul_nonneg parameters.emissionRate_nonnegative
    parameters.ringImpulse_nonnegative

/-- A complete, evidence-labeled SASER profile. -/
@[blueprint "def:saser-profile" (title := "saser: Profile")]
structure Profile where
  kind : SaserKind
  status : SaserStatus
  parameters : VortexRingParameters

end Signals.Saser
