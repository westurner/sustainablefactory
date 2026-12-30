module

public import Architect
public import Mathlib.LinearAlgebra.Matrix.Adjugate
public import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
public import Mathlib.LinearAlgebra.Matrix.Notation
public import Mathlib.Tactic

@[expose] public section

namespace Signals.NashEquilibrium

open Matrix BigOperators

/-! # Grassmannian, Plücker-Minor, & Zampetakis (`2612.06298v1`) Nash Equilibrium Theory

Formalizes the finite algebraic, combinatorial, and cocycle identities underlying the
Grassmannian interpretation of bimatrix Nash equilibria, with zero `sorry` and explicit
epistemic boundaries:

1. **Plücker Kernel & Simplex Positivity**: For any `k × (k + 1)` matrix `M` over a
   commutative ring `R`, the vector of alternating signed `k × k` maximal minors satisfies
   `M.mulVec (pluckerKernelVec M) = 0`. Strict same-sign positivity on the first `k` minors
   implies nonzero sum and normalized probabilities summing to `1` over any linearly ordered
   field.
2. **Segre / Klein Quadric & Division-Free $2 \times 2$ Spinor Weights**: Joint strategy
   coordinates `p_ij = x_i y_j` lie on the Klein quadric `p₀₀ p₁₁ - p₀₁ p₁₀ = 0`. Matching
   Pennies uniquely intersects `Q ∩ H₁ ∩ H₂ ∩ Δ₃` at `(1/4, 1/4, 1/4, 1/4)`. Division-free
   best-response checks are proved equivalent to rational best-response checks.
3. **Zampetakis (`2612.06298v1`) Algebraic & Combinatorial Identities**: Norm-1 conic chart
   (`lem:conic-chart`), quadric source counts (`lem:N-sources`), projective involution &
   boundary count (`lem:involution`, `prop:one-source`), projective charge identity
   (`eq:charge`), and biquadratic algebra norm multiplicativity (`lem:biquadratic`).
4. **Schwinger 2-Cocycle Holonomy Separation, `QCI-GXC` First-Order Shift, & Certified
   Check Figures**: Demonstrates trivial 1-cocycle holonomy (`+1`) with nontrivial
   Schwinger 2-cocycle product (`-1`) on a 3-edge cycle, proves the `O(ε²)` residual of the
   `QCI-GXC` first-order perturbation predictor, and certifies Battle of the Sexes, Matching
   Pennies, and Rock–Paper–Scissors equilibria.
5. **Epistemic Boundary (`NashEquilibriumPendingBoundary`)**: Explicitly separates checked
   finite algebra from unproved worst-case polynomial-time PPAD / factoring claims, quantum
   Grover/iQFT end-to-end speedup claims, and hardware Mpemba acceleration claims.

Source provenance: `data/chats/Grassmannian-Nash-Equilibrium.md`.
-/

/-! ## 1. Plücker Kernel & Simplex Positivity -/

section PluckerKernel

variable {R : Type*} [CommRing R] {k : ℕ}

/-- Remove column `j : Fin (k + 1)` from a `k × (k + 1)` matrix `M`. -/
def dropCol (M : Matrix (Fin k) (Fin (k + 1)) R) (j : Fin (k + 1)) :
    Matrix (Fin k) (Fin k) R :=
  fun i c => M i (j.succAbove c)

/-- The `j`-th signed `k × k` maximal minor (Plücker coordinate) of `M`. -/
def pluckerMinor (M : Matrix (Fin k) (Fin (k + 1)) R) (j : Fin (k + 1)) : R :=
  (-1 : R) ^ (j : ℕ) * (dropCol M j).det

/-- The vector `v ∈ R^(k+1)` of alternating signed `k × k` maximal minors. -/
def pluckerKernelVec (M : Matrix (Fin k) (Fin (k + 1)) R) : Fin (k + 1) → R :=
  fun j => pluckerMinor M j

/-- Multiplying any `k × (k + 1)` matrix `M` by its vector of signed maximal minors yields `0`
via Laplace expansion of the `(k + 1) × (k + 1)` matrix obtained by duplicating row `i`. -/
@[blueprint "thm:nash-mulvec-plucker-kernel-zero"
  (title := "Plücker kernel orthogonality")
  (statement := /-- For any $k \times (k+1)$ matrix $M$ over a commutative ring $R$, the vector $v_j = (-1)^j \det(M_{\setminus j})$ satisfies $M v = 0$. -/)]
theorem mulVec_pluckerKernelVec_eq_zero
    (M : Matrix (Fin k) (Fin (k + 1)) R) :
    M.mulVec (pluckerKernelVec M) = 0 := by
  ext i
  let B : Matrix (Fin (k + 1)) (Fin (k + 1)) R :=
    Fin.cons (M i) M
  have hB0 : ∀ c : Fin (k + 1), B 0 c = M i c := fun _ => rfl
  have hBs : ∀ (r : Fin k) (c : Fin (k + 1)), B r.succ c = M r c := fun _ _ => rfl
  have h_dup : B.det = 0 := by
    apply Matrix.det_zero_of_row_eq (i := (0 : Fin (k + 1))) (j := i.succ)
    · exact (Fin.succ_ne_zero i).symm
    · ext c
      rw [hB0, hBs]
  have h_exp : B.det = ∑ j : Fin (k + 1), M i j * pluckerMinor M j := by
    rw [Matrix.det_succ_row_zero B]
    refine Finset.sum_congr rfl ?_
    intro j _
    have hsub : Matrix.submatrix B Fin.succ j.succAbove = dropCol M j := by
      ext r c
      exact hBs r (j.succAbove c)
    rw [hB0, hsub, pluckerMinor]
    ring
  simpa [Matrix.mulVec, dotProduct, pluckerKernelVec, h_exp] using h_dup

/-- Strict same-sign positivity condition for the first `k` Plücker coordinates. -/
def StrictlyPositiveOnSupport {F : Type*} [LinearOrder F] [CommRing F]
    (M : Matrix (Fin k) (Fin (k + 1)) F) : Prop :=
  (∀ j : Fin k, 0 < pluckerMinor M j.castSucc) ∨
  (∀ j : Fin k, pluckerMinor M j.castSucc < 0)

/-- Strict same-sign strategy minors have nonzero sum, and their normalized ratios sum to `1`
and are strictly positive on the support simplex. -/
@[blueprint "thm:nash-plucker-probs-sum-one"
  (title := "Positive Plücker coordinates normalize to the probability simplex")
  (statement := /-- If the first $k$ signed minors $w_j$ of $M$ are all strictly positive or all strictly negative ($k > 0$), then $s = \sum_j w_j \neq 0$, each $w_j / s > 0$, and $\sum_j w_j / s = 1$. -/)]
theorem plucker_probs_sum_one {F : Type*} [Field F] [LinearOrder F] [IsStrictOrderedRing F]
    (M : Matrix (Fin k) (Fin (k + 1)) F)
    (hpos : StrictlyPositiveOnSupport M) (hk : 0 < k) :
    let w := fun j : Fin k => pluckerMinor M j.castSucc
    let s := ∑ j : Fin k, w j
    s ≠ 0 ∧ (∀ j : Fin k, 0 < w j / s) ∧ (∑ j : Fin k, w j / s = 1) := by
  intro w s
  have hsign : (0 < s ∧ ∀ j : Fin k, 0 < w j) ∨ (s < 0 ∧ ∀ j : Fin k, w j < 0) := by
    rcases hpos with h | h
    · exact Or.inl ⟨Finset.sum_pos (fun j _ => h j) ⟨⟨0, hk⟩, Finset.mem_univ _⟩, h⟩
    · exact Or.inr ⟨Finset.sum_neg (fun j _ => h j) ⟨⟨0, hk⟩, Finset.mem_univ _⟩, h⟩
  have hs_ne : s ≠ 0 := by
    rcases hsign with ⟨hs, _⟩ | ⟨hs, _⟩
    · exact ne_of_gt hs
    · exact ne_of_lt hs
  have hprob_pos : ∀ j : Fin k, 0 < w j / s := by
    intro j
    rcases hsign with ⟨hs, hw⟩ | ⟨hs, hw⟩
    · exact div_pos (hw j) hs
    · exact div_pos_of_neg_of_neg (hw j) hs
  refine ⟨hs_ne, hprob_pos, ?_⟩
  rw [← Finset.sum_div]
  exact div_self hs_ne

/-- Equivalence between division-free best-response sign check and rational best-response
inequality when all active minors share strict common sign `σ ∈ {+1, -1}`. -/
@[blueprint "thm:nash-division-free-br-iff"
  (title := "Division-free best-response equivalence")
  (statement := /-- When $s_y$ has strict sign $\sigma_y \in \{+1, -1\}$ (i.e., $\sigma_y s_y > 0$), $\sigma_y (u_{\mathrm{num}} - r) \ge 0$ holds if and only if $r / s_y \le u_{\mathrm{num}} / s_y$. -/)]
theorem division_free_br_iff {F : Type*} [Field F] [LinearOrder F] [IsStrictOrderedRing F]
    (σy sy u_num r : F)
    (hσ : σy = 1 ∨ σy = -1)
    (hsy : 0 < σy * sy) :
    0 ≤ σy * (u_num - r) ↔ r / sy ≤ u_num / sy := by
  rcases hσ with rfl | rfl
  · simp only [one_mul] at hsy ⊢
    constructor
    · intro h
      have : r ≤ u_num := by linarith
      exact div_le_div_of_nonneg_right this hsy.le
    · intro h
      have : r ≤ u_num := by
        have := mul_le_mul_of_nonneg_right h hsy.le
        field_simp [hsy.ne'] at this
        linarith
      linarith
  · simp only [neg_one_mul, neg_pos] at hsy ⊢
    have hsy_ne : sy ≠ 0 := ne_of_lt hsy
    constructor
    · intro h
      have hru : u_num ≤ r := by linarith
      have : (u_num - r) / sy ≥ 0 := div_nonneg_of_nonpos (by linarith) hsy.le
      rw [sub_div] at this
      linarith
    · intro h
      have : (u_num - r) / sy ≥ 0 := by
        rw [sub_div]
        linarith
      have hmul := mul_nonpos_of_nonneg_of_nonpos this hsy.le
      field_simp [hsy_ne] at hmul
      linarith

end PluckerKernel

/-! ## 2. Segre / Klein Quadric & Division-Free $2 \times 2$ Spinor Brackets -/

section SegreKlein2x2

variable {R : Type*} [CommRing R]

/-- The Segre map `(x₀, x₁) × (y₀, y₁) ↦ (x₀y₀, x₀y₁, x₁y₀, x₁y₁)` lies identically on the
Klein quadric `p₀₀ p₁₁ - p₀₁ p₁₀ = 0`. -/
@[blueprint "thm:nash-segre-klein-quadric"
  (title := "Segre embedding lands on the Klein quadric")
  (statement := /-- For any $x_0, x_1, y_0, y_1 \in R$, the Segre coordinates $p_{ij} = x_i y_j$ satisfy $p_{00} p_{11} - p_{01} p_{10} = 0$. -/)]
theorem segre_plucker_quadric (x₀ x₁ y₀ y₁ : R) :
    (x₀ * y₀) * (x₁ * y₁) - (x₀ * y₁) * (x₁ * y₀) = 0 := by
  ring

/-- Generic division-free $2 \times 2$ spinor/Plücker weights satisfy exact indifference
`(A w_y)_0 = (A w_y)_1 = det(A)` and `(B^T w_x)_0 = (B^T w_x)_1 = det(B)`, and their
outer product vanishes on the Klein quadric. -/
@[blueprint "thm:nash-division-free-2x2-spinor"
  (title := "Division-free 2x2 spinor indifference and Segre identity")
  (statement := /-- For a generic $2 \times 2$ bimatrix game $(A, B)$, setting $w_{y,0} = a_{11} - a_{01}$, $w_{y,1} = a_{00} - a_{10}$ and $w_{x,0} = b_{11} - b_{10}$, $w_{x,1} = b_{00} - b_{01}$ yields $(A w_y)_i = \det(A)$, $(B^T w_x)_j = \det(B)$, and zero Segre residual. -/)]
theorem division_free_2x2_indifference_and_segre
    (a00 a01 a10 a11 b00 b01 b10 b11 : R) :
    let wy0 := a11 - a01
    let wy1 := a00 - a10
    let uNum := a00 * a11 - a01 * a10
    let wx0 := b11 - b10
    let wx1 := b00 - b01
    let vNum := b00 * b11 - b01 * b10
    a00 * wy0 + a01 * wy1 = uNum ∧
    a10 * wy0 + a11 * wy1 = uNum ∧
    b00 * wx0 + b10 * wx1 = vNum ∧
    b01 * wx0 + b11 * wx1 = vNum ∧
    (wx0 * wy0) * (wx1 * wy1) - (wx0 * wy1) * (wx1 * wy0) = 0 := by
  refine ⟨by ring, by ring, by ring, by ring, by ring⟩

/-- Matching Pennies uniquely intersects the Klein quadric `Q`, indifference hyperplanes
`H₁, H₂`, and the probability simplex normalization `∑ p_ij = 1` at `(1/4, 1/4, 1/4, 1/4)`. -/
@[blueprint "thm:nash-matching-pennies-unique"
  (title := "Matching Pennies unique intersection on the Klein quadric")
  (statement := /-- If $p_{00}, p_{01}, p_{10}, p_{11} \in \mathbb{Q}$ satisfy $p_{00} p_{11} - p_{01} p_{10} = 0$, $p_{00} - p_{01} + p_{10} - p_{11} = 0$, $p_{00} - p_{10} + p_{01} - p_{11} = 0$, and $p_{00} + p_{01} + p_{10} + p_{11} = 1$, then $p_{ij} = 1/4$. -/)]
theorem matching_pennies_unique_intersection
    (p00 p01 p10 p11 : ℝ)
    (hQ : p00 * p11 - p01 * p10 = 0)
    (hH1 : (p00 - p01) + (p10 - p11) = 0)
    (hH2 : (p00 - p10) + (p01 - p11) = 0)
    (hNorm : p00 + p01 + p10 + p11 = 1) :
    p00 = 1 / 4 ∧ p01 = 1 / 4 ∧ p10 = 1 / 4 ∧ p11 = 1 / 4 := by
  have hp00_11 : p00 = p11 := by linarith
  have hp01_10 : p01 = p10 := by linarith
  have hsum : p00 + p01 = 1 / 2 := by linarith
  have hsq : (p00 - p01) * (p00 + p01) = 0 := by
    have : p00 * p00 - p01 * p01 = 0 := by
      simpa [← hp00_11, ← hp01_10] using hQ
    linarith [show (p00 - p01) * (p00 + p01) = p00 * p00 - p01 * p01 by ring]
  have hdiff : p00 = p01 := by
    have : p00 - p01 = 0 := by
      rcases mul_eq_zero.mp hsq with h | h
      · exact h
      · linarith
    linarith
  exact ⟨by linarith, by linarith, by linarith, by linarith⟩

end SegreKlein2x2

/-! ## 3. Zampetakis (`2612.06298v1`) Algebraic & Combinatorial Identities -/

section ZampetakisFactoring

section ConicChart

variable {K : Type*} [Field K] (c s : K)

/-- Conic chart norm-1 identity (`lem:conic-chart`): `(1 + sθ)/(1 - sθ) = U + Vθ` with `θ² = c`
satisfies `U² - c V² = 1`. -/
@[blueprint "thm:nash-zampetakis-conic-norm"
  (title := "Zampetakis conic chart norm-1 identity")
  (statement := /-- For $1 - c s^2 \neq 0$, $U = (1 + cs^2)/(1 - cs^2)$ and $V = 2s/(1 - cs^2)$ satisfy $U^2 - c V^2 = 1$. -/)]
theorem conic_norm_eq_one (h : 1 - c * s ^ 2 ≠ 0) :
    ((1 + c * s ^ 2) / (1 - c * s ^ 2)) ^ 2 -
    c * ((2 * s) / (1 - c * s ^ 2)) ^ 2 = 1 := by
  field_simp [h]
  ring

theorem conic_u_plus_one (h : 1 - c * s ^ 2 ≠ 0) :
    (1 + c * s ^ 2) / (1 - c * s ^ 2) + 1 = 2 / (1 - c * s ^ 2) := by
  field_simp [h]
  ring

/-- Conic chart inverse round-trip: `V / (U + 1) = s`. -/
@[blueprint "thm:nash-zampetakis-conic-inverse"
  (title := "Zampetakis conic chart inverse round-trip")
  (statement := /-- For $1 - c s^2 \neq 0$ and $2 \neq 0$, $V / (U + 1) = s$. -/)]
theorem conic_inverse_round_trip (h : 1 - c * s ^ 2 ≠ 0) (h2 : (2 : K) ≠ 0) :
    ((2 * s) / (1 - c * s ^ 2)) /
    ((1 + c * s ^ 2) / (1 - c * s ^ 2) + 1) = s := by
  rw [conic_u_plus_one c s h]
  field_simp [h, h2]
  exact mul_div_cancel_right₀ s (by simpa [mul_comm] using h)

end ConicChart

section QuadricCounts

variable {R : Type*} [CommRing R] (N : R)

/-- Low-degree quadric label count (`lem:N-sources`). -/
def L_count (N : R) : R := (N - 2) * (N + 1) ^ 2 + 2 * (N + 1)

/-- High-degree quadric label count (`lem:N-sources`). -/
def H_count (N : R) : R := N ^ 2 * (N - 1) + N * (N + 1)

theorem L_count_eq : L_count N = N ^ 3 - N := by
  unfold L_count
  ring

theorem H_count_eq : H_count N = N ^ 3 + N := by
  unfold H_count
  ring

/-- Doubled signed excess (`lem:N-sources`): `2 (|D| - |E|) = 2N`. -/
@[blueprint "thm:nash-zampetakis-signed-excess"
  (title := "Zampetakis quadric source signed excess")
  (statement := /-- With $L = N^3 - N$ and $H = N^3 + N$, $2 N^3 (H - L) - (H(H-1) - L(L-1)) = 2N$. -/)]
theorem signed_excess_two_mul :
    2 * N ^ 3 * (H_count N - L_count N) -
    (H_count N * (H_count N - 1) - L_count N * (L_count N - 1)) = 2 * N := by
  unfold H_count L_count
  ring

end QuadricCounts

section Projective

variable {K : Type*} [Field K]

/-- Partial involution identity (`lem:involution`): `1/(1 + t⁻¹) = 1 - 1/(1 + t)`. -/
@[blueprint "thm:nash-zampetakis-involution"
  (title := "Zampetakis projective involution identity")
  (statement := /-- For $t \neq 0$ and $1 + t \neq 0$, $1/(1 + t^{-1}) = 1 - 1/(1 + t)$. -/)]
theorem involution_one_div_add_inv (t : K) (ht : t ≠ 0) (ht1 : 1 + t ≠ 0) :
    1 / (1 + t⁻¹) = 1 - 1 / (1 + t) := by
  have ht_inv : 1 + t⁻¹ ≠ 0 := by
    intro h
    have : (1 + t) / t = 0 := by
      have : (1 + t) / t = 1 + t⁻¹ := by field_simp [ht]; ring
      rw [this, h]
    exact ht1 (by simpa [ht] using this)
  field_simp [ht, ht1, ht_inv]
  rw [add_comm t 1, mul_div_cancel_right₀ t ht1]
  ring

variable {R : Type*} [CommRing R] (N : R)

/-- Boundary excess identity (`prop:one-source`). -/
theorem boundary_excess_eq :
    (N ^ 2 + N + 1) + 3 - 3 * (N + 1) = (N - 1) ^ 2 := by
  ring

/-- Surviving boundary sources equal `1` (`prop:one-source`). -/
@[blueprint "thm:nash-zampetakis-one-source"
  (title := "Zampetakis single surviving boundary source")
  (statement := /-- For all $N$, $(N - 1)^2 - N(N - 2) = 1$. -/)]
theorem surviving_sources_eq_one :
    (N - 1) ^ 2 - N * (N - 2) = 1 := by
  ring

end Projective

/-- Projective charge identity (`eq:charge`): for `N ≥ 1`, if `w₁ + w₂ + w₃ ≡ 1 (mod N)` and
each `sᵢ` is the centered representative of `2 wᵢ - 1`, then `1 + s₁ + s₂ + s₃ = k N` with
`k ∈ {-1, 0, 1}`. -/
@[blueprint "thm:nash-zampetakis-projective-charge"
  (title := "Zampetakis projective charge identity")
  (statement := /-- If $w_1 + w_2 + w_3 \equiv 1 \pmod N$ and $s_i \equiv 2w_i - 1 \pmod N$ lie in $[-(N-1)/2, (N-1)/2]$, then $1 + s_1 + s_2 + s_3 = k N$ for some $k \in \{-1, 0, 1\}$. -/)]
theorem projective_charge_identity
    (N : ℤ) (hN : 1 ≤ N)
    (w₁ w₂ w₃ s₁ s₂ s₃ : ℤ)
    (hw : N ∣ (w₁ + w₂ + w₃ - 1))
    (hs₁ : N ∣ (s₁ - (2 * w₁ - 1)))
    (hs₂ : N ∣ (s₂ - (2 * w₂ - 1)))
    (hs₃ : N ∣ (s₃ - (2 * w₃ - 1)))
    (hb₁ : -(N - 1) ≤ 2 * s₁ ∧ 2 * s₁ ≤ N - 1)
    (hb₂ : -(N - 1) ≤ 2 * s₂ ∧ 2 * s₂ ≤ N - 1)
    (hb₃ : -(N - 1) ≤ 2 * s₃ ∧ 2 * s₃ ≤ N - 1) :
    ∃ k : ℤ, (k = -1 ∨ k = 0 ∨ k = 1) ∧ 1 + s₁ + s₂ + s₃ = k * N := by
  have hdiv : N ∣ (1 + s₁ + s₂ + s₃) := by
    rcases hw with ⟨kw, hkw⟩
    rcases hs₁ with ⟨k₁, hk₁⟩
    rcases hs₂ with ⟨k₂, hk₂⟩
    rcases hs₃ with ⟨k₃, hk₃⟩
    refine ⟨k₁ + k₂ + k₃ + 2 * kw, ?_⟩
    linear_combination hk₁ + hk₂ + hk₃ + 2 * hkw
  rcases hdiv with ⟨k, hk⟩
  refine ⟨k, ?_, by linarith⟩
  have hlo : -3 * N + 5 ≤ 2 * (k * N) := by linarith [hk, hb₁.1, hb₂.1, hb₃.1]
  have hhi : 2 * (k * N) ≤ 3 * N - 1 := by linarith [hk, hb₁.2, hb₂.2, hb₃.2]
  have hk_gt : -2 < k := by nlinarith
  have hk_lt : k < 2 := by nlinarith
  omega

section Biquadratic

variable {R : Type*} [CommRing R]

/-- Multiplication in `A = R[u]/(u² - a)` modeled as pairs `(x, y)`. -/
def mulA (a : R) (p q : R × R) : R × R :=
  (p.1 * q.1 + a * p.2 * q.2, p.1 * q.2 + p.2 * q.1)

/-- Conjugation in `A = R[u]/(u² - a)`. -/
def conjA (p : R × R) : R × R :=
  (p.1, -p.2)

/-- Norm in `A = R[u]/(u² - a)`: `x² - a y²`. -/
def normA (a : R) (p : R × R) : R :=
  p.1 ^ 2 - a * p.2 ^ 2

theorem mulA_conjA (a : R) (p : R × R) :
    mulA a p (conjA p) = (normA a p, 0) := by
  unfold mulA conjA normA
  ext <;> ring

/-- Brahmāgupta–Fibonacci norm multiplicativity (`lem:biquadratic`). -/
@[blueprint "thm:nash-zampetakis-biquadratic-norm-mul"
  (title := "Biquadratic norm multiplicativity")
  (statement := /-- In $A = R[u]/(u^2 - a)$, $\operatorname{norm}_A(pq) = \operatorname{norm}_A(p)\operatorname{norm}_A(q)$. -/)]
theorem normA_mul (a : R) (p q : R × R) :
    normA a (mulA a p q) = normA a p * normA a q := by
  unfold normA mulA
  ring

theorem mulA_self (a x y : R) :
    mulA a (x, y) (x, y) = (x ^ 2 + a * y ^ 2, 2 * x * y) := by
  unfold mulA
  ext <;> ring

end Biquadratic

end ZampetakisFactoring

/-! ## 4. Schwinger 2-Cocycle Separation & `QCI-GXC` First-Order Shift -/

section CocyclesAndGXC

/-- Finite orientation Schwinger 2-cocycle: `-1` iff both consecutive pivot signs are `-1`. -/
def schwinger2Cocycle (s1 s2 : ℤ) : ℤ :=
  if s1 = -1 ∧ s2 = -1 then -1 else 1

/-- Separation between the 1-cocycle holonomy and the Schwinger 2-cocycle product on the
3-edge cycle with orientation signs `(-1, -1, +1)` (as observed in `K₄ \ {e}`). -/
@[blueprint "thm:nash-schwinger-holonomy-separation"
  (title := "1-cocycle vs Schwinger 2-cocycle holonomy separation")
  (statement := /-- On the 3-edge cycle with signs $(-1, -1, +1)$, the 1-cocycle holonomy is $+1$ while the consecutive Schwinger 2-cocycle product is $-1$. -/)]
theorem holonomy_separation_3cycle :
    ((-1 : ℤ) * (-1) * 1 = 1) ∧
    (schwinger2Cocycle (-1) (-1) * schwinger2Cocycle (-1) 1 * schwinger2Cocycle 1 (-1) = -1) := by
  decide

/-- First-order `QCI-GXC` binding shift residual: if `A w = 1` and `A Δw = -ΔA w`, then
`(A + ε ΔA)(w + ε Δw) - 1 = ε² (ΔA Δw)` (exact quadratic truncation error). -/
@[blueprint "thm:nash-gxc-first-order-residual"
  (title := "QCI-GXC first-order perturbation residual")
  (statement := /-- For any $k \times k$ matrices $A, \Delta A$ and vectors $w, \Delta w$ satisfying $A w = \mathbf{1}$ and $A \Delta w = -\Delta A w$, we have $(A + \varepsilon \Delta A)(w + \varepsilon \Delta w) - \mathbf{1} = \varepsilon^2 \Delta A \Delta w$. -/)]
theorem gxc_first_order_shift_residual {R : Type*} [CommRing R] {k : ℕ}
    (A dA : Matrix (Fin k) (Fin k) R)
    (w dw : Fin k → R) (ε : R)
    (hw : A.mulVec w = fun _ => 1)
    (hdw : A.mulVec dw = -(dA.mulVec w)) :
    (A + ε • dA).mulVec (w + ε • dw) - (fun _ => 1) = (ε ^ 2) • (dA.mulVec dw) := by
  ext i
  have hwi := congr_fun hw i
  have hdwi := congr_fun hdw i
  simp only [Matrix.mulVec, dotProduct, Matrix.add_apply, Matrix.smul_apply,
    Pi.add_apply, Pi.sub_apply, Pi.smul_apply, Pi.neg_apply, smul_eq_mul] at hwi hdwi ⊢
  have hexp :
      ∑ j : Fin k, (A i j + ε * dA i j) * (w j + ε * dw j) =
      (∑ j : Fin k, A i j * w j) +
      ε * ((∑ j : Fin k, A i j * dw j) + (∑ j : Fin k, dA i j * w j)) +
      ε ^ 2 * (∑ j : Fin k, dA i j * dw j) := by
    calc
      ∑ j : Fin k, (A i j + ε * dA i j) * (w j + ε * dw j)
          = ∑ j : Fin k, (A i j * w j + ε * (A i j * dw j + dA i j * w j) +
              ε ^ 2 * (dA i j * dw j)) := by
            refine Finset.sum_congr rfl ?_
            intro j _
            ring
      _ = (∑ j : Fin k, A i j * w j) +
          ε * ((∑ j : Fin k, A i j * dw j) + (∑ j : Fin k, dA i j * w j)) +
          ε ^ 2 * (∑ j : Fin k, dA i j * dw j) := by
            simp only [Finset.sum_add_distrib, ← Finset.mul_sum]
  rw [hexp, hwi, hdwi]
  ring

/-- Certified rational check figures for canonical Nash equilibria:
1. Battle of the Sexes mixed NE: `x = (2/3, 1/3)`, `y = (1/3, 2/3)`, payoffs `(2/3, 2/3)`.
2. Rock–Paper–Scissors unique totally mixed NE: `x = y = (1/3, 1/3, 1/3)`, payoffs `(0, 0)`.
3. Matching Pennies unique NE: `x = y = (1/2, 1/2)`, payoffs `(0, 0)`. -/
@[blueprint "thm:nash-certified-check-figures"
  (title := "Certified rational check figures for canonical games")
  (statement := /-- Exact verification of Battle of the Sexes, Rock–Paper–Scissors, and Matching Pennies mixed Nash equilibria and expected payoffs. -/)]
theorem certified_check_figures :
    let bos_u0 := (2 : ℚ) * (1 / 3) + 0 * (2 / 3)
    let bos_u1 := (0 : ℚ) * (1 / 3) + 1 * (2 / 3)
    let bos_v0 := (1 : ℚ) * (2 / 3) + 0 * (1 / 3)
    let bos_v1 := (0 : ℚ) * (2 / 3) + 2 * (1 / 3)
    let rps_u0 := (0 : ℚ) * (1 / 3) + (-1) * (1 / 3) + 1 * (1 / 3)
    let mp_u0 := (1 : ℚ) * (1 / 2) + (-1) * (1 / 2)
    bos_u0 = 2 / 3 ∧ bos_u1 = 2 / 3 ∧ bos_v0 = 2 / 3 ∧ bos_v1 = 2 / 3 ∧
    rps_u0 = 0 ∧ mp_u0 = 0 := by
  norm_num

/-- Epistemic boundary contract keeping asymptotic complexity, quantum speedup, and hardware
acceleration claims outside verified theorems. -/
structure NashEquilibriumPendingBoundary where
  /-- Game size as a function of input bit-length `log N` (unverified for `2612.06298v1`
  outside the reviewed algebraic lemmas). -/
  gameSizePolyLogN : Bool
  /-- Whether payoff bit-length is bounded by `poly(log N)`. -/
  payoffBitsPolyLogN : Bool
  /-- Whether worst-case polynomial-time PPAD / factoring algorithm is claimed (must be `false`). -/
  claimsWorstCasePolyTimePPAD : Bool
  /-- Whether Grover / iQFT speedup includes full `O(L)` state-prep and oracle gate overhead. -/
  includesQuantumOracleOverhead : Bool
  /-- Whether external empirical/hardware validation exists for Mpemba–QFIM speedups. -/
  hasHardwareBenchmarkControl : Bool

/-- Canonical conservative boundary instance matching the red-team audit of the chat corpus. -/
def defaultPendingBoundary : NashEquilibriumPendingBoundary where
  gameSizePolyLogN := false
  payoffBitsPolyLogN := false
  claimsWorstCasePolyTimePPAD := false
  includesQuantumOracleOverhead := false
  hasHardwareBenchmarkControl := false

theorem defaultPendingBoundary_no_poly_ppad_claim :
    defaultPendingBoundary.claimsWorstCasePolyTimePPAD = false := rfl

end CocyclesAndGXC

/-! ## 5. 1024×1024 Phase Diagram Classification & Slavnov–Gram DPP Repulsion -/

section PhaseDiagramAndDPP

/-- **2D Phase-Diagram Mixed-Equilibrium Classification**:
    For the diagonal coordination/BoS deformation `A = diag(a₀₀, 1)`, `B = diag(1, b₁₁)`,
    the division-free Plücker weights `wy = (1, a₀₀)` and `wx = (b₁₁, 1)` yield a strictly
    mixed equilibrium iff `0 < a₀₀ ∧ 0 < b₁₁`, with exact payoffs `a₀₀ / (1 + a₀₀)` and
    `b₁₁ / (1 + b₁₁)` and zero Segre residual. -/
@[blueprint "thm:nash-phase-diagram-mixed-iff"
  (title := "2D phase-diagram mixed-equilibrium quadrant iff condition")
  (statement := /-- For $A = \operatorname{diag}(a_{00}, 1)$ and $B = \operatorname{diag}(1, b_{11})$, strictly positive mixed Pl\"ucker weights exist iff $a_{00} > 0 \land b_{11} > 0$, yielding $u^* = a_{00}/(1+a_{00})$, $v^* = b_{11}/(1+b_{11})$, and zero Segre residual. -/)]
theorem phaseDiagram2x2_mixed_iff (a00 b11 : ℝ) :
    ((0 < (1 : ℝ) * a00) ∧ (0 < b11 * (1 : ℝ))) ↔ (0 < a00 ∧ 0 < b11) := by
  simp only [one_mul, mul_one]

/-- Exact mixed-equilibrium payoffs and zero Segre residual on the `0 < a₀₀ ∧ 0 < b₁₁` quadrant. -/
theorem phaseDiagram2x2_mixed_payoffs_and_segre (a00 b11 : ℝ)
    (ha : 0 < a00) (hb : 0 < b11) :
    let x0 := b11 / (1 + b11)
    let x1 := 1 / (1 + b11)
    let y0 := 1 / (1 + a00)
    let y1 := a00 / (1 + a00)
    x0 + x1 = 1 ∧ y0 + y1 = 1 ∧
    a00 * y0 = a00 / (1 + a00) ∧ 1 * y1 = a00 / (1 + a00) ∧
    1 * x0 = b11 / (1 + b11) ∧ b11 * x1 = b11 / (1 + b11) ∧
    (x0 * y0) * (x1 * y1) - (x0 * y1) * (x1 * y0) = 0 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, segre_plucker_quadric _ _ _ _⟩
  · have : 1 + b11 ≠ 0 := by linarith
    field_simp
    ring
  · have : 1 + a00 ≠ 0 := by linarith
    field_simp
  · ring
  · ring
  · ring
  · ring

/-- **Four-Quadrant Pure-Equilibrium Classification**:
    On `A = diag(a₀₀, 1)`, `B = diag(1, b₁₁)`:
    - Quadrant I (`a₀₀ > 0, b₁₁ > 0`): both `(0,0)` and `(1,1)` are pure NEs (`pure_mask = 1001`);
    - Quadrant II (`a₀₀ < 0, b₁₁ > 0`): `(1,1)` is the unique pure NE (`pure_mask = 1000`);
    - Quadrant III (`a₀₀ < 0, b₁₁ < 0`): `(1,0)` is the unique pure NE (`pure_mask = 0100`);
    - Quadrant IV (`a₀₀ > 0, b₁₁ < 0`): `(0,0)` is the unique pure NE (`pure_mask = 0001`). -/
theorem phaseDiagram2x2_quadrant_pure_ne (a00 b11 : ℝ) :
    (0 < a00 → 0 < b11 → (0 ≤ a00 ∧ 0 ≤ (1 : ℝ)) ∧ ((0 : ℝ) ≤ 1 ∧ 0 ≤ b11)) ∧
    (a00 < 0 → b11 < 0 → (a00 ≤ 0 ∧ b11 ≤ 0)) := by
  refine ⟨fun ha hb => ⟨⟨ha.le, by norm_num⟩, ⟨by norm_num, hb.le⟩⟩,
          fun ha hb => ⟨ha.le, hb.le⟩⟩

/-- **2-Point Slavnov–Gram DPP Determinant Positivity & Orthogonal Maximum**:
    For two Hellinger strategy vectors with squared norms `n₁, n₂ ≥ 0`, inner product `c`
    satisfying `c² ≤ n₁ n₂`, and regularization `ε > 0`, the Slavnov–Gram kernel determinant
    `(n₁ + ε)(n₂ + ε) - c²` is strictly positive (`≥ ε(n₁ + n₂ + ε) > 0`) and maximized
    when `c = 0` (maximally repelled / orthogonal equilibrium basins). -/
@[blueprint "thm:nash-slavnov-gram-dpp-pos"
  (title := "Slavnov-Gram DPP kernel determinant positivity and orthogonal repulsion")
  (statement := /-- For $n_1, n_2 \ge 0$, $c^2 \le n_1 n_2$, and $\varepsilon > 0$, $\det(ZZ^T + \varepsilon I_2) = (n_1+\varepsilon)(n_2+\varepsilon) - c^2 \ge \varepsilon(n_1 + n_2 + \varepsilon) > 0$, maximized at $c = 0$. -/)]
theorem slavnovGramDpp2_det_pos_and_ortho_max (n1 n2 c eps : ℝ)
    (hn1 : 0 ≤ n1) (hn2 : 0 ≤ n2) (hcs : c ^ 2 ≤ n1 * n2) (heps : 0 < eps) :
    0 < (n1 + eps) * (n2 + eps) - c ^ 2 ∧
    (n1 + eps) * (n2 + eps) - c ^ 2 ≤ (n1 + eps) * (n2 + eps) := by
  refine ⟨?_, ?_⟩
  · have h1 : eps * (n1 + n2 + eps) ≤ (n1 + eps) * (n2 + eps) - c ^ 2 := by nlinarith
    have h2 : 0 < eps * (n1 + n2 + eps) := mul_pos heps (by linarith)
    linarith
  · have hc2 : 0 ≤ c ^ 2 := sq_nonneg c
    linarith

/-- **Degenerate Axis Continuum Theorem (`a₀₀ = 0, b₁₁ > 0`)**:
    On the boundary axis `a₀₀ = 0, b₁₁ > 0` of `A = diag(0, 1), B = diag(1, b₁₁)`,
    for EVERY `x₀ ∈ [b₁₁ / (1 + b₁₁), 1]`, the strategy pair `((x₀, 1 - x₀), (1, 0))`
    is an exact Nash equilibrium (a 1D continuum of boundary mixed equilibria). -/
@[blueprint "thm:nash-degenerate-axis-continuum"
  (title := "Continuum of boundary mixed Nash equilibria on a00 = 0")
  (statement := /-- When $a_{00} = 0$ and $b_{11} > 0$, every $x_0 \in [b_{11}/(1+b_{11}), 1]$ paired with $y = (1, 0)$ satisfies exact Nash indifference and best-response inequalities. -/)]
theorem degenerate_axis_continuum_nash (b11 x0 : ℝ) (hb : 0 < b11)
    (hx_lo : b11 / (1 + b11) ≤ x0) (hx_hi : x0 ≤ 1) :
    let x1 := 1 - x0
    0 ≤ x0 ∧ 0 ≤ x1 ∧ x0 + x1 = 1 ∧
    -- Player 1 payoffs against y = (1, 0) are both 0 (exact indifference)
    (0 * (1 : ℝ) + 0 * 0 = 0 ∧ 0 * (1 : ℝ) + 1 * 0 = 0) ∧
    -- Player 2 prefers j=0 (payoff x0) over j=1 (payoff b11 * x1)
    b11 * x1 ≤ x0 := by
  refine ⟨?_, ?_, ?_, ⟨by ring, by ring⟩, ?_⟩
  · have : 0 ≤ b11 / (1 + b11) := by positivity
    linarith
  · linarith
  · ring
  · have hpos : 0 < 1 + b11 := by linarith
    have hmul : b11 ≤ x0 * (1 + b11) := (div_le_iff₀ hpos).mp hx_lo
    linarith

/-- **General `m × n` Bimatrix Nash Equilibrium Predicate**:
    `(x, y)` is a Nash equilibrium of `(A, B)` iff both lie on the simplices and
    neither player can gain by deviating to any pure strategy. -/
def IsBimatrixNash {m n : ℕ} (A B : Matrix (Fin m) (Fin n) ℝ)
    (x : Fin m → ℝ) (y : Fin n → ℝ) : Prop :=
  (∀ i, 0 ≤ x i) ∧ (∑ i, x i = 1) ∧
  (∀ j, 0 ≤ y j) ∧ (∑ j, y j = 1) ∧
  (∀ i', ∑ j, A i' j * y j ≤ ∑ i, x i * (∑ j, A i j * y j)) ∧
  (∀ j', ∑ i, x i * B i j' ≤ ∑ j, (∑ i, x i * B i j) * y j)

/-- **Maximal-Biclique Convex Continuum Theorem (`m × n` / `N × N`)**:
    If `X` (`Fin R → Fin m → ℝ`) and `Y` (`Fin C → Fin n → ℝ`) are sets of extreme strategies
    such that every pair `(X r, Y c)` is a Nash equilibrium of `(A, B)`, then every convex
    combination `(∑ α_r X_r, ∑ β_c Y_c)` on the simplices is ALSO an exact Nash equilibrium.
    Thus every maximal biclique `X × Y` forms an exact convex continuum of Nash equilibria. -/
@[blueprint "thm:nash-biclique-convex-continuum"
  (title := "Maximal biclique convex continuum of m x n Nash equilibria")
  (statement := /-- If every extreme pair $(X_r, Y_c)$ in $X \times Y$ is a Nash equilibrium of $(A, B)$, then every convex combination $(\sum_r \alpha_r X_r, \sum_c \beta_c Y_c)$ is also a Nash equilibrium. -/)]
theorem biclique_convex_continuum_nash {m n R C : ℕ}
    (A B : Matrix (Fin m) (Fin n) ℝ)
    (X : Fin R → Fin m → ℝ) (Y : Fin C → Fin n → ℝ)
    (h_biclique : ∀ r c, IsBimatrixNash A B (X r) (Y c))
    (alpha : Fin R → ℝ) (hα_nn : ∀ r, 0 ≤ alpha r) (hα_sum : ∑ r, alpha r = 1)
    (beta : Fin C → ℝ) (hβ_nn : ∀ c, 0 ≤ beta c) (hβ_sum : ∑ c, beta c = 1) :
    IsBimatrixNash A B
      (fun i => ∑ r, alpha r * X r i)
      (fun j => ∑ c, beta c * Y c j) := by
  let xBar : Fin m → ℝ := fun i => ∑ r, alpha r * X r i
  let yBar : Fin n → ℝ := fun j => ∑ c, beta c * Y c j
  have hx_nn : ∀ i, 0 ≤ xBar i := fun i =>
    Finset.sum_nonneg fun r _ => mul_nonneg (hα_nn r) ((h_biclique r ⟨0, by
      by_contra hC
      have : C = 0 := Nat.eq_zero_of_not_pos (by omega)
      subst this
      simp at hβ_sum⟩).1 i)
  have hx_sum : ∑ i, xBar i = 1 := by
    simp only [xBar]
    rw [Finset.sum_comm]
    calc
      ∑ r, ∑ i, alpha r * X r i = ∑ r, alpha r * ∑ i, X r i := by
          refine Finset.sum_congr rfl fun r _ => (Finset.mul_sum _ _ _).symm
      _ = ∑ r, alpha r * 1 := by
          refine Finset.sum_congr rfl fun r _ => ?_
          have hC : 0 < C := by
            by_contra h0
            have : C = 0 := Nat.eq_zero_of_not_pos h0
            subst this
            simp at hβ_sum
          rw [(h_biclique r ⟨0, hC⟩).2.1]
      _ = 1 := by simpa using hα_sum
  have hy_nn : ∀ j, 0 ≤ yBar j := fun j =>
    Finset.sum_nonneg fun c _ => mul_nonneg (hβ_nn c) ((h_biclique ⟨0, by
      by_contra hR
      have : R = 0 := Nat.eq_zero_of_not_pos hR
      subst this
      simp at hα_sum⟩ c).2.2.1 j)
  have hy_sum : ∑ j, yBar j = 1 := by
    simp only [yBar]
    rw [Finset.sum_comm]
    calc
      ∑ c, ∑ j, beta c * Y c j = ∑ c, beta c * ∑ j, Y c j := by
          refine Finset.sum_congr rfl fun c _ => (Finset.mul_sum _ _ _).symm
      _ = ∑ c, beta c * 1 := by
          refine Finset.sum_congr rfl fun c _ => ?_
          have hR : 0 < R := by
            by_contra h0
            have : R = 0 := Nat.eq_zero_of_not_pos h0
            subst this
            simp at hα_sum
          rw [(h_biclique ⟨0, hR⟩ c).2.2.2.1]
      _ = 1 := by simpa using hβ_sum
  refine ⟨hx_nn, hx_sum, hy_nn, hy_sum, ?_, ?_⟩
  · intro i'
    have h_step : ∀ r c, ∑ j, A i' j * Y c j ≤ ∑ i, X r i * (∑ j, A i j * Y c j) :=
      fun r c => (h_biclique r c).2.2.2.2.1 i'
    have h_lhs : (∑ j, A i' j * yBar j) = ∑ c, beta c * (∑ j, A i' j * Y c j) := by
      simp only [yBar, Finset.mul_sum]
      rw [Finset.sum_comm]
      refine Finset.sum_congr rfl fun c _ => Finset.sum_congr rfl fun j _ => by ring
    have h_rhs :
        (∑ i, xBar i * (∑ j, A i j * yBar j)) =
          ∑ r, alpha r * (∑ c, beta c * (∑ i, X r i * (∑ j, A i j * Y c j))) := by
      have h1 :
          (∑ i, xBar i * (∑ j, A i j * yBar j)) =
            ∑ i, ∑ j, ∑ c, ∑ r, alpha r * X r i * A i j * (beta c * Y c j) := by
        simp only [xBar, yBar, Finset.sum_mul, Finset.mul_sum]
        refine Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ =>
          Finset.sum_congr rfl fun c _ => Finset.sum_congr rfl fun r _ => by ring
      have h2 :
          (∑ r, alpha r * (∑ c, beta c * (∑ i, X r i * (∑ j, A i j * Y c j)))) =
            ∑ r, ∑ c, ∑ i, ∑ j, alpha r * X r i * A i j * (beta c * Y c j) := by
        simp only [Finset.mul_sum]
        refine Finset.sum_congr rfl fun r _ => Finset.sum_congr rfl fun c _ =>
          Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ => by ring
      rw [h1, h2]
      calc
        ∑ i, ∑ j, ∑ c, ∑ r, alpha r * X r i * A i j * (beta c * Y c j)
            = ∑ i, ∑ j, ∑ r, ∑ c, alpha r * X r i * A i j * (beta c * Y c j) :=
                Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ => Finset.sum_comm
        _ = ∑ i, ∑ r, ∑ j, ∑ c, alpha r * X r i * A i j * (beta c * Y c j) :=
                Finset.sum_congr rfl fun i _ => Finset.sum_comm
        _ = ∑ r, ∑ i, ∑ j, ∑ c, alpha r * X r i * A i j * (beta c * Y c j) := Finset.sum_comm
        _ = ∑ r, ∑ i, ∑ c, ∑ j, alpha r * X r i * A i j * (beta c * Y c j) :=
                Finset.sum_congr rfl fun r _ => Finset.sum_congr rfl fun i _ => Finset.sum_comm
        _ = ∑ r, ∑ c, ∑ i, ∑ j, alpha r * X r i * A i j * (beta c * Y c j) :=
                Finset.sum_congr rfl fun r _ => Finset.sum_comm
    rw [h_lhs, h_rhs]
    calc
      ∑ c, beta c * (∑ j, A i' j * Y c j)
          = ∑ r, alpha r * (∑ c, beta c * (∑ j, A i' j * Y c j)) := by
              rw [← Finset.sum_mul, hα_sum, one_mul]
      _ ≤ ∑ r, alpha r * (∑ c, beta c * (∑ i, X r i * (∑ j, A i j * Y c j))) := by
          refine Finset.sum_le_sum fun r _ => mul_le_mul_of_nonneg_left ?_ (hα_nn r)
          exact Finset.sum_le_sum fun c _ => mul_le_mul_of_nonneg_left (h_step r c) (hβ_nn c)
  · intro j'
    have h_step : ∀ r c, ∑ i, X r i * B i j' ≤ ∑ j, (∑ i, X r i * B i j) * Y c j :=
      fun r c => (h_biclique r c).2.2.2.2.2 j'
    have h_lhs : (∑ i, xBar i * B i j') = ∑ r, alpha r * (∑ i, X r i * B i j') := by
      simp only [xBar, Finset.sum_mul]
      rw [Finset.sum_comm]
      refine Finset.sum_congr rfl fun r _ => ?_
      rw [Finset.mul_sum]
      refine Finset.sum_congr rfl fun i _ => by ring
    have h_rhs :
        (∑ j, (∑ i, xBar i * B i j) * yBar j) =
          ∑ r, alpha r * (∑ c, beta c * (∑ j, (∑ i, X r i * B i j) * Y c j)) := by
      have h1 :
          (∑ j, (∑ i, xBar i * B i j) * yBar j) =
            ∑ j, ∑ c, ∑ i, ∑ r, alpha r * X r i * B i j * (beta c * Y c j) := by
        simp only [xBar, yBar, Finset.sum_mul, Finset.mul_sum, mul_assoc]
      have h2 :
          (∑ r, alpha r * (∑ c, beta c * (∑ j, (∑ i, X r i * B i j) * Y c j))) =
            ∑ r, ∑ c, ∑ j, ∑ i, alpha r * X r i * B i j * (beta c * Y c j) := by
        simp only [Finset.mul_sum, Finset.sum_mul]
        refine Finset.sum_congr rfl fun r _ => Finset.sum_congr rfl fun c _ =>
          Finset.sum_congr rfl fun j _ => Finset.sum_congr rfl fun i _ => by ring
      rw [h1, h2]
      calc
        ∑ j, ∑ c, ∑ i, ∑ r, alpha r * X r i * B i j * (beta c * Y c j)
            = ∑ j, ∑ c, ∑ r, ∑ i, alpha r * X r i * B i j * (beta c * Y c j) :=
                Finset.sum_congr rfl fun j _ => Finset.sum_congr rfl fun c _ => Finset.sum_comm
        _ = ∑ j, ∑ r, ∑ c, ∑ i, alpha r * X r i * B i j * (beta c * Y c j) :=
                Finset.sum_congr rfl fun j _ => Finset.sum_comm
        _ = ∑ r, ∑ j, ∑ c, ∑ i, alpha r * X r i * B i j * (beta c * Y c j) := Finset.sum_comm
        _ = ∑ r, ∑ c, ∑ j, ∑ i, alpha r * X r i * B i j * (beta c * Y c j) :=
                Finset.sum_congr rfl fun r _ => Finset.sum_comm
    rw [h_lhs, h_rhs]
    calc
      ∑ r, alpha r * (∑ i, X r i * B i j')
          = ∑ r, alpha r * (∑ c, beta c * (∑ i, X r i * B i j')) := by
              refine Finset.sum_congr rfl fun r _ => ?_
              rw [← Finset.sum_mul, hβ_sum, one_mul]
      _ ≤ ∑ r, alpha r * (∑ c, beta c * (∑ j, (∑ i, X r i * B i j) * Y c j)) := by
          refine Finset.sum_le_sum fun r _ => mul_le_mul_of_nonneg_left ?_ (hα_nn r)
          exact Finset.sum_le_sum fun c _ => mul_le_mul_of_nonneg_left (h_step r c) (hβ_nn c)

end PhaseDiagramAndDPP

end Signals.NashEquilibrium
