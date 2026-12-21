module

public import Architect
public import Mathlib.Analysis.Complex.Basic
public import Mathlib.Tactic

@[expose] public section

/-!
# RH-OPEN-2: Automorphic `GL_N` Lagarias Generalized Li Positivity Bridge

Formalizes the degree-`N` automorphic `L`-function generalized Li summand
`1 - (1 - 1/ρ)ⁿ` (Lagarias 2007), proving:
1. Exact unit-circle equivalence `‖1 - 1/ρ‖ = 1 ↔ Re(ρ) = 1/2` for `ρ ≠ 0`.
2. Nonnegativity of every generalized Li summand `Re(1 - (1 - 1/ρ)ⁿ) ≥ 0`
   under GRH (`Re(ρ) = 1/2`), independent of the automorphic degree `N ≥ 1`.
3. Strict growth `1 < ‖1 - 1/ρ‖` for any off-line zero with `0 < Re(ρ) < 1/2`.

Unconditional GRH for cuspidal unitary representations `π` of `GL_N(𝔸_ℚ)` remains
isolated in `Signals.Pending.RHConstructiveSpectralBoundaries.automorphicGLNWeilPositivity`.
-/

namespace Signals.SatoGrassmannian.AutomorphicGLNWeil

open Complex

/-- Degree-`N` automorphic `L`-function metadata with conditional GRH witness. -/
@[blueprint "def:satograssmannian-automorphicglnweil-automorphicglnwitness" (title := "satograssmannian-automorphicglnweil: AutomorphicGLNWitness")]
structure AutomorphicGLNWitness (N : ℕ) (NonTrivialLZero : ℂ → Prop) where
  degree_pos : 0 < N
  critical_line : ∀ ρ : ℂ, NonTrivialLZero ρ → ρ.re = 1 / 2
  nonzero : ∀ ρ : ℂ, NonTrivialLZero ρ → ρ ≠ 0

/-- Cayley–Li map `w(ρ) = 1 - 1/ρ` for a nontrivial zero `ρ ≠ 0` of `L(s, π)`. -/
@[blueprint "def:satograssmannian-automorphicglnweil-glncayleytransform" (title := "satograssmannian-automorphicglnweil: glnCayleyTransform")]
noncomputable def glnCayleyTransform (ρ : ℂ) : ℂ :=
  (1 : ℂ) - ρ⁻¹

/-- Exact squared-modulus identity `‖ρ - 1‖² - ‖ρ‖² = 1 - 2 Re(ρ)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-normsq-sub-one-sub-normsq" (title := "satograssmannian-automorphicglnweil: normSq_sub_one_sub_normSq")]
theorem normSq_sub_one_sub_normSq (ρ : ℂ) :
    Complex.normSq (ρ - 1) - Complex.normSq ρ = 1 - 2 * ρ.re := by
  simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.one_re, Complex.one_im]
  ring

/-- **Unit-Circle Equivalence (`RH-OPEN-2`):** For any `ρ ≠ 0`, the Cayley–Li image
`1 - 1/ρ` lies on the unit circle if and only if `Re(ρ) = 1/2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-cayley-norm-eq-one-iff-re-eq-half" (title := "satograssmannian-automorphicglnweil: gln_cayley_norm_eq_one_iff_re_eq_half")]
theorem gln_cayley_norm_eq_one_iff_re_eq_half {ρ : ℂ} (hne : ρ ≠ 0) :
    ‖glnCayleyTransform ρ‖ = 1 ↔ ρ.re = 1 / 2 := by
  have hsub : glnCayleyTransform ρ = (ρ - 1) / ρ := by
    unfold glnCayleyTransform
    field_simp [hne]
  rw [hsub, norm_div]
  have hρpos : 0 < ‖ρ‖ := norm_pos_iff.mpr hne
  rw [div_eq_one_iff_eq (ne_of_gt hρpos)]
  constructor
  · intro h
    have hsq : Complex.normSq (ρ - 1) = Complex.normSq ρ := by
      have := congrArg (fun x : ℝ => x ^ 2) h
      simpa [Complex.sq_norm] using this
    have hdiff := normSq_sub_one_sub_normSq ρ
    linarith
  · intro hre
    have hdiff := normSq_sub_one_sub_normSq ρ
    have hsq : Complex.normSq (ρ - 1) = Complex.normSq ρ := by linarith
    have hsq2 : ‖ρ - 1‖ ^ 2 = ‖ρ‖ ^ 2 := by simpa [Complex.sq_norm] using hsq
    nlinarith [norm_nonneg (ρ - 1), norm_nonneg ρ]

/-- **Conditional `GL_N` Lagarias Li Summand Positivity (`RH-OPEN-2`):**
Under `AutomorphicGLNWitness N`, every nontrivial zero `ρ` of `L(s, π)` contributes
a nonnegative real part `Re(1 - (1 - 1/ρ)ⁿ) ≥ 0` for all `n ≥ 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-re-nonneg-of-witness" (title := "satograssmannian-automorphicglnweil: gln_li_summand_re_nonneg_of_witness")]
theorem gln_li_summand_re_nonneg_of_witness
    {N : ℕ} {NonTrivialLZero : ℂ → Prop}
    (W : AutomorphicGLNWitness N NonTrivialLZero)
    {ρ : ℂ} (hρ : NonTrivialLZero ρ) (n : ℕ) :
    0 ≤ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
  have hunit : ‖(glnCayleyTransform ρ) ^ n‖ = 1 := by
    rw [norm_pow, (gln_cayley_norm_eq_one_iff_re_eq_half (W.nonzero ρ hρ)).2 (W.critical_line ρ hρ),
      one_pow]
  have hle : ((glnCayleyTransform ρ) ^ n).re ≤ 1 :=
    (Complex.re_le_norm _).trans (le_of_eq hunit)
  simp only [Complex.sub_re, Complex.one_re]
  linarith

/-- **Off-Line Cayley Growth Witness:** Any off-line zero `ρ ≠ 0` with `Re(ρ) < 1/2`
maps strictly outside the unit circle (`1 < ‖1 - 1/ρ‖`). -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-offline-cayley-norm-gt-one" (title := "satograssmannian-automorphicglnweil: gln_offline_cayley_norm_gt_one")]
theorem gln_offline_cayley_norm_gt_one {ρ : ℂ} (hne : ρ ≠ 0) (hlt : ρ.re < 1 / 2) :
    1 < ‖glnCayleyTransform ρ‖ := by
  have hsub : glnCayleyTransform ρ = (ρ - 1) / ρ := by
    unfold glnCayleyTransform
    field_simp [hne]
  rw [hsub, norm_div]
  have hρpos : 0 < ‖ρ‖ := norm_pos_iff.mpr hne
  rw [one_lt_div hρpos]
  have hdiff := normSq_sub_one_sub_normSq ρ
  have hsq : Complex.normSq ρ < Complex.normSq (ρ - 1) := by linarith
  have hsq2 : ‖ρ‖ ^ 2 < ‖ρ - 1‖ ^ 2 := by simpa [Complex.sq_norm] using hsq
  nlinarith [norm_nonneg (ρ - 1), norm_nonneg ρ]

/-- **Full Off-Line Functional-Equation Dichotomy:** If `Re(ρ) > 1/2`, its functional-equation
partner `ρ' = 1 - conj ρ` satisfies `Re(ρ') < 1/2` and maps strictly outside the unit circle
(`1 < ‖1 - 1/ρ'‖`), completing both sides of `Re(ρ) ≠ 1/2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-functional-eq-partner-offline-cayley-gt-one" (title := "satograssmannian-automorphicglnweil: gln_functional_eq_partner_offline_cayley_gt_one")]
theorem gln_functional_eq_partner_offline_cayley_gt_one {ρ : ℂ}
    (hgt : 1 / 2 < ρ.re) (hne' : (1 : ℂ) - starRingEnd ℂ ρ ≠ 0) :
    1 < ‖glnCayleyTransform ((1 : ℂ) - starRingEnd ℂ ρ)‖ := by
  have hre' : ((1 : ℂ) - starRingEnd ℂ ρ).re < 1 / 2 := by
    simp only [Complex.sub_re, Complex.one_re, Complex.conj_re]
    linarith
  exact gln_offline_cayley_norm_gt_one hne' hre'

end Signals.SatoGrassmannian.AutomorphicGLNWeil
