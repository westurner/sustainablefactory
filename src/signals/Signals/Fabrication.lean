module

public import Architect
public import Mathlib.Basic.Real.Basic
public import Mathlib.Tactic

@[expose] public section

namespace Signals.Fabrication

/-- A finite scalar field over a rectangular voxel grid. -/
@[blueprint "def:fabrication-voxelfield" (title := "fabrication: VoxelField")]
structure VoxelField (width height depth : ℕ) where
  value : Fin width → Fin height → Fin depth → ℝ

/-- A programmable phase mask with a pointwise phase bound. -/
@[blueprint "def:fabrication-activemask" (title := "fabrication: ActiveMask")]
structure ActiveMask (width height : ℕ) where
  phase : Fin width → Fin height → ℝ
  phaseBound : ∀ x y, |phase x y| ≤ Real.pi

/-- A calibration result with an explicit absolute-error tolerance. -/
@[blueprint "def:fabrication-calibration" (title := "fabrication: Calibration")]
structure Calibration where
  expected : ℝ
  measured : ℝ
  tolerance : ℝ
  tolerance_nonneg : 0 ≤ tolerance
  errorBound : |measured - expected| ≤ tolerance

/-- The calibration error is bounded by the recorded tolerance. -/
@[blueprint "lem:fabrication-calibration-error-le-tolerance" (title := "fabrication: Calibration.error_le_tolerance")]
lemma Calibration.error_le_tolerance (calibration : Calibration) :
    |calibration.measured - calibration.expected| ≤ calibration.tolerance :=
  calibration.errorBound

/-- A thermal execution budget with its safety condition recorded as data. -/
@[blueprint "def:fabrication-thermalbudget" (title := "fabrication: ThermalBudget")]
structure ThermalBudget where
  peakTemperature : ℝ
  limitTemperature : ℝ
  safe : peakTemperature ≤ limitTemperature

/-- A recorded thermal budget is safe by its explicit bound. -/
@[blueprint "lem:fabrication-thermalbudget-peak-le-limit" (title := "fabrication: ThermalBudget.peak_le_limit")]
lemma ThermalBudget.peak_le_limit (budget : ThermalBudget) :
    budget.peakTemperature ≤ budget.limitTemperature :=
  budget.safe

/-- A rectangular height map for a wafer, ocean patch, or other surface. -/
@[blueprint "def:fabrication-heightmap" (title := "fabrication: HeightMap")]
structure HeightMap (width height : ℕ) where
  elevation : Fin width → Fin height → ℝ

/-- A height map lies in an engineering range when every pixel satisfies it. -/
@[blueprint "def:fabrication-heightmap-withinbounds" (title := "fabrication: HeightMap.WithinBounds")]
def HeightMap.WithinBounds (map : HeightMap width height) (lower upper : ℝ) : Prop :=
  ∀ x y, lower ≤ map.elevation x y ∧ map.elevation x y ≤ upper

/-- A bounded height map has the advertised lower bound at every pixel. -/
@[blueprint "lem:fabrication-heightmap-lower-bound" (title := "fabrication: HeightMap.lower_bound")]
lemma HeightMap.lower_bound {map : HeightMap width height} {lower upper : ℝ}
    (bounds : map.WithinBounds lower upper) (x : Fin width) (y : Fin height) :
  lower ≤ map.elevation x y :=
  (bounds x y).1

/-- A bounded height map has the advertised upper bound at every pixel. -/
@[blueprint "lem:fabrication-heightmap-upper-bound" (title := "fabrication: HeightMap.upper_bound")]
lemma HeightMap.upper_bound {map : HeightMap width height} {lower upper : ℝ}
    (bounds : map.WithinBounds lower upper) (x : Fin width) (y : Fin height) :
  map.elevation x y ≤ upper :=
  (bounds x y).2

end Signals.Fabrication
