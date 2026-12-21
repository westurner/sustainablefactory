module

public import Architect
public import Mathlib.NumberTheory.EulerProduct.DirichletLSeries
public import Mathlib.NumberTheory.Harmonic.ZetaAsymp
public import Mathlib.NumberTheory.LSeries.Nonvanishing
public import Mathlib.NumberTheory.LSeries.RiemannZeta
public import Signals.SatoGrassmannian.AdelicRenormalization
public import Signals.SatoGrassmannian.AlpogeRHBridge
public import Signals.SatoGrassmannian.AutomorphicGLNWeil
public import Signals.SatoGrassmannian.ConnesProlateOperator
public import Signals.SatoGrassmannian.RemainingGaps
public import Signals.SatoGrassmannian.RHGaps

@[expose] public section

/-!
# Concrete Mathlib Classical RH Closure Bridge (`RH-1`–`RH-4`)

Wires the Stage-5 executable reductions in `AutomorphicGLNWeil`, `ConnesProlateOperator`,
`AdelicRenormalization`, and `AlpogeRHBridge` directly to Mathlib's concrete
`riemannZeta`, `completedRiemannZeta`, `completedRiemannZeta₀`, and `_root_.RiemannHypothesis`:

1. **RH-1 (`NonTrivialRiemannZetaZero`, `riemannXi`, `riemannXiSpectral`, `riemannZetaAutomorphicData`):**
   Defines the genuinely entire Riemann xi function
   `riemannXi s = (1 / 2) * s * (s - 1) * completedRiemannZeta₀ s + 1 / 2`
   (avoiding removable-singularity artifacts at `s = 0, 1`), proves `riemannXi s = 0 ↔ NonTrivialRiemannZetaZero s`
   for all `s : ℂ`, constructs the concrete `GL₁` `AutomorphicLData 1` for `riemannZeta`, and proves
   `AllRealZeros riemannXiSpectral ↔ _root_.RiemannHypothesis` and
   `Nonempty (AlpogeRHWitness NonTrivialRiemannZetaZero) ↔ _root_.RiemannHypothesis`.
2. **RH-2 (Stage `A5-Core` at `N = 1` `↔` `_root_.RiemannHypothesis`):**
   Proves `riemannHypothesis_iff_pair_li_nonneg` and `riemannHypothesis_of_a5_pair_li_nonneg`.
3. **RH-3 (Stage `B5-Core` `⇒` `_root_.RiemannHypothesis` & `Λ_dBN = 0`):**
   Proves `riemannHypothesis_of_b5_semilocal_weyl_witness`,
   `riemannHypothesis_of_spectral_realization`, and
   `dbn_eq_zero_and_riemannHypothesis_of_b5_semilocal_weyl_witness`.
4. **RH-4 (Stage `C5-Core` `⇒` Concrete Euler Product & Counterterm RH Criterion):**
   Connects `weierstrassE1` to Mathlib's `riemannZeta_eulerProduct_hasProd` on `Re(s) > 1`,
   proves `riemannXi_eq_zero_iff_c5_counterterm_tendsto_zero`,
   `riemannHypothesis_of_c5_counterterm_nonvanishing_right_half`, and
   `classical_rh_master_equivalences`.

No open Millennium core (`A5-Core`, `B5-Core`, `C5-Core`, `_root_.RiemannHypothesis`) is
axiomatized here.
-/

namespace Signals.SatoGrassmannian.ClassicalRHBridge

open Complex Filter
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.RemainingGaps
open Signals.SatoGrassmannian.AlpogeRHBridge
open Signals.SatoGrassmannian.AutomorphicGLNWeil
open Signals.SatoGrassmannian.ConnesProlateOperator
open Signals.SatoGrassmannian.AdelicRenormalization

/-! ## Stage RH-1: Concrete Mathlib `riemannZeta`, Entire `riemannXi`, & `AutomorphicLData 1` -/

/-- Exact nontrivial zero predicate matching Mathlib's `_root_.RiemannHypothesis`. -/
@[blueprint "def:satograssmannian-classicalrhbridge-nontrivialriemannzetazero" (title := "satograssmannian-classicalrhbridge: NonTrivialRiemannZetaZero")]
def NonTrivialRiemannZetaZero (s : ℂ) : Prop :=
  riemannZeta s = 0 ∧ (¬∃ n : ℕ, s = -2 * ((n : ℂ) + 1)) ∧ s ≠ 1

/-- Every nontrivial zero of Mathlib's `riemannZeta` lies strictly inside the open critical
strip `0 < Re(s) < 1` (via Hadamard–de la Vallée Poussin nonvanishing on `Re(s) ≥ 1` and
Mathlib's trivial-zero characterization on `Re(s) ≤ 0`). -/
@[blueprint "the:satograssmannian-classicalrhbridge-nontrivial-in-strip" (title := "satograssmannian-classicalrhbridge: nonTrivialRiemannZetaZero_in_strip")]
theorem nonTrivialRiemannZetaZero_in_strip {s : ℂ} (hs : NonTrivialRiemannZetaZero s) :
    0 < s.re ∧ s.re < 1 := by
  refine ⟨?_, ?_⟩
  · by_contra hle
    push Not at hle
    have htriv : ∃ n : ℕ, s = -2 * ((n : ℂ) + 1) :=
      (riemannZeta_eq_zero_iff_of_re_nonpos hle).mp hs.1
    exact hs.2.1 htriv
  · by_contra hge
    push Not at hge
    exact riemannZeta_ne_zero_of_one_le_re hge hs.1

/-- Every nontrivial zero of `riemannZeta` is nonzero. -/
@[blueprint "the:satograssmannian-classicalrhbridge-nontrivial-ne-zero" (title := "satograssmannian-classicalrhbridge: nonTrivialRiemannZetaZero_ne_zero")]
theorem nonTrivialRiemannZetaZero_ne_zero {s : ℂ} (hs : NonTrivialRiemannZetaZero s) :
    s ≠ 0 := by
  have hpos := (nonTrivialRiemannZetaZero_in_strip hs).1
  intro h0
  simp [h0] at hpos

/-- On `Re(s) > 0`, `riemannZeta s = 0` iff `completedRiemannZeta s = 0`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-completed-zero-iff-zeta-zero" (title := "satograssmannian-classicalrhbridge: completedRiemannZeta_eq_zero_iff_riemannZeta_eq_zero_of_re_pos")]
theorem completedRiemannZeta_eq_zero_iff_riemannZeta_eq_zero_of_re_pos {s : ℂ} (hs : 0 < s.re) :
    completedRiemannZeta s = 0 ↔ riemannZeta s = 0 := by
  have hne0 : s ≠ 0 := by intro h; simp [h] at hs
  rw [riemannZeta_def_of_ne_zero hne0, div_eq_zero_iff]
  have hG : Complex.Gammaℝ s ≠ 0 := Complex.Gammaℝ_ne_zero_of_re_pos hs
  simp [hG]

/-- The genuinely entire Riemann xi function
`ξ(s) = (1/2) s (s - 1) Λ₀(s) + 1/2`, agreeing with `(1/2) s (s - 1) Λ(s)` away from
`s ∈ {0, 1}` and taking the nonzero value `1/2` at `s = 0` and `s = 1`. -/
@[blueprint "def:satograssmannian-classicalrhbridge-riemannxi" (title := "satograssmannian-classicalrhbridge: riemannXi")]
noncomputable def riemannXi (s : ℂ) : ℂ :=
  (1 / 2 : ℂ) * s * (s - 1) * completedRiemannZeta₀ s + (1 / 2 : ℂ)

/-- `riemannXi` is entire on `ℂ`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-differentiable-riemannxi" (title := "satograssmannian-classicalrhbridge: differentiable_riemannXi")]
theorem differentiable_riemannXi : Differentiable ℂ riemannXi := by
  unfold riemannXi
  exact (((((differentiable_const (1 / 2 : ℂ)).mul differentiable_id).mul
    (differentiable_id.sub (differentiable_const 1))).mul
    differentiable_completedZeta₀).add (differentiable_const (1 / 2 : ℂ)))

/-- Away from `s = 0` and `s = 1`, `riemannXi s = (1/2) s (s - 1) completedRiemannZeta s`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-riemannxi-eq-completed" (title := "satograssmannian-classicalrhbridge: riemannXi_eq_mul_completedRiemannZeta")]
theorem riemannXi_eq_mul_completedRiemannZeta {s : ℂ} (h0 : s ≠ 0) (h1 : s ≠ 1) :
    riemannXi s = (1 / 2 : ℂ) * s * (s - 1) * completedRiemannZeta s := by
  unfold riemannXi
  rw [completedRiemannZeta_eq s]
  have h1s : (1 : ℂ) - s ≠ 0 := sub_ne_zero.mpr (Ne.symm h1)
  field_simp [h0, h1s]
  ring

@[simp] theorem riemannXi_zero : riemannXi 0 = (1 / 2 : ℂ) := by
  simp [riemannXi]

@[simp] theorem riemannXi_one : riemannXi 1 = (1 / 2 : ℂ) := by
  simp [riemannXi]

/-- Functional equation `ξ(1 - s) = ξ(s)` for all `s : ℂ`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-riemannxi-one-sub" (title := "satograssmannian-classicalrhbridge: riemannXi_one_sub")]
theorem riemannXi_one_sub (s : ℂ) : riemannXi (1 - s) = riemannXi s := by
  unfold riemannXi
  rw [completedRiemannZeta₀_one_sub s]
  ring

/-- Schwarz reflection / complex conjugation symmetry `ξ(conj s) = conj (ξ s)` for all `s : ℂ`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-riemannxi-conj" (title := "satograssmannian-classicalrhbridge: riemannXi_conj")]
theorem riemannXi_conj (s : ℂ) : riemannXi (starRingEnd ℂ s) = starRingEnd ℂ (riemannXi s) := by
  by_cases hs0 : s = 0
  · subst hs0; simp [map_ofNat]
  · by_cases hs1 : s = 1
    · subst hs1; simp [map_ofNat]
    · have hcs0 : starRingEnd ℂ s ≠ 0 := by
        intro h; exact hs0 ((map_eq_zero (starRingEnd ℂ)).mp h)
      have hcs1 : starRingEnd ℂ s ≠ 1 := by
        intro h
        apply hs1
        have := congrArg (starRingEnd ℂ) h
        simpa using this
      rw [riemannXi_eq_mul_completedRiemannZeta hcs0 hcs1,
        riemannXi_eq_mul_completedRiemannZeta hs0 hs1,
        completedRiemannZeta_conj s]
      simp [map_mul, map_sub, map_ofNat]

/-- **Exact Global Zero Equivalence (`ξ(s) = 0 ↔ NonTrivialRiemannZetaZero s`):**
Every zero of the entire function `riemannXi` lies in the open critical strip `0 < Re(s) < 1`
and coincides with a nontrivial zero of Mathlib's `riemannZeta`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-riemannxi-eq-zero-iff" (title := "satograssmannian-classicalrhbridge: riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero")]
theorem riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero (s : ℂ) :
    riemannXi s = 0 ↔ NonTrivialRiemannZetaZero s := by
  constructor
  · intro hxi
    have hs0 : s ≠ 0 := by
      intro h; rw [h, riemannXi_zero] at hxi; norm_num at hxi
    have hs1 : s ≠ 1 := by
      intro h; rw [h, riemannXi_one] at hxi; norm_num at hxi
    have hcomp : completedRiemannZeta s = 0 := by
      rw [riemannXi_eq_mul_completedRiemannZeta hs0 hs1] at hxi
      have hpre : (1 / 2 : ℂ) * s * (s - 1) ≠ 0 := by
        refine mul_ne_zero (mul_ne_zero (by norm_num) hs0) (sub_ne_zero.mpr hs1)
      exact (mul_eq_zero.mp hxi).resolve_left hpre
    have hlt1 : s.re < 1 := by
      by_contra hge
      push Not at hge
      have hpos : 0 < s.re := by linarith
      have hzeta : riemannZeta s = 0 :=
        (completedRiemannZeta_eq_zero_iff_riemannZeta_eq_zero_of_re_pos hpos).mp hcomp
      exact riemannZeta_ne_zero_of_one_le_re hge hzeta
    have hgt0 : 0 < s.re := by
      by_contra hle
      push Not at hle
      have h1s_ge : 1 ≤ (1 - s).re := by simp [Complex.sub_re]; linarith
      have h1s_pos : 0 < (1 - s).re := by linarith
      have hcomp1 : completedRiemannZeta (1 - s) = 0 := by
        rw [completedRiemannZeta_one_sub]; exact hcomp
      have hzeta1 : riemannZeta (1 - s) = 0 :=
        (completedRiemannZeta_eq_zero_iff_riemannZeta_eq_zero_of_re_pos h1s_pos).mp hcomp1
      exact riemannZeta_ne_zero_of_one_le_re h1s_ge hzeta1
    have hzeta : riemannZeta s = 0 :=
      (completedRiemannZeta_eq_zero_iff_riemannZeta_eq_zero_of_re_pos hgt0).mp hcomp
    have hnotriv : ¬∃ n : ℕ, s = -2 * ((n : ℂ) + 1) := by
      rintro ⟨n, rfl⟩
      have hre : (-2 * ((n : ℂ) + 1)).re ≤ 0 := by
        have : (-2 * ((n : ℂ) + 1)).re = -2 * ((n : ℝ) + 1) := by simp
        rw [this]
        have hn : (0 : ℝ) ≤ (n : ℝ) := Nat.cast_nonneg n
        linarith
      linarith
    exact ⟨hzeta, hnotriv, hs1⟩
  · intro hs
    obtain ⟨hgt0, hlt1⟩ := nonTrivialRiemannZetaZero_in_strip hs
    have hs0 : s ≠ 0 := nonTrivialRiemannZetaZero_ne_zero hs
    have hs1 : s ≠ 1 := hs.2.2
    rw [riemannXi_eq_mul_completedRiemannZeta hs0 hs1]
    have hcomp : completedRiemannZeta s = 0 :=
      (completedRiemannZeta_eq_zero_iff_riemannZeta_eq_zero_of_re_pos hgt0).mpr hs.1
    rw [hcomp, mul_zero]

/-- Functional-equation symmetry of `NonTrivialRiemannZetaZero`: `ρ ↦ 1 - ρ`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-nontrivial-one-sub" (title := "satograssmannian-classicalrhbridge: nonTrivialRiemannZetaZero_one_sub")]
theorem nonTrivialRiemannZetaZero_one_sub {ρ : ℂ} (hρ : NonTrivialRiemannZetaZero ρ) :
    NonTrivialRiemannZetaZero (1 - ρ) := by
  rw [← riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero] at hρ ⊢
  rwa [riemannXi_one_sub]

/-- Complex-conjugation symmetry of `NonTrivialRiemannZetaZero`: `ρ ↦ conj(ρ)`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-nontrivial-conj" (title := "satograssmannian-classicalrhbridge: nonTrivialRiemannZetaZero_conj")]
theorem nonTrivialRiemannZetaZero_conj {ρ : ℂ} (hρ : NonTrivialRiemannZetaZero ρ) :
    NonTrivialRiemannZetaZero (starRingEnd ℂ ρ) := by
  obtain ⟨hgt0, hlt1⟩ := nonTrivialRiemannZetaZero_in_strip hρ
  refine ⟨?_, ?_, ?_⟩
  · rw [riemannZeta_conj, hρ.1, map_zero]
  · rintro ⟨n, hn⟩
    have hre : (starRingEnd ℂ ρ).re = ρ.re := Complex.conj_re ρ
    rw [hn] at hre
    have hneg : (-2 * ((n : ℂ) + 1)).re = -2 * ((n : ℝ) + 1) := by simp
    have hn0 : (0 : ℝ) ≤ (n : ℝ) := Nat.cast_nonneg n
    linarith
  · intro h1
    have hre : (starRingEnd ℂ ρ).re = ρ.re := Complex.conj_re ρ
    rw [h1] at hre
    norm_num at hre
    linarith

/-- **Concrete `GL₁` `AutomorphicLData 1` for Mathlib's `riemannZeta`:**
Discharges every structural, strip-confinement, functional-equation, and self-dual
conjugation obligation unconditionally with zero `sorry`. -/
@[blueprint "def:satograssmannian-classicalrhbridge-riemannzetaautomorphicdata" (title := "satograssmannian-classicalrhbridge: riemannZetaAutomorphicData")]
noncomputable def riemannZetaAutomorphicData : AutomorphicLData 1 where
  NonTrivialLZero := NonTrivialRiemannZetaZero
  degree_pos := by norm_num
  conductor := 1
  conductor_pos := by norm_num
  rootNumber := 1
  rootNumber_norm := by simp
  archParams := fun _ => 0
  isSelfDual := true
  in_strip := fun _ hρ => nonTrivialRiemannZetaZero_in_strip hρ
  func_eq_closed := fun _ hρ => nonTrivialRiemannZetaZero_one_sub (nonTrivialRiemannZetaZero_conj hρ)
  self_dual_conj := fun _ _ hρ => nonTrivialRiemannZetaZero_conj hρ

/-- Spectral Riemann Xi function `Ξ(z) = ξ(1/2 + i z)`. -/
@[blueprint "def:satograssmannian-classicalrhbridge-riemannxispectral" (title := "satograssmannian-classicalrhbridge: riemannXiSpectral")]
noncomputable def riemannXiSpectral (z : ℂ) : ℂ :=
  riemannXi ((1 / 2 : ℂ) + Complex.I * z)

/-- `riemannXiSpectral` is entire on `ℂ`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-differentiable-riemannxispectral" (title := "satograssmannian-classicalrhbridge: differentiable_riemannXiSpectral")]
theorem differentiable_riemannXiSpectral : Differentiable ℂ riemannXiSpectral := by
  unfold riemannXiSpectral
  exact differentiable_riemannXi.comp
    ((differentiable_const (1 / 2 : ℂ)).add ((differentiable_const Complex.I).mul differentiable_id))

/-- Evenness `Ξ(-z) = Ξ(z)` from `ξ(1 - s) = ξ(s)`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-riemannxispectral-neg" (title := "satograssmannian-classicalrhbridge: riemannXiSpectral_neg")]
theorem riemannXiSpectral_neg (z : ℂ) :
    riemannXiSpectral (-z) = riemannXiSpectral z := by
  unfold riemannXiSpectral
  have h1 : (1 / 2 : ℂ) + Complex.I * (-z) = (1 : ℂ) - ((1 / 2 : ℂ) + Complex.I * z) := by ring
  rw [h1, riemannXi_one_sub]

/-- Schwarz reflection `Ξ(conj z) = conj (Ξ z)` combining `ξ(1 - s) = ξ(s)` and
`ξ(conj s) = conj (ξ s)`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-riemannxispectral-conj" (title := "satograssmannian-classicalrhbridge: riemannXiSpectral_conj")]
theorem riemannXiSpectral_conj (z : ℂ) :
    riemannXiSpectral (starRingEnd ℂ z) = starRingEnd ℂ (riemannXiSpectral z) := by
  unfold riemannXiSpectral
  have h1 : (1 / 2 : ℂ) + Complex.I * starRingEnd ℂ z =
      (1 : ℂ) - starRingEnd ℂ ((1 / 2 : ℂ) + Complex.I * z) := by
    simp [map_add, map_mul, map_ofNat]
    ring
  rw [h1, riemannXi_one_sub, riemannXi_conj]

/-- **Critical-Line Reality of `Ξ(t)`:** For every real `t : ℝ`, `Ξ(t) ∈ ℝ` (`(Ξ t).im = 0`),
the foundational prerequisite for Laguerre–Pólya / de Bruijn–Newman real-rootedness flows. -/
@[blueprint "the:satograssmannian-classicalrhbridge-riemannxispectral-real" (title := "satograssmannian-classicalrhbridge: riemannXiSpectral_im_eq_zero_of_real")]
theorem riemannXiSpectral_im_eq_zero_of_real (t : ℝ) :
    (riemannXiSpectral (t : ℂ)).im = 0 := by
  have h := riemannXiSpectral_conj (t : ℂ)
  rw [Complex.conj_ofReal] at h
  have him := congrArg Complex.im h
  simp only [Complex.conj_im] at him
  linarith

/-- **Exact Equivalence (`AllRealZeros Ξ ↔ _root_.RiemannHypothesis`):**
All zeros of `riemannXiSpectral` lie on `ℝ` if and only if Mathlib's classical
`_root_.RiemannHypothesis` holds. -/
@[blueprint "the:satograssmannian-classicalrhbridge-allrealzeros-iff-rh" (title := "satograssmannian-classicalrhbridge: allRealZeros_riemannXiSpectral_iff_RiemannHypothesis")]
theorem allRealZeros_riemannXiSpectral_iff_RiemannHypothesis :
    AllRealZeros riemannXiSpectral ↔ _root_.RiemannHypothesis := by
  constructor
  · intro hAll s hzeta hnotriv hne1
    have hns : NonTrivialRiemannZetaZero s := ⟨hzeta, hnotriv, hne1⟩
    have hxi : riemannXi s = 0 :=
      (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mpr hns
    let z : ℂ := -Complex.I * (s - (1 / 2 : ℂ))
    have hz_eq : (1 / 2 : ℂ) + Complex.I * z = s := by
      dsimp [z]
      calc (1 / 2 : ℂ) + Complex.I * (-Complex.I * (s - (1 / 2 : ℂ)))
          = (1 / 2 : ℂ) + (-(Complex.I ^ 2)) * (s - (1 / 2 : ℂ)) := by ring
        _ = (1 / 2 : ℂ) + (-(-1 : ℂ)) * (s - (1 / 2 : ℂ)) := by rw [Complex.I_sq]
        _ = s := by ring
    have hXi0 : riemannXiSpectral z = 0 := by
      unfold riemannXiSpectral
      rw [hz_eq]
      exact hxi
    have hzim : z.im = 0 := hAll z hXi0
    have hzim_calc : z.im = -(s.re - 1 / 2) := by
      dsimp [z]
      simp [Complex.mul_im, Complex.sub_re]
    linarith
  · intro hRH z hz
    have hns : NonTrivialRiemannZetaZero ((1 / 2 : ℂ) + Complex.I * z) :=
      (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero _).mp hz
    have hre : ((1 / 2 : ℂ) + Complex.I * z).re = 1 / 2 :=
      hRH _ hns.1 hns.2.1 hns.2.2
    have hcalc : ((1 / 2 : ℂ) + Complex.I * z).re = 1 / 2 - z.im := by
      simp [Complex.add_re, Complex.mul_re]
      ring
    linarith

/-- **Exact Equivalence (`Nonempty (AlpogeRHWitness NonTrivialRiemannZetaZero) ↔ _root_.RiemannHypothesis`):** -/
@[blueprint "the:satograssmannian-classicalrhbridge-alpoge-iff-rh" (title := "satograssmannian-classicalrhbridge: nonempty_alpogeRHWitness_iff_RiemannHypothesis")]
theorem nonempty_alpogeRHWitness_iff_RiemannHypothesis :
    Nonempty (AlpogeRHWitness NonTrivialRiemannZetaZero) ↔ _root_.RiemannHypothesis := by
  constructor
  · rintro ⟨W⟩ s hzeta hnotriv hne1
    exact W.critical_line s ⟨hzeta, hnotriv, hne1⟩
  · intro hRH
    exact ⟨{
      critical_line := fun ρ hρ => hRH ρ hρ.1 hρ.2.1 hρ.2.2
      nonzero := fun _ hρ => nonTrivialRiemannZetaZero_ne_zero hρ
    }⟩

/-! ## Stage RH-2: Stage `A5-Core` (`GL₁`) `↔` Classical `_root_.RiemannHypothesis` -/

/-- **Stage `A5` `⇒` Classical `_root_.RiemannHypothesis`:**
Any `AutomorphicA5PairPositivityWitness 1` instantiated on `riemannZetaAutomorphicData`
directly proves Mathlib's `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-rh-of-a5" (title := "satograssmannian-classicalrhbridge: riemannHypothesis_of_a5_pair_li_nonneg")]
theorem riemannHypothesis_of_a5_pair_li_nonneg
    (W : AutomorphicA5PairPositivityWitness 1)
    (hL : W.L = riemannZetaAutomorphicData) :
    _root_.RiemannHypothesis := by
  have hW := gln_a5_grh_of_pair_li_nonneg W
  intro s hzeta hnotriv hne1
  have hmem : W.L.NonTrivialLZero s := by
    rw [hL]
    exact ⟨hzeta, hnotriv, hne1⟩
  exact hW.critical_line s hmem

/-- **Exact Equivalence (`_root_.RiemannHypothesis ↔` Pairwise Li Positivity for `riemannZeta`):** -/
@[blueprint "the:satograssmannian-classicalrhbridge-rh-iff-pair-li-nonneg" (title := "satograssmannian-classicalrhbridge: riemannHypothesis_iff_pair_li_nonneg")]
theorem riemannHypothesis_iff_pair_li_nonneg :
    _root_.RiemannHypothesis ↔
      ∀ ρ : ℂ, NonTrivialRiemannZetaZero ρ → ∀ n : ℕ, 0 ≤ glnPairLiSummand ρ n := by
  constructor
  · intro hRH ρ hρ n
    have hre : ρ.re = 1 / 2 := hRH ρ hρ.1 hρ.2.1 hρ.2.2
    exact (glnPairLiSummand_on_critical_line hre n).2.1
  · intro hPair
    let W : AutomorphicA5PairPositivityWitness 1 :=
      { L := riemannZetaAutomorphicData
        pair_li_nonneg := hPair }
    exact riemannHypothesis_of_a5_pair_li_nonneg W rfl

/-! ## Stage RH-3: Stage `B5-Core` `⇒` Classical `_root_.RiemannHypothesis` & `Λ_dBN = 0` -/

/-- **Stage `B5` (`ProlateB5SemilocalWeylWitness`) `⇒` Classical `_root_.RiemannHypothesis`:**
Supplying a vanishing-residual semilocal prolate Weyl witness for `riemannXiSpectral`
directly proves Mathlib's `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-rh-of-b5-weyl" (title := "satograssmannian-classicalrhbridge: riemannHypothesis_of_b5_semilocal_weyl_witness")]
theorem riemannHypothesis_of_b5_semilocal_weyl_witness
    (W : ProlateB5SemilocalWeylWitness riemannXiSpectral) :
    _root_.RiemannHypothesis :=
  allRealZeros_riemannXiSpectral_iff_RiemannHypothesis.mp
    (prolate_b5_allRealZeros_of_semilocal_weyl_witness W)

/-- **Abstract `SpectralRealization` on `riemannXiSpectral` `⇒` Classical `_root_.RiemannHypothesis`:** -/
@[blueprint "the:satograssmannian-classicalrhbridge-rh-of-spectral-realization" (title := "satograssmannian-classicalrhbridge: riemannHypothesis_of_spectral_realization")]
theorem riemannHypothesis_of_spectral_realization
    {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (P : SymmetricOp H)
    (hSpec : SpectralRealization P riemannXiSpectral) :
    _root_.RiemannHypothesis :=
  allRealZeros_riemannXiSpectral_iff_RiemannHypothesis.mp
    (allRealZeros_of_spectral_realization hSpec)

/-- **Stage `B5` + Pólya Forward Heat Flow `⇒` `dBNConstant Flow = 0 ∧ _root_.RiemannHypothesis`:** -/
@[blueprint "the:satograssmannian-classicalrhbridge-dbn-and-rh-of-b5" (title := "satograssmannian-classicalrhbridge: dbn_eq_zero_and_riemannHypothesis_of_b5_semilocal_weyl_witness")]
theorem dbn_eq_zero_and_riemannHypothesis_of_b5_semilocal_weyl_witness
    (W : ProlateB5SemilocalWeylWitness riemannXiSpectral)
    {Flow : ℝ → ℂ → ℂ}
    (hInit : Flow 0 = riemannXiSpectral)
    (hForward : AllRealZeros (Flow 0) → ∀ s : ℝ, 0 ≤ s → AllRealZeros (Flow s))
    (hRT : 0 ≤ dBNConstant Flow)
    (hBdd : BddBelow { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (Flow s) }) :
    dBNConstant Flow = 0 ∧ _root_.RiemannHypothesis := by
  have h := prolate_b5_dbn_eq_zero_and_rh_of_semilocal_weyl_witness W hInit hForward hRT hBdd
  refine ⟨h.1, ?_⟩
  rw [hInit] at h
  exact allRealZeros_riemannXiSpectral_iff_RiemannHypothesis.mp h.2

/-! ## Stage RH-4: Concrete Euler Product, Stage `C5-Core` RH Criterion, & Master Equivalence -/

/-- **Concrete Mathlib Euler Product Link (`Re(s) > 1`):**
Connects `AdelicRenormalization.weierstrassE1 (-p^{-s})` directly to Mathlib's
`(riemannZeta s)⁻¹` on `Re(s) > 1` via `riemannZeta_eulerProduct_hasProd`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-zeta-inv-eq-tprod-e1" (title := "satograssmannian-classicalrhbridge: riemannZeta_inv_eq_tprod_weierstrassE1_of_re_gt_one")]
theorem riemannZeta_inv_eq_tprod_weierstrassE1_of_re_gt_one {s : ℂ} (hs : 1 < s.re) :
    ∏' p : Nat.Primes, weierstrassE1 (-((p : ℂ) ^ (-s))) = (riemannZeta s)⁻¹ := by
  have hhas : HasProd (fun p : Nat.Primes => ((1 - (p : ℂ) ^ (-s))⁻¹)⁻¹) (riemannZeta s)⁻¹ :=
    (riemannZeta_eulerProduct_hasProd hs).inv₀ (riemannZeta_ne_zero_of_one_le_re hs.le)
  have hfun : (fun p : Nat.Primes => ((1 - (p : ℂ) ^ (-s))⁻¹)⁻¹) =
      (fun p : Nat.Primes => weierstrassE1 (-((p : ℂ) ^ (-s)))) := by
    funext p
    unfold weierstrassE1
    rw [inv_inv, sub_eq_add_neg]
  rw [← hfun]
  exact hhas.tprod_eq

/-- **Finite-Range `completedEulerApprox` Convergence on `Re(s) > 1`:**
Along `S_X = (Finset.range X).filter Nat.Prime`, the unrenormalized completed Euler product
converges unconditionally to `archFactor s * (riemannZeta s)⁻¹` on `Re(s) > 1`, isolating
the nontrivial Stage-`C5` counterterm cancellation problem strictly to `0 < Re(s) ≤ 1`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-completedeulerapprox-tendsto-re-gt-one" (title := "satograssmannian-classicalrhbridge: completedEulerApprox_tendsto_arch_mul_zeta_inv_of_re_gt_one")]
theorem completedEulerApprox_tendsto_arch_mul_zeta_inv_of_re_gt_one
    (archFactor : ℂ → ℂ) {s : ℂ} (hs : 1 < s.re) :
    Filter.Tendsto
      (fun X : ℕ => completedEulerApprox archFactor ((Finset.range X).filter Nat.Prime) s)
      Filter.atTop (nhds (archFactor s * (riemannZeta s)⁻¹)) := by
  have hne : riemannZeta s ≠ 0 := riemannZeta_ne_zero_of_one_le_re hs.le
  have hinv : Filter.Tendsto
      (fun X : ℕ => (∏ p ∈ Nat.primesBelow X, (1 - (p : ℂ) ^ (-s))⁻¹)⁻¹)
      Filter.atTop (nhds (riemannZeta s)⁻¹) :=
    (riemannZeta_eulerProduct hs).inv₀ hne
  have hmul : Filter.Tendsto
      (fun X : ℕ => archFactor s * (∏ p ∈ Nat.primesBelow X, (1 - (p : ℂ) ^ (-s))⁻¹)⁻¹)
      Filter.atTop (nhds (archFactor s * (riemannZeta s)⁻¹)) :=
    tendsto_const_nhds.mul hinv
  refine hmul.congr fun X => ?_
  unfold completedEulerApprox
  congr 1
  rw [← Finset.prod_inv_distrib, Nat.primesBelow]
  refine Finset.prod_congr rfl fun p _ => ?_
  rw [inv_inv]

/-- **Concrete Stage `C5` Critical-Strip Zero Criterion for `riemannXi` (`Re(s) > 1/3`):** -/
@[blueprint "the:satograssmannian-classicalrhbridge-xi-zero-iff-c5-counterterm" (title := "satograssmannian-classicalrhbridge: riemannXi_eq_zero_iff_c5_counterterm_tendsto_zero")]
theorem riemannXi_eq_zero_iff_c5_counterterm_tendsto_zero
    {archFactor : ℂ → ℂ} (W : AdelicC5RenormalizedLimitWitness archFactor riemannXi)
    {s : ℂ} (hs : (1 : ℝ) / 3 < s.re) :
    riemannXi s = 0 ↔
      Filter.Tendsto
        (fun X : ℕ =>
          Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
            ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s)
        Filter.atTop (nhds 0) :=
  adelic_c5_zero_iff_renormalized_counterterm_tendsto_zero W hs

/-- **Exact Stage `C5` Equivalence (`_root_.RiemannHypothesis ↔` Right-Half-Strip Counterterm Nonvanishing):**
Given any `AdelicC5RenormalizedLimitWitness` for `riemannXi`, Mathlib's `_root_.RiemannHypothesis`
holds if and only if the renormalized counterterm does not tend to `0` on `1/2 < Re(s) < 1`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-rh-iff-c5-right-half" (title := "satograssmannian-classicalrhbridge: riemannHypothesis_iff_c5_counterterm_nonvanishing_right_half")]
theorem riemannHypothesis_iff_c5_counterterm_nonvanishing_right_half
    {archFactor : ℂ → ℂ} (W : AdelicC5RenormalizedLimitWitness archFactor riemannXi) :
    _root_.RiemannHypothesis ↔
      ∀ s : ℂ, 1 / 2 < s.re → s.re < 1 →
        ¬ Filter.Tendsto
          (fun X : ℕ =>
            Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
              ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s)
          Filter.atTop (nhds 0) := by
  constructor
  · intro hRH s hgt hlt hTend
    have hs_third : (1 : ℝ) / 3 < s.re := by linarith
    have hxi : riemannXi s = 0 :=
      (riemannXi_eq_zero_iff_c5_counterterm_tendsto_zero W hs_third).mpr hTend
    have hns : NonTrivialRiemannZetaZero s :=
      (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mp hxi
    have hre : s.re = 1 / 2 := hRH s hns.1 hns.2.1 hns.2.2
    linarith
  · intro hNoZeroRight s hzeta hnotriv hne1
    have hns : NonTrivialRiemannZetaZero s := ⟨hzeta, hnotriv, hne1⟩
    obtain ⟨h0, h1⟩ := nonTrivialRiemannZetaZero_in_strip hns
    have hxi : riemannXi s = 0 :=
      (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mpr hns
    by_contra hne_half
    rcases lt_or_gt_of_ne hne_half with hlt | hgt
    · have h1s_gt : 1 / 2 < (1 - s).re := by simp [Complex.sub_re]; linarith
      have h1s_lt : (1 - s).re < 1 := by simp [Complex.sub_re]; linarith
      have h1s_third : (1 : ℝ) / 3 < (1 - s).re := by linarith
      have hxi1 : riemannXi (1 - s) = 0 := by rw [riemannXi_one_sub]; exact hxi
      exact hNoZeroRight (1 - s) h1s_gt h1s_lt
        ((riemannXi_eq_zero_iff_c5_counterterm_tendsto_zero W h1s_third).mp hxi1)
    · have hs_third : (1 : ℝ) / 3 < s.re := by linarith
      exact hNoZeroRight s hgt h1
        ((riemannXi_eq_zero_iff_c5_counterterm_tendsto_zero W hs_third).mp hxi)

/-- **Stage `C5` Right-Half-Strip Counterterm Nonvanishing `⇒` Classical `_root_.RiemannHypothesis`:** -/
@[blueprint "the:satograssmannian-classicalrhbridge-rh-of-c5-right-half" (title := "satograssmannian-classicalrhbridge: riemannHypothesis_of_c5_counterterm_nonvanishing_right_half")]
theorem riemannHypothesis_of_c5_counterterm_nonvanishing_right_half
    {archFactor : ℂ → ℂ} (W : AdelicC5RenormalizedLimitWitness archFactor riemannXi)
    (hNoZeroRight : ∀ s : ℂ, 1 / 2 < s.re → s.re < 1 →
      ¬ Filter.Tendsto
        (fun X : ℕ =>
          Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
            ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s)
        Filter.atTop (nhds 0)) :
    _root_.RiemannHypothesis :=
  (riemannHypothesis_iff_c5_counterterm_nonvanishing_right_half W).mpr hNoZeroRight

/-- **Unified Master Equivalence Theorem for Classical RH (`RH-1`–`RH-4`):**
Collects the exact unconditional equivalences between Mathlib's `_root_.RiemannHypothesis`,
`AlpogeRHWitness NonTrivialRiemannZetaZero`, `AllRealZeros riemannXiSpectral`, and
`GL₁` Stage-A5 pairwise Li positivity on `riemannZetaAutomorphicData`. -/
@[blueprint "the:satograssmannian-classicalrhbridge-master-equivalences" (title := "satograssmannian-classicalrhbridge: classical_rh_master_equivalences")]
theorem classical_rh_master_equivalences :
    (_root_.RiemannHypothesis ↔ Nonempty (AlpogeRHWitness NonTrivialRiemannZetaZero)) ∧
    (_root_.RiemannHypothesis ↔ AllRealZeros riemannXiSpectral) ∧
    (_root_.RiemannHypothesis ↔
      ∀ ρ : ℂ, NonTrivialRiemannZetaZero ρ → ∀ n : ℕ, 0 ≤ glnPairLiSummand ρ n) :=
  ⟨nonempty_alpogeRHWitness_iff_RiemannHypothesis.symm,
    allRealZeros_riemannXiSpectral_iff_RiemannHypothesis.symm,
    riemannHypothesis_iff_pair_li_nonneg⟩

end Signals.SatoGrassmannian.ClassicalRHBridge
