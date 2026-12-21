module

public import Architect
public import Mathlib.Analysis.Complex.Basic
public import Mathlib.Analysis.Normed.Group.InfiniteSum
public import Mathlib.Topology.Algebra.InfiniteSum.Order
public import Mathlib.Topology.MetricSpace.ProperSpace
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

/-- **Conjugate-Pair Reality of Generalized Li Summands (`RH-OPEN-2`):**
For any `ρ : ℂ` and `n : ℕ`, the sum of the Li summands at `ρ` and `conj ρ` is purely real
and equals `2 * Re(1 - (1 - 1/ρ)ⁿ)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-conjugate-pair-li-summand-eq" (title := "satograssmannian-automorphicglnweil: gln_conjugate_pair_li_summand_eq")]
theorem gln_conjugate_pair_li_summand_eq (ρ : ℂ) (n : ℕ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ n) +
      ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n) =
      ((2 * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re : ℝ) : ℂ) := by
  have hconj : glnCayleyTransform (starRingEnd ℂ ρ) = starRingEnd ℂ (glnCayleyTransform ρ) := by
    unfold glnCayleyTransform
    simp
  rw [hconj, ← map_pow]
  have hpair :
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ n) +
        ((1 : ℂ) - starRingEnd ℂ ((glnCayleyTransform ρ) ^ n)) =
        ((1 : ℂ) - (glnCayleyTransform ρ) ^ n) +
          starRingEnd ℂ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n) := by
    simp
  rw [hpair, Complex.add_conj]

/-- **Weighted Finite `GL_N` Generalized Li Sum Positivity (`RH-OPEN-2`):**
Under `AutomorphicGLNWitness N`, any finitely supported nonnegatively weighted sum
of Lagarias Li summands over nontrivial zeros of `L(s, π)` is nonnegative for all `n`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-nonneg-of-witness" (title := "satograssmannian-automorphicglnweil: gln_li_sum_nonneg_of_witness")]
theorem gln_li_sum_nonneg_of_witness
    {N : ℕ} {NonTrivialLZero : ℂ → Prop}
    (W : AutomorphicGLNWitness N NonTrivialLZero)
    (S : Finset ℂ) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S, 0 ≤ m ρ)
    (hZ : ∀ ρ ∈ S, NonTrivialLZero ρ) (n : ℕ) :
    0 ≤ ∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re :=
  Finset.sum_nonneg fun ρ hρ =>
    mul_nonneg (hm ρ hρ) (gln_li_summand_re_nonneg_of_witness W (hZ ρ hρ) n)

/-- **Two-Sided Functional-Equation Off-Line Dichotomy (`RH-OPEN-2`):**
For any `ρ ≠ 0` whose functional-equation partner `1 - conj ρ` is also nonzero,
if `Re(ρ) ≠ 1/2`, then at least one member of `{ρ, 1 - conj ρ}` maps strictly outside
the closed unit disk under `w(ρ) = 1 - 1/ρ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-pair-offline-cayley-gt-one-of-re-ne-half" (title := "satograssmannian-automorphicglnweil: gln_pair_offline_cayley_gt_one_of_re_ne_half")]
theorem gln_pair_offline_cayley_gt_one_of_re_ne_half {ρ : ℂ}
    (hne : ρ ≠ 0) (hne' : (1 : ℂ) - starRingEnd ℂ ρ ≠ 0) (hre : ρ.re ≠ 1 / 2) :
    1 < ‖glnCayleyTransform ρ‖ ∨ 1 < ‖glnCayleyTransform ((1 : ℂ) - starRingEnd ℂ ρ)‖ := by
  rcases lt_or_gt_of_ne hre with hlt | hgt
  · exact Or.inl (gln_offline_cayley_norm_gt_one hne hlt)
  · exact Or.inr (gln_functional_eq_partner_offline_cayley_gt_one hgt hne')

/-! ### Cycle 11: Exact Cayley Half-Plane Dichotomy & Strict `Re(ρ) > 1/2` Positivity -/

/-- **Open-Disk Equivalence (`RH-OPEN-2`):** For `ρ ≠ 0`, `‖1 - 1/ρ‖ < 1 ↔ Re(ρ) > 1/2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-cayley-norm-lt-one-iff-re-gt-half" (title := "satograssmannian-automorphicglnweil: gln_cayley_norm_lt_one_iff_re_gt_half")]
theorem gln_cayley_norm_lt_one_iff_re_gt_half {ρ : ℂ} (hne : ρ ≠ 0) :
    ‖glnCayleyTransform ρ‖ < 1 ↔ 1 / 2 < ρ.re := by
  have hsub : glnCayleyTransform ρ = (ρ - 1) / ρ := by
    unfold glnCayleyTransform
    field_simp [hne]
  rw [hsub, norm_div]
  have hρpos : 0 < ‖ρ‖ := norm_pos_iff.mpr hne
  rw [div_lt_one hρpos]
  have hdiff := normSq_sub_one_sub_normSq ρ
  constructor
  · intro h
    have hsq : ‖ρ - 1‖ ^ 2 < ‖ρ‖ ^ 2 := by nlinarith [norm_nonneg (ρ - 1), norm_nonneg ρ]
    have hsq2 : Complex.normSq (ρ - 1) < Complex.normSq ρ := by
      simpa [Complex.sq_norm] using hsq
    linarith
  · intro hgt
    have hsq : Complex.normSq (ρ - 1) < Complex.normSq ρ := by linarith
    have hsq2 : ‖ρ - 1‖ ^ 2 < ‖ρ‖ ^ 2 := by simpa [Complex.sq_norm] using hsq
    nlinarith [norm_nonneg (ρ - 1), norm_nonneg ρ]

/-- **Closed-Disk Power Bound (`RH-OPEN-2`):** For `ρ ≠ 0` with `Re(ρ) ≥ 1/2`,
`‖(1 - 1/ρ)ⁿ‖ ≤ 1` for every `n : ℕ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-cayley-pow-norm-le-one-of-re-ge-half" (title := "satograssmannian-automorphicglnweil: gln_cayley_pow_norm_le_one_of_re_ge_half")]
theorem gln_cayley_pow_norm_le_one_of_re_ge_half {ρ : ℂ} (hne : ρ ≠ 0)
    (hge : 1 / 2 ≤ ρ.re) (n : ℕ) :
    ‖(glnCayleyTransform ρ) ^ n‖ ≤ 1 := by
  rw [norm_pow]
  have hle : ‖glnCayleyTransform ρ‖ ≤ 1 := by
    rcases eq_or_lt_of_le hge with heq | hlt
    · exact le_of_eq ((gln_cayley_norm_eq_one_iff_re_eq_half hne).2 heq.symm)
    · exact le_of_lt ((gln_cayley_norm_lt_one_iff_re_gt_half hne).2 hlt)
  exact pow_le_one₀ (norm_nonneg _) hle

/-- **Strict Right-Half-Plane Li Summand Positivity (`RH-OPEN-2`):**
For `ρ ≠ 0` with `Re(ρ) > 1/2`, `Re(1 - (1 - 1/ρ)ⁿ) > 0` for every `n ≥ 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-re-pos-of-re-gt-half" (title := "satograssmannian-automorphicglnweil: gln_li_summand_re_pos_of_re_gt_half")]
theorem gln_li_summand_re_pos_of_re_gt_half {ρ : ℂ} (hne : ρ ≠ 0)
    (hgt : 1 / 2 < ρ.re) {n : ℕ} (hn : 1 ≤ n) :
    0 < ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
  have hlt1 : ‖glnCayleyTransform ρ‖ < 1 :=
    (gln_cayley_norm_lt_one_iff_re_gt_half hne).2 hgt
  have hpow : ‖(glnCayleyTransform ρ) ^ n‖ < 1 := by
    rw [norm_pow]
    exact pow_lt_one₀ (norm_nonneg _) hlt1 (by omega)
  have hre : ((glnCayleyTransform ρ) ^ n).re < 1 :=
    (Complex.re_le_norm _).trans_lt hpow
  simp only [Complex.sub_re, Complex.one_re]
  linarith

/-! ### Cycle 12: Functional-Equation Quartet Reality & Symmetry -/

/-- Exact functional-equation reflection of the Cayley–Li transform:
`w(1 - ρ) = w(ρ)⁻¹` for `ρ ≠ 0` and `ρ ≠ 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-cayley-one-sub-eq-inv" (title := "satograssmannian-automorphicglnweil: gln_cayley_one_sub_eq_inv")]
theorem gln_cayley_one_sub_eq_inv {ρ : ℂ} (hne0 : ρ ≠ 0) (hne1 : ρ ≠ 1) :
    glnCayleyTransform ((1 : ℂ) - ρ) = (glnCayleyTransform ρ)⁻¹ := by
  unfold glnCayleyTransform
  have h1 : (1 : ℂ) - ρ ≠ 0 := sub_ne_zero.mpr (Ne.symm hne1)
  have h2 : ρ - 1 ≠ 0 := sub_ne_zero.mpr hne1
  field_simp [hne0, h1, h2]
  ring

/-- **Functional-Equation Quartet Reality (`RH-OPEN-2`):**
For any zero quartet `{ρ, conj ρ, 1 - ρ, 1 - conj ρ}` and any `n : ℕ`, the summed
Lagarias Li contribution is purely real and equals
`2 Re(1 - w(ρ)ⁿ) + 2 Re(1 - w(1 - ρ)ⁿ)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quadruple-li-summand-eq" (title := "satograssmannian-automorphicglnweil: gln_quadruple_li_summand_eq")]
theorem gln_quadruple_li_summand_eq (ρ : ℂ) (n : ℕ) :
    (((1 : ℂ) - (glnCayleyTransform ρ) ^ n) +
      ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n)) +
    (((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - ρ)) ^ n) +
      ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - starRingEnd ℂ ρ)) ^ n)) =
    ((2 * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re +
      2 * ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - ρ)) ^ n).re : ℝ) : ℂ) := by
  have h1 := gln_conjugate_pair_li_summand_eq ρ n
  have hconj : (1 : ℂ) - starRingEnd ℂ ρ = starRingEnd ℂ ((1 : ℂ) - ρ) := by
    simp
  have h2 : ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - ρ)) ^ n) +
      ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - starRingEnd ℂ ρ)) ^ n) =
      ((2 * ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - ρ)) ^ n).re : ℝ) : ℂ) := by
    rw [hconj]
    exact gln_conjugate_pair_li_summand_eq ((1 : ℂ) - ρ) n
  rw [h1, h2]
  push_cast
  ring

/-! ### Cycle 28: Critical-Line Quartet Collapse & Off-Line Quartet Dichotomy -/

/-- On the critical line `Re(ρ) = 1/2` (`ρ ≠ 0`), functional-equation reflection equals
complex conjugation: `1 - ρ = conj ρ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-one-sub-eq-conj-of-re-eq-half" (title := "satograssmannian-automorphicglnweil: gln_one_sub_eq_conj_of_re_eq_half")]
theorem gln_one_sub_eq_conj_of_re_eq_half {ρ : ℂ} (hre : ρ.re = 1 / 2) :
    (1 : ℂ) - ρ = starRingEnd ℂ ρ := by
  apply Complex.ext
  · simp [hre]; norm_num
  · simp

/-- **Critical-Line Quartet Collapse (`RH-OPEN-2`):**
When `Re(ρ) = 1/2`, the functional-equation quartet `{ρ, conj ρ, 1 - ρ, 1 - conj ρ}`
collapses to `4 Re(1 - w(ρ)ⁿ)` identically. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quadruple-li-summand-eq-four-re" (title := "satograssmannian-automorphicglnweil: gln_quadruple_li_summand_eq_four_re_of_re_eq_half")]
theorem gln_quadruple_li_summand_eq_four_re_of_re_eq_half {ρ : ℂ}
    (hre : ρ.re = 1 / 2) (n : ℕ) :
    (((1 : ℂ) - (glnCayleyTransform ρ) ^ n) +
      ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n)) +
    (((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - ρ)) ^ n) +
      ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - starRingEnd ℂ ρ)) ^ n)) =
    ((4 * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re : ℝ) : ℂ) := by
  rw [gln_quadruple_li_summand_eq, gln_one_sub_eq_conj_of_re_eq_half hre]
  have hconj : glnCayleyTransform (starRingEnd ℂ ρ) = starRingEnd ℂ (glnCayleyTransform ρ) := by
    unfold glnCayleyTransform
    simp
  rw [hconj, ← map_pow]
  have h1 : (1 : ℂ) - (starRingEnd ℂ) (glnCayleyTransform ρ ^ n) =
      starRingEnd ℂ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n) := by simp
  rw [h1]
  have hre_eq : (starRingEnd ℂ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n)).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := rfl
  rw [hre_eq]
  push_cast
  ring

/-- **Off-Line Quartet Cayley Growth Dichotomy (`RH-OPEN-2`):**
For any `ρ` with `ρ ≠ 0`, `ρ ≠ 1`, and `Re(ρ) ≠ 1/2`, at least one of `ρ` or `1 - ρ`
satisfies `‖w(·)‖ > 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quartet-has-member-gt-one" (title := "satograssmannian-automorphicglnweil: gln_quartet_has_member_gt_one_of_re_ne_half")]
theorem gln_quartet_has_member_gt_one_of_re_ne_half {ρ : ℂ}
    (hne0 : ρ ≠ 0) (hne1 : ρ ≠ 1) (hre : ρ.re ≠ 1 / 2) :
    1 < ‖glnCayleyTransform ρ‖ ∨ 1 < ‖glnCayleyTransform ((1 : ℂ) - ρ)‖ := by
  rcases lt_or_gt_of_ne hre with hlt | hgt
  · left
    exact gln_offline_cayley_norm_gt_one hne0 hlt
  · right
    have h1_ne0 : (1 : ℂ) - ρ ≠ 0 := sub_ne_zero.mpr (Ne.symm hne1)
    have h1_lt : ((1 : ℂ) - ρ).re < 1 / 2 := by simp; linarith
    exact gln_offline_cayley_norm_gt_one h1_ne0 h1_lt

/-! ### Cycle 29: Zero-Order Vanishing & Sharp `[0, 2]` Li Summand Bounds -/

/-- The zeroth Lagarias Li summand vanishes identically for every `ρ : ℂ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-zero-order" (title := "satograssmannian-automorphicglnweil: gln_li_summand_zero_order")]
theorem gln_li_summand_zero_order (ρ : ℂ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ 0) = 0 := by
  simp

/-- **Sharp Upper Bound on Li Summand (`Re(ρ) ≥ 1/2`):**
For every `ρ ≠ 0` with `Re(ρ) ≥ 1/2` and every `n : ℕ`,
`Re(1 - (1 - 1/ρ)ⁿ) ≤ 2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-re-le-two-of-re-ge-half" (title := "satograssmannian-automorphicglnweil: gln_li_summand_re_le_two_of_re_ge_half")]
theorem gln_li_summand_re_le_two_of_re_ge_half {ρ : ℂ} (hne : ρ ≠ 0)
    (hge : 1 / 2 ≤ ρ.re) (n : ℕ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re ≤ 2 := by
  have hnorm : ‖(glnCayleyTransform ρ) ^ n‖ ≤ 1 :=
    gln_cayley_pow_norm_le_one_of_re_ge_half hne hge n
  have hre_ge : -1 ≤ ((glnCayleyTransform ρ) ^ n).re := by
    have habs : |((glnCayleyTransform ρ) ^ n).re| ≤ ‖(glnCayleyTransform ρ) ^ n‖ :=
      Complex.abs_re_le_norm _
    linarith [abs_le.mp (habs.trans hnorm)]
  simp only [Complex.sub_re, Complex.one_re]
  linarith

/-- **Sharp Two-Sided Bound for Every Conjugate Pair (`Re(ρ) ≥ 1/2`):**
`0 ≤ Re((1 - w(ρ)ⁿ) + (1 - w(conj ρ)ⁿ)) ≤ 4`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-pair-re-bounds-of-re-ge-half" (title := "satograssmannian-automorphicglnweil: gln_li_pair_re_bounds_of_re_ge_half")]
theorem gln_li_pair_re_bounds_of_re_ge_half {ρ : ℂ} (hne : ρ ≠ 0)
    (hge : 1 / 2 ≤ ρ.re) (n : ℕ) :
    0 ≤ (((1 : ℂ) - (glnCayleyTransform ρ) ^ n) +
          ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n)).re ∧
    (((1 : ℂ) - (glnCayleyTransform ρ) ^ n) +
          ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n)).re ≤ 4 := by
  rw [gln_conjugate_pair_li_summand_eq]
  simp only [Complex.ofReal_re]
  have hnorm : ‖(glnCayleyTransform ρ) ^ n‖ ≤ 1 :=
    gln_cayley_pow_norm_le_one_of_re_ge_half hne hge n
  have hhi : ((glnCayleyTransform ρ) ^ n).re ≤ 1 := (Complex.re_le_norm _).trans hnorm
  have hlo : -1 ≤ ((glnCayleyTransform ρ) ^ n).re := by
    have habs : |((glnCayleyTransform ρ) ^ n).re| ≤ ‖(glnCayleyTransform ρ) ^ n‖ :=
      Complex.abs_re_le_norm _
    linarith [abs_le.mp (habs.trans hnorm)]
  simp only [Complex.sub_re, Complex.one_re]
  constructor <;> linarith

/-! ### Cycle 30: Weighted Finite Li Sum Upper Bound & Two-Sided Sandwich -/

/-- **Weighted Finite Li Sum Upper Bound (`RH-OPEN-2`):**
Under an `AutomorphicGLNWitness`, any nonnegative-weighted finite sum of
Lagarias Li summands satisfies `∑_{ρ ∈ S} m(ρ) Re(1 - w(ρ)ⁿ) ≤ 2 ∑_{ρ ∈ S} m(ρ)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-le-two-mul-weight-sum" (title := "satograssmannian-automorphicglnweil: gln_li_sum_le_two_mul_weight_sum_of_witness")]
theorem gln_li_sum_le_two_mul_weight_sum_of_witness
    {N : ℕ} {NonTrivialLZero : ℂ → Prop}
    (W : AutomorphicGLNWitness N NonTrivialLZero)
    (S : Finset ℂ) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S, 0 ≤ m ρ)
    (hZ : ∀ ρ ∈ S, NonTrivialLZero ρ) (n : ℕ) :
    ∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re ≤
      2 * ∑ ρ ∈ S, m ρ := by
  rw [Finset.mul_sum]
  refine Finset.sum_le_sum fun ρ hρ => ?_
  have hz := hZ ρ hρ
  have hne : ρ ≠ 0 := W.nonzero ρ hz
  have hge : 1 / 2 ≤ ρ.re := (W.critical_line ρ hz).ge
  have hle := gln_li_summand_re_le_two_of_re_ge_half hne hge n
  have hmw : 0 ≤ m ρ := hm ρ hρ
  nlinarith

/-- **Two-Sided Weighted Finite Li Sum Sandwich (`RH-OPEN-2`):**
Under an `AutomorphicGLNWitness`,
`0 ≤ ∑_{ρ ∈ S} m(ρ) Re(1 - w(ρ)ⁿ) ≤ 2 ∑_{ρ ∈ S} m(ρ)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-sandwich" (title := "satograssmannian-automorphicglnweil: gln_li_sum_sandwich_of_witness")]
theorem gln_li_sum_sandwich_of_witness
    {N : ℕ} {NonTrivialLZero : ℂ → Prop}
    (W : AutomorphicGLNWitness N NonTrivialLZero)
    (S : Finset ℂ) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S, 0 ≤ m ρ)
    (hZ : ∀ ρ ∈ S, NonTrivialLZero ρ) (n : ℕ) :
    0 ≤ ∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re ∧
    ∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re ≤
      2 * ∑ ρ ∈ S, m ρ :=
  ⟨gln_li_sum_nonneg_of_witness W S m hm hZ n,
   gln_li_sum_le_two_mul_weight_sum_of_witness W S m hm hZ n⟩

/-! ### Cycle 49: Left-Half-Plane Cayley Equivalence & Power Growth -/

/-- **Left-Half-Plane Cayley Equivalence (`RH-OPEN-2`):**
For any `ρ ≠ 0`, `‖1 - 1/ρ‖ > 1 ↔ Re(ρ) < 1/2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-cayley-norm-gt-one-iff-re-lt-half" (title := "satograssmannian-automorphicglnweil: gln_cayley_norm_gt_one_iff_re_lt_half")]
theorem gln_cayley_norm_gt_one_iff_re_lt_half {ρ : ℂ} (hne : ρ ≠ 0) :
    1 < ‖glnCayleyTransform ρ‖ ↔ ρ.re < 1 / 2 := by
  constructor
  · intro hgt
    by_contra hge
    have hle := gln_cayley_pow_norm_le_one_of_re_ge_half hne (le_of_not_gt hge) 1
    rw [pow_one] at hle
    linarith
  · exact gln_offline_cayley_norm_gt_one hne

/-- **Strict Power Growth in the Left Half-Plane (`RH-OPEN-2`):**
For `ρ ≠ 0` with `Re(ρ) < 1/2` and any `n ≥ 1`, `‖(1 - 1/ρ)ⁿ‖ > 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-cayley-pow-norm-gt-one-of-re-lt-half" (title := "satograssmannian-automorphicglnweil: gln_cayley_pow_norm_gt_one_of_re_lt_half")]
theorem gln_cayley_pow_norm_gt_one_of_re_lt_half {ρ : ℂ} (hne : ρ ≠ 0)
    (hlt : ρ.re < 1 / 2) {n : ℕ} (hn : 1 ≤ n) :
    1 < ‖(glnCayleyTransform ρ) ^ n‖ := by
  rw [norm_pow]
  have h1 : 1 < ‖glnCayleyTransform ρ‖ := gln_offline_cayley_norm_gt_one hne hlt
  exact one_lt_pow₀ h1 (by omega)

/-! ### Cycle 50: Conjugation Equivariance & Real-Zero Symmetry -/

/-- Exact complex-conjugation equivariance of the Cayley–Li transform:
`w(conj ρ) = conj(w(ρ))`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-cayley-conj" (title := "satograssmannian-automorphicglnweil: gln_cayley_conj")]
theorem gln_cayley_conj (ρ : ℂ) :
    glnCayleyTransform (starRingEnd ℂ ρ) = starRingEnd ℂ (glnCayleyTransform ρ) := by
  unfold glnCayleyTransform
  simp

/-- Exact complex-conjugation equivariance of every Lagarias Li summand. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-conj" (title := "satograssmannian-automorphicglnweil: gln_li_summand_conj")]
theorem gln_li_summand_conj (ρ : ℂ) (n : ℕ) :
    ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n) =
      starRingEnd ℂ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n) := by
  rw [gln_cayley_conj]
  simp

/-- Every real zero (`ρ.im = 0`) contributes a purely real Lagarias Li summand. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-im-eq-zero-of-real" (title := "satograssmannian-automorphicglnweil: gln_li_summand_im_eq_zero_of_real")]
theorem gln_li_summand_im_eq_zero_of_real {ρ : ℂ} (him : ρ.im = 0) (n : ℕ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).im = 0 := by
  have hρ : starRingEnd ℂ ρ = ρ := Complex.conj_eq_iff_im.mpr him
  have h := gln_li_summand_conj ρ n
  rw [hρ] at h
  exact Complex.conj_eq_iff_im.mp h.symm

/-! ### Cycle 51: Critical-Line Unitarity & Zero-Order Weighted Li Sum -/

/-- **Critical-Line Unitarity (`RH-OPEN-2`):**
For `ρ ≠ 0`, `ρ ≠ 1`, and `Re(ρ) = 1/2`, `w(ρ)⁻¹ = conj(w(ρ))`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-critical-line-cayley-inv-eq-conj" (title := "satograssmannian-automorphicglnweil: gln_critical_line_cayley_inv_eq_conj")]
theorem gln_critical_line_cayley_inv_eq_conj {ρ : ℂ} (hne0 : ρ ≠ 0) (hne1 : ρ ≠ 1)
    (hre : ρ.re = 1 / 2) :
    (glnCayleyTransform ρ)⁻¹ = starRingEnd ℂ (glnCayleyTransform ρ) := by
  rw [← gln_cayley_one_sub_eq_inv hne0 hne1, gln_one_sub_eq_conj_of_re_eq_half hre,
    gln_cayley_conj]

/-- **Zero-Order Vanishing of Every Weighted Finite Li Sum:** -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-zero-order" (title := "satograssmannian-automorphicglnweil: gln_li_sum_zero_order")]
theorem gln_li_sum_zero_order (S : Finset ℂ) (m : ℂ → ℝ) :
    (∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 0).re) = 0 := by
  simp

/-! ### Cycle 52: Weight Monotonicity & Strict Right-Half-Plane Sum Positivity -/

/-- **Weight Monotonicity of Finite Li Sums (`RH-OPEN-2`):**
Under an `AutomorphicGLNWitness`, increasing nonnegative weights increases
every finite Lagarias Li sum. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-mono-weights" (title := "satograssmannian-automorphicglnweil: gln_li_sum_mono_weights_of_witness")]
theorem gln_li_sum_mono_weights_of_witness
    {N : ℕ} {NonTrivialLZero : ℂ → Prop}
    (W : AutomorphicGLNWitness N NonTrivialLZero)
    (S : Finset ℂ) (m₁ m₂ : ℂ → ℝ)
    (hm : ∀ ρ ∈ S, m₁ ρ ≤ m₂ ρ)
    (hZ : ∀ ρ ∈ S, NonTrivialLZero ρ) (n : ℕ) :
    ∑ ρ ∈ S, m₁ ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re ≤
      ∑ ρ ∈ S, m₂ ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
  refine Finset.sum_le_sum fun ρ hρ => ?_
  have hz := hZ ρ hρ
  have hnn : 0 ≤ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re :=
    gln_li_summand_re_nonneg_of_witness W hz n
  exact mul_le_mul_of_nonneg_right (hm ρ hρ) hnn

/-- **Strict Right-Half-Plane Weighted Li Sum Positivity:**
If every `ρ ∈ S` satisfies `ρ ≠ 0`, `Re(ρ) ≥ 1/2`, `m(ρ) ≥ 0`, and some `ρ₀ ∈ S` has
`Re(ρ₀) > 1/2` and `m(ρ₀) > 0`, then `∑_{ρ ∈ S} m(ρ) Re(1 - w(ρ)ⁿ) > 0` for all `n ≥ 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-pos-of-exists-gt-half" (title := "satograssmannian-automorphicglnweil: gln_li_sum_pos_of_exists_gt_half")]
theorem gln_li_sum_pos_of_exists_gt_half
    (S : Finset ℂ) (m : ℂ → ℝ) {n : ℕ} (hn : 1 ≤ n)
    (hAll : ∀ ρ ∈ S, ρ ≠ 0 ∧ 1 / 2 ≤ ρ.re ∧ 0 ≤ m ρ)
    {ρ₀ : ℂ} (hρ₀ : ρ₀ ∈ S) (hgt : 1 / 2 < ρ₀.re) (hm₀ : 0 < m ρ₀) :
    0 < ∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
  have hterm_nn : ∀ ρ ∈ S, 0 ≤ m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
    intro ρ hρ
    obtain ⟨hne, hge, hm_nn⟩ := hAll ρ hρ
    have hnorm := gln_cayley_pow_norm_le_one_of_re_ge_half hne hge n
    have hre_le : ((glnCayleyTransform ρ) ^ n).re ≤ 1 := (Complex.re_le_norm _).trans hnorm
    have hli_nn : 0 ≤ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
      simp only [Complex.sub_re, Complex.one_re]; linarith
    exact mul_nonneg hm_nn hli_nn
  have hpos₀ : 0 < m ρ₀ * ((1 : ℂ) - (glnCayleyTransform ρ₀) ^ n).re :=
    mul_pos hm₀ (gln_li_summand_re_pos_of_re_gt_half (hAll ρ₀ hρ₀).1 hgt hn)
  exact lt_of_lt_of_le hpos₀
    (Finset.single_le_sum (f := fun ρ => m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re)
      hterm_nn hρ₀)

/-! ### Cycle 53: Disjoint-Union Additivity & Subset Monotonicity of Li Sums -/

/-- Exact disjoint-union additivity of weighted finite Lagarias Li sums. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-union-disjoint" (title := "satograssmannian-automorphicglnweil: gln_li_sum_union_disjoint")]
theorem gln_li_sum_union_disjoint {S₁ S₂ : Finset ℂ} (hDisj : Disjoint S₁ S₂)
    (m : ℂ → ℝ) (n : ℕ) :
    (∑ ρ ∈ S₁ ∪ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) =
      (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) +
        (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) :=
  Finset.sum_union hDisj

/-- **Subset Monotonicity of Finite Li Sums (`RH-OPEN-2`):**
Under an `AutomorphicGLNWitness`, enlarging a finite zero set `S₁ ⊆ S₂` can only
increase every nonnegative-weighted Lagarias Li sum. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-subset-le" (title := "satograssmannian-automorphicglnweil: gln_li_sum_subset_le_of_witness")]
theorem gln_li_sum_subset_le_of_witness
    {N : ℕ} {NonTrivialLZero : ℂ → Prop}
    (W : AutomorphicGLNWitness N NonTrivialLZero)
    {S₁ S₂ : Finset ℂ} (hSub : S₁ ⊆ S₂) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S₂, 0 ≤ m ρ)
    (hZ : ∀ ρ ∈ S₂, NonTrivialLZero ρ) (n : ℕ) :
    (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) ≤
      (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) := by
  have hunion : S₁ ∪ (S₂ \ S₁) = S₂ := Finset.union_sdiff_of_subset hSub
  have hadd := gln_li_sum_union_disjoint (S₁ := S₁) (S₂ := S₂ \ S₁)
    disjoint_sdiff_self_right m n
  rw [hunion] at hadd
  have hdiff_nn : 0 ≤ ∑ ρ ∈ S₂ \ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re :=
    gln_li_sum_nonneg_of_witness W (S₂ \ S₁) m
      (fun ρ hρ => hm ρ (Finset.sdiff_subset hρ))
      (fun ρ hρ => hZ ρ (Finset.sdiff_subset hρ)) n
  linarith

/-! ### Cycle 54: Shell-Difference Identity & Strict Growth on `S₁ ⊆ S₂` -/

/-- Exact shell-difference identity for weighted finite Lagarias Li sums over `S₁ ⊆ S₂`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-sdiff-eq-sub" (title := "satograssmannian-automorphicglnweil: gln_li_sum_sdiff_eq_sub")]
theorem gln_li_sum_sdiff_eq_sub {S₁ S₂ : Finset ℂ} (hSub : S₁ ⊆ S₂)
    (m : ℂ → ℝ) (n : ℕ) :
    (∑ ρ ∈ S₂ \ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) =
      (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) -
        (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) := by
  have hunion : S₁ ∪ (S₂ \ S₁) = S₂ := Finset.union_sdiff_of_subset hSub
  have hadd := gln_li_sum_union_disjoint (S₁ := S₁) (S₂ := S₂ \ S₁)
    disjoint_sdiff_self_right m n
  rw [hunion] at hadd
  linarith

/-- **Strict Shell Growth for Right-Half-Plane Zeros:**
If every `ρ ∈ S₂ \ S₁` satisfies `ρ ≠ 0`, `Re(ρ) ≥ 1/2`, `m(ρ) ≥ 0`, and some
`ρ₀ ∈ S₂ \ S₁` satisfies `Re(ρ₀) > 1/2` and `m(ρ₀) > 0`, then the weighted Li sum
strictly increases from `S₁` to `S₂` for every `n ≥ 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-subset-lt" (title := "satograssmannian-automorphicglnweil: gln_li_sum_subset_lt_of_exists_gt_half")]
theorem gln_li_sum_subset_lt_of_exists_gt_half {S₁ S₂ : Finset ℂ} (hSub : S₁ ⊆ S₂)
    (m : ℂ → ℝ) {n : ℕ} (hn : 1 ≤ n)
    (hDiff : ∀ ρ ∈ S₂ \ S₁, ρ ≠ 0 ∧ 1 / 2 ≤ ρ.re ∧ 0 ≤ m ρ)
    {ρ₀ : ℂ} (hρ₀ : ρ₀ ∈ S₂ \ S₁) (hgt : 1 / 2 < ρ₀.re) (hm₀ : 0 < m ρ₀) :
    (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) <
      (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) := by
  have hpos := gln_li_sum_pos_of_exists_gt_half (S₂ \ S₁) m hn hDiff hρ₀ hgt hm₀
  linarith [gln_li_sum_sdiff_eq_sub hSub m n]

/-! ### Cycle 58: Low-Order (`n = 1, 2`) Li Identities, Unconditional Strip Positivity, Triangle Bounds & Off-Line Divergence -/

/-- Exact `n = 1` Lagarias–Li summand identity: `1 - (1 - 1/ρ) = 1/ρ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-one" (title := "satograssmannian-automorphicglnweil: gln_li_summand_one")]
theorem gln_li_summand_one (ρ : ℂ) :
    (1 : ℂ) - (glnCayleyTransform ρ) ^ 1 = ρ⁻¹ := by
  unfold glnCayleyTransform
  ring

/-- Exact real part of the `n = 1` Lagarias–Li summand:
`Re(1 - glnCayleyTransform ρ) = Re(ρ) / ‖ρ‖²`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-one-re" (title := "satograssmannian-automorphicglnweil: gln_li_summand_one_re")]
theorem gln_li_summand_one_re (ρ : ℂ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re = ρ.re / Complex.normSq ρ := by
  rw [gln_li_summand_one, Complex.inv_re]

/-- **Unconditional `n = 1` Li Positivity on the Right Half-Plane (`Re(ρ) > 0`):**
No GRH assumption is required for strict positivity of the `n = 1` summand anywhere
in the open right half-plane (in particular on the entire critical strip `0 < Re(ρ) < 1`). -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-one-re-pos-of-re-pos" (title := "satograssmannian-automorphicglnweil: gln_li_summand_one_re_pos_of_re_pos")]
theorem gln_li_summand_one_re_pos_of_re_pos {ρ : ℂ} (hre : 0 < ρ.re) :
    0 < ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re := by
  rw [gln_li_summand_one_re]
  have hne : ρ ≠ 0 := by intro h; simp [h] at hre
  exact div_pos hre (Complex.normSq_pos.mpr hne)

/-- **Unconditional `n = 1` Weighted Finite Li Sum Positivity on the Critical Strip:** -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-one-pos-of-strip" (title := "satograssmannian-automorphicglnweil: gln_li_sum_one_pos_of_strip")]
theorem gln_li_sum_one_pos_of_strip (S : Finset ℂ) (m : ℂ → ℝ)
    (hStrip : ∀ ρ ∈ S, 0 < ρ.re ∧ 0 < m ρ) (hne : S.Nonempty) :
    0 < ∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re := by
  obtain ⟨ρ₀, hρ₀⟩ := hne
  have hterm_nn : ∀ ρ ∈ S, 0 ≤ m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re := fun ρ hρ =>
    mul_nonneg (hStrip ρ hρ).2.le (gln_li_summand_one_re_pos_of_re_pos (hStrip ρ hρ).1).le
  have hpos₀ : 0 < m ρ₀ * ((1 : ℂ) - (glnCayleyTransform ρ₀) ^ 1).re :=
    mul_pos (hStrip ρ₀ hρ₀).2 (gln_li_summand_one_re_pos_of_re_pos (hStrip ρ₀ hρ₀).1)
  exact lt_of_lt_of_le hpos₀
    (Finset.single_le_sum (f := fun ρ => m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re)
      hterm_nn hρ₀)

/-- Exact `n = 1` functional-equation pair real part:
`Re(1/ρ) + Re(1/(1-ρ)) = Re(ρ)/|ρ|² + (1 - Re(ρ))/|1-ρ|²`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-pair-one-re-eq" (title := "satograssmannian-automorphicglnweil: gln_li_pair_one_re_eq")]
theorem gln_li_pair_one_re_eq (ρ : ℂ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 1).re =
      ρ.re / Complex.normSq ρ + (1 - ρ.re) / Complex.normSq (1 - ρ) := by
  rw [gln_li_summand_one_re, gln_li_summand_one_re]
  simp [Complex.sub_re]

/-- Every functional-equation pair `(ρ, 1 - ρ)` in the open critical strip `0 < Re(ρ) < 1`
contributes strictly positively to the `n = 1` Li coefficient, even if `Re(ρ) ≠ 1/2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-pair-one-re-pos-of-strip" (title := "satograssmannian-automorphicglnweil: gln_li_pair_one_re_pos_of_strip")]
theorem gln_li_pair_one_re_pos_of_strip {ρ : ℂ} (h0 : 0 < ρ.re) (h1 : ρ.re < 1) :
    0 < ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 1).re := by
  have h1' : 0 < (1 - ρ).re := by simp [Complex.sub_re]; linarith
  exact add_pos (gln_li_summand_one_re_pos_of_re_pos h0)
    (gln_li_summand_one_re_pos_of_re_pos h1')

/-- Exact `n = 1` Li summand on the critical line `ρ = 1/2 + iγ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-one-on-crit" (title := "satograssmannian-automorphicglnweil: gln_li_summand_one_on_critical_line")]
theorem gln_li_summand_one_on_critical_line {ρ : ℂ} (hre : ρ.re = 1 / 2) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re = (1 / 2 : ℝ) / ((1 / 4 : ℝ) + ρ.im ^ 2) := by
  rw [gln_li_summand_one_re, Complex.normSq_apply, hre]
  ring

/-- Exact `n = 2` Lagarias–Li summand expansion: `1 - (1 - 1/ρ)² = 2/ρ - 1/ρ²`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-two" (title := "satograssmannian-automorphicglnweil: gln_li_summand_two")]
theorem gln_li_summand_two (ρ : ℂ) :
    (1 : ℂ) - (glnCayleyTransform ρ) ^ 2 = 2 * ρ⁻¹ - (ρ⁻¹) ^ 2 := by
  unfold glnCayleyTransform
  ring

/-- Triangle-inequality bound on the real part of every Lagarias–Li summand:
`|Re(1 - glnCayleyTransform(ρ)^n)| ≤ 1 + ‖glnCayleyTransform(ρ)‖^n`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-abs-gln-li-summand-re-le" (title := "satograssmannian-automorphicglnweil: abs_gln_li_summand_re_le")]
theorem abs_gln_li_summand_re_le (ρ : ℂ) (n : ℕ) :
    |((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re| ≤ 1 + ‖glnCayleyTransform ρ‖ ^ n := by
  calc |((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re|
      ≤ ‖(1 : ℂ) - (glnCayleyTransform ρ) ^ n‖ := Complex.abs_re_le_norm _
    _ ≤ ‖(1 : ℂ)‖ + ‖(glnCayleyTransform ρ) ^ n‖ := norm_sub_le _ _
    _ = 1 + ‖glnCayleyTransform ρ‖ ^ n := by rw [norm_one, norm_pow]

/-- General triangle bound on weighted finite Lagarias–Li sums. -/
@[blueprint "the:satograssmannian-automorphicglnweil-abs-gln-li-sum-le" (title := "satograssmannian-automorphicglnweil: abs_gln_li_sum_le")]
theorem abs_gln_li_sum_le (S : Finset ℂ) (m : ℂ → ℝ) (n : ℕ) :
    |∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re| ≤
      ∑ ρ ∈ S, |m ρ| * (1 + ‖glnCayleyTransform ρ‖ ^ n) := by
  calc |∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re|
      ≤ ∑ ρ ∈ S, |m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re| :=
        Finset.abs_sum_le_sum_abs _ _
    _ = ∑ ρ ∈ S, |m ρ| * |((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re| :=
        Finset.sum_congr rfl fun ρ _ => abs_mul _ _
    _ ≤ ∑ ρ ∈ S, |m ρ| * (1 + ‖glnCayleyTransform ρ‖ ^ n) :=
        Finset.sum_le_sum fun ρ _ =>
          mul_le_mul_of_nonneg_left (abs_gln_li_summand_re_le ρ n) (abs_nonneg _)

/-- **Uniform `n`-Independent Absolute Ceiling Under `AutomorphicGLNWitness`:** -/
@[blueprint "the:satograssmannian-automorphicglnweil-abs-gln-li-sum-le-two-mul" (title := "satograssmannian-automorphicglnweil: abs_gln_li_sum_le_two_mul_weight_sum_of_witness")]
theorem abs_gln_li_sum_le_two_mul_weight_sum_of_witness
    {N : ℕ} {NonTrivialLZero : ℂ → Prop}
    (W : AutomorphicGLNWitness N NonTrivialLZero)
    (S : Finset ℂ) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S, 0 ≤ m ρ)
    (hZ : ∀ ρ ∈ S, NonTrivialLZero ρ) (n : ℕ) :
    |∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re| ≤ 2 * ∑ ρ ∈ S, m ρ := by
  obtain ⟨hlo, hhi⟩ := gln_li_sum_sandwich_of_witness W S m hm hZ n
  have hsum_nn : 0 ≤ ∑ ρ ∈ S, m ρ := Finset.sum_nonneg hm
  rw [abs_le]
  exact ⟨by linarith, hhi⟩

/-- **Exponential Divergence of Off-Line Quartet Cayley Powers:**
If `ρ₀ ≠ 0`, `ρ₀ ≠ 1`, and `Re(ρ₀) ≠ 1/2`, then some member `w` of its
functional-equation/conjugate quartet `{ρ₀, 1 - ρ₀, conj(ρ₀), 1 - conj(ρ₀)}`
satisfies `‖glnCayleyTransform w‖^n → +∞` as `n → ∞`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quartet-offline-tendsto-at-top" (title := "satograssmannian-automorphicglnweil: gln_quartet_offline_tendsto_atTop")]
theorem gln_quartet_offline_tendsto_atTop {ρ₀ : ℂ}
    (hne0 : ρ₀ ≠ 0) (hne1 : ρ₀ ≠ 1) (hne : ρ₀.re ≠ 1 / 2) :
    ∃ w ∈ ({ρ₀, 1 - ρ₀, starRingEnd ℂ ρ₀, 1 - starRingEnd ℂ ρ₀} : Finset ℂ),
      Filter.Tendsto (fun n : ℕ => ‖glnCayleyTransform w‖ ^ n) Filter.atTop Filter.atTop := by
  rcases gln_quartet_has_member_gt_one_of_re_ne_half hne0 hne1 hne with h1 | h2
  · exact ⟨ρ₀, by simp, tendsto_pow_atTop_atTop_of_one_lt h1⟩
  · exact ⟨1 - ρ₀, by simp, tendsto_pow_atTop_atTop_of_one_lt h2⟩

/-! ### Cycle 64: `n = 2` Real Part, Unconditional `n = 1` Quartet Positivity & Weight Monotonicity -/

/-- Exact real part of the `n = 2` Lagarias–Li summand:
`Re(1 - w(ρ)²) = 2 Re(ρ) / |ρ|² - Re(ρ⁻¹²)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-two-re" (title := "satograssmannian-automorphicglnweil: gln_li_summand_two_re")]
theorem gln_li_summand_two_re (ρ : ℂ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ 2).re =
      2 * (ρ.re / Complex.normSq ρ) - ((ρ⁻¹) ^ 2).re := by
  rw [gln_li_summand_two, Complex.sub_re]
  simp [Complex.mul_re, Complex.inv_re]

/-- Exact `n = 1` quartet sum formula (purely real):
equals `2 * (Re(ρ)/|ρ|² + (1 - Re(ρ))/|1 - ρ|²)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quadruple-li-summand-one-eq" (title := "satograssmannian-automorphicglnweil: gln_quadruple_li_summand_one_eq")]
theorem gln_quadruple_li_summand_one_eq (ρ : ℂ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ 1).re =
      2 * (ρ.re / Complex.normSq ρ + (1 - ρ.re) / Complex.normSq (1 - ρ)) := by
  have h1 := gln_li_summand_conj ρ 1
  have h2 := gln_li_summand_conj (1 - ρ) 1
  have h1re : ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ 1).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re := by
    rw [h1, Complex.conj_re]
  have h2re : ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ 1).re =
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 1).re := by
    have hconj : (1 : ℂ) - starRingEnd ℂ ρ = starRingEnd ℂ ((1 : ℂ) - ρ) := by simp
    rw [hconj, h2, Complex.conj_re]
  rw [h1re, h2re]
  linarith [gln_li_pair_one_re_eq ρ]

/-- **Unconditional `n = 1` Quartet Positivity on the Critical Strip (`0 < Re(ρ) < 1`):** -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quadruple-li-summand-one-pos-of-strip" (title := "satograssmannian-automorphicglnweil: gln_quadruple_li_summand_one_pos_of_strip")]
theorem gln_quadruple_li_summand_one_pos_of_strip {ρ : ℂ} (h0 : 0 < ρ.re) (h1 : ρ.re < 1) :
    0 < ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ 1).re := by
  rw [gln_quadruple_li_summand_one_eq]
  have hp := gln_li_pair_one_re_pos_of_strip h0 h1
  rw [gln_li_pair_one_re_eq] at hp
  linarith

/-- **Unconditional `n = 1` Weight Monotonicity on `Re(ρ) > 0`:** -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-one-mono-weights-of-strip" (title := "satograssmannian-automorphicglnweil: gln_li_sum_one_mono_weights_of_strip")]
theorem gln_li_sum_one_mono_weights_of_strip (S : Finset ℂ) (m₁ m₂ : ℂ → ℝ)
    (hStrip : ∀ ρ ∈ S, 0 < ρ.re) (hm : ∀ ρ ∈ S, m₁ ρ ≤ m₂ ρ) :
    (∑ ρ ∈ S, m₁ ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) ≤
      (∑ ρ ∈ S, m₂ ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) :=
  Finset.sum_le_sum fun ρ hρ =>
    mul_le_mul_of_nonneg_right (hm ρ hρ)
      (gln_li_summand_one_re_pos_of_re_pos (hStrip ρ hρ)).le

/-! ### Cycle 80: General-`n` Quartet Real-Part Collapse -/

/-- For every `n : ℕ` and `ρ : ℂ`, the real part of the `n`-th Lagarias–Li sum over the
functional-equation/conjugate quartet `{ρ, conj(ρ), 1 - ρ, 1 - conj(ρ)}` collapses to
twice the `{ρ, 1 - ρ}` pair. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quadruple-li-summand-eq-two-mul-pair" (title := "satograssmannian-automorphicglnweil: gln_quadruple_li_summand_eq_two_mul_pair")]
theorem gln_quadruple_li_summand_eq_two_mul_pair (ρ : ℂ) (n : ℕ) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re +
      ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ n).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ n).re =
      2 * (((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re +
        ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ n).re) := by
  have h1 : ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
    rw [gln_li_summand_conj ρ n, Complex.conj_re]
  have h2 : ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ n).re =
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ n).re := by
    have hconj : (1 : ℂ) - starRingEnd ℂ ρ = starRingEnd ℂ ((1 : ℂ) - ρ) := by simp
    rw [hconj, gln_li_summand_conj (1 - ρ) n, Complex.conj_re]
  rw [h1, h2]
  ring

/-! ### Cycle 81: Critical-Line `n = 2` Lagarias–Li Bounds -/

/-- On the critical line `Re(ρ) = 1/2`, the `n = 2` Lagarias–Li summand has real part in `[0, 2]`,
with exact formula `1 / |ρ|² - Re(ρ⁻¹²)`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-two-on-critical-line" (title := "satograssmannian-automorphicglnweil: gln_li_summand_two_on_critical_line")]
theorem gln_li_summand_two_on_critical_line {ρ : ℂ} (hre : ρ.re = 1 / 2) :
    ((1 : ℂ) - (glnCayleyTransform ρ) ^ 2).re =
        1 / Complex.normSq ρ - ((ρ⁻¹) ^ 2).re ∧
      0 ≤ ((1 : ℂ) - (glnCayleyTransform ρ) ^ 2).re ∧
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ 2).re ≤ 2 := by
  have heq : ((1 : ℂ) - (glnCayleyTransform ρ) ^ 2).re =
      1 / Complex.normSq ρ - ((ρ⁻¹) ^ 2).re := by
    rw [gln_li_summand_two_re, hre]
    ring
  have hnorm : ‖glnCayleyTransform ρ‖ = 1 :=
    (gln_cayley_norm_eq_one_iff_re_eq_half (by intro h; rw [h] at hre; norm_num at hre)).mpr hre
  have hpow_le : ((glnCayleyTransform ρ) ^ 2).re ≤ 1 := by
    calc ((glnCayleyTransform ρ) ^ 2).re
        ≤ |((glnCayleyTransform ρ) ^ 2).re| := le_abs_self _
      _ ≤ ‖(glnCayleyTransform ρ) ^ 2‖ := Complex.abs_re_le_norm _
      _ = ‖glnCayleyTransform ρ‖ ^ 2 := norm_pow _ _
      _ = 1 := by rw [hnorm]; norm_num
  have hpow_ge : -1 ≤ ((glnCayleyTransform ρ) ^ 2).re := by
    have h := Complex.abs_re_le_norm ((glnCayleyTransform ρ) ^ 2)
    rw [norm_pow, hnorm] at h
    norm_num at h
    exact (abs_le.mp h).1
  refine ⟨heq, ?_, ?_⟩
  · rw [Complex.sub_re, Complex.one_re]; linarith
  · rw [Complex.sub_re, Complex.one_re]; linarith

/-! ### Cycle 82: Unconditional `n = 1` Subset Monotonicity on `Re(ρ) > 0` -/

/-- For any finite sets `S₁ ⊆ S₂` in `Re(ρ) > 0` and nonnegative weights `m`, the `n = 1`
Lagarias–Li sum is unconditionally monotone in the cutoff set without assuming GRH. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-one-subset-mono-of-strip" (title := "satograssmannian-automorphicglnweil: gln_li_sum_one_subset_mono_of_strip")]
theorem gln_li_sum_one_subset_mono_of_strip {S₁ S₂ : Finset ℂ} (hSub : S₁ ⊆ S₂) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S₂, 0 ≤ m ρ) (hStrip : ∀ ρ ∈ S₂, 0 < ρ.re) :
    (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) ≤
      (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) :=
  Finset.sum_le_sum_of_subset_of_nonneg hSub fun ρ hρ _ =>
    mul_nonneg (hm ρ hρ) (gln_li_summand_one_re_pos_of_re_pos (hStrip ρ hρ)).le

/-! ### Cycle 83: Unconditional `n = 1` Strict Shell Growth on `Re(ρ) > 0` -/

/-- If `S₁ ⊆ S₂` lie in `Re(ρ) > 0`, weights are nonnegative on `S₂`, and some shell point
`ρ₀ ∈ S₂ \ S₁` has strictly positive weight `m ρ₀ > 0`, then the `n = 1` Lagarias–Li sum
strictly increases from `S₁` to `S₂` without assuming GRH. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-one-strict-growth-of-strip" (title := "satograssmannian-automorphicglnweil: gln_li_sum_one_strict_growth_of_strip")]
theorem gln_li_sum_one_strict_growth_of_strip {S₁ S₂ : Finset ℂ} (hSub : S₁ ⊆ S₂) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S₂, 0 ≤ m ρ) (hStrip : ∀ ρ ∈ S₂, 0 < ρ.re)
    {ρ₀ : ℂ} (hmem : ρ₀ ∈ S₂ \ S₁) (hpos : 0 < m ρ₀) :
    (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) <
      (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) := by
  have hsplit : (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) =
      (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) +
      (∑ ρ ∈ S₂ \ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) := by
    rw [← Finset.sum_union disjoint_sdiff_self_right, Finset.union_sdiff_of_subset hSub]
  have hterm : 0 < m ρ₀ * ((1 : ℂ) - (glnCayleyTransform ρ₀) ^ 1).re :=
    mul_pos hpos (gln_li_summand_one_re_pos_of_re_pos (hStrip ρ₀ (Finset.sdiff_subset hmem)))
  have hshell : 0 < ∑ ρ ∈ S₂ \ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re :=
    lt_of_lt_of_le hterm
      (Finset.single_le_sum
        (fun ρ hρ => mul_nonneg (hm ρ (Finset.sdiff_subset hρ))
          (gln_li_summand_one_re_pos_of_re_pos (hStrip ρ (Finset.sdiff_subset hρ))).le) hmem)
  linarith

/-! ### Cycle 84: `n = 1` Conjugate-Pair Symmetry & Nonnegativity on `Re(ρ) > 0` -/

/-- Conjugate invariance of the `n = 1` functional-equation pair real part. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-pair-one-re-conj" (title := "satograssmannian-automorphicglnweil: gln_li_pair_one_re_conj")]
theorem gln_li_pair_one_re_conj (ρ : ℂ) :
    ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ 1).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ 1).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re +
        ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 1).re := by
  have h1 : ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ 1).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re := by
    rw [gln_li_summand_conj ρ 1, Complex.conj_re]
  have h2 : ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ 1).re =
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 1).re := by
    have hconj : (1 : ℂ) - starRingEnd ℂ ρ = starRingEnd ℂ ((1 : ℂ) - ρ) := by simp
    rw [hconj, gln_li_summand_conj (1 - ρ) 1, Complex.conj_re]
  rw [h1, h2]

/-- Unconditional nonnegativity of the `n = 1` Lagarias–Li sum for nonnegative weights on
`Re(ρ) > 0` without assuming GRH. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-one-nonneg-of-strip" (title := "satograssmannian-automorphicglnweil: gln_li_sum_one_nonneg_of_strip")]
theorem gln_li_sum_one_nonneg_of_strip (S : Finset ℂ) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S, 0 ≤ m ρ) (hStrip : ∀ ρ ∈ S, 0 < ρ.re) :
    0 ≤ ∑ ρ ∈ S, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re :=
  Finset.sum_nonneg fun ρ hρ =>
    mul_nonneg (hm ρ hρ) (gln_li_summand_one_re_pos_of_re_pos (hStrip ρ hρ)).le

/-! ### Cycle 85: General-`n` Conjugate Real-Part Invariance & Critical-Line Quartet Nonnegativity -/

/-- General-`n` conjugate invariance of the Lagarias–Li summand real part. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-conj-re-eq" (title := "satograssmannian-automorphicglnweil: gln_li_summand_conj_re_eq")]
theorem gln_li_summand_conj_re_eq (ρ : ℂ) (n : ℕ) :
    ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
  rw [gln_li_summand_conj ρ n, Complex.conj_re]

/-- For every `n : ℕ` and critical-line point `ρ` (`Re(ρ) = 1/2`), the real part of the
`n`-th Lagarias–Li quartet sum `{ρ, conj(ρ), 1 - ρ, 1 - conj(ρ)}` lies in `[0, 8]`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-quadruple-li-summand-bounds-crit" (title := "satograssmannian-automorphicglnweil: gln_quadruple_li_summand_bounds_of_critical_line")]
theorem gln_quadruple_li_summand_bounds_of_critical_line {ρ : ℂ} (hre : ρ.re = 1 / 2) (n : ℕ) :
    0 ≤ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re +
        ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n).re +
        ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ n).re +
        ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ n).re ∧
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re +
        ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ n).re +
        ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ n).re +
        ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ n).re ≤ 8 := by
  rw [gln_quadruple_li_summand_eq_two_mul_pair]
  have h1_re : (1 - ρ).re = 1 / 2 := by simp [hre]; norm_num
  have hbound : ∀ z : ℂ, z.re = 1 / 2 →
      0 ≤ ((1 : ℂ) - (glnCayleyTransform z) ^ n).re ∧
      ((1 : ℂ) - (glnCayleyTransform z) ^ n).re ≤ 2 := by
    intro z hz
    have hnorm : ‖glnCayleyTransform z‖ = 1 :=
      (gln_cayley_norm_eq_one_iff_re_eq_half (by intro h; rw [h] at hz; norm_num at hz)).mpr hz
    have habs : |((glnCayleyTransform z) ^ n).re| ≤ 1 := by
      calc |((glnCayleyTransform z) ^ n).re|
          ≤ ‖(glnCayleyTransform z) ^ n‖ := Complex.abs_re_le_norm _
        _ = ‖glnCayleyTransform z‖ ^ n := norm_pow _ _
        _ = 1 := by rw [hnorm]; simp
    have ⟨hlo, hhi⟩ := abs_le.mp habs
    rw [Complex.sub_re, Complex.one_re]
    exact ⟨by linarith, by linarith⟩
  have ⟨a0, a2⟩ := hbound ρ hre
  have ⟨b0, b2⟩ := hbound (1 - ρ) h1_re
  exact ⟨by linarith, by linarith⟩

/-! ### Track A (Stage A1): Completed Automorphic `L`-Function Data & `n = 2` Quartet Controls -/

/-- Completed automorphic `L`-function metadata for a cuspidal unitary representation `π`
on `GL_N(𝔸_ℚ)`, separating the universal contragredient/functional-equation pairing
`ρ ↦ 1 - conj ρ` from self-dual conjugation symmetry `ρ ↦ conj ρ`. -/
@[blueprint "def:satograssmannian-automorphicglnweil-automorphicldata" (title := "satograssmannian-automorphicglnweil: AutomorphicLData")]
structure AutomorphicLData (N : ℕ) where
  degree_pos : 0 < N
  conductor : ℕ
  conductor_pos : 0 < conductor
  rootNumber : ℂ
  rootNumber_norm : ‖rootNumber‖ = 1
  archParams : Fin N → ℂ
  isSelfDual : Bool
  NonTrivialLZero : ℂ → Prop
  in_strip : ∀ ρ : ℂ, NonTrivialLZero ρ → 0 < ρ.re ∧ ρ.re < 1
  func_eq_closed : ∀ ρ : ℂ, NonTrivialLZero ρ → NonTrivialLZero ((1 : ℂ) - starRingEnd ℂ ρ)
  self_dual_conj : isSelfDual = true →
    ∀ ρ : ℂ, NonTrivialLZero ρ → NonTrivialLZero (starRingEnd ℂ ρ)

/-- Every nontrivial zero in `AutomorphicLData` is nonzero. -/
@[blueprint "the:satograssmannian-automorphicglnweil-automorphicldata-zero-ne-zero" (title := "satograssmannian-automorphicglnweil: AutomorphicLData.zero_ne_zero")]
theorem AutomorphicLData.zero_ne_zero {N : ℕ} (L : AutomorphicLData N)
    {ρ : ℂ} (hρ : L.NonTrivialLZero ρ) : ρ ≠ 0 := by
  intro h
  have h0 := (L.in_strip ρ hρ).1
  simp [h] at h0

/-- Every nontrivial zero in `AutomorphicLData` is distinct from `1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-automorphicldata-zero-ne-one" (title := "satograssmannian-automorphicglnweil: AutomorphicLData.zero_ne_one")]
theorem AutomorphicLData.zero_ne_one {N : ℕ} (L : AutomorphicLData N)
    {ρ : ℂ} (hρ : L.NonTrivialLZero ρ) : ρ ≠ 1 := by
  intro h
  have h1 := (L.in_strip ρ hρ).2
  simp [h] at h1

/-- Upgrading `AutomorphicLData` with a conditional GRH critical-line witness yields an
`AutomorphicGLNWitness`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-automorphicldata-toglnwitness" (title := "satograssmannian-automorphicglnweil: AutomorphicLData.toGLNWitness_of_grh")]
theorem AutomorphicLData.toGLNWitness_of_grh {N : ℕ} (L : AutomorphicLData N)
    (hGRH : ∀ ρ : ℂ, L.NonTrivialLZero ρ → ρ.re = 1 / 2) :
    AutomorphicGLNWitness N L.NonTrivialLZero where
  degree_pos := L.degree_pos
  critical_line := hGRH
  nonzero := fun _ hρ => L.zero_ne_zero hρ

/-- For a self-dual automorphic `L`-function (`L.isSelfDual = true`), the full quartet
`{ρ, conj ρ, 1 - ρ, 1 - conj ρ}` consists of nontrivial zeros. -/
@[blueprint "the:satograssmannian-automorphicglnweil-automorphicldata-quartet-closed" (title := "satograssmannian-automorphicglnweil: AutomorphicLData.quartet_closed_of_selfDual")]
theorem AutomorphicLData.quartet_closed_of_selfDual {N : ℕ} (L : AutomorphicLData N)
    (hsd : L.isSelfDual = true) {ρ : ℂ} (hρ : L.NonTrivialLZero ρ) :
    L.NonTrivialLZero (starRingEnd ℂ ρ) ∧
    L.NonTrivialLZero ((1 : ℂ) - ρ) ∧
    L.NonTrivialLZero ((1 : ℂ) - starRingEnd ℂ ρ) := by
  have hconj : L.NonTrivialLZero (starRingEnd ℂ ρ) := L.self_dual_conj hsd ρ hρ
  have h1sub : L.NonTrivialLZero ((1 : ℂ) - ρ) := by
    have h := L.func_eq_closed (starRingEnd ℂ ρ) hconj
    simpa using h
  exact ⟨hconj, h1sub, L.func_eq_closed ρ hρ⟩

/-- Conjugate invariance of the `n = 2` functional-equation pair real part. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-pair-two-re-conj" (title := "satograssmannian-automorphicglnweil: gln_li_pair_two_re_conj")]
theorem gln_li_pair_two_re_conj (ρ : ℂ) :
    ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ 2).re +
      ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ 2).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ 2).re +
        ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 2).re := by
  have h1 : ((1 : ℂ) - (glnCayleyTransform (starRingEnd ℂ ρ)) ^ 2).re =
      ((1 : ℂ) - (glnCayleyTransform ρ) ^ 2).re := gln_li_summand_conj_re_eq ρ 2
  have h2 : ((1 : ℂ) - (glnCayleyTransform (1 - starRingEnd ℂ ρ)) ^ 2).re =
      ((1 : ℂ) - (glnCayleyTransform (1 - ρ)) ^ 2).re := by
    have hconj : (1 : ℂ) - starRingEnd ℂ ρ = starRingEnd ℂ ((1 : ℂ) - ρ) := by simp
    rw [hconj, gln_li_summand_conj_re_eq (1 - ρ) 2]
  rw [h1, h2]

/-- Exact `n = 1` shell-difference identity on `S₁ ⊆ S₂`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-sum-one-sdiff-eq-sub" (title := "satograssmannian-automorphicglnweil: gln_li_sum_one_sdiff_eq_sub")]
theorem gln_li_sum_one_sdiff_eq_sub {S₁ S₂ : Finset ℂ} (hSub : S₁ ⊆ S₂) (m : ℂ → ℝ) :
    (∑ ρ ∈ S₂ \ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) =
      (∑ ρ ∈ S₂, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) -
        (∑ ρ ∈ S₁, m ρ * ((1 : ℂ) - (glnCayleyTransform ρ) ^ 1).re) :=
  gln_li_sum_sdiff_eq_sub hSub m 1

/-! ### Track A (Stage A2): Unitary Critical-Line Pair, Infinite Lagarias Li Sums & Explicit-Formula Split -/

/-- Unitary functional-equation reflection pair `{ρ, 1 - conj ρ}` Lagarias–Li real-part summand,
valid for both self-dual and non-self-dual cuspidal unitary representations on `GL_N(𝔸_ℚ)`. -/
@[blueprint "def:satograssmannian-automorphicglnweil-glnpairlisummand" (title := "satograssmannian-automorphicglnweil: glnPairLiSummand")]
noncomputable def glnPairLiSummand (ρ : ℂ) (n : ℕ) : ℝ :=
  ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re +
    ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - starRingEnd ℂ ρ)) ^ n).re

/-- Reflection across the critical line fixes every critical-line point:
`Re(ρ) = 1/2 → 1 - conj ρ = ρ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-one-sub-conj-eq-self" (title := "satograssmannian-automorphicglnweil: gln_one_sub_conj_eq_self_of_re_eq_half")]
theorem gln_one_sub_conj_eq_self_of_re_eq_half {ρ : ℂ} (hre : ρ.re = 1 / 2) :
    (1 : ℂ) - starRingEnd ℂ ρ = ρ := by
  apply Complex.ext
  · simp [hre]; norm_num
  · simp

/-- Involution symmetry of the unitary reflection pair summand:
`glnPairLiSummand (1 - conj ρ) n = glnPairLiSummand ρ n`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-pair-li-summand-symm" (title := "satograssmannian-automorphicglnweil: glnPairLiSummand_symm")]
theorem glnPairLiSummand_symm (ρ : ℂ) (n : ℕ) :
    glnPairLiSummand ((1 : ℂ) - starRingEnd ℂ ρ) n = glnPairLiSummand ρ n := by
  unfold glnPairLiSummand
  have hinv : (1 : ℂ) - starRingEnd ℂ ((1 : ℂ) - starRingEnd ℂ ρ) = ρ := by simp
  rw [hinv, add_comm]

/-- On the critical line `Re(ρ) = 1/2`, the unitary pair summand equals `2 Re(1 - w(ρ)ⁿ)`
and lies in `[0, 4]`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-pair-li-summand-on-crit" (title := "satograssmannian-automorphicglnweil: glnPairLiSummand_on_critical_line")]
theorem glnPairLiSummand_on_critical_line {ρ : ℂ} (hre : ρ.re = 1 / 2) (n : ℕ) :
    glnPairLiSummand ρ n = 2 * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re ∧
      0 ≤ glnPairLiSummand ρ n ∧ glnPairLiSummand ρ n ≤ 4 := by
  have heq : glnPairLiSummand ρ n = 2 * ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re := by
    unfold glnPairLiSummand
    rw [gln_one_sub_conj_eq_self_of_re_eq_half hre]
    ring
  have hne : ρ ≠ 0 := by intro h; rw [h] at hre; norm_num at hre
  have hnorm : ‖(glnCayleyTransform ρ) ^ n‖ ≤ 1 :=
    gln_cayley_pow_norm_le_one_of_re_ge_half hne hre.ge n
  have hhi : ((glnCayleyTransform ρ) ^ n).re ≤ 1 := (Complex.re_le_norm _).trans hnorm
  have hlo : -1 ≤ ((glnCayleyTransform ρ) ^ n).re :=
    (abs_le.mp ((Complex.abs_re_le_norm _).trans hnorm)).1
  refine ⟨heq, ?_, ?_⟩
  · rw [heq, Complex.sub_re, Complex.one_re]; linarith
  · rw [heq, Complex.sub_re, Complex.one_re]; linarith

/-- **Unconditional `n = 1` Unitary-Pair Positivity on the Critical Strip (`0 < Re(ρ) < 1`):** -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-pair-li-summand-one-pos" (title := "satograssmannian-automorphicglnweil: glnPairLiSummand_one_pos_of_strip")]
theorem glnPairLiSummand_one_pos_of_strip {ρ : ℂ} (h0 : 0 < ρ.re) (h1 : ρ.re < 1) :
    0 < glnPairLiSummand ρ 1 := by
  unfold glnPairLiSummand
  have h1' : 0 < ((1 : ℂ) - starRingEnd ℂ ρ).re := by simp [Complex.sub_re]; linarith
  exact add_pos (gln_li_summand_one_re_pos_of_re_pos h0)
    (gln_li_summand_one_re_pos_of_re_pos h1')

/-- Infinite-series Lagarias generalized Li coefficient over an indexed zero sequence. -/
@[blueprint "def:satograssmannian-automorphicglnweil-glninfinitelicoeff" (title := "satograssmannian-automorphicglnweil: glnInfiniteLiCoeff")]
noncomputable def glnInfiniteLiCoeff (zeros : ℕ → ℂ) (mult : ℕ → ℝ) (n : ℕ) : ℝ :=
  ∑' k : ℕ, mult k * ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re

/-- **Lagarias (2007) Explicit-Formula Split (`λ_n(π) = λ_n^arch(π) + λ_n^fin(π)`):**
Connects the infinite zero-sum `glnInfiniteLiCoeff` to the archimedean Gamma/digamma
contribution `archCoeff` and the non-archimedean prime-power Satake contribution `finCoeff`. -/
@[blueprint "def:satograssmannian-automorphicglnweil-lagariasexplicitsplit" (title := "satograssmannian-automorphicglnweil: LagariasExplicitSplit")]
structure LagariasExplicitSplit (N : ℕ) where
  degree_pos : 0 < N
  zeros : ℕ → ℂ
  mult : ℕ → ℝ
  mult_nonneg : ∀ k : ℕ, 0 ≤ mult k
  archCoeff : ℕ → ℝ
  finCoeff : ℕ → ℝ
  explicit_formula : ∀ n : ℕ, glnInfiniteLiCoeff zeros mult n = archCoeff n + finCoeff n

/-- Under GRH (`∀ k, (zeros k).re = 1/2`), every summable infinite Lagarias Li coefficient
is nonnegative. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-infinite-li-coeff-nonneg-of-grh" (title := "satograssmannian-automorphicglnweil: glnInfiniteLiCoeff_nonneg_of_grh")]
theorem glnInfiniteLiCoeff_nonneg_of_grh {zeros : ℕ → ℂ} {mult : ℕ → ℝ} {n : ℕ}
    (hm : ∀ k, 0 ≤ mult k) (hGRH : ∀ k, (zeros k).re = 1 / 2) :
    0 ≤ glnInfiniteLiCoeff zeros mult n := by
  unfold glnInfiniteLiCoeff
  refine tsum_nonneg fun k => ?_
  have hne : zeros k ≠ 0 := by intro h; have := hGRH k; rw [h] at this; norm_num at this
  have hnorm := gln_cayley_pow_norm_le_one_of_re_ge_half hne (hGRH k).ge n
  have hre : ((glnCayleyTransform (zeros k)) ^ n).re ≤ 1 := (Complex.re_le_norm _).trans hnorm
  have hli : 0 ≤ ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re := by
    simp only [Complex.sub_re, Complex.one_re]; linarith
  exact mul_nonneg (hm k) hli

/-- Under GRH and `Summable mult`, the `n`-th Lagarias Li series is automatically summable
and satisfies the uniform two-sided sandwich `0 ≤ λ_n ≤ 2 ∑' k, mult k`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-infinite-li-sandwich-of-grh" (title := "satograssmannian-automorphicglnweil: glnInfiniteLiCoeff_summable_and_sandwich_of_grh")]
theorem glnInfiniteLiCoeff_summable_and_sandwich_of_grh {zeros : ℕ → ℂ} {mult : ℕ → ℝ}
    (hm : ∀ k, 0 ≤ mult k) (hSum : Summable mult) (hGRH : ∀ k, (zeros k).re = 1 / 2) (n : ℕ) :
    Summable (fun k => mult k * ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re) ∧
      0 ≤ glnInfiniteLiCoeff zeros mult n ∧
      glnInfiniteLiCoeff zeros mult n ≤ 2 * ∑' k, mult k := by
  have hterm_bounds : ∀ k,
      0 ≤ mult k * ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re ∧
      mult k * ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re ≤ 2 * mult k := by
    intro k
    have hne : zeros k ≠ 0 := by intro h; have := hGRH k; rw [h] at this; norm_num at this
    have hnorm := gln_cayley_pow_norm_le_one_of_re_ge_half hne (hGRH k).ge n
    have hhi : ((glnCayleyTransform (zeros k)) ^ n).re ≤ 1 := (Complex.re_le_norm _).trans hnorm
    have hlo : -1 ≤ ((glnCayleyTransform (zeros k)) ^ n).re :=
      (abs_le.mp ((Complex.abs_re_le_norm _).trans hnorm)).1
    have hli0 : 0 ≤ ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re := by
      simp only [Complex.sub_re, Complex.one_re]; linarith
    have hli2 : ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re ≤ 2 := by
      simp only [Complex.sub_re, Complex.one_re]; linarith
    exact ⟨mul_nonneg (hm k) hli0, by nlinarith [hm k]⟩
  have hSum2 : Summable (fun k => 2 * mult k) := hSum.mul_left 2
  have hSumLi : Summable (fun k => mult k * ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re) :=
    Summable.of_nonneg_of_le (fun k => (hterm_bounds k).1) (fun k => (hterm_bounds k).2) hSum2
  refine ⟨hSumLi, glnInfiniteLiCoeff_nonneg_of_grh hm hGRH, ?_⟩
  unfold glnInfiniteLiCoeff
  calc ∑' k, mult k * ((1 : ℂ) - (glnCayleyTransform (zeros k)) ^ n).re
      ≤ ∑' k, 2 * mult k := hSumLi.tsum_le_tsum (fun k => (hterm_bounds k).2) hSum2
    _ = 2 * ∑' k, mult k := tsum_mul_left

/-- Under GRH, the archimedean-plus-finite Lagarias explicit-formula sum is nonnegative
for every `n : ℕ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-lagarias-split-nonneg-of-grh" (title := "satograssmannian-automorphicglnweil: LagariasExplicitSplit.arch_add_fin_nonneg_of_grh")]
theorem LagariasExplicitSplit.arch_add_fin_nonneg_of_grh {N : ℕ}
    (E : LagariasExplicitSplit N) (hGRH : ∀ k, (E.zeros k).re = 1 / 2) (n : ℕ) :
    0 ≤ E.archCoeff n + E.finCoeff n := by
  rw [← E.explicit_formula n]
  exact glnInfiniteLiCoeff_nonneg_of_grh E.mult_nonneg hGRH

/-- **Unconditional `n = 1` Positivity of `λ_1^arch(π) + λ_1^fin(π)` on `Re(ρ) > 0`:**
Without assuming GRH, any summable `n = 1` explicit-formula split with strip zeros and
at least one strictly positive multiplicity satisfies `0 < archCoeff 1 + finCoeff 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-lagarias-split-one-pos-of-strip" (title := "satograssmannian-automorphicglnweil: LagariasExplicitSplit.arch_add_fin_one_pos_of_strip")]
theorem LagariasExplicitSplit.arch_add_fin_one_pos_of_strip {N : ℕ}
    (E : LagariasExplicitSplit N)
    (hStrip : ∀ k, 0 < (E.zeros k).re)
    (hSum1 : Summable (fun k => E.mult k * ((1 : ℂ) - (glnCayleyTransform (E.zeros k)) ^ 1).re))
    {k₀ : ℕ} (hm₀ : 0 < E.mult k₀) :
    0 < E.archCoeff 1 + E.finCoeff 1 := by
  rw [← E.explicit_formula 1]
  unfold glnInfiniteLiCoeff
  have hnn : ∀ k, 0 ≤ E.mult k * ((1 : ℂ) - (glnCayleyTransform (E.zeros k)) ^ 1).re := fun k =>
    mul_nonneg (E.mult_nonneg k) (gln_li_summand_one_re_pos_of_re_pos (hStrip k)).le
  have hpos₀ : 0 < E.mult k₀ * ((1 : ℂ) - (glnCayleyTransform (E.zeros k₀)) ^ 1).re :=
    mul_pos hm₀ (gln_li_summand_one_re_pos_of_re_pos (hStrip k₀))
  exact lt_of_lt_of_le hpos₀ (hSum1.le_tsum k₀ (fun k _ => hnn k))

/-! ### Track A (Stage A3): Compactness-on-`S¹` Unconditional Bombieri–Lagarias Equivalence -/

/-- **Unconditional Large-Real-Part Power Lemma (via compactness of `S¹ ⊂ ℂ`):**
For any `w : ℂ` with `‖w‖ > 1` and any real threshold `M`, there exists `n ≥ 1` such that
`(w ^ n).re > M`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-exists-pow-re-gt-of-one-lt-norm" (title := "satograssmannian-automorphicglnweil: exists_pow_re_gt_of_one_lt_norm")]
theorem exists_pow_re_gt_of_one_lt_norm {w : ℂ} (hR : 1 < ‖w‖) (M : ℝ) :
    ∃ n : ℕ, 1 ≤ n ∧ M < (w ^ n).re := by
  have hwne : w ≠ 0 := by intro h; rw [h, norm_zero] at hR; linarith
  have hRpos : 0 < ‖w‖ := by linarith
  let u : ℂ := w / (‖w‖ : ℂ)
  have hunorm : ‖u‖ = 1 := by
    simp [u, Complex.norm_real, ne_of_gt hRpos]
  have hw_eq : w = (‖w‖ : ℂ) * u := by
    simp only [u]
    have hne : (‖w‖ : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr (ne_of_gt hRpos)
    field_simp [hne]
  -- Pick N ≥ 1 such that ‖w‖^N > max (2 * M) 2
  have htend : Filter.Tendsto (fun k : ℕ => ‖w‖ ^ k) Filter.atTop Filter.atTop :=
    tendsto_pow_atTop_atTop_of_one_lt hR
  obtain ⟨N₀, hN₀⟩ := Filter.eventually_atTop.mp ((Filter.tendsto_atTop.mp htend) (max (2 * M + 1) 2))
  let N : ℕ := max N₀ 1
  have hN1 : 1 ≤ N := le_max_right _ _
  have hRN : max (2 * M + 1) 2 ≤ ‖w‖ ^ N := hN₀ N (le_max_left _ _)
  -- Compactness of the unit circle S¹ = sphere 0 1 in ℂ gives a convergent subsequence of k ↦ (u^N)^k
  let v : ℂ := u ^ N
  have hvnorm : ‖v‖ = 1 := by simp [v, hunorm]
  have hmem : ∀ k : ℕ, v ^ k ∈ Metric.sphere (0 : ℂ) 1 := by
    intro k; simp [hvnorm]
  have hcomp : IsCompact (Metric.sphere (0 : ℂ) 1) := isCompact_sphere (0 : ℂ) 1
  obtain ⟨a, _, φ, hφ_mono, hφ_lim⟩ := hcomp.isSeqCompact hmem
  have hcauchy : CauchySeq (fun j => v ^ (φ j)) := hφ_lim.cauchySeq
  rw [Metric.cauchySeq_iff] at hcauchy
  obtain ⟨j, hj⟩ := hcauchy (1 / 2) (by norm_num)
  have hdist : ‖v ^ (φ (j + 1)) - v ^ (φ j)‖ < 1 / 2 := by
    simpa [dist_eq_norm] using hj (j + 1) (Nat.le_succ j) j le_rfl
  let d : ℕ := φ (j + 1) - φ j
  have hd_pos : 1 ≤ d := by
    have hlt : φ j < φ (j + 1) := hφ_mono (Nat.lt_succ_self j)
    omega
  have hφ_eq : φ (j + 1) = φ j + d := by
    have hlt : φ j < φ (j + 1) := hφ_mono (Nat.lt_succ_self j)
    omega
  have hvd_dist : ‖v ^ d - 1‖ < 1 / 2 := by
    have hfac : v ^ (φ (j + 1)) - v ^ (φ j) = v ^ (φ j) * (v ^ d - 1) := by
      rw [hφ_eq, pow_add]; ring
    rw [hfac, norm_mul, norm_pow, hvnorm, one_pow, one_mul] at hdist
    exact hdist
  have hvd_re : (1 / 2 : ℝ) < (v ^ d).re := by
    have h1 : 1 - (v ^ d).re ≤ ‖(1 : ℂ) - v ^ d‖ := by
      have := Complex.re_le_norm ((1 : ℂ) - v ^ d)
      simpa [Complex.sub_re] using this
    rw [norm_sub_rev] at h1
    linarith
  refine ⟨N * d, Nat.mul_pos (by omega) (by omega), ?_⟩
  have hwpow : w ^ (N * d) = ((‖w‖ ^ (N * d) : ℝ) : ℂ) * v ^ d := by
    calc w ^ (N * d) = ((‖w‖ : ℂ) * u) ^ (N * d) := congrArg (· ^ (N * d)) hw_eq
      _ = (‖w‖ : ℂ) ^ (N * d) * u ^ (N * d) := mul_pow _ _ _
      _ = ((‖w‖ ^ (N * d) : ℝ) : ℂ) * v ^ d := by
        rw [Complex.ofReal_pow, pow_mul u N d]
  have hwre : (w ^ (N * d)).re = ‖w‖ ^ (N * d) * (v ^ d).re := by
    rw [hwpow, Complex.re_ofReal_mul]
  have hRNd : ‖w‖ ^ N ≤ ‖w‖ ^ (N * d) := by
    have hle : N ≤ N * d := Nat.le_mul_of_pos_right N (by omega)
    exact pow_le_pow_right₀ hR.le hle
  have h2M : 2 * M + 1 ≤ ‖w‖ ^ (N * d) := (le_max_left _ _).trans (hRN.trans hRNd)
  have h2 : (2 : ℝ) ≤ ‖w‖ ^ (N * d) := (le_max_right _ _).trans (hRN.trans hRNd)
  rw [hwre]
  nlinarith

/-- **Pointwise Bombieri–Lagarias Equivalence (`RH-OPEN-2`):**
For any `ρ ≠ 0`, `Re(1 - (1 - 1/ρ)ⁿ) ≥ 0` holds for all `n : ℕ` if and only if `Re(ρ) ≥ 1/2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-li-summand-all-nonneg-iff-re-ge-half" (title := "satograssmannian-automorphicglnweil: gln_li_summand_all_nonneg_iff_re_ge_half")]
theorem gln_li_summand_all_nonneg_iff_re_ge_half {ρ : ℂ} (hne : ρ ≠ 0) :
    (∀ n : ℕ, 0 ≤ ((1 : ℂ) - (glnCayleyTransform ρ) ^ n).re) ↔ 1 / 2 ≤ ρ.re := by
  constructor
  · intro hall
    by_contra hlt
    have hR : 1 < ‖glnCayleyTransform ρ‖ := gln_offline_cayley_norm_gt_one hne (lt_of_not_ge hlt)
    obtain ⟨n, _, hgt⟩ := exists_pow_re_gt_of_one_lt_norm hR 1
    have hnn := hall n
    simp only [Complex.sub_re, Complex.one_re] at hnn
    linarith
  · intro hge n
    have hnorm := gln_cayley_pow_norm_le_one_of_re_ge_half hne hge n
    have hre : ((glnCayleyTransform ρ) ^ n).re ≤ 1 := (Complex.re_le_norm _).trans hnorm
    simp only [Complex.sub_re, Complex.one_re]
    linarith

/-- **Exact Unitary-Pair Bombieri–Lagarias Equivalence on the Critical Strip (`RH-OPEN-2`):**
For any `ρ` in the open critical strip `0 < Re(ρ) < 1`, the unitary functional-equation pair
`glnPairLiSummand ρ n = Re(1 - w(ρ)ⁿ) + Re(1 - w(1 - conj ρ)ⁿ)` is nonnegative for all `n : ℕ`
if and only if `ρ` lies on the critical line `Re(ρ) = 1/2`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-pair-li-all-nonneg-iff-re-eq-half" (title := "satograssmannian-automorphicglnweil: gln_pair_li_all_nonneg_iff_re_eq_half")]
theorem gln_pair_li_all_nonneg_iff_re_eq_half {ρ : ℂ} (h0 : 0 < ρ.re) (h1 : ρ.re < 1) :
    (∀ n : ℕ, 0 ≤ glnPairLiSummand ρ n) ↔ ρ.re = 1 / 2 := by
  constructor
  · intro hall
    by_contra hne_half
    -- Helper: if Re(z) < 1/2 and 0 < Re(z) and Re(z) < 1, then some glnPairLiSummand z n < 0
    have hneg_of_lt : ∀ z : ℂ, 0 < z.re → z.re < 1 / 2 → ∃ n : ℕ, glnPairLiSummand z n < 0 := by
      intro z hz0 hzlt
      have hzne : z ≠ 0 := by intro h; simp [h] at hz0
      have hR : 1 < ‖glnCayleyTransform z‖ := gln_offline_cayley_norm_gt_one hzne hzlt
      obtain ⟨n, _, hgt⟩ := exists_pow_re_gt_of_one_lt_norm hR 3
      have hz're : 1 / 2 ≤ ((1 : ℂ) - starRingEnd ℂ z).re := by simp [Complex.sub_re]; linarith
      have hz'ne : (1 : ℂ) - starRingEnd ℂ z ≠ 0 := by
        intro h; rw [h] at hz're; norm_num at hz're
      have hle2 : ((1 : ℂ) - (glnCayleyTransform ((1 : ℂ) - starRingEnd ℂ z)) ^ n).re ≤ 2 :=
        gln_li_summand_re_le_two_of_re_ge_half hz'ne hz're n
      refine ⟨n, ?_⟩
      unfold glnPairLiSummand
      rw [Complex.sub_re, Complex.one_re]
      linarith
    rcases lt_or_gt_of_ne hne_half with hlt | hgt
    · obtain ⟨n, hneg⟩ := hneg_of_lt ρ h0 hlt
      linarith [hall n]
    · have h0' : 0 < ((1 : ℂ) - starRingEnd ℂ ρ).re := by simp [Complex.sub_re]; linarith
      have hlt' : ((1 : ℂ) - starRingEnd ℂ ρ).re < 1 / 2 := by simp [Complex.sub_re]; linarith
      obtain ⟨n, hneg⟩ := hneg_of_lt ((1 : ℂ) - starRingEnd ℂ ρ) h0' hlt'
      rw [glnPairLiSummand_symm] at hneg
      linarith [hall n]
  · intro hre n
    exact (glnPairLiSummand_on_critical_line hre n).2.1

/-! ### Track A (Stage A4): Low-Order Pair Controls & Generating-Function Radius Obstruction -/

/-- **Unconditional `n = 1` Weighted Unitary-Pair Sum Positivity on the Critical Strip:** -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-pair-li-sum-one-pos" (title := "satograssmannian-automorphicglnweil: gln_pair_li_sum_one_pos_of_strip")]
theorem gln_pair_li_sum_one_pos_of_strip (S : Finset ℂ) (m : ℂ → ℝ)
    (hStrip : ∀ ρ ∈ S, 0 < ρ.re ∧ ρ.re < 1 ∧ 0 < m ρ) (hne : S.Nonempty) :
    0 < ∑ ρ ∈ S, m ρ * glnPairLiSummand ρ 1 := by
  obtain ⟨ρ₀, hρ₀⟩ := hne
  have hnn : ∀ ρ ∈ S, 0 ≤ m ρ * glnPairLiSummand ρ 1 := fun ρ hρ =>
    mul_nonneg (hStrip ρ hρ).2.2.le
      (glnPairLiSummand_one_pos_of_strip (hStrip ρ hρ).1 (hStrip ρ hρ).2.1).le
  have hpos₀ : 0 < m ρ₀ * glnPairLiSummand ρ₀ 1 :=
    mul_pos (hStrip ρ₀ hρ₀).2.2
      (glnPairLiSummand_one_pos_of_strip (hStrip ρ₀ hρ₀).1 (hStrip ρ₀ hρ₀).2.1)
  exact lt_of_lt_of_le hpos₀
    (Finset.single_le_sum (f := fun ρ => m ρ * glnPairLiSummand ρ 1) hnn hρ₀)

/-- **Generating-Function Radius Obstruction for Off-Line Zeros (`RH-OPEN-2`):**
For any off-line zero `ρ₀` in the open critical strip (`0 < Re(ρ₀) < 1`, `Re(ρ₀) ≠ 1/2`),
there exists a radius `r ∈ (0, 1)` and a member `w ∈ {ρ₀, 1 - conj ρ₀}` such that
`(‖glnCayleyTransform w‖ * r) ^ n → +∞`, preventing convergence of the Lagarias Li
generating series inside the open unit disk `|z| < 1`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-offline-generating-radius-lt-one" (title := "satograssmannian-automorphicglnweil: gln_offline_generating_radius_lt_one")]
theorem gln_offline_generating_radius_lt_one {ρ₀ : ℂ}
    (h0 : 0 < ρ₀.re) (h1 : ρ₀.re < 1) (hne : ρ₀.re ≠ 1 / 2) :
    ∃ r : ℝ, 0 < r ∧ r < 1 ∧
      ∃ w ∈ ({ρ₀, (1 : ℂ) - starRingEnd ℂ ρ₀} : Finset ℂ),
        Filter.Tendsto (fun n : ℕ => (‖glnCayleyTransform w‖ * r) ^ n)
          Filter.atTop Filter.atTop := by
  have hne0 : ρ₀ ≠ 0 := by intro h; simp [h] at h0
  have hne' : (1 : ℂ) - starRingEnd ℂ ρ₀ ≠ 0 := by
    intro h
    have : ((1 : ℂ) - starRingEnd ℂ ρ₀).re = 0 := by simp [h]
    simp [Complex.sub_re] at this
    linarith
  have hgt1 : ∃ w ∈ ({ρ₀, (1 : ℂ) - starRingEnd ℂ ρ₀} : Finset ℂ),
      1 < ‖glnCayleyTransform w‖ := by
    rcases gln_pair_offline_cayley_gt_one_of_re_ne_half hne0 hne' hne with hL | hR
    · exact ⟨ρ₀, by simp, hL⟩
    · exact ⟨(1 : ℂ) - starRingEnd ℂ ρ₀, by simp, hR⟩
  obtain ⟨w, hwmem, hR⟩ := hgt1
  have hRpos : 0 < ‖glnCayleyTransform w‖ := by linarith
  let r : ℝ := (1 + (‖glnCayleyTransform w‖)⁻¹) / 2
  have hinv_lt : (‖glnCayleyTransform w‖)⁻¹ < 1 := (inv_lt_one_iff₀).mpr (Or.inr hR)
  have hinv_pos : 0 < (‖glnCayleyTransform w‖)⁻¹ := inv_pos.mpr hRpos
  have hr_pos : 0 < r := by dsimp [r]; linarith
  have hr_lt : r < 1 := by dsimp [r]; linarith
  have hprod : 1 < ‖glnCayleyTransform w‖ * r := by
    dsimp [r]
    have hmul : ‖glnCayleyTransform w‖ * (‖glnCayleyTransform w‖)⁻¹ = 1 :=
      mul_inv_cancel₀ (ne_of_gt hRpos)
    nlinarith
  exact ⟨r, hr_pos, hr_lt, w, hwmem, tendsto_pow_atTop_atTop_of_one_lt hprod⟩

/-! ### Stage A5 Reductions (`A5-Red.1` & `A5-Red.2`): Pairwise Li-to-GRH & Automorphic Weil Form Bridge -/

/-- **Stage A5 Pairwise Li Positivity Witness (`A5-Red.1`):**
Bundles an `AutomorphicLData N` with nonnegativity of the unitary reflection pair summand
`glnPairLiSummand ρ n` for every nontrivial zero `ρ` and every `n : ℕ`. -/
@[blueprint "def:satograssmannian-automorphicglnweil-automorpha5pairpositivitywitness" (title := "satograssmannian-automorphicglnweil: AutomorphicA5PairPositivityWitness")]
structure AutomorphicA5PairPositivityWitness (N : ℕ) where
  L : AutomorphicLData N
  pair_li_nonneg : ∀ ρ : ℂ, L.NonTrivialLZero ρ → ∀ n : ℕ, 0 ≤ glnPairLiSummand ρ n

/-- **`A5-Red.1` (Pairwise Li Positivity `⇒` Conditional `GL_N` GRH Witness):**
For any `AutomorphicLData N`, supplying pairwise unitary Li positivity discharges
`AutomorphicGLNWitness N L.NonTrivialLZero` unconditionally via
`gln_pair_li_all_nonneg_iff_re_eq_half`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-a5-grh-of-pair-li-nonneg" (title := "satograssmannian-automorphicglnweil: gln_a5_grh_of_pair_li_nonneg")]
theorem gln_a5_grh_of_pair_li_nonneg {N : ℕ}
    (W : AutomorphicA5PairPositivityWitness N) :
    AutomorphicGLNWitness N W.L.NonTrivialLZero :=
  W.L.toGLNWitness_of_grh fun ρ hρ => by
    obtain ⟨h0, h1⟩ := W.L.in_strip ρ hρ
    exact (gln_pair_li_all_nonneg_iff_re_eq_half h0 h1).mp (W.pair_li_nonneg ρ hρ)

/-- Zero-spectral Hermitian automorphic Weil quadratic form
`W(f̂) = ∑_{ρ ∈ S} m(ρ) ‖f̂(ρ)‖²` on a finite zero support `S`. -/
@[blueprint "def:satograssmannian-automorphicglnweil-automorphicweilquadraticform" (title := "satograssmannian-automorphicglnweil: AutomorphicWeilQuadraticForm")]
noncomputable def AutomorphicWeilQuadraticForm
    (S : Finset ℂ) (m : ℂ → ℝ) (fHat : ℂ → ℂ) : ℝ :=
  ∑ ρ ∈ S, m ρ * ‖fHat ρ‖ ^ 2

/-- **`A5-Red.2a` (Nonnegativity of the Zero-Spectral Automorphic Weil Form):**
For any nonnegative multiplicity function `m ≥ 0` on `S`, the Hermitian Weil quadratic form
is unconditionally nonnegative on all test transforms `fHat`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-a5-weil-form-nonneg" (title := "satograssmannian-automorphicglnweil: gln_a5_weil_form_nonneg")]
theorem gln_a5_weil_form_nonneg (S : Finset ℂ) (m : ℂ → ℝ)
    (hm : ∀ ρ ∈ S, 0 ≤ m ρ) (fHat : ℂ → ℂ) :
    0 ≤ AutomorphicWeilQuadraticForm S m fHat :=
  Finset.sum_nonneg fun ρ hρ => mul_nonneg (hm ρ hρ) (sq_nonneg _)

/-- **`A5-Red.2b` (Explicit-Formula Positivity from Pairwise `A5` Witness):**
If every zero `E.zeros k` of a `LagariasExplicitSplit N` belongs to an
`AutomorphicA5PairPositivityWitness N`, then `0 ≤ E.archCoeff n + E.finCoeff n`
holds for every `n : ℕ`. -/
@[blueprint "the:satograssmannian-automorphicglnweil-gln-a5-explicit-split-nonneg" (title := "satograssmannian-automorphicglnweil: gln_a5_explicit_split_nonneg_of_pair_positivity")]
theorem gln_a5_explicit_split_nonneg_of_pair_positivity {N : ℕ}
    (W : AutomorphicA5PairPositivityWitness N)
    (E : LagariasExplicitSplit N)
    (hZ : ∀ k : ℕ, W.L.NonTrivialLZero (E.zeros k)) (n : ℕ) :
    0 ≤ E.archCoeff n + E.finCoeff n := by
  have hW := gln_a5_grh_of_pair_li_nonneg W
  exact E.arch_add_fin_nonneg_of_grh (fun k => hW.critical_line (E.zeros k) (hZ k)) n

end Signals.SatoGrassmannian.AutomorphicGLNWeil
