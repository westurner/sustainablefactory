module

public import Architect
public import Signals.QuantumGravity.Model18a18bSwirl

@[expose] public section

namespace Signals.QuantumGravity.Model19

open Signals.TangentialSwirl
open Signals.QuantumGravity.Model17aCovariantClosure
open Signals.QuantumGravity.Model17bSuperfluidCustodial
open Signals.QuantumGravity.Model18

/-! # Turner Models `19a` and `19b`: Optical Diffraction Reference Hierarchy & Vector `Stratton–Chu` / Symplectic–Bateman `FDTD`

Extends `Signals.QuantumGravity.Model18` (`Model18a18bSwirl.lean`) with:

1. **Complete Scalar Optical Diffraction Reference Hierarchy:**
   - **Fraunhofer** (`K_F(θ) = 1`, far field $N_F \ll 1$, $\theta \ll 1$)
   - **Fresnel–Kirchhoff** (`K_FK(θ) = (1 + cos θ) / 2`, inconsistent mixed BCs)
   - **Rayleigh–Sommerfeld Type I (`RS-I`)** (`K_RS1(θ) = cos θ`, exact consistent Dirichlet BC)
   - **Rayleigh–Sommerfeld Type II (`RS-II`)** (`K_RS2(θ) = 1`, exact consistent Neumann BC)
   - Exact mean identity: `K_FK(θ) = (K_RS1(θ) + K_RS2(θ)) / 2`!
2. **Grassmannian Vector `Stratton–Chu` / Symplectic–Bateman `FDTD`:**
   - Exact plane-wave transversality $\mathbf{k}\cdot\mathbf{E} = 0$,
   - Exact Poynting flux orthogonality $\mathbf{E}\cdot(\mathbf{E}\times\mathbf{H}) = 0$ &
     $\mathbf{H}\cdot(\mathbf{E}\times\mathbf{H}) = 0$,
   - Exact forward-only Bateman conductive attenuation $0 < e^{-\sigma \Delta t / \varepsilon} \le 1$
     for symplectic Yee/leapfrog EM updates (zero backward-time CFL blow-up).
3. **Bifurcated Turner Models `19a` and `19b`:**
   - **`Model 19a` (Covariant Nonlocal Twistor + Locked Hermitian Pairing + `RS-I` / `Stratton–Chu`):**
     Inherits `Model 18a`, structurally locks `s_dual = s_real` (`deltaS = 0`), enforces
     consistent `RS-I` Dirichlet BC (`K_RS1(π/2) = 0`), and obeys `Stratton–Chu` transversality.
   - **`Model 19b` (Custodial Backreacted `DDF` + Tunable Chiral Slip `ΔS` + `RS-I` / `Stratton–Chu`):**
     Inherits `Model 18b` (`|g|/c₀² ≤ 3e-15`, `α₁ < 4e-5`, `α₂ < 2e-9`, `η₁ = 0`, all 3 swirl modes,
     Drori saturation), retains tunable `ΔS = s_dual - s_real` as a falsifiable observable
     (`sin²(ΔS/2) = 0` at `ΔS = 0`, `1/2` at `ΔS = π/2`), and tracks `DDF` visibility
     $\mathcal{V} = \sqrt{1 - \beta^2}$. -/

/-- Branch selector for Turner Model `19`. -/
@[blueprint "def:model19-branch"
  (title := "Turner Model 19 branch selector (19a vs 19b)")]
inductive Model19Branch where
  | model19a
  | model19b
  deriving DecidableEq, Repr

/-- Whether tunable chiral phase slip `ΔS = s_dual - s_real ≠ 0` is permitted on a branch. -/
@[blueprint "def:model19-allows-chiral-slip"
  (title := "Chiral phase-slip admissibility per Model 19 branch")]
def allowsChiralSlip : Model19Branch → Bool
  | .model19a => false
  | .model19b => true

/-- Whether a `SwirlMode` is admissible on a `Model19Branch`. -/
def model19AdmissibleSwirl : Model19Branch → SwirlMode → Bool
  | .model19a, m => admissibleSwirl .model18a m
  | .model19b, m => admissibleSwirl .model18b m

/-- Fresnel–Kirchhoff obliquity factor $K_{\mathrm{FK}}(\theta) = (1 + \cos\theta)/2$. -/
@[blueprint "def:model19-fk-obliquity"
  (title := "Fresnel-Kirchhoff obliquity factor")]
noncomputable def fkObliquity (theta : ℝ) : ℝ :=
  (1 + Real.cos theta) / 2

/-- Rayleigh–Sommerfeld Type I (`RS-I`) Dirichlet obliquity factor $K_{\mathrm{RS1}}(\theta) = \cos\theta$. -/
@[blueprint "def:model19-rs1-obliquity"
  (title := "Rayleigh-Sommerfeld Type I obliquity factor")]
noncomputable def rs1Obliquity (theta : ℝ) : ℝ :=
  Real.cos theta

/-- Rayleigh–Sommerfeld Type II (`RS-II`) Neumann obliquity factor $K_{\mathrm{RS2}}(\theta) = 1$. -/
@[blueprint "def:model19-rs2-obliquity"
  (title := "Rayleigh-Sommerfeld Type II obliquity factor")]
def rs2Obliquity (_theta : ℝ) : ℝ :=
  1

/-- Chiral phase-slip blending weight $\sin^2(\Delta S / 2) \in [0, 1]$. -/
@[blueprint "def:model19-chiral-slip-weight"
  (title := "Dual-Grassmannian chiral phase-slip weight")]
noncomputable def chiralSlipWeight (deltaS : ℝ) : ℝ :=
  (Real.sin (deltaS / 2)) ^ 2

/-- Forward-only Bateman conductive attenuation factor for symplectic Yee/`FDTD` updates. -/
@[blueprint "def:model19-bateman-yee-damping"
  (title := "Bateman conductive attenuation factor for vector FDTD")]
noncomputable def batemanYeeDamping (sigma eps dt : ℝ) : ℝ :=
  Real.exp (-(sigma * dt / eps))

/-- **Exact Jackson/Goodman mean identity:** `K_FK(θ) = (K_RS1(θ) + K_RS2(θ)) / 2`. -/
@[blueprint "thm:model19-fk-eq-avg-rs1-rs2"
  (title := "Fresnel-Kirchhoff equals arithmetic mean of RS-I and RS-II")]
theorem fk_eq_avg_rs1_rs2 (theta : ℝ) :
    fkObliquity theta = (rs1Obliquity theta + rs2Obliquity theta) / 2 := by
  unfold fkObliquity rs1Obliquity rs2Obliquity
  ring

/-- **Consistent Dirichlet grazing BC:** `K_RS1(π/2) = 0`, whereas `K_FK(π/2) = 1/2`. -/
@[blueprint "thm:model19-rs1-grazing-zero"
  (title := "RS-I vanishes at grazing incidence while FK equals 1/2")]
theorem rs1_vanishes_at_grazing_vs_fk :
    rs1Obliquity (Real.pi / 2) = 0 ∧ fkObliquity (Real.pi / 2) = (1 : ℝ) / 2 := by
  unfold rs1Obliquity fkObliquity
  rw [Real.cos_pi_div_two]
  norm_num

/-- **Stratton–Chu Poynting flux orthogonality:** $\mathbf{E}\cdot(\mathbf{E}\times\mathbf{H}) = 0$
and $\mathbf{H}\cdot(\mathbf{E}\times\mathbf{H}) = 0$ identically in $\mathbb{R}^3$. -/
@[blueprint "thm:model19-stratton-chu-poynting"
  (title := "Stratton-Chu Poynting vector orthogonality")]
theorem strattonChu_poynting_orthogonal (eVec hVec : ℝ × ℝ × ℝ) :
    dot3 eVec (cross3 eVec hVec) = 0 ∧ dot3 hVec (cross3 eVec hVec) = 0 := by
  unfold dot3 cross3
  constructor <;> ring

/-- Electromagnetic 2-form Klein quadric invariant $\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B}$
for the 6-component Plücker vector $p_F = (\mathbf{E}, c\mathbf{B}) \in \Lambda^2(\mathbb{R}^4)$. -/
@[blueprint "def:model19-klein-quadric-em"
  (title := "EM field 2-form Klein quadric invariant c E.B")]
def kleinQuadricEM (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) : ℝ :=
  c * dot3 eVec bVec

/-- First Lorentz invariant of the EM field 2-form: $I_1 = c^2|\mathbf{B}|^2 - |\mathbf{E}|^2$. -/
def emLorentzInvariant1 (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) : ℝ :=
  c ^ 2 * dot3 bVec bVec - dot3 eVec eVec

/-- **Stratton–Chu equivalent surface currents are strictly tangential to the aperture:**
$\hat{\mathbf{n}}\cdot(\hat{\mathbf{n}}\times\mathbf{H}) = 0$ and
$\hat{\mathbf{n}}\cdot(\mathbf{E}\times\hat{\mathbf{n}}) = 0$. -/
@[blueprint "thm:model19-stratton-chu-surface-currents"
  (title := "Stratton-Chu electric and magnetic surface currents are tangential")]
theorem strattonChu_surface_currents_tangential (nHat eVec hVec : ℝ × ℝ × ℝ) :
    dot3 nHat (cross3 nHat hVec) = 0 ∧ dot3 nHat (cross3 eVec nHat) = 0 := by
  unfold dot3 cross3
  constructor <;> ring

/-- **Plane-wave radiation field lies identically on the Klein quadric $\mathcal{Q}_4$:**
for $\mathbf{B} = \frac{1}{c}(\hat{\mathbf{k}}\times\mathbf{E})$,
$\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B} = 0$ (exact simple bivector!). -/
@[blueprint "thm:model19-plane-wave-klein-quadric"
  (title := "Stratton-Chu plane-wave 2-form lies on the Klein quadric")]
theorem strattonChu_plane_wave_on_klein_quadric
    (c : ℝ) (kHat eVec : ℝ × ℝ × ℝ) (hc : c ≠ 0) :
    kleinQuadricEM c eVec
      ((cross3 kHat eVec).1 / c, (cross3 kHat eVec).2.1 / c, (cross3 kHat eVec).2.2 / c) = 0 := by
  unfold kleinQuadricEM dot3 cross3
  field_simp [hc]
  ring

/-- **Null Lorentz invariant for transverse plane wave:** if $|\hat{\mathbf{k}}|^2 = 1$ and
$\hat{\mathbf{k}}\cdot\mathbf{E} = 0$, then $c^2|\mathbf{B}|^2 - |\mathbf{E}|^2 = 0$. -/
@[blueprint "thm:model19-null-lorentz-invariant"
  (title := "Null EM Lorentz invariant for transverse Stratton-Chu wave")]
theorem strattonChu_null_lorentz_invariant
    (c : ℝ) (kHat eVec : ℝ × ℝ × ℝ) (hc : c ≠ 0)
    (hk_unit : dot3 kHat kHat = 1) (hk_perp : dot3 kHat eVec = 0) :
    emLorentzInvariant1 c eVec
      ((cross3 kHat eVec).1 / c, (cross3 kHat eVec).2.1 / c, (cross3 kHat eVec).2.2 / c) = 0 := by
  unfold dot3 at hk_unit hk_perp
  unfold emLorentzInvariant1 dot3 cross3
  field_simp [hc]
  nlinarith

/-- **Bateman–Yee conductive damping stability:** for $\sigma \ge 0, \varepsilon > 0, \Delta t \ge 0$,
$0 < e^{-\sigma \Delta t / \varepsilon} \le 1$ unconditionally (zero CFL blow-up). -/
@[blueprint "thm:model19-bateman-yee-stable"
  (title := "Unconditional stability of Bateman-Yee conductive attenuation")]
theorem batemanYeeDamping_bounds {sigma eps dt : ℝ}
    (hs : 0 ≤ sigma) (he : 0 < eps) (hd : 0 ≤ dt) :
    0 < batemanYeeDamping sigma eps dt ∧ batemanYeeDamping sigma eps dt ≤ 1 := by
  unfold batemanYeeDamping
  have hnn : 0 ≤ sigma * dt / eps := div_nonneg (mul_nonneg hs hd) (le_of_lt he)
  exact ⟨Real.exp_pos _, Real.exp_le_one_iff.mpr (by linarith)⟩

/-- **Chiral slip weight identities:** vanishes at `ΔS = 0` and equals `1/2` at `ΔS = π/2`. -/
@[blueprint "thm:model19-chiral-slip-values"
  (title := "Exact chiral phase-slip weights at 0 and pi/2")]
theorem chiralSlipWeight_zero_and_pi_div_two :
    chiralSlipWeight 0 = 0 ∧ chiralSlipWeight (Real.pi / 2) = (1 : ℝ) / 2 := by
  unfold chiralSlipWeight
  constructor
  · simp
  · rw [show Real.pi / 2 / 2 = Real.pi / 4 by ring, Real.sin_pi_div_four]
    have hsq : Real.sqrt 2 ^ 2 = 2 := Real.sq_sqrt (by norm_num : (0 : ℝ) ≤ 2)
    rw [div_pow, hsq]
    norm_num

/-- **Turner Model `19a` theorem:** entire `17a` form factor, exact IR limit `W_UV(γ,0)=1`,
tight `(3/(γe))³` UV bound, locked Hermitian pairing `chiralSlipWeight 0 = 0`,
consistent `RS-I` grazing BC `K_RS1(π/2) = 0`, `Stratton–Chu` Poynting orthogonality,
and `berryGyro`-only swirl admissibility. -/
@[blueprint "thm:model19a-locked-hermitian-rs1-closure"
  (title := "Turner Model 19a covariant locked-Hermitian RS-I and Stratton-Chu theorem")]
theorem model19a_locked_hermitian_rs1_closure
    (γ x n_im rho0 : ℝ) (z : ℂ) (eVec hVec omega_berry v : ℝ × ℝ × ℝ)
    (hγ : 0 < γ) (hx : 0 ≤ x) (hn : 0 ≤ n_im) :
    nonlocalExpFormFactor γ z ≠ 0 ∧
    model18aUvTransfer γ 0 = 1 ∧
    x ^ 3 * Real.exp (-(γ * x)) ≤ (3 / (γ * Real.exp 1)) ^ 3 ∧
    (0 ≤ model18aNodalCushion n_im rho0 ∧ model18aNodalCushion n_im rho0 ≤ n_im) ∧
    chiralSlipWeight 0 = 0 ∧
    rs1Obliquity (Real.pi / 2) = 0 ∧
    (dot3 eVec (cross3 eVec hVec) = 0 ∧ dot3 hVec (cross3 eVec hVec) = 0) ∧
    dot3 v (berryGyroAccel omega_berry v) = 0 ∧
    allowsChiralSlip .model19a = false ∧
    model19AdmissibleSwirl .model19a .pluckerVortex = false := by
  have h18 := model18a_covariant_swirl_closure γ x n_im rho0 z omega_berry v hγ hx hn
  have htight := model18a_tight_uv_cubic_bound hγ hx
  exact ⟨h18.1, h18.2.2.1, htight, h18.2.2.2.2.1,
    chiralSlipWeight_zero_and_pi_div_two.1,
    rs1_vanishes_at_grazing_vs_fk.1,
    strattonChu_poynting_orthogonal eVec hVec,
    h18.2.2.2.2.2.1, rfl, rfl⟩

/-- **Turner Model `19b` theorem:** retains `Model 18b`'s GW170817 custodial splitting,
PPN `α₁, α₂`, parity-protected `η₁ = 0`, custodial Lamb–Oseen core, Dual-Schubert torque,
Drori saturation, AND tunable chiral slip (`ΔS = π/2 → 1/2`), `FK = (RS-I + RS-II)/2`,
and unconditional Bateman–Yee conductive damping. -/
@[blueprint "thm:model19b-tunable-chiral-rs1-closure"
  (title := "Turner Model 19b custodial DDF, tunable chiral slip, and RS-I/FDTD theorem")]
theorem model19b_tunable_chiral_rs1_closure
    {c0Sq g c0 kUV eta1 eta2 sigma eps dt : ℝ}
    (hc0 : 0 < c0Sq) (hk : kUV ≠ 0)
    (hgw : (superfluidEigenSpeedSqPlus c0Sq c0Sq g - superfluidEigenSpeedSqMinus c0Sq c0Sq g) /
      c0Sq ≤ (6e-15 : ℝ))
    (hParity : ∀ k : ℝ, livDispersionSq c0 kUV eta1 eta2 (-k) =
      livDispersionSq c0 kUV eta1 eta2 k)
    (hs : 0 ≤ sigma) (he : 0 < eps) (hd : 0 ≤ dt)
    (theta gamma r four_nu_t tau_cross e2 : ℝ)
    (hg_pos : 0 < gamma) (hr : 0 < r) (ht : 0 < four_nu_t) (he2 : e2 ≠ 0) :
    |g| / c0Sq ≤ (3e-15 : ℝ) ∧
    (ppnAlpha1FromSplitting c0Sq c0Sq g c0Sq < 4e-5 ∧
      ppnAlpha2FromSplitting c0Sq c0Sq g c0Sq < 2e-9) ∧
    eta1 = 0 ∧
    (0 < 2 * Real.pi * r * model18bCustodialVortexSpeed gamma r four_nu_t c0Sq g ∧
      2 * Real.pi * r * model18bCustodialVortexSpeed gamma r four_nu_t c0Sq g <
        gamma * (1 + 3e-15)) ∧
    (dualSchubertSectorTorque tau_cross).1 + (dualSchubertSectorTorque tau_cross).2 = 0 ∧
    fkObliquity theta = (rs1Obliquity theta + rs2Obliquity theta) / 2 ∧
    (0 < batemanYeeDamping sigma eps dt ∧ batemanYeeDamping sigma eps dt ≤ 1) ∧
    chiralSlipWeight (Real.pi / 2) = (1 : ℝ) / 2 ∧
    allowsChiralSlip .model19b = true ∧
    model19AdmissibleSwirl .model19b .pluckerVortex = true := by
  have h18 := model18b_custodial_swirl_closure hc0 hk hgw hParity gamma r four_nu_t tau_cross e2 hg_pos hr ht he2
  exact ⟨h18.2.1, h18.2.2.1, h18.2.2.2.1, h18.2.2.2.2.1, h18.2.2.2.2.2.1,
    fk_eq_avg_rs1_rs2 theta,
    batemanYeeDamping_bounds hs he hd,
    chiralSlipWeight_zero_and_pi_div_two.2, rfl, rfl⟩

/-- **Exact `19a` vs `19b` discriminator:** strictly separated on both chiral-slip
admissibility and vortex/dual-Schubert swirl admissibility. -/
@[blueprint "thm:model19-branch-discriminator"
  (title := "Exact admissibility discriminator between Turner Model 19a and 19b")]
theorem model19a_vs_19b_discriminator :
    allowsChiralSlip .model19a ≠ allowsChiralSlip .model19b ∧
    model19AdmissibleSwirl .model19a .pluckerVortex ≠ model19AdmissibleSwirl .model19b .pluckerVortex ∧
    model19AdmissibleSwirl .model19a .dualSchubertTorque ≠ model19AdmissibleSwirl .model19b .dualSchubertTorque := by
  decide

end Signals.QuantumGravity.Model19
