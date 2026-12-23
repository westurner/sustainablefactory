module

public import Architect
public import Signals.QuantumGravity.Model17aCovariantClosure
public import Signals.QuantumGravity.Model17bSuperfluidCustodial
public import Signals.TangentialSwirl

@[expose] public section

namespace Signals.QuantumGravity.Model18

open Signals.TangentialSwirl
open Signals.QuantumGravity.Model17aCovariantClosure
open Signals.QuantumGravity.Model17bSuperfluidCustodial

/-! # Integrated Turner Models `18a` and `18b` with Geometric Tangential Swirl

Extends the bifurcated Turner Models `17a` (covariant nonlocal twistor, no-DDF)
and `17b` (custodial preferred-frame backreacted `DDF` analog) with the
machine-checked geometric tangential-swirl sector from `Signals.TangentialSwirl`:

- **Model `18a` (Covariant Nonlocal Twistor + Work-Free Geometric Swirl):**
  Retains `Model 17a`'s entire form factor $F_\gamma(z) = \exp(\gamma z)$ (no extra
  poles, unit graviton residue, tight Euclidean UV damping $x^3 e^{-\gamma x}
  \le (3/(\gamma e))^3$), decouples momentum-space $W_{\mathrm{UV}}(\gamma, x) = e^{-\gamma x}$
  from position-space density $\rho_0$ (preserving the exact classical IR limit
  $W_{\mathrm{UV}}(\gamma, 0) = 1$), bounds the off-shell Kähler-regularized Bohmian
  cushion (`QT-4`) independently in $[0, \mathcal{N}_{\mathrm{im}}]$, and admits
  strictly work-free cross-product swirl (`berry-gyro` / 1.5PN Lense–Thirring / Coriolis).
- **Model `18b` (Custodial Backreacted `DDF` Analog + Regularized Vortex &
  Dual-Schubert Exchange):**
  Retains `Model 17b`'s $\mathbb{Z}_2$-symmetric two-component custodial bound
  ($|g|/c_0^2 \le 3\times 10^{-15}$, splitting $2|g| \le 6\times 10^{-15} c_0^2$,
  PPN $\alpha_1 < 4\times 10^{-5}$, $\alpha_2 < 2\times 10^{-9}$, parity-protected $\eta_1 = 0$),
  couples the Lamb–Oseen core to the squared-speed mobility ratio
  $c_+^2/c_0^2 = 1 + |g|/c_0^2$ (linear-speed counterpart $c_+/c_0 \le 1 + 1.5\times 10^{-15}$),
  and admits all three geometric swirl modes (`berry-gyro`, core-regularized
  `plucker-vortex` / Lamb–Oseen, and exact conservative `dual-schubert-torque`
  $\dot{L}_z(P) + \dot{L}_z(P^\vee) = 0$) plus Grassmannian $\mathrm{Gr}_{\mathbb{C}}(n,2n)$
  blockade saturation (`Drori et al. 2023`, `QT-7`).

All open 4D continuum and laboratory gates remain quarantined; these theorems
prove exact logical consequences of the coupled constitutive equations. -/

/-- Branch selector for integrated Turner Model `18`. -/
@[blueprint "def:model18-branch"
  (title := "Turner Model 18 branch selector (18a vs 18b)")]
inductive Model18Branch where
  | model18a
  | model18b
  deriving DecidableEq, Repr

/-- Whether a `SwirlMode` is admissible on a given Turner Model `18` branch.
`18a` admits only strictly work-free `berryGyro`; `18b` admits all three modes. -/
@[blueprint "def:model18-admissible-swirl"
  (title := "Admissible geometric swirl modes per Model 18 branch")]
def admissibleSwirl : Model18Branch → SwirlMode → Bool
  | .model18a, .berryGyro => true
  | .model18a, _ => false
  | .model18b, _ => true

/-- Model `18a` momentum-space UV transfer factor $e^{-\gamma x}$, kept
strictly decoupled from position-space density $\rho_0$ so that the classical
IR limit $x = 0$ equals $1$ at every density. -/
@[blueprint "def:model18a-uv-transfer"
  (title := "Model 18a momentum-space UV transfer factor")]
noncomputable def model18aUvTransfer (γ x : ℝ) : ℝ :=
  euclideanUvWeight γ x

/-- Model `18a` off-shell Kähler-regularized nodal-core cushion (`QT-4`),
separated from the on-shell momentum-space UV transfer factor. -/
@[blueprint "def:model18a-nodal-cushion"
  (title := "Model 18a decoupled off-shell Kahler nodal cushion")]
noncomputable def model18aNodalCushion (n_im rho0 : ℝ) : ℝ :=
  kahlerRegularizedBohmCushion n_im rho0

/-- Model `18b` regularized azimuthal velocity couples the Lamb–Oseen core
profile to the $\mathbb{Z}_2$-symmetric superfluid custodial speed ratio. -/
@[blueprint "def:model18b-regularized-swirl"
  (title := "Model 18b custodial-coupled Lamb-Oseen swirl speed")]
noncomputable def model18bCustodialVortexSpeed
    (gamma r four_nu_t c0Sq g : ℝ) : ℝ :=
  lambOseenSpeed gamma r four_nu_t *
    (superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq)

/-- **Model `18a` theorem:** entire form factor has zero extra poles, unit residue,
UV transfer preserves the exact classical IR limit `W_UV(γ, 0) = 1` at every density,
decoupled Kähler cushion stays in `[0, n_im]`, and only strictly work-free `berryGyro`
swirl is admitted. -/
@[blueprint "thm:model18a-covariant-swirl-closure"
  (title := "Turner Model 18a covariant closure, IR limit, and work-free swirl theorem")]
theorem model18a_covariant_swirl_closure
    (γ x n_im rho0 : ℝ) (z : ℂ) (omega_berry v : ℝ × ℝ × ℝ)
    (hγ : 0 < γ) (hx : 0 ≤ x) (hn : 0 ≤ n_im) :
    nonlocalExpFormFactor γ z ≠ 0 ∧
    nonlocalExpFormFactor γ 0 = 1 ∧
    model18aUvTransfer γ 0 = 1 ∧
    (0 < model18aUvTransfer γ x ∧ model18aUvTransfer γ x ≤ 1) ∧
    (0 ≤ model18aNodalCushion n_im rho0 ∧ model18aNodalCushion n_im rho0 ≤ n_im) ∧
    dot3 v (berryGyroAccel omega_berry v) = 0 ∧
    admissibleSwirl .model18a .berryGyro = true ∧
    admissibleSwirl .model18a .pluckerVortex = false ∧
    admissibleSwirl .model18a .dualSchubertTorque = false := by
  have huv := euclideanUvWeight_pos_and_le_one hγ hx
  have hir : model18aUvTransfer γ 0 = 1 := by
    unfold model18aUvTransfer euclideanUvWeight
    simp
  have hc := kahlerRegularizedBohmCushion_bounds n_im rho0 hn
  exact ⟨entire_exp_formFactor_no_extra_poles γ z,
    entire_exp_formFactor_unit_graviton_residue γ,
    hir, huv, hc, berryGyro_work_free omega_berry v, rfl, rfl, rfl⟩

/-- **Tight global supremum of the Model `18a` Euclidean UV cubic damping factor:**
$x^3 e^{-\gamma x} \le \bigl(\frac{3}{\gamma e}\bigr)^3$ for all $\gamma > 0, x \ge 0$
(20× tighter than the coarse $(3/\gamma)^3$ bound). -/
@[blueprint "thm:model18a-tight-uv-cubic-bound"
  (title := "Tight supremum (3 / (gamma * e))^3 for Euclidean UV cubic damping")]
theorem model18a_tight_uv_cubic_bound {γ x : ℝ} (hγ : 0 < γ) (hx : 0 ≤ x) :
    x ^ 3 * Real.exp (-(γ * x)) ≤ (3 / (γ * Real.exp 1)) ^ 3 := by
  have h1 : γ * x / 3 - 1 ≤ Real.exp (γ * x / 3 - 1) - 1 := by
    linarith [Real.add_one_le_exp (γ * x / 3 - 1)]
  have h2 : γ * x / 3 ≤ Real.exp (γ * x / 3 - 1) := by linarith
  have hnn : 0 ≤ γ * x / 3 := by positivity
  have hcube : (γ * x / 3) ^ 3 ≤ (Real.exp (γ * x / 3 - 1)) ^ 3 :=
    pow_le_pow_left₀ hnn h2 3
  have hexp_cube : (Real.exp (γ * x / 3 - 1)) ^ 3 = Real.exp (γ * x - 3) := by
    rw [← Real.exp_nat_mul]
    congr 1; ring
  rw [hexp_cube, Real.exp_sub] at hcube
  have he3_pos : 0 < Real.exp 3 := Real.exp_pos 3
  have hexp_gx_pos : 0 < Real.exp (γ * x) := Real.exp_pos (γ * x)
  have hbound : (γ * x) ^ 3 * Real.exp (-(γ * x)) ≤ 27 / Real.exp 3 := by
    rw [Real.exp_neg]
    have hmul : (γ * x / 3) ^ 3 * Real.exp 3 ≤ Real.exp (γ * x) := by
      rwa [le_div_iff₀ he3_pos] at hcube
    have : (γ * x) ^ 3 ≤ 27 / Real.exp 3 * Real.exp (γ * x) := by
      rw [div_mul_eq_mul_div, le_div_iff₀ he3_pos]
      nlinarith
    exact (mul_inv_le_iff₀ hexp_gx_pos).mpr this
  have hγ3_pos : 0 < γ ^ 3 := pow_pos hγ 3
  have hscale : x ^ 3 * Real.exp (-(γ * x)) =
      ((γ * x) ^ 3 * Real.exp (-(γ * x))) / γ ^ 3 := by
    field_simp [ne_of_gt hγ]
  rw [hscale]
  have hrhs : (3 / (γ * Real.exp 1)) ^ 3 = (27 / Real.exp 3) / γ ^ 3 := by
    have he3 : (Real.exp 1) ^ 3 = Real.exp 3 := by
      rw [← Real.exp_nat_mul]; norm_num
    rw [div_pow, mul_pow, he3]
    field_simp [ne_of_gt hγ, ne_of_gt he3_pos]
    norm_num
  rw [hrhs]
  exact div_le_div_of_nonneg_right hbound (le_of_lt hγ3_pos)

/-- **Model `18b` theorem:** under GW170817 splitting tolerance `≤ 6e-15 c₀²` and
parity-invariant dispersion, eigen-speed splitting equals `2|g|`, `|g|/c₀² ≤ 3e-15`,
PPN `α₁ < 4e-5`, `α₂ < 2e-9`, linear LIV `η₁ = 0`, custodial Lamb–Oseen circulation
stays strictly in `(0, Γ * (1 + 3e-15))`, all three swirl modes are admissible,
Dual-Schubert total angular-momentum rate vanishes identically, and Drori 3-photon
saturation eliminates the `50%` Kerr and `33.3%` McGuire errors. -/
@[blueprint "thm:model18b-custodial-swirl-closure"
  (title := "Turner Model 18b custodial DDF, PPN, LIV, swirl, and Drori theorem")]
theorem model18b_custodial_swirl_closure
    {c0Sq g c0 kUV eta1 eta2 : ℝ} (hc0 : 0 < c0Sq) (hk : kUV ≠ 0)
    (hgw : (superfluidEigenSpeedSqPlus c0Sq c0Sq g - superfluidEigenSpeedSqMinus c0Sq c0Sq g) /
      c0Sq ≤ (6e-15 : ℝ))
    (hParity : ∀ k : ℝ, livDispersionSq c0 kUV eta1 eta2 (-k) =
      livDispersionSq c0 kUV eta1 eta2 k)
    (gamma r four_nu_t tau_cross e2 : ℝ)
    (hg_pos : 0 < gamma) (hr : 0 < r) (ht : 0 < four_nu_t) (he2 : e2 ≠ 0) :
    superfluidEigenSpeedSqPlus c0Sq c0Sq g - superfluidEigenSpeedSqMinus c0Sq c0Sq g = 2 * |g| ∧
    |g| / c0Sq ≤ (3e-15 : ℝ) ∧
    (ppnAlpha1FromSplitting c0Sq c0Sq g c0Sq < 4e-5 ∧
      ppnAlpha2FromSplitting c0Sq c0Sq g c0Sq < 2e-9) ∧
    eta1 = 0 ∧
    (0 < 2 * Real.pi * r * model18bCustodialVortexSpeed gamma r four_nu_t c0Sq g ∧
      2 * Real.pi * r * model18bCustodialVortexSpeed gamma r four_nu_t c0Sq g <
        gamma * (1 + 3e-15)) ∧
    (dualSchubertSectorTorque tau_cross).1 + (dualSchubertSectorTorque tau_cross).2 = 0 ∧
    |pairwiseKerrPhase 3 (-Real.pi) - saturatedBlockadePhase 3 (-Real.pi)| /
      |saturatedBlockadePhase 3 (-Real.pi)| = (1 : ℝ) / 2 ∧
    |4 * e2 - 3 * e2| / |3 * e2| = (1 : ℝ) / 3 ∧
    admissibleSwirl .model18b .berryGyro = true ∧
    admissibleSwirl .model18b .pluckerVortex = true ∧
    admissibleSwirl .model18b .dualSchubertTorque = true := by
  have hsplit := z2_symmetric_coupling_splitting_exact c0Sq g
  have htol := z2_coupling_tolerance_of_gw170817 hc0 hgw
  have hppn := z2_superfluid_ppn_alpha12_bounds hc0 htol
  have heta1 := parity_invariance_kills_linear_liv hk hParity
  have hlo := lambOseen_circulation_bounds gamma r four_nu_t hg_pos hr ht
  have hratio_eq : superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq = 1 + |g| / c0Sq := by
    unfold superfluidEigenSpeedSqPlus
    have hsimp : (c0Sq + c0Sq) / 2 + Real.sqrt (((c0Sq - c0Sq) / 2) ^ 2 + g ^ 2) =
        c0Sq + |g| := by
      rw [show (c0Sq + c0Sq) / 2 = c0Sq by ring,
          show (c0Sq - c0Sq) / 2 = 0 by ring,
          zero_pow (by norm_num), zero_add, Real.sqrt_sq_eq_abs]
    rw [hsimp]
    field_simp [ne_of_gt hc0]
  have hratio_pos : 0 < superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq := by
    rw [hratio_eq]
    have : 0 ≤ |g| / c0Sq := div_nonneg (abs_nonneg g) (le_of_lt hc0)
    linarith
  have hratio_le : superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq ≤ 1 + 3e-15 := by
    rw [hratio_eq]; linarith
  have hcust_vortex :
      0 < 2 * Real.pi * r * model18bCustodialVortexSpeed gamma r four_nu_t c0Sq g ∧
      2 * Real.pi * r * model18bCustodialVortexSpeed gamma r four_nu_t c0Sq g <
        gamma * (1 + 3e-15) := by
    unfold model18bCustodialVortexSpeed
    rw [show 2 * Real.pi * r * (lambOseenSpeed gamma r four_nu_t *
        (superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq)) =
        (2 * Real.pi * r * lambOseenSpeed gamma r four_nu_t) *
        (superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq) by ring]
    constructor
    · exact mul_pos hlo.1 hratio_pos
    · calc (2 * Real.pi * r * lambOseenSpeed gamma r four_nu_t) *
            (superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq)
          < gamma * (superfluidEigenSpeedSqPlus c0Sq c0Sq g / c0Sq) :=
            mul_lt_mul_of_pos_right hlo.2 hratio_pos
        _ ≤ gamma * (1 + 3e-15) :=
            mul_le_mul_of_nonneg_left hratio_le (le_of_lt hg_pos)
  have hds := dualSchubert_total_angular_momentum_rate_zero tau_cross
  have hph := drori_three_photon_phase_errors.2.2.1
  have hen := drori_three_photon_energy_error e2 he2
  exact ⟨hsplit, htol, hppn, heta1, hcust_vortex, hds, hph, hen, rfl, rfl, rfl⟩

/-- **Exact `18a` vs `18b` discriminator:** `pluckerVortex` and `dualSchubertTorque`
strictly separate `18b` from `18a`, while `18a` and `18b` agree on work-free `berryGyro`
and the exact Kähler cushion bound. -/
@[blueprint "thm:model18-branch-discriminator"
  (title := "Exact admissibility discriminator between Turner Model 18a and 18b")]
theorem model18a_vs_18b_discriminator :
    admissibleSwirl .model18a .berryGyro = admissibleSwirl .model18b .berryGyro ∧
    admissibleSwirl .model18a .pluckerVortex ≠ admissibleSwirl .model18b .pluckerVortex ∧
    admissibleSwirl .model18a .dualSchubertTorque ≠ admissibleSwirl .model18b .dualSchubertTorque := by
  decide

end Signals.QuantumGravity.Model18
