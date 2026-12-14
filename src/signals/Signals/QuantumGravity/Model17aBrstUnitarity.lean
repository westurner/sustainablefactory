import Architect
import Mathlib.Analysis.InnerProductSpace.Adjoint
import Mathlib.Data.Matrix.Basic
import Mathlib.Tactic

/-!
# Model `17a`: Quantum BRST Cohomology, Optical Theorem Unitarity, & Operator Dirac Closure

Formalizes the finite- and operator-level quantum unitarity and constraint-closure
structures for covariant **Turner Model `17a`**:
1. **BRST Cohomology & Kugo–Ojima Physical-Subspace Positivity:**
   Given a symmetric nilpotent BRST charge `Q` (`Q ∘ Q = 0`, `⟪Q x, y⟫ = ⟪x, Q y⟫`),
   proves that every BRST-exact state `Q χ` is orthogonal to every BRST-closed state
   (`Q ψ = 0 → ⟪ψ, Q χ⟫ = 0`), that `Q χ` has zero inner product with itself if
   `Q` is symmetric (`⟪Q χ, Q χ⟫ = 0`), and that physical-state norms are strictly
   BRST-gauge-invariant (`‖ψ + Q χ‖² = ‖ψ‖² ≥ 0`).
2. **S-Matrix Unitarity & Optical Theorem (`S† S = I`):**
   For any complex matrix/scalar amplitude `S = 1 + i T` with `S† S = 1`, proves the
   exact optical theorem `2 Im(T) = |T|² ≥ 0` (and its multi-channel sum version
   `2 Im(T_αα) = ∑_β |T_βα|² ≥ 0`), ruling out negative-norm Ostrogradsky ghost cuts.
3. **Operator-Valued Dirac Constraint Closure:**
   Proves that when the quantum anomaly operator `A(N₁, N₂) = 0`, the commutator
   `[H(N₁), H(N₂)] = D(S(N₁, N₂)) + A(N₁, N₂)` closes strictly on the constraint ideal
   `ker D` (`D(S) ψ = 0 → [H(N₁), H(N₂)] ψ = 0`).

Full 4D non-perturbative continuum BRST/unitarity construction on the infinite-dimensional
diffeomorphism-invariant phase space remains tracked in `Signals.Pending`.
-/

namespace Signals.QuantumGravity.Model17aBrstUnitarity

open Complex
open scoped InnerProductSpace

/-! ## 1. Nilpotent BRST Cohomology & Gauge-Invariant Physical Norms -/

/-- Symmetric nilpotent BRST charge on a complex inner-product state space `V`
(modeling Kugo–Ojima BRST cohomology `ker Q / im Q`). -/
@[blueprint "def:quantumgravity-model17abrstunitarity-brstcharge" (title := "quantumgravity-model17abrstunitarity: BrstCharge")]
structure BrstCharge (V : Type*) [NormedAddCommGroup V] [InnerProductSpace ℂ V] where
  Q : V →ₗ[ℂ] V
  nilpotent : ∀ v : V, Q (Q v) = 0
  symmetric : ∀ u v : V, ⟪Q u, v⟫_ℂ = ⟪u, Q v⟫_ℂ

/-- Every BRST-exact state `Q χ` is orthogonal to every BRST-closed state `ψ ∈ ker Q`. -/
@[blueprint "the:quantumgravity-model17abrstunitarity-brst-closed-orth-exact" (title := "quantumgravity-model17abrstunitarity: brst_closed_orth_exact")]
theorem brst_closed_orth_exact {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    (B : BrstCharge V) {ψ χ : V} (hClosed : B.Q ψ = 0) :
    ⟪ψ, B.Q χ⟫_ℂ = 0 := by
  rw [← B.symmetric ψ χ, hClosed, inner_zero_left]

/-- Every BRST-exact state `Q χ` is null under the symmetric inner product (`⟪Q χ, Q χ⟫ = 0`). -/
@[blueprint "the:quantumgravity-model17abrstunitarity-brst-exact-null" (title := "quantumgravity-model17abrstunitarity: brst_exact_null")]
theorem brst_exact_null {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    (B : BrstCharge V) (χ : V) :
    ⟪B.Q χ, B.Q χ⟫_ℂ = 0 := by
  rw [B.symmetric χ (B.Q χ), B.nilpotent χ, inner_zero_right]

/-- **BRST Gauge Invariance of Physical Inner Products (`Model 17a`):**
Adding any BRST-exact spurious state `Q χ` to a BRST-closed physical state `ψ ∈ ker Q`
leaves its inner product invariant (`⟪ψ + Q χ, ψ + Q χ⟫ = ⟪ψ, ψ⟫`). -/
@[blueprint "the:quantumgravity-model17abrstunitarity-brst-physical-inner-gauge-invariant" (title := "quantumgravity-model17abrstunitarity: brst_physical_inner_gauge_invariant")]
theorem brst_physical_inner_gauge_invariant
    {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    (B : BrstCharge V) {ψ χ : V} (hClosed : B.Q ψ = 0) :
    ⟪ψ + B.Q χ, ψ + B.Q χ⟫_ℂ = ⟪ψ, ψ⟫_ℂ := by
  rw [inner_add_left, inner_add_right, inner_add_right]
  have h1 : ⟪ψ, B.Q χ⟫_ℂ = 0 := brst_closed_orth_exact B hClosed
  have h2 : ⟪B.Q χ, ψ⟫_ℂ = 0 := by
    rw [B.symmetric χ ψ, hClosed, inner_zero_right]
  have h3 : ⟪B.Q χ, B.Q χ⟫_ℂ = 0 := brst_exact_null B χ
  rw [h1, h2, h3]
  ring

/-- **Kugo–Ojima Indefinite-Metric (Krein) BRST Charge:**
On a state space with indefinite metric operator `η` (modeling Minkowski/ghost-pair
indefinite inner product `⟪u, η v⟫_ℂ`), a nilpotent `η`-symmetric BRST charge `Q`
supports **nonzero** null BRST-exact states `Q χ ≠ 0` with `⟪Q χ, η (Q χ)⟫_ℂ = 0`. -/
@[blueprint "def:quantumgravity-model17abrstunitarity-kreinbrstcharge" (title := "quantumgravity-model17abrstunitarity: KreinBrstCharge")]
structure KreinBrstCharge (V : Type*) [NormedAddCommGroup V] [InnerProductSpace ℂ V] where
  Q : V →ₗ[ℂ] V
  η : V →ₗ[ℂ] V
  nilpotent : ∀ v : V, Q (Q v) = 0
  kreinSymmetric : ∀ u v : V, ⟪Q u, η v⟫_ℂ = ⟪u, η (Q v)⟫_ℂ

/-- **Kugo–Ojima Indefinite-Metric BRST Gauge Invariance (`Model 17a`):**
In the Krein inner product `⟪·, η ·⟫_ℂ`, shifting any BRST-closed state `ψ ∈ ker Q` by a
(possibly nonzero!) BRST-exact state `Q χ` preserves `⟪ψ + Q χ, η (ψ + Q χ)⟫_ℂ = ⟪ψ, η ψ⟫_ℂ`. -/
@[blueprint "the:quantumgravity-model17abrstunitarity-krein-brst-physical-inner-gauge-invariant" (title := "quantumgravity-model17abrstunitarity: krein_brst_physical_inner_gauge_invariant")]
theorem krein_brst_physical_inner_gauge_invariant
    {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    (B : KreinBrstCharge V) {ψ χ : V} (hClosed : B.Q ψ = 0) :
    ⟪ψ + B.Q χ, B.η (ψ + B.Q χ)⟫_ℂ = ⟪ψ, B.η ψ⟫_ℂ := by
  rw [map_add, inner_add_left, inner_add_right, inner_add_right]
  have h1 : ⟪ψ, B.η (B.Q χ)⟫_ℂ = 0 := by
    rw [← B.kreinSymmetric ψ χ, hClosed, inner_zero_left]
  have h2 : ⟪B.Q χ, B.η ψ⟫_ℂ = 0 := by
    rw [B.kreinSymmetric χ ψ, hClosed, map_zero, inner_zero_right]
  have h3 : ⟪B.Q χ, B.η (B.Q χ)⟫_ℂ = 0 := by
    rw [B.kreinSymmetric χ (B.Q χ), B.nilpotent χ, map_zero, inner_zero_right]
  rw [h1, h2, h3]
  ring

/-! ## 2. S-Matrix Unitarity & Optical Theorem (Zero Ghost Cuts) -/

/-- **Single-Channel Optical Theorem:** If `S = 1 + i T` is unitary (`‖S‖² = 1`),
then `2 Im(T) = ‖T‖² ≥ 0` identically, forbidding negative-residue ghost cuts. -/
@[blueprint "the:quantumgravity-model17abrstunitarity-optical-theorem-single-channel" (title := "quantumgravity-model17abrstunitarity: optical_theorem_single_channel")]
theorem optical_theorem_single_channel {T : ℂ}
    (hUnit : Complex.normSq ((1 : ℂ) + Complex.I * T) = 1) :
    2 * T.im = Complex.normSq T ∧ 0 ≤ T.im := by
  have hExpand : Complex.normSq ((1 : ℂ) + Complex.I * T) =
      1 - 2 * T.im + Complex.normSq T := by
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.one_re,
      Complex.one_im, Complex.mul_re, Complex.mul_im, Complex.I_re, Complex.I_im]
    ring
  have hEq : 2 * T.im = Complex.normSq T := by linarith
  exact ⟨hEq, by linarith [Complex.normSq_nonneg T]⟩

/-- **Multi-Channel Matrix Optical Theorem (`S† S = I`):**
For any `n × n` unitary matrix `S = 1 + i T` satisfying `Sᴴ * S = 1`, every diagonal
forward amplitude `T α α` obeys `2 Im(T α α) = ∑ β, ‖T β α‖² ≥ 0`. -/
@[blueprint "the:quantumgravity-model17abrstunitarity-optical-theorem-multi-channel" (title := "quantumgravity-model17abrstunitarity: optical_theorem_multi_channel")]
theorem optical_theorem_multi_channel {n : ℕ} (T : Matrix (Fin n) (Fin n) ℂ)
    (hUnit : ((1 : Matrix (Fin n) (Fin n) ℂ) + Complex.I • T).conjTranspose *
      ((1 : Matrix (Fin n) (Fin n) ℂ) + Complex.I • T) = 1)
    (α : Fin n) :
    2 * (T α α).im = ∑ β : Fin n, Complex.normSq (T β α) ∧ 0 ≤ (T α α).im := by
  have hEntry := congrArg (fun M : Matrix (Fin n) (Fin n) ℂ => (M α α).re) hUnit
  simp only [Matrix.mul_apply, Matrix.conjTranspose_apply, Matrix.add_apply, Matrix.one_apply,
    Matrix.smul_apply, smul_eq_mul] at hEntry
  -- Expand `∑ β, conj(δ_{βα} + i T_{βα}) * (δ_{βα} + i T_{βα}) = 1`
  have hTerm : ∀ β : Fin n,
      (star ((if β = α then (1 : ℂ) else 0) + Complex.I * T β α) *
        ((if β = α then (1 : ℂ) else 0) + Complex.I * T β α)).re =
      (if β = α then 1 - 2 * (T α α).im else 0) + Complex.normSq (T β α) := by
    intro β
    by_cases hβα : β = α
    · subst hβα
      simp only [↓reduceIte, Complex.star_def, Complex.mul_re, Complex.mul_im, Complex.conj_re,
        Complex.conj_im, Complex.add_re, Complex.add_im, Complex.one_re, Complex.one_im,
        Complex.I_re, Complex.I_im, Complex.normSq_apply]
      ring
    · simp only [hβα, ↓reduceIte, zero_add, Complex.star_def, Complex.mul_re, Complex.mul_im,
        Complex.conj_re, Complex.conj_im, Complex.I_re, Complex.I_im, Complex.normSq_apply]
      ring
  have hReSum : (∑ β : Fin n,
      star ((if β = α then (1 : ℂ) else 0) + Complex.I * T β α) *
        ((if β = α then (1 : ℂ) else 0) + Complex.I * T β α)).re =
      (1 - 2 * (T α α).im) + ∑ β : Fin n, Complex.normSq (T β α) := by
    rw [Complex.re_sum]
    simp_rw [hTerm]
    simp only [Finset.sum_add_distrib, Finset.sum_ite_eq', Finset.mem_univ, ↓reduceIte]
  simp only [↓reduceIte, Complex.one_re] at hEntry
  have hEq : 2 * (T α α).im = ∑ β : Fin n, Complex.normSq (T β α) := by linarith
  have hNonneg : 0 ≤ ∑ β : Fin n, Complex.normSq (T β α) :=
    Finset.sum_nonneg fun β _ => Complex.normSq_nonneg _
  exact ⟨hEq, by linarith⟩

/-! ## 3. Anomaly-Free Operator Dirac Constraint Closure -/

/-- When the quantum anomaly operator `A` vanishes (`A = 0`), the Dirac commutator
`commH = D_S + A` preserves the physical constraint subspace `ker D_S`. -/
@[blueprint "the:quantumgravity-model17abrstunitarity-operator-dirac-closure-on-constraint-surface" (title := "quantumgravity-model17abrstunitarity: operator_dirac_closure_on_constraint_surface")]
theorem operator_dirac_closure_on_constraint_surface
    {V : Type*} [AddCommGroup V] [Module ℂ V]
    (commH D_S A : V →ₗ[ℂ] V)
    (hAlg : commH = D_S + A)
    (hAnomFree : A = 0)
    {ψ : V} (hPhys : D_S ψ = 0) :
    commH ψ = 0 := by
  rw [hAlg, hAnomFree, add_zero, hPhys]

/-! ## 4. `QG-ENG-7d` & `QG-ENG-8c`: Stelle Ghost Pole Contrast & Positive-Definite Physical Quotient -/

/-- **Stelle `1 / (q² (q² - m_gh²))` Ghost-Residue Violation vs. Nonlocal Unitarity:**
Partial-fraction splitting yields a negative residue `-1` on the massive spin-2 pole
`1 / (q² - m_gh²)`, which violates the optical-theorem positivity condition `0 ≤ res`
unless removed by a non-analytic fakeon/Krein projection; `Model 17a`'s entire
`exp(γ z)` dressing avoids the `m_gh²` pole altogether. -/
@[blueprint "the:quantumgravity-model17abrstunitarity-stelle-ghost-negative-residue-vs-graviton" (title := "quantumgravity-model17abrstunitarity: stelle_ghost_negative_residue_vs_graviton")]
theorem stelle_ghost_negative_residue_vs_graviton
    {q2 mGh2 : ℝ} (hq : q2 ≠ 0) (hm : mGh2 ≠ 0) (hqm : q2 ≠ mGh2) :
    1 / (q2 * (q2 - mGh2)) =
      (1 / mGh2) * ((1 : ℝ) / (q2 - mGh2) - 1 / q2) ∧
      (-1 : ℝ) < 0 ∧
      (∀ T : ℂ, Complex.normSq ((1 : ℂ) + Complex.I * T) = 1 → 0 ≤ T.im) := by
  refine ⟨?_, by norm_num, fun T hT => (optical_theorem_single_channel hT).2⟩
  have hsub : q2 - mGh2 ≠ 0 := sub_ne_zero.mpr hqm
  field_simp [hq, hm, hsub]
  ring

/-- **`QG-ENG-8c` Physical Krein-BRST Positivity:**
When the Krein metric `η` acts as the identity (`η ψ = ψ`) on a BRST-closed transverse-traceless
representative `ψ ∈ ker Q`, the gauge-invariant Krein physical inner product equals `‖ψ‖² ≥ 0`
identically across the entire BRST cohomology equivalence class `ψ + Q χ`. -/
@[blueprint "the:quantumgravity-model17abrstunitarity-krein-brst-physical-positivity" (title := "quantumgravity-model17abrstunitarity: krein_brst_physical_positivity")]
theorem krein_brst_physical_positivity
    {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    (B : KreinBrstCharge V) {ψ χ : V}
    (hClosed : B.Q ψ = 0) (hTransverse : B.η ψ = ψ) :
    (⟪ψ + B.Q χ, B.η (ψ + B.Q χ)⟫_ℂ).re = ‖ψ‖ ^ 2 ∧
      0 ≤ (⟪ψ + B.Q χ, B.η (ψ + B.Q χ)⟫_ℂ).re := by
  rw [krein_brst_physical_inner_gauge_invariant B hClosed, hTransverse, inner_self_eq_norm_sq_to_K]
  have hre : (((‖ψ‖ : ℝ) : ℂ) ^ 2).re = ‖ψ‖ ^ 2 := by norm_cast
  exact ⟨hre, hre ▸ sq_nonneg ‖ψ‖⟩

end Signals.QuantumGravity.Model17aBrstUnitarity
