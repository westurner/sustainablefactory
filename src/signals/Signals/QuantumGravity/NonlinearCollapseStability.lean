import Architect
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Tactic

/-!
# 3+1D Nonlinear Backreacted Collapse & Quadrupole (`ℓ = 2`) Stability Model (`QGC-C04`)

Formalizes the sharp stability dichotomy between standard Cauchy horizons (`κ₋ > 0`)
and **Model `17a`** triple-root inner-extremal horizons (`κ₋ = 0`) under nonlinear
quadrupole (`ℓ = 2`) backreaction:
1. `standard_cauchy_horizon_mass_inflation_unbounded`: for any `κ₋ > 0, m₀ > 0`,
   the Poisson–Israel internal mass `m₀ exp(κ₋ v)` exceeds every finite bound `M`.
2. `triple_root_backreacted_mass_globally_bounded`: when `κ₋ = 0` and cumulative
   infalling quadrupole backreaction energy satisfies `0 ≤ E_back(v) ≤ E_max`,
   the backreacted internal mass `m_int(v) = m₀ exp(0 · v) + E_back(v)` stays
   globally bounded by `m₀ + E_max` for all `v ≥ 0`.
3. `bondi_quadrupole_mass_monotone_and_remnant_bounded`: nonnegative radiated
   quadrupole GW energy keeps the exterior Bondi mass non-increasing and bounded
   above the remnant floor `M_rem`.

Full 3+1D nonlinear numerical-relativity PDE evolution without symmetry assumptions
remains tracked in `Signals.Pending.NonsingularDynamicCollapseCertificate`.
-/

namespace Signals.QuantumGravity.NonlinearCollapseStability

noncomputable section

/-- Backreacted internal Misner–Sharp mass `m_int(v) = m₀ exp(κ₋ v) + E_back(v)`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-backreactedinternalmass" (title := "quantumgravity-nonlinearcollapsestability: backreactedInternalMass")]
def backreactedInternalMass (m0 kappaMinus : ℝ) (eBack : ℝ → ℝ) (v : ℝ) : ℝ :=
  m0 * Real.exp (kappaMinus * v) + eBack v

/-- **Unbounded Mass Inflation for Standard Cauchy Horizons (`κ₋ > 0`):**
For any `m₀ > 0, κ₋ > 0`, and nonnegative backreaction `eBack v ≥ 0`, the internal
mass `backreactedInternalMass m0 kappaMinus eBack v` exceeds every finite ceiling `M`. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-standard-cauchy-horizon-mass-inflation-unbounded" (title := "quantumgravity-nonlinearcollapsestability: standard_cauchy_horizon_mass_inflation_unbounded")]
theorem standard_cauchy_horizon_mass_inflation_unbounded
    {m0 kappaMinus : ℝ} (hm0 : 0 < m0) (hk : 0 < kappaMinus)
    (eBack : ℝ → ℝ) (heBack : ∀ v ≥ 0, 0 ≤ eBack v) (M : ℝ) :
    ∃ v ≥ 0, M < backreactedInternalMass m0 kappaMinus eBack v := by
  let v : ℝ := max 0 ((|M| / m0 + 1) / kappaMinus)
  have hv0 : 0 ≤ v := le_max_left _ _
  have hv_ge : (|M| / m0 + 1) / kappaMinus ≤ v := le_max_right _ _
  have hkv : |M| / m0 + 1 ≤ kappaMinus * v := by
    have h1 := mul_le_mul_of_nonneg_left hv_ge (le_of_lt hk)
    rwa [mul_div_cancel₀ _ (ne_of_gt hk)] at h1
  have hexp : |M| / m0 + 1 < Real.exp (kappaMinus * v) := by
    have hlin : kappaMinus * v + 1 ≤ Real.exp (kappaMinus * v) :=
      Real.add_one_le_exp (kappaMinus * v)
    linarith
  have hm_lt : |M| + m0 < m0 * Real.exp (kappaMinus * v) := by
    have h1 := mul_lt_mul_of_pos_left hexp hm0
    have hmul : m0 * (|M| / m0 + 1) = |M| + m0 := by
      field_simp [ne_of_gt hm0]
    rwa [hmul] at h1
  refine ⟨v, hv0, ?_⟩
  unfold backreactedInternalMass
  have hM : M ≤ |M| := le_abs_self M
  linarith [heBack v hv0]

/-- **Global Boundedness on Triple-Root Inner-Extremal Horizons (`κ₋ = 0`):**
When `κ₋ = 0` and cumulative nonlinear quadrupole backreaction satisfies
`0 ≤ eBack v ≤ E_max` for all `v ≥ 0`, the internal mass satisfies
`m0 ≤ backreactedInternalMass m0 0 eBack v ≤ m0 + E_max` for all `v ≥ 0`. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-triple-root-backreacted-mass-globally-bounded" (title := "quantumgravity-nonlinearcollapsestability: triple_root_backreacted_mass_globally_bounded")]
theorem triple_root_backreacted_mass_globally_bounded
    (m0 Emax : ℝ) (eBack : ℝ → ℝ)
    (hNonneg : ∀ v ≥ 0, 0 ≤ eBack v)
    (hBound : ∀ v ≥ 0, eBack v ≤ Emax)
    {v : ℝ} (hv : 0 ≤ v) :
    m0 ≤ backreactedInternalMass m0 0 eBack v ∧
      backreactedInternalMass m0 0 eBack v ≤ m0 + Emax := by
  unfold backreactedInternalMass
  simp only [zero_mul, Real.exp_zero, mul_one]
  exact ⟨by linarith [hNonneg v hv], by linarith [hBound v hv]⟩

/-- Exterior Bondi mass `M_Bondi(v) = M₀ - E_rad(v)` after radiating quadrupole GW energy `E_rad(v)`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-bondiexteriormass" (title := "quantumgravity-nonlinearcollapsestability: bondiExteriorMass")]
def bondiExteriorMass (M0 : ℝ) (eRad : ℝ → ℝ) (v : ℝ) : ℝ :=
  M0 - eRad v

/-- **Quadrupole Bondi Mass Monotonicity & Remnant Floor:**
If radiated quadrupole GW energy `eRad` is monotone non-decreasing and bounded by
`M₀ - M_rem`, then `M_Bondi` is non-increasing and stays `≥ M_rem`. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-bondi-quadrupole-mass-monotone-and-remnant-bounded" (title := "quantumgravity-nonlinearcollapsestability: bondi_quadrupole_mass_monotone_and_remnant_bounded")]
theorem bondi_quadrupole_mass_monotone_and_remnant_bounded
    (M0 Mrem : ℝ) (eRad : ℝ → ℝ)
    (hMono : Monotone eRad)
    (hCap : ∀ v, eRad v ≤ M0 - Mrem)
    {v1 v2 : ℝ} (h12 : v1 ≤ v2) :
    bondiExteriorMass M0 eRad v2 ≤ bondiExteriorMass M0 eRad v1 ∧
      Mrem ≤ bondiExteriorMass M0 eRad v2 := by
  unfold bondiExteriorMass
  exact ⟨by linarith [hMono h12], by linarith [hCap v2]⟩

/-! ## `QG-ENG-11`: 3+1D Regularity, Aretakis Damping, Kerr-Hayward Echoes, & Bohmian Cushion -/

/-- Nonlocal curvature-damped Aretakis transverse transient `|Φ_3(0)| * exp(-γ_nl * v)`
along the degenerate `κ₋ = 0` inner horizon (`QG-ENG-11b`). -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-aretakisnonlocaltransient" (title := "quantumgravity-nonlinearcollapsestability: aretakisNonlocalTransient")]
def aretakisNonlocalTransient (amp0 gammaNl v : ℝ) : ℝ :=
  amp0 * Real.exp (-(gammaNl * v))

/-- **`QG-ENG-11b` Nonlocal Exponential Decay of Degenerate-Horizon Transients:**
For `amp0 ≥ 0, gammaNl > 0`, and `0 ≤ v1 ≤ v2`, the transverse Aretakis transient
decays monotonically and stays globally bounded by `amp0`. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-aretakis-nonlocal-damping-decays" (title := "quantumgravity-nonlinearcollapsestability: aretakis_nonlocal_damping_decays")]
theorem aretakis_nonlocal_damping_decays
    {amp0 gammaNl v1 v2 : ℝ} (ha : 0 ≤ amp0) (hg : 0 < gammaNl) (hv1 : 0 ≤ v1) (h12 : v1 ≤ v2) :
    0 ≤ aretakisNonlocalTransient amp0 gammaNl v2 ∧
      aretakisNonlocalTransient amp0 gammaNl v2 ≤ aretakisNonlocalTransient amp0 gammaNl v1 ∧
      aretakisNonlocalTransient amp0 gammaNl v1 ≤ amp0 := by
  unfold aretakisNonlocalTransient
  have hexp_nn : 0 ≤ Real.exp (-(gammaNl * v2)) := Real.exp_nonneg _
  have hexp_le : Real.exp (-(gammaNl * v2)) ≤ Real.exp (-(gammaNl * v1)) :=
    Real.exp_le_exp.mpr (by nlinarith)
  have hexp_le1 : Real.exp (-(gammaNl * v1)) ≤ 1 := by
    rw [Real.exp_le_one_iff]; nlinarith
  exact ⟨mul_nonneg ha hexp_nn, mul_le_mul_of_nonneg_left hexp_le ha,
    by nlinarith⟩

/-- Rotating Kerr–Hayward / Inner-Extremal horizonless core light-ring echo delay (`QG-ENG-11c`):
`Δt_echo(r₊, r₋, a_*, ε) = 2 (r₊ - r₋) ln(1 / ε) / (1 - a_*²)`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-kerrhaywardechodelay" (title := "quantumgravity-nonlinearcollapsestability: kerrHaywardEchoDelay")]
def kerrHaywardEchoDelay (rPlus rMinus aStar eps : ℝ) : ℝ :=
  2 * (rPlus - rMinus) * Real.log (1 / eps) / (1 - aStar ^ 2)

/-- **`QG-ENG-11c` Rotating Kerr–Hayward Echo Delay Positivity & Compactness Scaling:**
For `r₋ < r₊`, `0 ≤ a_* < 1`, and `0 < ε₂ ≤ ε₁ < 1`, the echo delay is strictly positive
and increases monotonically as the core compactness gap `ε → 0⁺`. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-kerr-hayward-echo-delay-pos-and-monotone" (title := "quantumgravity-nonlinearcollapsestability: kerr_hayward_echo_delay_pos_and_monotone")]
theorem kerr_hayward_echo_delay_pos_and_monotone
    {rPlus rMinus aStar eps1 eps2 : ℝ}
    (hr : rMinus < rPlus) (ha0 : 0 ≤ aStar) (ha1 : aStar < 1)
    (he2 : 0 < eps2) (he12 : eps2 ≤ eps1) (he1 : eps1 < 1) :
    0 < kerrHaywardEchoDelay rPlus rMinus aStar eps1 ∧
      kerrHaywardEchoDelay rPlus rMinus aStar eps1 ≤
        kerrHaywardEchoDelay rPlus rMinus aStar eps2 := by
  unfold kerrHaywardEchoDelay
  have ha_sq : 0 < 1 - aStar ^ 2 := by nlinarith
  have h1e1 : 1 < 1 / eps1 := (one_lt_div (lt_of_lt_of_le he2 he12)).mpr he1
  have hlog1 : 0 < Real.log (1 / eps1) := Real.log_pos h1e1
  have hinv_le : 1 / eps1 ≤ 1 / eps2 := one_div_le_one_div_of_le he2 he12
  have hlog_le : Real.log (1 / eps1) ≤ Real.log (1 / eps2) :=
    Real.log_le_log (by positivity) hinv_le
  have hpos : 0 < 2 * (rPlus - rMinus) * Real.log (1 / eps1) / (1 - aStar ^ 2) := by
    have hr0 : 0 < rPlus - rMinus := sub_pos.mpr hr
    positivity
  have hmono : 2 * (rPlus - rMinus) * Real.log (1 / eps1) / (1 - aStar ^ 2) ≤
      2 * (rPlus - rMinus) * Real.log (1 / eps2) / (1 - aStar ^ 2) := by
    refine div_le_div_of_nonneg_right ?_ ha_sq.le
    exact mul_le_mul_of_nonneg_left hlog_le (by linarith)
  exact ⟨hpos, hmono⟩

/-- **`QG-ENG-11d` Dynamical Bohmian `𝒬₄` Kähler Denominator Lower Bound:**
Along any 3+1D trajectory `(‖W‖_HS², det W)`, `(1 + ‖W‖_HS² + (det W)²)² ≥ 1 > 0`
never vanishes, preventing `1/ρ₀²` Bohmian nodal singularities at interference zeros. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-kahler-denom-ge-one" (title := "quantumgravity-nonlinearcollapsestability: kahler_denom_ge_one")]
theorem kahler_denom_ge_one {wHS detW : ℝ} (hw : 0 ≤ wHS) :
    1 ≤ (1 + wHS + detW ^ 2) ^ 2 := by
  have h1 : 1 ≤ 1 + wHS + detW ^ 2 := by linarith [sq_nonneg detW]
  nlinarith

end

end Signals.QuantumGravity.NonlinearCollapseStability
