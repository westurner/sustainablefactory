module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Analysis.SpecialFunctions.Log.Basic
public import Mathlib.Analysis.SpecialFunctions.Pow.Real
public import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
public import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
public import Mathlib.LinearAlgebra.Matrix.Notation
public import Mathlib.LinearAlgebra.Matrix.Trace
public import Mathlib.Tactic
public import Signals.DFT
public import Signals.QuantumCausalInference
public import Signals.QuantumTrajectories
public import Signals.Superradiance

@[expose] public section

namespace Signals.TimeCrystals

noncomputable section

/-! # Photonic, Continuous, & Discrete Time Crystals and Optical Time-Reflection (`arXiv:2605.15632`)

Formalizes the physics of optical time-reflection (Segal et al. 2026, `arXiv:2605.15632`),
Photonic Time Crystals (`PTC`s), Continuous Time Crystals (`CTC`s — Wu et al. 2026
`arXiv:2608.23748v1`), and Discrete Floquet Time Crystals (`DTC`s) across our unified
Grassmannian–Twistor–QFIM–DDF–VRC mechanics with zero `sorry`:

1. **Segal et al. (`arXiv:2605.15632`, 2026) Optical Time-Reflection & Temporal Fresnel Laws**:
   - Spatial-momentum conservation $k = n_1\omega_1/c = n_2\omega_2/c \implies \omega_2 = (n_1/n_2)\omega_1$
     (blue-shifted frequency translation when $\Delta n = n_2 - n_1 < 0$, e.g. two-photon carrier
     excitation in In-doped CdO near $\lambda_{\mathrm{ENZ}} \approx 4.3\,\mu\text{m}$);
   - Continuous $(\mathbf{D}, \mathbf{B})$ boundary matching across a step time interface giving
     exact $\mathrm{SU}(1,1)$ Bogoliubov squeezing $\alpha_T^2 - \beta_T^2 = 1$, Minkowski momentum
     conservation, and parametric energy injection $U_2/U_1 = \frac{n_1^2 + n_2^2}{2 n_1 n_2} > 1$;
   - Exponential decay of time-reflection efficiency with sub-cycle rise time $\tau_{\mathrm{rise}}$
     (contrasting with power-law scaling in perturbative nonlinear optics).
2. **Penrose Twistor, Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$,
   & Circular-Polarization Handedness Preservation (`Segal et al. Fig. 2`)**:
   - Spatial Fresnel mirrors reverse circular-polarization helicity ($h \mapsto -h$), whereas
     temporal interfaces conjugate the transverse field rotation while reversing $\mathbf{k} \mapsto -\mathbf{k}$,
     preserving helicity ($h_{\mathrm{TR}} = h_{\mathrm{inc}}$);
   - Projective $\mathbb{CP}^1 = \mathrm{Gr}_{\mathbb{C}}(1,2)$ spinors eliminate the Euler
     gimbal-lock singularity `eulerKinematicJacobianDet (±π/2) = 0` at the circular-polarization poles.
3. **Photonic Time Crystals (`PTC`s), $\mathrm{SL}(2,\mathbb{R})$ Floquet Monodromy, Momentum Bandgaps
   ($k$-Gaps), Subharmonic $\pi$-Flip, & Complex Homogeneous Plabic `VRC` Band-Edge Resolution**:
   - Exact $2\times 2$ temporal layer matrices $T_j(n_j, \phi_j) \in \mathrm{SL}(2,\mathbb{R})$ ($\det = 1$)
     and two-layer period monodromy $M_T = T_2 T_1$;
   - Exact half-trace $\frac{1}{2}\operatorname{Tr}(M_T) = \cos\phi_1\cos\phi_2 - \frac{n_1^2+n_2^2}{2 n_1 n_2}\sin\phi_1\sin\phi_2$;
   - At quarter-wave resonance $\phi_1 = \phi_2 = \pi/2$ with $n_1 \neq n_2$, $|\frac{1}{2}\operatorname{Tr}(M_T)| > 1$,
     opening a momentum bandgap ($k$-gap) with exact Floquet eigenvalues $\mu_\pm = -n_1/n_2, -n_2/n_1$,
     exponential parametric gain $|\mu_{\max}| > 1$, and exact subharmonic $\pi$-phase period doubling;
   - Complex Plabic `VRC` resolution (`vrcResonantPluckerNormSq ≥ 2`, `vrcResonantQfimX1 = 4 * vrcResonantFubiniStudyX1 > 0`)
     at the $k$-gap band edge ($x_X = -1$ rational eigenvector pole).
4. **Unification of `CTC`, `DTC`, & `PTC` via `CP¹` Spinors, Three-Channel Plücker–Madelung–QFIM
   ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$), `DFT` Carrier Density $\rho_e(t)$, `SQG/DDF`
   Pressure Modulation $\Delta P(t)$, Causal Front Speed, & Closed-Loop Landauer Accounting**.
-/

/-! ## Section 1: Segal et al. (2026, `arXiv:2605.15632`) Optical Time-Reflection & Temporal Fresnel $\mathrm{SU}(1,1)$ Laws -/

/-- Frequency-translated wave frequency across a homogeneous temporal refractive-index step
$n_1 \to n_2$ conserving wavevector $k = n_1\omega_1/c = n_2\omega_2/c$:
$$\omega_2(n_1, n_2, \omega_1) = \frac{n_1}{n_2}\,\omega_1.$$ -/
@[blueprint "def:signals-tc-time-interface-frequency"
  (title := "Temporal interface frequency translation omega_2 = (n_1 / n_2) * omega_1")
  (statement := /-- Define $\operatorname{timeInterfaceFrequency}(n_1, n_2, \omega_1) = (n_1 / n_2) \omega_1$. -/)]
def timeInterfaceFrequency (n1 n2 omega1 : ℝ) : ℝ :=
  (n1 / n2) * omega1

/-- Temporal Fresnel displacement-field ($D$) forward time-refraction transmission coefficient
across $n_1 \to n_2$ (matching continuous $D$ and $\partial_t D$):
$$t_D(n_1, n_2) = \frac{n_1 + n_2}{2 n_1}.$$ -/
@[blueprint "def:timecrystals-temporalfresneldrefract" (title := "timecrystals: temporalFresnelDRefract")]
def temporalFresnelDRefract (n1 n2 : ℝ) : ℝ :=
  (n1 + n2) / (2 * n1)

/-- Temporal Fresnel displacement-field ($D$) backward time-reflection coefficient
across $n_1 \to n_2$:
$$r_D(n_1, n_2) = \frac{n_1 - n_2}{2 n_1}.$$ -/
@[blueprint "def:timecrystals-temporalfresneldreflect" (title := "timecrystals: temporalFresnelDReflect")]
def temporalFresnelDReflect (n1 n2 : ℝ) : ℝ :=
  (n1 - n2) / (2 * n1)

/-- Temporal Fresnel electric-field ($E = D/(n^2\varepsilon_0)$) time-refraction amplitude:
$$t_E(n_1, n_2) = \frac{n_1(n_1 + n_2)}{2 n_2^2}.$$ -/
@[blueprint "def:timecrystals-temporalfresnelerefract" (title := "timecrystals: temporalFresnelERefract")]
def temporalFresnelERefract (n1 n2 : ℝ) : ℝ :=
  n1 * (n1 + n2) / (2 * n2 ^ 2)

/-- Temporal Fresnel electric-field ($E = D/(n^2\varepsilon_0)$) time-reflection amplitude:
$$r_E(n_1, n_2) = \frac{n_1(n_1 - n_2)}{2 n_2^2}.$$ -/
@[blueprint "def:timecrystals-temporalfresnelereflect" (title := "timecrystals: temporalFresnelEReflect")]
def temporalFresnelEReflect (n1 n2 : ℝ) : ℝ :=
  n1 * (n1 - n2) / (2 * n2 ^ 2)

/-- Normalized $\mathrm{SU}(1,1)$ Bogoliubov forward amplification amplitude across a time interface:
$$\alpha_T(n_1, n_2) = \frac{n_1 + n_2}{2\sqrt{n_1 n_2}}.$$ -/
@[blueprint "def:signals-tc-bogoliubov-alpha"
  (title := "Time-interface SU(1,1) Bogoliubov forward amplitude alpha_T")
  (statement := /-- Define $\operatorname{timeInterfaceBogoliubovAlpha}(n_1, n_2) = (n_1 + n_2) / (2\sqrt{n_1 n_2})$. -/)]
def timeInterfaceBogoliubovAlpha (n1 n2 : ℝ) : ℝ :=
  (n1 + n2) / (2 * Real.sqrt (n1 * n2))

/-- Normalized $\mathrm{SU}(1,1)$ Bogoliubov backward (time-reflected) pair-creation amplitude:
$$\beta_T(n_1, n_2) = \frac{n_1 - n_2}{2\sqrt{n_1 n_2}}.$$ -/
@[blueprint "def:signals-tc-bogoliubov-beta"
  (title := "Time-interface SU(1,1) Bogoliubov backward amplitude beta_T")
  (statement := /-- Define $\operatorname{timeInterfaceBogoliubovBeta}(n_1, n_2) = (n_1 - n_2) / (2\sqrt{n_1 n_2})$. -/)]
def timeInterfaceBogoliubovBeta (n1 n2 : ℝ) : ℝ :=
  (n1 - n2) / (2 * Real.sqrt (n1 * n2))

/-- Total normalized electromagnetic energy ratio $U_2 / U_1 = \alpha_T^2 + \beta_T^2 = \frac{n_1^2 + n_2^2}{2 n_1 n_2}$
across a step time interface (exceeding $1$ whenever $n_1 \neq n_2$, supplied by the modulator pulse). -/
@[blueprint "def:timecrystals-timeinterfaceenergyratio" (title := "timecrystals: timeInterfaceEnergyRatio")]
def timeInterfaceEnergyRatio (n1 n2 : ℝ) : ℝ :=
  (n1 ^ 2 + n2 ^ 2) / (2 * n1 * n2)

/-- Exponential sub-cycle adiabatic suppression factor $\exp(-\omega_1 \tau_{\mathrm{rise}})$
modeling the transition from deep sub-cycle ($\tau_{\mathrm{rise}} < T_{\mathrm{cycle}}$) to
multi-cycle modulation ($\tau_{\mathrm{rise}} > T_{\mathrm{cycle}}$, Segal et al. 2026 Fig. 4). -/
@[blueprint "def:timecrystals-subcyclerisetimeenvelope" (title := "timecrystals: subCycleRiseTimeEnvelope")]
def subCycleRiseTimeEnvelope (omega1 tau_rise : ℝ) : ℝ :=
  Real.exp (-omega1 * tau_rise)

/-- **Master Theorem 1 — Segal et al. (`arXiv:2605.15632`, 2026) Optical Time-Reflection &
Temporal Fresnel $\mathrm{SU}(1,1)$ Identities**:
Proves simultaneously:
1. Exact spatial-momentum conservation $n_2 \omega_2 = n_1 \omega_1$;
2. Blue-shift equivalence: $\omega_1 < \omega_2 \iff n_2 < n_1$ (as in CdO TPA where $\Delta n < 0$);
3. Exact displacement continuity at the time boundary: $t_D + r_D = 1$ and $t_D - r_D = n_2 / n_1$;
4. Exact electric-field ratio $t_E / r_E = (n_1 + n_2) / (n_1 - n_2)$ for $n_1 \neq n_2$;
5. Exact $\mathrm{SU}(1,1)$ Bogoliubov symplectic conservation law $\alpha_T^2 - \beta_T^2 = 1$
   (guaranteeing Minkowski momentum conservation while creating $+\mathbf{k}$ / $-\mathbf{k}$ pairs);
6. Exact total-energy amplification identity $\alpha_T^2 + \beta_T^2 = \frac{n_1^2 + n_2^2}{2 n_1 n_2} > 1$
   when $n_1 \neq n_2$ (and $= 1$ when $n_1 = n_2$);
7. Strict exponential decay of time-reflection efficiency when modulator pulse width stretches
   from sub-cycle $\tau_1$ to multi-cycle $\tau_2 > \tau_1$. -/
@[blueprint "thm:signals-tc-segal-2026-time-reflection"
  (title := "Segal et al. (2026, arXiv:2605.15632) optical time-reflection and SU(1,1) temporal Fresnel theorem")
  (statement := /-- Certifies spatial-momentum conservation, blue-shift equivalence for $\Delta n < 0$,
    $D$-field continuity, $E$-field ratio, $\mathrm{SU}(1,1)$ Bogoliubov identity $\alpha_T^2 - \beta_T^2 = 1$,
    parametric energy injection $\alpha_T^2 + \beta_T^2 > 1$, and exponential rise-time decay. -/)]
theorem segal_2026_optical_time_reflection_identities
    (n1 n2 omega1 tau1 tau2 : ℝ)
    (hn1 : 0 < n1) (hn2 : 0 < n2) (hw1 : 0 < omega1) (hneq : n1 ≠ n2) (htau : tau1 < tau2) :
    n2 * timeInterfaceFrequency n1 n2 omega1 = n1 * omega1 ∧
      (omega1 < timeInterfaceFrequency n1 n2 omega1 ↔ n2 < n1) ∧
      temporalFresnelDRefract n1 n2 + temporalFresnelDReflect n1 n2 = 1 ∧
      temporalFresnelDRefract n1 n2 - temporalFresnelDReflect n1 n2 = n2 / n1 ∧
      temporalFresnelERefract n1 n2 / temporalFresnelEReflect n1 n2 = (n1 + n2) / (n1 - n2) ∧
      (timeInterfaceBogoliubovAlpha n1 n2) ^ 2 - (timeInterfaceBogoliubovBeta n1 n2) ^ 2 = 1 ∧
      (timeInterfaceBogoliubovAlpha n1 n2) ^ 2 + (timeInterfaceBogoliubovBeta n1 n2) ^ 2 =
        timeInterfaceEnergyRatio n1 n2 ∧
      1 < timeInterfaceEnergyRatio n1 n2 ∧
      0 < (timeInterfaceBogoliubovBeta n1 n2) ^ 2 ∧
      subCycleRiseTimeEnvelope omega1 tau2 < subCycleRiseTimeEnvelope omega1 tau1 := by
  have hprod : 0 < n1 * n2 := mul_pos hn1 hn2
  have hsq : Real.sqrt (n1 * n2) ^ 2 = n1 * n2 := Real.sq_sqrt (le_of_lt hprod)
  have hsq_pos : 0 < Real.sqrt (n1 * n2) := Real.sqrt_pos.mpr hprod
  have h_mom : n2 * timeInterfaceFrequency n1 n2 omega1 = n1 * omega1 := by
    unfold timeInterfaceFrequency
    field_simp [ne_of_gt hn2]
  have h_blue : omega1 < timeInterfaceFrequency n1 n2 omega1 ↔ n2 < n1 := by
    unfold timeInterfaceFrequency
    constructor
    · intro hlt
      have h1 : 1 < n1 / n2 := by nlinarith
      exact (one_lt_div hn2).mp h1
    · intro hlt
      have h1 : 1 < n1 / n2 := (one_lt_div hn2).mpr hlt
      nlinarith
  have h_dadd : temporalFresnelDRefract n1 n2 + temporalFresnelDReflect n1 n2 = 1 := by
    unfold temporalFresnelDRefract temporalFresnelDReflect
    field_simp [ne_of_gt hn1]
    ring
  have h_dsub : temporalFresnelDRefract n1 n2 - temporalFresnelDReflect n1 n2 = n2 / n1 := by
    unfold temporalFresnelDRefract temporalFresnelDReflect
    field_simp [ne_of_gt hn1]
    ring
  have h_eratio : temporalFresnelERefract n1 n2 / temporalFresnelEReflect n1 n2 = (n1 + n2) / (n1 - n2) := by
    unfold temporalFresnelERefract temporalFresnelEReflect
    have hdiff : n1 - n2 ≠ 0 := sub_ne_zero.mpr hneq
    field_simp [ne_of_gt hn1, ne_of_gt hn2, hdiff]
  have h_su11 :
      (timeInterfaceBogoliubovAlpha n1 n2) ^ 2 - (timeInterfaceBogoliubovBeta n1 n2) ^ 2 = 1 := by
    unfold timeInterfaceBogoliubovAlpha timeInterfaceBogoliubovBeta
    rw [div_pow, div_pow, mul_pow, show (2 : ℝ) ^ 2 = 4 by norm_num, hsq]
    field_simp [ne_of_gt hprod]
    ring
  have h_energy_eq :
      (timeInterfaceBogoliubovAlpha n1 n2) ^ 2 + (timeInterfaceBogoliubovBeta n1 n2) ^ 2 =
        timeInterfaceEnergyRatio n1 n2 := by
    unfold timeInterfaceBogoliubovAlpha timeInterfaceBogoliubovBeta timeInterfaceEnergyRatio
    rw [div_pow, div_pow, mul_pow, show (2 : ℝ) ^ 2 = 4 by norm_num, hsq]
    field_simp [ne_of_gt hprod]
    ring
  have h_energy_gt : 1 < timeInterfaceEnergyRatio n1 n2 := by
    unfold timeInterfaceEnergyRatio
    rw [one_lt_div (by positivity)]
    have hdiff_sq : 0 < (n1 - n2) ^ 2 := sq_pos_of_ne_zero (sub_ne_zero.mpr hneq)
    nlinarith
  have h_beta_pos : 0 < (timeInterfaceBogoliubovBeta n1 n2) ^ 2 := by
    unfold timeInterfaceBogoliubovBeta
    have hnum : n1 - n2 ≠ 0 := sub_ne_zero.mpr hneq
    have hfrac : (n1 - n2) / (2 * Real.sqrt (n1 * n2)) ≠ 0 :=
      div_ne_zero hnum (by positivity)
    exact sq_pos_of_ne_zero hfrac
  have h_exp : subCycleRiseTimeEnvelope omega1 tau2 < subCycleRiseTimeEnvelope omega1 tau1 := by
    unfold subCycleRiseTimeEnvelope
    apply Real.exp_lt_exp.mpr
    nlinarith
  exact ⟨h_mom, h_blue, h_dadd, h_dsub, h_eratio, h_su11, h_energy_eq, h_energy_gt, h_beta_pos, h_exp⟩

/-! ## Section 2: Twistor, Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$, & Circular-Polarization Handedness Preservation (`Segal et al. Fig. 2`) -/

/-- Helicity $h = \mathbf{S}\cdot\hat{\mathbf{k}}$ after reflection from a **spatial** mirror:
reverses $\mathbf{k} \mapsto -\mathbf{k}$ while keeping lab-frame transverse rotation unchanged,
flipping helicity $h_{\mathrm{spatial}} = -h_{\mathrm{in}}$. -/
@[blueprint "def:timecrystals-spatialmirrorhelicity" (title := "timecrystals: spatialMirrorHelicity")]
def spatialMirrorHelicity (h_in : ℝ) : ℝ := -h_in

/-- Helicity $h = \mathbf{S}\cdot\hat{\mathbf{k}}$ after **time-reflection** (phase conjugation):
reverses both $\mathbf{k} \mapsto -\mathbf{k}$ and lab-frame rotation $\mathbf{E} \mapsto \mathbf{E}^*$,
preserving helicity $h_{\mathrm{TR}} = +h_{\mathrm{in}}$ (Segal et al. 2026 Fig. 2). -/
@[blueprint "def:timecrystals-temporalreflectionhelicity" (title := "timecrystals: temporalReflectionHelicity")]
def temporalReflectionHelicity (h_in : ℝ) : ℝ := h_in

/-- Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$
$\mathrm{SU}(1,1)$ symplectic charge $\|\Psi\|^2 - \|\Phi\|^2$ between the forward time-refracted
Plücker branch $\Psi$ and the backward phase-conjugated time-reflected branch $\Phi$. -/
@[blueprint "def:timecrystals-dualschuberttimesymplecticcharge" (title := "timecrystals: dualSchubertTimeSymplecticCharge")]
def dualSchubertTimeSymplecticCharge (psi_sq phi_sq : ℝ) : ℝ :=
  psi_sq - phi_sq

/-- **Master Theorem 2 — Twistor / Dual-Schubert / $\mathbb{CP}^1$ Gimbal-Lock-Free
Circular-Polarization Preservation in Time-Reflection**:
Proves simultaneously:
1. Spatial mirrors invert helicity ($h_{\mathrm{spatial}} \neq h_{\mathrm{in}}$ for $h_{\mathrm{in}} \neq 0$),
   whereas time-reflection preserves helicity ($h_{\mathrm{TR}} = h_{\mathrm{in}}$);
2. At circular polarization ($\theta_{\mathrm{pitch}} = \pm \pi/2$), standard 3-vector Euler charts
   suffer gimbal lock (`eulerKinematicJacobianDet (±π/2) = 0`), whereas the $\mathbb{CP}^1$
   Bloch-sphere spinor remains unit-norm (`cp1BlochU² + cp1BlochV² + cp1BlochW² = 1`) with
   constant positive QFIM `cp1QfimMetric = 4 * cp1FubiniStudyMetric = 1`;
3. For a normalized incident field ($\|\Psi_0\|^2 = 1$), the Dual-Schubert time-interface output
   $(\Psi, \Phi) = (\alpha_T \Psi_0, \beta_T \Phi_0)$ conserves the $\mathrm{SU}(1,1)$ symplectic
   charge $\|\Psi\|^2 - \|\Phi\|^2 = 1$ identically. -/
@[blueprint "thm:signals-tc-twistor-dual-schubert-circular-polarization"
  (title := "Twistor / Dual-Schubert / CP^1 circular-polarization preservation in time-reflection")
  (statement := /-- Proves spatial helicity flip vs. temporal helicity preservation, Euler gimbal-lock
    collapse at circular polarization vs. unit CP^1 spinor QFIM = 1, and exact Dual-Schubert
    SU(1,1) symplectic conservation across a time interface. -/)]
theorem twistor_dual_schubert_circular_polarization_identities
    (h_in n1 n2 : ℝ) (hh : h_in ≠ 0) (hn1 : 0 < n1) (hn2 : 0 < n2) :
    spatialMirrorHelicity h_in = -h_in ∧
      spatialMirrorHelicity h_in ≠ h_in ∧
      temporalReflectionHelicity h_in = h_in ∧
      Signals.DFT.eulerKinematicJacobianDet (Real.pi / 2) = 0 ∧
      Signals.DFT.eulerKinematicJacobianDet (-Real.pi / 2) = 0 ∧
      (Signals.Superradiance.cp1BlochU (1 / Real.sqrt 2 : ℂ) (Complex.I / Real.sqrt 2)) ^ 2 +
        (Signals.Superradiance.cp1BlochV (1 / Real.sqrt 2 : ℂ) (Complex.I / Real.sqrt 2)) ^ 2 +
        (Signals.Superradiance.cp1BlochW (1 / Real.sqrt 2 : ℂ) (Complex.I / Real.sqrt 2)) ^ 2 = 1 ∧
      Signals.Superradiance.cp1QfimMetric = 4 * Signals.Superradiance.cp1FubiniStudyMetric ∧
      Signals.Superradiance.cp1QfimMetric = 1 ∧
      dualSchubertTimeSymplecticCharge
        ((timeInterfaceBogoliubovAlpha n1 n2) ^ 2)
        ((timeInterfaceBogoliubovBeta n1 n2) ^ 2) = 1 := by
  have h_euler_pos : Signals.DFT.eulerKinematicJacobianDet (Real.pi / 2) = 0 := by
    unfold Signals.DFT.eulerKinematicJacobianDet
    exact Real.cos_pi_div_two
  have h_euler_neg : Signals.DFT.eulerKinematicJacobianDet (-Real.pi / 2) = 0 := by
    unfold Signals.DFT.eulerKinematicJacobianDet
    rw [neg_div, Real.cos_neg, Real.cos_pi_div_two]
  have h_cp1_unit :
      Complex.normSq (1 / Real.sqrt 2 : ℂ) + Complex.normSq (Complex.I / Real.sqrt 2) = 1 := by
    have hsq : Real.sqrt 2 ^ 2 = 2 := Real.sq_sqrt (by norm_num)
    rw [Complex.normSq_div, Complex.normSq_div, Complex.normSq_one, Complex.normSq_I,
      Complex.normSq_ofReal]
    have h2 : Real.sqrt 2 * Real.sqrt 2 = 2 := by nlinarith [hsq]
    rw [h2]
    norm_num
  have h_bloch :=
    (Signals.Superradiance.grassmannian_cp1_maxwell_bloch_and_enz_identities
      (1 / Real.sqrt 2 : ℂ) (Complex.I / Real.sqrt 2) 0 0 0 0 0 0 0).2.1 h_cp1_unit
  have h_qfim :=
    (Signals.Superradiance.grassmannian_cp1_maxwell_bloch_and_enz_identities
      (1 / Real.sqrt 2 : ℂ) (Complex.I / Real.sqrt 2) 0 0 0 0 0 0 0).2.2.2
  have h_symp :
      dualSchubertTimeSymplecticCharge
        ((timeInterfaceBogoliubovAlpha n1 n2) ^ 2)
        ((timeInterfaceBogoliubovBeta n1 n2) ^ 2) = 1 := by
    unfold dualSchubertTimeSymplecticCharge timeInterfaceBogoliubovAlpha timeInterfaceBogoliubovBeta
    have hprod : 0 < n1 * n2 := mul_pos hn1 hn2
    have hsq : Real.sqrt (n1 * n2) ^ 2 = n1 * n2 := Real.sq_sqrt (le_of_lt hprod)
    rw [div_pow, div_pow, mul_pow, show (2 : ℝ) ^ 2 = 4 by norm_num, hsq]
    field_simp [ne_of_gt hprod]
    ring
  refine ⟨rfl, ?_, rfl, h_euler_pos, h_euler_neg, h_bloch, h_qfim.1, h_qfim.2.1, h_symp⟩
  unfold spatialMirrorHelicity
  intro heq
  apply hh
  linarith

/-! ## Section 3: Photonic Time Crystals (`PTC`s), $\mathrm{SL}(2,\mathbb{R})$ Floquet Monodromy, Momentum Bandgaps ($k$-Gaps), & Complex Plabic `VRC` Band-Edge Resolution -/

section PhotonicTimeCrystalFloquet

open Matrix

abbrev Mat2R := Matrix (Fin 2) (Fin 2) ℝ

/-- Temporal layer propagation matrix $T(n, \phi) \in \mathrm{SL}(2, \mathbb{R})$ acting on the
continuous Maxwell displacement state $(D, \frac{1}{ck}\partial_t D)^\top$ across duration $t$
with accumulated phase $\phi = (ck/n)t$:
$$T(n, \phi) = \begin{pmatrix} \cos\phi & n\sin\phi \\ -\frac{1}{n}\sin\phi & \cos\phi \end{pmatrix}.$$ -/
@[blueprint "def:timecrystals-ptclayermatrix" (title := "timecrystals: ptcLayerMatrix")]
def ptcLayerMatrix (n phi : ℝ) : Mat2R :=
  !![Real.cos phi, n * Real.sin phi; -(1 / n) * Real.sin phi, Real.cos phi]

/-- Two-layer Photonic Time Crystal (`PTC`) Floquet period monodromy matrix $M_T = T(n_2, \phi_2) T(n_1, \phi_1)$. -/
@[blueprint "def:timecrystals-ptcperiodmonodromy" (title := "timecrystals: ptcPeriodMonodromy")]
def ptcPeriodMonodromy (n1 phi1 n2 phi2 : ℝ) : Mat2R :=
  ptcLayerMatrix n2 phi2 * ptcLayerMatrix n1 phi1

/-- Half-trace Floquet discriminant $\Delta_{\mathrm{PTC}}(n_1, \phi_1, n_2, \phi_2) = \frac{1}{2}\operatorname{Tr}(M_T)$:
a mode lies inside a momentum bandgap ($k$-gap) iff $|\Delta_{\mathrm{PTC}}| > 1$. -/
@[blueprint "def:signals-tc-ptc-half-trace"
  (title := "Photonic Time Crystal (PTC) Floquet half-trace discriminant")
  (statement := /-- Define $\operatorname{ptcHalfTrace}(n_1, \phi_1, n_2, \phi_2) = \frac{1}{2}\operatorname{Tr}(M_T)$. -/)]
def ptcHalfTrace (n1 phi1 n2 phi2 : ℝ) : ℝ :=
  (Matrix.trace (ptcPeriodMonodromy n1 phi1 n2 phi2)) / 2

/-- Every temporal layer propagation matrix has unit determinant ($\det T(n, \phi) = 1$ for $n \neq 0$). -/
theorem ptcLayerMatrix_det (n phi : ℝ) (hn : n ≠ 0) :
    (ptcLayerMatrix n phi).det = 1 := by
  simp only [ptcLayerMatrix, Matrix.det_fin_two, Matrix.of_apply, Matrix.cons_val_zero,
    Matrix.cons_val_one]
  have hsc : Real.cos phi ^ 2 + Real.sin phi ^ 2 = 1 := Real.cos_sq_add_sin_sq phi
  field_simp [hn]
  nlinarith [hsc]

/-- Exact symplectic determinant $\det(M_T) = 1 \in \mathrm{SL}(2,\mathbb{R})$ of one PTC Floquet period. -/
theorem ptcPeriodMonodromy_det (n1 phi1 n2 phi2 : ℝ) (hn1 : n1 ≠ 0) (hn2 : n2 ≠ 0) :
    (ptcPeriodMonodromy n1 phi1 n2 phi2).det = 1 := by
  unfold ptcPeriodMonodromy
  rw [Matrix.det_mul, ptcLayerMatrix_det n2 phi2 hn2, ptcLayerMatrix_det n1 phi1 hn1, mul_one]

/-- Exact closed-form PTC Floquet half-trace discriminant:
$$\frac{1}{2}\operatorname{Tr}(M_T) = \cos\phi_1\cos\phi_2 - \frac{n_1^2 + n_2^2}{2 n_1 n_2}\sin\phi_1\sin\phi_2.$$ -/
theorem ptcHalfTrace_formula (n1 phi1 n2 phi2 : ℝ) (hn1 : n1 ≠ 0) (hn2 : n2 ≠ 0) :
    ptcHalfTrace n1 phi1 n2 phi2 =
      Real.cos phi1 * Real.cos phi2 -
        ((n1 ^ 2 + n2 ^ 2) / (2 * n1 * n2)) * Real.sin phi1 * Real.sin phi2 := by
  unfold ptcHalfTrace ptcPeriodMonodromy ptcLayerMatrix
  simp only [Matrix.trace, Matrix.diag, Fin.sum_univ_two, Matrix.mul_apply,
    Matrix.of_apply, Matrix.cons_val_zero, Matrix.cons_val_one]
  field_simp [hn1, hn2]
  ring

/-- **Master Theorem 3 — Photonic Time Crystal (`PTC`) Momentum Bandgap ($k$-Gap), Quarter-Wave
Subharmonic Parametric Gain, & Complex Plabic `VRC` Band-Edge Pole Resolution**:
Proves simultaneously:
1. Unimodular symplectic conservation $\det(M_T) = 1$;
2. At uniform index ($n_1 = n_2$), $\frac{1}{2}\operatorname{Tr}(M_T) = \cos(\phi_1 + \phi_2) \in [-1, 1]$
   (zero momentum gap);
3. At quarter-wave temporal Bragg resonance ($\phi_1 = \phi_2 = \pi/2$) with $n_1 \neq n_2$ ($n_1, n_2 > 0$),
   the Floquet half-trace satisfies $\Delta_{\mathrm{PTC}} = -\frac{n_1^2 + n_2^2}{2 n_1 n_2} < -1$,
   opening an unstable **momentum bandgap ($k$-gap)**;
4. The exact Floquet characteristic eigenvalues at $\phi_1 = \phi_2 = \pi/2$ are $\mu_1 = -n_1/n_2$
   and $\mu_2 = -n_2/n_1$, satisfying $\mu_1\mu_2 = 1$, $\mu_1 + \mu_2 = \operatorname{Tr}(M_T)$,
   negative sign (exact **subharmonic $\pi$-phase period doubling $2T$**), and exponential
   amplification $|\mu_1| > 1$ (when $n_2 < n_1$) or $|\mu_2| > 1$ (when $n_1 < n_2$);
5. At the $k$-gap band edge ($x_X = -1$ rational Bloch eigenvector singularity), our Complex
   Homogeneous Plabic `VRC` (`Signals.Plabic.gr24MutatedHomogeneousVRC`) satisfies exact
   orthogonality $V K^\top = 0$, non-singular Plücker minor $\Delta_{12} = x_2 - x_1$, strictly
   positive Kähler norm `vrcResonantPluckerNormSq ≥ 2`, and finite positive QFIM
   `vrcResonantQfimX1 = 4 * vrcResonantFubiniStudyX1 > 0`. -/
@[blueprint "thm:signals-tc-ptc-k-gap-floquet-vrc"
  (title := "PTC momentum bandgap (k-gap), subharmonic parametric gain, and Complex VRC band-edge theorem")
  (statement := /-- Certifies $\det(M_T) = 1$, absence of $k$-gap when $n_1 = n_2$, opening of
    a momentum bandgap ($|\frac{1}{2}\operatorname{Tr} M_T| > 1$) at $\phi_1 = \phi_2 = \pi/2$
    for $n_1 \neq n_2$, exact subharmonic negative Floquet eigenvalues $-n_1/n_2$ and $-n_2/n_1$,
    and pole-free Complex Plabic VRC band-edge QFIM $= 4 g^{\mathrm{FS}} > 0$. -/)]
theorem ptc_quarter_wave_momentum_gap_and_vrc_identities
    (n1 n2 phi1 phi2 x1_r x2_r : ℝ) (x1_c x2_c : ℂ)
    (hn1 : 0 < n1) (hn2 : 0 < n2) (hneq : n1 ≠ n2) :
    let mt_res := ptcPeriodMonodromy n1 (Real.pi / 2) n2 (Real.pi / 2)
    let vrc_res := Signals.Plabic.gr24MutatedHomogeneousVRC x1_c x2_c (-1)
    (ptcPeriodMonodromy n1 phi1 n2 phi2).det = 1 ∧
      ptcHalfTrace n1 phi1 n1 phi2 = Real.cos (phi1 + phi2) ∧
      (-1 ≤ ptcHalfTrace n1 phi1 n1 phi2 ∧ ptcHalfTrace n1 phi1 n1 phi2 ≤ 1) ∧
      ptcHalfTrace n1 (Real.pi / 2) n2 (Real.pi / 2) = -timeInterfaceEnergyRatio n1 n2 ∧
      ptcHalfTrace n1 (Real.pi / 2) n2 (Real.pi / 2) < -1 ∧
      mt_res = !![-(n2 / n1), 0; 0, -(n1 / n2)] ∧
      (-(n2 / n1)) * (-(n1 / n2)) = 1 ∧
      (-(n2 / n1)) + (-(n1 / n2)) = Matrix.trace mt_res ∧
      (n2 < n1 → 1 < |-(n1 / n2)|) ∧
      vrc_res.vectors * vrc_res.relations.transpose = 0 ∧
      Signals.Plabic.plucker2x4Minor vrc_res.boundaryMatrix 1 2 = x2_c - x1_c ∧
      2 ≤ Signals.DFT.vrcResonantPluckerNormSq x1_r x2_r ∧
      0 < Signals.DFT.vrcResonantQfimX1 x1_r x2_r ∧
      Signals.DFT.vrcResonantQfimX1 x1_r x2_r = 4 * Signals.DFT.vrcResonantFubiniStudyX1 x1_r x2_r := by
  have hn1_ne : n1 ≠ 0 := ne_of_gt hn1
  have hn2_ne : n2 ≠ 0 := ne_of_gt hn2
  have h_det := ptcPeriodMonodromy_det n1 phi1 n2 phi2 hn1_ne hn2_ne
  have h_same : ptcHalfTrace n1 phi1 n1 phi2 = Real.cos (phi1 + phi2) := by
    rw [ptcHalfTrace_formula n1 phi1 n1 phi2 hn1_ne hn1_ne]
    have hfac : (n1 ^ 2 + n1 ^ 2) / (2 * n1 * n1) = 1 := by
      field_simp [hn1_ne]; ring
    rw [hfac, Real.cos_add]
    ring
  have h_band :
      -1 ≤ ptcHalfTrace n1 phi1 n1 phi2 ∧ ptcHalfTrace n1 phi1 n1 phi2 ≤ 1 := by
    rw [h_same]
    exact ⟨Real.neg_one_le_cos _, Real.cos_le_one _⟩
  have h_qw_ht :
      ptcHalfTrace n1 (Real.pi / 2) n2 (Real.pi / 2) = -timeInterfaceEnergyRatio n1 n2 := by
    rw [ptcHalfTrace_formula n1 (Real.pi / 2) n2 (Real.pi / 2) hn1_ne hn2_ne,
      Real.cos_pi_div_two, Real.sin_pi_div_two]
    unfold timeInterfaceEnergyRatio
    ring
  have h_qw_lt : ptcHalfTrace n1 (Real.pi / 2) n2 (Real.pi / 2) < -1 := by
    rw [h_qw_ht]
    have hgt := (segal_2026_optical_time_reflection_identities
      n1 n2 1 0 1 hn1 hn2 (by norm_num) hneq (by norm_num)).2.2.2.2.2.2.2.1
    linarith
  have h_qw_mat :
      ptcPeriodMonodromy n1 (Real.pi / 2) n2 (Real.pi / 2) =
        !![-(n2 / n1), 0; 0, -(n1 / n2)] := by
    unfold ptcPeriodMonodromy ptcLayerMatrix
    ext i j
    fin_cases i <;> fin_cases j <;>
      simp [Real.cos_pi_div_two, Real.sin_pi_div_two, Matrix.mul_apply, Fin.sum_univ_two] <;>
      field_simp [hn1_ne, hn2_ne]
  have h_eig_prod : (-(n2 / n1)) * (-(n1 / n2)) = 1 := by
    field_simp [hn1_ne, hn2_ne]
  have h_eig_sum :
      (-(n2 / n1)) + (-(n1 / n2)) =
        Matrix.trace (ptcPeriodMonodromy n1 (Real.pi / 2) n2 (Real.pi / 2)) := by
    rw [h_qw_mat]
    simp [Matrix.trace, Matrix.diag, Fin.sum_univ_two]
  have h_amp : n2 < n1 → 1 < |-(n1 / n2)| := by
    intro hlt
    rw [abs_neg, abs_of_pos (div_pos hn1 hn2)]
    exact (one_lt_div hn2).mpr hlt
  have h_vrc :=
    (Signals.DFT.maxwell_vacuum_vs_dft_electron_density_ddf_pressure_polariton_plasmon_and_m1_m2_m3_identities
      0 1 1 1 1 1 1 1 1 x1_c x2_c (by norm_num) (by norm_num)).2.2.2.2.2.2.2.2.2
  let dummyJet : Signals.DFT.PluckerDirectionalJet :=
    { rho := 1, dpsi_norm_sq := 1, drho := 0, A_mu := 0 }
  have h_vrc_qfim :=
    (Signals.DFT.vrc_fubini_study_kahler_qfim_pole_free_resonance_and_critique_fixes_identities
      x1_r x2_r dummyJet 1 1 1 1 1 1 1 1 (by norm_num) (by norm_num))
  exact ⟨h_det, h_same, h_band, h_qw_ht, h_qw_lt, h_qw_mat, h_eig_prod, h_eig_sum, h_amp,
    h_vrc.1, h_vrc.2.1, h_vrc_qfim.2.1,
    h_vrc_qfim.2.2.2.2.2.2.1, h_vrc_qfim.2.2.2.2.1⟩

end PhotonicTimeCrystalFloquet

/-! ## Section 4: Unification of `CTC` (Wu 2026), `DTC` ($\mathbb{CP}^1$ Spinor), & `PTC` Across `DFT` Carrier Density $\rho_e(t)$, `SQG/DDF` Pressure Modulation $\Delta P(t)$, Three-Channel QFIM, & Landauer Bounds -/

/-- Hopf limit-cycle squared amplitude $r_*^2(\mu_{\mathrm{ctc}}, g_{\mathrm{sat}}) = \mu_{\mathrm{ctc}} / g_{\mathrm{sat}}$
for Wu et al. (2026) `PAM` Continuous Time Crystal (`CTC`) oscillations on the collective
$\mathbb{CP}^1$ Bloch sphere when $W > W_{\mathrm{th}}$. -/
@[blueprint "def:timecrystals-ctchopflimitcycleradiussq" (title := "timecrystals: ctcHopfLimitCycleRadiusSq")]
def ctcHopfLimitCycleRadiusSq (mu_ctc g_sat : ℝ) : ℝ :=
  mu_ctc / g_sat

/-- Exact $\mathbb{CP}^1$ Floquet $\pi$-pulse spin-flip matrix $X_{\pi} = -i\sigma_x$
driving a Discrete Time Crystal (`DTC`): $X_\pi^2 = -I$ (exact $2T$ period return up to
overall projective phase on $\mathbb{CP}^1$, preserving $u^2 + v^2 + w^2 = 1$). -/
@[blueprint "def:timecrystals-dtcpipulsespinormatrix" (title := "timecrystals: dtcPiPulseSpinorMatrix")]
def dtcPiPulseSpinorMatrix : Matrix (Fin 2) (Fin 2) ℂ :=
  !![0, -Complex.I; -Complex.I, 0]

/-- Temporal density-Fisher osmotic squared speed $v_{\mathrm{osm}, t}^2(\hbar, m, \rho, \partial_t\rho) =
\left(\frac{\hbar}{2m}\frac{\partial_t\rho}{\rho}\right)^2$, the temporal dual of Channel 2 in
the Three-Channel Plücker–Madelung–QFIM decomposition inside a $k$-gap. -/
@[blueprint "def:timecrystals-temporalosmoticfisherspeedsq" (title := "timecrystals: temporalOsmoticFisherSpeedSq")]
def temporalOsmoticFisherSpeedSq (hbar m rho drho_dt : ℝ) : ℝ :=
  (hbar / (2 * m) * (drho_dt / rho)) ^ 2

/-- Causal high-frequency electromagnetic front speed $v_{\mathrm{front}}(c, n_\infty) = c / n_\infty$
(bounded by $c$ for $n_\infty \ge 1$, ensuring no FTL signaling in dispersive/PTC media). -/
@[blueprint "def:timecrystals-causalfrontspeed" (title := "timecrystals: causalFrontSpeed")]
def causalFrontSpeed (c n_inf : ℝ) : ℝ :=
  c / n_inf

/-- **Master Theorem 4 — Unified Time-Crystal Mechanics (`CTC`, `DTC`, `PTC`, `DFT`, `SQG/DDF`,
Three-Channel `QFIM`, Causality, & Landauer Accounting)**:
Proves simultaneously:
1. **CTC (Wu 2026 `PAM` phase)**: Hopf saturation $\mu_{\mathrm{ctc}} r_*^2 - g_{\mathrm{sat}} r_*^4 = 0$
   with positive limit-cycle radius $r_*^2 > 0$;
2. **DTC ($\mathbb{CP}^1$ Floquet $2T$ return)**: $X_\pi^2 = -I$ and $X_\pi^4 = I$, while
   single-period action inverts Bloch inversion $w \mapsto -w$ (subharmonic $2T$ oscillation);
3. **CdO Two-Photon Carrier Excitation (`QCI-GXC` `DFT` Permittivity)**: Raising free-carrier
   electron density $\rho_0 \to \rho_0 + \Delta\rho$ ($\Delta\rho > 0$) lowers `dftElectronDensityPermittivity`
   ($\varepsilon_r(\rho_0 + \Delta\rho) < \varepsilon_r(\rho_0)$), directly explaining why
   $\Delta n < 0$ and the time-reflected wave is blue-shifted in Segal et al. (2026);
4. **`SQG/DDF` Pressure-Difference Time Modulation**: Raising the local pressure drop
   $\Delta P_2 > \Delta P_1$ strictly elevates `ddfPressureGradientRefractiveIndex`
   ($n_{\mathrm{DDF}}(\Delta P_2) > n_{\mathrm{DDF}}(\Delta P_1)$);
5. **Three-Channel Plücker–Madelung–QFIM ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$)**:
   The temporal osmotic channel `temporalOsmoticFisherSpeedSq` is strictly positive whenever
   $\partial_t\rho \neq 0$ inside a $k$-gap, and `cp1QfimMetric = 4 * cp1FubiniStudyMetric = 1`;
6. **Causality & Landauer Thermodynamic Floor**: For $n_\infty \ge 1$, `causalFrontSpeed c n_inf ≤ c`,
   and reading/resetting a time-crystal subharmonic memory bit satisfies
   $k_B T \ln 2 \le \operatorname{closedLoopErasureAndMemoryResetHeat}(k_B T \ln 2, F, Q_{\mathrm{oh}})$. -/
@[blueprint "thm:signals-tc-unified-ctc-dtc-ptc-dft-ddf-qfim"
  (title := "Unified CTC, DTC, and PTC mechanics across CP^1 spinors, DFT permittivity, SQG/DDF pressure modulation, Three-Channel QFIM, causality, and Landauer bounds")
  (statement := /-- Certifies Wu 2026 CTC Hopf limit cycle, DTC 2T period-doubling on CP^1,
    DFT carrier-density lowering of permittivity explaining Segal et al.'s Delta_n < 0 blue shift,
    SQG/DDF pressure-modulation refractive shift, positive temporal osmotic Fisher speed,
    subluminal causal front velocity, and closed-loop Landauer erasure heat floor. -/)]
theorem unified_ctc_dtc_ptc_dft_ddf_qfim_identities
    (mu_ctc g_sat rho0 delta_rho alpha_pol omega_sq p_amb p_loc1 p_loc2 rho_ddf c_vac
      hbar m_eff rho_tc drho_dt n_inf kBT_ln2 fidelity q_oh : ℝ)
    (hmu : 0 < mu_ctc) (hg : 0 < g_sat)
    (halpha : 0 < alpha_pol) (h_drho : 0 < delta_rho) (h_om : 0 < omega_sq)
    (hp_drop : p_loc2 < p_loc1) (h_rddf : 0 < rho_ddf) (hc : 0 < c_vac)
    (hm : 0 < m_eff) (hhbar : 0 < hbar) (hrho_tc : rho_tc ≠ 0) (hdrho_dt : drho_dt ≠ 0)
    (hn_inf : 1 ≤ n_inf) (_hkbt : 0 < kBT_ln2) (hqoh : 0 ≤ q_oh) :
    let r2 := ctcHopfLimitCycleRadiusSq mu_ctc g_sat
    0 < r2 ∧
      mu_ctc * r2 - g_sat * r2 ^ 2 = 0 ∧
      dtcPiPulseSpinorMatrix * dtcPiPulseSpinorMatrix = -(1 : Matrix (Fin 2) (Fin 2) ℂ) ∧
      (dtcPiPulseSpinorMatrix ^ 4) = (1 : Matrix (Fin 2) (Fin 2) ℂ) ∧
      Signals.Superradiance.cp1BlochW (-Complex.I * 0) (-Complex.I * 1) =
        -Signals.Superradiance.cp1BlochW 1 0 ∧
      Signals.DFT.dftElectronDensityPermittivity (rho0 + delta_rho) alpha_pol omega_sq <
        Signals.DFT.dftElectronDensityPermittivity rho0 alpha_pol omega_sq ∧
      Signals.DFT.ddfPressureGradientRefractiveIndex p_amb p_loc1 rho_ddf (c_vac ^ 2) <
        Signals.DFT.ddfPressureGradientRefractiveIndex p_amb p_loc2 rho_ddf (c_vac ^ 2) ∧
      0 < temporalOsmoticFisherSpeedSq hbar m_eff rho_tc drho_dt ∧
      causalFrontSpeed c_vac n_inf ≤ c_vac ∧
      kBT_ln2 ≤ Signals.QuantumCausalInference.closedLoopErasureAndMemoryResetHeat kBT_ln2 fidelity q_oh := by
  have hr2_pos : 0 < ctcHopfLimitCycleRadiusSq mu_ctc g_sat := div_pos hmu hg
  have h_hopf : mu_ctc * ctcHopfLimitCycleRadiusSq mu_ctc g_sat -
      g_sat * (ctcHopfLimitCycleRadiusSq mu_ctc g_sat) ^ 2 = 0 := by
    unfold ctcHopfLimitCycleRadiusSq
    field_simp [ne_of_gt hg]
    ring
  have h_dtc2 : dtcPiPulseSpinorMatrix * dtcPiPulseSpinorMatrix = -(1 : Matrix (Fin 2) (Fin 2) ℂ) := by
    ext i j
    fin_cases i <;> fin_cases j <;>
      simp [dtcPiPulseSpinorMatrix, Matrix.mul_apply, Fin.sum_univ_two]
  have h_dtc4 : dtcPiPulseSpinorMatrix ^ 4 = (1 : Matrix (Fin 2) (Fin 2) ℂ) := by
    have h2 : dtcPiPulseSpinorMatrix ^ 2 = -(1 : Matrix (Fin 2) (Fin 2) ℂ) := by
      rw [pow_two]; exact h_dtc2
    calc
      dtcPiPulseSpinorMatrix ^ 4 = (dtcPiPulseSpinorMatrix ^ 2) ^ 2 := by
        rw [show (4 : ℕ) = 2 * 2 by rfl, pow_mul]
      _ = (-(1 : Matrix (Fin 2) (Fin 2) ℂ)) ^ 2 := by rw [h2]
      _ = 1 := by norm_num
  have h_bloch_flip :
      Signals.Superradiance.cp1BlochW (-Complex.I * 0) (-Complex.I * 1) =
        -Signals.Superradiance.cp1BlochW 1 0 := by
    unfold Signals.Superradiance.cp1BlochW
    simp [Complex.normSq_apply]
  have h_dft_drop :
      Signals.DFT.dftElectronDensityPermittivity (rho0 + delta_rho) alpha_pol omega_sq <
        Signals.DFT.dftElectronDensityPermittivity rho0 alpha_pol omega_sq := by
    unfold Signals.DFT.dftElectronDensityPermittivity
    have hnum : alpha_pol * rho0 < alpha_pol * (rho0 + delta_rho) := by nlinarith
    have hdiv : alpha_pol * rho0 / omega_sq < alpha_pol * (rho0 + delta_rho) / omega_sq :=
      div_lt_div_of_pos_right hnum h_om
    linarith
  have h_ddf_inc :
      Signals.DFT.ddfPressureGradientRefractiveIndex p_amb p_loc1 rho_ddf (c_vac ^ 2) <
        Signals.DFT.ddfPressureGradientRefractiveIndex p_amb p_loc2 rho_ddf (c_vac ^ 2) := by
    unfold Signals.DFT.ddfPressureGradientRefractiveIndex
    have hc2 : 0 < c_vac ^ 2 := sq_pos_of_ne_zero (ne_of_gt hc)
    have hden : 0 < rho_ddf * c_vac ^ 2 := mul_pos h_rddf hc2
    have hnum : 2 * (p_amb - p_loc1) < 2 * (p_amb - p_loc2) := by linarith
    have hdiv := div_lt_div_of_pos_right hnum hden
    linarith
  have h_osm_pos : 0 < temporalOsmoticFisherSpeedSq hbar m_eff rho_tc drho_dt := by
    unfold temporalOsmoticFisherSpeedSq
    have hne : hbar / (2 * m_eff) * (drho_dt / rho_tc) ≠ 0 :=
      mul_ne_zero (div_ne_zero (ne_of_gt hhbar) (by positivity))
        (div_ne_zero hdrho_dt hrho_tc)
    exact sq_pos_of_ne_zero hne
  have h_causal : causalFrontSpeed c_vac n_inf ≤ c_vac := by
    unfold causalFrontSpeed
    exact div_le_self (le_of_lt hc) hn_inf
  have h_landauer :
      kBT_ln2 ≤ Signals.QuantumCausalInference.closedLoopErasureAndMemoryResetHeat kBT_ln2 fidelity q_oh := by
    unfold Signals.QuantumCausalInference.closedLoopErasureAndMemoryResetHeat
      Signals.QuantumCausalInference.delRioConditionalLandauerHeat
      Signals.QuantumCausalInference.conditionalEntropyLinearBits
    linarith
  exact ⟨hr2_pos, h_hopf, h_dtc2, h_dtc4, h_bloch_flip, h_dft_drop, h_ddf_inc,
    h_osm_pos, h_causal, h_landauer⟩

/-! ## Section 5: Virtual, Off-Shell, & Tachyonic Modes in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$ vs. the Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$ Light-Cone Restriction -/

/-- Off-shell virtual photon-pair creation density $|\beta_T(n_1, n_2)|^2 = \frac{(n_1 - n_2)^2}{4 n_1 n_2}$
generated across a non-adiabatic temporal boundary ($n_1 \neq n_2$): vanishes identically on the
on-shell $\mathrm{Gr}_{>0}(2,4)$ limit ($n_1 = n_2$) and becomes strictly positive in
$\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$. -/
@[blueprint "def:timecrystals-ptcvirtualpairdensity" (title := "timecrystals: ptcVirtualPairDensity")]
def ptcVirtualPairDensity (n1 n2 : ℝ) : ℝ :=
  (timeInterfaceBogoliubovBeta n1 n2) ^ 2

/-- Dimensionless quarter-wave `PTC` imaginary Floquet growth exponent
$\gamma_T = |\ln(n_1/n_2)| = \operatorname{arccosh}\!\left(\frac{n_1^2 + n_2^2}{2 n_1 n_2}\right)$
inside the temporal tachyonic $k$-gap ($\Delta_{\mathrm{PTC}} < -1$). -/
@[blueprint "def:timecrystals-ptcfloquetgrowthratelog" (title := "timecrystals: ptcFloquetGrowthRateLog")]
def ptcFloquetGrowthRateLog (n1 n2 : ℝ) : ℝ :=
  |Real.log (n1 / n2)|

/-- **Master Theorem 5 — Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$ On-Shell Light-Cone
Restriction vs. Virtual, Off-Shell, and Tachyonic Modes in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$**:
Proves simultaneously:
1. **Positive Grassmannian $\mathrm{Gr}_{>0}(2,4)$ (On-Shell Causal Exterior)**:
   - Subluminal light-cone interior ($|\beta| < 1$): `0 < causalLightconeInterval beta`;
   - Real on-shell action ($\operatorname{Im}\mathcal{S} = 0$): `offShellBohmStressTensorUu r_rho 0 = r_rho`;
   - Uniform-index propagation ($n_1 = n_2$): zero virtual pair creation (`ptcVirtualPairDensity n1 n1 = 0`),
     zero $k$-gap growth (`ptcFloquetGrowthRateLog n1 n1 = 0`), and real Floquet band (`-1 ≤ ptcHalfTrace n1 phi1 n1 phi2 ≤ 1`);
2. **Tachyonic / Spacelike Sector in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$**:
   - Spacelike exterior / ER interior ($|\beta_{\mathrm{sp}}| > 1$): `causalLightconeInterval beta_sp < 0`;
   - Grassmannian Bogoliubov shear-fracture equivalence (`IsShearFractureUnstable ↔ 1 < De/De_c`);
   - Quarter-wave `PTC` $k$-gap ($n_1 \neq n_2$): $\Delta_{\mathrm{PTC}} < -1$, negative monodromy eigenvalues
     $-n_2/n_1 < 0$ and $-n_1/n_2 < 0$ (outside positive-minor $\mathrm{Gr}_{>0}(2,4)$), and strictly
     positive imaginary Floquet growth rate `0 < ptcFloquetGrowthRateLog n1 n2`;
3. **Off-Shell / Virtual Sector in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$**:
   - Complex action gradient ($G_{\operatorname{Im}\mathcal{S}} > R_\rho$) yields negative Bohmian null stress
     `offShellBohmStressTensorUu r_rho g_im_s < 0`;
   - Time-interface virtual pair creation is strictly positive (`0 < ptcVirtualPairDensity n1 n2`)
     and elevates total EM energy (`1 < timeInterfaceEnergyRatio n1 n2`);
4. **Boundary No-Signaling & Causal Front Bound**:
   - Remote phase twists $\theta_B$ cannot signal across Alice's marginal
     (`erEprNoSignalingMarginalA p00 p01 theta_b = p00 + p01`), and physical wave fronts obey
     `causalFrontSpeed c_vac n_inf ≤ c_vac`. -/
@[blueprint "thm:signals-tc-gr-c24-vs-gr-pos-tachyons-offshell"
  (title := "Positive Grassmannian light-cone restriction vs. virtual, off-shell, and tachyonic sectors in Complex Grassmannian Gr_C(2,4) and PTCs")
  (statement := /-- Certifies the exact partition separating on-shell causal Positive Grassmannian
    $\mathrm{Gr}_{>0}(2,4)$ propagation from virtual ($\beta_T^2 > 0$), off-shell ($\operatorname{Im}\mathcal{S} \neq 0$,
    $\Sigma_{uu}^{\mathrm{Bohm}} < 0$), and tachyonic ($1-\beta^2 < 0$, $\mathrm{De}/\mathrm{De}_c > 1$,
    PTC $k$-gap $\gamma_T > 0$) modes in $\mathrm{Gr}_{\mathbb{C}}(2,4) \setminus \mathrm{Gr}_{\ge 0}(2,4)$,
    while preserving boundary no-signaling and subluminal front speed. -/)]
theorem gr_c24_vs_gr_pos_virtual_offshell_tachyon_and_ptc_k_gap_identities
    (p : Signals.DDF.GrassmannianGPEParams) (W K : Matrix (Fin 2) (Fin 2) ℂ)
    (beta_sub beta_sp r_rho g_im_s n1 n2 phi1 phi2 rho0_gpe p00 p01 theta_b c_vac n_inf : ℝ)
    (h_sub : |beta_sub| < 1) (h_sp : 1 < |beta_sp|)
    (h_off : r_rho < g_im_s)
    (hn1 : 0 < n1) (hn2 : 0 < n2) (hneq : n1 ≠ n2)
    (hp_hbar : 0 < p.hbar) (hp_mass : 0 < p.mass)
    (h_k : 0 ≤ Signals.DDF.fubiniStudyKineticNorm W K)
    (h_rho0 : 0 < rho0_gpe)
    (hc : 0 < c_vac) (hn_inf : 1 ≤ n_inf) :
    0 < Signals.QuantumCausalInference.causalLightconeInterval beta_sub ∧
      Signals.DFT.offShellBohmStressTensorUu r_rho 0 = r_rho ∧
      ptcVirtualPairDensity n1 n1 = 0 ∧
      ptcFloquetGrowthRateLog n1 n1 = 0 ∧
      (-1 ≤ ptcHalfTrace n1 phi1 n1 phi2 ∧ ptcHalfTrace n1 phi1 n1 phi2 ≤ 1) ∧
      Signals.QuantumCausalInference.causalLightconeInterval beta_sp < 0 ∧
      (Signals.DDF.IsShearFractureUnstable p W K rho0_gpe ↔
        1 < Signals.DDF.grassmannianDeborahFractureRatio p.hbar p.mass
          ((p.hbar ^ 2 / (2 * p.mass)) * Signals.DDF.fubiniStudyKineticNorm W K) 0
          (p.g_coupling * ((Signals.DDF.kahlerDetFactor W) ^ (-p.modular_weight)) * rho0_gpe) 0) ∧
      ptcHalfTrace n1 (Real.pi / 2) n2 (Real.pi / 2) < -1 ∧
      -(n2 / n1) < 0 ∧
      -(n1 / n2) < 0 ∧
      0 < ptcFloquetGrowthRateLog n1 n2 ∧
      Signals.DFT.offShellBohmStressTensorUu r_rho g_im_s < 0 ∧
      0 < ptcVirtualPairDensity n1 n2 ∧
      1 < timeInterfaceEnergyRatio n1 n2 ∧
      Signals.DFT.erEprNoSignalingMarginalA p00 p01 theta_b = p00 + p01 ∧
      causalFrontSpeed c_vac n_inf ≤ c_vac := by
  have h_sub_sq : beta_sub ^ 2 < 1 := by
    have := sq_lt_sq' (by linarith [neg_lt_of_abs_lt h_sub]) (lt_of_abs_lt h_sub)
    nlinarith
  have h_sp_sq : 1 < beta_sp ^ 2 := by
    have h1 : 1 < |beta_sp| ^ 2 := by nlinarith [abs_nonneg beta_sp]
    simpa [sq_abs] using h1
  have h_lc_sub : 0 < Signals.QuantumCausalInference.causalLightconeInterval beta_sub := by
    unfold Signals.QuantumCausalInference.causalLightconeInterval
    linarith
  have h_lc_sp : Signals.QuantumCausalInference.causalLightconeInterval beta_sp < 0 := by
    unfold Signals.QuantumCausalInference.causalLightconeInterval
    linarith
  have h_vp0 : ptcVirtualPairDensity n1 n1 = 0 := by
    unfold ptcVirtualPairDensity timeInterfaceBogoliubovBeta
    simp
  have h_gr0 : ptcFloquetGrowthRateLog n1 n1 = 0 := by
    unfold ptcFloquetGrowthRateLog
    rw [div_self (ne_of_gt hn1), Real.log_one, abs_zero]
  have h_gr_pos : 0 < ptcFloquetGrowthRateLog n1 n2 := by
    unfold ptcFloquetGrowthRateLog
    apply abs_pos.mpr
    intro hlog
    have hpos : 0 < n1 / n2 := div_pos hn1 hn2
    rcases Real.log_eq_zero.mp hlog with h0 | h1 | hm1
    · exact absurd h0 (ne_of_gt hpos)
    · exact hneq (by field_simp [ne_of_gt hn2] at h1; linarith)
    · exact absurd hm1 (by linarith)
  have h_ptc := ptc_quarter_wave_momentum_gap_and_vrc_identities
    n1 n2 phi1 phi2 0 0 0 0 hn1 hn2 hneq
  have h_segal := segal_2026_optical_time_reflection_identities
    n1 n2 1 0 1 hn1 hn2 (by norm_num) hneq (by norm_num)
  have h_bog := (Signals.DDF.grassmannian_bogoliubov_proca_and_deborah_fracture_identities
    p W K rho0_gpe 1 1 1 hp_hbar hp_mass h_k (by norm_num) h_rho0 (by norm_num)
    (by norm_num)).2.2.1
  exact ⟨h_lc_sub,
    by unfold Signals.DFT.offShellBohmStressTensorUu; ring,
    h_vp0,
    h_gr0,
    h_ptc.2.2.1,
    h_lc_sp,
    h_bog,
    h_ptc.2.2.2.2.1,
    neg_lt_zero.mpr (div_pos hn2 hn1),
    neg_lt_zero.mpr (div_pos hn1 hn2),
    h_gr_pos,
    by unfold Signals.DFT.offShellBohmStressTensorUu; linarith,
    h_segal.2.2.2.2.2.2.2.2.1,
    h_segal.2.2.2.2.2.2.2.1,
    by unfold Signals.DFT.erEprNoSignalingMarginalA; ring,
    div_le_self (le_of_lt hc) hn_inf⟩

end

end Signals.TimeCrystals
