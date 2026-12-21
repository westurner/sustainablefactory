module

public import Architect
public import Mathlib.Basic.Complex.Basic
public import Mathlib.Data.Matrix.Basic
public import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Tactic.Ring

@[expose] public section

/-!
# Generalized Lüders–Jeffrey Plücker Preservation on `Gr_ℂ(k, n)` (`Signals.Bio.JeffreyPluckerGeneral`)

Generalizes `Signals.Bio.JeffreyKleinQuadric` from `Gr_ℂ(2, 4)` to arbitrary
rank-`k` subspaces in `Gr_ℂ(k, n)` (`k = m + 2`), proving Plücker covariance
and preservation of all three-term Grassmann–Plücker relations under arbitrary
multi-channel Lüders–Jeffrey conditioning (`Gr-qscGRN` `BIO-QCI-07` &
epigenetic CpG methylation bridge `BIO-QCI-08`, plus `Gr_ℂ(2, 6)` polariton
biosensor `BIO-QCI-06`).
-/

namespace Signals.Bio

open Matrix BigOperators

/-- A `k × n` complex Stiefel/Grassmannian frame representing a point in `Gr_ℂ(k, n)`. -/
abbrev Frame (k n : ℕ) := Matrix (Fin k) (Fin n) ℂ

/-- The `k × k` submatrix of `W` selected by an ordered `k`-tuple of column indices `σ`. -/
@[blueprint "def:bio-jeffreypluckergeneral-submatrixcols" (title := "bio-jeffreypluckergeneral: submatrixCols")]
def submatrixCols {k n : ℕ} (W : Frame k n) (σ : Fin k → Fin n) : Matrix (Fin k) (Fin k) ℂ :=
  fun r c => W r (σ c)

/-- Generalized Plücker minor `Δ_σ(W) = det(W[:, σ])`. -/
@[blueprint "def:bio-jeffreypluckergeneral-pluckerk" (title := "bio-jeffreypluckergeneral: pluckerK")]
def pluckerK {k n : ℕ} (W : Frame k n) (σ : Fin k → Fin n) : ℂ :=
  (submatrixCols W σ).det

/-- Multi-channel Lüders–Jeffrey diagonal column weights `w : Fin n → ℂ`
(supports single-target, multi-gene, or general POVM channel updates). -/
@[blueprint "def:bio-jeffreypluckergeneral-jeffreyscalecols" (title := "bio-jeffreypluckergeneral: jeffreyScaleCols")]
def jeffreyScaleCols {k n : ℕ} (W : Frame k n) (w : Fin n → ℂ) : Frame k n :=
  fun r j => W r j * w j

/-- Full Lüders–Jeffrey subspace conditioning update on `Gr_ℂ(k, n)`:
`W' = G * (W * diag(w))`, incorporating left `k × k` Gram–Schmidt orthonormalization `G`. -/
@[blueprint "def:bio-jeffreypluckergeneral-ludersjeffreyupdatek" (title := "bio-jeffreypluckergeneral: ludersJeffreyUpdateK")]
def ludersJeffreyUpdateK {k n : ℕ} (G : Matrix (Fin k) (Fin k) ℂ)
    (W : Frame k n) (w : Fin n → ℂ) : Frame k n :=
  G * jeffreyScaleCols W w

/-- Submatrix factorization: `(G * W * diag(w))[:, σ] = G * W[:, σ] * diagonal(w ∘ σ)`. -/
@[blueprint "lem:bio-jeffreypluckergeneral-submatrixcols-ludersjeffrey" (title := "bio-jeffreypluckergeneral: submatrixCols_ludersJeffrey")]
lemma submatrixCols_ludersJeffrey {k n : ℕ} (G : Matrix (Fin k) (Fin k) ℂ)
    (W : Frame k n) (w : Fin n → ℂ) (σ : Fin k → Fin n) :
    submatrixCols (ludersJeffreyUpdateK G W w) σ =
      G * (submatrixCols W σ * Matrix.diagonal (fun c => w (σ c))) := by
  ext r c
  simp only [submatrixCols, ludersJeffreyUpdateK, jeffreyScaleCols,
    Matrix.mul_apply, Matrix.diagonal_apply]
  refine Finset.sum_congr rfl fun m _ => ?_
  congr 1
  rw [Finset.sum_eq_single c]
  · simp
  · intro j _ hj
    simp [hj]
  · intro hc
    exact False.elim (hc (Finset.mem_univ c))

/-- Generalized Plücker Covariance Theorem on `Gr_ℂ(k, n)`:
`Δ_σ(G * W * diag(w)) = det(G) · (∏ c, w (σ c)) · Δ_σ(W)`. -/
@[blueprint "the:bio-jeffreypluckergeneral-pluckerk-ludersjeffrey-covariant" (title := "bio-jeffreypluckergeneral: pluckerK_ludersJeffrey_covariant")]
theorem pluckerK_ludersJeffrey_covariant {k n : ℕ} (G : Matrix (Fin k) (Fin k) ℂ)
    (W : Frame k n) (w : Fin n → ℂ) (σ : Fin k → Fin n) :
    pluckerK (ludersJeffreyUpdateK G W w) σ =
      G.det * (∏ c : Fin k, w (σ c)) * pluckerK W σ := by
  unfold pluckerK
  rw [submatrixCols_ludersJeffrey, Matrix.det_mul, Matrix.det_mul, Matrix.det_diagonal]
  ring

/-- Helper: prepend two column indices `(x, y)` to an `m`-tuple `J : Fin m → Fin n`
to form an `(m + 2)`-tuple in `Fin (m + 2) → Fin n`. -/
@[blueprint "def:bio-jeffreypluckergeneral-prependtwo" (title := "bio-jeffreypluckergeneral: prependTwo")]
def prependTwo {m n : ℕ} (J : Fin m → Fin n) (x y : Fin n) : Fin (m + 2) → Fin n :=
  Fin.cases x (Fin.cases y J)

/-- Product of weights along `prependTwo J x y` splits as `w x * w y * ∏ r, w (J r)`. -/
@[blueprint "lem:bio-jeffreypluckergeneral-prod-weights-prependtwo" (title := "bio-jeffreypluckergeneral: prod_weights_prependTwo")]
lemma prod_weights_prependTwo {m n : ℕ} (w : Fin n → ℂ) (J : Fin m → Fin n) (x y : Fin n) :
    (∏ c : Fin (m + 2), w (prependTwo J x y c)) =
      w x * w y * (∏ r : Fin m, w (J r)) := by
  simp only [prependTwo, Fin.prod_univ_succ, Fin.cases_zero, Fin.cases_succ]
  ring

/-- The three-term Grassmann–Plücker polynomial on `Gr_ℂ(m + 2, n)` anchored at core `J`:
`Δ_{J,a,b} Δ_{J,c,d} - Δ_{J,a,c} Δ_{J,b,d} + Δ_{J,a,d} Δ_{J,b,c}`. -/
@[blueprint "def:bio-jeffreypluckergeneral-threetermpluckerpoly" (title := "bio-jeffreypluckergeneral: threeTermPluckerPoly")]
def threeTermPluckerPoly {m n : ℕ} (W : Frame (m + 2) n)
    (J : Fin m → Fin n) (a b c d : Fin n) : ℂ :=
  pluckerK W (prependTwo J a b) * pluckerK W (prependTwo J c d) -
  pluckerK W (prependTwo J a c) * pluckerK W (prependTwo J b d) +
  pluckerK W (prependTwo J a d) * pluckerK W (prependTwo J b c)

/-- Homogeneous Scaling of the Three-Term Grassmann–Plücker Polynomial on `Gr_ℂ(k, n)`:
`P_J(W'; a,b,c,d) = det(G)^2 · (∏ r, w(J r))^2 · (w_a w_b w_c w_d) · P_J(W; a,b,c,d)`. -/
@[blueprint "the:bio-jeffreypluckergeneral-threetermplucker-ludersjeffrey-homogeneous" (title := "bio-jeffreypluckergeneral: threeTermPlucker_ludersJeffrey_homogeneous")]
theorem threeTermPlucker_ludersJeffrey_homogeneous {m n : ℕ}
    (G : Matrix (Fin (m + 2)) (Fin (m + 2)) ℂ)
    (W : Frame (m + 2) n) (w : Fin n → ℂ)
    (J : Fin m → Fin n) (a b c d : Fin n) :
    threeTermPluckerPoly (ludersJeffreyUpdateK G W w) J a b c d =
      G.det ^ 2 * (∏ r : Fin m, w (J r)) ^ 2 * (w a * w b * w c * w d) *
      threeTermPluckerPoly W J a b c d := by
  unfold threeTermPluckerPoly
  rw [pluckerK_ludersJeffrey_covariant G W w (prependTwo J a b),
      pluckerK_ludersJeffrey_covariant G W w (prependTwo J c d),
      pluckerK_ludersJeffrey_covariant G W w (prependTwo J a c),
      pluckerK_ludersJeffrey_covariant G W w (prependTwo J b d),
      pluckerK_ludersJeffrey_covariant G W w (prependTwo J a d),
      pluckerK_ludersJeffrey_covariant G W w (prependTwo J b c),
      prod_weights_prependTwo w J a b,
      prod_weights_prependTwo w J c d,
      prod_weights_prependTwo w J a c,
      prod_weights_prependTwo w J b d,
      prod_weights_prependTwo w J a d,
      prod_weights_prependTwo w J b c]
  ring

/-- Main Theorem: Arbitrary multi-channel Lüders–Jeffrey subspace conditioning
(with `k × k` Gram–Schmidt orthonormalization `G`) preserves the three-term
Grassmann–Plücker relations across all rank-`k` subspaces in `Gr_ℂ(k, n)`. -/
@[blueprint "the:bio-jeffreypluckergeneral-ludersjeffrey-preserves-threetermplucker" (title := "bio-jeffreypluckergeneral: ludersJeffrey_preserves_threeTermPlucker")]
theorem ludersJeffrey_preserves_threeTermPlucker {m n : ℕ}
    (G : Matrix (Fin (m + 2)) (Fin (m + 2)) ℂ)
    (W : Frame (m + 2) n) (w : Fin n → ℂ)
    (J : Fin m → Fin n) (a b c d : Fin n)
    (h_plucker : threeTermPluckerPoly W J a b c d = 0) :
    threeTermPluckerPoly (ludersJeffreyUpdateK G W w) J a b c d = 0 := by
  rw [threeTermPlucker_ludersJeffrey_homogeneous, h_plucker, mul_zero]

/-- Specialization to single-target CRISPRi / Bayesian conditioning on channel `target`
with target scale `α` and orthogonal complement scale `β`. -/
@[blueprint "def:bio-jeffreypluckergeneral-singletargetweights" (title := "bio-jeffreypluckergeneral: singleTargetWeights")]
def singleTargetWeights (n : ℕ) (target : Fin n) (α β : ℂ) (j : Fin n) : ℂ :=
  if j = target then α else β

@[blueprint "the:bio-jeffreypluckergeneral-ludersjeffrey-singletarget-preserves-threetermplucker" (title := "bio-jeffreypluckergeneral: ludersJeffrey_singleTarget_preserves_threeTermPlucker")]
theorem ludersJeffrey_singleTarget_preserves_threeTermPlucker {m n : ℕ}
    (G : Matrix (Fin (m + 2)) (Fin (m + 2)) ℂ)
    (W : Frame (m + 2) n) (target : Fin n) (α β : ℂ)
    (J : Fin m → Fin n) (a b c d : Fin n)
    (h_plucker : threeTermPluckerPoly W J a b c d = 0) :
    threeTermPluckerPoly (ludersJeffreyUpdateK G W (singleTargetWeights n target α β)) J a b c d = 0 :=
  ludersJeffrey_preserves_threeTermPlucker G W (singleTargetWeights n target α β) J a b c d h_plucker

end Signals.Bio
