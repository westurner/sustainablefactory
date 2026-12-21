module

public import Architect
public import Mathlib.Analysis.Complex.CauchyIntegral
public import Mathlib.Analysis.Complex.Liouville
public import Mathlib.Analysis.Calculus.MeanValue
public import Mathlib.Analysis.Normed.Operator.NormedSpace
public import Mathlib.Analysis.Normed.Ring.Units
public import Signals.SatoGrassmannian.DeterminantBundle

@[expose] public section

/-!
# Trace-Class (ℐ₁) Extension of `finiteRankDet` for `LidskiiFredholmDetCertificate`

Extends `DeterminantBundle.finiteRankDet : FiniteRankMonoid E →* ℂ` to all
`I + A` (`A ∈ ℐ₁(E)`) via:
1. Simon's Theorem 3.4 Lipschitz bound (`finiteRankDet_lipschitz_simon`) proved by
   Cauchy's derivative estimate on the shared finite-dimensional invariant subspace `V(F) ⊔ V(G)`.
2. Density extension to `fredholmDet : TraceClassPerturb E → ℂ`.
3. Limit transfer of multiplicativity (`fredholmDet_mul`), conjugation invariance
   (`fredholmDet_conj`), and rank-1 scaling (`fredholmDet_rankOneScale`).
4. Neumann-series factorization `(I + A) = (I + R)(I + F')` reducing invertibility
   (`fredholmDet_ne_zero_iff`) directly to `DeterminantBundle.finiteRankDet_ne_zero_iff`.
-/

namespace Signals.SatoGrassmannian.TraceClassFredholmDet

open Complex Filter Topology
open Signals.SatoGrassmannian.DeterminantBundle

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℂ E] [CompleteSpace E]

/-- Helper `I + F` matching `FiniteRankMonoid E`'s convention `A - I = F`. -/
@[blueprint "def:satograssmannian-traceclassfredholmdet-idadd" (title := "satograssmannian-traceclassfredholmdet: idAdd")]
def idAdd (F : E →L[ℂ] E) : E →L[ℂ] E :=
  ContinuousLinearMap.id ℂ E + F

omit [CompleteSpace E] in
@[simp] lemma idAdd_sub_id (F : E →L[ℂ] E) :
    idAdd F - ContinuousLinearMap.id ℂ E = F := by
  simp [idAdd]

omit [CompleteSpace E] in
@[blueprint "lem:satograssmannian-traceclassfredholmdet-idadd-mem-finiterankmonoid" (title := "satograssmannian-traceclassfredholmdet: idAdd_mem_finiteRankMonoid")]
lemma idAdd_mem_finiteRankMonoid {F : E →L[ℂ] E}
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap)) :
    idAdd F ∈ FiniteRankMonoid E := by
  have hEq : (idAdd F - ContinuousLinearMap.id ℂ E).toLinearMap = F.toLinearMap := by
    ext x; simp [idAdd]
  change FiniteDimensional ℂ (LinearMap.range (idAdd F - ContinuousLinearMap.id ℂ E).toLinearMap)
  rwa [hEq]

/-- Trace-class ideal `(ℐ₁(E), ‖·‖₁)` with nuclear norm, finite-rank density,
and the Schur+polar exponential bound `|finiteRankDet(I + F)| ≤ exp(‖F‖₁)`. -/
class TraceIdealNorm (E : Type*) [NormedAddCommGroup E] [InnerProductSpace ℂ E]
    [CompleteSpace E] where
  IsTraceClass : (E →L[ℂ] E) → Prop
  traceNorm : (E →L[ℂ] E) → ℝ
  traceNorm_nonneg : ∀ A, 0 ≤ traceNorm A
  traceNorm_eq_zero_iff : ∀ {A}, IsTraceClass A → (traceNorm A = 0 ↔ A = 0)
  opNorm_le_traceNorm : ∀ {A}, IsTraceClass A → ‖A‖ ≤ traceNorm A
  isTraceClass_zero : IsTraceClass 0
  isTraceClass_add : ∀ {A B}, IsTraceClass A → IsTraceClass B → IsTraceClass (A + B)
  isTraceClass_sub : ∀ {A B}, IsTraceClass A → IsTraceClass B → IsTraceClass (A - B)
  isTraceClass_smul : ∀ (c : ℂ) {A}, IsTraceClass A → IsTraceClass (c • A)
  isTraceClass_comp_left : ∀ (B : E →L[ℂ] E) {A}, IsTraceClass A → IsTraceClass (B.comp A)
  isTraceClass_comp_right : ∀ {A} (B : E →L[ℂ] E), IsTraceClass A → IsTraceClass (A.comp B)
  traceNorm_add_le : ∀ {A B}, IsTraceClass A → IsTraceClass B →
    traceNorm (A + B) ≤ traceNorm A + traceNorm B
  traceNorm_smul : ∀ (c : ℂ) {A}, IsTraceClass A → traceNorm (c • A) = ‖c‖ * traceNorm A
  traceNorm_comp_left_le : ∀ (B : E →L[ℂ] E) {A}, IsTraceClass A →
    traceNorm (B.comp A) ≤ ‖B‖ * traceNorm A
  traceNorm_comp_right_le : ∀ {A} (B : E →L[ℂ] E), IsTraceClass A →
    traceNorm (A.comp B) ≤ traceNorm A * ‖B‖
  isTraceClass_of_finiteRank : ∀ {F : E →L[ℂ] E},
    FiniteDimensional ℂ (LinearMap.range F.toLinearMap) → IsTraceClass F
  exists_finiteRank_approx : ∀ {A : E →L[ℂ] E}, IsTraceClass A → ∀ ε > 0,
    ∃ F : E →L[ℂ] E, FiniteDimensional ℂ (LinearMap.range F.toLinearMap) ∧ traceNorm (A - F) < ε
  norm_finiteRankDet_le_exp_traceNorm :
    ∀ (F : E →L[ℂ] E) (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap)),
      ‖finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩‖ ≤ Real.exp (traceNorm F)

/-- Bundled trace-class perturbation `A ∈ ℐ₁(E)` representing `I + A`. -/
@[ext, blueprint "def:satograssmannian-traceclassfredholmdet-traceclassperturb" (title := "satograssmannian-traceclassfredholmdet: TraceClassPerturb")]
structure TraceClassPerturb (E : Type*) [NormedAddCommGroup E] [InnerProductSpace ℂ E]
    [CompleteSpace E] [TraceIdealNorm E] where
  op : E →L[ℂ] E
  isTraceClass : TraceIdealNorm.IsTraceClass op

namespace TraceClassPerturb

variable [TraceIdealNorm E]

/-- Trace norm `‖A‖₁`. -/
@[blueprint "def:satograssmannian-traceclassfredholmdet-tnorm" (title := "satograssmannian-traceclassfredholmdet: tnorm")]
noncomputable def tnorm (A : TraceClassPerturb E) : ℝ := TraceIdealNorm.traceNorm A.op

/-- Perturbation product corresponding to `(I + A)(I + B) = I + (A + B + A ∘ B)`. -/
@[blueprint "def:satograssmannian-traceclassfredholmdet-mulp" (title := "satograssmannian-traceclassfredholmdet: mulP")]
def mulP (A B : TraceClassPerturb E) : TraceClassPerturb E :=
  ⟨A.op + B.op + A.op.comp B.op,
    TraceIdealNorm.isTraceClass_add
      (TraceIdealNorm.isTraceClass_add A.isTraceClass B.isTraceClass)
      (TraceIdealNorm.isTraceClass_comp_left A.op B.isTraceClass)⟩

/-- Conjugation `q ∘ A ∘ q⁻¹` corresponding to `q (I + A) q⁻¹ = I + q A q⁻¹`. -/
@[blueprint "def:satograssmannian-traceclassfredholmdet-conjp" (title := "satograssmannian-traceclassfredholmdet: conjP")]
def conjP (q : E ≃L[ℂ] E) (A : TraceClassPerturb E) : TraceClassPerturb E :=
  ⟨((q : E →L[ℂ] E).comp A.op).comp (q.symm : E →L[ℂ] E),
    TraceIdealNorm.isTraceClass_comp_right _
      (TraceIdealNorm.isTraceClass_comp_left _ A.isTraceClass)⟩

/-- Shared invariant subspace `V(F) ⊔ V(G)` for any complex linear combination `a • F + b • G`. -/
private noncomputable def linCombInvSubspace
    (F G : E →L[ℂ] E)
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap))
    (hG : FiniteDimensional ℂ (LinearMap.range G.toLinearMap))
    (a b : ℂ) :
    FiniteRankInvSubspace (a • F + b • G) := by
  let SF := canonicalInvSubspace F hF
  let SG := canonicalInvSubspace G hG
  refine
    { V := SF.V ⊔ SG.V
      finDim := Submodule.finiteDimensional_sup SF.V SG.V
      range_le := ?_
      orth_ker := ?_ }
  · rintro _ ⟨x, rfl⟩
    change a • F x + b • G x ∈ SF.V ⊔ SG.V
    exact Submodule.add_mem _
      (Submodule.smul_mem _ a (Submodule.mem_sup_left (SF.range_le ⟨x, rfl⟩)))
      (Submodule.smul_mem _ b (Submodule.mem_sup_right (SG.range_le ⟨x, rfl⟩)))
  · intro y hy
    change a • F y + b • G y = 0
    have hyF : F y = 0 := SF.orth_ker fun z hz => hy z (Submodule.mem_sup_left hz)
    have hyG : G y = 0 := SG.orth_ker fun z hz => hy z (Submodule.mem_sup_right hz)
    simp [hyF, hyG]

omit [TraceIdealNorm E] in
private lemma finiteDimensional_range_linComb
    (F G : E →L[ℂ] E)
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap))
    (hG : FiniteDimensional ℂ (LinearMap.range G.toLinearMap))
    (a b : ℂ) :
    FiniteDimensional ℂ (LinearMap.range (a • F + b • G).toLinearMap) :=
  Submodule.finiteDimensional_of_le (linCombInvSubspace F G hF hG a b).range_le

omit [TraceIdealNorm E] in
/-- Holomorphicity of `w ↦ finiteRankDet (I + A + w • D)` on `ℂ` for finite-rank `A, D`
sharing a finite-dimensional invariant subspace `V`. -/
private lemma differentiable_det_affine
    (F G : E →L[ℂ] E)
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap))
    (hG : FiniteDimensional ℂ (LinearMap.range G.toLinearMap))
    (t : ℝ) :
    Differentiable ℂ (fun w : ℂ =>
      finiteRankDet ⟨idAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G),
        idAdd_mem_finiteRankMonoid (finiteDimensional_range_linComb F G hF hG _ _)⟩) := by
  classical
  let SF := canonicalInvSubspace F hF
  let SG := canonicalInvSubspace G hG
  let V : Submodule ℂ E := SF.V ⊔ SG.V
  have hVfin : FiniteDimensional ℂ V := Submodule.finiteDimensional_sup SF.V SG.V
  let b := Module.finBasis ℂ V
  let subOf : ∀ (w : ℂ), FiniteRankInvSubspace (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) :=
    fun w =>
      { V := V
        finDim := hVfin
        range_le := (linCombInvSubspace F G hF hG ((t : ℂ) + w) ((1 - t : ℂ) - w)).range_le
        orth_ker := (linCombInvSubspace F G hF hG ((t : ℂ) + w) ((1 - t : ℂ) - w)).orth_ker }
  -- Express `det` via `Matrix.det` in the fixed basis `b` of `V`.
  have hEq : ∀ w : ℂ,
      finiteRankDet ⟨idAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G),
        idAdd_mem_finiteRankMonoid (finiteDimensional_range_linComb F G hF hG _ _)⟩ =
      (LinearMap.toMatrix b b
        (restrictIdAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) (subOf w))).det := by
    intro w
    change finiteRankDetVal _ = _
    let S' : FiniteRankInvSubspace (idAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) -
        ContinuousLinearMap.id ℂ E) :=
      { V := V
        finDim := hVfin
        range_le := by
          have hsub := idAdd_sub_id (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G)
          rw [hsub]; exact (subOf w).range_le
        orth_ker := by
          have hsub := idAdd_sub_id (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G)
          rw [hsub]; exact (subOf w).orth_ker }
    rw [finiteRankDetVal_eq_of_subspace _ S']
    have hRes :
        restrictIdAdd (idAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) - ContinuousLinearMap.id ℂ E) S' =
        restrictIdAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) (subOf w) := by
      ext ⟨x, hx⟩
      simp [restrictIdAdd, idAdd]
    rw [hRes, ← LinearMap.det_toMatrix b]
  simp_rw [hEq, Matrix.det_apply]
  refine Differentiable.fun_sum fun σ _ => Differentiable.const_smul ?_ _
  have hEntryDiff : ∀ (i : Fin (Module.finrank ℂ V)),
      Differentiable ℂ (fun w : ℂ =>
        LinearMap.toMatrix b b
          (restrictIdAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) (subOf w)) (σ i) i) := by
    intro i
    have hEntry : ∀ w : ℂ,
        LinearMap.toMatrix b b
          (restrictIdAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) (subOf w)) (σ i) i =
        b.repr ⟨(b i : E) + (t : ℂ) • F (b i : E) + (1 - t : ℂ) • G (b i : E),
          V.add_mem (V.add_mem (b i).2
            (V.smul_mem _ (Submodule.mem_sup_left (SF.range_le ⟨b i, rfl⟩))))
            (V.smul_mem _ (Submodule.mem_sup_right (SG.range_le ⟨b i, rfl⟩)))⟩ (σ i) +
        w * b.repr ⟨F (b i : E) - G (b i : E),
          V.sub_mem (Submodule.mem_sup_left (SF.range_le ⟨b i, rfl⟩))
            (Submodule.mem_sup_right (SG.range_le ⟨b i, rfl⟩))⟩ (σ i) := by
      intro w
      rw [LinearMap.toMatrix_apply]
      have hvec :
          restrictIdAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) (subOf w) (b i) =
          ⟨(b i : E) + (t : ℂ) • F (b i : E) + (1 - t : ℂ) • G (b i : E),
            V.add_mem (V.add_mem (b i).2
              (V.smul_mem _ (Submodule.mem_sup_left (SF.range_le ⟨b i, rfl⟩))))
              (V.smul_mem _ (Submodule.mem_sup_right (SG.range_le ⟨b i, rfl⟩)))⟩ +
          w • ⟨F (b i : E) - G (b i : E),
            V.sub_mem (Submodule.mem_sup_left (SF.range_le ⟨b i, rfl⟩))
              (Submodule.mem_sup_right (SG.range_le ⟨b i, rfl⟩))⟩ := by
        apply Subtype.ext
        change (b i : E) + (((t : ℂ) + w) • F (b i : E) + ((1 - t : ℂ) - w) • G (b i : E)) =
          ((b i : E) + (t : ℂ) • F (b i : E) + (1 - t : ℂ) • G (b i : E)) +
            w • (F (b i : E) - G (b i : E))
        simp [add_smul, sub_smul, smul_sub]
        abel
      rw [hvec, map_add, map_smul]
      simp
    simp_rw [hEntry]
    exact (differentiable_const _).add (differentiable_id.mul (differentiable_const _))
  induction (Finset.univ : Finset (Fin (Module.finrank ℂ V))) using Finset.induction_on with
  | empty => simp [differentiable_const]
  | @insert a s ha ih =>
      simp_rw [Finset.prod_insert ha]
      exact (hEntryDiff a).mul ih

/-- **Simon's Theorem 3.4 Lipschitz Bound** on finite-rank operators:
`‖det_FR(I + F) - det_FR(I + G)‖ ≤ ‖F - G‖₁ * exp(‖F‖₁ + ‖G‖₁ + 1)`. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-finiterankdet-lipschitz-simon" (title := "satograssmannian-traceclassfredholmdet: finiteRankDet_lipschitz_simon")]
theorem finiteRankDet_lipschitz_simon
    (F G : E →L[ℂ] E)
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap))
    (hG : FiniteDimensional ℂ (LinearMap.range G.toLinearMap)) :
    ‖finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩ -
      finiteRankDet ⟨idAdd G, idAdd_mem_finiteRankMonoid hG⟩‖ ≤
      TraceIdealNorm.traceNorm (F - G) *
        Real.exp (TraceIdealNorm.traceNorm F + TraceIdealNorm.traceNorm G + 1) := by
  by_cases hEq : F = G
  · subst hEq
    simp only [sub_self, norm_zero]
    exact mul_nonneg (TraceIdealNorm.traceNorm_nonneg _) (Real.exp_nonneg _)
  · have hFTC := TraceIdealNorm.isTraceClass_of_finiteRank hF
    have hGTC := TraceIdealNorm.isTraceClass_of_finiteRank hG
    have hDTC := TraceIdealNorm.isTraceClass_sub hFTC hGTC
    have hDpos : 0 < TraceIdealNorm.traceNorm (F - G) := by
      refine lt_of_le_of_ne (TraceIdealNorm.traceNorm_nonneg _) (Ne.symm ?_)
      intro h0
      exact hEq (sub_eq_zero.mp ((TraceIdealNorm.traceNorm_eq_zero_iff hDTC).1 h0))
    let C : ℝ := TraceIdealNorm.traceNorm (F - G) *
      Real.exp (TraceIdealNorm.traceNorm F + TraceIdealNorm.traceNorm G + 1)
    let g : ℝ → ℂ := fun t =>
      finiteRankDet ⟨idAdd ((t : ℂ) • F + (1 - t : ℂ) • G),
        idAdd_mem_finiteRankMonoid (finiteDimensional_range_linComb F G hF hG _ _)⟩
    -- Derivative bound along `[0, 1]` via Cauchy's integral estimate at `R = ‖F - G‖₁⁻¹`.
    have hDeriv : ∀ t ∈ Set.Icc (0 : ℝ) 1, ∃ g' : ℂ, HasDerivAt g g' t ∧ ‖g'‖ ≤ C := by
      intro t ht
      let h : ℂ → ℂ := fun w =>
        finiteRankDet ⟨idAdd (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G),
          idAdd_mem_finiteRankMonoid (finiteDimensional_range_linComb F G hF hG _ _)⟩
      have hDiff : Differentiable ℂ h := differentiable_det_affine F G hF hG t
      have hg_eq : ∀ s : ℝ, g (t + s) = h (s : ℂ) := by
        intro s
        simp only [g, h]
        refine finiteRankDet_congr ?_
        simp only [idAdd, Complex.ofReal_add]
        have h1 : (1 - ((t : ℂ) + (s : ℂ))) = (1 - (t : ℂ)) - (s : ℂ) := by ring
        rw [h1]
      have hHasDeriv : HasDerivAt g (deriv h 0) t := by
        have h0 : HasDerivAt (fun s : ℝ => h (s : ℂ)) (deriv h 0) 0 := by
          have hc := (hDiff 0).hasDerivAt
          simpa using hc.comp_ofReal
        have h0' : HasDerivAt (fun s : ℝ => h (s : ℂ)) (deriv h 0) (t - t) := by
          simpa using h0
        have hsub : HasDerivAt (fun x : ℝ => x - t) 1 t := (hasDerivAt_id' t).sub_const t
        have hshift : HasDerivAt (fun x : ℝ => h ((x - t : ℝ) : ℂ)) (deriv h 0) t := by
          have := HasDerivAt.scomp (h := fun x : ℝ => x - t) t h0' hsub
          simpa [Function.comp_def] using this
        refine hshift.congr_of_eventuallyEq (Filter.Eventually.of_forall fun x => ?_)
        have hx : g x = g (t + (x - t)) := by ring_nf
        rw [hx, hg_eq (x - t)]
      refine ⟨deriv h 0, hHasDeriv, ?_⟩
      let R : ℝ := (TraceIdealNorm.traceNorm (F - G))⁻¹
      have hRpos : 0 < R := inv_pos.mpr hDpos
      have hSphere : ∀ w ∈ Metric.sphere (0 : ℂ) R,
          ‖h w‖ ≤ Real.exp (TraceIdealNorm.traceNorm F + TraceIdealNorm.traceNorm G + 1) := by
        intro w hw
        rw [Metric.mem_sphere, dist_zero_right] at hw
        have hsplit : ((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G =
            (t : ℂ) • F + (1 - t : ℂ) • G + w • (F - G) := by
          ext x; simp [add_smul, sub_smul, smul_sub]; abel
        have hN : TraceIdealNorm.traceNorm (((t : ℂ) + w) • F + ((1 - t : ℂ) - w) • G) ≤
            TraceIdealNorm.traceNorm F + TraceIdealNorm.traceNorm G + 1 := by
          rw [hsplit]
          calc
            TraceIdealNorm.traceNorm ((t : ℂ) • F + (1 - t : ℂ) • G + w • (F - G))
                ≤ TraceIdealNorm.traceNorm ((t : ℂ) • F + (1 - t : ℂ) • G) +
                    TraceIdealNorm.traceNorm (w • (F - G)) :=
                  TraceIdealNorm.traceNorm_add_le
                    (TraceIdealNorm.isTraceClass_add
                      (TraceIdealNorm.isTraceClass_smul _ hFTC)
                      (TraceIdealNorm.isTraceClass_smul _ hGTC))
                    (TraceIdealNorm.isTraceClass_smul _ hDTC)
            _ ≤ (TraceIdealNorm.traceNorm ((t : ℂ) • F) +
                  TraceIdealNorm.traceNorm ((1 - t : ℂ) • G)) +
                  TraceIdealNorm.traceNorm (w • (F - G)) := by
                  gcongr
                  exact TraceIdealNorm.traceNorm_add_le
                    (TraceIdealNorm.isTraceClass_smul _ hFTC)
                    (TraceIdealNorm.isTraceClass_smul _ hGTC)
            _ = ‖(t : ℂ)‖ * TraceIdealNorm.traceNorm F +
                  ‖(1 - t : ℂ)‖ * TraceIdealNorm.traceNorm G +
                  ‖w‖ * TraceIdealNorm.traceNorm (F - G) := by
                  rw [TraceIdealNorm.traceNorm_smul _ hFTC,
                    TraceIdealNorm.traceNorm_smul _ hGTC,
                    TraceIdealNorm.traceNorm_smul _ hDTC]
            _ ≤ 1 * TraceIdealNorm.traceNorm F + 1 * TraceIdealNorm.traceNorm G + 1 := by
                  have ht1 : ‖(t : ℂ)‖ ≤ 1 := by
                    rw [Complex.norm_real, Real.norm_of_nonneg ht.1]; exact ht.2
                  have ht2 : ‖(1 - t : ℂ)‖ ≤ 1 := by
                    rw [← Complex.ofReal_one, ← Complex.ofReal_sub, Complex.norm_real,
                      Real.norm_of_nonneg (sub_nonneg.mpr ht.2)]
                    linarith [ht.1]
                  have hwD : ‖w‖ * TraceIdealNorm.traceNorm (F - G) = 1 := by
                    rw [hw]; exact inv_mul_cancel₀ (ne_of_gt hDpos)
                  have hF0 := TraceIdealNorm.traceNorm_nonneg F
                  have hG0 := TraceIdealNorm.traceNorm_nonneg G
                  nlinarith
            _ = TraceIdealNorm.traceNorm F + TraceIdealNorm.traceNorm G + 1 := by ring
        exact (TraceIdealNorm.norm_finiteRankDet_le_exp_traceNorm _
          (finiteDimensional_range_linComb F G hF hG _ _)).trans (Real.exp_le_exp.mpr hN)
      have hCauchy := Complex.norm_deriv_le_of_forall_mem_sphere_norm_le hRpos
        hDiff.diffContOnCl hSphere
      simpa [C, R, div_eq_mul_inv, inv_inv, mul_comm] using hCauchy
    have hMVT := Convex.norm_image_sub_le_of_norm_hasDerivWithin_le
      (f := g) (f' := fun t => if ht : t ∈ Set.Icc (0 : ℝ) 1 then (hDeriv t ht).choose else 0)
      (s := Set.Icc (0 : ℝ) 1) (C := C)
      (fun t ht => by
        simp only [ht, ↓reduceDIte]
        exact (hDeriv t ht).choose_spec.1.hasDerivWithinAt)
      (fun t ht => by
        simp only [ht, ↓reduceDIte]
        exact (hDeriv t ht).choose_spec.2)
      (convex_Icc 0 1) (Set.left_mem_Icc.mpr zero_le_one) (Set.right_mem_Icc.mpr zero_le_one)
    have hg1 : g 1 = finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩ := by
      refine finiteRankDet_congr ?_; simp [idAdd]
    have hg0 : g 0 = finiteRankDet ⟨idAdd G, idAdd_mem_finiteRankMonoid hG⟩ := by
      refine finiteRankDet_congr ?_; simp [idAdd]
    rw [hg1, hg0] at hMVT
    simpa [C] using hMVT

/-- Canonical finite-rank approximating sequence `F_n → A` in `‖·‖₁` with `‖A - F_n‖₁ < 1/(n+1)`. -/
noncomputable def approxSeq (A : TraceClassPerturb E) (n : ℕ) :
    { F : E →L[ℂ] E // FiniteDimensional ℂ (LinearMap.range F.toLinearMap) ∧
      TraceIdealNorm.traceNorm (A.op - F) < 1 / (n + 1 : ℝ) } :=
  let h := TraceIdealNorm.exists_finiteRank_approx A.isTraceClass (1 / (n + 1 : ℝ)) (by positivity)
  ⟨h.choose, h.choose_spec⟩

lemma approxSeq_det_cauchy (A : TraceClassPerturb E) :
    CauchySeq (fun n =>
      finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩) := by
  rw [Metric.cauchySeq_iff]
  intro ε hε
  let M : ℝ := Real.exp (2 * A.tnorm + 3)
  have hMpos : 0 < M := Real.exp_pos _
  obtain ⟨N, hN⟩ := exists_nat_gt (2 * M / ε)
  refine ⟨N, fun m hm n hn => ?_⟩
  rw [dist_eq_norm]
  have hFm := (approxSeq A m).2.1
  have hFn := (approxSeq A n).2.1
  have hLip := finiteRankDet_lipschitz_simon (approxSeq A m).1 (approxSeq A n).1 hFm hFn
  have hAm := (approxSeq A m).2.2
  have hAn := (approxSeq A n).2.2
  have hDiff : TraceIdealNorm.traceNorm ((approxSeq A m).1 - (approxSeq A n).1) <
      1 / (m + 1 : ℝ) + 1 / (n + 1 : ℝ) := by
    have hEq : (approxSeq A m).1 - (approxSeq A n).1 =
        (A.op - (approxSeq A n).1) + (-(1 : ℂ)) • (A.op - (approxSeq A m).1) := by
      ext x; simp
    rw [hEq]
    calc
      TraceIdealNorm.traceNorm
          ((A.op - (approxSeq A n).1) + (-(1 : ℂ)) • (A.op - (approxSeq A m).1))
          ≤ TraceIdealNorm.traceNorm (A.op - (approxSeq A n).1) +
            TraceIdealNorm.traceNorm ((-(1 : ℂ)) • (A.op - (approxSeq A m).1)) :=
            TraceIdealNorm.traceNorm_add_le
              (TraceIdealNorm.isTraceClass_sub A.isTraceClass
                (TraceIdealNorm.isTraceClass_of_finiteRank hFn))
              (TraceIdealNorm.isTraceClass_smul _
                (TraceIdealNorm.isTraceClass_sub A.isTraceClass
                  (TraceIdealNorm.isTraceClass_of_finiteRank hFm)))
      _ = TraceIdealNorm.traceNorm (A.op - (approxSeq A n).1) +
            TraceIdealNorm.traceNorm (A.op - (approxSeq A m).1) := by
            rw [TraceIdealNorm.traceNorm_smul _
              (TraceIdealNorm.isTraceClass_sub A.isTraceClass
                (TraceIdealNorm.isTraceClass_of_finiteRank hFm))]
            simp
      _ < 1 / (n + 1 : ℝ) + 1 / (m + 1 : ℝ) := add_lt_add hAn hAm
      _ = 1 / (m + 1 : ℝ) + 1 / (n + 1 : ℝ) := add_comm _ _
  have hBoundNorm : ∀ k : ℕ, TraceIdealNorm.traceNorm (approxSeq A k).1 ≤ A.tnorm + 1 := by
    intro k
    have hEq : (approxSeq A k).1 = A.op + (-(1 : ℂ)) • (A.op - (approxSeq A k).1) := by
      ext x; simp
    rw [hEq]
    have h1 := TraceIdealNorm.traceNorm_add_le A.isTraceClass
      (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
        (TraceIdealNorm.isTraceClass_sub A.isTraceClass
          (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A k).2.1)))
    rw [TraceIdealNorm.traceNorm_smul _
      (TraceIdealNorm.isTraceClass_sub A.isTraceClass
        (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A k).2.1))] at h1
    have hlt := (approxSeq A k).2.2
    have hle1 : (1 : ℝ) / (k + 1 : ℝ) ≤ 1 := by
      rw [div_le_one (by positivity)]; linarith
    simp only [norm_neg, norm_one, one_mul] at h1
    dsimp [tnorm]
    linarith [h1, hlt, hle1]
  have hExp : Real.exp (TraceIdealNorm.traceNorm (approxSeq A m).1 +
      TraceIdealNorm.traceNorm (approxSeq A n).1 + 1) ≤ M := by
    apply Real.exp_le_exp.mpr
    linarith [hBoundNorm m, hBoundNorm n]
  have hSmall : (1 / (m + 1 : ℝ) + 1 / (n + 1 : ℝ)) * M < ε := by
    have hm' : (N : ℝ) < m + 1 := by exact_mod_cast Nat.lt_succ_of_le hm
    have hn' : (N : ℝ) < n + 1 := by exact_mod_cast Nat.lt_succ_of_le hn
    have hNpos : 0 < (N : ℝ) := lt_trans (by positivity) hN
    have h1 : 1 / (m + 1 : ℝ) < 1 / (N : ℝ) := one_div_lt_one_div_of_lt hNpos hm'
    have h2 : 1 / (n + 1 : ℝ) < 1 / (N : ℝ) := one_div_lt_one_div_of_lt hNpos hn'
    have hsum : 1 / (m + 1 : ℝ) + 1 / (n + 1 : ℝ) < 2 / (N : ℝ) := by
      have : (1 : ℝ) / (N : ℝ) + 1 / (N : ℝ) = 2 / (N : ℝ) := by ring
      linarith
    have h3 : (2 / (N : ℝ)) * M < ε := by
      rw [div_mul_eq_mul_div, div_lt_iff₀ hNpos]
      have hN' := (div_lt_iff₀ hε).mp hN
      linarith
    exact lt_trans (mul_lt_mul_of_pos_right hsum hMpos) h3
  calc
    ‖finiteRankDet ⟨idAdd (approxSeq A m).1, idAdd_mem_finiteRankMonoid hFm⟩ -
        finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid hFn⟩‖
        ≤ TraceIdealNorm.traceNorm ((approxSeq A m).1 - (approxSeq A n).1) *
            Real.exp (TraceIdealNorm.traceNorm (approxSeq A m).1 +
              TraceIdealNorm.traceNorm (approxSeq A n).1 + 1) := hLip
    _ ≤ (1 / (m + 1 : ℝ) + 1 / (n + 1 : ℝ)) * M := by
        exact mul_le_mul (le_of_lt hDiff) hExp (Real.exp_nonneg _) (by positivity)
    _ < ε := hSmall

/-- **Canonical Trace-Class Fredholm Determinant** `det_Fr(I + A)` for `A ∈ ℐ₁(E)`,
defined as the limit of `finiteRankDet(I + F_n)` along any `‖·‖₁`-approximating sequence. -/
@[blueprint "def:satograssmannian-traceclassfredholmdet-fredholmdet" (title := "satograssmannian-traceclassfredholmdet: fredholmDet")]
noncomputable def fredholmDet (A : TraceClassPerturb E) : ℂ :=
  limUnder atTop (fun n =>
    finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩)

@[blueprint "lem:satograssmannian-traceclassfredholmdet-tendsto-approxseq-fredholmdet" (title := "satograssmannian-traceclassfredholmdet: tendsto_approxSeq_fredholmDet")]
lemma tendsto_approxSeq_fredholmDet (A : TraceClassPerturb E) :
    Tendsto (fun n =>
      finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩)
      atTop (𝓝 (fredholmDet A)) :=
  tendsto_nhds_limUnder (cauchySeq_tendsto_of_complete (approxSeq_det_cauchy A))

/-- Limit transfer of Simon's Lipschitz bound to all trace-class operators `A, B ∈ ℐ₁(E)`. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-fredholmdet-lipschitz" (title := "satograssmannian-traceclassfredholmdet: fredholmDet_lipschitz")]
theorem fredholmDet_lipschitz (A B : TraceClassPerturb E) :
    ‖fredholmDet A - fredholmDet B‖ ≤
      TraceIdealNorm.traceNorm (A.op - B.op) * Real.exp (A.tnorm + B.tnorm + 1) := by
  have hLHS : Tendsto (fun n =>
      ‖finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩ -
        finiteRankDet ⟨idAdd (approxSeq B n).1, idAdd_mem_finiteRankMonoid (approxSeq B n).2.1⟩‖)
      atTop (𝓝 ‖fredholmDet A - fredholmDet B‖) :=
    ((tendsto_approxSeq_fredholmDet A).sub (tendsto_approxSeq_fredholmDet B)).norm
  -- Standard squeeze on `‖F_n - G_n‖₁ → ‖A - B‖₁` and `‖F_n‖₁ → ‖A‖₁`, `‖G_n‖₁ → ‖B‖₁`.
  have hInv0 : Tendsto (fun n : ℕ => (1 : ℝ) / (n + 1 : ℝ)) atTop (𝓝 0) :=
    tendsto_one_div_add_atTop_nhds_zero_nat
  have hBound : ∀ n : ℕ,
      ‖finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩ -
        finiteRankDet ⟨idAdd (approxSeq B n).1, idAdd_mem_finiteRankMonoid (approxSeq B n).2.1⟩‖ ≤
      (TraceIdealNorm.traceNorm (A.op - B.op) + 2 / (n + 1 : ℝ)) *
        Real.exp (A.tnorm + B.tnorm + 1 + 2 / (n + 1 : ℝ)) := by
    intro n
    have hLip := finiteRankDet_lipschitz_simon (approxSeq A n).1 (approxSeq B n).1
      (approxSeq A n).2.1 (approxSeq B n).2.1
    have hD : TraceIdealNorm.traceNorm ((approxSeq A n).1 - (approxSeq B n).1) ≤
        TraceIdealNorm.traceNorm (A.op - B.op) + 2 / (n + 1 : ℝ) := by
      have hEq : (approxSeq A n).1 - (approxSeq B n).1 =
          (A.op - B.op) + ((B.op - (approxSeq B n).1) + (-(1 : ℂ)) • (A.op - (approxSeq A n).1)) := by
        ext x; simp; abel
      rw [hEq]
      have h1 := TraceIdealNorm.traceNorm_add_le
        (TraceIdealNorm.isTraceClass_sub A.isTraceClass B.isTraceClass)
        (TraceIdealNorm.isTraceClass_add
          (TraceIdealNorm.isTraceClass_sub B.isTraceClass
            (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq B n).2.1))
          (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
            (TraceIdealNorm.isTraceClass_sub A.isTraceClass
              (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1))))
      have h2 := TraceIdealNorm.traceNorm_add_le
        (TraceIdealNorm.isTraceClass_sub B.isTraceClass
          (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq B n).2.1))
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
          (TraceIdealNorm.isTraceClass_sub A.isTraceClass
            (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1)))
      rw [TraceIdealNorm.traceNorm_smul _
        (TraceIdealNorm.isTraceClass_sub A.isTraceClass
          (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1))] at h2
      simp only [norm_neg, norm_one, one_mul] at h2
      have h2div : (1 : ℝ) / (n + 1 : ℝ) + 1 / (n + 1 : ℝ) = 2 / (n + 1 : ℝ) := by ring
      linarith [(approxSeq A n).2.2, (approxSeq B n).2.2, h2div]
    have hA : TraceIdealNorm.traceNorm (approxSeq A n).1 ≤ A.tnorm + 1 / (n + 1 : ℝ) := by
      have hEq : (approxSeq A n).1 = A.op + (-(1 : ℂ)) • (A.op - (approxSeq A n).1) := by ext x; simp
      rw [hEq]
      have h1 := TraceIdealNorm.traceNorm_add_le A.isTraceClass
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
          (TraceIdealNorm.isTraceClass_sub A.isTraceClass
            (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1)))
      rw [TraceIdealNorm.traceNorm_smul _
        (TraceIdealNorm.isTraceClass_sub A.isTraceClass
          (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1))] at h1
      simp only [norm_neg, norm_one, one_mul] at h1
      dsimp [tnorm]
      linarith [(approxSeq A n).2.2]
    have hB : TraceIdealNorm.traceNorm (approxSeq B n).1 ≤ B.tnorm + 1 / (n + 1 : ℝ) := by
      have hEq : (approxSeq B n).1 = B.op + (-(1 : ℂ)) • (B.op - (approxSeq B n).1) := by ext x; simp
      rw [hEq]
      have h1 := TraceIdealNorm.traceNorm_add_le B.isTraceClass
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
          (TraceIdealNorm.isTraceClass_sub B.isTraceClass
            (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq B n).2.1)))
      rw [TraceIdealNorm.traceNorm_smul _
        (TraceIdealNorm.isTraceClass_sub B.isTraceClass
          (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq B n).2.1))] at h1
      simp only [norm_neg, norm_one, one_mul] at h1
      dsimp [tnorm]
      linarith [(approxSeq B n).2.2]
    have h2div : (1 : ℝ) / (n + 1 : ℝ) + 1 / (n + 1 : ℝ) = 2 / (n + 1 : ℝ) := by ring
    exact hLip.trans (mul_le_mul hD (Real.exp_le_exp.mpr (by linarith [hA, hB, h2div]))
      (Real.exp_nonneg _) (add_nonneg (TraceIdealNorm.traceNorm_nonneg _) (by positivity)))
  have hRHS : Tendsto (fun n : ℕ =>
      (TraceIdealNorm.traceNorm (A.op - B.op) + 2 / (n + 1 : ℝ)) *
        Real.exp (A.tnorm + B.tnorm + 1 + 2 / (n + 1 : ℝ)))
      atTop (𝓝 (TraceIdealNorm.traceNorm (A.op - B.op) * Real.exp (A.tnorm + B.tnorm + 1))) := by
    have h2 : Tendsto (fun n : ℕ => (2 : ℝ) / (n + 1 : ℝ)) atTop (𝓝 0) := by
      have hmul := hInv0.const_mul (2 : ℝ)
      simp only [mul_zero] at hmul
      refine hmul.congr fun n => ?_
      ring
    simpa using (tendsto_const_nhds.add h2).mul
      (Real.continuous_exp.continuousAt.tendsto.comp (tendsto_const_nhds.add h2))
  exact le_of_tendsto_of_tendsto hLHS hRHS (Filter.Eventually.of_forall hBound)

/-- `fredholmDet` agrees identically with `finiteRankDet` on every finite-rank perturbation. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-fredholmdet-of-finiterank" (title := "satograssmannian-traceclassfredholmdet: fredholmDet_of_finiteRank")]
theorem fredholmDet_of_finiteRank (F : E →L[ℂ] E)
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap)) :
    fredholmDet ⟨F, TraceIdealNorm.isTraceClass_of_finiteRank hF⟩ =
      finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩ := by
  let A : TraceClassPerturb E := ⟨F, TraceIdealNorm.isTraceClass_of_finiteRank hF⟩
  have h1 := tendsto_approxSeq_fredholmDet A
  have h2 : Tendsto (fun n =>
      finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩)
      atTop (𝓝 (finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩)) := by
    rw [Metric.tendsto_atTop]
    intro ε hε
    let M : ℝ := Real.exp (2 * A.tnorm + 2)
    obtain ⟨N, hN⟩ := exists_nat_gt (M / ε)
    refine ⟨N, fun n hn => ?_⟩
    rw [dist_eq_norm]
    have hLip := finiteRankDet_lipschitz_simon (approxSeq A n).1 F (approxSeq A n).2.1 hF
    have hSym : TraceIdealNorm.traceNorm ((approxSeq A n).1 - F) =
        TraceIdealNorm.traceNorm (F - (approxSeq A n).1) := by
      have hEq : (approxSeq A n).1 - F = (-(1 : ℂ)) • (F - (approxSeq A n).1) := by ext x; simp
      rw [hEq, TraceIdealNorm.traceNorm_smul _
        (TraceIdealNorm.isTraceClass_sub A.isTraceClass
          (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1))]
      simp only [norm_neg, norm_one, one_mul]
      rfl
    have hFn : TraceIdealNorm.traceNorm (approxSeq A n).1 ≤ A.tnorm + 1 := by
      have hEq : (approxSeq A n).1 = A.op + (-(1 : ℂ)) • (A.op - (approxSeq A n).1) := by ext x; simp
      rw [hEq]
      have h1' := TraceIdealNorm.traceNorm_add_le A.isTraceClass
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
          (TraceIdealNorm.isTraceClass_sub A.isTraceClass
            (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1)))
      rw [TraceIdealNorm.traceNorm_smul _
        (TraceIdealNorm.isTraceClass_sub A.isTraceClass
          (TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1))] at h1'
      simp only [norm_neg, norm_one, one_mul] at h1'
      have hle1 : (1 : ℝ) / (n + 1 : ℝ) ≤ 1 := by
        rw [div_le_one (by positivity)]; linarith [Nat.cast_nonneg (α := ℝ) n]
      dsimp [tnorm]
      linarith [(approxSeq A n).2.2, hle1]
    have hNpos : 0 < (N : ℝ) := lt_trans (div_pos (Real.exp_pos _) hε) hN
    have hn' : (N : ℝ) < n + 1 := by exact_mod_cast Nat.lt_succ_of_le hn
    have hlt : 1 / (n + 1 : ℝ) * M < ε := by
      have h1' : 1 / (n + 1 : ℝ) < 1 / (N : ℝ) := one_div_lt_one_div_of_lt hNpos hn'
      have h2' : 1 / (N : ℝ) * M < ε := by
        rw [one_div_mul_eq_div, div_lt_iff₀ hNpos]
        have hN' := (div_lt_iff₀ hε).mp hN
        linarith
      nlinarith [Real.exp_pos (2 * A.tnorm + 2)]
    calc
      ‖finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩ -
          finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩‖
          ≤ TraceIdealNorm.traceNorm (F - (approxSeq A n).1) *
              Real.exp (TraceIdealNorm.traceNorm (approxSeq A n).1 + A.tnorm + 1) := by
            rw [hSym] at hLip
            exact hLip
      _ ≤ (1 / (n + 1 : ℝ)) * M :=
            mul_le_mul (le_of_lt (approxSeq A n).2.2)
              (Real.exp_le_exp.mpr (by linarith)) (Real.exp_nonneg _) (by positivity)
      _ < ε := hlt
  exact tendsto_nhds_unique h1 h2

/-- Continuity along any `‖·‖₁`-convergent sequence in `TraceClassPerturb E`. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-tendsto-fredholmdet-of-tracenorm" (title := "satograssmannian-traceclassfredholmdet: tendsto_fredholmDet_of_traceNorm")]
theorem tendsto_fredholmDet_of_traceNorm {A : TraceClassPerturb E} {S : ℕ → TraceClassPerturb E}
    (hS : Tendsto (fun n => TraceIdealNorm.traceNorm ((S n).op - A.op)) atTop (𝓝 0)) :
    Tendsto (fun n => fredholmDet (S n)) atTop (𝓝 (fredholmDet A)) := by
  rw [Metric.tendsto_atTop] at hS ⊢
  intro ε hε
  obtain ⟨N₁, hN₁⟩ := hS 1 one_pos
  let M : ℝ := Real.exp (2 * A.tnorm + 2)
  obtain ⟨N₂, hN₂⟩ := hS (ε / M) (div_pos hε (Real.exp_pos _))
  refine ⟨max N₁ N₂, fun n hn => ?_⟩
  rw [dist_eq_norm]
  have h1 : TraceIdealNorm.traceNorm ((S n).op - A.op) < 1 := by
    have := hN₁ n (le_of_max_le_left hn)
    rwa [Real.dist_eq, sub_zero, abs_of_nonneg (TraceIdealNorm.traceNorm_nonneg _)] at this
  have h2 : TraceIdealNorm.traceNorm ((S n).op - A.op) < ε / M := by
    have := hN₂ n (le_of_max_le_right hn)
    rwa [Real.dist_eq, sub_zero, abs_of_nonneg (TraceIdealNorm.traceNorm_nonneg _)] at this
  have hSn : (S n).tnorm ≤ A.tnorm + 1 := by
    have hEq : (S n).op = A.op + ((S n).op - A.op) := by ext x; simp
    change TraceIdealNorm.traceNorm (S n).op ≤ TraceIdealNorm.traceNorm A.op + 1
    rw [hEq]
    linarith [TraceIdealNorm.traceNorm_add_le A.isTraceClass
      (TraceIdealNorm.isTraceClass_sub (S n).isTraceClass A.isTraceClass), h1]
  calc
    ‖fredholmDet (S n) - fredholmDet A‖
        ≤ TraceIdealNorm.traceNorm ((S n).op - A.op) * Real.exp ((S n).tnorm + A.tnorm + 1) :=
          fredholmDet_lipschitz (S n) A
    _ ≤ TraceIdealNorm.traceNorm ((S n).op - A.op) * M :=
          mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (by linarith))
            (TraceIdealNorm.traceNorm_nonneg _)
    _ < (ε / M) * M := mul_lt_mul_of_pos_right h2 (Real.exp_pos _)
    _ = ε := div_mul_cancel₀ ε (ne_of_gt (Real.exp_pos _))

/-- **Axiom 1 (Multiplicativity):** `det_Fr((I + A)(I + B)) = det_Fr(I + A) * det_Fr(I + B)`. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-fredholmdet-mul" (title := "satograssmannian-traceclassfredholmdet: fredholmDet_mul")]
theorem fredholmDet_mul (A B : TraceClassPerturb E) :
    fredholmDet (mulP A B) = fredholmDet A * fredholmDet B := by
  let FA : ℕ → TraceClassPerturb E := fun n =>
    ⟨(approxSeq A n).1, TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1⟩
  let FB : ℕ → TraceClassPerturb E := fun n =>
    ⟨(approxSeq B n).1, TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq B n).2.1⟩
  have hProdEq : ∀ n, fredholmDet (mulP (FA n) (FB n)) = fredholmDet (FA n) * fredholmDet (FB n) := by
    intro n
    have hA_mem := idAdd_mem_finiteRankMonoid (approxSeq A n).2.1
    have hB_mem := idAdd_mem_finiteRankMonoid (approxSeq B n).2.1
    have hMul_eq : idAdd (mulP (FA n) (FB n)).op =
        (⟨idAdd (FA n).op, hA_mem⟩ * ⟨idAdd (FB n).op, hB_mem⟩ : FiniteRankMonoid E).1 := by
      ext x; simp [idAdd, mulP, map_add]; abel
    have hFR_mul : FiniteDimensional ℂ (LinearMap.range (mulP (FA n) (FB n)).op.toLinearMap) := by
      have h := (FiniteRankMonoid E).mul_mem hA_mem hB_mem
      change FiniteDimensional ℂ (LinearMap.range
        ((⟨idAdd (FA n).op, hA_mem⟩ * ⟨idAdd (FB n).op, hB_mem⟩ : FiniteRankMonoid E).1 -
          ContinuousLinearMap.id ℂ E).toLinearMap) at h
      rwa [← hMul_eq, idAdd_sub_id] at h
    rw [fredholmDet_of_finiteRank _ hFR_mul,
      fredholmDet_of_finiteRank _ (approxSeq A n).2.1,
      fredholmDet_of_finiteRank _ (approxSeq B n).2.1]
    rw [finiteRankDet_congr hMul_eq, map_mul]
  -- Show `mulP (FA n) (FB n) → mulP A B` in `‖·‖₁`.
  have hConv : Tendsto (fun n => TraceIdealNorm.traceNorm ((mulP (FA n) (FB n)).op - (mulP A B).op))
      atTop (𝓝 0) := by
    have hInv : Tendsto (fun n : ℕ => (1 : ℝ) / (n + 1 : ℝ)) atTop (𝓝 0) :=
      tendsto_one_div_add_atTop_nhds_zero_nat
    let K : ℝ := 2 + ‖A.op‖ + ‖B.op‖ + 1
    refine squeeze_zero (fun n => TraceIdealNorm.traceNorm_nonneg _) (fun n => ?_)
      (by simpa using hInv.const_mul K)
    have hDiffEq : (mulP (FA n) (FB n)).op - (mulP A B).op =
        (-(1 : ℂ)) • (A.op - (FA n).op) + (-(1 : ℂ)) • (B.op - (FB n).op) +
        ((-(1 : ℂ)) • ((A.op - (FA n).op).comp (FB n).op) +
          (-(1 : ℂ)) • (A.op.comp (B.op - (FB n).op))) := by
      ext x; simp [mulP]; abel
    rw [hDiffEq]
    have hFA_tc := TraceIdealNorm.isTraceClass_sub A.isTraceClass (FA n).isTraceClass
    have hFB_tc := TraceIdealNorm.isTraceClass_sub B.isTraceClass (FB n).isTraceClass
    have hFB_op : ‖(FB n).op‖ ≤ ‖B.op‖ + 1 := by
      have h1 : ‖(FB n).op - B.op‖ ≤ TraceIdealNorm.traceNorm (B.op - (FB n).op) := by
        rw [norm_sub_rev]; exact TraceIdealNorm.opNorm_le_traceNorm hFB_tc
      have hle1 : (1 : ℝ) / (n + 1 : ℝ) ≤ 1 := by rw [div_le_one (by positivity)]; linarith
      have htri := norm_sub_le (FB n).op B.op
      have htri2 : ‖(FB n).op‖ ≤ ‖(FB n).op - B.op‖ + ‖B.op‖ := by
        simpa using norm_add_le ((FB n).op - B.op) B.op
      linarith [(approxSeq B n).2.2, hle1]
    have hstep1 := TraceIdealNorm.traceNorm_add_le
      (TraceIdealNorm.isTraceClass_add
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ)) hFA_tc)
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ)) hFB_tc))
      (TraceIdealNorm.isTraceClass_add
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
          (TraceIdealNorm.isTraceClass_comp_right (FB n).op hFA_tc))
        (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
          (TraceIdealNorm.isTraceClass_comp_left A.op hFB_tc)))
    have hstep2 := TraceIdealNorm.traceNorm_add_le
      (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ)) hFA_tc)
      (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ)) hFB_tc)
    have hstep3 := TraceIdealNorm.traceNorm_add_le
      (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
        (TraceIdealNorm.isTraceClass_comp_right (FB n).op hFA_tc))
      (TraceIdealNorm.isTraceClass_smul (-(1 : ℂ))
        (TraceIdealNorm.isTraceClass_comp_left A.op hFB_tc))
    rw [TraceIdealNorm.traceNorm_smul _ hFA_tc, TraceIdealNorm.traceNorm_smul _ hFB_tc] at hstep2
    rw [TraceIdealNorm.traceNorm_smul _ (TraceIdealNorm.isTraceClass_comp_right (FB n).op hFA_tc),
      TraceIdealNorm.traceNorm_smul _ (TraceIdealNorm.isTraceClass_comp_left A.op hFB_tc)] at hstep3
    simp only [norm_neg, norm_one, one_mul] at hstep2 hstep3
    have hc1 := TraceIdealNorm.traceNorm_comp_right_le (FB n).op hFA_tc
    have hc2 := TraceIdealNorm.traceNorm_comp_left_le A.op hFB_tc
    have hA_lt := (approxSeq A n).2.2
    have hB_lt := (approxSeq B n).2.2
    have hA_nn := TraceIdealNorm.traceNorm_nonneg (A.op - (FA n).op)
    have hB_nn := TraceIdealNorm.traceNorm_nonneg (B.op - (FB n).op)
    have hInvEq : (1 : ℝ) / (n + 1 : ℝ) = ((n : ℝ) + 1)⁻¹ := one_div _
    dsimp only [K]
    nlinarith [norm_nonneg A.op, norm_nonneg B.op, hInvEq]
  have hLHS := tendsto_fredholmDet_of_traceNorm hConv
  have hRHS : Tendsto (fun n => fredholmDet (FA n) * fredholmDet (FB n))
      atTop (𝓝 (fredholmDet A * fredholmDet B)) := by
    have hA' : Tendsto (fun n => fredholmDet (FA n)) atTop (𝓝 (fredholmDet A)) := by
      have hFA_eq : ∀ n, fredholmDet (FA n) =
          finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩ :=
        fun n => fredholmDet_of_finiteRank _ (approxSeq A n).2.1
      simp_rw [hFA_eq]
      exact tendsto_approxSeq_fredholmDet A
    have hB' : Tendsto (fun n => fredholmDet (FB n)) atTop (𝓝 (fredholmDet B)) := by
      have hFB_eq : ∀ n, fredholmDet (FB n) =
          finiteRankDet ⟨idAdd (approxSeq B n).1, idAdd_mem_finiteRankMonoid (approxSeq B n).2.1⟩ :=
        fun n => fredholmDet_of_finiteRank _ (approxSeq B n).2.1
      simp_rw [hFB_eq]
      exact tendsto_approxSeq_fredholmDet B
    exact hA'.mul hB'
  exact tendsto_nhds_unique (by simpa [hProdEq] using hLHS) hRHS

/-- **Axiom 2 (Conjugation Invariance):** `det_Fr(q (I + A) q⁻¹) = det_Fr(I + A)`. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-fredholmdet-conj" (title := "satograssmannian-traceclassfredholmdet: fredholmDet_conj")]
theorem fredholmDet_conj (q : E ≃L[ℂ] E) (A : TraceClassPerturb E) :
    fredholmDet (conjP q A) = fredholmDet A := by
  let FA : ℕ → TraceClassPerturb E := fun n =>
    ⟨(approxSeq A n).1, TraceIdealNorm.isTraceClass_of_finiteRank (approxSeq A n).2.1⟩
  have hConjEq : ∀ n, fredholmDet (conjP q (FA n)) = fredholmDet (FA n) := by
    intro n
    have hA_mem := idAdd_mem_finiteRankMonoid (approxSeq A n).2.1
    have hEq : idAdd (conjP q (FA n)).op =
        (q : E →L[ℂ] E) * idAdd (FA n).op * (q.symm : E →L[ℂ] E) := by
      ext x; simp [idAdd, conjP]
    have hFR_c : FiniteDimensional ℂ (LinearMap.range (conjP q (FA n)).op.toLinearMap) := by
      have h := finiteRankMonoid_conj q hA_mem
      change FiniteDimensional ℂ (LinearMap.range
        (((q : E →L[ℂ] E) * idAdd (FA n).op * (q.symm : E →L[ℂ] E)) -
          ContinuousLinearMap.id ℂ E).toLinearMap) at h
      rwa [← hEq, idAdd_sub_id] at h
    rw [fredholmDet_of_finiteRank _ hFR_c,
      fredholmDet_of_finiteRank _ (approxSeq A n).2.1]
    have hc : finiteRankDet ⟨idAdd (conjP q (FA n)).op, idAdd_mem_finiteRankMonoid hFR_c⟩ =
        finiteRankDet ⟨(q : E →L[ℂ] E) * idAdd (FA n).op * (q.symm : E →L[ℂ] E),
          finiteRankMonoid_conj q hA_mem⟩ :=
      finiteRankDet_congr hEq
    rw [hc]
    exact finiteRankDet_conj q ⟨idAdd (FA n).op, hA_mem⟩
  have hConv : Tendsto (fun n => TraceIdealNorm.traceNorm ((conjP q (FA n)).op - (conjP q A).op))
      atTop (𝓝 0) := by
    have hInv : Tendsto (fun n : ℕ => (1 : ℝ) / (n + 1 : ℝ)) atTop (𝓝 0) :=
      tendsto_one_div_add_atTop_nhds_zero_nat
    refine squeeze_zero (fun n => TraceIdealNorm.traceNorm_nonneg _) (fun n => ?_)
      (by simpa using hInv.const_mul (‖(q : E →L[ℂ] E)‖ * ‖(q.symm : E →L[ℂ] E)‖))
    have hEq : (conjP q (FA n)).op - (conjP q A).op =
        (-(1 : ℂ)) • (((q : E →L[ℂ] E).comp (A.op - (FA n).op)).comp (q.symm : E →L[ℂ] E)) := by
      ext x; simp [conjP]
    rw [hEq]
    have htc := TraceIdealNorm.isTraceClass_sub A.isTraceClass (FA n).isTraceClass
    rw [TraceIdealNorm.traceNorm_smul _
      (TraceIdealNorm.isTraceClass_comp_right _ (TraceIdealNorm.isTraceClass_comp_left _ htc))]
    simp only [norm_neg, norm_one, one_mul]
    have hInvEq : (1 : ℝ) / (n + 1 : ℝ) = ((n : ℝ) + 1)⁻¹ := one_div _
    calc
      TraceIdealNorm.traceNorm (((q : E →L[ℂ] E).comp (A.op - (FA n).op)).comp (q.symm : E →L[ℂ] E))
          ≤ TraceIdealNorm.traceNorm ((q : E →L[ℂ] E).comp (A.op - (FA n).op)) *
              ‖(q.symm : E →L[ℂ] E)‖ :=
            TraceIdealNorm.traceNorm_comp_right_le _ (TraceIdealNorm.isTraceClass_comp_left _ htc)
      _ ≤ (‖(q : E →L[ℂ] E)‖ * TraceIdealNorm.traceNorm (A.op - (FA n).op)) *
            ‖(q.symm : E →L[ℂ] E)‖ :=
            mul_le_mul_of_nonneg_right (TraceIdealNorm.traceNorm_comp_left_le _ htc) (norm_nonneg _)
      _ ≤ ‖(q : E →L[ℂ] E)‖ * ‖(q.symm : E →L[ℂ] E)‖ * ((n : ℝ) + 1)⁻¹ := by
            have hq : 0 ≤ ‖(q : E →L[ℂ] E)‖ * ‖(q.symm : E →L[ℂ] E)‖ :=
              mul_nonneg (norm_nonneg _) (norm_nonneg _)
            have hlt : TraceIdealNorm.traceNorm (A.op - (FA n).op) ≤ ((n : ℝ) + 1)⁻¹ := by
              rw [← hInvEq]; exact le_of_lt (approxSeq A n).2.2
            calc (‖(q : E →L[ℂ] E)‖ * TraceIdealNorm.traceNorm (A.op - (FA n).op)) *
                    ‖(q.symm : E →L[ℂ] E)‖
                = (‖(q : E →L[ℂ] E)‖ * ‖(q.symm : E →L[ℂ] E)‖) *
                    TraceIdealNorm.traceNorm (A.op - (FA n).op) := by ring
              _ ≤ ‖(q : E →L[ℂ] E)‖ * ‖(q.symm : E →L[ℂ] E)‖ * ((n : ℝ) + 1)⁻¹ :=
                    mul_le_mul_of_nonneg_left hlt hq
  have hLHS := tendsto_fredholmDet_of_traceNorm hConv
  have hRHS : Tendsto (fun n => fredholmDet (FA n)) atTop (𝓝 (fredholmDet A)) := by
    have hFA_eq : ∀ n, fredholmDet (FA n) =
        finiteRankDet ⟨idAdd (approxSeq A n).1, idAdd_mem_finiteRankMonoid (approxSeq A n).2.1⟩ :=
      fun n => fredholmDet_of_finiteRank _ (approxSeq A n).2.1
    simp_rw [hFA_eq]
    exact tendsto_approxSeq_fredholmDet A
  exact tendsto_nhds_unique (by simpa [hConjEq] using hLHS) hRHS

/-- **Axiom 3 (Rank-1 Scaling):** `det_Fr(rankOneScale P eP i₀ c) = c`. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-fredholmdet-rankonescale" (title := "satograssmannian-traceclassfredholmdet: fredholmDet_rankOneScale")]
theorem fredholmDet_rankOneScale {ιP : Type*} {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (P : PolarizedHilbertSpace ℂ H) [TraceIdealNorm P.HPlus]
    (eP : HilbertBasis ιP ℂ P.HPlus)
    (i₀ : ιP) (c : ℂ) :
    fredholmDet ⟨rankOneScale P eP i₀ c - ContinuousLinearMap.id ℂ P.HPlus,
      TraceIdealNorm.isTraceClass_of_finiteRank (rankOneScale_mem_finiteRankMonoid P eP i₀ c)⟩ = c := by
  rw [fredholmDet_of_finiteRank _ (rankOneScale_mem_finiteRankMonoid P eP i₀ c)]
  have hEq : idAdd (rankOneScale P eP i₀ c - ContinuousLinearMap.id ℂ P.HPlus) =
      rankOneScale P eP i₀ c := by simp [idAdd]
  have hc : finiteRankDet ⟨idAdd (rankOneScale P eP i₀ c - ContinuousLinearMap.id ℂ P.HPlus),
      idAdd_mem_finiteRankMonoid (rankOneScale_mem_finiteRankMonoid P eP i₀ c)⟩ =
      finiteRankDet ⟨rankOneScale P eP i₀ c, rankOneScale_mem_finiteRankMonoid P eP i₀ c⟩ :=
    finiteRankDet_congr hEq
  rw [hc]
  exact finiteRankDet_rankOneScale P eP i₀ c

/-- **Axiom 4 (Invertibility via Neumann-Series Splitting):**
`det_Fr(I + A) ≠ 0 ↔ Function.Bijective (I + A)`. -/
@[blueprint "the:satograssmannian-traceclassfredholmdet-fredholmdet-ne-zero-iff" (title := "satograssmannian-traceclassfredholmdet: fredholmDet_ne_zero_iff")]
theorem fredholmDet_ne_zero_iff (A : TraceClassPerturb E) :
    fredholmDet A ≠ 0 ↔ Function.Bijective (idAdd A.op) := by
  -- 1. Choose finite-rank `F` with `‖R‖₁ < 1/2` where `R = A - F`.
  obtain ⟨F, hF, hRlt⟩ := TraceIdealNorm.exists_finiteRank_approx A.isTraceClass (1 / 2) (by norm_num)
  let R : TraceClassPerturb E :=
    ⟨A.op - F, TraceIdealNorm.isTraceClass_sub A.isTraceClass
      (TraceIdealNorm.isTraceClass_of_finiteRank hF)⟩
  have hRop : ‖R.op‖ < 1 :=
    lt_trans (lt_of_le_of_lt (TraceIdealNorm.opNorm_le_traceNorm R.isTraceClass) hRlt) (by norm_num)
  -- 2. `I + R` is a bounded linear equivalence (`Units.oneSub` / Neumann series).
  let u : (E →L[ℂ] E)ˣ := Units.oneSub (-R.op) (by rwa [norm_neg])
  have hu : (u : E →L[ℂ] E) = idAdd R.op := by
    rw [Units.val_oneSub]
    ext x; simp [idAdd]
  let invR : E →L[ℂ] E := (u⁻¹ : (E →L[ℂ] E)ˣ)
  -- 3. `invR = I + S` with `S = -invR ∘ R ∈ ℐ₁(E)`, so `det_Fr(I + R) ≠ 0`.
  let S : TraceClassPerturb E :=
    ⟨-(invR.comp R.op), by
      have h := TraceIdealNorm.isTraceClass_smul (-1 : ℂ)
        (TraceIdealNorm.isTraceClass_comp_left invR R.isTraceClass)
      simpa using h⟩
  have hSR : mulP S R = ⟨0, TraceIdealNorm.isTraceClass_zero⟩ := by
    apply TraceClassPerturb.ext
    ext x
    have hmul : invR.comp (idAdd R.op) = ContinuousLinearMap.id ℂ E := by
      have h1 : ((u⁻¹ : (E →L[ℂ] E)ˣ) : E →L[ℂ] E) * (u : E →L[ℂ] E) = 1 := Units.inv_mul u
      rw [hu] at h1
      exact h1
    have hx2 := congrArg (fun T : E →L[ℂ] E => T (R.op x)) hmul
    simp only [ContinuousLinearMap.comp_apply, idAdd, add_apply,
      ContinuousLinearMap.id_apply, map_add] at hx2
    change (-(invR (R.op x)) + R.op x + (-(invR (R.op (R.op x))))) = 0
    have hre : -(invR (R.op x)) + R.op x + -(invR (R.op (R.op x))) =
        R.op x - (invR (R.op x) + invR (R.op (R.op x))) := by abel
    rw [hre, hx2, sub_self]
  have hDet0 : fredholmDet (⟨0, TraceIdealNorm.isTraceClass_zero⟩ : TraceClassPerturb E) = 1 := by
    have hFR0 : FiniteDimensional ℂ (LinearMap.range (0 : E →L[ℂ] E).toLinearMap) := by
      change FiniteDimensional ℂ (LinearMap.range (0 : E →ₗ[ℂ] E))
      rw [LinearMap.range_zero]; infer_instance
    rw [fredholmDet_of_finiteRank 0 hFR0]
    have h1 : idAdd (0 : E →L[ℂ] E) = (1 : FiniteRankMonoid E).1 := by
      ext x; simp [idAdd]
    have hc : finiteRankDet ⟨idAdd (0 : E →L[ℂ] E), idAdd_mem_finiteRankMonoid hFR0⟩ =
        finiteRankDet (1 : FiniteRankMonoid E) := finiteRankDet_congr h1
    rw [hc, map_one]
  have hDetR_ne : fredholmDet R ≠ 0 := by
    intro h0
    have h1 := fredholmDet_mul S R
    rw [hSR, hDet0, h0, mul_zero] at h1
    exact one_ne_zero h1
  -- 4. Factor `I + A = (I + R)(I + F')` where `F' = invR ∘ F` is finite-rank.
  let F' : E →L[ℂ] E := invR.comp F
  have hF' : FiniteDimensional ℂ (LinearMap.range F'.toLinearMap) := by
    have hle : LinearMap.range F'.toLinearMap ≤
        (LinearMap.range F.toLinearMap).map invR.toLinearMap := by
      rintro _ ⟨x, rfl⟩; exact ⟨F x, ⟨x, rfl⟩, rfl⟩
    exact Submodule.finiteDimensional_of_le hle
  let F'P : TraceClassPerturb E := ⟨F', TraceIdealNorm.isTraceClass_of_finiteRank hF'⟩
  have hFactor : A = mulP R F'P := by
    cases A with | mk Aop hAtc =>
    have hmul : (idAdd R.op).comp invR = ContinuousLinearMap.id ℂ E := by
      have h1 : (u : E →L[ℂ] E) * ((u⁻¹ : (E →L[ℂ] E)ˣ) : E →L[ℂ] E) = 1 := Units.mul_inv u
      rw [hu] at h1
      exact h1
    congr 1
    ext x
    have hx := congrArg (fun T : E →L[ℂ] E => T (F x)) hmul
    simp only [ContinuousLinearMap.comp_apply, idAdd, add_apply,
      ContinuousLinearMap.id_apply] at hx
    change Aop x = (Aop x - F x) + invR (F x) + R.op (invR (F x))
    rw [add_assoc, hx]; abel
  have hComp : idAdd A.op = (idAdd R.op).comp (idAdd F') := by
    ext x
    have hEq := congrArg (fun P : TraceClassPerturb E => P.op x) hFactor
    simp only [idAdd, mulP, add_apply, ContinuousLinearMap.id_apply,
      ContinuousLinearMap.comp_apply, map_add] at hEq ⊢
    rw [hEq]; abel
  have hBijR : Function.Bijective (idAdd R.op) := by
    refine ⟨fun x y hxy => ?_, fun y => ⟨invR y, ?_⟩⟩
    · have hmul : invR.comp (idAdd R.op) = ContinuousLinearMap.id ℂ E := by
        have h1 : ((u⁻¹ : (E →L[ℂ] E)ˣ) : E →L[ℂ] E) * (u : E →L[ℂ] E) = 1 := Units.inv_mul u
        rw [hu] at h1
        exact h1
      calc x = invR (idAdd R.op x) := by
            simpa using (congrArg (fun T : E →L[ℂ] E => T x) hmul).symm
        _ = invR (idAdd R.op y) := congrArg invR hxy
        _ = y := by simpa using congrArg (fun T : E →L[ℂ] E => T y) hmul
    · have hmul : (idAdd R.op).comp invR = ContinuousLinearMap.id ℂ E := by
        have h1 : (u : E →L[ℂ] E) * ((u⁻¹ : (E →L[ℂ] E)ˣ) : E →L[ℂ] E) = 1 := Units.mul_inv u
        rw [hu] at h1
        exact h1
      simpa using congrArg (fun T : E →L[ℂ] E => T y) hmul
  -- 5. Conclude by `finiteRankDet_ne_zero_iff` on `I + F'`.
  rw [hFactor, fredholmDet_mul, mul_ne_zero_iff, and_iff_right hDetR_ne,
    fredholmDet_of_finiteRank F' hF',
    finiteRankDet_ne_zero_iff ⟨idAdd F', idAdd_mem_finiteRankMonoid hF'⟩,
    ← hFactor, hComp]
  exact (Function.Bijective.of_comp_iff' hBijR (idAdd F')).symm

end TraceClassPerturb
end Signals.SatoGrassmannian.TraceClassFredholmDet
