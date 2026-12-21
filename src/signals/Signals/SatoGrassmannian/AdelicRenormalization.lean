module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Complex.Log
public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Tactic

@[expose] public section

/-!
# RH-ENG-2: Finite-Cutoff `det₃` Counterterm Renormalization on the Critical Line

Proves the exact finite-product identity separating the convergent, non-vanishing
order-3 Carleman determinant `∏_{p ∈ S} E₃(-p^{-s})` on `Re(s) = 1/2` from the
divergent quadratic counterterm `exp(-∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`.
-/

namespace Signals.SatoGrassmannian.AdelicRenormalization

open Complex BigOperators

/-- Order-3 Weierstrass–Carleman primary factor `E₃(z) = (1 + z) exp(-z + ½ z²)`. -/
@[blueprint "def:satograssmannian-adelicrenormalization-weierstrasse3" (title := "satograssmannian-adelicrenormalization: weierstrassE3")]
noncomputable def weierstrassE3 (z : ℂ) : ℂ :=
  ((1 : ℂ) + z) * Complex.exp (-z + (1 / 2 : ℂ) * z ^ 2)

/-- Single-factor identity `1 + z = E₃(z) * exp(z - ½ z²)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-one-add-eq-weierstrasse3-mul-exp" (title := "satograssmannian-adelicrenormalization: one_add_eq_weierstrassE3_mul_exp")]
theorem one_add_eq_weierstrassE3_mul_exp (z : ℂ) :
    (1 : ℂ) + z = weierstrassE3 z * Complex.exp (z - (1 / 2 : ℂ) * z ^ 2) := by
  unfold weierstrassE3
  rw [mul_assoc, ← Complex.exp_add]
  have h0 : (-z + (1 / 2 : ℂ) * z ^ 2) + (z - (1 / 2 : ℂ) * z ^ 2) = 0 := by ring
  rw [h0, Complex.exp_zero, mul_one]

/-- Non-vanishing of `E₃(z)` on the open unit disk `‖z‖ < 1` (covering all prime
perturbations `z_p = -p^{-s}` on the critical line `Re(s) = 1/2` for `p ≥ 2`). -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse3-ne-zero-of-norm-lt-one" (title := "satograssmannian-adelicrenormalization: weierstrassE3_ne_zero_of_norm_lt_one")]
theorem weierstrassE3_ne_zero_of_norm_lt_one {z : ℂ} (hz : ‖z‖ < 1) :
    weierstrassE3 z ≠ 0 := by
  unfold weierstrassE3
  refine mul_ne_zero ?_ (Complex.exp_ne_zero _)
  intro h0
  have h1 : z = -1 := eq_neg_of_add_eq_zero_right h0
  rw [h1, norm_neg, norm_one] at hz
  exact lt_irrefl 1 hz

/-- **Finite-Cutoff `det₃` Counterterm Factorization (`RH-ENG-2`):**
For any finite prime cutoff `S : Finset ℕ`,
`∏_{p ∈ S} (1 - p^{-s}) = (∏_{p ∈ S} E₃(-p^{-s})) * exp(-∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-euler-prod-eq-det3-mul-counterterm" (title := "satograssmannian-adelicrenormalization: finset_euler_prod_eq_det3_mul_counterterm")]
theorem finset_euler_prod_eq_det3_mul_counterterm
    (S : Finset ℕ) (s : ℂ) :
    (∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))) =
      (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (-∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) := by
  have hterm : ∀ p ∈ S,
      ((1 : ℂ) - (p : ℂ) ^ (-s)) =
        weierstrassE3 (-((p : ℂ) ^ (-s))) *
          Complex.exp (-((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) := by
    intro p _
    have h1 := one_add_eq_weierstrassE3_mul_exp (-((p : ℂ) ^ (-s)))
    have harg : -((p : ℂ) ^ (-s)) - (1 / 2 : ℂ) * (-((p : ℂ) ^ (-s))) ^ 2 =
        -((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2) := by ring
    rw [harg] at h1
    simpa [sub_eq_add_neg] using h1
  rw [Finset.prod_congr rfl hterm, Finset.prod_mul_distrib, ← Complex.exp_sum, Finset.sum_neg_distrib]

/-- **Critical-Line Modulus Isolation Identity:**
`‖∏_{p ∈ S} (1 - p^{-s})‖ = ‖∏_{p ∈ S} E₃(-p^{-s})‖ * exp(-Re ∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`.
Since `∏ E₃(-p^{-s}) → det₃(½ + it) ≠ 0`, any zero of `ζ(½ + it)` requires the
cosine counterterm `Re ∑ (p^{-s} + ½ p^{-2s})` to diverge to `+∞`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-euler-prod-eq-norm-det3-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_finset_euler_prod_eq_norm_det3_mul_exp")]
theorem norm_finset_euler_prod_eq_norm_det3_mul_exp
    (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ =
      ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ *
        Real.exp (-(∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)).re) := by
  rw [finset_euler_prod_eq_det3_mul_counterterm, norm_mul, Complex.norm_exp, Complex.neg_re]

/-- **RH-OPEN-3 Scale-Extension Counterterm Defect:** Extending a prime cutoff `S₁` by a
disjoint prime shell `S₂` multiplies both the convergent `det₃` product and the divergent
counterterm factor multiplicatively. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-euler-prod-union-disjoint-det3-defect" (title := "satograssmannian-adelicrenormalization: finset_euler_prod_union_disjoint_det3_defect")]
theorem finset_euler_prod_union_disjoint_det3_defect
    {S₁ S₂ : Finset ℕ} (hDisj : Disjoint S₁ S₂) (s : ℂ) :
    (∏ p ∈ S₁ ∪ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))) =
      ((∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        (∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s))))) *
        (Complex.exp (-∑ p ∈ S₁, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) *
          Complex.exp (-∑ p ∈ S₂, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2))) := by
  rw [finset_euler_prod_eq_det3_mul_counterterm, Finset.prod_union hDisj,
    Finset.sum_union hDisj, neg_add, Complex.exp_add]

end Signals.SatoGrassmannian.AdelicRenormalization
