import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Topology.MetricSpace.Cauchy
import Mathlib.Tactic

/-!
# Continuum 4D Non-Perturbative QG: Osterwalder–Schrader Reflection Positivity & Continuum-Limit Cauchy Bridge

Formalizes two foundational pillars of continuum non-perturbative 4D Euclidean quantum gravity:
1. **Osterwalder–Schrader (`OS`) Reflection Positivity & Transfer-Matrix Spectral Positivity:**
   - `os_reflection_positivity_nonneg`: for any nonnegative reflection-kernel weights `w α ≥ 0`,
     the OS inner product `osReflectionNormSq w F = ∑ α, w α * ‖F α‖² ≥ 0`.
   - `os_euclidean_correlator_monotone_and_nonneg`: for any spectral representation
     `G(τ) = ∑ α, w α * exp(-E α * τ)` with `w α ≥ 0` and physical energies `E α ≥ 0`,
     `0 ≤ G(τ₂) ≤ G(τ₁)` for all `0 ≤ τ₁ ≤ τ₂`.
2. **Continuum-Limit (`a → 0`) Cauchy Convergence Theorem:**
   - `continuum_limit_exists_of_quadratic_discretization_bound`: if a sequence of
     lattice/CDT/Regge observables `O : ℕ → ℝ` satisfies the `O(a²)` discretization bound
     `|O n - O m| ≤ C * (a n ^ 2 + a m ^ 2)` with `a → 0`, then `O` is Cauchy and converges
     to a unique continuum limit `O_cont ∈ ℝ`.

Constructing the full 4D non-perturbative diffeomorphism-invariant Euclidean path-integral
measure `dμ[g]` satisfying OS reflection positivity in the `a → 0` continuum limit remains
explicitly tracked in `Signals.Pending.GoroffSagnottiAllLoopUVCertificate`.
-/

namespace Signals.QuantumGravity.ContinuumOSReflection

open Complex Filter Topology

noncomputable section

/-- Osterwalder–Schrader Euclidean reflection-positive quadratic form
`⟨Θ F, F⟩_OS = ∑ α ∈ s, w α * ‖F α‖²`. -/
def osReflectionNormSq {ι : Type*} (s : Finset ι) (w : ι → ℝ) (F : ι → ℂ) : ℝ :=
  ∑ α ∈ s, w α * Complex.normSq (F α)

/-- **Osterwalder–Schrader Reflection Positivity (`⟨Θ F, F⟩ ≥ 0`):**
Whenever all reflection-kernel weights are nonnegative (`w α ≥ 0`), the OS quadratic form
is globally nonnegative. -/
theorem os_reflection_positivity_nonneg {ι : Type*} (s : Finset ι) (w : ι → ℝ) (F : ι → ℂ)
    (hw : ∀ α ∈ s, 0 ≤ w α) :
    0 ≤ osReflectionNormSq s w F :=
  Finset.sum_nonneg fun α hα => mul_nonneg (hw α hα) (Complex.normSq_nonneg _)

/-- Euclidean Schwinger two-point correlator `G(τ) = ∑ α ∈ s, w α * exp(-E α * τ)`. -/
def osEuclideanCorrelator {ι : Type*} (s : Finset ι) (w E : ι → ℝ) (τ : ℝ) : ℝ :=
  ∑ α ∈ s, w α * Real.exp (-(E α * τ))

/-- **OS Transfer-Matrix Spectral Positivity & Monotonicity:**
For `w α ≥ 0` and physical energies `E α ≥ 0`, the Euclidean correlator is nonnegative and
monotonically non-increasing for all `0 ≤ τ₁ ≤ τ₂`. -/
theorem os_euclidean_correlator_monotone_and_nonneg
    {ι : Type*} (s : Finset ι) (w E : ι → ℝ)
    (hw : ∀ α ∈ s, 0 ≤ w α) (hE : ∀ α ∈ s, 0 ≤ E α)
    {τ₁ τ₂ : ℝ} (h12 : τ₁ ≤ τ₂) :
    0 ≤ osEuclideanCorrelator s w E τ₂ ∧
      osEuclideanCorrelator s w E τ₂ ≤ osEuclideanCorrelator s w E τ₁ := by
  refine ⟨Finset.sum_nonneg fun α hα => mul_nonneg (hw α hα) (Real.exp_nonneg _), ?_⟩
  refine Finset.sum_le_sum fun α hα => ?_
  refine mul_le_mul_of_nonneg_left ?_ (hw α hα)
  apply Real.exp_le_exp.mpr
  nlinarith [hE α hα]

/-- **Continuum-Limit Existence from `O(a²)` Lattice/CDT Discretization Bounds:**
If lattice spacings `a n → 0` and `|O n - O m| ≤ C * (a n ^ 2 + a m ^ 2)` (`C ≥ 0`),
then `O` is a Cauchy sequence and converges to a unique continuum limit `O_cont ∈ ℝ`. -/
theorem continuum_limit_exists_of_quadratic_discretization_bound
    (O a : ℕ → ℝ) (C : ℝ) (hC : 0 ≤ C)
    (ha0 : Tendsto a atTop (𝓝 0))
    (hDisc : ∀ m n : ℕ, |O m - O n| ≤ C * (a m ^ 2 + a n ^ 2)) :
    ∃ O_cont : ℝ, Tendsto O atTop (𝓝 O_cont) := by
  have hCauchy : CauchySeq O := by
    rw [Metric.cauchySeq_iff]
    intro ε hε
    have ha2 : Tendsto (fun n => C * (a n ^ 2)) atTop (𝓝 0) := by
      have hsq : Tendsto (fun n => a n ^ 2) atTop (𝓝 ((0 : ℝ) ^ 2)) := ha0.pow 2
      simpa using hsq.const_mul C
    rw [Metric.tendsto_atTop] at ha2
    obtain ⟨N, hN⟩ := ha2 (ε / 2) (half_pos hε)
    refine ⟨N, fun m hm n hn => ?_⟩
    rw [Real.dist_eq]
    have hm' : C * a m ^ 2 < ε / 2 := by
      have h1 := hN m hm
      rw [Real.dist_eq, sub_zero, abs_of_nonneg (mul_nonneg hC (sq_nonneg _))] at h1
      exact h1
    have hn' : C * a n ^ 2 < ε / 2 := by
      have h1 := hN n hn
      rw [Real.dist_eq, sub_zero, abs_of_nonneg (mul_nonneg hC (sq_nonneg _))] at h1
      exact h1
    have hbound := hDisc m n
    linarith
  exact cauchySeq_tendsto_of_complete hCauchy

end

end Signals.QuantumGravity.ContinuumOSReflection
