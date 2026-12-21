module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Complex.Log
public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Tactic
public import Signals.SatoGrassmannian.CarlemanWeierstrass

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

/-- **RH-OPEN-3 Finite-Cutoff Critical-Line Nonvanishing:** For any finite set of integers
`p ≥ 2` and any `s : ℂ` with `Re(s) > 0`, every prime factor satisfies `‖-p^{-s}‖ < 1`, so
the truncated `det₃` Euler product never vanishes. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-ne-zero-of-re-pos" (title := "satograssmannian-adelicrenormalization: finset_det3_ne_zero_of_re_pos")]
theorem finset_det3_ne_zero_of_re_pos
    (S : Finset ℕ) (hGe2 : ∀ p ∈ S, 2 ≤ p) {s : ℂ} (hs : 0 < s.re) :
    (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) ≠ 0 := by
  refine Finset.prod_ne_zero_iff.mpr fun p hp => ?_
  apply weierstrassE3_ne_zero_of_norm_lt_one
  rw [norm_neg]
  have hp_pos : (0 : ℝ) < (p : ℝ) := by exact_mod_cast (by have := hGe2 p hp; omega : 0 < p)
  have hp_gt1 : (1 : ℝ) < (p : ℝ) := by exact_mod_cast (by have := hGe2 p hp; omega : 1 < p)
  have hcast : ((p : ℂ) ^ (-s)) = (((p : ℝ) : ℂ) ^ (-s)) := by simp
  rw [hcast, Complex.norm_cpow_eq_rpow_re_of_pos hp_pos, Complex.neg_re]
  exact Real.rpow_lt_one_of_one_lt_of_neg hp_gt1 (by linarith)

/-- **RH-OPEN-3 Finite-Cutoff Euler Product Nonvanishing:** Combining
`finset_euler_prod_eq_det3_mul_counterterm` with `finset_det3_ne_zero_of_re_pos`, no finite
prime cutoff can vanish for `Re(s) > 0` (in particular on the critical line `Re(s) = 1/2`),
proving formally that zeros of `ζ(1/2 + it)` can only emerge in the global `X → ∞` limit. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-euler-prod-ne-zero-of-re-pos" (title := "satograssmannian-adelicrenormalization: finset_euler_prod_ne_zero_of_re_pos")]
theorem finset_euler_prod_ne_zero_of_re_pos
    (S : Finset ℕ) (hGe2 : ∀ p ∈ S, 2 ≤ p) {s : ℂ} (hs : 0 < s.re) :
    (∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))) ≠ 0 := by
  rw [finset_euler_prod_eq_det3_mul_counterterm]
  exact mul_ne_zero (finset_det3_ne_zero_of_re_pos S hGe2 hs) (Complex.exp_ne_zero _)

/-- **Exact Bridge to `CarlemanWeierstrass`:** `weierstrassE3 z` equals the general
order-3 Weierstrass–Carleman factor `CarlemanWeierstrass.weierstrassFactor 3 z` on `ℂ`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse3-eq-weierstrassfactor-three" (title := "satograssmannian-adelicrenormalization: weierstrassE3_eq_weierstrassFactor_three")]
theorem weierstrassE3_eq_weierstrassFactor_three (z : ℂ) :
    weierstrassE3 z = Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor 3 z := by
  unfold weierstrassE3
    Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor
    Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassPoly
  have hIco : Finset.Ico 1 3 = {1, 2} := by decide
  rw [hIco, Complex.exp_eq_exp_ℂ]
  simp only [Finset.sum_pair (by decide : (1 : ℕ) ≠ 2), smul_eq_mul]
  congr 2
  ring

/-- **Unified Critical-Line `det₃` Renormalization Bridge (`RH-OPEN-3`):**
For every `t : ℝ` on the critical line `s = 1/2 + it`, this theorem combines:
1. Global `X → ∞` absolute convergence and nonvanishing of the `det₃` prime product
   (`CarlemanWeierstrass.det3_eulerPrimes_critical_line`), and
2. Exact finite-cutoff counterterm factorization for every `S : Finset ℕ` in terms of
   the exact same `weierstrassFactor 3` factors. -/
@[blueprint "the:satograssmannian-adelicrenormalization-det3-critical-line-global-and-finite-bridge" (title := "satograssmannian-adelicrenormalization: det3_critical_line_global_and_finite_bridge")]
theorem det3_critical_line_global_and_finite_bridge (t : ℝ) :
    let s : ℂ := (1 / 2 : ℂ) + (t : ℂ) * Complex.I
    let lam : Nat.Primes → ℂ := fun p => -(((p : ℕ) : ℂ) ^ (-s))
    Multipliable (fun p : Nat.Primes =>
        Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor 3 (lam p)) ∧
      Signals.SatoGrassmannian.CarlemanWeierstrass.detKDiag 3 lam ≠ 0 ∧
      (∀ S : Finset ℕ,
        (∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))) =
          (∏ p ∈ S, Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor 3
              (-((p : ℂ) ^ (-s)))) *
            Complex.exp (-∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2))) := by
  intro s lam
  obtain ⟨hMult, hNe⟩ := Signals.SatoGrassmannian.CarlemanWeierstrass.det3_eulerPrimes_critical_line t
  refine ⟨hMult, hNe, fun S => ?_⟩
  rw [finset_euler_prod_eq_det3_mul_counterterm]
  congr 1
  exact Finset.prod_congr rfl fun p _ => weierstrassE3_eq_weierstrassFactor_three _

/-! ### Cycle 9: Exact Order-2 vs. Order-3 Weierstrass–Carleman Bridge -/

/-- Order-2 Weierstrass–Carleman primary factor `E₂(z) = (1 + z) exp(-z)`. -/
@[blueprint "def:satograssmannian-adelicrenormalization-weierstrasse2" (title := "satograssmannian-adelicrenormalization: weierstrassE2")]
noncomputable def weierstrassE2 (z : ℂ) : ℂ :=
  ((1 : ℂ) + z) * Complex.exp (-z)

/-- Exact identity `weierstrassE2 z = CarlemanWeierstrass.weierstrassFactor 2 z`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse2-eq-weierstrassfactor-two" (title := "satograssmannian-adelicrenormalization: weierstrassE2_eq_weierstrassFactor_two")]
theorem weierstrassE2_eq_weierstrassFactor_two (z : ℂ) :
    weierstrassE2 z = Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor 2 z := by
  unfold weierstrassE2
    Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor
    Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassPoly
  have hIco : Finset.Ico 1 2 = {1} := by decide
  rw [hIco, Complex.exp_eq_exp_ℂ]
  simp only [Finset.sum_singleton, smul_eq_mul]
  congr 2
  ring

/-- Single-factor step relation `E₃(z) = E₂(z) · exp(½ z²)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse3-eq-weierstrasse2-mul-exp" (title := "satograssmannian-adelicrenormalization: weierstrassE3_eq_weierstrassE2_mul_exp")]
theorem weierstrassE3_eq_weierstrassE2_mul_exp (z : ℂ) :
    weierstrassE3 z = weierstrassE2 z * Complex.exp ((1 / 2 : ℂ) * z ^ 2) := by
  unfold weierstrassE3 weierstrassE2
  rw [mul_assoc, ← Complex.exp_add]

/-- Finite-cutoff product relation connecting `det₃` and `det₂`:
`∏_{p ∈ S} E₃(-p^{-s}) = (∏_{p ∈ S} E₂(-p^{-s})) · exp(½ ∑_{p ∈ S} p^{-2s})`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-eq-det2-mul-exp-sq" (title := "satograssmannian-adelicrenormalization: finset_det3_eq_det2_mul_exp_sq")]
theorem finset_det3_eq_det2_mul_exp_sq (S : Finset ℕ) (s : ℂ) :
    (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (∑ p ∈ S, (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2) := by
  have hterm : ∀ p ∈ S,
      weierstrassE3 (-((p : ℂ) ^ (-s))) =
        weierstrassE2 (-((p : ℂ) ^ (-s))) *
          Complex.exp ((1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2) := by
    intro p _
    have h := weierstrassE3_eq_weierstrassE2_mul_exp (-((p : ℂ) ^ (-s)))
    have hsq : (-((p : ℂ) ^ (-s))) ^ 2 = ((p : ℂ) ^ (-s)) ^ 2 := by ring
    rwa [hsq] at h
  rw [Finset.prod_congr rfl hterm, Finset.prod_mul_distrib, ← Complex.exp_sum]

/-! ### Cycle 10: Critical-Line Modulus Ratio & Prime-Shell Multiplicativity -/

/-- Exact modulus ratio between order-3 and order-2 Weierstrass–Carleman factors:
`‖E₃(z)‖ = ‖E₂(z)‖ · exp(Re(z²) / 2)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-weierstrasse3-eq-norm-e2-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE3_eq_norm_E2_mul_exp")]
theorem norm_weierstrassE3_eq_norm_E2_mul_exp (z : ℂ) :
    ‖weierstrassE3 z‖ = ‖weierstrassE2 z‖ * Real.exp (((1 / 2 : ℂ) * z ^ 2).re) := by
  rw [weierstrassE3_eq_weierstrassE2_mul_exp, norm_mul, Complex.norm_exp]

/-- Exact modulus factorization of a disjoint prime-shell extension `S₁ ∪ S₂`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-euler-prod-union-disjoint" (title := "satograssmannian-adelicrenormalization: norm_finset_euler_prod_union_disjoint")]
theorem norm_finset_euler_prod_union_disjoint
    {S₁ S₂ : Finset ℕ} (hDisj : Disjoint S₁ S₂) (s : ℂ) :
    ‖∏ p ∈ S₁ ∪ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ =
      ‖∏ p ∈ S₁, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ *
        ‖∏ p ∈ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ := by
  rw [Finset.prod_union hDisj, norm_mul]

/-- Exact nested-cutoff factorization `S₁ ⊆ S₂`: extending `S₁` to `S₂` multiplies
both `det₃` and the counterterm exponential by the exact shell `S₂ \ S₁`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-euler-prod-subset-factor" (title := "satograssmannian-adelicrenormalization: finset_euler_prod_subset_factor")]
theorem finset_euler_prod_subset_factor
    {S₁ S₂ : Finset ℕ} (hSub : S₁ ⊆ S₂) (s : ℂ) :
    (∏ p ∈ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))) =
      ((∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        (∏ p ∈ S₂ \ S₁, weierstrassE3 (-((p : ℂ) ^ (-s))))) *
        (Complex.exp (-∑ p ∈ S₁, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) *
          Complex.exp (-∑ p ∈ S₂ \ S₁, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2))) := by
  have hunion : S₁ ∪ (S₂ \ S₁) = S₂ := Finset.union_sdiff_of_subset hSub
  have h := finset_euler_prod_union_disjoint_det3_defect
    (S₁ := S₁) (S₂ := S₂ \ S₁) disjoint_sdiff_self_right s
  rwa [hunion] at h

/-! ### Cycle 24: `det₁` / `det₂` / `det₃` Weierstrass–Carleman Hierarchy -/

/-- Order-1 (unregularized) Weierstrass elementary factor `E₁(z) = 1 + z`. -/
@[blueprint "def:satograssmannian-adelicrenormalization-weierstrasse1" (title := "satograssmannian-adelicrenormalization: weierstrassE1")]
def weierstrassE1 (z : ℂ) : ℂ := (1 : ℂ) + z

/-- Exact bridge `E₁(z) = CarlemanWeierstrass.weierstrassFactor 1 z`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse1-eq-weierstrassfactor-one" (title := "satograssmannian-adelicrenormalization: weierstrassE1_eq_weierstrassFactor_one")]
theorem weierstrassE1_eq_weierstrassFactor_one (z : ℂ) :
    weierstrassE1 z = Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor 1 z := by
  unfold weierstrassE1
    Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassFactor
    Signals.SatoGrassmannian.CarlemanWeierstrass.weierstrassPoly
  have hIco : Finset.Ico 1 1 = ∅ := by decide
  rw [hIco]
  simp

/-- Exact order-1 to order-2 identity: `E₂(z) = E₁(z) · exp(-z)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse2-eq-weierstrasse1-mul-exp" (title := "satograssmannian-adelicrenormalization: weierstrassE2_eq_weierstrassE1_mul_exp")]
theorem weierstrassE2_eq_weierstrassE1_mul_exp (z : ℂ) :
    weierstrassE2 z = weierstrassE1 z * Complex.exp (-z) := by
  unfold weierstrassE2 weierstrassE1
  rfl

/-- Exact finite-cutoff `det₂` to `det₁` factorization:
`∏_{p ∈ S} E₂(-p^{-s}) = (∏_{p ∈ S} E₁(-p^{-s})) · exp(∑_{p ∈ S} p^{-s})`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det2-eq-det1-mul-exp" (title := "satograssmannian-adelicrenormalization: finset_det2_eq_det1_mul_exp")]
theorem finset_det2_eq_det1_mul_exp (S : Finset ℕ) (s : ℂ) :
    (∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (∑ p ∈ S, (p : ℂ) ^ (-s)) := by
  have hterm : ∀ p ∈ S,
      weierstrassE2 (-((p : ℂ) ^ (-s))) =
        weierstrassE1 (-((p : ℂ) ^ (-s))) * Complex.exp ((p : ℂ) ^ (-s)) := by
    intro p _
    have h := weierstrassE2_eq_weierstrassE1_mul_exp (-((p : ℂ) ^ (-s)))
    simpa using h
  rw [Finset.prod_congr rfl hterm, Finset.prod_mul_distrib, ← Complex.exp_sum]

/-- Exact finite-cutoff `det₃` to `det₁` factorization:
`∏_{p ∈ S} E₃(-p^{-s}) = (∏_{p ∈ S} E₁(-p^{-s})) · exp(∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-eq-det1-mul-exp" (title := "satograssmannian-adelicrenormalization: finset_det3_eq_det1_mul_exp")]
theorem finset_det3_eq_det1_mul_exp (S : Finset ℕ) (s : ℂ) :
    (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) := by
  rw [finset_det3_eq_det2_mul_exp_sq, finset_det2_eq_det1_mul_exp, mul_assoc,
    ← Complex.exp_add, ← Finset.sum_add_distrib]

/-! ### Cycle 25: Open-Unit-Disk Nonvanishing & `‖E₂‖/‖E₁‖` Modulus Ratio -/

/-- Exact modulus ratio between order-2 and order-1 Weierstrass–Carleman factors:
`‖E₂(z)‖ = ‖E₁(z)‖ · exp(-Re(z))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-weierstrasse2-eq-norm-e1-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE2_eq_norm_E1_mul_exp")]
theorem norm_weierstrassE2_eq_norm_E1_mul_exp (z : ℂ) :
    ‖weierstrassE2 z‖ = ‖weierstrassE1 z‖ * Real.exp (-z.re) := by
  rw [weierstrassE2_eq_weierstrassE1_mul_exp, norm_mul, Complex.norm_exp, Complex.neg_re]

/-- Nonvanishing of `E₁(z) = 1 + z` on the open unit disk `‖z‖ < 1`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse1-ne-zero-of-norm-lt-one" (title := "satograssmannian-adelicrenormalization: weierstrassE1_ne_zero_of_norm_lt_one")]
theorem weierstrassE1_ne_zero_of_norm_lt_one {z : ℂ} (hz : ‖z‖ < 1) :
    weierstrassE1 z ≠ 0 := by
  intro h0
  unfold weierstrassE1 at h0
  have heq : z = -1 := eq_neg_of_add_eq_zero_right h0
  rw [heq, norm_neg, norm_one] at hz
  linarith

/-- Nonvanishing of `E₂(z)` on the open unit disk `‖z‖ < 1`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse2-ne-zero-of-norm-lt-one" (title := "satograssmannian-adelicrenormalization: weierstrassE2_ne_zero_of_norm_lt_one")]
theorem weierstrassE2_ne_zero_of_norm_lt_one {z : ℂ} (hz : ‖z‖ < 1) :
    weierstrassE2 z ≠ 0 := by
  rw [weierstrassE2_eq_weierstrassE1_mul_exp]
  exact mul_ne_zero (weierstrassE1_ne_zero_of_norm_lt_one hz) (Complex.exp_ne_zero _)

/-- Direct modulus ratio between order-3 and order-1 Weierstrass–Carleman factors:
`‖E₃(z)‖ = ‖E₁(z)‖ · exp(-Re(z) + Re(z²) / 2)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-weierstrasse3-eq-norm-e1-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE3_eq_norm_E1_mul_exp")]
theorem norm_weierstrassE3_eq_norm_E1_mul_exp (z : ℂ) :
    ‖weierstrassE3 z‖ = ‖weierstrassE1 z‖ * Real.exp (-z.re + ((1 / 2 : ℂ) * z ^ 2).re) := by
  rw [norm_weierstrassE3_eq_norm_E2_mul_exp, norm_weierstrassE2_eq_norm_E1_mul_exp,
    mul_assoc, ← Real.exp_add]

/-! ### Cycle 26: Finite-Cutoff `det₂` Nonvanishing & Product Modulus Laws -/

/-- Exact modulus relation between finite `det₃` and `det₂` products:
`‖∏_{p ∈ S} E₃(-p^{-s})‖ = ‖∏_{p ∈ S} E₂(-p^{-s})‖ · exp(Re(½ ∑_{p ∈ S} p^{-2s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det3-eq-norm-det2-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_finset_det3_eq_norm_det2_mul_exp")]
theorem norm_finset_det3_eq_norm_det2_mul_exp (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ =
      ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ *
        Real.exp ((∑ p ∈ S, (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2).re) := by
  rw [finset_det3_eq_det2_mul_exp_sq, norm_mul, Complex.norm_exp]

/-- Exact modulus factorization between finite Euler product and `det₂` counterterm:
`‖∏_{p ∈ S} (1 - p^{-s})‖ = ‖∏_{p ∈ S} E₂(-p^{-s})‖ · exp(-Re(∑_{p ∈ S} p^{-s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-euler-prod-eq-norm-det2-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_finset_euler_prod_eq_norm_det2_mul_exp")]
theorem norm_finset_euler_prod_eq_norm_det2_mul_exp (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ =
      ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ *
        Real.exp (-(∑ p ∈ S, (p : ℂ) ^ (-s)).re) := by
  have h := finset_det2_eq_det1_mul_exp S s
  have heq : (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))) =
      ∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s)) := by
    refine Finset.prod_congr rfl fun p _ => ?_
    unfold weierstrassE1
    ring
  rw [heq] at h
  have hinv : (∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))) =
      (∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (-∑ p ∈ S, (p : ℂ) ^ (-s)) := by
    rw [h, mul_assoc, ← Complex.exp_add, add_neg_cancel, Complex.exp_zero, mul_one]
  rw [hinv, norm_mul, Complex.norm_exp, Complex.neg_re]

/-- Nonvanishing of every finite-cutoff `det₂` product for `Re(s) > 0`
(assuming all `p ∈ S` satisfy `2 ≤ p`). -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det2-ne-zero-of-re-pos" (title := "satograssmannian-adelicrenormalization: finset_det2_ne_zero_of_re_pos")]
theorem finset_det2_ne_zero_of_re_pos (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    (∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))) ≠ 0 := by
  rw [Finset.prod_ne_zero_iff]
  intro p hp
  have hp_nat : 2 ≤ p := hS p hp
  have hp2 : (2 : ℝ) ≤ (p : ℝ) := by exact_mod_cast hp_nat
  have hnorm : ‖-((p : ℂ) ^ (-s))‖ < 1 := by
    rw [norm_neg, Complex.norm_natCast_cpow_of_pos (by omega : 0 < p), Complex.neg_re]
    exact Real.rpow_lt_one_of_one_lt_of_neg (by linarith) (by linarith)
  exact weierstrassE2_ne_zero_of_norm_lt_one hnorm

/-! ### Cycle 27: Inverse `det₁` / `det₂` / `det₃` Finite-Cutoff Identities -/

/-- Exact identification of the finite-cutoff `det₁` product with the Euler product:
`∏_{p ∈ S} E₁(-p^{-s}) = ∏_{p ∈ S} (1 - p^{-s})`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det1-eq-euler-prod" (title := "satograssmannian-adelicrenormalization: finset_det1_eq_euler_prod")]
theorem finset_det1_eq_euler_prod (S : Finset ℕ) (s : ℂ) :
    (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))) =
      ∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s)) := by
  refine Finset.prod_congr rfl fun p _ => ?_
  unfold weierstrassE1
  ring

/-- Inverse `det₃` to `det₂` factorization:
`∏_{p ∈ S} E₂(-p^{-s}) = (∏_{p ∈ S} E₃(-p^{-s})) · exp(-½ ∑_{p ∈ S} p^{-2s})`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det2-eq-det3-mul-neg-sq" (title := "satograssmannian-adelicrenormalization: finset_det2_eq_det3_mul_neg_sq")]
theorem finset_det2_eq_det3_mul_neg_sq (S : Finset ℕ) (s : ℂ) :
    (∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (-∑ p ∈ S, (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2) := by
  rw [finset_det3_eq_det2_mul_exp_sq, mul_assoc, ← Complex.exp_add, add_neg_cancel,
    Complex.exp_zero, mul_one]

/-- Combined inverse `det₃` to `det₁` factorization:
`∏_{p ∈ S} E₁(-p^{-s}) = (∏_{p ∈ S} E₃(-p^{-s})) · exp(-∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det1-eq-det3-mul-counterterm" (title := "satograssmannian-adelicrenormalization: finset_det1_eq_det3_mul_counterterm")]
theorem finset_det1_eq_det3_mul_counterterm (S : Finset ℕ) (s : ℂ) :
    (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (-∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) := by
  rw [finset_det1_eq_euler_prod, finset_euler_prod_eq_det3_mul_counterterm]

/-! ### Cycle 43: Finite-Cutoff `det₁` Nonvanishing & Direct Modulus Ratios -/

/-- Nonvanishing of every finite-cutoff `det₁` product for `Re(s) > 0`
(assuming all `p ∈ S` satisfy `2 ≤ p`). -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det1-ne-zero-of-re-pos" (title := "satograssmannian-adelicrenormalization: finset_det1_ne_zero_of_re_pos")]
theorem finset_det1_ne_zero_of_re_pos (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))) ≠ 0 := by
  rw [finset_det1_eq_euler_prod]
  exact finset_euler_prod_ne_zero_of_re_pos S hS hs

/-- Exact modulus ratio between finite `det₂` and `det₁` products:
`‖∏_{p ∈ S} E₂(-p^{-s})‖ = ‖∏_{p ∈ S} E₁(-p^{-s})‖ · exp(Re(∑_{p ∈ S} p^{-s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det2-eq-norm-det1-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_finset_det2_eq_norm_det1_mul_exp")]
theorem norm_finset_det2_eq_norm_det1_mul_exp (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ =
      ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ *
        Real.exp ((∑ p ∈ S, (p : ℂ) ^ (-s)).re) := by
  rw [finset_det2_eq_det1_mul_exp, norm_mul, Complex.norm_exp]

/-- Direct modulus ratio between finite `det₃` and `det₁` products:
`‖∏_{p ∈ S} E₃(-p^{-s})‖ = ‖∏_{p ∈ S} E₁(-p^{-s})‖ · exp(Re(∑_{p ∈ S} (p^{-s} + ½ p^{-2s})))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det3-eq-norm-det1-mul-exp" (title := "satograssmannian-adelicrenormalization: norm_finset_det3_eq_norm_det1_mul_exp")]
theorem norm_finset_det3_eq_norm_det1_mul_exp (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ =
      ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ *
        Real.exp ((∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)).re) := by
  rw [finset_det3_eq_det1_mul_exp, norm_mul, Complex.norm_exp]

/-! ### Cycle 44: Disjoint Prime-Shell Multiplicativity for `det₁`, `det₂`, `det₃` -/

/-- Exact disjoint prime-shell multiplicativity of `det₁`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det1-union-disjoint" (title := "satograssmannian-adelicrenormalization: finset_det1_union_disjoint")]
theorem finset_det1_union_disjoint {S₁ S₂ : Finset ℕ} (hDisj : Disjoint S₁ S₂) (s : ℂ) :
    (∏ p ∈ S₁ ∪ S₂, weierstrassE1 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S₁, weierstrassE1 (-((p : ℂ) ^ (-s)))) *
        (∏ p ∈ S₂, weierstrassE1 (-((p : ℂ) ^ (-s)))) :=
  Finset.prod_union hDisj

/-- Exact disjoint prime-shell multiplicativity of `det₂`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det2-union-disjoint" (title := "satograssmannian-adelicrenormalization: finset_det2_union_disjoint")]
theorem finset_det2_union_disjoint {S₁ S₂ : Finset ℕ} (hDisj : Disjoint S₁ S₂) (s : ℂ) :
    (∏ p ∈ S₁ ∪ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))) *
        (∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))) :=
  Finset.prod_union hDisj

/-- Exact disjoint prime-shell multiplicativity of `det₃`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-union-disjoint" (title := "satograssmannian-adelicrenormalization: finset_det3_union_disjoint")]
theorem finset_det3_union_disjoint {S₁ S₂ : Finset ℕ} (hDisj : Disjoint S₁ S₂) (s : ℂ) :
    (∏ p ∈ S₁ ∪ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        (∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))) :=
  Finset.prod_union hDisj

/-! ### Cycle 45: Nested-Cutoff `S₁ ⊆ S₂` `det₂`/`det₃` Shell Factorizations -/

/-- Exact nested-cutoff factorization of `det₂` over `S₁ ⊆ S₂`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det2-subset-factor" (title := "satograssmannian-adelicrenormalization: finset_det2_subset_factor")]
theorem finset_det2_subset_factor {S₁ S₂ : Finset ℕ} (hSub : S₁ ⊆ S₂) (s : ℂ) :
    (∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))) *
        (∏ p ∈ S₂ \ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))) := by
  have hunion : S₁ ∪ (S₂ \ S₁) = S₂ := Finset.union_sdiff_of_subset hSub
  have h := finset_det2_union_disjoint (S₁ := S₁) (S₂ := S₂ \ S₁) disjoint_sdiff_self_right s
  rwa [hunion] at h

/-- Exact nested-cutoff factorization of `det₃` over `S₁ ⊆ S₂`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-subset-factor" (title := "satograssmannian-adelicrenormalization: finset_det3_subset_factor")]
theorem finset_det3_subset_factor {S₁ S₂ : Finset ℕ} (hSub : S₁ ⊆ S₂) (s : ℂ) :
    (∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        (∏ p ∈ S₂ \ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) := by
  have hunion : S₁ ∪ (S₂ \ S₁) = S₂ := Finset.union_sdiff_of_subset hSub
  have h := finset_det3_union_disjoint (S₁ := S₁) (S₂ := S₂ \ S₁) disjoint_sdiff_self_right s
  rwa [hunion] at h

/-- Exact shell quotient formula for `det₃` on `Re(s) > 0`:
`det₃(S₂ \ S₁) = det₃(S₂) / det₃(S₁)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-sdiff-eq-div" (title := "satograssmannian-adelicrenormalization: finset_det3_sdiff_eq_div")]
theorem finset_det3_sdiff_eq_div {S₁ S₂ : Finset ℕ} (hSub : S₁ ⊆ S₂)
    (hS₁ : ∀ p ∈ S₁, 2 ≤ p) {s : ℂ} (hs : 0 < s.re) :
    (∏ p ∈ S₂ \ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) =
      (∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))) /
        (∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) := by
  have hne : (∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))) ≠ 0 :=
    finset_det3_ne_zero_of_re_pos S₁ hS₁ hs
  rw [eq_div_iff hne, mul_comm, ← finset_det3_subset_factor hSub s]

/-! ### Cycle 46: Empty-Cutoff Normalizations & Strict Modulus Positivity -/

/-- Normalization of `det₁`, `det₂`, and `det₃` on the empty prime set. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det-empty" (title := "satograssmannian-adelicrenormalization: finset_det_empty")]
theorem finset_det_empty (s : ℂ) :
    (∏ p ∈ (∅ : Finset ℕ), weierstrassE1 (-((p : ℂ) ^ (-s)))) = 1 ∧
    (∏ p ∈ (∅ : Finset ℕ), weierstrassE2 (-((p : ℂ) ^ (-s)))) = 1 ∧
    (∏ p ∈ (∅ : Finset ℕ), weierstrassE3 (-((p : ℂ) ^ (-s)))) = 1 :=
  ⟨by simp, by simp, by simp⟩

/-- **Strict Modulus Positivity of Finite `det₁`, `det₂`, `det₃` Products on `Re(s) > 0`:** -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det-pos-of-re-pos" (title := "satograssmannian-adelicrenormalization: norm_finset_det_pos_of_re_pos")]
theorem norm_finset_det_pos_of_re_pos (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    0 < ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ ∧
    0 < ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ ∧
    0 < ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ :=
  ⟨norm_pos_iff.mpr (finset_det1_ne_zero_of_re_pos S hS hs),
   norm_pos_iff.mpr (finset_det2_ne_zero_of_re_pos S hS hs),
   norm_pos_iff.mpr (finset_det3_ne_zero_of_re_pos S hS hs)⟩

/-! ### Cycle 47: Exact Log-Modulus Counterterm Differences on `Re(s) > 0` -/

/-- Exact real log-modulus shift from `det₁` to `det₂` on `Re(s) > 0`:
`log ‖det₂(S, s)‖ - log ‖det₁(S, s)‖ = Re(∑_{p ∈ S} p^{-s})`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det2-sub-det1" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det2_sub_det1")]
theorem log_norm_finset_det2_sub_det1 (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ =
      (∑ p ∈ S, (p : ℂ) ^ (-s)).re := by
  have hpos1 := (norm_finset_det_pos_of_re_pos S hS hs).1
  rw [norm_finset_det2_eq_norm_det1_mul_exp,
    Real.log_mul (ne_of_gt hpos1) (ne_of_gt (Real.exp_pos _)), Real.log_exp]
  ring

/-- Exact real log-modulus shift from `det₂` to `det₃` on `Re(s) > 0`:
`log ‖det₃(S, s)‖ - log ‖det₂(S, s)‖ = Re(½ ∑_{p ∈ S} p^{-2s})`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det3-sub-det2" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det3_sub_det2")]
theorem log_norm_finset_det3_sub_det2 (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ =
      (∑ p ∈ S, (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2).re := by
  have hpos2 := (norm_finset_det_pos_of_re_pos S hS hs).2.1
  rw [norm_finset_det3_eq_norm_det2_mul_exp,
    Real.log_mul (ne_of_gt hpos2) (ne_of_gt (Real.exp_pos _)), Real.log_exp]
  ring

/-! ### Cycle 48: Telescoping `det₃ − det₁` Log-Modulus Counterterm Law -/

/-- Exact telescoping real log-modulus shift from `det₁` to `det₃` on `Re(s) > 0`:
`log ‖det₃(S, s)‖ - log ‖det₁(S, s)‖ = Re(∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det3-sub-det1" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det3_sub_det1")]
theorem log_norm_finset_det3_sub_det1 (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ =
      (∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)).re := by
  have h12 := log_norm_finset_det2_sub_det1 S hS hs
  have h23 := log_norm_finset_det3_sub_det2 S hS hs
  rw [Finset.sum_add_distrib, Complex.add_re]
  linarith

/-- Exact Euler-product log-modulus recovery from `det₃` and the counterterm on `Re(s) > 0`:
`log ‖∏_{p ∈ S} (1 - p^{-s})‖ = log ‖det₃(S, s)‖ - Re(∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-euler-eq-det3-sub-counterterm" (title := "satograssmannian-adelicrenormalization: log_norm_finset_euler_eq_det3_sub_counterterm")]
theorem log_norm_finset_euler_eq_det3_sub_counterterm (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ =
      Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
        (∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)).re := by
  rw [← finset_det1_eq_euler_prod]
  linarith [log_norm_finset_det3_sub_det1 S hS hs]

/-! ### Cycle 57: Quantitative Counterterm Bounds, Shell Additivity, Critical-Line Envelopes & Conjugation Symmetry -/

/-- Exact modulus of a prime-power Dirichlet term `p^{-s}` for `p ≥ 1`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-nat-cpow-neg" (title := "satograssmannian-adelicrenormalization: norm_nat_cpow_neg")]
theorem norm_nat_cpow_neg {p : ℕ} (hp : 0 < p) (s : ℂ) :
    ‖(p : ℂ) ^ (-s)‖ = (p : ℝ) ^ (-s.re) := by
  have hpr : (0 : ℝ) < (p : ℝ) := Nat.cast_pos.mpr hp
  have h := Complex.norm_cpow_eq_rpow_re_of_pos hpr (-s)
  simpa using h

/-- Exact squared modulus of `p^{-s}` for `p ≥ 1`: `‖(p^{-s})²‖ = p^{-2 Re(s)}`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-nat-cpow-neg-sq" (title := "satograssmannian-adelicrenormalization: norm_nat_cpow_neg_sq")]
theorem norm_nat_cpow_neg_sq {p : ℕ} (hp : 0 < p) (s : ℂ) :
    ‖((p : ℂ) ^ (-s)) ^ 2‖ = (p : ℝ) ^ (-(2 * s.re)) := by
  have hpr : (0 : ℝ) < (p : ℝ) := Nat.cast_pos.mpr hp
  rw [norm_pow, norm_nat_cpow_neg hp s, ← Real.rpow_natCast ((p : ℝ) ^ (-s.re)) 2,
    ← Real.rpow_mul hpr.le]
  congr 1; ring

/-- Quantitative upper bound on the real log-modulus shift from `det₁` to `det₂`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det2-sub-det1-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det2_sub_det1_le")]
theorem abs_log_norm_finset_det2_sub_det1_le (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    |Real.log ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖| ≤
      ∑ p ∈ S, (p : ℝ) ^ (-s.re) := by
  rw [log_norm_finset_det2_sub_det1 S hS hs]
  calc |(∑ p ∈ S, (p : ℂ) ^ (-s)).re|
      ≤ ‖∑ p ∈ S, (p : ℂ) ^ (-s)‖ := Complex.abs_re_le_norm _
    _ ≤ ∑ p ∈ S, ‖(p : ℂ) ^ (-s)‖ := norm_sum_le _ _
    _ = ∑ p ∈ S, (p : ℝ) ^ (-s.re) :=
        Finset.sum_congr rfl fun p hp => norm_nat_cpow_neg (by linarith [hS p hp]) s

/-- Quantitative upper bound on the real log-modulus shift from `det₂` to `det₃`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det3-sub-det2-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det3_sub_det2_le")]
theorem abs_log_norm_finset_det3_sub_det2_le (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    |Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖| ≤
      (1 / 2 : ℝ) * ∑ p ∈ S, (p : ℝ) ^ (-(2 * s.re)) := by
  rw [log_norm_finset_det3_sub_det2 S hS hs]
  calc |(∑ p ∈ S, (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2).re|
      ≤ ‖∑ p ∈ S, (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2‖ := Complex.abs_re_le_norm _
    _ ≤ ∑ p ∈ S, ‖(1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2‖ := norm_sum_le _ _
    _ = ∑ p ∈ S, (1 / 2 : ℝ) * (p : ℝ) ^ (-(2 * s.re)) := by
        refine Finset.sum_congr rfl fun p hp => ?_
        rw [norm_mul, norm_nat_cpow_neg_sq (by linarith [hS p hp]) s]
        norm_num
    _ = (1 / 2 : ℝ) * ∑ p ∈ S, (p : ℝ) ^ (-(2 * s.re)) := (Finset.mul_sum ..).symm

/-- Quantitative upper bound on the telescoping `det₃ − det₁` log-modulus shift. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det3-sub-det1-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det3_sub_det1_le")]
theorem abs_log_norm_finset_det3_sub_det1_le (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    |Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖| ≤
      (∑ p ∈ S, (p : ℝ) ^ (-s.re)) + (1 / 2 : ℝ) * ∑ p ∈ S, (p : ℝ) ^ (-(2 * s.re)) := by
  have h12 := abs_log_norm_finset_det2_sub_det1_le S hS hs
  have h23 := abs_log_norm_finset_det3_sub_det2_le S hS hs
  set a := Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖
  set b := Real.log ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖
  set c := Real.log ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖
  have htri : |a - c| ≤ |a - b| + |b - c| := by
    have := abs_add_le (a - b) (b - c)
    simpa [sub_add_sub_cancel] using this
  linarith

/-- Quantitative upper bound on the Euler-product vs. `det₃` log-modulus counterterm defect. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-euler-sub-det3-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_euler_sub_det3_le")]
theorem abs_log_norm_finset_euler_sub_det3_le (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    |Real.log ‖∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖| ≤
      (∑ p ∈ S, (p : ℝ) ^ (-s.re)) + (1 / 2 : ℝ) * ∑ p ∈ S, (p : ℝ) ^ (-(2 * s.re)) := by
  rw [← finset_det1_eq_euler_prod, abs_sub_comm]
  exact abs_log_norm_finset_det3_sub_det1_le S hS hs

/-- Critical-line (`Re(s) = 1/2`) `det₃ − det₂` log-modulus shift bounded by the
Mertens-logarithmic harmonic sum `½ ∑_{p ∈ S} p⁻¹`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det3-sub-det2-crit-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det3_sub_det2_critical_line_le")]
theorem abs_log_norm_finset_det3_sub_det2_critical_line_le (S : Finset ℕ)
    (hS : ∀ p ∈ S, 2 ≤ p) (t : ℝ) :
    |Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖| ≤
      (1 / 2 : ℝ) * ∑ p ∈ S, (p : ℝ)⁻¹ := by
  have hs : 0 < ((1 / 2 : ℂ) + (t : ℂ) * Complex.I).re := by simp
  have hre : ((1 / 2 : ℂ) + (t : ℂ) * Complex.I).re = 1 / 2 := by simp
  have h := abs_log_norm_finset_det3_sub_det2_le S hS hs
  rw [hre] at h
  have hsum : (∑ p ∈ S, (p : ℝ) ^ (-(2 * (1 / 2 : ℝ)))) = ∑ p ∈ S, (p : ℝ)⁻¹ := by
    refine Finset.sum_congr rfl fun p _ => ?_
    norm_num
    rw [Real.rpow_neg_one]
  rwa [hsum] at h

/-- Critical-line (`Re(s) = 1/2`) `det₂ − det₁` log-modulus shift bounded by `∑_{p ∈ S} p^{-1/2}`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det2-sub-det1-crit-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det2_sub_det1_critical_line_le")]
theorem abs_log_norm_finset_det2_sub_det1_critical_line_le (S : Finset ℕ)
    (hS : ∀ p ∈ S, 2 ≤ p) (t : ℝ) :
    |Real.log ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖ -
      Real.log ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖| ≤
      ∑ p ∈ S, (p : ℝ) ^ (-(1 / 2 : ℝ)) := by
  have hs : 0 < ((1 / 2 : ℂ) + (t : ℂ) * Complex.I).re := by simp
  have hre : ((1 / 2 : ℂ) + (t : ℂ) * Complex.I).re = 1 / 2 := by simp
  have h := abs_log_norm_finset_det2_sub_det1_le S hS hs
  rwa [hre] at h

/-- Disjoint-union additivity of `log ‖det₃(S, s)‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det3-union-disjoint" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det3_union_disjoint")]
theorem log_norm_finset_det3_union_disjoint {S₁ S₂ : Finset ℕ}
    (hDisj : Disjoint S₁ S₂) (hS₁ : ∀ p ∈ S₁, 2 ≤ p) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₁ ∪ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ =
      Real.log ‖∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ +
        Real.log ‖∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ := by
  have hpos1 := (norm_finset_det_pos_of_re_pos S₁ hS₁ hs).2.2
  have hpos2 := (norm_finset_det_pos_of_re_pos S₂ hS₂ hs).2.2
  rw [finset_det3_union_disjoint hDisj s, norm_mul,
    Real.log_mul (ne_of_gt hpos1) (ne_of_gt hpos2)]

/-- Nested-cutoff shell difference identity for `log ‖det₃(S, s)‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det3-sdiff-eq-sub" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det3_sdiff_eq_sub")]
theorem log_norm_finset_det3_sdiff_eq_sub {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₂ \ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ =
      Real.log ‖∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ := by
  have h := log_norm_finset_det3_union_disjoint
    (S₁ := S₁) (S₂ := S₂ \ S₁) disjoint_sdiff_self_right
    (fun p hp => hS₂ p (hSub hp))
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) hs
  rw [Finset.union_sdiff_of_subset hSub] at h
  linarith

/-- Global modulus envelope for `E₁(z) = 1 + z`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-e1-le" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE1_le")]
theorem norm_weierstrassE1_le (z : ℂ) : ‖weierstrassE1 z‖ ≤ 1 + ‖z‖ := by
  unfold weierstrassE1
  simpa using norm_add_le (1 : ℂ) z

/-- Global modulus envelope for `E₂(z) = (1 + z) exp(-z)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-e2-le" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE2_le")]
theorem norm_weierstrassE2_le (z : ℂ) :
    ‖weierstrassE2 z‖ ≤ (1 + ‖z‖) * Real.exp ‖z‖ := by
  rw [norm_weierstrassE2_eq_norm_E1_mul_exp]
  refine mul_le_mul (norm_weierstrassE1_le z) ?_ (Real.exp_pos _).le (by positivity)
  apply Real.exp_le_exp.mpr
  calc (-z).re ≤ |(-z).re| := le_abs_self _
    _ ≤ ‖-z‖ := Complex.abs_re_le_norm _
    _ = ‖z‖ := norm_neg z

/-- Global modulus envelope for `E₃(z) = (1 + z) exp(-z + z²/2)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-e3-le" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE3_le")]
theorem norm_weierstrassE3_le (z : ℂ) :
    ‖weierstrassE3 z‖ ≤ (1 + ‖z‖) * Real.exp (‖z‖ + (1 / 2 : ℝ) * ‖z‖ ^ 2) := by
  rw [norm_weierstrassE3_eq_norm_E1_mul_exp]
  refine mul_le_mul (norm_weierstrassE1_le z) ?_ (Real.exp_pos _).le (by positivity)
  apply Real.exp_le_exp.mpr
  calc (-z + (1 / 2 : ℂ) * z ^ 2).re
      ≤ |(-z + (1 / 2 : ℂ) * z ^ 2).re| := le_abs_self _
    _ ≤ ‖-z + (1 / 2 : ℂ) * z ^ 2‖ := Complex.abs_re_le_norm _
    _ ≤ ‖-z‖ + ‖(1 / 2 : ℂ) * z ^ 2‖ := norm_add_le _ _
    _ = ‖z‖ + (1 / 2 : ℝ) * ‖z‖ ^ 2 := by
        rw [norm_neg, norm_mul, norm_pow]; norm_num

/-- Finite-cutoff product envelope bound for `det₃(S, s)` on any finite set `S` of integers `≥ 2`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det3-le-envelope" (title := "satograssmannian-adelicrenormalization: norm_finset_det3_le_prod_envelope")]
theorem norm_finset_det3_le_prod_envelope (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p) (s : ℂ) :
    ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ ≤
      ∏ p ∈ S, (1 + (p : ℝ) ^ (-s.re)) *
        Real.exp ((p : ℝ) ^ (-s.re) + (1 / 2 : ℝ) * (p : ℝ) ^ (-(2 * s.re))) := by
  rw [norm_prod]
  induction S using Finset.induction_on with
  | empty => simp
  | insert p T hpT ih =>
    rw [Finset.prod_insert hpT, Finset.prod_insert hpT]
    have hp_mem : p ∈ insert p T := Finset.mem_insert_self p T
    have hp_pos : 0 < p := by linarith [hS p hp_mem]
    have hstep := norm_weierstrassE3_le (-((p : ℂ) ^ (-s)))
    rw [norm_neg, norm_nat_cpow_neg hp_pos s] at hstep
    have hsq : ((p : ℝ) ^ (-s.re)) ^ 2 = (p : ℝ) ^ (-(2 * s.re)) := by
      have hpr : (0 : ℝ) < (p : ℝ) := Nat.cast_pos.mpr hp_pos
      rw [← Real.rpow_natCast ((p : ℝ) ^ (-s.re)) 2, ← Real.rpow_mul hpr.le]
      congr 1; ring
    rw [hsq] at hstep
    exact mul_le_mul hstep (ih fun q hq => hS q (Finset.mem_insert_of_mem hq))
      (Finset.prod_nonneg fun _ _ => norm_nonneg _) (by positivity)

/-- Complex conjugation equivariance of `weierstrassE1`, `weierstrassE2`, and `weierstrassE3`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrass-conj" (title := "satograssmannian-adelicrenormalization: weierstrassE_conj")]
theorem weierstrassE_conj (z : ℂ) :
    starRingEnd ℂ (weierstrassE1 z) = weierstrassE1 (starRingEnd ℂ z) ∧
    starRingEnd ℂ (weierstrassE2 z) = weierstrassE2 (starRingEnd ℂ z) ∧
    starRingEnd ℂ (weierstrassE3 z) = weierstrassE3 (starRingEnd ℂ z) := by
  refine ⟨?_, ?_, ?_⟩
  · unfold weierstrassE1; simp
  · unfold weierstrassE2
    rw [map_mul, map_add, map_one, ← Complex.exp_conj, map_neg]
  · unfold weierstrassE3
    rw [map_mul, map_add, map_one, ← Complex.exp_conj, map_add, map_neg, map_mul, map_pow]
    simp [map_ofNat]

/-! ### Cycle 62: Finite-Cutoff `det₁`/`det₂`/`det₃` Conjugation Equivariance & Modulus Invariance -/

private lemma conj_nat_cpow_neg (p : ℕ) (s : ℂ) :
    starRingEnd ℂ ((p : ℂ) ^ (-s)) = (p : ℂ) ^ (-(starRingEnd ℂ s)) := by
  by_cases hp : p = 0
  · subst hp
    by_cases hs : s = 0
    · simp [hs]
    · simp [hs]
  · have hpr : (0 : ℝ) < (p : ℝ) := Nat.cast_pos.mpr (Nat.pos_of_ne_zero hp)
    rw [show (p : ℂ) = ((p : ℝ) : ℂ) by norm_cast,
      Complex.cpow_def_of_ne_zero (Complex.ofReal_ne_zero.mpr hpr.ne'),
      Complex.cpow_def_of_ne_zero (Complex.ofReal_ne_zero.mpr hpr.ne'),
      ← Complex.exp_conj, map_mul, map_neg, ← Complex.ofReal_log hpr.le,
      Complex.conj_ofReal]

/-- Complex conjugation equivariance of finite-cutoff `det₁(S, s)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det1-conj" (title := "satograssmannian-adelicrenormalization: finset_det1_conj")]
theorem finset_det1_conj (S : Finset ℕ) (s : ℂ) :
    starRingEnd ℂ (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))) =
      ∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-(starRingEnd ℂ s)))) := by
  rw [map_prod]
  refine Finset.prod_congr rfl fun p _ => ?_
  rw [(weierstrassE_conj _).1, map_neg, conj_nat_cpow_neg]

/-- Complex conjugation equivariance of finite-cutoff `det₂(S, s)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det2-conj" (title := "satograssmannian-adelicrenormalization: finset_det2_conj")]
theorem finset_det2_conj (S : Finset ℕ) (s : ℂ) :
    starRingEnd ℂ (∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))) =
      ∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-(starRingEnd ℂ s)))) := by
  rw [map_prod]
  refine Finset.prod_congr rfl fun p _ => ?_
  rw [(weierstrassE_conj _).2.1, map_neg, conj_nat_cpow_neg]

/-- Complex conjugation equivariance of finite-cutoff `det₃(S, s)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-conj" (title := "satograssmannian-adelicrenormalization: finset_det3_conj")]
theorem finset_det3_conj (S : Finset ℕ) (s : ℂ) :
    starRingEnd ℂ (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) =
      ∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-(starRingEnd ℂ s)))) := by
  rw [map_prod]
  refine Finset.prod_congr rfl fun p _ => ?_
  rw [(weierstrassE_conj _).2.2, map_neg, conj_nat_cpow_neg]

/-- Modulus conjugation invariance of finite-cutoff `det₃(S, s)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det3-conj" (title := "satograssmannian-adelicrenormalization: norm_finset_det3_conj")]
theorem norm_finset_det3_conj (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-(starRingEnd ℂ s))))‖ =
      ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ := by
  rw [← finset_det3_conj, Complex.norm_conj]

/-! ### Cycle 63: Real-Axis Reality & Euler-Product Log-Modulus Shell Laws on `Re(s) > 0` -/

/-- For real `s`, the finite-cutoff `det₃(S, s)` product is purely real (`Im = 0`). -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-im-zero-of-real" (title := "satograssmannian-adelicrenormalization: finset_det3_im_eq_zero_of_real")]
theorem finset_det3_im_eq_zero_of_real (S : Finset ℕ) {s : ℂ} (him : s.im = 0) :
    (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))).im = 0 := by
  have hconj : starRingEnd ℂ s = s := Complex.ext rfl (by simp [him])
  have h := finset_det3_conj S s
  rw [hconj] at h
  exact Complex.conj_eq_iff_im.mp h

/-- Disjoint-union additivity of `log ‖∏_{p ∈ S} (1 - p^{-s})‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-euler-union-disjoint" (title := "satograssmannian-adelicrenormalization: log_norm_finset_euler_union_disjoint")]
theorem log_norm_finset_euler_union_disjoint {S₁ S₂ : Finset ℕ}
    (hDisj : Disjoint S₁ S₂) (hS₁ : ∀ p ∈ S₁, 2 ≤ p) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₁ ∪ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ =
      Real.log ‖∏ p ∈ S₁, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ +
        Real.log ‖∏ p ∈ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ := by
  have hpos1 : 0 < ‖∏ p ∈ S₁, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ :=
    norm_pos_iff.mpr (finset_euler_prod_ne_zero_of_re_pos S₁ hS₁ hs)
  have hpos2 : 0 < ‖∏ p ∈ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ :=
    norm_pos_iff.mpr (finset_euler_prod_ne_zero_of_re_pos S₂ hS₂ hs)
  rw [norm_finset_euler_prod_union_disjoint hDisj s,
    Real.log_mul (ne_of_gt hpos1) (ne_of_gt hpos2)]

/-- Nested-cutoff shell difference identity for `log ‖∏_{p ∈ S} (1 - p^{-s})‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-euler-sdiff-eq-sub" (title := "satograssmannian-adelicrenormalization: log_norm_finset_euler_sdiff_eq_sub")]
theorem log_norm_finset_euler_sdiff_eq_sub {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₂ \ S₁, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ =
      Real.log ‖∏ p ∈ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ -
        Real.log ‖∏ p ∈ S₁, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ := by
  have h := log_norm_finset_euler_union_disjoint
    (S₁ := S₁) (S₂ := S₂ \ S₁) disjoint_sdiff_self_right
    (fun p hp => hS₂ p (hSub hp))
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) hs
  rw [Finset.union_sdiff_of_subset hSub] at h
  linarith

/-- Quantitative shell counterterm defect bound between nested cutoffs `S₁ ⊆ S₂`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-euler-sdiff-sub-det3-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_euler_sdiff_sub_det3_le")]
theorem abs_log_norm_finset_euler_sdiff_sub_det3_le {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    |(Real.log ‖∏ p ∈ S₂, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ -
        Real.log ‖∏ p ∈ S₁, ((1 : ℂ) - (p : ℂ) ^ (-s))‖) -
      (Real.log ‖∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))‖)| ≤
      (∑ p ∈ S₂ \ S₁, (p : ℝ) ^ (-s.re)) +
        (1 / 2 : ℝ) * ∑ p ∈ S₂ \ S₁, (p : ℝ) ^ (-(2 * s.re)) := by
  rw [← log_norm_finset_euler_sdiff_eq_sub hSub hS₂ hs,
    ← log_norm_finset_det3_sdiff_eq_sub hSub hS₂ hs]
  exact abs_log_norm_finset_euler_sub_det3_le (S₂ \ S₁)
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) hs

/-! ### Cycle 73: Finite-Cutoff `det₁`/`det₂` Modulus Conjugation Invariance -/

/-- Modulus conjugation invariance of finite-cutoff `det₁(S, s)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det1-conj" (title := "satograssmannian-adelicrenormalization: norm_finset_det1_conj")]
theorem norm_finset_det1_conj (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-(starRingEnd ℂ s))))‖ =
      ‖∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ := by
  rw [← finset_det1_conj, Complex.norm_conj]

/-- Modulus conjugation invariance of finite-cutoff `det₂(S, s)`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-finset-det2-conj" (title := "satograssmannian-adelicrenormalization: norm_finset_det2_conj")]
theorem norm_finset_det2_conj (S : Finset ℕ) (s : ℂ) :
    ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-(starRingEnd ℂ s))))‖ =
      ‖∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ := by
  rw [← finset_det2_conj, Complex.norm_conj]

/-! ### Cycle 74: Real-Axis Reality of Finite-Cutoff `det₁` and `det₂` -/

/-- For real `s`, the finite-cutoff `det₁(S, s)` product is purely real (`Im = 0`). -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det1-im-zero-of-real" (title := "satograssmannian-adelicrenormalization: finset_det1_im_eq_zero_of_real")]
theorem finset_det1_im_eq_zero_of_real (S : Finset ℕ) {s : ℂ} (him : s.im = 0) :
    (∏ p ∈ S, weierstrassE1 (-((p : ℂ) ^ (-s)))).im = 0 := by
  have hconj : starRingEnd ℂ s = s := Complex.ext rfl (by simp [him])
  have h := finset_det1_conj S s
  rw [hconj] at h
  exact Complex.conj_eq_iff_im.mp h

/-- For real `s`, the finite-cutoff `det₂(S, s)` product is purely real (`Im = 0`). -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det2-im-zero-of-real" (title := "satograssmannian-adelicrenormalization: finset_det2_im_eq_zero_of_real")]
theorem finset_det2_im_eq_zero_of_real (S : Finset ℕ) {s : ℂ} (him : s.im = 0) :
    (∏ p ∈ S, weierstrassE2 (-((p : ℂ) ^ (-s)))).im = 0 := by
  have hconj : starRingEnd ℂ s = s := Complex.ext rfl (by simp [him])
  have h := finset_det2_conj S s
  rw [hconj] at h
  exact Complex.conj_eq_iff_im.mp h

/-! ### Cycle 75: Log-Modulus Shell Laws for Finite-Cutoff `det₁` on `Re(s) > 0` -/

/-- Disjoint-union additivity of `log ‖det₁(S, s)‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det1-union-disjoint" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det1_union_disjoint")]
theorem log_norm_finset_det1_union_disjoint {S₁ S₂ : Finset ℕ}
    (hDisj : Disjoint S₁ S₂) (hS₁ : ∀ p ∈ S₁, 2 ≤ p) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₁ ∪ S₂, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ =
      Real.log ‖∏ p ∈ S₁, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ +
        Real.log ‖∏ p ∈ S₂, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ := by
  have hpos1 : 0 < ‖∏ p ∈ S₁, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ :=
    norm_pos_iff.mpr (finset_det1_ne_zero_of_re_pos S₁ hS₁ hs)
  have hpos2 : 0 < ‖∏ p ∈ S₂, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ :=
    norm_pos_iff.mpr (finset_det1_ne_zero_of_re_pos S₂ hS₂ hs)
  rw [finset_det1_union_disjoint hDisj s, norm_mul,
    Real.log_mul (ne_of_gt hpos1) (ne_of_gt hpos2)]

/-- Nested-cutoff shell difference identity for `log ‖det₁(S, s)‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det1-sdiff-eq-sub" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det1_sdiff_eq_sub")]
theorem log_norm_finset_det1_sdiff_eq_sub {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₂ \ S₁, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ =
      Real.log ‖∏ p ∈ S₂, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ := by
  have h := log_norm_finset_det1_union_disjoint
    (S₁ := S₁) (S₂ := S₂ \ S₁) disjoint_sdiff_self_right
    (fun p hp => hS₂ p (hSub hp))
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) hs
  rw [Finset.union_sdiff_of_subset hSub] at h
  linarith

/-! ### Cycle 76: Log-Modulus Shell Laws for Finite-Cutoff `det₂` on `Re(s) > 0` -/

/-- Disjoint-union additivity of `log ‖det₂(S, s)‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det2-union-disjoint" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det2_union_disjoint")]
theorem log_norm_finset_det2_union_disjoint {S₁ S₂ : Finset ℕ}
    (hDisj : Disjoint S₁ S₂) (hS₁ : ∀ p ∈ S₁, 2 ≤ p) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₁ ∪ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ =
      Real.log ‖∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ +
        Real.log ‖∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ := by
  have hpos1 : 0 < ‖∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ :=
    norm_pos_iff.mpr (finset_det2_ne_zero_of_re_pos S₁ hS₁ hs)
  have hpos2 : 0 < ‖∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ :=
    norm_pos_iff.mpr (finset_det2_ne_zero_of_re_pos S₂ hS₂ hs)
  rw [finset_det2_union_disjoint hDisj s, norm_mul,
    Real.log_mul (ne_of_gt hpos1) (ne_of_gt hpos2)]

/-- Nested-cutoff shell difference identity for `log ‖det₂(S, s)‖` on `Re(s) > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-det2-sdiff-eq-sub" (title := "satograssmannian-adelicrenormalization: log_norm_finset_det2_sdiff_eq_sub")]
theorem log_norm_finset_det2_sdiff_eq_sub {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    Real.log ‖∏ p ∈ S₂ \ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ =
      Real.log ‖∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ := by
  have h := log_norm_finset_det2_union_disjoint
    (S₁ := S₁) (S₂ := S₂ \ S₁) disjoint_sdiff_self_right
    (fun p hp => hS₂ p (hSub hp))
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) hs
  rw [Finset.union_sdiff_of_subset hSub] at h
  linarith

/-! ### Cycle 77: Shell Counterterm Defect Bound (`det₂` vs `det₁`) -/

/-- Quantitative nested-cutoff shell counterterm shift bound between `det₂` and `det₁`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det2-sdiff-sub-det1-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det2_sdiff_sub_det1_le")]
theorem abs_log_norm_finset_det2_sdiff_sub_det1_le {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    |(Real.log ‖∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))‖) -
      (Real.log ‖∏ p ∈ S₂, weierstrassE1 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE1 (-((p : ℂ) ^ (-s)))‖)| ≤
      ∑ p ∈ S₂ \ S₁, (p : ℝ) ^ (-s.re) := by
  rw [← log_norm_finset_det2_sdiff_eq_sub hSub hS₂ hs,
    ← log_norm_finset_det1_sdiff_eq_sub hSub hS₂ hs]
  exact abs_log_norm_finset_det2_sub_det1_le (S₂ \ S₁)
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) hs

/-! ### Cycle 78: Shell Counterterm Defect Bound (`det₃` vs `det₂`) -/

/-- Quantitative nested-cutoff shell counterterm shift bound between `det₃` and `det₂`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det3-sdiff-sub-det2-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det3_sdiff_sub_det2_le")]
theorem abs_log_norm_finset_det3_sdiff_sub_det2_le {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p)
    {s : ℂ} (hs : 0 < s.re) :
    |(Real.log ‖∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-s)))‖) -
      (Real.log ‖∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-s)))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-s)))‖)| ≤
      (1 / 2 : ℝ) * ∑ p ∈ S₂ \ S₁, (p : ℝ) ^ (-(2 * s.re)) := by
  rw [← log_norm_finset_det3_sdiff_eq_sub hSub hS₂ hs,
    ← log_norm_finset_det2_sdiff_eq_sub hSub hS₂ hs]
  exact abs_log_norm_finset_det3_sub_det2_le (S₂ \ S₁)
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) hs

/-! ### Cycle 79: Critical-Line Shell Counterterm Bound (`det₃` vs `det₂`) -/

/-- Critical-line specialization (`s = 1/2 + i t`) of the `det₃` vs `det₂` shell shift
bound, isolating the harmonic Mertens tail `(1/2) ∑_{p ∈ S₂ \ S₁} p⁻¹`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-abs-log-norm-det3-sdiff-sub-det2-crit-le" (title := "satograssmannian-adelicrenormalization: abs_log_norm_finset_det3_sdiff_sub_det2_critical_line_le")]
theorem abs_log_norm_finset_det3_sdiff_sub_det2_critical_line_le {S₁ S₂ : Finset ℕ}
    (hSub : S₁ ⊆ S₂) (hS₂ : ∀ p ∈ S₂, 2 ≤ p) (t : ℝ) :
    |(Real.log ‖∏ p ∈ S₂, weierstrassE3 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE3 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖) -
      (Real.log ‖∏ p ∈ S₂, weierstrassE2 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖ -
        Real.log ‖∏ p ∈ S₁, weierstrassE2 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖)| ≤
      (1 / 2 : ℝ) * ∑ p ∈ S₂ \ S₁, (p : ℝ)⁻¹ := by
  have hs : 0 < (((1 / 2 : ℂ) + (t : ℂ) * Complex.I)).re := by norm_num
  rw [← log_norm_finset_det3_sdiff_eq_sub hSub hS₂ hs,
    ← log_norm_finset_det2_sdiff_eq_sub hSub hS₂ hs]
  exact abs_log_norm_finset_det3_sub_det2_critical_line_le (S₂ \ S₁)
    (fun p hp => hS₂ p (Finset.sdiff_subset hp)) t

/-! ### Track C (Stage C1): Local Taylor Remainder Bounds on `E₂ - 1`, `E₃ - 1` & Real-Axis Positivity -/

/-- Local Taylor remainder bound for `E₂(z) - 1`:
`‖E₂(z) - 1‖ ≤ (1/2) ‖z‖² exp(‖z‖)` for every `z : ℂ`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-weierstrasse2-sub-one-le" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE2_sub_one_le")]
theorem norm_weierstrassE2_sub_one_le (z : ℂ) :
    ‖weierstrassE2 z - 1‖ ≤ (1 / 2 : ℝ) * ‖z‖ ^ 2 * Real.exp ‖z‖ := by
  have h1 : weierstrassE2 z - 1 = CarlemanWeierstrass.weierstrassRemainder 2 z := by
    rw [weierstrassE2_eq_weierstrassFactor_two]
    rfl
  rw [h1]
  have hrem := CarlemanWeierstrass.norm_weierstrassRemainder_le (A := ℂ) (by simp) (k := 2)
    (by norm_num) z
  have hexp : CarlemanWeierstrass.weierstrassExpBound 2 ‖z‖ = ‖z‖ := by
    unfold CarlemanWeierstrass.weierstrassExpBound
    have hIco : Finset.Ico 1 2 = {1} := by decide
    rw [hIco]
    simp
  rw [hexp] at hrem
  simpa using hrem

/-- Local Taylor remainder bound for `E₃(z) - 1`:
`‖E₃(z) - 1‖ ≤ (1/3) ‖z‖³ exp(‖z‖ + (1/2) ‖z‖²)` for every `z : ℂ`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-weierstrasse3-sub-one-le" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE3_sub_one_le")]
theorem norm_weierstrassE3_sub_one_le (z : ℂ) :
    ‖weierstrassE3 z - 1‖ ≤
      (1 / 3 : ℝ) * ‖z‖ ^ 3 * Real.exp (‖z‖ + (1 / 2 : ℝ) * ‖z‖ ^ 2) := by
  have h1 : weierstrassE3 z - 1 = CarlemanWeierstrass.weierstrassRemainder 3 z := by
    rw [weierstrassE3_eq_weierstrassFactor_three]
    rfl
  rw [h1]
  have hrem := CarlemanWeierstrass.norm_weierstrassRemainder_le (A := ℂ) (by simp) (k := 3)
    (by norm_num) z
  have hexp : CarlemanWeierstrass.weierstrassExpBound 3 ‖z‖ = ‖z‖ + (1 / 2 : ℝ) * ‖z‖ ^ 2 := by
    unfold CarlemanWeierstrass.weierstrassExpBound
    have hIco : Finset.Ico 1 3 = {1, 2} := by decide
    rw [hIco, Finset.sum_pair (by decide : (1 : ℕ) ≠ 2)]
    norm_num
    ring
  rw [hexp] at hrem
  simpa using hrem

/-- Uniform unit-disk cubic remainder bound for `E₃(z) - 1`:
for `‖z‖ ≤ 1`, `‖E₃(z) - 1‖ ≤ (1/3) exp(3/2) ‖z‖³`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-norm-weierstrasse3-sub-one-le-unit-disk" (title := "satograssmannian-adelicrenormalization: norm_weierstrassE3_sub_one_le_on_unit_disk")]
theorem norm_weierstrassE3_sub_one_le_on_unit_disk {z : ℂ} (hz : ‖z‖ ≤ 1) :
    ‖weierstrassE3 z - 1‖ ≤ ((1 / 3 : ℝ) * Real.exp (3 / 2 : ℝ)) * ‖z‖ ^ 3 := by
  have h := norm_weierstrassE3_sub_one_le z
  have harg : ‖z‖ + (1 / 2 : ℝ) * ‖z‖ ^ 2 ≤ 3 / 2 := by
    have hsq : ‖z‖ ^ 2 ≤ 1 := by nlinarith [norm_nonneg z]
    linarith
  have hexp : Real.exp (‖z‖ + (1 / 2 : ℝ) * ‖z‖ ^ 2) ≤ Real.exp (3 / 2 : ℝ) :=
    Real.exp_le_exp.mpr harg
  have hcoeff : 0 ≤ (1 / 3 : ℝ) * ‖z‖ ^ 3 := by positivity
  calc ‖weierstrassE3 z - 1‖
      ≤ (1 / 3 : ℝ) * ‖z‖ ^ 3 * Real.exp (‖z‖ + (1 / 2 : ℝ) * ‖z‖ ^ 2) := h
    _ ≤ (1 / 3 : ℝ) * ‖z‖ ^ 3 * Real.exp (3 / 2 : ℝ) :=
        mul_le_mul_of_nonneg_left hexp hcoeff
    _ = ((1 / 3 : ℝ) * Real.exp (3 / 2 : ℝ)) * ‖z‖ ^ 3 := by ring

/-- Real-axis strict positivity of `E₁(-p^{-σ}) = 1 - p^{-σ}` for `p ≥ 2` and real `σ > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse1-re-pos-of-real" (title := "satograssmannian-adelicrenormalization: weierstrassE1_re_pos_of_real")]
theorem weierstrassE1_re_pos_of_real {p : ℕ} (hp : 2 ≤ p) {σ : ℝ} (hσ : 0 < σ) :
    0 < (weierstrassE1 (-((p : ℂ) ^ (-(σ : ℂ))))).re := by
  unfold weierstrassE1
  have hp0 : (0 : ℝ) < (p : ℝ) := by exact_mod_cast (by omega : 0 < p)
  have hcpow : ((p : ℂ) ^ (-(σ : ℂ))) = (((p : ℝ) ^ (-σ) : ℝ) : ℂ) := by
    rw [← Complex.ofReal_natCast, ← Complex.ofReal_neg, Complex.ofReal_cpow hp0.le]
  rw [hcpow]
  simp only [Complex.add_re, Complex.one_re, Complex.neg_re, Complex.ofReal_re]
  have hp1 : (1 : ℝ) < (p : ℝ) := by exact_mod_cast (by omega : 1 < p)
  have hlt : (p : ℝ) ^ (-σ) < 1 := Real.rpow_lt_one_of_one_lt_of_neg hp1 (neg_lt_zero.mpr hσ)
  linarith

/-- Real-axis strict positivity of `E₂(-p^{-σ})` for `p ≥ 2` and real `σ > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse2-re-pos-of-real" (title := "satograssmannian-adelicrenormalization: weierstrassE2_re_pos_of_real")]
theorem weierstrassE2_re_pos_of_real {p : ℕ} (hp : 2 ≤ p) {σ : ℝ} (hσ : 0 < σ) :
    0 < (weierstrassE2 (-((p : ℂ) ^ (-(σ : ℂ))))).re := by
  unfold weierstrassE2
  have hp0 : (0 : ℝ) < (p : ℝ) := by exact_mod_cast (by omega : 0 < p)
  have hcpow : ((p : ℂ) ^ (-(σ : ℂ))) = (((p : ℝ) ^ (-σ) : ℝ) : ℂ) := by
    rw [← Complex.ofReal_natCast, ← Complex.ofReal_neg, Complex.ofReal_cpow hp0.le]
  rw [hcpow]
  have hexp : Complex.exp (- -(((p : ℝ) ^ (-σ) : ℝ) : ℂ)) =
      ((Real.exp ((p : ℝ) ^ (-σ)) : ℝ) : ℂ) := by
    rw [neg_neg, Complex.ofReal_exp]
  rw [hexp]
  have hmul :
      ((1 : ℂ) + -(((p : ℝ) ^ (-σ) : ℝ) : ℂ)) * ((Real.exp ((p : ℝ) ^ (-σ)) : ℝ) : ℂ) =
      (((1 - (p : ℝ) ^ (-σ)) * Real.exp ((p : ℝ) ^ (-σ)) : ℝ) : ℂ) := by
    push_cast; ring
  rw [hmul, Complex.ofReal_re]
  have hp1 : (1 : ℝ) < (p : ℝ) := by exact_mod_cast (by omega : 1 < p)
  have hlt : (p : ℝ) ^ (-σ) < 1 := Real.rpow_lt_one_of_one_lt_of_neg hp1 (neg_lt_zero.mpr hσ)
  exact mul_pos (by linarith) (Real.exp_pos _)

/-- Real-axis strict positivity of `E₃(-p^{-σ})` for `p ≥ 2` and real `σ > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-weierstrasse3-re-pos-of-real" (title := "satograssmannian-adelicrenormalization: weierstrassE3_re_pos_of_real")]
theorem weierstrassE3_re_pos_of_real {p : ℕ} (hp : 2 ≤ p) {σ : ℝ} (hσ : 0 < σ) :
    0 < (weierstrassE3 (-((p : ℂ) ^ (-(σ : ℂ))))).re := by
  unfold weierstrassE3
  have hp0 : (0 : ℝ) < (p : ℝ) := by exact_mod_cast (by omega : 0 < p)
  have hcpow : ((p : ℂ) ^ (-(σ : ℂ))) = (((p : ℝ) ^ (-σ) : ℝ) : ℂ) := by
    rw [← Complex.ofReal_natCast, ← Complex.ofReal_neg, Complex.ofReal_cpow hp0.le]
  rw [hcpow]
  have hexp :
      Complex.exp (- -(((p : ℝ) ^ (-σ) : ℝ) : ℂ) +
        (1 / 2 : ℂ) * (-(((p : ℝ) ^ (-σ) : ℝ) : ℂ)) ^ 2) =
      ((Real.exp ((p : ℝ) ^ (-σ) + (1 / 2 : ℝ) * ((p : ℝ) ^ (-σ)) ^ 2) : ℝ) : ℂ) := by
    rw [Complex.ofReal_exp]
    congr 1
    push_cast
    ring
  rw [hexp]
  have hmul :
      ((1 : ℂ) + -(((p : ℝ) ^ (-σ) : ℝ) : ℂ)) *
        ((Real.exp ((p : ℝ) ^ (-σ) + (1 / 2 : ℝ) * ((p : ℝ) ^ (-σ)) ^ 2) : ℝ) : ℂ) =
      (((1 - (p : ℝ) ^ (-σ)) *
        Real.exp ((p : ℝ) ^ (-σ) + (1 / 2 : ℝ) * ((p : ℝ) ^ (-σ)) ^ 2) : ℝ) : ℂ) := by
    push_cast; ring
  rw [hmul, Complex.ofReal_re]
  have hp1 : (1 : ℝ) < (p : ℝ) := by exact_mod_cast (by omega : 1 < p)
  have hlt : (p : ℝ) ^ (-σ) < 1 := Real.rpow_lt_one_of_one_lt_of_neg hp1 (neg_lt_zero.mpr hσ)
  exact mul_pos (by linarith) (Real.exp_pos _)

/-- Real-axis strict positivity of finite-cutoff `det₃(S, σ)` for real `σ > 0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-finset-det3-re-pos-of-real" (title := "satograssmannian-adelicrenormalization: finset_det3_re_pos_of_real")]
theorem finset_det3_re_pos_of_real (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p)
    {σ : ℝ} (hσ : 0 < σ) :
    0 < (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-(σ : ℂ))))).re := by
  induction S using Finset.induction_on with
  | empty => simp
  | @insert a s ha ih =>
      rw [Finset.prod_insert ha, Complex.mul_re]
      have ha_im : (weierstrassE3 (-((a : ℂ) ^ (-(σ : ℂ))))).im = 0 := by
        have h := finset_det3_im_eq_zero_of_real {a} (s := (σ : ℂ)) (by simp)
        simpa using h
      have hs_im : (∏ p ∈ s, weierstrassE3 (-((p : ℂ) ^ (-(σ : ℂ))))).im = 0 :=
        finset_det3_im_eq_zero_of_real s (s := (σ : ℂ)) (by simp)
      rw [ha_im, hs_im, mul_zero, sub_zero]
      exact mul_pos (weierstrassE3_re_pos_of_real (hS a (Finset.mem_insert_self a s)) hσ)
        (ih fun p hp => hS p (Finset.mem_insert_of_mem hp))

/-! ### Track C (Stage C2): Unconditional Infinite-Product Convergence & Nonvanishing of `det₃` on `Re(s) > 1/3` -/

/-- Prime-supported diagonal eigenvalue sequence `λ_n(s) = -p^{-s}` if `n = p` is prime,
and `0` otherwise. -/
@[blueprint "def:satograssmannian-adelicrenormalization-adelicprimeeigenval" (title := "satograssmannian-adelicrenormalization: adelicPrimeEigenval")]
noncomputable def adelicPrimeEigenval (s : ℂ) (n : ℕ) : ℂ :=
  if Nat.Prime n then -((n : ℂ) ^ (-s)) else 0

/-- **Schatten `ℓ^k` Summability of Prime Eigenvalues on `Re(s) > 1/k`:**
For any `k ≥ 1` and `s : ℂ` with `1 / k < s.re`, `∑_{n : ℕ} ‖adelicPrimeEigenval s n‖^k < ∞`.
In particular, `k = 3` covers the entire critical line `Re(s) = 1/2`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-summable-norm-adelicprimeeigenval-pow" (title := "satograssmannian-adelicrenormalization: summable_norm_adelicPrimeEigenval_pow")]
theorem summable_norm_adelicPrimeEigenval_pow {k : ℕ} (hk : 1 ≤ k) {s : ℂ}
    (hs : (1 : ℝ) / (k : ℝ) < s.re) :
    Summable (fun n : ℕ => ‖adelicPrimeEigenval s n‖ ^ k) := by
  have hkpos : (0 : ℝ) < (k : ℝ) := by exact_mod_cast (by omega : 0 < k)
  have hks_gt_one : (1 : ℝ) < (k : ℝ) * s.re := by
    have := (div_lt_iff₀ hkpos).mp hs
    linarith
  have hdom : Summable (fun n : ℕ => ((n : ℝ) ^ ((k : ℝ) * s.re))⁻¹) :=
    Real.summable_nat_rpow_inv.mpr hks_gt_one
  refine Summable.of_nonneg_of_le (fun n => by positivity) (fun n => ?_) hdom
  unfold adelicPrimeEigenval
  split_ifs with hp
  · have hpos : (0 : ℝ) < (n : ℝ) := by exact_mod_cast hp.pos
    rw [norm_neg, norm_nat_cpow_neg hp.pos s, ← Real.rpow_natCast, ← Real.rpow_mul hpos.le]
    have hexp : (-s.re) * (k : ℝ) = -((k : ℝ) * s.re) := by ring
    rw [hexp, Real.rpow_neg hpos.le]
  · rw [norm_zero, zero_pow (by omega)]
    exact inv_nonneg.mpr (Real.rpow_nonneg (Nat.cast_nonneg n) _)

/-- **Unconditional `det₃` Infinite-Product Convergence & Nonvanishing on `Re(s) > 1/3`:**
Covering the entire critical line `Re(s) = 1/2`, the order-3 Carleman product
`∏' n, E₃(adelicPrimeEigenval s n)` converges unconditionally and is strictly nonzero. -/
@[blueprint "the:satograssmannian-adelicrenormalization-det3-adelic-multipliable-ne-zero" (title := "satograssmannian-adelicrenormalization: det3_adelic_multipliable_and_ne_zero_of_re_gt_one_third")]
theorem det3_adelic_multipliable_and_ne_zero_of_re_gt_one_third {s : ℂ}
    (hs : (1 : ℝ) / 3 < s.re) :
    Multipliable (fun n : ℕ => weierstrassE3 (adelicPrimeEigenval s n)) ∧
      (∏' n : ℕ, weierstrassE3 (adelicPrimeEigenval s n)) ≠ 0 := by
  have hsum : Summable (fun n : ℕ => ‖adelicPrimeEigenval s n‖ ^ 3) :=
    summable_norm_adelicPrimeEigenval_pow (k := 3) (by norm_num) (by simpa using hs)
  have heq : (fun n : ℕ => weierstrassE3 (adelicPrimeEigenval s n)) =
      (fun n : ℕ => CarlemanWeierstrass.weierstrassFactor 3 (adelicPrimeEigenval s n)) := by
    funext n
    exact weierstrassE3_eq_weierstrassFactor_three _
  rw [heq]
  refine ⟨CarlemanWeierstrass.multipliable_weierstrassFactor_of_lk (by norm_num) hsum, ?_⟩
  change CarlemanWeierstrass.detKDiag 3 (adelicPrimeEigenval s) ≠ 0
  rw [CarlemanWeierstrass.detKDiag_ne_zero_iff (by norm_num) hsum]
  intro n
  unfold adelicPrimeEigenval
  split_ifs with hp
  · intro hneg1
    have hnorm1 : ‖-((n : ℂ) ^ (-s))‖ = 1 := by rw [hneg1, norm_neg, norm_one]
    rw [norm_neg, norm_nat_cpow_neg hp.pos s] at hnorm1
    have h1 : (1 : ℝ) < (n : ℝ) := by exact_mod_cast hp.one_lt
    have hlt : (n : ℝ) ^ (-s.re) < 1 :=
      Real.rpow_lt_one_of_one_lt_of_neg h1 (by linarith)
    linarith
  · norm_num

/-- **Unconditional `det₂` Infinite-Product Convergence & Nonvanishing on `Re(s) > 1/2`:** -/
@[blueprint "the:satograssmannian-adelicrenormalization-det2-adelic-multipliable-ne-zero" (title := "satograssmannian-adelicrenormalization: det2_adelic_multipliable_and_ne_zero_of_re_gt_half")]
theorem det2_adelic_multipliable_and_ne_zero_of_re_gt_half {s : ℂ}
    (hs : (1 : ℝ) / 2 < s.re) :
    Multipliable (fun n : ℕ => weierstrassE2 (adelicPrimeEigenval s n)) ∧
      (∏' n : ℕ, weierstrassE2 (adelicPrimeEigenval s n)) ≠ 0 := by
  have hsum : Summable (fun n : ℕ => ‖adelicPrimeEigenval s n‖ ^ 2) :=
    summable_norm_adelicPrimeEigenval_pow (k := 2) (by norm_num) (by simpa using hs)
  have heq : (fun n : ℕ => weierstrassE2 (adelicPrimeEigenval s n)) =
      (fun n : ℕ => CarlemanWeierstrass.weierstrassFactor 2 (adelicPrimeEigenval s n)) := by
    funext n
    exact weierstrassE2_eq_weierstrassFactor_two _
  rw [heq]
  refine ⟨CarlemanWeierstrass.multipliable_weierstrassFactor_of_lk (by norm_num) hsum, ?_⟩
  change CarlemanWeierstrass.detKDiag 2 (adelicPrimeEigenval s) ≠ 0
  rw [CarlemanWeierstrass.detKDiag_ne_zero_iff (by norm_num) hsum]
  intro n
  unfold adelicPrimeEigenval
  split_ifs with hp
  · intro hneg1
    have hnorm1 : ‖-((n : ℂ) ^ (-s))‖ = 1 := by rw [hneg1, norm_neg, norm_one]
    rw [norm_neg, norm_nat_cpow_neg hp.pos s] at hnorm1
    have h1 : (1 : ℝ) < (n : ℝ) := by exact_mod_cast hp.one_lt
    have hlt : (n : ℝ) ^ (-s.re) < 1 :=
      Real.rpow_lt_one_of_one_lt_of_neg h1 (by linarith)
    linarith
  · norm_num

/-- **Unconditional `det₁` (Euler Product) Convergence & Nonvanishing on `Re(s) > 1`:** -/
@[blueprint "the:satograssmannian-adelicrenormalization-det1-adelic-multipliable-ne-zero" (title := "satograssmannian-adelicrenormalization: det1_adelic_multipliable_and_ne_zero_of_re_gt_one")]
theorem det1_adelic_multipliable_and_ne_zero_of_re_gt_one {s : ℂ}
    (hs : (1 : ℝ) < s.re) :
    Multipliable (fun n : ℕ => weierstrassE1 (adelicPrimeEigenval s n)) ∧
      (∏' n : ℕ, weierstrassE1 (adelicPrimeEigenval s n)) ≠ 0 := by
  have hsum : Summable (fun n : ℕ => ‖adelicPrimeEigenval s n‖ ^ 1) :=
    summable_norm_adelicPrimeEigenval_pow (k := 1) (by norm_num) (by simpa using hs)
  have heq : (fun n : ℕ => weierstrassE1 (adelicPrimeEigenval s n)) =
      (fun n : ℕ => CarlemanWeierstrass.weierstrassFactor 1 (adelicPrimeEigenval s n)) := by
    funext n
    exact weierstrassE1_eq_weierstrassFactor_one _
  rw [heq]
  refine ⟨CarlemanWeierstrass.multipliable_weierstrassFactor_of_lk (by norm_num) hsum, ?_⟩
  change CarlemanWeierstrass.detKDiag 1 (adelicPrimeEigenval s) ≠ 0
  rw [CarlemanWeierstrass.detKDiag_ne_zero_iff (by norm_num) hsum]
  intro n
  unfold adelicPrimeEigenval
  split_ifs with hp
  · intro hneg1
    have hnorm1 : ‖-((n : ℂ) ^ (-s))‖ = 1 := by rw [hneg1, norm_neg, norm_one]
    rw [norm_neg, norm_nat_cpow_neg hp.pos s] at hnorm1
    have h1 : (1 : ℝ) < (n : ℝ) := by exact_mod_cast hp.one_lt
    have hlt : (n : ℝ) ^ (-s.re) < 1 :=
      Real.rpow_lt_one_of_one_lt_of_neg h1 (by linarith)
    linarith
  · norm_num

/-! ### Track C (Stage C3): Schatten `ℐ₁ / ℐ₂ / ℐ₃` Tail Convergence & Finite-Range `det₃` Limit -/

/-- Schatten-`ℐ_k` tail seminorm (raised to the `k`-th power) beyond integer cutoff `X`:
`∑_{n ≥ X, n prime} ‖n^{-s}‖^k`. -/
@[blueprint "def:satograssmannian-adelicrenormalization-adelicschattentailpow" (title := "satograssmannian-adelicrenormalization: adelicSchattenTailPow")]
noncomputable def adelicSchattenTailPow (k : ℕ) (X : ℕ) (s : ℂ) : ℝ :=
  (∑' n : ℕ, ‖adelicPrimeEigenval s n‖ ^ k) -
    ∑ n ∈ Finset.range X, ‖adelicPrimeEigenval s n‖ ^ k

/-- **Schatten `ℐ_k` Tail Convergence as `X → ∞` on `Re(s) > 1/k`:**
Unconditionally covers trace-class `ℐ₁` (`Re(s) > 1`), Hilbert–Schmidt `ℐ₂` (`Re(s) > 1/2`),
and Schatten `ℐ₃` (`Re(s) > 1/3`, including the entire critical line `Re(s) = 1/2`). -/
@[blueprint "the:satograssmannian-adelicrenormalization-adelicschattentailpow-tendsto-zero" (title := "satograssmannian-adelicrenormalization: adelicSchattenTailPow_tendsto_zero")]
theorem adelicSchattenTailPow_tendsto_zero {k : ℕ} (hk : 1 ≤ k) {s : ℂ}
    (hs : (1 : ℝ) / (k : ℝ) < s.re) :
    Filter.Tendsto (fun X : ℕ => adelicSchattenTailPow k X s) Filter.atTop (nhds 0) := by
  have hsum : Summable (fun n : ℕ => ‖adelicPrimeEigenval s n‖ ^ k) :=
    summable_norm_adelicPrimeEigenval_pow hk hs
  have hlim : Filter.Tendsto
      (fun X : ℕ => ∑ n ∈ Finset.range X, ‖adelicPrimeEigenval s n‖ ^ k)
      Filter.atTop (nhds (∑' n : ℕ, ‖adelicPrimeEigenval s n‖ ^ k)) :=
    hsum.hasSum.tendsto_sum_nat
  have hsub := (tendsto_const_nhds (x := ∑' n : ℕ, ‖adelicPrimeEigenval s n‖ ^ k)).sub hlim
  simpa [adelicSchattenTailPow, sub_self] using hsub

/-- **Critical-Line Schatten `ℐ₃` Tail Convergence (`Re(s) = 1/2`):** -/
@[blueprint "the:satograssmannian-adelicrenormalization-adelic-i3-critical-line-tendsto-zero" (title := "satograssmannian-adelicrenormalization: adelic_I3_tail_tendsto_zero_critical_line")]
theorem adelic_I3_tail_tendsto_zero_critical_line (t : ℝ) :
    Filter.Tendsto
      (fun X : ℕ => adelicSchattenTailPow 3 X ((1 / 2 : ℂ) + (t : ℂ) * Complex.I))
      Filter.atTop (nhds 0) :=
  adelicSchattenTailPow_tendsto_zero (k := 3) (by norm_num) (by norm_num)

/-- **Unconditional Finite-Range Convergence of `det₃` to the Global Product on `Re(s) > 1/3`:**
Along `S_X = (Finset.range X).filter Nat.Prime`,
`∏_{p ∈ S_X} E₃(-p^{-s}) → ∏' n, E₃(adelicPrimeEigenval s n) ≠ 0` as `X → ∞`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-adelic-det3-finset-range-tendsto-tprod" (title := "satograssmannian-adelicrenormalization: adelic_det3_finset_range_tendsto_tprod")]
theorem adelic_det3_finset_range_tendsto_tprod {s : ℂ} (hs : (1 : ℝ) / 3 < s.re) :
    Filter.Tendsto
      (fun X : ℕ =>
        ∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s))))
      Filter.atTop
      (nhds (∏' n : ℕ, weierstrassE3 (adelicPrimeEigenval s n))) := by
  obtain ⟨hmult, _⟩ := det3_adelic_multipliable_and_ne_zero_of_re_gt_one_third hs
  have hnat := hmult.hasProd.tendsto_prod_nat
  have heq : (fun X : ℕ =>
        ∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s)))) =
      (fun X : ℕ => ∏ n ∈ Finset.range X, weierstrassE3 (adelicPrimeEigenval s n)) := by
    funext X
    rw [Finset.prod_filter]
    refine Finset.prod_congr rfl fun n _ => ?_
    unfold adelicPrimeEigenval
    split_ifs with hp
    · rfl
    · unfold weierstrassE3; simp
  rw [heq]
  exact hnat

/-! ### Track C (Stage C4): Archimedean-Completed Counterterm Separation & Mertens Accounting -/

/-- Archimedean-completed finite-cutoff Euler product `archFactor s * ∏_{p ∈ S} (1 - p^{-s})`. -/
@[blueprint "def:satograssmannian-adelicrenormalization-completedeulerapprox" (title := "satograssmannian-adelicrenormalization: completedEulerApprox")]
noncomputable def completedEulerApprox (archFactor : ℂ → ℂ) (S : Finset ℕ) (s : ℂ) : ℂ :=
  archFactor s * ∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))

/-- **Exact Archimedean-Completed `det₃` Counterterm Factorization (`RH-OPEN-3b`):**
Separates the archimedean Gamma completion `archFactor s`, the unconditionally convergent
`ℐ₃` product `∏_{p ∈ S} E₃(-p^{-s})`, and the explicit counterterm
`exp(-∑_{p ∈ S} (p^{-s} + ½ p^{-2s}))`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-completedeulerapprox-eq-arch-det3-counterterm" (title := "satograssmannian-adelicrenormalization: completedEulerApprox_eq_arch_mul_det3_mul_counterterm")]
theorem completedEulerApprox_eq_arch_mul_det3_mul_counterterm
    (archFactor : ℂ → ℂ) (S : Finset ℕ) (s : ℂ) :
    completedEulerApprox archFactor S s =
      archFactor s *
        (∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
        Complex.exp (-∑ p ∈ S, ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) := by
  unfold completedEulerApprox
  rw [finset_euler_prod_eq_det3_mul_counterterm S s, mul_assoc]

/-- **Critical-Line Log-Modulus Split for the Completed Euler Product (`s = 1/2 + i t`):**
Isolates `log ‖archFactor s‖`, the convergent `log ‖det₃(S, s)‖`, the oscillatory linear sum,
and the quadratic Mertens harmonic counterterm bounded by `(1/2) ∑_{p ∈ S} p⁻¹`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-log-norm-completedeulerapprox-crit-split" (title := "satograssmannian-adelicrenormalization: log_norm_completedEulerApprox_critical_line_split")]
theorem log_norm_completedEulerApprox_critical_line_split
    (archFactor : ℂ → ℂ) (S : Finset ℕ) (hS : ∀ p ∈ S, 2 ≤ p) (t : ℝ)
    (harch : archFactor ((1 / 2 : ℂ) + (t : ℂ) * Complex.I) ≠ 0) :
    Real.log ‖completedEulerApprox archFactor S ((1 / 2 : ℂ) + (t : ℂ) * Complex.I)‖ =
      Real.log ‖archFactor ((1 / 2 : ℂ) + (t : ℂ) * Complex.I)‖ +
        Real.log ‖∏ p ∈ S, weierstrassE3 (-((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))))‖ -
        (∑ p ∈ S, ((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I)) +
          (1 / 2 : ℂ) * ((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))) ^ 2)).re := by
  let s : ℂ := (1 / 2 : ℂ) + (t : ℂ) * Complex.I
  have hs : 0 < s.re := by simp [s]
  have harch_pos : 0 < ‖archFactor s‖ := norm_pos_iff.mpr harch
  have heuler_pos : 0 < ‖∏ p ∈ S, ((1 : ℂ) - (p : ℂ) ^ (-s))‖ :=
    norm_pos_iff.mpr (finset_euler_prod_ne_zero_of_re_pos S hS hs)
  unfold completedEulerApprox
  rw [norm_mul, Real.log_mul (ne_of_gt harch_pos) (ne_of_gt heuler_pos),
    log_norm_finset_euler_eq_det3_sub_counterterm S hS hs]
  ring

/-! ### Stage C5 Reductions (`C5-Red.1` & `C5-Red.2`): Renormalized Counterterm Zero Criterion -/

/-- **Stage C5 Renormalized Adelic Limit Witness (`C5-Red.1`):**
Bundles an archimedean factor `archFactor`, a target completed function `xi`, and a
renormalization sequence `renorm X s` such that along `S_X = (Finset.range X).filter Nat.Prime`,
`completedEulerApprox archFactor S_X s * renorm X s → xi s` on `Re(s) > 1/3`. -/
@[blueprint "def:satograssmannian-adelicrenormalization-adelicc5renormalizedlimitwitness" (title := "satograssmannian-adelicrenormalization: AdelicC5RenormalizedLimitWitness")]
structure AdelicC5RenormalizedLimitWitness (archFactor xi : ℂ → ℂ) where
  renorm : ℕ → ℂ → ℂ
  arch_ne_zero : ∀ s : ℂ, (1 : ℝ) / 3 < s.re → archFactor s ≠ 0
  tendsto_xi : ∀ s : ℂ, (1 : ℝ) / 3 < s.re →
    Filter.Tendsto
      (fun X : ℕ => completedEulerApprox archFactor ((Finset.range X).filter Nat.Prime) s * renorm X s)
      Filter.atTop (nhds (xi s))

/-- **`C5-Red.1` (Zero Criterion via Renormalized Counterterm on `Re(s) > 1/3`):**
Because `archFactor s ≠ 0` and the global `det₃(s) = ∏' n, E₃(adelicPrimeEigenval s n)` is
unconditionally nonzero on `Re(s) > 1/3`, `xi s = 0` holds if and only if the renormalized
counterterm factor `exp(-∑_{p ∈ S_X} (p^{-s} + ½ p^{-2s})) * renorm X s` converges to `0`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-adelic-c5-zero-iff-counterterm-zero" (title := "satograssmannian-adelicrenormalization: adelic_c5_zero_iff_renormalized_counterterm_tendsto_zero")]
theorem adelic_c5_zero_iff_renormalized_counterterm_tendsto_zero
    {archFactor xi : ℂ → ℂ} (W : AdelicC5RenormalizedLimitWitness archFactor xi)
    {s : ℂ} (hs : (1 : ℝ) / 3 < s.re) :
    xi s = 0 ↔
      Filter.Tendsto
        (fun X : ℕ =>
          Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
            ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s)
        Filter.atTop (nhds 0) := by
  let D : ℂ := ∏' n : ℕ, weierstrassE3 (adelicPrimeEigenval s n)
  have hD_ne : D ≠ 0 := (det3_adelic_multipliable_and_ne_zero_of_re_gt_one_third hs).2
  have hA_ne : archFactor s ≠ 0 := W.arch_ne_zero s hs
  have hAD_ne : archFactor s * D ≠ 0 := mul_ne_zero hA_ne hD_ne
  have hdet_lim : Filter.Tendsto
      (fun X : ℕ => ∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s))))
      Filter.atTop (nhds D) :=
    adelic_det3_finset_range_tendsto_tprod hs
  have hAD_lim : Filter.Tendsto
      (fun X : ℕ => archFactor s *
        ∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s))))
      Filter.atTop (nhds (archFactor s * D)) :=
    (tendsto_const_nhds (x := archFactor s)).mul hdet_lim
  have hxi_lim := W.tendsto_xi s hs
  have hfac : ∀ X : ℕ,
      completedEulerApprox archFactor ((Finset.range X).filter Nat.Prime) s * W.renorm X s =
      (archFactor s * ∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s)))) *
      (Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
        ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s) := fun X => by
    rw [completedEulerApprox_eq_arch_mul_det3_mul_counterterm, mul_assoc]
  constructor
  · intro hxi0
    have hdiv := hxi_lim.div hAD_lim hAD_ne
    rw [hxi0, zero_div] at hdiv
    have hdet_ne : ∀ X : ℕ,
        archFactor s * ∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s))) ≠ 0 :=
      fun X => mul_ne_zero hA_ne
        (finset_det3_ne_zero_of_re_pos _ (fun p hp => (Finset.mem_filter.mp hp).2.two_le) (by linarith))
    refine hdiv.congr fun X => ?_
    simp only [Pi.div_apply]
    rw [hfac X, mul_div_cancel_left₀ _ (hdet_ne X)]
  · intro hct0
    have hprod : Filter.Tendsto
        (fun X : ℕ =>
          completedEulerApprox archFactor ((Finset.range X).filter Nat.Prime) s * W.renorm X s)
        Filter.atTop (nhds ((archFactor s * D) * 0)) := by
      simpa only [← hfac] using hAD_lim.mul hct0
    rw [mul_zero] at hprod
    exact tendsto_nhds_unique hxi_lim hprod

/-- **`C5-Red.2` (Critical-Line Counterterm Divergence `⇒` `‖completedEulerApprox‖ → 0`):**
On the critical line `s = 1/2 + i t`, if the real counterterm
`Re ∑_{p < X, p prime} (p^{-s} + ½ p^{-2s}) → +∞`, then `‖completedEulerApprox‖ → 0`
unconditionally as `X → ∞`. -/
@[blueprint "the:satograssmannian-adelicrenormalization-adelic-c5-crit-zero-of-counterterm" (title := "satograssmannian-adelicrenormalization: adelic_c5_critical_line_zero_of_counterterm_tendsto_atTop")]
theorem adelic_c5_critical_line_zero_of_counterterm_tendsto_atTop
    (archFactor : ℂ → ℂ) (t : ℝ)
    (hct : Filter.Tendsto
      (fun X : ℕ =>
        (∑ p ∈ (Finset.range X).filter Nat.Prime,
          ((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I)) +
            (1 / 2 : ℂ) * ((p : ℂ) ^ (-((1 / 2 : ℂ) + (t : ℂ) * Complex.I))) ^ 2)).re)
      Filter.atTop Filter.atTop) :
    Filter.Tendsto
      (fun X : ℕ =>
        ‖completedEulerApprox archFactor ((Finset.range X).filter Nat.Prime)
          ((1 / 2 : ℂ) + (t : ℂ) * Complex.I)‖)
      Filter.atTop (nhds 0) := by
  let s : ℂ := (1 / 2 : ℂ) + (t : ℂ) * Complex.I
  have hs : (1 : ℝ) / 3 < s.re := by simp [s]; norm_num
  have hdet_norm : Filter.Tendsto
      (fun X : ℕ => ‖∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s)))‖)
      Filter.atTop (nhds ‖∏' n : ℕ, weierstrassE3 (adelicPrimeEigenval s n)‖) :=
    (adelic_det3_finset_range_tendsto_tprod hs).norm
  have hexp_zero : Filter.Tendsto
      (fun X : ℕ => Real.exp (-(∑ p ∈ (Finset.range X).filter Nat.Prime,
        ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)).re))
      Filter.atTop (nhds 0) :=
    Real.tendsto_exp_atBot.comp (Filter.tendsto_neg_atTop_atBot.comp hct)
  have hmul : Filter.Tendsto
      (fun X : ℕ =>
        ‖archFactor s‖ *
          ‖∏ p ∈ (Finset.range X).filter Nat.Prime, weierstrassE3 (-((p : ℂ) ^ (-s)))‖ *
          Real.exp (-(∑ p ∈ (Finset.range X).filter Nat.Prime,
            ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)).re))
      Filter.atTop (nhds (‖archFactor s‖ * ‖∏' n : ℕ, weierstrassE3 (adelicPrimeEigenval s n)‖ * 0)) :=
    ((tendsto_const_nhds (x := ‖archFactor s‖)).mul hdet_norm).mul hexp_zero
  rw [mul_zero] at hmul
  refine hmul.congr fun X => ?_
  rw [completedEulerApprox_eq_arch_mul_det3_mul_counterterm, norm_mul, norm_mul,
    Complex.norm_exp, Complex.neg_re]

end Signals.SatoGrassmannian.AdelicRenormalization
