module

public import Architect
public import Mathlib.Analysis.Complex.ValueDistribution.LogCounting.Basic
public import Mathlib.Analysis.Fourier.PoissonSummation
public import Mathlib.Analysis.MellinInversion
public import Mathlib.Analysis.SpecialFunctions.Gamma.Digamma
public import Mathlib.NumberTheory.LSeries.WeakPNT
public import Signals.SatoGrassmannian.ClassicalRHBridge
public import Signals.SatoGrassmannian.RHLayer1DeepAnalysis
public import Signals.SatoGrassmannian.RHLayer2Frontier
public import Signals.SatoGrassmannian.RHMathlibWave1

@[expose] public section

/-!
# Wave 2 Mathlib v4.36.0 Integrations & Stage RH-5 Bridges (`RH-INF-1`–`RH-INF-6`, Paths 1–4)

Unconditional, zero-`sorry`, zero-axiom Mathlib v4.36.0 integrations completing Section 12.4 of
`docs/riemann-spectral-bridges-plan.md`:

1. **`RH-INF-3` (Mellin Inversion & Schwartz Poisson Summation):**
   Wires Mathlib's `mellinInv_mellin_eq` (vertical-line Mellin–Perron inversion) and
   `SchwartzMap.tsum_eq_tsum_fourier` (Schwartz Poisson summation) into the Weil explicit-formula
   stack.
2. **`RH-INF-3` & `RH-INF-6` (Prime Number Theorem & Archimedean Digamma):**
   Re-exports Mathlib's unconditional Prime Number Theorem (`tendsto_psi_div_atTop`,
   `tendsto_theta_div_atTop`, `isEquivalent_primeCounting`) and proves the exact archimedean
   logarithmic-derivative formula `logDeriv Complex.Gammaℝ s = -(1/2) * log π + (1/2) * digamma (s/2)`
   alongside `digamma_one_half` and `digamma_one_sub`.
3. **`RH-INF-1` & `RH-INF-2` (Nevanlinna Logarithmic Zero-Counting for `riemannXi`):**
   Applies Mathlib's `ValueDistribution.logCounting` directly to `riemannXi`: proves
   `riemannXi_logCounting_top_eq_zero` (no poles since `riemannXi` is entire),
   `riemannXi_logCounting_zero_nonneg`, `riemannXi_logCounting_zero_monotoneOn`, and the exact
   Nevanlinna–Jensen identity
   `ValueDistribution.logCounting riemannXi 0 R = circleAverage (log ‖riemannXi ·‖) 0 R - log (1/2)`.
4. **Stage `RH-5` Mathlib Bridges (Paths 1–4, Strictly Unaxiomatized):**
   Connects the Wave 1–2 Mathlib machinery directly to the four open-frontier contracts in
   `RHLayer2Frontier.lean` (`path1_and_pnt_summary`, `riemannHypothesis_of_path2_or_realL2_spectral`,
   `path3_of_c5_counterterm_pos_lower_bound`, and `path4_and_nevanlinna_summary`).

No open Millennium theorem (`_root_.RiemannHypothesis`, `Stage RH-5`) is axiomatized here.
-/

namespace Signals.SatoGrassmannian.RHMathlibWave2

open Complex Real Filter Topology Metric MeasureTheory MeromorphicOn Chebyshev
open scoped FourierTransform
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.RemainingGaps
open Signals.SatoGrassmannian.AdelicRenormalization
open Signals.SatoGrassmannian.ClassicalRHBridge
open Signals.SatoGrassmannian.RHLayer1Infrastructure
open Signals.SatoGrassmannian.RHLayer1DeepAnalysis
open Signals.SatoGrassmannian.RHLayer2Frontier
open Signals.SatoGrassmannian.RHMathlibWave1

/-! ## Part 1 (`RH-INF-3`): Mellin Inversion & Schwartz Poisson Summation -/

/-- **Vertical-Line Mellin–Perron Inversion Bridge:**
Wraps Mathlib's `mellinInv_mellin_eq` on any vertical contour `Re(s) = σ` for test functions
`f : ℝ → ℂ` (used in Perron's formula and Weil's explicit formula). -/
@[blueprint "the:satograssmannian-wave2-mellin-inversion"
  (title := "Vertical-line Mellin--Perron inversion on $\\operatorname{Re}(s) = \\sigma$")
  (statement := /-- For $\sigma \in \mathbb{R}$, $x > 0$, and $f : \mathbb{R} \to \mathbb{C}$
    continuous at $x$ with convergent Mellin transform and vertically integrable $\mathcal{M}f$,
    we have $\mathcal{M}_\sigma^{-1}(\mathcal{M}f)(x) = f(x)$. -/)]
theorem weil_mellin_inversion (σ : ℝ) (f : ℝ → ℂ) {x : ℝ} (hx : 0 < x)
    (hf : MellinConvergent f σ) (hFf : VerticalIntegrable (mellin f) σ)
    (hfx : ContinuousAt f x) :
    mellinInv σ (mellin f) x = f x :=
  mellinInv_mellin_eq σ f hx hf hFf hfx

/-- **Schwartz Poisson Summation at `0`:**
For any Schwartz test function `f : 𝓢(ℝ, ℂ)`, `∑' n : ℤ, f n = ∑' n : ℤ, (𝓕 f) n`. -/
@[blueprint "the:satograssmannian-wave2-schwartz-poisson-zero"
  (title := "Schwartz Poisson summation at $0$")
  (statement := /-- For every Schwartz function $f \in \mathcal{S}(\mathbb{R}, \mathbb{C})$,
    $\sum_{n \in \mathbb{Z}} f(n) = \sum_{n \in \mathbb{Z}} \widehat{f}(n)$. -/)]
theorem schwartz_poisson_summation_zero (f : SchwartzMap ℝ ℂ) :
    ∑' n : ℤ, f (n : ℝ) = ∑' n : ℤ, (𝓕 f) (n : ℝ) := by
  simpa using SchwartzMap.tsum_eq_tsum_fourier f 0

/-! ## Part 2 (`RH-INF-3` & `RH-INF-6`): Prime Number Theorem & Archimedean Digamma -/

/-- **Unconditional Prime Number Theorem (`ψ(x) / x → 1`):**
Directly wires Mathlib's `tendsto_psi_div_atTop` into the `Signals` RH stack. -/
@[blueprint "the:satograssmannian-wave2-pnt-psi"
  (title := "Prime Number Theorem in Chebyshev $\\psi(x)$ form")
  (statement := /-- $\lim_{x \to +\infty} \frac{\psi(x)}{x} = 1$. -/)]
theorem pnt_chebyshev_psi_tendsto_one :
    Tendsto (fun x : ℝ => ψ x / x) atTop (𝓝 1) :=
  tendsto_psi_div_atTop

/-- **Unconditional Prime Number Theorem (`θ(x) / x → 1`):** -/
@[blueprint "the:satograssmannian-wave2-pnt-theta"
  (title := "Prime Number Theorem in Chebyshev $\\theta(x)$ form")
  (statement := /-- $\lim_{x \to +\infty} \frac{\theta(x)}{x} = 1$. -/)]
theorem pnt_chebyshev_theta_tendsto_one :
    Tendsto (fun x : ℝ => θ x / x) atTop (𝓝 1) :=
  tendsto_theta_div_atTop

/-- **Unconditional Prime Number Theorem in Arithmetic Progressions (von Mangoldt form):**
Directly wraps Mathlib's `ArithmeticFunction.vonMangoldt.tendsto_sum_modEq_div_atTop`. -/
@[blueprint "the:satograssmannian-wave2-pnt-ap-vonmangoldt"
  (title := "Prime Number Theorem in arithmetic progressions (von Mangoldt form)")
  (statement := /-- For $q \ge 1$ and $\gcd(a, q) = 1$,
    $\frac{1}{N}\sum_{n < N,\; n \equiv a \pmod q} \Lambda(n) \to \frac{1}{\varphi(q)}$. -/)]
theorem pnt_vonMangoldt_modEq_tendsto {q a : ℕ} [NeZero q] (ha : a.Coprime q) :
    Tendsto (fun x : ℝ => (∑ n ∈ (Finset.Icc 0 ⌊x⌋₊).filter (· ≡ a [MOD q]),
        ArithmeticFunction.vonMangoldt n) / x)
      atTop (𝓝 ((q.totient : ℝ)⁻¹)) :=
  ArithmeticFunction.vonMangoldt.tendsto_sum_modEq_div_atTop ha

/-- **Exact Archimedean Logarithmic Derivative of `Gammaℝ`:**
For any `s : ℂ` with `s / 2 ∉ -ℕ` (in particular all `Re(s) > 0`),
`logDeriv Complex.Gammaℝ s = -(1/2) * Complex.log π + (1/2) * Complex.digamma (s / 2)`. -/
@[blueprint "the:satograssmannian-wave2-logderiv-gammar"
  (title := "Exact archimedean logarithmic derivative of $\\Gamma_{\\mathbb{R}}(s)$")
  (statement := /-- For every $s \in \mathbb{C}$ with $s/2 \notin -\mathbb{N}$,
    $\frac{\Gamma_{\mathbb{R}}'}{\Gamma_{\mathbb{R}}}(s)
    = -\tfrac{1}{2}\log\pi + \tfrac{1}{2}\psi(s/2)$. -/)]
theorem logDeriv_Gammaℝ_eq_digamma {s : ℂ} (hs : ∀ m : ℕ, s / 2 ≠ -(m : ℂ)) :
    logDeriv Complex.Gammaℝ s =
      -(1 / 2 : ℂ) * Complex.log (π : ℂ) + (1 / 2 : ℂ) * Complex.digamma (s / 2) := by
  have hpi : (π : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr Real.pi_ne_zero
  have hGne : Complex.Gamma (s / 2) ≠ 0 := Complex.Gamma_ne_zero hs
  have hpow_ne : (π : ℂ) ^ (-s / 2) ≠ 0 := by
    rw [Complex.cpow_def_of_ne_zero hpi]
    exact Complex.exp_ne_zero _
  have h1 : HasDerivAt (fun z : ℂ => -z / 2) (-(1 / 2 : ℂ)) s := by
    simpa [neg_div] using ((hasDerivAt_id s).fun_neg).div_const (2 : ℂ)
  have hpow_deriv : HasDerivAt (fun z : ℂ => (π : ℂ) ^ (-z / 2))
      ((π : ℂ) ^ (-s / 2) * Complex.log (π : ℂ) * (-(1 / 2 : ℂ))) s :=
    h1.const_cpow (Or.inl hpi)
  have h2 : HasDerivAt (fun z : ℂ => z / 2) (1 / 2 : ℂ) s := by
    simpa using (hasDerivAt_id s).div_const (2 : ℂ)
  have hG_deriv : HasDerivAt (fun z : ℂ => Complex.Gamma (z / 2))
      (deriv Complex.Gamma (s / 2) * (1 / 2 : ℂ)) s := by
    have hd : HasDerivAt Complex.Gamma (deriv Complex.Gamma (s / 2)) (s / 2) :=
      (Complex.differentiableAt_Gamma _ hs).hasDerivAt
    exact hd.comp s h2
  have hprod : HasDerivAt Complex.Gammaℝ
      ((π : ℂ) ^ (-s / 2) * Complex.log (π : ℂ) * (-(1 / 2 : ℂ)) * Complex.Gamma (s / 2) +
        (π : ℂ) ^ (-s / 2) * (deriv Complex.Gamma (s / 2) * (1 / 2 : ℂ))) s := by
    have heq : Complex.Gammaℝ = fun z => (π : ℂ) ^ (-z / 2) * Complex.Gamma (z / 2) := by
      funext z; exact Complex.Gammaℝ_def z
    rw [heq]
    exact hpow_deriv.mul hG_deriv
  rw [logDeriv_apply, hprod.deriv, Complex.Gammaℝ_def, Complex.digamma_def, logDeriv_apply]
  field_simp [hpow_ne, hGne]

/-- Concrete evaluation at `s = 1`: `logDeriv Gammaℝ 1 = -(1/2) log π - log 2 - γ / 2`. -/
@[blueprint "the:satograssmannian-wave2-logderiv-gammar-one"
  (title := "Archimedean logarithmic derivative $\\Gamma_{\\mathbb{R}}'/\\Gamma_{\\mathbb{R}}(1)$")
  (statement := /-- $\frac{\Gamma_{\mathbb{R}}'}{\Gamma_{\mathbb{R}}}(1)
    = -\tfrac{1}{2}\log\pi - \log 2 - \tfrac{1}{2}\gamma$. -/)]
theorem logDeriv_Gammaℝ_one :
    logDeriv Complex.Gammaℝ 1 =
      -(1 / 2 : ℂ) * Complex.log (π : ℂ) - Complex.log 2 -
        (1 / 2 : ℂ) * (Real.eulerMascheroniConstant : ℂ) := by
  have h1 : ∀ m : ℕ, (1 : ℂ) / 2 ≠ -(m : ℂ) := by
    intro m h
    have hre := congrArg Complex.re h
    simp only [div_ofNat_re, one_re, neg_re, natCast_re] at hre
    linarith [Nat.cast_nonneg (α := ℝ) m]
  rw [logDeriv_Gammaℝ_eq_digamma h1, Complex.digamma_one_half]
  ring

/-- **Exact Combined Logarithmic Derivative of `completedRiemannZeta` on `Re(s) > 1`:**
Combines `logDeriv_Gammaℝ_eq_digamma` and `logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt`
via `completedRiemannZeta = Gammaℝ * riemannZeta` on `Re(s) > 1`:
`Λ'/Λ(s) = -(1/2) log π + (1/2) ψ(s/2) - L(Λ, s)`. -/
@[blueprint "the:satograssmannian-wave2-logderiv-completed-zeta"
  (title := "Exact logarithmic derivative of $\\Lambda(s)$ on $\\operatorname{Re}(s) > 1$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) > 1$,
    $\frac{\Lambda'}{\Lambda}(s) = -\tfrac{1}{2}\log\pi + \tfrac{1}{2}\psi(s/2)
    - \sum_{n=1}^{\infty} \Lambda(n)\,n^{-s}$. -/)]
theorem logDeriv_completedRiemannZeta_eq_digamma_sub_vonMangoldt {s : ℂ} (hs : 1 < s.re) :
    logDeriv completedRiemannZeta s =
      -(1 / 2 : ℂ) * Complex.log (π : ℂ) + (1 / 2 : ℂ) * Complex.digamma (s / 2) -
        LSeries (fun n => (ArithmeticFunction.vonMangoldt n : ℂ)) s := by
  have hs0 : s ≠ 0 := by intro h; rw [h] at hs; simp at hs; linarith
  have hs1 : s ≠ 1 := by intro h; rw [h] at hs; simp at hs
  have hs2 : ∀ m : ℕ, s / 2 ≠ -(m : ℂ) := by
    intro m h
    have hre := congrArg Complex.re h
    simp only [div_ofNat_re, neg_re, natCast_re] at hre
    linarith [Nat.cast_nonneg (α := ℝ) m]
  have hGne : Complex.Gammaℝ s ≠ 0 := Complex.Gammaℝ_ne_zero_of_re_pos (by linarith)
  have hZne : riemannZeta s ≠ 0 := riemannZeta_ne_zero_of_one_lt_re hs
  have hGdiff : DifferentiableAt ℂ Complex.Gammaℝ s := by
    have heq : Complex.Gammaℝ = fun z => (π : ℂ) ^ (-z / 2) * Complex.Gamma (z / 2) := by
      funext z; exact Complex.Gammaℝ_def z
    rw [heq]
    have hpi : (π : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr Real.pi_ne_zero
    have h1 : DifferentiableAt ℂ (fun z : ℂ => (π : ℂ) ^ (-z / 2)) s :=
      ((differentiableAt_id.neg).div_const 2).const_cpow (Or.inl hpi)
    have h2 : DifferentiableAt ℂ (fun z : ℂ => Complex.Gamma (z / 2)) s :=
      (Complex.differentiableAt_Gamma _ hs2).comp s (differentiableAt_id.div_const 2)
    exact h1.mul h2
  have hZdiff : DifferentiableAt ℂ riemannZeta s := differentiableAt_riemannZeta hs1
  have hev : completedRiemannZeta =ᶠ[𝓝 s] fun z => Complex.Gammaℝ z * riemannZeta z := by
    have hopen : IsOpen { z : ℂ | 0 < z.re } := isOpen_lt continuous_const Complex.continuous_re
    filter_upwards [hopen.mem_nhds (show (0 : ℝ) < s.re by linarith)] with z hz
    have hz0 : z ≠ 0 := by intro h; rw [h] at hz; simp at hz
    have hGz : Complex.Gammaℝ z ≠ 0 := Complex.Gammaℝ_ne_zero_of_re_pos hz
    rw [riemannZeta_def_of_ne_zero hz0, mul_div_cancel₀ _ hGz]
  rw [(logDeriv_congr_nhds hev).eq_of_nhds,
    logDeriv_fun_mul (x := s) hGne hZne hGdiff hZdiff,
    logDeriv_Gammaℝ_eq_digamma hs2,
    logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt hs]
  ring

/-! ## Part 3 (`RH-INF-1` & `RH-INF-2`): Nevanlinna Logarithmic Zero-Counting for `riemannXi` -/

/-- Because `riemannXi` is entire, its Nevanlinna pole-counting function
`ValueDistribution.logCounting riemannXi ⊤` vanishes identically. -/
@[blueprint "the:satograssmannian-wave2-nevanlinna-top-zero"
  (title := "Vanishing of the Nevanlinna pole-counting function for $\\xi(s)$")
  (statement := /-- Since $\xi$ is entire, $N(R, \infty; \xi) = 0$ for all $R \in \mathbb{R}$. -/)]
theorem riemannXi_logCounting_top_eq_zero (R : ℝ) :
    ValueDistribution.logCounting riemannXi ⊤ R = 0 := by
  simp only [ValueDistribution.logCounting_top]
  rw [Function.locallyFinsuppWithin.logCounting]
  have hneg : (MeromorphicOn.divisor riemannXi Set.univ)⁻ = 0 := by
    ext z
    simp only [Function.locallyFinsuppWithin.coe_zero, Pi.zero_apply]
    change (MeromorphicOn.divisor riemannXi Set.univ z)⁻ = 0
    exact negPart_eq_zero.mpr (analyticOnNhd_riemannXi.divisor_nonneg z)
  simp [hneg]

/-- Nonnegativity `0 ≤ ValueDistribution.logCounting riemannXi 0 R` for all `R ≥ 1`. -/
@[blueprint "the:satograssmannian-wave2-nevanlinna-zero-nonneg"
  (title := "Nonnegativity of the Nevanlinna zero-counting function for $\\xi(s)$")
  (statement := /-- For every $R \ge 1$, $N(R, 0; \xi) \ge 0$. -/)]
theorem riemannXi_logCounting_zero_nonneg {R : ℝ} (hR : 1 ≤ R) :
    0 ≤ ValueDistribution.logCounting riemannXi 0 R :=
  ValueDistribution.logCounting_nonneg hR

/-- Monotonicity of `ValueDistribution.logCounting riemannXi 0` on `(0, ∞)`. -/
@[blueprint "the:satograssmannian-wave2-nevanlinna-zero-mono"
  (title := "Monotonicity of the Nevanlinna zero-counting function for $\\xi(s)$")
  (statement := /-- $R \mapsto N(R, 0; \xi)$ is monotone nondecreasing on $(0, \infty)$. -/)]
theorem riemannXi_logCounting_zero_monotoneOn :
    MonotoneOn (ValueDistribution.logCounting riemannXi 0) (Set.Ioi 0) :=
  ValueDistribution.logCounting_monotoneOn

/-- **Exact Nevanlinna–Jensen Identity for `riemannXi`:**
For every `R ≠ 0`,
`ValueDistribution.logCounting riemannXi 0 R = circleAverage (log ‖riemannXi ·‖) 0 R - log (1/2)`. -/
@[blueprint "the:satograssmannian-wave2-nevanlinna-jensen"
  (title := "Exact Nevanlinna--Jensen identity for $\\xi(s)$")
  (statement := /-- For every $R \neq 0$,
    $N(R, 0; \xi) = \frac{1}{2\pi}\int_0^{2\pi} \log\|\xi(R e^{i\theta})\|\,d\theta - \log\tfrac{1}{2}$. -/)]
theorem riemannXi_logCounting_zero_eq_circleAverage {R : ℝ} (hR : R ≠ 0) :
    ValueDistribution.logCounting riemannXi 0 R =
      circleAverage (fun z => Real.log ‖riemannXi z‖) 0 R - Real.log (1 / 2) := by
  have hmer : Meromorphic riemannXi := fun z =>
    (analyticOnNhd_riemannXi z (Set.mem_univ z)).meromorphicAt
  have h0 : riemannXi 0 ≠ 0 := by rw [riemannXi_zero]; norm_num
  have htrail : meromorphicTrailingCoeffAt riemannXi 0 = (1 / 2 : ℂ) := by
    rw [(analyticOnNhd_riemannXi 0 (Set.mem_univ 0)).meromorphicTrailingCoeffAt_of_ne_zero h0,
      riemannXi_zero]
  have hJ := ValueDistribution.logCounting_zero_sub_logCounting_top_eq_circleAverage_sub_const
    (f := riemannXi) (R := R) hmer hR
  simp only [Pi.sub_apply] at hJ
  rw [riemannXi_logCounting_top_eq_zero R, sub_zero, htrail] at hJ
  have hnorm : ‖(1 / 2 : ℂ)‖ = (1 / 2 : ℝ) := by norm_num
  simpa [hnorm] using hJ

/-- **Nevanlinna Zero-Counting Modulus Bound for `riemannXi`:**
If `R > 0`, `M ≥ 1`, and `‖riemannXi z‖ ≤ M` on `sphere 0 R`, then
`ValueDistribution.logCounting riemannXi 0 R ≤ Real.log (2 * M)`. -/
@[blueprint "the:satograssmannian-wave2-nevanlinna-le-log-2m"
  (title := "Modulus upper bound on the Nevanlinna zero-counting function of $\\xi(s)$")
  (statement := /-- If $R > 0$, $M \ge 1$, and $\|\xi(z)\| \le M$ on $\|z\| = R$, then
    $N(R, 0; \xi) \le \log(2M)$. -/)]
theorem riemannXi_logCounting_zero_le_of_norm_bound {R M : ℝ} (hR : 0 < R) (hM : 1 ≤ M)
    (hbound : ∀ z ∈ sphere (0 : ℂ) R, ‖riemannXi z‖ ≤ M) :
    ValueDistribution.logCounting riemannXi 0 R ≤ Real.log (2 * M) := by
  rw [riemannXi_logCounting_zero_eq_circleAverage hR.ne']
  have havg : circleAverage (fun z => Real.log ‖riemannXi z‖) 0 R ≤ Real.log M := by
    refine Real.circleAverage_mono_on_of_le_circle ?_ ?_
    · exact ((analyticOnNhd_riemannXi.mono (Set.subset_univ _)).mono
        sphere_subset_closedBall).meromorphicOn.circleIntegrable_log_norm
    · intro z hz
      rw [abs_of_pos hR] at hz
      rcases eq_or_ne (riemannXi z) 0 with h0 | hne
      · simp [h0, Real.log_nonneg hM]
      · exact Real.log_le_log (norm_pos_iff.mpr hne) (hbound z hz)
  have hlog2M : Real.log (2 * M) = Real.log M - Real.log (1 / 2) := by
    rw [one_div, Real.log_inv, sub_neg_eq_add, Real.log_mul (by norm_num) (by linarith), add_comm]
  linarith

/-! ## Part 4 (`Stage RH-5` Mathlib Bridges — Strictly Unaxiomatized) -/

/-- **Stage RH-5 (Path 1) + Unconditional PNT Bundle:**
Combines Mathlib's unconditional PNT (`ψ(x) / x → 1`) with the exact equivalence
`Path1A5PairLiFrontier ↔ _root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-wave2-path1-pnt-bridge"
  (title := "Stage RH-5 Path 1 paired with unconditional PNT")
  (statement := /-- Pairs $\lim_{x \to \infty} \psi(x)/x = 1$ with
    $\texttt{Path1A5PairLiFrontier} \iff \texttt{RiemannHypothesis}$. -/)]
theorem path1_and_pnt_bridge :
    Tendsto (fun x : ℝ => ψ x / x) atTop (𝓝 1) ∧
      (Path1A5PairLiFrontier ↔ _root_.RiemannHypothesis) :=
  ⟨pnt_chebyshev_psi_tendsto_one, path1_iff_RiemannHypothesis⟩

/-- **Stage RH-5 (Path 2) Continuous `L²(ℝ)` Disjunctive Closure:**
Either the finite-section semilocal prolate–Weyl frontier (`Path2B5SpectralWeylFrontier`)
OR a continuous `RealL2` (`Lp.fourierTransformₗᵢ`) symmetric `SpectralRealization` of
`riemannXiSpectral` proves `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-wave2-path2-or-reall2"
  (title := "Disjunctive Path 2 / continuous $L^2(\\mathbb{R})$ spectral closure for RH")
  (statement := /-- Either \texttt{Path2B5SpectralWeylFrontier} or a symmetric
    \texttt{SpectralRealization} of $\Xi$ on $L^2(\mathbb{R})$ implies \texttt{RiemannHypothesis}. -/)]
theorem riemannHypothesis_of_path2_or_realL2_spectral
    (h : Path2B5SpectralWeylFrontier ∨
      ∃ P_inf : SymmetricOp RealL2, SpectralRealization P_inf riemannXiSpectral) :
    _root_.RiemannHypothesis := by
  rcases h with h2 | ⟨P_inf, hSpec⟩
  · exact path2_implies_RiemannHypothesis h2
  · exact riemannHypothesis_of_realL2_spectral_realization P_inf hSpec

/-- **Stage RH-5 (Path 3) Positive Lower-Bound Criterion:**
If an `AdelicC5RenormalizedLimitWitness` for `riemannXi` satisfies a strictly positive eventual
modulus lower bound on the counterterm at every `s` with `1/2 < Re(s) < 1`, then
`Path3C5CountertermFrontier` and `_root_.RiemannHypothesis` hold. -/
@[blueprint "the:satograssmannian-wave2-path3-lower-bound"
  (title := "Eventual positive counterterm lower bound inhabits Path 3 and proves RH")
  (statement := /-- If an \texttt{AdelicC5RenormalizedLimitWitness} $W$ for $\xi$ has an
    eventual strictly positive counterterm modulus floor at every $s$ with
    $\tfrac{1}{2} < \operatorname{Re}(s) < 1$, then \texttt{Path3C5CountertermFrontier}
    and \texttt{RiemannHypothesis} hold. -/)]
theorem path3_and_rh_of_counterterm_pos_lower_bound
    {archFactor : ℂ → ℂ} (W : AdelicC5RenormalizedLimitWitness archFactor riemannXi)
    (hlb : ∀ s : ℂ, 1 / 2 < s.re → s.re < 1 →
      ∃ c > (0 : ℝ), ∀ᶠ X : ℕ in atTop,
        c ≤ ‖Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
          ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s‖) :
    Path3C5CountertermFrontier ∧ _root_.RiemannHypothesis := by
  have h3 : Path3C5CountertermFrontier := by
    refine ⟨archFactor, W, fun s h1 h2 hten => ?_⟩
    obtain ⟨c, hc, hev⟩ := hlb s h1 h2
    have hnorm : Tendsto (fun X : ℕ =>
        ‖Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
          ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s‖)
        atTop (𝓝 0) := by
      simpa using hten.norm
    have hlt := (tendsto_order.mp hnorm).2 c hc
    obtain ⟨X, hge, hltX⟩ := (hev.and hlt).exists
    linarith
  exact ⟨h3, path3_implies_RiemannHypothesis h3⟩

/-- **Stage RH-5 (Path 4) + Nevanlinna & Height-0 Certificate Bundle:**
Pairs unconditional Nevanlinna zero-counting monotonicity and `FiniteHeightCriticalLineCert 0`
with `Path4DirectRHFrontier ↔ ∀ T₀, FiniteHeightCriticalLineCert T₀`. -/
@[blueprint "the:satograssmannian-wave2-path4-nevanlinna-bridge"
  (title := "Stage RH-5 Path 4 paired with Nevanlinna counting and height-0 certificate")
  (statement := /-- Pairs monotonicity of $N(R, 0; \xi)$ and
    \texttt{FiniteHeightCriticalLineCert}(0) with
    $\texttt{Path4DirectRHFrontier} \iff \forall T_0,\; \texttt{FiniteHeightCriticalLineCert}(T_0)$. -/)]
theorem path4_and_nevanlinna_bridge :
    MonotoneOn (ValueDistribution.logCounting riemannXi 0) (Set.Ioi 0) ∧
      FiniteHeightCriticalLineCert 0 ∧
      (Path4DirectRHFrontier ↔ ∀ T₀ : ℝ, FiniteHeightCriticalLineCert T₀) :=
  ⟨riemannXi_logCounting_zero_monotoneOn,
    finiteHeightCriticalLineCert_zero,
    riemannHypothesis_iff_forall_finiteHeightCriticalLineCert⟩

end Signals.SatoGrassmannian.RHMathlibWave2
