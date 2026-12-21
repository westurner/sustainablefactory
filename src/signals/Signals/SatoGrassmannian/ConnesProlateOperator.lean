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

end

end Signals.SatoGrassmannian.ConnesProlateOperator
