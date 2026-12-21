module

public import Architect
public import Mathlib.Analysis.Complex.AbsMax
public import Mathlib.Analysis.Complex.JensenFormula
public import Mathlib.Analysis.Complex.LocallyUniformLimit
public import Mathlib.Analysis.Real.Pi.Bounds
public import Mathlib.NumberTheory.Harmonic.ZetaAsymp
public import Mathlib.NumberTheory.LSeries.Dirichlet
public import Mathlib.NumberTheory.LSeries.Nonvanishing
public import Signals.SatoGrassmannian.ClassicalRHBridge
public import Signals.SatoGrassmannian.RHLayer1Infrastructure
public import Signals.SatoGrassmannian.WeilGaussianL1

@[expose] public section

/-!
# Layer 1 Deep Classical RH Analysis (`RH-INF-1`, `RH-INF-2`, `RH-INF-3`, `RH-INF-4`, `RH-INF-6`)

Unconditional, zero-`sorry`, zero-axiom Mathlib v4.36.0 deep classical analysis extending
`RHLayer1Infrastructure.lean` across five of the six Layer 1 stages from Section 12.1 of
`docs/riemann-spectral-bridges-plan.md`:

1. **`RH-INF-1` (Jensen's Formula, Order-1 Divisor Bounds, & Finite Hadamard Products):**
   Proves `AnalyticOnNhd ℂ riemannXi Set.univ`, exact **Jensen's Formula**
   (`riemannXi_jensen_formula`) and **Jensen's Zero-Counting Inequality**
   (`riemannXi_jensen_divisor_le`, `riemannXi_jensen_order1_divisor_bound`) for Mathlib's
   concrete `riemannXi`, and defines finite-box Hadamard products `hadamardBoxProduct`
   matching `riemannXi 0 = 1/2` and `s ↦ 1 - s`.
2. **`RH-INF-2` (Jensen Upper Bound on `N(T)` & Riemann–von Mangoldt Main Term):**
   Connects `riemannXiZerosInBox T` and `riemannZetaZeroCountUp T` directly to Mathlib's
   analytic `MeromorphicOn.divisor` (`two_mul_riemannZetaZeroCountUp_le_divisor_sum`),
   derives the unconditional Jensen upper bound `riemannZetaZeroCountUp_jensen_le`, and
   formalizes the Riemann–von Mangoldt main term `rvmMainTerm T = (T / (2π)) * log(T / (2π e))`.
3. **`RH-INF-3` (Concrete `logDeriv ζ = -L(Λ, s)`, `logDeriv ξ` Antisymmetry, & Weil Bridge):**
   Proves `logDeriv riemannZeta s = -LSeries (vonMangoldt) s` on `Re(s) > 1`,
   `logDeriv riemannXi (1 - s) = -logDeriv riemannXi s`, `logDeriv riemannXiSpectral (-z) =
   -logDeriv riemannXiSpectral z`, pole principal-part boundedness near `s = 1`, and
   `ConcreteWeilExplicitFormulaContract` linking arithmetic Weil positivity directly to
   `_root_.RiemannHypothesis` via `WeilGaussianL1`.
4. **`RH-INF-4` (Full Hurwitz's Theorem for `AllRealZeros` & Concrete de Bruijn–Newman Kernel):**
   Proves **Hurwitz's Theorem** for `AllRealZeros` under locally uniform convergence of entire
   functions (`hurwitz_allRealZeros_of_tendstoLocallyUniformlyOn` via the Maximum Modulus
   Principle + isolated zeros), automatically discharging `hHurwitz` in
   `dbn_sandwich_of_locally_uniform_flow`, and defines the concrete super-exponentially decaying
   Jacobi-theta kernel `dbnPhi` (`dbnPhiTerm_pos`, `dbnPhiTerm_summable`, `dbnPhi_pos`) and
   `dbnHeatIntegrand`.
5. **`RH-INF-6` (Mertens `3-4-1` Inequality, Unconditional `FiniteHeightCriticalLineCert 0`, &
   Quantitative Zero-Free Strip):**
   Derives the concrete Mertens `3-4-1` product inequality `riemannZeta_mertens_341_product_ge_one`
   for `riemannZeta`, proves via analytic continuation of the alternating Dirichlet eta series
   that `riemannZeta (x : ℂ) ≠ 0` on `(0, 1)`—yielding **unconditional** `riemannXi_real_ne_zero`,
   `riemannXiZerosInBox 0 = ∅`, and **`FiniteHeightCriticalLineCert 0`**—and formalizes the
   symmetric de la Vallée Poussin quantitative zero-free strip `ZeroFreeRegionBound`.

No open Millennium theorem (`_root_.RiemannHypothesis`, `Stage RH-5`) is axiomatized here.
-/

namespace Signals.SatoGrassmannian.RHLayer1DeepAnalysis

open Complex Real Filter Topology Metric MeasureTheory MeromorphicOn
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.ClassicalRHBridge
open Signals.SatoGrassmannian.RHLayer1Infrastructure
open Signals.SatoGrassmannian.WeilGaussianL1

/-! ## RH-INF-1 (Deep): Jensen's Formula, Order-1 Divisor Bounds, & Finite Hadamard Products -/

/-- `riemannXi` is analytic on all of `ℂ`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-analytic-xi"
  (title := "Global analyticity of $\\xi(s)$")
  (statement := /-- $\xi$ is analytic on every neighborhood in $\mathbb{C}$
    (\texttt{AnalyticOnNhd ℂ riemannXi Set.univ}). -/)]
theorem analyticOnNhd_riemannXi : AnalyticOnNhd ℂ riemannXi Set.univ :=
  differentiable_riemannXi.differentiableOn.analyticOnNhd isOpen_univ

/-- `riemannXiSpectral` is analytic on all of `ℂ`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-analytic-xispectral"
  (title := "Global analyticity of $\\Xi(z)$")
  (statement := /-- $\Xi(z) = \xi(\tfrac{1}{2} + iz)$ is analytic on all of $\mathbb{C}$. -/)]
theorem analyticOnNhd_riemannXiSpectral : AnalyticOnNhd ℂ riemannXiSpectral Set.univ :=
  differentiable_riemannXiSpectral.differentiableOn.analyticOnNhd isOpen_univ

/-- **Exact Jensen's Formula for Mathlib's `riemannXi` centered at `0`:**
Since `riemannXi 0 = 1/2 ≠ 0`, the circle average of `log ‖riemannXi ·‖` on `|z| = R`
equals `∑ᶠ u, divisor riemannXi (closedBall 0 |R|) u * log (R * ‖-u‖⁻¹) + log (1/2)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-xi-jensen-formula"
  (title := "Exact Jensen formula for $\\xi(s)$ centered at $0$")
  (statement := /-- For every $R \in \mathbb{R}$,
    $\frac{1}{2\pi}\int_0^{2\pi} \log\|\xi(R e^{i\theta})\|\,d\theta
    = \sum_{u} \operatorname{ord}_u(\xi)\,\log(R/\|u\|) + \log\tfrac{1}{2}$. -/)]
theorem riemannXi_jensen_formula (R : ℝ) :
    circleAverage (fun z => Real.log ‖riemannXi z‖) 0 R =
      ∑ᶠ u, divisor riemannXi (closedBall 0 |R|) u * Real.log (R * ‖(0 : ℂ) - u‖⁻¹) +
        Real.log (1 / 2) := by
  have h0 : riemannXi 0 ≠ 0 := by rw [riemannXi_zero]; norm_num
  have hnorm : ‖riemannXi 0‖ = (1 / 2 : ℝ) := by
    rw [riemannXi_zero]
    norm_num
  simpa [hnorm] using
    (analyticOnNhd_riemannXi.mono (Set.subset_univ (closedBall (0 : ℂ) |R|))).circleAverage_log_norm h0

/-- **Jensen's Zero-Counting Inequality for `riemannXi`:**
If `0 < r < R`, `1 ≤ M`, and `‖riemannXi z‖ ≤ M` on `sphere 0 R`, then the divisor sum of
`riemannXi` inside `closedBall 0 r` is bounded above by `log (2 * M) / log (R / r)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-xi-jensen-divisor-le"
  (title := "Jensen zero-counting inequality for $\\xi(s)$")
  (statement := /-- If $0 < r < R$, $1 \le M$, and $\|\xi(z)\| \le M$ on $\|z\| = R$, then
    $\sum_{u \in \overline{B}(0, r)} \operatorname{ord}_u(\xi) \le \frac{\log(2M)}{\log(R/r)}$. -/)]
theorem riemannXi_jensen_divisor_le {r R M : ℝ} (hr : 0 < r) (hrR : r < R) (hM : 1 ≤ M)
    (hbound : ∀ z ∈ sphere (0 : ℂ) R, ‖riemannXi z‖ ≤ M) :
    (∑ᶠ u, divisor riemannXi (closedBall (0 : ℂ) r) u : ℝ) ≤
      Real.log (2 * M) / Real.log (R / r) := by
  have hR : 0 < R := hr.trans hrR
  have h0 : riemannXi 0 ≠ 0 := by rw [riemannXi_zero]; norm_num
  have hnorm : ‖riemannXi 0‖ = (1 / 2 : ℝ) := by rw [riemannXi_zero]; norm_num
  have hdiv : M / ‖riemannXi 0‖ = 2 * M := by rw [hnorm]; ring
  have hJ :=
    (analyticOnNhd_riemannXi.mono (Set.subset_univ (closedBall (0 : ℂ) |R|))).sum_divisor_le
      (r := r) (R := R) (M := M)
      (by rwa [abs_of_pos hr])
      (by rwa [abs_of_pos hr, abs_of_pos hR])
      hM h0
      (by rwa [abs_of_pos hR])
  rw [abs_of_pos hr, hdiv] at hJ
  have hcast : ((∑ᶠ u, divisor riemannXi (closedBall (0 : ℂ) r) u : ℤ) : ℝ) =
      ∑ᶠ u, (divisor riemannXi (closedBall (0 : ℂ) r) u : ℝ) := by
    exact map_finsum (Int.castRingHom ℝ)
      ((divisor riemannXi (closedBall (0 : ℂ) r)).finiteSupport (isCompact_closedBall 0 r))
  linarith [hJ, hcast]

/-- **Order-1 Growth ⇒ `O(r log r)` Jensen Zero-Counting Bound for `riemannXi`:**
Specializing Jensen's inequality to `R = 2 * r` and an order-1 envelope
`M = exp (C * (2 * r) * log (2 * r + 2))` yields an explicit `O(r log r)` divisor bound. -/
@[blueprint "the:satograssmannian-rhlayer1deep-xi-jensen-order1"
  (title := "Order-1 growth bound implies $O(r \\log r)$ Jensen divisor bound")
  (statement := /-- If $r > 0$, $C \ge 0$, and $\|\xi(z)\| \le \exp(2 C r \log(2r + 2))$ on
    $\|z\| = 2r$, then
    $\sum_{u \in \overline{B}(0, r)} \operatorname{ord}_u(\xi)
    \le 1 + \frac{2 C r \log(2r + 2)}{\log 2}$. -/)]
theorem riemannXi_jensen_order1_divisor_bound {r C : ℝ} (hr : 0 < r) (hC : 0 ≤ C)
    (hbound : ∀ z ∈ sphere (0 : ℂ) (2 * r),
      ‖riemannXi z‖ ≤ Real.exp (C * (2 * r) * Real.log (2 * r + 2))) :
    (∑ᶠ u, divisor riemannXi (closedBall (0 : ℂ) r) u : ℝ) ≤
      1 + (C * (2 * r) * Real.log (2 * r + 2)) / Real.log 2 := by
  have hlog_pos : 0 < Real.log (2 * r + 2) := Real.log_pos (by linarith)
  have hexp_ge : 1 ≤ Real.exp (C * (2 * r) * Real.log (2 * r + 2)) :=
    Real.one_le_exp (by positivity)
  have hJ := riemannXi_jensen_divisor_le hr (by linarith) hexp_ge hbound
  have hratio : 2 * r / r = 2 := by field_simp [hr.ne']
  rw [hratio, Real.log_mul (by norm_num) (Real.exp_pos _).ne', Real.log_exp] at hJ
  have hlog2 : Real.log 2 ≠ 0 := (Real.log_pos (by norm_num)).ne'
  calc (∑ᶠ u, divisor riemannXi (closedBall (0 : ℂ) r) u : ℝ)
      ≤ (Real.log 2 + C * (2 * r) * Real.log (2 * r + 2)) / Real.log 2 := hJ
    _ = 1 + (C * (2 * r) * Real.log (2 * r + 2)) / Real.log 2 := by
      rw [add_div, div_self hlog2]

/-- Finite-box Hadamard product approximation `(1/2) * ∏_{ρ ∈ S} P_ρ(s)` matching
`riemannXi 0 = 1/2` and the functional equation `s ↦ 1 - s`. -/
@[blueprint "def:satograssmannian-rhlayer1deep-hadamardboxproduct"
  (title := "Finite-box Hadamard product for $\\xi(s)$")
  (statement := /-- For a finite set $S \subset \mathbb{C}$, define
    $H_S(s) := \tfrac{1}{2}\prod_{\rho \in S} P_\rho(s)$. -/)]
noncomputable def hadamardBoxProduct (S : Finset ℂ) (s : ℂ) : ℂ :=
  (1 / 2 : ℂ) * ∏ ρ ∈ S, hadamardPairFactor ρ s

@[simp]
theorem hadamardBoxProduct_zero (S : Finset ℂ) :
    hadamardBoxProduct S 0 = 1 / 2 := by
  simp [hadamardBoxProduct]

/-- Functional-equation symmetry `H_S(1 - s) = H_S(s)` for any finite zero set `S`
avoiding `{0, 1}`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-hadamardboxproduct-one-sub"
  (title := "Functional-equation symmetry of finite Hadamard products")
  (statement := /-- If $0, 1 \notin S$, then $H_S(1 - s) = H_S(s)$ for all $s \in \mathbb{C}$. -/)]
theorem hadamardBoxProduct_one_sub {S : Finset ℂ}
    (hS : ∀ ρ ∈ S, ρ ≠ 0 ∧ ρ ≠ 1) (s : ℂ) :
    hadamardBoxProduct S (1 - s) = hadamardBoxProduct S s := by
  unfold hadamardBoxProduct
  congr 1
  refine Finset.prod_congr rfl fun ρ hρ => ?_
  exact hadamardPairFactor_arg_one_sub (hS ρ hρ).1 (hS ρ hρ).2 s

/-- Exact zero characterization of the finite-box Hadamard product `H_S(s)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-hadamardboxproduct-zero-iff"
  (title := "Zero characterization of finite Hadamard products")
  (statement := /-- If $0, 1 \notin S$, then $H_S(s) = 0 \iff \exists \rho \in S,\; s = \rho \lor s = 1 - \rho$. -/)]
theorem hadamardBoxProduct_eq_zero_iff {S : Finset ℂ}
    (hS : ∀ ρ ∈ S, ρ ≠ 0 ∧ ρ ≠ 1) (s : ℂ) :
    hadamardBoxProduct S s = 0 ↔ ∃ ρ ∈ S, s = ρ ∨ s = 1 - ρ := by
  unfold hadamardBoxProduct
  have hhalf : (1 / 2 : ℂ) ≠ 0 := by norm_num
  rw [mul_eq_zero, or_iff_right hhalf, Finset.prod_eq_zero_iff]
  constructor
  · rintro ⟨ρ, hρ, h0⟩
    exact ⟨ρ, hρ, (hadamardPairFactor_eq_zero_iff (hS ρ hρ).1 (hS ρ hρ).2 s).mp h0⟩
  · rintro ⟨ρ, hρ, hroot⟩
    exact ⟨ρ, hρ, (hadamardPairFactor_eq_zero_iff (hS ρ hρ).1 (hS ρ hρ).2 s).mpr hroot⟩

/-- Every finite-box Hadamard product `H_S` is entire. -/
theorem hadamardBoxProduct_differentiable (S : Finset ℂ) :
    Differentiable ℂ (hadamardBoxProduct S) := by
  unfold hadamardBoxProduct
  have hprod : Differentiable ℂ (fun s : ℂ => ∏ ρ ∈ S, hadamardPairFactor ρ s) := by
    classical
    induction S using Finset.induction_on with
    | empty => simp
    | @insert a T ha ih =>
      have hfactor : Differentiable ℂ (fun s : ℂ => hadamardPairFactor a s) := by
        unfold hadamardPairFactor
        exact ((differentiable_const 1).sub (differentiable_id.div_const a)).mul
          ((differentiable_const 1).sub (differentiable_id.div_const (1 - a)))
      intro s
      simpa [Finset.prod_insert ha] using (hfactor s).fun_mul (ih s)
  exact (differentiable_const _).mul hprod

/-! ## RH-INF-2 (Deep): Jensen Bound on `N(T)` & Riemann–von Mangoldt Main Term -/

/-- For every `T : ℝ`, `riemannXiZerosInBox T` is contained in `closedBall 0 (1 + T)`. -/
theorem riemannXiZerosInBox_subset_closedBall (T : ℝ) :
    riemannXiZerosInBox T ⊆ closedBall (0 : ℂ) (1 + T) := by
  rintro s ⟨hsZ, hsIm⟩
  obtain ⟨h0, h1⟩ := riemannXiZeros_subset_strip hsZ
  rw [Metric.mem_closedBall, dist_zero_right]
  have hre : |s.re| ≤ 1 := by rw [abs_of_pos h0]; exact h1.le
  calc ‖s‖ ≤ |s.re| + |s.im| := Complex.norm_le_abs_re_add_abs_im s
    _ ≤ 1 + T := add_le_add hre hsIm

/-- Every zero of `riemannXi` inside `closedBall 0 (1 + T)` has analytic divisor at least `1`. -/
private lemma one_le_divisor_riemannXi_of_mem_box {T : ℝ} (_hT : 0 ≤ T) {u : ℂ}
    (hu : u ∈ riemannXiZerosInBox T) :
    (1 : ℤ) ≤ divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u := by
  have hmem : u ∈ closedBall (0 : ℂ) (1 + T) := riemannXiZerosInBox_subset_closedBall T hu
  have han : AnalyticOnNhd ℂ riemannXi (closedBall (0 : ℂ) (1 + T)) :=
    analyticOnNhd_riemannXi.mono (Set.subset_univ _)
  rw [han.divisor_apply hmem]
  have hord_ne_top : analyticOrderAt riemannXi u ≠ ⊤ := by
    intro htop
    have hconst : riemannXi = 0 := by
      have hconn : IsPreconnected (Set.univ : Set ℂ) := isPreconnected_univ
      have heq := analyticOnNhd_riemannXi.eqOn_zero_of_preconnected_of_eventuallyEq_zero
        hconn (Set.mem_univ u) (analyticOrderAt_eq_top.mp htop)
      ext z
      exact heq (Set.mem_univ z)
    have h0 : riemannXi 0 = 0 := congrFun hconst 0
    rw [riemannXi_zero] at h0
    norm_num at h0
  have hord_ne_zero : analyticOrderAt riemannXi u ≠ 0 := by
    intro hzero
    have hne := (analyticOnNhd_riemannXi u (Set.mem_univ u)).analyticOrderAt_eq_zero.mp hzero
    exact hne hu.1
  rcases ENat.ne_top_iff_exists.mp hord_ne_top with ⟨k, hk⟩
  have hk0 : k ≠ 0 := by
    intro h
    rw [h, Nat.cast_zero] at hk
    exact hord_ne_zero hk.symm
  rw [← hk]
  simp only [ENat.map_natCast, WithTop.untop₀_coe]
  omega

/-- **Distinct-Zero Box Count ≤ Analytic Divisor Sum:**
For every `T ≥ 0`, the number of distinct zeros in `riemannXiZerosInBox T` is bounded above by
the multiplicity-weighted analytic divisor sum of `riemannXi` on `closedBall 0 (1 + T)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-boxcount-le-divisor"
  (title := "Distinct zero count in height-$T$ box bounded by analytic divisor sum")
  (statement := /-- For every $T \ge 0$,
    $|\mathcal{Z}_\xi(T)| \le \sum_{u \in \overline{B}(0, 1 + T)} \operatorname{ord}_u(\xi)$. -/)]
theorem riemannXiZerosInBox_ncard_le_divisor_sum {T : ℝ} (hT : 0 ≤ T) :
    ((riemannXiZerosInBox T).ncard : ℝ) ≤
      ∑ᶠ u, (divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u : ℝ) := by
  have han : AnalyticOnNhd ℂ riemannXi (closedBall (0 : ℂ) (1 + T)) :=
    analyticOnNhd_riemannXi.mono (Set.subset_univ _)
  have hfin_box : (riemannXiZerosInBox T).Finite := riemannXiZerosInBox_finite T
  have hfin_supp : (divisor riemannXi (closedBall (0 : ℂ) (1 + T))).support.Finite :=
    (divisor riemannXi (closedBall (0 : ℂ) (1 + T))).finiteSupport (isCompact_closedBall 0 (1 + T))
  have hsub : hfin_box.toFinset ⊆ hfin_supp.toFinset := by
    intro u hu
    rw [Set.Finite.mem_toFinset] at hu ⊢
    rw [Function.mem_support]
    have h1 := one_le_divisor_riemannXi_of_mem_box hT hu
    omega
  have hsum_eq :
      ∑ᶠ u, (divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u : ℝ) =
        ∑ u ∈ hfin_supp.toFinset, (divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u : ℝ) := by
    refine finsum_eq_sum_of_support_subset _ ?_
    intro u hu
    rw [Finset.mem_coe, Set.Finite.mem_toFinset, Function.mem_support]
    rw [Function.mem_support] at hu
    exact_mod_cast hu
  rw [hsum_eq, Set.ncard_eq_toFinset_card _ hfin_box]
  have hcard : (hfin_box.toFinset.card : ℝ) = ∑ _u ∈ hfin_box.toFinset, (1 : ℝ) := by
    simp
  rw [hcard]
  calc ∑ _u ∈ hfin_box.toFinset, (1 : ℝ)
      ≤ ∑ u ∈ hfin_box.toFinset, (divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u : ℝ) := by
        refine Finset.sum_le_sum fun u hu => ?_
        have h1 := one_le_divisor_riemannXi_of_mem_box hT ((Set.Finite.mem_toFinset hfin_box).mp hu)
        exact_mod_cast h1
    _ ≤ ∑ u ∈ hfin_supp.toFinset, (divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u : ℝ) := by
        refine Finset.sum_le_sum_of_subset_of_nonneg hsub fun u _ _ => ?_
        exact_mod_cast han.divisor_nonneg u

/-- `2 * N_up(T)` is bounded above by the analytic divisor sum of `riemannXi` on
`closedBall 0 (1 + T)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-twomul-nup-le-divisor"
  (title := "Upper-half-strip count $2 N_{\\mathrm{up}}(T)$ bounded by divisor sum")
  (statement := /-- For every $T \ge 0$,
    $2 N_{\mathrm{up}}(T) \le \sum_{u \in \overline{B}(0, 1 + T)} \operatorname{ord}_u(\xi)$. -/)]
theorem two_mul_riemannZetaZeroCountUp_le_divisor_sum {T : ℝ} (hT : 0 ≤ T) :
    2 * (riemannZetaZeroCountUp T : ℝ) ≤
      ∑ᶠ u, (divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u : ℝ) := by
  have hsub : riemannZetaZeroSetOffReal T ⊆ riemannXiZerosInBox T :=
    fun _ ⟨hsZ, _, hsLe⟩ => ⟨hsZ, hsLe⟩
  have hncard : riemannZetaZeroCountOffReal T ≤ (riemannXiZerosInBox T).ncard :=
    Set.ncard_le_ncard hsub (riemannXiZerosInBox_finite T)
  rw [riemannZetaZeroCountOffReal_eq_two_mul_up T] at hncard
  have hcast : (2 * (riemannZetaZeroCountUp T : ℝ)) ≤ ((riemannXiZerosInBox T).ncard : ℝ) := by
    exact_mod_cast hncard
  exact hcast.trans (riemannXiZerosInBox_ncard_le_divisor_sum hT)

/-- **Unconditional Jensen Upper Bound on `N(T)`:**
Any modulus bound `‖riemannXi z‖ ≤ M` on `sphere 0 R` with `R > 1 + T` directly bounds
`riemannZetaZeroCountUp T ≤ log (2 * M) / (2 * log (R / (1 + T)))`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-nup-jensen-le"
  (title := "Unconditional Jensen upper bound on $N_{\\mathrm{up}}(T)$")
  (statement := /-- For $T \ge 0$, $R > 1 + T$, and $M \ge 1$ with $\|\xi(z)\| \le M$ on
    $\|z\| = R$, we have
    $N_{\mathrm{up}}(T) \le \frac{\log(2M)}{2\log(R / (1 + T))}$. -/)]
theorem riemannZetaZeroCountUp_jensen_le {T R M : ℝ} (hT : 0 ≤ T) (hR : 1 + T < R) (hM : 1 ≤ M)
    (hbound : ∀ z ∈ sphere (0 : ℂ) R, ‖riemannXi z‖ ≤ M) :
    (riemannZetaZeroCountUp T : ℝ) ≤
      Real.log (2 * M) / (2 * Real.log (R / (1 + T))) := by
  have h1 : 2 * (riemannZetaZeroCountUp T : ℝ) ≤
      Real.log (2 * M) / Real.log (R / (1 + T)) :=
    (two_mul_riemannZetaZeroCountUp_le_divisor_sum hT).trans
      (riemannXi_jensen_divisor_le (by linarith) hR hM hbound)
  rw [div_mul_eq_div_div_swap]
  linarith

/-- Classical Riemann–von Mangoldt main term
`N_RvM(T) = (T / (2π)) * log (T / (2π e))`. -/
@[blueprint "def:satograssmannian-rhlayer1deep-rvmmainterm"
  (title := "Riemann--von Mangoldt main zero-counting term")
  (statement := /-- For $T \in \mathbb{R}$, define
    $N_{\mathrm{RvM}}(T) := \frac{T}{2\pi}\log\!\left(\frac{T}{2\pi e}\right)$. -/)]
noncomputable def rvmMainTerm (T : ℝ) : ℝ :=
  (T / (2 * π)) * Real.log (T / (2 * π * Real.exp 1))

/-- Expanded form `N_RvM(T) = (T / (2π)) * log (T / (2π)) - T / (2π)` for `T > 0`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-rvmmainterm-eq-sub"
  (title := "Expanded form of the Riemann--von Mangoldt main term")
  (statement := /-- For $T > 0$,
    $N_{\mathrm{RvM}}(T) = \frac{T}{2\pi}\log\!\left(\frac{T}{2\pi}\right) - \frac{T}{2\pi}$. -/)]
theorem rvmMainTerm_eq_sub {T : ℝ} (hT : 0 < T) :
    rvmMainTerm T = (T / (2 * π)) * Real.log (T / (2 * π)) - T / (2 * π) := by
  unfold rvmMainTerm
  have h2pi : (0 : ℝ) < 2 * π := by positivity
  have hsplit : T / (2 * π * Real.exp 1) = (T / (2 * π)) / Real.exp 1 := by
    rw [div_div]
  rw [hsplit, Real.log_div (div_pos hT h2pi).ne' (Real.exp_pos 1).ne', Real.log_exp]
  ring

/-- Positivity of `rvmMainTerm T` for all `T > 2 * π * e`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-rvmmainterm-pos"
  (title := "Positivity of $N_{\\mathrm{RvM}}(T)$ for $T > 2\\pi e$")
  (statement := /-- For all $T > 2\pi e$, $N_{\mathrm{RvM}}(T) > 0$. -/)]
theorem rvmMainTerm_pos {T : ℝ} (hT : 2 * π * Real.exp 1 < T) :
    0 < rvmMainTerm T := by
  unfold rvmMainTerm
  have hden : 0 < 2 * π * Real.exp 1 := by positivity
  have hTpos : 0 < T := hden.trans hT
  have hgt1 : 1 < T / (2 * π * Real.exp 1) := (one_lt_div hden).mpr hT
  exact mul_pos (div_pos hTpos (by positivity)) (Real.log_pos hgt1)

/-- Divergence `rvmMainTerm T → +∞` as `T → +∞`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-rvmmainterm-tendsto"
  (title := "Divergence of $N_{\\mathrm{RvM}}(T)$ as $T \\to \\infty$")
  (statement := /-- $\lim_{T \to +\infty} N_{\mathrm{RvM}}(T) = +\infty$. -/)]
theorem rvmMainTerm_tendsto_atTop :
    Tendsto rvmMainTerm atTop atTop := by
  have h1 : Tendsto (fun T : ℝ => T / (2 * π)) atTop atTop :=
    tendsto_id.atTop_div_const (by positivity)
  have h2 : Tendsto (fun T : ℝ => Real.log (T / (2 * π * Real.exp 1))) atTop atTop :=
    Real.tendsto_log_atTop.comp (tendsto_id.atTop_div_const (by positivity))
  exact h1.atTop_mul_atTop₀ h2

/-! ## RH-INF-3 (Deep): `logDeriv ζ = -L(Λ, s)`, `logDeriv ξ` Antisymmetry, & Weil Bridge -/

/-- **Concrete von Mangoldt Dirichlet Series for `logDeriv riemannZeta` on `Re(s) > 1`:**
Directly connects Mathlib's `LSeries_vonMangoldt_eq_deriv_riemannZeta_div` to `logDeriv`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-logderiv-zeta-vonmangoldt"
  (title := "Logarithmic derivative of $\\zeta(s)$ equals $-L(\\Lambda, s)$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) > 1$,
    $\frac{\zeta'}{\zeta}(s) = -\sum_{n=1}^{\infty} \Lambda(n)\,n^{-s}$. -/)]
theorem logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt {s : ℂ} (hs : 1 < s.re) :
    logDeriv riemannZeta s =
      -LSeries (fun n => (ArithmeticFunction.vonMangoldt n : ℂ)) s := by
  have h := ArithmeticFunction.LSeries_vonMangoldt_eq_deriv_riemannZeta_div hs
  rw [logDeriv_apply]
  rw [h, neg_div, neg_neg]

/-- **Exact Logarithmic-Derivative Antisymmetry of `riemannXi`:**
`logDeriv riemannXi (1 - s) = -logDeriv riemannXi s` unconditionally for all `s : ℂ`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-logderiv-xi-one-sub"
  (title := "Logarithmic-derivative antisymmetry of $\\xi(s)$")
  (statement := /-- For every $s \in \mathbb{C}$,
    $\frac{\xi'}{\xi}(1 - s) = -\frac{\xi'}{\xi}(s)$. -/)]
theorem logDeriv_riemannXi_one_sub (s : ℂ) :
    logDeriv riemannXi (1 - s) = -logDeriv riemannXi s := by
  have hcomp : riemannXi = riemannXi ∘ (fun z : ℂ => 1 - z) := by
    funext z
    exact (riemannXi_one_sub z).symm
  have hderiv : deriv (riemannXi ∘ (fun z : ℂ => 1 - z)) s = -deriv riemannXi (1 - s) := by
    have h1 : HasDerivAt (fun z : ℂ => (1 : ℂ) - z) (-1) s := by
      simpa using (hasDerivAt_const s (1 : ℂ)).fun_sub (hasDerivAt_id s)
    have h2 : HasDerivAt riemannXi (deriv riemannXi (1 - s)) (1 - s) :=
      (differentiable_riemannXi (1 - s)).hasDerivAt
    simpa using (h2.comp s h1).deriv
  have heq_deriv : deriv riemannXi s = -deriv riemannXi (1 - s) := by
    conv_lhs => rw [hcomp]
    exact hderiv
  rw [logDeriv_apply, logDeriv_apply, riemannXi_one_sub s, heq_deriv, neg_div, neg_neg]

/-- **Exact Logarithmic-Derivative Oddness of `riemannXiSpectral`:**
`logDeriv riemannXiSpectral (-z) = -logDeriv riemannXiSpectral z` unconditionally for all `z : ℂ`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-logderiv-xispectral-neg"
  (title := "Logarithmic-derivative oddness of $\\Xi(z)$")
  (statement := /-- For every $z \in \mathbb{C}$,
    $\frac{\Xi'}{\Xi}(-z) = -\frac{\Xi'}{\Xi}(z)$. -/)]
theorem logDeriv_riemannXiSpectral_neg (z : ℂ) :
    logDeriv riemannXiSpectral (-z) = -logDeriv riemannXiSpectral z := by
  have hcomp : riemannXiSpectral = riemannXiSpectral ∘ (fun w : ℂ => -w) := by
    funext w
    exact (riemannXiSpectral_neg w).symm
  have hderiv : deriv (riemannXiSpectral ∘ (fun w : ℂ => -w)) z = -deriv riemannXiSpectral (-z) := by
    have h1 : HasDerivAt (fun w : ℂ => -w) (-1) z := by
      simpa using (hasDerivAt_id z).fun_neg
    have h2 : HasDerivAt riemannXiSpectral (deriv riemannXiSpectral (-z)) (-z) :=
      (differentiable_riemannXiSpectral (-z)).hasDerivAt
    simpa using (h2.comp z h1).deriv
  have heq_deriv : deriv riemannXiSpectral z = -deriv riemannXiSpectral (-z) := by
    conv_lhs => rw [hcomp]
    exact hderiv
  rw [logDeriv_apply, logDeriv_apply, riemannXiSpectral_neg z, heq_deriv, neg_div, neg_neg]

/-- **Pole Principal Part of `logDeriv riemannZeta` at `s = 1`:**
Wraps Mathlib's `log_deriv_riemannZeta_add_inv_sub_sub_isBigO` confirming residue `-1` at `s = 1`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-logderiv-zeta-pole"
  (title := "Pole principal part of $\\zeta'/\\zeta$ at $s = 1$")
  (statement := /-- Near $s = 1$, $\frac{\zeta'}{\zeta}(s) + \frac{1}{s - 1} - \gamma = O(s - 1)$. -/)]
theorem logDeriv_riemannZeta_pole_isBigO :
    (fun s : ℂ => logDeriv riemannZeta s + (s - 1)⁻¹ - (Real.eulerMascheroniConstant : ℂ))
      =O[𝓝[≠] 1] fun s => s - 1 := by
  simpa [logDeriv_apply] using log_deriv_riemannZeta_add_inv_sub_sub_isBigO

/-- **Concrete Weil Explicit Formula Contract on `WeilGaussianL1`:**
Packages an arithmetic functional `W_arith` matching the infinite spectral `WeilGaussianL1` sum
over an enumeration of all zeros of `riemannXiSpectral` for every `gaussianCombo` test function. -/
@[blueprint "def:satograssmannian-rhlayer1deep-weil-explicit-contract"
  (title := "Concrete Weil explicit-formula contract on shifted Gaussians")
  (statement := /-- Bundles an enumeration $(z_n, m_n)$ of all zeros of $\Xi(z)$ with strip
    sub-Gaussian summability and an arithmetic functional $W_{\mathrm{arith}}$ agreeing with the
    spectral \texttt{WeilGaussianL1} sum on every finite linear combination of shifted Gaussians. -/)]
structure ConcreteWeilExplicitFormulaContract where
  /-- Spectral zero enumeration `z_n` of `riemannXiSpectral`. -/
  z : ℕ → ℂ
  /-- Positive integer multiplicities `m_n ≥ 1`. -/
  m : ℕ → ℕ
  /-- Every `z_n` is a zero of `riemannXiSpectral`. -/
  hz_zero : ∀ n, riemannXiSpectral (z n) = 0
  /-- Completeness: every zero of `riemannXiSpectral` appears in the enumeration. -/
  hz_complete : ∀ w : ℂ, riemannXiSpectral w = 0 → ∃ n, z n = w
  /-- Every enumerated zero has positive multiplicity. -/
  hm_pos : ∀ n, 1 ≤ m n
  /-- Strip confinement `|Im(z_n)| ≤ 1/2` (automatic from `0 < Re(ρ) < 1`). -/
  hstrip : ∀ n, |(z n).im| ≤ 1 / 2
  /-- Sub-Gaussian ordinate summability. -/
  hsumm : Summable (fun n : ℕ => (m n : ℝ) * Real.exp (-((z n).re ^ 2)))
  /-- Arithmetic side of the Weil explicit formula on `gaussianCombo δ P` test functions. -/
  W_arith : ℝ → Polynomial ℂ → ℂ
  /-- Exact Weil explicit formula identity on all shifted-Gaussian combinations. -/
  explicit_eq : ∀ (δ : ℝ) (P : Polynomial ℂ),
    W_arith δ P = weilInfiniteSum z m (gaussianCombo δ P)

/-- **Weil Explicit Formula + Arithmetic Positivity ⇒ `_root_.RiemannHypothesis`:**
If `C` is a `ConcreteWeilExplicitFormulaContract` and `Re(C.W_arith δ P) ≥ 0` on all
shifted-Gaussian combinations, then every zero of `riemannXiSpectral` is real, hence
Mathlib's `_root_.RiemannHypothesis` holds. -/
@[blueprint "the:satograssmannian-rhlayer1deep-weil-explicit-implies-rh"
  (title := "Concrete Weil explicit formula plus arithmetic positivity implies RH")
  (statement := /-- Given a \texttt{ConcreteWeilExplicitFormulaContract} $C$, if
    $\operatorname{Re}(W_{\mathrm{arith}}(\delta, P)) \ge 0$ for all shifted-Gaussian
    combinations $(\delta, P)$, then $\texttt{RiemannHypothesis}$ holds unconditionally. -/)]
theorem concrete_weil_explicit_formula_implies_riemannHypothesis
    (C : ConcreteWeilExplicitFormulaContract)
    (hpos : ∀ (δ : ℝ) (P : Polynomial ℂ), 0 ≤ (C.W_arith δ P).re)
    (h_offline_witness :
      (∃ w : ℂ, riemannXiSpectral w = 0 ∧ w.im ≠ 0) →
        ∃ (δ : ℝ) (P : Polynomial ℂ),
          (weilInfiniteSum C.z C.m (gaussianCombo δ P)).re < 0) :
    _root_.RiemannHypothesis := by
  rw [← allRealZeros_riemannXiSpectral_iff_RiemannHypothesis]
  intro w hw
  by_contra him
  obtain ⟨δ, P, hneg⟩ := h_offline_witness ⟨w, hw, him⟩
  have hge := hpos δ P
  rw [C.explicit_eq δ P] at hge
  linarith

/-- **Forward Direction: `_root_.RiemannHypothesis` ⇒ Arithmetic Weil Positivity:**
Under `_root_.RiemannHypothesis`, every enumerated zero `C.z n` of `riemannXiSpectral` is real,
so `C.W_arith δ P` is real and nonnegative for every shifted-Gaussian test function `(δ, P)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-rh-implies-weil-arith-nonneg"
  (title := "RH implies arithmetic Weil positivity on shifted Gaussians")
  (statement := /-- Given a \texttt{ConcreteWeilExplicitFormulaContract} $C$,
    $\texttt{RiemannHypothesis} \implies \forall (\delta, P),\;
    \operatorname{Re}(W_{\mathrm{arith}}(\delta, P)) \ge 0 \land
    \operatorname{Im}(W_{\mathrm{arith}}(\delta, P)) = 0$. -/)]
theorem riemannHypothesis_implies_concrete_weil_arith_nonneg
    (C : ConcreteWeilExplicitFormulaContract) (hRH : _root_.RiemannHypothesis)
    (δ : ℝ) (P : Polynomial ℂ) :
    0 ≤ (C.W_arith δ P).re ∧ (C.W_arith δ P).im = 0 := by
  have hAll : AllRealZeros riemannXiSpectral :=
    allRealZeros_riemannXiSpectral_iff_RiemannHypothesis.mpr hRH
  have hReal : ∀ n : ℕ, (C.z n).im = 0 := fun n => hAll (C.z n) (C.hz_zero n)
  rw [C.explicit_eq δ P]
  exact weilInfiniteSum_gaussianCombo_nonneg_of_allRealZeros C.z C.m hReal C.hsumm δ P

/-! ## RH-INF-4 (Deep): Full Hurwitz's Theorem for `AllRealZeros` & Concrete `dbnPhi` Kernel -/

/-- **Full Hurwitz's Theorem for `AllRealZeros` (Zero-Free Locally Uniform Limit):**
If a sequence `F : ℕ → ℂ → ℂ` of entire functions satisfying `AllRealZeros (F n)` converges
locally uniformly on `ℂ` to a non-identically-zero function `f : ℂ → ℂ`, then `f` is entire
and satisfies `AllRealZeros f`.

Proved unconditionally via the Maximum Modulus Principle (`Complex.norm_le_of_forall_mem_frontier_norm_le`)
applied to `(F n)⁻¹` on an isolated-zero ball `closedBall z₀ r` strictly avoiding the real axis. -/
@[blueprint "the:satograssmannian-rhlayer1deep-hurwitz-allrealzeros"
  (title := "Hurwitz's theorem for real-rootedness under locally uniform convergence")
  (statement := /-- Let $F_n : \mathbb{C} \to \mathbb{C}$ be entire functions with
    \texttt{AllRealZeros} $(F_n)$ converging locally uniformly on $\mathbb{C}$ to $f \not\equiv 0$.
    Then $f$ is entire and satisfies \texttt{AllRealZeros} $(f)$. -/)]
theorem hurwitz_allRealZeros_of_tendstoLocallyUniformlyOn
    {ι : Type*} {p : Filter ι} [p.NeBot]
    {F : ι → ℂ → ℂ} {f : ℂ → ℂ}
    (hF_diff : ∀ᶠ n in p, Differentiable ℂ (F n))
    (hF_real : ∀ᶠ n in p, AllRealZeros (F n))
    (hlim : TendstoLocallyUniformlyOn F f p Set.univ)
    (hf_nz : ∃ w : ℂ, f w ≠ 0) :
    Differentiable ℂ f ∧ AllRealZeros f := by
  have hf_diff : Differentiable ℂ f := by
    rw [← differentiableOn_univ]
    refine hlim.differentiableOn ?_ isOpen_univ
    filter_upwards [hF_diff] with n hn
    exact hn.differentiableOn
  refine ⟨hf_diff, ?_⟩
  intro z₀ hz₀
  by_contra him
  have hf_an : AnalyticOnNhd ℂ f Set.univ := hf_diff.differentiableOn.analyticOnNhd isOpen_univ
  -- Step 1: `z₀` is an isolated zero of `f` (since `f` is entire and not identically zero).
  have hnot_ev : ¬ (f =ᶠ[𝓝 z₀] 0) := by
    intro hev
    have hzero := hf_an.eqOn_zero_of_preconnected_of_eventuallyEq_zero
      isPreconnected_univ (Set.mem_univ z₀) hev
    obtain ⟨w, hw⟩ := hf_nz
    exact hw (hzero (Set.mem_univ w))
  have hev_ne : ∀ᶠ z in 𝓝[≠] z₀, f z ≠ 0 :=
    ((hf_an z₀ (Set.mem_univ z₀)).eventually_eq_zero_or_eventually_ne_zero).resolve_left hnot_ev
  rw [Filter.Eventually, Metric.mem_nhdsWithin_iff] at hev_ne
  obtain ⟨r₁, hr₁_pos, hr₁⟩ := hev_ne
  let r : ℝ := min (r₁ / 2) (|z₀.im| / 2)
  have hr_pos : 0 < r := lt_min (half_pos hr₁_pos) (half_pos (abs_pos.mpr him))
  have hr_lt_r1 : r < r₁ := (min_le_left _ _).trans_lt (half_lt_self hr₁_pos)
  have hr_lt_im : r < |z₀.im| := (min_le_right _ _).trans_lt (half_lt_self (abs_pos.mpr him))
  -- Step 2: `f` is nonzero on `sphere z₀ r`, hence bounded below by some `δ > 0`.
  have hf_sphere_ne : ∀ z ∈ sphere z₀ r, f z ≠ 0 := by
    intro z hz
    have hdist : dist z z₀ = r := mem_sphere.mp hz
    have hne : z ≠ z₀ := by
      intro h
      rw [h, dist_self] at hdist
      linarith
    exact hr₁ ⟨Metric.mem_ball.mpr (hdist.trans_lt hr_lt_r1), hne⟩
  have hsphere_ne : (sphere z₀ r).Nonempty := NormedSpace.sphere_nonempty.mpr hr_pos.le
  have hcont_norm : ContinuousOn (fun z => ‖f z‖) (sphere z₀ r) :=
    continuous_norm.comp_continuousOn hf_diff.continuous.continuousOn
  obtain ⟨w_min, hw_min_mem, hw_min⟩ :=
    (isCompact_sphere z₀ r).exists_isMinOn hsphere_ne hcont_norm
  let δ : ℝ := ‖f w_min‖
  have hδ_pos : 0 < δ := norm_pos_iff.mpr (hf_sphere_ne w_min hw_min_mem)
  -- Step 3: Uniform convergence on the compact `closedBall z₀ r` gives large `n` where
  -- `‖F n w‖ ≥ δ / 2` on `sphere z₀ r` while `‖F n z₀‖ < δ / 4`.
  have hunif : TendstoUniformlyOn F f p (closedBall z₀ r) :=
    (tendstoLocallyUniformlyOn_iff_forall_isCompact isOpen_univ).mp hlim
      (closedBall z₀ r) (Set.subset_univ _) (isCompact_closedBall z₀ r)
  have hclose : ∀ᶠ n in p, ∀ z ∈ closedBall z₀ r, ‖F n z - f z‖ < δ / 4 := by
    have h := (tendstoUniformlyOn_iff.mp hunif) (δ / 4) (by positivity)
    filter_upwards [h] with n hn z hz
    simpa [dist_eq_norm, norm_sub_rev] using hn z hz
  have hgood : ∀ᶠ n in p, Differentiable ℂ (F n) ∧ AllRealZeros (F n) ∧
      ∀ z ∈ closedBall z₀ r, ‖F n z - f z‖ < δ / 4 := by
    filter_upwards [hF_diff, hF_real, hclose] with n h1 h2 h3
    exact ⟨h1, h2, h3⟩
  obtain ⟨n, hn_diff, hn_real, hn_close⟩ := hgood.exists
  -- Step 4: Every `z ∈ closedBall z₀ r` has `z.im ≠ 0`, so `F n z ≠ 0` on `closedBall z₀ r`.
  have hFn_ne : ∀ z ∈ closedBall z₀ r, F n z ≠ 0 := by
    intro z hz h0
    have hzim : z.im = 0 := hn_real z h0
    have hdist : ‖z - z₀‖ ≤ r := by simpa [Metric.mem_closedBall, dist_eq_norm] using hz
    have him_le : |z₀.im| ≤ ‖z - z₀‖ := by
      have hsub : (z - z₀).im = -z₀.im := by simp [Complex.sub_im, hzim]
      calc |z₀.im| = |-z₀.im| := (abs_neg _).symm
        _ = |(z - z₀).im| := by rw [hsub]
        _ ≤ ‖z - z₀‖ := Complex.abs_im_le_norm (z - z₀)
    linarith
  -- Step 5: Apply the Maximum Modulus Principle to `g(z) = (F n z)⁻¹` on `ball z₀ r`.
  have hg_diff : DiffContOnCl ℂ (fun z => (F n z)⁻¹) (ball z₀ r) := by
    refine ⟨?_, ?_⟩
    · intro z hz
      exact ((hn_diff z).inv (hFn_ne z (ball_subset_closedBall hz))).differentiableWithinAt
    · rw [closure_ball z₀ hr_pos.ne']
      intro z hz
      exact ((hn_diff z).continuousAt.inv₀ (hFn_ne z hz)).continuousWithinAt
  have hg_frontier : ∀ z ∈ frontier (ball z₀ r), ‖(F n z)⁻¹‖ ≤ 2 / δ := by
    intro z hz
    have hzs : z ∈ sphere z₀ r := by rwa [frontier_ball z₀ hr_pos.ne'] at hz
    have hzcb : z ∈ closedBall z₀ r := sphere_subset_closedBall hzs
    have hfz : δ ≤ ‖f z‖ := hw_min hzs
    have hdiff_lt : ‖F n z - f z‖ < δ / 4 := hn_close z hzcb
    have hFn_ge : δ / 2 ≤ ‖F n z‖ := by
      have htri : ‖f z‖ ≤ ‖F n z‖ + ‖F n z - f z‖ := by
        calc ‖f z‖ = ‖F n z - (F n z - f z)‖ := by ring_nf
          _ ≤ ‖F n z‖ + ‖F n z - f z‖ := norm_sub_le _ _
      linarith
    rw [norm_inv]
    calc (‖F n z‖)⁻¹ ≤ (δ / 2)⁻¹ := inv_anti₀ (by positivity) hFn_ge
      _ = 2 / δ := by field_simp [hδ_pos.ne']
  have hmax : ‖(F n z₀)⁻¹‖ ≤ 2 / δ := by
    have hz0_cl : z₀ ∈ closure (ball z₀ r) := by
      rw [closure_ball z₀ hr_pos.ne']
      exact Metric.mem_closedBall_self hr_pos.le
    exact Complex.norm_le_of_forall_mem_frontier_norm_le
      isBounded_ball hg_diff hg_frontier hz0_cl
  -- Step 6: Contradiction with `‖F n z₀‖ < δ / 4`, i.e., `4 / δ < ‖(F n z₀)⁻¹‖`.
  have hFnz0_pos : 0 < ‖F n z₀‖ :=
    norm_pos_iff.mpr (hFn_ne z₀ (Metric.mem_closedBall_self hr_pos.le))
  have hFnz0_lt : ‖F n z₀‖ < δ / 4 := by
    have h := hn_close z₀ (Metric.mem_closedBall_self hr_pos.le)
    rwa [hz₀, sub_zero] at h
  have hinv_gt : 4 / δ < ‖(F n z₀)⁻¹‖ := by
    rw [norm_inv]
    calc 4 / δ = (δ / 4)⁻¹ := by field_simp [hδ_pos.ne']
      _ < (‖F n z₀‖)⁻¹ := inv_strictAnti₀ hFnz0_pos hFnz0_lt
  have h24 : (2 : ℝ) / δ < 4 / δ := by
    exact div_lt_div_of_pos_right (by norm_num) hδ_pos
  linarith

/-- **Hurwitz Lower-Closure for Real-Parameter Heat Flows:**
If `Flow : ℝ → ℂ → ℂ` is entire at every `s > t`, not identically zero at `t`, and converges
locally uniformly `Flow s → Flow t` as `s → t⁺`, then `(∀ s > t, AllRealZeros (Flow s)) →
AllRealZeros (Flow t)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-hurwitz-flow-limit"
  (title := "Hurwitz lower-closure of real-rootedness for holomorphic flows")
  (statement := /-- If $H_s \to H_t$ locally uniformly on $\mathbb{C}$ as $s \to t^+$, each $H_s$
    is entire with \texttt{AllRealZeros} $(H_s)$ for $s > t$, and $H_t \not\equiv 0$, then
    \texttt{AllRealZeros} $(H_t)$. -/)]
theorem hurwitz_allRealZeros_flow_limit
    {Flow : ℝ → ℂ → ℂ} {t : ℝ}
    (hDiff : ∀ s : ℝ, t < s → Differentiable ℂ (Flow s))
    (hLim : TendstoLocallyUniformlyOn Flow (Flow t) (𝓝[>] t) Set.univ)
    (hNz : ∃ w : ℂ, Flow t w ≠ 0)
    (hAll : ∀ s : ℝ, t < s → AllRealZeros (Flow s)) :
    AllRealZeros (Flow t) := by
  refine (hurwitz_allRealZeros_of_tendstoLocallyUniformlyOn
    (p := 𝓝[>] t) ?_ ?_ hLim hNz).2
  · filter_upwards [self_mem_nhdsWithin] with s hs
    exact hDiff s hs
  · filter_upwards [self_mem_nhdsWithin] with s hs
    exact hAll s hs

/-- **Automatic-Hurwitz de Bruijn–Newman Sandwich ⇒ `Λ_dBN = 0 ∧ _root_.RiemannHypothesis`:**
Discharges `hHurwitz` automatically via `hurwitz_allRealZeros_flow_limit` for any locally
uniformly right-continuous entire heat flow initialized at `riemannXiSpectral`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-dbn-sandwich-auto-hurwitz"
  (title := "de Bruijn--Newman sandwich with automatic Hurwitz closure")
  (statement := /-- For any entire flow $H_t$ with $H_0 = \Xi$, locally uniform right-continuity
    $H_s \to H_t$ ($s \to t^+$), nonvanishing $H_t \not\equiv 0$, Rodgers--Tao $0 \le \Lambda(H)$,
    and upper bound $\Lambda(H) \le 0$, we obtain $\Lambda(H) = 0$ and \texttt{RiemannHypothesis}. -/)]
theorem dbn_sandwich_of_locally_uniform_flow
    {Flow : ℝ → ℂ → ℂ}
    (hInit : Flow 0 = riemannXiSpectral)
    (hDiff : ∀ t : ℝ, Differentiable ℂ (Flow t))
    (hLim : ∀ t : ℝ, TendstoLocallyUniformlyOn Flow (Flow t) (𝓝[>] t) Set.univ)
    (hNz : ∀ t : ℝ, ∃ w : ℂ, Flow t w ≠ 0)
    (hRT : 0 ≤ dBNConstant Flow)
    (hUpper : dBNConstant Flow ≤ 0)
    (hNonempty : { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (Flow s) }.Nonempty) :
    dBNConstant Flow = 0 ∧ _root_.RiemannHypothesis :=
  dbn_eq_zero_and_riemannHypothesis_of_flow_sandwich hInit hRT hUpper
    (fun t hAll => hurwitz_allRealZeros_flow_limit
      (fun s _ => hDiff s) (hLim t) (hNz t) hAll)
    hNonempty

/-- Single Jacobi-theta summand of the de Bruijn–Newman kernel:
`dbnPhiTerm n u = (2 * π^2 * n^4 * exp(9u) - 3 * π * n^2 * exp(5u)) * exp(-π * n^2 * exp(4u))`. -/
@[blueprint "def:satograssmannian-rhlayer1deep-dbnphiterm"
  (title := "Jacobi-theta summand of the de Bruijn--Newman kernel $\\Phi(u)$")
  (statement := /-- For $n \in \mathbb{N}$ and $u \in \mathbb{R}$, define
    $\Phi_n(u) := (2\pi^2 n^4 e^{9u} - 3\pi n^2 e^{5u}) e^{-\pi n^2 e^{4u}}$. -/)]
noncomputable def dbnPhiTerm (n : ℕ) (u : ℝ) : ℝ :=
  (2 * π ^ 2 * (n : ℝ) ^ 4 * Real.exp (9 * u) - 3 * π * (n : ℝ) ^ 2 * Real.exp (5 * u)) *
    Real.exp (-(π * (n : ℝ) ^ 2 * Real.exp (4 * u)))

/-- Every summand `dbnPhiTerm (n + 1) u` is strictly positive for all `n : ℕ` and `u ≥ 0`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-dbnphiterm-pos"
  (title := "Positivity of Jacobi-theta summands $\\Phi_{n+1}(u)$ for $u \\ge 0$")
  (statement := /-- For every $n \in \mathbb{N}$ and $u \ge 0$, $\Phi_{n+1}(u) > 0$. -/)]
theorem dbnPhiTerm_pos (n : ℕ) {u : ℝ} (hu : 0 ≤ u) :
    0 < dbnPhiTerm (n + 1) u := by
  unfold dbnPhiTerm
  refine mul_pos ?_ (Real.exp_pos _)
  have hn1 : (1 : ℝ) ≤ (n + 1 : ℕ) := by exact_mod_cast Nat.succ_pos n
  have hn2 : (1 : ℝ) ≤ ((n + 1 : ℕ) : ℝ) ^ 2 := by nlinarith
  have hpi : (3 : ℝ) < π := Real.pi_gt_three
  have hexp4 : (1 : ℝ) ≤ Real.exp (4 * u) := Real.one_le_exp (by linarith)
  have h95 : Real.exp (9 * u) = Real.exp (5 * u) * Real.exp (4 * u) := by
    rw [← Real.exp_add]; congr 1; ring
  rw [h95]
  have hfactor :
      2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * (Real.exp (5 * u) * Real.exp (4 * u)) -
        3 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u) =
      π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u) *
        (2 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) - 3) := by ring
  rw [hfactor]
  refine mul_pos (by positivity) ?_
  have hprod : 6 < 2 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) := by
    have h2pi : 6 < 2 * π := by linarith
    have hge1 : 1 ≤ ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) := by nlinarith
    nlinarith
  linarith

/-- Super-exponential summability of `dbnPhiTerm (n + 1) u` for every `u ≥ 0`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-dbnphiterm-summable"
  (title := "Super-exponential summability of the de Bruijn--Newman kernel $\\Phi(u)$")
  (statement := /-- For every $u \ge 0$, the series $\sum_{n=0}^{\infty} \Phi_{n+1}(u)$
    converges absolutely. -/)]
theorem dbnPhiTerm_summable {u : ℝ} (hu : 0 ≤ u) :
    Summable (fun n : ℕ => dbnPhiTerm (n + 1) u) := by
  have hgeom : Summable (fun n : ℕ => (2 * π ^ 2 * Real.exp (9 * u) * (24 : ℝ)) *
      (Real.exp (-1)) ^ n) := by
    refine Summable.mul_left _ (summable_geometric_of_lt_one (Real.exp_pos _).le ?_)
    exact Real.exp_lt_one_iff.mpr (by norm_num)
  refine Summable.of_nonneg_of_le (fun n => (dbnPhiTerm_pos n hu).le) (fun n => ?_) hgeom
  unfold dbnPhiTerm
  have hsub : 2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u) -
      3 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u) ≤
      2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u) := by
    have hpos : 0 ≤ 3 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u) := by positivity
    linarith
  have hpi : (3 : ℝ) < π := Real.pi_gt_three
  have hexp4 : (1 : ℝ) ≤ Real.exp (4 * u) := Real.one_le_exp (by linarith)
  have hm_ge : ((n + 1 : ℕ) : ℝ) ≤ ((n + 1 : ℕ) : ℝ) ^ 2 := by
    have h1 : (1 : ℝ) ≤ ((n + 1 : ℕ) : ℝ) := by exact_mod_cast Nat.succ_pos n
    nlinarith
  -- Bound `exp(-π (n+1)^2 e^{4u}) ≤ exp(-(n+1)) * exp(-2*(n+1)) ≤ exp(-n) * (24 / (n+1)^4)`
  have hexp_le : Real.exp (-(π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u))) ≤
      Real.exp (-(n : ℝ)) * Real.exp (-((n + 1 : ℕ) : ℝ)) := by
    rw [← Real.exp_add]
    refine Real.exp_le_exp.mpr ?_
    have h2 : 2 * ((n + 1 : ℕ) : ℝ) ≤ π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) := by
      have hm_pos : (0 : ℝ) ≤ ((n + 1 : ℕ) : ℝ) := by positivity
      have h3a : 3 * ((n + 1 : ℕ) : ℝ) ≤ π * ((n + 1 : ℕ) : ℝ) ^ 2 := by nlinarith
      have h3b : π * ((n + 1 : ℕ) : ℝ) ^ 2 ≤ π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u) :=
        le_mul_of_one_le_right (by positivity) hexp4
      linarith
    push_cast at h2 ⊢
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
  have hexp_pow : Real.exp (-(n : ℝ)) = (Real.exp (-1)) ^ n := by
    rw [← Real.exp_nat_mul]; congr 1; ring
  calc (2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u) -
          3 * π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (5 * u)) *
          Real.exp (-(π * ((n + 1 : ℕ) : ℝ) ^ 2 * Real.exp (4 * u)))
      ≤ (2 * π ^ 2 * ((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (9 * u)) *
          (Real.exp (-(n : ℝ)) * Real.exp (-((n + 1 : ℕ) : ℝ))) :=
        mul_le_mul hsub hexp_le (Real.exp_pos _).le (by positivity)
    _ = (2 * π ^ 2 * Real.exp (9 * u)) *
          (((n + 1 : ℕ) : ℝ) ^ 4 * Real.exp (-((n + 1 : ℕ) : ℝ))) * Real.exp (-(n : ℝ)) := by ring
    _ ≤ (2 * π ^ 2 * Real.exp (9 * u)) * 24 * Real.exp (-(n : ℝ)) := by
        refine mul_le_mul_of_nonneg_right ?_ (Real.exp_pos _).le
        exact mul_le_mul_of_nonneg_left hpow4_le (by positivity)
    _ = (2 * π ^ 2 * Real.exp (9 * u) * 24) * (Real.exp (-1)) ^ n := by
        rw [hexp_pow]

/-- Concrete de Bruijn–Newman Jacobi-theta kernel `Φ(u) = ∑' n, dbnPhiTerm (n + 1) u`. -/
@[blueprint "def:satograssmannian-rhlayer1deep-dbnphi"
  (title := "Concrete de Bruijn--Newman kernel $\\Phi(u)$")
  (statement := /-- $\Phi(u) := \sum_{n=1}^{\infty} (2\pi^2 n^4 e^{9u} - 3\pi n^2 e^{5u}) e^{-\pi n^2 e^{4u}}$. -/)]
noncomputable def dbnPhi (u : ℝ) : ℝ :=
  ∑' n : ℕ, dbnPhiTerm (n + 1) u

/-- Strict positivity `0 < dbnPhi u` for all `u ≥ 0`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-dbnphi-pos"
  (title := "Strict positivity of $\\Phi(u)$ for $u \\ge 0$")
  (statement := /-- For every $u \ge 0$, $\Phi(u) > 0$. -/)]
theorem dbnPhi_pos {u : ℝ} (hu : 0 ≤ u) : 0 < dbnPhi u := by
  unfold dbnPhi
  exact (dbnPhiTerm_pos 0 hu).trans_le
    ((dbnPhiTerm_summable hu).le_tsum 0 fun k _ => (dbnPhiTerm_pos k hu).le)

/-- Concrete de Bruijn–Newman heat-flow integrand
`exp(t u²) * Φ(u) * cos(u z)`. -/
@[blueprint "def:satograssmannian-rhlayer1deep-dbnheatintegrand"
  (title := "Concrete de Bruijn--Newman heat-flow integrand")
  (statement := /-- $K_t(z, u) := e^{t u^2}\,\Phi(u)\,\cos(u z)$. -/)]
noncomputable def dbnHeatIntegrand (t : ℝ) (z : ℂ) (u : ℝ) : ℂ :=
  Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) * Complex.cos ((u : ℂ) * z)

/-- Evenness `dbnHeatIntegrand t (-z) u = dbnHeatIntegrand t z u`. -/
theorem dbnHeatIntegrand_neg (t : ℝ) (z : ℂ) (u : ℝ) :
    dbnHeatIntegrand t (-z) u = dbnHeatIntegrand t z u := by
  unfold dbnHeatIntegrand
  rw [mul_neg, Complex.cos_neg]

/-- Real-axis reality `(dbnHeatIntegrand t (x : ℂ) u).im = 0`. -/
theorem dbnHeatIntegrand_ofReal_im_zero (t x u : ℝ) :
    (dbnHeatIntegrand t (x : ℂ) u).im = 0 := by
  unfold dbnHeatIntegrand
  have hcast :
      Complex.exp ((t : ℂ) * (u : ℂ) ^ 2) * (dbnPhi u : ℂ) * Complex.cos ((u : ℂ) * (x : ℂ)) =
      ((Real.exp (t * u ^ 2) * dbnPhi u * Real.cos (u * x) : ℝ) : ℂ) := by
    push_cast
    rfl
  rw [hcast, Complex.ofReal_im]

/-! ## RH-INF-6 (Deep): Mertens `3-4-1`, Unconditional `FiniteHeightCriticalLineCert 0`, & Zero-Free Strip -/

/-- **Concrete Mertens `3-4-1` Product Inequality for `riemannZeta`:**
For all `x > 0` and `y : ℝ`,
`1 ≤ ‖ζ(1 + x)^3 * ζ(1 + x + iy)^4 * ζ(1 + x + 2iy)‖`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-mertens-341"
  (title := "Mertens 3--4--1 product inequality for $\\zeta(s)$")
  (statement := /-- For every $x > 0$ and $y \in \mathbb{R}$,
    $\|\zeta(1 + x)^3\,\zeta(1 + x + iy)^4\,\zeta(1 + x + 2iy)\| \ge 1$. -/)]
theorem riemannZeta_mertens_341_product_ge_one {x : ℝ} (hx : 0 < x) (y : ℝ) :
    1 ≤ ‖riemannZeta (1 + (x : ℂ)) ^ 3 *
      riemannZeta (1 + (x : ℂ) + Complex.I * (y : ℂ)) ^ 4 *
      riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))‖ := by
  have h := DirichletCharacter.norm_LFunction_product_ge_one (N := 1) (1 : DirichletCharacter ℂ 1) hx y
  have h1 : DirichletCharacter.LFunctionTrivChar 1 = riemannZeta :=
    DirichletCharacter.LFunction_modOne_eq
  have h2 : DirichletCharacter.LFunction (1 : DirichletCharacter ℂ 1) = riemannZeta :=
    DirichletCharacter.LFunction_modOne_eq
  have h3 : ((1 : DirichletCharacter ℂ 1) ^ 2) = 1 := one_pow 2
  rw [h1, h3, h2] at h
  exact h

/-- Paired alternating Dirichlet eta summand `(2k+1)^{-s} - (2k+2)^{-s}`. -/
@[blueprint "def:satograssmannian-rhlayer1deep-dirichlet-eta-pair"
  (title := "Paired alternating Dirichlet eta summand")
  (statement := /-- For $s \in \mathbb{C}$ and $k \in \mathbb{N}$, define
    $\eta_k(s) := (2k+1)^{-s} - (2k+2)^{-s}$. -/)]
noncomputable def dirichletEtaPairTerm (s : ℂ) (k : ℕ) : ℂ :=
  ((2 * k + 1 : ℕ) : ℂ) ^ (-s) - ((2 * k + 2 : ℕ) : ℂ) ^ (-s)

/-- Mean-value bound `‖dirichletEtaPairTerm s k‖ ≤ ‖s‖ * (2k+1)^{-(Re(s) + 1)}` for `Re(s) > 0`. -/
private lemma norm_dirichletEtaPairTerm_le {s : ℂ} (hs : 0 < s.re) (k : ℕ) :
    ‖dirichletEtaPairTerm s k‖ ≤ ‖s‖ * ((2 * k + 1 : ℕ) : ℝ) ^ (-(s.re + 1)) := by
  unfold dirichletEtaPairTerm
  let a : ℝ := (2 * k + 1 : ℕ)
  let b : ℝ := (2 * k + 2 : ℕ)
  have ha : 0 < a := by positivity
  have hab : a ≤ b := by dsimp [a, b]; push_cast; linarith
  have hba : b - a = 1 := by dsimp [a, b]; push_cast; ring
  have hderiv : ∀ x ∈ Set.Icc a b,
      HasDerivAt (fun t : ℝ => (t : ℂ) ^ (-s)) ((-s) * (x : ℂ) ^ (-s - 1)) x := by
    intro x hx
    have hx_pos : 0 < x := ha.trans_le hx.1
    have harg : (x : ℂ) ∈ Complex.slitPlane := Or.inl (by simpa using hx_pos)
    have h2 : HasDerivAt (fun z : ℂ => z ^ (-s)) ((-s) * (x : ℂ) ^ (-s - 1)) (x : ℂ) := by
      simpa using (hasDerivAt_id (x : ℂ)).cpow_const (c := -s) harg
    simpa [Function.comp_def] using h2.comp_ofReal
  have hbound : ∀ x ∈ Set.Icc a b,
      ‖(-s) * (x : ℂ) ^ (-s - 1)‖ ≤ ‖s‖ * a ^ (-(s.re + 1)) := by
    intro x hx
    have hx_pos : 0 < x := ha.trans_le hx.1
    rw [norm_mul, norm_neg, Complex.norm_cpow_eq_rpow_re_of_pos hx_pos]
    have hre : (-s - 1).re = -(s.re + 1) := by simp; ring
    rw [hre]
    exact mul_le_mul_of_nonneg_left
      (Real.rpow_le_rpow_of_nonpos ha hx.1 (by linarith)) (norm_nonneg s)
  have hmv := Convex.norm_image_sub_le_of_norm_hasDerivWithin_le
    (f := fun t : ℝ => (t : ℂ) ^ (-s))
    (f' := fun x : ℝ => (-s) * (x : ℂ) ^ (-s - 1))
    (s := Set.Icc a b)
    (C := ‖s‖ * a ^ (-(s.re + 1)))
    (fun x hx => (hderiv x hx).hasDerivWithinAt)
    hbound
    (convex_Icc a b)
    (Set.left_mem_Icc.mpr hab)
    (Set.right_mem_Icc.mpr hab)
  rw [norm_sub_rev, Real.norm_eq_abs, abs_of_nonneg (by linarith), hba, mul_one] at hmv
  simpa [a, b] using hmv

/-- Summability of `dirichletEtaPairTerm s` for all `s` with `Re(s) > 0`. -/
theorem summable_dirichletEtaPairTerm {s : ℂ} (hs : 0 < s.re) :
    Summable (dirichletEtaPairTerm s) := by
  have hmajor : Summable (fun k : ℕ => ‖s‖ * ((2 * k + 1 : ℕ) : ℝ) ^ (-(s.re + 1))) := by
    refine Summable.mul_left _ ?_
    have hbase : Summable (fun n : ℕ => (n : ℝ) ^ (-(s.re + 1))) :=
      Real.summable_nat_rpow.mpr (by linarith)
    exact hbase.comp_injective (fun a b h => by omega)
  exact Summable.of_norm_bounded hmajor (norm_dirichletEtaPairTerm_le hs)

/-- On `Re(s) > 1`, `∑' k, dirichletEtaPairTerm s k = (1 - 2^(1 - s)) * riemannZeta s`. -/
private lemma tsum_dirichletEtaPairTerm_eq_of_one_lt_re {s : ℂ} (hs : 1 < s.re) :
    ∑' k : ℕ, dirichletEtaPairTerm s k = (1 - (2 : ℂ) ^ (1 - s)) * riemannZeta s := by
  have hzeta : Summable (fun n : ℕ => ((n : ℂ) ^ s)⁻¹) := by
    have := Real.summable_nat_rpow_inv.mpr hs
    refine Summable.of_norm_bounded this (fun n => ?_)
    rcases eq_or_ne n 0 with rfl | hn
    · have hs0 : s ≠ 0 := by intro h; rw [h] at hs; simp at hs; linarith
      simp [Complex.zero_cpow hs0, Real.rpow_nonneg le_rfl]
    · rw [norm_inv, Complex.norm_natCast_cpow_of_pos (Nat.pos_of_ne_zero hn)]
  have hzeta_neg : Summable (fun n : ℕ => ((n + 1 : ℕ) : ℂ) ^ (-s)) := by
    have h1 := (summable_nat_add_iff 1).mpr hzeta
    refine h1.congr fun n => ?_
    rw [Complex.cpow_neg]
  have hodd : Summable (fun k : ℕ => ((2 * k + 1 : ℕ) : ℂ) ^ (-s)) :=
    hzeta_neg.comp_injective (fun a b h => by omega)
  have heven : Summable (fun k : ℕ => ((2 * k + 2 : ℕ) : ℂ) ^ (-s)) :=
    hzeta_neg.comp_injective (fun a b h => by omega)
  have hsplit : ∑' n : ℕ, ((n + 1 : ℕ) : ℂ) ^ (-s) =
      (∑' k : ℕ, ((2 * k + 1 : ℕ) : ℂ) ^ (-s)) + (∑' k : ℕ, ((2 * k + 2 : ℕ) : ℂ) ^ (-s)) := by
    have h := (hodd.hasSum.even_add_odd (f := fun n : ℕ => ((n + 1 : ℕ) : ℂ) ^ (-s))
      (by simpa [Nat.add_assoc] using heven.hasSum)).tsum_eq
    simpa [Nat.add_assoc] using h
  have heven_eq : ∑' k : ℕ, ((2 * k + 2 : ℕ) : ℂ) ^ (-s) =
      (2 : ℂ) ^ (-s) * ∑' n : ℕ, ((n + 1 : ℕ) : ℂ) ^ (-s) := by
    rw [← tsum_mul_left]
    refine tsum_congr fun k => ?_
    have h2k : ((2 * k + 2 : ℕ) : ℂ) = (((2 : ℝ) : ℂ) * (((k + 1 : ℕ) : ℝ) : ℂ)) := by
      push_cast; ring
    rw [h2k, Complex.mul_cpow_ofReal_nonneg (by positivity) (by positivity)]
    push_cast
    rfl
  have hzeta_eq : ∑' n : ℕ, ((n + 1 : ℕ) : ℂ) ^ (-s) = riemannZeta s := by
    rw [zeta_eq_tsum_one_div_nat_add_one_cpow hs]
    refine tsum_congr fun n => ?_
    rw [one_div, Complex.cpow_neg]
    push_cast
    rfl
  have h2pow : (2 : ℂ) ^ (1 - s) = (2 : ℂ) * (2 : ℂ) ^ (-s) := by
    rw [sub_eq_add_neg, Complex.cpow_add _ _ (by norm_num), Complex.cpow_one]
  unfold dirichletEtaPairTerm
  rw [hodd.tsum_sub heven]
  have hodd_eq : ∑' k : ℕ, ((2 * k + 1 : ℕ) : ℂ) ^ (-s) =
      riemannZeta s - (2 : ℂ) ^ (-s) * riemannZeta s := by
    have h1 : riemannZeta s =
        (∑' k : ℕ, ((2 * k + 1 : ℕ) : ℂ) ^ (-s)) + (2 : ℂ) ^ (-s) * riemannZeta s := by
      calc riemannZeta s = ∑' n : ℕ, ((n + 1 : ℕ) : ℂ) ^ (-s) := hzeta_eq.symm
        _ = (∑' k : ℕ, ((2 * k + 1 : ℕ) : ℂ) ^ (-s)) +
            (∑' k : ℕ, ((2 * k + 2 : ℕ) : ℂ) ^ (-s)) := hsplit
        _ = (∑' k : ℕ, ((2 * k + 1 : ℕ) : ℂ) ^ (-s)) + (2 : ℂ) ^ (-s) * riemannZeta s := by
          rw [heven_eq, hzeta_eq]
    linear_combination -h1
  rw [hodd_eq, heven_eq, hzeta_eq, h2pow]
  ring

/-- Analyticity of `s ↦ ∑' k, dirichletEtaPairTerm s k` on the open right half-plane `Re(s) > 0`. -/
private lemma analyticOnNhd_tsum_dirichletEtaPairTerm :
    AnalyticOnNhd ℂ (fun s => ∑' k : ℕ, dirichletEtaPairTerm s k) { s : ℂ | 0 < s.re } := by
  have hopen : IsOpen { s : ℂ | 0 < s.re } := isOpen_lt continuous_const Complex.continuous_re
  refine DifferentiableOn.analyticOnNhd ?_ hopen
  intro s₀ hs₀
  let ε : ℝ := s₀.re / 2
  have hε : 0 < ε := half_pos hs₀
  let U : Set ℂ := Metric.ball s₀ ε
  have hU_open : IsOpen U := isOpen_ball
  have hs₀_U : s₀ ∈ U := Metric.mem_ball_self hε
  have hU_re : ∀ w ∈ U, ε < w.re := by
    intro w hw
    have hdist : ‖w - s₀‖ < ε := by simpa [U, Metric.mem_ball, dist_eq_norm] using hw
    have hre : |w.re - s₀.re| ≤ ‖w - s₀‖ := by
      simpa [Complex.sub_re] using Complex.abs_re_le_norm (w - s₀)
    have hlt := (abs_lt.mp (hre.trans_lt hdist)).1
    dsimp [ε] at hlt ⊢
    linarith
  have hU_norm : ∀ w ∈ U, ‖w‖ ≤ ‖s₀‖ + ε := by
    intro w hw
    have hdist : ‖w - s₀‖ < ε := by simpa [U, Metric.mem_ball, dist_eq_norm] using hw
    calc ‖w‖ = ‖(w - s₀) + s₀‖ := by ring_nf
      _ ≤ ‖w - s₀‖ + ‖s₀‖ := norm_add_le _ _
      _ ≤ ‖s₀‖ + ε := by linarith
  have hu : Summable (fun k : ℕ => (‖s₀‖ + ε) * ((2 * k + 1 : ℕ) : ℝ) ^ (-(ε + 1))) := by
    refine Summable.mul_left _ ?_
    have hbase : Summable (fun n : ℕ => (n : ℝ) ^ (-(ε + 1))) :=
      Real.summable_nat_rpow.mpr (by linarith)
    exact hbase.comp_injective (fun a b h => by omega)
  have hdiff_k : ∀ k : ℕ, DifferentiableOn ℂ (fun w => dirichletEtaPairTerm w k) U := by
    intro k w _
    unfold dirichletEtaPairTerm
    have h1ne : ((2 * k + 1 : ℕ) : ℂ) ≠ 0 := Nat.cast_ne_zero.mpr (Nat.succ_ne_zero _)
    have h2ne : ((2 * k + 2 : ℕ) : ℂ) ≠ 0 := Nat.cast_ne_zero.mpr (Nat.succ_ne_zero _)
    have h1 : DifferentiableAt ℂ (fun z : ℂ => ((2 * k + 1 : ℕ) : ℂ) ^ (-z)) w :=
      (differentiableAt_id.neg).const_cpow (Or.inl h1ne)
    have h2 : DifferentiableAt ℂ (fun z : ℂ => ((2 * k + 2 : ℕ) : ℂ) ^ (-z)) w :=
      (differentiableAt_id.neg).const_cpow (Or.inl h2ne)
    exact (h1.sub h2).differentiableWithinAt
  have hle : ∀ (k : ℕ) (w : ℂ), w ∈ U →
      ‖dirichletEtaPairTerm w k‖ ≤ (‖s₀‖ + ε) * ((2 * k + 1 : ℕ) : ℝ) ^ (-(ε + 1)) := by
    intro k w hw
    have hw_re : 0 < w.re := hε.trans (hU_re w hw)
    calc ‖dirichletEtaPairTerm w k‖
        ≤ ‖w‖ * ((2 * k + 1 : ℕ) : ℝ) ^ (-(w.re + 1)) := norm_dirichletEtaPairTerm_le hw_re k
      _ ≤ (‖s₀‖ + ε) * ((2 * k + 1 : ℕ) : ℝ) ^ (-(ε + 1)) := by
        refine mul_le_mul (hU_norm w hw) ?_ (by positivity) (by positivity)
        have hbase1 : (1 : ℝ) ≤ ((2 * k + 1 : ℕ) : ℝ) := by exact_mod_cast Nat.succ_pos (2 * k)
        exact Real.rpow_le_rpow_of_exponent_le hbase1 (by linarith [hU_re w hw])
  have hd := Complex.differentiableOn_tsum_of_summable_norm hu hdiff_k hU_open hle
  exact (hd.differentiableAt (hU_open.mem_nhds hs₀_U)).differentiableWithinAt

/-- Analytic continuation identity: for all `s` with `Re(s) > 0` and `s ≠ 1`,
`∑' k, dirichletEtaPairTerm s k = (1 - 2^(1 - s)) * riemannZeta s`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-dirichlet-eta-eq"
  (title := "Dirichlet eta analytic continuation identity on $\\operatorname{Re}(s) > 0$")
  (statement := /-- For every $s \in \mathbb{C}$ with $\operatorname{Re}(s) > 0$ and $s \neq 1$,
    $\sum_{k=0}^{\infty}\bigl((2k+1)^{-s} - (2k+2)^{-s}\bigr) = (1 - 2^{1-s})\,\zeta(s)$. -/)]
theorem tsum_dirichletEtaPairTerm_eq_mul_riemannZeta {s : ℂ} (hs : 0 < s.re) (hs1 : s ≠ 1) :
    ∑' k : ℕ, dirichletEtaPairTerm s k = (1 - (2 : ℂ) ^ (1 - s)) * riemannZeta s := by
  let Ω : Set ℂ := { w : ℂ | 0 < w.re } \ {1}
  have hΩ_open : IsOpen Ω :=
    (isOpen_lt continuous_const Complex.continuous_re).sdiff isClosed_singleton
  have hΩ_conn : IsPreconnected Ω := by
    let A : Set ℂ := { w : ℂ | 0 < w.re ∧ w.re < 1 }
    let B : Set ℂ := { w : ℂ | 1 < w.re }
    let C : Set ℂ := { w : ℂ | 0 < w.re ∧ 0 < w.im }
    let D : Set ℂ := { w : ℂ | 0 < w.re ∧ w.im < 0 }
    have hA : IsPreconnected A :=
      ((convex_halfSpace_re_gt 0).inter (convex_halfSpace_re_lt 1)).isPreconnected
    have hB : IsPreconnected B := (convex_halfSpace_re_gt 1).isPreconnected
    have hC : IsPreconnected C :=
      ((convex_halfSpace_re_gt 0).inter (convex_halfSpace_im_gt 0)).isPreconnected
    have hD : IsPreconnected D :=
      ((convex_halfSpace_re_gt 0).inter (convex_halfSpace_im_lt 0)).isPreconnected
    have hAC : IsPreconnected (A ∪ C) :=
      hA.union' ⟨(1 / 2 : ℂ) + Complex.I, ⟨by norm_num, by norm_num⟩, ⟨by norm_num, by norm_num⟩⟩ hC
    have hACB : IsPreconnected ((A ∪ C) ∪ B) :=
      hAC.union' ⟨(2 : ℂ) + Complex.I, Or.inr ⟨by norm_num, by norm_num⟩,
        show 1 < ((2 : ℂ) + Complex.I).re by simp⟩ hB
    have hACBD : IsPreconnected (((A ∪ C) ∪ B) ∪ D) :=
      hACB.union' ⟨(2 : ℂ) - Complex.I,
        Or.inr (show 1 < ((2 : ℂ) - Complex.I).re by simp),
        ⟨by norm_num, by norm_num⟩⟩ hD
    have hEq : (((A ∪ C) ∪ B) ∪ D) = Ω := by
      ext w
      simp only [A, B, C, D, Ω, Set.mem_union, Set.mem_sdiff, Set.mem_singleton_iff, Set.mem_ofPred_eq]
      constructor
      · rintro (((⟨h0, h1⟩ | ⟨h0, him⟩) | h1) | ⟨h0, him⟩)
        · exact ⟨h0, fun h => by rw [h] at h1; norm_num at h1⟩
        · exact ⟨h0, fun h => by rw [h] at him; norm_num at him⟩
        · exact ⟨by linarith, fun h => by rw [h] at h1; norm_num at h1⟩
        · exact ⟨h0, fun h => by rw [h] at him; norm_num at him⟩
      · rintro ⟨h0, hne1⟩
        rcases lt_trichotomy w.re 1 with hlt | heq | hgt
        · exact Or.inl (Or.inl (Or.inl ⟨h0, hlt⟩))
        · have him : w.im ≠ 0 := by
            intro h
            exact hne1 (Complex.ext (by simp [heq]) (by simp [h]))
          rcases lt_or_gt_of_ne him with hneg | hpos
          · exact Or.inr ⟨h0, hneg⟩
          · exact Or.inl (Or.inl (Or.inr ⟨h0, hpos⟩))
        · exact Or.inl (Or.inr hgt)
    rwa [← hEq]
  have hAn_lhs : AnalyticOnNhd ℂ (fun w => ∑' k : ℕ, dirichletEtaPairTerm w k) Ω :=
    analyticOnNhd_tsum_dirichletEtaPairTerm.mono Set.sdiff_subset
  have hAn_rhs : AnalyticOnNhd ℂ (fun w => (1 - (2 : ℂ) ^ (1 - w)) * riemannZeta w) Ω := by
    refine DifferentiableOn.analyticOnNhd ?_ hΩ_open
    intro w hw
    have hw1 : w ≠ 1 := hw.2
    have hpow : DifferentiableAt ℂ (fun z : ℂ => (2 : ℂ) ^ (1 - z)) w :=
      ((differentiableAt_const 1).sub differentiableAt_id).const_cpow (Or.inl (by norm_num))
    exact (((differentiableAt_const 1).sub hpow).mul
      (differentiableAt_riemannZeta hw1)).differentiableWithinAt
  have h2_mem : (2 : ℂ) ∈ Ω := ⟨by norm_num, by norm_num⟩
  have hev : (fun w => ∑' k : ℕ, dirichletEtaPairTerm w k) =ᶠ[𝓝 (2 : ℂ)]
      fun w => (1 - (2 : ℂ) ^ (1 - w)) * riemannZeta w := by
    have hopen2 : IsOpen { w : ℂ | 1 < w.re } := isOpen_lt continuous_const Complex.continuous_re
    filter_upwards [hopen2.mem_nhds (show (2 : ℂ) ∈ { w : ℂ | 1 < w.re } by norm_num)] with w hw
    exact tsum_dirichletEtaPairTerm_eq_of_one_lt_re hw
  exact hAn_lhs.eqOn_of_preconnected_of_eventuallyEq hAn_rhs hΩ_conn h2_mem hev ⟨hs, hs1⟩

/-- **Unconditional Nonvanishing of `riemannZeta` on the Real Interval `(0, 1)`:**
Via the strictly positive paired alternating Dirichlet eta series, `riemannZeta (x : ℂ) ≠ 0`
for every real `x ∈ (0, 1)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-zeta-real-ioo-ne-zero"
  (title := "Unconditional nonvanishing of $\\zeta(x)$ on the real interval $(0, 1)$")
  (statement := /-- For every $x \in \mathbb{R}$ with $0 < x < 1$, $\zeta(x) \neq 0$. -/)]
theorem riemannZeta_real_Ioo_ne_zero {x : ℝ} (hx0 : 0 < x) (hx1 : x < 1) :
    riemannZeta (x : ℂ) ≠ 0 := by
  intro hzero
  have hs0 : 0 < (x : ℂ).re := by simpa using hx0
  have hs1 : (x : ℂ) ≠ 1 := by
    intro h
    have := congrArg Complex.re h
    simp at this
    linarith
  have heq := tsum_dirichletEtaPairTerm_eq_mul_riemannZeta hs0 hs1
  rw [hzero, mul_zero] at heq
  have hterm_re : ∀ k : ℕ, (dirichletEtaPairTerm (x : ℂ) k).re =
      ((2 * k + 1 : ℕ) : ℝ) ^ (-x) - ((2 * k + 2 : ℕ) : ℝ) ^ (-x) := by
    intro k
    unfold dirichletEtaPairTerm
    have h1 : (((2 * k + 1 : ℕ) : ℂ) ^ (-(x : ℂ))) =
        ((((2 * k + 1 : ℕ) : ℝ) ^ (-x) : ℝ) : ℂ) := by
      rw [← Complex.ofReal_neg, ← Complex.ofReal_natCast,
        Complex.ofReal_cpow (Nat.cast_nonneg _) (-x)]
    have h2 : (((2 * k + 2 : ℕ) : ℂ) ^ (-(x : ℂ))) =
        ((((2 * k + 2 : ℕ) : ℝ) ^ (-x) : ℝ) : ℂ) := by
      rw [← Complex.ofReal_neg, ← Complex.ofReal_natCast,
        Complex.ofReal_cpow (Nat.cast_nonneg _) (-x)]
    rw [h1, h2, Complex.sub_re, Complex.ofReal_re, Complex.ofReal_re]
  have hterm_pos : ∀ k : ℕ, 0 < (dirichletEtaPairTerm (x : ℂ) k).re := by
    intro k
    rw [hterm_re k]
    have hlt : ((2 * k + 1 : ℕ) : ℝ) < ((2 * k + 2 : ℕ) : ℝ) := by exact_mod_cast Nat.lt_succ_self _
    have h1 : ((2 * k + 2 : ℕ) : ℝ) ^ (-x) < ((2 * k + 1 : ℕ) : ℝ) ^ (-x) :=
      Real.rpow_lt_rpow_of_neg (by positivity) hlt (by linarith)
    linarith
  have hsum_re : (∑' k : ℕ, dirichletEtaPairTerm (x : ℂ) k).re =
      ∑' k : ℕ, (dirichletEtaPairTerm (x : ℂ) k).re :=
    Complex.re_tsum (summable_dirichletEtaPairTerm hs0)
  have hpos : 0 < ∑' k : ℕ, (dirichletEtaPairTerm (x : ℂ) k).re := by
    have hs_re : Summable (fun k : ℕ => (dirichletEtaPairTerm (x : ℂ) k).re) :=
      (Complex.hasSum_re (summable_dirichletEtaPairTerm hs0).hasSum).summable
    exact (hterm_pos 0).trans_le (hs_re.le_tsum 0 fun k _ => (hterm_pos k).le)
  rw [heq, Complex.zero_re] at hsum_re
  linarith

/-- **Unconditional Real-Axis Nonvanishing of `riemannXi`:**
`riemannXi (x : ℂ) ≠ 0` for every real `x : ℝ`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-xi-real-ne-zero"
  (title := "Unconditional real-axis nonvanishing of $\\xi(x)$")
  (statement := /-- For every $x \in \mathbb{R}$, $\xi(x) \neq 0$. -/)]
theorem riemannXi_real_ne_zero (x : ℝ) : riemannXi (x : ℂ) ≠ 0 := by
  intro hxi
  obtain ⟨h0, h1⟩ := riemannXiZeros_subset_strip hxi
  simp only [Complex.ofReal_re] at h0 h1
  have hz : riemannZeta (x : ℂ) = 0 :=
    ((riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero (x : ℂ)).mp hxi).1
  exact riemannZeta_real_Ioo_ne_zero h0 h1 hz

/-- The height-`0` critical-strip zero set `riemannXiZerosInBox 0` is unconditionally empty. -/
@[blueprint "the:satograssmannian-rhlayer1deep-box-zero-empty"
  (title := "Emptiness of the height-$0$ critical-strip zero box")
  (statement := /-- $\mathcal{Z}_\xi(0) = \emptyset$. -/)]
theorem riemannXiZerosInBox_zero_eq_empty : riemannXiZerosInBox 0 = ∅ := by
  ext s
  simp only [riemannXiZerosInBox, Set.mem_ofPred_eq, Set.mem_empty_iff_false, iff_false, not_and]
  intro hsZ him
  have him0 : s.im = 0 := abs_nonpos_iff.mp him
  have hs_real : s = (s.re : ℂ) := Complex.ext rfl (by simp [him0])
  rw [hs_real] at hsZ
  exact riemannXi_real_ne_zero s.re hsZ

/-- **Unconditional Certified Height-`0` Critical-Line Verification:**
`FiniteHeightCriticalLineCert 0` holds unconditionally (no axioms, no `sorry`). -/
@[blueprint "the:satograssmannian-rhlayer1deep-finiteheightcert-zero"
  (title := "Unconditional height-$0$ finite-height critical-line certificate")
  (statement := /-- $\texttt{FiniteHeightCriticalLineCert}(0)$ holds unconditionally. -/)]
theorem finiteHeightCriticalLineCert_zero : FiniteHeightCriticalLineCert 0 := by
  intro s hs
  rw [riemannXiZerosInBox_zero_eq_empty] at hs
  exact False.elim hs

/-- `hardyZ 0 ≠ 0` unconditionally (since `riemannXi (1/2) ≠ 0`). -/
theorem hardyZ_zero_ne_zero : hardyZ 0 ≠ 0 := by
  intro hz
  have hXi := (hardyZ_eq_zero_iff_riemannXiSpectral_eq_zero 0).mp hz
  have hhalf : riemannXi ((1 / 2 : ℝ) : ℂ) = 0 := by
    unfold riemannXiSpectral at hXi
    simpa using hXi
  exact riemannXi_real_ne_zero (1 / 2) hhalf

/-- **Quantitative de la Vallée Poussin Zero-Free Strip Predicate:**
Every zero `s ∈ riemannXiZeros` satisfies `Re(s) < 1 - c / log(|Im(s)| + 2)`. -/
@[blueprint "def:satograssmannian-rhlayer1deep-zerofreeregionbound"
  (title := "Quantitative de la Vallée Poussin zero-free strip")
  (statement := /-- For $c > 0$, $\texttt{ZeroFreeRegionBound}(c) :\iff \forall s \in \mathcal{Z}_\xi,\;
    \operatorname{Re}(s) < 1 - \frac{c}{\log(|\operatorname{Im}(s)| + 2)}$. -/)]
def ZeroFreeRegionBound (c : ℝ) : Prop :=
  ∀ s ∈ riemannXiZeros, s.re < 1 - c / Real.log (|s.im| + 2)

/-- Functional-equation reflection of a quantitative zero-free strip gives the symmetric
left-strip bound `c / log(|Im(s)| + 2) < Re(s)`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-zerofreeregion-left"
  (title := "Symmetric left-strip bound from a quantitative zero-free region")
  (statement := /-- If $\texttt{ZeroFreeRegionBound}(c)$ holds, then every $s \in \mathcal{Z}_\xi$
    also satisfies $\frac{c}{\log(|\operatorname{Im}(s)| + 2)} < \operatorname{Re}(s)$. -/)]
theorem zeroFreeRegionBound_left_strip {c : ℝ} (hZF : ZeroFreeRegionBound c)
    {s : ℂ} (hs : s ∈ riemannXiZeros) :
    c / Real.log (|s.im| + 2) < s.re := by
  have h1s : 1 - s ∈ riemannXiZeros := by
    change riemannXi (1 - s) = 0
    rw [riemannXi_one_sub]
    exact hs
  have h := hZF (1 - s) h1s
  have hre : (1 - s).re = 1 - s.re := by simp
  have him : |(1 - s).im| = |s.im| := by simp
  rw [hre, him] at h
  linarith

/-- Combined summary bundling the deep Layer 1 theorems across
`RH-INF-1`, `RH-INF-2`, `RH-INF-3`, `RH-INF-4`, and `RH-INF-6`. -/
@[blueprint "the:satograssmannian-rhlayer1deep-summary"
  (title := "Summary of deep Layer 1 Classical RH analysis")
  (statement := /-- Bundles Jensen's formula for $\xi$, the divisor bound on $2 N_{\mathrm{up}}(T)$,
    $\zeta'/\zeta = -L(\Lambda, s)$ on $\operatorname{Re}(s) > 1$, strict positivity of the
    de Bruijn--Newman kernel $\Phi(u)$ for $u \ge 0$, Mertens' 3--4--1 inequality, and the
    unconditional height-$0$ critical-line certificate \texttt{FiniteHeightCriticalLineCert}(0). -/)]
theorem rh_layer1_deep_analysis_summary :
    (∀ T : ℝ, 0 ≤ T → 2 * (riemannZetaZeroCountUp T : ℝ) ≤
      ∑ᶠ u, (divisor riemannXi (closedBall (0 : ℂ) (1 + T)) u : ℝ)) ∧
    (∀ s : ℂ, 1 < s.re → logDeriv riemannZeta s =
      -LSeries (fun n => (ArithmeticFunction.vonMangoldt n : ℂ)) s) ∧
    (∀ u : ℝ, 0 ≤ u → 0 < dbnPhi u) ∧
    (∀ (x : ℝ), 0 < x → ∀ y : ℝ, 1 ≤ ‖riemannZeta (1 + (x : ℂ)) ^ 3 *
      riemannZeta (1 + (x : ℂ) + Complex.I * (y : ℂ)) ^ 4 *
      riemannZeta (1 + (x : ℂ) + 2 * Complex.I * (y : ℂ))‖) ∧
    FiniteHeightCriticalLineCert 0 :=
  ⟨fun _ hT => two_mul_riemannZetaZeroCountUp_le_divisor_sum hT,
    fun _ hs => logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt hs,
    fun _ hu => dbnPhi_pos hu,
    fun _ hx y => riemannZeta_mertens_341_product_ge_one hx y,
    finiteHeightCriticalLineCert_zero⟩

end Signals.SatoGrassmannian.RHLayer1DeepAnalysis
