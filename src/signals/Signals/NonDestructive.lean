module

public import Architect
public import Mathlib.Basic.Real.Basic
public import Mathlib.Tactic
public import Signals.Units

@[expose] public section

namespace Signals.NonDestructive

open Signals.Units

/-- Nondestructive inspection methods found in the local research corpus. -/
@[blueprint "def:nondestructive-inspectionmethod" (title := "nondestructive: InspectionMethod")]
inductive InspectionMethod
  | terahertzConductivity
  | terahertzIntegrity
  | mmWaveRadar
  | resonantFrequencyMapping
  | opticalInterferometry
  | ultrasonicPulseEcho
  | phasedArrayUltrasound
  | eddyCurrent
  | lockInThermography
  | fiberRayleighBrillouin
  | infraredPhotothermal
  | acousticEmission
  | rfidAudit
  deriving DecidableEq, Repr

/-- An inspection record whose specimen state is explicitly preserved. -/
@[blueprint "def:nondestructive-inspectionrecord" (title := "nondestructive: InspectionRecord")]
structure InspectionRecord where
  method : InspectionMethod
  specimenStateBefore : ℝ
  specimenStateAfter : ℝ
  statePreserved : specimenStateAfter = specimenStateBefore
  stimulusPower : Power
  stimulusPower_nonnegative : 0 ≤ stimulusPower.watts
  response : ℝ
  response_nonnegative : 0 ≤ response

/-- The inspection record exposes its nondestructive state invariant. -/
@[blueprint "lem:nondestructive-inspectionrecord-state-preserved" (title := "nondestructive: InspectionRecord.state_preserved")]
lemma InspectionRecord.state_preserved (record : InspectionRecord) :
    record.specimenStateAfter = record.specimenStateBefore :=
  record.statePreserved

/-- An in-situ remediation record whose host integrity does not decrease. -/
@[blueprint "def:nondestructive-insituremediation" (title := "nondestructive: InSituRemediation")]
structure InSituRemediation where
  hostIntegrityBefore : ℝ
  hostIntegrityAfter : ℝ
  integrity_non_decreased : hostIntegrityBefore ≤ hostIntegrityAfter
  stimulusPower : Power
  stimulusPower_nonnegative : 0 ≤ stimulusPower.watts

/-- The remediation preserves or improves the modeled host integrity. -/
@[blueprint "lem:nondestructive-insituremediation-integrity-bound" (title := "nondestructive: InSituRemediation.integrity_bound")]
lemma InSituRemediation.integrity_bound (remediation : InSituRemediation) :
    remediation.hostIntegrityBefore ≤ remediation.hostIntegrityAfter :=
  remediation.integrity_non_decreased

/-- A phase fingerprint can be observed while target energy and polarization are
preserved by the model. -/
@[blueprint "def:nondestructive-phasefingerprint" (title := "nondestructive: PhaseFingerprint")]
structure PhaseFingerprint where
  targetPhaseBefore : ℝ
  targetPhaseAfter : ℝ
  phaseShift : ℝ
  phaseShiftLaw : phaseShift = targetPhaseAfter - targetPhaseBefore
  targetEnergyBefore : ℝ
  targetEnergyAfter : ℝ
  energyPreserved : targetEnergyAfter = targetEnergyBefore
  polarizationBefore : ℝ
  polarizationAfter : ℝ
  polarizationPreserved : polarizationAfter = polarizationBefore
  absorbedTargetEnergy : Energy
  absorbedTargetEnergy_nonnegative : 0 ≤ absorbedTargetEnergy.joules
  absorbedTargetEnergy_zero : absorbedTargetEnergy.joules = 0

/-- The phase fingerprint is the measured target phase difference. -/
@[blueprint "lem:nondestructive-phasefingerprint-phase-shift-holds" (title := "nondestructive: PhaseFingerprint.phase_shift_holds")]
lemma PhaseFingerprint.phase_shift_holds (fingerprint : PhaseFingerprint) :
    fingerprint.phaseShift =
      fingerprint.targetPhaseAfter - fingerprint.targetPhaseBefore :=
  fingerprint.phaseShiftLaw

/-- A phase fingerprint preserves the modeled target energy. -/
@[blueprint "lem:nondestructive-phasefingerprint-energy-preserved" (title := "nondestructive: PhaseFingerprint.energy_preserved")]
lemma PhaseFingerprint.energy_preserved (fingerprint : PhaseFingerprint) :
    fingerprint.targetEnergyAfter = fingerprint.targetEnergyBefore :=
  fingerprint.energyPreserved

/-- A phase fingerprint preserves the modeled target polarization. -/
@[blueprint "lem:nondestructive-phasefingerprint-polarization-preserved" (title := "nondestructive: PhaseFingerprint.polarization_preserved")]
lemma PhaseFingerprint.polarization_preserved (fingerprint : PhaseFingerprint) :
    fingerprint.polarizationAfter = fingerprint.polarizationBefore :=
  fingerprint.polarizationPreserved

/-- The phase fingerprint has no modeled absorbed target energy. -/
@[blueprint "lem:nondestructive-phasefingerprint-no-absorbed-target-energy" (title := "nondestructive: PhaseFingerprint.no_absorbed_target_energy")]
lemma PhaseFingerprint.no_absorbed_target_energy (fingerprint : PhaseFingerprint) :
    fingerprint.absorbedTargetEnergy.joules = 0 :=
  fingerprint.absorbedTargetEnergy_zero

/-- A dispersive probe readout with explicit state preservation and zero absorbed
probe energy. -/
@[blueprint "def:nondestructive-dispersivereadout" (title := "nondestructive: DispersiveReadout")]
structure DispersiveReadout (state : Type u) where
  signalBefore : state
  signalAfter : state
  signalPreserved : signalAfter = signalBefore
  signalEnergyBefore : Energy
  signalEnergyAfter : Energy
  signalEnergyPreserved : signalEnergyAfter = signalEnergyBefore
  absorbedSignalEnergy : Energy
  absorbedSignalEnergy_nonnegative : 0 ≤ absorbedSignalEnergy.joules
  absorbedSignalEnergy_zero : absorbedSignalEnergy.joules = 0
  probePhaseBefore : ℝ
  probePhaseAfter : ℝ
  probePhaseShift : ℝ
  coupling : ℝ
  signalObservable : ℝ
  probePhaseLaw : probePhaseAfter = probePhaseBefore + probePhaseShift
  probePhaseShiftLaw : probePhaseShift = coupling * signalObservable
  absorbedProbeEnergy : Energy
  absorbedProbeEnergy_nonnegative : 0 ≤ absorbedProbeEnergy.joules
  absorbedProbeEnergy_zero : absorbedProbeEnergy.joules = 0

/-- A dispersive readout leaves the signal state unchanged. -/
@[blueprint "lem:nondestructive-dispersivereadout-signal-preserved" (title := "nondestructive: DispersiveReadout.signal_preserved")]
lemma DispersiveReadout.signal_preserved
    {state : Type u} (readout : DispersiveReadout state) :
    readout.signalAfter = readout.signalBefore :=
  readout.signalPreserved

/-- A dispersive readout preserves the modeled signal energy. -/
@[blueprint "lem:nondestructive-dispersivereadout-signal-energy-preserved" (title := "nondestructive: DispersiveReadout.signal_energy_preserved")]
lemma DispersiveReadout.signal_energy_preserved
    {state : Type u} (readout : DispersiveReadout state) :
    readout.signalEnergyAfter = readout.signalEnergyBefore :=
  readout.signalEnergyPreserved

/-- The dispersive readout has no modeled absorbed signal energy. -/
@[blueprint "lem:nondestructive-dispersivereadout-no-absorbed-signal-energy" (title := "nondestructive: DispersiveReadout.no_absorbed_signal_energy")]
lemma DispersiveReadout.no_absorbed_signal_energy
    {state : Type u} (readout : DispersiveReadout state) :
    readout.absorbedSignalEnergy.joules = 0 :=
  readout.absorbedSignalEnergy_zero

/-- The probe phase response follows the supplied dispersive coupling law. -/
@[blueprint "lem:nondestructive-dispersivereadout-phase-shift-holds" (title := "nondestructive: DispersiveReadout.phase_shift_holds")]
lemma DispersiveReadout.phase_shift_holds
    {state : Type u} (readout : DispersiveReadout state) :
    readout.probePhaseShift = readout.coupling * readout.signalObservable :=
  readout.probePhaseShiftLaw

/-- The probe phase after readout follows the supplied phase-shift law. -/
@[blueprint "lem:nondestructive-dispersivereadout-probe-phase-holds" (title := "nondestructive: DispersiveReadout.probe_phase_holds")]
lemma DispersiveReadout.probe_phase_holds
    {state : Type u} (readout : DispersiveReadout state) :
    readout.probePhaseAfter = readout.probePhaseBefore + readout.probePhaseShift :=
  readout.probePhaseLaw

/-- The dispersive readout has no modeled absorbed probe energy. -/
@[blueprint "lem:nondestructive-dispersivereadout-no-absorbed-probe-energy" (title := "nondestructive: DispersiveReadout.no_absorbed_probe_energy")]
lemma DispersiveReadout.no_absorbed_probe_energy
    {state : Type u} (readout : DispersiveReadout state) :
  readout.absorbedProbeEnergy.joules = 0 :=
  readout.absorbedProbeEnergy_zero

/-- A phase fingerprint and dispersive readout whose measured phase shifts agree. -/
@[blueprint "def:nondestructive-dispersivephasefingerprint" (title := "nondestructive: DispersivePhaseFingerprint")]
structure DispersivePhaseFingerprint (state : Type u) where
  readout : DispersiveReadout state
  fingerprint : PhaseFingerprint
  phaseShiftAgreement : fingerprint.phaseShift = readout.probePhaseShift

/-- The combined record exposes agreement between the fingerprint and probe phase. -/
@[blueprint "lem:nondestructive-dispersivephasefingerprint-phase-shift-agrees" (title := "nondestructive: DispersivePhaseFingerprint.phase_shift_agrees")]
lemma DispersivePhaseFingerprint.phase_shift_agrees
    {state : Type u} (record : DispersivePhaseFingerprint state) :
    record.fingerprint.phaseShift = record.readout.probePhaseShift :=
  record.phaseShiftAgreement

/-- A calibration record preserves the raw reading while exposing a transformed
value for downstream use. -/
@[blueprint "def:nondestructive-calibrationrecord" (title := "nondestructive: CalibrationRecord")]
structure CalibrationRecord where
  rawBefore : ℝ
  rawAfter : ℝ
  rawPreserved : rawAfter = rawBefore
  multiplier : ℝ
  offset : ℝ
  calibrated : ℝ
  calibrationLaw : calibrated = multiplier * rawAfter + offset

/-- The raw calibration reading is retained unchanged. -/
@[blueprint "lem:nondestructive-calibrationrecord-raw-preserved" (title := "nondestructive: CalibrationRecord.raw_preserved")]
lemma CalibrationRecord.raw_preserved (record : CalibrationRecord) :
    record.rawAfter = record.rawBefore :=
  record.rawPreserved

/-- The calibrated value follows the supplied transformation. -/
@[blueprint "lem:nondestructive-calibrationrecord-calibration-holds" (title := "nondestructive: CalibrationRecord.calibration_holds")]
lemma CalibrationRecord.calibration_holds (record : CalibrationRecord) :
  record.calibrated = record.multiplier * record.rawAfter + record.offset :=
  record.calibrationLaw

/-- A continuous recovery process preserves its source while extracting a
nonnegative recovered quantity. -/
@[blueprint "def:nondestructive-nondestructiverecovery" (title := "nondestructive: NonDestructiveRecovery")]
structure NonDestructiveRecovery where
  sourceStateBefore : ℝ
  sourceStateAfter : ℝ
  sourceStatePreserved : sourceStateAfter = sourceStateBefore
  recoveredQuantity : ℝ
  recoveredQuantity_nonnegative : 0 ≤ recoveredQuantity

/-- The recovery process leaves its modeled source state unchanged. -/
@[blueprint "lem:nondestructive-nondestructiverecovery-source-preserved" (title := "nondestructive: NonDestructiveRecovery.source_preserved")]
lemma NonDestructiveRecovery.source_preserved
    (recovery : NonDestructiveRecovery) :
    recovery.sourceStateAfter = recovery.sourceStateBefore :=
  recovery.sourceStatePreserved

/-- Vitrimer operations can disassemble, restore, or repair a material. -/
@[blueprint "def:nondestructive-vitrimeroperationkind" (title := "nondestructive: VitrimerOperationKind")]
inductive VitrimerOperationKind
  | disassembly
  | restoration
  | repair
  deriving DecidableEq, Repr

/-- A reversible operation restores the original state after an explicit undo. -/
@[blueprint "def:nondestructive-reversibleoperation" (title := "nondestructive: ReversibleOperation")]
structure ReversibleOperation where
  kind : VitrimerOperationKind
  stateBefore : ℝ
  stateAfter : ℝ
  stateAfterLaw : stateAfter ≠ stateBefore
  operationPower : Power
  operationPower_nonnegative : 0 ≤ operationPower.watts
  restoredState : ℝ
  restoreLaw : restoredState = stateBefore

/-- The undo operation restores the original modeled state. -/
@[blueprint "lem:nondestructive-reversibleoperation-restores-state" (title := "nondestructive: ReversibleOperation.restores_state")]
lemma ReversibleOperation.restores_state (operation : ReversibleOperation) :
    operation.restoredState = operation.stateBefore :=
  operation.restoreLaw

end Signals.NonDestructive
