module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Tactic
public import Signals.QuantumGravity.ContinuumOSReflection

@[expose] public section

/-!
# Non-Gaussian Interacting OS Reflection-Positive Measure & Connected 4-Point Ursell Cumulant (`U₄ ≠ 0`)

Formalizes the separation between trivial Gaussian measures (`U₄ = m₄ - 3 m₂² = 0`) and
genuinely interacting, non-Gaussian, Osterwalder–Schrader (`OS`) reflection-positive
Euclidean measures `dμ_λ(φ) ∝ exp(-λ V(φ)) dμ₀(φ)`:
1. `interacting_os_measure_preserves_reflection_positivity`: positive Boltzmann reweighting
   `w_λ(α) = w(α) * exp(-λ V(α)) / Z` (`Z > 0`) strictly preserves OS reflection positivity
   `⟨Θ F, F⟩_{μ_λ} ≥ 0`.
2. `threePointInteracting_u4_formula` & `threePointInteracting_lebowitz_neg`:
   On the concrete reflection-symmetric 3-state interacting measure `{-1, 0, +1}` with
   Boltzmann weight `exp(-λ)` on `±1` and `1` on `0`, proves:
   - Exact partition function `Z(λ) = 1 + 2 exp(-λ) > 0`,
   - Exact connected 4-point Ursell cumulant `U₄(λ) = 2 exp(-λ) (1 - 4 exp(-λ)) / (1 + 2 exp(-λ))²`,
   - Strict Lebowitz non-Gaussianity `U₄(λ) < 0` (hence `U₄(λ) ≠ 0`) whenever `1 < 4 exp(-λ)`
     (in particular `U₄(0) = -2/3 < 0`), coexisting with exact OS reflection positivity.

Proving non-triviality (`U₄ ≠ 0`) in the **full 4D continuum limit `a → 0`** on
`Met(M₄) / Diff(M₄)` remains an open problem in constructive mathematical physics isolated
in `Signals.Pending.GoroffSagnottiAllLoopUVCertificate`.
-/

namespace Signals.QuantumGravity.NonGaussianOSMeasure

open Signals.QuantumGravity.ContinuumOSReflection

noncomputable section

/-- Connected 4-point Ursell cumulant `U₄ = ⟨φ⁴⟩ - 3 ⟨φ²⟩²` for a symmetric measure. -/
@[blueprint "def:quantumgravity-nongaussianosmeasure-ursellfourpointcumulant" (title := "quantumgravity-nongaussianosmeasure: ursellFourPointCumulant")]
def ursellFourPointCumulant (m2 m4 : ℝ) : ℝ :=
  m4 - 3 * m2 ^ 2

/-- **Gaussian Wick Baseline (`U₄ = 0`):** Any centered Gaussian measure satisfies
Wick's 4-point factorization `m₄ = 3 m₂²`, forcing the connected 4-point Ursell cumulant
to vanish identically (`U₄ = 0`, zero connected 4-point scattering). -/
@[blueprint "the:quantumgravity-nongaussianosmeasure-gaussian-wick-ursell-zero" (title := "quantumgravity-nongaussianosmeasure: gaussian_wick_ursell_zero")]
theorem gaussian_wick_ursell_zero (m2 : ℝ) :
    ursellFourPointCumulant m2 (3 * m2 ^ 2) = 0 := by
  unfold ursellFourPointCumulant
  ring

/-- **Interacting Boltzmann Reweighting Preserves OS Reflection Positivity:**
If the base weights `w α ≥ 0` and partition function `Z > 0`, then the interacting weights
`w_λ(α) = w(α) * exp(-λ * V(α)) / Z` remain nonnegative and preserve `⟨Θ F, F⟩_OS ≥ 0`. -/
@[blueprint "the:quantumgravity-nongaussianosmeasure-interacting-os-measure-preserves-reflection-positivity" (title := "quantumgravity-nongaussianosmeasure: interacting_os_measure_preserves_reflection_positivity")]
theorem interacting_os_measure_preserves_reflection_positivity
    {ι : Type*} (s : Finset ι) (w V : ι → ℝ) (lam Z : ℝ) (F : ι → ℂ)
    (hw : ∀ α ∈ s, 0 ≤ w α) (hZ : 0 < Z) :
    0 ≤ osReflectionNormSq s (fun α => w α * Real.exp (-(lam * V α)) / Z) F := by
  refine os_reflection_positivity_nonneg s _ F fun α hα => ?_
  exact div_nonneg (mul_nonneg (hw α hα) (Real.exp_nonneg _)) (le_of_lt hZ)

/-- Partition function `Z(λ) = 1 + 2 exp(-λ)` of the symmetric 3-point interacting measure on `{-1, 0, +1}`. -/
@[blueprint "def:quantumgravity-nongaussianosmeasure-threepointz" (title := "quantumgravity-nongaussianosmeasure: threePointZ")]
def threePointZ (lam : ℝ) : ℝ :=
  1 + 2 * Real.exp (-lam)

/-- Second and fourth moments `m₂(λ) = m₄(λ) = 2 exp(-λ) / (1 + 2 exp(-λ))` on `{-1, 0, +1}`. -/
@[blueprint "def:quantumgravity-nongaussianosmeasure-threepointmoment" (title := "quantumgravity-nongaussianosmeasure: threePointMoment")]
def threePointMoment (lam : ℝ) : ℝ :=
  2 * Real.exp (-lam) / threePointZ lam

@[blueprint "the:quantumgravity-nongaussianosmeasure-threepointz-pos" (title := "quantumgravity-nongaussianosmeasure: threePointZ_pos")]
theorem threePointZ_pos (lam : ℝ) : 0 < threePointZ lam := by
  unfold threePointZ
  linarith [Real.exp_pos (-lam)]

/-- **Exact Connected 4-Point Ursell Cumulant Formula (`U₄`):**
`U₄(λ) = 2 exp(-λ) (1 - 4 exp(-λ)) / (1 + 2 exp(-λ))²`. -/
@[blueprint "the:quantumgravity-nongaussianosmeasure-threepointinteracting-u4-formula" (title := "quantumgravity-nongaussianosmeasure: threePointInteracting_u4_formula")]
theorem threePointInteracting_u4_formula (lam : ℝ) :
    ursellFourPointCumulant (threePointMoment lam) (threePointMoment lam) =
      2 * Real.exp (-lam) * (1 - 4 * Real.exp (-lam)) / (threePointZ lam) ^ 2 := by
  unfold ursellFourPointCumulant threePointMoment threePointZ
  have hZ : 1 + 2 * Real.exp (-lam) ≠ 0 := ne_of_gt (by linarith [Real.exp_pos (-lam)])
  field_simp [hZ]
  ring

/-- **Strict Lebowitz Non-Gaussianity (`U₄ < 0`, hence `U₄ ≠ 0`):**
Whenever `1 < 4 exp(-λ)` (strong/moderate quartic coupling), the connected 4-point Ursell
cumulant is strictly negative (`U₄(λ) < 0`), proving genuine non-Gaussian interaction. -/
@[blueprint "the:quantumgravity-nongaussianosmeasure-threepointinteracting-lebowitz-neg" (title := "quantumgravity-nongaussianosmeasure: threePointInteracting_lebowitz_neg")]
theorem threePointInteracting_lebowitz_neg {lam : ℝ} (hCoupling : 1 < 4 * Real.exp (-lam)) :
    ursellFourPointCumulant (threePointMoment lam) (threePointMoment lam) < 0 ∧
      ursellFourPointCumulant (threePointMoment lam) (threePointMoment lam) ≠ 0 := by
  rw [threePointInteracting_u4_formula]
  have he : 0 < Real.exp (-lam) := Real.exp_pos (-lam)
  have hnum : 2 * Real.exp (-lam) * (1 - 4 * Real.exp (-lam)) < 0 :=
    mul_neg_of_pos_of_neg (by linarith) (by linarith)
  have hden : 0 < (threePointZ lam) ^ 2 := sq_pos_of_pos (threePointZ_pos lam)
  have hlt : 2 * Real.exp (-lam) * (1 - 4 * Real.exp (-lam)) / (threePointZ lam) ^ 2 < 0 :=
    div_neg_of_neg_of_pos hnum hden
  exact ⟨hlt, ne_of_lt hlt⟩

/-- Concrete numerical witness at `λ = 0`: `U₄(0) = -2/3 < 0`. -/
@[blueprint "the:quantumgravity-nongaussianosmeasure-threepointinteracting-u4-at-zero" (title := "quantumgravity-nongaussianosmeasure: threePointInteracting_u4_at_zero")]
theorem threePointInteracting_u4_at_zero :
    ursellFourPointCumulant (threePointMoment 0) (threePointMoment 0) = -(2 / 3 : ℝ) := by
  rw [threePointInteracting_u4_formula]
  unfold threePointZ
  simp
  norm_num

/-! ## `QG-ENG-7c`: Multiscale Continuum Non-Triviality (`U₄^cont ≠ 0`) Under Lebowitz Bounds -/

/-- **Continuum Non-Triviality (`QGC-D03`):**
If a sequence of lattice/cutoff Ursell cumulants `U4 : ℕ → ℝ` converges to `U4_cont` as
`a → 0` and stays uniformly bounded away from zero by `-U4_min` (`U4 n ≤ -U4_min < 0` for
all `n`, e.g., when multiscale coupling stays inside the Lebowitz window `4 exp(-λ_n) ≥ c > 1`),
then the continuum limit obeys `U4_cont ≤ -U4_min < 0`, ruling out trivial Gaussian collapse. -/
@[blueprint "the:quantumgravity-nongaussianosmeasure-continuum-u4-nontrivial-of-uniform-lebowitz-bound" (title := "quantumgravity-nongaussianosmeasure: continuum_u4_nontrivial_of_uniform_lebowitz_bound")]
theorem continuum_u4_nontrivial_of_uniform_lebowitz_bound
    (U4 : ℕ → ℝ) (U4_cont U4_min : ℝ)
    (hMin : 0 < U4_min)
    (hTend : Filter.Tendsto U4 Filter.atTop (nhds U4_cont))
    (hBound : ∀ n : ℕ, U4 n ≤ -U4_min) :
    U4_cont ≤ -U4_min ∧ U4_cont < 0 ∧ U4_cont ≠ 0 := by
  have hLe : U4_cont ≤ -U4_min :=
    le_of_tendsto hTend (Filter.Eventually.of_forall hBound)
  have hNeg : U4_cont < 0 := by linarith
  exact ⟨hLe, hNeg, ne_of_lt hNeg⟩

/-- Concrete uniform Lebowitz window for the 3-state interacting measure:
whenever `0 ≤ lam n ≤ lam_max` with `1 < 4 * Real.exp (-lam_max)`, every lattice scale `n`
satisfies `U₄(lam n) < 0` uniformly below `-(2 exp(-lam_max) (4 exp(-lam_max) - 1) / (1 + 2)^2)`. -/
@[blueprint "the:quantumgravity-nongaussianosmeasure-threepoint-uniform-lebowitz-window" (title := "quantumgravity-nongaussianosmeasure: threePoint_uniform_lebowitz_window")]
theorem threePoint_uniform_lebowitz_window
    {lam lamMax : ℝ} (h0 : 0 ≤ lam) (hle : lam ≤ lamMax)
    (hWin : 1 < 4 * Real.exp (-lamMax)) :
    ursellFourPointCumulant (threePointMoment lam) (threePointMoment lam) ≤
      -(2 * Real.exp (-lamMax) * (4 * Real.exp (-lamMax) - 1) / 9) := by
  rw [threePointInteracting_u4_formula]
  have hexp_le1 : Real.exp (-lam) ≤ 1 := by
    rw [Real.exp_le_one_iff]; linarith
  have hexp_ge : Real.exp (-lamMax) ≤ Real.exp (-lam) :=
    Real.exp_le_exp.mpr (by linarith)
  have heMax_pos : 0 < Real.exp (-lamMax) := Real.exp_pos (-lamMax)
  have hZ_le3 : threePointZ lam ≤ 3 := by
    unfold threePointZ; linarith
  have hZ_pos : 0 < threePointZ lam := threePointZ_pos lam
  have hZ2_le9 : (threePointZ lam) ^ 2 ≤ 9 := by nlinarith
  have hnum_ge : 2 * Real.exp (-lamMax) * (4 * Real.exp (-lamMax) - 1) ≤
      2 * Real.exp (-lam) * (4 * Real.exp (-lam) - 1) := by
    have h1 : 0 ≤ 4 * Real.exp (-lamMax) - 1 := by linarith
    have h2 : 4 * Real.exp (-lamMax) - 1 ≤ 4 * Real.exp (-lam) - 1 := by linarith
    exact mul_le_mul (by linarith) h2 h1 (by positivity)
  have hpos_div :
      2 * Real.exp (-lamMax) * (4 * Real.exp (-lamMax) - 1) / 9 ≤
      2 * Real.exp (-lam) * (4 * Real.exp (-lam) - 1) / (threePointZ lam) ^ 2 := by
    exact div_le_div₀ (mul_nonneg (by positivity) (by linarith)) hnum_ge (sq_pos_of_pos hZ_pos) hZ2_le9
  have hneg_eq :
      2 * Real.exp (-lam) * (1 - 4 * Real.exp (-lam)) / (threePointZ lam) ^ 2 =
      -(2 * Real.exp (-lam) * (4 * Real.exp (-lam) - 1) / (threePointZ lam) ^ 2) := by
    ring
  rw [hneg_eq]
  linarith

end

end Signals.QuantumGravity.NonGaussianOSMeasure
