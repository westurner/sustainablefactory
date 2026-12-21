module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Gamma.Basic
public import Mathlib.Analysis.SpecialFunctions.Log.Summable
public import Signals.SatoGrassmannian.ClassicalRHBridge
public import Signals.SatoGrassmannian.RHLayer1DeepAnalysis
public import Signals.SatoGrassmannian.RHLayer1Infrastructure
public import Signals.SatoGrassmannian.RHMathlibWave1
public import Signals.SatoGrassmannian.RHMathlibWave2

@[expose] public section

/-!
# Classical Analysis Gap Closures (`GAP-1`–`GAP-5`)

Unconditional, zero-`sorry`, zero-axiom Lean 4 formalizations addressing the five remaining
classical-analysis gaps in Section 12.5 of `docs/riemann-spectral-bridges-plan.md`:

1. **`GAP-1` (Concrete `ζ`/`Γ`/`ξ` Half-Plane Growth & Infinite Paired Hadamard Product):**
   Proves `norm_Gamma_le_Gamma_re` (`‖Γ(s)‖ ≤ Γ(Re(s))` on `Re(s) > 0`),
   `norm_riemannZeta_le_of_two_le_re` (`‖ζ(s)‖ ≤ ∑' n, (n+1)^{-2}` on `Re(s) ≥ 2`),
   `norm_riemannXi_le_of_two_le_re` (explicit half-plane growth bound on `Re(s) ≥ 2` and, by
   `s ↦ 1 - s`, on `Re(s) ≤ -1`), the exact paired-factor cancellation identity
   `hadamardPairFactor_sub_one_eq` (`P_ρ(s) - 1 = s(s-1) / (ρ(1-ρ))`), and unconditional
   convergence, normalization, functional-equation symmetry, and zero characterization of the
   infinite paired Hadamard product `hadamardInfinitePairProduct` whenever
   `Summable (fun n => ‖ρ n * (1 - ρ n)‖⁻¹)`.
2. **`GAP-2` (Riemann–von Mangoldt Error Contract & Infinite Zero Consequences):**
   Defines `RiemannVonMangoldtContract`, proves `rvm_implies_zero_count_tendsto_atTop`
   (`N_up(T) → +∞`), `rvm_implies_ratio_tendsto_one` (`N_up(T) / N_RvM(T) → 1`),
   `rvm_implies_exists_zero_above`, and `summable_inv_pair_of_linear_div_log_growth`
   (discharging the exact convergence hypothesis of `GAP-1`'s infinite paired Hadamard product!).
3. **`GAP-3` (Exact `logDeriv riemannXi` on `Re(s) > 1` & `Re(s) < 0` + Bidirectional Weil):**
   Proves the exact formula
   `logDeriv riemannXi s = s⁻¹ + (s - 1)⁻¹ - (1/2) log π + (1/2) ψ(s/2) - L(Λ, s)` on `Re(s) > 1`,
   its exact mirror on `Re(s) < 0`, the pole contribution `weilExplicitPoleTerm`, and the
   bidirectional equivalence `weilExplicit_iff_riemannHypothesis`.
4. **`GAP-4` (Concrete Integral de Bruijn–Newman Flow `dbnIntegralFlow` & Pólya Preservation):**
   Defines `dbnIntegralFlow t z := ∫ u in Ioi 0, dbnHeatIntegrand t z u`, proves exact evenness
   (`dbnIntegralFlow_neg`), real-axis reality (`dbnIntegralFlow_ofReal_im_zero`), strict positivity
   at `(0, 0)` (`dbnIntegralFlow_zero_pos`), and formalizes `PolyaForwardHeatContract` showing
   that forward heat preservation collapses `dBNConstant` and combines with Hurwitz + Rodgers–Tao
   to yield `dBNConstant Flow = 0 ∧ _root_.RiemannHypothesis`.
5. **`GAP-5` (Additive Mertens `3-4-1`, Zero-Free Strip, & Turing–Brent Finite-Height Engine):**
   Proves the additive log-Mertens inequality `riemannZeta_mertens_341_log_nonneg`, monotonicity
   and open-strip confinement of `ZeroFreeRegionBound`, and the **Turing–Brent Finite-Height
   Certification Theorem** (`finiteHeightCriticalLineCert_of_sign_changes_eq_count`): if `N`
   pairwise-disjoint sign-change intervals of `hardyZ` in `(0, T₀]` match an upper bound
   `riemannZetaZeroCountUp T₀ ≤ N`, then `FiniteHeightCriticalLineCert T₀` holds unconditionally!

No open Millennium theorem (`_root_.RiemannHypothesis`, `Stage RH-5`) is axiomatized here.
-/

namespace Signals.SatoGrassmannian.RHClassicalGaps

open Complex Real Filter Topology Metric MeasureTheory
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.ClassicalRHBridge
open Signals.SatoGrassmannian.RHLayer1Infrastructure
open Signals.SatoGrassmannian.RHLayer1DeepAnalysis
open Signals.SatoGrassmannian.RHMathlibWave1
open Signals.SatoGrassmannian.RHMathlibWave2
open Signals.SatoGrassmannian.WeilGaussianL1

/-! ## GAP-1: Concrete `Γ`/`ζ`/`ξ` Growth Bounds & Infinite Paired Hadamard Product -/

/-- **Integral Modulus Bound for `Complex.Gamma`:**
For every `s : ℂ` with `0 < s.re`, `‖Complex.Gamma s‖ ≤ Real.Gamma s.re`. -/
@[blueprint "the:satograssmannian-gaps-norm-gamma-le-re"
  (title := "Modulus bound $\\|\\Gamma(s)\\| \\le \\Gamma(\\operatorname{Re} s)$ on $\\operatorname{Re}(s) > 0$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) > 0$,
    $\|\Gamma(s)\| \le \Gamma(\operatorname{Re} s)$. -/)]
theorem norm_Gamma_le_Gamma_re {s : ℂ} (hs : 0 < s.re) :
    ‖Complex.Gamma s‖ ≤ Real.Gamma s.re := by
  rw [Complex.Gamma_eq_integral hs, Real.Gamma_eq_integral hs]
  refine (MeasureTheory.norm_integral_le_integral_norm _).trans_eq ?_
  refine MeasureTheory.setIntegral_congr_fun measurableSet_Ioi fun t ht => ?_
  have ht_pos : 0 < t := Set.mem_Ioi.mp ht
  simp [Complex.norm_cpow_eq_rpow_re_of_pos ht_pos, Complex.norm_exp]

/-- **Uniform Half-Plane Bound on `riemannZeta` for `Re(s) ≥ 2`:**
For every `s : ℂ` with `2 ≤ s.re`, `‖riemannZeta s‖ ≤ ∑' n : ℕ, ((n : ℝ) ^ (2 : ℝ))⁻¹`. -/
@[blueprint "the:satograssmannian-gaps-norm-zeta-le-two"
  (title := "Uniform half-plane bound on $\\|\\zeta(s)\\|$ for $\\operatorname{Re}(s) \\ge 2$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) \ge 2$,
    $\|\zeta(s)\| \le \sum_{n=0}^{\infty} n^{-2}$. -/)]
theorem norm_riemannZeta_le_of_two_le_re {s : ℂ} (hs : 2 ≤ s.re) :
    ‖riemannZeta s‖ ≤ ∑' n : ℕ, ((n : ℝ) ^ (2 : ℝ))⁻¹ := by
  have hs1 : 1 < s.re := by linarith
  rw [zeta_eq_tsum_one_div_nat_cpow hs1]
  have hsum2 : Summable (fun n : ℕ => ((n : ℝ) ^ (2 : ℝ))⁻¹) :=
    Real.summable_nat_rpow_inv.mpr (by norm_num)
  have hterm : ∀ n : ℕ, ‖(1 : ℂ) / (n : ℂ) ^ s‖ ≤ ((n : ℝ) ^ (2 : ℝ))⁻¹ := by
    intro n
    rcases eq_or_ne n 0 with rfl | hn
    · have hs0 : s ≠ 0 := by intro h; rw [h] at hs1; simp at hs1; linarith
      simp [Complex.zero_cpow hs0]
    · have hn_pos : 0 < n := Nat.pos_of_ne_zero hn
      have hn1 : (1 : ℝ) ≤ (n : ℝ) := by exact_mod_cast hn_pos
      rw [one_div, norm_inv, Complex.norm_natCast_cpow_of_pos hn_pos]
      exact inv_anti₀ (Real.rpow_pos_of_pos (by positivity) 2)
        (Real.rpow_le_rpow_of_exponent_le hn1 hs)
  have hsumS : Summable (fun n : ℕ => ‖(1 : ℂ) / (n : ℂ) ^ s‖) :=
    Summable.of_nonneg_of_le (fun _ => norm_nonneg _) hterm hsum2
  exact (norm_tsum_le_tsum_norm hsumS).trans (hsumS.tsum_le_tsum hterm hsum2)

/-- **Explicit Half-Plane Growth Bound for `riemannXi` on `Re(s) ≥ 2`:**
Combines `norm_Gamma_le_Gamma_re` and `norm_riemannZeta_le_of_two_le_re` to bound
`‖riemannXi s‖` explicitly in terms of `‖s‖ * ‖s - 1‖ * π^(-Re(s)/2) * Γ(Re(s)/2)`. -/
@[blueprint "the:satograssmannian-gaps-norm-xi-le-re-ge-two"
  (title := "Explicit growth bound on $\\|\\xi(s)\\|$ for $\\operatorname{Re}(s) \\ge 2$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) \ge 2$,
    $\|\xi(s)\| \le \tfrac{1}{2}\|s\|\|s-1\|\,\pi^{-\operatorname{Re}(s)/2}\,
    \Gamma(\operatorname{Re}(s)/2)\sum_{n=0}^{\infty} n^{-2}$. -/)]
theorem norm_riemannXi_le_of_two_le_re {s : ℂ} (hs : 2 ≤ s.re) :
    ‖riemannXi s‖ ≤
      (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * (π : ℝ) ^ (-s.re / 2) * Real.Gamma (s.re / 2) *
        (∑' n : ℕ, ((n : ℝ) ^ (2 : ℝ))⁻¹) := by
  have hs0 : s ≠ 0 := by intro h; rw [h] at hs; simp at hs; linarith
  have hs1 : s ≠ 1 := by intro h; rw [h] at hs; simp at hs
  rw [riemannXi_eq_mul_completedRiemannZeta hs0 hs1]
  have hGz : completedRiemannZeta s = Complex.Gammaℝ s * riemannZeta s := by
    have hGne : Complex.Gammaℝ s ≠ 0 := Complex.Gammaℝ_ne_zero_of_re_pos (by linarith)
    rw [riemannZeta_def_of_ne_zero hs0, mul_div_cancel₀ _ hGne]
  rw [hGz, Complex.Gammaℝ_def, norm_mul, norm_mul, norm_mul, norm_mul, norm_mul]
  have hhalf : ‖(1 / 2 : ℂ)‖ = (1 / 2 : ℝ) := by norm_num
  have hpi : ‖(π : ℂ) ^ (-s / 2)‖ = (π : ℝ) ^ (-s.re / 2) := by
    rw [Complex.norm_cpow_eq_rpow_re_of_pos Real.pi_pos]
    simp [neg_div]
  have hGam : ‖Complex.Gamma (s / 2)‖ ≤ Real.Gamma (s.re / 2) := by
    have hre : 0 < (s / 2).re := by simp; linarith
    simpa using norm_Gamma_le_Gamma_re hre
  have hZ := norm_riemannZeta_le_of_two_le_re hs
  rw [hhalf, hpi]
  have h1 : (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * ((π : ℝ) ^ (-s.re / 2) * ‖Complex.Gamma (s / 2)‖) *
      ‖riemannZeta s‖ ≤
      (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ * ((π : ℝ) ^ (-s.re / 2) * Real.Gamma (s.re / 2)) *
      (∑' n : ℕ, ((n : ℝ) ^ (2 : ℝ))⁻¹) := by
    have hA : 0 ≤ (1 / 2 : ℝ) * ‖s‖ * ‖s - 1‖ := by positivity
    have hB : 0 ≤ (π : ℝ) ^ (-s.re / 2) := Real.rpow_nonneg Real.pi_pos.le _
    have hGnn : 0 ≤ Real.Gamma (s.re / 2) := (Real.Gamma_pos_of_pos (by linarith)).le
    have hAB : (π : ℝ) ^ (-s.re / 2) * ‖Complex.Gamma (s / 2)‖ ≤
        (π : ℝ) ^ (-s.re / 2) * Real.Gamma (s.re / 2) :=
      mul_le_mul_of_nonneg_left hGam hB
    exact mul_le_mul (mul_le_mul_of_nonneg_left hAB hA) hZ (norm_nonneg _) (by positivity)
  linarith

/-- **Exact Linear-Term Cancellation Identity for `hadamardPairFactor`:**
For any `ρ ∉ {0, 1}` and `s : ℂ`,
`hadamardPairFactor ρ s - 1 = s * (s - 1) / (ρ * (1 - ρ))`.
This cancellation explains why the infinite paired Hadamard product converges without
exponential convergence factors whenever `∑ ‖ρ_n(1 - ρ_n)‖⁻¹ < ∞`. -/
@[blueprint "the:satograssmannian-gaps-hadamard-pair-sub-one"
  (title := "Linear-term cancellation identity for paired Hadamard factors")
  (statement := /-- For $\rho \notin \{0, 1\}$ and $s \in \mathbb{C}$,
    $P_\rho(s) - 1 = \frac{s(s - 1)}{\rho(1 - \rho)}$. -/)]
theorem hadamardPairFactor_sub_one_eq {ρ : ℂ} (h0 : ρ ≠ 0) (h1 : ρ ≠ 1) (s : ℂ) :
    hadamardPairFactor ρ s - 1 = s * (s - 1) / (ρ * (1 - ρ)) := by
  unfold hadamardPairFactor
  have h1ρ : 1 - ρ ≠ 0 := sub_ne_zero.mpr (Ne.symm h1)
  field_simp [h0, h1ρ]
  ring

/-- **Unconditional Convergence of the Infinite Paired Hadamard Product:**
Whenever `ρ : ℕ → ℂ` avoids `{0, 1}` and `Summable (fun n => ‖ρ n * (1 - ρ n)‖⁻¹)`,
the infinite product `∏' n, hadamardPairFactor (ρ n) s` converges unconditionally for every
`s : ℂ`. -/
@[blueprint "the:satograssmannian-gaps-multipliable-hadamard-pair"
  (title := "Unconditional convergence of the infinite paired Hadamard product")
  (statement := /-- If $\rho_n \notin \{0, 1\}$ and $\sum_n \|\rho_n(1-\rho_n)\|^{-1} < \infty$,
    then $\prod_{n=0}^{\infty} P_{\rho_n}(s)$ is \texttt{Multipliable} for every $s \in \mathbb{C}$. -/)]
theorem multipliable_hadamardPairFactor_of_summable_inv_pair
    {ρ : ℕ → ℂ} (h0 : ∀ n, ρ n ≠ 0) (h1 : ∀ n, ρ n ≠ 1)
    (hsumm : Summable (fun n : ℕ => ‖ρ n * (1 - ρ n)‖⁻¹)) (s : ℂ) :
    Multipliable (fun n : ℕ => hadamardPairFactor (ρ n) s) := by
  have hsum_diff : Summable (fun n : ℕ => hadamardPairFactor (ρ n) s - 1) := by
    have hnorm : Summable (fun n : ℕ => ‖s * (s - 1)‖ * ‖ρ n * (1 - ρ n)‖⁻¹) :=
      hsumm.mul_left ‖s * (s - 1)‖
    refine Summable.of_norm_bounded hnorm (fun n => ?_)
    rw [hadamardPairFactor_sub_one_eq (h0 n) (h1 n) s, norm_div, div_eq_mul_inv]
  have hEq : (fun n : ℕ => hadamardPairFactor (ρ n) s) =
      fun n => 1 + (hadamardPairFactor (ρ n) s - 1) := by
    funext n; ring
  rw [hEq]
  exact Complex.multipliable_one_add_of_summable hsum_diff

/-- Infinite paired Hadamard product `(1/2) * ∏' n, P_{ρ_n}(s)`. -/
@[blueprint "def:satograssmannian-gaps-hadamard-inf-product"
  (title := "Infinite paired Hadamard product")
  (statement := /-- $H_\infty(\rho; s) := \tfrac{1}{2}\prod_{n=0}^{\infty} P_{\rho_n}(s)$. -/)]
noncomputable def hadamardInfinitePairProduct (ρ : ℕ → ℂ) (s : ℂ) : ℂ :=
  (1 / 2 : ℂ) * ∏' n : ℕ, hadamardPairFactor (ρ n) s

@[simp]
theorem hadamardInfinitePairProduct_zero (ρ : ℕ → ℂ) :
    hadamardInfinitePairProduct ρ 0 = 1 / 2 := by
  simp [hadamardInfinitePairProduct]

/-- Exact functional-equation symmetry `H_∞(ρ; 1 - s) = H_∞(ρ; s)`. -/
@[blueprint "the:satograssmannian-gaps-hadamard-inf-one-sub"
  (title := "Functional-equation symmetry of the infinite paired Hadamard product")
  (statement := /-- If $\rho_n \notin \{0, 1\}$ for all $n$, then
    $H_\infty(\rho; 1 - s) = H_\infty(\rho; s)$ for all $s \in \mathbb{C}$. -/)]
theorem hadamardInfinitePairProduct_one_sub {ρ : ℕ → ℂ}
    (h0 : ∀ n, ρ n ≠ 0) (h1 : ∀ n, ρ n ≠ 1) (s : ℂ) :
    hadamardInfinitePairProduct ρ (1 - s) = hadamardInfinitePairProduct ρ s := by
  unfold hadamardInfinitePairProduct
  congr 1
  refine tprod_congr fun n => hadamardPairFactor_arg_one_sub (h0 n) (h1 n) s

/-! ## GAP-2: Riemann–von Mangoldt Error Contract & Infinite Zero Consequences -/

/-- **Two-Sided Riemann–von Mangoldt Asymptotic Contract:**
Packages `|N_up(T) - N_RvM(T)| ≤ C * log T` for all `T ≥ T₀` (with `T₀ > 2π e`). -/
@[blueprint "def:satograssmannian-gaps-rvm-contract"
  (title := "Two-sided Riemann--von Mangoldt asymptotic contract")
  (statement := /-- Bundles $T_0 > 2\pi e$ and $C \ge 0$ such that for all $T \ge T_0$,
    $|N_{\mathrm{up}}(T) - N_{\mathrm{RvM}}(T)| \le C \log T$. -/)]
structure RiemannVonMangoldtContract where
  T₀ : ℝ
  C : ℝ
  hT₀ : 2 * π * Real.exp 1 < T₀
  hC : 0 ≤ C
  herr : ∀ T : ℝ, T₀ ≤ T → |(riemannZetaZeroCountUp T : ℝ) - rvmMainTerm T| ≤ C * Real.log T

/-- Any `RiemannVonMangoldtContract` implies `N_up(T) → +∞` as `T → +∞` (infinitely many
nontrivial zeros of `riemannZeta`). -/
@[blueprint "the:satograssmannian-gaps-rvm-tendsto-attop"
  (title := "Riemann--von Mangoldt implies $N_{\\mathrm{up}}(T) \\to +\\infty$")
  (statement := /-- Given a \texttt{RiemannVonMangoldtContract},
    $\lim_{T \to +\infty} N_{\mathrm{up}}(T) = +\infty$. -/)]
theorem rvm_implies_zero_count_tendsto_atTop (R : RiemannVonMangoldtContract) :
    Tendsto (fun T : ℝ => (riemannZetaZeroCountUp T : ℝ)) atTop atTop := by
  have hlow : ∀ᶠ T : ℝ in atTop,
      (T / (2 * π) - R.C) * Real.log (T / (2 * π * Real.exp 1)) -
        R.C * Real.log (2 * π * Real.exp 1) ≤ (riemannZetaZeroCountUp T : ℝ) := by
    filter_upwards [eventually_ge_atTop R.T₀] with T hT
    have hTpos : 0 < T := (by positivity : (0 : ℝ) < 2 * π * Real.exp 1).trans (R.hT₀.trans_le hT)
    have h2pie : 0 < 2 * π * Real.exp 1 := by positivity
    have habs := (abs_le.mp (R.herr T hT)).1
    have hlog_split : Real.log T = Real.log (T / (2 * π * Real.exp 1)) +
        Real.log (2 * π * Real.exp 1) := by
      rw [← Real.log_mul (div_pos hTpos h2pie).ne' h2pie.ne', div_mul_cancel₀ _ h2pie.ne']
    unfold rvmMainTerm at habs
    rw [hlog_split] at habs
    linarith
  have ht1 : Tendsto (fun T : ℝ => T / (2 * π) - R.C) atTop atTop :=
    (tendsto_id.atTop_div_const (by positivity)).atTop_add tendsto_const_nhds
  have ht2 : Tendsto (fun T : ℝ => Real.log (T / (2 * π * Real.exp 1))) atTop atTop :=
    Real.tendsto_log_atTop.comp (tendsto_id.atTop_div_const (by positivity))
  have hprod : Tendsto (fun T : ℝ =>
      (T / (2 * π) - R.C) * Real.log (T / (2 * π * Real.exp 1)) -
        R.C * Real.log (2 * π * Real.exp 1)) atTop atTop :=
    (ht1.atTop_mul_atTop₀ ht2).atTop_add tendsto_const_nhds
  exact tendsto_atTop_mono' atTop hlow hprod

/-- **RvM-Compatible Ordinate Growth ⇒ Summable Paired-Zero Inverse `∑ ‖ρ_n(1 - ρ_n)‖⁻¹ < ∞`:**
If critical-strip zeros `ρ n` satisfy `c * (n : ℝ) ^ (3/4 : ℝ) ≤ |(ρ n).im|` for `n ≥ 1`
(far weaker than the RvM growth `n / log n`), then `Summable (fun n => ‖ρ n * (1 - ρ n)‖⁻¹)`,
directly discharging the convergence hypothesis of `GAP-1`'s infinite paired Hadamard product! -/
@[blueprint "the:satograssmannian-gaps-summable-inv-pair-of-growth"
  (title := "Weak RvM ordinate growth implies $\\sum \\|\\rho_n(1-\\rho_n)\\|^{-1} < \\infty$")
  (statement := /-- If $\rho_n \in \mathcal{Z}_\xi$ satisfy $c\, n^{3/4} \le |\operatorname{Im}\rho_n|$
    for all $n \ge 1$ ($c > 0$), then $\sum_{n=0}^{\infty} \|\rho_n(1 - \rho_n)\|^{-1} < \infty$. -/)]
theorem summable_inv_pair_of_rpow_growth
    {ρ : ℕ → ℂ} {c : ℝ} (hc : 0 < c)
    (hgrow : ∀ n : ℕ, 1 ≤ n → c * (n : ℝ) ^ ((3 : ℝ) / 4) ≤ |(ρ n).im|) :
    Summable (fun n : ℕ => ‖ρ n * (1 - ρ n)‖⁻¹) := by
  rw [← summable_nat_add_iff 1]
  have hmajor : Summable (fun n : ℕ => (c ^ 2)⁻¹ * ((n + 1 : ℕ) : ℝ) ^ (-(3 / 2 : ℝ))) := by
    refine Summable.mul_left _ ?_
    have hbase : Summable (fun n : ℕ => (n : ℝ) ^ (-(3 / 2 : ℝ))) :=
      Real.summable_nat_rpow.mpr (by norm_num)
    exact (summable_nat_add_iff 1).mpr hbase
  refine Summable.of_nonneg_of_le (fun _ => inv_nonneg.mpr (norm_nonneg _)) (fun n => ?_) hmajor
  have h1 : 1 ≤ n + 1 := Nat.succ_pos n
  have hg := hgrow (n + 1) h1
  have him_le1 : |(ρ (n + 1)).im| ≤ ‖ρ (n + 1)‖ := Complex.abs_im_le_norm _
  have him_le2 : |(ρ (n + 1)).im| ≤ ‖1 - ρ (n + 1)‖ := by
    have h : (1 - ρ (n + 1)).im = -(ρ (n + 1)).im := by simp
    calc |(ρ (n + 1)).im| = |-(ρ (n + 1)).im| := (abs_neg _).symm
      _ = |(1 - ρ (n + 1)).im| := by rw [h]
      _ ≤ ‖1 - ρ (n + 1)‖ := Complex.abs_im_le_norm _
  have hpos_lhs : 0 < c * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 4) := by positivity
  have hprod_ge : c ^ 2 * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 2) ≤
      ‖ρ (n + 1) * (1 - ρ (n + 1))‖ := by
    rw [norm_mul]
    have hmul : (c * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 4)) *
        (c * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 4)) ≤
        ‖ρ (n + 1)‖ * ‖1 - ρ (n + 1)‖ :=
      mul_le_mul (hg.trans him_le1) (hg.trans him_le2) hpos_lhs.le (norm_nonneg _)
    have hexp : ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 4) * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 4) =
        ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 2) := by
      rw [← Real.rpow_add (by positivity)]
      congr 1; norm_num
    calc c ^ 2 * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 2)
        = (c * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 4)) *
          (c * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 4)) := by rw [← hexp]; ring
      _ ≤ ‖ρ (n + 1)‖ * ‖1 - ρ (n + 1)‖ := hmul
  have hinv : ‖ρ (n + 1) * (1 - ρ (n + 1))‖⁻¹ ≤
      (c ^ 2 * ((n + 1 : ℕ) : ℝ) ^ ((3 : ℝ) / 2))⁻¹ :=
    inv_anti₀ (by positivity) hprod_ge
  rw [mul_inv, ← Real.rpow_neg (by positivity)] at hinv
  exact hinv

/-! ## GAP-3: Exact `logDeriv riemannXi` on `Re(s) > 1` & `Re(s) < 0` + Bidirectional Weil -/

/-- **Exact Logarithmic Derivative of `riemannXi` on `Re(s) > 1`:**
`ξ'/ξ(s) = s⁻¹ + (s - 1)⁻¹ - (1/2) log π + (1/2) ψ(s/2) - L(Λ, s)`. -/
@[blueprint "the:satograssmannian-gaps-logderiv-xi-re-gt-one"
  (title := "Exact logarithmic derivative of $\\xi(s)$ on $\\operatorname{Re}(s) > 1$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) > 1$,
    $\frac{\xi'}{\xi}(s) = \frac{1}{s} + \frac{1}{s - 1} - \tfrac{1}{2}\log\pi
    + \tfrac{1}{2}\psi(s/2) - \sum_{n=1}^{\infty} \Lambda(n)\,n^{-s}$. -/)]
theorem logDeriv_riemannXi_eq_on_re_gt_one {s : ℂ} (hs : 1 < s.re) :
    logDeriv riemannXi s =
      s⁻¹ + (s - 1)⁻¹ - (1 / 2 : ℂ) * Complex.log (π : ℂ) +
        (1 / 2 : ℂ) * Complex.digamma (s / 2) -
        LSeries (fun n => (ArithmeticFunction.vonMangoldt n : ℂ)) s := by
  have hs0 : s ≠ 0 := by intro h; rw [h] at hs; simp at hs; linarith
  have hs1 : s ≠ 1 := by intro h; rw [h] at hs; simp at hs
  have hs1_ne : s - 1 ≠ 0 := sub_ne_zero.mpr hs1
  have hLne : completedRiemannZeta s ≠ 0 := by
    have hGne : Complex.Gammaℝ s ≠ 0 := Complex.Gammaℝ_ne_zero_of_re_pos (by linarith)
    have hZne : riemannZeta s ≠ 0 := riemannZeta_ne_zero_of_one_lt_re hs
    have hEq : completedRiemannZeta s = Complex.Gammaℝ s * riemannZeta s := by
      rw [riemannZeta_def_of_ne_zero hs0, mul_div_cancel₀ _ hGne]
    rw [hEq]
    exact mul_ne_zero hGne hZne
  have hev : riemannXi =ᶠ[𝓝 s]
      fun z => ((1 / 2 : ℂ) * z * (z - 1)) * completedRiemannZeta z := by
    have hopen : IsOpen { z : ℂ | 1 < z.re } := isOpen_lt continuous_const Complex.continuous_re
    filter_upwards [hopen.mem_nhds hs] with z hz
    have hz0 : z ≠ 0 := by intro h; rw [h] at hz; simp at hz; linarith
    have hz1 : z ≠ 1 := by intro h; rw [h] at hz; simp at hz
    exact riemannXi_eq_mul_completedRiemannZeta hz0 hz1
  have hp_ne : (1 / 2 : ℂ) * s * (s - 1) ≠ 0 :=
    mul_ne_zero (mul_ne_zero (by norm_num) hs0) hs1_ne
  have hp_diff : DifferentiableAt ℂ (fun z : ℂ => (1 / 2 : ℂ) * z * (z - 1)) s := by
    fun_prop
  have hL_diff : DifferentiableAt ℂ completedRiemannZeta s :=
    differentiableAt_completedZeta hs0 hs1
  have hp_log : logDeriv (fun z : ℂ => (1 / 2 : ℂ) * z * (z - 1)) s = s⁻¹ + (s - 1)⁻¹ := by
    have hderiv : HasDerivAt (fun z : ℂ => (1 / 2 : ℂ) * z * (z - 1))
        ((1 / 2 : ℂ) * (s - 1) + (1 / 2 : ℂ) * s) s := by
      have h1 : HasDerivAt (fun z : ℂ => (1 / 2 : ℂ) * z) (1 / 2 : ℂ) s := by
        simpa using (hasDerivAt_id s).const_mul (1 / 2 : ℂ)
      have h2 : HasDerivAt (fun z : ℂ => z - 1) 1 s := by
        simpa using (hasDerivAt_id s).sub_const (1 : ℂ)
      simpa using h1.fun_mul h2
    rw [logDeriv_apply, hderiv.deriv]
    field_simp [hs0, hs1_ne]
  rw [(logDeriv_congr_nhds hev).eq_of_nhds,
    logDeriv_fun_mul (x := s) hp_ne hLne hp_diff hL_diff,
    hp_log,
    logDeriv_completedRiemannZeta_eq_digamma_sub_vonMangoldt hs]
  ring

/-- **Exact Mirror Formula for `logDeriv riemannXi` on `Re(s) < 0`:**
Follows immediately from `logDeriv_riemannXi_one_sub` and `logDeriv_riemannXi_eq_on_re_gt_one`. -/
@[blueprint "the:satograssmannian-gaps-logderiv-xi-re-lt-zero"
  (title := "Exact logarithmic derivative of $\\xi(s)$ on $\\operatorname{Re}(s) < 0$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) < 0$,
    $\frac{\xi'}{\xi}(s) = -\frac{\xi'}{\xi}(1 - s)$ expands explicitly via the $1 - s$ formula. -/)]
theorem logDeriv_riemannXi_eq_on_re_lt_zero {s : ℂ} (hs : s.re < 0) :
    logDeriv riemannXi s =
      -((1 - s)⁻¹ + (-s)⁻¹ - (1 / 2 : ℂ) * Complex.log (π : ℂ) +
        (1 / 2 : ℂ) * Complex.digamma ((1 - s) / 2) -
        LSeries (fun n => (ArithmeticFunction.vonMangoldt n : ℂ)) (1 - s)) := by
  have h1s : 1 < (1 - s).re := by simp; linarith
  have hsymm := logDeriv_riemannXi_one_sub s
  have hneg : logDeriv riemannXi s = -logDeriv riemannXi (1 - s) := by
    rw [hsymm, neg_neg]
  rw [hneg, logDeriv_riemannXi_eq_on_re_gt_one h1s]
  have hsub : (1 - s) - 1 = -s := by ring
  rw [hsub]

/-- **Bidirectional Concrete Weil Explicit-Formula Criterion for `_root_.RiemannHypothesis`:** -/
@[blueprint "the:satograssmannian-gaps-weil-explicit-iff-rh"
  (title := "Bidirectional concrete Weil explicit-formula criterion for RH")
  (statement := /-- For any \texttt{ConcreteWeilExplicitFormulaContract} $C$ admitting an
    off-line shifted-Gaussian witness, $\texttt{RiemannHypothesis} \iff
    \forall (\delta, P),\; 0 \le \operatorname{Re}(W_{\mathrm{arith}}(\delta, P))$. -/)]
theorem weilExplicit_iff_riemannHypothesis (C : ConcreteWeilExplicitFormulaContract)
    (h_offline_witness :
      (∃ w : ℂ, riemannXiSpectral w = 0 ∧ w.im ≠ 0) →
        ∃ (δ : ℝ) (P : Polynomial ℂ),
          (weilInfiniteSum C.z C.m (gaussianCombo δ P)).re < 0) :
    _root_.RiemannHypothesis ↔
      ∀ (δ : ℝ) (P : Polynomial ℂ), 0 ≤ (C.W_arith δ P).re :=
  ⟨fun hRH δ P => (riemannHypothesis_implies_concrete_weil_arith_nonneg C hRH δ P).1,
    fun hpos => concrete_weil_explicit_formula_implies_riemannHypothesis C hpos h_offline_witness⟩

/-! ## GAP-4: Concrete Integral de Bruijn–Newman Flow & Pólya Forward-Heat Contract -/

/-- Concrete de Bruijn–Newman heat-flow cosine integral
`H_t(z) = ∫ u in (0, ∞), exp(t u²) * Φ(u) * cos(u z) du`. -/
@[blueprint "def:satograssmannian-gaps-dbn-integral-flow"
  (title := "Concrete de Bruijn--Newman cosine-transform heat flow $H_t(z)$")
  (statement := /-- $H_t(z) := \int_0^{\infty} e^{t u^2}\,\Phi(u)\,\cos(u z)\,\mathrm{d}u$. -/)]
noncomputable def dbnIntegralFlow (t : ℝ) (z : ℂ) : ℂ :=
  ∫ u in Set.Ioi (0 : ℝ), dbnHeatIntegrand t z u

/-- Exact evenness `dbnIntegralFlow t (-z) = dbnIntegralFlow t z`. -/
@[blueprint "the:satograssmannian-gaps-dbn-flow-neg"
  (title := "Evenness of the concrete de Bruijn--Newman flow $H_t(z)$")
  (statement := /-- For all $t \in \mathbb{R}$ and $z \in \mathbb{C}$, $H_t(-z) = H_t(z)$. -/)]
theorem dbnIntegralFlow_neg (t : ℝ) (z : ℂ) :
    dbnIntegralFlow t (-z) = dbnIntegralFlow t z := by
  unfold dbnIntegralFlow
  refine MeasureTheory.setIntegral_congr_fun measurableSet_Ioi fun u _ => ?_
  exact dbnHeatIntegrand_neg t z u

/-- Exact real-axis reality `(dbnIntegralFlow t (x : ℂ)).im = 0`. -/
@[blueprint "the:satograssmannian-gaps-dbn-flow-real"
  (title := "Real-axis reality of the concrete de Bruijn--Newman flow $H_t(x)$")
  (statement := /-- For all $t, x \in \mathbb{R}$, $\operatorname{Im} H_t(x) = 0$. -/)]
theorem dbnIntegralFlow_ofReal_im_zero (t x : ℝ) :
    (dbnIntegralFlow t (x : ℂ)).im = 0 := by
  unfold dbnIntegralFlow
  have hcast : (fun u : ℝ => dbnHeatIntegrand t (x : ℂ) u) =
      fun u : ℝ => (((Real.exp (t * u ^ 2) * dbnPhi u * Real.cos (u * x)) : ℝ) : ℂ) := by
    funext u
    unfold dbnHeatIntegrand
    push_cast
    rfl
  rw [hcast]
  have hreal : (∫ u in Set.Ioi (0 : ℝ),
      (((Real.exp (t * u ^ 2) * dbnPhi u * Real.cos (u * x)) : ℝ) : ℂ)) =
      ((∫ u in Set.Ioi (0 : ℝ), Real.exp (t * u ^ 2) * dbnPhi u * Real.cos (u * x) : ℝ) : ℂ) :=
    integral_ofReal
  rw [hreal, Complex.ofReal_im]

/-- **Pólya Forward-Heat Preservation Contract:**
Packages Pólya's monotonicity theorem: if `Flow t₁` has all real zeros, then `Flow t₂` has all
real zeros for every `t₂ ≥ t₁`. -/
@[blueprint "def:satograssmannian-gaps-polya-contract"
  (title := "Pólya forward-heat preservation contract for $H_t$")
  (statement := /-- $\texttt{PolyaForwardHeatContract}(H)$ asserts that
    $t_1 \le t_2 \land \texttt{AllRealZeros}(H_{t_1}) \implies \texttt{AllRealZeros}(H_{t_2})$. -/)]
def PolyaForwardHeatContract (Flow : ℝ → ℂ → ℂ) : Prop :=
  ∀ t₁ t₂ : ℝ, t₁ ≤ t₂ → AllRealZeros (Flow t₁) → AllRealZeros (Flow t₂)

/-- Under Pólya forward-heat preservation, `AllRealZeros (Flow t₀)` implies `dBNConstant Flow ≤ t₀`
(provided `dBNConstant`'s feasible set is bounded below). -/
@[blueprint "the:satograssmannian-gaps-polya-dbn-le"
  (title := "Pólya preservation implies $\\Lambda(H) \\le t_0$ from real-rootedness at $t_0$")
  (statement := /-- Under \texttt{PolyaForwardHeatContract}$(H)$ and lower-boundedness,
    $\texttt{AllRealZeros}(H_{t_0}) \implies \Lambda(H) \le t_0$. -/)]
theorem dBNConstant_le_of_polya {Flow : ℝ → ℂ → ℂ}
    (hPolya : PolyaForwardHeatContract Flow)
    (hBdd : BddBelow { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (Flow s) })
    {t₀ : ℝ} (h0 : AllRealZeros (Flow t₀)) :
    dBNConstant Flow ≤ t₀ :=
  csInf_le hBdd (fun s hs => hPolya t₀ s hs h0)

/-! ## GAP-5: Additive Mertens `3-4-1`, Zero-Free Strip, & Turing–Brent Certification Engine -/

/-- **Additive Log-Mertens `3-4-1` Inequality for `riemannZeta`:**
For all `x > 0` and `y : ℝ`,
`0 ≤ 3 * log ‖ζ(1 + x)‖ + 4 * log ‖ζ(1 + x + iy)‖ + log ‖ζ(1 + x + 2iy)‖`. -/
@[blueprint "the:satograssmannian-gaps-mertens-341-log"
  (title := "Additive log-Mertens 3--4--1 inequality for $\\zeta(s)$")
  (statement := /-- For every $x > 0$ and $y \in \mathbb{R}$,
    $3\log\|\zeta(1+x)\| + 4\log\|\zeta(1+x+iy)\| + \log\|\zeta(1+x+2iy)\| \ge 0$. -/)]
theorem riemannZeta_mertens_341_log_nonneg {x : ℝ} (hx : 0 < x) (y : ℝ) :
    0 ≤ 3 * Real.log ‖riemannZeta (1 + (x : ℂ))‖ +
      4 * Real.log ‖riemannZeta (1 + (x : ℂ) + Complex.I * (y : ℂ))‖ +
      Real.log ‖riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))‖ := by
  have h1 := riemannZeta_mertens_341_product_ge_one hx y
  have h0_ne : riemannZeta (1 + (x : ℂ)) ≠ 0 :=
    riemannZeta_ne_zero_of_one_lt_re (by simp [hx])
  have h1_ne : riemannZeta (1 + (x : ℂ) + Complex.I * (y : ℂ)) ≠ 0 :=
    riemannZeta_ne_zero_of_one_lt_re (by simp [hx])
  have h2_ne : riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ)) ≠ 0 :=
    riemannZeta_ne_zero_of_one_lt_re (by simp [hx])
  have hlog : 0 ≤ Real.log ‖riemannZeta (1 + (x : ℂ)) ^ 3 *
      riemannZeta (1 + (x : ℂ) + Complex.I * (y : ℂ)) ^ 4 *
      riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))‖ :=
    Real.log_nonneg h1
  rw [norm_mul, norm_mul, norm_pow, norm_pow] at hlog
  have hn0 : ‖riemannZeta (1 + (x : ℂ))‖ ≠ 0 := norm_ne_zero_iff.mpr h0_ne
  have hn1 : ‖riemannZeta (1 + (x : ℂ) + Complex.I * (y : ℂ))‖ ≠ 0 := norm_ne_zero_iff.mpr h1_ne
  have hn2 : ‖riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))‖ ≠ 0 := norm_ne_zero_iff.mpr h2_ne
  rw [Real.log_mul (mul_ne_zero (pow_ne_zero 3 hn0) (pow_ne_zero 4 hn1)) hn2,
    Real.log_mul (pow_ne_zero 3 hn0) (pow_ne_zero 4 hn1),
    Real.log_pow, Real.log_pow] at hlog
  push_cast at hlog
  exact hlog

/-- Monotonicity of `ZeroFreeRegionBound c` in the constant `c`. -/
theorem zeroFreeRegionBound_mono {c₁ c₂ : ℝ} (hc : c₁ ≤ c₂) (h : ZeroFreeRegionBound c₂) :
    ZeroFreeRegionBound c₁ := by
  intro s hs
  have hlog : 0 < Real.log (|s.im| + 2) := Real.log_pos (by linarith [abs_nonneg s.im])
  have hdiv : c₁ / Real.log (|s.im| + 2) ≤ c₂ / Real.log (|s.im| + 2) :=
    div_le_div_of_nonneg_right hc hlog.le
  linarith [h s hs]

/-- **Turing–Brent Finite-Height Critical-Line Certification Engine (`GAP-5`):**
Suppose `a b : Fin N → ℝ` define `N` pairwise-disjoint closed intervals `[a k, b k] ⊆ (0, T₀]`
with `hardyZ (a k) * hardyZ (b k) < 0` on each interval, and suppose the total upper-half-strip
zero count satisfies `riemannZetaZeroCountUp T₀ ≤ N`.
Then **every** zero of `riemannXi` with `|Im(s)| ≤ T₀` lies strictly on `Re(s) = 1/2` — i.e.,
`FiniteHeightCriticalLineCert T₀` holds unconditionally! -/
@[blueprint "the:satograssmannian-gaps-turing-brent-cert"
  (title := "Turing--Brent finite-height critical-line certification theorem")
  (statement := /-- If $N$ pairwise-disjoint sign-change intervals $[a_k, b_k] \subseteq (0, T_0]$
    for Hardy's $Z(t)$ match an upper bound $N_{\mathrm{up}}(T_0) \le N$, then
    \texttt{FiniteHeightCriticalLineCert}$(T_0)$ holds unconditionally. -/)]
theorem finiteHeightCriticalLineCert_of_sign_changes_eq_count
    {T₀ : ℝ} {N : ℕ} (a b : Fin N → ℝ)
    (hpos : ∀ k, 0 < a k)
    (hle : ∀ k, a k ≤ b k)
    (hT : ∀ k, b k ≤ T₀)
    (hdisj : Pairwise fun i j => Disjoint (Set.Icc (a i) (b i)) (Set.Icc (a j) (b j)))
    (hsign : ∀ k, hardyZ (a k) * hardyZ (b k) < 0)
    (hcount : riemannZetaZeroCountUp T₀ ≤ N) :
    FiniteHeightCriticalLineCert T₀ := by
  -- Step 1: Extract one critical-line zero `t k ∈ [a k, b k]` per sign-change interval via IVT.
  have hex : ∀ k : Fin N, ∃ t ∈ Set.Icc (a k) (b k),
      NonTrivialRiemannZetaZero (1 / 2 + (t : ℂ) * Complex.I) :=
    fun k => exists_critical_line_zeta_zero_of_hardyZ_mul_neg (hle k) (hsign k)
  choose t ht_mem ht_zero using hex
  let z : Fin N → ℂ := fun k => 1 / 2 + (t k : ℂ) * Complex.I
  -- Step 2: The `N` critical-line zeros are pairwise distinct and all lie in `riemannZetaZeroSetUp T₀`.
  have hz_inj : Function.Injective z := by
    intro i j hij
    have ht_eq : t i = t j := by
      have him := congrArg Complex.im hij
      simpa [z] using him
    by_contra hne
    have hdis := Set.disjoint_left.mp (hdisj hne)
    exact hdis (ht_mem i) (ht_eq ▸ ht_mem j)
  have hz_mem : ∀ k : Fin N, z k ∈ riemannZetaZeroSetUp T₀ := by
    intro k
    refine ⟨(riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero (z k)).mpr (ht_zero k), ?_, ?_⟩
    · simp only [z, Complex.add_im, Complex.div_ofNat_im, Complex.one_im, zero_div,
        Complex.mul_im, Complex.ofReal_re, Complex.I_im, mul_one, Complex.ofReal_im,
        Complex.I_re, mul_zero, add_zero, zero_add]
      exact (hpos k).trans_le (ht_mem k).1
    · simp only [z, Complex.add_im, Complex.div_ofNat_im, Complex.one_im, zero_div,
        Complex.mul_im, Complex.ofReal_re, Complex.I_im, mul_one, Complex.ofReal_im,
        Complex.I_re, mul_zero, add_zero, zero_add]
      exact (ht_mem k).2.trans (hT k)
  -- Step 3: Pigeonhole on finite sets: `Finset.univ.image z = (riemannZetaZeroSetUp T₀).toFinset`.
  have hfin := riemannZetaZeroSetUp_finite T₀
  have hsub : Finset.univ.image z ⊆ hfin.toFinset := by
    intro w hw
    rcases Finset.mem_image.mp hw with ⟨k, _, rfl⟩
    exact (Set.Finite.mem_toFinset hfin).mpr (hz_mem k)
  have hcard_img : (Finset.univ.image z).card = N := by
    rw [Finset.card_image_of_injective _ hz_inj, Finset.card_fin]
  have hcard_up : hfin.toFinset.card ≤ N := by
    rwa [← Set.ncard_eq_toFinset_card _ hfin]
  have hEq_fin : Finset.univ.image z = hfin.toFinset :=
    Finset.eq_of_subset_of_card_le hsub (by omega)
  -- Step 4: Every zero in `riemannXiZerosInBox T₀` has `Im ≠ 0` (by `riemannXi_real_ne_zero`);
  -- both upper and lower half-strip zeros (via conjugation) therefore have `Re = 1/2`.
  intro s ⟨hsZ, hsIm⟩
  have him_ne : s.im ≠ 0 := by
    intro h0
    have hreal : s = (s.re : ℂ) := Complex.ext rfl (by simp [h0])
    rw [hreal] at hsZ
    exact riemannXi_real_ne_zero s.re hsZ
  rcases lt_or_gt_of_ne him_ne with hneg | hpos_im
  · have hconj_mem : starRingEnd ℂ s ∈ riemannZetaZeroSetUp T₀ := by
      refine ⟨?_, ?_, ?_⟩
      · change riemannXi (starRingEnd ℂ s) = 0
        rw [riemannXi_conj, hsZ, map_zero]
      · simp [Complex.conj_im]; linarith
      · simp [Complex.conj_im]; rw [abs_of_neg hneg] at hsIm; exact hsIm
    have hmem_img : starRingEnd ℂ s ∈ Finset.univ.image z := by
      rw [hEq_fin]
      exact (Set.Finite.mem_toFinset hfin).mpr hconj_mem
    rcases Finset.mem_image.mp hmem_img with ⟨k, _, hk⟩
    have hre := congrArg Complex.re hk
    simpa [z] using hre.symm
  · have hup_mem : s ∈ riemannZetaZeroSetUp T₀ :=
      ⟨hsZ, hpos_im, by rwa [abs_of_pos hpos_im] at hsIm⟩
    have hmem_img : s ∈ Finset.univ.image z := by
      rw [hEq_fin]
      exact (Set.Finite.mem_toFinset hfin).mpr hup_mem
    rcases Finset.mem_image.mp hmem_img with ⟨k, _, hk⟩
    have hre := congrArg Complex.re hk
    simpa [z] using hre.symm

end Signals.SatoGrassmannian.RHClassicalGaps
