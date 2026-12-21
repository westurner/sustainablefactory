module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Sqrt
public import Mathlib.Tactic

@[expose] public section

/-!
# Model `17b`: Superfluid Substrate Custodial Microphysics (`ℤ₂` Locking & Parity-Protected LIV)

Formalizes the microphysical custodial constraints for a two-component superfluid (`φ, ϕ`)
substrate realization of **Turner Model `17b`**:
1. **Two-Component Acoustic Eigen-Speeds (`c_+²`, `c_-²`):**
   For the symmetric `2 × 2` acoustic squared-speed matrix `[[c₁², g], [g, c₂²]]`, proves
   that under `ℤ₂` exchange symmetry (`c₁ = c₂ = c₀`):
   - Exact eigen-speed splitting is `c_+² - c_-² = 2 |g|` (`z2_symmetric_coupling_splitting_exact`).
   - Vanishing velocity-mixing (`g = 0`) locks both branches identically (`c_+² = c_-² = c₀²`).
   - Bounding relative squared-speed splitting `2 |g| / c₀² ≤ 6 × 10⁻¹⁵` enforces the exact
     microphysical coupling tolerance `|g| / c₀² ≤ 3 × 10⁻¹⁵`.
2. **Spatial Parity Elimination of Linear LIV (`η₁ = 0`):**
   Proves that any dispersion law `ω²(k) = c₀² k² + η₁ k³ / k_UV + η₂ k⁴ / k_UV²` invariant
   under spatial parity `k ↦ -k` forces `η₁ = 0` identically (`parity_invariance_kills_linear_liv`),
   automatically satisfying LHAASO linear LIV bounds (`E_QG,1 > 10 E_P`).

Physical realization of `|g| / c₀² ≤ 3 × 10⁻¹⁵` in an actual condensed-matter or cosmological
superfluid substrate remains tracked in `Signals.Pending.Model17bCollinsCustodialGate`.
-/

namespace Signals.QuantumGravity.Model17bSuperfluidCustodial

noncomputable section

blueprint_comment /--
\subsection{Model 17b, Step 17b.3: Two-Component Superfluid Microphysics, Parity Protection, PPN Bounds, and No-Go Obstruction}
We formalize the microphysical custodial constraints for a two-component $(\varphi, \phi)$ superfluid
realization of Model~17b: exact $\mathbb{Z}_2$ acoustic eigen-speed splitting $c_+^2 - c_-^2 = 2|g|$,
the no-cancellation bound $c_+^2 - c_-^2 \ge \max(|c_1^2 - c_2^2|, 2|g|)$, spatial parity elimination
of linear LIV ($\eta_1 = 0$), PPN $\alpha_1, \alpha_2$ guarantees, and the formal two-component no-go
obstruction against GW170817.
-/

/-- Upper and lower acoustic squared-speed eigenvalues `c_±²` of the coupled two-component
superfluid dispersion matrix `[[c₁², g], [g, c₂²]]`. -/
@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-superfluideigenspeedsqplus"
  (title := "Upper acoustic squared-speed eigenvalue c_+^2 of coupled two-component superfluid")
  (statement := /-- Define the upper eigenvalue of $\begin{pmatrix} c_1^2 & g \\ g & c_2^2 \end{pmatrix}$:
    $c_+^2(c_1^2, c_2^2, g) := \frac{c_1^2 + c_2^2}{2} + \sqrt{\left(\frac{c_1^2 - c_2^2}{2}\right)^2 + g^2}$. -/)]
def superfluidEigenSpeedSqPlus (c1Sq c2Sq g : ℝ) : ℝ :=
  (c1Sq + c2Sq) / 2 + Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2)

@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-superfluideigenspeedsqminus"
  (title := "Lower acoustic squared-speed eigenvalue c_-^2 of coupled two-component superfluid")
  (statement := /-- Define the lower eigenvalue of $\begin{pmatrix} c_1^2 & g \\ g & c_2^2 \end{pmatrix}$:
    $c_-^2(c_1^2, c_2^2, g) := \frac{c_1^2 + c_2^2}{2} - \sqrt{\left(\frac{c_1^2 - c_2^2}{2}\right)^2 + g^2}$. -/)]
def superfluidEigenSpeedSqMinus (c1Sq c2Sq g : ℝ) : ℝ :=
  (c1Sq + c2Sq) / 2 - Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2)

/-- **Exact `ℤ₂`-Symmetric Eigen-Speed Splitting:**
When `c₁² = c₂² = c₀²`, the branch splitting equals `2 |g|` identically. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-z2-symmetric-coupling-splitting-exact"
  (title := "Exact Z_2-symmetric acoustic eigen-speed splitting c_+^2 - c_-^2 = 2|g|")
  (statement := /-- When $c_1^2 = c_2^2 = c_0^2$, the acoustic branch splitting obeys
    $c_+^2(c_0^2, c_0^2, g) - c_-^2(c_0^2, c_0^2, g) = 2|g|$ identically. -/)
  (proof := /-- Simplify $\sqrt{0 + g^2} = |g|$. -/)]
theorem z2_symmetric_coupling_splitting_exact (c0Sq g : ℝ) :
    superfluidEigenSpeedSqPlus c0Sq c0Sq g - superfluidEigenSpeedSqMinus c0Sq c0Sq g =
      2 * |g| := by
  unfold superfluidEigenSpeedSqPlus superfluidEigenSpeedSqMinus
  have h0 : ((c0Sq - c0Sq) / 2) ^ 2 + g ^ 2 = g ^ 2 := by ring
  rw [h0, Real.sqrt_sq_eq_abs]
  ring

/-- **Exact `ℤ₂` + Zero-Mixing Light-Cone Locking:**
When `c₁² = c₂² = c₀²` and `g = 0`, both acoustic branches lock to `c₀²` identically. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-z2-two-component-eigen-speeds-locked"
  (title := "Exact Z_2 + zero-mixing light-cone locking c_+^2 = c_-^2 = c_0^2")
  (statement := /-- When $c_1^2 = c_2^2 = c_0^2$ and $g = 0$, both acoustic branches lock
    identically to $c_0^2$: $c_+^2(c_0^2, c_0^2, 0) = c_-^2(c_0^2, c_0^2, 0) = c_0^2$. -/)
  (proof := /-- Substitute $g = 0$ and $\sqrt{0} = 0$. -/)]
theorem z2_two_component_eigen_speeds_locked (c0Sq : ℝ) :
    superfluidEigenSpeedSqPlus c0Sq c0Sq 0 = c0Sq ∧
      superfluidEigenSpeedSqMinus c0Sq c0Sq 0 = c0Sq := by
  unfold superfluidEigenSpeedSqPlus superfluidEigenSpeedSqMinus
  have h0 : ((c0Sq - c0Sq) / 2) ^ 2 + (0 : ℝ) ^ 2 = 0 := by ring
  rw [h0, Real.sqrt_zero]
  constructor <;> ring

/-- **Microphysical Coupling Tolerance (`Model 17b`):**
Bounding the relative squared-speed splitting `(c_+² - c_-²) / c₀² ≤ 6 × 10⁻¹⁵`
forces `|g| / c₀² ≤ 3 × 10⁻¹⁵`. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-z2-coupling-tolerance-of-gw170817"
  (title := "Microphysical coupling tolerance |g| / c_0^2 <= 3e-15 from GW170817")
  (statement := /-- If $c_0^2 > 0$ and $(c_+^2(c_0^2, c_0^2, g) - c_-^2(c_0^2, c_0^2, g))/c_0^2 \le 6 \times 10^{-15}$,
    then $|g|/c_0^2 \le 3 \times 10^{-15}$. -/)
  (proof := /-- Rewrite the numerator as $2|g|$ via
    \cref{the:quantumgravity-model17bsuperfluidcustodial-z2-symmetric-coupling-splitting-exact}
    and divide by $2$. -/)]
theorem z2_coupling_tolerance_of_gw170817 {c0Sq g : ℝ} (_hc0 : 0 < c0Sq)
    (hBound : (superfluidEigenSpeedSqPlus c0Sq c0Sq g -
      superfluidEigenSpeedSqMinus c0Sq c0Sq g) / c0Sq ≤ 6e-15) :
    |g| / c0Sq ≤ 3e-15 := by
  rw [z2_symmetric_coupling_splitting_exact] at hBound
  have hEq : (2 * |g|) / c0Sq = 2 * (|g| / c0Sq) := by ring
  linarith

/-- **No-Cancellation Theorem (`ℤ₂` Detuning vs. Mixing):**
For arbitrary `c₁², c₂², g`, the eigen-speed splitting `c_+² - c_-²` is bounded below
simultaneously by both `|c₁² - c₂²|` and `2 |g|`; detuning and velocity mixing can
never cancel each other. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-general-two-component-splitting-ge-both"
  (title := "No-cancellation theorem: c_+^2 - c_-^2 >= max(|c_1^2 - c_2^2|, 2|g|)")
  (statement := /-- For arbitrary $c_1^2, c_2^2, g \in \mathbb{R}$,
    $|c_1^2 - c_2^2| \le c_+^2 - c_-^2$ and $2|g| \le c_+^2 - c_-^2$; detuning and velocity
    mixing add in quadrature and can never cancel. -/)
  (proof := /-- Bound $\sqrt{((c_1^2 - c_2^2)/2)^2 + g^2}$ from below by each individual leg. -/)]
theorem general_two_component_splitting_ge_both (c1Sq c2Sq g : ℝ) :
    |c1Sq - c2Sq| ≤ superfluidEigenSpeedSqPlus c1Sq c2Sq g - superfluidEigenSpeedSqMinus c1Sq c2Sq g ∧
      2 * |g| ≤ superfluidEigenSpeedSqPlus c1Sq c2Sq g - superfluidEigenSpeedSqMinus c1Sq c2Sq g := by
  unfold superfluidEigenSpeedSqPlus superfluidEigenSpeedSqMinus
  have hdiff :
      ((c1Sq + c2Sq) / 2 + Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2)) -
      ((c1Sq + c2Sq) / 2 - Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2)) =
      2 * Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2) := by ring
  rw [hdiff]
  constructor
  · have h1 : ((c1Sq - c2Sq) / 2) ^ 2 ≤ ((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2 := by nlinarith
    have h2 : |(c1Sq - c2Sq) / 2| ≤ Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2) := by
      rw [← Real.sqrt_sq_eq_abs]; exact Real.sqrt_le_sqrt h1
    have h3 : |(c1Sq - c2Sq) / 2| = |c1Sq - c2Sq| / 2 := by
      rw [abs_div, abs_of_pos (by norm_num : (0 : ℝ) < 2)]
    linarith
  · have h1 : g ^ 2 ≤ ((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2 := by nlinarith
    have h2 : |g| ≤ Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2) := by
      rw [← Real.sqrt_sq_eq_abs]; exact Real.sqrt_le_sqrt h1
    linarith

/-- Quartic Bogoliubov-type dispersion polynomial with possible linear (`η₁`) and
quadratic (`η₂`) Lorentz-invariance-violating terms. -/
@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-livdispersionsq"
  (title := "Quartic Bogoliubov dispersion polynomial with linear/quadratic LIV")
  (statement := /-- Define $\omega^2(k) := c_0^2 k^2 + \eta_1 \frac{k^3}{k_{\mathrm{UV}}} + \eta_2 \frac{k^4}{k_{\mathrm{UV}}^2}$. -/)]
def livDispersionSq (c0 kUV eta1 eta2 k : ℝ) : ℝ :=
  c0 ^ 2 * k ^ 2 + eta1 * (k ^ 3 / kUV) + eta2 * (k ^ 4 / kUV ^ 2)

/-- **Spatial Parity Kills Linear LIV (`η₁ = 0`):**
If `ω²(-k) = ω²(k)` for all `k` with `k_UV ≠ 0`, then `η₁ = 0` identically. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-parity-invariance-kills-linear-liv"
  (title := "Spatial parity invariance eliminates linear LIV (eta_1 = 0)")
  (statement := /-- If $k_{\mathrm{UV}} \ne 0$ and $\omega^2(-k) = \omega^2(k)$ for all $k \in \mathbb{R}$,
    then $\eta_1 = 0$ identically, protecting Model~17b against LHAASO linear LIV bounds. -/)
  (proof := /-- Evaluate $\omega^2(-k_{\mathrm{UV}}) = \omega^2(k_{\mathrm{UV}})$ to obtain
    $2\eta_1 k_{\mathrm{UV}}^2 = 0$, then cancel $k_{\mathrm{UV}}^2 \ne 0$. -/)]
theorem parity_invariance_kills_linear_liv {c0 kUV eta1 eta2 : ℝ} (hk : kUV ≠ 0)
    (hParity : ∀ k : ℝ, livDispersionSq c0 kUV eta1 eta2 (-k) =
      livDispersionSq c0 kUV eta1 eta2 k) :
    eta1 = 0 := by
  have h1 := hParity kUV
  unfold livDispersionSq at h1
  have hdiff : eta1 * (kUV ^ 3 / kUV) = -(eta1 * (kUV ^ 3 / kUV)) := by
    have hpow : (-kUV) ^ 3 = -(kUV ^ 3) := by ring
    have hpow2 : (-kUV) ^ 2 = kUV ^ 2 := by ring
    have hpow4 : (-kUV) ^ 4 = kUV ^ 4 := by ring
    rw [hpow, hpow2, hpow4, neg_div, mul_neg] at h1
    linarith
  have hzero : eta1 * (kUV ^ 3 / kUV) = 0 := by linarith
  have hfrac : kUV ^ 3 / kUV = kUV ^ 2 := by field_simp [hk]
  rw [hfrac] at hzero
  have hk2 : kUV ^ 2 ≠ 0 := pow_ne_zero 2 hk
  exact (mul_eq_zero.mp hzero).resolve_right hk2

/-! ## 3. `QG-ENG-9b`: PPN `α₁, α₂` Suppression & Formal Two-Component No-Go Obstruction -/

/-- Preferred-frame PPN parameter `α₁ = 8 |c₊² - c₋²| / c₀²` induced by two-component splitting. -/
@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-ppnalpha1fromsplitting"
  (title := "Preferred-frame PPN parameter alpha_1 from two-component splitting")
  (statement := /-- Define $\alpha_1 := 8\,(c_+^2 - c_-^2) / c_0^2$. -/)]
def ppnAlpha1FromSplitting (c1Sq c2Sq g c0Sq : ℝ) : ℝ :=
  8 * (superfluidEigenSpeedSqPlus c1Sq c2Sq g - superfluidEigenSpeedSqMinus c1Sq c2Sq g) / c0Sq

/-- Preferred-frame PPN parameter `α₂ = |c₊² - c₋²| / c₀²` induced by two-component splitting. -/
@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-ppnalpha2fromsplitting"
  (title := "Preferred-frame PPN parameter alpha_2 from two-component splitting")
  (statement := /-- Define $\alpha_2 := (c_+^2 - c_-^2) / c_0^2$. -/)]
def ppnAlpha2FromSplitting (c1Sq c2Sq g c0Sq : ℝ) : ℝ :=
  (superfluidEigenSpeedSqPlus c1Sq c2Sq g - superfluidEigenSpeedSqMinus c1Sq c2Sq g) / c0Sq

/-- **PPN `α₁ < 4 × 10⁻⁵` & `α₂ < 2 × 10⁻⁹` Custodial Guarantee (`QG-ENG-9b`):**
Any `ℤ₂`-locked superfluid satisfying the GW170817 splitting tolerance `|g| / c₀² ≤ 3 × 10⁻¹⁵`
automatically satisfies lunar-laser / pulsar PPN bounds `α₁ < 4 × 10⁻⁵` and `α₂ < 2 × 10⁻⁹`. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-z2-superfluid-ppn-alpha12-bounds"
  (title := "PPN alpha_1 < 4e-5 and alpha_2 < 2e-9 guarantee under Z_2 tolerance (QG-ENG-9b)")
  (statement := /-- If $c_0^2 > 0$ and $|g|/c_0^2 \le 3 \times 10^{-15}$, then
    $\alpha_1 < 4 \times 10^{-5}$ and $\alpha_2 < 2 \times 10^{-9}$. -/)
  (proof := /-- Substitute $c_+^2 - c_-^2 = 2|g|$ to obtain $\alpha_1 = 16|g|/c_0^2 \le 4.8 \times 10^{-14}$
    and $\alpha_2 = 2|g|/c_0^2 \le 6 \times 10^{-15}$. -/)]
theorem z2_superfluid_ppn_alpha12_bounds {c0Sq g : ℝ} (_hc0 : 0 < c0Sq)
    (hTol : |g| / c0Sq ≤ 3e-15) :
    ppnAlpha1FromSplitting c0Sq c0Sq g c0Sq < 4e-5 ∧
      ppnAlpha2FromSplitting c0Sq c0Sq g c0Sq < 2e-9 := by
  unfold ppnAlpha1FromSplitting ppnAlpha2FromSplitting
  rw [z2_symmetric_coupling_splitting_exact]
  have h1 : 8 * (2 * |g|) / c0Sq = 16 * (|g| / c0Sq) := by ring
  have h2 : (2 * |g|) / c0Sq = 2 * (|g| / c0Sq) := by ring
  rw [h1, h2]
  exact ⟨by linarith, by linarith⟩

/-- **Formal Two-Component Superfluid No-Go Obstruction (`QG-ENG-9b`):**
For arbitrary `(c₁², c₂², g)` with `c₀² > 0`, if either `ℤ₂` detuning exceeds `6 × 10⁻¹⁵`
or velocity mixing exceeds `3 × 10⁻¹⁵`, then the physical acoustic branch splitting strictly
exceeds GW170817's `6 × 10⁻¹⁵` squared-speed ceiling (`(c₊² - c₋²) / c₀² > 6 × 10⁻¹⁵`). -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-model17b-two-component-no-go-obstruction"
  (title := "Formal two-component superfluid no-go obstruction against GW170817 (QG-ENG-9b)")
  (statement := /-- For any $c_0^2 > 0$ and arbitrary $(c_1^2, c_2^2, g)$, if either
    $|c_1^2 - c_2^2|/c_0^2 > 6 \times 10^{-15}$ or $|g|/c_0^2 > 3 \times 10^{-15}$, then
    $(c_+^2 - c_-^2)/c_0^2 > 6 \times 10^{-15}$, strictly violating GW170817. -/)
  (proof := /-- Apply \cref{the:quantumgravity-model17bsuperfluidcustodial-general-two-component-splitting-ge-both}
    and divide by $c_0^2 > 0$. -/)]
theorem model17b_two_component_no_go_obstruction {c1Sq c2Sq g c0Sq : ℝ} (hc0 : 0 < c0Sq)
    (hFail : 6e-15 < |c1Sq - c2Sq| / c0Sq ∨ 3e-15 < |g| / c0Sq) :
    6e-15 < (superfluidEigenSpeedSqPlus c1Sq c2Sq g -
      superfluidEigenSpeedSqMinus c1Sq c2Sq g) / c0Sq := by
  have hge := general_two_component_splitting_ge_both c1Sq c2Sq g
  rcases hFail with hDet | hMix
  · have hdiv := div_le_div_of_nonneg_right hge.1 (le_of_lt hc0)
    linarith
  · have hdiv := div_le_div_of_nonneg_right hge.2 (le_of_lt hc0)
    have h2 : (2 * |g|) / c0Sq = 2 * (|g| / c0Sq) := by ring
    linarith

end

end Signals.QuantumGravity.Model17bSuperfluidCustodial
