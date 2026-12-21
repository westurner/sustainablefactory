module

public import Architect
public import Mathlib.Analysis.InnerProductSpace.PiL2
public import Mathlib.Analysis.InnerProductSpace.Spectrum
public import Mathlib.Analysis.Normed.Lp.lpSpace
public import Mathlib.Analysis.SpecialFunctions.Sqrt
public import Mathlib.Tactic
public import Signals.SatoGrassmannian.RHGaps
public import Signals.SatoGrassmannian.RemainingGaps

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

/-- Exact factorization `α_m * α_{m+1} = ⟨P̂_{m+2}, u² P̂_m⟩` relating the bidiagonal
multiplication-by-`u` shift to the off-diagonal coupling of `u²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-legendreshiftcoeff-mul-succ" (title := "satograssmannian-connesprolateoperator: legendreShiftCoeff_mul_succ")]
theorem legendreShiftCoeff_mul_succ (m : ℕ) :
    legendreShiftCoeff m * legendreShiftCoeff (m + 1) = legendreU2Off m := by
  unfold legendreShiftCoeff legendreU2Off
  push_cast
  have h1 : 0 ≤ 2 * (m : ℝ) + 1 := by positivity
  have h3 : 0 ≤ 2 * (m : ℝ) + 3 := by positivity
  have h5 : 0 ≤ 2 * (m : ℝ) + 5 := by positivity
  have h3_ne : Real.sqrt (2 * (m : ℝ) + 3) ≠ 0 := by
    exact ne_of_gt (Real.sqrt_pos.mpr (by positivity))
  have hs1 : Real.sqrt ((2 * (m : ℝ) + 1) * (2 * (m : ℝ) + 3)) =
      Real.sqrt (2 * (m : ℝ) + 1) * Real.sqrt (2 * (m : ℝ) + 3) :=
    Real.sqrt_mul h1 _
  have hs2 : Real.sqrt ((2 * ((m : ℝ) + 1) + 1) * (2 * ((m : ℝ) + 1) + 3)) =
      Real.sqrt (2 * (m : ℝ) + 3) * Real.sqrt (2 * (m : ℝ) + 5) := by
    have : (2 * ((m : ℝ) + 1) + 1) * (2 * ((m : ℝ) + 1) + 3) =
        (2 * (m : ℝ) + 3) * (2 * (m : ℝ) + 5) := by ring
    rw [this, Real.sqrt_mul h3]
  have hs3 : Real.sqrt ((2 * (m : ℝ) + 1) * (2 * (m : ℝ) + 5)) =
      Real.sqrt (2 * (m : ℝ) + 1) * Real.sqrt (2 * (m : ℝ) + 5) :=
    Real.sqrt_mul h1 _
  have hsq3 : Real.sqrt (2 * (m : ℝ) + 3) * Real.sqrt (2 * (m : ℝ) + 3) =
      2 * (m : ℝ) + 3 := Real.mul_self_sqrt h3
  rw [hs1, hs2, hs3, div_mul_div_comm]
  congr 1
  · ring
  · calc
      Real.sqrt (2 * (m : ℝ) + 1) * Real.sqrt (2 * (m : ℝ) + 3) *
          (Real.sqrt (2 * (m : ℝ) + 3) * Real.sqrt (2 * (m : ℝ) + 5))
          = (Real.sqrt (2 * (m : ℝ) + 3) * Real.sqrt (2 * (m : ℝ) + 3)) *
              (Real.sqrt (2 * (m : ℝ) + 1) * Real.sqrt (2 * (m : ℝ) + 5)) := by ring
      _ = (2 * (m : ℝ) + 3) *
              (Real.sqrt (2 * (m : ℝ) + 1) * Real.sqrt (2 * (m : ℝ) + 5)) := by rw [hsq3]

/-- Exact finite-section quadratic form of the even-parity Legendre truncation of
`P_c = -∂_u((1 - u²) ∂_u) + c² u²` for vector `x : ℕ → ℝ` supported on `k < N`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateevenquadform" (title := "satograssmannian-connesprolateoperator: prolateEvenQuadForm")]
noncomputable def prolateEvenQuadForm (c : ℝ) (N : ℕ) (x : ℕ → ℝ) : ℝ :=
  (∑ k ∈ Finset.range N, prolateDiagEntry c (2 * k) * (x k) ^ 2) +
    2 * ∑ k ∈ Finset.range (N - 1), prolateEvenOffDiag c k * x k * x (k + 1)

/-- **Exact Gram Factorization of the Even-Parity `u²` Block:**
For every cutoff `N ≥ 1` and coefficient vector `x` with `x N = 0`, the finite-section
quadratic form of `P_c` decomposes identically into the nonnegative Legendre kinetic sum
plus `c²` times a sum of squares. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenquadform-eq-kinetic-add-gram" (title := "satograssmannian-connesprolateoperator: prolateEvenQuadForm_eq_kinetic_add_gram")]
theorem prolateEvenQuadForm_eq_kinetic_add_gram (c : ℝ) :
    ∀ (N : ℕ) (x : ℕ → ℝ), x N = 0 →
      prolateEvenQuadForm c N x =
        (∑ k ∈ Finset.range N, (2 * (k : ℝ)) * (2 * (k : ℝ) + 1) * (x k) ^ 2) +
          c ^ 2 * ∑ j ∈ Finset.range N,
            (legendreShiftCoeff (2 * j) * x j + legendreShiftCoeff (2 * j + 1) * x (j + 1)) ^ 2 := by
  intro N
  induction N with
  | zero =>
      intro x _
      simp [prolateEvenQuadForm]
  | succ n ih =>
      intro x hx
      cases n with
      | zero =>
          unfold prolateEvenQuadForm prolateDiagEntry legendreU2Diag legendreShiftCoeff
          simp [hx]
          norm_num
          rw [mul_pow, inv_pow, Real.sq_sqrt (by norm_num : (0 : ℝ) ≤ 3)]
          ring
      | succ m =>
          let x' : ℕ → ℝ := fun k => if k = m + 1 then 0 else x k
          have hx'_top : x' (m + 1) = 0 := by simp [x']
          have ih' := ih x' hx'_top
          have hdiag_split :
              ∑ k ∈ Finset.range (m + 2), prolateDiagEntry c (2 * k) * (x k) ^ 2 =
                (∑ k ∈ Finset.range (m + 1), prolateDiagEntry c (2 * k) * (x' k) ^ 2) +
                  prolateDiagEntry c (2 * (m + 1)) * (x (m + 1)) ^ 2 := by
            rw [Finset.sum_range_succ]
            congr 1
            refine Finset.sum_congr rfl fun k hk => ?_
            have hne : k ≠ m + 1 := Nat.ne_of_lt (Finset.mem_range.mp hk)
            simp [x', hne]
          have hoff_split :
              ∑ k ∈ Finset.range (m + 1), prolateEvenOffDiag c k * x k * x (k + 1) =
                (∑ k ∈ Finset.range m, prolateEvenOffDiag c k * x' k * x' (k + 1)) +
                  prolateEvenOffDiag c m * x m * x (m + 1) := by
            rw [Finset.sum_range_succ]
            congr 1
            refine Finset.sum_congr rfl fun k hk => ?_
            have hk_lt : k < m := Finset.mem_range.mp hk
            have hne1 : k ≠ m + 1 := by omega
            have hne2 : k ≠ m := by omega
            simp [x', hne1, hne2]
          have hkin_split :
              ∑ k ∈ Finset.range (m + 2), (2 * (k : ℝ)) * (2 * (k : ℝ) + 1) * (x k) ^ 2 =
                (∑ k ∈ Finset.range (m + 1), (2 * (k : ℝ)) * (2 * (k : ℝ) + 1) * (x' k) ^ 2) +
                  (2 * ((m + 1 : ℕ) : ℝ)) * (2 * ((m + 1 : ℕ) : ℝ) + 1) * (x (m + 1)) ^ 2 := by
            rw [Finset.sum_range_succ]
            congr 1
            refine Finset.sum_congr rfl fun k hk => ?_
            have hne : k ≠ m + 1 := Nat.ne_of_lt (Finset.mem_range.mp hk)
            simp [x', hne]
          have hgram_split :
              ∑ j ∈ Finset.range (m + 2),
                (legendreShiftCoeff (2 * j) * x j + legendreShiftCoeff (2 * j + 1) * x (j + 1)) ^ 2 =
                (∑ j ∈ Finset.range (m + 1),
                  (legendreShiftCoeff (2 * j) * x' j + legendreShiftCoeff (2 * j + 1) * x' (j + 1)) ^ 2) +
                (2 * legendreShiftCoeff (2 * m) * legendreShiftCoeff (2 * m + 1) * x m * x (m + 1) +
                  (legendreShiftCoeff (2 * m + 1) ^ 2 + legendreShiftCoeff (2 * (m + 1)) ^ 2) *
                    (x (m + 1)) ^ 2) := by
            rw [Finset.sum_range_succ, Finset.sum_range_succ, Finset.sum_range_succ]
            have hprefix :
                ∑ j ∈ Finset.range m,
                  (legendreShiftCoeff (2 * j) * x j + legendreShiftCoeff (2 * j + 1) * x (j + 1)) ^ 2 =
                ∑ j ∈ Finset.range m,
                  (legendreShiftCoeff (2 * j) * x' j + legendreShiftCoeff (2 * j + 1) * x' (j + 1)) ^ 2 := by
              refine Finset.sum_congr rfl fun j hj => ?_
              have hj_lt : j < m := Finset.mem_range.mp hj
              have hne1 : j ≠ m + 1 := by omega
              have hne2 : j ≠ m := by omega
              simp [x', hne1, hne2]
            have hxm : x' m = x m := by simp [x']
            rw [hprefix, hxm, hx'_top, hx]
            ring
          unfold prolateEvenQuadForm at ih' ⊢
          simp only [Nat.add_sub_cancel] at ih' ⊢
          rw [hdiag_split, hoff_split, hkin_split, hgram_split]
          have hdiag_m1 :
              legendreShiftCoeff (2 * m + 1) ^ 2 + legendreShiftCoeff (2 * (m + 1)) ^ 2 =
                legendreU2Diag (2 * (m + 1)) := by
            have h1 := legendreShiftCoeff_sq_add_prev (2 * (m + 1)) (by omega)
            have hsub : 2 * (m + 1) - 1 = 2 * m + 1 := by omega
            rw [hsub] at h1
            linarith
          have hoff_m :
              2 * legendreShiftCoeff (2 * m) * legendreShiftCoeff (2 * m + 1) * x m * x (m + 1) =
                2 * legendreU2Off (2 * m) * x m * x (m + 1) := by
            have hm := legendreShiftCoeff_mul_succ (2 * m)
            calc 2 * legendreShiftCoeff (2 * m) * legendreShiftCoeff (2 * m + 1) * x m * x (m + 1)
                = 2 * (legendreShiftCoeff (2 * m) * legendreShiftCoeff (2 * m + 1)) * x m * x (m + 1) := by ring
              _ = 2 * legendreU2Off (2 * m) * x m * x (m + 1) := by rw [hm]
          rw [hdiag_m1, hoff_m]
          unfold prolateDiagEntry prolateEvenOffDiag at ih' ⊢
          push_cast at ih' ⊢
          linarith

/-- **Strict Positive Definiteness of Every Finite Even-Parity Connes Prolate Truncation (`RH-OPEN-3`):**
For every `c ≠ 0`, `N ≥ 1`, and nonzero vector `x` supported on `k < N`,
`prolateEvenQuadForm c N x > 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenquadform-pos" (title := "satograssmannian-connesprolateoperator: prolateEvenQuadForm_pos")]
theorem prolateEvenQuadForm_pos {c : ℝ} (hc : c ≠ 0) {N : ℕ} (hN : 1 ≤ N)
    (x : ℕ → ℝ) (hxN : x N = 0) (hxne : ∃ k < N, x k ≠ 0) :
    0 < prolateEvenQuadForm c N x := by
  rw [prolateEvenQuadForm_eq_kinetic_add_gram c N x hxN]
  have hkin_nn : 0 ≤ ∑ k ∈ Finset.range N, (2 * (k : ℝ)) * (2 * (k : ℝ) + 1) * (x k) ^ 2 :=
    Finset.sum_nonneg fun k _ => by positivity
  have hgram_nn : 0 ≤ ∑ j ∈ Finset.range N,
      (legendreShiftCoeff (2 * j) * x j + legendreShiftCoeff (2 * j + 1) * x (j + 1)) ^ 2 :=
    Finset.sum_nonneg fun j _ => sq_nonneg _
  have hc2 : 0 < c ^ 2 := sq_pos_of_ne_zero hc
  by_cases hhigh : ∃ k, 1 ≤ k ∧ k < N ∧ x k ≠ 0
  · obtain ⟨k, hk1, hkN, hxk⟩ := hhigh
    have hk_pos : 0 < (2 * (k : ℝ)) * (2 * (k : ℝ) + 1) * (x k) ^ 2 := by
      have hk_r : (0 : ℝ) < (k : ℝ) := by exact_mod_cast (by omega : 0 < k)
      have hx2 : 0 < (x k) ^ 2 := sq_pos_of_ne_zero hxk
      positivity
    have hkin_pos : 0 < ∑ j ∈ Finset.range N, (2 * (j : ℝ)) * (2 * (j : ℝ) + 1) * (x j) ^ 2 :=
      lt_of_lt_of_le hk_pos
        (Finset.single_le_sum (f := fun j : ℕ => (2 * (j : ℝ)) * (2 * (j : ℝ) + 1) * (x j) ^ 2)
          (fun j _ => by positivity) (Finset.mem_range.mpr hkN))
    nlinarith
  · push Not at hhigh
    obtain ⟨k, hkN, hxk⟩ := hxne
    have hk0 : k = 0 := by
      by_contra hne
      exact hxk (hhigh k (by omega) hkN)
    subst hk0
    have hx1 : x 1 = 0 := by
      by_cases h1N : 1 < N
      · exact hhigh 1 (le_refl 1) h1N
      · have hNeq1 : N = 1 := by omega
        rw [← hNeq1]; exact hxN
    have h0_mem : 0 ∈ Finset.range N := Finset.mem_range.mpr (by omega)
    have hα0_pos : 0 < legendreShiftCoeff 0 := by
      unfold legendreShiftCoeff
      positivity
    have hterm0_pos :
        0 < (legendreShiftCoeff (2 * 0) * x 0 + legendreShiftCoeff (2 * 0 + 1) * x (0 + 1)) ^ 2 := by
      simp [hx1]
      exact sq_pos_of_ne_zero (mul_ne_zero (ne_of_gt hα0_pos) hxk)
    have hgram_pos : 0 < ∑ j ∈ Finset.range N,
        (legendreShiftCoeff (2 * j) * x j + legendreShiftCoeff (2 * j + 1) * x (j + 1)) ^ 2 :=
      lt_of_lt_of_le hterm0_pos
        (Finset.single_le_sum
          (f := fun j : ℕ =>
            (legendreShiftCoeff (2 * j) * x j + legendreShiftCoeff (2 * j + 1) * x (j + 1)) ^ 2)
          (fun j _ => sq_nonneg _) h0_mem)
    nlinarith

/-- **Variational Ground-State Trial Energy (`RH-OPEN-3`):** Evaluating the finite
even-parity Connes prolate quadratic form on the unit constant mode `e₀ = (1, 0, ...)`
gives `c² / 3` identically for every truncation depth `N ≥ 1`, certifying the uniform
Rayleigh–Ritz upper bound `λ₀^(N)(c) ≤ c² / 3` independent of `N`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenquadform-unit-zero" (title := "satograssmannian-connesprolateoperator: prolateEvenQuadForm_unit_zero")]
theorem prolateEvenQuadForm_unit_zero (c : ℝ) {N : ℕ} (hN : 1 ≤ N) :
    prolateEvenQuadForm c N (fun k => if k = 0 then 1 else 0) = c ^ 2 / 3 := by
  have hxN : (if N = 0 then (1 : ℝ) else 0) = 0 := by
    have : N ≠ 0 := by omega
    simp [this]
  rw [prolateEvenQuadForm_eq_kinetic_add_gram c N _ hxN]
  have hkin :
      ∑ k ∈ Finset.range N,
        (2 * (k : ℝ)) * (2 * (k : ℝ) + 1) * (if k = 0 then (1 : ℝ) else 0) ^ 2 = 0 :=
    Finset.sum_eq_zero fun k _ => by by_cases hk : k = 0 <;> simp [hk]
  have hgram :
      ∑ j ∈ Finset.range N,
        (legendreShiftCoeff (2 * j) * (if j = 0 then (1 : ℝ) else 0) +
          legendreShiftCoeff (2 * j + 1) * (if j + 1 = 0 then (1 : ℝ) else 0)) ^ 2 =
        legendreShiftCoeff 0 ^ 2 := by
    rw [Finset.sum_eq_single 0]
    · simp
    · intro j _ hj; simp [hj]
    · intro h0; exact absurd (Finset.mem_range.mpr (by omega)) h0
  rw [hkin, hgram, zero_add]
  unfold legendreShiftCoeff
  norm_num
  ring

/-- **Cutoff-Parameter Monotonicity (`RH-OPEN-3`):** For any two cutoff parameters
`c₁² ≤ c₂²` and any vector `x` with `x N = 0`, the finite-section even-parity Connes
prolate quadratic form is monotone nondecreasing in `c²` (a direct finite-section
shadow of the min–max monotonicity of `P_c = -∂_u((1 - u²) ∂_u) + c² u²`). -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenquadform-mono-c-sq" (title := "satograssmannian-connesprolateoperator: prolateEvenQuadForm_mono_c_sq")]
theorem prolateEvenQuadForm_mono_c_sq {c₁ c₂ : ℝ} (hc : c₁ ^ 2 ≤ c₂ ^ 2)
    (N : ℕ) (x : ℕ → ℝ) (hxN : x N = 0) :
    prolateEvenQuadForm c₁ N x ≤ prolateEvenQuadForm c₂ N x := by
  rw [prolateEvenQuadForm_eq_kinetic_add_gram c₁ N x hxN,
    prolateEvenQuadForm_eq_kinetic_add_gram c₂ N x hxN]
  have hgram_nn : 0 ≤ ∑ j ∈ Finset.range N,
      (legendreShiftCoeff (2 * j) * x j + legendreShiftCoeff (2 * j + 1) * x (j + 1)) ^ 2 :=
    Finset.sum_nonneg fun j _ => sq_nonneg _
  nlinarith

/-! ============================================================================
## Finite-Section Operator on `EuclideanSpace ℂ (Fin N)` & Kato–Rellich Split
============================================================================ -/

section FiniteSectionKatoRellich

open scoped InnerProductSpace BigOperators
open Signals.SatoGrassmannian.RHGaps

/-- Uniform bound `legendreU2Diag m ≤ 1` for all `m : ℕ` (shadow of `0 ≤ u² ≤ 1` on `[-1, 1]`). -/
@[blueprint "the:satograssmannian-connesprolateoperator-legendreu2diag-le-one" (title := "satograssmannian-connesprolateoperator: legendreU2Diag_le_one")]
theorem legendreU2Diag_le_one (m : ℕ) : legendreU2Diag m ≤ 1 := by
  unfold legendreU2Diag
  cases m with
  | zero =>
      norm_num
  | succ k =>
      simp only [Nat.cast_succ]
      have hden : 0 < (2 * ((k : ℝ) + 1) - 1) * (2 * ((k : ℝ) + 1) + 3) := by nlinarith
      rw [div_le_one hden]
      nlinarith

/-- Uniform bound `legendreShiftCoeff m ^ 2 ≤ 1 / 3` for all `m : ℕ`. -/
lemma legendreShiftCoeff_sq_le_one_third (m : ℕ) : legendreShiftCoeff m ^ 2 ≤ 1 / 3 := by
  unfold legendreShiftCoeff
  have hden_nn : 0 ≤ (2 * (m : ℝ) + 1) * (2 * (m : ℝ) + 3) := by positivity
  rw [div_pow, Real.sq_sqrt hden_nn]
  have hden_pos : 0 < (2 * (m : ℝ) + 1) * (2 * (m : ℝ) + 3) := by positivity
  rw [div_le_div_iff₀ hden_pos (by norm_num : (0 : ℝ) < 3)]
  have hm : (0 : ℝ) ≤ (m : ℝ) := Nat.cast_nonneg m
  nlinarith

/-- Uniform bound `legendreU2Off m ≤ 1 / 3` for all `m : ℕ`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-legendreu2off-le-one-third" (title := "satograssmannian-connesprolateoperator: legendreU2Off_le_one_third")]
theorem legendreU2Off_le_one_third (m : ℕ) : legendreU2Off m ≤ 1 / 3 := by
  rw [← legendreShiftCoeff_mul_succ m]
  have ha : 0 ≤ legendreShiftCoeff m := by unfold legendreShiftCoeff; positivity
  have hb : 0 ≤ legendreShiftCoeff (m + 1) := by unfold legendreShiftCoeff; positivity
  have h1 := legendreShiftCoeff_sq_le_one_third m
  have h2 := legendreShiftCoeff_sq_le_one_third (m + 1)
  nlinarith [sq_nonneg (legendreShiftCoeff m - legendreShiftCoeff (m + 1))]

/-- Diagonal kinetic operator `D_kin = diag(2k(2k+1))` on `EuclideanSpace ℂ (Fin N)`
for the even-parity Legendre modes. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateevenkineticop" (title := "satograssmannian-connesprolateoperator: prolateEvenKineticOp")]
def prolateEvenKineticOp (N : ℕ) : SymmetricOp (EuclideanSpace ℂ (Fin N)) where
  dom := ⊤
  op :=
    { toFun := fun x =>
        WithLp.toLp 2 fun k : Fin N =>
          (((2 * (k : ℕ) : ℝ) * (2 * (k : ℕ) + 1) : ℝ) : ℂ) * (x : EuclideanSpace ℂ (Fin N)) k
      map_add' := fun x y => by
        ext k
        simp [mul_add]
      map_smul' := fun r x => by
        ext k
        simp [mul_left_comm] }
  symm := fun x y => by
    simp only [EuclideanSpace.inner_eq_star_dotProduct, dotProduct]
    refine Finset.sum_congr rfl fun k _ => ?_
    simp [LinearMap.coe_mk, AddHom.coe_mk]
    ring

/-- The diagonal kinetic Legendre operator `prolateEvenKineticOp N` is self-adjoint
in the sense of `RHGaps.SymmetricOp.IsSelfAdjoint`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenkineticop-isselfadjoint" (title := "satograssmannian-connesprolateoperator: prolateEvenKineticOp_isSelfAdjoint")]
theorem prolateEvenKineticOp_isSelfAdjoint (N : ℕ) :
    (prolateEvenKineticOp N).IsSelfAdjoint := by
  intro μ hμ y
  let denom : Fin N → ℂ := fun k =>
    (((2 * (k : ℕ) : ℝ) * (2 * (k : ℕ) + 1) : ℝ) : ℂ) + (μ : ℂ) * Complex.I
  have hden_ne : ∀ k : Fin N, denom k ≠ 0 := by
    intro k h0
    have him := congrArg Complex.im h0
    simp only [denom, Complex.add_im, Complex.ofReal_im, Complex.mul_im,
      Complex.ofReal_re, Complex.I_im, mul_one, Complex.I_re, mul_zero,
      add_zero, zero_add, Complex.zero_im] at him
    exact hμ him
  let x : (prolateEvenKineticOp N).dom :=
    ⟨WithLp.toLp 2 fun k : Fin N => y k / denom k, Submodule.mem_top⟩
  refine ⟨x, ?_⟩
  ext k
  have hk := hden_ne k
  simp only [prolateEvenKineticOp, x, denom, PiLp.add_apply, PiLp.smul_apply, smul_eq_mul]
  change ((((2 * (k : ℕ) : ℝ) * (2 * (k : ℕ) + 1) : ℝ) : ℂ) * (y k / denom k)) +
      ((μ : ℂ) * Complex.I) * (y k / denom k) = y k
  rw [← add_mul]
  exact mul_div_cancel₀ (y k) hk

/-- Raw coordinate formula for the symmetric tridiagonal `c² u²` potential coupling
on `EuclideanSpace ℂ (Fin N)`. -/
noncomputable def prolateEvenPotentialCoord (c : ℝ) (N : ℕ)
    (v : EuclideanSpace ℂ (Fin N)) (k : Fin N) : ℂ :=
  ((c ^ 2 : ℝ) : ℂ) *
    (((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * v k +
      (if h : (k : ℕ) + 1 < N then
        ((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * v ⟨(k : ℕ) + 1, h⟩
      else 0) +
      (if h : 0 < (k : ℕ) then
        ((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * v ⟨(k : ℕ) - 1, by omega⟩
      else 0))

/-- Linear operator `V_c = c² u²` defined on `(prolateEvenKineticOp N).dom = ⊤`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateevenpotentiallin" (title := "satograssmannian-connesprolateoperator: prolateEvenPotentialLin")]
noncomputable def prolateEvenPotentialLin (c : ℝ) (N : ℕ) :
    (prolateEvenKineticOp N).dom →ₗ[ℂ] EuclideanSpace ℂ (Fin N) where
  toFun x := WithLp.toLp 2 (prolateEvenPotentialCoord c N (x : EuclideanSpace ℂ (Fin N)))
  map_add' x y := by
    ext k
    simp only [PiLp.add_apply, prolateEvenPotentialCoord, Submodule.coe_add]
    split_ifs <;> ring
  map_smul' r x := by
    ext k
    simp only [PiLp.smul_apply, smul_eq_mul, RingHom.id_apply,
      prolateEvenPotentialCoord, SetLike.val_smul]
    split_ifs <;> ring

/-- Generic index-shift identity on `Fin N`: summing `f k` over `k + 1 < N` equals
summing `f (j - 1)` over `0 < j`. -/
lemma sum_fin_shift_up_eq_down {α : Type*} [AddCommMonoid α] (N : ℕ)
    (f : (k : Fin N) → (k : ℕ) + 1 < N → α) :
    (∑ k : Fin N, if h : (k : ℕ) + 1 < N then f k h else 0) =
    (∑ j : Fin N, if h : 0 < (j : ℕ) then f ⟨(j : ℕ) - 1, by omega⟩ (by dsimp; omega) else 0) := by
  let S : Finset (Fin N) := Finset.univ.filter fun k : Fin N => (k : ℕ) + 1 < N
  let T : Finset (Fin N) := Finset.univ.filter fun j : Fin N => 0 < (j : ℕ)
  have h1 : (∑ k : Fin N, if h : (k : ℕ) + 1 < N then f k h else 0) =
      ∑ k ∈ S, if h : (k : ℕ) + 1 < N then f k h else 0 := by
    symm
    refine Finset.sum_subset (Finset.subset_univ S) fun k _ hk => ?_
    have hnot : ¬ (k : ℕ) + 1 < N := by
      intro hlt; exact hk (Finset.mem_filter.mpr ⟨Finset.mem_univ k, hlt⟩)
    simp [hnot]
  have h2 : (∑ j : Fin N, if h : 0 < (j : ℕ) then f ⟨(j : ℕ) - 1, by omega⟩ (by dsimp; omega) else 0) =
      ∑ j ∈ T, if h : 0 < (j : ℕ) then f ⟨(j : ℕ) - 1, by omega⟩ (by dsimp; omega) else 0 := by
    symm
    refine Finset.sum_subset (Finset.subset_univ T) fun j _ hj => ?_
    have hnot : ¬ 0 < (j : ℕ) := by
      intro hlt; exact hj (Finset.mem_filter.mpr ⟨Finset.mem_univ j, hlt⟩)
    simp [hnot]
  rw [h1, h2]
  refine Finset.sum_bij (fun k hk => ⟨(k : ℕ) + 1, (Finset.mem_filter.mp hk).2⟩) ?_ ?_ ?_ ?_
  · intro k hk
    exact Finset.mem_filter.mpr ⟨Finset.mem_univ _, by dsimp; omega⟩
  · intro k₁ _ k₂ _ hEq
    have hval := congrArg Fin.val hEq
    dsimp at hval
    exact Fin.ext (by omega)
  · intro j hj
    have hpos : 0 < (j : ℕ) := (Finset.mem_filter.mp hj).2
    refine ⟨⟨(j : ℕ) - 1, by omega⟩, Finset.mem_filter.mpr ⟨Finset.mem_univ _, by dsimp; omega⟩, ?_⟩
    exact Fin.ext (by dsimp; omega)
  · intro k hk
    have hlt : (k : ℕ) + 1 < N := (Finset.mem_filter.mp hk).2
    have hpos : 0 < (k : ℕ) + 1 := by omega
    simp only [hlt, hpos, ↓reduceDIte, Nat.add_sub_cancel, Fin.eta]

/-- **Symmetry of `V_c = c² u²`:** `⟪V_c x, y⟫_ℂ = ⟪x, V_c y⟫_ℂ` on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenpotential-symm" (title := "satograssmannian-connesprolateoperator: prolateEvenPotential_symm")]
theorem prolateEvenPotential_symm (c : ℝ) (N : ℕ)
    (x y : (prolateEvenKineticOp N).dom) :
    ⟪prolateEvenPotentialLin c N x, (y : EuclideanSpace ℂ (Fin N))⟫_ℂ =
      ⟪(x : EuclideanSpace ℂ (Fin N)), prolateEvenPotentialLin c N y⟫_ℂ := by
  let vx : EuclideanSpace ℂ (Fin N) := x
  let vy : EuclideanSpace ℂ (Fin N) := y
  have hoff1 :
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          ((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k
        else 0) =
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          ((legendreU2Off (2 * ((j : ℕ) - 1)) : ℝ) : ℂ) * star (vx j) * vy ⟨(j : ℕ) - 1, by omega⟩
        else 0) := by
    rw [sum_fin_shift_up_eq_down N (fun k h =>
      ((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k)]
    refine Finset.sum_congr rfl fun j _ => ?_
    split_ifs with h
    · have heq : (⟨(j : ℕ) - 1 + 1, by omega⟩ : Fin N) = j := Fin.ext (by dsimp; omega)
      rw [heq]
    · rfl
  have hoff2 :
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          star (vx k) * (((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩)
        else 0) =
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          star (vx ⟨(j : ℕ) - 1, by omega⟩) * (((legendreU2Off (2 * ((j : ℕ) - 1)) : ℝ) : ℂ) * vy j)
        else 0) := by
    rw [sum_fin_shift_up_eq_down N (fun k h =>
      star (vx k) * (((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩))]
    refine Finset.sum_congr rfl fun j _ => ?_
    split_ifs with h
    · have heq : (⟨(j : ℕ) - 1 + 1, by omega⟩ : Fin N) = j := Fin.ext (by dsimp; omega)
      rw [heq]
    · rfl
  simp only [EuclideanSpace.inner_eq_star_dotProduct, dotProduct, prolateEvenPotentialLin,
    LinearMap.coe_mk, AddHom.coe_mk]
  have hLHS :
      (∑ k : Fin N, vy k * (starRingEnd ℂ) (prolateEvenPotentialCoord c N vx k)) =
      ((c ^ 2 : ℝ) : ℂ) * (
        (∑ k : Fin N, ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          ((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k else 0) +
        (∑ k : Fin N, if h : 0 < (k : ℕ) then
          ((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) - 1, by omega⟩) * vy k else 0)) := by
    have hcongr : ∀ k : Fin N,
        vy k * (starRingEnd ℂ) (prolateEvenPotentialCoord c N vx k) =
        ((c ^ 2 : ℝ) : ℂ) * (
          ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx k) * vy k +
          (if h : (k : ℕ) + 1 < N then
            ((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k else 0) +
          (if h : 0 < (k : ℕ) then
            ((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) - 1, by omega⟩) * vy k else 0)) := by
      intro k
      unfold prolateEvenPotentialCoord
      split_ifs <;> simp [Complex.conj_ofReal] <;> ring
    rw [Finset.sum_congr rfl fun k _ => hcongr k, ← Finset.mul_sum,
      Finset.sum_add_distrib, Finset.sum_add_distrib]
  have hRHS :
      (∑ k : Fin N, prolateEvenPotentialCoord c N vy k * (starRingEnd ℂ) (vx k)) =
      ((c ^ 2 : ℝ) : ℂ) * (
        (∑ k : Fin N, ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          star (vx k) * (((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩) else 0) +
        (∑ k : Fin N, if h : 0 < (k : ℕ) then
          star (vx k) * (((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * vy ⟨(k : ℕ) - 1, by omega⟩) else 0)) := by
    have hcongr : ∀ k : Fin N,
        prolateEvenPotentialCoord c N vy k * (starRingEnd ℂ) (vx k) =
        ((c ^ 2 : ℝ) : ℂ) * (
          ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx k) * vy k +
          (if h : (k : ℕ) + 1 < N then
            star (vx k) * (((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩) else 0) +
          (if h : 0 < (k : ℕ) then
            star (vx k) * (((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * vy ⟨(k : ℕ) - 1, by omega⟩) else 0)) := by
      intro k
      unfold prolateEvenPotentialCoord
      split_ifs <;> simp <;> ring
    rw [Finset.sum_congr rfl fun k _ => hcongr k, ← Finset.mul_sum,
      Finset.sum_add_distrib, Finset.sum_add_distrib]
  have hclean :
      (∑ k : Fin N, if h : 0 < (k : ℕ) then
          ((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) - 1, by omega⟩) * vy k
        else 0) =
      (∑ k : Fin N, if h : 0 < (k : ℕ) then
          star (vx ⟨(k : ℕ) - 1, by omega⟩) * (((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * vy k)
        else 0) :=
    Finset.sum_congr rfl fun k _ => by split_ifs <;> ring
  have hclean2 :
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          ((legendreU2Off (2 * ((j : ℕ) - 1)) : ℝ) : ℂ) * star (vx j) * vy ⟨(j : ℕ) - 1, by omega⟩
        else 0) =
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          star (vx j) * (((legendreU2Off (2 * ((j : ℕ) - 1)) : ℝ) : ℂ) * vy ⟨(j : ℕ) - 1, by omega⟩)
        else 0) :=
    Finset.sum_congr rfl fun j _ => by split_ifs <;> ring
  calc
    (∑ k : Fin N, vy k * (starRingEnd ℂ) (prolateEvenPotentialCoord c N vx k))
        = ((c ^ 2 : ℝ) : ℂ) * (
            (∑ k : Fin N, ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx k) * vy k) +
            (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
              ((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k else 0) +
            (∑ k : Fin N, if h : 0 < (k : ℕ) then
              ((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) - 1, by omega⟩) * vy k else 0)) := hLHS
    _ = ((c ^ 2 : ℝ) : ℂ) * (
            (∑ k : Fin N, ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx k) * vy k) +
            (∑ j : Fin N, if h : 0 < (j : ℕ) then
              star (vx j) * (((legendreU2Off (2 * ((j : ℕ) - 1)) : ℝ) : ℂ) * vy ⟨(j : ℕ) - 1, by omega⟩) else 0) +
            (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
              star (vx k) * (((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩) else 0)) := by
          rw [hoff1, hclean2, hclean, ← hoff2]
    _ = ((c ^ 2 : ℝ) : ℂ) * (
            (∑ k : Fin N, ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * star (vx k) * vy k) +
            (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
              star (vx k) * (((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩) else 0) +
            (∑ j : Fin N, if h : 0 < (j : ℕ) then
              star (vx j) * (((legendreU2Off (2 * ((j : ℕ) - 1)) : ℝ) : ℂ) * vy ⟨(j : ℕ) - 1, by omega⟩) else 0)) := by
          ring
    _ = (∑ k : Fin N, prolateEvenPotentialCoord c N vy k * (starRingEnd ℂ) (vx k)) := hRHS.symm

/-- **Finite-Section Even-Parity Connes Prolate Operator `P_c^(N)`** constructed via
the Kato–Rellich coupling `D_kin + V_c` on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateevenop" (title := "satograssmannian-connesprolateoperator: prolateEvenOp")]
noncomputable def prolateEvenOp (c : ℝ) (N : ℕ) : SymmetricOp (EuclideanSpace ℂ (Fin N)) :=
  (prolateEvenKineticOp N).addCoupling (prolateEvenPotentialLin c N) (prolateEvenPotential_symm c N)

/-- **Uniform Boundedness of `V_c = c² u²` (`a = 0 < 1, b = 2 c²`):**
For every `x`, `‖V_c x‖ ≤ 0 * ‖D_kin x‖ + 2 * c² * ‖x‖`, directly discharging the
relative-boundedness hypothesis of `RHGaps.katoRellich_closure`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenpotential-norm-le" (title := "satograssmannian-connesprolateoperator: prolateEvenPotential_norm_le")]
theorem prolateEvenPotential_norm_le (c : ℝ) (N : ℕ)
    (x : (prolateEvenKineticOp N).dom) :
    ‖prolateEvenPotentialLin c N x‖ ≤
      0 * ‖(prolateEvenKineticOp N).op x‖ + (2 * c ^ 2) * ‖(x : EuclideanSpace ℂ (Fin N))‖ := by
  rw [zero_mul, zero_add]
  have hRHS_nn : 0 ≤ (2 * c ^ 2) * ‖(x : EuclideanSpace ℂ (Fin N))‖ := by positivity
  have hsq : ‖prolateEvenPotentialLin c N x‖ ^ 2 ≤
      ((2 * c ^ 2) * ‖(x : EuclideanSpace ℂ (Fin N))‖) ^ 2 := by
    let vx : EuclideanSpace ℂ (Fin N) := x
    have hnorm_sq : ∀ w : EuclideanSpace ℂ (Fin N), ‖w‖ ^ 2 = ∑ k : Fin N, ‖w k‖ ^ 2 := by
      intro w
      rw [EuclideanSpace.norm_sq_eq]
    rw [hnorm_sq, mul_pow, hnorm_sq, Finset.mul_sum]
    have hpt : ∀ k : Fin N,
        ‖prolateEvenPotentialCoord c N vx k‖ ^ 2 ≤
          3 * c ^ 4 * (‖vx k‖ ^ 2 +
            (if h : (k : ℕ) + 1 < N then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) + 1, h⟩‖ ^ 2 else 0) +
            (if h : 0 < (k : ℕ) then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) - 1, by omega⟩‖ ^ 2 else 0)) := by
      intro k
      unfold prolateEvenPotentialCoord
      rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (sq_nonneg c), mul_pow,
        show (c ^ 2) ^ 2 = c ^ 4 by ring]
      set t1 : ℂ := ((legendreU2Diag (2 * (k : ℕ)) : ℝ) : ℂ) * vx k
      set t2 : ℂ := if h : (k : ℕ) + 1 < N then
        ((legendreU2Off (2 * (k : ℕ)) : ℝ) : ℂ) * vx ⟨(k : ℕ) + 1, h⟩ else 0
      set t3 : ℂ := if h : 0 < (k : ℕ) then
        ((legendreU2Off (2 * ((k : ℕ) - 1)) : ℝ) : ℂ) * vx ⟨(k : ℕ) - 1, by omega⟩ else 0
      have htri : ‖t1 + t2 + t3‖ ^ 2 ≤ 3 * (‖t1‖ ^ 2 + ‖t2‖ ^ 2 + ‖t3‖ ^ 2) := by
        have h1 : ‖t1 + t2 + t3‖ ≤ ‖t1‖ + ‖t2‖ + ‖t3‖ := by
          calc ‖t1 + t2 + t3‖ ≤ ‖t1 + t2‖ + ‖t3‖ := norm_add_le _ _
            _ ≤ (‖t1‖ + ‖t2‖) + ‖t3‖ := by linarith [norm_add_le t1 t2]
        have h2 : ‖t1 + t2 + t3‖ ^ 2 ≤ (‖t1‖ + ‖t2‖ + ‖t3‖) ^ 2 :=
          pow_le_pow_left₀ (norm_nonneg _) h1 2
        nlinarith [sq_nonneg (‖t1‖ - ‖t2‖), sq_nonneg (‖t2‖ - ‖t3‖), sq_nonneg (‖t1‖ - ‖t3‖)]
      have ht1 : ‖t1‖ ^ 2 ≤ ‖vx k‖ ^ 2 := by
        dsimp only [t1]
        rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (legendreU2Diag_pos _).le, mul_pow]
        have hd1 := legendreU2Diag_le_one (2 * (k : ℕ))
        have hd0 := (legendreU2Diag_pos (2 * (k : ℕ))).le
        have hdsq : legendreU2Diag (2 * (k : ℕ)) ^ 2 ≤ 1 := by nlinarith
        exact mul_le_of_le_one_left (sq_nonneg _) hdsq
      have ht2 : ‖t2‖ ^ 2 ≤ (if h : (k : ℕ) + 1 < N then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) + 1, h⟩‖ ^ 2 else 0) := by
        dsimp only [t2]
        split_ifs with h
        · have ho0 : 0 ≤ legendreU2Off (2 * (k : ℕ)) := by unfold legendreU2Off; positivity
          have ho1 := legendreU2Off_le_one_third (2 * (k : ℕ))
          have hosq : legendreU2Off (2 * (k : ℕ)) ^ 2 ≤ (1 / 9 : ℝ) := by nlinarith
          rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, mul_pow]
          exact mul_le_mul_of_nonneg_right hosq (sq_nonneg _)
        · simp
      have ht3 : ‖t3‖ ^ 2 ≤ (if h : 0 < (k : ℕ) then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) - 1, by omega⟩‖ ^ 2 else 0) := by
        dsimp only [t3]
        split_ifs with h
        · have ho0 : 0 ≤ legendreU2Off (2 * ((k : ℕ) - 1)) := by unfold legendreU2Off; positivity
          have ho1 := legendreU2Off_le_one_third (2 * ((k : ℕ) - 1))
          have hosq : legendreU2Off (2 * ((k : ℕ) - 1)) ^ 2 ≤ (1 / 9 : ℝ) := by nlinarith
          rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, mul_pow]
          exact mul_le_mul_of_nonneg_right hosq (sq_nonneg _)
        · simp
      nlinarith [show 0 ≤ c ^ 4 by positivity]
    calc ∑ k : Fin N, ‖(prolateEvenPotentialLin c N x) k‖ ^ 2
        = ∑ k : Fin N, ‖prolateEvenPotentialCoord c N vx k‖ ^ 2 := rfl
      _ ≤ ∑ k : Fin N, 3 * c ^ 4 * (‖vx k‖ ^ 2 +
            (if h : (k : ℕ) + 1 < N then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) + 1, h⟩‖ ^ 2 else 0) +
            (if h : 0 < (k : ℕ) then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) - 1, by omega⟩‖ ^ 2 else 0)) :=
          Finset.sum_le_sum fun k _ => hpt k
      _ = 3 * c ^ 4 * ((∑ k : Fin N, ‖vx k‖ ^ 2) +
            (∑ k : Fin N, if h : (k : ℕ) + 1 < N then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) + 1, h⟩‖ ^ 2 else 0) +
            (∑ k : Fin N, if h : 0 < (k : ℕ) then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) - 1, by omega⟩‖ ^ 2 else 0)) := by
          rw [← Finset.mul_sum, Finset.sum_add_distrib, Finset.sum_add_distrib]
      _ ≤ 3 * c ^ 4 * ((∑ k : Fin N, ‖vx k‖ ^ 2) +
            (1 / 9 : ℝ) * (∑ k : Fin N, ‖vx k‖ ^ 2) +
            (1 / 9 : ℝ) * (∑ k : Fin N, ‖vx k‖ ^ 2)) := by
          have hup : (∑ k : Fin N, if h : (k : ℕ) + 1 < N then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) + 1, h⟩‖ ^ 2 else 0) ≤
              (1 / 9 : ℝ) * ∑ k : Fin N, ‖vx k‖ ^ 2 := by
            rw [sum_fin_shift_up_eq_down N (fun k h => (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) + 1, h⟩‖ ^ 2),
              Finset.mul_sum]
            refine Finset.sum_le_sum fun j _ => ?_
            split_ifs with h
            · have heq : (⟨(j : ℕ) - 1 + 1, by omega⟩ : Fin N) = j := Fin.ext (by dsimp; omega)
              rw [heq]
            · positivity
          have hlo : (∑ k : Fin N, if h : 0 < (k : ℕ) then (1 / 9 : ℝ) * ‖vx ⟨(k : ℕ) - 1, by omega⟩‖ ^ 2 else 0) ≤
              (1 / 9 : ℝ) * ∑ k : Fin N, ‖vx k‖ ^ 2 := by
            rw [← sum_fin_shift_up_eq_down N (fun k _ => (1 / 9 : ℝ) * ‖vx k‖ ^ 2),
              Finset.mul_sum]
            refine Finset.sum_le_sum fun k _ => ?_
            split_ifs with h
            · exact le_rfl
            · positivity
          nlinarith [show 0 ≤ c ^ 4 by positivity]
      _ ≤ ∑ k : Fin N, (2 * c ^ 2) ^ 2 * ‖vx k‖ ^ 2 := by
          rw [← Finset.mul_sum]
          have hsum_nn : 0 ≤ ∑ k : Fin N, ‖vx k‖ ^ 2 := Finset.sum_nonneg fun _ _ => sq_nonneg _
          nlinarith [show 0 ≤ c ^ 4 by positivity]
  nlinarith [norm_nonneg (prolateEvenPotentialLin c N x)]

/-- **Kato–Rellich Self-Adjoint Closure of the Finite-Section Connes Prolate Operator:**
Applying `RHGaps.katoRellich_closure` directly with `a = 0 < 1` and `b = 2 c²`,
`P_c^(N) + i μ I` is bijective for every `|μ| > 2 c²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-katorellich-bijective" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_katoRellich_bijective")]
theorem prolateEvenOp_katoRellich_bijective (c : ℝ) (N : ℕ) {μ : ℝ} (hμ : 2 * c ^ 2 < |μ|) :
    Function.Bijective (fun x : (prolateEvenOp c N).dom =>
      (prolateEvenOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N))) :=
  katoRellich_closure (prolateEvenKineticOp N) (prolateEvenKineticOp_isSelfAdjoint N)
    (prolateEvenPotentialLin c N) (prolateEvenPotential_symm c N)
    (a := 0) (b := 2 * c ^ 2) (le_refl 0) (by norm_num) (by positivity)
    (prolateEvenPotential_norm_le c N) (by simpa using hμ)

/-- Real-part inner-product bridge: for any `x : (prolateEvenOp c N).dom`,
`Re ⟪P_c^(N) x, x⟫_ℂ = prolateEvenQuadForm c N (re x) + prolateEvenQuadForm c N (im x)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-inner-re-eq-quadform" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_inner_re_eq_quadForm")]
theorem prolateEvenOp_inner_re_eq_quadForm (c : ℝ) (N : ℕ)
    (x : (prolateEvenOp c N).dom) :
    let vx : EuclideanSpace ℂ (Fin N) := x
    let xr : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).re else 0
    let xi : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).im else 0
    (⟪(prolateEvenOp c N).op x, vx⟫_ℂ).re =
      prolateEvenQuadForm c N xr + prolateEvenQuadForm c N xi := by
  intro vx xr xi
  have hxr_val : ∀ k : Fin N, xr (k : ℕ) = (vx k).re := fun k => by simp [xr, k.isLt]
  have hxi_val : ∀ k : Fin N, xi (k : ℕ) = (vx k).im := fun k => by simp [xi, k.isLt]
  have hoff_real :
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          prolateEvenOffDiag c (k : ℕ) *
            ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
        else 0) =
      ∑ k ∈ Finset.range (N - 1),
        (prolateEvenOffDiag c k * xr k * xr (k + 1) +
          prolateEvenOffDiag c k * xi k * xi (k + 1)) := by
    let S : Finset (Fin N) := Finset.univ.filter fun k : Fin N => (k : ℕ) + 1 < N
    have h1 :
        (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
            prolateEvenOffDiag c (k : ℕ) *
              ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
          else 0) =
        ∑ k ∈ S, if h : (k : ℕ) + 1 < N then
            prolateEvenOffDiag c (k : ℕ) *
              ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
          else 0 := by
      symm
      refine Finset.sum_subset (Finset.subset_univ S) fun k _ hk => ?_
      have hnot : ¬ (k : ℕ) + 1 < N := fun hlt => hk (Finset.mem_filter.mpr ⟨Finset.mem_univ k, hlt⟩)
      simp [hnot]
    rw [h1]
    refine Finset.sum_bij (fun k _ => (k : ℕ)) ?_ ?_ ?_ ?_
    · intro k hk
      have hlt : (k : ℕ) + 1 < N := (Finset.mem_filter.mp hk).2
      exact Finset.mem_range.mpr (by omega)
    · intro k₁ _ k₂ _ hEq; exact Fin.ext hEq
    · intro m hm
      have hm_lt : m < N - 1 := Finset.mem_range.mp hm
      refine ⟨⟨m, by omega⟩, Finset.mem_filter.mpr ⟨Finset.mem_univ _, by dsimp; omega⟩, rfl⟩
    · intro k hk
      have hlt : (k : ℕ) + 1 < N := (Finset.mem_filter.mp hk).2
      simp only [hlt, ↓reduceDIte, xr, xi, k.isLt]
      ring
  have hdiag_real :
      (∑ k : Fin N, prolateDiagEntry c (2 * (k : ℕ)) * ((vx k).re ^ 2 + (vx k).im ^ 2)) =
      (∑ k ∈ Finset.range N, prolateDiagEntry c (2 * k) * (xr k) ^ 2) +
        (∑ k ∈ Finset.range N, prolateDiagEntry c (2 * k) * (xi k) ^ 2) := by
    rw [← Finset.sum_add_distrib]
    refine Finset.sum_bij (fun k _ => (k : ℕ)) ?_ ?_ ?_ ?_
    · intro k _; exact Finset.mem_range.mpr k.isLt
    · intro k₁ _ k₂ _ hEq; exact Fin.ext hEq
    · intro m hm; exact ⟨⟨m, Finset.mem_range.mp hm⟩, Finset.mem_univ _, rfl⟩
    · intro k _
      simp only [hxr_val k, hxi_val k]
      ring
  have hinner_expand :
      (⟪(prolateEvenOp c N).op x, vx⟫_ℂ).re =
      (∑ k : Fin N, prolateDiagEntry c (2 * (k : ℕ)) * ((vx k).re ^ 2 + (vx k).im ^ 2)) +
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          prolateEvenOffDiag c (k : ℕ) *
            ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
        else 0) +
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          prolateEvenOffDiag c ((j : ℕ) - 1) *
            ((vx ⟨(j : ℕ) - 1, by omega⟩).re * (vx j).re +
              (vx ⟨(j : ℕ) - 1, by omega⟩).im * (vx j).im)
        else 0) := by
    rw [EuclideanSpace.inner_eq_star_dotProduct, dotProduct, Complex.re_sum,
      ← Finset.sum_add_distrib, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun k _ => ?_
    have hop_k : ((prolateEvenOp c N).op x).ofLp k =
        (((2 * (k : ℕ) : ℝ) * (2 * (k : ℕ) + 1) : ℝ) : ℂ) * vx.ofLp k +
          prolateEvenPotentialCoord c N vx k := rfl
    have hmul : (vx.ofLp k * star ((prolateEvenOp c N).op x).ofLp k).re =
        (vx.ofLp k * (starRingEnd ℂ) ((((2 * (k : ℕ) : ℝ) * (2 * (k : ℕ) + 1) : ℝ) : ℂ) * vx.ofLp k +
          prolateEvenPotentialCoord c N vx k)).re := by
      congr 2
    rw [hmul]
    unfold prolateEvenPotentialCoord prolateDiagEntry prolateEvenOffDiag
    split_ifs <;> simp [Complex.mul_re, sq] <;> ring
  have hswap :
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          prolateEvenOffDiag c ((j : ℕ) - 1) *
            ((vx ⟨(j : ℕ) - 1, by omega⟩).re * (vx j).re +
              (vx ⟨(j : ℕ) - 1, by omega⟩).im * (vx j).im)
        else 0) =
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          prolateEvenOffDiag c (k : ℕ) *
            ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
        else 0) := by
    rw [sum_fin_shift_up_eq_down N (fun k h =>
      prolateEvenOffDiag c (k : ℕ) *
        ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im))]
    refine Finset.sum_congr rfl fun j _ => ?_
    split_ifs with h
    · have heq : (⟨(j : ℕ) - 1 + 1, by omega⟩ : Fin N) = j := Fin.ext (by dsimp; omega)
      rw [heq]
    · rfl
  rw [hinner_expand, hswap, hdiag_real, hoff_real, Finset.sum_add_distrib]
  unfold prolateEvenQuadForm
  ring

/-- **Real & Strictly Positive Spectrum of `P_c^(N)`:**
For every `c ≠ 0`, `N ≥ 1`, and nonzero eigenvector `x` with `P_c^(N) x = lam • x`,
the eigenvalue `lam` is purely real and strictly positive (`lam.im = 0 ∧ 0 < lam.re`). -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-eigenvalue-real-and-pos" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_eigenvalue_real_and_pos")]
theorem prolateEvenOp_eigenvalue_real_and_pos {c : ℝ} (hc : c ≠ 0) {N : ℕ} (hN : 1 ≤ N)
    {lam : ℂ} {x : (prolateEvenOp c N).dom}
    (hx : (x : EuclideanSpace ℂ (Fin N)) ≠ 0)
    (heig : (prolateEvenOp c N).op x = lam • (x : EuclideanSpace ℂ (Fin N))) :
    lam.im = 0 ∧ 0 < lam.re := by
  have him : lam.im = 0 := (prolateEvenOp c N).eigenvalue_im_eq_zero hx heig
  refine ⟨him, ?_⟩
  let vx : EuclideanSpace ℂ (Fin N) := x
  let xr : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).re else 0
  let xi : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).im else 0
  have hxrN : xr N = 0 := by simp [xr]
  have hxiN : xi N = 0 := by simp [xi]
  have hquad_eq : (⟪(prolateEvenOp c N).op x, vx⟫_ℂ).re =
      prolateEvenQuadForm c N xr + prolateEvenQuadForm c N xi :=
    prolateEvenOp_inner_re_eq_quadForm c N x
  have hquad_nn : ∀ y : ℕ → ℝ, y N = 0 → 0 ≤ prolateEvenQuadForm c N y := by
    intro y hyN
    by_cases hy : ∃ k < N, y k ≠ 0
    · exact (prolateEvenQuadForm_pos hc hN y hyN hy).le
    · push Not at hy
      rw [prolateEvenQuadForm_eq_kinetic_add_gram c N y hyN]
      positivity
  have hsome : ∃ k : Fin N, vx k ≠ 0 := by
    by_contra hall
    push Not at hall
    exact hx (by ext k; exact hall k)
  obtain ⟨k₀, hk₀⟩ := hsome
  have hquad_pos : 0 < prolateEvenQuadForm c N xr + prolateEvenQuadForm c N xi := by
    by_cases hre : (vx k₀).re ≠ 0
    · have hp : 0 < prolateEvenQuadForm c N xr :=
        prolateEvenQuadForm_pos hc hN xr hxrN ⟨k₀, k₀.isLt, by simp [xr, k₀.isLt, hre]⟩
      linarith [hquad_nn xi hxiN]
    · push Not at hre
      have him0 : (vx k₀).im ≠ 0 := fun h0 => hk₀ (Complex.ext hre h0)
      have hp : 0 < prolateEvenQuadForm c N xi :=
        prolateEvenQuadForm_pos hc hN xi hxiN ⟨k₀, k₀.isLt, by simp [xi, k₀.isLt, him0]⟩
      linarith [hquad_nn xr hxrN]
  have hlam_inner : (⟪(prolateEvenOp c N).op x, vx⟫_ℂ).re = lam.re * ‖vx‖ ^ 2 := by
    rw [heig, inner_smul_left, inner_self_eq_norm_sq_to_K]
    simp only [Complex.mul_re, Complex.conj_re, Complex.conj_im, him, neg_zero, zero_mul, sub_zero]
    have hnorm_re : ((‖vx‖ : ℂ) ^ 2).re = ‖vx‖ ^ 2 := by norm_cast
    exact congrArg (lam.re * ·) hnorm_re
  have hnorm_pos : 0 < ‖vx‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hx)
  nlinarith

end FiniteSectionKatoRellich

/-! ============================================================================
## Step (3): Infinite-Dimensional Lift to `ℓ²(ℕ)` & Kato–Rellich Closure
============================================================================ -/

section InfiniteDimensionalProlate

open scoped InnerProductSpace BigOperators ENNReal
open Signals.SatoGrassmannian.RHGaps

/-- The infinite-dimensional even-parity Legendre sequence space `ℓ²(ℕ, ℂ)`. -/
abbrev ProlateL2 := lp (fun _ : ℕ => ℂ) 2

/-- Convenience: `‖w‖² = ∑' k, ‖w k‖²` for `w ∈ ℓ²(ℕ, ℂ)`. -/
lemma prolateL2_norm_sq_eq_tsum (w : ProlateL2) :
    ‖w‖ ^ 2 = ∑' k : ℕ, ‖w k‖ ^ 2 := by
  have hp : (0 : ℝ) < (2 : ℝ≥0∞).toReal := by norm_num
  have h := lp.norm_rpow_eq_tsum hp w
  simpa [Real.rpow_two] using h

/-- Convenience: `Memℓp f 2` from `Summable (fun k => ‖f k‖²)`. -/
lemma memℓp_two_of_summable_norm_sq {f : ℕ → ℂ} (hs : Summable (fun k : ℕ => ‖f k‖ ^ 2)) :
    Memℓp f 2 := by
  rw [memℓp_gen_iff (by norm_num : (0 : ℝ) < (2 : ℝ≥0∞).toReal)]
  simpa [Real.rpow_two] using hs

/-- Convenience: `Summable (fun k => ‖w k‖²)` for `w ∈ ℓ²(ℕ, ℂ)`. -/
lemma prolateL2_summable_norm_sq (w : ProlateL2) :
    Summable (fun k : ℕ => ‖w k‖ ^ 2) := by
  have hw := lp.memℓp w
  rw [memℓp_gen_iff (by norm_num : (0 : ℝ) < (2 : ℝ≥0∞).toReal)] at hw
  simpa [Real.rpow_two] using hw

/-- Kinetic diagonal weight `λ_k = 2k(2k+1)` for even-parity Legendre modes. -/
def prolateKinWeight (k : ℕ) : ℝ :=
  (2 * (k : ℝ)) * (2 * (k : ℝ) + 1)

/-- Maximal Sobolev/Legendre domain `dom(D_kin) = { x ∈ ℓ²(ℕ) | ∑ |2k(2k+1) x_k|² < ∞ }`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateinfkineticdom" (title := "satograssmannian-connesprolateoperator: prolateInfKineticDom")]
def prolateInfKineticDom : Submodule ℂ ProlateL2 where
  carrier := { x : ProlateL2 | Summable (fun k : ℕ => ‖((prolateKinWeight k : ℝ) : ℂ) * x k‖ ^ 2) }
  zero_mem' := by
    simp only [Set.mem_ofPred_eq, lp.coeFn_zero, Pi.zero_apply, mul_zero, norm_zero,
      ne_eq, OfNat.ofNat_ne_zero, not_false_eq_true, zero_pow]
    exact summable_zero
  add_mem' := by
    intro x y hx hy
    refine Summable.of_nonneg_of_le (fun k => sq_nonneg _) (fun k => ?_)
      ((hx.add hy).mul_left 2)
    have hadd : ((prolateKinWeight k : ℝ) : ℂ) * (x + y) k =
        ((prolateKinWeight k : ℝ) : ℂ) * x k + ((prolateKinWeight k : ℝ) : ℂ) * y k := by
      simp [mul_add]
    rw [hadd]
    have h1 := norm_add_le (((prolateKinWeight k : ℝ) : ℂ) * x k)
      (((prolateKinWeight k : ℝ) : ℂ) * y k)
    have h2 : ‖((prolateKinWeight k : ℝ) : ℂ) * x k + ((prolateKinWeight k : ℝ) : ℂ) * y k‖ ^ 2 ≤
        (‖((prolateKinWeight k : ℝ) : ℂ) * x k‖ + ‖((prolateKinWeight k : ℝ) : ℂ) * y k‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) h1 2
    nlinarith [sq_nonneg (‖((prolateKinWeight k : ℝ) : ℂ) * x k‖ -
      ‖((prolateKinWeight k : ℝ) : ℂ) * y k‖)]
  smul_mem' := by
    intro r x hx
    refine Summable.of_nonneg_of_le (fun k => sq_nonneg _) (fun k => ?_)
      (hx.mul_left (‖r‖ ^ 2))
    have hsm : ((prolateKinWeight k : ℝ) : ℂ) * (r • x) k =
        r * (((prolateKinWeight k : ℝ) : ℂ) * x k) := by
      simp [mul_left_comm]
    rw [hsm, norm_mul, mul_pow]

/-- Infinite-dimensional diagonal Legendre Laplacian `D_kin = diag(2k(2k+1))` on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateinfkineticop" (title := "satograssmannian-connesprolateoperator: prolateInfKineticOp")]
noncomputable def prolateInfKineticOp : SymmetricOp ProlateL2 where
  dom := prolateInfKineticDom
  op :=
    { toFun := fun x =>
        ⟨fun k : ℕ => ((prolateKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k,
          memℓp_two_of_summable_norm_sq x.2⟩
      map_add' := fun x y => by
        ext k
        simp only [lp.coeFn_add, Pi.add_apply, Submodule.coe_add, mul_add]
      map_smul' := fun r x => by
        ext k
        simp [mul_left_comm] }
  symm := fun x y => by
    rw [lp.inner_eq_tsum, lp.inner_eq_tsum]
    refine tsum_congr fun k => ?_
    simp [RCLike.inner_apply, map_mul, Complex.conj_ofReal]
    ring

/-- **Self-Adjointness of `D_kin` on `ℓ²(ℕ, ℂ)` (`RH-OPEN-3` Step 3a):**
For every `μ ≠ 0` and `y ∈ ℓ²(ℕ, ℂ)`, `x_k = y_k / (2k(2k+1) + iμ)` belongs to
`prolateInfKineticDom` and satisfies `(D_kin + i μ I) x = y`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfkineticop-isselfadjoint" (title := "satograssmannian-connesprolateoperator: prolateInfKineticOp_isSelfAdjoint")]
theorem prolateInfKineticOp_isSelfAdjoint :
    prolateInfKineticOp.IsSelfAdjoint := by
  intro μ hμ y
  let denom : ℕ → ℂ := fun k => ((prolateKinWeight k : ℝ) : ℂ) + (μ : ℂ) * Complex.I
  have hden_sq : ∀ k : ℕ, ‖denom k‖ ^ 2 = prolateKinWeight k ^ 2 + μ ^ 2 := by
    intro k
    rw [Complex.sq_norm, Complex.normSq_apply]
    simp only [denom, Complex.add_re, Complex.ofReal_re, Complex.mul_re, Complex.I_re,
      Complex.ofReal_im, Complex.I_im, mul_zero, mul_one, sub_zero, add_zero,
      Complex.add_im, Complex.mul_im, zero_add]
    ring
  have hμ2_pos : 0 < μ ^ 2 := sq_pos_of_ne_zero hμ
  have hden_pos : ∀ k : ℕ, 0 < ‖denom k‖ ^ 2 := fun k => by
    rw [hden_sq k]; nlinarith [sq_nonneg (prolateKinWeight k)]
  have hden_ne : ∀ k : ℕ, denom k ≠ 0 := fun k h0 => by
    have := hden_pos k; rw [h0, norm_zero, zero_pow two_ne_zero] at this; linarith
  have hSumm_y := prolateL2_summable_norm_sq y
  have hx_mem : Memℓp (fun k : ℕ => y k / denom k) 2 := by
    refine memℓp_two_of_summable_norm_sq
      (Summable.of_nonneg_of_le (fun _ => sq_nonneg _) (fun k => ?_) (hSumm_y.mul_left ((μ ^ 2)⁻¹)))
    rw [norm_div, div_pow]
    have hge : μ ^ 2 ≤ ‖denom k‖ ^ 2 := by
      rw [hden_sq k]; nlinarith [sq_nonneg (prolateKinWeight k)]
    calc ‖y k‖ ^ 2 / ‖denom k‖ ^ 2
        ≤ ‖y k‖ ^ 2 / μ ^ 2 := div_le_div_of_nonneg_left (sq_nonneg _) hμ2_pos hge
      _ = (μ ^ 2)⁻¹ * ‖y k‖ ^ 2 := by ring
  let xL2 : ProlateL2 := ⟨fun k => y k / denom k, hx_mem⟩
  have hx_dom : xL2 ∈ prolateInfKineticDom := by
    refine Summable.of_nonneg_of_le (fun _ => sq_nonneg _) (fun k => ?_) hSumm_y
    change ‖((prolateKinWeight k : ℝ) : ℂ) * (y k / denom k)‖ ^ 2 ≤ ‖y k‖ ^ 2
    rw [norm_mul, norm_div, Complex.norm_real, mul_pow, div_pow,
      show ‖prolateKinWeight k‖ ^ 2 = prolateKinWeight k ^ 2 by rw [Real.norm_eq_abs, sq_abs]]
    have hle : prolateKinWeight k ^ 2 ≤ ‖denom k‖ ^ 2 := by
      rw [hden_sq k]; nlinarith
    calc prolateKinWeight k ^ 2 * (‖y k‖ ^ 2 / ‖denom k‖ ^ 2)
        = (prolateKinWeight k ^ 2 / ‖denom k‖ ^ 2) * ‖y k‖ ^ 2 := by ring
      _ ≤ 1 * ‖y k‖ ^ 2 :=
          mul_le_mul_of_nonneg_right ((div_le_one (hden_pos k)).mpr hle) (sq_nonneg _)
      _ = ‖y k‖ ^ 2 := one_mul _
  refine ⟨⟨xL2, hx_dom⟩, ?_⟩
  ext k
  change ((prolateKinWeight k : ℝ) : ℂ) * (y k / denom k) +
      ((μ : ℂ) * Complex.I) * (y k / denom k) = y k
  rw [← add_mul]
  exact mul_div_cancel₀ (y k) (hden_ne k)

/-- Infinite tridiagonal `c² u²` potential coordinate action on `ℕ → ℂ`. -/
noncomputable def prolateInfPotentialCoord (c : ℝ) (v : ℕ → ℂ) (k : ℕ) : ℂ :=
  ((c ^ 2 : ℝ) : ℂ) *
    (((legendreU2Diag (2 * k) : ℝ) : ℂ) * v k +
      ((legendreU2Off (2 * k) : ℝ) : ℂ) * v (k + 1) +
      (if 0 < k then ((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * v (k - 1) else 0))

/-- Pointwise quadratic bound for `prolateInfPotentialCoord`. -/
lemma prolateInfPotentialCoord_norm_sq_le (c : ℝ) (v : ℕ → ℂ) (k : ℕ) :
    ‖prolateInfPotentialCoord c v k‖ ^ 2 ≤
      3 * c ^ 4 * (‖v k‖ ^ 2 + (1 / 9 : ℝ) * ‖v (k + 1)‖ ^ 2 +
        (if 0 < k then (1 / 9 : ℝ) * ‖v (k - 1)‖ ^ 2 else 0)) := by
  unfold prolateInfPotentialCoord
  rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (sq_nonneg c), mul_pow,
    show (c ^ 2) ^ 2 = c ^ 4 by ring]
  set t1 : ℂ := ((legendreU2Diag (2 * k) : ℝ) : ℂ) * v k
  set t2 : ℂ := ((legendreU2Off (2 * k) : ℝ) : ℂ) * v (k + 1)
  set t3 : ℂ := if 0 < k then ((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * v (k - 1) else 0
  have htri : ‖t1 + t2 + t3‖ ^ 2 ≤ 3 * (‖t1‖ ^ 2 + ‖t2‖ ^ 2 + ‖t3‖ ^ 2) := by
    have h1 : ‖t1 + t2 + t3‖ ≤ ‖t1‖ + ‖t2‖ + ‖t3‖ := by
      calc ‖t1 + t2 + t3‖ ≤ ‖t1 + t2‖ + ‖t3‖ := norm_add_le _ _
        _ ≤ (‖t1‖ + ‖t2‖) + ‖t3‖ := by linarith [norm_add_le t1 t2]
    have h2 : ‖t1 + t2 + t3‖ ^ 2 ≤ (‖t1‖ + ‖t2‖ + ‖t3‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) h1 2
    nlinarith [sq_nonneg (‖t1‖ - ‖t2‖), sq_nonneg (‖t2‖ - ‖t3‖), sq_nonneg (‖t1‖ - ‖t3‖)]
  have ht1 : ‖t1‖ ^ 2 ≤ ‖v k‖ ^ 2 := by
    dsimp only [t1]
    rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (legendreU2Diag_pos _).le, mul_pow]
    have hd1 := legendreU2Diag_le_one (2 * k)
    have hd0 := (legendreU2Diag_pos (2 * k)).le
    exact mul_le_of_le_one_left (sq_nonneg _) (by nlinarith)
  have ht2 : ‖t2‖ ^ 2 ≤ (1 / 9 : ℝ) * ‖v (k + 1)‖ ^ 2 := by
    dsimp only [t2]
    have ho0 : 0 ≤ legendreU2Off (2 * k) := by unfold legendreU2Off; positivity
    have ho1 := legendreU2Off_le_one_third (2 * k)
    rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, mul_pow]
    exact mul_le_mul_of_nonneg_right (by nlinarith) (sq_nonneg _)
  have ht3 : ‖t3‖ ^ 2 ≤ (if 0 < k then (1 / 9 : ℝ) * ‖v (k - 1)‖ ^ 2 else 0) := by
    dsimp only [t3]
    split_ifs with h
    · have ho0 : 0 ≤ legendreU2Off (2 * (k - 1)) := by unfold legendreU2Off; positivity
      have ho1 := legendreU2Off_le_one_third (2 * (k - 1))
      rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, mul_pow]
      exact mul_le_mul_of_nonneg_right (by nlinarith) (sq_nonneg _)
    · simp
  nlinarith [show 0 ≤ c ^ 4 by positivity]

/-- Shift-summability helper on `ℕ`: if `Summable f`, then `Summable (fun k => if 0 < k then f (k - 1) else 0)`
with exact sum `∑' k, f k`. -/
lemma summable_and_tsum_shift_down {α : Type*} [NormedAddCommGroup α] [CompleteSpace α]
    {f : ℕ → α} (hf : Summable f) :
    Summable (fun k : ℕ => if 0 < k then f (k - 1) else 0) ∧
      (∑' k : ℕ, if 0 < k then f (k - 1) else 0) = ∑' k : ℕ, f k := by
  have hshift : Summable (fun k : ℕ => if 0 < k then f (k - 1) else 0) := by
    rw [← summable_nat_add_iff 1]
    simpa using hf
  refine ⟨hshift, ?_⟩
  rw [hshift.tsum_eq_zero_add]
  simp only [lt_self_iff_false, ↓reduceIte, zero_add, Nat.zero_lt_succ, Nat.add_sub_cancel]

/-- Uniform `ℓ²` membership of `prolateInfPotentialCoord c v` for any `v ∈ ℓ²(ℕ, ℂ)`. -/
lemma prolateInfPotentialCoord_memℓp (c : ℝ) (v : ProlateL2) :
    Memℓp (prolateInfPotentialCoord c (fun k => v k)) 2 := by
  have hv := prolateL2_summable_norm_sq v
  have hup : Summable (fun k : ℕ => (1 / 9 : ℝ) * ‖v (k + 1)‖ ^ 2) :=
    ((summable_nat_add_iff 1).mpr hv).mul_left (1 / 9)
  have hlo : Summable (fun k : ℕ => if 0 < k then (1 / 9 : ℝ) * ‖v (k - 1)‖ ^ 2 else 0) :=
    (summable_and_tsum_shift_down (hv.mul_left (1 / 9))).1
  have hdom := ((hv.add hup).add hlo).mul_left (3 * c ^ 4)
  exact memℓp_two_of_summable_norm_sq
    (Summable.of_nonneg_of_le (fun _ => sq_nonneg _)
      (prolateInfPotentialCoord_norm_sq_le c (fun k => v k)) hdom)

/-- Infinite-dimensional bounded symmetric perturbation `V_c = c² u²` on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateinfpotentiallin" (title := "satograssmannian-connesprolateoperator: prolateInfPotentialLin")]
noncomputable def prolateInfPotentialLin (c : ℝ) :
    prolateInfKineticOp.dom →ₗ[ℂ] ProlateL2 where
  toFun x := ⟨prolateInfPotentialCoord c (fun k => (x : ProlateL2) k),
    prolateInfPotentialCoord_memℓp c (x : ProlateL2)⟩
  map_add' x y := by
    ext k
    change prolateInfPotentialCoord c (fun j => (x : ProlateL2) j + (y : ProlateL2) j) k =
      prolateInfPotentialCoord c (fun j => (x : ProlateL2) j) k +
        prolateInfPotentialCoord c (fun j => (y : ProlateL2) j) k
    unfold prolateInfPotentialCoord
    split_ifs <;> ring
  map_smul' r x := by
    ext k
    change prolateInfPotentialCoord c (fun j => r * (x : ProlateL2) j) k =
      r * prolateInfPotentialCoord c (fun j => (x : ProlateL2) j) k
    unfold prolateInfPotentialCoord
    split_ifs <;> ring

/-- **Symmetry of `V_c = c² u²` on `ℓ²(ℕ, ℂ)` (`RH-OPEN-3` Step 3b).** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfpotential-symm" (title := "satograssmannian-connesprolateoperator: prolateInfPotential_symm")]
theorem prolateInfPotential_symm (c : ℝ) (x y : prolateInfKineticOp.dom) :
    ⟪prolateInfPotentialLin c x, (y : ProlateL2)⟫_ℂ =
      ⟪(x : ProlateL2), prolateInfPotentialLin c y⟫_ℂ := by
  let vx : ℕ → ℂ := fun k => (x : ProlateL2) k
  let vy : ℕ → ℂ := fun k => (y : ProlateL2) k
  have hx2 := prolateL2_summable_norm_sq (x : ProlateL2)
  have hy2 := prolateL2_summable_norm_sq (y : ProlateL2)
  have hprod_summ : ∀ (a b : ℕ → ℂ),
      Summable (fun k => ‖a k‖ ^ 2) → Summable (fun k => ‖b k‖ ^ 2) →
      Summable (fun k => a k * b k) := by
    intro a b ha hb
    refine Summable.of_norm_bounded ((ha.add hb).mul_left (1 / 2)) fun k => ?_
    rw [norm_mul]
    nlinarith [sq_nonneg (‖a k‖ - ‖b k‖)]
  have hdiag_s : Summable (fun k : ℕ =>
      ((legendreU2Diag (2 * k) : ℝ) : ℂ) * star (vx k) * vy k) := by
    refine Summable.of_norm_bounded ((hx2.add hy2).mul_left (1 / 2)) fun k => ?_
    rw [norm_mul, norm_mul, Complex.norm_real,
      Real.norm_of_nonneg (legendreU2Diag_pos _).le, norm_star]
    have hd1 := legendreU2Diag_le_one (2 * k)
    have hmul : ‖vx k‖ * ‖vy k‖ ≤ (1 / 2 : ℝ) * (‖vx k‖ ^ 2 + ‖vy k‖ ^ 2) := by
      nlinarith [sq_nonneg (‖vx k‖ - ‖vy k‖)]
    nlinarith [mul_nonneg (norm_nonneg (vx k)) (norm_nonneg (vy k))]
  have hup1_s : Summable (fun k : ℕ =>
      ((legendreU2Off (2 * k) : ℝ) : ℂ) * star (vx (k + 1)) * vy k) := by
    have hx_sh : Summable (fun k : ℕ => ‖vx (k + 1)‖ ^ 2) := (summable_nat_add_iff 1).mpr hx2
    refine Summable.of_norm_bounded ((hx_sh.add hy2).mul_left (1 / 2)) fun k => ?_
    have ho0 : 0 ≤ legendreU2Off (2 * k) := by unfold legendreU2Off; positivity
    have ho1 := legendreU2Off_le_one_third (2 * k)
    rw [norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, norm_star]
    have hmul : ‖vx (k + 1)‖ * ‖vy k‖ ≤ (1 / 2 : ℝ) * (‖vx (k + 1)‖ ^ 2 + ‖vy k‖ ^ 2) := by
      nlinarith [sq_nonneg (‖vx (k + 1)‖ - ‖vy k‖)]
    nlinarith [mul_nonneg (norm_nonneg (vx (k + 1))) (norm_nonneg (vy k))]
  have hup2_s : Summable (fun k : ℕ =>
      star (vx k) * (((legendreU2Off (2 * k) : ℝ) : ℂ) * vy (k + 1))) := by
    have hy_sh : Summable (fun k : ℕ => ‖vy (k + 1)‖ ^ 2) := (summable_nat_add_iff 1).mpr hy2
    refine Summable.of_norm_bounded ((hx2.add hy_sh).mul_left (1 / 2)) fun k => ?_
    have ho0 : 0 ≤ legendreU2Off (2 * k) := by unfold legendreU2Off; positivity
    have ho1 := legendreU2Off_le_one_third (2 * k)
    rw [norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, norm_star]
    have hmul : ‖vx k‖ * ‖vy (k + 1)‖ ≤ (1 / 2 : ℝ) * (‖vx k‖ ^ 2 + ‖vy (k + 1)‖ ^ 2) := by
      nlinarith [sq_nonneg (‖vx k‖ - ‖vy (k + 1)‖)]
    nlinarith [mul_nonneg (norm_nonneg (vx k)) (norm_nonneg (vy (k + 1)))]
  have hshift1 := summable_and_tsum_shift_down hup1_s
  have hshift2 := summable_and_tsum_shift_down hup2_s
  rw [lp.inner_eq_tsum, lp.inner_eq_tsum]
  have hL : (∑' k : ℕ, ⟪(prolateInfPotentialLin c x) k, (y : ProlateL2) k⟫_ℂ) =
      ((c ^ 2 : ℝ) : ℂ) * (
        (∑' k : ℕ, ((legendreU2Diag (2 * k) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑' k : ℕ, ((legendreU2Off (2 * k) : ℝ) : ℂ) * star (vx (k + 1)) * vy k) +
        (∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * vy k) else 0)) := by
    have hcongr : ∀ k : ℕ,
        ⟪(prolateInfPotentialLin c x) k, (y : ProlateL2) k⟫_ℂ =
        ((c ^ 2 : ℝ) : ℂ) * (
          (((legendreU2Diag (2 * k) : ℝ) : ℂ) * star (vx k) * vy k +
            ((legendreU2Off (2 * k) : ℝ) : ℂ) * star (vx (k + 1)) * vy k) +
          (if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * vy ((k - 1) + 1)) else 0)) := by
      intro k
      simp only [RCLike.inner_apply, prolateInfPotentialLin, LinearMap.coe_mk, AddHom.coe_mk,
        prolateInfPotentialCoord, vx, vy]
      split_ifs with h
      · rw [Nat.sub_add_cancel h]; simp; ring
      · simp; ring
    rw [tsum_congr hcongr, tsum_mul_left]
    congr 1
    rw [(hdiag_s.add hup1_s).tsum_add hshift2.1, hdiag_s.tsum_add hup1_s]
    have h2 : (∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * vy ((k - 1) + 1)) else 0) =
        ∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * vy k) else 0 := by
      refine tsum_congr fun k => ?_
      split_ifs with h
      · rw [Nat.sub_add_cancel h]
      · rfl
    rw [h2]
  have hR : (∑' k : ℕ, ⟪(x : ProlateL2) k, (prolateInfPotentialLin c y) k⟫_ℂ) =
      ((c ^ 2 : ℝ) : ℂ) * (
        (∑' k : ℕ, ((legendreU2Diag (2 * k) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑' k : ℕ, star (vx k) * (((legendreU2Off (2 * k) : ℝ) : ℂ) * vy (k + 1))) +
        (∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * star (vx k) * vy (k - 1) else 0)) := by
    have hcongr : ∀ k : ℕ,
        ⟪(x : ProlateL2) k, (prolateInfPotentialLin c y) k⟫_ℂ =
        ((c ^ 2 : ℝ) : ℂ) * (
          (((legendreU2Diag (2 * k) : ℝ) : ℂ) * star (vx k) * vy k +
            star (vx k) * (((legendreU2Off (2 * k) : ℝ) : ℂ) * vy (k + 1))) +
          (if 0 < k then ((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * star (vx ((k - 1) + 1)) * vy (k - 1) else 0)) := by
      intro k
      simp only [RCLike.inner_apply, prolateInfPotentialLin, LinearMap.coe_mk, AddHom.coe_mk,
        prolateInfPotentialCoord, vx, vy]
      split_ifs with h
      · rw [Nat.sub_add_cancel h]; simp; ring
      · simp; ring
    rw [tsum_congr hcongr, tsum_mul_left]
    congr 1
    rw [(hdiag_s.add hup2_s).tsum_add hshift1.1, hdiag_s.tsum_add hup2_s]
    have h1 : (∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * star (vx ((k - 1) + 1)) * vy (k - 1) else 0) =
        ∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * star (vx k) * vy (k - 1) else 0 := by
      refine tsum_congr fun k => ?_
      split_ifs with h
      · rw [Nat.sub_add_cancel h]
      · rfl
    rw [h1]
  have hs1 : (∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * star (vx k) * vy (k - 1) else 0) =
      ∑' k : ℕ, ((legendreU2Off (2 * k) : ℝ) : ℂ) * star (vx (k + 1)) * vy k := by
    rw [← hshift1.2]
    refine tsum_congr fun k => ?_
    split_ifs with h
    · rw [Nat.sub_add_cancel h]
    · rfl
  have hs2 : (∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1)) : ℝ) : ℂ) * vy k) else 0) =
      ∑' k : ℕ, star (vx k) * (((legendreU2Off (2 * k) : ℝ) : ℂ) * vy (k + 1)) := by
    rw [← hshift2.2]
    refine tsum_congr fun k => ?_
    split_ifs with h
    · rw [Nat.sub_add_cancel h]
    · rfl
  rw [hL, hR, hs1, hs2]
  ring

/-- **Uniform Boundedness of `V_c = c² u²` on `ℓ²(ℕ, ℂ)` (`a = 0 < 1, b = 2 c²`).** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfpotential-norm-le" (title := "satograssmannian-connesprolateoperator: prolateInfPotential_norm_le")]
theorem prolateInfPotential_norm_le (c : ℝ) (x : prolateInfKineticOp.dom) :
    ‖prolateInfPotentialLin c x‖ ≤
      0 * ‖prolateInfKineticOp.op x‖ + (2 * c ^ 2) * ‖(x : ProlateL2)‖ := by
  rw [zero_mul, zero_add]
  have hRHS_nn : 0 ≤ (2 * c ^ 2) * ‖(x : ProlateL2)‖ := by positivity
  have hsq : ‖prolateInfPotentialLin c x‖ ^ 2 ≤ ((2 * c ^ 2) * ‖(x : ProlateL2)‖) ^ 2 := by
    rw [prolateL2_norm_sq_eq_tsum, mul_pow, prolateL2_norm_sq_eq_tsum]
    have hv := prolateL2_summable_norm_sq (x : ProlateL2)
    have hup_s : Summable (fun k : ℕ => (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2) :=
      ((summable_nat_add_iff 1).mpr hv).mul_left (1 / 9)
    have hlo := summable_and_tsum_shift_down (hv.mul_left (1 / 9))
    have hdom := ((hv.add hup_s).add hlo.1).mul_left (3 * c ^ 4)
    have htsum_lhs := prolateL2_summable_norm_sq (prolateInfPotentialLin c x)
    have hup_le : (∑' k : ℕ, (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2) ≤
        (1 / 9 : ℝ) * ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := by
      have hsplit := (hv.mul_left (1 / 9)).tsum_eq_zero_add
      rw [tsum_mul_left] at hsplit
      linarith [show 0 ≤ (1 / 9 : ℝ) * ‖(x : ProlateL2) 0‖ ^ 2 by positivity]
    have hlo_eq : (∑' k : ℕ, if 0 < k then (1 / 9 : ℝ) * ‖(x : ProlateL2) (k - 1)‖ ^ 2 else 0) =
        (1 / 9 : ℝ) * ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := by
      rw [hlo.2, tsum_mul_left]
    calc ∑' k : ℕ, ‖(prolateInfPotentialLin c x) k‖ ^ 2
        ≤ ∑' k : ℕ, 3 * c ^ 4 * (‖(x : ProlateL2) k‖ ^ 2 +
            (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2 +
            (if 0 < k then (1 / 9 : ℝ) * ‖(x : ProlateL2) (k - 1)‖ ^ 2 else 0)) :=
          Summable.tsum_le_tsum
            (prolateInfPotentialCoord_norm_sq_le c (fun k => (x : ProlateL2) k)) htsum_lhs hdom
      _ = 3 * c ^ 4 * ((∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2) +
            (∑' k : ℕ, (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2) +
            (∑' k : ℕ, if 0 < k then (1 / 9 : ℝ) * ‖(x : ProlateL2) (k - 1)‖ ^ 2 else 0)) := by
          rw [tsum_mul_left, (hv.add hup_s).tsum_add hlo.1, hv.tsum_add hup_s]
      _ ≤ 3 * c ^ 4 * ((∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2) +
            (1 / 9 : ℝ) * (∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2) +
            (1 / 9 : ℝ) * (∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2)) := by
          rw [hlo_eq]
          nlinarith [show 0 ≤ c ^ 4 by positivity]
      _ ≤ (2 * c ^ 2) ^ 2 * ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := by
          have hsum_nn : 0 ≤ ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := tsum_nonneg fun _ => sq_nonneg _
          nlinarith [show 0 ≤ c ^ 4 by positivity]
  nlinarith [norm_nonneg (prolateInfPotentialLin c x)]

/-- **Infinite-Dimensional Even-Parity Connes Prolate Operator `P_c = D_kin + V_c`
on `ℓ²(ℕ, ℂ)` (`RH-OPEN-3` Step 3c).** -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateinfop" (title := "satograssmannian-connesprolateoperator: prolateInfOp")]
noncomputable def prolateInfOp (c : ℝ) : SymmetricOp ProlateL2 :=
  prolateInfKineticOp.addCoupling (prolateInfPotentialLin c) (prolateInfPotential_symm c)

/-- **Kato–Rellich Self-Adjoint Closure on Infinite-Dimensional `ℓ²(ℕ, ℂ)`:**
For every finite cutoff `c ∈ ℝ`, the infinite-dimensional even-parity Connes prolate
operator `P_c = -∂_u((1 - u²) ∂_u) + c² u²` in the Legendre basis satisfies
`P_c + i μ I : dom(D_kin) → ℓ²(ℕ, ℂ)` bijective for all `|μ| > 2 c²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-katorellich-bijective" (title := "satograssmannian-connesprolateoperator: prolateInfOp_katoRellich_bijective")]
theorem prolateInfOp_katoRellich_bijective (c : ℝ) {μ : ℝ} (hμ : 2 * c ^ 2 < |μ|) :
    Function.Bijective (fun x : (prolateInfOp c).dom =>
      (prolateInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2)) :=
  katoRellich_closure prolateInfKineticOp prolateInfKineticOp_isSelfAdjoint
    (prolateInfPotentialLin c) (prolateInfPotential_symm c)
    (a := 0) (b := 2 * c ^ 2) (le_refl 0) (by norm_num) (by positivity)
    (prolateInfPotential_norm_le c) (by simpa using hμ)

/-- Every eigenvalue of the infinite-dimensional Connes prolate operator `prolateInfOp c`
on `ℓ²(ℕ, ℂ)` is purely real. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-eigenvalue-im-eq-zero" (title := "satograssmannian-connesprolateoperator: prolateInfOp_eigenvalue_im_eq_zero")]
theorem prolateInfOp_eigenvalue_im_eq_zero (c : ℝ) {lam : ℂ} {x : (prolateInfOp c).dom}
    (hx : (x : ProlateL2) ≠ 0) (heig : (prolateInfOp c).op x = lam • (x : ProlateL2)) :
    lam.im = 0 :=
  (prolateInfOp c).eigenvalue_im_eq_zero hx heig

/-- **Minimal Conditional Spectral Bridge for `prolateInfOp c`:**
Wires the unconditionally constructed infinite-dimensional operator
`prolateInfOp c = D_kin + V_c` directly into `RemainingGaps.katoRellich_spectral_bridge`.
Because `D_kin` self-adjointness and the relative bound `(a = 0 < 1, b = 2c²)` are
already discharged unconditionally, `SpectralRealization (prolateInfOp c) Ξ` is the
sole spectral hypothesis required to derive `AllRealZeros Ξ`, `Λ_dBN = 0`, and
nonnegativity of all finite Li sums. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-spectral-bridge" (title := "satograssmannian-connesprolateoperator: prolateInfOp_spectral_bridge")]
theorem prolateInfOp_spectral_bridge (c : ℝ) {Ξ : ℂ → ℂ} {Flow : ℝ → ℂ → ℂ}
    (hSpec : Signals.SatoGrassmannian.RemainingGaps.SpectralRealization (prolateInfOp c) Ξ)
    (hInit : Flow 0 = Ξ)
    (hForward : AllRealZeros (Flow 0) → ∀ s : ℝ, 0 ≤ s → AllRealZeros (Flow s))
    (hRT : 0 ≤ dBNConstant Flow)
    (hBdd : BddBelow { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (Flow s) }) :
    (∀ μ : ℝ, 2 * c ^ 2 < |μ| →
      Function.Bijective (fun x : (prolateInfOp c).dom =>
        (prolateInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2))) ∧
    AllRealZeros Ξ ∧
    dBNConstant Flow = 0 ∧
    (∀ (S : Finset ℂ) (n : ℕ),
      (∀ ρ ∈ S, ρ ≠ 0 ∧ Ξ (-Complex.I * (ρ - (1 / 2 : ℂ))) = 0) →
      0 ≤ ∑ ρ ∈ S, liSummand ρ n) := by
  have h := Signals.SatoGrassmannian.RemainingGaps.katoRellich_spectral_bridge
    prolateInfKineticOp prolateInfKineticOp_isSelfAdjoint
    (prolateInfPotentialLin c) (prolateInfPotential_symm c)
    (a := 0) (b := 2 * c ^ 2) (le_refl 0) (by norm_num) (by positivity)
    (prolateInfPotential_norm_le c) hSpec hInit hForward hRT hBdd
  exact ⟨fun _ hμ => prolateInfOp_katoRellich_bijective c hμ, h.2⟩

/-- **Exact `λ → ∞` Strong-Limit `SpectralRealization` Criterion:**
Given any sequence of finite-cutoff prolate operators `P_n := prolateInfOp (c n)`
(e.g. `c n = 2π λ_n²` with `λ_n → ∞`) and a candidate limiting symmetric operator
`P_inf : SymmetricOp ProlateL2`, if every zero `z` of `Ξ` admits a nonzero vector
`x ∈ dom(P_inf)` belonging to every `dom(P_n)` such that both
`P_n x → P_inf x` (strong operator convergence) and `P_n x → z • x` (vanishing
eigenvalue residual) in `ProlateL2`, then `SpectralRealization P_inf Ξ` holds and
hence `AllRealZeros Ξ` (RH) follows immediately. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinf-limit-spectral-realization" (title := "satograssmannian-connesprolateoperator: prolateInf_limit_spectral_realization")]
theorem prolateInf_limit_spectral_realization
    (c : ℕ → ℝ) (P_inf : SymmetricOp ProlateL2) (Ξ : ℂ → ℂ)
    (hLimit : ∀ z : ℂ, Ξ z = 0 →
      ∃ x : P_inf.dom,
        (x : ProlateL2) ≠ 0 ∧
        ∃ hdom : ∀ n : ℕ, (x : ProlateL2) ∈ (prolateInfOp (c n)).dom,
          Filter.Tendsto (fun n : ℕ => (prolateInfOp (c n)).op ⟨(x : ProlateL2), hdom n⟩)
            Filter.atTop (nhds (P_inf.op x)) ∧
          Filter.Tendsto (fun n : ℕ => (prolateInfOp (c n)).op ⟨(x : ProlateL2), hdom n⟩)
            Filter.atTop (nhds (z • (x : ProlateL2)))) :
    Signals.SatoGrassmannian.RemainingGaps.SpectralRealization P_inf Ξ ∧
    AllRealZeros Ξ := by
  have hSpec : Signals.SatoGrassmannian.RemainingGaps.SpectralRealization P_inf Ξ := by
    intro z hz
    obtain ⟨x, hx, hdom, htP, htz⟩ := hLimit z hz
    exact ⟨x, hx, tendsto_nhds_unique htP htz⟩
  exact ⟨hSpec, Signals.SatoGrassmannian.RemainingGaps.allRealZeros_of_spectral_realization hSpec⟩

/-! ### Baby Steps Toward Approximate Eigenvectors & Weyl Sequences -/

/-- Standard orthonormal basis vector `e_m ∈ ProlateL2 = ℓ²(ℕ, ℂ)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatebasis" (title := "satograssmannian-connesprolateoperator: prolateBasis")]
noncomputable def prolateBasis (m : ℕ) : ProlateL2 :=
  lp.single 2 m (1 : ℂ)

/-- Every standard basis vector `e_m` has unit norm in `ProlateL2`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatebasis-norm" (title := "satograssmannian-connesprolateoperator: prolateBasis_norm")]
theorem prolateBasis_norm (m : ℕ) : ‖prolateBasis m‖ = 1 := by
  unfold prolateBasis
  rw [lp.norm_single (by norm_num : (0 : ℝ≥0∞) < 2), norm_one]

/-- Every standard basis vector `e_m` lies in `prolateInfKineticDom` (so `dom(prolateInfOp c)`
contains all finitely supported sequences). -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatebasis-mem-dom" (title := "satograssmannian-connesprolateoperator: prolateBasis_mem_dom")]
theorem prolateBasis_mem_dom (m : ℕ) : prolateBasis m ∈ prolateInfKineticDom := by
  refine summable_of_ne_finset_zero (s := {m}) fun k hk => ?_
  have hne : k ≠ m := by simpa using hk
  simp [prolateBasis, lp.single_apply, hne]

/-- **Exact Tridiagonal Action on the Ground-State Mode `e₀`:**
`P_c e₀ = (c² / 3) e₀ + (c² · legendreU2Off 0) e₁`, with all coordinates `k ≥ 2` zero. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-zero-apply" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_zero_apply")]
theorem prolateInfOp_basis_zero_apply (c : ℝ) (k : ℕ) :
    ((prolateInfOp c).op ⟨prolateBasis 0, prolateBasis_mem_dom 0⟩) k =
      if k = 0 then ((c ^ 2 / 3 : ℝ) : ℂ)
      else if k = 1 then ((c ^ 2 * legendreU2Off 0 : ℝ) : ℂ)
      else 0 := by
  change ((prolateKinWeight k : ℝ) : ℂ) * (prolateBasis 0) k +
      prolateInfPotentialCoord c (fun j => (prolateBasis 0) j) k = _
  unfold prolateKinWeight prolateInfPotentialCoord prolateBasis legendreU2Diag
  cases k with
  | zero =>
      simp [lp.single_apply]
      ring
  | succ j =>
      cases j with
      | zero =>
          simp [lp.single_apply]
      | succ r =>
          simp [lp.single_apply]

/-- **Exact Weyl Residual Norm of `e₀`:**
`‖P_c e₀ - (c² / 3) e₀‖ = c² · legendreU2Off 0` identically on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-zero-residual-norm" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_zero_residual_norm")]
theorem prolateInfOp_basis_zero_residual_norm (c : ℝ) :
    ‖(prolateInfOp c).op ⟨prolateBasis 0, prolateBasis_mem_dom 0⟩ -
        ((c ^ 2 / 3 : ℝ) : ℂ) • prolateBasis 0‖ =
      c ^ 2 * legendreU2Off 0 := by
  have heq : (prolateInfOp c).op ⟨prolateBasis 0, prolateBasis_mem_dom 0⟩ -
        ((c ^ 2 / 3 : ℝ) : ℂ) • prolateBasis 0 =
      lp.single 2 1 ((c ^ 2 * legendreU2Off 0 : ℝ) : ℂ) := by
    ext k
    simp only [lp.coeFn_sub, lp.coeFn_smul, Pi.sub_apply, Pi.smul_apply, smul_eq_mul,
      prolateInfOp_basis_zero_apply]
    unfold prolateBasis
    cases k with
    | zero =>
        simp [lp.single_apply]
    | succ j =>
        cases j with
        | zero =>
            simp [lp.single_apply]
        | succ r =>
            simp [lp.single_apply]
  rw [heq, lp.norm_single (by norm_num : (0 : ℝ≥0∞) < 2), Complex.norm_real]
  have hnn : 0 ≤ c ^ 2 * legendreU2Off 0 := by
    unfold legendreU2Off
    positivity
  exact Real.norm_of_nonneg hnn

/-- **Fundamental Symmetric Residual Lower Bound (Weyl Inequality):**
For any symmetric operator `D` on a complex Hilbert space `H`, any `z : ℂ`, and any
`x ∈ dom(D)`, `|z.im| * ‖x‖ ≤ ‖D x - z • x‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-symmetricop-abs-im-mul-norm-le-residual" (title := "satograssmannian-connesprolateoperator: symmetricOp_abs_im_mul_norm_le_residual")]
theorem symmetricOp_abs_im_mul_norm_le_residual {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (D : SymmetricOp H) (z : ℂ) (x : D.dom) :
    |z.im| * ‖(x : H)‖ ≤ ‖D.op x - z • (x : H)‖ := by
  let Dshift : SymmetricOp H :=
    { dom := D.dom
      op := D.op - (z.re : ℂ) • D.dom.subtype
      symm := fun u v => by
        simp only [LinearMap.sub_apply, LinearMap.smul_apply, Submodule.coe_subtype,
          inner_sub_left, inner_sub_right, inner_smul_left, inner_smul_right,
          Complex.conj_ofReal]
        rw [D.symm u v] }
  have hdecomp : D.op x - z • (x : H) =
      Dshift.op x + (((-z.im : ℝ) : ℂ) * Complex.I) • (x : H) := by
    have hz : z = (z.re : ℂ) + (z.im : ℂ) * Complex.I := (Complex.re_add_im z).symm
    change D.op x - z • (x : H) =
      (D.op x - (z.re : ℂ) • (x : H)) + (((-z.im : ℝ) : ℂ) * Complex.I) • (x : H)
    nth_rw 1 [hz]
    rw [add_smul, sub_add_eq_sub_sub, Complex.ofReal_neg, neg_mul, neg_smul, sub_eq_add_neg]
  have hpyth := Dshift.norm_sq_add_smul_I (-z.im) x
  rw [← hdecomp] at hpyth
  have hsq : (|z.im| * ‖(x : H)‖) ^ 2 ≤ ‖D.op x - z • (x : H)‖ ^ 2 := by
    rw [mul_pow, sq_abs, hpyth]
    have hnn : 0 ≤ ‖Dshift.op x‖ ^ 2 := sq_nonneg _
    nlinarith
  nlinarith [mul_nonneg (abs_nonneg z.im) (norm_nonneg (x : H)),
    norm_nonneg (D.op x - z • (x : H))]

/-- **General Weyl-Sequence Reality Theorem (`P_inf`-Free):**
If a sequence of symmetric operators `P_n` admits unit approximate eigenvectors
`x_n ∈ dom(P_n)` with `‖P_n x_n - z • x_n‖ → 0`, then `z.im = 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-weyl-im-eq-zero-of-residual-tendsto-zero" (title := "satograssmannian-connesprolateoperator: weyl_im_eq_zero_of_residual_tendsto_zero")]
theorem weyl_im_eq_zero_of_residual_tendsto_zero {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (P : ℕ → SymmetricOp H) (z : ℂ)
    (x : ∀ n : ℕ, (P n).dom)
    (hunit : ∀ n : ℕ, ‖((x n : (P n).dom) : H)‖ = 1)
    (hres : Filter.Tendsto (fun n : ℕ => ‖(P n).op (x n) - z • ((x n : (P n).dom) : H)‖)
      Filter.atTop (nhds 0)) :
    z.im = 0 := by
  have hle : ∀ n : ℕ, |z.im| ≤ ‖(P n).op (x n) - z • ((x n : (P n).dom) : H)‖ := by
    intro n
    have h := symmetricOp_abs_im_mul_norm_le_residual (P n) z (x n)
    rwa [hunit n, mul_one] at h
  have habs_le : |z.im| ≤ 0 := ge_of_tendsto hres (Filter.Eventually.of_forall hle)
  exact abs_nonpos_iff.mp habs_le

/-- **`P_inf`-Free Weyl-Sequence Route to `AllRealZeros Ξ`:**
You do not even need to construct a limiting operator `P_inf` to prove `AllRealZeros Ξ`
(RH): if every zero `z` of `Ξ` admits a cutoff sequence `c : ℕ → ℝ` and unit vectors
`x_n ∈ prolateInfKineticDom` with `‖(prolateInfOp (c n)).op x_n - z • x_n‖ → 0`,
then `AllRealZeros Ξ` holds immediately. -/
@[blueprint "the:satograssmannian-connesprolateoperator-weyl-allrealzeros-of-prolateinf-weyl-sequence" (title := "satograssmannian-connesprolateoperator: weyl_allRealZeros_of_prolateInf_weyl_sequence")]
theorem weyl_allRealZeros_of_prolateInf_weyl_sequence (Ξ : ℂ → ℂ)
    (hWeyl : ∀ z : ℂ, Ξ z = 0 →
      ∃ (c : ℕ → ℝ) (x : ∀ n : ℕ, (prolateInfOp (c n)).dom),
        (∀ n : ℕ, ‖((x n : (prolateInfOp (c n)).dom) : ProlateL2)‖ = 1) ∧
        Filter.Tendsto (fun n : ℕ =>
          ‖(prolateInfOp (c n)).op (x n) - z • ((x n : (prolateInfOp (c n)).dom) : ProlateL2)‖)
          Filter.atTop (nhds 0)) :
    AllRealZeros Ξ := by
  intro z hz
  obtain ⟨c, x, hunit, hres⟩ := hWeyl z hz
  exact weyl_im_eq_zero_of_residual_tendsto_zero (fun n => prolateInfOp (c n)) z x hunit hres

/-- **Exact Tridiagonal Action on Every Basis Mode `e_m`:**
`P_c e_m = prolateDiagEntry c (2m) e_m + prolateEvenOffDiag c m e_{m+1}
  + (if 0 < m then prolateEvenOffDiag c (m - 1) e_{m-1} else 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-apply" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_apply")]
theorem prolateInfOp_basis_apply (c : ℝ) (m k : ℕ) :
    ((prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩) k =
      if k = m then ((prolateDiagEntry c (2 * m) : ℝ) : ℂ)
      else if k = m + 1 then ((prolateEvenOffDiag c m : ℝ) : ℂ)
      else if 0 < m ∧ k = m - 1 then ((prolateEvenOffDiag c (m - 1) : ℝ) : ℂ)
      else 0 := by
  change ((prolateKinWeight k : ℝ) : ℂ) * (prolateBasis m) k +
      prolateInfPotentialCoord c (fun j => (prolateBasis m) j) k = _
  unfold prolateKinWeight prolateInfPotentialCoord prolateBasis prolateDiagEntry prolateEvenOffDiag
  by_cases hkm : k = m
  · subst hkm
    by_cases hpos : 0 < k
    · have h2 : ¬ (k - 1 = k) := by omega
      simp [lp.single_apply, hpos, h2]
    · simp [lp.single_apply, hpos]
  · by_cases hk1 : k = m + 1
    · subst hk1
      have h2 : ¬ (m + 1 + 1 = m) := by omega
      have hpos : 0 < m + 1 := by omega
      simp [lp.single_apply, h2, hpos]
    · by_cases hk2 : 0 < m ∧ k = m - 1
      · obtain ⟨hmpos, hk_eq⟩ := hk2
        subst hk_eq
        have h1 : ¬ (m - 1 = m) := by omega
        have h2 : m - 1 + 1 = m := by omega
        by_cases hkpos : 0 < m - 1
        · have h3 : ¬ (m - 1 - 1 = m) := by omega
          simp [lp.single_apply, hmpos, h1, h2, hkpos, h3]
        · simp [lp.single_apply, hmpos, h1, h2, hkpos]
      · have h1 : ¬ (k + 1 = m) := by omega
        by_cases hkpos : 0 < k
        · have h2 : ¬ (k - 1 = m) := by omega
          simp [lp.single_apply, hkm, hk1, hk2, h1, hkpos, h2]
        · simp [lp.single_apply, hkm, hk1, hk2, h1, hkpos]

/-- **Exact Squared Weyl Residual Norm for Every Mode `e_m`:**
`‖P_c e_m - prolateDiagEntry c (2m) e_m‖²
  = prolateEvenOffDiag c m ^ 2 + (if 0 < m then prolateEvenOffDiag c (m - 1) ^ 2 else 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-residual-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_residual_norm_sq")]
theorem prolateInfOp_basis_residual_norm_sq (c : ℝ) (m : ℕ) :
    ‖(prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
        ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m‖ ^ 2 =
      prolateEvenOffDiag c m ^ 2 +
        (if 0 < m then prolateEvenOffDiag c (m - 1) ^ 2 else 0) := by
  let r : ProlateL2 := (prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
    ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m
  change ‖r‖ ^ 2 = _
  rw [prolateL2_norm_sq_eq_tsum r]
  have hterm : ∀ k : ℕ, ‖r k‖ ^ 2 =
      if k = m + 1 then prolateEvenOffDiag c m ^ 2
      else if 0 < m ∧ k = m - 1 then prolateEvenOffDiag c (m - 1) ^ 2
      else 0 := by
    intro k
    have hrk : r k = ((prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩) k -
        ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) * (prolateBasis m) k := rfl
    rw [hrk, prolateInfOp_basis_apply]
    unfold prolateBasis
    by_cases hkm : k = m
    · subst hkm
      have h2 : ¬ (0 < k ∧ k = k - 1) := by omega
      simp [lp.single_apply, h2]
    · by_cases hk1 : k = m + 1
      · subst hk1
        simp [lp.single_apply, Complex.norm_real, Real.norm_eq_abs, sq_abs]
      · by_cases hk2 : 0 < m ∧ k = m - 1
        · obtain ⟨hmpos, hk_eq⟩ := hk2
          subst hk_eq
          have h1 : ¬ (m - 1 = m) := by omega
          have h2 : ¬ (m - 1 = m + 1) := by omega
          simp [lp.single_apply, hmpos, h1, h2, Complex.norm_real, Real.norm_eq_abs, sq_abs]
        · simp [lp.single_apply, hkm, hk1, hk2]
  rw [tsum_congr hterm]
  have hsum_fin : (∑' k : ℕ,
      if k = m + 1 then prolateEvenOffDiag c m ^ 2
      else if 0 < m ∧ k = m - 1 then prolateEvenOffDiag c (m - 1) ^ 2
      else 0) =
      ∑ k ∈ ({m + 1, m - 1} : Finset ℕ),
        if k = m + 1 then prolateEvenOffDiag c m ^ 2
        else if 0 < m ∧ k = m - 1 then prolateEvenOffDiag c (m - 1) ^ 2
        else 0 := by
    refine tsum_eq_sum fun k hk => ?_
    have h1 : k ≠ m + 1 := fun h => hk (by simp [h])
    have h2 : k ≠ m - 1 := fun h => hk (by simp [h])
    simp [h1, h2]
  rw [hsum_fin, Finset.sum_pair (by omega : m + 1 ≠ m - 1)]
  by_cases hpos : 0 < m
  · have hne : ¬ (m - 1 = m + 1) := by omega
    simp [hpos, hne]
  · simp [hpos]

/-- **Uniform Mode-Independent Weyl Residual Bound:**
For every cutoff `c ∈ ℝ` and every mode `m : ℕ`,
`‖P_c e_m - prolateDiagEntry c (2m) e_m‖ ≤ c²`. In particular, at `c = 0`, every
basis vector `e_m` is an exact unit eigenpair of `P_0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-residual-norm-le" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_residual_norm_le")]
theorem prolateInfOp_basis_residual_norm_le (c : ℝ) (m : ℕ) :
    ‖(prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
        ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m‖ ≤ c ^ 2 := by
  have hsq : ‖(prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
        ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m‖ ^ 2 ≤ (c ^ 2) ^ 2 := by
    rw [prolateInfOp_basis_residual_norm_sq c m]
    have hoff_sq : ∀ k : ℕ, prolateEvenOffDiag c k ^ 2 ≤ (1 / 9 : ℝ) * c ^ 4 := by
      intro k
      unfold prolateEvenOffDiag
      have ho0 : 0 ≤ legendreU2Off (2 * k) := by unfold legendreU2Off; positivity
      have ho1 := legendreU2Off_le_one_third (2 * k)
      have hosq : legendreU2Off (2 * k) ^ 2 ≤ (1 / 9 : ℝ) := by nlinarith
      rw [mul_pow, show (c ^ 2) ^ 2 = c ^ 4 by ring]
      nlinarith [show 0 ≤ c ^ 4 by positivity]
    have h1 := hoff_sq m
    split_ifs with hpos
    · have h2 := hoff_sq (m - 1)
      nlinarith [show 0 ≤ c ^ 4 by positivity]
    · nlinarith [show 0 ≤ c ^ 4 by positivity]
  nlinarith [norm_nonneg ((prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
    ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m), sq_nonneg c]

/-- **Normalization Lemma for Weyl Sequences:**
If a sequence of nonzero trial vectors `y_n ∈ dom(P_n)` satisfies vanishing relative
residual `‖P_n y_n - z y_n‖ / ‖y_n‖ → 0`, then normalizing `x_n = ‖y_n‖⁻¹ • y_n`
produces a unit Weyl sequence and forces `z.im = 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-weyl-im-eq-zero-of-relative-residual-tendsto-zero" (title := "satograssmannian-connesprolateoperator: weyl_im_eq_zero_of_relative_residual_tendsto_zero")]
theorem weyl_im_eq_zero_of_relative_residual_tendsto_zero {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (P : ℕ → SymmetricOp H) (z : ℂ)
    (y : ∀ n : ℕ, (P n).dom)
    (hne : ∀ n : ℕ, ((y n : (P n).dom) : H) ≠ 0)
    (hrel : Filter.Tendsto (fun n : ℕ =>
      ‖(P n).op (y n) - z • ((y n : (P n).dom) : H)‖ / ‖((y n : (P n).dom) : H)‖)
      Filter.atTop (nhds 0)) :
    z.im = 0 := by
  let x : ∀ n : ℕ, (P n).dom := fun n =>
    ((‖((y n : (P n).dom) : H)‖⁻¹ : ℝ) : ℂ) • y n
  have hunit : ∀ n : ℕ, ‖((x n : (P n).dom) : H)‖ = 1 := by
    intro n
    have hpos : 0 < ‖((y n : (P n).dom) : H)‖ := norm_pos_iff.mpr (hne n)
    change ‖((‖((y n : (P n).dom) : H)‖⁻¹ : ℝ) : ℂ) • ((y n : (P n).dom) : H)‖ = 1
    rw [norm_smul, Complex.norm_real, Real.norm_of_nonneg (inv_nonneg.mpr hpos.le),
      inv_mul_cancel₀ hpos.ne']
  have hres : Filter.Tendsto (fun n : ℕ =>
      ‖(P n).op (x n) - z • ((x n : (P n).dom) : H)‖) Filter.atTop (nhds 0) := by
    refine hrel.congr fun n => ?_
    have hpos : 0 < ‖((y n : (P n).dom) : H)‖ := norm_pos_iff.mpr (hne n)
    change ‖(P n).op (y n) - z • ((y n : (P n).dom) : H)‖ / ‖((y n : (P n).dom) : H)‖ =
      ‖(P n).op (((‖((y n : (P n).dom) : H)‖⁻¹ : ℝ) : ℂ) • y n) -
        z • (((‖((y n : (P n).dom) : H)‖⁻¹ : ℝ) : ℂ) • ((y n : (P n).dom) : H))‖
    rw [map_smul, smul_comm z, ← smul_sub, norm_smul, Complex.norm_real,
      Real.norm_of_nonneg (inv_nonneg.mpr hpos.le), div_eq_inv_mul]
  exact weyl_im_eq_zero_of_residual_tendsto_zero P z x hunit hres

/-! ### Cycle 2: Exact Finite-to-Infinite Embedding & Boundary-Leakage Residual -/

/-- Zero-padded embedding of a finite-section vector `v ∈ EuclideanSpace ℂ (Fin N)`
into the infinite-dimensional Legendre sequence space `ProlateL2 = ℓ²(ℕ, ℂ)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateembed" (title := "satograssmannian-connesprolateoperator: prolateEmbed")]
noncomputable def prolateEmbed (N : ℕ) (v : EuclideanSpace ℂ (Fin N)) : ProlateL2 :=
  ⟨fun k : ℕ => if h : k < N then v ⟨k, h⟩ else 0, by
    refine memℓp_two_of_summable_norm_sq
      (summable_of_ne_finset_zero (s := Finset.range N) fun k hk => ?_)
    have hnot : ¬ k < N := by simpa using hk
    simp [hnot]⟩

/-- Every zero-padded vector `prolateEmbed N v` has finite support and hence lies in
`prolateInfKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateembed-mem-dom" (title := "satograssmannian-connesprolateoperator: prolateEmbed_mem_dom")]
theorem prolateEmbed_mem_dom (N : ℕ) (v : EuclideanSpace ℂ (Fin N)) :
    prolateEmbed N v ∈ prolateInfKineticDom := by
  refine summable_of_ne_finset_zero (s := Finset.range N) fun k hk => ?_
  have hnot : ¬ k < N := by simpa using hk
  change ‖((prolateKinWeight k : ℝ) : ℂ) * (if h : k < N then v ⟨k, h⟩ else 0)‖ ^ 2 = 0
  simp [hnot]

/-- `prolateEmbed N` is an isometric embedding `EuclideanSpace ℂ (Fin N) → ProlateL2`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateembed-norm" (title := "satograssmannian-connesprolateoperator: prolateEmbed_norm")]
theorem prolateEmbed_norm (N : ℕ) (v : EuclideanSpace ℂ (Fin N)) :
    ‖prolateEmbed N v‖ = ‖v‖ := by
  have hsq : ‖prolateEmbed N v‖ ^ 2 = ‖v‖ ^ 2 := by
    rw [prolateL2_norm_sq_eq_tsum, EuclideanSpace.norm_sq_eq]
    have hfin : (∑' k : ℕ, ‖(prolateEmbed N v) k‖ ^ 2) =
        ∑ k ∈ Finset.range N, ‖(prolateEmbed N v) k‖ ^ 2 := by
      refine tsum_eq_sum fun k hk => ?_
      have hnot : ¬ k < N := by simpa using hk
      change ‖if h : k < N then v ⟨k, h⟩ else 0‖ ^ 2 = 0
      simp [hnot]
    rw [hfin]
    refine Finset.sum_bij (fun k hk => ⟨k, Finset.mem_range.mp hk⟩) ?_ ?_ ?_ ?_
    · intro _ _; exact Finset.mem_univ _
    · intro _ _ _ _ hEq; exact congrArg Fin.val hEq
    · intro j _; exact ⟨j.1, Finset.mem_range.mpr j.isLt, Fin.ext rfl⟩
    · intro k hk
      have hlt : k < N := Finset.mem_range.mp hk
      change ‖if h : k < N then v ⟨k, h⟩ else 0‖ ^ 2 = ‖v ⟨k, hlt⟩‖ ^ 2
      simp [hlt]
  nlinarith [norm_nonneg (prolateEmbed N v), norm_nonneg v]

/-- **Exact Single-Coordinate Boundary Leakage Identity:**
For every `N ≥ 1`, `c : ℝ`, and `v ∈ EuclideanSpace ℂ (Fin N)`, the discrepancy between
applying the infinite-dimensional operator `prolateInfOp c` to the zero-padded vector
and applying the finite-section operator `prolateEvenOp c N` then zero-padding is supported
exclusively on coordinate `k = N`:
`P_c (ι_N v) - ι_N (P_c^(N) v) = lp.single 2 N (c² · legendreU2Off (2(N-1)) · v_{N-1})`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-embed-sub-embed-op" (title := "satograssmannian-connesprolateoperator: prolateInfOp_embed_sub_embed_op")]
theorem prolateInfOp_embed_sub_embed_op (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) :
    (prolateInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_dom N v⟩ -
        prolateEmbed N ((prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩) =
      lp.single 2 N (((c ^ 2 * legendreU2Off (2 * (N - 1)) : ℝ) : ℂ) * v ⟨N - 1, by omega⟩) := by
  ext k
  have hLHS : ((prolateInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_dom N v⟩ -
        prolateEmbed N ((prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩)) k =
      ((prolateKinWeight k : ℝ) : ℂ) * (if h : k < N then v ⟨k, h⟩ else 0) +
        prolateInfPotentialCoord c (fun j => if h : j < N then v ⟨j, h⟩ else 0) k -
      (if h : k < N then
        (((2 * (k : ℝ)) * (2 * (k : ℝ) + 1) : ℝ) : ℂ) * v ⟨k, h⟩ +
          prolateEvenPotentialCoord c N v ⟨k, h⟩
      else 0) := rfl
  rw [hLHS, lp.single_apply, Pi.single_apply]
  by_cases hlt : k < N
  · have hne : k ≠ N := by omega
    have hprev_lt : k - 1 < N := by omega
    simp only [hlt, hne, hprev_lt, ↓reduceDIte, ↓reduceIte, prolateKinWeight,
      prolateInfPotentialCoord, prolateEvenPotentialCoord]
    by_cases h1 : k + 1 < N
    · by_cases h0 : 0 < k
      · simp [h1, h0]
      · simp [h1, h0]
    · by_cases h0 : 0 < k
      · simp [h1, h0]
      · simp [h1, h0]
  · by_cases heq : k = N
    · subst heq
      have hpos : 0 < k := by omega
      have hlt_prev : k - 1 < k := by omega
      have hnot_succ : ¬ k + 1 < k := by omega
      simp only [lt_self_iff_false, hnot_succ, hpos, hlt_prev, ↓reduceDIte, ↓reduceIte,
        prolateInfPotentialCoord, mul_zero, zero_add, add_zero, sub_zero]
      push_cast
      ring
    · have hgt : N < k := by omega
      have hnot_succ : ¬ k + 1 < N := by omega
      have hnot_prev : ¬ k - 1 < N := by omega
      have hpos : 0 < k := by omega
      simp [hlt, heq, hnot_succ, hnot_prev, hpos, prolateInfPotentialCoord]

/-- **Exact Boundary-Leakage Norm:**
`‖P_c (ι_N v) - ι_N (P_c^(N) v)‖ = c² · legendreU2Off (2(N-1)) · ‖v_{N-1}‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-embed-boundary-leakage-norm" (title := "satograssmannian-connesprolateoperator: prolateInfOp_embed_boundary_leakage_norm")]
theorem prolateInfOp_embed_boundary_leakage_norm (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) :
    ‖(prolateInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_dom N v⟩ -
        prolateEmbed N ((prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩)‖ =
      c ^ 2 * legendreU2Off (2 * (N - 1)) * ‖v ⟨N - 1, by omega⟩‖ := by
  rw [prolateInfOp_embed_sub_embed_op c hN v,
    lp.norm_single (by norm_num : (0 : ℝ≥0∞) < 2), norm_mul, Complex.norm_real]
  have hnn : 0 ≤ c ^ 2 * legendreU2Off (2 * (N - 1)) := by
    unfold legendreU2Off
    positivity
  rw [Real.norm_of_nonneg hnn]

/-- **Finite-Section Eigenpair Weyl Residual Bound:**
If `v ∈ EuclideanSpace ℂ (Fin N)` is an eigenvector of `prolateEvenOp c N` with
eigenvalue `lam`, then its zero-padded embedding into `ProlateL2` is an approximate
eigenvector of `prolateInfOp c` with residual bounded uniformly by
`(1 / 3) · c² · ‖v_{N-1}‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-embed-eigenpair-residual-le" (title := "satograssmannian-connesprolateoperator: prolateInfOp_embed_eigenpair_residual_le")]
theorem prolateInfOp_embed_eigenpair_residual_le (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) (lam : ℂ)
    (heig : (prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩ = lam • v) :
    ‖(prolateInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_dom N v⟩ -
        lam • prolateEmbed N v‖ ≤
      (1 / 3 : ℝ) * c ^ 2 * ‖v ⟨N - 1, by omega⟩‖ := by
  have hsmul : prolateEmbed N ((prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩) =
      lam • prolateEmbed N v := by
    rw [heig]
    ext k
    change (if h : k < N then (lam • v) ⟨k, h⟩ else 0) =
      lam * (if h : k < N then v ⟨k, h⟩ else 0)
    split_ifs <;> simp
  rw [← hsmul, prolateInfOp_embed_boundary_leakage_norm c hN v]
  have ho := legendreU2Off_le_one_third (2 * (N - 1))
  have hnn : 0 ≤ c ^ 2 * ‖v ⟨N - 1, by omega⟩‖ := by positivity
  nlinarith

/-! ### Cycle 3: Operator Core — Graph-Norm Convergence of Finite Truncations -/

/-- Orthogonal projection `T_N : ProlateL2 → ProlateL2` truncating to modes `k < N`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatetrunc" (title := "satograssmannian-connesprolateoperator: prolateTrunc")]
noncomputable def prolateTrunc (N : ℕ) (x : ProlateL2) : ProlateL2 :=
  ⟨fun k : ℕ => if k < N then x k else 0, by
    refine memℓp_two_of_summable_norm_sq
      (summable_of_ne_finset_zero (s := Finset.range N) fun k hk => ?_)
    have hnot : ¬ k < N := by simpa using hk
    simp [hnot]⟩

/-- Every finite truncation `prolateTrunc N x` belongs to `prolateInfKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatetrunc-mem-dom" (title := "satograssmannian-connesprolateoperator: prolateTrunc_mem_dom")]
theorem prolateTrunc_mem_dom (N : ℕ) (x : ProlateL2) :
    prolateTrunc N x ∈ prolateInfKineticDom := by
  refine summable_of_ne_finset_zero (s := Finset.range N) fun k hk => ?_
  have hnot : ¬ k < N := by simpa using hk
  change ‖((prolateKinWeight k : ℝ) : ℂ) * (if k < N then x k else 0)‖ ^ 2 = 0
  simp [hnot]

/-- Generic `ℓ²` tail convergence helper: if `Summable f` with `f ≥ 0`, then
`∑' k, (if k < N then 0 else f k) → 0` as `N → ∞`. -/
lemma tsum_tail_tendsto_zero {f : ℕ → ℝ} (hf : Summable f) (hnn : ∀ k, 0 ≤ f k) :
    Filter.Tendsto (fun N : ℕ => ∑' k : ℕ, if k < N then (0 : ℝ) else f k)
      Filter.atTop (nhds 0) := by
  have hEq : ∀ N : ℕ, (∑' k : ℕ, if k < N then (0 : ℝ) else f k) =
      (∑' k : ℕ, f k) - ∑ k ∈ Finset.range N, f k := by
    intro N
    have hsum := hf.sum_add_tsum_nat_add N
    have htail : (∑' k : ℕ, if k < N then (0 : ℝ) else f k) = ∑' k : ℕ, f (k + N) := by
      have hs : Summable (fun k : ℕ => if k < N then (0 : ℝ) else f k) :=
        Summable.of_nonneg_of_le (fun k => by split_ifs <;> [exact le_rfl; exact hnn k])
          (fun k => by split_ifs <;> [exact hnn k; exact le_rfl]) hf
      have hsplit := hs.sum_add_tsum_nat_add N
      have hhead : ∑ k ∈ Finset.range N, (if k < N then (0 : ℝ) else f k) = 0 :=
        Finset.sum_eq_zero fun k hk => by simp [Finset.mem_range.mp hk]
      have hrest : (∑' k : ℕ, if k + N < N then (0 : ℝ) else f (k + N)) = ∑' k : ℕ, f (k + N) :=
        tsum_congr fun k => by simp [show ¬ k + N < N by omega]
      rw [hhead, zero_add, hrest] at hsplit
      exact hsplit.symm
    rw [htail]
    linarith
  have hTend := hf.hasSum.tendsto_sum_nat
  have hSub := hTend.const_sub (∑' k : ℕ, f k)
  rw [sub_self] at hSub
  exact hSub.congr (fun N => (hEq N).symm)

/-- **`ℓ²` Norm Convergence of Finite Truncations:**
For every `x ∈ ProlateL2`, `‖x - prolateTrunc N x‖ → 0` as `N → ∞`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatetrunc-norm-sub-tendsto-zero" (title := "satograssmannian-connesprolateoperator: prolateTrunc_norm_sub_tendsto_zero")]
theorem prolateTrunc_norm_sub_tendsto_zero (x : ProlateL2) :
    Filter.Tendsto (fun N : ℕ => ‖x - prolateTrunc N x‖) Filter.atTop (nhds 0) := by
  have hsq : Filter.Tendsto (fun N : ℕ => ‖x - prolateTrunc N x‖ ^ 2) Filter.atTop (nhds 0) := by
    have hEq : ∀ N : ℕ, ‖x - prolateTrunc N x‖ ^ 2 =
        ∑' k : ℕ, if k < N then (0 : ℝ) else ‖x k‖ ^ 2 := by
      intro N
      rw [prolateL2_norm_sq_eq_tsum]
      refine tsum_congr fun k => ?_
      change ‖x k - (if k < N then x k else 0)‖ ^ 2 = _
      split_ifs <;> simp
    exact (tsum_tail_tendsto_zero (prolateL2_summable_norm_sq x) (fun _ => sq_nonneg _)).congr
      (fun N => (hEq N).symm)
  have hsqrt := hsq.sqrt
  rw [Real.sqrt_zero] at hsqrt
  exact hsqrt.congr (fun N => Real.sqrt_sq (norm_nonneg _))

/-- **Operator-Core Graph-Norm Convergence for `prolateInfOp c` (`RH-OPEN-3` Cycle 3):**
For every cutoff `c ∈ ℝ` and every `x ∈ prolateInfKineticDom`, the finite truncations
`prolateTrunc N x` satisfy both `‖x - T_N x‖ → 0` and `‖P_c x - P_c (T_N x)‖ → 0` as
`N → ∞`, proving unconditionally that the finitely supported sequences form an
**operator core** for `prolateInfOp c` on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-trunc-tendsto" (title := "satograssmannian-connesprolateoperator: prolateInfOp_trunc_tendsto")]
theorem prolateInfOp_trunc_tendsto (c : ℝ) (x : prolateInfKineticDom) :
    Filter.Tendsto (fun N : ℕ => ‖(x : ProlateL2) - prolateTrunc N (x : ProlateL2)‖)
      Filter.atTop (nhds 0) ∧
    Filter.Tendsto (fun N : ℕ =>
      ‖(prolateInfOp c).op x -
        (prolateInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_dom N (x : ProlateL2)⟩‖)
      Filter.atTop (nhds 0) := by
  have hx_tend := prolateTrunc_norm_sub_tendsto_zero (x : ProlateL2)
  refine ⟨hx_tend, ?_⟩
  let dx : ℕ → prolateInfKineticDom := fun N =>
    ⟨(x : ProlateL2) - prolateTrunc N (x : ProlateL2),
      prolateInfKineticDom.sub_mem x.2 (prolateTrunc_mem_dom N (x : ProlateL2))⟩
  have hkin_tend : Filter.Tendsto (fun N : ℕ => ‖prolateInfKineticOp.op (dx N)‖)
      Filter.atTop (nhds 0) := by
    have hsq : Filter.Tendsto (fun N : ℕ => ‖prolateInfKineticOp.op (dx N)‖ ^ 2)
        Filter.atTop (nhds 0) := by
      have hEq : ∀ N : ℕ, ‖prolateInfKineticOp.op (dx N)‖ ^ 2 =
          ∑' k : ℕ, if k < N then (0 : ℝ) else ‖((prolateKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k‖ ^ 2 := by
        intro N
        rw [prolateL2_norm_sq_eq_tsum]
        refine tsum_congr fun k => ?_
        change ‖((prolateKinWeight k : ℝ) : ℂ) *
            ((x : ProlateL2) k - (if k < N then (x : ProlateL2) k else 0))‖ ^ 2 = _
        split_ifs <;> simp
      exact (tsum_tail_tendsto_zero x.2 (fun _ => sq_nonneg _)).congr (fun N => (hEq N).symm)
    have hsqrt := hsq.sqrt
    rw [Real.sqrt_zero] at hsqrt
    exact hsqrt.congr (fun N => Real.sqrt_sq (norm_nonneg _))
  have hbound : ∀ N : ℕ,
      ‖(prolateInfOp c).op x -
        (prolateInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_dom N (x : ProlateL2)⟩‖ ≤
      ‖prolateInfKineticOp.op (dx N)‖ + (2 * c ^ 2) * ‖(x : ProlateL2) - prolateTrunc N (x : ProlateL2)‖ := by
    intro N
    have hsub : (prolateInfOp c).op x -
        (prolateInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_dom N (x : ProlateL2)⟩ =
        prolateInfKineticOp.op (dx N) + prolateInfPotentialLin c (dx N) := by
      ext k
      change (((prolateKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
            prolateInfPotentialCoord c (fun j => (x : ProlateL2) j) k) -
          (((prolateKinWeight k : ℝ) : ℂ) * (prolateTrunc N (x : ProlateL2)) k +
            prolateInfPotentialCoord c (fun j => (prolateTrunc N (x : ProlateL2)) j) k) =
        ((prolateKinWeight k : ℝ) : ℂ) * ((x : ProlateL2) k - (prolateTrunc N (x : ProlateL2)) k) +
          prolateInfPotentialCoord c (fun j => (x : ProlateL2) j - (prolateTrunc N (x : ProlateL2)) j) k
      unfold prolateInfPotentialCoord
      split_ifs <;> ring
    rw [hsub]
    have hpot := prolateInfPotential_norm_le c (dx N)
    rw [zero_mul, zero_add] at hpot
    exact (norm_add_le _ _).trans (add_le_add_right hpot _)
  have hRHS_tend : Filter.Tendsto (fun N : ℕ =>
      ‖prolateInfKineticOp.op (dx N)‖ + (2 * c ^ 2) * ‖(x : ProlateL2) - prolateTrunc N (x : ProlateL2)‖)
      Filter.atTop (nhds 0) := by
    simpa using hkin_tend.add (hx_tend.const_mul (2 * c ^ 2))
  exact squeeze_zero (fun _ => norm_nonneg _) hbound hRHS_tend

/-! ### Cycle 4: Exact `c = 0` Spectrum, Nonnegativity, & Core-Extension Uniqueness -/

/-- **Exact `c = 0` Eigenpairs:** Every standard basis vector `e_m` is an exact unit
eigenvector of `prolateInfOp 0` with eigenvalue `prolateKinWeight m = 2m(2m+1)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-zero-basis-exact-eigenpair" (title := "satograssmannian-connesprolateoperator: prolateInfOp_zero_basis_exact_eigenpair")]
theorem prolateInfOp_zero_basis_exact_eigenpair (m : ℕ) :
    (prolateInfOp 0).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ =
      ((prolateKinWeight m : ℝ) : ℂ) • prolateBasis m := by
  ext k
  rw [prolateInfOp_basis_apply]
  unfold prolateDiagEntry prolateEvenOffDiag prolateBasis prolateKinWeight
  by_cases hkm : k = m
  · subst hkm
    simp [lp.single_apply]
  · by_cases hk1 : k = m + 1
    · subst hk1
      simp [lp.single_apply]
    · by_cases hk2 : 0 < m ∧ k = m - 1
      · simp [lp.single_apply, hk2, Pi.single_apply]
      · simp [lp.single_apply, hk2, hkm, hk1]

/-- **Nonnegativity of Every `c = 0` Eigenvalue:**
Every eigenvalue `lam` of `prolateInfOp 0` on `ℓ²(ℕ, ℂ)` is real and nonnegative. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-zero-eigenvalue-nonneg" (title := "satograssmannian-connesprolateoperator: prolateInfOp_zero_eigenvalue_nonneg")]
theorem prolateInfOp_zero_eigenvalue_nonneg {lam : ℂ} {x : (prolateInfOp 0).dom}
    (hx : (x : ProlateL2) ≠ 0) (heig : (prolateInfOp 0).op x = lam • (x : ProlateL2)) :
    lam.im = 0 ∧ 0 ≤ lam.re := by
  have him : lam.im = 0 := prolateInfOp_eigenvalue_im_eq_zero 0 hx heig
  refine ⟨him, ?_⟩
  have hinner_eq : (⟪(prolateInfOp 0).op x, (x : ProlateL2)⟫_ℂ).re =
      ∑' k : ℕ, prolateKinWeight k * ‖(x : ProlateL2) k‖ ^ 2 := by
    rw [lp.inner_eq_tsum]
    have hsumm : Summable (fun k : ℕ => ⟪((prolateInfOp 0).op x) k, (x : ProlateL2) k⟫_ℂ) := by
      refine lp.summable_inner (𝕜 := ℂ) ((prolateInfOp 0).op x) (x : ProlateL2)
    rw [Complex.re_tsum hsumm]
    refine tsum_congr fun k => ?_
    have hop_k : ((prolateInfOp 0).op x) k =
        ((prolateKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k := by
      change ((prolateKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
        prolateInfPotentialCoord 0 (fun j => (x : ProlateL2) j) k = _
      simp [prolateInfPotentialCoord]
    rw [hop_k]
    simp only [RCLike.inner_apply, map_mul, Complex.conj_ofReal, Complex.mul_re, Complex.mul_im,
      Complex.ofReal_re, Complex.ofReal_im, Complex.conj_re, Complex.conj_im,
      zero_mul, sub_zero, add_zero, Complex.sq_norm, Complex.normSq_apply]
    ring
  have hinner_nn : 0 ≤ (⟪(prolateInfOp 0).op x, (x : ProlateL2)⟫_ℂ).re := by
    rw [hinner_eq]
    exact tsum_nonneg fun k => mul_nonneg (by unfold prolateKinWeight; positivity) (sq_nonneg _)
  have hlam_inner : (⟪(prolateInfOp 0).op x, (x : ProlateL2)⟫_ℂ).re =
      lam.re * ‖(x : ProlateL2)‖ ^ 2 := by
    rw [heig, inner_smul_left, inner_self_eq_norm_sq_to_K]
    simp only [Complex.mul_re, Complex.conj_re, Complex.conj_im, him, neg_zero, zero_mul, sub_zero]
    have hnorm_re : ((‖(x : ProlateL2)‖ : ℂ) ^ 2).re = ‖(x : ProlateL2)‖ ^ 2 := by norm_cast
    exact congrArg (lam.re * ·) hnorm_re
  have hnorm_pos : 0 < ‖(x : ProlateL2)‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hx)
  nlinarith

/-- **Operator-Core Extension Uniqueness:**
If a continuous linear map `T : prolateInfKineticDom → ProlateL2` (in graph norm) agrees
with `prolateInfOp c` on every finite truncation `prolateTrunc N x`, then it agrees on
every `x ∈ prolateInfKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-eq-of-trunc-eq" (title := "satograssmannian-connesprolateoperator: prolateInfOp_eq_of_trunc_eq")]
theorem prolateInfOp_eq_of_trunc_eq (c : ℝ) (f : prolateInfKineticDom → ProlateL2)
    (x : prolateInfKineticDom)
    (hagree : ∀ N : ℕ,
      f ⟨prolateTrunc N (x : ProlateL2), prolateTrunc_mem_dom N (x : ProlateL2)⟩ =
        (prolateInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_dom N (x : ProlateL2)⟩)
    (htend : Filter.Tendsto (fun N : ℕ =>
      f ⟨prolateTrunc N (x : ProlateL2), prolateTrunc_mem_dom N (x : ProlateL2)⟩)
      Filter.atTop (nhds (f x))) :
    f x = (prolateInfOp c).op x := by
  have hP_tend : Filter.Tendsto (fun N : ℕ =>
      (prolateInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
        prolateTrunc_mem_dom N (x : ProlateL2)⟩)
      Filter.atTop (nhds ((prolateInfOp c).op x)) := by
    rw [tendsto_iff_norm_sub_tendsto_zero]
    have h2 := (prolateInfOp_trunc_tendsto c x).2
    exact h2.congr fun N => by rw [norm_sub_rev]
  have htend' : Filter.Tendsto (fun N : ℕ =>
      (prolateInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
        prolateTrunc_mem_dom N (x : ProlateL2)⟩)
      Filter.atTop (nhds (f x)) :=
    htend.congr fun N => hagree N
  exact tendsto_nhds_unique htend' hP_tend

/-! ### Cycle 5: Resolvent Norm Bound & Continuity in `c²` -/

/-- **Infinite-Dimensional Resolvent Lower Bound:**
For every cutoff `c ∈ ℝ`, every `μ ≠ 0`, and every `x ∈ dom(prolateInfOp c)`,
`‖x‖ ≤ ‖(P_c + i μ I) x‖ / |μ|`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-resolvent-norm-le" (title := "satograssmannian-connesprolateoperator: prolateInfOp_resolvent_norm_le")]
theorem prolateInfOp_resolvent_norm_le (c : ℝ) {μ : ℝ} (hμ : μ ≠ 0)
    (x : (prolateInfOp c).dom) :
    ‖(x : ProlateL2)‖ ≤
      ‖(prolateInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2)‖ / |μ| := by
  have hpyth := (prolateInfOp c).norm_sq_add_smul_I μ x
  have hμ_pos : 0 < |μ| := abs_pos.mpr hμ
  rw [le_div_iff₀ hμ_pos]
  have hsq : (‖(x : ProlateL2)‖ * |μ|) ^ 2 ≤
      ‖(prolateInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2)‖ ^ 2 := by
    rw [mul_pow, sq_abs, hpyth]
    nlinarith [sq_nonneg ‖(prolateInfOp c).op x‖]
  nlinarith [mul_nonneg (norm_nonneg (x : ProlateL2)) (abs_nonneg μ),
    norm_nonneg ((prolateInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2))]

/-- **Cutoff-Parameter Continuity of `prolateInfOp c`:**
For any two cutoffs `c₁, c₂ ∈ ℝ` and any `x ∈ prolateInfKineticDom`,
`‖P_{c₁} x - P_{c₂} x‖ ≤ 2 |c₁² - c₂²| ‖x‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-sub-norm-le" (title := "satograssmannian-connesprolateoperator: prolateInfOp_sub_norm_le")]
theorem prolateInfOp_sub_norm_le (c₁ c₂ : ℝ) (x : prolateInfKineticDom) :
    ‖(prolateInfOp c₁).op x - (prolateInfOp c₂).op x‖ ≤
      2 * |c₁ ^ 2 - c₂ ^ 2| * ‖(x : ProlateL2)‖ := by
  let d : ℝ := Real.sqrt |c₁ ^ 2 - c₂ ^ 2|
  have hd_sq : d ^ 2 = |c₁ ^ 2 - c₂ ^ 2| := Real.sq_sqrt (abs_nonneg _)
  have hrel : (prolateInfOp c₁).op x - (prolateInfOp c₂).op x =
      (if c₂ ^ 2 ≤ c₁ ^ 2 then (1 : ℂ) else -1) • prolateInfPotentialLin d x := by
    ext k
    change (((prolateKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
          prolateInfPotentialCoord c₁ (fun j => (x : ProlateL2) j) k) -
        (((prolateKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
          prolateInfPotentialCoord c₂ (fun j => (x : ProlateL2) j) k) =
      (if c₂ ^ 2 ≤ c₁ ^ 2 then (1 : ℂ) else -1) *
        prolateInfPotentialCoord d (fun j => (x : ProlateL2) j) k
    unfold prolateInfPotentialCoord
    by_cases hle : c₂ ^ 2 ≤ c₁ ^ 2
    · have habs : d ^ 2 = c₁ ^ 2 - c₂ ^ 2 := by rw [hd_sq, abs_of_nonneg (by linarith)]
      have habsC : ((d ^ 2 : ℝ) : ℂ) = ((c₁ ^ 2 : ℝ) : ℂ) - ((c₂ ^ 2 : ℝ) : ℂ) := by
        exact_mod_cast habs
      simp only [hle, ↓reduceIte, one_mul, habsC]
      split_ifs <;> ring
    · have habs : d ^ 2 = -(c₁ ^ 2 - c₂ ^ 2) := by
        rw [hd_sq, abs_of_neg (by linarith)]
      have habsC : ((d ^ 2 : ℝ) : ℂ) = -(((c₁ ^ 2 : ℝ) : ℂ) - ((c₂ ^ 2 : ℝ) : ℂ)) := by
        exact_mod_cast habs
      simp only [hle, ↓reduceIte, neg_mul, one_mul, habsC]
      split_ifs <;> ring
  rw [hrel, norm_smul]
  have hunit : ‖if c₂ ^ 2 ≤ c₁ ^ 2 then (1 : ℂ) else -1‖ = 1 := by
    split_ifs <;> simp
  rw [hunit, one_mul]
  have hpot := prolateInfPotential_norm_le d x
  rw [zero_mul, zero_add, hd_sq] at hpot
  exact hpot

/-! ### Cycle 6: Odd-Parity Legendre Block Matrix Elements & Positivity -/

/-- Diagonal entry `(k, k)` of the odd-parity (`m = 2k + 1`) tridiagonal block of `P_c`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateodddiagentry" (title := "satograssmannian-connesprolateoperator: prolateOddDiagEntry")]
def prolateOddDiagEntry (c : ℝ) (k : ℕ) : ℝ :=
  prolateDiagEntry c (2 * k + 1)

/-- Off-diagonal entry `(k, k+1)` of the odd-parity (`m = 2k + 1`) tridiagonal block of `P_c`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddoffdiag" (title := "satograssmannian-connesprolateoperator: prolateOddOffDiag")]
noncomputable def prolateOddOffDiag (c : ℝ) (k : ℕ) : ℝ :=
  c ^ 2 * legendreU2Off (2 * k + 1)

/-- Strict positivity of every odd-parity diagonal entry (even at `c = 0`, since `(2k+1)(2k+2) ≥ 2`). -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateodddiagentry-pos" (title := "satograssmannian-connesprolateoperator: prolateOddDiagEntry_pos")]
theorem prolateOddDiagEntry_pos (c : ℝ) (k : ℕ) :
    0 < prolateOddDiagEntry c k := by
  unfold prolateOddDiagEntry prolateDiagEntry
  have h1 : 0 < ((2 * k + 1 : ℕ) : ℝ) * (((2 * k + 1 : ℕ) : ℝ) + 1) := by positivity
  have h2 : 0 ≤ c ^ 2 * legendreU2Diag (2 * k + 1) :=
    mul_nonneg (sq_nonneg c) (legendreU2Diag_pos (2 * k + 1)).le
  linarith

/-- Strict positivity of every odd-parity off-diagonal entry for `c ≠ 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddoffdiag-pos" (title := "satograssmannian-connesprolateoperator: prolateOddOffDiag_pos")]
theorem prolateOddOffDiag_pos {c : ℝ} (hc : c ≠ 0) (k : ℕ) :
    0 < prolateOddOffDiag c k := by
  unfold prolateOddOffDiag legendreU2Off
  have hc2 : 0 < c ^ 2 := sq_pos_of_ne_zero hc
  have hden2 : 0 < Real.sqrt ((2 * ((2 * k + 1 : ℕ) : ℝ) + 1) * (2 * ((2 * k + 1 : ℕ) : ℝ) + 5)) :=
    Real.sqrt_pos.mpr (by positivity)
  exact mul_pos hc2 (div_pos (by positivity) (mul_pos (by positivity) hden2))

/-- Exact odd-parity diagonal shift recurrence: `α_{2k}² + α_{2k+1}² = ⟨P̂_{2k+1}, u² P̂_{2k+1}⟩`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-legendreshiftcoeff-odd-sq-add-prev" (title := "satograssmannian-connesprolateoperator: legendreShiftCoeff_odd_sq_add_prev")]
theorem legendreShiftCoeff_odd_sq_add_prev (k : ℕ) :
    legendreShiftCoeff (2 * k) ^ 2 + legendreShiftCoeff (2 * k + 1) ^ 2 =
      legendreU2Diag (2 * k + 1) := by
  have h := legendreShiftCoeff_sq_add_prev (2 * k + 1) (by omega)
  simp only [Nat.add_sub_cancel] at h
  linarith

/-! ### Cycle 7: Odd-Parity Gram Factorization & Strict Positive Definiteness -/

/-- Finite-section quadratic form of the odd-parity (`m = 2k + 1`) Legendre truncation
of `P_c = -∂_u((1 - u²) ∂_u) + c² u²` for vector `x : ℕ → ℝ` supported on `k < N`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddquadform" (title := "satograssmannian-connesprolateoperator: prolateOddQuadForm")]
noncomputable def prolateOddQuadForm (c : ℝ) (N : ℕ) (x : ℕ → ℝ) : ℝ :=
  (∑ k ∈ Finset.range N, prolateOddDiagEntry c k * (x k) ^ 2) +
    2 * ∑ k ∈ Finset.range (N - 1), prolateOddOffDiag c k * x k * x (k + 1)

/-- **Exact Odd-Parity Gram Factorization:**
For every cutoff `c ∈ ℝ`, `N : ℕ`, and `x` with `x N = 0`,
`Q_{c,odd}^(N)(x) = ∑_{k < N} (2k+1)(2k+2) x_k² + c² ((α₀ x₀)² + ∑_{j < N} (α_{2j+1} x_j + α_{2j+2} x_{j+1})²)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddquadform-eq-kinetic-add-gram" (title := "satograssmannian-connesprolateoperator: prolateOddQuadForm_eq_kinetic_add_gram")]
theorem prolateOddQuadForm_eq_kinetic_add_gram (c : ℝ) :
    ∀ (N : ℕ) (x : ℕ → ℝ), x N = 0 →
      prolateOddQuadForm c N x =
        (∑ k ∈ Finset.range N, (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) * (x k) ^ 2) +
          c ^ 2 * ((legendreShiftCoeff 0 * x 0) ^ 2 +
            ∑ j ∈ Finset.range N,
              (legendreShiftCoeff (2 * j + 1) * x j +
                legendreShiftCoeff (2 * j + 2) * x (j + 1)) ^ 2) := by
  intro N
  induction N with
  | zero =>
      intro x hx
      simp [prolateOddQuadForm, hx]
  | succ n ih =>
      intro x hx
      cases n with
      | zero =>
          unfold prolateOddQuadForm prolateOddDiagEntry prolateDiagEntry
          simp [hx]
          have hdiag0 := legendreShiftCoeff_odd_sq_add_prev 0
          rw [← hdiag0]
          ring
      | succ m =>
          let x' : ℕ → ℝ := fun k => if k = m + 1 then 0 else x k
          have hx'_top : x' (m + 1) = 0 := by simp [x']
          have hx'_zero : x' 0 = x 0 := by simp [x']
          have ih' := ih x' hx'_top
          have hdiag_split :
              ∑ k ∈ Finset.range (m + 2), prolateOddDiagEntry c k * (x k) ^ 2 =
                (∑ k ∈ Finset.range (m + 1), prolateOddDiagEntry c k * (x' k) ^ 2) +
                  prolateOddDiagEntry c (m + 1) * (x (m + 1)) ^ 2 := by
            rw [Finset.sum_range_succ]
            congr 1
            refine Finset.sum_congr rfl fun k hk => ?_
            simp [x', Nat.ne_of_lt (Finset.mem_range.mp hk)]
          have hoff_split :
              ∑ k ∈ Finset.range (m + 1), prolateOddOffDiag c k * x k * x (k + 1) =
                (∑ k ∈ Finset.range m, prolateOddOffDiag c k * x' k * x' (k + 1)) +
                  prolateOddOffDiag c m * x m * x (m + 1) := by
            rw [Finset.sum_range_succ]
            congr 1
            refine Finset.sum_congr rfl fun k hk => ?_
            have hk_lt : k < m := Finset.mem_range.mp hk
            have hne1 : k ≠ m + 1 := by omega
            have hne2 : k ≠ m := by omega
            simp [x', hne1, hne2]
          have hkin_split :
              ∑ k ∈ Finset.range (m + 2), (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) * (x k) ^ 2 =
                (∑ k ∈ Finset.range (m + 1), (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) * (x' k) ^ 2) +
                  (2 * ((m + 1 : ℕ) : ℝ) + 1) * (2 * ((m + 1 : ℕ) : ℝ) + 2) * (x (m + 1)) ^ 2 := by
            rw [Finset.sum_range_succ]
            congr 1
            refine Finset.sum_congr rfl fun k hk => ?_
            simp [x', Nat.ne_of_lt (Finset.mem_range.mp hk)]
          have hgram_split :
              ∑ j ∈ Finset.range (m + 2),
                (legendreShiftCoeff (2 * j + 1) * x j +
                  legendreShiftCoeff (2 * j + 2) * x (j + 1)) ^ 2 =
              (∑ j ∈ Finset.range (m + 1),
                (legendreShiftCoeff (2 * j + 1) * x' j +
                  legendreShiftCoeff (2 * j + 2) * x' (j + 1)) ^ 2) +
              (2 * legendreShiftCoeff (2 * m + 1) * legendreShiftCoeff (2 * m + 2) * x m * x (m + 1) +
                (legendreShiftCoeff (2 * m + 2) ^ 2 + legendreShiftCoeff (2 * (m + 1) + 1) ^ 2) *
                  (x (m + 1)) ^ 2) := by
            rw [Finset.sum_range_succ, Finset.sum_range_succ, Finset.sum_range_succ]
            have hprefix :
                ∑ j ∈ Finset.range m,
                  (legendreShiftCoeff (2 * j + 1) * x j +
                    legendreShiftCoeff (2 * j + 2) * x (j + 1)) ^ 2 =
                ∑ j ∈ Finset.range m,
                  (legendreShiftCoeff (2 * j + 1) * x' j +
                    legendreShiftCoeff (2 * j + 2) * x' (j + 1)) ^ 2 := by
              refine Finset.sum_congr rfl fun j hj => ?_
              have hj_lt : j < m := Finset.mem_range.mp hj
              have hne1 : j ≠ m + 1 := by omega
              have hne2 : j ≠ m := by omega
              simp [x', hne1, hne2]
            have hxm : x' m = x m := by simp [x']
            rw [hprefix, hxm, hx'_top, hx]
            have hidx : 2 * (m + 1) = 2 * m + 2 := by omega
            rw [hidx]
            ring
          unfold prolateOddQuadForm at ih' ⊢
          simp only [Nat.add_sub_cancel] at ih' ⊢
          rw [hdiag_split, hoff_split, hkin_split, hgram_split, ← hx'_zero]
          have hdiag_m1 :
              legendreShiftCoeff (2 * m + 2) ^ 2 + legendreShiftCoeff (2 * (m + 1) + 1) ^ 2 =
                legendreU2Diag (2 * (m + 1) + 1) := by
            have h := legendreShiftCoeff_odd_sq_add_prev (m + 1)
            have hidx : 2 * (m + 1) = 2 * m + 2 := by omega
            rwa [hidx] at h
          have hoff_m :
              2 * legendreShiftCoeff (2 * m + 1) * legendreShiftCoeff (2 * m + 2) * x m * x (m + 1) =
                2 * legendreU2Off (2 * m + 1) * x m * x (m + 1) := by
            have hm := legendreShiftCoeff_mul_succ (2 * m + 1)
            calc 2 * legendreShiftCoeff (2 * m + 1) * legendreShiftCoeff (2 * m + 2) * x m * x (m + 1)
                = 2 * (legendreShiftCoeff (2 * m + 1) * legendreShiftCoeff (2 * m + 1 + 1)) * x m * x (m + 1) := by ring
              _ = 2 * legendreU2Off (2 * m + 1) * x m * x (m + 1) := by rw [hm]
          rw [hdiag_m1, hoff_m]
          unfold prolateOddDiagEntry prolateDiagEntry prolateOddOffDiag at ih' ⊢
          push_cast at ih' ⊢
          linarith

/-- **Strict Positive Definiteness of Every Odd-Parity Truncation (Even at `c = 0`):** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddquadform-pos" (title := "satograssmannian-connesprolateoperator: prolateOddQuadForm_pos")]
theorem prolateOddQuadForm_pos (c : ℝ) {N : ℕ}
    (x : ℕ → ℝ) (hxN : x N = 0) (hxne : ∃ k < N, x k ≠ 0) :
    0 < prolateOddQuadForm c N x := by
  rw [prolateOddQuadForm_eq_kinetic_add_gram c N x hxN]
  obtain ⟨k, hkN, hxk⟩ := hxne
  have hk_pos : 0 < (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) * (x k) ^ 2 := by
    have hx2 : 0 < (x k) ^ 2 := sq_pos_of_ne_zero hxk
    positivity
  have hkin_pos : 0 < ∑ j ∈ Finset.range N, (2 * (j : ℝ) + 1) * (2 * (j : ℝ) + 2) * (x j) ^ 2 :=
    lt_of_lt_of_le hk_pos
      (Finset.single_le_sum
        (f := fun j : ℕ => (2 * (j : ℝ) + 1) * (2 * (j : ℝ) + 2) * (x j) ^ 2)
        (fun j _ => by positivity) (Finset.mem_range.mpr hkN))
  have hgram_nn : 0 ≤ c ^ 2 * ((legendreShiftCoeff 0 * x 0) ^ 2 +
      ∑ j ∈ Finset.range N,
        (legendreShiftCoeff (2 * j + 1) * x j +
          legendreShiftCoeff (2 * j + 2) * x (j + 1)) ^ 2) :=
    mul_nonneg (sq_nonneg c) (add_nonneg (sq_nonneg _) (Finset.sum_nonneg fun _ _ => sq_nonneg _))
  linarith

/-! ### Cycle 8: Odd-Parity Uniform Spectral Gap `≥ 2` & `c²`-Monotonicity -/

/-- **Uniform Odd-Parity Spectral Gap (`λ₀^odd(c) ≥ 2`):**
For every cutoff `c ∈ ℝ`, every `N : ℕ`, and every vector `x` with `x N = 0`,
`Q_{c,odd}^(N)(x) ≥ 2 ∑_{k < N} x_k²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddquadform-ge-two-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateOddQuadForm_ge_two_norm_sq")]
theorem prolateOddQuadForm_ge_two_norm_sq (c : ℝ) (N : ℕ) (x : ℕ → ℝ) (hxN : x N = 0) :
    2 * (∑ k ∈ Finset.range N, (x k) ^ 2) ≤ prolateOddQuadForm c N x := by
  rw [prolateOddQuadForm_eq_kinetic_add_gram c N x hxN]
  have hkin : 2 * (∑ k ∈ Finset.range N, (x k) ^ 2) ≤
      ∑ k ∈ Finset.range N, (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) * (x k) ^ 2 := by
    rw [Finset.mul_sum]
    refine Finset.sum_le_sum fun k _ => ?_
    have hk : (0 : ℝ) ≤ (k : ℝ) := Nat.cast_nonneg k
    have hc2 : (2 : ℝ) ≤ (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) := by nlinarith
    exact mul_le_mul_of_nonneg_right hc2 (sq_nonneg _)
  have hgram_nn : 0 ≤ c ^ 2 * ((legendreShiftCoeff 0 * x 0) ^ 2 +
      ∑ j ∈ Finset.range N,
        (legendreShiftCoeff (2 * j + 1) * x j +
          legendreShiftCoeff (2 * j + 2) * x (j + 1)) ^ 2) :=
    mul_nonneg (sq_nonneg c) (add_nonneg (sq_nonneg _) (Finset.sum_nonneg fun _ _ => sq_nonneg _))
  linarith

/-- **Odd-Parity Cutoff-Parameter Monotonicity in `c²`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddquadform-mono-c-sq" (title := "satograssmannian-connesprolateoperator: prolateOddQuadForm_mono_c_sq")]
theorem prolateOddQuadForm_mono_c_sq {c₁ c₂ : ℝ} (hc : c₁ ^ 2 ≤ c₂ ^ 2)
    (N : ℕ) (x : ℕ → ℝ) (hxN : x N = 0) :
    prolateOddQuadForm c₁ N x ≤ prolateOddQuadForm c₂ N x := by
  rw [prolateOddQuadForm_eq_kinetic_add_gram c₁ N x hxN,
    prolateOddQuadForm_eq_kinetic_add_gram c₂ N x hxN]
  have hgram_nn : 0 ≤ (legendreShiftCoeff 0 * x 0) ^ 2 +
      ∑ j ∈ Finset.range N,
        (legendreShiftCoeff (2 * j + 1) * x j +
          legendreShiftCoeff (2 * j + 2) * x (j + 1)) ^ 2 :=
    add_nonneg (sq_nonneg _) (Finset.sum_nonneg fun _ _ => sq_nonneg _)
  nlinarith

/-! ### Cycle 13: Odd-Parity Ground-State Variational Sandwich `2 ≤ λ₀^odd(c) ≤ 2 + 3/5 c²` -/

/-- **Exact Odd-Parity Ground-State Trial Energy:**
Evaluating `prolateOddQuadForm c N` on the unit vector `e₀ = (1, 0, ...)` yields
`2 + (3 / 5) * c²` identically for every truncation depth `N ≥ 1`, completing the
two-sided sandwich `2 ≤ λ₀^odd(c) ≤ 2 + (3 / 5) * c²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddquadform-unit-zero" (title := "satograssmannian-connesprolateoperator: prolateOddQuadForm_unit_zero")]
theorem prolateOddQuadForm_unit_zero (c : ℝ) {N : ℕ} (hN : 1 ≤ N) :
    prolateOddQuadForm c N (fun k => if k = 0 then 1 else 0) = 2 + (3 / 5 : ℝ) * c ^ 2 := by
  have hxN : (if N = 0 then (1 : ℝ) else 0) = 0 := by simp [show N ≠ 0 by omega]
  rw [prolateOddQuadForm_eq_kinetic_add_gram c N _ hxN]
  have hkin : ∑ k ∈ Finset.range N,
      (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) * (if k = 0 then (1 : ℝ) else 0) ^ 2 = 2 := by
    rw [Finset.sum_eq_single 0]
    · norm_num
    · intro k _ hk; simp [hk]
    · intro h0; exact absurd (Finset.mem_range.mpr (by omega)) h0
  have hgram : ∑ j ∈ Finset.range N,
      (legendreShiftCoeff (2 * j + 1) * (if j = 0 then (1 : ℝ) else 0) +
        legendreShiftCoeff (2 * j + 2) * (if j + 1 = 0 then (1 : ℝ) else 0)) ^ 2 =
      legendreShiftCoeff 1 ^ 2 := by
    rw [Finset.sum_eq_single 0]
    · simp
    · intro j _ hj; simp [hj]
    · intro h0; exact absurd (Finset.mem_range.mpr (by omega)) h0
  rw [hkin, hgram]
  simp only [↓reduceIte, mul_one]
  have hdiag := legendreShiftCoeff_odd_sq_add_prev 0
  rw [hdiag]
  unfold legendreU2Diag
  norm_num
  ring

/-! ### Cycle 14: Infinite-Dimensional Odd-Parity Kinetic Operator on `ℓ²(ℕ, ℂ)` -/

/-- Kinetic diagonal weight `λ_k^odd = (2k+1)(2k+2)` for odd-parity Legendre modes. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddkinweight" (title := "satograssmannian-connesprolateoperator: prolateOddKinWeight")]
def prolateOddKinWeight (k : ℕ) : ℝ :=
  (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2)

/-- Uniform spectral gap `2 ≤ (2k+1)(2k+2)` for every odd-parity mode `k : ℕ`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddkinweight-ge-two" (title := "satograssmannian-connesprolateoperator: prolateOddKinWeight_ge_two")]
theorem prolateOddKinWeight_ge_two (k : ℕ) : 2 ≤ prolateOddKinWeight k := by
  unfold prolateOddKinWeight
  have hk : (0 : ℝ) ≤ (k : ℝ) := Nat.cast_nonneg k
  nlinarith

/-- Maximal odd-parity Sobolev/Legendre domain
`dom(D_kin^odd) = { x ∈ ℓ²(ℕ) | ∑ |(2k+1)(2k+2) x_k|² < ∞ }`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddkineticdom" (title := "satograssmannian-connesprolateoperator: prolateOddKineticDom")]
def prolateOddKineticDom : Submodule ℂ ProlateL2 where
  carrier := { x : ProlateL2 | Summable (fun k : ℕ => ‖((prolateOddKinWeight k : ℝ) : ℂ) * x k‖ ^ 2) }
  zero_mem' := by
    simp only [Set.mem_ofPred_eq, lp.coeFn_zero, Pi.zero_apply, mul_zero, norm_zero,
      ne_eq, OfNat.ofNat_ne_zero, not_false_eq_true, zero_pow]
    exact summable_zero
  add_mem' := by
    intro x y hx hy
    refine Summable.of_nonneg_of_le (fun _ => sq_nonneg _) (fun k => ?_)
      ((hx.add hy).mul_left 2)
    have hadd : ((prolateOddKinWeight k : ℝ) : ℂ) * (x + y) k =
        ((prolateOddKinWeight k : ℝ) : ℂ) * x k + ((prolateOddKinWeight k : ℝ) : ℂ) * y k := by
      simp [mul_add]
    rw [hadd]
    have h1 := norm_add_le (((prolateOddKinWeight k : ℝ) : ℂ) * x k)
      (((prolateOddKinWeight k : ℝ) : ℂ) * y k)
    have h2 : ‖((prolateOddKinWeight k : ℝ) : ℂ) * x k + ((prolateOddKinWeight k : ℝ) : ℂ) * y k‖ ^ 2 ≤
        (‖((prolateOddKinWeight k : ℝ) : ℂ) * x k‖ + ‖((prolateOddKinWeight k : ℝ) : ℂ) * y k‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) h1 2
    nlinarith [sq_nonneg (‖((prolateOddKinWeight k : ℝ) : ℂ) * x k‖ -
      ‖((prolateOddKinWeight k : ℝ) : ℂ) * y k‖)]
  smul_mem' := by
    intro r x hx
    refine Summable.of_nonneg_of_le (fun _ => sq_nonneg _) (fun k => ?_)
      (hx.mul_left (‖r‖ ^ 2))
    have hsm : ((prolateOddKinWeight k : ℝ) : ℂ) * (r • x) k =
        r * (((prolateOddKinWeight k : ℝ) : ℂ) * x k) := by
      simp [mul_left_comm]
    rw [hsm, norm_mul, mul_pow]

/-- Infinite-dimensional odd-parity diagonal Legendre Laplacian
`D_kin^odd = diag((2k+1)(2k+2))` on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddkineticop" (title := "satograssmannian-connesprolateoperator: prolateOddKineticOp")]
noncomputable def prolateOddKineticOp : SymmetricOp ProlateL2 where
  dom := prolateOddKineticDom
  op :=
    { toFun := fun x =>
        ⟨fun k : ℕ => ((prolateOddKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k,
          memℓp_two_of_summable_norm_sq x.2⟩
      map_add' := fun x y => by
        ext k
        simp only [lp.coeFn_add, Pi.add_apply, Submodule.coe_add, mul_add]
      map_smul' := fun r x => by
        ext k
        simp [mul_left_comm] }
  symm := fun x y => by
    rw [lp.inner_eq_tsum, lp.inner_eq_tsum]
    refine tsum_congr fun k => ?_
    simp [RCLike.inner_apply, map_mul, Complex.conj_ofReal]
    ring

/-- **Self-Adjointness of `D_kin^odd` on `ℓ²(ℕ, ℂ)` (Cycle 14):**
For every `μ ≠ 0` and `y ∈ ℓ²(ℕ, ℂ)`, `x_k = y_k / ((2k+1)(2k+2) + iμ)` belongs to
`prolateOddKineticDom` and satisfies `(D_kin^odd + i μ I) x = y`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddkineticop-isselfadjoint" (title := "satograssmannian-connesprolateoperator: prolateOddKineticOp_isSelfAdjoint")]
theorem prolateOddKineticOp_isSelfAdjoint :
    prolateOddKineticOp.IsSelfAdjoint := by
  intro μ hμ y
  let denom : ℕ → ℂ := fun k => ((prolateOddKinWeight k : ℝ) : ℂ) + (μ : ℂ) * Complex.I
  have hden_sq : ∀ k : ℕ, ‖denom k‖ ^ 2 = prolateOddKinWeight k ^ 2 + μ ^ 2 := by
    intro k
    rw [Complex.sq_norm, Complex.normSq_apply]
    simp only [denom, Complex.add_re, Complex.ofReal_re, Complex.mul_re, Complex.I_re,
      Complex.ofReal_im, Complex.I_im, mul_zero, mul_one, sub_zero, add_zero,
      Complex.add_im, Complex.mul_im, zero_add]
    ring
  have hμ2_pos : 0 < μ ^ 2 := sq_pos_of_ne_zero hμ
  have hden_pos : ∀ k : ℕ, 0 < ‖denom k‖ ^ 2 := fun k => by
    rw [hden_sq k]; nlinarith [sq_nonneg (prolateOddKinWeight k)]
  have hden_ne : ∀ k : ℕ, denom k ≠ 0 := fun k h0 => by
    have := hden_pos k; rw [h0, norm_zero, zero_pow two_ne_zero] at this; linarith
  have hSumm_y := prolateL2_summable_norm_sq y
  have hx_mem : Memℓp (fun k : ℕ => y k / denom k) 2 := by
    refine memℓp_two_of_summable_norm_sq
      (Summable.of_nonneg_of_le (fun _ => sq_nonneg _) (fun k => ?_) (hSumm_y.mul_left ((μ ^ 2)⁻¹)))
    rw [norm_div, div_pow]
    have hge : μ ^ 2 ≤ ‖denom k‖ ^ 2 := by
      rw [hden_sq k]; nlinarith [sq_nonneg (prolateOddKinWeight k)]
    calc ‖y k‖ ^ 2 / ‖denom k‖ ^ 2
        ≤ ‖y k‖ ^ 2 / μ ^ 2 := div_le_div_of_nonneg_left (sq_nonneg _) hμ2_pos hge
      _ = (μ ^ 2)⁻¹ * ‖y k‖ ^ 2 := by ring
  let xL2 : ProlateL2 := ⟨fun k => y k / denom k, hx_mem⟩
  have hx_dom : xL2 ∈ prolateOddKineticDom := by
    refine Summable.of_nonneg_of_le (fun _ => sq_nonneg _) (fun k => ?_) hSumm_y
    change ‖((prolateOddKinWeight k : ℝ) : ℂ) * (y k / denom k)‖ ^ 2 ≤ ‖y k‖ ^ 2
    rw [norm_mul, norm_div, Complex.norm_real, mul_pow, div_pow,
      show ‖prolateOddKinWeight k‖ ^ 2 = prolateOddKinWeight k ^ 2 by rw [Real.norm_eq_abs, sq_abs]]
    have hle : prolateOddKinWeight k ^ 2 ≤ ‖denom k‖ ^ 2 := by
      rw [hden_sq k]; nlinarith
    calc prolateOddKinWeight k ^ 2 * (‖y k‖ ^ 2 / ‖denom k‖ ^ 2)
        = (prolateOddKinWeight k ^ 2 / ‖denom k‖ ^ 2) * ‖y k‖ ^ 2 := by ring
      _ ≤ 1 * ‖y k‖ ^ 2 :=
          mul_le_mul_of_nonneg_right ((div_le_one (hden_pos k)).mpr hle) (sq_nonneg _)
      _ = ‖y k‖ ^ 2 := one_mul _
  refine ⟨⟨xL2, hx_dom⟩, ?_⟩
  ext k
  change ((prolateOddKinWeight k : ℝ) : ℂ) * (y k / denom k) +
      ((μ : ℂ) * Complex.I) * (y k / denom k) = y k
  rw [← add_mul]
  exact mul_div_cancel₀ (y k) (hden_ne k)

/-! ### Cycle 15: Infinite-Dimensional Odd-Parity Potential `V_c^odd = c² u²` on `ℓ²(ℕ, ℂ)` -/

/-- Infinite tridiagonal odd-parity `c² u²` potential coordinate action on `ℕ → ℂ`. -/
noncomputable def prolateOddInfPotentialCoord (c : ℝ) (v : ℕ → ℂ) (k : ℕ) : ℂ :=
  ((c ^ 2 : ℝ) : ℂ) *
    (((legendreU2Diag (2 * k + 1) : ℝ) : ℂ) * v k +
      ((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * v (k + 1) +
      (if 0 < k then ((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * v (k - 1) else 0))

/-- Pointwise quadratic bound for `prolateOddInfPotentialCoord`. -/
lemma prolateOddInfPotentialCoord_norm_sq_le (c : ℝ) (v : ℕ → ℂ) (k : ℕ) :
    ‖prolateOddInfPotentialCoord c v k‖ ^ 2 ≤
      3 * c ^ 4 * (‖v k‖ ^ 2 + (1 / 9 : ℝ) * ‖v (k + 1)‖ ^ 2 +
        (if 0 < k then (1 / 9 : ℝ) * ‖v (k - 1)‖ ^ 2 else 0)) := by
  unfold prolateOddInfPotentialCoord
  rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (sq_nonneg c), mul_pow,
    show (c ^ 2) ^ 2 = c ^ 4 by ring]
  set t1 : ℂ := ((legendreU2Diag (2 * k + 1) : ℝ) : ℂ) * v k
  set t2 : ℂ := ((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * v (k + 1)
  set t3 : ℂ := if 0 < k then ((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * v (k - 1) else 0
  have htri : ‖t1 + t2 + t3‖ ^ 2 ≤ 3 * (‖t1‖ ^ 2 + ‖t2‖ ^ 2 + ‖t3‖ ^ 2) := by
    have h1 : ‖t1 + t2 + t3‖ ≤ ‖t1‖ + ‖t2‖ + ‖t3‖ := by
      calc ‖t1 + t2 + t3‖ ≤ ‖t1 + t2‖ + ‖t3‖ := norm_add_le _ _
        _ ≤ (‖t1‖ + ‖t2‖) + ‖t3‖ := by linarith [norm_add_le t1 t2]
    have h2 : ‖t1 + t2 + t3‖ ^ 2 ≤ (‖t1‖ + ‖t2‖ + ‖t3‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) h1 2
    nlinarith [sq_nonneg (‖t1‖ - ‖t2‖), sq_nonneg (‖t2‖ - ‖t3‖), sq_nonneg (‖t1‖ - ‖t3‖)]
  have ht1 : ‖t1‖ ^ 2 ≤ ‖v k‖ ^ 2 := by
    dsimp only [t1]
    rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (legendreU2Diag_pos _).le, mul_pow]
    have hd1 := legendreU2Diag_le_one (2 * k + 1)
    have hd0 := (legendreU2Diag_pos (2 * k + 1)).le
    exact mul_le_of_le_one_left (sq_nonneg _) (by nlinarith)
  have ht2 : ‖t2‖ ^ 2 ≤ (1 / 9 : ℝ) * ‖v (k + 1)‖ ^ 2 := by
    dsimp only [t2]
    have ho0 : 0 ≤ legendreU2Off (2 * k + 1) := by unfold legendreU2Off; positivity
    have ho1 := legendreU2Off_le_one_third (2 * k + 1)
    rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, mul_pow]
    exact mul_le_mul_of_nonneg_right (by nlinarith) (sq_nonneg _)
  have ht3 : ‖t3‖ ^ 2 ≤ (if 0 < k then (1 / 9 : ℝ) * ‖v (k - 1)‖ ^ 2 else 0) := by
    dsimp only [t3]
    split_ifs with h
    · have ho0 : 0 ≤ legendreU2Off (2 * (k - 1) + 1) := by unfold legendreU2Off; positivity
      have ho1 := legendreU2Off_le_one_third (2 * (k - 1) + 1)
      rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, mul_pow]
      exact mul_le_mul_of_nonneg_right (by nlinarith) (sq_nonneg _)
    · simp
  nlinarith [show 0 ≤ c ^ 4 by positivity]

/-- Uniform `ℓ²` membership of `prolateOddInfPotentialCoord c v` for any `v ∈ ℓ²(ℕ, ℂ)`. -/
lemma prolateOddInfPotentialCoord_memℓp (c : ℝ) (v : ProlateL2) :
    Memℓp (prolateOddInfPotentialCoord c (fun k => v k)) 2 := by
  have hv := prolateL2_summable_norm_sq v
  have hup : Summable (fun k : ℕ => (1 / 9 : ℝ) * ‖v (k + 1)‖ ^ 2) :=
    ((summable_nat_add_iff 1).mpr hv).mul_left (1 / 9)
  have hlo : Summable (fun k : ℕ => if 0 < k then (1 / 9 : ℝ) * ‖v (k - 1)‖ ^ 2 else 0) :=
    (summable_and_tsum_shift_down (hv.mul_left (1 / 9))).1
  have hdom := ((hv.add hup).add hlo).mul_left (3 * c ^ 4)
  exact memℓp_two_of_summable_norm_sq
    (Summable.of_nonneg_of_le (fun _ => sq_nonneg _)
      (prolateOddInfPotentialCoord_norm_sq_le c (fun k => v k)) hdom)

/-- Infinite-dimensional odd-parity bounded symmetric perturbation `V_c^odd = c² u²`
on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddinfpotentiallin" (title := "satograssmannian-connesprolateoperator: prolateOddInfPotentialLin")]
noncomputable def prolateOddInfPotentialLin (c : ℝ) :
    prolateOddKineticOp.dom →ₗ[ℂ] ProlateL2 where
  toFun x := ⟨prolateOddInfPotentialCoord c (fun k => (x : ProlateL2) k),
    prolateOddInfPotentialCoord_memℓp c (x : ProlateL2)⟩
  map_add' x y := by
    ext k
    change prolateOddInfPotentialCoord c (fun j => (x : ProlateL2) j + (y : ProlateL2) j) k =
      prolateOddInfPotentialCoord c (fun j => (x : ProlateL2) j) k +
        prolateOddInfPotentialCoord c (fun j => (y : ProlateL2) j) k
    unfold prolateOddInfPotentialCoord
    split_ifs <;> ring
  map_smul' r x := by
    ext k
    change prolateOddInfPotentialCoord c (fun j => r * (x : ProlateL2) j) k =
      r * prolateOddInfPotentialCoord c (fun j => (x : ProlateL2) j) k
    unfold prolateOddInfPotentialCoord
    split_ifs <;> ring

/-- **Symmetry of `V_c^odd = c² u²` on `ℓ²(ℕ, ℂ)` (Cycle 15).** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfpotential-symm" (title := "satograssmannian-connesprolateoperator: prolateOddInfPotential_symm")]
theorem prolateOddInfPotential_symm (c : ℝ) (x y : prolateOddKineticOp.dom) :
    ⟪prolateOddInfPotentialLin c x, (y : ProlateL2)⟫_ℂ =
      ⟪(x : ProlateL2), prolateOddInfPotentialLin c y⟫_ℂ := by
  let vx : ℕ → ℂ := fun k => (x : ProlateL2) k
  let vy : ℕ → ℂ := fun k => (y : ProlateL2) k
  have hx2 := prolateL2_summable_norm_sq (x : ProlateL2)
  have hy2 := prolateL2_summable_norm_sq (y : ProlateL2)
  have hdiag_s : Summable (fun k : ℕ =>
      ((legendreU2Diag (2 * k + 1) : ℝ) : ℂ) * star (vx k) * vy k) := by
    refine Summable.of_norm_bounded ((hx2.add hy2).mul_left (1 / 2)) fun k => ?_
    rw [norm_mul, norm_mul, Complex.norm_real,
      Real.norm_of_nonneg (legendreU2Diag_pos _).le, norm_star]
    have hd1 := legendreU2Diag_le_one (2 * k + 1)
    have hmul : ‖vx k‖ * ‖vy k‖ ≤ (1 / 2 : ℝ) * (‖vx k‖ ^ 2 + ‖vy k‖ ^ 2) := by
      nlinarith [sq_nonneg (‖vx k‖ - ‖vy k‖)]
    nlinarith [mul_nonneg (norm_nonneg (vx k)) (norm_nonneg (vy k))]
  have hup1_s : Summable (fun k : ℕ =>
      ((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * star (vx (k + 1)) * vy k) := by
    have hx_sh : Summable (fun k : ℕ => ‖vx (k + 1)‖ ^ 2) := (summable_nat_add_iff 1).mpr hx2
    refine Summable.of_norm_bounded ((hx_sh.add hy2).mul_left (1 / 2)) fun k => ?_
    have ho0 : 0 ≤ legendreU2Off (2 * k + 1) := by unfold legendreU2Off; positivity
    have ho1 := legendreU2Off_le_one_third (2 * k + 1)
    rw [norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, norm_star]
    have hmul : ‖vx (k + 1)‖ * ‖vy k‖ ≤ (1 / 2 : ℝ) * (‖vx (k + 1)‖ ^ 2 + ‖vy k‖ ^ 2) := by
      nlinarith [sq_nonneg (‖vx (k + 1)‖ - ‖vy k‖)]
    nlinarith [mul_nonneg (norm_nonneg (vx (k + 1))) (norm_nonneg (vy k))]
  have hup2_s : Summable (fun k : ℕ =>
      star (vx k) * (((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * vy (k + 1))) := by
    have hy_sh : Summable (fun k : ℕ => ‖vy (k + 1)‖ ^ 2) := (summable_nat_add_iff 1).mpr hy2
    refine Summable.of_norm_bounded ((hx2.add hy_sh).mul_left (1 / 2)) fun k => ?_
    have ho0 : 0 ≤ legendreU2Off (2 * k + 1) := by unfold legendreU2Off; positivity
    have ho1 := legendreU2Off_le_one_third (2 * k + 1)
    rw [norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg ho0, norm_star]
    have hmul : ‖vx k‖ * ‖vy (k + 1)‖ ≤ (1 / 2 : ℝ) * (‖vx k‖ ^ 2 + ‖vy (k + 1)‖ ^ 2) := by
      nlinarith [sq_nonneg (‖vx k‖ - ‖vy (k + 1)‖)]
    nlinarith [mul_nonneg (norm_nonneg (vx k)) (norm_nonneg (vy (k + 1)))]
  have hshift1 := summable_and_tsum_shift_down hup1_s
  have hshift2 := summable_and_tsum_shift_down hup2_s
  rw [lp.inner_eq_tsum, lp.inner_eq_tsum]
  have hL : (∑' k : ℕ, ⟪(prolateOddInfPotentialLin c x) k, (y : ProlateL2) k⟫_ℂ) =
      ((c ^ 2 : ℝ) : ℂ) * (
        (∑' k : ℕ, ((legendreU2Diag (2 * k + 1) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑' k : ℕ, ((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * star (vx (k + 1)) * vy k) +
        (∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * vy k) else 0)) := by
    have hcongr : ∀ k : ℕ,
        ⟪(prolateOddInfPotentialLin c x) k, (y : ProlateL2) k⟫_ℂ =
        ((c ^ 2 : ℝ) : ℂ) * (
          (((legendreU2Diag (2 * k + 1) : ℝ) : ℂ) * star (vx k) * vy k +
            ((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * star (vx (k + 1)) * vy k) +
          (if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * vy ((k - 1) + 1)) else 0)) := by
      intro k
      simp only [RCLike.inner_apply, prolateOddInfPotentialLin, LinearMap.coe_mk, AddHom.coe_mk,
        prolateOddInfPotentialCoord, vx, vy]
      split_ifs with h
      · rw [Nat.sub_add_cancel h]; simp; ring
      · simp; ring
    rw [tsum_congr hcongr, tsum_mul_left]
    congr 1
    rw [(hdiag_s.add hup1_s).tsum_add hshift2.1, hdiag_s.tsum_add hup1_s]
    have h2 : (∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * vy ((k - 1) + 1)) else 0) =
        ∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * vy k) else 0 := by
      refine tsum_congr fun k => ?_
      split_ifs with h
      · rw [Nat.sub_add_cancel h]
      · rfl
    rw [h2]
  have hR : (∑' k : ℕ, ⟪(x : ProlateL2) k, (prolateOddInfPotentialLin c y) k⟫_ℂ) =
      ((c ^ 2 : ℝ) : ℂ) * (
        (∑' k : ℕ, ((legendreU2Diag (2 * k + 1) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑' k : ℕ, star (vx k) * (((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * vy (k + 1))) +
        (∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * star (vx k) * vy (k - 1) else 0)) := by
    have hcongr : ∀ k : ℕ,
        ⟪(x : ProlateL2) k, (prolateOddInfPotentialLin c y) k⟫_ℂ =
        ((c ^ 2 : ℝ) : ℂ) * (
          (((legendreU2Diag (2 * k + 1) : ℝ) : ℂ) * star (vx k) * vy k +
            star (vx k) * (((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * vy (k + 1))) +
          (if 0 < k then ((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * star (vx ((k - 1) + 1)) * vy (k - 1) else 0)) := by
      intro k
      simp only [RCLike.inner_apply, prolateOddInfPotentialLin, LinearMap.coe_mk, AddHom.coe_mk,
        prolateOddInfPotentialCoord, vx, vy]
      split_ifs with h
      · rw [Nat.sub_add_cancel h]; simp; ring
      · simp; ring
    rw [tsum_congr hcongr, tsum_mul_left]
    congr 1
    rw [(hdiag_s.add hup2_s).tsum_add hshift1.1, hdiag_s.tsum_add hup2_s]
    have h1 : (∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * star (vx ((k - 1) + 1)) * vy (k - 1) else 0) =
        ∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * star (vx k) * vy (k - 1) else 0 := by
      refine tsum_congr fun k => ?_
      split_ifs with h
      · rw [Nat.sub_add_cancel h]
      · rfl
    rw [h1]
  have hs1 : (∑' k : ℕ, if 0 < k then ((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * star (vx k) * vy (k - 1) else 0) =
      ∑' k : ℕ, ((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * star (vx (k + 1)) * vy k := by
    rw [← hshift1.2]
    refine tsum_congr fun k => ?_
    split_ifs with h
    · rw [Nat.sub_add_cancel h]
    · rfl
  have hs2 : (∑' k : ℕ, if 0 < k then star (vx (k - 1)) * (((legendreU2Off (2 * (k - 1) + 1) : ℝ) : ℂ) * vy k) else 0) =
      ∑' k : ℕ, star (vx k) * (((legendreU2Off (2 * k + 1) : ℝ) : ℂ) * vy (k + 1)) := by
    rw [← hshift2.2]
    refine tsum_congr fun k => ?_
    split_ifs with h
    · rw [Nat.sub_add_cancel h]
    · rfl
  rw [hL, hR, hs1, hs2]
  ring

/-- **Uniform Boundedness of `V_c^odd = c² u²` on `ℓ²(ℕ, ℂ)` (`a = 0 < 1, b = 2 c²`, Cycle 15).** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfpotential-norm-le" (title := "satograssmannian-connesprolateoperator: prolateOddInfPotential_norm_le")]
theorem prolateOddInfPotential_norm_le (c : ℝ) (x : prolateOddKineticOp.dom) :
    ‖prolateOddInfPotentialLin c x‖ ≤
      0 * ‖prolateOddKineticOp.op x‖ + (2 * c ^ 2) * ‖(x : ProlateL2)‖ := by
  rw [zero_mul, zero_add]
  have hRHS_nn : 0 ≤ (2 * c ^ 2) * ‖(x : ProlateL2)‖ := by positivity
  have hsq : ‖prolateOddInfPotentialLin c x‖ ^ 2 ≤ ((2 * c ^ 2) * ‖(x : ProlateL2)‖) ^ 2 := by
    rw [prolateL2_norm_sq_eq_tsum, mul_pow, prolateL2_norm_sq_eq_tsum]
    have hv := prolateL2_summable_norm_sq (x : ProlateL2)
    have hup_s : Summable (fun k : ℕ => (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2) :=
      ((summable_nat_add_iff 1).mpr hv).mul_left (1 / 9)
    have hlo := summable_and_tsum_shift_down (hv.mul_left (1 / 9))
    have hdom := ((hv.add hup_s).add hlo.1).mul_left (3 * c ^ 4)
    have htsum_lhs := prolateL2_summable_norm_sq (prolateOddInfPotentialLin c x)
    have hup_le : (∑' k : ℕ, (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2) ≤
        (1 / 9 : ℝ) * ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := by
      have hsplit := (hv.mul_left (1 / 9)).tsum_eq_zero_add
      rw [tsum_mul_left] at hsplit
      linarith [show 0 ≤ (1 / 9 : ℝ) * ‖(x : ProlateL2) 0‖ ^ 2 by positivity]
    have hlo_eq : (∑' k : ℕ, if 0 < k then (1 / 9 : ℝ) * ‖(x : ProlateL2) (k - 1)‖ ^ 2 else 0) =
        (1 / 9 : ℝ) * ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := by
      rw [hlo.2, tsum_mul_left]
    calc ∑' k : ℕ, ‖(prolateOddInfPotentialLin c x) k‖ ^ 2
        ≤ ∑' k : ℕ, 3 * c ^ 4 * (‖(x : ProlateL2) k‖ ^ 2 +
            (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2 +
            (if 0 < k then (1 / 9 : ℝ) * ‖(x : ProlateL2) (k - 1)‖ ^ 2 else 0)) :=
          Summable.tsum_le_tsum
            (prolateOddInfPotentialCoord_norm_sq_le c (fun k => (x : ProlateL2) k)) htsum_lhs hdom
      _ = 3 * c ^ 4 * ((∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2) +
            (∑' k : ℕ, (1 / 9 : ℝ) * ‖(x : ProlateL2) (k + 1)‖ ^ 2) +
            (∑' k : ℕ, if 0 < k then (1 / 9 : ℝ) * ‖(x : ProlateL2) (k - 1)‖ ^ 2 else 0)) := by
          rw [tsum_mul_left, (hv.add hup_s).tsum_add hlo.1, hv.tsum_add hup_s]
      _ ≤ 3 * c ^ 4 * ((1 + 1 / 9 + 1 / 9 : ℝ) * ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2) := by
          nlinarith [show 0 ≤ c ^ 4 by positivity]
      _ ≤ (2 * c ^ 2) ^ 2 * ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := by
          have hsum_nn : 0 ≤ ∑' k : ℕ, ‖(x : ProlateL2) k‖ ^ 2 := tsum_nonneg fun _ => sq_nonneg _
          nlinarith [show 0 ≤ c ^ 4 by positivity]
  nlinarith [norm_nonneg (prolateOddInfPotentialLin c x)]

/-! ### Cycle 16: Infinite-Dimensional Odd-Parity Prolate Operator & Kato–Rellich Closure -/

/-- **Infinite-Dimensional Odd-Parity Connes Prolate Operator `P_c^odd = D_kin^odd + V_c^odd`
on `ℓ²(ℕ, ℂ)` (Cycle 16).** -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddinfop" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp")]
noncomputable def prolateOddInfOp (c : ℝ) : SymmetricOp ProlateL2 :=
  prolateOddKineticOp.addCoupling (prolateOddInfPotentialLin c) (prolateOddInfPotential_symm c)

/-- **Kato–Rellich Self-Adjoint Closure for `prolateOddInfOp c` on `ℓ²(ℕ, ℂ)`:**
For every finite cutoff `c ∈ ℝ`, `P_c^odd + i μ I : dom(D_kin^odd) → ℓ²(ℕ, ℂ)` is
bijective for all `|μ| > 2 c²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-katorellich-bijective" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_katoRellich_bijective")]
theorem prolateOddInfOp_katoRellich_bijective (c : ℝ) {μ : ℝ} (hμ : 2 * c ^ 2 < |μ|) :
    Function.Bijective (fun x : (prolateOddInfOp c).dom =>
      (prolateOddInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2)) :=
  katoRellich_closure prolateOddKineticOp prolateOddKineticOp_isSelfAdjoint
    (prolateOddInfPotentialLin c) (prolateOddInfPotential_symm c)
    (a := 0) (b := 2 * c ^ 2) (le_refl 0) (by norm_num) (by positivity)
    (prolateOddInfPotential_norm_le c) (by simpa using hμ)

/-- Every eigenvalue of `prolateOddInfOp c` on `ℓ²(ℕ, ℂ)` is purely real. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-eigenvalue-im-eq-zero" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_eigenvalue_im_eq_zero")]
theorem prolateOddInfOp_eigenvalue_im_eq_zero (c : ℝ) {lam : ℂ} {x : (prolateOddInfOp c).dom}
    (hx : (x : ProlateL2) ≠ 0) (heig : (prolateOddInfOp c).op x = lam • (x : ProlateL2)) :
    lam.im = 0 :=
  (prolateOddInfOp c).eigenvalue_im_eq_zero hx heig

/-- **Minimal Conditional Spectral Bridge for `prolateOddInfOp c`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-spectral-bridge" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_spectral_bridge")]
theorem prolateOddInfOp_spectral_bridge (c : ℝ) {Ξ : ℂ → ℂ} {Flow : ℝ → ℂ → ℂ}
    (hSpec : Signals.SatoGrassmannian.RemainingGaps.SpectralRealization (prolateOddInfOp c) Ξ)
    (hInit : Flow 0 = Ξ)
    (hForward : AllRealZeros (Flow 0) → ∀ s : ℝ, 0 ≤ s → AllRealZeros (Flow s))
    (hRT : 0 ≤ dBNConstant Flow)
    (hBdd : BddBelow { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (Flow s) }) :
    (∀ μ : ℝ, 2 * c ^ 2 < |μ| →
      Function.Bijective (fun x : (prolateOddInfOp c).dom =>
        (prolateOddInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2))) ∧
    AllRealZeros Ξ ∧
    dBNConstant Flow = 0 ∧
    (∀ (S : Finset ℂ) (n : ℕ),
      (∀ ρ ∈ S, ρ ≠ 0 ∧ Ξ (-Complex.I * (ρ - (1 / 2 : ℂ))) = 0) →
      0 ≤ ∑ ρ ∈ S, liSummand ρ n) := by
  have h := Signals.SatoGrassmannian.RemainingGaps.katoRellich_spectral_bridge
    prolateOddKineticOp prolateOddKineticOp_isSelfAdjoint
    (prolateOddInfPotentialLin c) (prolateOddInfPotential_symm c)
    (a := 0) (b := 2 * c ^ 2) (le_refl 0) (by norm_num) (by positivity)
    (prolateOddInfPotential_norm_le c) hSpec hInit hForward hRT hBdd
  exact ⟨fun _ hμ => prolateOddInfOp_katoRellich_bijective c hμ, h.2⟩

/-! ### Cycle 17: Odd-Parity Basis Action, `e₀` Residual & Weyl-Sequence Theorem -/

/-- Every standard basis vector `e_m` lies in `prolateOddKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatebasis-mem-odd-dom" (title := "satograssmannian-connesprolateoperator: prolateBasis_mem_odd_dom")]
theorem prolateBasis_mem_odd_dom (m : ℕ) : prolateBasis m ∈ prolateOddKineticDom := by
  refine summable_of_ne_finset_zero (s := {m}) fun k hk => ?_
  have hne : k ≠ m := by simpa using hk
  simp [prolateBasis, lp.single_apply, hne]

/-- **Exact Odd-Parity Tridiagonal Action on `e₀`:**
`P_c^odd e₀ = (2 + (3 / 5) c²) e₀ + prolateOddOffDiag c 0 e₁`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-zero-apply" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_zero_apply")]
theorem prolateOddInfOp_basis_zero_apply (c : ℝ) (k : ℕ) :
    ((prolateOddInfOp c).op ⟨prolateBasis 0, prolateBasis_mem_odd_dom 0⟩) k =
      if k = 0 then ((2 + (3 / 5 : ℝ) * c ^ 2 : ℝ) : ℂ)
      else if k = 1 then ((prolateOddOffDiag c 0 : ℝ) : ℂ)
      else 0 := by
  change ((prolateOddKinWeight k : ℝ) : ℂ) * (prolateBasis 0) k +
      prolateOddInfPotentialCoord c (fun j => (prolateBasis 0) j) k = _
  unfold prolateOddKinWeight prolateOddInfPotentialCoord prolateBasis prolateOddOffDiag legendreU2Diag
  cases k with
  | zero =>
      simp [lp.single_apply]
      norm_num
      ring
  | succ j =>
      cases j with
      | zero =>
          simp [lp.single_apply]
      | succ r =>
          simp [lp.single_apply]

/-- **Exact Odd-Parity Weyl Residual Norm of `e₀`:**
`‖P_c^odd e₀ - (2 + (3 / 5) c²) e₀‖ = prolateOddOffDiag c 0` identically on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-zero-residual-norm" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_zero_residual_norm")]
theorem prolateOddInfOp_basis_zero_residual_norm (c : ℝ) :
    ‖(prolateOddInfOp c).op ⟨prolateBasis 0, prolateBasis_mem_odd_dom 0⟩ -
        ((2 + (3 / 5 : ℝ) * c ^ 2 : ℝ) : ℂ) • prolateBasis 0‖ =
      prolateOddOffDiag c 0 := by
  have heq : (prolateOddInfOp c).op ⟨prolateBasis 0, prolateBasis_mem_odd_dom 0⟩ -
        ((2 + (3 / 5 : ℝ) * c ^ 2 : ℝ) : ℂ) • prolateBasis 0 =
      lp.single 2 1 ((prolateOddOffDiag c 0 : ℝ) : ℂ) := by
    ext k
    simp only [lp.coeFn_sub, lp.coeFn_smul, Pi.sub_apply, Pi.smul_apply, smul_eq_mul,
      prolateOddInfOp_basis_zero_apply]
    unfold prolateBasis
    cases k with
    | zero =>
        simp [lp.single_apply]
    | succ j =>
        cases j with
        | zero =>
            simp [lp.single_apply]
        | succ r =>
            simp [lp.single_apply]
  rw [heq, lp.norm_single (by norm_num : (0 : ℝ≥0∞) < 2), Complex.norm_real]
  have hnn : 0 ≤ prolateOddOffDiag c 0 := by
    unfold prolateOddOffDiag legendreU2Off
    positivity
  exact Real.norm_of_nonneg hnn

/-- **`P_inf`-Free Odd-Parity Weyl-Sequence Route to `AllRealZeros Ξ`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-weyl-allrealzeros-of-prolateoddinf-weyl-sequence" (title := "satograssmannian-connesprolateoperator: weyl_allRealZeros_of_prolateOddInf_weyl_sequence")]
theorem weyl_allRealZeros_of_prolateOddInf_weyl_sequence (Ξ : ℂ → ℂ)
    (hWeyl : ∀ z : ℂ, Ξ z = 0 →
      ∃ (c : ℕ → ℝ) (x : ∀ n : ℕ, (prolateOddInfOp (c n)).dom),
        (∀ n : ℕ, ‖((x n : (prolateOddInfOp (c n)).dom) : ProlateL2)‖ = 1) ∧
        Filter.Tendsto (fun n : ℕ =>
          ‖(prolateOddInfOp (c n)).op (x n) - z • ((x n : (prolateOddInfOp (c n)).dom) : ProlateL2)‖)
          Filter.atTop (nhds 0)) :
    AllRealZeros Ξ := by
  intro z hz
  obtain ⟨c, x, hunit, hres⟩ := hWeyl z hz
  exact weyl_im_eq_zero_of_residual_tendsto_zero (fun n => prolateOddInfOp (c n)) z x hunit hres

/-! ### Cycle 18: Odd-Parity Exact `c = 0` Spectrum, Resolvent & `c²`-Continuity Bounds -/

/-- **Exact `c = 0` Odd-Parity Spectrum on `ℓ²(ℕ, ℂ)`:**
At `c = 0`, every basis vector `e_m` is an exact eigenvector of `prolateOddInfOp 0` with
eigenvalue `(2m+1)(2m+2)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-zero-basis-exact-eigenpair" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_zero_basis_exact_eigenpair")]
theorem prolateOddInfOp_zero_basis_exact_eigenpair (m : ℕ) :
    (prolateOddInfOp 0).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ =
      ((prolateOddKinWeight m : ℝ) : ℂ) • prolateBasis m := by
  ext k
  change ((prolateOddKinWeight k : ℝ) : ℂ) * (prolateBasis m) k +
      prolateOddInfPotentialCoord 0 (fun j => (prolateBasis m) j) k =
    ((prolateOddKinWeight m : ℝ) : ℂ) * (prolateBasis m) k
  unfold prolateOddInfPotentialCoord prolateBasis
  by_cases hkm : k = m
  · subst hkm; simp [lp.single_apply]
  · simp [lp.single_apply, hkm]

/-- **Uniform Odd-Parity Spectral Gap at `c = 0`:**
Every eigenvalue `λ` of `prolateOddInfOp 0` satisfies `2 ≤ λ.re` (and `λ.im = 0`). -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-zero-eigenvalue-ge-two" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_zero_eigenvalue_ge_two")]
theorem prolateOddInfOp_zero_eigenvalue_ge_two {lam : ℂ} {x : (prolateOddInfOp 0).dom}
    (hx : (x : ProlateL2) ≠ 0) (heig : (prolateOddInfOp 0).op x = lam • (x : ProlateL2)) :
    2 ≤ lam.re := by
  have hinner := congr_arg (fun y : ProlateL2 => (⟪(x : ProlateL2), y⟫_ℂ).re) heig
  have hR : (⟪(x : ProlateL2), lam • (x : ProlateL2)⟫_ℂ).re = lam.re * ‖(x : ProlateL2)‖ ^ 2 := by
    rw [inner_smul_right, inner_self_eq_norm_sq_to_K]
    simp [Complex.mul_re, ← Complex.ofReal_pow]
  have hL : (⟪(x : ProlateL2), (prolateOddInfOp 0).op x⟫_ℂ).re =
      ∑' k : ℕ, prolateOddKinWeight k * ‖(x : ProlateL2) k‖ ^ 2 := by
    rw [lp.inner_eq_tsum]
    have hsumm : Summable (fun k : ℕ => ⟪(x : ProlateL2) k, ((prolateOddInfOp 0).op x) k⟫_ℂ) :=
      lp.summable_inner (𝕜 := ℂ) (x : ProlateL2) ((prolateOddInfOp 0).op x)
    rw [Complex.re_tsum hsumm]
    refine tsum_congr fun k => ?_
    change (⟪(x : ProlateL2) k, ((prolateOddKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
        prolateOddInfPotentialCoord 0 (fun j => (x : ProlateL2) j) k⟫_ℂ).re = _
    unfold prolateOddInfPotentialCoord
    simp only [zero_pow two_ne_zero, Complex.ofReal_zero, zero_mul, add_zero,
      RCLike.inner_apply, Complex.mul_re, Complex.ofReal_re, Complex.ofReal_im,
      starRingEnd_apply]
    rw [Complex.sq_norm, Complex.normSq_apply]
    simp [Complex.mul_im]
    ring
  rw [hL, hR] at hinner
  have hdom_summ : Summable (fun k : ℕ => prolateOddKinWeight k * ‖(x : ProlateL2) k‖ ^ 2) := by
    have hsumm := lp.summable_inner (𝕜 := ℂ) (x : ProlateL2) ((prolateOddInfOp 0).op x)
    have hre := Complex.reCLM.summable hsumm
    refine hre.congr fun k => ?_
    change (⟪(x : ProlateL2) k, ((prolateOddKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
        prolateOddInfPotentialCoord 0 (fun j => (x : ProlateL2) j) k⟫_ℂ).re = _
    unfold prolateOddInfPotentialCoord
    simp only [zero_pow two_ne_zero, Complex.ofReal_zero, zero_mul, add_zero,
      RCLike.inner_apply, Complex.mul_re, Complex.ofReal_re, Complex.ofReal_im,
      starRingEnd_apply]
    rw [Complex.sq_norm, Complex.normSq_apply]
    simp [Complex.mul_im]
    ring
  have hx_summ := prolateL2_summable_norm_sq (x : ProlateL2)
  have hge : 2 * ‖(x : ProlateL2)‖ ^ 2 ≤
      ∑' k : ℕ, prolateOddKinWeight k * ‖(x : ProlateL2) k‖ ^ 2 := by
    rw [prolateL2_norm_sq_eq_tsum, ← tsum_mul_left]
    exact Summable.tsum_le_tsum
      (fun k => mul_le_mul_of_nonneg_right (prolateOddKinWeight_ge_two k) (sq_nonneg _))
      (hx_summ.mul_left 2) hdom_summ
  have hnorm_pos : 0 < ‖(x : ProlateL2)‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hx)
  nlinarith

/-- **Resolvent Norm Bound for `prolateOddInfOp c`:**
`‖x‖ ≤ ‖(P_c^odd + i μ I) x‖ / |μ|` for every `μ ≠ 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-resolvent-norm-le" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_resolvent_norm_le")]
theorem prolateOddInfOp_resolvent_norm_le (c : ℝ) {μ : ℝ} (hμ : μ ≠ 0)
    (x : (prolateOddInfOp c).dom) :
    ‖(x : ProlateL2)‖ ≤
      ‖(prolateOddInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2)‖ / |μ| := by
  have hpyth := (prolateOddInfOp c).norm_sq_add_smul_I μ x
  have hμ_pos : 0 < |μ| := abs_pos.mpr hμ
  rw [le_div_iff₀ hμ_pos]
  have hsq : (‖(x : ProlateL2)‖ * |μ|) ^ 2 ≤
      ‖(prolateOddInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2)‖ ^ 2 := by
    rw [mul_pow, sq_abs, hpyth]
    nlinarith [sq_nonneg ‖(prolateOddInfOp c).op x‖]
  nlinarith [mul_nonneg (norm_nonneg (x : ProlateL2)) (abs_nonneg μ),
    norm_nonneg ((prolateOddInfOp c).op x + ((μ : ℂ) * Complex.I) • (x : ProlateL2))]

/-- **Cutoff-Parameter Continuity of `prolateOddInfOp c`:**
`‖P_{c₁}^odd x - P_{c₂}^odd x‖ ≤ 2 |c₁² - c₂²| ‖x‖` for every `x ∈ prolateOddKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-sub-norm-le" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_sub_norm_le")]
theorem prolateOddInfOp_sub_norm_le (c₁ c₂ : ℝ) (x : prolateOddKineticDom) :
    ‖(prolateOddInfOp c₁).op x - (prolateOddInfOp c₂).op x‖ ≤
      2 * |c₁ ^ 2 - c₂ ^ 2| * ‖(x : ProlateL2)‖ := by
  let d : ℝ := Real.sqrt |c₁ ^ 2 - c₂ ^ 2|
  have hd_sq : d ^ 2 = |c₁ ^ 2 - c₂ ^ 2| := Real.sq_sqrt (abs_nonneg _)
  have hrel : (prolateOddInfOp c₁).op x - (prolateOddInfOp c₂).op x =
      (if c₂ ^ 2 ≤ c₁ ^ 2 then (1 : ℂ) else -1) • prolateOddInfPotentialLin d x := by
    ext k
    change (((prolateOddKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
          prolateOddInfPotentialCoord c₁ (fun j => (x : ProlateL2) j) k) -
        (((prolateOddKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
          prolateOddInfPotentialCoord c₂ (fun j => (x : ProlateL2) j) k) =
      (if c₂ ^ 2 ≤ c₁ ^ 2 then (1 : ℂ) else -1) *
        prolateOddInfPotentialCoord d (fun j => (x : ProlateL2) j) k
    unfold prolateOddInfPotentialCoord
    by_cases hle : c₂ ^ 2 ≤ c₁ ^ 2
    · have habs : d ^ 2 = c₁ ^ 2 - c₂ ^ 2 := by rw [hd_sq, abs_of_nonneg (by linarith)]
      have habsC : ((d ^ 2 : ℝ) : ℂ) = ((c₁ ^ 2 : ℝ) : ℂ) - ((c₂ ^ 2 : ℝ) : ℂ) := by
        exact_mod_cast habs
      simp only [hle, ↓reduceIte, one_mul, habsC]
      split_ifs <;> ring
    · have habs : d ^ 2 = -(c₁ ^ 2 - c₂ ^ 2) := by
        rw [hd_sq, abs_of_neg (by linarith)]
      have habsC : ((d ^ 2 : ℝ) : ℂ) = -(((c₁ ^ 2 : ℝ) : ℂ) - ((c₂ ^ 2 : ℝ) : ℂ)) := by
        exact_mod_cast habs
      simp only [hle, ↓reduceIte, neg_mul, one_mul, habsC]
      split_ifs <;> ring
  rw [hrel, norm_smul]
  have hunit : ‖if c₂ ^ 2 ≤ c₁ ^ 2 then (1 : ℂ) else -1‖ = 1 := by
    split_ifs <;> simp
  rw [hunit, one_mul]
  have hpot := prolateOddInfPotential_norm_le d x
  rw [zero_mul, zero_add, hd_sq] at hpot
  exact hpot

/-! ### Cycle 19: Full Parity-Decomposed Connes Prolate Operator on `ℓ² ⊕₂ ℓ²` -/

/-- Full parity-decomposed Hilbert space `ℓ²(ℕ, ℂ) ⊕₂ ℓ²(ℕ, ℂ)` realized as
`lp (fun _ : Bool => ProlateL2) 2` (`false` = even sector, `true` = odd sector). -/
abbrev ProlateFullL2 := lp (fun _ : Bool => ProlateL2) 2

/-- Pair constructor into `ProlateFullL2`. -/
noncomputable def prolateFullPair (xe xo : ProlateL2) : ProlateFullL2 :=
  ⟨fun b => bif b then xo else xe, Memℓp.all _⟩

@[simp] lemma prolateFullPair_false (xe xo : ProlateL2) : prolateFullPair xe xo false = xe := rfl
@[simp] lemma prolateFullPair_true (xe xo : ProlateL2) : prolateFullPair xe xo true = xo := rfl

lemma prolateFullL2_inner (p q : ProlateFullL2) :
    ⟪p, q⟫_ℂ = ⟪p false, q false⟫_ℂ + ⟪p true, q true⟫_ℂ := by
  rw [lp.inner_eq_tsum, tsum_fintype, Fintype.sum_bool, add_comm]

lemma prolateFullL2_norm_sq (p : ProlateFullL2) :
    ‖p‖ ^ 2 = ‖p false‖ ^ 2 + ‖p true‖ ^ 2 := by
  have h := lp.norm_rpow_eq_tsum (by norm_num : (0 : ℝ) < (2 : ℝ≥0∞).toReal) p
  simp only [ENNReal.toReal_ofNat, Real.rpow_two] at h
  rw [h, tsum_fintype, Fintype.sum_bool, add_comm]

/-- Domain of the full parity-decomposed kinetic operator `D_kin^even ⊕ D_kin^odd`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatefullkineticdom" (title := "satograssmannian-connesprolateoperator: prolateFullKineticDom")]
def prolateFullKineticDom : Submodule ℂ ProlateFullL2 where
  carrier := { p : ProlateFullL2 |
    p false ∈ prolateInfKineticDom ∧ p true ∈ prolateOddKineticDom }
  zero_mem' := ⟨prolateInfKineticDom.zero_mem, prolateOddKineticDom.zero_mem⟩
  add_mem' := fun hp hq =>
    ⟨prolateInfKineticDom.add_mem hp.1 hq.1, prolateOddKineticDom.add_mem hp.2 hq.2⟩
  smul_mem' := fun r _ hp =>
    ⟨prolateInfKineticDom.smul_mem r hp.1, prolateOddKineticDom.smul_mem r hp.2⟩

/-- Full parity-decomposed diagonal Legendre Laplacian `D_kin^even ⊕ D_kin^odd`
on `ProlateFullL2`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatefullkineticop" (title := "satograssmannian-connesprolateoperator: prolateFullKineticOp")]
noncomputable def prolateFullKineticOp : SymmetricOp ProlateFullL2 where
  dom := prolateFullKineticDom
  op :=
    { toFun := fun p =>
        prolateFullPair (prolateInfKineticOp.op ⟨p.1 false, p.2.1⟩)
          (prolateOddKineticOp.op ⟨p.1 true, p.2.2⟩)
      map_add' := fun p q => by
        apply lp.ext; funext b; cases b
        · exact prolateInfKineticOp.op.map_add ⟨p.1 false, p.2.1⟩ ⟨q.1 false, q.2.1⟩
        · exact prolateOddKineticOp.op.map_add ⟨p.1 true, p.2.2⟩ ⟨q.1 true, q.2.2⟩
      map_smul' := fun r p => by
        apply lp.ext; funext b; cases b
        · exact prolateInfKineticOp.op.map_smul r ⟨p.1 false, p.2.1⟩
        · exact prolateOddKineticOp.op.map_smul r ⟨p.1 true, p.2.2⟩ }
  symm := fun p q => by
    rw [prolateFullL2_inner, prolateFullL2_inner]
    simp only [LinearMap.coe_mk, AddHom.coe_mk, prolateFullPair_false, prolateFullPair_true]
    rw [prolateInfKineticOp.symm ⟨p.1 false, p.2.1⟩ ⟨q.1 false, q.2.1⟩,
      prolateOddKineticOp.symm ⟨p.1 true, p.2.2⟩ ⟨q.1 true, q.2.2⟩]

/-- **Self-Adjointness of the Full Parity-Decomposed Kinetic Operator `D_kin^even ⊕ D_kin^odd`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullkineticop-isselfadjoint" (title := "satograssmannian-connesprolateoperator: prolateFullKineticOp_isSelfAdjoint")]
theorem prolateFullKineticOp_isSelfAdjoint :
    prolateFullKineticOp.IsSelfAdjoint := by
  intro μ hμ y
  obtain ⟨xe, hxe⟩ := prolateInfKineticOp_isSelfAdjoint μ hμ (y false)
  obtain ⟨xo, hxo⟩ := prolateOddKineticOp_isSelfAdjoint μ hμ (y true)
  refine ⟨⟨prolateFullPair xe.1 xo.1, ⟨xe.2, xo.2⟩⟩, ?_⟩
  apply lp.ext; funext b; cases b
  · exact hxe
  · exact hxo

/-- Full parity-decomposed bounded symmetric potential `V_c^even ⊕ V_c^odd`
on `ProlateFullL2`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatefullpotentiallin" (title := "satograssmannian-connesprolateoperator: prolateFullPotentialLin")]
noncomputable def prolateFullPotentialLin (c : ℝ) :
    prolateFullKineticOp.dom →ₗ[ℂ] ProlateFullL2 where
  toFun p :=
    prolateFullPair (prolateInfPotentialLin c ⟨p.1 false, p.2.1⟩)
      (prolateOddInfPotentialLin c ⟨p.1 true, p.2.2⟩)
  map_add' p q := by
    apply lp.ext; funext b; cases b
    · exact (prolateInfPotentialLin c).map_add ⟨p.1 false, p.2.1⟩ ⟨q.1 false, q.2.1⟩
    · exact (prolateOddInfPotentialLin c).map_add ⟨p.1 true, p.2.2⟩ ⟨q.1 true, q.2.2⟩
  map_smul' r p := by
    apply lp.ext; funext b; cases b
    · exact (prolateInfPotentialLin c).map_smul r ⟨p.1 false, p.2.1⟩
    · exact (prolateOddInfPotentialLin c).map_smul r ⟨p.1 true, p.2.2⟩

/-- **Symmetry of `V_c^even ⊕ V_c^odd` on `ProlateFullL2`.** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullpotential-symm" (title := "satograssmannian-connesprolateoperator: prolateFullPotential_symm")]
theorem prolateFullPotential_symm (c : ℝ) (p q : prolateFullKineticOp.dom) :
    ⟪prolateFullPotentialLin c p, (q : ProlateFullL2)⟫_ℂ =
      ⟪(p : ProlateFullL2), prolateFullPotentialLin c q⟫_ℂ := by
  rw [prolateFullL2_inner, prolateFullL2_inner]
  simp only [prolateFullPotentialLin, LinearMap.coe_mk, AddHom.coe_mk,
    prolateFullPair_false, prolateFullPair_true]
  rw [prolateInfPotential_symm c ⟨p.1 false, p.2.1⟩ ⟨q.1 false, q.2.1⟩,
    prolateOddInfPotential_symm c ⟨p.1 true, p.2.2⟩ ⟨q.1 true, q.2.2⟩]

/-- **Full Parity-Decomposed Connes Prolate Operator `P_c = P_c^even ⊕ P_c^odd`
on `ℓ²(ℕ, ℂ) ⊕₂ ℓ²(ℕ, ℂ)` (Cycle 19).** -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatefullop" (title := "satograssmannian-connesprolateoperator: prolateFullOp")]
noncomputable def prolateFullOp (c : ℝ) : SymmetricOp ProlateFullL2 :=
  prolateFullKineticOp.addCoupling (prolateFullPotentialLin c) (prolateFullPotential_symm c)

/-- Every eigenvalue of `prolateFullOp c` on `ℓ² ⊕₂ ℓ²` is purely real. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-eigenvalue-im-eq-zero" (title := "satograssmannian-connesprolateoperator: prolateFullOp_eigenvalue_im_eq_zero")]
theorem prolateFullOp_eigenvalue_im_eq_zero (c : ℝ) {lam : ℂ} {p : (prolateFullOp c).dom}
    (hp : (p : ProlateFullL2) ≠ 0) (heig : (prolateFullOp c).op p = lam • (p : ProlateFullL2)) :
    lam.im = 0 :=
  (prolateFullOp c).eigenvalue_im_eq_zero hp heig

/-! ### Cycle 20: Full Parity-Decomposed Kato–Rellich Closure & Weyl-Sequence Theorem -/

/-- **Uniform Boundedness of `V_c^even ⊕ V_c^odd` on `ProlateFullL2` (`a = 0, b = 2c²`).** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullpotential-norm-le" (title := "satograssmannian-connesprolateoperator: prolateFullPotential_norm_le")]
theorem prolateFullPotential_norm_le (c : ℝ) (p : prolateFullKineticOp.dom) :
    ‖prolateFullPotentialLin c p‖ ≤
      0 * ‖prolateFullKineticOp.op p‖ + (2 * c ^ 2) * ‖(p : ProlateFullL2)‖ := by
  rw [zero_mul, zero_add]
  have he := prolateInfPotential_norm_le c ⟨p.1 false, p.2.1⟩
  have ho := prolateOddInfPotential_norm_le c ⟨p.1 true, p.2.2⟩
  rw [zero_mul, zero_add] at he ho
  have hsq : ‖prolateFullPotentialLin c p‖ ^ 2 ≤ ((2 * c ^ 2) * ‖(p : ProlateFullL2)‖) ^ 2 := by
    rw [prolateFullL2_norm_sq, mul_pow, prolateFullL2_norm_sq]
    change ‖prolateInfPotentialLin c ⟨p.1 false, p.2.1⟩‖ ^ 2 +
        ‖prolateOddInfPotentialLin c ⟨p.1 true, p.2.2⟩‖ ^ 2 ≤
      (2 * c ^ 2) ^ 2 * (‖p.1 false‖ ^ 2 + ‖p.1 true‖ ^ 2)
    have h1 : ‖prolateInfPotentialLin c ⟨p.1 false, p.2.1⟩‖ ^ 2 ≤
        ((2 * c ^ 2) * ‖p.1 false‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) he 2
    have h2 : ‖prolateOddInfPotentialLin c ⟨p.1 true, p.2.2⟩‖ ^ 2 ≤
        ((2 * c ^ 2) * ‖p.1 true‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) ho 2
    rw [mul_pow] at h1 h2
    linarith
  nlinarith [norm_nonneg (prolateFullPotentialLin c p),
    mul_nonneg (show 0 ≤ 2 * c ^ 2 by positivity) (norm_nonneg (p : ProlateFullL2))]

/-- **Kato–Rellich Self-Adjoint Closure for `prolateFullOp c` on `ℓ² ⊕₂ ℓ²` (Cycle 20):** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-katorellich-bijective" (title := "satograssmannian-connesprolateoperator: prolateFullOp_katoRellich_bijective")]
theorem prolateFullOp_katoRellich_bijective (c : ℝ) {μ : ℝ} (hμ : 2 * c ^ 2 < |μ|) :
    Function.Bijective (fun p : (prolateFullOp c).dom =>
      (prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2)) :=
  katoRellich_closure prolateFullKineticOp prolateFullKineticOp_isSelfAdjoint
    (prolateFullPotentialLin c) (prolateFullPotential_symm c)
    (a := 0) (b := 2 * c ^ 2) (le_refl 0) (by norm_num) (by positivity)
    (prolateFullPotential_norm_le c) (by simpa using hμ)

/-- **Minimal Conditional Spectral Bridge for the Full Parity-Decomposed `prolateFullOp c`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-spectral-bridge" (title := "satograssmannian-connesprolateoperator: prolateFullOp_spectral_bridge")]
theorem prolateFullOp_spectral_bridge (c : ℝ) {Ξ : ℂ → ℂ} {Flow : ℝ → ℂ → ℂ}
    (hSpec : Signals.SatoGrassmannian.RemainingGaps.SpectralRealization (prolateFullOp c) Ξ)
    (hInit : Flow 0 = Ξ)
    (hForward : AllRealZeros (Flow 0) → ∀ s : ℝ, 0 ≤ s → AllRealZeros (Flow s))
    (hRT : 0 ≤ dBNConstant Flow)
    (hBdd : BddBelow { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (Flow s) }) :
    (∀ μ : ℝ, 2 * c ^ 2 < |μ| →
      Function.Bijective (fun p : (prolateFullOp c).dom =>
        (prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2))) ∧
    AllRealZeros Ξ ∧
    dBNConstant Flow = 0 ∧
    (∀ (S : Finset ℂ) (n : ℕ),
      (∀ ρ ∈ S, ρ ≠ 0 ∧ Ξ (-Complex.I * (ρ - (1 / 2 : ℂ))) = 0) →
      0 ≤ ∑ ρ ∈ S, liSummand ρ n) := by
  have h := Signals.SatoGrassmannian.RemainingGaps.katoRellich_spectral_bridge
    prolateFullKineticOp prolateFullKineticOp_isSelfAdjoint
    (prolateFullPotentialLin c) (prolateFullPotential_symm c)
    (a := 0) (b := 2 * c ^ 2) (le_refl 0) (by norm_num) (by positivity)
    (prolateFullPotential_norm_le c) hSpec hInit hForward hRT hBdd
  exact ⟨fun _ hμ => prolateFullOp_katoRellich_bijective c hμ, h.2⟩

/-- **`P_inf`-Free Full-Parity Weyl-Sequence Route to `AllRealZeros Ξ`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-weyl-allrealzeros-of-prolatefull-weyl-sequence" (title := "satograssmannian-connesprolateoperator: weyl_allRealZeros_of_prolateFull_weyl_sequence")]
theorem weyl_allRealZeros_of_prolateFull_weyl_sequence (Ξ : ℂ → ℂ)
    (hWeyl : ∀ z : ℂ, Ξ z = 0 →
      ∃ (c : ℕ → ℝ) (p : ∀ n : ℕ, (prolateFullOp (c n)).dom),
        (∀ n : ℕ, ‖((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖ = 1) ∧
        Filter.Tendsto (fun n : ℕ =>
          ‖(prolateFullOp (c n)).op (p n) - z • ((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖)
          Filter.atTop (nhds 0)) :
    AllRealZeros Ξ := by
  intro z hz
  obtain ⟨c, p, hunit, hres⟩ := hWeyl z hz
  exact weyl_im_eq_zero_of_residual_tendsto_zero (fun n => prolateFullOp (c n)) z p hunit hres

/-! ### Cycle 21: Odd-Parity Operator-Core Graph-Norm Convergence & Uniqueness -/

/-- Every finite truncation `prolateTrunc N x` belongs to `prolateOddKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatetrunc-mem-odd-dom" (title := "satograssmannian-connesprolateoperator: prolateTrunc_mem_odd_dom")]
theorem prolateTrunc_mem_odd_dom (N : ℕ) (x : ProlateL2) :
    prolateTrunc N x ∈ prolateOddKineticDom := by
  refine summable_of_ne_finset_zero (s := Finset.range N) fun k hk => ?_
  have hge : ¬ k < N := by simpa [Finset.mem_range] using hk
  change ‖((prolateOddKinWeight k : ℝ) : ℂ) * (if k < N then x k else 0)‖ ^ 2 = 0
  simp [hge]

/-- **Odd-Parity Operator-Core Graph-Norm Convergence:**
For every `c ∈ ℝ` and `x ∈ prolateOddKineticDom`, both
`‖x - prolateTrunc N x‖ → 0` and `‖P_c^odd x - P_c^odd (prolateTrunc N x)‖ → 0`
as `N → ∞`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-trunc-tendsto" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_trunc_tendsto")]
theorem prolateOddInfOp_trunc_tendsto (c : ℝ) (x : prolateOddKineticDom) :
    Filter.Tendsto (fun N : ℕ => ‖(x : ProlateL2) - prolateTrunc N (x : ProlateL2)‖)
      Filter.atTop (nhds 0) ∧
    Filter.Tendsto (fun N : ℕ =>
      ‖(prolateOddInfOp c).op x -
        (prolateOddInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩‖)
      Filter.atTop (nhds 0) := by
  have hx_tend := prolateTrunc_norm_sub_tendsto_zero (x : ProlateL2)
  refine ⟨hx_tend, ?_⟩
  let dx : ℕ → prolateOddKineticDom := fun N =>
    ⟨(x : ProlateL2) - prolateTrunc N (x : ProlateL2),
      prolateOddKineticDom.sub_mem x.2 (prolateTrunc_mem_odd_dom N (x : ProlateL2))⟩
  have hkin_tend : Filter.Tendsto (fun N : ℕ => ‖prolateOddKineticOp.op (dx N)‖)
      Filter.atTop (nhds 0) := by
    have hsq : Filter.Tendsto (fun N : ℕ => ‖prolateOddKineticOp.op (dx N)‖ ^ 2)
        Filter.atTop (nhds 0) := by
      have hEq : ∀ N : ℕ, ‖prolateOddKineticOp.op (dx N)‖ ^ 2 =
          ∑' k : ℕ, if k < N then (0 : ℝ) else ‖((prolateOddKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k‖ ^ 2 := by
        intro N
        rw [prolateL2_norm_sq_eq_tsum]
        refine tsum_congr fun k => ?_
        change ‖((prolateOddKinWeight k : ℝ) : ℂ) *
            ((x : ProlateL2) k - (if k < N then (x : ProlateL2) k else 0))‖ ^ 2 = _
        split_ifs <;> simp
      exact (tsum_tail_tendsto_zero x.2 (fun _ => sq_nonneg _)).congr (fun N => (hEq N).symm)
    have hsqrt := hsq.sqrt
    rw [Real.sqrt_zero] at hsqrt
    exact hsqrt.congr (fun N => Real.sqrt_sq (norm_nonneg _))
  have hbound : ∀ N : ℕ,
      ‖(prolateOddInfOp c).op x -
        (prolateOddInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩‖ ≤
      ‖prolateOddKineticOp.op (dx N)‖ +
        (2 * c ^ 2) * ‖(x : ProlateL2) - prolateTrunc N (x : ProlateL2)‖ := by
    intro N
    have hsub : (prolateOddInfOp c).op x -
        (prolateOddInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩ =
        prolateOddKineticOp.op (dx N) + prolateOddInfPotentialLin c (dx N) := by
      ext k
      change (((prolateOddKinWeight k : ℝ) : ℂ) * (x : ProlateL2) k +
            prolateOddInfPotentialCoord c (fun j => (x : ProlateL2) j) k) -
          (((prolateOddKinWeight k : ℝ) : ℂ) * (prolateTrunc N (x : ProlateL2)) k +
            prolateOddInfPotentialCoord c (fun j => (prolateTrunc N (x : ProlateL2)) j) k) =
        ((prolateOddKinWeight k : ℝ) : ℂ) * ((x : ProlateL2) k - (prolateTrunc N (x : ProlateL2)) k) +
          prolateOddInfPotentialCoord c (fun j => (x : ProlateL2) j - (prolateTrunc N (x : ProlateL2)) j) k
      unfold prolateOddInfPotentialCoord
      split_ifs <;> ring
    rw [hsub]
    have hpot := prolateOddInfPotential_norm_le c (dx N)
    rw [zero_mul, zero_add] at hpot
    exact (norm_add_le _ _).trans (add_le_add_right hpot _)
  have hsum_tend : Filter.Tendsto (fun N : ℕ =>
      ‖prolateOddKineticOp.op (dx N)‖ +
        (2 * c ^ 2) * ‖(x : ProlateL2) - prolateTrunc N (x : ProlateL2)‖)
      Filter.atTop (nhds 0) := by
    have h := hkin_tend.add (hx_tend.const_mul (2 * c ^ 2))
    simpa using h
  exact squeeze_zero (fun _ => norm_nonneg _) hbound hsum_tend

/-- **Odd-Parity Core Uniqueness:** any map agreeing with `prolateOddInfOp c` on all
finite truncations `prolateTrunc N x` and converging to `f x` must equal `prolateOddInfOp c x`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-eq-of-trunc-eq" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_eq_of_trunc_eq")]
theorem prolateOddInfOp_eq_of_trunc_eq (c : ℝ) (f : prolateOddKineticDom → ProlateL2)
    (x : prolateOddKineticDom)
    (hagree : ∀ N : ℕ,
      f ⟨prolateTrunc N (x : ProlateL2), prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩ =
        (prolateOddInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
          prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩)
    (htend : Filter.Tendsto (fun N : ℕ =>
      f ⟨prolateTrunc N (x : ProlateL2), prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩)
      Filter.atTop (nhds (f x))) :
    f x = (prolateOddInfOp c).op x := by
  have hP_tend : Filter.Tendsto (fun N : ℕ =>
      (prolateOddInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
        prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩)
      Filter.atTop (nhds ((prolateOddInfOp c).op x)) := by
    rw [tendsto_iff_norm_sub_tendsto_zero]
    have h2 := (prolateOddInfOp_trunc_tendsto c x).2
    exact h2.congr fun N => by rw [norm_sub_rev]
  have htend' : Filter.Tendsto (fun N : ℕ =>
      (prolateOddInfOp c).op ⟨prolateTrunc N (x : ProlateL2),
        prolateTrunc_mem_odd_dom N (x : ProlateL2)⟩)
      Filter.atTop (nhds (f x)) :=
    htend.congr fun N => hagree N
  exact tendsto_nhds_unique htend' hP_tend

/-! ### Cycle 22: Even-Parity Basis Rayleigh Expectation & `c²`-Monotonicity -/

/-- **Exact Even-Parity Basis Rayleigh Expectation:**
`⟨e_m, P_c e_m⟩ = prolateDiagEntry c (2m)` identically on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-inner-eq-diag" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_inner_eq_diag")]
theorem prolateInfOp_basis_inner_eq_diag (c : ℝ) (m : ℕ) :
    ⟪prolateBasis m, (prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩⟫_ℂ =
      ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) := by
  rw [lp.inner_eq_tsum, tsum_eq_single m]
  · rw [prolateInfOp_basis_apply]
    simp [prolateBasis, lp.single_apply, RCLike.inner_apply]
  · intro k hk
    simp [prolateBasis, lp.single_apply, hk]

/-- **Even-Parity Diagonal `c²`-Monotonicity:**
If `c₁² ≤ c₂²`, then `Re⟨e_m, P_{c₁} e_m⟩ ≤ Re⟨e_m, P_{c₂} e_m⟩` for every mode `m`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-diag-mono" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_diag_mono")]
theorem prolateInfOp_basis_diag_mono {c₁ c₂ : ℝ} (hc : c₁ ^ 2 ≤ c₂ ^ 2) (m : ℕ) :
    (⟪prolateBasis m, (prolateInfOp c₁).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩⟫_ℂ).re ≤
      (⟪prolateBasis m, (prolateInfOp c₂).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩⟫_ℂ).re := by
  rw [prolateInfOp_basis_inner_eq_diag, prolateInfOp_basis_inner_eq_diag]
  simp only [Complex.ofReal_re]
  unfold prolateDiagEntry
  have hd : 0 ≤ legendreU2Diag (2 * m) := (legendreU2Diag_pos (2 * m)).le
  nlinarith

/-- **Even-Parity Diagonal Nonnegativity (Strictly Positive for `m ≥ 1`):** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-diag-nonneg" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_diag_nonneg")]
theorem prolateInfOp_basis_diag_nonneg (c : ℝ) (m : ℕ) :
    0 ≤ (⟪prolateBasis m, (prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩⟫_ℂ).re := by
  rw [prolateInfOp_basis_inner_eq_diag]
  simp only [Complex.ofReal_re]
  unfold prolateDiagEntry
  have hkin : 0 ≤ ((2 * m : ℕ) : ℝ) * (((2 * m : ℕ) : ℝ) + 1) := by positivity
  have hpot : 0 ≤ c ^ 2 * legendreU2Diag (2 * m) :=
    mul_nonneg (sq_nonneg c) (legendreU2Diag_pos (2 * m)).le
  linarith

/-! ### Cycle 23: Odd-Parity General Basis Action, Rayleigh Gap `≥ 2` & `c²`-Monotonicity -/

/-- **Exact Odd-Parity Tridiagonal Action on Every Basis Mode `e_m`:**
`P_c^odd e_m = prolateOddDiagEntry c m e_m + prolateOddOffDiag c m e_{m+1}
  + (if 0 < m then prolateOddOffDiag c (m - 1) e_{m-1} else 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-apply" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_apply")]
theorem prolateOddInfOp_basis_apply (c : ℝ) (m k : ℕ) :
    ((prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩) k =
      if k = m then ((prolateOddDiagEntry c m : ℝ) : ℂ)
      else if k = m + 1 then ((prolateOddOffDiag c m : ℝ) : ℂ)
      else if 0 < m ∧ k = m - 1 then ((prolateOddOffDiag c (m - 1) : ℝ) : ℂ)
      else 0 := by
  change ((prolateOddKinWeight k : ℝ) : ℂ) * (prolateBasis m) k +
      prolateOddInfPotentialCoord c (fun j => (prolateBasis m) j) k = _
  unfold prolateOddKinWeight prolateOddInfPotentialCoord prolateBasis prolateOddDiagEntry
    prolateDiagEntry prolateOddOffDiag
  by_cases hkm : k = m
  · subst hkm
    by_cases hpos : 0 < k
    · have h2 : ¬ (k - 1 = k) := by omega
      simp [lp.single_apply, hpos, h2]; left; ring
    · simp [lp.single_apply, hpos]; left; ring
  · by_cases hk1 : k = m + 1
    · subst hk1
      have h2 : ¬ (m + 1 + 1 = m) := by omega
      have hpos : 0 < m + 1 := by omega
      simp [lp.single_apply, h2, hpos]
    · by_cases hk2 : 0 < m ∧ k = m - 1
      · obtain ⟨hmpos, hk_eq⟩ := hk2
        subst hk_eq
        have h1 : ¬ (m - 1 = m) := by omega
        have h2 : m - 1 + 1 = m := by omega
        have hm0 : ¬ (m = 0) := by omega
        by_cases hkpos : 0 < m - 1
        · have h3 : ¬ (m - 1 - 1 = m) := by omega
          simp [lp.single_apply, h1, h2, hkpos, h3, hm0]
        · simp [lp.single_apply, h1, h2, hkpos, hm0]
      · have hne1 : ¬ (k + 1 = m) := by omega
        by_cases hpos : 0 < k
        · have hne2 : ¬ (k - 1 = m) := by omega
          simp [lp.single_apply, hkm, hk1, hk2, hne1, hpos, hne2]
        · simp [lp.single_apply, hkm, hk1, hk2, hne1, hpos]

/-- **Exact Odd-Parity Basis Rayleigh Expectation:**
`⟨e_m, P_c^odd e_m⟩ = prolateOddDiagEntry c m` identically on `ℓ²(ℕ, ℂ)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-inner-eq-diag" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_inner_eq_diag")]
theorem prolateOddInfOp_basis_inner_eq_diag (c : ℝ) (m : ℕ) :
    ⟪prolateBasis m, (prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩⟫_ℂ =
      ((prolateOddDiagEntry c m : ℝ) : ℂ) := by
  rw [lp.inner_eq_tsum, tsum_eq_single m]
  · rw [prolateOddInfOp_basis_apply]
    simp [prolateBasis, lp.single_apply, RCLike.inner_apply]
  · intro k hk
    simp [prolateBasis, lp.single_apply, hk]

/-- **Odd-Parity Diagonal Uniform Gap `≥ 2`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-diag-ge-two" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_diag_ge_two")]
theorem prolateOddInfOp_basis_diag_ge_two (c : ℝ) (m : ℕ) :
    2 ≤ (⟪prolateBasis m, (prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩⟫_ℂ).re := by
  rw [prolateOddInfOp_basis_inner_eq_diag]
  simp only [Complex.ofReal_re]
  unfold prolateOddDiagEntry prolateDiagEntry
  have hkin : (2 : ℝ) ≤ ((2 * m + 1 : ℕ) : ℝ) * (((2 * m + 1 : ℕ) : ℝ) + 1) := by
    have hm : (0 : ℝ) ≤ (m : ℝ) := Nat.cast_nonneg m
    push_cast
    nlinarith
  have hpot : 0 ≤ c ^ 2 * legendreU2Diag (2 * m + 1) :=
    mul_nonneg (sq_nonneg c) (legendreU2Diag_pos (2 * m + 1)).le
  linarith

/-- **Odd-Parity Diagonal `c²`-Monotonicity:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-diag-mono" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_diag_mono")]
theorem prolateOddInfOp_basis_diag_mono {c₁ c₂ : ℝ} (hc : c₁ ^ 2 ≤ c₂ ^ 2) (m : ℕ) :
    (⟪prolateBasis m, (prolateOddInfOp c₁).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩⟫_ℂ).re ≤
      (⟪prolateBasis m, (prolateOddInfOp c₂).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩⟫_ℂ).re := by
  rw [prolateOddInfOp_basis_inner_eq_diag, prolateOddInfOp_basis_inner_eq_diag]
  simp only [Complex.ofReal_re]
  unfold prolateOddDiagEntry prolateDiagEntry
  have hd : 0 ≤ legendreU2Diag (2 * m + 1) := (legendreU2Diag_pos (2 * m + 1)).le
  nlinarith

/-! ### Cycle 31: Even-Parity Basis Complex-Shift Residual Norm Squared -/

/-- **Exact Complex-Shift Weyl Residual Norm Squared for Every Even Mode `e_m`:**
For any `c ∈ ℝ`, `m : ℕ`, and complex spectral parameter `z : ℂ`,
`‖P_c e_m - z e_m‖² = ‖prolateDiagEntry c (2m) - z‖² + prolateEvenOffDiag c m ^ 2
  + (if 0 < m then prolateEvenOffDiag c (m - 1) ^ 2 else 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-shift-residual-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_shift_residual_norm_sq")]
theorem prolateInfOp_basis_shift_residual_norm_sq (c : ℝ) (m : ℕ) (z : ℂ) :
    ‖(prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ - z • prolateBasis m‖ ^ 2 =
      ‖((prolateDiagEntry c (2 * m) : ℝ) : ℂ) - z‖ ^ 2 +
      prolateEvenOffDiag c m ^ 2 +
      (if 0 < m then prolateEvenOffDiag c (m - 1) ^ 2 else 0) := by
  rw [prolateL2_norm_sq_eq_tsum]
  have hterm : ∀ k : ℕ,
      ‖((prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ - z • prolateBasis m) k‖ ^ 2 =
      (if k = m then ‖((prolateDiagEntry c (2 * m) : ℝ) : ℂ) - z‖ ^ 2 else 0) +
      (if k = m + 1 then prolateEvenOffDiag c m ^ 2 else 0) +
      (if 0 < m ∧ k = m - 1 then prolateEvenOffDiag c (m - 1) ^ 2 else 0) := by
    intro k
    simp only [lp.coeFn_sub, lp.coeFn_smul, Pi.sub_apply, Pi.smul_apply, smul_eq_mul,
      prolateInfOp_basis_apply]
    unfold prolateBasis
    by_cases hkm : k = m
    · subst hkm
      have hne2 : ¬ (0 < k ∧ k = k - 1) := by omega
      simp [lp.single_apply, hne2]
    · by_cases hk1 : k = m + 1
      · subst hk1
        have hne2 : ¬ (0 < m ∧ m + 1 = m - 1) := by omega
        have hnn : 0 ≤ prolateEvenOffDiag c m := by
          unfold prolateEvenOffDiag legendreU2Off; positivity
        simp [lp.single_apply, hne2, Complex.norm_real, Real.norm_of_nonneg hnn]
      · by_cases hk2 : 0 < m ∧ k = m - 1
        · obtain ⟨hmpos, hk_eq⟩ := hk2
          subst hk_eq
          have hne_m : ¬ (m - 1 = m) := by omega
          have hnn : 0 ≤ prolateEvenOffDiag c (m - 1) := by
            unfold prolateEvenOffDiag legendreU2Off; positivity
          simp [lp.single_apply, hmpos, hne_m, Complex.norm_real, Real.norm_of_nonneg hnn]
        · simp [lp.single_apply, hkm, hk1, hk2]
  rw [tsum_congr hterm]
  have hs0 : Summable (fun k : ℕ =>
      if k = m then ‖((prolateDiagEntry c (2 * m) : ℝ) : ℂ) - z‖ ^ 2 else 0) :=
    summable_of_ne_finset_zero (s := {m}) fun k hk => by simp [show k ≠ m by simpa using hk]
  have hs1 : Summable (fun k : ℕ =>
      if k = m + 1 then prolateEvenOffDiag c m ^ 2 else 0) :=
    summable_of_ne_finset_zero (s := {m + 1}) fun k hk => by simp [show k ≠ m + 1 by simpa using hk]
  have hs2 : Summable (fun k : ℕ =>
      if 0 < m ∧ k = m - 1 then prolateEvenOffDiag c (m - 1) ^ 2 else 0) :=
    summable_of_ne_finset_zero (s := {m - 1}) fun k hk => by
      simp [show k ≠ m - 1 by simpa using hk]
  rw [(hs0.add hs1).tsum_add hs2, hs0.tsum_add hs1, tsum_ite_eq, tsum_ite_eq]
  congr 1
  by_cases hm : 0 < m
  · simp [hm, tsum_ite_eq]
  · simp [hm]

/-! ### Cycle 32: Odd-Parity Basis Complex-Shift Residual Norm Squared & Uniform Bound -/

/-- **Exact Complex-Shift Weyl Residual Norm Squared for Every Odd Mode `e_m`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-shift-residual-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_shift_residual_norm_sq")]
theorem prolateOddInfOp_basis_shift_residual_norm_sq (c : ℝ) (m : ℕ) (z : ℂ) :
    ‖(prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ - z • prolateBasis m‖ ^ 2 =
      ‖((prolateOddDiagEntry c m : ℝ) : ℂ) - z‖ ^ 2 +
      prolateOddOffDiag c m ^ 2 +
      (if 0 < m then prolateOddOffDiag c (m - 1) ^ 2 else 0) := by
  rw [prolateL2_norm_sq_eq_tsum]
  have hterm : ∀ k : ℕ,
      ‖((prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ - z • prolateBasis m) k‖ ^ 2 =
      (if k = m then ‖((prolateOddDiagEntry c m : ℝ) : ℂ) - z‖ ^ 2 else 0) +
      (if k = m + 1 then prolateOddOffDiag c m ^ 2 else 0) +
      (if 0 < m ∧ k = m - 1 then prolateOddOffDiag c (m - 1) ^ 2 else 0) := by
    intro k
    simp only [lp.coeFn_sub, lp.coeFn_smul, Pi.sub_apply, Pi.smul_apply, smul_eq_mul,
      prolateOddInfOp_basis_apply]
    unfold prolateBasis
    by_cases hkm : k = m
    · subst hkm
      have hne2 : ¬ (0 < k ∧ k = k - 1) := by omega
      simp [lp.single_apply, hne2]
    · by_cases hk1 : k = m + 1
      · subst hk1
        have hne2 : ¬ (0 < m ∧ m + 1 = m - 1) := by omega
        have hnn : 0 ≤ prolateOddOffDiag c m := by
          unfold prolateOddOffDiag legendreU2Off; positivity
        simp [lp.single_apply, hne2, Complex.norm_real, Real.norm_of_nonneg hnn]
      · by_cases hk2 : 0 < m ∧ k = m - 1
        · obtain ⟨hmpos, hk_eq⟩ := hk2
          subst hk_eq
          have hne_m : ¬ (m - 1 = m) := by omega
          have hnn : 0 ≤ prolateOddOffDiag c (m - 1) := by
            unfold prolateOddOffDiag legendreU2Off; positivity
          simp [lp.single_apply, hmpos, hne_m, Complex.norm_real, Real.norm_of_nonneg hnn]
        · simp [lp.single_apply, hkm, hk1, hk2]
  rw [tsum_congr hterm]
  have hs0 : Summable (fun k : ℕ =>
      if k = m then ‖((prolateOddDiagEntry c m : ℝ) : ℂ) - z‖ ^ 2 else 0) :=
    summable_of_ne_finset_zero (s := {m}) fun k hk => by simp [show k ≠ m by simpa using hk]
  have hs1 : Summable (fun k : ℕ =>
      if k = m + 1 then prolateOddOffDiag c m ^ 2 else 0) :=
    summable_of_ne_finset_zero (s := {m + 1}) fun k hk => by simp [show k ≠ m + 1 by simpa using hk]
  have hs2 : Summable (fun k : ℕ =>
      if 0 < m ∧ k = m - 1 then prolateOddOffDiag c (m - 1) ^ 2 else 0) :=
    summable_of_ne_finset_zero (s := {m - 1}) fun k hk => by
      simp [show k ≠ m - 1 by simpa using hk]
  rw [(hs0.add hs1).tsum_add hs2, hs0.tsum_add hs1, tsum_ite_eq, tsum_ite_eq]
  congr 1
  by_cases hm : 0 < m
  · simp [hm, tsum_ite_eq]
  · simp [hm]

/-- **Uniform Odd-Parity Basis Residual Upper Bound (`≤ √2 c² / 3`):** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-residual-norm-le" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_residual_norm_le")]
theorem prolateOddInfOp_basis_residual_norm_le (c : ℝ) (m : ℕ) :
    ‖(prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ -
        ((prolateOddDiagEntry c m : ℝ) : ℂ) • prolateBasis m‖ ≤
      Real.sqrt 2 * (c ^ 2 / 3) := by
  have hsq := prolateOddInfOp_basis_shift_residual_norm_sq c m
    ((prolateOddDiagEntry c m : ℝ) : ℂ)
  simp only [sub_self, norm_zero, zero_pow two_ne_zero, zero_add] at hsq
  have hoff_le : ∀ j : ℕ, prolateOddOffDiag c j ^ 2 ≤ (c ^ 2 / 3) ^ 2 := by
    intro j
    have hnn : 0 ≤ prolateOddOffDiag c j := by
      unfold prolateOddOffDiag legendreU2Off; positivity
    have hle : prolateOddOffDiag c j ≤ c ^ 2 / 3 := by
      unfold prolateOddOffDiag
      have h1 := legendreU2Off_le_one_third (2 * j + 1)
      nlinarith [sq_nonneg c]
    exact pow_le_pow_left₀ hnn hle 2
  have hRHS_sq : (Real.sqrt 2 * (c ^ 2 / 3)) ^ 2 = 2 * (c ^ 2 / 3) ^ 2 := by
    rw [mul_pow, Real.sq_sqrt (by norm_num)]
  have hle_sq : ‖(prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ -
      ((prolateOddDiagEntry c m : ℝ) : ℂ) • prolateBasis m‖ ^ 2 ≤
      (Real.sqrt 2 * (c ^ 2 / 3)) ^ 2 := by
    rw [hsq, hRHS_sq]
    have h1 := hoff_le m
    by_cases hm : 0 < m
    · simp only [hm, ↓reduceIte]
      have h2 := hoff_le (m - 1)
      linarith
    · simp only [hm, ↓reduceIte, add_zero]
      nlinarith [sq_nonneg (c ^ 2 / 3)]
  have hRHS_nn : 0 ≤ Real.sqrt 2 * (c ^ 2 / 3) := by positivity
  nlinarith [norm_nonneg ((prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ -
    ((prolateOddDiagEntry c m : ℝ) : ℂ) • prolateBasis m)]

/-! ### Cycle 33: Full-Parity Exact `c = 0` Spectrum, Resolvent & `c²`-Continuity -/

/-- **Full-Parity Exact `c = 0` Even Eigenpairs:**
`(e_m, 0)` is an exact eigenvector of `prolateFullOp 0` with eigenvalue `2m(2m+1)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-zero-even-eigenpair" (title := "satograssmannian-connesprolateoperator: prolateFullOp_zero_even_eigenpair")]
theorem prolateFullOp_zero_even_eigenpair (m : ℕ) :
    (prolateFullOp 0).op
      ⟨prolateFullPair (prolateBasis m) 0,
        ⟨prolateBasis_mem_dom m, prolateOddKineticDom.zero_mem⟩⟩ =
      ((prolateKinWeight m : ℝ) : ℂ) • prolateFullPair (prolateBasis m) 0 := by
  apply lp.ext; funext b; cases b
  · change (prolateInfOp 0).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ =
      ((prolateKinWeight m : ℝ) : ℂ) • prolateBasis m
    exact prolateInfOp_zero_basis_exact_eigenpair m
  · change (prolateOddInfOp 0).op ⟨0, prolateOddKineticDom.zero_mem⟩ =
      ((prolateKinWeight m : ℝ) : ℂ) • (0 : ProlateL2)
    rw [smul_zero]
    exact (prolateOddInfOp 0).op.map_zero

/-- **Full-Parity Exact `c = 0` Odd Eigenpairs:**
`(0, e_m)` is an exact eigenvector of `prolateFullOp 0` with eigenvalue `(2m+1)(2m+2)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-zero-odd-eigenpair" (title := "satograssmannian-connesprolateoperator: prolateFullOp_zero_odd_eigenpair")]
theorem prolateFullOp_zero_odd_eigenpair (m : ℕ) :
    (prolateFullOp 0).op
      ⟨prolateFullPair 0 (prolateBasis m),
        ⟨prolateInfKineticDom.zero_mem, prolateBasis_mem_odd_dom m⟩⟩ =
      ((prolateOddKinWeight m : ℝ) : ℂ) • prolateFullPair 0 (prolateBasis m) := by
  apply lp.ext; funext b; cases b
  · change (prolateInfOp 0).op ⟨0, prolateInfKineticDom.zero_mem⟩ =
      ((prolateOddKinWeight m : ℝ) : ℂ) • (0 : ProlateL2)
    rw [smul_zero]
    exact (prolateInfOp 0).op.map_zero
  · change (prolateOddInfOp 0).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ =
      ((prolateOddKinWeight m : ℝ) : ℂ) • prolateBasis m
    exact prolateOddInfOp_zero_basis_exact_eigenpair m

/-- **Resolvent Norm Bound for `prolateFullOp c` on `ℓ² ⊕₂ ℓ²`:**
`‖p‖ ≤ ‖(P_c + i μ I) p‖ / |μ|` for every `μ ≠ 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-resolvent-norm-le" (title := "satograssmannian-connesprolateoperator: prolateFullOp_resolvent_norm_le")]
theorem prolateFullOp_resolvent_norm_le (c : ℝ) {μ : ℝ} (hμ : μ ≠ 0)
    (p : (prolateFullOp c).dom) :
    ‖(p : ProlateFullL2)‖ ≤
      ‖(prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2)‖ / |μ| := by
  have hpyth := (prolateFullOp c).norm_sq_add_smul_I μ p
  have hμ_pos : 0 < |μ| := abs_pos.mpr hμ
  rw [le_div_iff₀ hμ_pos]
  have hsq : (‖(p : ProlateFullL2)‖ * |μ|) ^ 2 ≤
      ‖(prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2)‖ ^ 2 := by
    rw [mul_pow, sq_abs, hpyth]
    nlinarith [sq_nonneg ‖(prolateFullOp c).op p‖]
  nlinarith [mul_nonneg (norm_nonneg (p : ProlateFullL2)) (abs_nonneg μ),
    norm_nonneg ((prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2))]

/-- **Cutoff-Parameter Continuity of `prolateFullOp c` on `ℓ² ⊕₂ ℓ²`:**
`‖P_{c₁} p - P_{c₂} p‖ ≤ 2 |c₁² - c₂²| ‖p‖` for every `p ∈ prolateFullKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-sub-norm-le" (title := "satograssmannian-connesprolateoperator: prolateFullOp_sub_norm_le")]
theorem prolateFullOp_sub_norm_le (c₁ c₂ : ℝ) (p : prolateFullKineticDom) :
    ‖(prolateFullOp c₁).op p - (prolateFullOp c₂).op p‖ ≤
      2 * |c₁ ^ 2 - c₂ ^ 2| * ‖(p : ProlateFullL2)‖ := by
  have he := prolateInfOp_sub_norm_le c₁ c₂ ⟨p.1 false, p.2.1⟩
  have ho := prolateOddInfOp_sub_norm_le c₁ c₂ ⟨p.1 true, p.2.2⟩
  have hsq : ‖(prolateFullOp c₁).op p - (prolateFullOp c₂).op p‖ ^ 2 ≤
      (2 * |c₁ ^ 2 - c₂ ^ 2| * ‖(p : ProlateFullL2)‖) ^ 2 := by
    rw [prolateFullL2_norm_sq, mul_pow, prolateFullL2_norm_sq]
    change ‖(prolateInfOp c₁).op ⟨p.1 false, p.2.1⟩ - (prolateInfOp c₂).op ⟨p.1 false, p.2.1⟩‖ ^ 2 +
        ‖(prolateOddInfOp c₁).op ⟨p.1 true, p.2.2⟩ - (prolateOddInfOp c₂).op ⟨p.1 true, p.2.2⟩‖ ^ 2 ≤
      (2 * |c₁ ^ 2 - c₂ ^ 2|) ^ 2 * (‖p.1 false‖ ^ 2 + ‖p.1 true‖ ^ 2)
    have h1 : ‖(prolateInfOp c₁).op ⟨p.1 false, p.2.1⟩ - (prolateInfOp c₂).op ⟨p.1 false, p.2.1⟩‖ ^ 2 ≤
        (2 * |c₁ ^ 2 - c₂ ^ 2| * ‖p.1 false‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) he 2
    have h2 : ‖(prolateOddInfOp c₁).op ⟨p.1 true, p.2.2⟩ - (prolateOddInfOp c₂).op ⟨p.1 true, p.2.2⟩‖ ^ 2 ≤
        (2 * |c₁ ^ 2 - c₂ ^ 2| * ‖p.1 true‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) ho 2
    rw [mul_pow] at h1 h2
    linarith
  nlinarith [norm_nonneg ((prolateFullOp c₁).op p - (prolateFullOp c₂).op p),
    mul_nonneg (show 0 ≤ 2 * |c₁ ^ 2 - c₂ ^ 2| by positivity) (norm_nonneg (p : ProlateFullL2))]

/-! ### Cycle 35: Full-Parity Operator-Core Graph-Norm Convergence & Uniqueness -/

/-- Simultaneous level-`N` truncation of both parity sectors on `ProlateFullL2`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatefulltrunc" (title := "satograssmannian-connesprolateoperator: prolateFullTrunc")]
noncomputable def prolateFullTrunc (N : ℕ) (p : ProlateFullL2) : ProlateFullL2 :=
  prolateFullPair (prolateTrunc N (p false)) (prolateTrunc N (p true))

/-- Every full-parity truncation `prolateFullTrunc N p` belongs to `prolateFullKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefulltrunc-mem-dom" (title := "satograssmannian-connesprolateoperator: prolateFullTrunc_mem_dom")]
theorem prolateFullTrunc_mem_dom (N : ℕ) (p : ProlateFullL2) :
    prolateFullTrunc N p ∈ prolateFullKineticDom :=
  ⟨prolateTrunc_mem_dom N (p false), prolateTrunc_mem_odd_dom N (p true)⟩

/-- **Full-Parity Operator-Core Graph-Norm Convergence:**
For every `c ∈ ℝ` and `p ∈ prolateFullKineticDom`, both `‖p - prolateFullTrunc N p‖ → 0`
and `‖P_c p - P_c (prolateFullTrunc N p)‖ → 0` as `N → ∞`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-trunc-tendsto" (title := "satograssmannian-connesprolateoperator: prolateFullOp_trunc_tendsto")]
theorem prolateFullOp_trunc_tendsto (c : ℝ) (p : prolateFullKineticDom) :
    Filter.Tendsto (fun N : ℕ => ‖(p : ProlateFullL2) - prolateFullTrunc N (p : ProlateFullL2)‖)
      Filter.atTop (nhds 0) ∧
    Filter.Tendsto (fun N : ℕ =>
      ‖(prolateFullOp c).op p -
        (prolateFullOp c).op ⟨prolateFullTrunc N (p : ProlateFullL2),
          prolateFullTrunc_mem_dom N (p : ProlateFullL2)⟩‖)
      Filter.atTop (nhds 0) := by
  have he := prolateInfOp_trunc_tendsto c ⟨p.1 false, p.2.1⟩
  have ho := prolateOddInfOp_trunc_tendsto c ⟨p.1 true, p.2.2⟩
  constructor
  · have hsq : Filter.Tendsto (fun N : ℕ =>
        ‖(p : ProlateFullL2) - prolateFullTrunc N (p : ProlateFullL2)‖ ^ 2)
        Filter.atTop (nhds 0) := by
      have hsum : Filter.Tendsto (fun N : ℕ =>
          ‖p.1 false - prolateTrunc N (p.1 false)‖ ^ 2 +
            ‖p.1 true - prolateTrunc N (p.1 true)‖ ^ 2)
          Filter.atTop (nhds 0) := by
        simpa using (he.1.pow 2).add (ho.1.pow 2)
      refine hsum.congr fun N => ?_
      rw [prolateFullL2_norm_sq]
      rfl
    have hsqrt := hsq.sqrt
    rw [Real.sqrt_zero] at hsqrt
    exact hsqrt.congr fun N => Real.sqrt_sq (norm_nonneg _)
  · have hsq : Filter.Tendsto (fun N : ℕ =>
        ‖(prolateFullOp c).op p -
          (prolateFullOp c).op ⟨prolateFullTrunc N (p : ProlateFullL2),
            prolateFullTrunc_mem_dom N (p : ProlateFullL2)⟩‖ ^ 2)
        Filter.atTop (nhds 0) := by
      have hsum : Filter.Tendsto (fun N : ℕ =>
          ‖(prolateInfOp c).op ⟨p.1 false, p.2.1⟩ -
              (prolateInfOp c).op ⟨prolateTrunc N (p.1 false),
                prolateTrunc_mem_dom N (p.1 false)⟩‖ ^ 2 +
            ‖(prolateOddInfOp c).op ⟨p.1 true, p.2.2⟩ -
              (prolateOddInfOp c).op ⟨prolateTrunc N (p.1 true),
                prolateTrunc_mem_odd_dom N (p.1 true)⟩‖ ^ 2)
          Filter.atTop (nhds 0) := by
        have h := (he.2.pow 2).add (ho.2.pow 2)
        rw [zero_pow two_ne_zero, add_zero] at h
        exact h
      refine hsum.congr fun N => ?_
      rw [prolateFullL2_norm_sq]
      rfl
    have hsqrt := hsq.sqrt
    rw [Real.sqrt_zero] at hsqrt
    exact hsqrt.congr fun N => Real.sqrt_sq (norm_nonneg _)

/-- **Full-Parity Core Uniqueness:** any map agreeing with `prolateFullOp c` on all
finite truncations `prolateFullTrunc N p` and converging to `f p` equals `prolateFullOp c p`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-eq-of-trunc-eq" (title := "satograssmannian-connesprolateoperator: prolateFullOp_eq_of_trunc_eq")]
theorem prolateFullOp_eq_of_trunc_eq (c : ℝ) (f : prolateFullKineticDom → ProlateFullL2)
    (p : prolateFullKineticDom)
    (hagree : ∀ N : ℕ,
      f ⟨prolateFullTrunc N (p : ProlateFullL2), prolateFullTrunc_mem_dom N (p : ProlateFullL2)⟩ =
        (prolateFullOp c).op ⟨prolateFullTrunc N (p : ProlateFullL2),
          prolateFullTrunc_mem_dom N (p : ProlateFullL2)⟩)
    (htend : Filter.Tendsto (fun N : ℕ =>
      f ⟨prolateFullTrunc N (p : ProlateFullL2), prolateFullTrunc_mem_dom N (p : ProlateFullL2)⟩)
      Filter.atTop (nhds (f p))) :
    f p = (prolateFullOp c).op p := by
  have hP_tend : Filter.Tendsto (fun N : ℕ =>
      (prolateFullOp c).op ⟨prolateFullTrunc N (p : ProlateFullL2),
        prolateFullTrunc_mem_dom N (p : ProlateFullL2)⟩)
      Filter.atTop (nhds ((prolateFullOp c).op p)) := by
    rw [tendsto_iff_norm_sub_tendsto_zero]
    have h2 := (prolateFullOp_trunc_tendsto c p).2
    exact h2.congr fun N => by rw [norm_sub_rev]
  exact tendsto_nhds_unique (htend.congr hagree) hP_tend

/-! ### Cycle 36: Full-Parity `c = 0` Nonnegativity & `λ → ∞` Strong-Limit Bridge -/

/-- **Nonnegativity of the Full-Parity Spectrum at `c = 0`:**
Every eigenvalue `λ` of `prolateFullOp 0` on `ℓ² ⊕₂ ℓ²` satisfies `0 ≤ λ.re`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-zero-eigenvalue-nonneg" (title := "satograssmannian-connesprolateoperator: prolateFullOp_zero_eigenvalue_nonneg")]
theorem prolateFullOp_zero_eigenvalue_nonneg {lam : ℂ} {p : (prolateFullOp 0).dom}
    (hp : (p : ProlateFullL2) ≠ 0) (heig : (prolateFullOp 0).op p = lam • (p : ProlateFullL2)) :
    0 ≤ lam.re := by
  have he : (prolateInfOp 0).op ⟨p.1 false, p.2.1⟩ = lam • (p.1 false) :=
    congr_fun (congr_arg Subtype.val heig) false
  have ho : (prolateOddInfOp 0).op ⟨p.1 true, p.2.2⟩ = lam • (p.1 true) :=
    congr_fun (congr_arg Subtype.val heig) true
  by_cases hfe : p.1 false = 0
  · have hfo : p.1 true ≠ 0 := by
      intro h0
      apply hp
      apply lp.ext; funext b; cases b
      · exact hfe
      · exact h0
    linarith [prolateOddInfOp_zero_eigenvalue_ge_two hfo ho]
  · exact (prolateInfOp_zero_eigenvalue_nonneg hfe he).2

/-- **Exact `λ → ∞` Strong-Limit `SpectralRealization` Criterion for `prolateFullOp`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefull-limit-spectral-realization" (title := "satograssmannian-connesprolateoperator: prolateFull_limit_spectral_realization")]
theorem prolateFull_limit_spectral_realization
    (c : ℕ → ℝ) (P_inf : SymmetricOp ProlateFullL2) (Ξ : ℂ → ℂ)
    (hLimit : ∀ z : ℂ, Ξ z = 0 →
      ∃ p : P_inf.dom,
        (p : ProlateFullL2) ≠ 0 ∧
        ∃ hdom : ∀ n : ℕ, (p : ProlateFullL2) ∈ (prolateFullOp (c n)).dom,
          Filter.Tendsto (fun n : ℕ => (prolateFullOp (c n)).op ⟨(p : ProlateFullL2), hdom n⟩)
            Filter.atTop (nhds (P_inf.op p)) ∧
          Filter.Tendsto (fun n : ℕ => (prolateFullOp (c n)).op ⟨(p : ProlateFullL2), hdom n⟩)
            Filter.atTop (nhds (z • (p : ProlateFullL2)))) :
    Signals.SatoGrassmannian.RemainingGaps.SpectralRealization P_inf Ξ ∧
    AllRealZeros Ξ := by
  have hSpec : Signals.SatoGrassmannian.RemainingGaps.SpectralRealization P_inf Ξ := by
    intro z hz
    obtain ⟨p, hp, hdom, htP, htz⟩ := hLimit z hz
    exact ⟨p, hp, tendsto_nhds_unique htP htz⟩
  exact ⟨hSpec, Signals.SatoGrassmannian.RemainingGaps.allRealZeros_of_spectral_realization hSpec⟩

/-! ### Cycle 37: Full-Parity Basis Complex-Shift Weyl Residuals -/

/-- **Full-Parity Even-Mode Complex-Shift Residual Norm Squared:**
`‖P_c (e_m, 0) - z (e_m, 0)‖² = ‖prolateDiagEntry c (2m) - z‖² + prolateEvenOffDiag c m ^ 2
  + (if 0 < m then prolateEvenOffDiag c (m - 1) ^ 2 else 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-even-basis-residual-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateFullOp_even_basis_residual_norm_sq")]
theorem prolateFullOp_even_basis_residual_norm_sq (c : ℝ) (m : ℕ) (z : ℂ) :
    ‖(prolateFullOp c).op
        ⟨prolateFullPair (prolateBasis m) 0,
          ⟨prolateBasis_mem_dom m, prolateOddKineticDom.zero_mem⟩⟩ -
        z • prolateFullPair (prolateBasis m) 0‖ ^ 2 =
      ‖((prolateDiagEntry c (2 * m) : ℝ) : ℂ) - z‖ ^ 2 +
      prolateEvenOffDiag c m ^ 2 +
      (if 0 < m then prolateEvenOffDiag c (m - 1) ^ 2 else 0) := by
  rw [prolateFullL2_norm_sq]
  have hzero : (prolateOddInfOp c).op ⟨0, prolateOddKineticDom.zero_mem⟩ - z • (0 : ProlateL2) = 0 := by
    rw [smul_zero, sub_zero]
    exact (prolateOddInfOp c).op.map_zero
  change ‖(prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ - z • prolateBasis m‖ ^ 2 +
      ‖(prolateOddInfOp c).op ⟨0, prolateOddKineticDom.zero_mem⟩ - z • (0 : ProlateL2)‖ ^ 2 = _
  rw [hzero, norm_zero, zero_pow two_ne_zero, add_zero]
  exact prolateInfOp_basis_shift_residual_norm_sq c m z

/-- **Full-Parity Odd-Mode Complex-Shift Residual Norm Squared:**
`‖P_c (0, e_m) - z (0, e_m)‖² = ‖prolateOddDiagEntry c m - z‖² + prolateOddOffDiag c m ^ 2
  + (if 0 < m then prolateOddOffDiag c (m - 1) ^ 2 else 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-odd-basis-residual-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateFullOp_odd_basis_residual_norm_sq")]
theorem prolateFullOp_odd_basis_residual_norm_sq (c : ℝ) (m : ℕ) (z : ℂ) :
    ‖(prolateFullOp c).op
        ⟨prolateFullPair 0 (prolateBasis m),
          ⟨prolateInfKineticDom.zero_mem, prolateBasis_mem_odd_dom m⟩⟩ -
        z • prolateFullPair 0 (prolateBasis m)‖ ^ 2 =
      ‖((prolateOddDiagEntry c m : ℝ) : ℂ) - z‖ ^ 2 +
      prolateOddOffDiag c m ^ 2 +
      (if 0 < m then prolateOddOffDiag c (m - 1) ^ 2 else 0) := by
  rw [prolateFullL2_norm_sq]
  have hzero : (prolateInfOp c).op ⟨0, prolateInfKineticDom.zero_mem⟩ - z • (0 : ProlateL2) = 0 := by
    rw [smul_zero, sub_zero]
    exact (prolateInfOp c).op.map_zero
  change ‖(prolateInfOp c).op ⟨0, prolateInfKineticDom.zero_mem⟩ - z • (0 : ProlateL2)‖ ^ 2 +
      ‖(prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩ - z • prolateBasis m‖ ^ 2 = _
  rw [hzero, norm_zero, zero_pow two_ne_zero, zero_add]
  exact prolateOddInfOp_basis_shift_residual_norm_sq c m z

/-! ### Cycle 38: Full-Parity Unit Basis Norms & Relative Weyl Reality Theorem -/

/-- The embedded even basis vector `(e_m, 0)` has unit norm in `ProlateFullL2`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullpair-even-basis-norm" (title := "satograssmannian-connesprolateoperator: prolateFullPair_even_basis_norm")]
theorem prolateFullPair_even_basis_norm (m : ℕ) :
    ‖prolateFullPair (prolateBasis m) 0‖ = 1 := by
  have hsq : ‖prolateFullPair (prolateBasis m) 0‖ ^ 2 = 1 := by
    rw [prolateFullL2_norm_sq]
    simp [prolateBasis_norm]
  nlinarith [norm_nonneg (prolateFullPair (prolateBasis m) 0)]

/-- The embedded odd basis vector `(0, e_m)` has unit norm in `ProlateFullL2`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullpair-odd-basis-norm" (title := "satograssmannian-connesprolateoperator: prolateFullPair_odd_basis_norm")]
theorem prolateFullPair_odd_basis_norm (m : ℕ) :
    ‖prolateFullPair 0 (prolateBasis m)‖ = 1 := by
  have hsq : ‖prolateFullPair 0 (prolateBasis m)‖ ^ 2 = 1 := by
    rw [prolateFullL2_norm_sq]
    simp [prolateBasis_norm]
  nlinarith [norm_nonneg (prolateFullPair 0 (prolateBasis m))]

/-- **Normalization-Free Relative Weyl Reality Theorem for `prolateFullOp`:**
If `p_n ∈ dom(prolateFullOp (c n))` are nonzero and satisfy
`‖P_{c_n} p_n - z p_n‖ / ‖p_n‖ → 0`, then `z.im = 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-weyl-im-eq-zero-of-prolatefull-rel" (title := "satograssmannian-connesprolateoperator: weyl_im_eq_zero_of_prolateFull_relative_residual")]
theorem weyl_im_eq_zero_of_prolateFull_relative_residual
    (c : ℕ → ℝ) (z : ℂ) (p : ∀ n : ℕ, (prolateFullOp (c n)).dom)
    (hne : ∀ n : ℕ, ((p n : (prolateFullOp (c n)).dom) : ProlateFullL2) ≠ 0)
    (hres : Filter.Tendsto (fun n : ℕ =>
      ‖(prolateFullOp (c n)).op (p n) - z • ((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖ /
        ‖((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖)
      Filter.atTop (nhds 0)) :
    z.im = 0 :=
  weyl_im_eq_zero_of_relative_residual_tendsto_zero (fun n => prolateFullOp (c n)) z p hne hres

/-! ### Cycle 39: Even/Odd Sector Orthogonality & Direct-Sum Pythagorean Law -/

/-- **Exact Orthogonality of Even and Odd Parity Sectors in `ProlateFullL2`:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullpair-even-odd-inner-eq-zero" (title := "satograssmannian-connesprolateoperator: prolateFullPair_even_odd_inner_eq_zero")]
theorem prolateFullPair_even_odd_inner_eq_zero (xe xo : ProlateL2) :
    ⟪prolateFullPair xe 0, prolateFullPair 0 xo⟫_ℂ = 0 := by
  rw [prolateFullL2_inner]
  simp

/-- **Pythagorean Norm Decomposition in `ProlateFullL2`:**
`‖(xe, xo)‖² = ‖(xe, 0)‖² + ‖(0, xo)‖²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullpair-norm-sq-split" (title := "satograssmannian-connesprolateoperator: prolateFullPair_norm_sq_split")]
theorem prolateFullPair_norm_sq_split (xe xo : ProlateL2) :
    ‖prolateFullPair xe xo‖ ^ 2 =
      ‖prolateFullPair xe 0‖ ^ 2 + ‖prolateFullPair 0 xo‖ ^ 2 := by
  simp only [prolateFullL2_norm_sq, prolateFullPair_false, prolateFullPair_true,
    norm_zero, zero_pow two_ne_zero, add_zero, zero_add]

/-- **Invariant-Sector Action of `prolateFullOp c`:**
`prolateFullOp c` preserves the orthogonal even/odd splitting identically:
`P_c (xe, xo) = (P_c^even xe, P_c^odd xo)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-apply-pair" (title := "satograssmannian-connesprolateoperator: prolateFullOp_apply_pair")]
theorem prolateFullOp_apply_pair (c : ℝ) (xe : prolateInfKineticDom) (xo : prolateOddKineticDom) :
    (prolateFullOp c).op ⟨prolateFullPair xe.1 xo.1, ⟨xe.2, xo.2⟩⟩ =
      prolateFullPair ((prolateInfOp c).op xe) ((prolateOddInfOp c).op xo) := by
  apply lp.ext; funext b; cases b <;> rfl

/-! ### Cycle 40: Exact Parity Decoupling of Eigenpairs & Weyl Residuals -/

/-- **Exact Parity Decoupling of Eigenpairs:**
`(xe, xo)` satisfies `P_c (xe, xo) = λ (xe, xo)` if and only if
`P_c^even xe = λ xe` and `P_c^odd xo = λ xo`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-eigenpair-iff" (title := "satograssmannian-connesprolateoperator: prolateFullOp_eigenpair_iff")]
theorem prolateFullOp_eigenpair_iff (c : ℝ) (lam : ℂ)
    (xe : prolateInfKineticDom) (xo : prolateOddKineticDom) :
    (prolateFullOp c).op ⟨prolateFullPair xe.1 xo.1, ⟨xe.2, xo.2⟩⟩ =
        lam • prolateFullPair xe.1 xo.1 ↔
      ((prolateInfOp c).op xe = lam • xe.1 ∧ (prolateOddInfOp c).op xo = lam • xo.1) := by
  constructor
  · intro h
    exact ⟨congr_fun (congr_arg Subtype.val h) false,
      congr_fun (congr_arg Subtype.val h) true⟩
  · rintro ⟨he, ho⟩
    apply lp.ext; funext b; cases b
    · exact he
    · exact ho

/-- **Pythagorean Weyl Residual Decomposition Across Both Parity Sectors:**
`‖P_c (xe, xo) - z (xe, xo)‖² = ‖P_c^even xe - z xe‖² + ‖P_c^odd xo - z xo‖²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-pair-residual-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateFullOp_pair_residual_norm_sq")]
theorem prolateFullOp_pair_residual_norm_sq (c : ℝ) (z : ℂ)
    (xe : prolateInfKineticDom) (xo : prolateOddKineticDom) :
    ‖(prolateFullOp c).op ⟨prolateFullPair xe.1 xo.1, ⟨xe.2, xo.2⟩⟩ -
        z • prolateFullPair xe.1 xo.1‖ ^ 2 =
      ‖(prolateInfOp c).op xe - z • xe.1‖ ^ 2 +
      ‖(prolateOddInfOp c).op xo - z • xo.1‖ ^ 2 := by
  rw [prolateFullL2_norm_sq]
  rfl

/-! ### Cycle 41: Sector-to-Full Weyl Lift & Uniform Even-Mode Basis Residual Bound -/

/-- **Uniform Even-Parity Basis Residual Upper Bound (`≤ √2 c² / 3`):** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-residual-norm-le-sqrt2" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_residual_norm_le_sqrt2")]
theorem prolateInfOp_basis_residual_norm_le_sqrt2 (c : ℝ) (m : ℕ) :
    ‖(prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
        ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m‖ ≤
      Real.sqrt 2 * (c ^ 2 / 3) := by
  have hsq := prolateInfOp_basis_shift_residual_norm_sq c m
    ((prolateDiagEntry c (2 * m) : ℝ) : ℂ)
  simp only [sub_self, norm_zero, zero_pow two_ne_zero, zero_add] at hsq
  have hoff_le : ∀ j : ℕ, prolateEvenOffDiag c j ^ 2 ≤ (c ^ 2 / 3) ^ 2 := by
    intro j
    have hnn : 0 ≤ prolateEvenOffDiag c j := by
      unfold prolateEvenOffDiag legendreU2Off; positivity
    have hle : prolateEvenOffDiag c j ≤ c ^ 2 / 3 := by
      unfold prolateEvenOffDiag
      have h1 := legendreU2Off_le_one_third (2 * j)
      nlinarith [sq_nonneg c]
    exact pow_le_pow_left₀ hnn hle 2
  have hRHS_sq : (Real.sqrt 2 * (c ^ 2 / 3)) ^ 2 = 2 * (c ^ 2 / 3) ^ 2 := by
    rw [mul_pow, Real.sq_sqrt (by norm_num)]
  have hle_sq : ‖(prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
      ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m‖ ^ 2 ≤
      (Real.sqrt 2 * (c ^ 2 / 3)) ^ 2 := by
    rw [hsq, hRHS_sq]
    have h1 := hoff_le m
    by_cases hm : 0 < m
    · simp only [hm, ↓reduceIte]
      have h2 := hoff_le (m - 1)
      linarith
    · simp only [hm, ↓reduceIte, add_zero]
      nlinarith [sq_nonneg (c ^ 2 / 3)]
  have hRHS_nn : 0 ≤ Real.sqrt 2 * (c ^ 2 / 3) := by positivity
  nlinarith [norm_nonneg ((prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩ -
    ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) • prolateBasis m)]

/-- **Parity-Complete Weyl Lift:** if `xe_n` is a unit Weyl sequence for `prolateInfOp (c n)`
and `xo_n` is a unit Weyl sequence for `prolateOddInfOp (c n)` at the same `z : ℂ`, then
`p_n = (1 / √2) (xe_n, xo_n)` is a unit Weyl sequence for `prolateFullOp (c n)` and `z.im = 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-weyl-im-eq-zero-of-both-sectors" (title := "satograssmannian-connesprolateoperator: weyl_im_eq_zero_of_both_sectors")]
theorem weyl_im_eq_zero_of_both_sectors
    (c : ℕ → ℝ) (z : ℂ)
    (xe : ∀ n : ℕ, (prolateInfOp (c n)).dom)
    (xo : ∀ n : ℕ, (prolateOddInfOp (c n)).dom)
    (hunit_e : ∀ n : ℕ, ‖((xe n : (prolateInfOp (c n)).dom) : ProlateL2)‖ = 1)
    (hunit_o : ∀ n : ℕ, ‖((xo n : (prolateOddInfOp (c n)).dom) : ProlateL2)‖ = 1)
    (hres_e : Filter.Tendsto (fun n : ℕ =>
      ‖(prolateInfOp (c n)).op (xe n) - z • ((xe n : (prolateInfOp (c n)).dom) : ProlateL2)‖)
      Filter.atTop (nhds 0))
    (hres_o : Filter.Tendsto (fun n : ℕ =>
      ‖(prolateOddInfOp (c n)).op (xo n) - z • ((xo n : (prolateOddInfOp (c n)).dom) : ProlateL2)‖)
      Filter.atTop (nhds 0)) :
    z.im = 0 := by
  let p : ∀ n : ℕ, (prolateFullOp (c n)).dom := fun n =>
    ⟨prolateFullPair (xe n).1 (xo n).1, ⟨(xe n).2, (xo n).2⟩⟩
  have hne : ∀ n : ℕ, ((p n : (prolateFullOp (c n)).dom) : ProlateFullL2) ≠ 0 := by
    intro n h0
    have hsq : ‖((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖ ^ 2 = 2 := by
      rw [prolateFullL2_norm_sq]
      change ‖(xe n).1‖ ^ 2 + ‖(xo n).1‖ ^ 2 = 2
      rw [hunit_e n, hunit_o n]
      norm_num
    rw [h0, norm_zero, zero_pow two_ne_zero] at hsq
    norm_num at hsq
  have hnorm_p : ∀ n : ℕ, ‖((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖ = Real.sqrt 2 := by
    intro n
    have hsq : ‖((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖ ^ 2 = 2 := by
      rw [prolateFullL2_norm_sq]
      change ‖(xe n).1‖ ^ 2 + ‖(xo n).1‖ ^ 2 = 2
      rw [hunit_e n, hunit_o n]
      norm_num
    rw [← hsq, Real.sqrt_sq (norm_nonneg _)]
  have hres_sq : Filter.Tendsto (fun n : ℕ =>
      ‖(prolateFullOp (c n)).op (p n) -
        z • ((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖ ^ 2)
      Filter.atTop (nhds 0) := by
    have hsum : Filter.Tendsto (fun n : ℕ =>
        ‖(prolateInfOp (c n)).op (xe n) - z • (xe n).1‖ ^ 2 +
          ‖(prolateOddInfOp (c n)).op (xo n) - z • (xo n).1‖ ^ 2)
        Filter.atTop (nhds 0) := by
      have h := (hres_e.pow 2).add (hres_o.pow 2)
      rw [zero_pow two_ne_zero, add_zero] at h
      exact h
    exact hsum.congr fun n => (prolateFullOp_pair_residual_norm_sq (c n) z (xe n) (xo n)).symm
  have hres_p : Filter.Tendsto (fun n : ℕ =>
      ‖(prolateFullOp (c n)).op (p n) -
        z • ((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖ /
        ‖((p n : (prolateFullOp (c n)).dom) : ProlateFullL2)‖)
      Filter.atTop (nhds 0) := by
    have hsqrt := hres_sq.sqrt
    rw [Real.sqrt_zero] at hsqrt
    have hdiv := hsqrt.div_const (Real.sqrt 2)
    rw [zero_div] at hdiv
    refine hdiv.congr fun n => ?_
    rw [Real.sqrt_sq (norm_nonneg _), hnorm_p n]
  exact weyl_im_eq_zero_of_prolateFull_relative_residual c z p hne hres_p

/-! ### Cycle 42: Odd-Parity Finite-to-Infinite Boundary Leakage -/

/-- Every zero-padded finite vector `prolateEmbed N v` belongs to `prolateOddKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateembed-mem-odd-dom" (title := "satograssmannian-connesprolateoperator: prolateEmbed_mem_odd_dom")]
theorem prolateEmbed_mem_odd_dom (N : ℕ) (v : EuclideanSpace ℂ (Fin N)) :
    prolateEmbed N v ∈ prolateOddKineticDom := by
  refine summable_of_ne_finset_zero (s := Finset.range N) fun k hk => ?_
  have hnot : ¬ k < N := by simpa [Finset.mem_range] using hk
  change ‖((prolateOddKinWeight k : ℝ) : ℂ) * (if h : k < N then v ⟨k, h⟩ else 0)‖ ^ 2 = 0
  simp [hnot]

/-- **Exact Odd-Parity Boundary Leakage Beyond Mode `N - 1`:**
For any `N ≥ 1`, `v ∈ ℂ^N`, and `k ≥ N`,
`(P_c^odd (prolateEmbed N v))_k = prolateOddOffDiag c (N - 1) * v_{N-1}` if `k = N`,
and `0` for all `k > N`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-embed-tail" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_embed_tail")]
theorem prolateOddInfOp_embed_tail (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) {k : ℕ} (hk : N ≤ k) :
    ((prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩) k =
      if k = N then ((prolateOddOffDiag c (N - 1) : ℝ) : ℂ) * v ⟨N - 1, by omega⟩
      else 0 := by
  change ((prolateOddKinWeight k : ℝ) : ℂ) * (prolateEmbed N v) k +
      prolateOddInfPotentialCoord c (fun j => (prolateEmbed N v) j) k = _
  unfold prolateOddInfPotentialCoord prolateEmbed prolateOddOffDiag
  have hk_not : ¬ k < N := by omega
  have hk1_not : ¬ k + 1 < N := by omega
  have hk_pos : 0 < k := by omega
  by_cases heq : k = N
  · subst heq
    have hprev : k - 1 < k := by omega
    simp [hk1_not, hk_pos, hprev]; ring
  · have hprev_not : ¬ k - 1 < N := by omega
    simp [heq, hk_not, hk1_not, hk_pos, hprev_not]

/-- **Exact Odd-Parity Tail Leakage Norm:**
The `ℓ²` norm of the tail `(k ≥ N)` of `P_c^odd (prolateEmbed N v)` equals
`prolateOddOffDiag c (N - 1) * ‖v_{N-1}‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-embed-tail-norm" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_embed_tail_norm")]
theorem prolateOddInfOp_embed_tail_norm (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) :
    (∑' k : ℕ, if k < N then (0 : ℝ) else
      ‖((prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩) k‖ ^ 2) =
      (prolateOddOffDiag c (N - 1) * ‖v ⟨N - 1, by omega⟩‖) ^ 2 := by
  have hterm : ∀ k : ℕ,
      (if k < N then (0 : ℝ) else
        ‖((prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩) k‖ ^ 2) =
      if k = N then (prolateOddOffDiag c (N - 1) * ‖v ⟨N - 1, by omega⟩‖) ^ 2 else 0 := by
    intro k
    by_cases hlt : k < N
    · have hne : k ≠ N := by omega
      simp [hlt, hne]
    · have hge : N ≤ k := by omega
      simp only [hlt, ↓reduceIte]
      rw [prolateOddInfOp_embed_tail c hN v hge]
      by_cases heq : k = N
      · simp only [heq, ↓reduceIte, norm_mul, Complex.norm_real]
        have hnn : 0 ≤ prolateOddOffDiag c (N - 1) := by
          unfold prolateOddOffDiag legendreU2Off; positivity
        rw [Real.norm_of_nonneg hnn]
      · simp [heq]
  rw [tsum_congr hterm, tsum_ite_eq]

/-! ### Cycle 56: Odd-Parity & Full-Parity Finite-to-Infinite Boundary Leakage Suite -/

/-- Coordinate action of the finite-section odd-parity Connes prolate operator
`P_c^{odd,(N)}` on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddfincoord" (title := "satograssmannian-connesprolateoperator: prolateOddFinCoord")]
noncomputable def prolateOddFinCoord (c : ℝ) (N : ℕ)
    (v : EuclideanSpace ℂ (Fin N)) (k : Fin N) : ℂ :=
  ((prolateOddDiagEntry c (k : ℕ) : ℝ) : ℂ) * v k +
  (if h : (k : ℕ) + 1 < N then
    ((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * v ⟨(k : ℕ) + 1, h⟩ else 0) +
  (if h : 0 < (k : ℕ) then
    ((prolateOddOffDiag c ((k : ℕ) - 1) : ℝ) : ℂ) * v ⟨(k : ℕ) - 1, by omega⟩ else 0)

/-- Finite-section odd-parity Connes prolate linear map on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddfinlin" (title := "satograssmannian-connesprolateoperator: prolateOddFinLin")]
noncomputable def prolateOddFinLin (c : ℝ) (N : ℕ) :
    (⊤ : Submodule ℂ (EuclideanSpace ℂ (Fin N))) →ₗ[ℂ] EuclideanSpace ℂ (Fin N) where
  toFun x := WithLp.toLp 2 (prolateOddFinCoord c N x.1)
  map_add' x y := by
    ext k
    change prolateOddFinCoord c N (x.1 + y.1) k =
      prolateOddFinCoord c N x.1 k + prolateOddFinCoord c N y.1 k
    unfold prolateOddFinCoord
    split_ifs <;> simp <;> ring
  map_smul' a x := by
    ext k
    change prolateOddFinCoord c N (a • x.1) k = a * prolateOddFinCoord c N x.1 k
    unfold prolateOddFinCoord
    split_ifs <;> simp <;> ring

/-- Symmetry of the finite-section odd-parity Connes prolate operator `P_c^{odd,(N)}`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddfin-symm" (title := "satograssmannian-connesprolateoperator: prolateOddFin_symm")]
theorem prolateOddFin_symm (c : ℝ) (N : ℕ)
    (x y : (⊤ : Submodule ℂ (EuclideanSpace ℂ (Fin N)))) :
    @inner ℂ _ _ (prolateOddFinLin c N x) y.1 =
      @inner ℂ _ _ x.1 (prolateOddFinLin c N y) := by
  let vx : EuclideanSpace ℂ (Fin N) := x.1
  let vy : EuclideanSpace ℂ (Fin N) := y.1
  have hoff1 :
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          ((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k
        else 0) =
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          ((prolateOddOffDiag c ((j : ℕ) - 1) : ℝ) : ℂ) * star (vx j) * vy ⟨(j : ℕ) - 1, by omega⟩
        else 0) := by
    rw [sum_fin_shift_up_eq_down N (fun k h =>
      ((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k)]
    refine Finset.sum_congr rfl fun j _ => ?_
    split_ifs with h
    · have heq : (⟨(j : ℕ) - 1 + 1, by omega⟩ : Fin N) = j := Fin.ext (by dsimp; omega)
      rw [heq]
    · rfl
  have hoff2 :
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          star (vx k) * (((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩)
        else 0) =
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          star (vx ⟨(j : ℕ) - 1, by omega⟩) * (((prolateOddOffDiag c ((j : ℕ) - 1) : ℝ) : ℂ) * vy j)
        else 0) := by
    rw [sum_fin_shift_up_eq_down N (fun k h =>
      star (vx k) * (((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩))]
    refine Finset.sum_congr rfl fun j _ => ?_
    split_ifs with h
    · have heq : (⟨(j : ℕ) - 1 + 1, by omega⟩ : Fin N) = j := Fin.ext (by dsimp; omega)
      rw [heq]
    · rfl
  simp only [EuclideanSpace.inner_eq_star_dotProduct, dotProduct, prolateOddFinLin,
    LinearMap.coe_mk, AddHom.coe_mk]
  have hLHS :
      (∑ k : Fin N, vy k * (starRingEnd ℂ) (prolateOddFinCoord c N vx k)) =
        (∑ k : Fin N, ((prolateOddDiagEntry c (k : ℕ) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          ((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) + 1, h⟩) * vy k else 0) +
        (∑ k : Fin N, if h : 0 < (k : ℕ) then
          ((prolateOddOffDiag c ((k : ℕ) - 1) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) - 1, by omega⟩) * vy k else 0) := by
    rw [← Finset.sum_add_distrib, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun k _ => ?_
    unfold prolateOddFinCoord
    split_ifs <;> simp <;> ring
  have hRHS :
      (∑ k : Fin N, prolateOddFinCoord c N vy k * (starRingEnd ℂ) (vx k)) =
        (∑ k : Fin N, ((prolateOddDiagEntry c (k : ℕ) : ℝ) : ℂ) * star (vx k) * vy k) +
        (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          star (vx k) * (((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩) else 0) +
        (∑ k : Fin N, if h : 0 < (k : ℕ) then
          star (vx k) * (((prolateOddOffDiag c ((k : ℕ) - 1) : ℝ) : ℂ) * vy ⟨(k : ℕ) - 1, by omega⟩) else 0) := by
    rw [← Finset.sum_add_distrib, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun k _ => ?_
    unfold prolateOddFinCoord
    split_ifs <;> simp <;> ring
  have hclean1 :
      (∑ k : Fin N, if h : 0 < (k : ℕ) then
          ((prolateOddOffDiag c ((k : ℕ) - 1) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) - 1, by omega⟩) * vy k
        else 0) =
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          star (vx ⟨(j : ℕ) - 1, by omega⟩) * (((prolateOddOffDiag c ((j : ℕ) - 1) : ℝ) : ℂ) * vy j)
        else 0) :=
    Finset.sum_congr rfl fun j _ => by split_ifs <;> ring
  have hclean2 :
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          ((prolateOddOffDiag c ((j : ℕ) - 1) : ℝ) : ℂ) * star (vx j) * vy ⟨(j : ℕ) - 1, by omega⟩
        else 0) =
      (∑ k : Fin N, if h : 0 < (k : ℕ) then
          star (vx k) * (((prolateOddOffDiag c ((k : ℕ) - 1) : ℝ) : ℂ) * vy ⟨(k : ℕ) - 1, by omega⟩)
        else 0) :=
    Finset.sum_congr rfl fun k _ => by split_ifs <;> ring
  calc
    (∑ k : Fin N, vy k * (starRingEnd ℂ) (prolateOddFinCoord c N vx k))
        = (∑ k : Fin N, ((prolateOddDiagEntry c (k : ℕ) : ℝ) : ℂ) * star (vx k) * vy k) +
          (∑ j : Fin N, if h : 0 < (j : ℕ) then
            ((prolateOddOffDiag c ((j : ℕ) - 1) : ℝ) : ℂ) * star (vx j) * vy ⟨(j : ℕ) - 1, by omega⟩ else 0) +
          (∑ k : Fin N, if h : 0 < (k : ℕ) then
            ((prolateOddOffDiag c ((k : ℕ) - 1) : ℝ) : ℂ) * star (vx ⟨(k : ℕ) - 1, by omega⟩) * vy k else 0) := by
          rw [hLHS, hoff1]
    _ = (∑ k : Fin N, ((prolateOddDiagEntry c (k : ℕ) : ℝ) : ℂ) * star (vx k) * vy k) +
          (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
            star (vx k) * (((prolateOddOffDiag c (k : ℕ) : ℝ) : ℂ) * vy ⟨(k : ℕ) + 1, h⟩) else 0) +
          (∑ k : Fin N, if h : 0 < (k : ℕ) then
            star (vx k) * (((prolateOddOffDiag c ((k : ℕ) - 1) : ℝ) : ℂ) * vy ⟨(k : ℕ) - 1, by omega⟩) else 0) := by
          rw [hclean2, hclean1, ← hoff2]; ring
    _ = (∑ k : Fin N, prolateOddFinCoord c N vy k * (starRingEnd ℂ) (vx k)) := hRHS.symm

/-- **Finite-Section Odd-Parity Connes Prolate Operator `P_c^{odd,(N)}`** as a
`SymmetricOp` on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddop" (title := "satograssmannian-connesprolateoperator: prolateOddOp")]
noncomputable def prolateOddOp (c : ℝ) (N : ℕ) : SymmetricOp (EuclideanSpace ℂ (Fin N)) where
  dom := ⊤
  op := prolateOddFinLin c N
  symm := prolateOddFin_symm c N

/-- **Exact Odd-Parity Finite-to-Infinite Discrepancy Operator:**
For every `N ≥ 1`, `c : ℝ`, and `v ∈ EuclideanSpace ℂ (Fin N)`,
`P_c^odd (ι_N v) - ι_N (P_c^{odd,(N)} v) = lp.single 2 N (prolateOddOffDiag c (N - 1) * v_{N-1})`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-embed-sub-embed-op" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_embed_sub_embed_op")]
theorem prolateOddInfOp_embed_sub_embed_op (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) :
    (prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩ -
        prolateEmbed N ((prolateOddOp c N).op ⟨v, Submodule.mem_top⟩) =
      lp.single 2 N (((prolateOddOffDiag c (N - 1) : ℝ) : ℂ) * v ⟨N - 1, by omega⟩) := by
  ext k
  rw [lp.single_apply, Pi.single_apply]
  by_cases hlt : k < N
  · have hne : k ≠ N := by omega
    have hprev_lt : k - 1 < N := by omega
    have hLHS :
        ((prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩ -
          prolateEmbed N ((prolateOddOp c N).op ⟨v, Submodule.mem_top⟩)) k =
        ((prolateOddKinWeight k : ℝ) : ℂ) * (if h : k < N then v ⟨k, h⟩ else 0) +
          prolateOddInfPotentialCoord c (fun j => if h : j < N then v ⟨j, h⟩ else 0) k -
          (if h : k < N then prolateOddFinCoord c N v ⟨k, h⟩ else 0) := rfl
    rw [hLHS]
    simp only [hlt, hne, hprev_lt, ↓reduceDIte, ↓reduceIte, prolateOddKinWeight,
      prolateOddInfPotentialCoord, prolateOddFinCoord, prolateOddDiagEntry,
      prolateDiagEntry, prolateOddOffDiag]
    by_cases h1 : k + 1 < N
    · by_cases h0 : 0 < k
      · simp [h1, h0]; ring
      · simp [h1, h0]; ring
    · by_cases h0 : 0 < k
      · simp [h1, h0]; ring
      · simp [h1, h0]; ring
  · have hge : N ≤ k := by omega
    have hsub :
        ((prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩ -
          prolateEmbed N ((prolateOddOp c N).op ⟨v, Submodule.mem_top⟩)) k =
        ((prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩) k -
          (if h : k < N then prolateOddFinCoord c N v ⟨k, h⟩ else 0) := rfl
    rw [hsub]
    simp only [hlt, ↓reduceDIte, sub_zero]
    exact prolateOddInfOp_embed_tail c hN v hge

/-- **Exact Odd-Parity Boundary-Leakage Norm:**
`‖P_c^odd (ι_N v) - ι_N (P_c^{odd,(N)} v)‖ = prolateOddOffDiag c (N - 1) * ‖v_{N-1}‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-embed-boundary-leakage-norm" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_embed_boundary_leakage_norm")]
theorem prolateOddInfOp_embed_boundary_leakage_norm (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) :
    ‖(prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩ -
        prolateEmbed N ((prolateOddOp c N).op ⟨v, Submodule.mem_top⟩)‖ =
      prolateOddOffDiag c (N - 1) * ‖v ⟨N - 1, by omega⟩‖ := by
  rw [prolateOddInfOp_embed_sub_embed_op c hN v,
    lp.norm_single (by norm_num : (0 : ℝ≥0∞) < 2), norm_mul, Complex.norm_real]
  have hnn : 0 ≤ prolateOddOffDiag c (N - 1) := by
    unfold prolateOddOffDiag legendreU2Off; positivity
  rw [Real.norm_of_nonneg hnn]

/-- **Odd-Parity Finite-Section Eigenpair Weyl Residual Bound:**
If `v ∈ EuclideanSpace ℂ (Fin N)` is an eigenvector of `prolateOddOp c N` with eigenvalue `lam`,
then `prolateEmbed N v` is an approximate eigenvector of `prolateOddInfOp c` with residual
bounded uniformly by `(1 / 3) * c² * ‖v_{N-1}‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-embed-eigenpair-residual-le" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_embed_eigenpair_residual_le")]
theorem prolateOddInfOp_embed_eigenpair_residual_le (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (v : EuclideanSpace ℂ (Fin N)) (lam : ℂ)
    (heig : (prolateOddOp c N).op ⟨v, Submodule.mem_top⟩ = lam • v) :
    ‖(prolateOddInfOp c).op ⟨prolateEmbed N v, prolateEmbed_mem_odd_dom N v⟩ -
        lam • prolateEmbed N v‖ ≤
      (1 / 3 : ℝ) * c ^ 2 * ‖v ⟨N - 1, by omega⟩‖ := by
  have hsmul : prolateEmbed N ((prolateOddOp c N).op ⟨v, Submodule.mem_top⟩) =
      lam • prolateEmbed N v := by
    rw [heig]
    ext k
    change (if h : k < N then (lam • v) ⟨k, h⟩ else 0) =
      lam * (if h : k < N then v ⟨k, h⟩ else 0)
    split_ifs <;> simp
  rw [← hsmul, prolateOddInfOp_embed_boundary_leakage_norm c hN v]
  have ho : prolateOddOffDiag c (N - 1) ≤ (1 / 3 : ℝ) * c ^ 2 := by
    unfold prolateOddOffDiag
    have h1 := legendreU2Off_le_one_third (2 * (N - 1) + 1)
    nlinarith [sq_nonneg c]
  have hnn : 0 ≤ ‖v ⟨N - 1, by omega⟩‖ := norm_nonneg _
  exact mul_le_mul_of_nonneg_right ho hnn

/-- Zero-padded embedding of a pair `(ve, vo) ∈ ℂ^N × ℂ^N` into the full parity-decomposed
Hilbert space `ProlateFullL2`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatefullembed" (title := "satograssmannian-connesprolateoperator: prolateFullEmbed")]
noncomputable def prolateFullEmbed (N : ℕ)
    (ve vo : EuclideanSpace ℂ (Fin N)) : ProlateFullL2 :=
  prolateFullPair (prolateEmbed N ve) (prolateEmbed N vo)

/-- `prolateFullEmbed N` preserves squared norm: `‖ι_N(ve, vo)‖² = ‖ve‖² + ‖vo‖²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullembed-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateFullEmbed_norm_sq")]
theorem prolateFullEmbed_norm_sq (N : ℕ)
    (ve vo : EuclideanSpace ℂ (Fin N)) :
    ‖prolateFullEmbed N ve vo‖ ^ 2 = ‖ve‖ ^ 2 + ‖vo‖ ^ 2 := by
  unfold prolateFullEmbed
  rw [prolateFullL2_norm_sq]
  change ‖prolateEmbed N ve‖ ^ 2 + ‖prolateEmbed N vo‖ ^ 2 = ‖ve‖ ^ 2 + ‖vo‖ ^ 2
  rw [prolateEmbed_norm, prolateEmbed_norm]

/-- Every embedded finite pair `(ve, vo)` belongs to `prolateFullKineticDom`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullembed-mem-dom" (title := "satograssmannian-connesprolateoperator: prolateFullEmbed_mem_dom")]
theorem prolateFullEmbed_mem_dom (N : ℕ)
    (ve vo : EuclideanSpace ℂ (Fin N)) :
    prolateFullEmbed N ve vo ∈ prolateFullKineticDom :=
  ⟨prolateEmbed_mem_dom N ve, prolateEmbed_mem_odd_dom N vo⟩

/-- **Exact Full-Parity Boundary-Leakage Squared Norm:**
The squared `ℓ² ⊕₂ ℓ²` discrepancy between applying `prolateFullOp c` to the embedded
finite pair and embedding the finite-section even and odd operator outputs equals the sum
of the two boundary-mode leakage squares. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-embed-boundary-leakage-norm-sq" (title := "satograssmannian-connesprolateoperator: prolateFullOp_embed_boundary_leakage_norm_sq")]
theorem prolateFullOp_embed_boundary_leakage_norm_sq (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (ve vo : EuclideanSpace ℂ (Fin N)) :
    ‖(prolateFullOp c).op ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ -
        prolateFullEmbed N
          ((prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩)
          ((prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩)‖ ^ 2 =
      (c ^ 2 * legendreU2Off (2 * (N - 1)) * ‖ve ⟨N - 1, by omega⟩‖) ^ 2 +
      (prolateOddOffDiag c (N - 1) * ‖vo ⟨N - 1, by omega⟩‖) ^ 2 := by
  have happ : (prolateFullOp c).op ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ =
      prolateFullPair
        ((prolateInfOp c).op ⟨prolateEmbed N ve, prolateEmbed_mem_dom N ve⟩)
        ((prolateOddInfOp c).op ⟨prolateEmbed N vo, prolateEmbed_mem_odd_dom N vo⟩) :=
    prolateFullOp_apply_pair c ⟨prolateEmbed N ve, prolateEmbed_mem_dom N ve⟩
      ⟨prolateEmbed N vo, prolateEmbed_mem_odd_dom N vo⟩
  have hsub :
      (prolateFullOp c).op ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ -
        prolateFullEmbed N
          ((prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩)
          ((prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩) =
      prolateFullPair
        ((prolateInfOp c).op ⟨prolateEmbed N ve, prolateEmbed_mem_dom N ve⟩ -
          prolateEmbed N ((prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩))
        ((prolateOddInfOp c).op ⟨prolateEmbed N vo, prolateEmbed_mem_odd_dom N vo⟩ -
          prolateEmbed N ((prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩)) := by
    rw [happ]
    apply lp.ext
    funext b
    cases b <;> rfl
  rw [hsub, prolateFullL2_norm_sq]
  change ‖(prolateInfOp c).op ⟨prolateEmbed N ve, prolateEmbed_mem_dom N ve⟩ -
        prolateEmbed N ((prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩)‖ ^ 2 +
      ‖(prolateOddInfOp c).op ⟨prolateEmbed N vo, prolateEmbed_mem_odd_dom N vo⟩ -
        prolateEmbed N ((prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩)‖ ^ 2 = _
  rw [prolateInfOp_embed_boundary_leakage_norm c hN ve,
    prolateOddInfOp_embed_boundary_leakage_norm c hN vo]

/-- **Full-Parity Finite-Section Eigenpair Weyl Residual Bound:**
If `(ve, vo)` are finite-section even/odd eigenvectors sharing eigenvalue `lam`, then
`prolateFullEmbed N ve vo` is an approximate eigenvector of `prolateFullOp c` with
residual norm bounded uniformly by `(1 / 3) * c² * √(‖ve_{N-1}‖² + ‖vo_{N-1}‖²)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-embed-eigenpair-residual-le" (title := "satograssmannian-connesprolateoperator: prolateFullOp_embed_eigenpair_residual_le")]
theorem prolateFullOp_embed_eigenpair_residual_le (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    (ve vo : EuclideanSpace ℂ (Fin N)) (lam : ℂ)
    (heige : (prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩ = lam • ve)
    (heigo : (prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩ = lam • vo) :
    ‖(prolateFullOp c).op ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ -
        lam • prolateFullEmbed N ve vo‖ ≤
      (1 / 3 : ℝ) * c ^ 2 * Real.sqrt (‖ve ⟨N - 1, by omega⟩‖ ^ 2 + ‖vo ⟨N - 1, by omega⟩‖ ^ 2) := by
  have happ : (prolateFullOp c).op ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ -
        lam • prolateFullEmbed N ve vo =
      prolateFullPair
        ((prolateInfOp c).op ⟨prolateEmbed N ve, prolateEmbed_mem_dom N ve⟩ -
          lam • prolateEmbed N ve)
        ((prolateOddInfOp c).op ⟨prolateEmbed N vo, prolateEmbed_mem_odd_dom N vo⟩ -
          lam • prolateEmbed N vo) := by
    apply lp.ext
    funext b
    cases b <;> rfl
  have hsq :
      ‖(prolateFullOp c).op ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ -
          lam • prolateFullEmbed N ve vo‖ ^ 2 ≤
        ((1 / 3 : ℝ) * c ^ 2 *
          Real.sqrt (‖ve ⟨N - 1, by omega⟩‖ ^ 2 + ‖vo ⟨N - 1, by omega⟩‖ ^ 2)) ^ 2 := by
    rw [happ, prolateFullL2_norm_sq, mul_pow,
      Real.sq_sqrt (add_nonneg (sq_nonneg _) (sq_nonneg _))]
    change ‖(prolateInfOp c).op ⟨prolateEmbed N ve, prolateEmbed_mem_dom N ve⟩ -
          lam • prolateEmbed N ve‖ ^ 2 +
        ‖(prolateOddInfOp c).op ⟨prolateEmbed N vo, prolateEmbed_mem_odd_dom N vo⟩ -
          lam • prolateEmbed N vo‖ ^ 2 ≤ _
    have he := prolateInfOp_embed_eigenpair_residual_le c hN ve lam heige
    have ho := prolateOddInfOp_embed_eigenpair_residual_le c hN vo lam heigo
    have he_sq : ‖(prolateInfOp c).op ⟨prolateEmbed N ve, prolateEmbed_mem_dom N ve⟩ -
          lam • prolateEmbed N ve‖ ^ 2 ≤ ((1 / 3 : ℝ) * c ^ 2 * ‖ve ⟨N - 1, by omega⟩‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) he 2
    have ho_sq : ‖(prolateOddInfOp c).op ⟨prolateEmbed N vo, prolateEmbed_mem_odd_dom N vo⟩ -
          lam • prolateEmbed N vo‖ ^ 2 ≤ ((1 / 3 : ℝ) * c ^ 2 * ‖vo ⟨N - 1, by omega⟩‖) ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) ho 2
    nlinarith
  have hRHS_nn : 0 ≤ (1 / 3 : ℝ) * c ^ 2 *
      Real.sqrt (‖ve ⟨N - 1, by omega⟩‖ ^ 2 + ‖vo ⟨N - 1, by omega⟩‖ ^ 2) := by positivity
  nlinarith [sq_nonneg (‖(prolateFullOp c).op
      ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ -
      lam • prolateFullEmbed N ve vo‖), norm_nonneg ((prolateFullOp c).op
      ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩ -
      lam • prolateFullEmbed N ve vo)]

/-! ### Cycle 60: Two-Sided Basis Rayleigh Diagonal Sandwiches (Even & Odd) -/

/-- **Even-Parity Basis Rayleigh Diagonal Two-Sided Sandwich:**
For every `c : ℝ` and mode `m : ℕ`,
`prolateKinWeight m ≤ Re⟨e_m, P_c e_m⟩ ≤ prolateKinWeight m + c²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateinfop-basis-diag-bounds" (title := "satograssmannian-connesprolateoperator: prolateInfOp_basis_diag_bounds")]
theorem prolateInfOp_basis_diag_bounds (c : ℝ) (m : ℕ) :
    prolateKinWeight m ≤
        (⟪prolateBasis m, (prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩⟫_ℂ).re ∧
      (⟪prolateBasis m, (prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩⟫_ℂ).re ≤
        prolateKinWeight m + c ^ 2 := by
  rw [prolateInfOp_basis_inner_eq_diag]
  simp only [Complex.ofReal_re]
  unfold prolateDiagEntry prolateKinWeight
  have hd0 : 0 ≤ legendreU2Diag (2 * m) := (legendreU2Diag_pos (2 * m)).le
  have hd1 : legendreU2Diag (2 * m) ≤ 1 := legendreU2Diag_le_one (2 * m)
  have hkin : ((2 * m : ℕ) : ℝ) * (((2 * m : ℕ) : ℝ) + 1) = (2 * (m : ℝ)) * (2 * (m : ℝ) + 1) := by
    push_cast; ring
  rw [hkin]
  exact ⟨by nlinarith [sq_nonneg c], by nlinarith [sq_nonneg c]⟩

/-- **Odd-Parity Basis Rayleigh Diagonal Two-Sided Sandwich:**
For every `c : ℝ` and mode `m : ℕ`,
`prolateOddKinWeight m ≤ Re⟨e_m, P_c^odd e_m⟩ ≤ prolateOddKinWeight m + c²`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddinfop-basis-diag-bounds" (title := "satograssmannian-connesprolateoperator: prolateOddInfOp_basis_diag_bounds")]
theorem prolateOddInfOp_basis_diag_bounds (c : ℝ) (m : ℕ) :
    prolateOddKinWeight m ≤
        (⟪prolateBasis m, (prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩⟫_ℂ).re ∧
      (⟪prolateBasis m, (prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩⟫_ℂ).re ≤
        prolateOddKinWeight m + c ^ 2 := by
  rw [prolateOddInfOp_basis_inner_eq_diag]
  simp only [Complex.ofReal_re]
  unfold prolateOddDiagEntry prolateDiagEntry prolateOddKinWeight
  have hd0 : 0 ≤ legendreU2Diag (2 * m + 1) := (legendreU2Diag_pos (2 * m + 1)).le
  have hd1 : legendreU2Diag (2 * m + 1) ≤ 1 := legendreU2Diag_le_one (2 * m + 1)
  have hkin : ((2 * m + 1 : ℕ) : ℝ) * (((2 * m + 1 : ℕ) : ℝ) + 1) =
      (2 * (m : ℝ) + 1) * (2 * (m : ℝ) + 2) := by
    push_cast; ring
  rw [hkin]
  exact ⟨by nlinarith [sq_nonneg c], by nlinarith [sq_nonneg c]⟩

/-! ### Cycle 61: Full-Parity Basis Rayleigh Expectations & Two-Sided Sandwiches -/

/-- Exact diagonal Rayleigh expectation of `prolateFullOp c` on the even basis vector `(e_m, 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-even-basis-inner-eq-diag" (title := "satograssmannian-connesprolateoperator: prolateFullOp_even_basis_inner_eq_diag")]
theorem prolateFullOp_even_basis_inner_eq_diag (c : ℝ) (m : ℕ) :
    ⟪prolateFullPair (prolateBasis m) 0,
      (prolateFullOp c).op
        ⟨prolateFullPair (prolateBasis m) 0,
          ⟨prolateBasis_mem_dom m, prolateOddKineticDom.zero_mem⟩⟩⟫_ℂ =
      ((prolateDiagEntry c (2 * m) : ℝ) : ℂ) := by
  have happ := prolateFullOp_apply_pair c ⟨prolateBasis m, prolateBasis_mem_dom m⟩
    ⟨0, prolateOddKineticDom.zero_mem⟩
  rw [happ, prolateFullL2_inner]
  change ⟪prolateBasis m, (prolateInfOp c).op ⟨prolateBasis m, prolateBasis_mem_dom m⟩⟫_ℂ +
      ⟪(0 : ProlateL2), (prolateOddInfOp c).op ⟨0, prolateOddKineticDom.zero_mem⟩⟫_ℂ = _
  rw [inner_zero_left, add_zero, prolateInfOp_basis_inner_eq_diag]

/-- Exact diagonal Rayleigh expectation of `prolateFullOp c` on the odd basis vector `(0, e_m)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-odd-basis-inner-eq-diag" (title := "satograssmannian-connesprolateoperator: prolateFullOp_odd_basis_inner_eq_diag")]
theorem prolateFullOp_odd_basis_inner_eq_diag (c : ℝ) (m : ℕ) :
    ⟪prolateFullPair 0 (prolateBasis m),
      (prolateFullOp c).op
        ⟨prolateFullPair 0 (prolateBasis m),
          ⟨prolateInfKineticDom.zero_mem, prolateBasis_mem_odd_dom m⟩⟩⟫_ℂ =
      ((prolateOddDiagEntry c m : ℝ) : ℂ) := by
  have happ := prolateFullOp_apply_pair c ⟨0, prolateInfKineticDom.zero_mem⟩
    ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩
  rw [happ, prolateFullL2_inner]
  change ⟪(0 : ProlateL2), (prolateInfOp c).op ⟨0, prolateInfKineticDom.zero_mem⟩⟫_ℂ +
      ⟪prolateBasis m, (prolateOddInfOp c).op ⟨prolateBasis m, prolateBasis_mem_odd_dom m⟩⟫_ℂ = _
  rw [inner_zero_left, zero_add, prolateOddInfOp_basis_inner_eq_diag]

/-- Two-sided Rayleigh sandwich for `prolateFullOp c` on every even basis vector `(e_m, 0)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-even-basis-diag-bounds" (title := "satograssmannian-connesprolateoperator: prolateFullOp_even_basis_diag_bounds")]
theorem prolateFullOp_even_basis_diag_bounds (c : ℝ) (m : ℕ) :
    prolateKinWeight m ≤
        (⟪prolateFullPair (prolateBasis m) 0,
          (prolateFullOp c).op
            ⟨prolateFullPair (prolateBasis m) 0,
              ⟨prolateBasis_mem_dom m, prolateOddKineticDom.zero_mem⟩⟩⟫_ℂ).re ∧
      (⟪prolateFullPair (prolateBasis m) 0,
        (prolateFullOp c).op
          ⟨prolateFullPair (prolateBasis m) 0,
            ⟨prolateBasis_mem_dom m, prolateOddKineticDom.zero_mem⟩⟩⟫_ℂ).re ≤
        prolateKinWeight m + c ^ 2 := by
  rw [prolateFullOp_even_basis_inner_eq_diag]
  have h := prolateInfOp_basis_diag_bounds c m
  rwa [prolateInfOp_basis_inner_eq_diag] at h

/-- Two-sided Rayleigh sandwich for `prolateFullOp c` on every odd basis vector `(0, e_m)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-odd-basis-diag-bounds" (title := "satograssmannian-connesprolateoperator: prolateFullOp_odd_basis_diag_bounds")]
theorem prolateFullOp_odd_basis_diag_bounds (c : ℝ) (m : ℕ) :
    prolateOddKinWeight m ≤
        (⟪prolateFullPair 0 (prolateBasis m),
          (prolateFullOp c).op
            ⟨prolateFullPair 0 (prolateBasis m),
              ⟨prolateInfKineticDom.zero_mem, prolateBasis_mem_odd_dom m⟩⟩⟫_ℂ).re ∧
      (⟪prolateFullPair 0 (prolateBasis m),
        (prolateFullOp c).op
          ⟨prolateFullPair 0 (prolateBasis m),
            ⟨prolateInfKineticDom.zero_mem, prolateBasis_mem_odd_dom m⟩⟩⟫_ℂ).re ≤
        prolateOddKinWeight m + c ^ 2 := by
  rw [prolateFullOp_odd_basis_inner_eq_diag]
  have h := prolateOddInfOp_basis_diag_bounds c m
  rwa [prolateOddInfOp_basis_inner_eq_diag] at h

/-! ### Cycle 66: Odd-Parity Finite-Section Quadratic Form Identity -/

/-- Exact identity relating the real part of the finite-section odd-parity Rayleigh inner
product `Re⟪(prolateOddOp c N).op x, x⟫_ℂ` to `prolateOddQuadForm c N` on its real and
imaginary parts. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddop-inner-re-eq-quadform" (title := "satograssmannian-connesprolateoperator: prolateOddOp_inner_re_eq_quadForm")]
theorem prolateOddOp_inner_re_eq_quadForm (c : ℝ) (N : ℕ)
    (x : (prolateOddOp c N).dom) :
    (⟪(prolateOddOp c N).op x, (x : EuclideanSpace ℂ (Fin N))⟫_ℂ).re =
      prolateOddQuadForm c N (fun k => if h : k < N then ((x : EuclideanSpace ℂ (Fin N)) ⟨k, h⟩).re else 0) +
      prolateOddQuadForm c N (fun k => if h : k < N then ((x : EuclideanSpace ℂ (Fin N)) ⟨k, h⟩).im else 0) := by
  let vx : EuclideanSpace ℂ (Fin N) := x
  let xr : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).re else 0
  let xi : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).im else 0
  have hxr_val : ∀ k : Fin N, xr (k : ℕ) = (vx k).re := fun k => by simp [xr, k.isLt]
  have hxi_val : ∀ k : Fin N, xi (k : ℕ) = (vx k).im := fun k => by simp [xi, k.isLt]
  have hoff_real :
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          prolateOddOffDiag c (k : ℕ) *
            ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
        else 0) =
      (∑ k ∈ Finset.range (N - 1), prolateOddOffDiag c k * xr k * xr (k + 1)) +
        (∑ k ∈ Finset.range (N - 1), prolateOddOffDiag c k * xi k * xi (k + 1)) := by
    rw [← Finset.sum_add_distrib]
    have hfilt :
        (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
            prolateOddOffDiag c (k : ℕ) *
              ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
          else 0) =
        ∑ k ∈ Finset.univ.filter (fun k : Fin N => (k : ℕ) + 1 < N),
          if h : (k : ℕ) + 1 < N then
            prolateOddOffDiag c (k : ℕ) *
              ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
          else 0 := by
      rw [Finset.sum_filter]
      refine Finset.sum_congr rfl fun k _ => ?_
      split_ifs <;> rfl
    rw [hfilt]
    refine Finset.sum_bij (fun k _ => (k : ℕ)) ?_ ?_ ?_ ?_
    · intro k hk
      have hlt : (k : ℕ) + 1 < N := (Finset.mem_filter.mp hk).2
      exact Finset.mem_range.mpr (by omega)
    · intro k₁ _ k₂ _ hEq; exact Fin.ext hEq
    · intro m hm
      have hm_lt : m < N - 1 := Finset.mem_range.mp hm
      exact ⟨⟨m, by omega⟩, Finset.mem_filter.mpr ⟨Finset.mem_univ _, by dsimp; omega⟩, rfl⟩
    · intro k hk
      have hlt : (k : ℕ) + 1 < N := (Finset.mem_filter.mp hk).2
      simp only [hlt, ↓reduceDIte, xr, xi, k.isLt]
      ring
  have hdiag_real :
      (∑ k : Fin N, prolateOddDiagEntry c (k : ℕ) * ((vx k).re ^ 2 + (vx k).im ^ 2)) =
      (∑ k ∈ Finset.range N, prolateOddDiagEntry c k * (xr k) ^ 2) +
        (∑ k ∈ Finset.range N, prolateOddDiagEntry c k * (xi k) ^ 2) := by
    rw [← Finset.sum_add_distrib]
    refine Finset.sum_bij (fun k _ => (k : ℕ)) ?_ ?_ ?_ ?_
    · intro k _; exact Finset.mem_range.mpr k.isLt
    · intro k₁ _ k₂ _ hEq; exact Fin.ext hEq
    · intro m hm; exact ⟨⟨m, Finset.mem_range.mp hm⟩, Finset.mem_univ _, rfl⟩
    · intro k _
      simp only [hxr_val k, hxi_val k]
      ring
  have hinner_expand :
      (⟪(prolateOddOp c N).op x, vx⟫_ℂ).re =
      (∑ k : Fin N, prolateOddDiagEntry c (k : ℕ) * ((vx k).re ^ 2 + (vx k).im ^ 2)) +
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          prolateOddOffDiag c (k : ℕ) *
            ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
        else 0) +
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          prolateOddOffDiag c ((j : ℕ) - 1) *
            ((vx ⟨(j : ℕ) - 1, by omega⟩).re * (vx j).re +
              (vx ⟨(j : ℕ) - 1, by omega⟩).im * (vx j).im)
        else 0) := by
    rw [EuclideanSpace.inner_eq_star_dotProduct, dotProduct, Complex.re_sum,
      ← Finset.sum_add_distrib, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun k _ => ?_
    have hmul : (vx.ofLp k * star ((prolateOddOp c N).op x).ofLp k).re =
        (vx.ofLp k * (starRingEnd ℂ) (prolateOddFinCoord c N vx k)).re := rfl
    rw [hmul]
    unfold prolateOddFinCoord
    split_ifs <;> simp [Complex.mul_re, sq] <;> ring
  have hswap :
      (∑ j : Fin N, if h : 0 < (j : ℕ) then
          prolateOddOffDiag c ((j : ℕ) - 1) *
            ((vx ⟨(j : ℕ) - 1, by omega⟩).re * (vx j).re +
              (vx ⟨(j : ℕ) - 1, by omega⟩).im * (vx j).im)
        else 0) =
      (∑ k : Fin N, if h : (k : ℕ) + 1 < N then
          prolateOddOffDiag c (k : ℕ) *
            ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im)
        else 0) := by
    rw [sum_fin_shift_up_eq_down N (fun k h =>
      prolateOddOffDiag c (k : ℕ) *
        ((vx k).re * (vx ⟨(k : ℕ) + 1, h⟩).re + (vx k).im * (vx ⟨(k : ℕ) + 1, h⟩).im))]
    refine Finset.sum_congr rfl fun j _ => ?_
    split_ifs with h
    · have heq : (⟨(j : ℕ) - 1 + 1, by omega⟩ : Fin N) = j := Fin.ext (by dsimp; omega)
      rw [heq]
    · rfl
  rw [hinner_expand, hswap, hdiag_real, hoff_real]
  unfold prolateOddQuadForm
  dsimp only [xr, xi, vx]
  ring

/-! ### Cycle 67: Odd-Parity Finite-Section Eigenvalue Reality & Strict Positivity -/

/-- **Real & Strictly Positive Spectrum of `prolateOddOp c N`:**
For every `c : ℝ` (including `c = 0`), `N ≥ 1`, and nonzero eigenvector `x` with
`prolateOddOp c N x = lam • x`, the eigenvalue `lam` is purely real and strictly positive
(`lam.im = 0 ∧ 0 < lam.re`). -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddop-eigenvalue-real-and-pos" (title := "satograssmannian-connesprolateoperator: prolateOddOp_eigenvalue_real_and_pos")]
theorem prolateOddOp_eigenvalue_real_and_pos (c : ℝ) {N : ℕ}
    {lam : ℂ} {x : (prolateOddOp c N).dom}
    (hx : (x : EuclideanSpace ℂ (Fin N)) ≠ 0)
    (heig : (prolateOddOp c N).op x = lam • (x : EuclideanSpace ℂ (Fin N))) :
    lam.im = 0 ∧ 0 < lam.re := by
  have him : lam.im = 0 := (prolateOddOp c N).eigenvalue_im_eq_zero hx heig
  refine ⟨him, ?_⟩
  let vx : EuclideanSpace ℂ (Fin N) := x
  let xr : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).re else 0
  let xi : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).im else 0
  have hxrN : xr N = 0 := by simp [xr]
  have hxiN : xi N = 0 := by simp [xi]
  have hquad_eq : (⟪(prolateOddOp c N).op x, vx⟫_ℂ).re =
      prolateOddQuadForm c N xr + prolateOddQuadForm c N xi :=
    prolateOddOp_inner_re_eq_quadForm c N x
  have hquad_nn : ∀ y : ℕ → ℝ, y N = 0 → 0 ≤ prolateOddQuadForm c N y := by
    intro y hyN
    by_cases hy : ∃ k < N, y k ≠ 0
    · exact (prolateOddQuadForm_pos c y hyN hy).le
    · push Not at hy
      rw [prolateOddQuadForm_eq_kinetic_add_gram c N y hyN]
      positivity
  have hsome : ∃ k : Fin N, vx k ≠ 0 := by
    by_contra hall
    push Not at hall
    exact hx (by ext k; exact hall k)
  obtain ⟨k₀, hk₀⟩ := hsome
  have hquad_pos : 0 < prolateOddQuadForm c N xr + prolateOddQuadForm c N xi := by
    by_cases hre : (vx k₀).re ≠ 0
    · have hp : 0 < prolateOddQuadForm c N xr :=
        prolateOddQuadForm_pos c xr hxrN ⟨k₀.1, k₀.isLt, by simp [xr, k₀.isLt, hre]⟩
      linarith [hquad_nn xi hxiN]
    · push Not at hre
      have him_ne : (vx k₀).im ≠ 0 := by
        intro hi; exact hk₀ (Complex.ext hre hi)
      have hp : 0 < prolateOddQuadForm c N xi :=
        prolateOddQuadForm_pos c xi hxiN ⟨k₀.1, k₀.isLt, by simp [xi, k₀.isLt, him_ne]⟩
      linarith [hquad_nn xr hxrN]
  have hinner_lam : (⟪(prolateOddOp c N).op x, vx⟫_ℂ).re = lam.re * ‖vx‖ ^ 2 := by
    rw [heig, inner_smul_left, inner_self_eq_norm_sq_to_K]
    simp only [Complex.mul_re, Complex.conj_re, Complex.conj_im, him, neg_zero, zero_mul, sub_zero]
    have hnorm_re : ((‖vx‖ : ℂ) ^ 2).re = ‖vx‖ ^ 2 := by norm_cast
    exact congrArg (lam.re * ·) hnorm_re
  have hnorm_pos : 0 < ‖vx‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hx)
  nlinarith

/-! ### Cycle 68: Sharp Lower Bound `2 ≤ λ` on Odd-Parity Finite-Section Eigenvalues -/

/-- Every odd-parity finite-section quadratic form satisfies `2 ∑_{k < N} x_k² ≤ Q_{c,odd}^(N)(x)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddquadform-ge-two-mul-sum-sq" (title := "satograssmannian-connesprolateoperator: prolateOddQuadForm_ge_two_mul_sum_sq")]
theorem prolateOddQuadForm_ge_two_mul_sum_sq (c : ℝ) (N : ℕ) (x : ℕ → ℝ) (hxN : x N = 0) :
    2 * ∑ k ∈ Finset.range N, (x k) ^ 2 ≤ prolateOddQuadForm c N x := by
  rw [prolateOddQuadForm_eq_kinetic_add_gram c N x hxN]
  have hkin : 2 * ∑ k ∈ Finset.range N, (x k) ^ 2 ≤
      ∑ k ∈ Finset.range N, (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) * (x k) ^ 2 := by
    rw [Finset.mul_sum]
    refine Finset.sum_le_sum fun k _ => ?_
    have hcoef : (2 : ℝ) ≤ (2 * (k : ℝ) + 1) * (2 * (k : ℝ) + 2) := by
      have hk : (0 : ℝ) ≤ (k : ℝ) := Nat.cast_nonneg k
      nlinarith
    exact mul_le_mul_of_nonneg_right hcoef (sq_nonneg (x k))
  have hgram_nn : 0 ≤ c ^ 2 * ((legendreShiftCoeff 0 * x 0) ^ 2 +
      ∑ j ∈ Finset.range N,
        (legendreShiftCoeff (2 * j + 1) * x j +
          legendreShiftCoeff (2 * j + 2) * x (j + 1)) ^ 2) := by
    positivity
  linarith

/-- **Sharp Spectral Floor for `prolateOddOp c N`:**
For every `c : ℝ` and every nonzero eigenvector `x` of `prolateOddOp c N`, `2 ≤ lam.re`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddop-eigenvalue-ge-two" (title := "satograssmannian-connesprolateoperator: prolateOddOp_eigenvalue_ge_two")]
theorem prolateOddOp_eigenvalue_ge_two (c : ℝ) {N : ℕ}
    {lam : ℂ} {x : (prolateOddOp c N).dom}
    (hx : (x : EuclideanSpace ℂ (Fin N)) ≠ 0)
    (heig : (prolateOddOp c N).op x = lam • (x : EuclideanSpace ℂ (Fin N))) :
    2 ≤ lam.re := by
  have him : lam.im = 0 := (prolateOddOp c N).eigenvalue_im_eq_zero hx heig
  let vx : EuclideanSpace ℂ (Fin N) := x
  let xr : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).re else 0
  let xi : ℕ → ℝ := fun k => if h : k < N then (vx ⟨k, h⟩).im else 0
  have hq_r := prolateOddQuadForm_ge_two_mul_sum_sq c N xr (by simp [xr])
  have hq_i := prolateOddQuadForm_ge_two_mul_sum_sq c N xi (by simp [xi])
  have hsum_eq : (∑ k ∈ Finset.range N, (xr k) ^ 2) + (∑ k ∈ Finset.range N, (xi k) ^ 2) = ‖vx‖ ^ 2 := by
    rw [EuclideanSpace.norm_sq_eq, ← Finset.sum_add_distrib]
    refine Finset.sum_bij (fun k hk => (⟨k, Finset.mem_range.mp hk⟩ : Fin N)) ?_ ?_ ?_ ?_
    · intro k _; exact Finset.mem_univ _
    · intro k₁ _ k₂ _ hEq; exact congrArg Fin.val hEq
    · intro j _; exact ⟨j.1, Finset.mem_range.mpr j.isLt, Fin.ext rfl⟩
    · intro k hk
      have hk_lt : k < N := Finset.mem_range.mp hk
      simp only [xr, xi, hk_lt, ↓reduceDIte]
      rw [← Complex.normSq_eq_norm_sq, Complex.normSq_apply]
      ring
  have hquad_eq := prolateOddOp_inner_re_eq_quadForm c N x
  have hinner_lam : (⟪(prolateOddOp c N).op x, vx⟫_ℂ).re = lam.re * ‖vx‖ ^ 2 := by
    rw [heig, inner_smul_left, inner_self_eq_norm_sq_to_K]
    simp only [Complex.mul_re, Complex.conj_re, Complex.conj_im, him, neg_zero, zero_mul, sub_zero]
    have hnorm_re : ((‖vx‖ : ℂ) ^ 2).re = ‖vx‖ ^ 2 := by norm_cast
    exact congrArg (lam.re * ·) hnorm_re
  have hnorm_pos : 0 < ‖vx‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hx)
  nlinarith

/-! ### Cycle 69: Odd-Parity Finite-Section Imaginary-Shift Resolvent Bijectivity -/

/-- **Unconditional Finite-Section Resolvent Bijectivity for `prolateOddOp c N`:**
For every `c : ℝ`, `N : ℕ`, and nonzero `μ ∈ ℝ`, the map `x ↦ (prolateOddOp c N).op x + iμ x`
is bijective on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddop-shift-bijective" (title := "satograssmannian-connesprolateoperator: prolateOddOp_shift_bijective")]
theorem prolateOddOp_shift_bijective (c : ℝ) (N : ℕ) {μ : ℝ} (hμ : μ ≠ 0) :
    Function.Bijective (fun x : (prolateOddOp c N).dom =>
      (prolateOddOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N))) := by
  let L : (prolateOddOp c N).dom →ₗ[ℂ] (prolateOddOp c N).dom :=
    { toFun := fun x => ⟨(prolateOddOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N)),
        Submodule.mem_top⟩
      map_add' := fun x y => by
        apply Subtype.ext
        change (prolateOddOp c N).op (x + y) + ((μ : ℂ) * Complex.I) • ((x : EuclideanSpace ℂ (Fin N)) + y) =
          ((prolateOddOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N))) +
          ((prolateOddOp c N).op y + ((μ : ℂ) * Complex.I) • (y : EuclideanSpace ℂ (Fin N)))
        rw [map_add, smul_add]; abel
      map_smul' := fun r x => by
        apply Subtype.ext
        change (prolateOddOp c N).op (r • x) + ((μ : ℂ) * Complex.I) • (r • (x : EuclideanSpace ℂ (Fin N))) =
          r • ((prolateOddOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N)))
        rw [map_smul, smul_add, smul_comm] }
  have hL_inj : Function.Injective L := by
    rw [injective_iff_map_eq_zero]
    intro x hx
    have hval : (prolateOddOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N)) = 0 :=
      congrArg Subtype.val hx
    by_contra hxne
    have hvxne : (x : EuclideanSpace ℂ (Fin N)) ≠ 0 := fun h0 => hxne (Subtype.ext h0)
    have heig : (prolateOddOp c N).op x = (-((μ : ℂ) * Complex.I)) • (x : EuclideanSpace ℂ (Fin N)) := by
      rw [neg_smul]
      exact eq_neg_of_add_eq_zero_left hval
    have him := (prolateOddOp c N).eigenvalue_im_eq_zero hvxne heig
    simp [hμ] at him
  have hL_bij : Function.Bijective L :=
    ⟨hL_inj, LinearMap.injective_iff_surjective.mp hL_inj⟩
  constructor
  · intro x y hxy
    exact hL_bij.1 (Subtype.ext hxy)
  · intro y
    obtain ⟨x, hx⟩ := hL_bij.2 ⟨y, Submodule.mem_top⟩
    exact ⟨x, congrArg Subtype.val hx⟩

/-! ### Cycle 70: Even-Parity Finite-Section Imaginary-Shift Resolvent Bijectivity -/

/-- **Unconditional Finite-Section Resolvent Bijectivity for `prolateEvenOp c N`:**
For every `c : ℝ`, `N : ℕ`, and nonzero `μ ∈ ℝ`, the map `x ↦ (prolateEvenOp c N).op x + iμ x`
is bijective on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-shift-bijective" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_shift_bijective")]
theorem prolateEvenOp_shift_bijective (c : ℝ) (N : ℕ) {μ : ℝ} (hμ : μ ≠ 0) :
    Function.Bijective (fun x : (prolateEvenOp c N).dom =>
      (prolateEvenOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N))) := by
  let L : (prolateEvenOp c N).dom →ₗ[ℂ] (prolateEvenOp c N).dom :=
    { toFun := fun x => ⟨(prolateEvenOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N)),
        Submodule.mem_top⟩
      map_add' := fun x y => by
        apply Subtype.ext
        change (prolateEvenOp c N).op (x + y) + ((μ : ℂ) * Complex.I) • ((x : EuclideanSpace ℂ (Fin N)) + y) =
          ((prolateEvenOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N))) +
          ((prolateEvenOp c N).op y + ((μ : ℂ) * Complex.I) • (y : EuclideanSpace ℂ (Fin N)))
        rw [map_add, smul_add]; abel
      map_smul' := fun r x => by
        apply Subtype.ext
        change (prolateEvenOp c N).op (r • x) + ((μ : ℂ) * Complex.I) • (r • (x : EuclideanSpace ℂ (Fin N))) =
          r • ((prolateEvenOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N)))
        rw [map_smul, smul_add, smul_comm] }
  have hL_inj : Function.Injective L := by
    rw [injective_iff_map_eq_zero]
    intro x hx
    have hval : (prolateEvenOp c N).op x + ((μ : ℂ) * Complex.I) • (x : EuclideanSpace ℂ (Fin N)) = 0 :=
      congrArg Subtype.val hx
    by_contra hxne
    have hvxne : (x : EuclideanSpace ℂ (Fin N)) ≠ 0 := fun h0 => hxne (Subtype.ext h0)
    have heig : (prolateEvenOp c N).op x = (-((μ : ℂ) * Complex.I)) • (x : EuclideanSpace ℂ (Fin N)) := by
      rw [neg_smul]
      exact eq_neg_of_add_eq_zero_left hval
    have him := (prolateEvenOp c N).eigenvalue_im_eq_zero hvxne heig
    simp [hμ] at him
  have hL_bij : Function.Bijective L :=
    ⟨hL_inj, LinearMap.injective_iff_surjective.mp hL_inj⟩
  constructor
  · intro x y hxy
    exact hL_bij.1 (Subtype.ext hxy)
  · intro y
    obtain ⟨x, hx⟩ := hL_bij.2 ⟨y, Submodule.mem_top⟩
    exact ⟨x, congrArg Subtype.val hx⟩

/-! ### Cycle 71: Orthogonality of Odd-Parity Finite-Section Eigenvectors -/

/-- Distinct eigenvalues of `prolateOddOp c N` have orthogonal eigenvectors. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddop-eigenvectors-orthogonal" (title := "satograssmannian-connesprolateoperator: prolateOddOp_eigenvectors_orthogonal")]
theorem prolateOddOp_eigenvectors_orthogonal (c : ℝ) (N : ℕ)
    {lam₁ lam₂ : ℂ} {x₁ x₂ : (prolateOddOp c N).dom}
    (h1 : (prolateOddOp c N).op x₁ = lam₁ • (x₁ : EuclideanSpace ℂ (Fin N)))
    (h2 : (prolateOddOp c N).op x₂ = lam₂ • (x₂ : EuclideanSpace ℂ (Fin N)))
    (hne : lam₁ ≠ lam₂) :
    ⟪(x₁ : EuclideanSpace ℂ (Fin N)), (x₂ : EuclideanSpace ℂ (Fin N))⟫_ℂ = 0 := by
  by_cases hx1 : (x₁ : EuclideanSpace ℂ (Fin N)) = 0
  · rw [hx1, inner_zero_left]
  · have hsym := (prolateOddOp c N).symm x₁ x₂
    rw [h1, h2, inner_smul_left, inner_smul_right] at hsym
    have him1 : lam₁.im = 0 := (prolateOddOp c N).eigenvalue_im_eq_zero hx1 h1
    have hconj1 : starRingEnd ℂ lam₁ = lam₁ := Complex.conj_eq_iff_im.mpr him1
    rw [hconj1] at hsym
    have hmul : (lam₁ - lam₂) * ⟪(x₁ : EuclideanSpace ℂ (Fin N)), (x₂ : EuclideanSpace ℂ (Fin N))⟫_ℂ = 0 := by
      linear_combination hsym
    exact (mul_eq_zero.mp hmul).resolve_left (sub_ne_zero.mpr hne)

/-! ### Cycle 72: Orthogonality of Even-Parity Finite-Section Eigenvectors -/

/-- Distinct eigenvalues of `prolateEvenOp c N` have orthogonal eigenvectors. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-eigenvectors-orthogonal" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_eigenvectors_orthogonal")]
theorem prolateEvenOp_eigenvectors_orthogonal (c : ℝ) (N : ℕ)
    {lam₁ lam₂ : ℂ} {x₁ x₂ : (prolateEvenOp c N).dom}
    (h1 : (prolateEvenOp c N).op x₁ = lam₁ • (x₁ : EuclideanSpace ℂ (Fin N)))
    (h2 : (prolateEvenOp c N).op x₂ = lam₂ • (x₂ : EuclideanSpace ℂ (Fin N)))
    (hne : lam₁ ≠ lam₂) :
    ⟪(x₁ : EuclideanSpace ℂ (Fin N)), (x₂ : EuclideanSpace ℂ (Fin N))⟫_ℂ = 0 := by
  by_cases hx1 : (x₁ : EuclideanSpace ℂ (Fin N)) = 0
  · rw [hx1, inner_zero_left]
  · have hsym := (prolateEvenOp c N).symm x₁ x₂
    rw [h1, h2, inner_smul_left, inner_smul_right] at hsym
    have him1 : lam₁.im = 0 := (prolateEvenOp c N).eigenvalue_im_eq_zero hx1 h1
    have hconj1 : starRingEnd ℂ lam₁ = lam₁ := Complex.conj_eq_iff_im.mpr him1
    rw [hconj1] at hsym
    have hmul : (lam₁ - lam₂) * ⟪(x₁ : EuclideanSpace ℂ (Fin N)), (x₂ : EuclideanSpace ℂ (Fin N))⟫_ℂ = 0 := by
      linear_combination hsym
    exact (mul_eq_zero.mp hmul).resolve_left (sub_ne_zero.mpr hne)

/-! ### Track B (Stage B1): Finite-Section Spectral Theorem & Explicit `(N, c²)` Spectral Envelopes -/

/-- Underlying linear endomorphism of `prolateEvenOp c N` on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateevenend" (title := "satograssmannian-connesprolateoperator: prolateEvenEnd")]
noncomputable def prolateEvenEnd (c : ℝ) (N : ℕ) :
    Module.End ℂ (EuclideanSpace ℂ (Fin N)) where
  toFun v := (prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩
  map_add' u v := (prolateEvenOp c N).op.map_add ⟨u, Submodule.mem_top⟩ ⟨v, Submodule.mem_top⟩
  map_smul' r v := (prolateEvenOp c N).op.map_smul r ⟨v, Submodule.mem_top⟩

/-- Underlying linear endomorphism of `prolateOddOp c N` on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateoddend" (title := "satograssmannian-connesprolateoperator: prolateOddEnd")]
noncomputable def prolateOddEnd (c : ℝ) (N : ℕ) :
    Module.End ℂ (EuclideanSpace ℂ (Fin N)) where
  toFun v := (prolateOddOp c N).op ⟨v, Submodule.mem_top⟩
  map_add' u v := (prolateOddOp c N).op.map_add ⟨u, Submodule.mem_top⟩ ⟨v, Submodule.mem_top⟩
  map_smul' r v := (prolateOddOp c N).op.map_smul r ⟨v, Submodule.mem_top⟩

/-- `prolateEvenEnd c N` is symmetric (`LinearMap.IsSymmetric`) on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenend-issymmetric" (title := "satograssmannian-connesprolateoperator: prolateEvenEnd_isSymmetric")]
theorem prolateEvenEnd_isSymmetric (c : ℝ) (N : ℕ) :
    (prolateEvenEnd c N).IsSymmetric := fun u v =>
  (prolateEvenOp c N).symm ⟨u, Submodule.mem_top⟩ ⟨v, Submodule.mem_top⟩

/-- `prolateOddEnd c N` is symmetric (`LinearMap.IsSymmetric`) on `EuclideanSpace ℂ (Fin N)`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddend-issymmetric" (title := "satograssmannian-connesprolateoperator: prolateOddEnd_isSymmetric")]
theorem prolateOddEnd_isSymmetric (c : ℝ) (N : ℕ) :
    (prolateOddEnd c N).IsSymmetric := fun u v =>
  (prolateOddOp c N).symm ⟨u, Submodule.mem_top⟩ ⟨v, Submodule.mem_top⟩

/-- **Finite-Section Spectral Theorem (Even Parity):**
For every `c : ℝ` and `N : ℕ`, `prolateEvenOp c N` admits an orthonormal eigenbasis
`b : OrthonormalBasis (Fin N) ℂ (EuclideanSpace ℂ (Fin N))` with real eigenvalues `ev : Fin N → ℝ`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-exists-orthonormal-eigenbasis" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_exists_orthonormal_eigenbasis")]
theorem prolateEvenOp_exists_orthonormal_eigenbasis (c : ℝ) (N : ℕ) :
    ∃ (b : OrthonormalBasis (Fin N) ℂ (EuclideanSpace ℂ (Fin N))) (ev : Fin N → ℝ),
      ∀ i : Fin N,
        (prolateEvenOp c N).op ⟨b i, Submodule.mem_top⟩ = (ev i : ℂ) • b i := by
  have hsym := prolateEvenEnd_isSymmetric c N
  have hfin : Module.finrank ℂ (EuclideanSpace ℂ (Fin N)) = N :=
    finrank_euclideanSpace_fin
  refine ⟨hsym.eigenvectorBasis hfin, hsym.eigenvalues hfin, fun i =>
    hsym.apply_eigenvectorBasis hfin i⟩

/-- **Finite-Section Spectral Theorem (Odd Parity, with Sharp Floor `2 ≤ ev i`):**
For every `c : ℝ` and `N : ℕ`, `prolateOddOp c N` admits an orthonormal eigenbasis
`b : OrthonormalBasis (Fin N) ℂ (EuclideanSpace ℂ (Fin N))` with real eigenvalues `ev i ≥ 2`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateoddop-exists-orthonormal-eigenbasis" (title := "satograssmannian-connesprolateoperator: prolateOddOp_exists_orthonormal_eigenbasis")]
theorem prolateOddOp_exists_orthonormal_eigenbasis (c : ℝ) (N : ℕ) :
    ∃ (b : OrthonormalBasis (Fin N) ℂ (EuclideanSpace ℂ (Fin N))) (ev : Fin N → ℝ),
      ∀ i : Fin N,
        (prolateOddOp c N).op ⟨b i, Submodule.mem_top⟩ = (ev i : ℂ) • b i ∧
        2 ≤ ev i := by
  have hsym := prolateOddEnd_isSymmetric c N
  have hfin : Module.finrank ℂ (EuclideanSpace ℂ (Fin N)) = N :=
    finrank_euclideanSpace_fin
  refine ⟨hsym.eigenvectorBasis hfin, hsym.eigenvalues hfin, fun i => ?_⟩
  have heig : (prolateOddOp c N).op ⟨hsym.eigenvectorBasis hfin i, Submodule.mem_top⟩ =
      ((hsym.eigenvalues hfin i : ℝ) : ℂ) • hsym.eigenvectorBasis hfin i :=
    hsym.apply_eigenvectorBasis hfin i
  have hne : hsym.eigenvectorBasis hfin i ≠ 0 := by
    intro h0
    have hnorm := (hsym.eigenvectorBasis hfin).orthonormal.1 i
    rw [h0, norm_zero] at hnorm
    norm_num at hnorm
  have hge := prolateOddOp_eigenvalue_ge_two c (N := N) hne heig
  simpa using And.intro heig hge

/-- **Explicit `(N, c²)` Operator-Norm Upper Bound for `prolateEvenOp c N`:**
`‖(prolateEvenOp c N).op v‖ ≤ ((2 * N) * (2 * N + 1) + 2 * c ^ 2) * ‖v‖`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-norm-le" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_norm_le")]
theorem prolateEvenOp_norm_le (c : ℝ) (N : ℕ) (v : EuclideanSpace ℂ (Fin N)) :
    ‖(prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩‖ ≤
      ((2 * (N : ℝ)) * (2 * (N : ℝ) + 1) + 2 * c ^ 2) * ‖v‖ := by
  have hkin : ‖(prolateEvenKineticOp N).op ⟨v, Submodule.mem_top⟩‖ ≤
      ((2 * (N : ℝ)) * (2 * (N : ℝ) + 1)) * ‖v‖ := by
    have hRHS_nn : 0 ≤ ((2 * (N : ℝ)) * (2 * (N : ℝ) + 1)) * ‖v‖ := by positivity
    have hsq : ‖(prolateEvenKineticOp N).op ⟨v, Submodule.mem_top⟩‖ ^ 2 ≤
        (((2 * (N : ℝ)) * (2 * (N : ℝ) + 1)) * ‖v‖) ^ 2 := by
      rw [EuclideanSpace.norm_sq_eq, mul_pow, EuclideanSpace.norm_sq_eq, Finset.mul_sum]
      refine Finset.sum_le_sum fun k _ => ?_
      change ‖(((2 * (k : ℝ)) * (2 * (k : ℝ) + 1) : ℝ) : ℂ) * v k‖ ^ 2 ≤ _
      rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (by positivity), mul_pow]
      have hk_le : (k : ℝ) ≤ (N : ℝ) := by exact_mod_cast k.isLt.le
      have hfac : (2 * (k : ℝ)) * (2 * (k : ℝ) + 1) ≤ (2 * (N : ℝ)) * (2 * (N : ℝ) + 1) := by
        nlinarith
      exact mul_le_mul_of_nonneg_right
        (pow_le_pow_left₀ (by positivity) hfac 2) (sq_nonneg _)
    nlinarith [norm_nonneg ((prolateEvenKineticOp N).op ⟨v, Submodule.mem_top⟩)]
  have hpot := prolateEvenPotential_norm_le c N ⟨v, Submodule.mem_top⟩
  rw [zero_mul, zero_add] at hpot
  have htri : ‖(prolateEvenOp c N).op ⟨v, Submodule.mem_top⟩‖ ≤
      ‖(prolateEvenKineticOp N).op ⟨v, Submodule.mem_top⟩‖ +
        ‖prolateEvenPotentialLin c N ⟨v, Submodule.mem_top⟩‖ :=
    norm_add_le _ _
  linarith

/-- **Explicit `(N, c²)` Spectral Upper Bound for `prolateEvenOp c N` Eigenvalues:** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolateevenop-eigenvalue-le" (title := "satograssmannian-connesprolateoperator: prolateEvenOp_eigenvalue_le")]
theorem prolateEvenOp_eigenvalue_le (c : ℝ) (N : ℕ) {lam : ℂ}
    {x : (prolateEvenOp c N).dom} (hx : (x : EuclideanSpace ℂ (Fin N)) ≠ 0)
    (heig : (prolateEvenOp c N).op x = lam • (x : EuclideanSpace ℂ (Fin N))) :
    lam.re ≤ (2 * (N : ℝ)) * (2 * (N : ℝ) + 1) + 2 * c ^ 2 := by
  have hnorm := prolateEvenOp_norm_le c N (x : EuclideanSpace ℂ (Fin N))
  have hxeq : x = ⟨(x : EuclideanSpace ℂ (Fin N)), Submodule.mem_top⟩ := rfl
  rw [← hxeq, heig, norm_smul] at hnorm
  have hpos : 0 < ‖(x : EuclideanSpace ℂ (Fin N))‖ := norm_pos_iff.mpr hx
  have hlam : ‖lam‖ ≤ (2 * (N : ℝ)) * (2 * (N : ℝ) + 1) + 2 * c ^ 2 :=
    le_of_mul_le_mul_right hnorm hpos
  exact (Complex.re_le_norm lam).trans hlam

/-! ### Track B (Stage B2): Quantitative Finite-to-Infinite Resolvent Error & Zero-Pollution Convergence -/

/-- **Quantitative Finite-to-Infinite Resolvent Truncation Error (`prolateFullOp c`):**
If `(ve, vo)` solves the finite-section resolvent equation `(P_c^{(N)} + iμ) (ve, vo) = (ye, yo)`
and `p` solves the infinite-dimensional resolvent equation `(P_c + iμ) p = ι_N (ye, yo)`
for `μ ≠ 0`, then `‖p - ι_N (ve, vo)‖` is bounded explicitly by the boundary-mode leakage divided
by `|μ|`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-resolvent-truncation-error-le" (title := "satograssmannian-connesprolateoperator: prolateFullOp_resolvent_truncation_error_le")]
theorem prolateFullOp_resolvent_truncation_error_le (c : ℝ) {N : ℕ} (hN : 1 ≤ N)
    {μ : ℝ} (hμ : μ ≠ 0)
    (ve vo ye yo : EuclideanSpace ℂ (Fin N))
    (p : (prolateFullOp c).dom)
    (hfin_e : (prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩ + ((μ : ℂ) * Complex.I) • ve = ye)
    (hfin_o : (prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩ + ((μ : ℂ) * Complex.I) • vo = yo)
    (hinf : (prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2) =
      prolateFullEmbed N ye yo) :
    ‖(p : ProlateFullL2) - prolateFullEmbed N ve vo‖ ≤
      Real.sqrt ((c ^ 2 * legendreU2Off (2 * (N - 1)) * ‖ve ⟨N - 1, by omega⟩‖) ^ 2 +
        (prolateOddOffDiag c (N - 1) * ‖vo ⟨N - 1, by omega⟩‖) ^ 2) / |μ| := by
  let q : (prolateFullOp c).dom := ⟨prolateFullEmbed N ve vo, prolateFullEmbed_mem_dom N ve vo⟩
  have hres := prolateFullOp_resolvent_norm_le c hμ (p - q)
  have hembed_lin :
      prolateFullEmbed N ye yo =
        prolateFullEmbed N
          ((prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩)
          ((prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩) +
        ((μ : ℂ) * Complex.I) • prolateFullEmbed N ve vo := by
    rw [← hfin_e, ← hfin_o]
    apply lp.ext
    funext b
    apply lp.ext
    funext k
    cases b <;>
    · change (if h : k < N then _ else 0) =
          (if h : k < N then _ else 0) + ((μ : ℂ) * Complex.I) * (if h : k < N then _ else 0)
      by_cases hk : k < N <;> simp [hk]
  have hdiff_op :
      (prolateFullOp c).op (p - q) + ((μ : ℂ) * Complex.I) • ((p - q : (prolateFullOp c).dom) : ProlateFullL2) =
      -( (prolateFullOp c).op q -
          prolateFullEmbed N
            ((prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩)
            ((prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩) ) := by
    have hval : ((p - q : (prolateFullOp c).dom) : ProlateFullL2) =
        (p : ProlateFullL2) - (q : ProlateFullL2) := rfl
    rw [map_sub, hval, smul_sub]
    have hcomb :
        ((prolateFullOp c).op p - (prolateFullOp c).op q) +
          (((μ : ℂ) * Complex.I) • (p : ProlateFullL2) - ((μ : ℂ) * Complex.I) • (q : ProlateFullL2)) =
        ((prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2)) -
          ((prolateFullOp c).op q + ((μ : ℂ) * Complex.I) • (q : ProlateFullL2)) := by
      abel
    rw [hcomb, hinf, hembed_lin]
    change _ = _
    abel
  rw [hdiff_op, norm_neg] at hres
  have hleak := prolateFullOp_embed_boundary_leakage_norm_sq c hN ve vo
  have hnorm_eq :
      ‖(prolateFullOp c).op q -
          prolateFullEmbed N
            ((prolateEvenOp c N).op ⟨ve, Submodule.mem_top⟩)
            ((prolateOddOp c N).op ⟨vo, Submodule.mem_top⟩)‖ =
      Real.sqrt ((c ^ 2 * legendreU2Off (2 * (N - 1)) * ‖ve ⟨N - 1, by omega⟩‖) ^ 2 +
        (prolateOddOffDiag c (N - 1) * ‖vo ⟨N - 1, by omega⟩‖) ^ 2) := by
    rw [← hleak, Real.sqrt_sq (norm_nonneg _)]
  rw [hnorm_eq] at hres
  exact hres

/-- **Zero-Pollution Strong Resolvent Convergence on the Operator Core (`prolateFullOp c`):**
For any `p ∈ prolateFullKineticDom`, `μ ≠ 0`, and any sequence `q_N ∈ (prolateFullOp c).dom`
whose shifted images `(P_c + iμ) q_N` converge to `(P_c + iμ) p`, the solutions satisfy
`q_N → p` in `ProlateFullL2` (and in particular `prolateFullTrunc N p` converges in graph norm). -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefullop-strong-resolvent-conv" (title := "satograssmannian-connesprolateoperator: prolateFullOp_strong_resolvent_convergence_of_trunc")]
theorem prolateFullOp_strong_resolvent_convergence_of_trunc (c : ℝ) {μ : ℝ} (hμ : μ ≠ 0)
    (p : (prolateFullOp c).dom) (q : ℕ → (prolateFullOp c).dom)
    (hlim : Filter.Tendsto
      (fun N => (prolateFullOp c).op (q N) + ((μ : ℂ) * Complex.I) • ((q N : (prolateFullOp c).dom) : ProlateFullL2))
      Filter.atTop
      (nhds ((prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2)))) :
    Filter.Tendsto (fun N => ((q N : (prolateFullOp c).dom) : ProlateFullL2))
      Filter.atTop (nhds (p : ProlateFullL2)) := by
  rw [Metric.tendsto_nhds] at hlim ⊢
  intro ε hε
  have hμ_pos : 0 < |μ| := abs_pos.mpr hμ
  filter_upwards [hlim (ε * |μ|) (mul_pos hε hμ_pos)] with N hN
  rw [dist_eq_norm] at hN ⊢
  have hres := prolateFullOp_resolvent_norm_le c hμ (q N - p)
  have hdiff :
      (prolateFullOp c).op (q N - p) +
        ((μ : ℂ) * Complex.I) • ((q N - p : (prolateFullOp c).dom) : ProlateFullL2) =
      ((prolateFullOp c).op (q N) + ((μ : ℂ) * Complex.I) • ((q N : (prolateFullOp c).dom) : ProlateFullL2)) -
      ((prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2)) := by
    have hval : ((q N - p : (prolateFullOp c).dom) : ProlateFullL2) =
        ((q N : (prolateFullOp c).dom) : ProlateFullL2) - (p : ProlateFullL2) := rfl
    rw [map_sub, hval, smul_sub]
    abel
  rw [hdiff] at hres
  have hlt : ‖((q N : (prolateFullOp c).dom) : ProlateFullL2) - (p : ProlateFullL2)‖ < ε := by
    calc ‖((q N : (prolateFullOp c).dom) : ProlateFullL2) - (p : ProlateFullL2)‖
        ≤ ‖((prolateFullOp c).op (q N) + ((μ : ℂ) * Complex.I) • ((q N : (prolateFullOp c).dom) : ProlateFullL2)) -
            ((prolateFullOp c).op p + ((μ : ℂ) * Complex.I) • (p : ProlateFullL2))‖ / |μ| := hres
      _ < (ε * |μ|) / |μ| := div_lt_div_of_pos_right hN hμ_pos
      _ = ε := mul_div_cancel_right₀ ε (ne_of_gt hμ_pos)
  exact hlt

/-! ### Track B (Stage B3): Continuous `L²([-1,1]) ↔ ℓ²(ℕ)` Prolate Operator & Fourier-Commutation Bridge -/

/-- Unitary intertwining between a continuous-space prolate operator `W` on `H` (e.g.,
`W_λ = -∂_x((λ² - x²) ∂_x) + (2π λ x)²` on `L²([-λ, λ])`) and `prolateFullOp c` on `ProlateFullL2`,
together with a unitary Fourier operator `F` commuting with `W` on `W.dom`
(Slepian–Pollak–Landau / Connes–Consani–Moscovici commutation `[W_λ, ℱ] = 0`). -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolatefouriercommutationbridge" (title := "satograssmannian-connesprolateoperator: ProlateFourierCommutationBridge")]
structure ProlateFourierCommutationBridge (c : ℝ) (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] where
  U : H ≃ₗᵢ[ℂ] ProlateFullL2
  W : SymmetricOp H
  intertwines_dom : ∀ x : W.dom, U (x : H) ∈ (prolateFullOp c).dom
  intertwines_op : ∀ x : W.dom,
    U (W.op x) = (prolateFullOp c).op ⟨U (x : H), intertwines_dom x⟩
  F : H ≃ₗᵢ[ℂ] H
  fourier_dom : ∀ x : W.dom, F (x : H) ∈ W.dom
  fourier_commutes : ∀ x : W.dom, W.op ⟨F (x : H), fourier_dom x⟩ = F (W.op x)

/-- Every eigenvalue of a unitarily intertwined continuous prolate operator `W` is real. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefourierbridge-eigenvalue-im-zero" (title := "satograssmannian-connesprolateoperator: ProlateFourierCommutationBridge.eigenvalue_im_eq_zero")]
theorem ProlateFourierCommutationBridge.eigenvalue_im_eq_zero {c : ℝ} {H : Type}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (B : ProlateFourierCommutationBridge c H) {lam : ℂ} {x : B.W.dom}
    (hx : (x : H) ≠ 0) (heig : B.W.op x = lam • (x : H)) :
    lam.im = 0 := by
  have hUx : B.U (x : H) ≠ 0 := by
    intro h0
    exact hx (B.U.injective (by simpa using h0))
  have hUeig : (prolateFullOp c).op ⟨B.U (x : H), B.intertwines_dom x⟩ = lam • B.U (x : H) := by
    rw [← B.intertwines_op x, heig, map_smul]
  exact prolateFullOp_eigenvalue_im_eq_zero c hUx hUeig

/-- **Slepian–Pollak–Landau Eigenspace Preservation:**
Because `F` commutes with `W`, `F` maps every `lam`-eigenvector of `W` to a `lam`-eigenvector. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefourierbridge-fourier-eigenspace" (title := "satograssmannian-connesprolateoperator: ProlateFourierCommutationBridge.fourier_preserves_eigenspace")]
theorem ProlateFourierCommutationBridge.fourier_preserves_eigenspace {c : ℝ} {H : Type}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (B : ProlateFourierCommutationBridge c H) {lam : ℂ} {x : B.W.dom}
    (heig : B.W.op x = lam • (x : H)) :
    B.W.op ⟨B.F (x : H), B.fourier_dom x⟩ = lam • B.F (x : H) := by
  rw [B.fourier_commutes x, heig, map_smul]

/-- Any vanishing-residual Weyl sequence for the continuous intertwined operator `W` forces
`AllRealZeros Ξ`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolatefourierbridge-weyl-allrealzeros" (title := "satograssmannian-connesprolateoperator: ProlateFourierCommutationBridge.weyl_allRealZeros")]
theorem ProlateFourierCommutationBridge.weyl_allRealZeros {c : ℝ} {H : Type}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (B : ProlateFourierCommutationBridge c H) {Ξ : ℂ → ℂ}
    (hWeyl : ∀ z : ℂ, Ξ z = 0 →
      ∃ (x : ℕ → B.W.dom) (δ : ℝ), 0 < δ ∧
        (∀ n, δ ≤ ‖(x n : H)‖) ∧
        Filter.Tendsto (fun n => ‖B.W.op (x n) - z • (x n : H)‖) Filter.atTop (nhds 0)) :
    RHGaps.AllRealZeros Ξ := by
  intro z hz
  obtain ⟨x, δ, hδ, hnorm, hlim⟩ := hWeyl z hz
  have hle : ∀ n : ℕ, |z.im| * δ ≤ ‖B.W.op (x n) - z • (x n : H)‖ := fun n =>
    (mul_le_mul_of_nonneg_left (hnorm n) (abs_nonneg z.im)).trans
      (symmetricOp_abs_im_mul_norm_le_residual B.W z (x n))
  have hzero : |z.im| * δ ≤ 0 :=
    le_of_tendsto_of_tendsto tendsto_const_nhds hlim (Filter.Eventually.of_forall hle)
  have habs : |z.im| ≤ 0 := nonpos_of_mul_nonpos_left hzero hδ
  exact abs_eq_zero.mp (le_antisymm habs (abs_nonneg z.im))

/-! ### Track B (Stage B4): Semilocal `S`-Place Prolate Family & Two-Term Weyl Error Budget -/

/-- Semilocal adelic prolate approximation family indexing finite place sets `S m`,
prolate scales `lamScale m` (`c m = 2π (lamScale m)²`), finite-section cutoffs `N m ≥ 1`,
and candidate even/odd approximate eigenvectors `(ve m, vo m)`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-semilocaladelicprolatefamily" (title := "satograssmannian-connesprolateoperator: SemilocalAdelicProlateFamily")]
structure SemilocalAdelicProlateFamily where
  places : ℕ → Finset ℕ
  places_mono : ∀ m : ℕ, places m ⊆ places (m + 1)
  lamScale : ℕ → ℝ
  cutoff : ℕ → ℕ
  cutoff_pos : ∀ m : ℕ, 1 ≤ cutoff m

/-- Rescaled Legendre parameter `c_m = 2π λ_m²` of a `SemilocalAdelicProlateFamily`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-semilocal-cparam" (title := "satograssmannian-connesprolateoperator: SemilocalAdelicProlateFamily.cParam")]
noncomputable def SemilocalAdelicProlateFamily.cParam (F : SemilocalAdelicProlateFamily) (m : ℕ) : ℝ :=
  2 * Real.pi * (F.lamScale m) ^ 2

/-- **Two-Term Semilocal Weyl Error Budget (`RH-OPEN-3a`):**
For any candidate zero `z : ℂ` and sequence `(ve m, vo m)` along a `SemilocalAdelicProlateFamily`,
if `‖prolateFullEmbed (F.cutoff m) (ve m) (vo m)‖ ≥ δ > 0`, and BOTH
1. the finite-section residual `‖P_{c_m}^{(N_m)} (ve m, vo m) - z (ve m, vo m)‖ → 0`, and
2. the boundary-mode leakage `√((c_m² α_{2(N_m-1)} ‖ve_top‖)² + (off_odd ‖vo_top‖)²) → 0`,
then `z.im = 0`. -/
@[blueprint "the:satograssmannian-connesprolateoperator-semilocal-weyl-im-zero" (title := "satograssmannian-connesprolateoperator: semilocal_prolate_weyl_im_eq_zero_of_finite_and_leakage_tendsto_zero")]
theorem semilocal_prolate_weyl_im_eq_zero_of_finite_and_leakage_tendsto_zero
    (F : SemilocalAdelicProlateFamily) {z : ℂ}
    (ve vo : (m : ℕ) → EuclideanSpace ℂ (Fin (F.cutoff m)))
    {δ : ℝ} (hδ : 0 < δ)
    (hnorm : ∀ m : ℕ, δ ≤ ‖prolateFullEmbed (F.cutoff m) (ve m) (vo m)‖)
    (hfin : Filter.Tendsto
      (fun m => ‖prolateFullEmbed (F.cutoff m)
        ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩ - z • ve m)
        ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩ - z • vo m)‖)
      Filter.atTop (nhds 0))
    (hleach : Filter.Tendsto
      (fun m => Real.sqrt (
        ((F.cParam m) ^ 2 * legendreU2Off (2 * (F.cutoff m - 1)) *
          ‖ve m ⟨F.cutoff m - 1, by have := F.cutoff_pos m; omega⟩‖) ^ 2 +
        (prolateOddOffDiag (F.cParam m) (F.cutoff m - 1) *
          ‖vo m ⟨F.cutoff m - 1, by have := F.cutoff_pos m; omega⟩‖) ^ 2))
      Filter.atTop (nhds 0)) :
    z.im = 0 := by
  let x : (m : ℕ) → (prolateFullOp (F.cParam m)).dom := fun m =>
    ⟨prolateFullEmbed (F.cutoff m) (ve m) (vo m),
      prolateFullEmbed_mem_dom (F.cutoff m) (ve m) (vo m)⟩
  have hsum_lim : Filter.Tendsto
      (fun m =>
        Real.sqrt (
          ((F.cParam m) ^ 2 * legendreU2Off (2 * (F.cutoff m - 1)) *
            ‖ve m ⟨F.cutoff m - 1, by have := F.cutoff_pos m; omega⟩‖) ^ 2 +
          (prolateOddOffDiag (F.cParam m) (F.cutoff m - 1) *
            ‖vo m ⟨F.cutoff m - 1, by have := F.cutoff_pos m; omega⟩‖) ^ 2) +
        ‖prolateFullEmbed (F.cutoff m)
          ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩ - z • ve m)
          ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩ - z • vo m)‖)
      Filter.atTop (nhds 0) := by
    simpa using hleach.add hfin
  have hres_lim : Filter.Tendsto
      (fun m => ‖(prolateFullOp (F.cParam m)).op (x m) - z • ((x m : (prolateFullOp (F.cParam m)).dom) : ProlateFullL2)‖)
      Filter.atTop (nhds 0) := by
    refine squeeze_zero (fun m => norm_nonneg _) (fun m => ?_) hsum_lim
    have hsplit :
        (prolateFullOp (F.cParam m)).op (x m) - z • prolateFullEmbed (F.cutoff m) (ve m) (vo m) =
        ((prolateFullOp (F.cParam m)).op (x m) -
          prolateFullEmbed (F.cutoff m)
            ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩)
            ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩)) +
        prolateFullEmbed (F.cutoff m)
          ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩ - z • ve m)
          ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩ - z • vo m) := by
      have hembed_sub :
          prolateFullEmbed (F.cutoff m)
            ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩ - z • ve m)
            ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩ - z • vo m) =
          prolateFullEmbed (F.cutoff m)
            ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩)
            ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩) -
          z • prolateFullEmbed (F.cutoff m) (ve m) (vo m) := by
        apply lp.ext
        funext b
        apply lp.ext
        funext k
        cases b <;>
        · change (if h : k < F.cutoff m then _ else 0) =
              (if h : k < F.cutoff m then _ else 0) - z * (if h : k < F.cutoff m then _ else 0)
          by_cases hk : k < F.cutoff m <;> simp [hk]
      rw [hembed_sub]
      abel
    have hleak_norm :
        ‖(prolateFullOp (F.cParam m)).op (x m) -
          prolateFullEmbed (F.cutoff m)
            ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩)
            ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩)‖ =
        Real.sqrt (
          ((F.cParam m) ^ 2 * legendreU2Off (2 * (F.cutoff m - 1)) *
            ‖ve m ⟨F.cutoff m - 1, by have := F.cutoff_pos m; omega⟩‖) ^ 2 +
          (prolateOddOffDiag (F.cParam m) (F.cutoff m - 1) *
            ‖vo m ⟨F.cutoff m - 1, by have := F.cutoff_pos m; omega⟩‖) ^ 2) := by
      rw [← prolateFullOp_embed_boundary_leakage_norm_sq (F.cParam m) (F.cutoff_pos m) (ve m) (vo m),
        Real.sqrt_sq (norm_nonneg _)]
    calc ‖(prolateFullOp (F.cParam m)).op (x m) - z • prolateFullEmbed (F.cutoff m) (ve m) (vo m)‖
        ≤ ‖(prolateFullOp (F.cParam m)).op (x m) -
            prolateFullEmbed (F.cutoff m)
              ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩)
              ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩)‖ +
          ‖prolateFullEmbed (F.cutoff m)
            ((prolateEvenOp (F.cParam m) (F.cutoff m)).op ⟨ve m, Submodule.mem_top⟩ - z • ve m)
            ((prolateOddOp (F.cParam m) (F.cutoff m)).op ⟨vo m, Submodule.mem_top⟩ - z • vo m)‖ := by
          rw [hsplit]; exact norm_add_le _ _
      _ = _ := by rw [hleak_norm]
  have hle : ∀ m : ℕ, |z.im| * δ ≤
      ‖(prolateFullOp (F.cParam m)).op (x m) - z • ((x m : (prolateFullOp (F.cParam m)).dom) : ProlateFullL2)‖ :=
    fun m =>
      (mul_le_mul_of_nonneg_left (hnorm m) (abs_nonneg z.im)).trans
        (symmetricOp_abs_im_mul_norm_le_residual (prolateFullOp (F.cParam m)) z (x m))
  have hzero : |z.im| * δ ≤ 0 :=
    le_of_tendsto_of_tendsto tendsto_const_nhds hres_lim (Filter.Eventually.of_forall hle)
  have habs : |z.im| ≤ 0 := nonpos_of_mul_nonpos_left hzero hδ
  exact abs_eq_zero.mp (le_antisymm habs (abs_nonneg z.im))

/-! ### Stage B5 Reductions (`B5-Red.1` & `B5-Red.2`): Global Semilocal Weyl Witness `⇒` RH & `Λ_dBN = 0` -/

/-- **Stage B5 Global Semilocal Weyl Witness (`B5-Red.1`):**
Bundles a `SemilocalAdelicProlateFamily` together with, for every zero `z` of `Ξ`,
finite-section approximate eigenvectors `(ve m, vo m)` satisfying a uniform norm floor `δ > 0`,
vanishing finite-section residual, and vanishing boundary-mode leakage.
Inhabiting this structure for `Ξ(z) = ξ(1/2 + i z)` is the open pure-mathematics core `B5-Core`. -/
@[blueprint "def:satograssmannian-connesprolateoperator-prolateb5semilocalweylwitness" (title := "satograssmannian-connesprolateoperator: ProlateB5SemilocalWeylWitness")]
structure ProlateB5SemilocalWeylWitness (Ξ : ℂ → ℂ) where
  family : SemilocalAdelicProlateFamily
  exists_seq : ∀ z : ℂ, Ξ z = 0 →
    ∃ (ve vo : (m : ℕ) → EuclideanSpace ℂ (Fin (family.cutoff m))) (δ : ℝ),
      0 < δ ∧
      (∀ m : ℕ, δ ≤ ‖prolateFullEmbed (family.cutoff m) (ve m) (vo m)‖) ∧
      Filter.Tendsto
        (fun m => ‖prolateFullEmbed (family.cutoff m)
          ((prolateEvenOp (family.cParam m) (family.cutoff m)).op ⟨ve m, Submodule.mem_top⟩ - z • ve m)
          ((prolateOddOp (family.cParam m) (family.cutoff m)).op ⟨vo m, Submodule.mem_top⟩ - z • vo m)‖)
        Filter.atTop (nhds 0) ∧
      Filter.Tendsto
        (fun m => Real.sqrt (
          ((family.cParam m) ^ 2 * legendreU2Off (2 * (family.cutoff m - 1)) *
            ‖ve m ⟨family.cutoff m - 1, by have := family.cutoff_pos m; omega⟩‖) ^ 2 +
          (prolateOddOffDiag (family.cParam m) (family.cutoff m - 1) *
            ‖vo m ⟨family.cutoff m - 1, by have := family.cutoff_pos m; omega⟩‖) ^ 2))
        Filter.atTop (nhds 0)

/-- **`B5-Red.1` (Global Semilocal Weyl Witness `⇒` `AllRealZeros Ξ`):** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolate-b5-allrealzeros" (title := "satograssmannian-connesprolateoperator: prolate_b5_allRealZeros_of_semilocal_weyl_witness")]
theorem prolate_b5_allRealZeros_of_semilocal_weyl_witness {Ξ : ℂ → ℂ}
    (W : ProlateB5SemilocalWeylWitness Ξ) :
    RHGaps.AllRealZeros Ξ := by
  intro z hz
  obtain ⟨ve, vo, δ, hδ, hnorm, hfin, hleak⟩ := W.exists_seq z hz
  exact semilocal_prolate_weyl_im_eq_zero_of_finite_and_leakage_tendsto_zero
    W.family ve vo hδ hnorm hfin hleak

/-- **`B5-Red.2` (Global Semilocal Weyl Witness + Pólya Heat Preservation `⇒` `Λ_dBN = 0 ∧ AllRealZeros Ξ`):** -/
@[blueprint "the:satograssmannian-connesprolateoperator-prolate-b5-dbn-eq-zero-and-rh" (title := "satograssmannian-connesprolateoperator: prolate_b5_dbn_eq_zero_and_rh_of_semilocal_weyl_witness")]
theorem prolate_b5_dbn_eq_zero_and_rh_of_semilocal_weyl_witness {Ξ : ℂ → ℂ}
    {Flow : ℝ → ℂ → ℂ}
    (W : ProlateB5SemilocalWeylWitness Ξ)
    (hInit : Flow 0 = Ξ)
    (hForward : RHGaps.AllRealZeros (Flow 0) → ∀ s : ℝ, 0 ≤ s → RHGaps.AllRealZeros (Flow s))
    (hRT : 0 ≤ RHGaps.dBNConstant Flow)
    (hBdd : BddBelow { t : ℝ | ∀ s : ℝ, t ≤ s → RHGaps.AllRealZeros (Flow s) }) :
    RHGaps.dBNConstant Flow = 0 ∧ RHGaps.AllRealZeros (Flow 0) := by
  have hAll : RHGaps.AllRealZeros (Flow 0) := by
    rw [hInit]
    exact prolate_b5_allRealZeros_of_semilocal_weyl_witness W
  have hUpper : RHGaps.dBNConstant Flow ≤ 0 :=
    csInf_le hBdd (hForward hAll)
  exact ⟨le_antisymm hUpper hRT, hAll⟩

end InfiniteDimensionalProlate

end

end Signals.SatoGrassmannian.ConnesProlateOperator
