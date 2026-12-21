module

public import Architect
public import Mathlib.Analysis.Complex.Polynomial.Basic
public import Mathlib.Analysis.InnerProductSpace.Adjoint
public import Mathlib.LinearAlgebra.Eigenspace.Triangularizable
public import Mathlib.LinearAlgebra.Matrix.Block
public import Signals.SatoGrassmannian.SchurPolarTraceBound
public import Signals.SatoGrassmannian.TraceClassFredholmDet
public import Signals.SatoGrassmannian.SegalWilsonGr24

@[expose] public section

/-!
# QG-ENG-10d: Concrete `[TraceIdealNorm E]` Instance & Unconditional Hardy `H₊` Discharge

Constructs an axiom-free, `sorry`-free concrete instance of
`TraceClassFredholmDet.TraceIdealNorm E` for any separable complex Hilbert space `E`
equipped with an orthonormal `HilbertBasis ι ℂ E`, using the projective Hilbert–Schmidt
tensor norm (`traceNorm T = inf { ∑ k, ‖A_k‖_HS ‖B_k‖_HS | T = ∑ k, A_k ∘ B_k }`),
and discharges `[TraceIdealNorm CircleL2.hardyPolarization.HPlus]` plus
`TraceClassIdeal ⊆ IsTraceClass` unconditionally.
-/

open scoped InnerProductSpace BigOperators

namespace Signals.SatoGrassmannian.TraceIdealInstance

open Signals.SatoGrassmannian Signals.SatoGrassmannian.CircleL2
open Signals.SatoGrassmannian.SchwingerCocycle Signals.SatoGrassmannian.DeterminantBundle
open Signals.SatoGrassmannian.SegalWilsonGr24 Signals.SatoGrassmannian.TraceClassFredholmDet

section HilbertSchmidtNorm

variable {ι : Type*} {E : Type*}
  [NormedAddCommGroup E] [InnerProductSpace ℂ E]

/-- Squared Hilbert–Schmidt norm `‖T‖₂² = ∑' i, ‖T (e i)‖²`. -/
@[blueprint "def:satograssmannian-traceidealinstance-hsnormsq" (title := "satograssmannian-traceidealinstance: hsNormSq")]
noncomputable def hsNormSq (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) : ℝ :=
  ∑' i : ι, ‖T (eE i)‖ ^ 2

/-- Hilbert–Schmidt norm `‖T‖₂ = √(∑' i, ‖T (e i)‖²)`. -/
@[blueprint "def:satograssmannian-traceidealinstance-hsnorm" (title := "satograssmannian-traceidealinstance: hsNorm")]
noncomputable def hsNorm (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) : ℝ :=
  Real.sqrt (hsNormSq eE T)

lemma hsNormSq_nonneg (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) : 0 ≤ hsNormSq eE T :=
  tsum_nonneg fun _ => sq_nonneg _

lemma hsNorm_nonneg (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) : 0 ≤ hsNorm eE T :=
  Real.sqrt_nonneg _

lemma hsNorm_zero (eE : HilbertBasis ι ℂ E) : hsNorm eE 0 = 0 := by
  simp [hsNorm, hsNormSq]

/-- Operator norm is bounded by Hilbert–Schmidt norm: `‖T‖ ≤ ‖T‖₂`. -/
lemma opNorm_le_hsNorm (eE : HilbertBasis ι ℂ E) {T : E →L[ℂ] E} (hT : IsHS eE T) :
    ‖T‖ ≤ hsNorm eE T := by
  refine ContinuousLinearMap.opNorm_le_bound _ (hsNorm_nonneg eE T) fun x => ?_
  by_cases hx : x = 0
  · simp [hx]
  have hx_pos : 0 < ‖x‖ := norm_pos_iff.mpr hx
  refine le_of_forall_pos_le_add fun ε hε => ?_
  let δ : ℝ := hsNorm eE T + ε / ‖x‖
  have hδ : 0 < δ := add_pos_of_nonneg_of_pos (hsNorm_nonneg eE T) (div_pos hε hx_pos)
  let α : ℝ := δ / ‖x‖
  have hα : 0 < α := div_pos hδ hx_pos
  have hSumX : HasSum (fun i : ι => ⟪eE i, x⟫_ℂ • T (eE i)) (T x) := by
    have h := (eE.hasSum_repr x).map T.toAddMonoidHom T.continuous
    refine h.congr_fun fun i => ?_
    symm
    change T (eE.repr x i • eE i) = ⟪eE i, x⟫_ℂ • T (eE i)
    rw [map_smul, HilbertBasis.repr_apply_apply]
  have hBound : ∀ i : ι,
      ‖⟪eE i, x⟫_ℂ • T (eE i)‖ ≤
        (α / 2) * ‖⟪eE i, x⟫_ℂ‖ ^ 2 + (1 / (2 * α)) * ‖T (eE i)‖ ^ 2 := by
    intro i
    rw [norm_smul]
    have hsq : 0 ≤ (α * ‖⟪eE i, x⟫_ℂ‖ - ‖T (eE i)‖) ^ 2 := sq_nonneg _
    have h2α : 0 < 2 * α := by linarith
    have hmul : 2 * α * (‖⟪eE i, x⟫_ℂ‖ * ‖T (eE i)‖) ≤
        α ^ 2 * ‖⟪eE i, x⟫_ℂ‖ ^ 2 + ‖T (eE i)‖ ^ 2 := by nlinarith
    have hdiv := (le_div_iff₀' h2α).mpr hmul
    convert hdiv using 1
    field_simp [hα.ne']
  have hMajor : Summable (fun i : ι => (α / 2) * ‖⟪eE i, x⟫_ℂ‖ ^ 2 + (1 / (2 * α)) * ‖T (eE i)‖ ^ 2) :=
    ((hasSum_norm_inner_sq eE x).summable.mul_left (α / 2)).add (hT.mul_left (1 / (2 * α)))
  have hNormS : Summable (fun i : ι => ‖⟪eE i, x⟫_ℂ • T (eE i)‖) :=
    Summable.of_nonneg_of_le (fun _ => norm_nonneg _) hBound hMajor
  have hSqLe : hsNormSq eE T ≤ δ ^ 2 := by
    have h1 : hsNorm eE T ≤ δ := by
      dsimp [δ]
      exact le_add_of_nonneg_right (div_nonneg hε.le hx_pos.le)
    calc hsNormSq eE T = (hsNorm eE T) ^ 2 := (Real.sq_sqrt (hsNormSq_nonneg eE T)).symm
      _ ≤ δ ^ 2 := pow_le_pow_left₀ (hsNorm_nonneg eE T) h1 2
  have hEst : ‖T x‖ ≤ δ * ‖x‖ := by
    calc ‖T x‖ = ‖∑' i : ι, ⟪eE i, x⟫_ℂ • T (eE i)‖ := by rw [hSumX.tsum_eq]
      _ ≤ ∑' i : ι, ‖⟪eE i, x⟫_ℂ • T (eE i)‖ := norm_tsum_le_tsum_norm hNormS
      _ ≤ ∑' i : ι, ((α / 2) * ‖⟪eE i, x⟫_ℂ‖ ^ 2 + (1 / (2 * α)) * ‖T (eE i)‖ ^ 2) :=
            Summable.tsum_le_tsum hBound hNormS hMajor
      _ = (α / 2) * (∑' i : ι, ‖⟪eE i, x⟫_ℂ‖ ^ 2) + (1 / (2 * α)) * hsNormSq eE T := by
            rw [((hasSum_norm_inner_sq eE x).summable.mul_left _).tsum_add (hT.mul_left _),
              tsum_mul_left, tsum_mul_left]; rfl
      _ = (α / 2) * ‖x‖ ^ 2 + (1 / (2 * α)) * hsNormSq eE T := by
            rw [(hasSum_norm_inner_sq eE x).tsum_eq]
      _ ≤ (α / 2) * ‖x‖ ^ 2 + (1 / (2 * α)) * δ ^ 2 := by gcongr
      _ = δ * ‖x‖ := by dsimp [α]; field_simp [hx_pos.ne', hδ.ne']; ring
  have hAdd : δ * ‖x‖ = hsNorm eE T * ‖x‖ + ε := by
    dsimp [δ]; field_simp [hx_pos.ne']
  linarith

lemma hsNorm_smul (eE : HilbertBasis ι ℂ E) (c : ℂ) (T : E →L[ℂ] E) :
    hsNorm eE (c • T) = ‖c‖ * hsNorm eE T := by
  unfold hsNorm hsNormSq
  have hEq : (fun i : ι => ‖(c • T) (eE i)‖ ^ 2) = fun i : ι => ‖c‖ ^ 2 * ‖T (eE i)‖ ^ 2 := by
    funext i; simp [norm_smul, mul_pow]
  rw [hEq, tsum_mul_left, Real.sqrt_mul (sq_nonneg _), Real.sqrt_sq (norm_nonneg c)]

lemma hsNorm_comp_left_le (eE : HilbertBasis ι ℂ E) (B T : E →L[ℂ] E) (hT : IsHS eE T) :
    hsNorm eE (B.comp T) ≤ ‖B‖ * hsNorm eE T := by
  unfold hsNorm
  calc Real.sqrt (hsNormSq eE (B.comp T))
      ≤ Real.sqrt (‖B‖ ^ 2 * hsNormSq eE T) :=
        Real.sqrt_le_sqrt (tsum_norm_sq_comp_left eE B T hT)
    _ = ‖B‖ * Real.sqrt (hsNormSq eE T) := by
        rw [Real.sqrt_mul (sq_nonneg _), Real.sqrt_sq (norm_nonneg B)]

lemma hsNorm_comp_right_le [CompleteSpace E] (eE : HilbertBasis ι ℂ E) (T B : E →L[ℂ] E) (hT : IsHS eE T) :
    hsNorm eE (T.comp B) ≤ hsNorm eE T * ‖B‖ := by
  unfold hsNorm
  calc Real.sqrt (hsNormSq eE (T.comp B))
      ≤ Real.sqrt (‖B‖ ^ 2 * hsNormSq eE T) :=
        Real.sqrt_le_sqrt (tsum_norm_sq_comp_right eE T B hT)
    _ = ‖B‖ * Real.sqrt (hsNormSq eE T) := by
        rw [Real.sqrt_mul (sq_nonneg _), Real.sqrt_sq (norm_nonneg B)]
    _ = Real.sqrt (hsNormSq eE T) * ‖B‖ := mul_comm _ _

lemma hsNorm_adjoint [CompleteSpace E] (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) (hT : IsHS eE T) :
    hsNorm eE (ContinuousLinearMap.adjoint T) = hsNorm eE T := by
  unfold hsNorm hsNormSq
  rw [tsum_norm_sq_adjoint eE T hT]

/-- Finite Bessel inequality proved cleanly by `0 ≤ ‖y - ∑ j, ⟪u j, y⟫ u j‖²`. -/
lemma finite_bessel_le {d : ℕ} (u : Fin d → E) (hu : Orthonormal ℂ u) (y : E) :
    ∑ j : Fin d, ‖⟪u j, y⟫_ℂ‖ ^ 2 ≤ ‖y‖ ^ 2 := by
  let p : E := ∑ j : Fin d, ⟪u j, y⟫_ℂ • u j
  have hOrtho : ⟪p, y - p⟫_ℂ = 0 := by
    rw [inner_sub_right]
    have h1 : ⟪p, y⟫_ℂ = ∑ j : Fin d, ((‖⟪u j, y⟫_ℂ‖ ^ 2 : ℝ) : ℂ) := by
      dsimp [p]
      rw [sum_inner]
      refine Finset.sum_congr rfl fun j _ => ?_
      rw [inner_smul_left, mul_comm, Complex.mul_conj, Complex.normSq_eq_norm_sq]
    have h2 : ⟪p, p⟫_ℂ = ∑ j : Fin d, ((‖⟪u j, y⟫_ℂ‖ ^ 2 : ℝ) : ℂ) := by
      dsimp [p]
      rw [sum_inner]
      refine Finset.sum_congr rfl fun j _ => ?_
      rw [inner_smul_left, inner_sum]
      have hterm : ∑ k : Fin d, ⟪u j, ⟪u k, y⟫_ℂ • u k⟫_ℂ = ⟪u j, y⟫_ℂ := by
        rw [Finset.sum_eq_single j]
        · rw [inner_smul_right, inner_self_eq_norm_sq_to_K, hu.1 j]; norm_num
        · intro k _ hkj
          rw [inner_smul_right, orthonormal_iff_ite.mp hu j k,
            ite_eq_right_iff.mpr (fun h => absurd h hkj.symm), mul_zero]
        · intro h; exact absurd (Finset.mem_univ j) h
      rw [hterm, mul_comm, Complex.mul_conj, Complex.normSq_eq_norm_sq]
    rw [h1, h2, sub_self]
  have hNormSq : ‖y‖ ^ 2 = ‖p‖ ^ 2 + ‖y - p‖ ^ 2 := by
    have hy : y = p + (y - p) := (add_sub_cancel p y).symm
    have hre := congrArg Complex.re (calc
      ⟪y, y⟫_ℂ = ⟪p + (y - p), p + (y - p)⟫_ℂ := by conv_lhs => rw [hy]
      _ = ⟪p, p⟫_ℂ + ⟪p, y - p⟫_ℂ + ⟪y - p, p⟫_ℂ + ⟪y - p, y - p⟫_ℂ := by
            rw [inner_add_left, inner_add_right, inner_add_right]; ring
      _ = ⟪p, p⟫_ℂ + ⟪y - p, y - p⟫_ℂ := by
            have hOrtho' : ⟪y - p, p⟫_ℂ = 0 := by rw [← inner_conj_symm, hOrtho, map_zero]
            rw [hOrtho, hOrtho', add_zero, add_zero])
    rw [inner_self_eq_norm_sq_to_K, Complex.add_re, inner_self_eq_norm_sq_to_K,
      inner_self_eq_norm_sq_to_K] at hre
    exact_mod_cast hre
  have hpSq : ‖p‖ ^ 2 = ∑ j : Fin d, ‖⟪u j, y⟫_ℂ‖ ^ 2 := by
    have hre := congrArg Complex.re (show ⟪p, p⟫_ℂ = ∑ j : Fin d, ((‖⟪u j, y⟫_ℂ‖ ^ 2 : ℝ) : ℂ) by
      dsimp [p]
      rw [sum_inner]
      refine Finset.sum_congr rfl fun j _ => ?_
      rw [inner_smul_left, inner_sum]
      have hterm : ∑ k : Fin d, ⟪u j, ⟪u k, y⟫_ℂ • u k⟫_ℂ = ⟪u j, y⟫_ℂ := by
        rw [Finset.sum_eq_single j]
        · rw [inner_smul_right, inner_self_eq_norm_sq_to_K, hu.1 j]; norm_num
        · intro k _ hkj
          rw [inner_smul_right, orthonormal_iff_ite.mp hu j k,
            ite_eq_right_iff.mpr (fun h => absurd h hkj.symm), mul_zero]
        · intro h; exact absurd (Finset.mem_univ j) h
      rw [hterm, mul_comm, Complex.mul_conj, Complex.normSq_eq_norm_sq])
    rw [inner_self_eq_norm_sq_to_K, Complex.re_sum] at hre
    exact_mod_cast hre
  nlinarith [sq_nonneg ‖y - p‖]

/-- For any finite orthonormal family `u : Fin d → E` and `T ∈ ℐ₂(E)`,
`∑ j, ‖T (u j)‖² ≤ ‖T‖₂²`. -/
lemma bessel_hs_sum_le [CompleteSpace E] (eE : HilbertBasis ι ℂ E) {d : ℕ} (u : Fin d → E) (hu : Orthonormal ℂ u)
    (T : E →L[ℂ] E) (hT : IsHS eE T) :
    ∑ j : Fin d, ‖T (u j)‖ ^ 2 ≤ hsNormSq eE T := by
  have hAdjHS : IsHS eE (ContinuousLinearMap.adjoint T) := hT.adjoint (eF := eE)
  have hEach : ∀ j : Fin d,
      HasSum (fun i : ι => ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2) (‖T (u j)‖ ^ 2) :=
    fun j => hasSum_norm_inner_sq eE (T (u j))
  have hSumEq : ∑ j : Fin d, ‖T (u j)‖ ^ 2 =
      ∑' i : ι, ∑ j : Fin d, ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2 := by
    have htsum : (∑ j : Fin d, ∑' i : ι, ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2) =
        ∑' i : ι, ∑ j : Fin d, ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2 :=
      (Summable.tsum_finsetSum (fun j _ => (hEach j).summable)).symm
    rw [← htsum]
    exact Finset.sum_congr rfl fun j _ => (hEach j).tsum_eq.symm
  rw [hSumEq]
  have hPoint : ∀ i : ι,
      ∑ j : Fin d, ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2 ≤ ‖ContinuousLinearMap.adjoint T (eE i)‖ ^ 2 := by
    intro i
    have hEq : (fun j : Fin d => ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2) =
        fun j : Fin d => ‖⟪u j, ContinuousLinearMap.adjoint T (eE i)⟫_ℂ‖ ^ 2 := by
      funext j
      rw [← ContinuousLinearMap.adjoint_inner_left, ← inner_conj_symm, RCLike.norm_conj]
    simp_rw [hEq]
    exact finite_bessel_le u hu (ContinuousLinearMap.adjoint T (eE i))
  have hLHS_summ : Summable (fun i : ι => ∑ j : Fin d, ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2) := by
    refine Summable.of_nonneg_of_le (fun _ => Finset.sum_nonneg fun _ _ => sq_nonneg _)
      hPoint hAdjHS
  calc ∑' i : ι, ∑ j : Fin d, ‖⟪eE i, T (u j)⟫_ℂ‖ ^ 2
      ≤ ∑' i : ι, ‖ContinuousLinearMap.adjoint T (eE i)‖ ^ 2 :=
        Summable.tsum_le_tsum hPoint hLHS_summ hAdjHS
    _ = hsNormSq eE T := tsum_norm_sq_adjoint eE T hT

end HilbertSchmidtNorm

section FiniteDimSchur

/-- **Inductive Schur Triangularization on Finite-Dimensional Complex Inner-Product Spaces:**
Every linear endomorphism `T : V →ₗ[ℂ] V` admits an orthonormal family
`u : Fin (finrank ℂ V) → V` such that `LinearMap.det T = ∏ j, ⟪u j, T (u j)⟫_ℂ`. -/
lemma exists_orthonormal_schur_det (d : ℕ) :
    ∀ (V : Type*) [NormedAddCommGroup V] [InnerProductSpace ℂ V] [FiniteDimensional ℂ V]
      (_hd : Module.finrank ℂ V = d) (T : V →ₗ[ℂ] V),
      ∃ (u : Fin d → V) (_hu : Orthonormal ℂ u),
        LinearMap.det T = ∏ j : Fin d, ⟪u j, T (u j)⟫_ℂ := by
  induction d with
  | zero =>
      intro V _ _ _ hd T
      have : Subsingleton V := Module.finrank_zero_iff.mp hd
      refine ⟨Fin.elim0, ?_, ?_⟩
      · constructor
        · intro j; exact Fin.elim0 j
        · intro i; exact Fin.elim0 i
      · simp [LinearMap.det_eq_one_of_subsingleton]
  | succ d ih =>
      intro V _ _ _ hd T
      have hPos : 0 < Module.finrank ℂ V := by omega
      have : Nontrivial V := Module.nontrivial_of_finrank_pos hPos
      obtain ⟨μ, hμ⟩ := Module.End.exists_eigenvalue T
      obtain ⟨v, hvEig⟩ := hμ.exists_hasEigenvector
      have hvEig' : T v = μ • v := hvEig.apply_eq_smul
      have hvNe : v ≠ 0 := hvEig.2
      let c0 : ℂ := ((‖v‖⁻¹ : ℝ) : ℂ)
      let e0 : V := c0 • v
      have he0Norm : ‖e0‖ = 1 := by
        have hvn : ‖v‖ ≠ 0 := norm_ne_zero_iff.mpr hvNe
        dsimp [e0, c0]
        rw [norm_smul, Real.norm_of_nonneg (inv_nonneg.mpr (norm_nonneg v)),
          inv_mul_cancel₀ hvn]
      have he0Ne : e0 ≠ 0 := by
        intro h0; rw [h0, norm_zero] at he0Norm; norm_num at he0Norm
      have he0Eig : T e0 = μ • e0 := by
        dsimp [e0]; rw [map_smul, hvEig', smul_comm]
      have he0Inner : ⟪e0, T e0⟫_ℂ = μ := by
        rw [he0Eig, inner_smul_right, inner_self_eq_norm_sq_to_K, he0Norm]; norm_num
      let L : Submodule ℂ V := Submodule.span ℂ {e0}
      let U : Submodule ℂ V := Lᗮ
      have : CompleteSpace V := FiniteDimensional.completeSpace ℂ V
      have hLU : IsCompl L U := L.isCompl_orthogonal
      have hDimL : Module.finrank ℂ L = 1 := finrank_span_singleton he0Ne
      have hDimSum := Submodule.finrank_add_eq_of_isCompl hLU
      have hDimU : Module.finrank ℂ U = d := by omega
      let TU : U →ₗ[ℂ] U :=
        U.orthogonalProjectionOnto.toLinearMap.comp (T.comp U.subtype)
      obtain ⟨uU, huU, hDetU⟩ := ih U hDimU TU
      by_cases hd0 : d = 0
      · subst hd0
        have : Subsingleton U := Module.finrank_zero_iff.mp hDimU
        have hTopL : L = ⊤ := by
          rw [eq_top_iff]
          intro x _
          have hx : x ∈ L ⊔ U := by rw [hLU.sup_eq_top]; trivial
          obtain ⟨a, ha, b, hb, rfl⟩ := Submodule.mem_sup.mp hx
          have hb0 : (⟨b, hb⟩ : U) = 0 := Subsingleton.elim _ _
          have hb0' : b = 0 := congrArg Subtype.val hb0
          simpa [hb0'] using ha
        have hTeq : T = μ • LinearMap.id := by
          ext x
          have hxL : x ∈ L := hTopL ▸ Submodule.mem_top
          obtain ⟨c, hc⟩ := Submodule.mem_span_singleton.mp hxL
          rw [← hc, map_smul, he0Eig, LinearMap.smul_apply, LinearMap.id_apply, smul_comm]
        have hDetT : LinearMap.det T = μ := by
          rw [hTeq, LinearMap.det_smul, LinearMap.det_id, hd, mul_one, pow_one]
        refine ⟨fun _ => e0, ?_, ?_⟩
        · exact orthonormal_iff_ite.mpr fun i j => by
            have hij : i = j := Fin.ext (by omega)
            subst hij
            simp [inner_self_eq_norm_sq_to_K, he0Norm]
        · rw [hDetT, Fin.prod_univ_one, he0Inner]
      · have hPosD : 0 < d := Nat.pos_of_ne_zero hd0
        let _ : Nonempty (Fin d) := ⟨⟨0, hPosD⟩⟩
        let uSum : Fin 1 ⊕ Fin d → V := Sum.elim (fun _ => e0) (fun j => (uU j : V))
        have huSumOrtho : Orthonormal ℂ uSum := by
          refine orthonormal_iff_ite.mpr fun a b => ?_
          rcases a with a | a <;> rcases b with b | b
          · have hab : a = b := Subsingleton.elim a b
            subst hab
            simp [uSum, inner_self_eq_norm_sq_to_K, he0Norm]
          · have h0 : (uU b : V) ∈ U := (uU b).2
            have h1 : e0 ∈ L := Submodule.subset_span rfl
            have hOrtho := h0 e0 h1
            have hne : (Sum.inl a : Fin 1 ⊕ Fin d) ≠ Sum.inr b := by simp
            simp [uSum, hOrtho, hne]
          · have h0 : (uU a : V) ∈ U := (uU a).2
            have h1 : e0 ∈ L := Submodule.subset_span rfl
            have hOrtho : ⟪(uU a : V), e0⟫_ℂ = 0 := by
              rw [← inner_conj_symm, h0 e0 h1, map_zero]
            have hne : (Sum.inr a : Fin 1 ⊕ Fin d) ≠ Sum.inl b := by simp
            simp [uSum, hOrtho, hne]
          · have hEq := orthonormal_iff_ite.mp huU a b
            simp only [uSum]
            change ⟪(uU a : V), (uU b : V)⟫_ℂ = if Sum.inr a = Sum.inr b then 1 else 0
            have hSub : (Sum.inr a : Fin 1 ⊕ Fin d) = Sum.inr b ↔ a = b := by simp
            simp_rw [hSub]
            exact hEq
        have hCard : Fintype.card (Fin 1 ⊕ Fin d) = Module.finrank ℂ V := by
          simp [hd]; omega
        let bSum : Module.Basis (Fin 1 ⊕ Fin d) ℂ V :=
          basisOfLinearIndependentOfCardEqFinrank huSumOrtho.linearIndependent hCard
        have hbSum : ∀ k, bSum k = uSum k := fun k => by
          simp [bSum, coe_basisOfLinearIndependentOfCardEqFinrank]
        have huU_linIndep : LinearIndependent ℂ uU := huU.linearIndependent
        have hCardU : Fintype.card (Fin d) = Module.finrank ℂ U := by simp [hDimU]
        let bU : Module.Basis (Fin d) ℂ U :=
          basisOfLinearIndependentOfCardEqFinrank huU_linIndep hCardU
        have hbU : ∀ j, bU j = uU j := fun j => by
          simp [bU, coe_basisOfLinearIndependentOfCardEqFinrank]
        let M := LinearMap.toMatrix bSum bSum T
        have hBlock : M = Matrix.fromBlocks
            (Matrix.of fun (_ _ : Fin 1) => μ)
            (Matrix.of fun (_ : Fin 1) (j : Fin d) => bSum.repr (T (uU j : V)) (Sum.inl 0))
            0
            (LinearMap.toMatrix bU bU TU) := by
          ext i j
          dsimp [M]
          rw [LinearMap.toMatrix_apply, hbSum j]
          rcases i with i | i <;> rcases j with j | j
          · have hi0 : i = 0 := Subsingleton.elim i 0
            have hj0 : j = 0 := Subsingleton.elim j 0
            subst hi0; subst hj0
            change bSum.repr (T e0) (Sum.inl 0) = μ
            rw [he0Eig, map_smul, Finsupp.smul_apply, smul_eq_mul]
            have hrepr : bSum.repr e0 (Sum.inl 0) = 1 := by
              have he0b : e0 = bSum (Sum.inl 0) := (hbSum (Sum.inl 0)).symm
              rw [he0b, bSum.repr_self, Finsupp.single_eq_same]
            rw [hrepr, mul_one]
          · have hi0 : i = 0 := Subsingleton.elim i 0
            subst hi0
            rfl
          · change bSum.repr (T e0) (Sum.inr i) = 0
            rw [he0Eig, map_smul, Finsupp.smul_apply, smul_eq_mul]
            have hrepr : bSum.repr e0 (Sum.inr i) = 0 := by
              have he0b : e0 = bSum (Sum.inl 0) := (hbSum (Sum.inl 0)).symm
              rw [he0b, bSum.repr_self, Finsupp.single_eq_of_ne (by simp)]
            rw [hrepr, mul_zero]
          · change bSum.repr (T (uU j : V)) (Sum.inr i) = LinearMap.toMatrix bU bU TU i j
            rw [LinearMap.toMatrix_apply, hbU]
            have hSplit : T (uU j : V) =
                bSum.repr (T (uU j : V)) (Sum.inl 0) • bSum (Sum.inl 0) + (TU (uU j) : V) := by
              have hTproj : ∀ y : U, ⟪(y : V), T (uU j : V) - (TU (uU j) : V)⟫_ℂ = 0 := by
                intro y
                change ⟪(y : V), T (uU j : V) - (U.orthogonalProjectionOnto (T (uU j : V)) : V)⟫_ℂ = 0
                exact Submodule.sub_starProjection_mem_orthogonal (T (uU j : V)) (y : V) y.2
              have hInL : T (uU j : V) - (TU (uU j) : V) ∈ L := by
                rw [← L.orthogonal_orthogonal]
                intro z hz
                exact hTproj ⟨z, hz⟩
              obtain ⟨c, hc⟩ := Submodule.mem_span_singleton.mp hInL
              have hEqSum : T (uU j : V) = c • bSum (Sum.inl 0) + (TU (uU j) : V) := by
                have hc' : T (uU j : V) - (TU (uU j) : V) = c • e0 := hc.symm
                have heq0 : T (uU j : V) = c • e0 + (TU (uU j) : V) := eq_add_of_sub_eq hc'
                rw [hbSum (Sum.inl 0)]; exact heq0
              have hcCoeff : bSum.repr (T (uU j : V)) (Sum.inl 0) = c := by
                have hTU_repr : (TU (uU j) : V) = ∑ k : Fin d, bU.repr (TU (uU j)) k • (uU k : V) := by
                  have := bU.sum_repr (TU (uU j))
                  conv_lhs => rw [← this]
                  simp [hbU]
                rw [hEqSum, map_add, map_smul, bSum.repr_self, Finsupp.smul_single,
                  Finsupp.add_apply, Finsupp.single_eq_same, smul_eq_mul, mul_one]
                have h0 : bSum.repr (TU (uU j) : V) (Sum.inl 0) = 0 := by
                  rw [hTU_repr, map_sum]
                  simp only [Finsupp.coe_finsetSum, Finset.sum_apply, map_smul]
                  refine Finset.sum_eq_zero fun k _ => ?_
                  have huk : (uU k : V) = bSum (Sum.inr k) := (hbSum (Sum.inr k)).symm
                  rw [huk, bSum.repr_self, Finsupp.smul_single]
                  simp
                rw [h0, add_zero]
              rw [hcCoeff]
              exact hEqSum
            have hTU_repr : (TU (uU j) : V) = ∑ k : Fin d, bU.repr (TU (uU j)) k • bSum (Sum.inr k) := by
              have := bU.sum_repr (TU (uU j))
              conv_lhs => rw [← this]
              simp only [Submodule.coe_sum, Submodule.coe_smul, hbU, hbSum]
              rfl
            rw [hSplit, map_add, map_smul, bSum.repr_self, Finsupp.smul_single, Finsupp.add_apply,
              Finsupp.single_eq_of_ne (by simp), zero_add, hTU_repr, map_sum]
            simp only [Finsupp.coe_finsetSum, Finset.sum_apply, map_smul, bSum.repr_self,
              Finsupp.smul_single, smul_eq_mul]
            rw [Finset.sum_eq_single i]
            · simp
            · intro k _ hki
              simp [show (Sum.inr k : Fin 1 ⊕ Fin d) ≠ Sum.inr i by intro h; exact hki (Sum.inr.inj h)]
            · intro h; exact absurd (Finset.mem_univ i) h
        have hDet : LinearMap.det T = μ * LinearMap.det TU := by
          rw [← LinearMap.det_toMatrix bSum T, show LinearMap.toMatrix bSum bSum T = M from rfl,
            hBlock, Matrix.det_fromBlocks_zero₂₁, Matrix.det_fin_one, Matrix.of_apply,
            LinearMap.det_toMatrix bU TU]
        have hTU_inner : ∀ j : Fin d, ⟪(uU j : V), (TU (uU j) : V)⟫_ℂ = ⟪(uU j : V), T (uU j : V)⟫_ℂ := by
          intro j
          have hOrth' := Submodule.sub_starProjection_mem_orthogonal (T (uU j : V)) (uU j : V) (uU j).2
          have hOrth : ⟪(uU j : V), T (uU j : V) - (TU (uU j) : V)⟫_ℂ = 0 := by
            change ⟪(uU j : V), T (uU j : V) - (U.orthogonalProjectionOnto (T (uU j : V)) : V)⟫_ℂ = 0
            rw [← inner_conj_symm]
            simp
          rw [inner_sub_right] at hOrth
          exact (sub_eq_zero.mp hOrth).symm
        let e : Fin 1 ⊕ Fin d ≃ Fin (d + 1) := finSumFinEquiv.trans (finCongr (by omega))
        let u : Fin (d + 1) → V := uSum ∘ e.symm
        have hu : Orthonormal ℂ u := huSumOrtho.comp _ e.symm.injective
        refine ⟨u, hu, ?_⟩
        rw [hDet, hDetU, ← he0Inner]
        have hProd : (∏ k : Fin (d + 1), ⟪u k, T (u k)⟫_ℂ) =
            ∏ k : Fin 1 ⊕ Fin d, ⟪uSum k, T (uSum k)⟫_ℂ := by
          change (∏ k : Fin (d + 1), ⟪uSum (e.symm k), T (uSum (e.symm k))⟫_ℂ) = _
          exact Fintype.prod_equiv e.symm _ (fun k => ⟪uSum k, T (uSum k)⟫_ℂ) (fun _ => rfl)
        rw [hProd, Fintype.prod_sum_type, Fin.prod_univ_one]
        congr 1
        refine Finset.prod_congr rfl fun j _ => ?_
        exact hTU_inner j

end FiniteDimSchur

section ProjectiveTraceIdealInstance

variable {ι : Type*} {E : Type*}
  [NormedAddCommGroup E] [InnerProductSpace ℂ E]

/-- Sum of `A_k ∘ B_k` for a finite list `L` of operator pairs. -/
noncomputable def listCompSum (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) : E →L[ℂ] E :=
  (L.map (fun p => p.1.comp p.2)).sum

/-- Projective Hilbert–Schmidt tensor cost `∑ k, ‖A_k‖₂ ‖B_k‖₂`. -/
noncomputable def listTraceCost (eE : HilbertBasis ι ℂ E)
    (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) : ℝ :=
  (L.map (fun p => hsNorm eE p.1 * hsNorm eE p.2)).sum

/-- Trace-class predicate on `E →L[ℂ] E`: finite sums of products of two Hilbert–Schmidt operators. -/
@[blueprint "def:satograssmannian-traceidealinstance-isendtraceclass" (title := "satograssmannian-traceidealinstance: IsEndTraceClass")]
def IsEndTraceClass (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) : Prop :=
  ∃ L : List ((E →L[ℂ] E) × (E →L[ℂ] E)),
    (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) ∧ T = listCompSum L

/-- Projective HS tensor norm `‖T‖₁ = inf { ∑ k, ‖A_k‖₂ ‖B_k‖₂ | T = ∑ k, A_k ∘ B_k }`. -/
@[blueprint "def:satograssmannian-traceidealinstance-endtracenorm" (title := "satograssmannian-traceidealinstance: endTraceNorm")]
noncomputable def endTraceNorm (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) : ℝ :=
  sInf { c : ℝ | ∃ L : List ((E →L[ℂ] E) × (E →L[ℂ] E)),
    (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) ∧ T = listCompSum L ∧ c = listTraceCost eE L }

lemma listTraceCost_nonneg (eE : HilbertBasis ι ℂ E) (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    0 ≤ listTraceCost eE L := by
  unfold listTraceCost
  exact List.sum_nonneg fun x hx => by
    obtain ⟨p, _, rfl⟩ := List.mem_map.mp hx
    exact mul_nonneg (hsNorm_nonneg eE p.1) (hsNorm_nonneg eE p.2)

lemma listTraceCost_append (eE : HilbertBasis ι ℂ E) (L₁ L₂ : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    listTraceCost eE (L₁ ++ L₂) = listTraceCost eE L₁ + listTraceCost eE L₂ := by
  unfold listTraceCost
  rw [List.map_append, List.sum_append]

lemma listCompSum_append (L₁ L₂ : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    listCompSum (L₁ ++ L₂) = listCompSum L₁ + listCompSum L₂ := by
  unfold listCompSum
  rw [List.map_append, List.sum_append]

lemma traceSet_bddBelow (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) :
    BddBelow { c : ℝ | ∃ L : List ((E →L[ℂ] E) × (E →L[ℂ] E)),
      (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) ∧ T = listCompSum L ∧ c = listTraceCost eE L } := by
  refine ⟨0, fun c hc => ?_⟩
  rcases hc with ⟨L, _, _, rfl⟩
  exact listTraceCost_nonneg eE L

lemma traceSet_nonempty_of_isEndTraceClass {eE : HilbertBasis ι ℂ E} {T : E →L[ℂ] E}
    (hT : IsEndTraceClass eE T) :
    { c : ℝ | ∃ L : List ((E →L[ℂ] E) × (E →L[ℂ] E)),
      (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) ∧ T = listCompSum L ∧ c = listTraceCost eE L }.Nonempty := by
  rcases hT with ⟨L, hL, hEq⟩
  exact ⟨listTraceCost eE L, L, hL, hEq, rfl⟩

lemma endTraceNorm_nonneg (eE : HilbertBasis ι ℂ E) (T : E →L[ℂ] E) :
    0 ≤ endTraceNorm eE T := by
  unfold endTraceNorm
  exact Real.sInf_nonneg fun c hc => by
    rcases hc with ⟨L, _, _, rfl⟩
    exact listTraceCost_nonneg eE L

lemma opNorm_listCompSum_le_cost (eE : HilbertBasis ι ℂ E)
    (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) (hL : ∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) :
    ‖listCompSum L‖ ≤ listTraceCost eE L := by
  induction L with
  | nil => simp [listCompSum, listTraceCost]
  | cons p ps ih =>
      have hp := hL p (by simp)
      have hps := ih fun q hq => hL q (by simp [hq])
      simp only [listCompSum, listTraceCost, List.map_cons, List.sum_cons] at hps ⊢
      have htri : ‖p.1.comp p.2 + (List.map (fun p => p.1.comp p.2) ps).sum‖ ≤
          ‖p.1.comp p.2‖ + ‖(List.map (fun p => p.1.comp p.2) ps).sum‖ := norm_add_le _ _
      have hmul : ‖p.1.comp p.2‖ ≤ hsNorm eE p.1 * hsNorm eE p.2 :=
        (ContinuousLinearMap.opNorm_comp_le p.1 p.2).trans
          (mul_le_mul (opNorm_le_hsNorm eE hp.1) (opNorm_le_hsNorm eE hp.2)
            (norm_nonneg _) (hsNorm_nonneg eE p.1))
      linarith

lemma endTraceNorm_opNorm_le (eE : HilbertBasis ι ℂ E) {T : E →L[ℂ] E}
    (hT : IsEndTraceClass eE T) :
    ‖T‖ ≤ endTraceNorm eE T := by
  unfold endTraceNorm
  refine le_csInf (traceSet_nonempty_of_isEndTraceClass hT) fun c hc => ?_
  rcases hc with ⟨L, hL, rfl, rfl⟩
  exact opNorm_listCompSum_le_cost eE L hL

lemma endTraceNorm_zero (eE : HilbertBasis ι ℂ E) : endTraceNorm eE 0 = 0 := by
  refine le_antisymm ?_ (endTraceNorm_nonneg eE 0)
  unfold endTraceNorm
  refine csInf_le (traceSet_bddBelow eE 0) ⟨[], by simp, by simp [listCompSum], by simp [listTraceCost]⟩

lemma endTraceNorm_eq_zero_iff (eE : HilbertBasis ι ℂ E) {T : E →L[ℂ] E}
    (hT : IsEndTraceClass eE T) :
    endTraceNorm eE T = 0 ↔ T = 0 := by
  constructor
  · intro h0
    have hnorm : ‖T‖ ≤ 0 := by linarith [endTraceNorm_opNorm_le eE hT]
    exact norm_eq_zero.mp (le_antisymm hnorm (norm_nonneg T))
  · rintro rfl; exact endTraceNorm_zero eE

lemma endTraceClass_zero (eE : HilbertBasis ι ℂ E) : IsEndTraceClass eE 0 :=
  ⟨[], by simp, by simp [listCompSum]⟩

lemma endTraceClass_add {eE : HilbertBasis ι ℂ E} {A B : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) (hB : IsEndTraceClass eE B) :
    IsEndTraceClass eE (A + B) := by
  rcases hA with ⟨LA, hLA, rfl⟩
  rcases hB with ⟨LB, hLB, rfl⟩
  refine ⟨LA ++ LB, fun p hp => ?_, (listCompSum_append LA LB).symm⟩
  rcases List.mem_append.mp hp with hp | hp
  · exact hLA p hp
  · exact hLB p hp

lemma listCompSum_map_smul (c : ℂ) (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    listCompSum (L.map (fun p => (c • p.1, p.2))) = c • listCompSum L := by
  induction L with
  | nil => simp [listCompSum]
  | cons p ps ih =>
      simp only [listCompSum, List.map_cons, List.sum_cons] at ih ⊢
      rw [ContinuousLinearMap.smul_comp, smul_add, ih]

lemma listCompSum_map_comp_left (B : E →L[ℂ] E) (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    listCompSum (L.map (fun p => (B.comp p.1, p.2))) = B.comp (listCompSum L) := by
  induction L with
  | nil => simp [listCompSum]
  | cons p ps ih =>
      simp only [listCompSum, List.map_cons, List.sum_cons] at ih ⊢
      rw [ContinuousLinearMap.comp_add, ContinuousLinearMap.comp_assoc, ih]

lemma listCompSum_map_comp_right (B : E →L[ℂ] E) (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    listCompSum (L.map (fun p => (p.1, p.2.comp B))) = (listCompSum L).comp B := by
  induction L with
  | nil => simp [listCompSum]
  | cons p ps ih =>
      simp only [listCompSum, List.map_cons, List.sum_cons] at ih ⊢
      rw [ContinuousLinearMap.add_comp, ← ContinuousLinearMap.comp_assoc, ih]

lemma listTraceCost_map_smul (eE : HilbertBasis ι ℂ E) (c : ℂ)
    (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    listTraceCost eE (L.map (fun p => (c • p.1, p.2))) = ‖c‖ * listTraceCost eE L := by
  induction L with
  | nil => simp [listTraceCost]
  | cons p ps ih =>
      simp only [listTraceCost, List.map_cons, List.sum_cons] at ih ⊢
      rw [hsNorm_smul, mul_assoc, ih, mul_add]

lemma listTraceCost_map_comp_left (eE : HilbertBasis ι ℂ E) (B : E →L[ℂ] E)
    (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) (hL : ∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) :
    listTraceCost eE (L.map (fun p => (B.comp p.1, p.2))) ≤ ‖B‖ * listTraceCost eE L := by
  induction L with
  | nil => simp [listTraceCost]
  | cons p ps ih =>
      have hp := hL p (by simp)
      have hps := ih fun q hq => hL q (by simp [hq])
      simp only [listTraceCost, List.map_cons, List.sum_cons] at hps ⊢
      have h1 : hsNorm eE (B.comp p.1) * hsNorm eE p.2 ≤
          (‖B‖ * hsNorm eE p.1) * hsNorm eE p.2 :=
        mul_le_mul_of_nonneg_right (hsNorm_comp_left_le eE B p.1 hp.1) (hsNorm_nonneg eE p.2)
      linarith

lemma listTraceCost_map_comp_right [CompleteSpace E] (eE : HilbertBasis ι ℂ E) (B : E →L[ℂ] E)
    (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) (hL : ∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) :
    listTraceCost eE (L.map (fun p => (p.1, p.2.comp B))) ≤ listTraceCost eE L * ‖B‖ := by
  induction L with
  | nil => simp [listTraceCost]
  | cons p ps ih =>
      have hp := hL p (by simp)
      have hps := ih fun q hq => hL q (by simp [hq])
      simp only [listTraceCost, List.map_cons, List.sum_cons] at hps ⊢
      have h1 : hsNorm eE p.1 * hsNorm eE (p.2.comp B) ≤
          hsNorm eE p.1 * (hsNorm eE p.2 * ‖B‖) :=
        mul_le_mul_of_nonneg_left (hsNorm_comp_right_le eE p.2 B hp.2) (hsNorm_nonneg eE p.1)
      linarith

lemma endTraceClass_smul {eE : HilbertBasis ι ℂ E} (c : ℂ) {A : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) :
    IsEndTraceClass eE (c • A) := by
  rcases hA with ⟨L, hL, rfl⟩
  refine ⟨L.map (fun p => (c • p.1, p.2)), fun q hq => ?_, (listCompSum_map_smul c L).symm⟩
  obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hq
  exact ⟨(hL p hp).1.smul c, (hL p hp).2⟩

lemma endTraceClass_sub {eE : HilbertBasis ι ℂ E} {A B : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) (hB : IsEndTraceClass eE B) :
    IsEndTraceClass eE (A - B) := by
  rw [sub_eq_add_neg]
  exact endTraceClass_add hA (by simpa using endTraceClass_smul (-1 : ℂ) hB)

lemma endTraceClass_comp_left {eE : HilbertBasis ι ℂ E} (B : E →L[ℂ] E) {A : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) :
    IsEndTraceClass eE (B.comp A) := by
  rcases hA with ⟨L, hL, rfl⟩
  refine ⟨L.map (fun p => (B.comp p.1, p.2)), fun q hq => ?_, (listCompSum_map_comp_left B L).symm⟩
  obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hq
  exact ⟨(hL p hp).1.comp_left B, (hL p hp).2⟩

lemma endTraceClass_comp_right [CompleteSpace E] {eE : HilbertBasis ι ℂ E} {A : E →L[ℂ] E} (B : E →L[ℂ] E)
    (hA : IsEndTraceClass eE A) :
    IsEndTraceClass eE (A.comp B) := by
  rcases hA with ⟨L, hL, rfl⟩
  refine ⟨L.map (fun p => (p.1, p.2.comp B)), fun q hq => ?_, (listCompSum_map_comp_right B L).symm⟩
  obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hq
  exact ⟨(hL p hp).1, (hL p hp).2.comp_right (eF := eE) B⟩

lemma endTraceNorm_add_le {eE : HilbertBasis ι ℂ E} {A B : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) (hB : IsEndTraceClass eE B) :
    endTraceNorm eE (A + B) ≤ endTraceNorm eE A + endTraceNorm eE B := by
  have hStep1 : ∀ cA ∈ { c : ℝ | ∃ LA, (∀ p ∈ LA, IsHS eE p.1 ∧ IsHS eE p.2) ∧
      A = listCompSum LA ∧ c = listTraceCost eE LA },
      ∀ cB ∈ { c : ℝ | ∃ LB, (∀ p ∈ LB, IsHS eE p.1 ∧ IsHS eE p.2) ∧
      B = listCompSum LB ∧ c = listTraceCost eE LB },
      endTraceNorm eE (A + B) ≤ cA + cB := by
    rintro cA ⟨LA, hLA, rfl, rfl⟩ cB ⟨LB, hLB, rfl, rfl⟩
    unfold endTraceNorm
    refine csInf_le (traceSet_bddBelow eE _) ⟨LA ++ LB, fun p hp => ?_,
      (listCompSum_append LA LB).symm, (listTraceCost_append eE LA LB).symm⟩
    rcases List.mem_append.mp hp with hp | hp
    · exact hLA p hp
    · exact hLB p hp
  have hStep2 : ∀ cA ∈ { c : ℝ | ∃ LA, (∀ p ∈ LA, IsHS eE p.1 ∧ IsHS eE p.2) ∧
      A = listCompSum LA ∧ c = listTraceCost eE LA },
      endTraceNorm eE (A + B) - cA ≤ endTraceNorm eE B := by
    intro cA hcA
    change _ ≤ sInf _
    refine le_csInf (traceSet_nonempty_of_isEndTraceClass hB) fun cB hcB => ?_
    have h1 := hStep1 cA hcA cB hcB
    linarith
  have hStep3 : endTraceNorm eE (A + B) - endTraceNorm eE B ≤ endTraceNorm eE A := by
    change _ ≤ sInf _
    refine le_csInf (traceSet_nonempty_of_isEndTraceClass hA) fun cA hcA => ?_
    have h2 := hStep2 cA hcA
    linarith
  linarith

lemma endTraceNorm_smul_le {eE : HilbertBasis ι ℂ E} (c : ℂ) {A : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) :
    endTraceNorm eE (c • A) ≤ ‖c‖ * endTraceNorm eE A := by
  by_cases hc : c = 0
  · subst hc; simp [endTraceNorm_zero]
  have hcNorm : 0 < ‖c‖ := norm_pos_iff.mpr hc
  have hLe : ∀ cA ∈ { x : ℝ | ∃ L, (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) ∧
      A = listCompSum L ∧ x = listTraceCost eE L },
      endTraceNorm eE (c • A) / ‖c‖ ≤ cA := by
    rintro cA ⟨L, hL, rfl, rfl⟩
    rw [div_le_iff₀ hcNorm]
    have hMem : endTraceNorm eE (c • listCompSum L) ≤ ‖c‖ * listTraceCost eE L := by
      rw [← listTraceCost_map_smul eE c L]
      unfold endTraceNorm
      refine csInf_le (traceSet_bddBelow eE _) ⟨L.map (fun p => (c • p.1, p.2)),
        fun q hq => by obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hq; exact ⟨(hL p hp).1.smul c, (hL p hp).2⟩,
        (listCompSum_map_smul c L).symm, rfl⟩
    simpa [mul_comm] using hMem
  have hInf : endTraceNorm eE (c • A) / ‖c‖ ≤ endTraceNorm eE A :=
    le_csInf (traceSet_nonempty_of_isEndTraceClass hA) hLe
  simpa [mul_comm] using (div_le_iff₀ hcNorm).mp hInf

lemma endTraceNorm_smul {eE : HilbertBasis ι ℂ E} (c : ℂ) {A : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) :
    endTraceNorm eE (c • A) = ‖c‖ * endTraceNorm eE A := by
  by_cases hc : c = 0
  · subst hc; simp [endTraceNorm_zero]
  refine le_antisymm (endTraceNorm_smul_le c hA) ?_
  have hInv := endTraceNorm_smul_le c⁻¹ (endTraceClass_smul c hA)
  rw [inv_smul_smul₀ hc, norm_inv] at hInv
  have hcNorm : 0 < ‖c‖ := norm_pos_iff.mpr hc
  calc ‖c‖ * endTraceNorm eE A
      ≤ ‖c‖ * (‖c‖⁻¹ * endTraceNorm eE (c • A)) :=
        mul_le_mul_of_nonneg_left hInv hcNorm.le
    _ = endTraceNorm eE (c • A) := by
        rw [← mul_assoc, mul_inv_cancel₀ hcNorm.ne', one_mul]

lemma endTraceNorm_comp_left_le {eE : HilbertBasis ι ℂ E} (B : E →L[ℂ] E) {A : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) :
    endTraceNorm eE (B.comp A) ≤ ‖B‖ * endTraceNorm eE A := by
  by_cases hB : B = 0
  · subst hB; simp [endTraceNorm_zero]
  have hBN : 0 < ‖B‖ := norm_pos_iff.mpr hB
  have hLe : ∀ cA ∈ { x : ℝ | ∃ L, (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) ∧
      A = listCompSum L ∧ x = listTraceCost eE L },
      endTraceNorm eE (B.comp A) / ‖B‖ ≤ cA := by
    rintro cA ⟨L, hL, rfl, rfl⟩
    rw [div_le_iff₀ hBN]
    have hCostLe := listTraceCost_map_comp_left eE B L hL
    have hMem : endTraceNorm eE (B.comp (listCompSum L)) ≤
        listTraceCost eE (L.map (fun p => (B.comp p.1, p.2))) := by
      unfold endTraceNorm
      exact csInf_le (traceSet_bddBelow eE _) ⟨L.map (fun p => (B.comp p.1, p.2)),
        fun q hq => by obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hq; exact ⟨(hL p hp).1.comp_left B, (hL p hp).2⟩,
        (listCompSum_map_comp_left B L).symm, rfl⟩
    have hComb : endTraceNorm eE (B.comp (listCompSum L)) ≤ ‖B‖ * listTraceCost eE L :=
      hMem.trans hCostLe
    linarith
  have hInf : endTraceNorm eE (B.comp A) / ‖B‖ ≤ endTraceNorm eE A :=
    le_csInf (traceSet_nonempty_of_isEndTraceClass hA) hLe
  rw [div_le_iff₀ hBN] at hInf
  linarith

lemma endTraceNorm_comp_right_le [CompleteSpace E] {eE : HilbertBasis ι ℂ E} {A : E →L[ℂ] E} (B : E →L[ℂ] E)
    (hA : IsEndTraceClass eE A) :
    endTraceNorm eE (A.comp B) ≤ endTraceNorm eE A * ‖B‖ := by
  by_cases hB : B = 0
  · subst hB; simp [endTraceNorm_zero]
  have hBN : 0 < ‖B‖ := norm_pos_iff.mpr hB
  have hLe : ∀ cA ∈ { x : ℝ | ∃ L, (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) ∧
      A = listCompSum L ∧ x = listTraceCost eE L },
      endTraceNorm eE (A.comp B) / ‖B‖ ≤ cA := by
    rintro cA ⟨L, hL, rfl, rfl⟩
    rw [div_le_iff₀ hBN]
    have hCostLe := listTraceCost_map_comp_right eE B L hL
    have hMem : endTraceNorm eE ((listCompSum L).comp B) ≤
        listTraceCost eE (L.map (fun p => (p.1, p.2.comp B))) := by
      unfold endTraceNorm
      exact csInf_le (traceSet_bddBelow eE _) ⟨L.map (fun p => (p.1, p.2.comp B)),
        fun q hq => by obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hq; exact ⟨(hL p hp).1, (hL p hp).2.comp_right (eF := eE) B⟩,
        (listCompSum_map_comp_right B L).symm, rfl⟩
    linarith
  have hInf : endTraceNorm eE (A.comp B) / ‖B‖ ≤ endTraceNorm eE A :=
    le_csInf (traceSet_nonempty_of_isEndTraceClass hA) hLe
  exact (div_le_iff₀ hBN).mp hInf

lemma endTraceClass_of_finiteRank [CompleteSpace E] (eE : HilbertBasis ι ℂ E) {F : E →L[ℂ] E}
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap)) :
    IsEndTraceClass eE F := by
  let R := LinearMap.range F.toLinearMap
  have : CompleteSpace R := (Submodule.isClosed_of_finiteDimensional R).completeSpace_coe
  let PR : E →L[ℂ] E := R.subtypeL.comp R.orthogonalProjectionOnto
  have hPR_range : LinearMap.range PR.toLinearMap ≤ R := by
    rintro _ ⟨x, rfl⟩; exact (R.orthogonalProjectionOnto x).2
  have : FiniteDimensional ℂ (LinearMap.range PR.toLinearMap) :=
    FiniteDimensional.of_injective (Submodule.inclusion hPR_range) (Submodule.inclusion_injective hPR_range)
  have hEq : F = PR.comp F := by
    apply ContinuousLinearMap.ext; intro x
    change F x = (R.orthogonalProjectionOnto (F x) : E)
    exact (congrArg Subtype.val
      (Submodule.orthogonalProjectionOnto_mem_subspace_eq_self
        (⟨F x, LinearMap.mem_range.mpr ⟨x, rfl⟩⟩ : R))).symm
  refine ⟨[(PR, F)], ?_, by rw [listCompSum, List.map_singleton, List.sum_singleton]; exact hEq⟩
  intro p hp
  simp only [List.mem_singleton] at hp
  subst hp
  exact ⟨isHS_of_finiteDimensional_range eE PR, isHS_of_finiteDimensional_range eE F⟩

/-- Orthogonal finite-rank projection of `Q` onto `s : Finset ι`. -/
noncomputable def finiteRankProj (eE : HilbertBasis ι ℂ E)
    (Q : E →L[ℂ] E) (s : Finset ι) : E →L[ℂ] E :=
  ∑ i ∈ s, (innerSL ℂ (eE i)).smulRight (Q (eE i))

lemma finiteRankProj_finiteDimensional (eE : HilbertBasis ι ℂ E)
    (Q : E →L[ℂ] E) (s : Finset ι) :
    FiniteDimensional ℂ (LinearMap.range (finiteRankProj eE Q s).toLinearMap) := by
  classical
  have hQs_range : LinearMap.range (finiteRankProj eE Q s).toLinearMap ≤
      Submodule.span ℂ (s.image (fun i => Q (eE i)) : Set E) := by
    rintro _ ⟨x, rfl⟩
    simp only [finiteRankProj, ContinuousLinearMap.coe_coe, sum_apply,
      ContinuousLinearMap.smulRight_apply]
    exact Submodule.sum_mem _ fun i hi => Submodule.smul_mem _ _
      (Submodule.subset_span (Finset.mem_coe.mpr (Finset.mem_image_of_mem _ hi)))
  have : FiniteDimensional ℂ (Submodule.span ℂ (s.image (fun i => Q (eE i)) : Set E)) :=
    FiniteDimensional.span_of_finite ℂ (Finset.finite_toSet _)
  exact FiniteDimensional.of_injective (Submodule.inclusion hQs_range) (Submodule.inclusion_injective hQs_range)

/-- Orthogonal finite-rank projection of `Q` onto `s : Finset ι` approximates `Q` in `IsHS`. -/
lemma finiteRankProj_sub_isHS_and_normSq (eE : HilbertBasis ι ℂ E)
    (Q : E →L[ℂ] E) (hQ : IsHS eE Q) (s : Finset ι) {η : ℝ}
    (hDiff : hsNormSq eE Q - ∑ i ∈ s, ‖Q (eE i)‖ ^ 2 < η ^ 2) :
    IsHS eE (Q - finiteRankProj eE Q s) ∧ hsNormSq eE (Q - finiteRankProj eE Q s) ≤ η ^ 2 := by
  classical
  have hQdiff_basis : ∀ i : ι, (Q - finiteRankProj eE Q s) (eE i) = if i ∈ s then 0 else Q (eE i) := by
    intro i
    simp only [sub_apply, finiteRankProj, sum_apply,
      ContinuousLinearMap.smulRight_apply, innerSL_apply_apply]
    by_cases hi : i ∈ s
    · simp only [hi, ↓reduceIte]
      rw [Finset.sum_eq_single i]
      · rw [inner_self_eq_norm_sq_to_K, eE.orthonormal.1 i]; norm_num
      · intro j _ hji
        rw [orthonormal_iff_ite.mp eE.orthonormal j i, ite_eq_right_iff.mpr (fun h => absurd h hji), zero_smul]
      · intro h; exact absurd hi h
    · simp only [hi, ↓reduceIte]
      have h0 : ∑ j ∈ s, ⟪eE j, eE i⟫_ℂ • Q (eE j) = 0 := by
        refine Finset.sum_eq_zero fun j hj => ?_
        have hji : j ≠ i := fun h => hi (h ▸ hj)
        rw [orthonormal_iff_ite.mp eE.orthonormal j i, ite_eq_right_iff.mpr (fun h => absurd h hji), zero_smul]
      rw [h0, sub_zero]
  let tailQ : ι → ℝ := fun i => if i ∈ s then 0 else ‖Q (eE i)‖ ^ 2
  let headQ : ι → ℝ := fun i => if i ∈ s then ‖Q (eE i)‖ ^ 2 else 0
  have htailSumm : Summable tailQ :=
    Summable.of_nonneg_of_le (fun i => by dsimp [tailQ]; split_ifs <;> positivity)
      (fun i => by dsimp [tailQ]; split_ifs <;> [exact sq_nonneg _; exact le_rfl]) hQ
  have hheadSumm : Summable headQ :=
    summable_of_ne_finset_zero (s := s) fun i hi => by simp [headQ, hi]
  have hEqTail : (fun i => ‖(Q - finiteRankProj eE Q s) (eE i)‖ ^ 2) = tailQ := by
    funext i; dsimp [tailQ]; rw [hQdiff_basis i]; split_ifs <;> simp
  have hQdiff_HS : IsHS eE (Q - finiteRankProj eE Q s) := by
    unfold IsHS; rw [hEqTail]; exact htailSumm
  have hsplit : (fun i => ‖Q (eE i)‖ ^ 2) = fun i => headQ i + tailQ i := by
    ext i; dsimp [headQ, tailQ]; split_ifs <;> ring
  have hHeadSum : ∑' i : ι, headQ i = ∑ i ∈ s, ‖Q (eE i)‖ ^ 2 := by
    rw [tsum_eq_sum (f := headQ) (s := s) (fun i hi => by simp [headQ, hi])]
    exact Finset.sum_congr rfl fun i hi => by simp [headQ, hi]
  have hS_eq : hsNormSq eE Q = (∑ i ∈ s, ‖Q (eE i)‖ ^ 2) + ∑' i : ι, tailQ i := by
    unfold hsNormSq
    conv_lhs => rw [hsplit, hheadSumm.tsum_add htailSumm, hHeadSum]
  have hEqNorm : hsNormSq eE (Q - finiteRankProj eE Q s) = ∑' i : ι, tailQ i := by
    unfold hsNormSq; rw [hEqTail]
  exact ⟨hQdiff_HS, by linarith⟩

lemma endTraceNorm_comp_le_hsNorm_mul (eE : HilbertBasis ι ℂ E) (P R : E →L[ℂ] E)
    (hP : IsHS eE P) (hR : IsHS eE R) :
    endTraceNorm eE (P.comp R) ≤ hsNorm eE P * hsNorm eE R := by
  have hCost : listTraceCost eE [(P, R)] = hsNorm eE P * hsNorm eE R := by
    rw [listTraceCost, List.map_singleton, List.sum_singleton]
  rw [← hCost]
  unfold endTraceNorm
  exact csInf_le (traceSet_bddBelow eE _) ⟨[(P, R)],
    fun p hp => by simp only [List.mem_singleton] at hp; subst hp; exact ⟨hP, hR⟩,
    by rw [listCompSum, List.map_singleton, List.sum_singleton], rfl⟩

lemma hs_tail_exists (eE : HilbertBasis ι ℂ E) (Q : E →L[ℂ] E) (hQ : IsHS eE Q)
    {η : ℝ} (hη : 0 < η) :
    ∃ s : Finset ι, hsNormSq eE Q - ∑ i ∈ s, ‖Q (eE i)‖ ^ 2 < η ^ 2 := by
  classical
  obtain ⟨s, hs⟩ := Metric.tendsto_atTop.mp hQ.hasSum (η ^ 2) (sq_pos_of_pos hη)
  have h := hs s le_rfl
  rw [Real.dist_eq, abs_lt] at h
  refine ⟨s, ?_⟩
  unfold hsNormSq
  linarith [h.1]

lemma finiteRankProj_comp_finiteDimensional (eE : HilbertBasis ι ℂ E)
    (P Q : E →L[ℂ] E) (s : Finset ι) :
    FiniteDimensional ℂ (LinearMap.range (P.comp (finiteRankProj eE Q s)).toLinearMap) := by
  have : FiniteDimensional ℂ (LinearMap.range (finiteRankProj eE Q s).toLinearMap) :=
    finiteRankProj_finiteDimensional eE Q s
  have hFRange : LinearMap.range (P.comp (finiteRankProj eE Q s)).toLinearMap ≤
      (LinearMap.range (finiteRankProj eE Q s).toLinearMap).map P.toLinearMap := by
    rintro _ ⟨x, rfl⟩; exact ⟨finiteRankProj eE Q s x, ⟨x, rfl⟩, rfl⟩
  exact Submodule.finiteDimensional_of_le hFRange

/-- Single `P ∘ Q` finite-rank approximation in projective HS trace norm. -/
lemma single_comp_exists_finiteRank_approx (eE : HilbertBasis ι ℂ E)
    (P Q : E →L[ℂ] E) (hP : IsHS eE P) (hQ : IsHS eE Q) (δ : ℝ) (hδ : 0 < δ) :
    ∃ F : E →L[ℂ] E, FiniteDimensional ℂ (LinearMap.range F.toLinearMap) ∧
      endTraceNorm eE (P.comp Q - F) < δ := by
  have hP1Pos : 0 < hsNorm eE P + 1 := by linarith [hsNorm_nonneg eE P]
  let η : ℝ := δ / (2 * (hsNorm eE P + 1))
  have hη : 0 < η := div_pos hδ (mul_pos two_pos hP1Pos)
  obtain ⟨s, hDiff_lt⟩ := hs_tail_exists eE Q hQ hη
  have hFFin := finiteRankProj_comp_finiteDimensional eE P Q s
  obtain ⟨hQdiff_HS, hQdiffSqLe⟩ := finiteRankProj_sub_isHS_and_normSq eE Q hQ s hDiff_lt
  have hQdiffNorm : hsNorm eE (Q - finiteRankProj eE Q s) ≤ η := by
    unfold hsNorm
    exact (Real.sqrt_le_sqrt hQdiffSqLe).trans_eq (Real.sqrt_sq hη.le)
  have hSubEq : P.comp Q - P.comp (finiteRankProj eE Q s) = P.comp (Q - finiteRankProj eE Q s) := by
    ext x
    change P (Q x) - P (finiteRankProj eE Q s x) = P (Q x - finiteRankProj eE Q s x)
    exact (map_sub P (Q x) (finiteRankProj eE Q s x)).symm
  have hTraceLe : endTraceNorm eE (P.comp Q - P.comp (finiteRankProj eE Q s)) ≤ hsNorm eE P * η := by
    rw [hSubEq]
    exact (endTraceNorm_comp_le_hsNorm_mul eE P (Q - finiteRankProj eE Q s) hP hQdiff_HS).trans
      (mul_le_mul_of_nonneg_left hQdiffNorm (hsNorm_nonneg eE P))
  have hStrict : hsNorm eE P * η < (hsNorm eE P + 1) * η :=
    mul_lt_mul_of_pos_right (lt_add_one _) hη
  have hEqHalf : (hsNorm eE P + 1) * η = δ / 2 := by
    dsimp [η]; field_simp [hP1Pos.ne']
  have hHalfLt : (hsNorm eE P + 1) * η < δ := by rw [hEqHalf]; exact half_lt_self hδ
  exact ⟨P.comp (finiteRankProj eE Q s), hFFin, lt_of_le_of_lt hTraceLe (lt_trans hStrict hHalfLt)⟩

lemma endTraceClass_exists_finiteRank_approx_list [CompleteSpace E] (eE : HilbertBasis ι ℂ E) :
    ∀ (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))),
      (∀ p ∈ L, IsHS eE p.1 ∧ IsHS eE p.2) →
      ∀ ε : ℝ, 0 < ε →
      ∃ F : E →L[ℂ] E, FiniteDimensional ℂ (LinearMap.range F.toLinearMap) ∧
        endTraceNorm eE (listCompSum L - F) < ε := by
  intro L
  induction L with
  | nil =>
      intro _ ε hε
      refine ⟨0, ?_, by simp [listCompSum, endTraceNorm_zero, hε]⟩
      change FiniteDimensional ℂ (LinearMap.range (0 : E →ₗ[ℂ] E))
      rw [LinearMap.range_zero]; infer_instance
  | cons p ps ih =>
      intro hL ε hε
      have hp := hL p (by simp)
      have hps := ih (fun q hq => hL q (by simp [hq])) (ε / 2) (half_pos hε)
      obtain ⟨F1, hF1, hN1⟩ := single_comp_exists_finiteRank_approx eE p.1 p.2 hp.1 hp.2 (ε / 2) (half_pos hε)
      obtain ⟨F2, hF2, hN2⟩ := hps
      refine ⟨F1 + F2, ?_, ?_⟩
      · have hle : LinearMap.range (F1 + F2).toLinearMap ≤
            LinearMap.range F1.toLinearMap ⊔ LinearMap.range F2.toLinearMap := by
          rintro _ ⟨x, rfl⟩
          exact Submodule.add_mem _
            (Submodule.mem_sup_left ⟨x, rfl⟩) (Submodule.mem_sup_right ⟨x, rfl⟩)
        have : FiniteDimensional ℂ ((LinearMap.range F1.toLinearMap) ⊔ (LinearMap.range F2.toLinearMap) : Submodule ℂ E) :=
          Submodule.finiteDimensional_sup (LinearMap.range F1.toLinearMap) (LinearMap.range F2.toLinearMap)
        exact Submodule.finiteDimensional_of_le hle
      · have hSplit : listCompSum (p :: ps) - (F1 + F2) =
            (p.1.comp p.2 - F1) + (listCompSum ps - F2) := by
          simp only [listCompSum, List.map_cons, List.sum_cons]; abel
        rw [hSplit]
        have hTC1 : IsEndTraceClass eE (p.1.comp p.2 - F1) :=
          endTraceClass_sub ⟨[p], fun q hq => by simp only [List.mem_singleton] at hq; subst hq; exact hp,
            by simp [listCompSum]⟩ (endTraceClass_of_finiteRank eE hF1)
        have hTC2 : IsEndTraceClass eE (listCompSum ps - F2) :=
          endTraceClass_sub ⟨ps, fun q hq => hL q (by simp [hq]), rfl⟩
            (endTraceClass_of_finiteRank eE hF2)
        have hAdd := endTraceNorm_add_le hTC1 hTC2
        linarith

/-- Finite-rank approximation in projective HS trace norm (`‖A - F‖₁ < ε`). -/
lemma endTraceClass_exists_finiteRank_approx [CompleteSpace E] (eE : HilbertBasis ι ℂ E) {A : E →L[ℂ] E}
    (hA : IsEndTraceClass eE A) (ε : ℝ) (hε : 0 < ε) :
    ∃ F : E →L[ℂ] E, FiniteDimensional ℂ (LinearMap.range F.toLinearMap) ∧
      endTraceNorm eE (A - F) < ε := by
  rcases hA with ⟨L, hL, rfl⟩
  exact endTraceClass_exists_finiteRank_approx_list eE L hL ε hε

lemma norm_inner_listCompSum_le [CompleteSpace E] (x : E) (L : List ((E →L[ℂ] E) × (E →L[ℂ] E))) :
    ‖⟪x, listCompSum L x⟫_ℂ‖ ≤
      (L.map (fun p => ‖⟪ContinuousLinearMap.adjoint p.1 x, p.2 x⟫_ℂ‖)).sum := by
  induction L with
  | nil => simp [listCompSum]
  | cons p ps ih =>
      simp only [listCompSum, List.map_cons, List.sum_cons, add_apply,
        ContinuousLinearMap.comp_apply, inner_add_right] at ih ⊢
      have h1 := norm_add_le ⟪x, p.1 (p.2 x)⟫_ℂ ⟪x, (List.map (fun q => q.1.comp q.2) ps).sum x⟫_ℂ
      have hAdj : ⟪x, p.1 (p.2 x)⟫_ℂ = ⟪ContinuousLinearMap.adjoint p.1 x, p.2 x⟫_ℂ := by
        rw [← ContinuousLinearMap.adjoint_inner_left]
      calc ‖⟪x, p.1 (p.2 x)⟫_ℂ + ⟪x, (List.map (fun q => q.1.comp q.2) ps).sum x⟫_ℂ‖
          ≤ ‖⟪x, p.1 (p.2 x)⟫_ℂ‖ + ‖⟪x, (List.map (fun q => q.1.comp q.2) ps).sum x⟫_ℂ‖ := h1
        _ = ‖⟪ContinuousLinearMap.adjoint p.1 x, p.2 x⟫_ℂ‖ +
              ‖⟪x, (List.map (fun q => q.1.comp q.2) ps).sum x⟫_ℂ‖ := by rw [hAdj]
        _ ≤ ‖⟪ContinuousLinearMap.adjoint p.1 x, p.2 x⟫_ℂ‖ +
              (List.map (fun p => ‖⟪ContinuousLinearMap.adjoint p.1 x, p.2 x⟫_ℂ‖) ps).sum :=
            add_le_add_right ih _

lemma sum_list_map_swap {α : Type*} {d : ℕ} (L : List α) (f : α → Fin d → ℝ) :
    ∑ j : Fin d, (L.map (fun p => f p j)).sum = (L.map (fun p => ∑ j : Fin d, f p j)).sum := by
  induction L with
  | nil => simp
  | cons p ps ih =>
      simp only [List.map_cons, List.sum_cons, Finset.sum_add_distrib, ih]

/-- **Schur + Bessel Exponential Determinant Bound (`‖finiteRankDet(I + F)‖ ≤ exp(‖F‖₁)`):**
Discharges `TraceIdealNorm.norm_finiteRankDet_le_exp_traceNorm` without Weyl's inequality. -/
lemma norm_finiteRankDet_le_exp_endTraceNorm [CompleteSpace E] (eE : HilbertBasis ι ℂ E)
    (F : E →L[ℂ] E) (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap)) :
    ‖finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩‖ ≤ Real.exp (endTraceNorm eE F) := by
  let S : FiniteRankInvSubspace F := canonicalInvSubspace F hF
  let d : ℕ := Module.finrank ℂ S.V
  obtain ⟨uV, huV, hDet⟩ := exists_orthonormal_schur_det d S.V rfl (restrictIdAdd F S)
  let u : Fin d → E := fun j => (uV j : E)
  have hu : Orthonormal ℂ u := huV
  have hDetEq : finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩ =
      ∏ j : Fin d, ((1 : ℂ) + ⟪u j, F (u j)⟫_ℂ) := by
    change finiteRankDetVal ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩ = _
    let S' : FiniteRankInvSubspace (idAdd F - ContinuousLinearMap.id ℂ E) :=
      { V := S.V
        finDim := S.finDim
        range_le := by rw [idAdd_sub_id]; exact S.range_le
        orth_ker := by rw [idAdd_sub_id]; exact S.orth_ker }
    rw [finiteRankDetVal_eq_of_subspace _ S']
    have hRes : restrictIdAdd (idAdd F - ContinuousLinearMap.id ℂ E) S' = restrictIdAdd F S := by
      ext ⟨x, hx⟩; simp [restrictIdAdd, idAdd]
    rw [hRes, hDet]
    refine Finset.prod_congr rfl fun j _ => ?_
    change ⟪u j, (uV j : E) + F (u j)⟫_ℂ = (1 : ℂ) + ⟪u j, F (u j)⟫_ℂ
    rw [inner_add_right, inner_self_eq_norm_sq_to_K, hu.1 j]
    norm_num
  have hSchur := SchurPolarTraceBound.norm_prod_one_add_le_exp_sum_norm Finset.univ
    (fun j : Fin d => ⟪u j, F (u j)⟫_ℂ)
  rw [← hDetEq] at hSchur
  have hSumLe : ∑ j : Fin d, ‖⟪u j, F (u j)⟫_ℂ‖ ≤ endTraceNorm eE F := by
    unfold endTraceNorm
    refine le_csInf (traceSet_nonempty_of_isEndTraceClass (endTraceClass_of_finiteRank eE hF))
      fun c hc => ?_
    rcases hc with ⟨L, hL, hFeq, rfl⟩
    have hTerm : ∀ j : Fin d, ‖⟪u j, F (u j)⟫_ℂ‖ ≤
        (L.map (fun p => ‖⟪ContinuousLinearMap.adjoint p.1 (u j), p.2 (u j)⟫_ℂ‖)).sum := by
      intro j
      rw [hFeq]
      exact norm_inner_listCompSum_le (u j) L
    have hSumSwap : ∑ j : Fin d, (L.map (fun p =>
        ‖⟪ContinuousLinearMap.adjoint p.1 (u j), p.2 (u j)⟫_ℂ‖)).sum =
        (L.map (fun p => ∑ j : Fin d, ‖⟪ContinuousLinearMap.adjoint p.1 (u j), p.2 (u j)⟫_ℂ‖)).sum :=
      sum_list_map_swap L (fun p j => ‖⟪ContinuousLinearMap.adjoint p.1 (u j), p.2 (u j)⟫_ℂ‖)
    have hFinBound : ∀ (L' : List ((E →L[ℂ] E) × (E →L[ℂ] E))),
        (∀ p ∈ L', IsHS eE p.1 ∧ IsHS eE p.2) →
        (L'.map (fun p => ∑ j : Fin d,
          ‖⟪ContinuousLinearMap.adjoint p.1 (u j), p.2 (u j)⟫_ℂ‖)).sum ≤ listTraceCost eE L' := by
      intro L'
      induction L' with
      | nil => intro _; simp [listTraceCost]
      | cons p ps ih =>
          intro hL'
          have hp := hL' p (by simp)
          have hps := ih fun q hq => hL' q (by simp [hq])
          simp only [listTraceCost, List.map_cons, List.sum_cons] at hps ⊢
          have hCS1 : ∑ j : Fin d, ‖⟪ContinuousLinearMap.adjoint p.1 (u j), p.2 (u j)⟫_ℂ‖ ≤
              ∑ j : Fin d, ‖ContinuousLinearMap.adjoint p.1 (u j)‖ * ‖p.2 (u j)‖ :=
            Finset.sum_le_sum fun j _ => norm_inner_le_norm _ _
          have hCS2 : (∑ j : Fin d, ‖ContinuousLinearMap.adjoint p.1 (u j)‖ * ‖p.2 (u j)‖) ^ 2 ≤
              (∑ j : Fin d, ‖ContinuousLinearMap.adjoint p.1 (u j)‖ ^ 2) *
                (∑ j : Fin d, ‖p.2 (u j)‖ ^ 2) :=
            Finset.sum_mul_sq_le_sq_mul_sq Finset.univ _ _
          have hB1 := bessel_hs_sum_le eE u hu (ContinuousLinearMap.adjoint p.1) (hp.1.adjoint (eF := eE))
          have hB2 := bessel_hs_sum_le eE u hu p.2 hp.2
          unfold hsNormSq at hB1
          rw [tsum_norm_sq_adjoint eE p.1 hp.1] at hB1
          have hProdSq : (∑ j : Fin d, ‖ContinuousLinearMap.adjoint p.1 (u j)‖ * ‖p.2 (u j)‖) ^ 2 ≤
              (hsNorm eE p.1 * hsNorm eE p.2) ^ 2 := by
            calc (∑ j : Fin d, ‖ContinuousLinearMap.adjoint p.1 (u j)‖ * ‖p.2 (u j)‖) ^ 2
                ≤ hsNormSq eE p.1 * hsNormSq eE p.2 :=
                  hCS2.trans (mul_le_mul hB1 hB2 (Finset.sum_nonneg fun _ _ => sq_nonneg _)
                    (hsNormSq_nonneg eE p.1))
              _ = (hsNorm eE p.1 * hsNorm eE p.2) ^ 2 := by
                  unfold hsNorm
                  rw [mul_pow, Real.sq_sqrt (hsNormSq_nonneg eE p.1),
                    Real.sq_sqrt (hsNormSq_nonneg eE p.2)]
          have hProd : ∑ j : Fin d, ‖ContinuousLinearMap.adjoint p.1 (u j)‖ * ‖p.2 (u j)‖ ≤
              hsNorm eE p.1 * hsNorm eE p.2 := by
            have h0 : 0 ≤ hsNorm eE p.1 * hsNorm eE p.2 :=
              mul_nonneg (hsNorm_nonneg eE p.1) (hsNorm_nonneg eE p.2)
            nlinarith [sq_nonneg ((∑ j : Fin d, ‖ContinuousLinearMap.adjoint p.1 (u j)‖ * ‖p.2 (u j)‖) -
              hsNorm eE p.1 * hsNorm eE p.2)]
          have h1 := hCS1.trans hProd
          linarith
    exact (Finset.sum_le_sum fun j _ => hTerm j).trans (hSumSwap ▸ hFinBound L hL)
  exact hSchur.trans (Real.exp_le_exp.mpr hSumLe)

/-- **Axiom-Free Concrete `[TraceIdealNorm E]` Builder:**
Given any orthonormal `HilbertBasis ι ℂ E`, constructs a complete `TraceIdealNorm E`
instance with zero `sorry`s and zero external axioms. -/
@[instance_reducible, blueprint "def:satograssmannian-traceidealinstance-insttraceidealnormofhilbertbasis" (title := "satograssmannian-traceidealinstance: instTraceIdealNormOfHilbertBasis")]
noncomputable def instTraceIdealNormOfHilbertBasis [CompleteSpace E] (eE : HilbertBasis ι ℂ E) :
    TraceIdealNorm E where
  IsTraceClass := IsEndTraceClass eE
  traceNorm := endTraceNorm eE
  traceNorm_nonneg := endTraceNorm_nonneg eE
  traceNorm_eq_zero_iff := endTraceNorm_eq_zero_iff eE
  opNorm_le_traceNorm := endTraceNorm_opNorm_le eE
  isTraceClass_zero := endTraceClass_zero eE
  isTraceClass_add := endTraceClass_add
  isTraceClass_sub := endTraceClass_sub
  isTraceClass_smul := endTraceClass_smul
  isTraceClass_comp_left := endTraceClass_comp_left
  isTraceClass_comp_right := endTraceClass_comp_right
  traceNorm_add_le := endTraceNorm_add_le
  traceNorm_smul := endTraceNorm_smul
  traceNorm_comp_left_le := endTraceNorm_comp_left_le
  traceNorm_comp_right_le := endTraceNorm_comp_right_le
  isTraceClass_of_finiteRank := fun hF => endTraceClass_of_finiteRank eE hF
  exists_finiteRank_approx := fun hA ε hε => endTraceClass_exists_finiteRank_approx eE hA ε hε
  norm_finiteRankDet_le_exp_traceNorm := norm_finiteRankDet_le_exp_endTraceNorm eE

end ProjectiveTraceIdealInstance

section HardySpaceDischarge

/-- Canonical unitary equivalence `H₋ ≃ₗᵢ[ℂ] H₊` mapping `e_{-(n+1)} ↦ e_n`. -/
noncomputable def hardyMinusToPlus :
    hardyPolarization.HMinus ≃ₗᵢ[ℂ] hardyPolarization.HPlus :=
  hardyMinusBasis.repr.trans hardyPlusBasis.repr.symm

/-- **Unconditional `[TraceIdealNorm hardyPolarization.HPlus]` Instance (`QG-ENG-10d`):**
Instantiates `TraceIdealNorm` on the Hardy space `H₊ ≤ L²(S¹, ℂ)` with zero axioms. -/
@[blueprint "def:satograssmannian-traceidealinstance-insttraceidealnormhardyplus" (title := "satograssmannian-traceidealinstance: instTraceIdealNormHardyPlus")]
noncomputable instance instTraceIdealNormHardyPlus :
    TraceIdealNorm hardyPolarization.HPlus :=
  instTraceIdealNormOfHilbertBasis hardyPlusBasis

/-- **Exact Ideal Inclusion `TraceClassIdeal ⊆ IsTraceClass` on Hardy `H₊`:**
Every trace-class operator factoring through `HCircle = H₊ ⊕ H₋` belongs to
`TraceIdealNorm.IsTraceClass` on `hardyPolarization.HPlus`. -/
@[blueprint "the:satograssmannian-traceidealinstance-hardy-traceclassideal-subset-istraceclass" (title := "satograssmannian-traceidealinstance: hardy_traceClassIdeal_subset_isTraceClass")]
theorem hardy_traceClassIdeal_subset_isTraceClass :
    ∀ T ∈ TraceClassIdeal hardyPolarization hardyPlusBasis hardyMinusBasis,
      TraceIdealNorm.IsTraceClass T := by
  intro T hT
  refine Submodule.span_induction
    (p := fun T _ => TraceIdealNorm.IsTraceClass T) ?_
    TraceIdealNorm.isTraceClass_zero
    (fun _ _ _ _ h1 h2 => TraceIdealNorm.isTraceClass_add h1 h2)
    (fun c _ _ h1 => TraceIdealNorm.isTraceClass_smul c h1) hT
  rintro _ ⟨A, B, hA, hB, rfl⟩
  let A1 : hardyPolarization.HPlus →L[ℂ] hardyPolarization.HPlus :=
    A.comp hardyPolarization.HPlus.subtypeL
  let B1 : hardyPolarization.HPlus →L[ℂ] hardyPolarization.HPlus :=
    hardyPolarization.HPlus.orthogonalProjectionOnto.comp B
  let A2 : hardyPolarization.HPlus →L[ℂ] hardyPolarization.HPlus :=
    (A.comp hardyPolarization.HMinus.subtypeL).comp
      (hardyMinusToPlus.symm : hardyPolarization.HPlus →L[ℂ] hardyPolarization.HMinus)
  let B2 : hardyPolarization.HPlus →L[ℂ] hardyPolarization.HPlus :=
    (hardyMinusToPlus : hardyPolarization.HMinus →L[ℂ] hardyPolarization.HPlus).comp
      (hardyPolarization.HMinus.orthogonalProjectionOnto.comp B)
  have hA1 : IsHS hardyPlusBasis A1 := by
    unfold IsHS at hA ⊢
    refine (hA.comp_injective Sum.inl_injective).congr fun n => ?_
    have he : polarizedBasis hardyPolarization hardyPlusBasis hardyMinusBasis (Sum.inl n) =
        (hardyPlusBasis n : HCircle) := by simp [polarizedBasis]
    dsimp only [Function.comp_def]
    rw [he]; rfl
  have hB1 : IsHS hardyPlusBasis B1 := hB.comp_left _
  have hA2M : IsHS hardyMinusBasis (A.comp hardyPolarization.HMinus.subtypeL) := by
    unfold IsHS at hA ⊢
    refine (hA.comp_injective Sum.inr_injective).congr fun n => ?_
    have he : polarizedBasis hardyPolarization hardyPlusBasis hardyMinusBasis (Sum.inr n) =
        (hardyMinusBasis n : HCircle) := by simp [polarizedBasis]
    dsimp only [Function.comp_def]
    rw [he]; rfl
  have hA2 : IsHS hardyPlusBasis A2 := by
    unfold IsHS at hA2M ⊢
    refine hA2M.congr fun n => ?_
    change ‖A (hardyPolarization.HMinus.subtypeL (hardyMinusBasis n))‖ ^ 2 =
      ‖A (hardyPolarization.HMinus.subtypeL (hardyMinusToPlus.symm (hardyPlusBasis n)))‖ ^ 2
    have hEq : hardyMinusToPlus.symm (hardyPlusBasis n) = hardyMinusBasis n := by
      change hardyMinusBasis.repr.symm (hardyPlusBasis.repr (hardyPlusBasis n)) = hardyMinusBasis n
      rw [HilbertBasis.repr_self, ← HilbertBasis.repr_self hardyMinusBasis n,
        LinearIsometryEquiv.symm_apply_apply]
    rw [hEq]
  have hB2 : IsHS hardyPlusBasis B2 :=
    (hB.comp_left _).comp_left _
  have hSplit : A.comp B = A1.comp B1 + A2.comp B2 := by
    apply ContinuousLinearMap.ext; intro x
    have hOrth : B x = (hardyPolarization.HPlus.orthogonalProjectionOnto (B x) : HCircle) +
        (hardyPolarization.HMinus.orthogonalProjectionOnto (B x) : HCircle) := by
      have hsub : B x - (hardyPolarization.HPlus.orthogonalProjectionOnto (B x) : HCircle) ∈
          hardyPolarization.HMinus := by
        rw [hardyPolarization.ortho_eq]
        exact Submodule.sub_starProjection_mem_orthogonal (B x)
      have hproj : (hardyPolarization.HMinus.orthogonalProjectionOnto (B x) : HCircle) =
          B x - (hardyPolarization.HPlus.orthogonalProjectionOnto (B x) : HCircle) := by
        have h1 : B x = (hardyPolarization.HPlus.orthogonalProjectionOnto (B x) : HCircle) +
            (B x - (hardyPolarization.HPlus.orthogonalProjectionOnto (B x) : HCircle)) :=
          (add_sub_cancel _ _).symm
        have h2 : hardyPolarization.HMinus.orthogonalProjectionOnto (B x) =
            0 + ⟨B x - (hardyPolarization.HPlus.orthogonalProjectionOnto (B x) : HCircle), hsub⟩ := by
          conv_lhs => rw [h1]
          rw [map_add, orthoProj_minus_of_mem_plus hardyPolarization]
          congr 1
          exact Submodule.orthogonalProjectionOnto_mem_subspace_eq_self ⟨_, hsub⟩
        have h3 := congrArg Subtype.val h2
        simpa using h3
      rw [hproj]; abel
    change A (B x) = A (hardyPolarization.HPlus.orthogonalProjectionOnto (B x) : HCircle) +
      A (hardyMinusToPlus.symm (hardyMinusToPlus (hardyPolarization.HMinus.orthogonalProjectionOnto (B x))) : HCircle)
    rw [LinearIsometryEquiv.symm_apply_apply]
    conv_lhs => rw [hOrth]
    rw [map_add]
  rw [hSplit]
  exact endTraceClass_add
    ⟨[(A1, B1)], fun p hp => by simp only [List.mem_singleton] at hp; subst hp; exact ⟨hA1, hB1⟩,
      by simp [listCompSum]⟩
    ⟨[(A2, B2)], fun p hp => by simp only [List.mem_singleton] at hp; subst hp; exact ⟨hA2, hB2⟩,
      by simp [listCompSum]⟩

end HardySpaceDischarge

end Signals.SatoGrassmannian.TraceIdealInstance
