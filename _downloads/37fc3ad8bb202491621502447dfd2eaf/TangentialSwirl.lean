module

public import Architect
public import Mathlib.Tactic

@[expose] public section

namespace Signals.TangentialSwirl

/-! # Physical Correlates of Tangential Swirl Forces & Flows

Formalizes the six real physical mechanisms that share geometry or $1/r$
scaling with the synthetic non-conservative tangential swirl force
$\mathbf{a}_{\mathrm{swirl}} = (\kappa M / r)(\hat{\mathbf{s}} \times \hat{\mathbf{r}})$
and distinguishes position-only non-conservative forces from velocity-dependent
work-free forces and potential velocity fields:

1. **Faraday / Widerøe Betatron Azimuthal Field** (`Kerst 1941`):
   $E_\phi(r) = -\dot{\Phi}/(2\pi r)$, exact circulation $\oint E_\phi\,dl = -\dot{\Phi}$,
   and Widerøe $2:1$ flux condition $\bar{B} = 2 B_{\mathrm{orbit}}$.
2. **Quantized Superfluid Vortex** (`Onsager 1949`, `Vinen 1961`):
   $v_\theta(r) = n\hbar/(mr)$, exact circulation $\Gamma_n = 2\pi r v_\theta = n h / m$.
3. **OAM Optical-Vortex Torque & Poynting–Robertson Drag** (`Allen 1992`, `Burns–Lamy–Soter 1979`):
   $J_z / E = \ell / \omega$ and inspiral lifetime $\tau_{\mathrm{PR}} = c r_0^2 / (4 \beta_{\mathrm{rad}} GM_\odot)$.
4. **1.5PN Lense–Thirring Frame Dragging** (`Lense–Thirring 1918`, `Everitt 2011` GP-B):
   exact work-freedom $\mathbf{v}\cdot(\mathbf{B}_g \times \mathbf{v}) = 0$ and exact $r^{-3}$ decay.
5. **Coriolis Force** (`Coriolis 1835`):
   exact work-freedom $\mathbf{v}\cdot(-2\boldsymbol{\Omega}\times\mathbf{v}) = 0$ and mid-latitude
   parameter $f = 2\Omega\sin\phi$.
6. **Shakura–Sunyaev $\alpha$-Disk Viscous Shear** (`Shakura & Sunyaev 1973`):
   $\nu = \alpha_{\mathrm{SS}} c_s H$, steady accretion $\dot{M} = 3\pi\nu\Sigma$, and
   inward drift $v_r = -3\nu/(2r)$. -/

/-- Exact 3D dot product. -/
def dot3 (a b : ℝ × ℝ × ℝ) : ℝ :=
  a.1 * b.1 + a.2.1 * b.2.1 + a.2.2 * b.2.2

/-- Exact 3D cross product. -/
def cross3 (a b : ℝ × ℝ × ℝ) : ℝ × ℝ × ℝ :=
  (a.2.1 * b.2.2 - a.2.2 * b.2.1,
   a.2.2 * b.1 - a.1 * b.2.2,
   a.1 * b.2.1 - a.2.1 * b.1)

/-- Faraday-induced azimuthal electric field $E_\phi(r) = -\dot{\Phi}/(2\pi r)$. -/
@[blueprint "def:tangentialswirl-faraday-e-phi"
  (title := "Faraday azimuthal electric field")]
noncomputable def faradayAzimuthalE (phi_dot r : ℝ) : ℝ :=
  -phi_dot / (2 * Real.pi * r)

/-- Widerøe betatron radial equilibrium residual $\bar{B} - 2 B_{\mathrm{orbit}}$. -/
@[blueprint "def:tangentialswirl-betatron-residual"
  (title := "Wideroe betatron 2:1 flux condition residual")]
def betatronFluxResidual (b_avg b_orbit : ℝ) : ℝ :=
  b_avg - 2 * b_orbit

/-- Quantized superfluid vortex azimuthal velocity $v_\theta(r) = n h / (2\pi m r)$. -/
@[blueprint "def:tangentialswirl-vortex-vtheta"
  (title := "Quantized superfluid vortex azimuthal speed")]
noncomputable def superfluidVortexSpeed (n_q h_planck m r : ℝ) : ℝ :=
  n_q * h_planck / (2 * Real.pi * m * r)

/-- Poynting–Robertson solar inspiral lifetime $\tau_{\mathrm{PR}} = c r_0^2 / (4 \beta_{\mathrm{rad}} GM_\odot)$. -/
@[blueprint "def:tangentialswirl-pr-lifetime"
  (title := "Poynting-Robertson inspiral lifetime")]
noncomputable def poyntingRobertsonLifetime (c r0 beta_rad gm_sun : ℝ) : ℝ :=
  c * r0 ^ 2 / (4 * beta_rad * gm_sun)

/-- Photon OAM angular-momentum-to-energy ratio $J_z / E = \ell / \omega$. -/
@[blueprint "def:tangentialswirl-oam-ratio"
  (title := "OAM angular-momentum-to-energy ratio")]
noncomputable def oamAngularMomentumPerEnergy (ell omega : ℝ) : ℝ :=
  ell / omega

/-- Shakura–Sunyaev kinematic viscosity $\nu = \alpha_{\mathrm{SS}} c_s H$. -/
@[blueprint "def:tangentialswirl-alpha-viscosity"
  (title := "Shakura-Sunyaev alpha-disk viscosity")]
def shakuraSunyaevViscosity (alpha_ss c_s h_scale : ℝ) : ℝ :=
  alpha_ss * c_s * h_scale

/-- Shakura–Sunyaev steady-state accretion rate $\dot{M} = 3\pi\nu\Sigma$. -/
@[blueprint "def:tangentialswirl-mdot"
  (title := "Shakura-Sunyaev steady-state accretion rate")]
noncomputable def shakuraSunyaevMdot (nu sigma : ℝ) : ℝ :=
  3 * Real.pi * nu * sigma

/-- Shakura–Sunyaev inward radial drift velocity $v_r = -3\nu/(2r)$. -/
@[blueprint "def:tangentialswirl-vr"
  (title := "Shakura-Sunyaev radial drift speed")]
noncomputable def shakuraSunyaevRadialDrift (nu r : ℝ) : ℝ :=
  -(3 * nu) / (2 * r)

/-- **Faraday circulation theorem:** $\oint E_\phi\,dl = 2\pi r E_\phi(r) = -\dot{\Phi}$. -/
@[blueprint "thm:tangentialswirl-faraday-circulation"
  (title := "Faraday loop circulation equals negative flux rate")]
theorem faraday_circulation_eq_neg_phi_dot (phi_dot r : ℝ) (hr : r ≠ 0) :
    2 * Real.pi * r * faradayAzimuthalE phi_dot r = -phi_dot := by
  unfold faradayAzimuthalE
  have hpi : Real.pi ≠ 0 := Real.pi_ne_zero
  field_simp [hpi, hr]

/-- **Widerøe betatron 2:1 flux equilibrium:** residual vanishes iff $\bar{B} = 2 B_{\mathrm{orbit}}$. -/
@[blueprint "thm:tangentialswirl-betatron-two-to-one"
  (title := "Wideroe betatron 2:1 flux equilibrium")]
theorem betatron_equilibrium_iff (b_avg b_orbit : ℝ) :
    betatronFluxResidual b_avg b_orbit = 0 ↔ b_avg = 2 * b_orbit := by
  unfold betatronFluxResidual
  constructor <;> intro h <;> linarith

/-- **Onsager–Feynman circulation quantization:** $\Gamma_n = 2\pi r v_\theta(r) = n h / m$. -/
@[blueprint "thm:tangentialswirl-onsager-circulation"
  (title := "Onsager-Feynman quantized vortex circulation")]
theorem superfluid_vortex_circulation_quantized
    (n_q h_planck m r : ℝ) (hm : m ≠ 0) (hr : r ≠ 0) :
    2 * Real.pi * r * superfluidVortexSpeed n_q h_planck m r = n_q * h_planck / m := by
  unfold superfluidVortexSpeed
  have hpi : Real.pi ≠ 0 := Real.pi_ne_zero
  field_simp [hpi, hm, hr]

/-- **Exact work-freedom of cross-product forces** (both **Coriolis** $-2\boldsymbol{\Omega}\times\mathbf{v}$
and **1.5PN Lense–Thirring** $\mathbf{B}_g \times \mathbf{v}$ do zero mechanical work). -/
@[blueprint "thm:tangentialswirl-gyroscopic-work-free"
  (title := "Work-freedom of Coriolis and Lense-Thirring forces")]
theorem cross_product_force_work_free (b v : ℝ × ℝ × ℝ) :
    dot3 v (cross3 b v) = 0 := by
  unfold dot3 cross3
  ring

/-- **Exact $r^{-3}$ decay of Lense–Thirring frame dragging:** doubling radius reduces amplitude by $8\times$. -/
@[blueprint "thm:tangentialswirl-lt-inverse-cube"
  (title := "Lense-Thirring frame-dragging inverse-cube scaling")]
theorem lense_thirring_double_radius_factor (g_j_c2 r : ℝ) (hr : r ≠ 0) :
    (g_j_c2 / r ^ 3) / (g_j_c2 / (2 * r) ^ 3) = 8 ∨ g_j_c2 = 0 := by
  by_cases h : g_j_c2 = 0
  · exact Or.inr h
  · left
    field_simp [h, hr]
    ring

/-- **Shakura–Sunyaev steady-state continuity identity:** $\dot{M} = -2\pi r \Sigma v_r = 3\pi\nu\Sigma$. -/
@[blueprint "thm:tangentialswirl-ss73-continuity"
  (title := "Shakura-Sunyaev steady-state accretion continuity")]
theorem shakura_sunyaev_continuity_eq_mdot (nu sigma r : ℝ) (hr : r ≠ 0) :
    -(2 * Real.pi * r * sigma * shakuraSunyaevRadialDrift nu r) = shakuraSunyaevMdot nu sigma := by
  unfold shakuraSunyaevRadialDrift shakuraSunyaevMdot
  field_simp [hr]

/-- **OAM photon ratio identity:** $(\hbar\ell) / (\hbar\omega) = \ell/\omega$. -/
@[blueprint "thm:tangentialswirl-oam-hbar-cancels"
  (title := "OAM photon angular-momentum-to-energy ratio")]
theorem oam_photon_jz_over_e (hbar ell omega : ℝ) (hh : hbar ≠ 0) (ho : omega ≠ 0) :
    (hbar * ell) / (hbar * omega) = oamAngularMomentumPerEnergy ell omega := by
  unfold oamAngularMomentumPerEnergy
  field_simp [hh, ho]

/-- **Master Theorem unifying all six physical correlates of tangential swirl.** -/
@[blueprint "thm:tangentialswirl-six-correlates-master"
  (title := "Master theorem unifying the six physical tangential-swirl correlates")]
theorem tangential_swirl_six_correlates_master
    (phi_dot r n_q h_planck m nu sigma ell omega : ℝ)
    (b v : ℝ × ℝ × ℝ)
    (hr : r ≠ 0) (hm : m ≠ 0) (ho : omega ≠ 0) :
    2 * Real.pi * r * faradayAzimuthalE phi_dot r = -phi_dot ∧
    (betatronFluxResidual (2 * nu) nu = 0) ∧
    2 * Real.pi * r * superfluidVortexSpeed n_q h_planck m r = n_q * h_planck / m ∧
    dot3 v (cross3 b v) = 0 ∧
    -(2 * Real.pi * r * sigma * shakuraSunyaevRadialDrift nu r) = shakuraSunyaevMdot nu sigma ∧
    oamAngularMomentumPerEnergy ell omega * omega = ell := by
  refine ⟨faraday_circulation_eq_neg_phi_dot phi_dot r hr, ?_,
    superfluid_vortex_circulation_quantized n_q h_planck m r hm hr,
    cross_product_force_work_free b v,
    shakura_sunyaev_continuity_eq_mdot nu sigma r hr, ?_⟩
  · exact (betatron_equilibrium_iff (2 * nu) nu).mpr rfl
  · unfold oamAngularMomentumPerEnergy
    field_simp [ho]

/-! ## Three-Mode Geometric Swirl Architecture ($\mathrm{Gr}_{\mathbb{C}}(2,4)$, Dual-Schubert `iGPE`, & `QFIM`)

Maps the legacy synthetic swirl toggle to three physically grounded,
conservation-preserving geometric modes derived from the Quantum Geometric Tensor
$Q_{\mu\nu} = g_{\mu\nu}^{\mathrm{FS}} - \frac{i}{2}\Omega_{\mu\nu}^{\mathrm{Berry}}$
($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$) and Dual-Schubert `iGPE`
($P \times P^\vee$ with $P^\vee = I_4 - P$), together with the vortex/curl
check figures from `Signals.QuantumTrajectories` (`Drori et al. 2023/2024`,
`QT-4` Kähler-regularized core cushion, and `QT-7` TE-detuning boost). -/

/-- Three-mode geometric swirl selector mirroring `particlewavefluid`. -/
@[blueprint "def:tangentialswirl-mode"
  (title := "Three-mode geometric swirl selector")]
inductive SwirlMode where
  | berryGyro
  | pluckerVortex
  | dualSchubertTorque
  deriving DecidableEq, Repr

/-- Quantum Fisher Information Metric $F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$. -/
@[blueprint "def:tangentialswirl-qfim-from-fs"
  (title := "QFIM equals four times Fubini-Study metric")]
def qfimFromFubiniStudy (g_fs : ℝ) : ℝ :=
  4 * g_fs

/-- Conservative geometric gyroscopic acceleration $\mathbf{a}_{\mathrm{geom}} = \boldsymbol{\Omega}_{\mathrm{Berry}} \times \mathbf{v}$. -/
@[blueprint "def:tangentialswirl-berry-gyro-accel"
  (title := "Berry-curvature gyroscopic acceleration")]
def berryGyroAccel (omega_berry v : ℝ × ℝ × ℝ) : ℝ × ℝ × ℝ :=
  cross3 omega_berry v

/-- Regularized Plücker–Madelung / Lamb–Oseen vortex azimuthal velocity
$v_\theta(r, t) = \frac{\Gamma}{2\pi r}(1 - e^{-r^2 / (4\nu t)})$. -/
@[blueprint "def:tangentialswirl-lamb-oseen-speed"
  (title := "Core-regularized Lamb-Oseen vortex azimuthal speed")]
noncomputable def lambOseenSpeed (gamma r four_nu_t : ℝ) : ℝ :=
  (gamma / (2 * Real.pi * r)) * (1 - Real.exp (-(r ^ 2) / four_nu_t))

/-- Pole-free Kähler-regularized Bohmian nodal-core cushion $\mathcal{N}_{\mathrm{im}} / (1 + \rho_0^2)$ (`QT-4`). -/
@[blueprint "def:tangentialswirl-kahler-cushion"
  (title := "Pole-free Kahler-regularized Bohmian core cushion")]
noncomputable def kahlerRegularizedBohmCushion (n_im rho0 : ℝ) : ℝ :=
  n_im / (1 + rho0 ^ 2)

/-- Dual-Schubert `iGPE` cross-sector angular-momentum transfer rates $(\dot{L}_z(P), \dot{L}_z(P^\vee))$. -/
@[blueprint "def:tangentialswirl-dual-schubert-torque"
  (title := "Dual-Schubert cross-sector torque pair")]
def dualSchubertSectorTorque (tau_cross : ℝ) : ℝ × ℝ :=
  (tau_cross, -tau_cross)

/-- Pairwise Kerr multi-photon phase shift $\binom{n}{2}\phi_0^{(2)}$. -/
@[blueprint "def:tangentialswirl-pairwise-kerr-phase"
  (title := "Pairwise Kerr multi-photon phase shift")]
noncomputable def pairwiseKerrPhase (n : ℕ) (phi2 : ℝ) : ℝ :=
  ((n * (n - 1) : ℕ) : ℝ) / 2 * phi2

/-- Grassmannian $\mathrm{Gr}_{\mathbb{C}}(n, 2n)$ blockade-saturated phase shift $(n - 1)\phi_0^{(2)}$. -/
@[blueprint "def:tangentialswirl-saturated-blockade-phase"
  (title := "Blockade-saturated Grassmannian multi-photon phase")]
def saturatedBlockadePhase (n : ℕ) (phi2 : ℝ) : ℝ :=
  ((n - 1 : ℕ) : ℝ) * phi2

/-- Dimensionless Rydberg polariton interaction strength scaling $\lambda(q_0) \propto q_0^2$ (`QT-7`). -/
def rydbergInteractionLambda (base q0 : ℝ) : ℝ :=
  base * q0 ^ 2

/-- Mode 1 (`berry-gyro`) is strictly work-free: $\mathbf{v}\cdot(\boldsymbol{\Omega}_{\mathrm{Berry}}\times\mathbf{v}) = 0$. -/
@[blueprint "thm:tangentialswirl-berry-gyro-work-free"
  (title := "Berry-curvature gyroscopic swirl is strictly work-free")]
theorem berryGyro_work_free (omega_berry v : ℝ × ℝ × ℝ) :
    dot3 v (berryGyroAccel omega_berry v) = 0 :=
  cross_product_force_work_free omega_berry v

/-- Mode 2 (`plucker-vortex`): exact regularized circulation formula $2\pi r v_\theta = \Gamma(1 - e^{-r^2/(4\nu t)})$. -/
@[blueprint "thm:tangentialswirl-lamb-oseen-circulation"
  (title := "Regularized Lamb-Oseen vortex circulation identity")]
theorem lambOseen_circulation_eq (gamma r four_nu_t : ℝ) (hr : r ≠ 0) :
    2 * Real.pi * r * lambOseenSpeed gamma r four_nu_t =
      gamma * (1 - Real.exp (-(r ^ 2) / four_nu_t)) := by
  unfold lambOseenSpeed
  have hpi : Real.pi ≠ 0 := Real.pi_ne_zero
  field_simp [hpi, hr]

/-- Mode 2 (`plucker-vortex`): core regularization keeps circulation strictly in $(0, \Gamma)$ for $\Gamma, r, 4\nu t > 0$. -/
@[blueprint "thm:tangentialswirl-lamb-oseen-bounds"
  (title := "Lamb-Oseen regularized circulation stays in (0, Gamma)")]
theorem lambOseen_circulation_bounds (gamma r four_nu_t : ℝ)
    (hg : 0 < gamma) (hr : 0 < r) (ht : 0 < four_nu_t) :
    0 < 2 * Real.pi * r * lambOseenSpeed gamma r four_nu_t ∧
    2 * Real.pi * r * lambOseenSpeed gamma r four_nu_t < gamma := by
  rw [lambOseen_circulation_eq gamma r four_nu_t (ne_of_gt hr)]
  have harg : -(r ^ 2) / four_nu_t < 0 := by
    have : 0 < r ^ 2 := sq_pos_of_pos hr
    exact div_neg_of_neg_of_pos (neg_lt_zero.mpr this) ht
  have hexp_lt : Real.exp (-(r ^ 2) / four_nu_t) < 1 := by
    simpa using Real.exp_lt_exp.mpr harg
  have hexp_pos : 0 < Real.exp (-(r ^ 2) / four_nu_t) := Real.exp_pos _
  constructor <;> nlinarith

/-- `QT-4`: Kähler-regularized Bohmian cushion is bounded in $[0, \mathcal{N}_{\mathrm{im}}]$ with zero poles at $\rho_0 = 0$. -/
@[blueprint "thm:tangentialswirl-kahler-cushion-bounds"
  (title := "Pole-free bounds on Kahler-regularized Bohmian cushion")]
theorem kahlerRegularizedBohmCushion_bounds (n_im rho0 : ℝ) (hn : 0 ≤ n_im) :
    0 ≤ kahlerRegularizedBohmCushion n_im rho0 ∧
    kahlerRegularizedBohmCushion n_im rho0 ≤ n_im := by
  unfold kahlerRegularizedBohmCushion
  have hden : 1 ≤ 1 + rho0 ^ 2 := by nlinarith [sq_nonneg rho0]
  have hpos : 0 < 1 + rho0 ^ 2 := by linarith
  constructor
  · exact div_nonneg hn (le_of_lt hpos)
  · rw [div_le_iff₀ hpos]
    nlinarith

/-- Mode 3 (`dual-schubert-torque`): total angular momentum rate across $P \oplus P^\vee$ vanishes identically. -/
@[blueprint "thm:tangentialswirl-dual-schubert-conserved"
  (title := "Dual-Schubert total angular-momentum rate conservation")]
theorem dualSchubert_total_angular_momentum_rate_zero (tau_cross : ℝ) :
    (dualSchubertSectorTorque tau_cross).1 + (dualSchubertSectorTorque tau_cross).2 = 0 := by
  unfold dualSchubertSectorTorque
  ring

/-- **Drori et al. (2023/2024) three-photon vortex-ring phase saturation:**
saturated $\mathrm{Gr}_{\mathbb{C}}(3,6)$ gives $-2\pi$ (`0%` error) vs. pairwise Kerr $-3\pi$ (`50%` error) and linear $0$ (`100%` error). -/
@[blueprint "thm:tangentialswirl-drori-phase-errors"
  (title := "Drori three-photon vortex phase saturation vs pairwise Kerr")]
theorem drori_three_photon_phase_errors :
    saturatedBlockadePhase 3 (-Real.pi) = -2 * Real.pi ∧
    pairwiseKerrPhase 3 (-Real.pi) = -3 * Real.pi ∧
    |pairwiseKerrPhase 3 (-Real.pi) - saturatedBlockadePhase 3 (-Real.pi)| /
      |saturatedBlockadePhase 3 (-Real.pi)| = (1 : ℝ) / 2 ∧
    |(0 : ℝ) - saturatedBlockadePhase 3 (-Real.pi)| /
      |saturatedBlockadePhase 3 (-Real.pi)| = 1 := by
  have hsat : saturatedBlockadePhase 3 (-Real.pi) = -2 * Real.pi := by
    unfold saturatedBlockadePhase; norm_num
  have hkerr : pairwiseKerrPhase 3 (-Real.pi) = -3 * Real.pi := by
    unfold pairwiseKerrPhase; norm_num
  refine ⟨hsat, hkerr, ?_, ?_⟩
  · rw [hsat, hkerr]
    have hpi : 0 < Real.pi := Real.pi_pos
    have h1 : |-3 * Real.pi - -2 * Real.pi| = Real.pi := by
      have : -3 * Real.pi - -2 * Real.pi = -Real.pi := by ring
      rw [this, abs_neg, abs_of_pos hpi]
    have h2 : |-2 * Real.pi| = 2 * Real.pi := by
      rw [show -2 * Real.pi = -(2 * Real.pi) by ring, abs_neg, abs_of_pos (by linarith)]
    rw [h1, h2]
    field_simp [ne_of_gt hpi]
  · rw [hsat]
    have h2pos : 0 < 2 * Real.pi := by linarith [Real.pi_pos]
    rw [show (0 : ℝ) - -2 * Real.pi = 2 * Real.pi by ring,
        show -2 * Real.pi = -(2 * Real.pi) by ring,
        abs_neg, abs_of_pos h2pos]
    exact div_self (ne_of_gt h2pos)

/-- **Drori et al. (2023/2024) three-photon bound-state energy error:**
pairwise McGuire $4 E_2$ incurs a $1/3$ ($33.3\%$) relative error against saturated $E_3 = 3 E_2$. -/
@[blueprint "thm:tangentialswirl-drori-energy-error"
  (title := "Pairwise McGuire 4 E2 vs saturated 3 E2 relative error")]
theorem drori_three_photon_energy_error (e2 : ℝ) (he2 : e2 ≠ 0) :
    |4 * e2 - 3 * e2| / |3 * e2| = (1 : ℝ) / 3 := by
  rw [show 4 * e2 - 3 * e2 = e2 by ring, abs_mul, abs_of_pos (by norm_num : (0 : ℝ) < 3)]
  have hne : |e2| ≠ 0 := abs_ne_zero.mpr he2
  field_simp [hne]

/-- **`QT-7` TE-detuning boost:** operating at $q_0(\delta_{\mathrm{TE}}) = 2$ quadruples $\lambda \propto q_0^2$. -/
@[blueprint "thm:tangentialswirl-drori-te-boost"
  (title := "Rydberg TE-detuning 4x interaction strength boost")]
theorem drori_te_detuning_lambda_boost (base : ℝ) :
    rydbergInteractionLambda base 2 = 4 * rydbergInteractionLambda base 1 := by
  unfold rydbergInteractionLambda
  ring

/-- **Master theorem for the 3-mode geometric swirl drop-in architecture & `QT` vortex checks.** -/
@[blueprint "thm:tangentialswirl-three-mode-geometric-master"
  (title := "Master theorem for three-mode geometric swirl and Drori vortex checks")]
theorem geometric_swirl_three_mode_master
    (g_fs gamma r four_nu_t n_im rho0 tau_cross base e2 : ℝ)
    (omega_berry v : ℝ × ℝ × ℝ)
    (hg : 0 < gamma) (hr : 0 < r) (ht : 0 < four_nu_t) (hn : 0 ≤ n_im) (he2 : e2 ≠ 0) :
    qfimFromFubiniStudy g_fs = 4 * g_fs ∧
    dot3 v (berryGyroAccel omega_berry v) = 0 ∧
    (0 < 2 * Real.pi * r * lambOseenSpeed gamma r four_nu_t ∧
      2 * Real.pi * r * lambOseenSpeed gamma r four_nu_t < gamma) ∧
    (0 ≤ kahlerRegularizedBohmCushion n_im rho0 ∧
      kahlerRegularizedBohmCushion n_im rho0 ≤ n_im) ∧
    (dualSchubertSectorTorque tau_cross).1 + (dualSchubertSectorTorque tau_cross).2 = 0 ∧
    |4 * e2 - 3 * e2| / |3 * e2| = (1 : ℝ) / 3 ∧
    rydbergInteractionLambda base 2 = 4 * rydbergInteractionLambda base 1 := by
  exact ⟨rfl, berryGyro_work_free omega_berry v,
    lambOseen_circulation_bounds gamma r four_nu_t hg hr ht,
    kahlerRegularizedBohmCushion_bounds n_im rho0 hn,
    dualSchubert_total_angular_momentum_rate_zero tau_cross,
    drori_three_photon_energy_error e2 he2,
    drori_te_detuning_lambda_boost base⟩

end Signals.TangentialSwirl
