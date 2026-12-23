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

end Signals.TangentialSwirl
