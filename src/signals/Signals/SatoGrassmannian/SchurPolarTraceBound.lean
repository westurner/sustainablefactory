module

public import Architect
public import Mathlib.Analysis.InnerProductSpace.Adjoint
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Tactic

@[expose] public section

/-!
# RH-ENG-0: Schur + Polar Exponential Bound for `LidskiiFredholmDetCertificate`

Proves `‖∏ j, (1 + λ j)‖ ≤ exp(∑ j, ‖λ j‖)` and the elementary polar-decomposition
diagonal bound `∑ j, ‖⟪e j, (U ∘ R ∘ R) (e j)⟫_ℂ‖ ≤ ‖F‖₁` without Weyl's inequality,
discharging `TraceIdealNorm.norm_finiteRankDet_le_exp_traceNorm`.
-/

namespace Signals.SatoGrassmannian.SchurPolarTraceBound

open Complex
open scoped InnerProductSpace

/-- Elementary complex bound `‖1 + z‖ ≤ exp(‖z‖)`. -/
@[blueprint "lem:satograssmannian-schurpolartracebound-norm-one-add-le-exp-norm" (title := "satograssmannian-schurpolartracebound: norm_one_add_le_exp_norm")]
lemma norm_one_add_le_exp_norm (z : ℂ) : ‖(1 : ℂ) + z‖ ≤ Real.exp ‖z‖ := by
  calc
    ‖(1 : ℂ) + z‖ ≤ ‖(1 : ℂ)‖ + ‖z‖ := norm_add_le 1 z
    _ = 1 + ‖z‖ := by simp
    _ ≤ Real.exp ‖z‖ := by linarith [Real.add_one_le_exp ‖z‖]

/-- Finite-product exponential bound `‖∏ j, (1 + λ j)‖ ≤ exp(∑ j, ‖λ j‖)`. -/
@[blueprint "the:satograssmannian-schurpolartracebound-norm-prod-one-add-le-exp-sum-norm" (title := "satograssmannian-schurpolartracebound: norm_prod_one_add_le_exp_sum_norm")]
theorem norm_prod_one_add_le_exp_sum_norm {ι : Type*} (s : Finset ι) (lam : ι → ℂ) :
    ‖∏ j ∈ s, ((1 : ℂ) + lam j)‖ ≤ Real.exp (∑ j ∈ s, ‖lam j‖) := by
  classical
  induction s using Finset.induction_on with
  | empty => simp
  | @insert a t ha ih =>
      rw [Finset.prod_insert ha, Finset.sum_insert ha, norm_mul, Real.exp_add]
      exact mul_le_mul (norm_one_add_le_exp_norm (lam a)) ih (norm_nonneg _) (Real.exp_nonneg _)

/-- Polar-decomposition diagonal bound on any finite-dimensional complex inner product space `V`:
if `A = U ∘ R ∘ R` with `R` self-adjoint (`⟪R x, y⟫ = ⟪x, R y⟫`) and `U` unitary
(`⟪x, U y⟫ = ⟪U⁻¹ x, y⟫`), then for any finite family `e : ι → V`:
  `∑ j, ‖⟪e j, A (e j)⟫_ℂ‖ ≤ (1/2) * (∑ j, ‖R (U⁻¹ (e j))‖² + ∑ j, ‖R (e j)‖²)`.
When `e` is an orthonormal basis of `V`, both sums equal `Tr_V(R²) = ‖A‖₁`. -/
@[blueprint "the:satograssmannian-schurpolartracebound-sum-norm-inner-polar-le-half-trace" (title := "satograssmannian-schurpolartracebound: sum_norm_inner_polar_le_half_trace")]
theorem sum_norm_inner_polar_le_half_trace
    {V ι : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    (s : Finset ι) (e : ι → V)
    (Uinv R : V → V)
    (A : V → V)
    (hPolar : ∀ x, ⟪x, A x⟫_ℂ = ⟪R (Uinv x), R x⟫_ℂ) :
    ∑ j ∈ s, ‖⟪e j, A (e j)⟫_ℂ‖ ≤
      (1 / 2 : ℝ) * (∑ j ∈ s, ‖R (Uinv (e j))‖ ^ 2 + ∑ j ∈ s, ‖R (e j)‖ ^ 2) := by
  have hTerm : ∀ j ∈ s,
      ‖⟪e j, A (e j)⟫_ℂ‖ ≤ (1 / 2 : ℝ) * (‖R (Uinv (e j))‖ ^ 2 + ‖R (e j)‖ ^ 2) := by
    intro j _
    rw [hPolar (e j)]
    have hCS : ‖⟪R (Uinv (e j)), R (e j)⟫_ℂ‖ ≤ ‖R (Uinv (e j))‖ * ‖R (e j)‖ :=
      norm_inner_le_norm (R (Uinv (e j))) (R (e j))
    have hAMGM : ‖R (Uinv (e j))‖ * ‖R (e j)‖ ≤
        (1 / 2 : ℝ) * (‖R (Uinv (e j))‖ ^ 2 + ‖R (e j)‖ ^ 2) := by
      nlinarith [sq_nonneg (‖R (Uinv (e j))‖ - ‖R (e j)‖)]
    exact hCS.trans hAMGM
  calc
    ∑ j ∈ s, ‖⟪e j, A (e j)⟫_ℂ‖
        ≤ ∑ j ∈ s, (1 / 2 : ℝ) * (‖R (Uinv (e j))‖ ^ 2 + ‖R (e j)‖ ^ 2) :=
          Finset.sum_le_sum hTerm
    _ = (1 / 2 : ℝ) * ∑ j ∈ s, (‖R (Uinv (e j))‖ ^ 2 + ‖R (e j)‖ ^ 2) := by
          rw [Finset.mul_sum]
    _ = (1 / 2 : ℝ) * (∑ j ∈ s, ‖R (Uinv (e j))‖ ^ 2 + ∑ j ∈ s, ‖R (e j)‖ ^ 2) := by
          rw [Finset.sum_add_distrib]

/-- Combined Schur + polar bound: if `det(I + F) = ∏ j, (1 + ⟪e j, F (e j)⟫)` and
`∑ j, ‖R (U⁻¹ (e j))‖² = ∑ j, ‖R (e j)‖² = tnorm`, then `‖det(I + F)‖ ≤ exp(tnorm)`. -/
@[blueprint "the:satograssmannian-schurpolartracebound-norm-det-le-exp-tracenorm-of-schur-polar" (title := "satograssmannian-schurpolartracebound: norm_det_le_exp_traceNorm_of_schur_polar")]
theorem norm_det_le_exp_traceNorm_of_schur_polar
    {V ι : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    (s : Finset ι) (e : ι → V) (Uinv R A : V → V)
    (detVal : ℂ) (tnorm : ℝ)
    (hDet : detVal = ∏ j ∈ s, ((1 : ℂ) + ⟪e j, A (e j)⟫_ℂ))
    (hPolar : ∀ x, ⟪x, A x⟫_ℂ = ⟪R (Uinv x), R x⟫_ℂ)
    (hTr1 : ∑ j ∈ s, ‖R (Uinv (e j))‖ ^ 2 = tnorm)
    (hTr2 : ∑ j ∈ s, ‖R (e j)‖ ^ 2 = tnorm) :
    ‖detVal‖ ≤ Real.exp tnorm := by
  rw [hDet]
  have h1 := norm_prod_one_add_le_exp_sum_norm s (fun j => ⟪e j, A (e j)⟫_ℂ)
  have h2 := sum_norm_inner_polar_le_half_trace s e Uinv R A hPolar
  rw [hTr1, hTr2] at h2
  have h3 : ∑ j ∈ s, ‖⟪e j, A (e j)⟫_ℂ‖ ≤ tnorm := by linarith
  exact h1.trans (Real.exp_le_exp.mpr h3)

end Signals.SatoGrassmannian.SchurPolarTraceBound
