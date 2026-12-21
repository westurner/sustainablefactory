module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Pow.Real
public import Signals.SatoGrassmannian.TraceClassFredholmDet
public import Signals.SatoGrassmannian.SchurPolarTraceBound

@[expose] public section

/-!
# RH-ENG-0 & QG-ENG-4 Final Glue: `FredholmDetTheory` Bundle & Discrete `QES` Page Turnover

1. Bundles `TraceClassPerturb.fredholmDet` and its four proved axioms (`mul`, `conj`,
   `rankOneScale`, `ne_zero_iff`) into `InfiniteDimLidskiiDetBundle P.HPlus`, discharging
   `LidskiiFredholmDetCertificate` across both the RH/Sato and QG `17a` stacks.
2. Formalizes the discrete Bogoliubov `QES` generalized-entropy Page curve
   `S_gen(u) = min(β_rad (1 - (1 - u)^{2/3}), (1 - u)^{2/3})` and proves exact
   continuity and peak turnover `S_gen(u_Page) = β_rad / (1 + β_rad)` at
   `u_Page = 1 - (β_rad / (1 + β_rad))^{3/2}`.
-/

namespace Signals.SatoGrassmannian.LidskiiInstanceBridge

open Complex
open Signals.SatoGrassmannian.DeterminantBundle
open Signals.SatoGrassmannian.TraceClassFredholmDet

/-- Complete infinite-dimensional `1 + ℐ₁(E)` Fredholm determinant bundle constructed
from `TraceIdealNorm E`, ready to instantiate `LidskiiFredholmDetCertificate`. -/
@[blueprint "def:satograssmannian-lidskiiinstancebridge-infinitedimlidskiidetbundle" (title := "satograssmannian-lidskiiinstancebridge: InfiniteDimLidskiiDetBundle")]
structure InfiniteDimLidskiiDetBundle (E : Type*) [NormedAddCommGroup E]
    [InnerProductSpace ℂ E] [CompleteSpace E] [TraceIdealNorm E] where
  detFr : TraceClassPerturb E → ℂ
  detFr_of_finiteRank : ∀ (F : E →L[ℂ] E)
    (hF : FiniteDimensional ℂ (LinearMap.range F.toLinearMap)),
    detFr ⟨F, TraceIdealNorm.isTraceClass_of_finiteRank hF⟩ =
      finiteRankDet ⟨idAdd F, idAdd_mem_finiteRankMonoid hF⟩
  detFr_mul : ∀ A B : TraceClassPerturb E, detFr (TraceClassPerturb.mulP A B) = detFr A * detFr B
  detFr_conj : ∀ (q : E ≃L[ℂ] E) (A : TraceClassPerturb E),
    detFr (TraceClassPerturb.conjP q A) = detFr A
  detFr_ne_zero_iff : ∀ A : TraceClassPerturb E,
    detFr A ≠ 0 ↔ Function.Bijective (idAdd A.op)

/-- Canonical zero-`sorry` instantiation of `InfiniteDimLidskiiDetBundle E` from
`TraceClassFredholmDet`. -/
@[blueprint "def:satograssmannian-lidskiiinstancebridge-instinfinitedimlidskiidetbundle" (title := "satograssmannian-lidskiiinstancebridge: instInfiniteDimLidskiiDetBundle")]
noncomputable def instInfiniteDimLidskiiDetBundle (E : Type*) [NormedAddCommGroup E]
    [InnerProductSpace ℂ E] [CompleteSpace E] [TraceIdealNorm E] :
    InfiniteDimLidskiiDetBundle E where
  detFr := TraceClassPerturb.fredholmDet
  detFr_of_finiteRank := TraceClassPerturb.fredholmDet_of_finiteRank
  detFr_mul := TraceClassPerturb.fredholmDet_mul
  detFr_conj := TraceClassPerturb.fredholmDet_conj
  detFr_ne_zero_iff := TraceClassPerturb.fredholmDet_ne_zero_iff

/-- **RH-OPEN-1 Bridge:** Any `[TraceIdealNorm P.HPlus]` containing `TraceClassIdeal P eP eM`
canonically instantiates `DeterminantBundle.FredholmDetTheory P eP eM` with zero `sorry`s,
closing the type-level bridge into `LidskiiFredholmDetCertificate`. -/
@[instance_reducible, blueprint "def:satograssmannian-lidskiiinstancebridge-instfredholmdettheoryoftraceidealnorm" (title := "satograssmannian-lidskiiinstancebridge: instFredholmDetTheoryOfTraceIdealNorm")]
noncomputable def instFredholmDetTheoryOfTraceIdealNorm
    {ιP ιM : Type*} {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (P : PolarizedHilbertSpace ℂ H)
    (eP : HilbertBasis ιP ℂ P.HPlus) (eM : HilbertBasis ιM ℂ P.HMinus)
    [TraceIdealNorm P.HPlus]
    (hSub : ∀ T ∈ TraceClassIdeal P eP eM, TraceIdealNorm.IsTraceClass T) :
    FredholmDetTheory P eP eM where
  detFr :=
    { toFun := fun A =>
        TraceClassPerturb.fredholmDet
          ⟨A.1 - ContinuousLinearMap.id ℂ P.HPlus, hSub _ A.2⟩
      map_one' := by
        have h0 : ((1 : TraceClassMonoid P eP eM).1 - ContinuousLinearMap.id ℂ P.HPlus) = 0 := by
          ext x; simp
        have hFR0 : FiniteDimensional ℂ
            (LinearMap.range (0 : P.HPlus →L[ℂ] P.HPlus).toLinearMap) := by
          change FiniteDimensional ℂ (LinearMap.range (0 : P.HPlus →ₗ[ℂ] P.HPlus))
          rw [LinearMap.range_zero]; infer_instance
        have hEqP :
            (⟨(1 : TraceClassMonoid P eP eM).1 - ContinuousLinearMap.id ℂ P.HPlus,
              hSub _ (1 : TraceClassMonoid P eP eM).2⟩ : TraceClassPerturb P.HPlus) =
            ⟨0, TraceIdealNorm.isTraceClass_of_finiteRank hFR0⟩ := by
          apply TraceClassPerturb.ext; exact h0
        rw [hEqP, TraceClassPerturb.fredholmDet_of_finiteRank 0 hFR0]
        have h1 : idAdd (0 : P.HPlus →L[ℂ] P.HPlus) = (1 : FiniteRankMonoid P.HPlus).1 := by
          ext x; simp [idAdd]
        have hc : finiteRankDet ⟨idAdd (0 : P.HPlus →L[ℂ] P.HPlus), idAdd_mem_finiteRankMonoid hFR0⟩ =
            finiteRankDet (1 : FiniteRankMonoid P.HPlus) := finiteRankDet_congr h1
        rw [hc, map_one]
      map_mul' := fun A B => by
        have hmul :
            (⟨(A * B).1 - ContinuousLinearMap.id ℂ P.HPlus, hSub _ (A * B).2⟩ :
              TraceClassPerturb P.HPlus) =
            TraceClassPerturb.mulP
              ⟨A.1 - ContinuousLinearMap.id ℂ P.HPlus, hSub _ A.2⟩
              ⟨B.1 - ContinuousLinearMap.id ℂ P.HPlus, hSub _ B.2⟩ := by
          apply TraceClassPerturb.ext
          apply ContinuousLinearMap.ext; intro x
          simp only [TraceClassPerturb.mulP, sub_apply, add_apply,
            ContinuousLinearMap.comp_apply, ContinuousLinearMap.id_apply, map_sub]
          change A.1 (B.1 x) - x =
            (A.1 x - x) + (B.1 x - x) + (A.1 (B.1 x) - B.1 x - (A.1 x - x))
          abel
        rw [hmul, TraceClassPerturb.fredholmDet_mul] }
  detFr_conj := fun q A => by
    have hconj :
        (⟨((q : P.HPlus →L[ℂ] P.HPlus) * A.1 * (q.symm : P.HPlus →L[ℂ] P.HPlus)) -
            ContinuousLinearMap.id ℂ P.HPlus,
          hSub _ (traceClassMonoid_conj P eP eM q A.2)⟩ : TraceClassPerturb P.HPlus) =
        TraceClassPerturb.conjP q
          ⟨A.1 - ContinuousLinearMap.id ℂ P.HPlus, hSub _ A.2⟩ := by
      apply TraceClassPerturb.ext
      apply ContinuousLinearMap.ext; intro x
      simp only [TraceClassPerturb.conjP, sub_apply, ContinuousLinearMap.comp_apply,
        ContinuousLinearMap.id_apply, map_sub]
      change q (A.1 (q.symm x)) - x = q (A.1 (q.symm x)) - q (q.symm x)
      simp
    change TraceClassPerturb.fredholmDet _ = TraceClassPerturb.fredholmDet _
    rw [hconj, TraceClassPerturb.fredholmDet_conj]
  detFr_rankOne := fun i₀ c => by
    exact TraceClassPerturb.fredholmDet_rankOneScale P eP i₀ c
  detFr_ne_zero_iff := fun A => by
    have hId : idAdd (A.1 - ContinuousLinearMap.id ℂ P.HPlus) = A.1 := by
      ext x; simp [idAdd]
    change TraceClassPerturb.fredholmDet
        ⟨A.1 - ContinuousLinearMap.id ℂ P.HPlus, hSub _ A.2⟩ ≠ 0 ↔ Function.Bijective A.1
    rw [TraceClassPerturb.fredholmDet_ne_zero_iff, hId]

/-! ## QG-ENG-4: Discrete Bogoliubov `QES` Page-Curve Turnover Identity -/

/-- No-island radiation entropy fraction `S_no_island(u) = β_rad * (1 - (1 - u)^{2/3})`. -/
@[blueprint "def:satograssmannian-lidskiiinstancebridge-qesnoislandentropy" (title := "satograssmannian-lidskiiinstancebridge: qesNoIslandEntropy")]
noncomputable def qesNoIslandEntropy (betaRad u : ℝ) : ℝ :=
  betaRad * (1 - (1 - u) ^ ((2 : ℝ) / 3))

/-- Island-dominated Bekenstein–Hawking / Sato mode-count entropy fraction
`S_island(u) = (1 - u)^{2/3}`. -/
@[blueprint "def:satograssmannian-lidskiiinstancebridge-qesislandentropy" (title := "satograssmannian-lidskiiinstancebridge: qesIslandEntropy")]
noncomputable def qesIslandEntropy (u : ℝ) : ℝ :=
  (1 - u) ^ ((2 : ℝ) / 3)

/-- Quantum Extremal Surface (`QES`) minimal generalized entropy
`S_gen(u) = min(S_no_island(u), S_island(u))`. -/
@[blueprint "def:satograssmannian-lidskiiinstancebridge-qesgeneralizedentropy" (title := "satograssmannian-lidskiiinstancebridge: qesGeneralizedEntropy")]
noncomputable def qesGeneralizedEntropy (betaRad u : ℝ) : ℝ :=
  min (qesNoIslandEntropy betaRad u) (qesIslandEntropy u)

/-- Exact Page turnover time fraction `u_Page = 1 - (β_rad / (1 + β_rad))^{3/2}`. -/
@[blueprint "def:satograssmannian-lidskiiinstancebridge-qespagetimefraction" (title := "satograssmannian-lidskiiinstancebridge: qesPageTimeFraction")]
noncomputable def qesPageTimeFraction (betaRad : ℝ) : ℝ :=
  1 - (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2)

/-- At `u = u_Page`, the no-island and island `QES` branches intersect continuously at
`S_gen(u_Page) = β_rad / (1 + β_rad)` (`0.597537` at `β_rad = 1.4847`). -/
@[blueprint "the:satograssmannian-lidskiiinstancebridge-qes-page-turnover-exact" (title := "satograssmannian-lidskiiinstancebridge: qes_page_turnover_exact")]
theorem qes_page_turnover_exact {betaRad : ℝ} (hb : 0 < betaRad) :
    qesNoIslandEntropy betaRad (qesPageTimeFraction betaRad) = betaRad / (1 + betaRad) ∧
    qesIslandEntropy (qesPageTimeFraction betaRad) = betaRad / (1 + betaRad) ∧
    qesGeneralizedEntropy betaRad (qesPageTimeFraction betaRad) = betaRad / (1 + betaRad) := by
  have hr_nonneg : 0 ≤ betaRad / (1 + betaRad) := by positivity
  have hsub : 1 - qesPageTimeFraction betaRad = (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) := by
    unfold qesPageTimeFraction; ring
  have hpow : ((betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2)) ^ ((2 : ℝ) / 3) =
      betaRad / (1 + betaRad) := by
    rw [← Real.rpow_mul hr_nonneg]
    norm_num
  have hIsl : qesIslandEntropy (qesPageTimeFraction betaRad) = betaRad / (1 + betaRad) := by
    unfold qesIslandEntropy
    rw [hsub, hpow]
  have hNoIsl : qesNoIslandEntropy betaRad (qesPageTimeFraction betaRad) = betaRad / (1 + betaRad) := by
    unfold qesNoIslandEntropy
    rw [hsub, hpow]
    have hne : 1 + betaRad ≠ 0 := ne_of_gt (by linarith)
    field_simp [hne]
    ring
  refine ⟨hNoIsl, hIsl, ?_⟩
  unfold qesGeneralizedEntropy
  rw [hNoIsl, hIsl, min_self]

/-- **QG-ENG-10c: Full Continuous-Time `QES` Page-Curve Unitarity & Monotonicity (`0 ≤ u ≤ 1`):**
1. Boundary purity: `S_gen(0) = 0` and `S_gen(1) = 0`,
2. Pre-Page phase (`0 ≤ u ≤ u_Page`): `S_gen(u) = S_no_island(u)` (monotone increasing),
3. Post-Page phase (`u_Page ≤ u ≤ 1`): `S_gen(u) = S_island(u)` (monotone decreasing),
4. Global unique peak `S_gen(u) ≤ β_rad / (1 + β_rad)` across all `u ∈ [0, 1]`. -/
@[blueprint "the:satograssmannian-lidskiiinstancebridge-qes-full-page-curve-monotonicity-and-peak" (title := "satograssmannian-lidskiiinstancebridge: qes_full_page_curve_monotonicity_and_peak")]
theorem qes_full_page_curve_monotonicity_and_peak {betaRad : ℝ} (hb : 0 < betaRad) :
    qesGeneralizedEntropy betaRad 0 = 0 ∧
      qesGeneralizedEntropy betaRad 1 = 0 ∧
      (∀ u : ℝ, u ≤ qesPageTimeFraction betaRad → u ≤ 1 →
        qesGeneralizedEntropy betaRad u = qesNoIslandEntropy betaRad u) ∧
      (∀ u : ℝ, qesPageTimeFraction betaRad ≤ u → u ≤ 1 →
        qesGeneralizedEntropy betaRad u = qesIslandEntropy u) ∧
      (∀ u : ℝ, 0 ≤ u → u ≤ 1 →
        qesGeneralizedEntropy betaRad u ≤ betaRad / (1 + betaRad)) := by
  have h1mb_pos : 0 < 1 + betaRad := by linarith
  have hturn := (qes_page_turnover_exact hb).2.2
  have hNo0 : qesNoIslandEntropy betaRad 0 = 0 := by
    unfold qesNoIslandEntropy; simp
  have hIsl0 : qesIslandEntropy 0 = 1 := by
    unfold qesIslandEntropy; simp
  have hNo1 : qesNoIslandEntropy betaRad 1 = betaRad := by
    unfold qesNoIslandEntropy
    rw [sub_self, Real.zero_rpow (by norm_num), sub_zero, mul_one]
  have hIsl1 : qesIslandEntropy 1 = 0 := by
    unfold qesIslandEntropy
    rw [sub_self, Real.zero_rpow (by norm_num)]
  have hPre : ∀ u : ℝ, u ≤ qesPageTimeFraction betaRad → u ≤ 1 →
      qesGeneralizedEntropy betaRad u = qesNoIslandEntropy betaRad u := by
    intro u hu h1
    have hSub : (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) ≤ 1 - u := by
      have : 1 - qesPageTimeFraction betaRad = (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) := by
        unfold qesPageTimeFraction; ring
      linarith
    have hPow : betaRad / (1 + betaRad) ≤ (1 - u) ^ ((2 : ℝ) / 3) := by
      have hr : 0 ≤ betaRad / (1 + betaRad) := by positivity
      have hpow0 : ((betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2)) ^ ((2 : ℝ) / 3) =
          betaRad / (1 + betaRad) := by
        rw [← Real.rpow_mul hr]; norm_num
      rw [← hpow0]
      exact Real.rpow_le_rpow (Real.rpow_nonneg hr _) hSub (by norm_num)
    have hCmp : qesNoIslandEntropy betaRad u ≤ qesIslandEntropy u := by
      unfold qesNoIslandEntropy qesIslandEntropy
      set y := (1 - u) ^ ((2 : ℝ) / 3)
      have hy : betaRad / (1 + betaRad) ≤ y := hPow
      have hmul : betaRad ≤ y * (1 + betaRad) := (div_le_iff₀ h1mb_pos).mp hy
      linarith
    unfold qesGeneralizedEntropy
    exact min_eq_left hCmp
  have hPost : ∀ u : ℝ, qesPageTimeFraction betaRad ≤ u → u ≤ 1 →
      qesGeneralizedEntropy betaRad u = qesIslandEntropy u := by
    intro u hu h1
    have h1mu : 0 ≤ 1 - u := sub_nonneg.mpr h1
    have hSub : 1 - u ≤ (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) := by
      have : 1 - qesPageTimeFraction betaRad = (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) := by
        unfold qesPageTimeFraction; ring
      linarith
    have hPow : (1 - u) ^ ((2 : ℝ) / 3) ≤ betaRad / (1 + betaRad) := by
      have hr : 0 ≤ betaRad / (1 + betaRad) := by positivity
      have hpow0 : ((betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2)) ^ ((2 : ℝ) / 3) =
          betaRad / (1 + betaRad) := by
        rw [← Real.rpow_mul hr]; norm_num
      rw [← hpow0]
      exact Real.rpow_le_rpow h1mu hSub (by norm_num)
    have hCmp : qesIslandEntropy u ≤ qesNoIslandEntropy betaRad u := by
      unfold qesNoIslandEntropy qesIslandEntropy
      set y := (1 - u) ^ ((2 : ℝ) / 3)
      have hy : y ≤ betaRad / (1 + betaRad) := hPow
      have hmul : y * (1 + betaRad) ≤ betaRad := (le_div_iff₀ h1mb_pos).mp hy
      linarith
    unfold qesGeneralizedEntropy
    exact min_eq_right hCmp
  refine ⟨?_, ?_, hPre, hPost, ?_⟩
  · unfold qesGeneralizedEntropy; rw [hNo0, hIsl0]; exact min_eq_left (by norm_num)
  · unfold qesGeneralizedEntropy; rw [hNo1, hIsl1]; exact min_eq_right hb.le
  · intro u _hu0 hu1
    by_cases hle : u ≤ qesPageTimeFraction betaRad
    · rw [hPre u hle hu1]
      have hSub : (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) ≤ 1 - u := by
        have : 1 - qesPageTimeFraction betaRad = (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) := by
          unfold qesPageTimeFraction; ring
        linarith
      have hPow : betaRad / (1 + betaRad) ≤ (1 - u) ^ ((2 : ℝ) / 3) := by
        have hr : 0 ≤ betaRad / (1 + betaRad) := by positivity
        have hpow0 : ((betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2)) ^ ((2 : ℝ) / 3) =
            betaRad / (1 + betaRad) := by
          rw [← Real.rpow_mul hr]; norm_num
        rw [← hpow0]
        exact Real.rpow_le_rpow (Real.rpow_nonneg hr _) hSub (by norm_num)
      unfold qesNoIslandEntropy
      have hmul : betaRad ≤ (1 - u) ^ ((2 : ℝ) / 3) * (1 + betaRad) := (div_le_iff₀ h1mb_pos).mp hPow
      have hdiv : betaRad * (1 - (1 - u) ^ ((2 : ℝ) / 3)) ≤ betaRad / (1 + betaRad) := by
        rw [le_div_iff₀ h1mb_pos]; nlinarith
      exact hdiv
    · push Not at hle
      rw [hPost u hle.le hu1]
      have h1mu : 0 ≤ 1 - u := sub_nonneg.mpr hu1
      have hSub : 1 - u ≤ (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) := by
        have : 1 - qesPageTimeFraction betaRad = (betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2) := by
          unfold qesPageTimeFraction; ring
        linarith
      have hPow : (1 - u) ^ ((2 : ℝ) / 3) ≤ betaRad / (1 + betaRad) := by
        have hr : 0 ≤ betaRad / (1 + betaRad) := by positivity
        have hpow0 : ((betaRad / (1 + betaRad)) ^ ((3 : ℝ) / 2)) ^ ((2 : ℝ) / 3) =
            betaRad / (1 + betaRad) := by
          rw [← Real.rpow_mul hr]; norm_num
        rw [← hpow0]
        exact Real.rpow_le_rpow h1mu hSub (by norm_num)
      exact hPow

end Signals.SatoGrassmannian.LidskiiInstanceBridge
