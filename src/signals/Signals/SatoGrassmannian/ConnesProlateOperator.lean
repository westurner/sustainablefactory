module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Sqrt
public import Mathlib.Tactic

@[expose] public section

/-!
# RH-ENG-4 (Tier B): Semilocal Connes–Consani–Moscovici Prolate Operator in Legendre Basis

Formalizes the exact symmetric tridiagonal matrix elements of the rescaled prolate
spheroidal operator `P_c = -∂_u((1 - u²) ∂_u) + c² u²` (`c = 2π λ²`) in the orthonormal
Legendre basis `P̂_m(u) = √(m + 1/2) P_m(u)`:
1. Exact three-term recurrence sum `α_m² + α_{m-1}² = (2m² + 2m - 1) / ((2m - 1)(2m + 3))`.
2. Strict positivity of every diagonal entry `m(m + 1) + c² ⟨P̂_m, u² P̂_m⟩ > 0` for `c ≠ 0`.
3. Decoupled even/odd symmetric tridiagonal matrix definitions for `sato_grassmannian.rs`.
-/

namespace Signals.SatoGrassmannian.ConnesProlateOperator

noncomputable section

/-- Orthonormal Legendre multiplication-by-`u` coupling coefficient
`α_m = (m + 1) / √((2m + 1)(2m + 3))`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-legendreshiftcoeff" (title := "satograssmannian-connesprolateoperator: legendreShiftCoeff")]
noncomputable def legendreShiftCoeff (m : ℕ) : ℝ :=
  ((m : ℝ) + 1) / Real.sqrt ((2 * (m : ℝ) + 1) * (2 * (m : ℝ) + 3))

/-- Exact diagonal matrix element `⟨P̂_m, u² P̂_m⟩ = (2m² + 2m - 1) / ((2m - 1)(2m + 3))`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-legendreu2diag" (title := "satograssmannian-connesprolateoperator: legendreU2Diag")]
def legendreU2Diag (m : ℕ) : ℝ :=
  (2 * (m : ℝ) ^ 2 + 2 * (m : ℝ) - 1) / ((2 * (m : ℝ) - 1) * (2 * (m : ℝ) + 3))

/-- Exact off-diagonal matrix element `⟨P̂_{m+2}, u² P̂_m⟩` in the even/odd tridiagonal blocks. -/
@[blueprint "def:satograssmannian-connesprolateoperator-legendreu2off" (title := "satograssmannian-connesprolateoperator: legendreU2Off")]
noncomputable def legendreU2Off (m : ℕ) : ℝ :=
  ((m : ℝ) + 1) * ((m : ℝ) + 2) /
    ((2 * (m : ℝ) + 3) * Real.sqrt ((2 * (m : ℝ) + 1) * (2 * (m : ℝ) + 5)))

/-- Diagonal entry of `P_c = -∂_u((1 - u²)∂_u) + c² u²` in the orthonormal Legendre basis. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatediagentry" (title := "satograssmannian-connesprolateoperator: prolateDiagEntry")]
def prolateDiagEntry (c : ℝ) (m : ℕ) : ℝ :=
  (m : ℝ) * ((m : ℝ) + 1) + c ^ 2 * legendreU2Diag m

/-- Off-diagonal entry `(k, k+1)` of the even-parity (`m = 2k`) tridiagonal block of `P_c`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateevenoffdiag" (title := "satograssmannian-connesprolateoperator: prolateEvenOffDiag")]
noncomputable def prolateEvenOffDiag (c : ℝ) (k : ℕ) : ℝ :=
  c ^ 2 * legendreU2Off (2 * k)

/-- Exact identity `α_m² + α_{m-1}² = ⟨P̂_m, u² P̂_m⟩` for all `m ≥ 1`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-legendreshiftcoeff-sq-add-prev" (title := "satograssmannian-connesprolateoperator: legendreShiftCoeff_sq_add_prev")]
theorem legendreShiftCoeff_sq_add_prev (m : ℕ) (hm : 1 ≤ m) :
    (legendreShiftCoeff m) ^ 2 + (legendreShiftCoeff (m - 1)) ^ 2 = legendreU2Diag m := by
  unfold legendreShiftCoeff legendreU2Diag
  rcases Nat.exists_eq_succ_of_ne_zero (Nat.pos_iff_ne_zero.mp hm) with ⟨k, rfl⟩
  simp only [Nat.succ_sub_one, Nat.cast_succ]
  have h1 : 0 ≤ (2 * ((k : ℝ) + 1) + 1) * (2 * ((k : ℝ) + 1) + 3) := by positivity
  have h2 : 0 ≤ (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 3) := by positivity
  rw [div_pow, div_pow, Real.sq_sqrt h1, Real.sq_sqrt h2]
  have hd1 : (2 * ((k : ℝ) + 1) + 1) * (2 * ((k : ℝ) + 1) + 3) ≠ 0 := by positivity
  have hd2 : (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 3) ≠ 0 := by positivity
  have hd3 : (2 * ((k : ℝ) + 1) - 1) * (2 * ((k : ℝ) + 1) + 3) ≠ 0 := by
    have : 0 < (2 * ((k : ℝ) + 1) - 1) * (2 * ((k : ℝ) + 1) + 3) := by nlinarith
    exact ne_of_gt this
  have h2k1 : (2 * (k : ℝ) + 1) ≠ 0 := by positivity
  have h2k3 : (2 * (k : ℝ) + 3) ≠ 0 := by positivity
  have h2k5 : (2 * (k : ℝ) + 5) ≠ 0 := by positivity
  have hrew : 2 * ((k : ℝ) + 1) - 1 = 2 * (k : ℝ) + 1 := by ring
  have hrew2 : 2 * ((k : ℝ) + 1) + 1 = 2 * (k : ℝ) + 3 := by ring
  have hrew3 : 2 * ((k : ℝ) + 1) + 3 = 2 * (k : ℝ) + 5 := by ring
  rw [hrew, hrew2, hrew3]
  field_simp [h2k1, h2k3, h2k5]
  ring

/-- Every Legendre `u²` diagonal expectation value `⟨P̂_m, u² P̂_m⟩` is strictly positive
(including `m = 0`, where `(-1)/(-3) = 1/3 > 0`). -/
@[blueprint "the:satograssmannian-connesprolateoperator-legendreu2diag-pos" (title := "satograssmannian-connesprolateoperator: legendreU2Diag_pos")]
theorem legendreU2Diag_pos (m : ℕ) : 0 < legendreU2Diag m := by
  unfold legendreU2Diag
  cases m with
  | zero =>
      norm_num
  | succ k =>
      simp only [Nat.cast_succ]
      have hnum : 0 < 2 * ((k : ℝ) + 1) ^ 2 + 2 * ((k : ℝ) + 1) - 1 := by nlinarith
      have hden : 0 < (2 * ((k : ℝ) + 1) - 1) * (2 * ((k : ℝ) + 1) + 3) := by nlinarith
      exact div_pos hnum hden

/-- For every nonzero cutoff parameter `c = 2π λ² ≠ 0`, every diagonal entry of the
Legendre-discretized Connes–Consani–Moscovici prolate operator is strictly positive. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatediagentry-pos" (title := "satograssmannian-connesprolateoperator: prolateDiagEntry_pos")]
theorem prolateDiagEntry_pos {c : ℝ} (hc : c ≠ 0) (m : ℕ) :
    0 < prolateDiagEntry c m := by
  unfold prolateDiagEntry
  have h1 : 0 ≤ (m : ℝ) * ((m : ℝ) + 1) := by positivity
  have h2 : 0 < c ^ 2 * legendreU2Diag m := mul_pos (sq_pos_of_ne_zero hc) (legendreU2Diag_pos m)
  linarith

/-- **RH-OPEN-3:** Every off-diagonal coupling `b_k = c² ⟨P̂_{2k+2}, u² P̂_{2k}⟩` of the
even-parity Connes prolate tridiagonal matrix is strictly positive for `c ≠ 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenoffdiag-pos" (title := "satograssmannian-connesprolateoperator: prolateEvenOffDiag_pos")]
theorem prolateEvenOffDiag_pos {c : ℝ} (hc : c ≠ 0) (k : ℕ) :
    0 < prolateEvenOffDiag c k := by
  unfold prolateEvenOffDiag legendreU2Off
  have hc2 : 0 < c ^ 2 := sq_pos_of_ne_zero hc
  have hnum : 0 < ((2 * k : ℕ) : ℝ) + 1 := by positivity
  have hnum2 : 0 < ((2 * k : ℕ) : ℝ) + 2 := by positivity
  have hden1 : 0 < 2 * ((2 * k : ℕ) : ℝ) + 3 := by positivity
  have hden2 : 0 < Real.sqrt ((2 * ((2 * k : ℕ) : ℝ) + 1) * (2 * ((2 * k : ℕ) : ℝ) + 5)) :=
    Real.sqrt_pos.mpr (by positivity)
  exact mul_pos hc2 (div_pos (mul_pos hnum hnum2) (mul_pos hden1 hden2))

end

end Signals.SatoGrassmannian.ConnesProlateOperator
