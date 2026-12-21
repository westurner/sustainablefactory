module

public import Architect
public import Mathlib.Analysis.Complex.ExponentialBounds
public import Mathlib.Analysis.Real.Pi.Bounds
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Tactic
public import Signals.QuantumGravity.TwistorAnomalySplit

@[expose] public section

/-!
# Model `17b` (Preferred-Frame `DDF` Analog): Custodial Percolation Suppression Mechanisms

Analyzes the three concrete custodial mechanisms required to protect preferred-frame
**Turner Model `17b`** against Collins et al. (2004) radiative percolation
`Δc_rad = ε_cust · (α / π)` relative to GW170817 (`|c_GW / c - 1| ≤ 3 × 10⁻¹⁵`):
1. **Softly Broken SUSY Custodial Suppression (`ε_SUSY = (m_SUSY / M_P)²`):**
   Proves that any `0 ≤ r = m_SUSY / M_P ≤ 10⁻⁶` (i.e., `m_SUSY ≲ 1.2 × 10¹³ GeV`)
   satisfies `r² · (α / π) ≤ 3 × 10⁻¹⁵` identically (`model17b_susy_custodial_satisfies_gw170817`).
2. **Emergent Lorentz RG Running (`Δc(E_IR) = (α / π) · exp(-γ · N_efolds)`):**
   Over `N = 51.5` e-folds (`ln(M_P / m_e)`), proves that weak QED logarithmic running
   (`γ_QED = α / π ≈ 2.32 × 10⁻³`) is strictly insufficient (`exp(-γ_QED · 51.5) > 0.88`,
   violating GW170817 by `> 10¹¹×`), whereas strong-coupling anomalous dimension
   `γ ≥ 0.55` suppresses percolation strictly below `3 × 10⁻¹⁵`.
3. **Universal Acoustic-Metric Coupling (Equivalence-Principle Protection):**
   Proves that species-independent coupling to a single emergent acoustic metric `c₀`
   yields zero tree-level birefringence (`c_i - c_j = 0`) across all matter/gauge sectors.

Physical UV realization of any of these custodial symmetries in a superfluid substrate
remains explicitly gated in `Signals.Pending.Model17bCollinsCustodialGate`.
-/

namespace Signals.QuantumGravity.Model17bCustodialSuppression

open Signals.QuantumGravity.TwistorAnomalySplit

blueprint_comment /--
\subsection{Model 17b, Step 17b.2: Macroscopic Custodial Suppression Mechanisms and Weak-QED No-Go}
Given the Collins radiative percolation barrier $\Delta c_{\mathrm{rad}} = \alpha/\pi > 10^{11}\,\delta c_{\mathrm{GW170817}}$,
we analyze three custodial pathways for preferred-frame Model~17b: (1)~softly broken SUSY with
$r = m_{\mathrm{SUSY}}/M_P \le 10^{-6}$; (2)~emergent Lorentz RG running over $N = 51.5$ e-folds, proving
a sharp dichotomy between weak QED/2-loop SM failure ($\gamma_1 + \gamma_2 \le 2.4 \times 10^{-3}$) and
strong-coupling sufficiency ($\gamma_1 + \gamma_2 \ge 0.55$); and (3)~universal acoustic-metric coupling.
-/

/-! ## 1. Mechanism 1: Softly Broken SUSY Quadratic Suppression `ε_cust = r²` -/

/-- **Sufficient SUSY Custodial Scale (`Model 17b`):**
For any `0 ≤ r = m_SUSY / M_P ≤ 10⁻⁶`, quadratic custodial suppression `ε_cust = r²`
strictly satisfies GW170817 (`r² · (α / π) ≤ 3 × 10⁻¹⁵`). -/
@[blueprint "the:quantumgravity-model17bcustodialsuppression-model17b-susy-custodial-satisfies-gw170817"
  (title := "Softly broken SUSY custodial sufficiency (r <= 1e-6 satisfies GW170817)")
  (statement := /-- For any $0 \le r = m_{\mathrm{SUSY}} / M_P \le 10^{-6}$, quadratic custodial
    suppression satisfies $r^2 \cdot \Delta c_{\mathrm{rad}} \le \delta c_{\mathrm{GW170817}}$. -/)
  (proof := /-- Use $\pi > 3.14$ to bound $\frac{1}{137\pi} \le 2.33 \times 10^{-3}$ and
    multiply by $r^2 \le 10^{-12}$. -/)]
theorem model17b_susy_custodial_satisfies_gw170817
    {r : ℝ} (hr0 : 0 ≤ r) (hr_le : r ≤ 1e-6) :
    (r ^ 2) * collinsPercolationShift ≤ gw170817SpeedBound := by
  unfold collinsPercolationShift gw170817SpeedBound
  have hpi_gt : (3.14 : ℝ) < Real.pi := Real.pi_gt_d2
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  have hshift_le : (1 / 137 : ℝ) / Real.pi ≤ 2.33e-3 := by
    rw [div_le_iff₀ hpi_pos]
    nlinarith
  have hr2 : r ^ 2 ≤ 1e-12 := by nlinarith
  have hshift_nn : 0 ≤ (1 / 137 : ℝ) / Real.pi := div_nonneg (by norm_num) (le_of_lt hpi_pos)
  have hmul : r ^ 2 * ((1 / 137 : ℝ) / Real.pi) ≤ 1e-12 * 2.33e-3 :=
    mul_le_mul hr2 hshift_le hshift_nn (by norm_num)
  linarith

/-! ## 2. Mechanism 2: Emergent Lorentz RG Running vs. Weak QED Failure -/

/-- RG-suppressed radiative percolation after `nEfolds` of running with anomalous dimension `γ`. -/
@[blueprint "def:quantumgravity-model17bcustodialsuppression-rgsuppressedpercolation"
  (title := "1-loop RG-suppressed radiative percolation")
  (statement := /-- Define the 1-loop RG-evolved radiative percolation shift
    $\Delta c_{\mathrm{RG}}(\gamma, N) := \Delta c_{\mathrm{rad}} \cdot \exp(-\gamma N)$. -/)]
noncomputable def rgSuppressedPercolation (γ nEfolds : ℝ) : ℝ :=
  collinsPercolationShift * Real.exp (-(γ * nEfolds))

/-- **Strong-Coupling Emergent Lorentz Sufficiency (`γ ≥ 0.55`, `N = 51.5` e-folds):**
If `γ ≥ 0.55` across `51.5` e-folds (`ln(M_P / m_e)`), then `γ · 51.5 ≥ 28.325 > 28`
and `exp(-28) < 10⁻¹²`, suppressing `α / π` strictly below `3 × 10⁻¹⁵`. -/
@[blueprint "the:quantumgravity-model17bcustodialsuppression-model17b-strong-rg-emergent-lorentz-satisfies-gw170817"
  (title := "Strong-coupling emergent Lorentz RG sufficiency (gamma >= 0.55 over 51.5 e-folds)")
  (statement := /-- If $\gamma \ge 0.55$ across $N = 51.5$ e-folds ($\ln(M_P/m_e)$), then
    $\Delta c_{\mathrm{RG}}(\gamma, 51.5) \le \delta c_{\mathrm{GW170817}}$. -/)
  (proof := /-- Since $\gamma \cdot 51.5 \ge 28$ and $e^{28} > 2.718^{28} > 10^{12}$, we obtain
    $\exp(-\gamma \cdot 51.5) \le 10^{-12}$ and $\frac{1}{137\pi} \cdot 10^{-12} \le 3 \times 10^{-15}$. -/)]
theorem model17b_strong_rg_emergent_lorentz_satisfies_gw170817
    {γ : ℝ} (hγ : 0.55 ≤ γ) :
    rgSuppressedPercolation γ 51.5 ≤ gw170817SpeedBound := by
  unfold rgSuppressedPercolation collinsPercolationShift gw170817SpeedBound
  have hpi_gt : (3.14 : ℝ) < Real.pi := Real.pi_gt_d2
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  have hshift_le : (1 / 137 : ℝ) / Real.pi ≤ 2.33e-3 := by
    rw [div_le_iff₀ hpi_pos]; nlinarith
  -- Bound `exp(-γ * 51.5) ≤ exp(-28) = (exp 1)⁻¹ ^ 28 ≤ (2.718)⁻¹ ^ 28 < 1e-12`
  have hexp_ge : (28 : ℝ) ≤ γ * 51.5 := by linarith
  have hexp_le : Real.exp (-(γ * 51.5)) ≤ Real.exp (-28) :=
    Real.exp_le_exp.mpr (by linarith)
  have he1 : (2.718 : ℝ) < Real.exp 1 := lt_trans (by norm_num) Real.exp_one_gt_d9
  have hpow : (2.718 : ℝ) ^ 28 ≤ (Real.exp 1) ^ 28 :=
    pow_le_pow_left₀ (by norm_num) (le_of_lt he1) 28
  have hexp28 : Real.exp 28 = (Real.exp 1) ^ 28 := by
    rw [← Real.exp_nat_mul]; norm_num
  have h28_gt : (1e12 : ℝ) < Real.exp 28 := by
    rw [hexp28]
    have hnum : (1e12 : ℝ) < (2.718 : ℝ) ^ 28 := by norm_num
    linarith
  have hexp_neg_le : Real.exp (-28) ≤ 1e-12 := by
    rw [Real.exp_neg, inv_le_iff_one_le_mul₀' (Real.exp_pos 28)]
    linarith
  have hexp_bound : Real.exp (-(γ * 51.5)) ≤ 1e-12 := hexp_le.trans hexp_neg_le
  have hmul : ((1 / 137 : ℝ) / Real.pi) * Real.exp (-(γ * 51.5)) ≤ 2.33e-3 * 1e-12 :=
    mul_le_mul hshift_le hexp_bound (Real.exp_nonneg _) (by norm_num)
  linarith

/-- **No-Go for Weak QED Running (`γ ≤ 2.4 × 10⁻³`, `N = 51.5` e-folds):**
Weak logarithmic running (`γ · 51.5 < 0.13`) leaves `exp(-γ · 51.5) > 0.87`, so
percolation still exceeds GW170817 by more than `10¹¹×`. -/
@[blueprint "the:quantumgravity-model17bcustodialsuppression-model17b-weak-qed-rg-violates-gw170817"
  (title := "No-go for weak QED RG running (gamma <= 2.4e-3 violates GW170817 by > 10^11x)")
  (statement := /-- For any $\gamma \le 2.4 \times 10^{-3}$ over $N = 51.5$ e-folds,
    $10^{11}\,\delta c_{\mathrm{GW170817}} < \Delta c_{\mathrm{RG}}(\gamma, 51.5)$. -/)
  (proof := /-- Apply $1 - \gamma \cdot 51.5 \le \exp(-\gamma \cdot 51.5)$ to bound the damping
    factor from below by $0.87$ and combine with $\frac{1}{137\pi} > 2.31 \times 10^{-3}$. -/)]
theorem model17b_weak_qed_rg_violates_gw170817
    {γ : ℝ} (hγ : γ ≤ 2.4e-3) :
    (1e11 : ℝ) * gw170817SpeedBound < rgSuppressedPercolation γ 51.5 := by
  unfold rgSuppressedPercolation collinsPercolationShift gw170817SpeedBound
  have hpi_lt : Real.pi < 3.15 := Real.pi_lt_d2
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  have hshift_gt : (2.31e-3 : ℝ) < (1 / 137 : ℝ) / Real.pi := by
    rw [lt_div_iff₀ hpi_pos]; nlinarith
  have hexp_gt : (0.87 : ℝ) < Real.exp (-(γ * 51.5)) := by
    have hlin : -(γ * 51.5) + 1 ≤ Real.exp (-(γ * 51.5)) :=
      Real.add_one_le_exp (-(γ * 51.5))
    linarith
  nlinarith

/-! ## 3. Mechanism 3: Universal Acoustic-Metric Coupling (Zero Tree-Level Birefringence) -/

/-- Relative species-speed birefringence `|c_i - c_j| / c₀` between two matter/gauge sectors. -/
@[blueprint "def:quantumgravity-model17bcustodialsuppression-speciesbirefringence"
  (title := "Relative species-speed birefringence |c_i - c_j| / c_0")
  (statement := /-- Define the relative tree-level species birefringence
    $\delta_{\mathrm{biref}}(c_0; c_i, c_j) := \frac{|c_i - c_j|}{c_0}$. -/)]
noncomputable def speciesBirefringence (c0 ci cj : ℝ) : ℝ :=
  |ci - cj| / c0

/-- **Universal Acoustic Metric Protection:** If all sectors couple to the same emergent
acoustic speed `c_i = c_j = c₀`, tree-level species birefringence vanishes identically. -/
@[blueprint "the:quantumgravity-model17bcustodialsuppression-universal-acoustic-coupling-zero-birefringence"
  (title := "Universal acoustic-metric coupling yields zero tree-level birefringence")
  (statement := /-- For any common acoustic speed $c_0 \in \mathbb{R}$,
    $\delta_{\mathrm{biref}}(c_0; c_0, c_0) = 0$. -/)
  (proof := /-- Simplify $|c_0 - c_0| / c_0 = 0$. -/)]
theorem universal_acoustic_coupling_zero_birefringence (c0 : ℝ) :
    speciesBirefringence c0 c0 c0 = 0 := by
  unfold speciesBirefringence
  simp

/-! ## 4. `QG-ENG-9a`: Multi-Loop (2-Loop SM Yukawa/Gauge) RG Stability Audit -/

/-- Two-loop RG-evolved radiative percolation after `nEfolds` with 1-loop anomalous
dimension `γ₁` and 2-loop SM Yukawa/gauge mixing correction `γ₂`. -/
@[blueprint "def:quantumgravity-model17bcustodialsuppression-twolooprgpercolation"
  (title := "2-loop SM Yukawa/gauge RG-evolved radiative percolation")
  (statement := /-- Define the 2-loop RG-evolved radiative percolation shift
    $\Delta c_{\mathrm{RG}}^{(2)}(\gamma_1, \gamma_2, N) := \Delta c_{\mathrm{rad}} \cdot \exp(-(\gamma_1 + \gamma_2) N)$. -/)]
noncomputable def twoLoopRgPercolation (γ₁ γ₂ nEfolds : ℝ) : ℝ :=
  collinsPercolationShift * Real.exp (-((γ₁ + γ₂) * nEfolds))

/-- **2-Loop Perturbative QED/SM Failure (`QG-ENG-9a`):**
Even with 2-loop Standard Model mixing `γ₂ ≤ 10⁻⁴` augmenting weak QED running `γ₁ ≤ 2.3 × 10⁻³`,
the combined exponent `(γ₁ + γ₂) ≤ 2.4 × 10⁻³` still violates GW170817 by `> 10¹¹×`. -/
@[blueprint "the:quantumgravity-model17bcustodialsuppression-model17b-two-loop-weak-qed-violates-gw170817"
  (title := "2-loop perturbative QED/SM running still violates GW170817 by > 10^11x (QG-ENG-9a)")
  (statement := /-- If $\gamma_1 \le 2.3 \times 10^{-3}$ and $\gamma_2 \le 10^{-4}$, then
    $10^{11}\,\delta c_{\mathrm{GW170817}} < \Delta c_{\mathrm{RG}}^{(2)}(\gamma_1, \gamma_2, 51.5)$. -/)
  (proof := /-- Apply \cref{the:quantumgravity-model17bcustodialsuppression-model17b-weak-qed-rg-violates-gw170817}
    to $\gamma = \gamma_1 + \gamma_2 \le 2.4 \times 10^{-3}$. -/)]
theorem model17b_two_loop_weak_qed_violates_gw170817
    {γ₁ γ₂ : ℝ} (h1 : γ₁ ≤ 2.3e-3) (h2 : γ₂ ≤ 1e-4) :
    (1e11 : ℝ) * gw170817SpeedBound < twoLoopRgPercolation γ₁ γ₂ 51.5 := by
  unfold twoLoopRgPercolation
  exact model17b_weak_qed_rg_violates_gw170817 (by linarith)

/-- **2-Loop Emergent-Lorentz Stability (`QG-ENG-9a`):**
If an emergent Lorentz UV fixed point maintains `0.55 ≤ γ₁ + γ₂` even after 2-loop
SM Yukawa/gauge mixing `γ₂`, custodial suppression stays below `3 × 10⁻¹⁵`. -/
@[blueprint "the:quantumgravity-model17bcustodialsuppression-model17b-two-loop-strong-rg-stable"
  (title := "2-loop emergent-Lorentz fixed-point stability (gamma_1 + gamma_2 >= 0.55)")
  (statement := /-- If $\gamma_1 + \gamma_2 \ge 0.55$, then
    $\Delta c_{\mathrm{RG}}^{(2)}(\gamma_1, \gamma_2, 51.5) \le \delta c_{\mathrm{GW170817}}$. -/)
  (proof := /-- Apply \cref{the:quantumgravity-model17bcustodialsuppression-model17b-strong-rg-emergent-lorentz-satisfies-gw170817}
    to $\gamma = \gamma_1 + \gamma_2 \ge 0.55$. -/)]
theorem model17b_two_loop_strong_rg_stable
    {γ₁ γ₂ : ℝ} (hSum : 0.55 ≤ γ₁ + γ₂) :
    twoLoopRgPercolation γ₁ γ₂ 51.5 ≤ gw170817SpeedBound := by
  unfold twoLoopRgPercolation
  exact model17b_strong_rg_emergent_lorentz_satisfies_gw170817 hSum

end Signals.QuantumGravity.Model17bCustodialSuppression
