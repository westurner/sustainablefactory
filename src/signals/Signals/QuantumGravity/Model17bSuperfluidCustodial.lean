import Architect
import Mathlib.Analysis.SpecialFunctions.Sqrt
import Mathlib.Tactic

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

/-- Upper and lower acoustic squared-speed eigenvalues `c_±²` of the coupled two-component
superfluid dispersion matrix `[[c₁², g], [g, c₂²]]`. -/
@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-superfluideigenspeedsqplus" (title := "quantumgravity-model17bsuperfluidcustodial: superfluidEigenSpeedSqPlus")]
def superfluidEigenSpeedSqPlus (c1Sq c2Sq g : ℝ) : ℝ :=
  (c1Sq + c2Sq) / 2 + Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2)

@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-superfluideigenspeedsqminus" (title := "quantumgravity-model17bsuperfluidcustodial: superfluidEigenSpeedSqMinus")]
def superfluidEigenSpeedSqMinus (c1Sq c2Sq g : ℝ) : ℝ :=
  (c1Sq + c2Sq) / 2 - Real.sqrt (((c1Sq - c2Sq) / 2) ^ 2 + g ^ 2)

/-- **Exact `ℤ₂`-Symmetric Eigen-Speed Splitting:**
When `c₁² = c₂² = c₀²`, the branch splitting equals `2 |g|` identically. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-z2-symmetric-coupling-splitting-exact" (title := "quantumgravity-model17bsuperfluidcustodial: z2_symmetric_coupling_splitting_exact")]
theorem z2_symmetric_coupling_splitting_exact (c0Sq g : ℝ) :
    superfluidEigenSpeedSqPlus c0Sq c0Sq g - superfluidEigenSpeedSqMinus c0Sq c0Sq g =
      2 * |g| := by
  unfold superfluidEigenSpeedSqPlus superfluidEigenSpeedSqMinus
  have h0 : ((c0Sq - c0Sq) / 2) ^ 2 + g ^ 2 = g ^ 2 := by ring
  rw [h0, Real.sqrt_sq_eq_abs]
  ring

/-- **Exact `ℤ₂` + Zero-Mixing Light-Cone Locking:**
When `c₁² = c₂² = c₀²` and `g = 0`, both acoustic branches lock to `c₀²` identically. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-z2-two-component-eigen-speeds-locked" (title := "quantumgravity-model17bsuperfluidcustodial: z2_two_component_eigen_speeds_locked")]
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
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-z2-coupling-tolerance-of-gw170817" (title := "quantumgravity-model17bsuperfluidcustodial: z2_coupling_tolerance_of_gw170817")]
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
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-general-two-component-splitting-ge-both" (title := "quantumgravity-model17bsuperfluidcustodial: general_two_component_splitting_ge_both")]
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
@[blueprint "def:quantumgravity-model17bsuperfluidcustodial-livdispersionsq" (title := "quantumgravity-model17bsuperfluidcustodial: livDispersionSq")]
def livDispersionSq (c0 kUV eta1 eta2 k : ℝ) : ℝ :=
  c0 ^ 2 * k ^ 2 + eta1 * (k ^ 3 / kUV) + eta2 * (k ^ 4 / kUV ^ 2)

/-- **Spatial Parity Kills Linear LIV (`η₁ = 0`):**
If `ω²(-k) = ω²(k)` for all `k` with `k_UV ≠ 0`, then `η₁ = 0` identically. -/
@[blueprint "the:quantumgravity-model17bsuperfluidcustodial-parity-invariance-kills-linear-liv" (title := "quantumgravity-model17bsuperfluidcustodial: parity_invariance_kills_linear_liv")]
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

end

end Signals.QuantumGravity.Model17bSuperfluidCustodial
