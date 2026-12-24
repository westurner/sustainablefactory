module

public import Architect
public import Signals.QuantumGravity.Model18a18bSwirl

@[expose] public section

namespace Signals.QuantumGravity.Model19

open Signals.TangentialSwirl
open Signals.QuantumGravity.Model17aCovariantClosure
open Signals.QuantumGravity.Model17bSuperfluidCustodial
open Signals.QuantumGravity.Model18

/-! # Turner Models `19a` and `19b`: Scalar Optical Diffraction Reference Hierarchy & Chiral Phase-Slip Separation

Extends `Signals.QuantumGravity.Model18` (`Model18a18bSwirl.lean`) with the scalar
optical diffraction reference hierarchy (`Fraunhofer`, `Fresnel–Kirchhoff`,
`Rayleigh–Sommerfeld RS-I`, `RS-II`) and branch-specific chiral phase-slip gating.
The vector Maxwell / Klein-quadric `Stratton–Chu` and Symplectic–Bateman Yee `FDTD`
formalization lives separately in `Signals.VectorStrattonChu`.

1. **Scalar Optical Diffraction Reference Hierarchy:**
   - **Fraunhofer** (`K_F(θ) = 1`, far field $N_F \ll 1$, $\theta \ll 1$)
   - **Fresnel–Kirchhoff** (`K_FK(θ) = (1 + cos θ) / 2`, inconsistent mixed BCs)
   - **Rayleigh–Sommerfeld Type I (`RS-I`)** (`K_RS1(θ) = cos θ`, exact consistent Dirichlet BC)
   - **Rayleigh–Sommerfeld Type II (`RS-II`)** (`K_RS2(θ) = 1`, exact consistent Neumann BC)
   - Exact mean identity: `K_FK(θ) = (K_RS1(θ) + K_RS2(θ)) / 2`
   - Exact relative discrepancy identity: `(K_FK(θ) - K_RS1(θ)) / K_FK(θ) = tan²(θ/2)`
2. **Bifurcated Turner Models `19a` and `19b`:**
   - **`Model 19a` (Covariant Nonlocal Twistor + Locked Hermitian Pairing + `RS-I`):**
     Inherits `Model 18a`, structurally locks `s_dual = s_real` (`deltaS = 0`), enforces
     consistent `RS-I` Dirichlet BC (`K_RS1(π/2) = 0`), and permits only `berryGyro` swirl.
   - **`Model 19b` (Custodial Backreacted `DDF` + Tunable Chiral Slip `ΔS` + `RS-I`):**
     Inherits `Model 18b` (`|g|/c₀² ≤ 3e-15`, `α₁ < 4e-5`, `α₂ < 2e-9`, `η₁ = 0`, all 3 swirl modes,
     Drori saturation), retains tunable `ΔS = s_dual - s_real` as a falsifiable observable
     (`sin²(ΔS/2) ∈ {0, (2-√2)/4, 1/2, (2+√2)/4, 1}`), and tracks `DDF` visibility
     $\mathcal{V}(3/5) = 4/5$. -/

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

/-- DDF interferometric fringe visibility $\mathcal{V}(\beta) = \sqrt{1 - \beta^2}$. -/
@[blueprint "def:model19-ddf-visibility"
  (title := "DDF reduced-speed visibility damping factor")]
noncomputable def ddfVisibility (beta : ℝ) : ℝ :=
  Real.sqrt (1 - beta ^ 2)

/-- **Exact Jackson/Goodman mean identity:** `K_FK(θ) = (K_RS1(θ) + K_RS2(θ)) / 2`. -/
@[blueprint "thm:model19-fk-eq-avg-rs1-rs2"
  (title := "Fresnel-Kirchhoff equals arithmetic mean of RS-I and RS-II")]
theorem fk_eq_avg_rs1_rs2 (theta : ℝ) :
    fkObliquity theta = (rs1Obliquity theta + rs2Obliquity theta) / 2 := by
  unfold fkObliquity rs1Obliquity rs2Obliquity
  ring

/-- **Exact relative obliquity discrepancy:**
`(K_FK(θ) - K_RS1(θ)) / K_FK(θ) = tan²(θ/2)` wherever `cos(θ/2) ≠ 0`. -/
@[blueprint "thm:model19-fk-minus-rs1-rel-tan-sq"
  (title := "Relative FK vs RS-I obliquity error equals tan^2(theta/2)")]
theorem fk_minus_rs1_rel_eq_tan_sq_half {theta : ℝ} (hc : Real.cos (theta / 2) ≠ 0) :
    (fkObliquity theta - rs1Obliquity theta) / fkObliquity theta =
      (Real.tan (theta / 2)) ^ 2 := by
  unfold fkObliquity rs1Obliquity
  have hcos : Real.cos theta = 2 * Real.cos (theta / 2) ^ 2 - 1 := by
    have h2 := Real.cos_two_mul (theta / 2)
    simpa [show 2 * (theta / 2) = theta by ring] using h2
  have hsin_sq : Real.sin (theta / 2) ^ 2 = 1 - Real.cos (theta / 2) ^ 2 := by
    linarith [Real.sin_sq_add_cos_sq (theta / 2)]
  rw [Real.tan_eq_sin_div_cos, div_pow, hsin_sq, hcos]
  have hc2 : Real.cos (theta / 2) ^ 2 ≠ 0 := pow_ne_zero 2 hc
  field_simp [hc2]
  ring

/-- **Canonical-angle obliquity check figures:** exact values at `θ = 0`, `θ = π/3`, and `θ = π/2`. -/
@[blueprint "thm:model19-canonical-obliquity-checks"
  (title := "Canonical-angle FK and RS-I obliquity check figures")]
theorem canonical_obliquity_check_figures :
    (rs1Obliquity 0 = 1 ∧ fkObliquity 0 = 1) ∧
    (rs1Obliquity (Real.pi / 3) = (1 : ℝ) / 2 ∧
      fkObliquity (Real.pi / 3) = (3 : ℝ) / 4 ∧
      (fkObliquity (Real.pi / 3) - rs1Obliquity (Real.pi / 3)) / fkObliquity (Real.pi / 3) =
        (1 : ℝ) / 3) ∧
    (rs1Obliquity (Real.pi / 2) = 0 ∧ fkObliquity (Real.pi / 2) = (1 : ℝ) / 2) := by
  unfold rs1Obliquity fkObliquity
  refine ⟨by simp, ?_, ?_⟩
  · rw [Real.cos_pi_div_three]; norm_num
  · rw [Real.cos_pi_div_two]; norm_num

/-- **Chiral slip weight identities:** exact values at `ΔS = 0`, `π/2`, `π`, and complementarity
`w(ΔS) + w(π - ΔS) = 1`. -/
@[blueprint "thm:model19-chiral-slip-values"
  (title := "Exact chiral phase-slip weights and pi-complementarity")]
theorem chiralSlipWeight_canonical_and_complement (deltaS : ℝ) :
    chiralSlipWeight 0 = 0 ∧
    chiralSlipWeight (Real.pi / 2) = (1 : ℝ) / 2 ∧
    chiralSlipWeight Real.pi = 1 ∧
    chiralSlipWeight deltaS + chiralSlipWeight (Real.pi - deltaS) = 1 := by
  unfold chiralSlipWeight
  refine ⟨by simp, ?_, by simp [Real.sin_pi_div_two], ?_⟩
  · rw [show Real.pi / 2 / 2 = Real.pi / 4 by ring, Real.sin_pi_div_four]
    have hsq : Real.sqrt 2 ^ 2 = 2 := Real.sq_sqrt (by norm_num : (0 : ℝ) ≤ 2)
    rw [div_pow, hsq]; norm_num
  · have harg : (Real.pi - deltaS) / 2 = Real.pi / 2 - deltaS / 2 := by ring
    rw [harg, Real.sin_pi_div_two_sub]
    exact Real.sin_sq_add_cos_sq (deltaS / 2)

/-- **Pythagorean 3-4-5 `DDF` visibility check figure:** at `β = 3/5`, `V = 4/5`. -/
@[blueprint "thm:model19-ddf-vis-345"
  (title := "Exact DDF visibility check figure at beta = 3/5")]
theorem ddfVisibility_three_fifths :
    ddfVisibility (3 / 5 : ℝ) = (4 / 5 : ℝ) := by
  unfold ddfVisibility
  rw [show (1 : ℝ) - (3 / 5 : ℝ) ^ 2 = (4 / 5 : ℝ) ^ 2 by norm_num]
  exact Real.sqrt_sq (by norm_num)

/-- **Turner Model `19a` theorem:** entire `17a` form factor, exact IR limit `W_UV(γ,0)=1`,
tight `(3/(γe))³` UV bound, locked Hermitian pairing `chiralSlipWeight 0 = 0`,
consistent `RS-I` grazing BC `K_RS1(π/2) = 0`, `berryGyro`-only swirl admissibility,
and `allowsChiralSlip = false`. -/
@[blueprint "thm:model19a-locked-hermitian-rs1-closure"
  (title := "Turner Model 19a covariant locked-Hermitian RS-I theorem")]
theorem model19a_locked_hermitian_rs1_closure
    (γ x n_im rho0 : ℝ) (z : ℂ) (omega_berry v : ℝ × ℝ × ℝ)
    (hγ : 0 < γ) (hx : 0 ≤ x) (hn : 0 ≤ n_im) :
    nonlocalExpFormFactor γ z ≠ 0 ∧
    model18aUvTransfer γ 0 = 1 ∧
    x ^ 3 * Real.exp (-(γ * x)) ≤ (3 / (γ * Real.exp 1)) ^ 3 ∧
    (0 ≤ model18aNodalCushion n_im rho0 ∧ model18aNodalCushion n_im rho0 ≤ n_im) ∧
    chiralSlipWeight 0 = 0 ∧
    rs1Obliquity (Real.pi / 2) = 0 ∧
    dot3 v (berryGyroAccel omega_berry v) = 0 ∧
    allowsChiralSlip .model19a = false ∧
    model19AdmissibleSwirl .model19a .pluckerVortex = false := by
  have h18 := model18a_covariant_swirl_closure γ x n_im rho0 z omega_berry v hγ hx hn
  have htight := model18a_tight_uv_cubic_bound hγ hx
  exact ⟨h18.1, h18.2.2.1, htight, h18.2.2.2.2.1,
    (chiralSlipWeight_canonical_and_complement 0).1,
    canonical_obliquity_check_figures.2.2.1,
    h18.2.2.2.2.2.1, rfl, rfl⟩

/-- **Turner Model `19b` theorem:** retains `Model 18b`'s GW170817 custodial splitting,
PPN `α₁, α₂`, parity-protected `η₁ = 0`, custodial Lamb–Oseen core, Dual-Schubert torque,
tunable chiral slip (`ΔS = π/2 → 1/2`), `FK = (RS-I + RS-II)/2`, and 3-4-5 `DDF` visibility. -/
@[blueprint "thm:model19b-tunable-chiral-rs1-closure"
  (title := "Turner Model 19b custodial DDF, tunable chiral slip, and RS-I theorem")]
theorem model19b_tunable_chiral_rs1_closure
    {c0Sq g c0 kUV eta1 eta2 : ℝ}
    (hc0 : 0 < c0Sq) (hk : kUV ≠ 0)
    (hgw : (superfluidEigenSpeedSqPlus c0Sq c0Sq g - superfluidEigenSpeedSqMinus c0Sq c0Sq g) /
      c0Sq ≤ (6e-15 : ℝ))
    (hParity : ∀ k : ℝ, livDispersionSq c0 kUV eta1 eta2 (-k) =
      livDispersionSq c0 kUV eta1 eta2 k)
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
    ddfVisibility (3 / 5 : ℝ) = (4 / 5 : ℝ) ∧
    chiralSlipWeight (Real.pi / 2) = (1 : ℝ) / 2 ∧
    allowsChiralSlip .model19b = true ∧
    model19AdmissibleSwirl .model19b .pluckerVortex = true := by
  have h18 := model18b_custodial_swirl_closure hc0 hk hgw hParity gamma r four_nu_t tau_cross e2 hg_pos hr ht he2
  exact ⟨h18.2.1, h18.2.2.1, h18.2.2.2.1, h18.2.2.2.2.1, h18.2.2.2.2.2.1,
    fk_eq_avg_rs1_rs2 theta,
    ddfVisibility_three_fifths,
    (chiralSlipWeight_canonical_and_complement (Real.pi / 2)).2.1, rfl, rfl⟩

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
