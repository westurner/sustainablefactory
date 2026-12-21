module

public import Architect
public import Mathlib.Basic.Real.Basic
public import Mathlib.Tactic

@[expose] public section

namespace Signals.Units

/-- A frequency measured in hertz. -/
@[blueprint "def:units-frequency" (title := "units: Frequency")]
structure Frequency where
  hz : ℝ

/-- A length measured in metres. -/
@[blueprint "def:units-length" (title := "units: Length")]
structure Length where
  meters : ℝ

/-- A duration measured in seconds. -/
@[blueprint "def:units-duration" (title := "units: Duration")]
structure Duration where
  seconds : ℝ

/-- A volume measured in cubic metres. -/
@[blueprint "def:units-volume" (title := "units: Volume")]
structure Volume where
  cubicMeters : ℝ

/-- A power measured in watts. -/
@[blueprint "def:units-power" (title := "units: Power")]
structure Power where
  watts : ℝ

/-- An electrical current measured in amperes. -/
@[blueprint "def:units-current" (title := "units: Current")]
structure Current where
  amperes : ℝ

/-- A photodetector responsivity measured in amperes per watt. -/
@[blueprint "def:units-responsivity" (title := "units: Responsivity")]
structure Responsivity where
  amperesPerWatt : ℝ

/-- A current-noise power spectral density measured in amperes squared per hertz. -/
@[blueprint "def:units-currentnoisepowerdensity" (title := "units: CurrentNoisePowerDensity")]
structure CurrentNoisePowerDensity where
  amperesSquaredPerHertz : ℝ

/-- An energy measured in joules. -/
@[blueprint "def:units-energy" (title := "units: Energy")]
structure Energy where
  joules : ℝ

/-- An electrical potential measured in volts. -/
@[blueprint "def:units-voltage" (title := "units: Voltage")]
structure Voltage where
  volts : ℝ

/-- An electrical current density measured in amperes per square metre. -/
@[blueprint "def:units-currentdensity" (title := "units: CurrentDensity")]
structure CurrentDensity where
  amperesPerSquareMeter : ℝ

/-- An absolute temperature measured in kelvin. -/
@[blueprint "def:units-temperature" (title := "units: Temperature")]
structure Temperature where
  kelvin : ℝ

/-- A relative humidity represented as a fraction of saturation. -/
@[blueprint "def:units-relativehumidity" (title := "units: RelativeHumidity")]
structure RelativeHumidity where
  fraction : ℝ

/-- An absorbed radiation dose measured in gray (joules per kilogram). -/
@[blueprint "def:units-absorbeddose" (title := "units: AbsorbedDose")]
structure AbsorbedDose where
  grays : ℝ

/-- A dynamic viscosity measured in pascal-seconds. -/
@[blueprint "def:units-dynamicviscosity" (title := "units: DynamicViscosity")]
structure DynamicViscosity where
  pascalSeconds : ℝ

/-- An electrical conductivity measured in siemens per metre. -/
@[blueprint "def:units-electricalconductivity" (title := "units: ElectricalConductivity")]
structure ElectricalConductivity where
  siemensPerMeter : ℝ

/-- A magnetic flux density measured in tesla. -/
@[blueprint "def:units-magneticfluxdensity" (title := "units: MagneticFluxDensity")]
structure MagneticFluxDensity where
  tesla : ℝ

/-- A power density measured in watts per cubic metre. -/
@[blueprint "def:units-powerdensity" (title := "units: PowerDensity")]
structure PowerDensity where
  wattsPerCubicMeter : ℝ

/-- A laser fluence measured in joules per square metre. -/
@[blueprint "def:units-laserfluence" (title := "units: LaserFluence")]
structure LaserFluence where
  joulesPerSquareMeter : ℝ

/-- An amount of substance measured in moles. -/
@[blueprint "def:units-amountofsubstance" (title := "units: AmountOfSubstance")]
structure AmountOfSubstance where
  moles : ℝ

/-- A molar flow rate measured in moles per second. -/
@[blueprint "def:units-molarflowrate" (title := "units: MolarFlowRate")]
structure MolarFlowRate where
  molesPerSecond : ℝ

/-- A mass density measured in kilograms per cubic metre. -/
@[blueprint "def:units-massdensity" (title := "units: MassDensity")]
structure MassDensity where
  kilogramsPerCubicMeter : ℝ

/-- A mass flow rate measured in kilograms per second. -/
@[blueprint "def:units-massflowrate" (title := "units: MassFlowRate")]
structure MassFlowRate where
  kilogramsPerSecond : ℝ

/-- A speed measured in metres per second. -/
@[blueprint "def:units-speed" (title := "units: Speed")]
structure Speed where
  metersPerSecond : ℝ

/-- An area measured in square metres. -/
@[blueprint "def:units-area" (title := "units: Area")]
structure Area where
  squareMeters : ℝ

/-- A force measured in newtons. -/
@[blueprint "def:units-force" (title := "units: Force")]
structure Force where
  newtons : ℝ

/-- A pressure measured in pascals. -/
@[blueprint "def:units-pressure" (title := "units: Pressure")]
structure Pressure where
  pascals : ℝ

/-- A heat flux measured in watts per square metre. -/
@[blueprint "def:units-heatflux" (title := "units: HeatFlux")]
structure HeatFlux where
  wattsPerSquareMeter : ℝ

/-- A polarization-current density measured in amperes per square metre. -/
@[blueprint "def:units-polarizationcurrentdensity" (title := "units: PolarizationCurrentDensity")]
structure PolarizationCurrentDensity where
  amperesPerSquareMeter : ℝ

/-- A peak electric-field amplitude measured in volts per metre. -/
@[blueprint "def:units-electricfieldamplitude" (title := "units: ElectricFieldAmplitude")]
structure ElectricFieldAmplitude where
  voltsPerMeter : ℝ

/-- Plane-wave irradiance measured in watts per square metre. -/
@[blueprint "def:units-irradiance" (title := "units: Irradiance")]
structure Irradiance where
  wattsPerSquareMeter : ℝ

/-- The vacuum speed of light used by the irradiance calibration model. -/
@[blueprint "def:units-vacuumspeedoflight" (title := "units: vacuumSpeedOfLight")]
def vacuumSpeedOfLight : ℝ := 299792458

/-- The vacuum permittivity used by the irradiance calibration model. -/
@[blueprint "def:units-vacuumpermittivity" (title := "units: vacuumPermittivity")]
noncomputable def vacuumPermittivity : ℝ := 8.8541878128 * 10 ^ (-12 : ℤ)

/-- Irradiance of a plane wave from its peak electric-field amplitude. -/
@[blueprint "def:units-planewaveirradiance" (title := "units: planeWaveIrradiance")]
noncomputable def planeWaveIrradiance (field : ElectricFieldAmplitude) : Irradiance :=
  { wattsPerSquareMeter :=
      (1 / 2 : ℝ) * vacuumSpeedOfLight * vacuumPermittivity *
        field.voltsPerMeter ^ 2 }

/-- Convert watts per square metre to watts per square centimetre. -/
@[blueprint "def:units-wattspersquarecentimeter" (title := "units: wattsPerSquareCentimeter")]
noncomputable def wattsPerSquareCentimeter (irradiance : Irradiance) : ℝ :=
  irradiance.wattsPerSquareMeter / 10000

/-- Construct a frequency from a value expressed in gigahertz. -/
@[blueprint "def:units-gigahertz" (title := "units: gigahertz")]
def gigahertz (value : ℝ) : Frequency :=
  { hz := value * 10 ^ 9 }

/-- The representation of 400 GHz in hertz. -/
@[blueprint "lem:units-gigahertz-400-hz" (title := "units: gigahertz_400_hz")]
lemma gigahertz_400_hz : (gigahertz 400).hz = 400 * 10 ^ 9 := by
  rfl

/-- A 1e6 V/m peak field corresponds to about 1.33e9 W/m² in vacuum. -/
@[blueprint "lem:units-irradiance-one-megavolt-per-meter-bounds" (title := "units: irradiance_one_megavolt_per_meter_bounds")]
lemma irradiance_one_megavolt_per_meter_bounds :
    1.3 * 10 ^ 9 <
        (planeWaveIrradiance ⟨10 ^ 6⟩).wattsPerSquareMeter ∧
      (planeWaveIrradiance ⟨10 ^ 6⟩).wattsPerSquareMeter < 1.4 * 10 ^ 9 := by
  have hten : (10 : ℝ) ^ 12 = 1000000000000 := by norm_num
  norm_num [planeWaveIrradiance, vacuumSpeedOfLight, vacuumPermittivity, zpow_neg,
    hten]

/-- The same field is about 132.7 kW/cm², not 1.3--2.5 kW/cm². -/
@[blueprint "lem:units-irradiance-one-megavolt-per-meter-watts-per-square-centimeter-bounds" (title := "units: irradiance_one_megavolt_per_meter_watts_per_square_centimeter_bounds")]
lemma irradiance_one_megavolt_per_meter_watts_per_square_centimeter_bounds :
    132000 < wattsPerSquareCentimeter (planeWaveIrradiance ⟨10 ^ 6⟩) ∧
      wattsPerSquareCentimeter (planeWaveIrradiance ⟨10 ^ 6⟩) < 134000 := by
  have hten : (10 : ℝ) ^ 12 = 1000000000000 := by norm_num
  norm_num [wattsPerSquareCentimeter, planeWaveIrradiance, vacuumSpeedOfLight,
    vacuumPermittivity, zpow_neg, hten]

end Signals.Units
