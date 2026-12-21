module

public import Architect
public import Mathlib.Basic.Complex.Basic
public import Mathlib.Data.Matrix.Basic
public import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
public import Mathlib.Tactic.Ring

@[expose] public section

/-!
# Lüders–Jeffrey Subspace Conditioning on `Gr_ℂ(2, 4)` (`Signals.Bio.JeffreyKleinQuadric`)

Formalizes that Lüders–Jeffrey subspace conditioning on `Gr_ℂ(2, 4)` (used in
`BIO-QCI-01` 3-gene repressilator CRISPRi updates and `BIO-QCI-14` cross-β
amyloid steric-zipper orbifolds) preserves the Klein quadric Plücker relation
`Δ_{0,1} Δ_{2,3} - Δ_{0,2} Δ_{1,3} + Δ_{0,3} Δ_{1,2} = 0` identically, and that
a non-degenerate 2×2 Gram–Schmidt left multiplier `G` with `det G ≠ 0` preserves
non-zero Plücker projective coordinates.
-/

namespace Signals.Bio

open Matrix

/-- A 2×4 complex Stiefel/Grassmannian frame representing a point in `Gr_ℂ(2, 4)`. -/
abbrev Frame24 := Matrix (Fin 2) (Fin 4) ℂ

/-- The 2×2 Plücker minor `Δ_{a,b}(W) = W_{0,a} W_{1,b} - W_{0,b} W_{1,a}`. -/
@[blueprint "def:bio-jeffreykleinquadric-plucker" (title := "bio-jeffreykleinquadric: plucker")]
def plucker (W : Frame24) (a b : Fin 4) : ℂ :=
  W 0 a * W 1 b - W 0 b * W 1 a

/-- The Klein quadric `Q_4` Plücker relation on `Gr_ℂ(2, 4)`:
`Δ_{0,1} Δ_{2,3} - Δ_{0,2} Δ_{1,3} + Δ_{0,3} Δ_{1,2} = 0`. -/
@[blueprint "def:bio-jeffreykleinquadric-kleinquadricpoly" (title := "bio-jeffreykleinquadric: kleinQuadricPoly")]
def kleinQuadricPoly (W : Frame24) : ℂ :=
  plucker W 0 1 * plucker W 2 3 -
  plucker W 0 2 * plucker W 1 3 +
  plucker W 0 3 * plucker W 1 2

/-- Every 2×4 frame satisfies the Klein quadric Plücker identity identically. -/
@[blueprint "the:bio-jeffreykleinquadric-klein-quadric-identity" (title := "bio-jeffreykleinquadric: klein_quadric_identity")]
theorem klein_quadric_identity (W : Frame24) : kleinQuadricPoly W = 0 := by
  unfold kleinQuadricPoly plucker
  ring

/-- Column-scaling diagonal weights for a Lüders–Jeffrey update on channel `target`
with target scale `α` and orthogonal complement scale `β`. -/
@[blueprint "def:bio-jeffreykleinquadric-jeffreyweights" (title := "bio-jeffreykleinquadric: jeffreyWeights")]
def jeffreyWeights (target : Fin 4) (α β : ℂ) (j : Fin 4) : ℂ :=
  if j = target then α else β

/-- Unnormalized Lüders–Jeffrey frame update: scales target column by `α` and others by `β`. -/
@[blueprint "def:bio-jeffreykleinquadric-jeffreyscaleframe" (title := "bio-jeffreykleinquadric: jeffreyScaleFrame")]
def jeffreyScaleFrame (W : Frame24) (target : Fin 4) (α β : ℂ) : Frame24 :=
  fun i j => W i j * jeffreyWeights target α β j

/-- Full Lüders–Jeffrey subspace conditioning update `W' = G * (W * diag(w))`,
incorporating left Gram–Schmidt row re-orthonormalization `G ∈ Mat_{2×2}(ℂ)`. -/
@[blueprint "def:bio-jeffreykleinquadric-ludersjeffreyupdate" (title := "bio-jeffreykleinquadric: ludersJeffreyUpdate")]
def ludersJeffreyUpdate (G : Matrix (Fin 2) (Fin 2) ℂ) (W : Frame24)
    (target : Fin 4) (α β : ℂ) : Frame24 :=
  G * jeffreyScaleFrame W target α β

/-- Helper lemma: Plücker minor under right column scaling. -/
@[blueprint "lem:bio-jeffreykleinquadric-plucker-jeffreyscale" (title := "bio-jeffreykleinquadric: plucker_jeffreyScale")]
lemma plucker_jeffreyScale (W : Frame24) (target : Fin 4) (α β : ℂ) (a b : Fin 4) :
    plucker (jeffreyScaleFrame W target α β) a b =
      jeffreyWeights target α β a * jeffreyWeights target α β b * plucker W a b := by
  unfold plucker jeffreyScaleFrame
  ring

/-- Helper lemma: Plücker minor under left 2×2 frame transformation `G` (e.g., Gram–Schmidt). -/
@[blueprint "lem:bio-jeffreykleinquadric-plucker-left-mul" (title := "bio-jeffreykleinquadric: plucker_left_mul")]
lemma plucker_left_mul (G : Matrix (Fin 2) (Fin 2) ℂ) (W : Frame24) (a b : Fin 4) :
    plucker (G * W) a b = (G 0 0 * G 1 1 - G 0 1 * G 1 0) * plucker W a b := by
  unfold plucker
  simp only [Matrix.mul_apply, Fin.sum_univ_two]
  ring

/-- Exact Plücker covariance under Lüders–Jeffrey conditioning + Gram–Schmidt:
`Δ_{a,b}(W') = det(G) · w_a · w_b · Δ_{a,b}(W)`. -/
@[blueprint "the:bio-jeffreykleinquadric-plucker-ludersjeffrey-covariant" (title := "bio-jeffreykleinquadric: plucker_ludersJeffrey_covariant")]
theorem plucker_ludersJeffrey_covariant
    (G : Matrix (Fin 2) (Fin 2) ℂ) (W : Frame24)
    (target : Fin 4) (α β : ℂ) (a b : Fin 4) :
    plucker (ludersJeffreyUpdate G W target α β) a b =
      (G 0 0 * G 1 1 - G 0 1 * G 1 0) *
      (jeffreyWeights target α β a * jeffreyWeights target α β b) *
      plucker W a b := by
  unfold ludersJeffreyUpdate
  rw [plucker_left_mul, plucker_jeffreyScale]
  ring

/-- Homogeneous scaling of the Klein quadric polynomial under Lüders–Jeffrey updates:
`Q_4(W') = det(G)^2 · (w_0 w_1 w_2 w_3) · Q_4(W)`. -/
@[blueprint "the:bio-jeffreykleinquadric-kleinquadric-ludersjeffrey-homogeneous" (title := "bio-jeffreykleinquadric: kleinQuadric_ludersJeffrey_homogeneous")]
theorem kleinQuadric_ludersJeffrey_homogeneous
    (G : Matrix (Fin 2) (Fin 2) ℂ) (W : Frame24)
    (target : Fin 4) (α β : ℂ) :
    kleinQuadricPoly (ludersJeffreyUpdate G W target α β) =
      (G 0 0 * G 1 1 - G 0 1 * G 1 0) ^ 2 *
      (jeffreyWeights target α β 0 * jeffreyWeights target α β 1 *
       jeffreyWeights target α β 2 * jeffreyWeights target α β 3) *
      kleinQuadricPoly W := by
  unfold kleinQuadricPoly
  rw [plucker_ludersJeffrey_covariant G W target α β 0 1,
      plucker_ludersJeffrey_covariant G W target α β 2 3,
      plucker_ludersJeffrey_covariant G W target α β 0 2,
      plucker_ludersJeffrey_covariant G W target α β 1 3,
      plucker_ludersJeffrey_covariant G W target α β 0 3,
      plucker_ludersJeffrey_covariant G W target α β 1 2]
  ring

/-- Main Theorem: Lüders–Jeffrey subspace conditioning (with arbitrary Gram–Schmidt
re-orthonormalization `G`) preserves the Klein quadric Plücker relation on `Gr_ℂ(2, 4)`. -/
@[blueprint "the:bio-jeffreykleinquadric-ludersjeffrey-preserves-kleinquadric" (title := "bio-jeffreykleinquadric: ludersJeffrey_preserves_kleinQuadric")]
theorem ludersJeffrey_preserves_kleinQuadric
    (G : Matrix (Fin 2) (Fin 2) ℂ) (W : Frame24)
    (target : Fin 4) (α β : ℂ)
    (h_klein : kleinQuadricPoly W = 0) :
    kleinQuadricPoly (ludersJeffreyUpdate G W target α β) = 0 := by
  rw [kleinQuadric_ludersJeffrey_homogeneous, h_klein, mul_zero]

/-- Specialization: product of channel weights `w_0 w_1 w_2 w_3 = α β^3` for any `target ∈ Fin 4`. -/
@[blueprint "the:bio-jeffreykleinquadric-jeffreyweights-prod-eq-alpha-beta-cubed" (title := "bio-jeffreykleinquadric: jeffreyWeights_prod_eq_alpha_beta_cubed")]
theorem jeffreyWeights_prod_eq_alpha_beta_cubed (target : Fin 4) (α β : ℂ) :
    jeffreyWeights target α β 0 * jeffreyWeights target α β 1 *
    jeffreyWeights target α β 2 * jeffreyWeights target α β 3 = α * β ^ 3 := by
  fin_cases target <;> simp [jeffreyWeights] <;> ring

/-- Lower-triangular 2×2 Modified Gram–Schmidt left multiplier
`G = [[1/n₀, 0], [-μ/(n₀ n₁), 1/n₁]]` has non-zero determinant `1/(n₀ n₁) ≠ 0`
whenever both positive-norm pivots `n₀, n₁ ≠ 0`. -/
@[blueprint "def:bio-jeffreykleinquadric-gramschmidt2x2" (title := "bio-jeffreykleinquadric: gramSchmidt2x2")]
noncomputable def gramSchmidt2x2 (n₀ n₁ μ : ℂ) : Matrix (Fin 2) (Fin 2) ℂ :=
  !![n₀⁻¹, 0; -μ * (n₀ * n₁)⁻¹, n₁⁻¹]

@[blueprint "the:bio-jeffreykleinquadric-gramschmidt2x2-det-ne-zero" (title := "bio-jeffreykleinquadric: gramSchmidt2x2_det_ne_zero")]
theorem gramSchmidt2x2_det_ne_zero {n₀ n₁ μ : ℂ} (hn₀ : n₀ ≠ 0) (hn₁ : n₁ ≠ 0) :
    gramSchmidt2x2 n₀ n₁ μ 0 0 * gramSchmidt2x2 n₀ n₁ μ 1 1 -
      gramSchmidt2x2 n₀ n₁ μ 0 1 * gramSchmidt2x2 n₀ n₁ μ 1 0 ≠ 0 := by
  simp only [gramSchmidt2x2, Matrix.of_apply, Matrix.cons_val', Matrix.cons_val_zero,
    Matrix.cons_val_one, zero_mul, sub_zero]
  exact mul_ne_zero (inv_ne_zero hn₀) (inv_ne_zero hn₁)

end Signals.Bio
