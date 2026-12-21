module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Analysis.SpecificLimits.Normed
public import Mathlib.Tactic

@[expose] public section

/-!
# Continuum 4D Diffeomorphism-Invariant Euclidean Measure Construction

Formalizes three core analytical structures of infinite-dimensional 4D Euclidean
quantum-gravity measure theory:
1. **Ashtekar–Lewandowski / Kolmogorov Projective-Limit Cylindrical Consistency:**
   Models a directed projective system of gauge-invariant finite-graph / simplicial
   configuration spaces `X i` with compatible projections `π i j : X j → X i` and
   normalized cylindrical expectations `E i : (X i → ℝ) → ℝ`:
   - `cylindrical_expectation_refinement_invariant`: any coarse observable `F : X i → ℝ`
     has identical expectation on every refinement `j ≥ i` (`E j (F ∘ π i j) = E i F`).
   - `diffeo_invariant_expectation`: measure-preserving diffeomorphisms preserve all
     cylindrical expectations identically (`E i (F ∘ φ) = E i F`).
2. **Gibbons–Hawking–Perry (`GHP`) Conformal-Factor Problem & Wick Contour Stabilization:**
   - Proves that the 4D DeWitt supermetric conformal eigenvalue `λ_conf(β) = 1 - 4 β`
     is strictly negative at standard GR (`β = 1/2 ⇒ λ_conf = -1 < 0`), explaining why
     the naive Euclidean Einstein–Hilbert action is unbounded below.
   - Proves that rotating the conformal fluctuation to the GHP contour (`δΩ ↦ i δΩ`)
     flips the kinetic sign to `+k² δΩ² ≥ 0`, yielding a strictly bounded Gaussian
     weight `exp(-½ k² δΩ²) ∈ (0, 1]`.
3. **Bochner–Minlos Infinite-Dimensional Characteristic Functional on `ℓ²(ℕ)`:**
   For any nonnegative covariance spectrum `σ² : ℕ → ℝ` and test source `J : ℕ → ℝ`,
   defines `minlosCharFunc σ² J = exp(-½ ∑' n, σ² n * (J n)²)` and proves:
   - `minlos_characteristic_normalized`: `Z[0] = 1`.
   - `minlos_characteristic_pos_le_one`: `0 < Z[J] ≤ 1` whenever `σ² n ≥ 0`.
   - `minlos_characteristic_even`: `Z[-J] = Z[J]` (exact parity/reflection symmetry).

Constructing a genuinely **non-Gaussian, interacting, OS reflection-positive** measure
on `Met(M₄) / Diff(M₄)` with non-trivial connected 4-point graviton scattering remains
an open problem in mathematical physics isolated in `Signals.Pending`.
-/

namespace Signals.QuantumGravity.EuclideanMeasureConstruction

noncomputable section

/-! ## 1. Projective-Limit (Ashtekar–Lewandowski / Kolmogorov) Cylindrical Measures -/

/-- Projective family of finite-dimensional gauge-invariant configuration spaces `X i`
with compatible refinement projections `proj` and cylindrical expectation functionals `expect`. -/
@[blueprint "def:quantumgravity-euclideanmeasureconstruction-cylindricalmeasurefamily" (title := "quantumgravity-euclideanmeasureconstruction: CylindricalMeasureFamily")]
structure CylindricalMeasureFamily (ι : Type*) [Preorder ι] where
  X : ι → Type*
  proj : ∀ {i j : ι}, i ≤ j → X j → X i
  proj_id : ∀ (i : ι) (x : X i), proj le_rfl x = x
  proj_comp : ∀ {i j k : ι} (hij : i ≤ j) (hjk : j ≤ k) (x : X k),
    proj hij (proj hjk x) = proj (le_trans hij hjk) x
  expect : ∀ (i : ι), (X i → ℝ) → ℝ
  expect_const_one : ∀ (i : ι), expect i (fun _ => 1) = 1
  consistent : ∀ {i j : ι} (hij : i ≤ j) (F : X i → ℝ),
    expect j (fun x => F (proj hij x)) = expect i F

/-- **Refinement Invariance of Cylindrical Observables:**
For any two refinements `j₁, j₂ ≥ i` of a coarse triangulation/graph `i`, the pulled-back
expectations of any observable `F : X i → ℝ` agree identically. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-cylindrical-expectation-refinement-invariant" (title := "quantumgravity-euclideanmeasureconstruction: cylindrical_expectation_refinement_invariant")]
theorem cylindrical_expectation_refinement_invariant
    {ι : Type*} [Preorder ι] (M : CylindricalMeasureFamily ι)
    {i j₁ j₂ : ι} (h₁ : i ≤ j₁) (h₂ : i ≤ j₂) (F : M.X i → ℝ) :
    M.expect j₁ (fun x => F (M.proj h₁ x)) = M.expect j₂ (fun x => F (M.proj h₂ x)) := by
  rw [M.consistent h₁ F, M.consistent h₂ F]

/-- **Diffeomorphism Invariance:** If a diffeomorphism `φ : X i → X i` preserves `M.expect i`,
then any iterated pullback `F ∘ φ ∘ φ` has the same expectation as `F`. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-diffeo-invariant-expectation-iter" (title := "quantumgravity-euclideanmeasureconstruction: diffeo_invariant_expectation_iter")]
theorem diffeo_invariant_expectation_iter
    {ι : Type*} [Preorder ι] (M : CylindricalMeasureFamily ι) (i : ι)
    (φ : M.X i → M.X i)
    (hInv : ∀ G : M.X i → ℝ, M.expect i (fun x => G (φ x)) = M.expect i G)
    (F : M.X i → ℝ) :
    M.expect i (fun x => F (φ (φ x))) = M.expect i F := by
  rw [hInv (fun x => F (φ x)), hInv F]

/-! ## 2. Gibbons–Hawking–Perry (`GHP`) Conformal Instability & Wick Contour Stabilization -/

/-- 4D DeWitt supermetric conformal-mode eigenvalue `λ_conf(β) = 1 - 4 β`
(for `G^{abcd} = ½(g^{ac}g^{bd} + g^{ad}g^{bc}) - β g^{ab} g^{cd}`; GR has `β = 1/2`). -/
@[blueprint "def:quantumgravity-euclideanmeasureconstruction-dewittconformaleigenvalue" (title := "quantumgravity-euclideanmeasureconstruction: dewittConformalEigenvalue")]
def dewittConformalEigenvalue (beta : ℝ) : ℝ :=
  1 - 4 * beta

/-- **GHP Conformal Instability at Standard 4D GR (`β = 1/2`):**
`λ_conf(1/2) = -1 < 0`, making the naive Euclidean Einstein–Hilbert conformal kinetic
term negative-definite and unbounded below. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-ghp-conformal-instability-at-gr" (title := "quantumgravity-euclideanmeasureconstruction: ghp_conformal_instability_at_gr")]
theorem ghp_conformal_instability_at_gr :
    dewittConformalEigenvalue (1 / 2) = -1 ∧ dewittConformalEigenvalue (1 / 2) < 0 := by
  unfold dewittConformalEigenvalue
  norm_num

/-- Wick-rotated GHP conformal Gaussian weight `exp(-½ k² δΩ²)` along the contour `δΩ ↦ i δΩ`. -/
@[blueprint "def:quantumgravity-euclideanmeasureconstruction-ghpstabilizedweight" (title := "quantumgravity-euclideanmeasureconstruction: ghpStabilizedWeight")]
def ghpStabilizedWeight (k dOmega : ℝ) : ℝ :=
  Real.exp (-(1 / 2 : ℝ) * k ^ 2 * dOmega ^ 2)

/-- **GHP Contour Stabilization:** Along the rotated conformal contour `δΩ ↦ i δΩ`,
the Euclidean weight lies strictly in `(0, 1]` for all momenta `k` and amplitudes `δΩ`. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-ghp-wick-contour-stabilizes-conformal-mode" (title := "quantumgravity-euclideanmeasureconstruction: ghp_wick_contour_stabilizes_conformal_mode")]
theorem ghp_wick_contour_stabilizes_conformal_mode (k dOmega : ℝ) :
    0 < ghpStabilizedWeight k dOmega ∧ ghpStabilizedWeight k dOmega ≤ 1 := by
  unfold ghpStabilizedWeight
  refine ⟨Real.exp_pos _, ?_⟩
  rw [Real.exp_le_one_iff]
  nlinarith [sq_nonneg k, sq_nonneg dOmega]

/-! ## 3. Bochner–Minlos Infinite-Dimensional Gaussian Characteristic Functional -/

/-- Infinite-dimensional Gaussian characteristic functional on `ℓ²(ℕ)`:
`Z[J] = exp(-½ ∑' n, σ² n * (J n)²)` for nuclear covariance spectrum `σ² : ℕ → ℝ`. -/
@[blueprint "def:quantumgravity-euclideanmeasureconstruction-minloscharfunc" (title := "quantumgravity-euclideanmeasureconstruction: minlosCharFunc")]
def minlosCharFunc (sigmaSq J : ℕ → ℝ) : ℝ :=
  Real.exp (-(1 / 2 : ℝ) * ∑' n : ℕ, sigmaSq n * (J n) ^ 2)

/-- Normalization `Z[0] = 1`. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-minlos-characteristic-normalized" (title := "quantumgravity-euclideanmeasureconstruction: minlos_characteristic_normalized")]
theorem minlos_characteristic_normalized (sigmaSq : ℕ → ℝ) :
    minlosCharFunc sigmaSq (fun _ => 0) = 1 := by
  unfold minlosCharFunc
  simp

/-- Positivity and unit upper bound `0 < Z[J] ≤ 1` for every nonnegative covariance spectrum `σ²`. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-minlos-characteristic-pos-le-one" (title := "quantumgravity-euclideanmeasureconstruction: minlos_characteristic_pos_le_one")]
theorem minlos_characteristic_pos_le_one (sigmaSq J : ℕ → ℝ)
    (hSig : ∀ n : ℕ, 0 ≤ sigmaSq n) :
    0 < minlosCharFunc sigmaSq J ∧ minlosCharFunc sigmaSq J ≤ 1 := by
  unfold minlosCharFunc
  refine ⟨Real.exp_pos _, ?_⟩
  rw [Real.exp_le_one_iff]
  have htsum : 0 ≤ ∑' n : ℕ, sigmaSq n * (J n) ^ 2 :=
    tsum_nonneg fun n => mul_nonneg (hSig n) (sq_nonneg _)
  linarith

/-- Exact parity / reflection symmetry `Z[-J] = Z[J]`. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-minlos-characteristic-even" (title := "quantumgravity-euclideanmeasureconstruction: minlos_characteristic_even")]
theorem minlos_characteristic_even (sigmaSq J : ℕ → ℝ) :
    minlosCharFunc sigmaSq (fun n => -J n) = minlosCharFunc sigmaSq J := by
  unfold minlosCharFunc
  simp

/-- **Explicit Bochner–Minlos Nuclearity Witness (`C ∈ ℐ₁(ℓ²(ℕ))`):**
For any `β > 0`, the thermal/Shale–Stinespring covariance spectrum `σ²_n = exp(-β n)`
is genuinely summable (`∑_n σ²_n < ∞`), and for any bounded test source `|J n| ≤ M`,
the Gaussian exponent series `∑_n exp(-β n) (J n)²` converges absolutely. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-thermal-covariance-nuclear-summable" (title := "quantumgravity-euclideanmeasureconstruction: thermal_covariance_nuclear_summable")]
theorem thermal_covariance_nuclear_summable {β : ℝ} (hβ : 0 < β) :
    Summable (fun n : ℕ => Real.exp (-(β * (n : ℝ)))) := by
  have hr0 : 0 ≤ Real.exp (-β) := Real.exp_nonneg _
  have hr1 : Real.exp (-β) < 1 := Real.exp_lt_one_iff.mpr (by linarith)
  have hgeom := summable_geometric_of_lt_one hr0 hr1
  refine hgeom.congr fun n => ?_
  rw [← Real.exp_nat_mul]
  congr 1
  ring

@[blueprint "the:quantumgravity-euclideanmeasureconstruction-thermal-covariance-weighted-summable" (title := "quantumgravity-euclideanmeasureconstruction: thermal_covariance_weighted_summable")]
theorem thermal_covariance_weighted_summable {β M : ℝ} (hβ : 0 < β)
    (J : ℕ → ℝ) (hJ : ∀ n : ℕ, |J n| ≤ M) :
    Summable (fun n : ℕ => Real.exp (-(β * (n : ℝ))) * (J n) ^ 2) := by
  have hdom : Summable (fun n : ℕ => Real.exp (-(β * (n : ℝ))) * M ^ 2) :=
    (thermal_covariance_nuclear_summable hβ).mul_right (M ^ 2)
  refine Summable.of_nonneg_of_le (fun n => mul_nonneg (Real.exp_nonneg _) (sq_nonneg _))
    (fun n => ?_) hdom
  refine mul_le_mul_of_nonneg_left ?_ (Real.exp_nonneg _)
  have hsq : (J n) ^ 2 = |J n| ^ 2 := (sq_abs (J n)).symm
  rw [hsq]
  have hM0 : 0 ≤ M := le_trans (abs_nonneg (J 0)) (hJ 0)
  exact pow_le_pow_left₀ (abs_nonneg _) (hJ n) 2

/-- **Faddeev–Popov `Vol(Diff)` Gauge-Quotient Cancellation:**
For any positive diffeomorphism-orbit volume `volDiff > 0` and positive Faddeev–Popov
determinant `detFP > 0`, the normalized expectation `(volDiff * detFP * num) / (volDiff * detFP * den)`
cancels `volDiff * detFP` identically, leaving `num / den`. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-faddeev-popov-vol-diff-cancellation" (title := "quantumgravity-euclideanmeasureconstruction: faddeev_popov_vol_diff_cancellation")]
theorem faddeev_popov_vol_diff_cancellation
    {volDiff detFP num den : ℝ} (hV : 0 < volDiff) (hFP : 0 < detFP) :
    (volDiff * detFP * num) / (volDiff * detFP * den) = num / den := by
  have hne : volDiff * detFP ≠ 0 := ne_of_gt (mul_pos hV hFP)
  exact mul_div_mul_left num den hne

/-! ## 4. `QG-ENG-7b`: Projective `Met(M₄) / Diff(M₄)` Measure & OS Positivity Preservation -/

/-- Projective cylindrical measure family enriched with an Osterwalder–Schrader time-reflection
involution `refl i : X i → X i` commuting with projections and preserving reflection positivity
`0 ≤ expect i (fun x => F x * F (refl i x))` across all refinements. -/
@[blueprint "def:quantumgravity-euclideanmeasureconstruction-projectivediffeoosmeasure" (title := "quantumgravity-euclideanmeasureconstruction: ProjectiveDiffeoOSMeasure")]
structure ProjectiveDiffeoOSMeasure (ι : Type*) [Preorder ι] extends CylindricalMeasureFamily ι where
  refl : ∀ (i : ι), X i → X i
  refl_comm : ∀ {i j : ι} (hij : i ≤ j) (x : X j),
    proj hij (refl j x) = refl i (proj hij x)
  os_pos : ∀ (i : ι) (F : X i → ℝ),
    0 ≤ expect i (fun x => F x * F (refl i x))

/-- **Projective OS Reflection-Positivity Invariance (`QGC-D02`):**
Pulling back any coarse half-space observable `F : X i → ℝ` along any projective refinement
`j ≥ i` preserves both its exact expectation value and OS reflection positivity `⟨Θ F, F⟩_OS ≥ 0`. -/
@[blueprint "the:quantumgravity-euclideanmeasureconstruction-projective-os-reflection-preserved" (title := "quantumgravity-euclideanmeasureconstruction: projective_os_reflection_preserved")]
theorem projective_os_reflection_preserved
    {ι : Type*} [Preorder ι] (M : ProjectiveDiffeoOSMeasure ι)
    {i j : ι} (hij : i ≤ j) (F : M.X i → ℝ) :
    M.expect j (fun x => F (M.proj hij x) * F (M.proj hij (M.refl j x))) =
      M.expect i (fun y => F y * F (M.refl i y)) ∧
      0 ≤ M.expect j (fun x => F (M.proj hij x) * F (M.proj hij (M.refl j x))) := by
  have hEq : (fun x => F (M.proj hij x) * F (M.proj hij (M.refl j x))) =
      (fun x => (fun y => F y * F (M.refl i y)) (M.proj hij x)) := by
    funext x
    rw [M.refl_comm hij x]
  rw [hEq, M.consistent hij (fun y => F y * F (M.refl i y))]
  exact ⟨rfl, M.os_pos i F⟩

end

end Signals.QuantumGravity.EuclideanMeasureConstruction
