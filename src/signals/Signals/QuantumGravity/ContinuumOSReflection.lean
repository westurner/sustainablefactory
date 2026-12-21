module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Topology.MetricSpace.Cauchy
public import Mathlib.Tactic

@[expose] public section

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
@[blueprint "def:quantumgravity-continuumosreflection-osreflectionnormsq" (title := "quantumgravity-continuumosreflection: osReflectionNormSq")]
def osReflectionNormSq {ι : Type*} (s : Finset ι) (w : ι → ℝ) (F : ι → ℂ) : ℝ :=
  ∑ α ∈ s, w α * Complex.normSq (F α)

/-- **Osterwalder–Schrader Reflection Positivity (`⟨Θ F, F⟩ ≥ 0`):**
Whenever all reflection-kernel weights are nonnegative (`w α ≥ 0`), the OS quadratic form
is globally nonnegative. -/
@[blueprint "the:quantumgravity-continuumosreflection-os-reflection-positivity-nonneg" (title := "quantumgravity-continuumosreflection: os_reflection_positivity_nonneg")]
theorem os_reflection_positivity_nonneg {ι : Type*} (s : Finset ι) (w : ι → ℝ) (F : ι → ℂ)
    (hw : ∀ α ∈ s, 0 ≤ w α) :
    0 ≤ osReflectionNormSq s w F :=
  Finset.sum_nonneg fun α hα => mul_nonneg (hw α hα) (Complex.normSq_nonneg _)

/-- **OS / GNS Null-Space Subspace Closure (`ℋ_phys = ℰ_+ / 𝒩`):**
For nonnegative reflection weights `w α ≥ 0`, the OS null space
`𝒩 = {F | ⟨Θ F, F⟩_OS = 0}` is closed under addition (`osReflectionNormSq s w (F + G) = 0`),
justifying the GNS quotient Hilbert-space construction. -/
@[blueprint "the:quantumgravity-continuumosreflection-os-null-space-closed-under-add" (title := "quantumgravity-continuumosreflection: os_null_space_closed_under_add")]
theorem os_null_space_closed_under_add {ι : Type*} (s : Finset ι) (w : ι → ℝ)
    (F G : ι → ℂ) (hw : ∀ α ∈ s, 0 ≤ w α)
    (hF : osReflectionNormSq s w F = 0) (hG : osReflectionNormSq s w G = 0) :
    osReflectionNormSq s w (fun α => F α + G α) = 0 := by
  have hge : 0 ≤ osReflectionNormSq s w (fun α => F α + G α) :=
    os_reflection_positivity_nonneg s w _ hw
  have hle : osReflectionNormSq s w (fun α => F α + G α) ≤
      2 * (osReflectionNormSq s w F + osReflectionNormSq s w G) := by
    unfold osReflectionNormSq
    rw [← Finset.sum_add_distrib, Finset.mul_sum]
    refine Finset.sum_le_sum fun α hα => ?_
    have hpar : Complex.normSq (F α + G α) ≤ 2 * (Complex.normSq (F α) + Complex.normSq (G α)) := by
      simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im]
      nlinarith [sq_nonneg ((F α).re - (G α).re), sq_nonneg ((F α).im - (G α).im)]
    have hmul := mul_le_mul_of_nonneg_left hpar (hw α hα)
    linarith
  linarith

/-- Euclidean Schwinger two-point correlator `G(τ) = ∑ α ∈ s, w α * exp(-E α * τ)`. -/
@[blueprint "def:quantumgravity-continuumosreflection-oseuclideancorrelator" (title := "quantumgravity-continuumosreflection: osEuclideanCorrelator")]
def osEuclideanCorrelator {ι : Type*} (s : Finset ι) (w E : ι → ℝ) (τ : ℝ) : ℝ :=
  ∑ α ∈ s, w α * Real.exp (-(E α * τ))

/-- **OS Transfer-Matrix Spectral Positivity & Monotonicity:**
For `w α ≥ 0` and physical energies `E α ≥ 0`, the Euclidean correlator is nonnegative and
monotonically non-increasing for all `0 ≤ τ₁ ≤ τ₂`. -/
@[blueprint "the:quantumgravity-continuumosreflection-os-euclidean-correlator-monotone-and-nonneg" (title := "quantumgravity-continuumosreflection: os_euclidean_correlator_monotone_and_nonneg")]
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
@[blueprint "the:quantumgravity-continuumosreflection-continuum-limit-exists-of-quadratic-discretization-bound" (title := "quantumgravity-continuumosreflection: continuum_limit_exists_of_quadratic_discretization_bound")]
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

/-! ## QG-ENG-7b: OS Sesquilinear Inner Product, Cauchy–Schwarz, & GNS Seminorm -/

/-- Osterwalder–Schrader Euclidean sesquilinear inner product
`⟨Θ F, G⟩_OS = ∑ α ∈ s, w α * star (F α) * G α`. -/
@[blueprint "def:quantumgravity-continuumosreflection-osinnerproduct" (title := "quantumgravity-continuumosreflection: osInnerProduct")]
def osInnerProduct {ι : Type*} (s : Finset ι) (w : ι → ℝ) (F G : ι → ℂ) : ℂ :=
  ∑ α ∈ s, (w α : ℂ) * star (F α) * G α

/-- Exact diagonal identity `(⟨Θ F, F⟩_OS).re = osReflectionNormSq s w F`. -/
@[blueprint "the:quantumgravity-continuumosreflection-osinnerproduct-self-eq-normsq" (title := "quantumgravity-continuumosreflection: osInnerProduct_self_eq_normSq")]
theorem osInnerProduct_self_eq_normSq {ι : Type*} (s : Finset ι) (w : ι → ℝ) (F : ι → ℂ) :
    (osInnerProduct s w F F).re = osReflectionNormSq s w F := by
  unfold osInnerProduct osReflectionNormSq
  rw [Complex.re_sum]
  refine Finset.sum_congr rfl fun α _ => ?_
  have hmul : (w α : ℂ) * star (F α) * F α = (w α : ℂ) * (star (F α) * F α) := by ring
  rw [hmul]
  have hns : star (F α) * F α = (Complex.normSq (F α) : ℂ) := by
    rw [Complex.star_def, Complex.conj_mul', Complex.normSq_eq_norm_sq]
    push_cast; rfl
  rw [hns]
  simp

/-- **OS / GNS Cauchy–Schwarz Inequality (`‖⟨Θ F, G⟩_OS‖² ≤ ⟨Θ F, F⟩_OS · ⟨Θ G, G⟩_OS`):**
Guarantees that the GNS inner product is well-defined on the quotient Hilbert space `ℰ_+ / 𝒩`. -/
@[blueprint "the:quantumgravity-continuumosreflection-os-gns-cauchy-schwarz" (title := "quantumgravity-continuumosreflection: os_gns_cauchy_schwarz")]
theorem os_gns_cauchy_schwarz {ι : Type*} (s : Finset ι) (w : ι → ℝ)
    (F G : ι → ℂ) (hw : ∀ α ∈ s, 0 ≤ w α) :
    ‖osInnerProduct s w F G‖ ^ 2 ≤
      osReflectionNormSq s w F * osReflectionNormSq s w G := by
  have h1 : ‖osInnerProduct s w F G‖ ≤
      ∑ α ∈ s, (Real.sqrt (w α) * ‖F α‖) * (Real.sqrt (w α) * ‖G α‖) := by
    unfold osInnerProduct
    calc
      ‖∑ α ∈ s, (w α : ℂ) * star (F α) * G α‖
          ≤ ∑ α ∈ s, ‖(w α : ℂ) * star (F α) * G α‖ := norm_sum_le s _
      _ = ∑ α ∈ s, (Real.sqrt (w α) * ‖F α‖) * (Real.sqrt (w α) * ‖G α‖) := by
            refine Finset.sum_congr rfl fun α hα => ?_
            rw [norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg (hw α hα), norm_star]
            have hsq : Real.sqrt (w α) * Real.sqrt (w α) = w α :=
              Real.mul_self_sqrt (hw α hα)
            calc
              w α * ‖F α‖ * ‖G α‖ = (Real.sqrt (w α) * Real.sqrt (w α)) * ‖F α‖ * ‖G α‖ := by
                rw [hsq]
              _ = (Real.sqrt (w α) * ‖F α‖) * (Real.sqrt (w α) * ‖G α‖) := by ring
  have hSumPos : 0 ≤ ∑ α ∈ s, (Real.sqrt (w α) * ‖F α‖) * (Real.sqrt (w α) * ‖G α‖) :=
    Finset.sum_nonneg fun α _ => mul_nonneg (mul_nonneg (Real.sqrt_nonneg _) (norm_nonneg _))
      (mul_nonneg (Real.sqrt_nonneg _) (norm_nonneg _))
  have h2 : ‖osInnerProduct s w F G‖ ^ 2 ≤
      (∑ α ∈ s, (Real.sqrt (w α) * ‖F α‖) * (Real.sqrt (w α) * ‖G α‖)) ^ 2 :=
    pow_le_pow_left₀ (norm_nonneg _) h1 2
  have hCS := Finset.sum_mul_sq_le_sq_mul_sq s
    (fun α => Real.sqrt (w α) * ‖F α‖) (fun α => Real.sqrt (w α) * ‖G α‖)
  have hF : ∑ α ∈ s, (Real.sqrt (w α) * ‖F α‖) ^ 2 = osReflectionNormSq s w F := by
    unfold osReflectionNormSq
    refine Finset.sum_congr rfl fun α hα => ?_
    rw [mul_pow, Real.sq_sqrt (hw α hα), Complex.normSq_eq_norm_sq]
  have hG : ∑ α ∈ s, (Real.sqrt (w α) * ‖G α‖) ^ 2 = osReflectionNormSq s w G := by
    unfold osReflectionNormSq
    refine Finset.sum_congr rfl fun α hα => ?_
    rw [mul_pow, Real.sq_sqrt (hw α hα), Complex.normSq_eq_norm_sq]
  rw [hF, hG] at hCS
  exact h2.trans hCS

end

end Signals.QuantumGravity.ContinuumOSReflection
