module

public import Architect
public import Mathlib.Analysis.Calculus.ParametricIntegral
public import Mathlib.Analysis.Complex.Liouville
public import Mathlib.Analysis.SpecialFunctions.Gamma.Basic
public import Mathlib.NumberTheory.LSeries.AbstractFuncEq
public import Mathlib.NumberTheory.LSeries.Dirichlet
public import Mathlib.NumberTheory.LSeries.HurwitzZetaEven
public import Signals.SatoGrassmannian.ClassicalRHBridge
public import Signals.SatoGrassmannian.RHClassicalGaps
public import Signals.SatoGrassmannian.RHLayer1DeepAnalysis
public import Signals.SatoGrassmannian.RHLayer1Infrastructure
public import Signals.SatoGrassmannian.RHMathlibWave1
public import Signals.SatoGrassmannian.RHMathlibWave2

@[expose] public section

/-!
# Deeper Classical Analysis Closures for Section 12.5 (`GAP-1`, `GAP-2`, `GAP-4`, `GAP-5`)

Unconditional, zero-`sorry`, zero-axiom Lean 4 formalizations closing deeper classical-analysis
targets from Section 12.5 of `docs/riemann-spectral-bridges-plan.md`:

1. **`GAP-1` (Critical-Strip & Global Order-1 Growth of `riemannXi` + Global Hadamard Equality):**
   - `norm_completedRiemannZeta₀_le_on_strip`: uniform vertical-strip bound on `‖completedRiemannZeta₀ s‖`
     on every strip `a ≤ Re(s) ≤ b` directly from Mathlib's globally convergent Mellin transform
     `(hurwitzEvenFEPair 0).Λ₀ (s / 2) / 2`.
   - `norm_riemannXi_le_on_critical_strip`: unconditional quadratic bound
     `‖riemannXi s‖ ≤ C * (1 + ‖s‖ ^ 2)` on the entire critical strip `-1 ≤ Re(s) ≤ 2`.
   - `norm_riemannXi_le_of_re_le_neg_one`, `real_Gamma_le_one_add_exp`, and
     `norm_riemannXi_global_order_one_bound`: unconditional global growth bound
     `‖riemannXi s‖ ≤ C * exp (2 * (‖s‖ + 2) * log (‖s‖ + 2))` for **all** `s : ℂ`.
   - `differentiable_hadamardInfinitePairProduct`: entirety of `hadamardInfinitePairProduct ρ`
     whenever `∑ ‖ρ_n(1 - ρ_n)‖⁻¹ < ∞`.
   - `entire_symmetric_subquadratic_re_eq_zero` &
     `riemannXi_eq_hadamardInfinitePairProduct_of_exp_quotient`: Borel–Carathéodory + Cauchy
     second-derivative Liouville rigidity proving global equality
     `riemannXi s = hadamardInfinitePairProduct ρ s` from sub-quadratic exponential quotient growth.
2. **`GAP-2` (Unconditional `N_up(T) ≤ C * T * log T`, RvM Ratio `→ 1`, & Argument-Principle Bridge):**
   - `riemannZetaZeroCountUp_le_const_mul_T_log_T`: **unconditional** (zero-hypothesis)
     `N_up(T) ≤ C * T * log T` for all `T ≥ 2`, combining `norm_riemannXi_global_order_one_bound`
     with `riemannZetaZeroCountUp_jensen_le`.
   - `rvm_implies_ratio_tendsto_one`: any `RiemannVonMangoldtContract` implies
     `N_up(T) / N_RvM(T) → 1` as `T → +∞`.
   - `RiemannVonMangoldtArgumentPrincipleContract`: rectangle argument-principle decomposition
     `N_up(T) = θ_RS(T)/π + 1 + S(T)` with Stirling + Backlund `O(log T)` error bounds
     unconditionally producing a `RiemannVonMangoldtContract`.
3. **`GAP-4` (Super-Exponential `dbnPhi` Decay, Entirety, Continuity, Positivity, Heat PDE, & Rodgers–Tao):**
   - `dbnPhi_superexp_bound`: explicit super-exponential decay
     `dbnPhi u ≤ C * exp (9 * u - (π / 2) * exp (4 * u))` on `u ≥ 0`.
   - `integrableOn_dbnHeatIntegrand`, `dbnIntegralFlow_zero_re_pos`,
     `differentiable_dbnIntegralFlow`, `tendstoLocallyUniformlyOn_dbnIntegralFlow`, and
     `dbnIntegralFlow_backward_heat_eq` (`∂_t H_t(z) + ∂_z^2 H_t(z) = 0`), discharging all
     analytic regularity, nonvanishing, and Hurwitz continuity hypotheses of the concrete
     de Bruijn–Newman flow unconditionally.
   - `RodgersTaoNonnegContract` & `dbnIntegralFlow_eq_zero_iff_riemannHypothesis`: full
     equivalence `dBNConstant dbnIntegralFlow = 0 ↔ _root_.RiemannHypothesis` under
     `H_0(z) = (1/8) Ξ(z/2)`, Pólya preservation, and Rodgers–Tao `Λ ≥ 0`.
4. **`GAP-5` (Unconditional Positive-Height `FiniteHeightCriticalLineCert T₀` & Mertens Zero-Free Strip):**
   - `exists_pos_finiteHeightCriticalLineCert`: **unconditional** proof that there exists `T₀ > 0`
     satisfying `FiniteHeightCriticalLineCert T₀` (with `riemannZetaZeroCountUp T₀ = 0`).
   - `zeroFreeRegionBound_of_mertens_log_bounds`: explicit quantitative derivation of
     `ZeroFreeRegionBound c` (`c > 0`) from `riemannZeta_mertens_341_log_nonneg` and the three
     classical near-`1`-line log-modulus bounds.

No open Millennium theorem (`_root_.RiemannHypothesis`, `Stage RH-5`) is axiomatized here.
-/

namespace Signals.SatoGrassmannian.RHClassicalGapsDeep

open Complex Real Filter Topology Metric MeasureTheory
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.ClassicalRHBridge
open Signals.SatoGrassmannian.RHLayer1Infrastructure
open Signals.SatoGrassmannian.RHLayer1DeepAnalysis
open Signals.SatoGrassmannian.RHMathlibWave1
open Signals.SatoGrassmannian.RHMathlibWave2
open Signals.SatoGrassmannian.RHClassicalGaps

/-! ## GAP-1 (Deep): Critical-Strip & Global Order-1 Growth of `riemannXi` + Hadamard Rigidity -/

/-- **Uniform Vertical-Strip Bound on `completedRiemannZeta₀`:**
For any `a ≤ b`, `‖completedRiemannZeta₀ s‖` is uniformly bounded on the entire vertical strip
`a ≤ Re(s) ≤ b`, directly from Mathlib's globally convergent Mellin integral
`(hurwitzEvenFEPair 0).Λ₀ (s / 2) / 2`. -/
@[blueprint "the:satograssmannian-gapsdeep-norm-completedzeta0-strip"
  (title := "Uniform vertical-strip bound on $\\|\\Lambda_0(s)\\|$")
  (statement := /-- For every $a \le b$, there exists $C \ge 0$ such that
    $\|\Lambda_0(s)\| \le C$ for all $s \in \mathbb{C}$ with $a \le \operatorname{Re}(s) \le b$. -/)]
theorem norm_completedRiemannZeta₀_le_on_strip (a b : ℝ) :
    ∃ C : ℝ, 0 ≤ C ∧ ∀ s : ℂ, a ≤ s.re → s.re ≤ b → ‖completedRiemannZeta₀ s‖ ≤ C := by
  let P := HurwitzZeta.hurwitzEvenFEPair 0
  have ha_int : IntegrableOn (fun x : ℝ => (x : ℂ) ^ ((a / 2 : ℂ) - 1) • P.f_modif x)
      (Set.Ioi 0) :=
    (P.isStrongFEPair_toStrongFEPair.hasMellin (a / 2 : ℂ)).1
  have hb_int : IntegrableOn (fun x : ℝ => (x : ℂ) ^ ((b / 2 : ℂ) - 1) • P.f_modif x)
      (Set.Ioi 0) :=
    (P.isStrongFEPair_toStrongFEPair.hasMellin (b / 2 : ℂ)).1
  have ha_norm : IntegrableOn (fun x : ℝ => x ^ (a / 2 - 1) * ‖P.f_modif x‖) (Set.Ioi 0) := by
    refine ha_int.norm.congr (ae_restrict_of_forall_mem measurableSet_Ioi fun x hx => ?_)
    have hx_pos : 0 < x := Set.mem_Ioi.mp hx
    simp [Complex.norm_cpow_eq_rpow_re_of_pos hx_pos]
  have hb_norm : IntegrableOn (fun x : ℝ => x ^ (b / 2 - 1) * ‖P.f_modif x‖) (Set.Ioi 0) := by
    refine hb_int.norm.congr (ae_restrict_of_forall_mem measurableSet_Ioi fun x hx => ?_)
    have hx_pos : 0 < x := Set.mem_Ioi.mp hx
    simp [Complex.norm_cpow_eq_rpow_re_of_pos hx_pos]
  let dom : ℝ → ℝ := fun x => x ^ (a / 2 - 1) * ‖P.f_modif x‖ + x ^ (b / 2 - 1) * ‖P.f_modif x‖
  have hdom_int : IntegrableOn dom (Set.Ioi 0) := ha_norm.add hb_norm
  let C : ℝ := (∫ x in Set.Ioi (0 : ℝ), dom x) / 2
  have hdom_nn : ∀ x ∈ Set.Ioi (0 : ℝ), 0 ≤ dom x := by
    intro x hx
    have hx_pos : 0 < x := Set.mem_Ioi.mp hx
    exact add_nonneg (mul_nonneg (Real.rpow_nonneg hx_pos.le _) (norm_nonneg _))
      (mul_nonneg (Real.rpow_nonneg hx_pos.le _) (norm_nonneg _))
  have hC_nn : 0 ≤ C := div_nonneg (MeasureTheory.setIntegral_nonneg measurableSet_Ioi hdom_nn)
    (by norm_num)
  refine ⟨C, hC_nn, fun s hsa hsb => ?_⟩
  have hdef : completedRiemannZeta₀ s = (P.Λ₀ (s / 2)) / 2 := rfl
  rw [hdef, norm_div, Complex.norm_ofNat]
  refine div_le_div_of_nonneg_right ?_ (by norm_num)
  change ‖∫ x in Set.Ioi (0 : ℝ), (x : ℂ) ^ (s / 2 - 1) • P.f_modif x‖ ≤
    ∫ x in Set.Ioi (0 : ℝ), dom x
  have hs_int : IntegrableOn (fun x : ℝ => (x : ℂ) ^ (s / 2 - 1) • P.f_modif x) (Set.Ioi 0) :=
    (P.isStrongFEPair_toStrongFEPair.hasMellin (s / 2)).1
  refine (MeasureTheory.norm_integral_le_integral_norm _).trans ?_
  refine MeasureTheory.setIntegral_mono_on hs_int.norm hdom_int measurableSet_Ioi fun x hx => ?_
  have hx_pos : 0 < x := Set.mem_Ioi.mp hx
  rw [norm_smul, Complex.norm_cpow_eq_rpow_re_of_pos hx_pos]
  have hre : (s / 2 - 1).re = s.re / 2 - 1 := by simp
  rw [hre]
  have hpow : x ^ (s.re / 2 - 1) ≤ x ^ (a / 2 - 1) + x ^ (b / 2 - 1) := by
    by_cases hx1 : x ≤ 1
    · have hle : x ^ (s.re / 2 - 1) ≤ x ^ (a / 2 - 1) :=
        Real.rpow_le_rpow_of_exponent_ge hx_pos hx1 (by linarith)
      linarith [Real.rpow_nonneg hx_pos.le (b / 2 - 1)]
    · push Not at hx1
      have hle : x ^ (s.re / 2 - 1) ≤ x ^ (b / 2 - 1) :=
        Real.rpow_le_rpow_of_exponent_le hx1.le (by linarith)
      linarith [Real.rpow_nonneg hx_pos.le (a / 2 - 1)]
  calc x ^ (s.re / 2 - 1) * ‖P.f_modif x‖
      ≤ (x ^ (a / 2 - 1) + x ^ (b / 2 - 1)) * ‖P.f_modif x‖ :=
        mul_le_mul_of_nonneg_right hpow (norm_nonneg _)
    _ = dom x := by dsimp [dom]; ring

/-- **Unconditional Quadratic Bound on `riemannXi` in the Critical Strip `-1 ≤ Re(s) ≤ 2`:**
Combines `norm_completedRiemannZeta₀_le_on_strip` with `riemannXi s = (1/2) s (s-1) Λ₀(s) + 1/2`. -/
@[blueprint "the:satograssmannian-gapsdeep-norm-xi-critical-strip"
  (title := "Unconditional quadratic bound on $\\|\\xi(s)\\|$ in $-1 \\le \\operatorname{Re}(s) \\le 2$")
  (statement := /-- There exists $C > 0$ such that for every $s \in \mathbb{C}$ with
    $-1 \le \operatorname{Re}(s) \le 2$, $\|\xi(s)\| \le C\,(1 + \|s\|^2)$. -/)]
theorem norm_riemannXi_le_on_critical_strip :
    ∃ C : ℝ, 0 < C ∧ ∀ s : ℂ, -1 ≤ s.re → s.re ≤ 2 → ‖riemannXi s‖ ≤ C * (1 + ‖s‖ ^ 2) := by
  obtain ⟨C₀, hC₀_nn, hC₀⟩ := norm_completedRiemannZeta₀_le_on_strip (-1) 2
  refine ⟨C₀ + 1, by linarith, fun s hs1 hs2 => ?_⟩
  unfold riemannXi
  have h1 : ‖(1 / 2 : ℂ) * s * (s - 1) * completedRiemannZeta₀ s + (1 / 2 : ℂ)‖ ≤
      (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * ‖completedRiemannZeta₀ s‖ + (1 / 2 : ℝ) := by
    calc ‖(1 / 2 : ℂ) * s * (s - 1) * completedRiemannZeta₀ s + (1 / 2 : ℂ)‖
        ≤ ‖(1 / 2 : ℂ) * s * (s - 1) * completedRiemannZeta₀ s‖ + ‖(1 / 2 : ℂ)‖ := norm_add_le _ _
      _ = (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * ‖completedRiemannZeta₀ s‖ + (1 / 2 : ℝ) := by
          simp
  have hs1_le : ‖s - 1‖ ≤ ‖s‖ + 1 := by
    calc ‖s - 1‖ ≤ ‖s‖ + ‖(1 : ℂ)‖ := norm_sub_le s 1
      _ = ‖s‖ + 1 := by simp
  have hquad : (1 / 2 : ℝ) * ‖s‖ * (‖s‖ + 1) ≤ 1 + ‖s‖ ^ 2 := by
    nlinarith [sq_nonneg (‖s‖ - 1)]
  have hmain : (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * ‖completedRiemannZeta₀ s‖ ≤
      C₀ * (1 + ‖s‖ ^ 2) := by
    calc (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * ‖completedRiemannZeta₀ s‖
        ≤ (1 / 2 : ℝ) * ‖s‖ * (‖s‖ + 1) * C₀ := by
          refine mul_le_mul ?_ (hC₀ s hs1 hs2) (norm_nonneg _) (by positivity)
          exact mul_le_mul_of_nonneg_left hs1_le (by positivity)
      _ = C₀ * ((1 / 2 : ℝ) * ‖s‖ * (‖s‖ + 1)) := by ring
      _ ≤ C₀ * (1 + ‖s‖ ^ 2) := mul_le_mul_of_nonneg_left hquad hC₀_nn
  nlinarith [sq_nonneg ‖s‖]

/-- **Mirror Half-Plane Bound for `riemannXi` on `Re(s) ≤ -1`:** -/
@[blueprint "the:satograssmannian-gapsdeep-norm-xi-re-le-neg-one"
  (title := "Explicit growth bound on $\\|\\xi(s)\\|$ for $\\operatorname{Re}(s) \\le -1$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) \le -1$,
    $\|\xi(s)\| \le \tfrac{1}{2}\|1-s\|\|s\|\,\pi^{-(1-\operatorname{Re} s)/2}\,
    \Gamma((1-\operatorname{Re} s)/2)\sum_{n=0}^{\infty} n^{-2}$. -/)]
theorem norm_riemannXi_le_of_re_le_neg_one {s : ℂ} (hs : s.re ≤ -1) :
    ‖riemannXi s‖ ≤
      (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * (π : ℝ) ^ (-(1 - s.re) / 2) *
        Real.Gamma ((1 - s.re) / 2) * (∑' n : ℕ, ((n : ℝ) ^ (2 : ℝ))⁻¹) := by
  rw [← riemannXi_one_sub s]
  have h1s : 2 ≤ (1 - s).re := by simp; linarith
  have h := norm_riemannXi_le_of_two_le_re h1s
  have hre : (1 - s).re = 1 - s.re := by simp
  have hsub : ‖(1 - s) - 1‖ = ‖s‖ := by
    have : (1 - s) - 1 = -s := by ring
    rw [this, norm_neg]
  rwa [hre, hsub] at h

/-- **Elementary Super-Exponential Bound on `Real.Gamma` for `x ≥ 1`:**
`Real.Gamma x ≤ 1 + exp ((x + 1) * log (x + 1))` for all `x ≥ 1`. -/
@[blueprint "the:satograssmannian-gapsdeep-gamma-le-exp"
  (title := "Elementary super-exponential bound on $\\Gamma(x)$ for $x \\ge 1$")
  (statement := /-- For every $x \ge 1$,
    $\Gamma(x) \le 1 + \exp((x + 1)\log(x + 1))$. -/)]
theorem real_Gamma_le_one_add_exp {x : ℝ} (hx : 1 ≤ x) :
    Real.Gamma x ≤ 1 + Real.exp ((x + 1) * Real.log (x + 1)) := by
  let n : ℕ := ⌈x⌉₊
  have hn_ge : x ≤ (n : ℝ) := Nat.le_ceil x
  have hn_lt : (n : ℝ) < x + 1 := Nat.ceil_lt_add_one (by linarith)
  have hn_pos : 0 < n := by
    have : (0 : ℝ) < (n : ℝ) := by linarith
    exact_mod_cast this
  -- Split `∫ exp(-t) * t^(x-1)` via `t^(x-1) ≤ 1 + t^n` on `t > 0`.
  have hGamma_le : Real.Gamma x ≤ Real.Gamma 1 + Real.Gamma ((n : ℝ) + 1) := by
    rw [Real.Gamma_eq_integral (by linarith), Real.Gamma_eq_integral zero_lt_one,
      Real.Gamma_eq_integral (by positivity)]
    have h1_int : IntegrableOn (fun t : ℝ => Real.exp (-t) * t ^ ((1 : ℝ) - 1)) (Set.Ioi 0) :=
      Real.GammaIntegral_convergent zero_lt_one
    have hn_int : IntegrableOn (fun t : ℝ => Real.exp (-t) * t ^ (((n : ℝ) + 1) - 1))
        (Set.Ioi 0) :=
      Real.GammaIntegral_convergent (by positivity)
    have hx_int : IntegrableOn (fun t : ℝ => Real.exp (-t) * t ^ (x - 1)) (Set.Ioi 0) :=
      Real.GammaIntegral_convergent (by linarith)
    rw [← MeasureTheory.integral_add h1_int hn_int]
    refine MeasureTheory.setIntegral_mono_on hx_int (h1_int.add hn_int) measurableSet_Ioi
      fun t ht => ?_
    have ht_pos : 0 < t := Set.mem_Ioi.mp ht
    have hpow : t ^ (x - 1) ≤ t ^ ((1 : ℝ) - 1) + t ^ (((n : ℝ) + 1) - 1) := by
      by_cases ht1 : t ≤ 1
      · have hle : t ^ (x - 1) ≤ t ^ ((1 : ℝ) - 1) :=
          Real.rpow_le_rpow_of_exponent_ge ht_pos ht1 (by linarith)
        linarith [Real.rpow_nonneg ht_pos.le (((n : ℝ) + 1) - 1)]
      · push Not at ht1
        have hle : t ^ (x - 1) ≤ t ^ (((n : ℝ) + 1) - 1) :=
          Real.rpow_le_rpow_of_exponent_le ht1.le (by linarith)
        linarith [Real.rpow_nonneg ht_pos.le ((1 : ℝ) - 1)]
    calc Real.exp (-t) * t ^ (x - 1)
        ≤ Real.exp (-t) * (t ^ ((1 : ℝ) - 1) + t ^ (((n : ℝ) + 1) - 1)) :=
          mul_le_mul_of_nonneg_left hpow (Real.exp_pos _).le
      _ = Real.exp (-t) * t ^ ((1 : ℝ) - 1) + Real.exp (-t) * t ^ (((n : ℝ) + 1) - 1) := by ring
  have hfac : Real.Gamma ((n : ℝ) + 1) = (Nat.factorial n : ℝ) := by
    simpa [Nat.cast_add, Nat.cast_one] using Real.Gamma_nat_eq_factorial n
  have hfac_le : (Nat.factorial n : ℝ) ≤ (n : ℝ) ^ n := by
    exact_mod_cast Nat.factorial_le_pow n
  have hpow_le : (n : ℝ) ^ n ≤ Real.exp ((x + 1) * Real.log (x + 1)) := by
    have hx1_pos : 0 < x + 1 := by linarith
    have hlog_nn : 0 ≤ Real.log (x + 1) := Real.log_nonneg (by linarith)
    calc (n : ℝ) ^ n
        ≤ (x + 1) ^ n := pow_le_pow_left₀ (by positivity) hn_lt.le n
      _ = (x + 1) ^ (n : ℝ) := (Real.rpow_natCast (x + 1) n).symm
      _ = Real.exp ((n : ℝ) * Real.log (x + 1)) := by
          rw [Real.rpow_def_of_pos hx1_pos, mul_comm]
      _ ≤ Real.exp ((x + 1) * Real.log (x + 1)) :=
          Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right hn_lt.le hlog_nn)
  rw [Real.Gamma_one, hfac] at hGamma_le
  linarith

/-- **Unconditional Global Order-1 Growth Bound for `riemannXi` on All of `ℂ`:**
Combines `norm_riemannXi_le_on_critical_strip`, `norm_riemannXi_le_of_two_le_re`,
`norm_riemannXi_le_of_re_le_neg_one`, and `real_Gamma_le_one_add_exp` to establish
`‖riemannXi s‖ ≤ C * exp (2 * (‖s‖ + 2) * log (‖s‖ + 2))` for **every** `s : ℂ`. -/
@[blueprint "the:satograssmannian-gapsdeep-norm-xi-global-order-one"
  (title := "Unconditional global order-1 growth bound on $\\|\\xi(s)\\|$ over $\\mathbb{C}$")
  (statement := /-- There exists $C \ge 1$ such that for every $s \in \mathbb{C}$,
    $\|\xi(s)\| \le C\,\exp\!\big(2(\|s\| + 2)\log(\|s\| + 2)\big)$. -/)]
theorem norm_riemannXi_global_order_one_bound :
    ∃ C : ℝ, 1 ≤ C ∧ ∀ s : ℂ,
      ‖riemannXi s‖ ≤ C * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
  obtain ⟨Cs, hCs_pos, hCs⟩ := norm_riemannXi_le_on_critical_strip
  let Z2 : ℝ := ∑' n : ℕ, ((n : ℝ) ^ (2 : ℝ))⁻¹
  have hZ2_nn : 0 ≤ Z2 := tsum_nonneg fun n => inv_nonneg.mpr (Real.rpow_nonneg (Nat.cast_nonneg n) _)
  let C : ℝ := max 1 (max (2 * Cs) (2 * Z2 + 1))
  have hC1 : 1 ≤ C := le_max_left _ _
  have hCCs : 2 * Cs ≤ C := (le_max_left _ _).trans (le_max_right _ _)
  have hCZ2 : 2 * Z2 + 1 ≤ C := (le_max_right _ _).trans (le_max_right _ _)
  refine ⟨C, hC1, fun s => ?_⟩
  have hr_ge2 : 2 ≤ ‖s‖ + 2 := by linarith [norm_nonneg s]
  have hr_pos : 0 < ‖s‖ + 2 := by linarith
  have hlog_ge : (0 : ℝ) < Real.log (‖s‖ + 2) := Real.log_pos (by linarith)
  have hlog2 : (1 / 2 : ℝ) ≤ Real.log (‖s‖ + 2) := by
    have h1 : Real.log 2 ≤ Real.log (‖s‖ + 2) := Real.log_le_log (by norm_num) hr_ge2
    have h2 : (1 / 2 : ℝ) ≤ Real.log 2 := by
      have : Real.exp (1 / 2 : ℝ) ≤ 2 := by
        have hsq : (Real.exp (1 / 2 : ℝ)) ^ 2 = Real.exp 1 := by
          rw [← Real.exp_nat_mul]; congr 1; norm_num
        have he : Real.exp 1 ≤ 4 := by
          have := Real.exp_one_lt_d9
          linarith
        nlinarith [Real.exp_pos (1 / 2 : ℝ)]
      exact (Real.le_log_iff_exp_le (by norm_num)).mpr this
    linarith
  -- Helper: `(‖s‖ + 2) ^ 2 ≤ exp ((‖s‖ + 2) * log (‖s‖ + 2))`
  have hsq_le_exp : (‖s‖ + 2) ^ 2 ≤ Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
    calc (‖s‖ + 2) ^ 2
        = (‖s‖ + 2) ^ (2 : ℝ) := (Real.rpow_natCast _ 2).symm
      _ = Real.exp (2 * Real.log (‖s‖ + 2)) := by rw [Real.rpow_def_of_pos hr_pos, mul_comm]
      _ ≤ Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) :=
          Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right hr_ge2 hlog_ge.le)
  have hexp_ge1 : 1 ≤ Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) :=
    Real.one_le_exp (by positivity)
  have hexp_split : Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) =
      Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) *
        Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
    rw [← Real.exp_add]; congr 1; ring
  -- Three regions: `2 ≤ s.re`, `s.re ≤ -1`, or `-1 ≤ s.re ≤ 2`.
  by_cases hge2 : 2 ≤ s.re
  · have hxi := norm_riemannXi_le_of_two_le_re hge2
    have hpi_le1 : (π : ℝ) ^ (-s.re / 2) ≤ 1 := by
      refine Real.rpow_le_one_of_one_le_of_nonpos ?_ (by linarith)
      linarith [Real.pi_gt_three]
    have hgam_arg : 1 ≤ s.re / 2 := by linarith
    have hgam_le : Real.Gamma (s.re / 2) ≤ 2 * Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
      have h1 := real_Gamma_le_one_add_exp hgam_arg
      have hre_le : s.re / 2 + 1 ≤ ‖s‖ + 2 := by
        have := Complex.re_le_norm s
        linarith
      have h2 : Real.exp ((s.re / 2 + 1) * Real.log (s.re / 2 + 1)) ≤
          Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
        refine Real.exp_le_exp.mpr ?_
        exact mul_le_mul hre_le (Real.log_le_log (by linarith) hre_le)
          (Real.log_nonneg (by linarith)) (by linarith)
      linarith
    have hpoly : (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ ≤ (‖s‖ + 2) ^ 2 := by
      have hsub : ‖s - 1‖ ≤ ‖s‖ + 1 := by
        calc ‖s - 1‖ ≤ ‖s‖ + ‖(1 : ℂ)‖ := norm_sub_le s 1
          _ = ‖s‖ + 1 := by simp
      nlinarith [norm_nonneg s]
    have hprod_le : (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * (π : ℝ) ^ (-s.re / 2) *
        Real.Gamma (s.re / 2) * Z2 ≤
        (2 * Z2) * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
      have hA : (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * (π : ℝ) ^ (-s.re / 2) ≤
          Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
        calc (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * (π : ℝ) ^ (-s.re / 2)
            ≤ (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * 1 :=
              mul_le_mul_of_nonneg_left hpi_le1 (by positivity)
          _ = (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ := mul_one _
          _ ≤ (‖s‖ + 2) ^ 2 := hpoly
          _ ≤ Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := hsq_le_exp
      have hB : (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * (π : ℝ) ^ (-s.re / 2) *
          Real.Gamma (s.re / 2) ≤
          2 * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
        rw [hexp_split]
        calc (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * (π : ℝ) ^ (-s.re / 2) * Real.Gamma (s.re / 2)
            ≤ Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) *
                (2 * Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2))) :=
              mul_le_mul hA hgam_le (Real.Gamma_pos_of_pos (by linarith)).le (by positivity)
          _ = 2 * (Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) *
                Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2))) := by ring
      calc (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * (π : ℝ) ^ (-s.re / 2) * Real.Gamma (s.re / 2) * Z2
          ≤ (2 * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2))) * Z2 :=
            mul_le_mul_of_nonneg_right hB hZ2_nn
        _ = (2 * Z2) * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) := by ring
    exact hxi.trans (hprod_le.trans (mul_le_mul_of_nonneg_right (by linarith) (Real.exp_pos _).le))
  · by_cases hle_neg1 : s.re ≤ -1
    · have hxi := norm_riemannXi_le_of_re_le_neg_one hle_neg1
      have hpi_le1 : (π : ℝ) ^ (-(1 - s.re) / 2) ≤ 1 := by
        refine Real.rpow_le_one_of_one_le_of_nonpos ?_ (by linarith)
        linarith [Real.pi_gt_three]
      have hgam_arg : 1 ≤ (1 - s.re) / 2 := by linarith
      have hgam_le : Real.Gamma ((1 - s.re) / 2) ≤
          2 * Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
        have h1 := real_Gamma_le_one_add_exp hgam_arg
        have hre_le : (1 - s.re) / 2 + 1 ≤ ‖s‖ + 2 := by
          have habs : -s.re ≤ ‖s‖ := by
            have := neg_le_abs s.re
            exact this.trans (Complex.abs_re_le_norm s)
          linarith
        have h2 : Real.exp (((1 - s.re) / 2 + 1) * Real.log ((1 - s.re) / 2 + 1)) ≤
            Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
          refine Real.exp_le_exp.mpr ?_
          exact mul_le_mul hre_le (Real.log_le_log (by linarith) hre_le)
            (Real.log_nonneg (by linarith)) (by linarith)
        linarith
      have hpoly : (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ ≤ (‖s‖ + 2) ^ 2 := by
        have hsub : ‖1 - s‖ ≤ 1 + ‖s‖ := by
          calc ‖1 - s‖ ≤ ‖(1 : ℂ)‖ + ‖s‖ := norm_sub_le 1 s
            _ = 1 + ‖s‖ := by simp
        nlinarith [norm_nonneg s]
      have hprod_le : (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * (π : ℝ) ^ (-(1 - s.re) / 2) *
          Real.Gamma ((1 - s.re) / 2) * Z2 ≤
          (2 * Z2) * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
        have hA : (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * (π : ℝ) ^ (-(1 - s.re) / 2) ≤
            Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
          calc (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * (π : ℝ) ^ (-(1 - s.re) / 2)
              ≤ (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * 1 :=
                mul_le_mul_of_nonneg_left hpi_le1 (by positivity)
            _ = (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ := mul_one _
            _ ≤ (‖s‖ + 2) ^ 2 := hpoly
            _ ≤ Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) := hsq_le_exp
        have hB : (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * (π : ℝ) ^ (-(1 - s.re) / 2) *
            Real.Gamma ((1 - s.re) / 2) ≤
            2 * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) := by
          rw [hexp_split]
          calc (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * (π : ℝ) ^ (-(1 - s.re) / 2) *
                Real.Gamma ((1 - s.re) / 2)
              ≤ Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) *
                  (2 * Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2))) :=
                mul_le_mul hA hgam_le (Real.Gamma_pos_of_pos (by linarith)).le (by positivity)
            _ = 2 * (Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) *
                  Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2))) := by ring
        calc (1 / 2 : ℝ) * ‖1 - s‖ * ‖s‖ * (π : ℝ) ^ (-(1 - s.re) / 2) *
              Real.Gamma ((1 - s.re) / 2) * Z2
            ≤ (2 * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2))) * Z2 :=
              mul_le_mul_of_nonneg_right hB hZ2_nn
          _ = (2 * Z2) * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) := by ring
      exact hxi.trans (hprod_le.trans (mul_le_mul_of_nonneg_right (by linarith) (Real.exp_pos _).le))
    · push Not at hge2 hle_neg1
      have hxi := hCs s hle_neg1.le hge2.le
      have hquad : 1 + ‖s‖ ^ 2 ≤ (‖s‖ + 2) ^ 2 := by nlinarith [norm_nonneg s]
      have hexp_mono : Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) ≤
          Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) :=
        Real.exp_le_exp.mpr (by nlinarith)
      calc ‖riemannXi s‖
          ≤ Cs * (1 + ‖s‖ ^ 2) := hxi
        _ ≤ Cs * (‖s‖ + 2) ^ 2 := mul_le_mul_of_nonneg_left hquad hCs_pos.le
        _ ≤ Cs * Real.exp ((‖s‖ + 2) * Real.log (‖s‖ + 2)) :=
            mul_le_mul_of_nonneg_left hsq_le_exp hCs_pos.le
        _ ≤ C * Real.exp (2 * (‖s‖ + 2) * Real.log (‖s‖ + 2)) :=
            mul_le_mul (by linarith) hexp_mono (Real.exp_pos _).le (by linarith)

/-- Auxiliary telescoping inequality for finite complex products:
`‖∏_{k ∈ range N} (1 + a k) - ∏_{k ∈ range M} (1 + a k)‖ ≤ exp (∑' k, ‖a k‖) * ∑_{k ∈ Ico M N} ‖a k‖`
for `M ≤ N`. -/
private lemma norm_prod_range_sub_le {a : ℕ → ℂ} (ha : Summable (fun k => ‖a k‖))
    {M N : ℕ} (hMN : M ≤ N) :
    ‖(∏ k ∈ Finset.range N, (1 + a k)) - (∏ k ∈ Finset.range M, (1 + a k))‖ ≤
      Real.exp (∑' k : ℕ, ‖a k‖) * ∑ k ∈ Finset.Ico M N, ‖a k‖ := by
  have hprod_bound : ∀ K : ℕ, ‖∏ k ∈ Finset.range K, (1 + a k)‖ ≤ Real.exp (∑' k : ℕ, ‖a k‖) := by
    intro K
    rw [norm_prod]
    calc ∏ k ∈ Finset.range K, ‖1 + a k‖
        ≤ ∏ k ∈ Finset.range K, Real.exp ‖a k‖ := by
          induction K with
          | zero => simp
          | succ K ih =>
            rw [Finset.prod_range_succ, Finset.prod_range_succ]
            have hstep : ‖1 + a K‖ ≤ Real.exp ‖a K‖ := by
              calc ‖1 + a K‖ ≤ ‖(1 : ℂ)‖ + ‖a K‖ := norm_add_le _ _
                _ = 1 + ‖a K‖ := by simp
                _ ≤ Real.exp ‖a K‖ := by linarith [Real.add_one_le_exp ‖a K‖]
            exact mul_le_mul ih hstep (norm_nonneg _)
              (Finset.prod_nonneg fun _ _ => (Real.exp_pos _).le)
      _ = Real.exp (∑ k ∈ Finset.range K, ‖a k‖) := (Real.exp_sum _ _).symm
      _ ≤ Real.exp (∑' k : ℕ, ‖a k‖) :=
          Real.exp_le_exp.mpr (ha.sum_le_tsum (Finset.range K) fun _ _ => norm_nonneg _)
  induction N, hMN using Nat.le_induction with
  | base => simp
  | succ N hMN ih =>
    rw [Finset.prod_range_succ, Finset.sum_Ico_succ_top hMN]
    have hstep : (∏ k ∈ Finset.range N, (1 + a k)) * (1 + a N) -
        (∏ k ∈ Finset.range M, (1 + a k)) =
        ((∏ k ∈ Finset.range N, (1 + a k)) - (∏ k ∈ Finset.range M, (1 + a k))) +
          (∏ k ∈ Finset.range N, (1 + a k)) * a N := by ring
    rw [hstep]
    calc ‖((∏ k ∈ Finset.range N, (1 + a k)) - (∏ k ∈ Finset.range M, (1 + a k))) +
            (∏ k ∈ Finset.range N, (1 + a k)) * a N‖
        ≤ ‖(∏ k ∈ Finset.range N, (1 + a k)) - (∏ k ∈ Finset.range M, (1 + a k))‖ +
            ‖(∏ k ∈ Finset.range N, (1 + a k)) * a N‖ := norm_add_le _ _
      _ ≤ Real.exp (∑' k : ℕ, ‖a k‖) * (∑ k ∈ Finset.Ico M N, ‖a k‖) +
            Real.exp (∑' k : ℕ, ‖a k‖) * ‖a N‖ := by
          refine add_le_add ih ?_
          rw [norm_mul]
          exact mul_le_mul_of_nonneg_right (hprod_bound N) (norm_nonneg _)
      _ = Real.exp (∑' k : ℕ, ‖a k‖) * ((∑ k ∈ Finset.Ico M N, ‖a k‖) + ‖a N‖) := by ring

/-- **Entirety of the Infinite Paired Hadamard Product (`GAP-1`):**
Whenever `ρ n ∉ {0, 1}` and `∑ ‖ρ_n(1 - ρ_n)‖⁻¹ < ∞`, `hadamardInfinitePairProduct ρ` is
entire (`Differentiable ℂ`), proved via uniform convergence of partial products on every compact
ball `closedBall 0 R`. -/
@[blueprint "the:satograssmannian-gapsdeep-diff-hadamard-inf"
  (title := "Entirety of the infinite paired Hadamard product")
  (statement := /-- If $\rho_n \notin \{0, 1\}$ and $\sum_n \|\rho_n(1-\rho_n)\|^{-1} < \infty$,
    then $H_\infty(\rho; \cdot)$ is entire on $\mathbb{C}$. -/)]
theorem differentiable_hadamardInfinitePairProduct
    {ρ : ℕ → ℂ} (h0 : ∀ n, ρ n ≠ 0) (h1 : ∀ n, ρ n ≠ 1)
    (hsumm : Summable (fun n : ℕ => ‖ρ n * (1 - ρ n)‖⁻¹)) :
    Differentiable ℂ (hadamardInfinitePairProduct ρ) := by
  let P : ℕ → ℂ → ℂ := fun N s => (1 / 2 : ℂ) * ∏ k ∈ Finset.range N, hadamardPairFactor (ρ k) s
  have hP_diff : ∀ N : ℕ, Differentiable ℂ (P N) := by
    intro N
    refine (differentiable_const _).mul ?_
    induction N with
    | zero => simp
    | succ N ih =>
      have hfac : Differentiable ℂ (fun s : ℂ => hadamardPairFactor (ρ N) s) := by
        unfold hadamardPairFactor
        exact ((differentiable_const 1).sub (differentiable_id.div_const _)).mul
          ((differentiable_const 1).sub (differentiable_id.div_const _))
      intro s
      simpa [Finset.prod_range_succ] using (ih s).fun_mul (hfac s)
  have hlim : TendstoLocallyUniformlyOn P (hadamardInfinitePairProduct ρ) atTop Set.univ := by
    rw [tendstoLocallyUniformlyOn_iff_forall_isCompact isOpen_univ]
    intro K _ hK
    obtain ⟨R, hR_sub⟩ := hK.isBounded.subset_closedBall (0 : ℂ)
    let R0 : ℝ := max R 0
    have hR0_nn : 0 ≤ R0 := le_max_right _ _
    have hK_sub : K ⊆ closedBall (0 : ℂ) R0 :=
      hR_sub.trans (Metric.closedBall_subset_closedBall (le_max_left _ _))
    let M : ℝ := R0 * (R0 + 1)
    have hM_nn : 0 ≤ M := by positivity
    let S : ℝ := M * ∑' k : ℕ, ‖ρ k * (1 - ρ k)‖⁻¹
    rw [Metric.tendstoUniformlyOn_iff]
    intro ε hε
    have htail : Tendsto (fun N : ℕ => ∑ k ∈ Finset.range N, ‖ρ k * (1 - ρ k)‖⁻¹)
        atTop (𝓝 (∑' k : ℕ, ‖ρ k * (1 - ρ k)‖⁻¹)) :=
      hsumm.hasSum.tendsto_sum_nat
    have hcauchy := Metric.cauchySeq_iff.mp htail.cauchySeq
    let δ : ℝ := ε / (Real.exp S * (M + 1) + 1)
    have hδ_pos : 0 < δ := by positivity
    obtain ⟨N₀, hN₀⟩ := hcauchy δ hδ_pos
    refine eventually_atTop.mpr ⟨N₀, fun N hN s hsK => ?_⟩
    have hs_ball : ‖s‖ ≤ R0 := by
      have := hK_sub hsK
      simpa [Metric.mem_closedBall, dist_zero_right] using this
    have hs_prod : ‖s * (s - 1)‖ ≤ M := by
      rw [norm_mul]
      have hsub : ‖s - 1‖ ≤ R0 + 1 := by
        calc ‖s - 1‖ ≤ ‖s‖ + ‖(1 : ℂ)‖ := norm_sub_le s 1
          _ ≤ R0 + 1 := by simp [hs_ball]
      exact mul_le_mul hs_ball hsub (norm_nonneg _) hR0_nn
    let a : ℕ → ℂ := fun k => hadamardPairFactor (ρ k) s - 1
    have ha_norm : ∀ k, ‖a k‖ ≤ M * ‖ρ k * (1 - ρ k)‖⁻¹ := by
      intro k
      dsimp [a]
      rw [hadamardPairFactor_sub_one_eq (h0 k) (h1 k) s, norm_div, div_eq_mul_inv]
      exact mul_le_mul_of_nonneg_right hs_prod (inv_nonneg.mpr (norm_nonneg _))
    have ha_summ : Summable (fun k => ‖a k‖) :=
      Summable.of_nonneg_of_le (fun _ => norm_nonneg _) ha_norm (hsumm.mul_left M)
    have ha_tsum_le : (∑' k : ℕ, ‖a k‖) ≤ S := by
      calc ∑' k : ℕ, ‖a k‖
          ≤ ∑' k : ℕ, M * ‖ρ k * (1 - ρ k)‖⁻¹ :=
            ha_summ.tsum_le_tsum ha_norm (hsumm.mul_left M)
        _ = S := by dsimp [S]; rw [tsum_mul_left]
    have hhasProd := (multipliable_hadamardPairFactor_of_summable_inv_pair h0 h1 hsumm s).hasProd
    have hpt : Tendsto (fun K : ℕ => P K s) atTop (𝓝 (hadamardInfinitePairProduct ρ s)) := by
      unfold hadamardInfinitePairProduct P
      exact hhasProd.tendsto_prod_nat.const_mul (1 / 2 : ℂ)
    have hdist_le : ∀ K : ℕ, N ≤ K →
        dist (P K s) (P N s) ≤ (1 / 2 : ℝ) * (Real.exp S * (M * δ)) := by
      intro K hNK
      rw [dist_eq_norm]
      have hfactor : P K s - P N s =
          (1 / 2 : ℂ) * ((∏ k ∈ Finset.range K, (1 + a k)) -
            (∏ k ∈ Finset.range N, (1 + a k))) := by
        dsimp [P, a]
        have heq : ∀ n : ℕ, (∏ k ∈ Finset.range n, hadamardPairFactor (ρ k) s) =
            ∏ k ∈ Finset.range n, (1 + (hadamardPairFactor (ρ k) s - 1)) := by
          intro n; refine Finset.prod_congr rfl fun k _ => by ring
        rw [heq K, heq N]
        ring
      rw [hfactor, norm_mul]
      have hhalf : ‖(1 / 2 : ℂ)‖ = 1 / 2 := by norm_num
      rw [hhalf]
      refine mul_le_mul_of_nonneg_left ?_ (by norm_num)
      have htel := norm_prod_range_sub_le ha_summ hNK
      have hIco_le : ∑ k ∈ Finset.Ico N K, ‖a k‖ ≤ M * δ := by
        have h1 : ∑ k ∈ Finset.Ico N K, ‖a k‖ ≤ M * ∑ k ∈ Finset.Ico N K, ‖ρ k * (1 - ρ k)‖⁻¹ := by
          rw [Finset.mul_sum]
          exact Finset.sum_le_sum fun k _ => ha_norm k
        have hdiff : ∑ k ∈ Finset.Ico N K, ‖ρ k * (1 - ρ k)‖⁻¹ < δ := by
          have hsub_sum : ∑ k ∈ Finset.Ico N K, ‖ρ k * (1 - ρ k)‖⁻¹ =
              (∑ k ∈ Finset.range K, ‖ρ k * (1 - ρ k)‖⁻¹) -
                (∑ k ∈ Finset.range N, ‖ρ k * (1 - ρ k)‖⁻¹) := by
            have := Finset.sum_range_add_sum_Ico (fun k => ‖ρ k * (1 - ρ k)‖⁻¹) hNK
            linarith
          rw [hsub_sum]
          have hd := hN₀ K (hN.trans hNK) N hN
          rw [Real.dist_eq] at hd
          exact (le_abs_self _).trans_lt hd
        exact h1.trans (mul_le_mul_of_nonneg_left hdiff.le hM_nn)
      exact htel.trans (mul_le_mul (Real.exp_le_exp.mpr ha_tsum_le) hIco_le
        (Finset.sum_nonneg fun _ _ => norm_nonneg _) (Real.exp_pos _).le)
    have hlim_dist : dist (hadamardInfinitePairProduct ρ s) (P N s) ≤
        (1 / 2 : ℝ) * (Real.exp S * (M * δ)) :=
      le_of_tendsto (hpt.dist tendsto_const_nhds) (eventually_atTop.mpr ⟨N, hdist_le⟩)
    have hlt_eps : (1 / 2 : ℝ) * (Real.exp S * (M * δ)) < ε := by
      have hden_pos : 0 < Real.exp S * (M + 1) + 1 := by positivity
      have hnum : Real.exp S * M < Real.exp S * (M + 1) + 1 := by
        nlinarith [Real.exp_pos S]
      calc (1 / 2 : ℝ) * (Real.exp S * (M * δ))
          ≤ Real.exp S * M * δ := by
            have : 0 ≤ Real.exp S * (M * δ) := by positivity
            nlinarith
        _ = (Real.exp S * M) / (Real.exp S * (M + 1) + 1) * ε := by
            dsimp [δ]; ring
        _ < 1 * ε := by
            refine mul_lt_mul_of_pos_right ?_ hε
            exact (div_lt_one hden_pos).mpr hnum
        _ = ε := one_mul ε
    exact hlim_dist.trans_lt hlt_eps
  rw [← differentiableOn_univ]
  exact hlim.differentiableOn (Eventually.of_forall fun N => (hP_diff N).differentiableOn)
    isOpen_univ

/-- **Borel–Carathéodory + Cauchy–Liouville Rigidity for Symmetric Sub-Quadratic Entire Functions:**
If `g : ℂ → ℂ` is entire, satisfies `g 0 = 0`, `∀ s, g (1 - s) = g s`, and has sub-quadratic
real-part growth `∀ᶠ R in atTop, ∀ z ∈ closedBall 0 R, (g z).re ≤ A * R ^ α` with `α < 2`,
then `g ≡ 0` identically on `ℂ`. -/
@[blueprint "the:satograssmannian-gapsdeep-borel-liouville-rigidity"
  (title := "Borel--Carath\\'eodory + Liouville rigidity for symmetric sub-quadratic entire functions")
  (statement := /-- If $g : \mathbb{C} \to \mathbb{C}$ is entire with $g(0) = 0$, $g(1 - s) = g(s)$,
    and $\operatorname{Re} g(z) \le A R^\alpha$ on $\overline{B}(0, R)$ for large $R$ ($\alpha < 2$),
    then $g \equiv 0$. -/)]
theorem entire_symmetric_subquadratic_re_eq_zero
    {g : ℂ → ℂ} (hg : Differentiable ℂ g) (hg0 : g 0 = 0)
    (hsymm : ∀ s : ℂ, g (1 - s) = g s)
    {A α : ℝ} (hA : 0 ≤ A) (hα : α < 2)
    (hre : ∀ᶠ R : ℝ in atTop, ∀ z ∈ closedBall (0 : ℂ) R, (g z).re ≤ A * R ^ α) :
    ∀ s : ℂ, g s = 0 := by
  -- Step 1: Prove `iteratedDeriv 2 g c = 0` for every `c : ℂ` via Borel–Carathéodory + Cauchy.
  have hderiv2_zero : ∀ c : ℂ, deriv (deriv g) c = 0 := by
    intro c
    have hnorm_tendsto : Tendsto (fun R : ℝ =>
        (2 : ℝ) * (2 * (A + 1) * (2 * (‖c‖ + R)) ^ α) / R ^ 2) atTop (𝓝 0) := by
      -- Express as `const * ((‖c‖/R + 1)^α) * R^(α - 2) → 0`.
      have h1 : Tendsto (fun R : ℝ => (2 * (‖c‖ / R + 1)) ^ α) atTop (𝓝 ((2 * (0 + 1)) ^ α)) := by
        have hbase : Tendsto (fun R : ℝ => 2 * (‖c‖ / R + 1)) atTop (𝓝 (2 * (0 + 1))) := by
          refine ((tendsto_const_nhds.div_atTop tendsto_id).add tendsto_const_nhds).const_mul 2
        exact hbase.rpow_const (Or.inl (by norm_num))
      have h2 : Tendsto (fun R : ℝ => R ^ (α - 2)) atTop (𝓝 0) :=
        tendsto_rpow_neg_atTop (by linarith : 0 < -(α - 2)) |>.congr (fun R => by
          congr 1; ring)
      have hprod : Tendsto (fun R : ℝ =>
          (4 * (A + 1)) * (2 * (‖c‖ / R + 1)) ^ α * R ^ (α - 2)) atTop (𝓝 0) := by
        simpa using ((h1.const_mul (4 * (A + 1))).mul h2)
      refine hprod.congr' ?_
      filter_upwards [eventually_gt_atTop (0 : ℝ)] with R hR
      have hpos : 0 < 2 * (‖c‖ / R + 1) := by positivity
      have heq : 2 * (‖c‖ + R) = (2 * (‖c‖ / R + 1)) * R := by field_simp [hR.ne']
      rw [heq, Real.mul_rpow hpos.le hR.le]
      have hrpow : R ^ α / R ^ 2 = R ^ (α - 2) := by
        rw [← Real.rpow_natCast R 2, ← Real.rpow_sub hR]
        norm_num
      calc 4 * (A + 1) * (2 * (‖c‖ / R + 1)) ^ α * R ^ (α - 2)
          = 4 * (A + 1) * (2 * (‖c‖ / R + 1)) ^ α * (R ^ α / R ^ 2) := by rw [hrpow]
        _ = 2 * (2 * (A + 1) * ((2 * (‖c‖ / R + 1)) ^ α * R ^ α)) / R ^ 2 := by ring
    have hle_ev : ∀ᶠ R : ℝ in atTop,
        ‖iteratedDeriv 2 g c‖ ≤ (2 : ℝ) * (2 * (A + 1) * (2 * (‖c‖ + R)) ^ α) / R ^ 2 := by
      have hre_scaled : ∀ᶠ R : ℝ in atTop,
          ∀ z ∈ closedBall (0 : ℂ) (2 * (‖c‖ + R)),
            (g z).re ≤ (A + 1) * (2 * (‖c‖ + R)) ^ α := by
        have ht : Tendsto (fun R : ℝ => 2 * (‖c‖ + R)) atTop atTop :=
          (tendsto_const_nhds.add_atTop tendsto_id).const_mul_atTop (by norm_num)
        filter_upwards [ht.eventually hre, eventually_gt_atTop (0 : ℝ)] with R hR hRpos z hz
        have hpos : 0 ≤ (2 * (‖c‖ + R)) ^ α := Real.rpow_nonneg (by positivity) α
        exact (hR z hz).trans (by nlinarith)
      filter_upwards [eventually_gt_atTop (0 : ℝ), hre_scaled] with R hR hreR
      have hC_bound : ∀ z ∈ sphere c R, ‖g z‖ ≤ 2 * (A + 1) * (2 * (‖c‖ + R)) ^ α := by
        intro z hz
        have hdist : ‖z - c‖ = R := by simpa [mem_sphere_iff_norm] using hz
        have hz_le : ‖z‖ ≤ ‖c‖ + R := by
          calc ‖z‖ = ‖(z - c) + c‖ := by ring_nf
            _ ≤ ‖z - c‖ + ‖c‖ := norm_add_le _ _
            _ = ‖c‖ + R := by rw [hdist]; ring
        have hrad_pos : 0 < 2 * (‖c‖ + R) := by positivity
        have hM_pos : 0 < (A + 1) * (2 * (‖c‖ + R)) ^ α := by positivity
        have hr_lt : ‖z‖ < 2 * (‖c‖ + R) := by linarith
        have hbc := Complex.borelCaratheodory
          (f := g) (R := 2 * (‖c‖ + R)) (M := (A + 1) * (2 * (‖c‖ + R)) ^ α)
          hM_pos
          (hg.differentiableOn)
          (fun w hw => hreR w (ball_subset_closedBall hw))
          hrad_pos
          (by simpa [Metric.mem_ball, dist_zero_right] using hr_lt)
        have hbc' : ‖g z‖ ≤ 2 * ‖z‖ / (2 * (‖c‖ + R) - ‖z‖) * ((A + 1) * (2 * (‖c‖ + R)) ^ α) := by
          simpa [hg0, mul_comm, mul_left_comm, mul_assoc, div_eq_mul_inv] using hbc
        have hratio_le : 2 * ‖z‖ / (2 * (‖c‖ + R) - ‖z‖) ≤ 2 := by
          have hden : 0 < 2 * (‖c‖ + R) - ‖z‖ := by linarith
          rw [div_le_iff₀ hden]
          linarith
        calc ‖g z‖ ≤ 2 * ‖z‖ / (2 * (‖c‖ + R) - ‖z‖) * ((A + 1) * (2 * (‖c‖ + R)) ^ α) := hbc'
          _ ≤ 2 * ((A + 1) * (2 * (‖c‖ + R)) ^ α) :=
              mul_le_mul_of_nonneg_right hratio_le hM_pos.le
          _ = 2 * (A + 1) * (2 * (‖c‖ + R)) ^ α := by ring
      have hcauchy := Complex.norm_iteratedDeriv_le_of_forall_mem_sphere_norm_le 2 hR
        (hg.diffContOnCl) hC_bound
      have hfac2 : (Nat.factorial 2 : ℝ) = 2 := by norm_num [Nat.factorial]
      rwa [hfac2] at hcauchy
    have hnorm0 : ‖iteratedDeriv 2 g c‖ ≤ 0 :=
      ge_of_tendsto hnorm_tendsto hle_ev
    have hzero : iteratedDeriv 2 g c = 0 := norm_le_zero_iff.mp hnorm0
    simpa [iteratedDeriv_succ, iteratedDeriv_one] using hzero
  -- Step 2: `deriv g` is constant `a`, so `g s = a * s`, and symmetry `g 1 = g 0 = 0` forces `a = 0`.
  have hg'_diff : Differentiable ℂ (deriv g) :=
    (hg.analyticAt · |>.deriv.differentiableAt)
  have hderiv_const : ∀ s : ℂ, deriv g s = deriv g 0 :=
    fun s => is_const_of_deriv_eq_zero hg'_diff hderiv2_zero s 0
  let h : ℂ → ℂ := fun s => g s - deriv g 0 * s
  have hh_diff : Differentiable ℂ h := hg.sub ((differentiable_const _).mul differentiable_id)
  have hh_deriv_zero : ∀ s : ℂ, deriv h s = 0 := by
    intro s
    have hd : HasDerivAt h (deriv g s - deriv g 0) s := by
      have h1 : HasDerivAt g (deriv g s) s := (hg s).hasDerivAt
      have h2 : HasDerivAt (fun z : ℂ => deriv g 0 * z) (deriv g 0) s := by
        simpa using (hasDerivAt_id s).const_mul (deriv g 0)
      exact h1.sub h2
    rw [hd.deriv, hderiv_const s, sub_self]
  have hh_eq0 : ∀ s : ℂ, h s = h 0 := fun s => is_const_of_deriv_eq_zero hh_diff hh_deriv_zero s 0
  have hg_lin : ∀ s : ℂ, g s = deriv g 0 * s := by
    intro s
    have := hh_eq0 s
    dsimp [h] at this
    rw [hg0] at this
    linear_combination this
  have h1 : g 1 = 0 := by
    have := hsymm 0
    simpa [hg0] using this
  have ha0 : deriv g 0 = 0 := by
    have := hg_lin 1
    rw [h1, mul_one] at this
    exact this.symm
  intro s
  rw [hg_lin s, ha0, zero_mul]

/-- **Global Hadamard Factorization Equality (`GAP-1`):**
If `riemannXi s = hadamardInfinitePairProduct ρ s * exp (g s)` with `g` entire,
`g (1 - s) = g s`, and sub-quadratic real-part growth `Re(g z) ≤ A R^α` (`α < 2`), then
`riemannXi s = hadamardInfinitePairProduct ρ s` for **all** `s : ℂ`.
(No `g 0 = 0` assumption is needed: evaluating at `s = 0` forces `exp (g 0) = 1`, so shifting
`g̃(s) = g(s) - g(0)` preserves `exp(g̃(s)) = exp(g(s))`.) -/
@[blueprint "the:satograssmannian-gapsdeep-global-hadamard-eq"
  (title := "Global Hadamard factorization equality $\\xi(s) = H_\\infty(\\rho; s)$")
  (statement := /-- If $\xi(s) = H_\infty(\rho; s)\,e^{g(s)}$ where $g$ is entire,
    $g(1-s)=g(s)$, and $\operatorname{Re} g(z) \le A R^\alpha$ ($\alpha < 2$), then
    $\xi(s) = H_\infty(\rho; s)$ globally on $\mathbb{C}$. -/)]
theorem riemannXi_eq_hadamardInfinitePairProduct_of_exp_quotient
    {ρ : ℕ → ℂ} {g : ℂ → ℂ}
    (hfac : ∀ s : ℂ, riemannXi s = hadamardInfinitePairProduct ρ s * Complex.exp (g s))
    (hg : Differentiable ℂ g) (hsymm : ∀ s : ℂ, g (1 - s) = g s)
    {A α : ℝ} (hA : 0 ≤ A) (hα : α < 2)
    (hre : ∀ᶠ R : ℝ in atTop, ∀ z ∈ closedBall (0 : ℂ) R, (g z).re ≤ A * R ^ α) :
    ∀ s : ℂ, riemannXi s = hadamardInfinitePairProduct ρ s := by
  have hexp0 : Complex.exp (g 0) = 1 := by
    have h0 := hfac 0
    rw [riemannXi_zero, hadamardInfinitePairProduct_zero] at h0
    have hhalf : (1 / 2 : ℂ) ≠ 0 := by norm_num
    exact mul_left_cancel₀ hhalf (by simpa [mul_one] using h0.symm)
  let gtilde : ℂ → ℂ := fun s => g s - g 0
  have hgt_diff : Differentiable ℂ gtilde := hg.sub (differentiable_const _)
  have hgt0 : gtilde 0 = 0 := sub_self (g 0)
  have hgt_symm : ∀ s : ℂ, gtilde (1 - s) = gtilde s := fun s => by
    dsimp [gtilde]; rw [hsymm s]
  let α' : ℝ := max α 0
  have hα'_lt : α' < 2 := max_lt hα (by norm_num)
  have hgt_re : ∀ᶠ R : ℝ in atTop, ∀ z ∈ closedBall (0 : ℂ) R,
      (gtilde z).re ≤ (A + |(g 0).re|) * R ^ α' := by
    filter_upwards [hre, eventually_ge_atTop (1 : ℝ)] with R hR hR1 z hz
    have hRz := hR z hz
    have hRα_le : R ^ α ≤ R ^ α' := Real.rpow_le_rpow_of_exponent_le hR1 (le_max_left α 0)
    have h1_le : (1 : ℝ) ≤ R ^ α' := Real.one_le_rpow hR1 (le_max_right α 0)
    have hsub_re : (gtilde z).re = (g z).re - (g 0).re := rfl
    rw [hsub_re]
    have hneg : -(g 0).re ≤ |(g 0).re| := neg_le_abs (g 0).re
    have hA_le : A * R ^ α ≤ A * R ^ α' := mul_le_mul_of_nonneg_left hRα_le hA
    have h0_le : |(g 0).re| ≤ |(g 0).re| * R ^ α' := le_mul_of_one_le_right (abs_nonneg _) h1_le
    linarith
  have hgt_zero := entire_symmetric_subquadratic_re_eq_zero hgt_diff hgt0 hgt_symm
    (add_nonneg hA (abs_nonneg _)) hα'_lt hgt_re
  intro s
  have hgs : g s = g 0 := sub_eq_zero.mp (hgt_zero s)
  rw [hfac s, hgs, hexp0, mul_one]

/-! ## GAP-2 (Deep): Unconditional `N_up(T) ≤ C * T * log T`, RvM Ratio, & Argument Principle -/

/-- **Unconditional Jensen Upper Bound `N_up(T) ≤ C * T * log T` (`GAP-2`):**
Combining `norm_riemannXi_global_order_one_bound` with `riemannZetaZeroCountUp_jensen_le`
(at radius `R = 2 * (1 + T)`) proves `N_up(T) = O(T log T)` with **zero** hypotheses! -/
@[blueprint "the:satograssmannian-gapsdeep-nup-le-t-log-t"
  (title := "Unconditional Jensen upper bound $N_{\\mathrm{up}}(T) \\le C\\,T\\log T$")
  (statement := /-- Unconditionally, there exists $C > 0$ such that for every $T \ge 2$,
    $N_{\mathrm{up}}(T) \le C\,T\log T$. -/)]
theorem riemannZetaZeroCountUp_le_const_mul_T_log_T :
    ∃ C : ℝ, 0 < C ∧ ∀ T : ℝ, 2 ≤ T →
      (riemannZetaZeroCountUp T : ℝ) ≤ C * T * Real.log T := by
  obtain ⟨C₀, hC₀_ge1, hC₀⟩ := norm_riemannXi_global_order_one_bound
  let C : ℝ := (Real.log (2 * C₀) + 32) / (2 * Real.log 2) + 1
  have hlog2_pos : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hC0_log_nn : 0 ≤ Real.log (2 * C₀) := Real.log_nonneg (by linarith)
  have hC_pos : 0 < C := by positivity
  refine ⟨C, hC_pos, fun T hT => ?_⟩
  let R : ℝ := 2 * (1 + T)
  have hR : 1 + T < R := by dsimp [R]; linarith
  let M : ℝ := C₀ * Real.exp (2 * (R + 2) * Real.log (R + 2))
  have hM_ge1 : 1 ≤ M := by
    dsimp [M, R]
    have hlog_nn : 0 ≤ Real.log (2 * (1 + T) + 2) := Real.log_nonneg (by linarith)
    have hexp_ge1 : 1 ≤ Real.exp (2 * (2 * (1 + T) + 2) * Real.log (2 * (1 + T) + 2)) :=
      Real.one_le_exp (by positivity)
    nlinarith
  have hbound : ∀ z ∈ sphere (0 : ℂ) R, ‖riemannXi z‖ ≤ M := by
    intro z hz
    have hzn : ‖z‖ = R := by simpa [mem_sphere_iff_norm] using hz
    simpa [M, hzn] using hC₀ z
  have hj := riemannZetaZeroCountUp_jensen_le (by linarith) hR hM_ge1 hbound
  have hdiv : R / (1 + T) = 2 := by
    dsimp [R]
    have hpos : (0 : ℝ) < 1 + T := by linarith
    field_simp [hpos.ne']
  rw [hdiv] at hj
  have hlogM : Real.log (2 * M) = Real.log (2 * C₀) + 2 * (R + 2) * Real.log (R + 2) := by
    dsimp [M]
    have h2C : 0 < 2 * C₀ := by linarith
    rw [← mul_assoc, Real.log_mul h2C.ne' (Real.exp_pos _).ne', Real.log_exp]
  rw [hlogM] at hj
  have hlogT_pos : 0 < Real.log T := Real.log_pos (by linarith)
  have hR2_le : R + 2 ≤ 4 * T := by dsimp [R]; linarith
  have hlogR2_le : Real.log (R + 2) ≤ 4 * Real.log T := by
    have h4T_le : R + 2 ≤ T ^ 4 := by
      have hT2 : 4 ≤ T ^ 2 := by nlinarith
      have hT3 : 8 ≤ T ^ 3 := by nlinarith
      have hT4 : 4 * T ≤ T ^ 4 := by nlinarith
      linarith
    calc Real.log (R + 2)
        ≤ Real.log (T ^ 4) := Real.log_le_log (by dsimp [R]; linarith) h4T_le
      _ = 4 * Real.log T := by rw [Real.log_pow]; norm_num
  have hterm_le : 2 * (R + 2) * Real.log (R + 2) ≤ 32 * T * Real.log T := by
    have h1 : 2 * (R + 2) ≤ 8 * T := by linarith
    calc 2 * (R + 2) * Real.log (R + 2)
        ≤ (8 * T) * (4 * Real.log T) :=
          mul_le_mul h1 hlogR2_le (Real.log_nonneg (by dsimp [R]; linarith)) (by positivity)
      _ = 32 * T * Real.log T := by ring
  have hTlogT_ge1 : 1 ≤ T * Real.log T := by
    have hlog2_ge : (1 / 2 : ℝ) ≤ Real.log T := by
      have h1 : Real.log 2 ≤ Real.log T := Real.log_le_log (by norm_num) hT
      have h2 : (1 / 2 : ℝ) ≤ Real.log 2 := by
        have : Real.exp (1 / 2 : ℝ) ≤ 2 := by
          have hsq : (Real.exp (1 / 2 : ℝ)) ^ 2 = Real.exp 1 := by
            rw [← Real.exp_nat_mul]; congr 1; norm_num
          have he : Real.exp 1 ≤ 4 := by linarith [Real.exp_one_lt_d9]
          nlinarith [Real.exp_pos (1 / 2 : ℝ)]
        exact (Real.le_log_iff_exp_le (by norm_num)).mpr this
      linarith
    nlinarith
  have hnum_le : Real.log (2 * C₀) + 2 * (R + 2) * Real.log (R + 2) ≤
      (Real.log (2 * C₀) + 32) * (T * Real.log T) := by
    have h1 : Real.log (2 * C₀) ≤ Real.log (2 * C₀) * (T * Real.log T) := by
      nlinarith
    nlinarith
  calc (riemannZetaZeroCountUp T : ℝ)
      ≤ (Real.log (2 * C₀) + 2 * (R + 2) * Real.log (R + 2)) / (2 * Real.log 2) := hj
    _ ≤ ((Real.log (2 * C₀) + 32) * (T * Real.log T)) / (2 * Real.log 2) :=
        div_le_div_of_nonneg_right hnum_le (by positivity)
    _ = ((Real.log (2 * C₀) + 32) / (2 * Real.log 2)) * (T * Real.log T) := by ring
    _ ≤ C * (T * Real.log T) := by
        refine mul_le_mul_of_nonneg_right ?_ (by positivity)
        dsimp [C]; linarith
    _ = C * T * Real.log T := by ring

/-- **Riemann–von Mangoldt Asymptotic Ratio `N_up(T) / N_RvM(T) → 1` (`GAP-2`):** -/
@[blueprint "the:satograssmannian-gapsdeep-rvm-ratio-one"
  (title := "Riemann--von Mangoldt asymptotic ratio $N_{\\mathrm{up}}(T) / N_{\\mathrm{RvM}}(T) \\to 1$")
  (statement := /-- Any \texttt{RiemannVonMangoldtContract} implies
    $\lim_{T \to +\infty} N_{\mathrm{up}}(T) / N_{\mathrm{RvM}}(T) = 1$. -/)]
theorem rvm_implies_ratio_tendsto_one (R : RiemannVonMangoldtContract) :
    Tendsto (fun T : ℝ => (riemannZetaZeroCountUp T : ℝ) / rvmMainTerm T) atTop (𝓝 1) := by
  -- Show `|N_up(T) / N_RvM(T) - 1| ≤ C * log T / N_RvM(T) → 0`.
  have hbound : Tendsto (fun T : ℝ => R.C * Real.log T / rvmMainTerm T) atTop (𝓝 0) := by
    have hlog_ratio : Tendsto (fun T : ℝ => Real.log T / Real.log (T / (2 * π * Real.exp 1)))
        atTop (𝓝 1) := by
      have hsub : Tendsto (fun T : ℝ =>
          1 + Real.log (2 * π * Real.exp 1) / Real.log (T / (2 * π * Real.exp 1)))
          atTop (𝓝 (1 + 0)) :=
        tendsto_const_nhds.add (tendsto_const_nhds.div_atTop
          (Real.tendsto_log_atTop.comp (tendsto_id.atTop_div_const (by positivity))))
      rw [add_zero] at hsub
      refine hsub.congr' ?_
      filter_upwards [eventually_gt_atTop (2 * π * Real.exp 1 * Real.exp 1)] with T hT
      have h2pie : 0 < 2 * π * Real.exp 1 := by positivity
      have hTpos : 0 < T := by
        have : (1 : ℝ) < Real.exp 1 := Real.one_lt_exp_iff.mpr zero_lt_one
        nlinarith
      have hgt1 : 1 < T / (2 * π * Real.exp 1) := by
        rw [one_lt_div h2pie]
        have : (1 : ℝ) < Real.exp 1 := Real.one_lt_exp_iff.mpr zero_lt_one
        nlinarith
      have hlog_ne : Real.log (T / (2 * π * Real.exp 1)) ≠ 0 := (Real.log_pos hgt1).ne'
      have hsplit : Real.log T = Real.log (T / (2 * π * Real.exp 1)) +
          Real.log (2 * π * Real.exp 1) := by
        rw [← Real.log_mul (div_pos hTpos h2pie).ne' h2pie.ne', div_mul_cancel₀ _ h2pie.ne']
      rw [hsplit]
      field_simp [hlog_ne]
    have hinvT : Tendsto (fun T : ℝ => (R.C * (2 * π)) / T) atTop (𝓝 0) :=
      tendsto_const_nhds.div_atTop tendsto_id
    have hprod : Tendsto (fun T : ℝ =>
        ((R.C * (2 * π)) / T) * (Real.log T / Real.log (T / (2 * π * Real.exp 1))))
        atTop (𝓝 (0 * 1)) :=
      hinvT.mul hlog_ratio
    rw [zero_mul] at hprod
    refine hprod.congr' ?_
    filter_upwards [eventually_gt_atTop (2 * π * Real.exp 1 * Real.exp 1)] with T hT
    unfold rvmMainTerm
    have h2pi : (2 * π : ℝ) ≠ 0 := by positivity
    field_simp [h2pi]
  rw [tendsto_iff_norm_sub_tendsto_zero]
  refine squeeze_zero_norm' ?_ hbound
  filter_upwards [eventually_ge_atTop (max R.T₀ (2 * π * Real.exp 1 * Real.exp 1))] with T hT
  have hT_R : R.T₀ ≤ T := (le_max_left _ _).trans hT
  have hT_big : 2 * π * Real.exp 1 * Real.exp 1 ≤ T := (le_max_right _ _).trans hT
  have h2pie : 0 < 2 * π * Real.exp 1 := by positivity
  have he1 : (1 : ℝ) < Real.exp 1 := Real.one_lt_exp_iff.mpr zero_lt_one
  have hTpos : 0 < T := by nlinarith
  have hgt1 : 1 < T / (2 * π * Real.exp 1) := by
    rw [one_lt_div h2pie]; nlinarith
  have hrvm_pos : 0 < rvmMainTerm T := by
    unfold rvmMainTerm
    exact mul_pos (div_pos hTpos (by positivity)) (Real.log_pos hgt1)
  rw [norm_norm, Real.norm_eq_abs, div_sub_one hrvm_pos.ne', abs_div, abs_of_pos hrvm_pos]
  exact div_le_div_of_nonneg_right (R.herr T hT_R) hrvm_pos.le

/-- **Rectangle Argument-Principle + Stirling Decomposition Contract (`GAP-2`):**
Packages the classical decomposition `N_up(T) = θ_RS(T)/π + 1 + S(T)` together with Stirling's
asymptotic `|θ_RS(T)/π - N_RvM(T)| ≤ C_stirling * log T` and Backlund's argument bound
`|S(T)| ≤ C_backlund * log T`, unconditionally yielding a `RiemannVonMangoldtContract`. -/
@[blueprint "def:satograssmannian-gapsdeep-rvm-arg-principle"
  (title := "Rectangle argument-principle + Stirling decomposition for $N_{\\mathrm{up}}(T)$")
  (statement := /-- Packages $\theta_{\mathrm{RS}}(T)$ and $S(T)$ satisfying
    $N_{\mathrm{up}}(T) = \theta_{\mathrm{RS}}(T)/\pi + 1 + S(T)$ with $O(\log T)$ Stirling
    and Backlund bounds, yielding a \texttt{RiemannVonMangoldtContract}. -/)]
structure RiemannVonMangoldtArgumentPrincipleContract where
  T₀ : ℝ
  hT₀ : 2 * π * Real.exp 1 < T₀
  thetaRS : ℝ → ℝ
  S_arg : ℝ → ℝ
  C_stirling : ℝ
  C_backlund : ℝ
  hC_stirling : 0 ≤ C_stirling
  hC_backlund : 0 ≤ C_backlund
  harg_eq : ∀ T, T₀ ≤ T → (riemannZetaZeroCountUp T : ℝ) = thetaRS T / π + 1 + S_arg T
  hstirling : ∀ T, T₀ ≤ T → |thetaRS T / π - rvmMainTerm T| ≤ C_stirling * Real.log T
  hbacklund : ∀ T, T₀ ≤ T → |S_arg T| ≤ C_backlund * Real.log T

/-- Every `RiemannVonMangoldtArgumentPrincipleContract` constructs a `RiemannVonMangoldtContract`. -/
@[blueprint "the:satograssmannian-gapsdeep-rvm-arg-to-contract"
  (title := "Argument-principle + Stirling decomposition constructs a RvM contract")
  (statement := /-- Any \texttt{RiemannVonMangoldtArgumentPrincipleContract} produces an
    inhabitant of \texttt{RiemannVonMangoldtContract}. -/)]
def RiemannVonMangoldtArgumentPrincipleContract.toRiemannVonMangoldtContract
    (A : RiemannVonMangoldtArgumentPrincipleContract) : RiemannVonMangoldtContract where
  T₀ := A.T₀
  C := A.C_stirling + A.C_backlund + 1
  hT₀ := A.hT₀
  hC := by linarith [A.hC_stirling, A.hC_backlund]
  herr := fun T hT => by
    have hlog_ge1 : 1 ≤ Real.log T := by
      have hge_e : Real.exp 1 ≤ T := by
        have h2pi : 1 ≤ 2 * π := by linarith [Real.pi_gt_three]
        have : Real.exp 1 ≤ 2 * π * Real.exp 1 := le_mul_of_one_le_left (Real.exp_pos 1).le h2pi
        linarith [A.hT₀]
      calc (1 : ℝ) = Real.log (Real.exp 1) := (Real.log_exp 1).symm
        _ ≤ Real.log T := Real.log_le_log (Real.exp_pos 1) hge_e
    rw [A.harg_eq T hT]
    have hsplit : A.thetaRS T / π + 1 + A.S_arg T - rvmMainTerm T =
        (A.thetaRS T / π - rvmMainTerm T) + (A.S_arg T + 1) := by ring
    rw [hsplit]
    calc |(A.thetaRS T / π - rvmMainTerm T) + (A.S_arg T + 1)|
        ≤ |A.thetaRS T / π - rvmMainTerm T| + |A.S_arg T + 1| := abs_add_le _ _
      _ ≤ |A.thetaRS T / π - rvmMainTerm T| + (|A.S_arg T| + |(1 : ℝ)|) := by
          gcongr; exact abs_add_le (A.S_arg T) 1
      _ ≤ A.C_stirling * Real.log T + (A.C_backlund * Real.log T + 1) := by
          have h1 : |(1 : ℝ)| = 1 := abs_one
          rw [h1]
          linarith [A.hstirling T hT, A.hbacklund T hT]
      _ ≤ (A.C_stirling + A.C_backlund + 1) * Real.log T := by nlinarith

/-! ## GAP-4 (Deep): Super-Exponential `dbnPhi` Decay, Entirety, Heat PDE, & Rodgers–Tao -/

/-- **Explicit Super-Exponential Decay of `dbnPhi u` (`GAP-4`):**
For every `u ≥ 0`, `dbnPhi u ≤ C * exp (9 * u - (π / 2) * exp (4 * u))`. -/
@[blueprint "the:satograssmannian-gapsdeep-dbnphi-superexp"
  (title := "Super-exponential decay bound on the de Bruijn--Newman kernel $\\Phi(u)$")
  (statement := /-- There exists $C > 0$ such that for every $u \ge 0$,
    $\Phi(u) \le C\,\exp\!\big(9u - \tfrac{\pi}{2} e^{4u}\big)$. -/)]
theorem dbnPhi_superexp_bound :
    ∃ C : ℝ, 0 < C ∧ ∀ u : ℝ, 0 ≤ u →
      dbnPhi u ≤ C * Real.exp (9 * u - (π / 2) * Real.exp (4 * u)) := by
  let S : ℝ := ∑' n : ℕ, (Real.exp (-(1 / 2 : ℝ))) ^ n
  have hS_summ : Summable (fun n : ℕ => (Real.exp (-(1 / 2 : ℝ))) ^ n) :=
    summable_geometric_of_lt_one (Real.exp_pos _).le (Real.exp_lt_one_iff.mpr (by norm_num))
  have hS_pos : 0 < S :=
    (by norm_num : (0 : ℝ) < (Real.exp (-(1 / 2 : ℝ))) ^ 0).trans_le
      (hS_summ.le_tsum 0 fun _ _ => pow_nonneg (Real.exp_pos _).le _)
  let C : ℝ := 2 * π ^ 2 * 24 * S
  refine ⟨C, by positivity, fun u hu => ?_⟩
  unfold dbnPhi
  have hpi : (3 : ℝ) < π := Real.pi_gt_three
  have hexp4 : (1 : ℝ) ≤ Real.exp (4 * u) := Real.one_le_exp (by linarith)
  have hterm_le : ∀ n : ℕ, dbnPhiTerm (n + 1) u ≤
      (2 * π ^ 2 * 24 * Real.exp (9 * u - (π / 2) * Real.exp (4 * u))) *
        (Real.exp (-(1 / 2 : ℝ))) ^ n := by
    intro n
    unfold dbnPhiTerm
    have hsub : 2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u) -
        3 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u) ≤
        2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u) := by
      have : 0 ≤ 3 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u) := by positivity
      linarith
    have hexp_split : Real.exp (-(π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u))) ≤
        Real.exp (-(π / 2) * Real.exp (4 * u)) *
          Real.exp (-((n + 1 : ℕ) : ℝ)) * Real.exp (-(1 / 2 : ℝ) * (n : ℝ)) := by
      rw [← Real.exp_add, ← Real.exp_add]
      refine Real.exp_le_exp.mpr ?_
      have hn1 : (1 : ℝ) ≤ ((n + 1 : ℕ) : ℝ) := by exact_mod_cast Nat.succ_pos n
      have hsq : ((n + 1 : ℕ) : ℝ) ≤ ((n + 1 : ℕ) : ℝ) ^ 2 := by nlinarith
      have hhalf1 : (π / 2) * Real.exp (4 * u) ≤
          (π / 2) * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) := by
        have h1 : (1 : ℝ) ≤ ((n + 1 : ℕ) : ℝ) ^ 2 := by nlinarith
        have hpos : 0 < (π / 2) * Real.exp (4 * u) := by positivity
        nlinarith
      have hhalf2 : ((n + 1 : ℕ) : ℝ) + (1 / 2 : ℝ) * (n : ℝ) ≤
          (π / 2) * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) := by
        have h3 : (3 / 2 : ℝ) * ((n + 1 : ℕ) : ℝ) ≤ (π / 2) * ((n + 1 : ℕ) : ℝ) ^ 2 := by
          nlinarith
        have h4 : (π / 2) * ((n + 1 : ℕ) : ℝ) ^ 2 ≤
            (π / 2) * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) :=
          le_mul_of_one_le_right (by positivity) hexp4
        push_cast at h3 h4 ⊢
        linarith
      have hsum_pi : -(π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u)) =
          -((π / 2) * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u)) +
          -((π / 2) * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u)) := by ring
      have hneg1 : -(π / 2) * Real.exp (4 * u) + -((n + 1 : ℕ) : ℝ) + -(1 / 2 : ℝ) * (n : ℝ) =
          -((π / 2) * Real.exp (4 * u)) + -(((n + 1 : ℕ) : ℝ) + (1 / 2 : ℝ) * (n : ℝ)) := by ring
      linarith
    have hpow4_le : ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (-((n + 1 : ℕ) : ℝ)) ≤ 24 := by
      have htail := Real.pow_div_factorial_le_exp ((n + 1 : ℕ) : ℝ) (by positivity) 4
      have hfac : (Nat.factorial 4 : ℝ) = 24 := by norm_num [Nat.factorial]
      rw [hfac, div_le_iff₀ (by norm_num : (0 : ℝ) < 24)] at htail
      rw [Real.exp_neg]
      calc ((n + 1 : ℕ) : ℝ) ^ 4 * (Real.exp ((n + 1 : ℕ) : ℝ))⁻¹
          ≤ (Real.exp ((n + 1 : ℕ) : ℝ) * 24) * (Real.exp ((n + 1 : ℕ) : ℝ))⁻¹ :=
            mul_le_mul_of_nonneg_right htail (by positivity)
        _ = 24 := by field_simp [(Real.exp_pos _).ne']
    have hexp_pow : Real.exp (-(1 / 2 : ℝ) * (n : ℝ)) = (Real.exp (-(1 / 2 : ℝ))) ^ n := by
      rw [← Real.exp_nat_mul]; congr 1; ring
    have hexp_9 : Real.exp (9 * u) * Real.exp (-(π / 2) * Real.exp (4 * u)) =
        Real.exp (9 * u - (π / 2) * Real.exp (4 * u)) := by
      rw [← Real.exp_add]; congr 1; ring
    calc (2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u) -
            3 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u)) *
            Real.exp (-(π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u)))
        ≤ (2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u)) *
            (Real.exp (-(π / 2) * Real.exp (4 * u)) *
              Real.exp (-((n + 1 : ℕ) : ℝ)) * Real.exp (-(1 / 2 : ℝ) * (n : ℝ))) :=
          mul_le_mul hsub hexp_split (Real.exp_pos _).le (by positivity)
      _ = 2 * π ^ 2 * (Real.exp (9 * u) * Real.exp (-(π / 2) * Real.exp (4 * u))) *
            (((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (-((n + 1 : ℕ) : ℝ))) *
            Real.exp (-(1 / 2 : ℝ) * (n : ℝ)) := by ring
      _ ≤ 2 * π ^ 2 * (Real.exp (9 * u) * Real.exp (-(π / 2) * Real.exp (4 * u))) *
            24 * Real.exp (-(1 / 2 : ℝ) * (n : ℝ)) := by
          refine mul_le_mul_of_nonneg_right ?_ (Real.exp_pos _).le
          exact mul_le_mul_of_nonneg_left hpow4_le (by positivity)
      _ = (2 * π ^ 2 * 24 * Real.exp (9 * u - (π / 2) * Real.exp (4 * u))) *
            (Real.exp (-(1 / 2 : ℝ))) ^ n := by
          rw [hexp_9, hexp_pow]; ring
  calc ∑' n : ℕ, dbnPhiTerm (n + 1) u
      ≤ ∑' n : ℕ, (2 * π ^ 2 * 24 * Real.exp (9 * u - (π / 2) * Real.exp (4 * u))) *
          (Real.exp (-(1 / 2 : ℝ))) ^ n :=
        (dbnPhiTerm_summable hu).tsum_le_tsum hterm_le (hS_summ.mul_left _)
    _ = C * Real.exp (9 * u - (π / 2) * Real.exp (4 * u)) := by
        rw [tsum_mul_left]
        dsimp [C, S]; ring

/-- Elementary modulus bound `‖Complex.cos w‖ ≤ exp |w.im|`. -/
private lemma norm_cos_le_exp_abs_im (w : ℂ) : ‖Complex.cos w‖ ≤ Real.exp |w.im| := by
  rw [Complex.cos]
  have h1 : ‖Complex.exp (w * Complex.I)‖ ≤ Real.exp |w.im| := by
    rw [Complex.norm_exp]
    have hre : (w * Complex.I).re = -w.im := by simp
    rw [hre]
    exact Real.exp_le_exp.mpr (neg_le_abs w.im)
  have h2 : ‖Complex.exp (-w * Complex.I)‖ ≤ Real.exp |w.im| := by
    rw [Complex.norm_exp]
    have hre : (-w * Complex.I).re = w.im := by simp
    rw [hre]
    exact Real.exp_le_exp.mpr (le_abs_self w.im)
  calc ‖(Complex.exp (w * Complex.I) + Complex.exp (-w * Complex.I)) / 2‖
      = ‖Complex.exp (w * Complex.I) + Complex.exp (-w * Complex.I)‖ / 2 := by
        rw [norm_div, Complex.norm_ofNat]
    _ ≤ (‖Complex.exp (w * Complex.I)‖ + ‖Complex.exp (-w * Complex.I)‖) / 2 :=
        div_le_div_of_nonneg_right (norm_add_le _ _) (by norm_num)
    _ ≤ (Real.exp |w.im| + Real.exp |w.im|) / 2 :=
        div_le_div_of_nonneg_right (add_le_add h1 h2) (by norm_num)
    _ = Real.exp |w.im| := by ring

/-- Elementary modulus bound `‖Complex.sin w‖ ≤ exp |w.im|`. -/
private lemma norm_sin_le_exp_abs_im (w : ℂ) : ‖Complex.sin w‖ ≤ Real.exp |w.im| := by
  rw [Complex.sin]
  have h1 : ‖Complex.exp (-w * Complex.I)‖ ≤ Real.exp |w.im| := by
    rw [Complex.norm_exp]
    have hre : (-w * Complex.I).re = w.im := by simp
    rw [hre]
    exact Real.exp_le_exp.mpr (le_abs_self w.im)
  have h2 : ‖Complex.exp (w * Complex.I)‖ ≤ Real.exp |w.im| := by
    rw [Complex.norm_exp]
    have hre : (w * Complex.I).re = -w.im := by simp
    rw [hre]
    exact Real.exp_le_exp.mpr (neg_le_abs w.im)
  calc ‖(Complex.exp (-w * Complex.I) - Complex.exp (w * Complex.I)) * Complex.I / 2‖
      = ‖Complex.exp (-w * Complex.I) - Complex.exp (w * Complex.I)‖ / 2 := by
        rw [norm_div, norm_mul, Complex.norm_I, mul_one, Complex.norm_ofNat]
    _ ≤ (‖Complex.exp (-w * Complex.I)‖ + ‖Complex.exp (w * Complex.I)‖) / 2 :=
        div_le_div_of_nonneg_right (norm_sub_le _ _) (by norm_num)
    _ ≤ (Real.exp |w.im| + Real.exp |w.im|) / 2 :=
        div_le_div_of_nonneg_right (add_le_add h1 h2) (by norm_num)
    _ = Real.exp |w.im| := by ring

/-- `dbnPhi` is `AEStronglyMeasurable` on `(0, ∞)`. -/
private lemma aestronglyMeasurable_dbnPhi :
    AEStronglyMeasurable dbnPhi (volume.restrict (Set.Ioi 0)) := by
  have hcont : ∀ N : ℕ, Continuous (fun u : ℝ => ∑ n ∈ Finset.range N, dbnPhiTerm (n + 1) u) := by
    intro N
    induction N with
    | zero => simp; exact continuous_const
    | succ N ih =>
      simp only [Finset.sum_range_succ]
      exact ih.add (by unfold dbnPhiTerm; fun_prop)
  refine aestronglyMeasurable_of_tendsto_ae atTop
    (fun N => (hcont N).aestronglyMeasurable) ?_
  filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu
  exact (dbnPhiTerm_summable (Set.mem_Ioi.mp hu).le).hasSum.tendsto_sum_nat

/-- `(dbnPhi · : ℝ → ℂ)` is `AEStronglyMeasurable` on `(0, ∞)`. -/
private lemma aestronglyMeasurable_dbnPhi_complex :
    AEStronglyMeasurable (fun u : ℝ => (dbnPhi u : ℂ)) (volume.restrict (Set.Ioi 0)) :=
  Complex.continuous_ofReal.comp_aestronglyMeasurable aestronglyMeasurable_dbnPhi

/-- Auxiliary integrability: for any polynomial-in-`u` and quadratic-exponential factor,
`u ↦ u^k * exp(a * u^2 + b * u) * dbnPhi u` is integrable on `(0, ∞)`. -/
private lemma integrableOn_dbn_weighted (k : ℕ) (a b : ℝ) :
    IntegrableOn (fun u : ℝ => u ^ k * Real.exp (a * u ^ 2 + b * u) * dbnPhi u) (Set.Ioi 0) := by
  obtain ⟨C, hC_pos, hC⟩ := dbnPhi_superexp_bound
  have hphi_meas : AEStronglyMeasurable dbnPhi (volume.restrict (Set.Ioi 0)) :=
    aestronglyMeasurable_dbnPhi
  -- Show `u ↦ u^k * exp(a u^2 + (b + 10) u - (π/2) exp(4 u))` tends to `0` at `+∞`, hence is bounded on `[0, ∞)`.
  let g : ℝ → ℝ := fun u => u ^ k * Real.exp (a * u ^ 2 + (b + 10) * u - (π / 2) * Real.exp (4 * u))
  have hg_cont : Continuous g := by dsimp [g]; fun_prop
  have hg_tendsto : Tendsto g atTop (𝓝 0) := by
    -- For `u ≥ 1`, `u^k ≤ exp(k * u)` and `(π/2) exp(4u) ≥ 16 u^3` via `(4u)^3 / 6 ≤ exp(4u)`.
    have hbound : ∀ᶠ u : ℝ in atTop, ‖g u‖ ≤ Real.exp (-u) := by
      have hcubic : Tendsto (fun u : ℝ => a * u ^ 2 + (b + 10 + (k : ℝ) + 1) * u - 16 * u ^ 3)
          atTop atBot := by
        have h1 : Tendsto (fun u : ℝ => u ^ 3 * (a / u + (b + 10 + (k : ℝ) + 1) / u ^ 2 - 16))
            atTop atBot := by
          have hu3 : Tendsto (fun u : ℝ => u ^ 3) atTop atTop :=
            tendsto_pow_atTop (by norm_num)
          have hfac : Tendsto (fun u : ℝ => a / u + (b + 10 + (k : ℝ) + 1) / u ^ 2 - 16)
              atTop (𝓝 (0 + 0 - 16)) :=
            ((tendsto_const_nhds.div_atTop tendsto_id).add
              (tendsto_const_nhds.div_atTop (tendsto_pow_atTop (by norm_num)))).sub tendsto_const_nhds
          rw [zero_add, zero_sub] at hfac
          exact hu3.atTop_mul_neg (by norm_num : (-16 : ℝ) < 0) hfac
        refine h1.congr' ?_
        filter_upwards [eventually_gt_atTop (0 : ℝ)] with u hu
        field_simp [hu.ne']
      filter_upwards [eventually_ge_atTop (1 : ℝ), hcubic.eventually (eventually_le_atBot (0 : ℝ))]
        with u hu hneg
      have hgnn : 0 ≤ g u := mul_nonneg (pow_nonneg (by linarith) k) (Real.exp_pos _).le
      rw [Real.norm_eq_abs, abs_of_nonneg hgnn]
      have huk : u ^ k ≤ Real.exp ((k : ℝ) * u) := by
        calc u ^ k ≤ (Real.exp u) ^ k :=
              pow_le_pow_left₀ (by linarith) (by linarith [Real.add_one_le_exp u]) k
          _ = Real.exp ((k : ℝ) * u) := by rw [← Real.exp_nat_mul]
      have hexp4_cubic : 16 * u ^ 3 ≤ (π / 2) * Real.exp (4 * u) := by
        have htail := Real.pow_div_factorial_le_exp (4 * u) (by linarith) 3
        have hfac : (Nat.factorial 3 : ℝ) = 6 := by norm_num [Nat.factorial]
        rw [hfac] at htail
        have hpi : (3 : ℝ) < π := Real.pi_gt_three
        have h32 : (32 / 3 : ℝ) * u ^ 3 ≤ Real.exp (4 * u) := by
          have : (4 * u) ^ 3 / 6 = (32 / 3 : ℝ) * u ^ 3 := by ring
          linarith
        nlinarith [pow_nonneg (by linarith : (0 : ℝ) ≤ u) 3]
      calc g u ≤ Real.exp ((k : ℝ) * u) *
            Real.exp (a * u ^ 2 + (b + 10) * u - (π / 2) * Real.exp (4 * u)) :=
            mul_le_mul_of_nonneg_right huk (Real.exp_pos _).le
        _ = Real.exp (a * u ^ 2 + (b + 10 + (k : ℝ)) * u - (π / 2) * Real.exp (4 * u)) := by
            rw [← Real.exp_add]; congr 1; ring
        _ ≤ Real.exp (-u) := Real.exp_le_exp.mpr (by linarith)
    exact squeeze_zero_norm' hbound (Real.tendsto_exp_neg_atTop_nhds_zero)
  -- Continuous on `[0, ∞)` and tending to `0` at `+∞` implies bounded by some `M ≥ 0` on `[0, ∞)`.
  obtain ⟨U, hU⟩ := eventually_atTop.mp (hg_tendsto.eventually (Metric.ball_mem_nhds 0 zero_lt_one))
  let U0 : ℝ := max U 0
  have hcomp : IsCompact (Set.Icc 0 U0) := isCompact_Icc
  obtain ⟨M0, hM0⟩ := hcomp.exists_bound_of_continuousOn hg_cont.continuousOn
  let M : ℝ := max (max M0 1) 0
  have hM_nn : 0 ≤ M := le_max_right _ _
  have hg_le_M : ∀ u : ℝ, 0 ≤ u → g u ≤ M := by
    intro u hu
    by_cases hle : u ≤ U0
    · have := hM0 u ⟨hu, hle⟩
      rw [Real.norm_eq_abs] at this
      exact (le_abs_self _).trans (this.trans ((le_max_left _ _).trans (le_max_left _ _)))
    · push Not at hle
      have hball := hU u ((le_max_left U 0).trans hle.le)
      rw [dist_zero_right, Real.norm_eq_abs] at hball
      exact (le_abs_self _).trans (hball.le.trans ((le_max_right _ _).trans (le_max_left _ _)))
  have hdom_int : IntegrableOn (fun u : ℝ => (C * M) * Real.exp (-u)) (Set.Ioi 0) := by
    have h1 := integrableOn_exp_mul_Ioi (a := -1) (by norm_num) 0
    have h2 : (fun u : ℝ => Real.exp ((-1 : ℝ) * u)) = fun u => Real.exp (-u) := by
      funext u; ring_nf
    rw [h2] at h1
    exact h1.const_mul (C * M)
  refine Integrable.mono' hdom_int ?_ ?_
  · exact ((continuous_pow k).mul (by fun_prop : Continuous fun u : ℝ =>
      Real.exp (a * u ^ 2 + b * u))).aestronglyMeasurable.mul hphi_meas
  · filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu
    have hu_pos : 0 < u := Set.mem_Ioi.mp hu
    have hnn : 0 ≤ u ^ k * Real.exp (a * u ^ 2 + b * u) * dbnPhi u :=
      mul_nonneg (mul_nonneg (pow_nonneg hu_pos.le k) (Real.exp_pos _).le)
        (dbnPhi_pos hu_pos.le).le
    rw [Real.norm_eq_abs, abs_of_nonneg hnn]
    have hstep : u ^ k * Real.exp (a * u ^ 2 + b * u) * dbnPhi u ≤
        C * g u * Real.exp (-u) := by
      have hphi := hC u hu_pos.le
      calc u ^ k * Real.exp (a * u ^ 2 + b * u) * dbnPhi u
          ≤ u ^ k * Real.exp (a * u ^ 2 + b * u) *
              (C * Real.exp (9 * u - (π / 2) * Real.exp (4 * u))) :=
            mul_le_mul_of_nonneg_left hphi (mul_nonneg (pow_nonneg hu_pos.le k) (Real.exp_pos _).le)
        _ = C * (u ^ k * Real.exp (a * u ^ 2 + (b + 10) * u - (π / 2) * Real.exp (4 * u))) *
              Real.exp (-u) := by
            have hexp : Real.exp (a * u ^ 2 + b * u) *
                Real.exp (9 * u - (π / 2) * Real.exp (4 * u)) =
                Real.exp (a * u ^ 2 + (b + 10) * u - (π / 2) * Real.exp (4 * u)) *
                  Real.exp (-u) := by
              rw [← Real.exp_add, ← Real.exp_add]; congr 1; ring
            calc u ^ k * Real.exp (a * u ^ 2 + b * u) *
                  (C * Real.exp (9 * u - (π / 2) * Real.exp (4 * u)))
                = C * (u ^ k * (Real.exp (a * u ^ 2 + b * u) *
                    Real.exp (9 * u - (π / 2) * Real.exp (4 * u)))) := by ring
              _ = C * (u ^ k * (Real.exp (a * u ^ 2 + (b + 10) * u - (π / 2) * Real.exp (4 * u)) *
                    Real.exp (-u))) := by rw [hexp]
              _ = C * (u ^ k * Real.exp (a * u ^ 2 + (b + 10) * u - (π / 2) * Real.exp (4 * u))) *
                    Real.exp (-u) := by ring
        _ = C * g u * Real.exp (-u) := rfl
    exact hstep.trans (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (hg_le_M u hu_pos.le) hC_pos.le) (Real.exp_pos _).le)

/-- **Unconditional Integrability of `dbnHeatIntegrand t z` on `(0, ∞)` (`GAP-4`):** -/
@[blueprint "the:satograssmannian-gapsdeep-dbn-integrable"
  (title := "Unconditional integrability of the de Bruijn--Newman integrand $K_t(z, u)$")
  (statement := /-- For every $t \in \mathbb{R}$ and $z \in \mathbb{C}$,
    $u \mapsto e^{t u^2}\Phi(u)\cos(u z)$ is integrable on $(0, \infty)$. -/)]
theorem integrableOn_dbnHeatIntegrand (t : ℝ) (z : ℂ) :
    IntegrableOn (dbnHeatIntegrand t z) (Set.Ioi 0) := by
  have hphi_meas := aestronglyMeasurable_dbnPhi_complex
  have hdom := integrableOn_dbn_weighted 0 t |z.im|
  refine Integrable.mono' hdom ?_ ?_
  · unfold dbnHeatIntegrand
    have h1 : Continuous fun u : ℝ => Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) := by fun_prop
    have h2 : Continuous fun u : ℝ => Complex.cos ((u : ℂ) * z) := by fun_prop
    exact (h1.aestronglyMeasurable.mul hphi_meas).mul h2.aestronglyMeasurable
  · filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu
    have hu_pos : 0 < u := Set.mem_Ioi.mp hu
    unfold dbnHeatIntegrand
    rw [norm_mul, norm_mul, Complex.norm_exp, Complex.norm_real,
      Real.norm_eq_abs, abs_of_pos (dbnPhi_pos hu_pos.le)]
    have hre_exp : ((t : ℂ) * (u : ℂ) ^ 2).re = t * u ^ 2 := by
      have : (t : ℂ) * (u : ℂ) ^ 2 = ((t * u ^ 2 : ℝ) : ℂ) := by push_cast; rfl
      rw [this, Complex.ofReal_re]
    rw [hre_exp]
    have hcos : ‖Complex.cos ((u : ℂ) * z)‖ ≤ Real.exp (|z.im| * u) := by
      have h1 := norm_cos_le_exp_abs_im ((u : ℂ) * z)
      have him : |((u : ℂ) * z).im| = |z.im| * u := by
        simp [abs_mul, abs_of_pos hu_pos, mul_comm]
      rwa [him] at h1
    calc Real.exp (t * u ^ 2) * dbnPhi u * ‖Complex.cos ((u : ℂ) * z)‖
        ≤ Real.exp (t * u ^ 2) * dbnPhi u * Real.exp (|z.im| * u) :=
          mul_le_mul_of_nonneg_left hcos (mul_nonneg (Real.exp_pos _).le (dbnPhi_pos hu_pos.le).le)
      _ = u ^ 0 * Real.exp (t * u ^ 2 + |z.im| * u) * dbnPhi u := by
          rw [pow_zero, one_mul, Real.exp_add]; ring

/-- **Strict Positivity `0 < (dbnIntegralFlow t 0).re` (`GAP-4`):**
In particular, `dbnIntegralFlow t` is **never** identically zero for any `t : ℝ`. -/
@[blueprint "the:satograssmannian-gapsdeep-dbn-zero-pos"
  (title := "Strict positivity $H_t(0) > 0$ for all $t \\in \\mathbb{R}$")
  (statement := /-- For every $t \in \mathbb{R}$, $\operatorname{Re} H_t(0) > 0$,
    hence $H_t(0) \neq 0$. -/)]
theorem dbnIntegralFlow_zero_re_pos (t : ℝ) :
    0 < (dbnIntegralFlow t 0).re := by
  unfold dbnIntegralFlow
  have hcast : (fun u : ℝ => dbnHeatIntegrand t 0 u) =
      fun u : ℝ => ((Real.exp (t * u ^ 2) * dbnPhi u : ℝ) : ℂ) := by
    funext u
    unfold dbnHeatIntegrand
    simp [Complex.ofReal_exp]
  rw [hcast]
  have hreal : (∫ u in Set.Ioi (0 : ℝ), ((Real.exp (t * u ^ 2) * dbnPhi u : ℝ) : ℂ)) =
      ((∫ u in Set.Ioi (0 : ℝ), Real.exp (t * u ^ 2) * dbnPhi u : ℝ) : ℂ) :=
    integral_ofReal
  rw [hreal, Complex.ofReal_re]
  have hint : IntegrableOn (fun u : ℝ => Real.exp (t * u ^ 2) * dbnPhi u) (Set.Ioi 0) := by
    simpa using integrableOn_dbn_weighted 0 t 0
  let f0 : ℝ → ℝ := fun u => Real.exp (t * u ^ 2) * dbnPhiTerm 1 u
  have hf0_cont : Continuous f0 := by
    dsimp [f0]; unfold dbnPhiTerm; fun_prop
  obtain ⟨u₀, hu₀_mem, hu₀_min⟩ :=
    (isCompact_Icc (a := (0 : ℝ)) (b := 1)).exists_isMinOn
      ⟨0, Set.left_mem_Icc.mpr zero_le_one⟩ hf0_cont.continuousOn
  have hm_pos : 0 < f0 u₀ := mul_pos (Real.exp_pos _) (dbnPhiTerm_pos 0 hu₀_mem.1)
  have hsub : Set.Ioc (0 : ℝ) 1 ⊆ Set.Ioi (0 : ℝ) := fun _ hu => hu.1
  have h1 : (∫ u in Set.Ioc (0 : ℝ) 1, f0 u₀) ≤
      ∫ u in Set.Ioc (0 : ℝ) 1, Real.exp (t * u ^ 2) * dbnPhi u := by
    refine MeasureTheory.setIntegral_mono_on (integrableOn_const (hs := measure_Ioc_lt_top.ne))
      (hint.mono_set hsub) measurableSet_Ioc fun u hu => ?_
    have hmin : f0 u₀ ≤ f0 u := hu₀_min ⟨hu.1.le, hu.2⟩
    have hphi : dbnPhiTerm 1 u ≤ dbnPhi u :=
      (dbnPhiTerm_summable hu.1.le).le_tsum 0 fun k _ => (dbnPhiTerm_pos k hu.1.le).le
    exact hmin.trans (mul_le_mul_of_nonneg_left hphi (Real.exp_pos _).le)
  have h2 : (∫ u in Set.Ioc (0 : ℝ) 1, Real.exp (t * u ^ 2) * dbnPhi u) ≤
      ∫ u in Set.Ioi (0 : ℝ), Real.exp (t * u ^ 2) * dbnPhi u := by
    refine MeasureTheory.setIntegral_mono_set hint ?_ (Eventually.of_forall hsub)
    filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu
    exact mul_nonneg (Real.exp_pos _).le (dbnPhi_pos (Set.mem_Ioi.mp hu).le).le
  have hconst_int : (∫ _u in Set.Ioc (0 : ℝ) 1, f0 u₀) = f0 u₀ := by
    simp
  linarith

/-- Nonvanishing `dbnIntegralFlow t 0 ≠ 0` for every `t : ℝ`. -/
theorem dbnIntegralFlow_zero_ne_zero (t : ℝ) : dbnIntegralFlow t 0 ≠ 0 := by
  intro h0
  have hpos := dbnIntegralFlow_zero_re_pos t
  rw [h0, Complex.zero_re] at hpos
  linarith

/-- **Entirety and Exact `z`-Derivative of `dbnIntegralFlow t` (`GAP-4`):**
For every `t : ℝ` and `z : ℂ`, `dbnIntegralFlow t` has complex derivative
`∫ u in Ioi 0, -(u : ℂ) * exp(t u²) * Φ(u) * sin(u z)`. -/
@[blueprint "the:satograssmannian-gapsdeep-dbn-hasderiv-z"
  (title := "Complex $z$-differentiability of the concrete de Bruijn--Newman flow $H_t(z)$")
  (statement := /-- For every $t \in \mathbb{R}$ and $z \in \mathbb{C}$,
    $H_t'(z) = -\int_0^\infty u\,e^{t u^2}\Phi(u)\sin(u z)\,\mathrm{d}u$. -/)]
theorem hasDerivAt_dbnIntegralFlow_z (t : ℝ) (z : ℂ) :
    HasDerivAt (dbnIntegralFlow t)
      (∫ u in Set.Ioi (0 : ℝ),
        -((u : ℂ) * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) *
          Complex.sin ((u : ℂ) * z))) z := by
  let F : ℂ → ℝ → ℂ := fun w u => dbnHeatIntegrand t w u
  let F' : ℂ → ℝ → ℂ := fun w u =>
    -((u : ℂ) * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) *
      Complex.sin ((u : ℂ) * w))
  let bound : ℝ → ℝ := fun u => u ^ 1 * Real.exp (t * u ^ 2 + (|z.im| + 1) * u) * dbnPhi u
  have hphi_meas := aestronglyMeasurable_dbnPhi_complex
  have hres := hasDerivAt_integral_of_dominated_loc_of_deriv_le
    (μ := volume.restrict (Set.Ioi (0 : ℝ)))
    (F := F) (F' := F') (x₀ := z) (s := Metric.ball z 1) (bound := bound)
    (Metric.ball_mem_nhds z zero_lt_one)
    (Eventually.of_forall fun w => (integrableOn_dbnHeatIntegrand t w).aestronglyMeasurable)
    (integrableOn_dbnHeatIntegrand t z)
    (by
      dsimp [F']
      have h1 : Continuous fun u : ℝ => (u : ℂ) * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) := by fun_prop
      have h2 : Continuous fun u : ℝ => Complex.sin ((u : ℂ) * z) := by fun_prop
      exact ((h1.aestronglyMeasurable.mul hphi_meas).mul h2.aestronglyMeasurable).neg)
    (by
      filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu w hw
      have hu_pos : 0 < u := Set.mem_Ioi.mp hu
      have hw_im : |w.im| ≤ |z.im| + 1 := by
        have hdist : ‖w - z‖ < 1 := by simpa [Metric.mem_ball, dist_eq_norm] using hw
        have him : |w.im - z.im| ≤ ‖w - z‖ := by
          have : (w - z).im = w.im - z.im := rfl
          rw [← this]; exact Complex.abs_im_le_norm (w - z)
        have htri : |w.im| ≤ |z.im| + |w.im - z.im| := by
          have := abs_add_le z.im (w.im - z.im)
          simpa using this
        linarith
      dsimp [F', bound]
      rw [norm_neg, norm_mul, norm_mul, norm_mul, Complex.norm_real, Complex.norm_exp,
        Complex.norm_real, Real.norm_eq_abs, abs_of_pos hu_pos, Real.norm_eq_abs,
        abs_of_pos (dbnPhi_pos hu_pos.le)]
      have hre_exp : ((t : ℂ) * (u : ℂ) ^ 2).re = t * u ^ 2 := by
        have : (t : ℂ) * (u : ℂ) ^ 2 = ((t * u ^ 2 : ℝ) : ℂ) := by push_cast; rfl
        rw [this, Complex.ofReal_re]
      rw [hre_exp]
      have hsin : ‖Complex.sin ((u : ℂ) * w)‖ ≤ Real.exp ((|z.im| + 1) * u) := by
        have h1 := norm_sin_le_exp_abs_im ((u : ℂ) * w)
        have him : |((u : ℂ) * w).im| = |w.im| * u := by
          simp [abs_mul, abs_of_pos hu_pos, mul_comm]
        rw [him] at h1
        exact h1.trans (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right hw_im hu_pos.le))
      calc u * Real.exp (t * u ^ 2) * dbnPhi u * ‖Complex.sin ((u : ℂ) * w)‖
          ≤ u * Real.exp (t * u ^ 2) * dbnPhi u * Real.exp ((|z.im| + 1) * u) :=
            mul_le_mul_of_nonneg_left hsin
              (mul_nonneg (mul_nonneg hu_pos.le (Real.exp_pos _).le) (dbnPhi_pos hu_pos.le).le)
        _ = u ^ 1 * Real.exp (t * u ^ 2 + (|z.im| + 1) * u) * dbnPhi u := by
            rw [pow_one, Real.exp_add]; ring)
    (integrableOn_dbn_weighted 1 t (|z.im| + 1))
    (by
      filter_upwards [ae_restrict_mem measurableSet_Ioi] with u _ w _
      dsimp [F, F']
      unfold dbnHeatIntegrand
      have hcos : HasDerivAt (fun z : ℂ => Complex.cos ((u : ℂ) * z))
          (-Complex.sin ((u : ℂ) * w) * (u : ℂ)) w := by
        have hlin : HasDerivAt (fun z : ℂ => (u : ℂ) * z) (u : ℂ) w := by
          simpa using (hasDerivAt_id w).const_mul (u : ℂ)
        exact (Complex.hasDerivAt_cos ((u : ℂ) * w)).comp w hlin
      have hmul := hcos.const_mul (Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ))
      convert hmul using 1
      ring)
  exact hres.2

/-- **Unconditional Entirety `Differentiable ℂ (dbnIntegralFlow t)` (`GAP-4`):** -/
@[blueprint "the:satograssmannian-gapsdeep-dbn-entire"
  (title := "Unconditional entirety of the concrete de Bruijn--Newman flow $H_t$")
  (statement := /-- For every $t \in \mathbb{R}$, $H_t : \mathbb{C} \to \mathbb{C}$ is entire. -/)]
theorem differentiable_dbnIntegralFlow (t : ℝ) : Differentiable ℂ (dbnIntegralFlow t) :=
  fun z => (hasDerivAt_dbnIntegralFlow_z t z).differentiableAt

/-- **Unconditional Locally Uniform Continuity `H_s → H_t` as `s → t` (`GAP-4`):**
Discharges the Hurwitz locally-uniform convergence hypothesis `hLim` unconditionally! -/
@[blueprint "the:satograssmannian-gapsdeep-dbn-locally-uniform"
  (title := "Locally uniform continuity of $H_s \\to H_t$ as $s \\to t$")
  (statement := /-- For every $t \in \mathbb{R}$, $H_s \to H_t$ locally uniformly on $\mathbb{C}$
    as $s \to t$. -/)]
theorem tendstoLocallyUniformlyOn_dbnIntegralFlow (t : ℝ) :
    TendstoLocallyUniformlyOn dbnIntegralFlow (dbnIntegralFlow t) (𝓝 t) Set.univ := by
  rw [tendstoLocallyUniformlyOn_iff_forall_isCompact isOpen_univ]
  intro K _ hK
  obtain ⟨R, hR_sub⟩ := hK.isBounded.subset_closedBall (0 : ℂ)
  let R0 : ℝ := max R 0
  have hK_sub : K ⊆ closedBall (0 : ℂ) R0 :=
    hR_sub.trans (Metric.closedBall_subset_closedBall (le_max_left _ _))
  -- On `|s - t| ≤ 1` and `z ∈ K`, `‖K_s(z, u) - K_t(z, u)‖ ≤ |s - t| * u² * exp((t + 1) u² + R0 u) * Φ(u)`.
  let dom : ℝ → ℝ := fun u => u ^ 2 * Real.exp ((t + 1) * u ^ 2 + R0 * u) * dbnPhi u
  have hdom_int : IntegrableOn dom (Set.Ioi 0) := integrableOn_dbn_weighted 2 (t + 1) R0
  let M : ℝ := ∫ u in Set.Ioi (0 : ℝ), dom u
  have hM_nn : 0 ≤ M := MeasureTheory.setIntegral_nonneg measurableSet_Ioi fun u hu =>
    mul_nonneg (mul_nonneg (sq_nonneg u) (Real.exp_pos _).le) (dbnPhi_pos (Set.mem_Ioi.mp hu).le).le
  rw [Metric.tendstoUniformlyOn_iff]
  intro ε hε
  let δ : ℝ := min 1 (ε / (M + 1))
  have hδ_pos : 0 < δ := lt_min zero_lt_one (by positivity)
  filter_upwards [Metric.ball_mem_nhds t hδ_pos] with s hs z hzK
  have hst : |s - t| < δ := by simpa [Metric.mem_ball, Real.dist_eq] using hs
  have hst_le1 : |s - t| ≤ 1 := hst.le.trans (min_le_left _ _)
  have hz_im : |z.im| ≤ R0 := by
    have hzn : ‖z‖ ≤ R0 := by
      simpa [Metric.mem_closedBall, dist_zero_right] using hK_sub hzK
    exact (Complex.abs_im_le_norm z).trans hzn
  rw [dist_comm, dist_eq_norm]
  unfold dbnIntegralFlow
  rw [← MeasureTheory.integral_sub (integrableOn_dbnHeatIntegrand s z)
    (integrableOn_dbnHeatIntegrand t z)]
  have hpt : ∀ u ∈ Set.Ioi (0 : ℝ),
      ‖dbnHeatIntegrand s z u - dbnHeatIntegrand t z u‖ ≤ |s - t| * dom u := by
    intro u hu
    have hu_pos : 0 < u := Set.mem_Ioi.mp hu
    unfold dbnHeatIntegrand
    have hfac : Complex.exp ((s : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) * Complex.cos ((u : ℂ) * z) -
        Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) * Complex.cos ((u : ℂ) * z) =
        (((Real.exp (s * u ^ 2) - Real.exp (t * u ^ 2) : ℝ) : ℂ)) * (dbnPhi u : ℂ) *
          Complex.cos ((u : ℂ) * z) := by
      have hsC : Complex.exp ((s : ℂ) * (u : ℂ) ^ 2) = ((Real.exp (s * u ^ 2) : ℝ) : ℂ) := by
        rw [Complex.ofReal_exp]; push_cast; rfl
      have htC : Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) = ((Real.exp (t * u ^ 2) : ℝ) : ℂ) := by
        rw [Complex.ofReal_exp]; push_cast; rfl
      rw [hsC, htC]
      push_cast
      ring
    rw [hfac, norm_mul, norm_mul, Complex.norm_real, Complex.norm_real, Real.norm_eq_abs,
      Real.norm_eq_abs, abs_of_pos (dbnPhi_pos hu_pos.le)]
    -- Mean-value bound on `Real.exp` between `t * u^2` and `s * u^2` (both `≤ (t + 1) * u^2`).
    have hexp_diff : |Real.exp (s * u ^ 2) - Real.exp (t * u ^ 2)| ≤
        |s - t| * u ^ 2 * Real.exp ((t + 1) * u ^ 2) := by
      have hmax : max (t * u ^ 2) (s * u ^ 2) ≤ (t + 1) * u ^ 2 := by
        refine max_le (by nlinarith [sq_nonneg u]) ?_
        have hs_le : s ≤ t + 1 := by linarith [(abs_le.mp hst_le1).2]
        nlinarith [sq_nonneg u]
      have hmv := Convex.norm_image_sub_le_of_norm_hasDerivWithin_le
        (f := Real.exp) (f' := Real.exp)
        (s := Set.uIcc (t * u ^ 2) (s * u ^ 2))
        (C := Real.exp ((t + 1) * u ^ 2))
        (fun x _ => (Real.hasDerivAt_exp x).hasDerivWithinAt)
        (fun x hx => by
          rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos x)]
          exact Real.exp_le_exp.mpr (hx.2.trans hmax))
        (convex_uIcc _ _)
        Set.left_mem_uIcc Set.right_mem_uIcc
      rw [Real.norm_eq_abs, Real.norm_eq_abs] at hmv
      have hsub_eq : |s * u ^ 2 - t * u ^ 2| = |s - t| * u ^ 2 := by
        have : s * u ^ 2 - t * u ^ 2 = (s - t) * u ^ 2 := by ring
        rw [this, abs_mul, abs_of_nonneg (sq_nonneg u)]
      rw [hsub_eq] at hmv
      linarith
    have hcos : ‖Complex.cos ((u : ℂ) * z)‖ ≤ Real.exp (R0 * u) := by
      have h1 := norm_cos_le_exp_abs_im ((u : ℂ) * z)
      have him : |((u : ℂ) * z).im| = |z.im| * u := by
        simp [abs_mul, abs_of_pos hu_pos, mul_comm]
      rw [him] at h1
      exact h1.trans (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right hz_im hu_pos.le))
    calc |Real.exp (s * u ^ 2) - Real.exp (t * u ^ 2)| * dbnPhi u * ‖Complex.cos ((u : ℂ) * z)‖
        ≤ (|s - t| * u ^ 2 * Real.exp ((t + 1) * u ^ 2)) * dbnPhi u * Real.exp (R0 * u) := by
          refine mul_le_mul (mul_le_mul_of_nonneg_right hexp_diff (dbnPhi_pos hu_pos.le).le)
            hcos (norm_nonneg _)
            (mul_nonneg (mul_nonneg (mul_nonneg (abs_nonneg _) (sq_nonneg u))
              (Real.exp_pos _).le) (dbnPhi_pos hu_pos.le).le)
      _ = |s - t| * dom u := by dsimp [dom]; rw [Real.exp_add]; ring
  have hnorm_le : ‖∫ u in Set.Ioi (0 : ℝ), (dbnHeatIntegrand s z u - dbnHeatIntegrand t z u)‖ ≤
      |s - t| * M := by
    refine (MeasureTheory.norm_integral_le_integral_norm _).trans ?_
    calc ∫ u in Set.Ioi (0 : ℝ), ‖dbnHeatIntegrand s z u - dbnHeatIntegrand t z u‖
        ≤ ∫ u in Set.Ioi (0 : ℝ), |s - t| * dom u :=
          MeasureTheory.setIntegral_mono_on
            ((integrableOn_dbnHeatIntegrand s z).sub (integrableOn_dbnHeatIntegrand t z)).norm
            (hdom_int.const_mul _) measurableSet_Ioi hpt
      _ = |s - t| * M := by rw [MeasureTheory.integral_const_mul]
  have hlt : |s - t| * M < ε := by
    have h1 : |s - t| ≤ ε / (M + 1) := hst.le.trans (min_le_right _ _)
    have hM1 : 0 < M + 1 := by linarith
    calc |s - t| * M
        ≤ (ε / (M + 1)) * M := mul_le_mul_of_nonneg_right h1 hM_nn
      _ = (M / (M + 1)) * ε := by ring
      _ < 1 * ε := mul_lt_mul_of_pos_right ((div_lt_one hM1).mpr (by linarith)) hε
      _ = ε := one_mul ε
  exact hnorm_le.trans_lt hlt

/-- **Backward Heat Equation for `dbnIntegralFlow` (`GAP-4`):**
`∂_t H_t(z) = ∫ u in (0, ∞), u² * K_t(z, u) du` and
`∂_z² H_t(z) = -∫ u in (0, ∞), u² * K_t(z, u) du`, so `∂_t H_t(z) + ∂_z² H_t(z) = 0`. -/
@[blueprint "the:satograssmannian-gapsdeep-dbn-heat-pde"
  (title := "Backward heat PDE $\\partial_t H_t(z) + \\partial_z^2 H_t(z) = 0$")
  (statement := /-- For every $t \in \mathbb{R}$ and $z \in \mathbb{C}$,
    $\partial_t H_t(z) + \partial_z^2 H_t(z) = 0$. -/)]
theorem dbnIntegralFlow_backward_heat_eq (t : ℝ) (z : ℂ) :
    deriv (fun s : ℝ => dbnIntegralFlow s z) t + deriv (deriv (dbnIntegralFlow t)) z = 0 := by
  have hphi_meas := aestronglyMeasurable_dbnPhi_complex
  -- Step 1: `∂_t H_t(z) = ∫ u in Ioi 0, u² * K_t(z, u)`.
  have ht_deriv : HasDerivAt (fun s : ℝ => dbnIntegralFlow s z)
      (∫ u in Set.Ioi (0 : ℝ), (u : ℂ) ^ 2 * dbnHeatIntegrand t z u) t := by
    let F : ℝ → ℝ → ℂ := fun s u => dbnHeatIntegrand s z u
    let F' : ℝ → ℝ → ℂ := fun s u => (u : ℂ) ^ 2 * dbnHeatIntegrand s z u
    let bound : ℝ → ℝ := fun u => u ^ 2 * Real.exp ((t + 1) * u ^ 2 + |z.im| * u) * dbnPhi u
    have hres := hasDerivAt_integral_of_dominated_loc_of_deriv_le
      (μ := volume.restrict (Set.Ioi (0 : ℝ)))
      (F := F) (F' := F') (x₀ := t) (s := Metric.ball t 1) (bound := bound)
      (Metric.ball_mem_nhds t zero_lt_one)
      (Eventually.of_forall fun s => (integrableOn_dbnHeatIntegrand s z).aestronglyMeasurable)
      (integrableOn_dbnHeatIntegrand t z)
      (by
        dsimp [F']; unfold dbnHeatIntegrand
        have h1 : Continuous fun u : ℝ => (u : ℂ) ^ 2 * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) := by fun_prop
        have h2 : Continuous fun u : ℝ => Complex.cos ((u : ℂ) * z) := by fun_prop
        have heq : (fun u : ℝ => (u : ℂ) ^ 2 *
            (Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) * Complex.cos ((u : ℂ) * z))) =
            fun u : ℝ => ((u : ℂ) ^ 2 * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2)) * (dbnPhi u : ℂ) *
              Complex.cos ((u : ℂ) * z) := by funext u; ring
        rw [heq]
        exact (h1.aestronglyMeasurable.mul hphi_meas).mul h2.aestronglyMeasurable)
      (by
        filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu s hs
        have hu_pos : 0 < u := Set.mem_Ioi.mp hu
        have hs_le : s ≤ t + 1 := by
          have hdist : |s - t| < 1 := by simpa [Metric.mem_ball, Real.dist_eq] using hs
          linarith [(abs_lt.mp hdist).2]
        dsimp [F', bound]; unfold dbnHeatIntegrand
        rw [norm_mul, norm_pow, norm_mul, norm_mul, Complex.norm_real, Complex.norm_exp,
          Complex.norm_real, Real.norm_eq_abs, abs_of_pos hu_pos, Real.norm_eq_abs,
          abs_of_pos (dbnPhi_pos hu_pos.le)]
        have hre_exp : ((s : ℂ) * (u : ℂ) ^ 2).re = s * u ^ 2 := by
          have : (s : ℂ) * (u : ℂ) ^ 2 = ((s * u ^ 2 : ℝ) : ℂ) := by push_cast; rfl
          rw [this, Complex.ofReal_re]
        rw [hre_exp]
        have hcos : ‖Complex.cos ((u : ℂ) * z)‖ ≤ Real.exp (|z.im| * u) := by
          have h1 := norm_cos_le_exp_abs_im ((u : ℂ) * z)
          have him : |((u : ℂ) * z).im| = |z.im| * u := by
            simp [abs_mul, abs_of_pos hu_pos, mul_comm]
          rwa [him] at h1
        have hexp_le : Real.exp (s * u ^ 2) ≤ Real.exp ((t + 1) * u ^ 2) :=
          Real.exp_le_exp.mpr (by nlinarith [sq_nonneg u])
        calc u ^ 2 * (Real.exp (s * u ^ 2) * dbnPhi u * ‖Complex.cos ((u : ℂ) * z)‖)
            ≤ u ^ 2 * (Real.exp ((t + 1) * u ^ 2) * dbnPhi u * Real.exp (|z.im| * u)) := by
              refine mul_le_mul_of_nonneg_left ?_ (sq_nonneg u)
              exact mul_le_mul (mul_le_mul_of_nonneg_right hexp_le (dbnPhi_pos hu_pos.le).le)
                hcos (norm_nonneg _)
                (mul_nonneg (Real.exp_pos _).le (dbnPhi_pos hu_pos.le).le)
          _ = u ^ 2 * Real.exp ((t + 1) * u ^ 2 + |z.im| * u) * dbnPhi u := by
              rw [Real.exp_add]; ring)
      (integrableOn_dbn_weighted 2 (t + 1) |z.im|)
      (by
        filter_upwards [ae_restrict_mem measurableSet_Ioi] with u _ s _
        dsimp [F, F']; unfold dbnHeatIntegrand
        have hexp : HasDerivAt (fun r : ℝ => Complex.exp ((r : ℂ) * (u : ℂ) ^ 2))
            (Complex.exp ((s : ℂ) * (u : ℂ) ^ 2) * (u : ℂ) ^ 2) s := by
          have hlin : HasDerivAt (fun r : ℝ => (r : ℂ) * (u : ℂ) ^ 2) ((u : ℂ) ^ 2) s := by
            simpa using (Complex.ofRealCLM.hasDerivAt (x := s)).mul_const ((u : ℂ) ^ 2)
          exact hlin.cexp
        have hmul := (hexp.mul_const (dbnPhi u : ℂ)).mul_const (Complex.cos ((u : ℂ) * z))
        convert hmul using 1
        ring)
    exact hres.2
  -- Step 2: `∂_z² H_t(z) = -∫ u in Ioi 0, u² * K_t(z, u)`.
  have hz_deriv2 : HasDerivAt (deriv (dbnIntegralFlow t))
      (∫ u in Set.Ioi (0 : ℝ), -((u : ℂ) ^ 2 * dbnHeatIntegrand t z u)) z := by
    have hEq_deriv : deriv (dbnIntegralFlow t) = fun w =>
        ∫ u in Set.Ioi (0 : ℝ),
          -((u : ℂ) * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) *
            Complex.sin ((u : ℂ) * w)) := by
      funext w
      exact (hasDerivAt_dbnIntegralFlow_z t w).deriv
    rw [hEq_deriv]
    let F : ℂ → ℝ → ℂ := fun w u =>
      -((u : ℂ) * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) *
        Complex.sin ((u : ℂ) * w))
    let F' : ℂ → ℝ → ℂ := fun w u => -((u : ℂ) ^ 2 * dbnHeatIntegrand t w u)
    let bound : ℝ → ℝ := fun u => u ^ 2 * Real.exp (t * u ^ 2 + (|z.im| + 1) * u) * dbnPhi u
    have hF_meas : ∀ w : ℂ, AEStronglyMeasurable (F w) (volume.restrict (Set.Ioi 0)) := by
      intro w; dsimp [F]
      have h1 : Continuous fun u : ℝ => (u : ℂ) * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) := by fun_prop
      have h2 : Continuous fun u : ℝ => Complex.sin ((u : ℂ) * w) := by fun_prop
      exact ((h1.aestronglyMeasurable.mul hphi_meas).mul h2.aestronglyMeasurable).neg
    have hFz_int : Integrable (F z) (volume.restrict (Set.Ioi 0)) := by
      refine Integrable.mono' (integrableOn_dbn_weighted 1 t |z.im|) (hF_meas z) ?_
      filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu
      have hu_pos : 0 < u := Set.mem_Ioi.mp hu
      dsimp [F]
      rw [norm_neg, norm_mul, norm_mul, norm_mul, Complex.norm_real, Complex.norm_exp,
        Complex.norm_real, Real.norm_eq_abs, abs_of_pos hu_pos, Real.norm_eq_abs,
        abs_of_pos (dbnPhi_pos hu_pos.le)]
      have hre_exp : ((t : ℂ) * (u : ℂ) ^ 2).re = t * u ^ 2 := by
        have : (t : ℂ) * (u : ℂ) ^ 2 = ((t * u ^ 2 : ℝ) : ℂ) := by push_cast; rfl
        rw [this, Complex.ofReal_re]
      rw [hre_exp]
      have hsin : ‖Complex.sin ((u : ℂ) * z)‖ ≤ Real.exp (|z.im| * u) := by
        have h1 := norm_sin_le_exp_abs_im ((u : ℂ) * z)
        have him : |((u : ℂ) * z).im| = |z.im| * u := by
          simp [abs_mul, abs_of_pos hu_pos, mul_comm]
        rwa [him] at h1
      calc u * Real.exp (t * u ^ 2) * dbnPhi u * ‖Complex.sin ((u : ℂ) * z)‖
          ≤ u * Real.exp (t * u ^ 2) * dbnPhi u * Real.exp (|z.im| * u) :=
            mul_le_mul_of_nonneg_left hsin
              (mul_nonneg (mul_nonneg hu_pos.le (Real.exp_pos _).le) (dbnPhi_pos hu_pos.le).le)
        _ = u ^ 1 * Real.exp (t * u ^ 2 + |z.im| * u) * dbnPhi u := by
            rw [pow_one, Real.exp_add]; ring
    have hres := hasDerivAt_integral_of_dominated_loc_of_deriv_le
      (μ := volume.restrict (Set.Ioi (0 : ℝ)))
      (F := F) (F' := F') (x₀ := z) (s := Metric.ball z 1) (bound := bound)
      (Metric.ball_mem_nhds z zero_lt_one)
      (Eventually.of_forall hF_meas)
      hFz_int
      (by
        dsimp [F']; unfold dbnHeatIntegrand
        have h1 : Continuous fun u : ℝ => (u : ℂ) ^ 2 * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) := by fun_prop
        have h2 : Continuous fun u : ℝ => Complex.cos ((u : ℂ) * z) := by fun_prop
        have heq : (fun u : ℝ => -((u : ℂ) ^ 2 *
            (Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) * Complex.cos ((u : ℂ) * z)))) =
            fun u : ℝ => -(((u : ℂ) ^ 2 * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2)) * (dbnPhi u : ℂ) *
              Complex.cos ((u : ℂ) * z)) := by funext u; ring
        rw [heq]
        exact ((h1.aestronglyMeasurable.mul hphi_meas).mul h2.aestronglyMeasurable).neg)
      (by
        filter_upwards [ae_restrict_mem measurableSet_Ioi] with u hu w hw
        have hu_pos : 0 < u := Set.mem_Ioi.mp hu
        have hw_im : |w.im| ≤ |z.im| + 1 := by
          have hdist : ‖w - z‖ < 1 := by simpa [Metric.mem_ball, dist_eq_norm] using hw
          have him : |w.im - z.im| ≤ ‖w - z‖ := by
            have : (w - z).im = w.im - z.im := rfl
            rw [← this]; exact Complex.abs_im_le_norm (w - z)
          have htri : |w.im| ≤ |z.im| + |w.im - z.im| := by
            have := abs_add_le z.im (w.im - z.im)
            simpa using this
          linarith
        dsimp [F', bound]; unfold dbnHeatIntegrand
        rw [norm_neg, norm_mul, norm_pow, norm_mul, norm_mul, Complex.norm_real, Complex.norm_exp,
          Complex.norm_real, Real.norm_eq_abs, abs_of_pos hu_pos, Real.norm_eq_abs,
          abs_of_pos (dbnPhi_pos hu_pos.le)]
        have hre_exp : ((t : ℂ) * (u : ℂ) ^ 2).re = t * u ^ 2 := by
          have : (t : ℂ) * (u : ℂ) ^ 2 = ((t * u ^ 2 : ℝ) : ℂ) := by push_cast; rfl
          rw [this, Complex.ofReal_re]
        rw [hre_exp]
        have hcos : ‖Complex.cos ((u : ℂ) * w)‖ ≤ Real.exp ((|z.im| + 1) * u) := by
          have h1 := norm_cos_le_exp_abs_im ((u : ℂ) * w)
          have him : |((u : ℂ) * w).im| = |w.im| * u := by
            simp [abs_mul, abs_of_pos hu_pos, mul_comm]
          rw [him] at h1
          exact h1.trans (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right hw_im hu_pos.le))
        calc u ^ 2 * (Real.exp (t * u ^ 2) * dbnPhi u * ‖Complex.cos ((u : ℂ) * w)‖)
            ≤ u ^ 2 * (Real.exp (t * u ^ 2) * dbnPhi u * Real.exp ((|z.im| + 1) * u)) := by
              refine mul_le_mul_of_nonneg_left ?_ (sq_nonneg u)
              exact mul_le_mul_of_nonneg_left hcos
                (mul_nonneg (Real.exp_pos _).le (dbnPhi_pos hu_pos.le).le)
          _ = u ^ 2 * Real.exp (t * u ^ 2 + (|z.im| + 1) * u) * dbnPhi u := by
              rw [Real.exp_add]; ring)
      (integrableOn_dbn_weighted 2 t (|z.im| + 1))
      (by
        filter_upwards [ae_restrict_mem measurableSet_Ioi] with u _ w _
        dsimp [F, F']; unfold dbnHeatIntegrand
        have hsin : HasDerivAt (fun z : ℂ => Complex.sin ((u : ℂ) * z))
            (Complex.cos ((u : ℂ) * w) * (u : ℂ)) w := by
          have hlin : HasDerivAt (fun z : ℂ => (u : ℂ) * z) (u : ℂ) w := by
            simpa using (hasDerivAt_id w).const_mul (u : ℂ)
          exact (Complex.hasDerivAt_sin ((u : ℂ) * w)).comp w hlin
        have hmul := (hsin.const_mul
          ((u : ℂ) * Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ))).neg
        convert hmul using 1
        ring)
    exact hres.2
  rw [ht_deriv.deriv, hz_deriv2.deriv, MeasureTheory.integral_neg, add_neg_cancel]

/-- **Rodgers–Tao (2020) Nonnegativity Contract (`Λ ≥ 0`, `GAP-4`):** -/
@[blueprint "def:satograssmannian-gapsdeep-rodgers-tao"
  (title := "Rodgers--Tao (2020) de Bruijn--Newman lower-bound contract $\\Lambda(H) \\ge 0$")
  (statement := /-- $\texttt{RodgersTaoNonnegContract}(H)$ asserts $0 \le \Lambda(H)$. -/)]
def RodgersTaoNonnegContract (Flow : ℝ → ℂ → ℂ) : Prop :=
  0 ≤ dBNConstant Flow

/-- **Complete Concrete de Bruijn–Newman Equivalence for `dbnIntegralFlow` (`GAP-4`):**
With entirety, locally-uniform continuity, and strict nonvanishing ALL discharged unconditionally
by `differentiable_dbnIntegralFlow`, `tendstoLocallyUniformlyOn_dbnIntegralFlow`, and
`dbnIntegralFlow_zero_ne_zero`, any proof of `H_0(z) = (1/8) Ξ(z/2)`, Pólya preservation,
Rodgers–Tao `Λ ≥ 0`, and lower-boundedness yields:
`dBNConstant dbnIntegralFlow = 0 ↔ _root_.RiemannHypothesis`! -/
@[blueprint "the:satograssmannian-gapsdeep-dbn-flow-iff-rh"
  (title := "Complete concrete de Bruijn--Newman equivalence $\\Lambda(H_{\\mathrm{int}}) = 0 \\iff \\mathrm{RH}$")
  (statement := /-- Given $H_0(z) = \tfrac{1}{8}\Xi(z/2)$, P\\'olya forward-heat preservation,
    Rodgers--Tao $\Lambda(H_{\mathrm{int}}) \ge 0$, and lower-boundedness of the real-rooted set,
    $\Lambda(H_{\mathrm{int}}) = 0 \iff \texttt{RiemannHypothesis}$ (with entirety, Hurwitz
    continuity, and nonvanishing discharged unconditionally). -/)]
theorem dbnIntegralFlow_eq_zero_iff_riemannHypothesis
    (hInit : ∀ z : ℂ, dbnIntegralFlow 0 z = (1 / 8 : ℂ) * riemannXiSpectral (z / 2))
    (hPolya : PolyaForwardHeatContract dbnIntegralFlow)
    (hRT : RodgersTaoNonnegContract dbnIntegralFlow)
    (hBdd : BddBelow { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (dbnIntegralFlow s) })
    (hNonempty : { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (dbnIntegralFlow s) }.Nonempty) :
    dBNConstant dbnIntegralFlow = 0 ↔ _root_.RiemannHypothesis := by
  have hall_iff : AllRealZeros (dbnIntegralFlow 0) ↔ _root_.RiemannHypothesis := by
    rw [← allRealZeros_riemannXiSpectral_iff_RiemannHypothesis]
    constructor
    · intro h0 w hw
      have h2w : dbnIntegralFlow 0 (2 * w) = 0 := by
        rw [hInit (2 * w)]
        have hdiv : (2 * w) / 2 = w := by ring
        rw [hdiv, hw, mul_zero]
      have him := h0 (2 * w) h2w
      have h2 : (2 * w).im = 2 * w.im := by simp
      linarith
    · intro hXi z hz
      rw [hInit z] at hz
      have hXi0 : riemannXiSpectral (z / 2) = 0 :=
        (mul_eq_zero.mp hz).resolve_left (by norm_num)
      have him := hXi (z / 2) hXi0
      have hdiv : (z / 2).im = z.im / 2 := by simp
      linarith
  constructor
  · intro hΛ0
    -- By definition of `dBNConstant` = `sInf S`, for every `s > 0` there is `t ∈ S` with `t < s`,
    -- hence `AllRealZeros (dbnIntegralFlow s)`; Hurwitz then closes to `t = 0`.
    have hgt : ∀ s : ℝ, 0 < s → AllRealZeros (dbnIntegralFlow s) := by
      intro s hs
      have hlt : dBNConstant dbnIntegralFlow < s := by linarith
      obtain ⟨t, ht_mem, ht_lt⟩ := (csInf_lt_iff hBdd hNonempty).mp hlt
      exact ht_mem s ht_lt.le
    have hlim_right : TendstoLocallyUniformlyOn dbnIntegralFlow (dbnIntegralFlow 0)
        (𝓝[>] (0 : ℝ)) Set.univ :=
      fun u hu x hx =>
        let ⟨V, hV, hF⟩ := tendstoLocallyUniformlyOn_dbnIntegralFlow 0 u hu x hx
        ⟨V, hV, hF.filter_mono nhdsWithin_le_nhds⟩
    have h0 : AllRealZeros (dbnIntegralFlow 0) :=
      hurwitz_allRealZeros_flow_limit
        (fun s _ => differentiable_dbnIntegralFlow s)
        hlim_right
        ⟨0, dbnIntegralFlow_zero_ne_zero 0⟩
        hgt
    exact hall_iff.mp h0
  · intro hRH
    have h0 : AllRealZeros (dbnIntegralFlow 0) := hall_iff.mpr hRH
    have hle : dBNConstant dbnIntegralFlow ≤ 0 := dBNConstant_le_of_polya hPolya hBdd h0
    exact le_antisymm hle hRT

/-! ## GAP-5 (Deep): Unconditional Positive-Height `FiniteHeightCriticalLineCert T₀` & Mertens Zero-Free Strip -/

/-- If `riemannXi` has no zeros with `|Im(s)| ≤ T₀`, then `N_up(T₀) = 0` and
`FiniteHeightCriticalLineCert T₀` holds trivially. -/
@[blueprint "the:satograssmannian-gapsdeep-cert-of-no-zeros"
  (title := "Zero-free height-$T_0$ box implies $N_{\\mathrm{up}}(T_0) = 0$ and critical-line certificate")
  (statement := /-- If every zero $s$ of $\xi$ satisfies $T_0 < |\operatorname{Im} s|$, then
    $N_{\mathrm{up}}(T_0) = 0$ and \texttt{FiniteHeightCriticalLineCert}$(T_0)$. -/)]
theorem riemannZetaZeroCountUp_eq_zero_of_no_zeros_le {T₀ : ℝ}
    (hno : ∀ s : ℂ, riemannXi s = 0 → T₀ < |s.im|) :
    riemannZetaZeroCountUp T₀ = 0 ∧ FiniteHeightCriticalLineCert T₀ := by
  refine ⟨?_, ?_⟩
  · have hempty : riemannZetaZeroSetUp T₀ = ∅ := by
      ext s
      simp only [Set.mem_empty_iff_false, iff_false]
      rintro ⟨hsZ, hsPos, hsLe⟩
      have hgt := hno s hsZ
      rw [abs_of_pos hsPos] at hgt
      linarith
    unfold riemannZetaZeroCountUp
    rw [hempty, Set.ncard_empty]
  · intro s ⟨hsZ, hsLe⟩
    exact absurd (hno s hsZ) (not_lt.mpr hsLe)

/-- **Unconditional Positive-Height Critical-Line Certificate (`GAP-5`):**
There exists a strictly positive height `T₀ > 0` such that `riemannZetaZeroCountUp T₀ = 0`
and `FiniteHeightCriticalLineCert T₀` holds unconditionally (proved via compactness of `[0, 1]`
and `riemannXi_real_ne_zero`). -/
@[blueprint "the:satograssmannian-gapsdeep-exists-pos-cert"
  (title := "Unconditional positive-height critical-line certificate $T_0 > 0$")
  (statement := /-- Unconditionally, there exists $T_0 > 0$ such that
    $N_{\mathrm{up}}(T_0) = 0$ and \texttt{FiniteHeightCriticalLineCert}$(T_0)$. -/)]
theorem exists_pos_finiteHeightCriticalLineCert :
    ∃ T₀ : ℝ, 0 < T₀ ∧ riemannZetaZeroCountUp T₀ = 0 ∧ FiniteHeightCriticalLineCert T₀ := by
  -- Step 1: On the compact segment `K = {x : ℂ | x ∈ [0, 1]}`, `‖riemannXi‖` attains a positive min `δ`.
  let K : Set ℂ := (fun x : ℝ => (x : ℂ)) '' Set.Icc (0 : ℝ) 1
  have hK_comp : IsCompact K :=
    (isCompact_Icc (a := (0 : ℝ)) (b := 1)).image Complex.continuous_ofReal
  -- Every point `x ∈ K` has an open ball `ball x (r x)` on which `riemannXi ≠ 0`.
  have hopen : IsOpen { s : ℂ | riemannXi s ≠ 0 } :=
    isOpen_ne_fun differentiable_riemannXi.continuous continuous_const
  have hK_sub : K ⊆ { s : ℂ | riemannXi s ≠ 0 } := by
    rintro _ ⟨x, _, rfl⟩
    exact riemannXi_real_ne_zero x
  -- Since `K` is compact and disjoint from the closed set `{s | riemannXi s = 0}`,
  -- there is `ε > 0` such that `thickening ε K ⊆ {s | riemannXi s ≠ 0}`.
  obtain ⟨ε, hε_pos, hε_sub⟩ := hK_comp.exists_thickening_subset_open hopen hK_sub
  refine ⟨ε / 2, half_pos hε_pos, ?_⟩
  refine riemannZetaZeroCountUp_eq_zero_of_no_zeros_le fun s hsZ => ?_
  by_contra hle
  push Not at hle
  obtain ⟨h0, h1⟩ := riemannXiZeros_subset_strip hsZ
  have hs_thick : s ∈ Metric.thickening ε K := by
    rw [Metric.mem_thickening_iff]
    refine ⟨(s.re : ℂ), ⟨s.re, ⟨h0.le, h1.le⟩, rfl⟩, ?_⟩
    rw [dist_eq_norm]
    have hsub : s - (s.re : ℂ) = (s.im : ℂ) * Complex.I := by
      apply Complex.ext <;> simp
    rw [hsub, norm_mul, Complex.norm_real, Complex.norm_I, mul_one, Real.norm_eq_abs]
    linarith
  exact hε_sub hs_thick hsZ

/-- **Unconditional Logarithmic-Derivative Mertens `3-4-1` Inequality (`GAP-5`):**
For all `x > 0` and `y : ℝ`,
`0 ≤ 3 * (-Re(ζ'/ζ(1+x))) + 4 * (-Re(ζ'/ζ(1+x+iy))) + (-Re(ζ'/ζ(1+x+2iy)))`,
proved directly from `logDeriv riemannZeta s = -LSeries vonMangoldt s`, `Λ(n) ≥ 0`, and
`3 + 4 cos θ + cos (2 θ) = 2 (1 + cos θ)² ≥ 0`. -/
@[blueprint "the:satograssmannian-gapsdeep-mertens-logderiv-341"
  (title := "Unconditional logarithmic-derivative Mertens 3--4--1 inequality")
  (statement := /-- For every $x > 0$ and $y \in \mathbb{R}$,
    $3\big(-\operatorname{Re}\tfrac{\zeta'}{\zeta}(1+x)\big)
    + 4\big(-\operatorname{Re}\tfrac{\zeta'}{\zeta}(1+x+iy)\big)
    + \big(-\operatorname{Re}\tfrac{\zeta'}{\zeta}(1+x+2iy)\big) \ge 0$. -/)]
theorem neg_re_logDeriv_riemannZeta_mertens_341_nonneg {x : ℝ} (hx : 0 < x) (y : ℝ) :
    0 ≤ 3 * (-(logDeriv riemannZeta (1 + (x : ℂ))).re) +
      4 * (-(logDeriv riemannZeta (1 + (x : ℂ) + Complex.I * (y : ℂ))).re) +
      (-(logDeriv riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))).re) := by
  have hre0 : 1 < (1 + (x : ℂ)).re := by simp [hx]
  have hre1 : 1 < (1 + (x : ℂ) + Complex.I * (y : ℂ)).re := by simp [hx]
  have hre2 : 1 < (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ)).re := by simp [hx]
  rw [logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt hre0,
    logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt hre1,
    logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt hre2]
  simp only [Complex.neg_re, neg_neg]
  have hterm_re : ∀ (k : ℝ) (n : ℕ),
      (LSeries.term (fun m => (ArithmeticFunction.vonMangoldt m : ℂ))
        (1 + (x : ℂ) + (k : ℂ) * Complex.I * (y : ℂ)) n).re =
      if n = 0 then 0 else
        ArithmeticFunction.vonMangoldt n * (n : ℝ) ^ (-(1 + x)) *
          Real.cos (k * y * Real.log (n : ℝ)) := by
    intro k n
    rcases eq_or_ne n 0 with rfl | hn
    · simp [LSeries.term]
    · simp only [hn, ↓reduceIte, LSeries.term_of_ne_zero hn]
      have hn_pos : (0 : ℝ) < (n : ℝ) := by exact_mod_cast Nat.pos_of_ne_zero hn
      rw [div_eq_mul_inv, ← Complex.cpow_neg, Complex.cpow_def_of_ne_zero (by exact_mod_cast hn)]
      have hlog : Complex.log (n : ℂ) = (Real.log (n : ℝ) : ℂ) := (Complex.ofReal_log hn_pos.le).symm
      rw [hlog]
      have hexp_arg : (Real.log (n : ℝ) : ℂ) * -(1 + (x : ℂ) + (k : ℂ) * Complex.I * (y : ℂ)) =
          ((-(1 + x) * Real.log (n : ℝ) : ℝ) : ℂ) +
            ((-(k * y * Real.log (n : ℝ)) : ℝ) : ℂ) * Complex.I := by
        push_cast; ring
      rw [hexp_arg, Complex.exp_add, Complex.exp_ofReal_mul_I, ← Complex.ofReal_exp]
      have hrpow : Real.exp (-(1 + x) * Real.log (n : ℝ)) = (n : ℝ) ^ (-(1 + x)) := by
        rw [Real.rpow_def_of_pos hn_pos, mul_comm]
      rw [hrpow]
      have hmul : (ArithmeticFunction.vonMangoldt n : ℂ) *
          (((n : ℝ) ^ (-(1 + x)) : ℝ) : ℂ) *
          (((Real.cos (-(k * y * Real.log (n : ℝ))) : ℝ) : ℂ) +
            ((Real.sin (-(k * y * Real.log (n : ℝ))) : ℝ) : ℂ) * Complex.I) =
          (((ArithmeticFunction.vonMangoldt n * (n : ℝ) ^ (-(1 + x)) *
            Real.cos (-(k * y * Real.log (n : ℝ))) : ℝ) : ℂ)) +
          (((ArithmeticFunction.vonMangoldt n * (n : ℝ) ^ (-(1 + x)) *
            Real.sin (-(k * y * Real.log (n : ℝ))) : ℝ) : ℂ)) * Complex.I := by
        push_cast; ring
      rw [← mul_assoc, hmul, Complex.add_re, Complex.ofReal_re, Complex.mul_re,
        Complex.ofReal_re, Complex.I_re, mul_zero, Complex.ofReal_im, Complex.I_im,
        zero_mul, sub_self, add_zero, Real.cos_neg]
  have hs0 : Summable (LSeries.term (fun m => (ArithmeticFunction.vonMangoldt m : ℂ))
      (1 + (x : ℂ))) :=
    ArithmeticFunction.LSeriesSummable_vonMangoldt hre0
  have hs1 : Summable (LSeries.term (fun m => (ArithmeticFunction.vonMangoldt m : ℂ))
      (1 + (x : ℂ) + Complex.I * (y : ℂ))) :=
    ArithmeticFunction.LSeriesSummable_vonMangoldt hre1
  have hs2 : Summable (LSeries.term (fun m => (ArithmeticFunction.vonMangoldt m : ℂ))
      (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))) :=
    ArithmeticFunction.LSeriesSummable_vonMangoldt hre2
  have hre_summ : ∀ {f : ℕ → ℂ}, Summable f → Summable (fun n => (f n).re) :=
    fun hf => Complex.reCLM.summable hf
  unfold LSeries
  rw [Complex.re_tsum hs0, Complex.re_tsum hs1, Complex.re_tsum hs2,
    ← tsum_mul_left, ← tsum_mul_left,
    ← Summable.tsum_add ((hre_summ hs0).mul_left 3) ((hre_summ hs1).mul_left 4),
    ← Summable.tsum_add (((hre_summ hs0).mul_left 3).add ((hre_summ hs1).mul_left 4)) (hre_summ hs2)]
  refine tsum_nonneg fun n => ?_
  have h0 := hterm_re 0 n
  have h1 := hterm_re 1 n
  have h2 := hterm_re 2 n
  simp only [Complex.ofReal_zero, zero_mul, add_zero, Complex.ofReal_one, one_mul,
    Complex.ofReal_ofNat] at h0 h1 h2
  rw [h0, h1, h2]
  split_ifs with hn
  · simp
  · have hΛ : 0 ≤ ArithmeticFunction.vonMangoldt n := ArithmeticFunction.vonMangoldt_nonneg
    have hpow : 0 ≤ (n : ℝ) ^ (-(1 + x)) := Real.rpow_nonneg (Nat.cast_nonneg n) _
    have htrig : 0 ≤ 3 + 4 * Real.cos (y * Real.log (n : ℝ)) +
        Real.cos (2 * y * Real.log (n : ℝ)) := by
      have hcos2 : Real.cos (2 * y * Real.log (n : ℝ)) =
          2 * (Real.cos (y * Real.log (n : ℝ))) ^ 2 - 1 := by
        have : 2 * y * Real.log (n : ℝ) = 2 * (y * Real.log (n : ℝ)) := by ring
        rw [this, Real.cos_two_mul]
      rw [hcos2]
      nlinarith [sq_nonneg (1 + Real.cos (y * Real.log (n : ℝ)))]
    have hcomb :
        3 * (ArithmeticFunction.vonMangoldt n * (n : ℝ) ^ (-(1 + x)) * Real.cos 0) +
        4 * (ArithmeticFunction.vonMangoldt n * (n : ℝ) ^ (-(1 + x)) *
          Real.cos (y * Real.log (n : ℝ))) +
        ArithmeticFunction.vonMangoldt n * (n : ℝ) ^ (-(1 + x)) *
          Real.cos (2 * y * Real.log (n : ℝ)) =
        (ArithmeticFunction.vonMangoldt n * (n : ℝ) ^ (-(1 + x))) *
          (3 + 4 * Real.cos (y * Real.log (n : ℝ)) + Real.cos (2 * y * Real.log (n : ℝ))) := by
      rw [Real.cos_zero]; ring
    rw [hcomb]
    exact mul_nonneg (mul_nonneg hΛ hpow) htrig

/-- **Classical de la Vallée Poussin (1899) Zero-Free Region Theorem (`GAP-5`):**
Directly from `neg_re_logDeriv_riemannZeta_mertens_341_nonneg`, given the three classical
near-`1`-line upper bounds on `-Re (ζ'/ζ)` for `0 < x ≤ 1`:
1. `-(ζ'/ζ(1 + x)).re ≤ 1/x + A` (simple pole at `s = 1`),
2. `-(ζ'/ζ(1 + x + 2iy)).re ≤ B * log (|y| + 2)` (growth on `Re(s) ≥ 1`),
3. `-(ζ'/ζ(1 + x + i ρ.im)).re ≤ -1/(1 - ρ.re + x) + B * log (|ρ.im| + 2)` (zero at `ρ`),
we obtain `ZeroFreeRegionBound c` for the explicit constant `c = 1 / (8 * (10 * B + 12 * A + 2)) > 0`! -/
@[blueprint "the:satograssmannian-gapsdeep-mertens-zero-free-region"
  (title := "Classical de la Vall\\'ee Poussin zero-free region from Mertens 3--4--1")
  (statement := /-- Given the classical near-$1$-line bounds on $-\operatorname{Re}(\zeta'/\zeta)$,
    \texttt{neg\_re\_logDeriv\_riemannZeta\_mertens\_341\_nonneg} implies
    \texttt{ZeroFreeRegionBound}$(c)$ for $c = \big(8(10B + 12A + 2)\big)^{-1} > 0$. -/)]
theorem zeroFreeRegionBound_of_mertens_logDeriv_bounds
    {A B : ℝ} (hA : 0 ≤ A) (hB : 0 ≤ B)
    (hpole : ∀ x : ℝ, 0 < x → x ≤ 1 →
      -(logDeriv riemannZeta (1 + (x : ℂ))).re ≤ x⁻¹ + A)
    (h2y : ∀ x y : ℝ, 0 < x → x ≤ 1 →
      -(logDeriv riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))).re ≤
        B * Real.log (|y| + 2))
    (hzero : ∀ (ρ : ℂ), NonTrivialRiemannZetaZero ρ →
      ∀ x : ℝ, 0 < x → x ≤ 1 →
        -(logDeriv riemannZeta (1 + (x : ℂ) + Complex.I * (ρ.im : ℂ))).re ≤
          -((1 - ρ.re + x)⁻¹) + B * Real.log (|ρ.im| + 2)) :
    ZeroFreeRegionBound (1 / (8 * (10 * B + 12 * A + 2))) := by
  intro ρ hρ_xi
  have hρ : NonTrivialRiemannZetaZero ρ :=
    (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero ρ).mp hρ_xi
  obtain ⟨h0, h1⟩ := nonTrivialRiemannZetaZero_in_strip hρ
  let L : ℝ := Real.log (|ρ.im| + 2)
  have hL_ge : (1 / 2 : ℝ) ≤ L := by
    have hge2 : (2 : ℝ) ≤ |ρ.im| + 2 := by linarith [abs_nonneg ρ.im]
    have h1' : Real.log 2 ≤ L := Real.log_le_log (by norm_num) hge2
    have h2 : (1 / 2 : ℝ) ≤ Real.log 2 := by
      have : Real.exp (1 / 2 : ℝ) ≤ 2 := by
        have hsq : (Real.exp (1 / 2 : ℝ)) ^ 2 = Real.exp 1 := by
          rw [← Real.exp_nat_mul]; congr 1; norm_num
        have he : Real.exp 1 ≤ 4 := by linarith [Real.exp_one_lt_d9]
        nlinarith [Real.exp_pos (1 / 2 : ℝ)]
      exact (Real.le_log_iff_exp_le (by norm_num)).mpr this
    linarith
  have hL_pos : 0 < L := by linarith
  let K : ℝ := 10 * B + 12 * A + 2
  have hK_pos : 0 < K := by dsimp [K]; linarith
  let x : ℝ := 1 / (K * L)
  have hx_pos : 0 < x := by positivity
  have hx_le1 : x ≤ 1 := by
    dsimp [x, K]
    rw [div_le_one (by positivity)]
    nlinarith
  have hm := neg_re_logDeriv_riemannZeta_mertens_341_nonneg hx_pos ρ.im
  have hb0 := hpole x hx_pos hx_le1
  have hb1 := hzero ρ hρ x hx_pos hx_le1
  have hb2 := h2y x ρ.im hx_pos hx_le1
  have hcomb : 4 * (1 - ρ.re + x)⁻¹ ≤ 3 * x⁻¹ + 3 * A + 5 * B * L := by linarith
  have h3x : x⁻¹ = K * L := by dsimp [x]; field_simp [hK_pos.ne', hL_pos.ne']
  have hA_le : 3 * A ≤ 6 * A * L := by nlinarith
  have hrhs_le : 3 * x⁻¹ + 3 * A + 5 * B * L ≤ (7 / 2 : ℝ) * x⁻¹ := by
    rw [h3x]
    have hK_eq : K * L = 10 * B * L + 12 * A * L + 2 * L := by dsimp [K]; ring
    rw [hK_eq]
    nlinarith
  have hmain : 4 * (1 - ρ.re + x)⁻¹ ≤ (7 / 2 : ℝ) * x⁻¹ := hcomb.trans hrhs_le
  have hden_pos : 0 < 1 - ρ.re + x := by linarith
  have hcross : 4 * x ≤ (7 / 2 : ℝ) * (1 - ρ.re + x) := by
    have hmul := mul_le_mul_of_nonneg_right hmain (mul_pos hden_pos hx_pos).le
    have hL_eq : 4 * (1 - ρ.re + x)⁻¹ * ((1 - ρ.re + x) * x) = 4 * x := by
      field_simp [hden_pos.ne']
    have hR_eq : (7 / 2 : ℝ) * x⁻¹ * ((1 - ρ.re + x) * x) = (7 / 2 : ℝ) * (1 - ρ.re + x) := by
      field_simp [hx_pos.ne']
    linarith
  have hbeta : (1 / 7 : ℝ) * x ≤ 1 - ρ.re := by linarith
  have hstrict : (1 / 8 : ℝ) * x < 1 - ρ.re := by linarith
  have hEq_c : (1 / (8 * K)) / L = (1 / 8 : ℝ) * x := by
    dsimp [x]; field_simp [hK_pos.ne', hL_pos.ne']
  change ρ.re < 1 - (1 / (8 * K)) / L
  rw [hEq_c]
  linarith

end Signals.SatoGrassmannian.RHClassicalGapsDeep

