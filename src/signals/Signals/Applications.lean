module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Exp
public import Mathlib.Basic.Real.Basic
public import Mathlib.Tactic
public import Signals.Propagation
public import Signals.Proca
public import Signals.Units

@[expose] public section

namespace Signals.Applications

open Signals.Propagation
open Signals.Proca
open Signals.Units

/-- A finite-energy Airy-like packet with explicit truncation and aperture data.

The ideal Airy solution is not finite-energy. This record therefore models the
truncated packet used by an experiment and keeps its range and aperture limits
visible. -/
@[blueprint "def:applications-airypacket" (title := "applications: AiryPacket")]
structure AiryPacket where
  truncation : ℝ
  truncation_positive : 0 < truncation
  aperture : ℝ
  aperture_positive : 0 < aperture
  finiteEnergy : ℝ
  finiteEnergy_nonnegative : 0 ≤ finiteEnergy
  selfHealingRange : ℝ
  selfHealingRange_nonnegative : 0 ≤ selfHealingRange
  curvature : ℝ

/-- A guided mode with explicit core/cladding contrast and modal overlap. -/
@[blueprint "def:applications-waveguidespec" (title := "applications: WaveguideSpec")]
structure WaveguideSpec where
  corePermittivity : ℝ
  corePermittivity_pos : 0 < corePermittivity
  claddingPermittivity : ℝ
  claddingPermittivity_pos : 0 < claddingPermittivity
  coreGuides : claddingPermittivity < corePermittivity
  modeOverlap : BoundedFactor
  confinement : BoundedFactor
  propagationLoss : ℝ
  propagationLoss_nonnegative : 0 ≤ propagationLoss
  interactionLength : Length
  interactionLength_pos : 0 < interactionLength.meters

/-- The normalized guided-mode transfer factor. -/
@[blueprint "def:applications-waveguidespec-transferfactor" (title := "applications: WaveguideSpec.transferFactor")]
noncomputable def WaveguideSpec.transferFactor (waveguide : WaveguideSpec) : ℝ :=
  waveguide.modeOverlap.value * waveguide.confinement.value *
    Real.exp (-waveguide.propagationLoss * waveguide.interactionLength.meters)

/-- Modal and confinement factors cannot amplify guided power. -/
@[blueprint "lem:applications-waveguidespec-transferfactor-bounds" (title := "applications: WaveguideSpec.transferFactor_bounds")]
lemma WaveguideSpec.transferFactor_bounds (waveguide : WaveguideSpec) :
    0 ≤ waveguide.transferFactor ∧ waveguide.transferFactor ≤ 1 := by
  constructor
  · exact mul_nonneg
      (mul_nonneg waveguide.modeOverlap.nonnegative waveguide.confinement.nonnegative)
      (Real.exp_pos _).le
  · have modal_nonnegative := mul_nonneg waveguide.modeOverlap.nonnegative
      waveguide.confinement.nonnegative
    have modal_le_one := mul_le_one waveguide.modeOverlap.le_one
      waveguide.confinement.nonnegative waveguide.confinement.le_one
    have attenuation_le_one : Real.exp
        (-waveguide.propagationLoss * waveguide.interactionLength.meters) ≤ 1 := by
      rw [← Real.exp_zero, Real.exp_le_exp]
      nlinarith [waveguide.propagationLoss_nonnegative,
        waveguide.interactionLength_pos.le]
    exact mul_le_one modal_le_one (Real.exp_pos _).le attenuation_le_one

/-- A two-beam nonlinear frequency-conversion specification.

The response fields correspond to the missing quantities in the source chat:
nonlinear coefficient, mechanical susceptibility, phase matching, modal overlap,
propagation loss, and boundary response. Their values must be supplied by a
material measurement or a separately justified model. -/
@[blueprint "def:applications-nonlinearconversion" (title := "applications: NonlinearConversion")]
structure NonlinearConversion where
  nonlinearCoefficient : ℝ
  nonlinearCoefficient_nonnegative : 0 ≤ nonlinearCoefficient
  mechanicalSusceptibility : ℝ
  mechanicalSusceptibility_nonnegative : 0 ≤ mechanicalSusceptibility
  phaseMatching : BoundedFactor
  modeOverlap : BoundedFactor
  propagationLoss : ℝ
  propagationLoss_nonnegative : 0 ≤ propagationLoss
  interactionLength : ℝ
  interactionLength_nonnegative : 0 ≤ interactionLength
  boundary : InterfaceResponse

/-- A normalized conversion response including loss and interface transmission. -/
@[blueprint "def:applications-nonlinearconversion-response" (title := "applications: NonlinearConversion.response")]
noncomputable def NonlinearConversion.response (conversion : NonlinearConversion) : ℝ :=
  conversion.nonlinearCoefficient * conversion.mechanicalSusceptibility *
    conversion.phaseMatching.value * conversion.modeOverlap.value *
    Real.exp (-conversion.propagationLoss * conversion.interactionLength) *
    conversion.boundary.transmissionPower

/-- The modeled nonlinear response is nonnegative. -/
@[blueprint "lem:applications-nonlinearconversion-response-nonnegative" (title := "applications: NonlinearConversion.response_nonnegative")]
lemma NonlinearConversion.response_nonnegative (conversion : NonlinearConversion) :
    0 ≤ conversion.response := by
  unfold NonlinearConversion.response
  exact mul_nonneg
    (mul_nonneg
      (mul_nonneg
        (mul_nonneg
          (mul_nonneg conversion.nonlinearCoefficient_nonnegative
            conversion.mechanicalSusceptibility_nonnegative)
          conversion.phaseMatching.nonnegative)
        conversion.modeOverlap.nonnegative)
      (Real.exp_pos _).le)
    conversion.boundary.transmission_nonnegative

/-- A frequency sweep has a positive center and finite nonnegative half-width. -/
@[blueprint "def:applications-frequencysweep" (title := "applications: FrequencySweep")]
structure FrequencySweep where
  center : Frequency
  center_positive : 0 < center.hz
  halfWidthHz : ℝ
  halfWidth_nonnegative : 0 ≤ halfWidthHz

/-- Two swept beams whose central frequencies add to the generated central frequency. -/
@[blueprint "def:applications-firecannonpump" (title := "applications: FireCannonPump")]
structure FireCannonPump where
  beamA : FrequencySweep
  beamB : FrequencySweep
  conversion : NonlinearConversion

/-- A MIMO array specification for coherent multi-beam pumping. -/
@[blueprint "def:applications-mimoarray" (title := "applications: MimoArray")]
structure MimoArray where
  elementCount : ℕ
  elementCount_positive : 0 < elementCount
  elementPower : Power
  elementPower_nonnegative : 0 ≤ elementPower.watts
  arrayEfficiency : BoundedFactor

/-- The idealized upper bound on radiated MIMO source power. -/
@[blueprint "def:applications-mimoarray-sourcepower" (title := "applications: MimoArray.sourcePower")]
def MimoArray.sourcePower (array : MimoArray) : ℝ :=
  array.elementCount * array.elementPower.watts * array.arrayEfficiency.value

/-- Array efficiency cannot make source power exceed the element-count budget. -/
@[blueprint "lem:applications-mimoarray-sourcepower-le-element-budget" (title := "applications: MimoArray.sourcePower_le_element_budget")]
lemma MimoArray.sourcePower_le_element_budget (array : MimoArray) :
    array.sourcePower ≤ array.elementCount * array.elementPower.watts := by
  unfold MimoArray.sourcePower
  simpa [mul_one] using
    (mul_le_mul_of_nonneg_left array.arrayEfficiency.le_one
      (mul_nonneg (Nat.cast_nonneg array.elementCount) array.elementPower_nonnegative))

/-- A fire-cannon pump with a MIMO source and a measured conversion contract. -/
@[blueprint "def:applications-mimofirecannonpump" (title := "applications: MimoFireCannonPump")]
structure MimoFireCannonPump extends FireCannonPump where
  array : MimoArray
  beamPowerBudget : ℝ
  beamPowerBudget_nonnegative : 0 ≤ beamPowerBudget
  beamPowerBound : beamPowerBudget ≤ array.sourcePower

/-- A finite cellulose/N-LIG strip used as an ordinary longitudinal-acoustic
Bragg resonator. Material parameters and conversion efficiency are supplied by
measurement; the record does not assert a nonclassical propagating mode. -/
@[blueprint "def:applications-cellulosestripresonator" (title := "applications: CelluloseStripResonator")]
structure CelluloseStripResonator where
  unitCellPeriod : Length
  unitCellPeriod_pos : 0 < unitCellPeriod.meters
  unitCellCount : ℕ
  unitCellCount_pos : 0 < unitCellCount
  stripLength : Length
  stripLength_pos : 0 < stripLength.meters
  stripLengthLaw : stripLength.meters = unitCellCount * unitCellPeriod.meters
  acousticWavelength : Length
  acousticWavelength_pos : 0 < acousticWavelength.meters
  braggLaw : acousticWavelength.meters = 2 * unitCellPeriod.meters
  longitudinalSoundSpeed : Speed
  longitudinalSoundSpeed_pos : 0 < longitudinalSoundSpeed.metersPerSecond
  fundamentalFrequency : Frequency
  fundamentalFrequency_pos : 0 < fundamentalFrequency.hz
  dispersionLaw : fundamentalFrequency.hz * acousticWavelength.meters =
    longitudinalSoundSpeed.metersPerSecond
  drivePower : Power
  drivePower_nonnegative : 0 ≤ drivePower.watts
  acousticConversionEfficiency : BoundedFactor
  acousticOutputPower : Power
  acousticOutputPowerLaw : acousticOutputPower.watts =
    drivePower.watts * acousticConversionEfficiency.value

/-- The strip's Bragg fundamental is its longitudinal sound speed divided by
twice the unit-cell period. -/
@[blueprint "lem:applications-cellulosestripresonator-fundamentalfrequency-eq" (title := "applications: CelluloseStripResonator.fundamentalFrequency_eq")]
lemma CelluloseStripResonator.fundamentalFrequency_eq
    (resonator : CelluloseStripResonator) :
    resonator.fundamentalFrequency.hz =
      resonator.longitudinalSoundSpeed.metersPerSecond /
        (2 * resonator.unitCellPeriod.meters) := by
  apply (eq_div_iff (mul_pos (by norm_num) resonator.unitCellPeriod_pos).ne').2
  calc
    resonator.fundamentalFrequency.hz * (2 * resonator.unitCellPeriod.meters) =
        resonator.fundamentalFrequency.hz * resonator.acousticWavelength.meters := by
          rw [resonator.braggLaw]
    _ = resonator.longitudinalSoundSpeed.metersPerSecond := resonator.dispersionLaw

/-- Acoustic conversion in the strip cannot exceed supplied drive power. -/
@[blueprint "lem:applications-cellulosestripresonator-acoustic-output-le-drive" (title := "applications: CelluloseStripResonator.acoustic_output_le_drive")]
lemma CelluloseStripResonator.acoustic_output_le_drive
    (resonator : CelluloseStripResonator) :
    resonator.acousticOutputPower.watts ≤ resonator.drivePower.watts := by
  rw [resonator.acousticOutputPowerLaw]
  calc
    resonator.drivePower.watts * resonator.acousticConversionEfficiency.value ≤
        resonator.drivePower.watts * 1 :=
      mul_le_mul_of_nonneg_left resonator.acousticConversionEfficiency.le_one
        resonator.drivePower_nonnegative
    _ = resonator.drivePower.watts := by ring

/-- Acoustic output from a passive strip conversion is nonnegative. -/
@[blueprint "lem:applications-cellulosestripresonator-acoustic-output-nonnegative" (title := "applications: CelluloseStripResonator.acoustic_output_nonnegative")]
lemma CelluloseStripResonator.acoustic_output_nonnegative
    (resonator : CelluloseStripResonator) :
    0 ≤ resonator.acousticOutputPower.watts := by
  rw [resonator.acousticOutputPowerLaw]
  exact mul_nonneg resonator.drivePower_nonnegative
    resonator.acousticConversionEfficiency.nonnegative

/-- Twice the strip's Bragg fundamental, used as the proposed sum-frequency
drive target. -/
@[blueprint "def:applications-cellulosestripresonator-secondharmonicfrequency" (title := "applications: CelluloseStripResonator.secondHarmonicFrequency")]
def CelluloseStripResonator.secondHarmonicFrequency
    (resonator : CelluloseStripResonator) : Frequency :=
  { hz := 2 * resonator.fundamentalFrequency.hz }

/-- A two-beam fire-cannon pump matched to a finite cellulose strip.

The two carrier centers match the strip fundamental and their sum matches the
second harmonic. This is frequency and passive-power bookkeeping only. -/
@[blueprint "def:applications-firecannoncellulosestripdrive" (title := "applications: FireCannonCelluloseStripDrive")]
structure FireCannonCelluloseStripDrive where
  pump : MimoFireCannonPump
  resonator : CelluloseStripResonator
  beamAMatchesFundamental :
    pump.beamA.center.hz = resonator.fundamentalFrequency.hz
  beamBMatchesFundamental :
    pump.beamB.center.hz = resonator.fundamentalFrequency.hz
  sumMatchesSecondHarmonic :
    pump.beamA.center.hz + pump.beamB.center.hz =
      resonator.secondHarmonicFrequency.hz
  stripDriveWithinBeamBudget :
    resonator.drivePower.watts ≤ pump.beamPowerBudget

/-- The strip's acoustic output cannot exceed the MIMO element-power budget. -/
@[blueprint "lem:applications-firecannoncellulosestripdrive-acoustic-output-le-array-source" (title := "applications: FireCannonCelluloseStripDrive.acoustic_output_le_array_source")]
lemma FireCannonCelluloseStripDrive.acoustic_output_le_array_source
    (drive : FireCannonCelluloseStripDrive) :
    drive.resonator.acousticOutputPower.watts ≤ drive.pump.array.sourcePower := by
  exact le_trans drive.resonator.acoustic_output_le_drive
    (le_trans drive.stripDriveWithinBeamBudget drive.pump.beamPowerBound)

/-- The central sum-frequency of the two fire-cannon beams. -/
@[blueprint "def:applications-firecannonpump-sumfrequency" (title := "applications: FireCannonPump.sumFrequency")]
def FireCannonPump.sumFrequency (pump : FireCannonPump) : Frequency :=
  { hz := pump.beamA.center.hz + pump.beamB.center.hz }

/-- The central frequency of two 400 GHz beams is 800 GHz. -/
@[blueprint "lem:applications-firecannonpump-two-400ghz-sum" (title := "applications: FireCannonPump.two_400GHz_sum")]
lemma FireCannonPump.two_400GHz_sum (pump : FireCannonPump)
    (beamA_400 : pump.beamA.center.hz = (gigahertz 400).hz)
    (beamB_400 : pump.beamB.center.hz = (gigahertz 400).hz) :
    pump.sumFrequency.hz = (gigahertz 800).hz := by
  rw [FireCannonPump.sumFrequency, beamA_400, beamB_400]
  norm_num [gigahertz]

/-- The frequency half-width of a sum-frequency sweep is bounded by the sum
of the input half-widths. -/
@[blueprint "def:applications-firecannonpump-sumhalfwidth" (title := "applications: FireCannonPump.sumHalfWidth")]
def FireCannonPump.sumHalfWidth (pump : FireCannonPump) : ℝ :=
  pump.beamA.halfWidthHz + pump.beamB.halfWidthHz

/-- A sum-frequency sweep has nonnegative half-width. -/
@[blueprint "lem:applications-firecannonpump-sumhalfwidth-nonnegative" (title := "applications: FireCannonPump.sumHalfWidth_nonnegative")]
lemma FireCannonPump.sumHalfWidth_nonnegative (pump : FireCannonPump) :
    0 ≤ pump.sumHalfWidth := by
  unfold FireCannonPump.sumHalfWidth
  exact add_nonneg pump.beamA.halfWidth_nonnegative pump.beamB.halfWidth_nonnegative

/-- A receiver-side power-transfer application with explicit extraction efficiency. -/
@[blueprint "def:applications-powertransfer" (title := "applications: PowerTransfer")]
structure PowerTransfer where
  link : LinkBudget
  receiverEfficiency : BoundedFactor

/-- Usable power after link losses and receiver extraction. -/
@[blueprint "def:applications-powertransfer-usablepower" (title := "applications: PowerTransfer.usablePower")]
noncomputable def PowerTransfer.usablePower (transfer : PowerTransfer) : ℝ :=
  transfer.link.receivedPower * transfer.receiverEfficiency.value

/-- Receiver extraction cannot increase the already-delivered link power. -/
@[blueprint "lem:applications-powertransfer-usablepower-le-receivedpower" (title := "applications: PowerTransfer.usablePower_le_receivedPower")]
lemma PowerTransfer.usablePower_le_receivedPower (transfer : PowerTransfer) :
    transfer.usablePower ≤ transfer.link.receivedPower := by
  unfold PowerTransfer.usablePower
  calc
    transfer.link.receivedPower * transfer.receiverEfficiency.value ≤
        transfer.link.receivedPower * 1 :=
      mul_le_mul_of_nonneg_left transfer.receiverEfficiency.le_one
        transfer.link.receivedPower_nonnegative
    _ = transfer.link.receivedPower := by ring

/-- A plasma drive with separate control and propellant energy budgets.

The power balance is an explicit conservation assumption. It replaces the
unsupported vacuum-energy claim with a model that can later be calibrated to a
measured drive. -/
@[blueprint "def:applications-plasmadrive" (title := "applications: PlasmaDrive")]
structure PlasmaDrive where
  controlPower : ℝ
  controlPower_nonnegative : 0 ≤ controlPower
  propellantPower : ℝ
  propellantPower_nonnegative : 0 ≤ propellantPower
  outputPower : ℝ
  outputPower_nonnegative : 0 ≤ outputPower
  powerBalance : outputPower ≤ controlPower + propellantPower

/-- The modeled plasma drive cannot output more power than its declared inputs. -/
@[blueprint "lem:applications-plasmadrive-output-le-input" (title := "applications: PlasmaDrive.output_le_input")]
lemma PlasmaDrive.output_le_input (drive : PlasmaDrive) :
    drive.outputPower ≤ drive.controlPower + drive.propellantPower :=
  drive.powerBalance

end Signals.Applications
