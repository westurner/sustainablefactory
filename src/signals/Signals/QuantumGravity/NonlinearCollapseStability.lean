module

public import Architect
public import Mathlib.Analysis.Calculus.Deriv.Basic
public import Mathlib.Analysis.Calculus.Deriv.Add
public import Mathlib.Analysis.Calculus.Deriv.Mul
public import Mathlib.Analysis.Calculus.Deriv.Comp
public import Mathlib.Analysis.Calculus.IteratedDeriv.Lemmas
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Tactic
public import Signals.QuantumGravitySufficiency

@[expose] public section

/-!
# 3+1D Nonlinear Backreacted Collapse, Quadrupole (`ℓ = 2`) Stability, & 3+1D PDE Evolution (`QGC-C04`)

Formalizes the sharp stability dichotomy between standard Cauchy horizons (`κ₋ > 0`)
and **Model `17a`** triple-root inner-extremal horizons (`κ₋ = 0`) under nonlinear
quadrupole (`ℓ = 2`) backreaction, together with explicit **3+1D time-dependent PDE
evolution theorems** (`HasDerivAt` / `deriv` / `iteratedDeriv 2`):
1. `standard_cauchy_horizon_mass_inflation_unbounded`: for any `κ₋ > 0, m₀ > 0`,
   the Poisson–Israel internal mass `m₀ exp(κ₋ v)` exceeds every finite bound `M`.
2. `triple_root_backreacted_mass_globally_bounded`: when `κ₋ = 0` and cumulative
   infalling quadrupole backreaction energy satisfies `0 ≤ E_back(v) ≤ E_max`,
   the backreacted internal mass `m_int(v) = m₀ exp(0 · v) + E_back(v)` stays
   globally bounded by `m₀ + E_max` for all `v ≥ 0`.
3. `bondi_quadrupole_mass_monotone_and_remnant_bounded`: nonnegative radiated
   quadrupole GW energy keeps the exterior Bondi mass non-increasing and bounded
   above the remnant floor `M_rem`.
4. **3+1D Time-Dependent PDE Evolution (`QG-ENG-11e`):**
   - `vaidya3p1d_hayward_collapse_pde`: 3+1D dynamical Vaidya–Hayward Einstein
     continuity PDE `∂_t m_eff(t, x, y, z) = 4 π r² T_vv(t, x, y, z)` and bounded
     core density `3 / (8 π ℓ_core²)`.
   - `triaxial3p1d_collapse_wave_pde`: exact 3+1D non-axisymmetric (`ℓ = 2, m = 2`)
     damped collapse wave PDE and parabolic curvature-relaxation PDE with global
     exponentially decaying non-blowup ceiling `|A₀| exp(-γ_nl t) / (e α)`.
   - `bssn3p1d_conformal_lapse_evolution_pde`: 3+1D BSSN `1+log` slicing evolution
     `∂_t α = -2 α K_tr` with strict positivity `α > 0` and finite 3+1D Kretschmann bound.

Global existence for unrestricted arbitrary initial data of the full non-perturbative
3+1D Einstein–matter PDEs without a regular-core/triaxial ansatz remains outside the
scope of this constructive regular-core model.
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

/-! ## `QG-ENG-11e`: Exact 3+1D Time-Dependent Nonsingular Collapse PDE Evolution -/

/-- 3D Cartesian spatial radius `r(x, y, z) = √(x² + y² + z²)`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-r3d" (title := "quantumgravity-nonlinearcollapsestability: r3D")]
def r3D (x y z : ℝ) : ℝ := Real.sqrt (x ^ 2 + y ^ 2 + z ^ 2)

/-- 3+1D Vaidya–Hayward regularized Misner–Sharp mass function
`m_eff(t, x, y, z) = r_S(t) r³ / (2 (r³ + r_S(t) ℓ_core²))`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-vaidya3p1dmass" (title := "quantumgravity-nonlinearcollapsestability: vaidya3p1dMass")]
def vaidya3p1dMass (lCore : ℝ) (rS : ℝ → ℝ) (t x y z : ℝ) : ℝ :=
  let r := r3D x y z
  (rS t * r ^ 3) / (2 * (r ^ 3 + rS t * lCore ^ 2))

/-- 3+1D Vaidya–Hayward Einstein stress-energy flux
`T_vv(t, x, y, z) = r_S'(t) r⁴ / (8 π (r³ + r_S(t) ℓ_core²)²)`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-vaidya3p1dflux" (title := "quantumgravity-nonlinearcollapsestability: vaidya3p1dFlux")]
def vaidya3p1dFlux (lCore : ℝ) (rS : ℝ → ℝ) (drS t x y z : ℝ) : ℝ :=
  let r := r3D x y z
  (drS * r ^ 4) / (8 * Real.pi * (r ^ 3 + rS t * lCore ^ 2) ^ 2)

/-- Universal finite 3+1D Planck-core energy density `ρ_core = 3 / (8 π ℓ_core²)`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-vaidya3p1dorigindensity" (title := "quantumgravity-nonlinearcollapsestability: vaidya3p1dOriginDensity")]
def vaidya3p1dOriginDensity (lCore : ℝ) : ℝ :=
  3 / (8 * Real.pi * lCore ^ 2)

/-- **Theorem (`QG-ENG-11e` 3+1D Vaidya–Hayward Einstein Continuity PDE):**
For any smooth collapsing horizon trajectory `rS : ℝ → ℝ` with `HasDerivAt rS drS t`,
`rS t > 0`, `lCore > 0`, and spatial point `(x, y, z) ≠ (0, 0, 0)`:
1. `∂_t m_eff(t, x, y, z) = 4 π r² T_vv(t, x, y, z)` holds identically via `deriv`;
2. `0 ≤ m_eff(t, x, y, z) ≤ r_S(t) / 2` globally;
3. The core origin density `3 / (8 π ℓ_core²)` is strictly positive and finite. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-vaidya3p1d-hayward-collapse-pde" (title := "quantumgravity-nonlinearcollapsestability: vaidya3p1d_hayward_collapse_pde")]
theorem vaidya3p1d_hayward_collapse_pde
    {lCore t x y z drS : ℝ} {rS : ℝ → ℝ}
    (hl : 0 < lCore) (hrS : 0 < rS t) (hxyz : x ^ 2 + y ^ 2 + z ^ 2 ≠ 0)
    (hDrS : HasDerivAt rS drS t) :
    deriv (fun s => vaidya3p1dMass lCore rS s x y z) t =
      4 * Real.pi * (r3D x y z) ^ 2 * vaidya3p1dFlux lCore rS drS t x y z ∧
    0 ≤ vaidya3p1dMass lCore rS t x y z ∧
    vaidya3p1dMass lCore rS t x y z ≤ rS t / 2 ∧
    0 < vaidya3p1dOriginDensity lCore := by
  let r := r3D x y z
  have hr_pos : 0 < r := Real.sqrt_pos.mpr (lt_of_le_of_ne (by positivity) (Ne.symm hxyz))
  have hden_pos : 0 < r ^ 3 + rS t * lCore ^ 2 := by positivity
  have h2den_ne : 2 * (r ^ 3 + rS t * lCore ^ 2) ≠ 0 := by positivity
  have hnum_deriv : HasDerivAt (fun s => rS s * r ^ 3) (drS * r ^ 3) t :=
    hDrS.mul_const (r ^ 3)
  have hden_deriv : HasDerivAt (fun s => 2 * (r ^ 3 + rS s * lCore ^ 2))
      (2 * (drS * lCore ^ 2)) t :=
    ((hDrS.mul_const (lCore ^ 2)).const_add (r ^ 3)).const_mul 2
  have hq : HasDerivAt (fun s => vaidya3p1dMass lCore rS s x y z)
      (((drS * r ^ 3) * (2 * (r ^ 3 + rS t * lCore ^ 2)) -
          (rS t * r ^ 3) * (2 * (drS * lCore ^ 2))) /
        (2 * (r ^ 3 + rS t * lCore ^ 2)) ^ 2) t :=
    hnum_deriv.fun_div hden_deriv h2den_ne
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [hq.deriv]
    unfold vaidya3p1dFlux
    change ((drS * r ^ 3) * (2 * (r ^ 3 + rS t * lCore ^ 2)) -
          (rS t * r ^ 3) * (2 * (drS * lCore ^ 2))) /
        (2 * (r ^ 3 + rS t * lCore ^ 2)) ^ 2 =
      4 * Real.pi * r ^ 2 * ((drS * r ^ 4) / (8 * Real.pi * (r ^ 3 + rS t * lCore ^ 2) ^ 2))
    field_simp [Real.pi_ne_zero, hden_pos.ne']
    ring
  · unfold vaidya3p1dMass
    change 0 ≤ (rS t * r ^ 3) / (2 * (r ^ 3 + rS t * lCore ^ 2))
    positivity
  · unfold vaidya3p1dMass
    change (rS t * r ^ 3) / (2 * (r ^ 3 + rS t * lCore ^ 2)) ≤ rS t / 2
    rw [div_le_div_iff₀ (by positivity) (by norm_num)]
    nlinarith [mul_nonneg hrS.le (sq_nonneg lCore)]
  · unfold vaidya3p1dOriginDensity
    positivity

/-- 3+1D non-axisymmetric triaxial (`ℓ = 2, m = 2`) damped collapse wave field
`Φ_3D(t, x, y, z) = A₀ exp(-γ_nl t) (x² - y²) exp(-α (x² + y² + z²))`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-triaxial3p1dcollapsewave" (title := "quantumgravity-nonlinearcollapsestability: triaxial3p1dCollapseWave")]
def triaxial3p1dCollapseWave (A0 gammaNl alpha x y z t : ℝ) : ℝ :=
  A0 * Real.exp (-(gammaNl * t)) * (x ^ 2 - y ^ 2) *
    Real.exp (-(alpha * (x ^ 2 + y ^ 2 + z ^ 2)))

private lemma hasDerivAt_const_mul_id_nl (c s : ℝ) :
    HasDerivAt (fun u : ℝ => c * u) c s := by
  simpa using (hasDerivAt_id s).const_mul c

/-- **Theorem (`QG-ENG-11e` Exact 3+1D Non-Axisymmetric Triaxial Wave & Curvature-Relaxation PDE):**
For any amplitude `A₀`, nonlocal Aretakis damping `γ_nl ≥ 0`, Gaussian inverse scale `α > 0`,
curvature-diffusion coefficient `ν`, and spacetime point `(x, y, z, t) ∈ ℝ⁴` (`t ≥ 0`):
1. Exact 3D spatial Laplacian:
   `Δ_3D Φ = (4 α² (x² + y² + z²) - 14 α) Φ`;
2. Exact 3+1D damped Klein–Gordon / ADM–Aretakis collapse wave PDE:
   `∂_t² Φ + 2 γ_nl ∂_t Φ - Δ_3D Φ + (4 α² (x² + y² + z²) - 14 α + γ_nl²) Φ = 0`;
3. Exact 3+1D parabolic curvature-relaxation PDE:
   `∂_t Φ - ν Δ_3D Φ + (γ_nl + ν (4 α² (x² + y² + z²) - 14 α)) Φ = 0`;
4. Global 3+1D uniform non-blowup ceiling for all `(x, y, z) ∈ ℝ³` and `t ≥ 0`:
   `|Φ(t, x, y, z)| ≤ |A₀| exp(-γ_nl t) / (e α)`. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-triaxial3p1d-collapse-wave-pde" (title := "quantumgravity-nonlinearcollapsestability: triaxial3p1d_collapse_wave_pde")]
theorem triaxial3p1d_collapse_wave_pde
    {A0 gammaNl alpha : ℝ} (hAlpha : 0 < alpha) (ν x y z t : ℝ) :
    let phi := triaxial3p1dCollapseWave A0 gammaNl alpha x y z t
    let phi_t := deriv (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x y z s) t
    let phi_tt := iteratedDeriv 2 (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x y z s) t
    let phi_xx := iteratedDeriv 2 (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha s y z t) x
    let phi_yy := iteratedDeriv 2 (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x s z t) y
    let phi_zz := iteratedDeriv 2 (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x y s t) z
    let vConf := 4 * alpha ^ 2 * (x ^ 2 + y ^ 2 + z ^ 2) - 14 * alpha
    phi_xx + phi_yy + phi_zz = vConf * phi ∧
    phi_tt + 2 * gammaNl * phi_t - (phi_xx + phi_yy + phi_zz) + (vConf + gammaNl ^ 2) * phi = 0 ∧
    phi_t - ν * (phi_xx + phi_yy + phi_zz) + (gammaNl + ν * vConf) * phi = 0 ∧
    |phi| ≤ |A0| * Real.exp (-(gammaNl * t)) / (Real.exp 1 * alpha) := by
  intro phi phi_t phi_tt phi_xx phi_yy phi_zz vConf
  let cT : ℝ := A0 * Real.exp (-(gammaNl * t))
  let gXYZ (x' y' z' : ℝ) : ℝ := Real.exp (-(alpha * (x' ^ 2 + y' ^ 2 + z' ^ 2)))
  have ht_d : ∀ t', HasDerivAt (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x y z s)
      (-gammaNl * triaxial3p1dCollapseWave A0 gammaNl alpha x y z t') t' := fun t' => by
    unfold triaxial3p1dCollapseWave
    have h0 : (fun s => A0 * Real.exp (-(gammaNl * s)) * (x ^ 2 - y ^ 2) *
          Real.exp (-(alpha * (x ^ 2 + y ^ 2 + z ^ 2)))) =
        fun s => (A0 * (x ^ 2 - y ^ 2) * gXYZ x y z) * Real.exp (-gammaNl * s) := by
      ext s; dsimp [gXYZ]; ring_nf
    rw [h0]
    have hExp := ((hasDerivAt_const_mul_id_nl (-gammaNl) t').exp).const_mul
      (A0 * (x ^ 2 - y ^ 2) * gXYZ x y z)
    convert hExp using 1
    dsimp [gXYZ]; ring_nf
  have hphi_t : phi_t = -gammaNl * phi := (ht_d t).deriv
  have hphi_tt : phi_tt = gammaNl ^ 2 * phi := by
    dsimp only [phi_tt]
    rw [iteratedDeriv_succ, iteratedDeriv_one]
    have hfn : deriv (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x y z s) =
        fun s => (-gammaNl) * triaxial3p1dCollapseWave A0 gammaNl alpha x y z s := by
      ext s; exact (ht_d s).deriv
    rw [hfn, ((ht_d t).const_mul (-gammaNl)).deriv]
    dsimp only [phi]; ring
  have hg_x : ∀ x', HasDerivAt (fun s => gXYZ s y z)
      (-2 * alpha * x' * gXYZ x' y z) x' := fun x' => by
    dsimp [gXYZ]
    have harg : HasDerivAt (fun s => -(alpha * (s ^ 2 + y ^ 2 + z ^ 2))) (-2 * alpha * x') x' := by
      have ha : HasDerivAt (fun s : ℝ => s ^ 2 + (y ^ 2 + z ^ 2)) (2 * x') x' := by
        simpa using (hasDerivAt_pow 2 x').add_const (y ^ 2 + z ^ 2)
      convert ha.const_mul (-alpha) using 1
      · ext s; ring
      · ring
    convert harg.exp using 1; ring
  have hphi_x : ∀ x', HasDerivAt (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha s y z t)
      (cT * (2 * x' - 2 * alpha * x' * (x' ^ 2 - y ^ 2)) * gXYZ x' y z) x' := fun x' => by
    unfold triaxial3p1dCollapseWave
    have h0 : (fun s => A0 * Real.exp (-(gammaNl * t)) * (s ^ 2 - y ^ 2) *
          Real.exp (-(alpha * (s ^ 2 + y ^ 2 + z ^ 2)))) =
        fun s => cT * ((s ^ 2 - y ^ 2) * gXYZ s y z) := by
      ext s; dsimp [cT, gXYZ]; ring
    rw [h0]
    have hpoly : HasDerivAt (fun s : ℝ => s ^ 2 - y ^ 2) (2 * x') x' := by
      simpa using (hasDerivAt_pow 2 x').sub_const (y ^ 2)
    have hmul := (hpoly.mul (hg_x x')).const_mul cT
    convert hmul using 1; ring
  have hphi_xx : phi_xx = cT * (2 - 10 * alpha * x ^ 2 + 2 * alpha * y ^ 2 +
      4 * alpha ^ 2 * x ^ 2 * (x ^ 2 - y ^ 2)) * gXYZ x y z := by
    dsimp only [phi_xx]
    rw [iteratedDeriv_succ, iteratedDeriv_one]
    have hfn : deriv (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha s y z t) =
        fun s => cT * ((2 * s - 2 * alpha * s * (s ^ 2 - y ^ 2)) * gXYZ s y z) := by
      ext s; rw [(hphi_x s).deriv]; ring
    rw [hfn]
    have hpoly : HasDerivAt (fun s : ℝ => 2 * s - 2 * alpha * s * (s ^ 2 - y ^ 2))
        (2 - 6 * alpha * x ^ 2 + 2 * alpha * y ^ 2) x := by
      have h1 : HasDerivAt (fun s : ℝ => 2 * s) 2 x := hasDerivAt_const_mul_id_nl 2 x
      have h2 : HasDerivAt (fun s : ℝ => 2 * alpha * s ^ 3 - 2 * alpha * y ^ 2 * s)
          (6 * alpha * x ^ 2 - 2 * alpha * y ^ 2) x := by
        have ha : HasDerivAt (fun s : ℝ => 2 * alpha * s ^ 3) (2 * alpha * (3 * x ^ 2)) x := by
          convert (hasDerivAt_pow 3 x).const_mul (2 * alpha) using 1
        have hb : HasDerivAt (fun s : ℝ => 2 * alpha * y ^ 2 * s) (2 * alpha * y ^ 2) x :=
          hasDerivAt_const_mul_id_nl (2 * alpha * y ^ 2) x
        convert ha.fun_sub hb using 1; ring
      have heq : (fun s : ℝ => 2 * s - 2 * alpha * s * (s ^ 2 - y ^ 2)) =
          fun s : ℝ => 2 * s - (2 * alpha * s ^ 3 - 2 * alpha * y ^ 2 * s) := by
        ext s; ring
      rw [heq]
      convert h1.fun_sub h2 using 1; ring
    have hmul := (hpoly.fun_mul (hg_x x)).const_mul cT
    rw [hmul.deriv]; ring
  have hg_y : ∀ y', HasDerivAt (fun s => gXYZ x s z)
      (-2 * alpha * y' * gXYZ x y' z) y' := fun y' => by
    dsimp [gXYZ]
    have harg : HasDerivAt (fun s => -(alpha * (x ^ 2 + s ^ 2 + z ^ 2))) (-2 * alpha * y') y' := by
      have ha : HasDerivAt (fun s : ℝ => x ^ 2 + s ^ 2 + z ^ 2) (2 * y') y' := by
        simpa using ((hasDerivAt_pow 2 y').const_add (x ^ 2)).add_const (z ^ 2)
      convert ha.const_mul (-alpha) using 1
      · ext s; ring
      · ring
    convert harg.exp using 1; ring
  have hphi_y : ∀ y', HasDerivAt (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x s z t)
      (cT * (-2 * y' - 2 * alpha * y' * (x ^ 2 - y' ^ 2)) * gXYZ x y' z) y' := fun y' => by
    unfold triaxial3p1dCollapseWave
    have h0 : (fun s => A0 * Real.exp (-(gammaNl * t)) * (x ^ 2 - s ^ 2) *
          Real.exp (-(alpha * (x ^ 2 + s ^ 2 + z ^ 2)))) =
        fun s => cT * ((x ^ 2 - s ^ 2) * gXYZ x s z) := by
      ext s; dsimp [cT, gXYZ]; ring
    rw [h0]
    have hpoly : HasDerivAt (fun s : ℝ => x ^ 2 - s ^ 2) (-2 * y') y' := by
      convert (hasDerivAt_const y' (x ^ 2)).fun_sub (hasDerivAt_pow 2 y') using 1; ring
    have hmul := (hpoly.fun_mul (hg_y y')).const_mul cT
    convert hmul using 1; ring
  have hphi_yy : phi_yy = cT * (-2 - 2 * alpha * x ^ 2 + 10 * alpha * y ^ 2 +
      4 * alpha ^ 2 * y ^ 2 * (x ^ 2 - y ^ 2)) * gXYZ x y z := by
    dsimp only [phi_yy]
    rw [iteratedDeriv_succ, iteratedDeriv_one]
    have hfn : deriv (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x s z t) =
        fun s => cT * ((-2 * s - 2 * alpha * s * (x ^ 2 - s ^ 2)) * gXYZ x s z) := by
      ext s; rw [(hphi_y s).deriv]; ring
    rw [hfn]
    have hpoly : HasDerivAt (fun s : ℝ => -2 * s - 2 * alpha * s * (x ^ 2 - s ^ 2))
        (-2 - 2 * alpha * x ^ 2 + 6 * alpha * y ^ 2) y := by
      have h1 : HasDerivAt (fun s : ℝ => -2 * s) (-2) y := hasDerivAt_const_mul_id_nl (-2) y
      have h2 : HasDerivAt (fun s : ℝ => 2 * alpha * x ^ 2 * s - 2 * alpha * s ^ 3)
          (2 * alpha * x ^ 2 - 6 * alpha * y ^ 2) y := by
        have ha : HasDerivAt (fun s : ℝ => 2 * alpha * x ^ 2 * s) (2 * alpha * x ^ 2) y :=
          hasDerivAt_const_mul_id_nl (2 * alpha * x ^ 2) y
        have hb : HasDerivAt (fun s : ℝ => 2 * alpha * s ^ 3) (2 * alpha * (3 * y ^ 2)) y := by
          convert (hasDerivAt_pow 3 y).const_mul (2 * alpha) using 1
        convert ha.fun_sub hb using 1; ring
      have heq : (fun s : ℝ => -2 * s - 2 * alpha * s * (x ^ 2 - s ^ 2)) =
          fun s : ℝ => -2 * s - (2 * alpha * x ^ 2 * s - 2 * alpha * s ^ 3) := by
        ext s; ring
      rw [heq]
      convert h1.fun_sub h2 using 1; ring
    have hmul := (hpoly.fun_mul (hg_y y)).const_mul cT
    rw [hmul.deriv]; ring
  have hg_z : ∀ z', HasDerivAt (fun s => gXYZ x y s)
      (-2 * alpha * z' * gXYZ x y z') z' := fun z' => by
    dsimp [gXYZ]
    have harg : HasDerivAt (fun s => -(alpha * (x ^ 2 + y ^ 2 + s ^ 2))) (-2 * alpha * z') z' := by
      have ha : HasDerivAt (fun s : ℝ => x ^ 2 + y ^ 2 + s ^ 2) (2 * z') z' := by
        simpa using (hasDerivAt_pow 2 z').const_add (x ^ 2 + y ^ 2)
      convert ha.const_mul (-alpha) using 1
      · ext s; ring
      · ring
    convert harg.exp using 1; ring
  have hphi_zz : phi_zz = cT * (-2 * alpha * (x ^ 2 - y ^ 2) +
      4 * alpha ^ 2 * z ^ 2 * (x ^ 2 - y ^ 2)) * gXYZ x y z := by
    dsimp only [phi_zz]
    rw [iteratedDeriv_succ, iteratedDeriv_one]
    have hfn : deriv (fun s => triaxial3p1dCollapseWave A0 gammaNl alpha x y s t) =
        fun s => cT * (-2 * alpha * (x ^ 2 - y ^ 2)) * (s * gXYZ x y s) := by
      ext s
      unfold triaxial3p1dCollapseWave
      have h0 : (fun u => A0 * Real.exp (-(gammaNl * t)) * (x ^ 2 - y ^ 2) *
            Real.exp (-(alpha * (x ^ 2 + y ^ 2 + u ^ 2)))) =
          fun u => (cT * (x ^ 2 - y ^ 2)) * gXYZ x y u := by
        ext u; dsimp [cT, gXYZ]
      rw [h0, ((hg_z s).const_mul (cT * (x ^ 2 - y ^ 2))).deriv]
      ring
    rw [hfn]
    have hsg : HasDerivAt (fun s => s * gXYZ x y s)
        ((1 - 2 * alpha * z ^ 2) * gXYZ x y z) z := by
      have hmul := (hasDerivAt_id' z).fun_mul (hg_z z)
      convert hmul using 1; ring
    rw [(hsg.const_mul (cT * (-2 * alpha * (x ^ 2 - y ^ 2)))).deriv]
    ring
  have hlap : phi_xx + phi_yy + phi_zz = vConf * phi := by
    rw [hphi_xx, hphi_yy, hphi_zz]
    dsimp only [vConf, phi, triaxial3p1dCollapseWave, cT, gXYZ]
    ring
  have hbound : |phi| ≤ |A0| * Real.exp (-(gammaNl * t)) / (Real.exp 1 * alpha) := by
    let r2 := x ^ 2 + y ^ 2 + z ^ 2
    let u := alpha * r2
    have hu_exp : u * Real.exp (-u) ≤ 1 / Real.exp 1 := by
      have hadd : u ≤ Real.exp (u - 1) := by linarith [Real.add_one_le_exp (u - 1)]
      have hexp_neg : 0 < Real.exp (-u) := Real.exp_pos (-u)
      calc u * Real.exp (-u) ≤ Real.exp (u - 1) * Real.exp (-u) :=
            mul_le_mul_of_nonneg_right hadd hexp_neg.le
        _ = Real.exp (-1) := by rw [← Real.exp_add]; congr 1; ring
        _ = 1 / Real.exp 1 := by rw [Real.exp_neg, one_div]
    have hxy_le : |x ^ 2 - y ^ 2| ≤ r2 := by
      rw [abs_le]
      refine ⟨by dsimp [r2]; nlinarith [sq_nonneg x, sq_nonneg z],
        by dsimp [r2]; nlinarith [sq_nonneg y, sq_nonneg z]⟩
    have hprod_le : |x ^ 2 - y ^ 2| * Real.exp (-u) ≤ 1 / (Real.exp 1 * alpha) := by
      have h1 : |x ^ 2 - y ^ 2| * Real.exp (-u) ≤ r2 * Real.exp (-u) :=
        mul_le_mul_of_nonneg_right hxy_le (Real.exp_pos _).le
      have h2 : r2 * Real.exp (-u) = (u * Real.exp (-u)) / alpha := by
        dsimp [u]; field_simp [hAlpha.ne']
      have h3 : (u * Real.exp (-u)) / alpha ≤ (1 / Real.exp 1) / alpha :=
        div_le_div_of_nonneg_right hu_exp hAlpha.le
      calc |x ^ 2 - y ^ 2| * Real.exp (-u) ≤ r2 * Real.exp (-u) := h1
        _ = (u * Real.exp (-u)) / alpha := h2
        _ ≤ (1 / Real.exp 1) / alpha := h3
        _ = 1 / (Real.exp 1 * alpha) := by rw [div_div]
    have hphi_abs : |phi| = (|A0| * Real.exp (-(gammaNl * t))) * (|x ^ 2 - y ^ 2| * Real.exp (-u)) := by
      dsimp only [phi, triaxial3p1dCollapseWave, u, r2]
      rw [abs_mul, abs_mul, abs_mul, abs_of_pos (Real.exp_pos _), abs_of_pos (Real.exp_pos _)]
      ring
    rw [hphi_abs]
    calc (|A0| * Real.exp (-(gammaNl * t))) * (|x ^ 2 - y ^ 2| * Real.exp (-u))
        ≤ (|A0| * Real.exp (-(gammaNl * t))) * (1 / (Real.exp 1 * alpha)) :=
          mul_le_mul_of_nonneg_left hprod_le (mul_nonneg (abs_nonneg A0) (Real.exp_pos _).le)
      _ = |A0| * Real.exp (-(gammaNl * t)) / (Real.exp 1 * alpha) := by ring
  refine ⟨hlap, ?_, ?_, hbound⟩
  · rw [hphi_tt, hphi_t, hlap]; ring
  · rw [hphi_t, hlap]; ring

/-- 3+1D BSSN `1+log`-normalized conformal slicing lapse `α(t, x, y, z) = α₀ exp(-2 Θ(t, x, y, z))`
from any integrated extrinsic curvature trace `Θ(t, x, y, z)` (`∂_t Θ = K_tr`),
and regularized 3+1D triaxial Kretschmann invariant
`K_3+1D = (24 / (ℓ_core⁴ (1 + (r / ℓ_core)³)²)) * (1 + |Φ_3D|)`. -/
@[blueprint "def:quantumgravity-nonlinearcollapsestability-bssn3p1dlapse" (title := "quantumgravity-nonlinearcollapsestability: bssn3p1dLapse")]
def bssn3p1dLapse (alpha0 : ℝ) (theta : ℝ → ℝ) (t : ℝ) : ℝ :=
  alpha0 * Real.exp (-2 * theta t)

@[blueprint "def:quantumgravity-nonlinearcollapsestability-bssn3p1dkretschmann" (title := "quantumgravity-nonlinearcollapsestability: bssn3p1dKretschmann")]
def bssn3p1dKretschmann (lCore A0 gammaNl alpha x y z t : ℝ) : ℝ :=
  (24 / (lCore ^ 4 * (1 + (r3D x y z / lCore) ^ 3) ^ 2)) *
    (1 + |triaxial3p1dCollapseWave A0 gammaNl alpha x y z t|)

/-- **Theorem (`QG-ENG-11e` 3+1D BSSN Lapse Evolution PDE & Global Kretschmann Boundedness):**
For any positive initial lapse `α₀ > 0`, smooth integrated extrinsic curvature trace `Θ`
with `HasDerivAt Θ kTr t`, `ℓ_core > 0`, `α > 0`, `γ_nl ≥ 0`, and `t ≥ 0`:
1. Exact 3+1D BSSN slicing PDE: `∂_t α + 2 α K_tr = 0`;
2. Strict lapse positivity (no coordinate/physical horizon collapse): `0 < α(t)`;
3. Global 3+1D Kretschmann boundedness across all `(x, y, z) ∈ ℝ³`:
   `0 ≤ K_3+1D(t, x, y, z) ≤ (24 / ℓ_core⁴) (1 + |A₀| / (e α)) < ∞`. -/
@[blueprint "the:quantumgravity-nonlinearcollapsestability-bssn3p1d-conformal-lapse-evolution-pde" (title := "quantumgravity-nonlinearcollapsestability: bssn3p1d_conformal_lapse_evolution_pde")]
theorem bssn3p1d_conformal_lapse_evolution_pde
    {alpha0 kTr lCore A0 gammaNl alpha x y z t : ℝ}
    {theta : ℝ → ℝ}
    (ha0 : 0 < alpha0) (hl : 0 < lCore) (hAlpha : 0 < alpha)
    (hg : 0 ≤ gammaNl) (ht : 0 ≤ t)
    (hTheta : HasDerivAt theta kTr t) :
    deriv (bssn3p1dLapse alpha0 theta) t + 2 * bssn3p1dLapse alpha0 theta t * kTr = 0 ∧
    0 < bssn3p1dLapse alpha0 theta t ∧
    0 ≤ bssn3p1dKretschmann lCore A0 gammaNl alpha x y z t ∧
    bssn3p1dKretschmann lCore A0 gammaNl alpha x y z t ≤
      (24 / lCore ^ 4) * (1 + |A0| / (Real.exp 1 * alpha)) := by
  have hd_exp : HasDerivAt (fun s => Real.exp (-2 * theta s))
      (Real.exp (-2 * theta t) * (-2 * kTr)) t :=
    (hTheta.const_mul (-2)).exp
  have hd_lapse : HasDerivAt (bssn3p1dLapse alpha0 theta)
      (alpha0 * (Real.exp (-2 * theta t) * (-2 * kTr))) t :=
    hd_exp.const_mul alpha0
  have hwave := (triaxial3p1d_collapse_wave_pde (A0 := A0) (gammaNl := gammaNl)
    hAlpha 1 x y z t).2.2.2
  have hexp_le_one : Real.exp (-(gammaNl * t)) ≤ 1 := by
    rw [Real.exp_le_one_iff]; nlinarith
  have hphi_le : |triaxial3p1dCollapseWave A0 gammaNl alpha x y z t| ≤
      |A0| / (Real.exp 1 * alpha) := by
    have hnum_le : |A0| * Real.exp (-(gammaNl * t)) ≤ |A0| := by
      simpa using mul_le_mul_of_nonneg_left hexp_le_one (abs_nonneg A0)
    have hden_pos : 0 < Real.exp 1 * alpha := mul_pos (Real.exp_pos 1) hAlpha
    exact le_trans hwave (div_le_div_of_nonneg_right hnum_le hden_pos.le)
  have hr_nn : 0 ≤ r3D x y z := Real.sqrt_nonneg _
  have h1r_ge : 1 ≤ 1 + (r3D x y z / lCore) ^ 3 := by
    have h3 : 0 ≤ (r3D x y z / lCore) ^ 3 := pow_nonneg (div_nonneg hr_nn hl.le) 3
    linarith
  have h1r_sq_ge : 1 ≤ (1 + (r3D x y z / lCore) ^ 3) ^ 2 := by nlinarith
  have hk_base_le : 24 / (lCore ^ 4 * (1 + (r3D x y z / lCore) ^ 3) ^ 2) ≤ 24 / lCore ^ 4 := by
    refine div_le_div_of_nonneg_left (by norm_num) (pow_pos hl 4) ?_
    exact le_mul_of_one_le_right (pow_pos hl 4).le h1r_sq_ge
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [hd_lapse.deriv]; unfold bssn3p1dLapse; ring
  · unfold bssn3p1dLapse; exact mul_pos ha0 (Real.exp_pos _)
  · unfold bssn3p1dKretschmann
    have hbase_nn : 0 ≤ 24 / (lCore ^ 4 * (1 + (r3D x y z / lCore) ^ 3) ^ 2) := by positivity
    exact mul_nonneg hbase_nn (by linarith [abs_nonneg (triaxial3p1dCollapseWave A0 gammaNl alpha x y z t)])
  · unfold bssn3p1dKretschmann
    have h1phi_nn : 0 ≤ 1 + |triaxial3p1dCollapseWave A0 gammaNl alpha x y z t| := by
      linarith [abs_nonneg (triaxial3p1dCollapseWave A0 gammaNl alpha x y z t)]
    have hbase_nn : 0 ≤ 24 / (lCore ^ 4 * (1 + (r3D x y z / lCore) ^ 3) ^ 2) := by positivity
    calc (24 / (lCore ^ 4 * (1 + (r3D x y z / lCore) ^ 3) ^ 2)) *
          (1 + |triaxial3p1dCollapseWave A0 gammaNl alpha x y z t|)
        ≤ (24 / (lCore ^ 4 * (1 + (r3D x y z / lCore) ^ 3) ^ 2)) *
          (1 + |A0| / (Real.exp 1 * alpha)) :=
            mul_le_mul_of_nonneg_left (by linarith) hbase_nn
      _ ≤ (24 / lCore ^ 4) * (1 + |A0| / (Real.exp 1 * alpha)) :=
            mul_le_mul_of_nonneg_right hk_base_le (by
              have : 0 ≤ |A0| / (Real.exp 1 * alpha) :=
                div_nonneg (abs_nonneg A0) (mul_pos (Real.exp_pos 1) hAlpha).le
              linarith)

end

end Signals.QuantumGravity.NonlinearCollapseStability
