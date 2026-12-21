module

public import Architect
public import Mathlib.Analysis.Real.Pi.Bounds
public import Mathlib.Tactic
public import Signals.SatoGrassmannian.SchwingerCocycle

@[expose] public section

/-!
# QG-ENG-3: SD/ASD Schwinger Cocycle Cancellation (`17a`) & Collins Percolation Bound (`17b`)

1. Proves that pairing opposite-chirality Sato Grassmannian sectors
   `Gr_ℂ(2,4) × Gr_ℂ(2,4)ⱽ` cancels the Schwinger 2-cocycle identically on the
   diagonal parity-symmetric sector (`ω_tot((X, X), (Y, Y)) = 0`), even though
   each chiral sector has `ω(M_{z⁻¹}, M_z) = -1 ≠ 0`.
2. Quantifies the Collins et al. (2004) radiative percolation gap for preferred-frame
   `Model 17b`: unscreened `α / π` exceeds GW170817's `3 × 10⁻¹⁵` bound by `> 10¹¹×`,
   requiring an explicit custodial suppression factor `ε_cust < 1.29 × 10⁻¹²`.
-/

namespace Signals.QuantumGravity.TwistorAnomalySplit

blueprint_comment /--
\subsection{Bifurcation B0: SD/ASD Twistor Anomaly Cancellation (17a) vs.\ Collins Radiative Percolation (17b)}
This module formalizes the mathematical bifurcation between the two candidate Turner Model~17 branches:
(i)~covariant \textbf{Model~17a}, where pairing opposite-chirality Sato Grassmannian sectors
$\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$ cancels the chiral Schwinger 2-cocycle
identically on the diagonal parity-symmetric sector; and (ii)~preferred-frame \textbf{Model~17b}, where
unscreened Collins et al.\ (2004) radiative percolation $\Delta c_{\mathrm{rad}} = \alpha / \pi$ violates the
GW170817 tensor-speed ceiling by more than $10^{11}\times$, forcing a custodial suppression factor
$\varepsilon_{\mathrm{cust}} < 1.3 \times 10^{-12}$.
-/

/-- Paired self-dual / anti-self-dual 2-cocycle on `𝔤 × 𝔤` built from any chiral
2-cocycle `ω : 𝔤 → 𝔤 → ℂ` (instantiated with `SchwingerCocycle.schwingerCocycle`). -/
@[blueprint "def:quantumgravity-twistoranomalysplit-pairedsdasdcocycle"
  (title := "Paired SD/ASD 2-cocycle on g x g")
  (statement := /-- Given a chiral 2-cocycle $\omega : \mathfrak{g} \times \mathfrak{g} \to \mathbb{C}$,
    define the opposite-chirality paired 2-cocycle on $\mathfrak{g} \times \mathfrak{g}$ by
    $\omega_{\mathrm{tot}}((X_1, X_2), (Y_1, Y_2)) := \omega(X_1, Y_1) - \omega(X_2, Y_2)$. -/)]
def pairedSdAsdCocycle {𝔤 : Type*} (ω : 𝔤 → 𝔤 → ℂ) (X Y : 𝔤 × 𝔤) : ℂ :=
  ω X.1 Y.1 - ω X.2 Y.2

/-- **Exact SD/ASD Cocycle Cancellation on the Diagonal Sector (`Model 17a`):**
Although a single chiral sector has non-trivial Schwinger anomaly `ω(S⁻¹, S) = -1 ≠ 0`,
the parity-symmetric diagonal sector `(X, X)` is strictly anomaly-free. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-sd-asd-cocycle-cancels-on-diagonal"
  (title := "Exact SD/ASD 2-cocycle cancellation on the diagonal sector (Model 17a)")
  (statement := /-- For every chiral 2-cocycle $\omega : \mathfrak{g} \times \mathfrak{g} \to \mathbb{C}$
    and all $X, Y \in \mathfrak{g}$, the paired cocycle vanishes identically on the parity-symmetric
    diagonal sector: $\omega_{\mathrm{tot}}((X, X), (Y, Y)) = 0$. -/)
  (proof := /-- Expand $\omega(X, Y) - \omega(X, Y) = 0$. -/)]
theorem sd_asd_cocycle_cancels_on_diagonal {𝔤 : Type*} (ω : 𝔤 → 𝔤 → ℂ) (X Y : 𝔤) :
    pairedSdAsdCocycle ω (X, X) (Y, Y) = 0 := by
  unfold pairedSdAsdCocycle
  ring

/-- Skew-symmetry of `pairedSdAsdCocycle` inherited from any skew-symmetric chiral cocycle. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-pairedsdasdcocycle-skew"
  (title := "Skew-symmetry of the paired SD/ASD 2-cocycle")
  (statement := /-- If $\omega(A, B) = -\omega(B, A)$ for all $A, B \in \mathfrak{g}$, then
    $\omega_{\mathrm{tot}}(X, Y) = -\omega_{\mathrm{tot}}(Y, X)$ for all $X, Y \in \mathfrak{g} \times \mathfrak{g}$. -/)
  (proof := /-- Apply skew-symmetry of $\omega$ to each chiral factor. -/)]
theorem pairedSdAsdCocycle_skew {𝔤 : Type*} (ω : 𝔤 → 𝔤 → ℂ)
    (hSkew : ∀ A B, ω A B = -ω B A) (X Y : 𝔤 × 𝔤) :
    pairedSdAsdCocycle ω X Y = -pairedSdAsdCocycle ω Y X := by
  unfold pairedSdAsdCocycle
  rw [hSkew X.1 Y.1, hSkew X.2 Y.2]
  ring

/-- Jacobi 2-cocycle identity for `pairedSdAsdCocycle` on `𝔤 × 𝔤`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-pairedsdasdcocycle-jacobi"
  (title := "Jacobi 2-cocycle identity for paired SD/ASD sectors")
  (statement := /-- If $\omega$ satisfies the Lie algebra 2-cocycle Jacobi identity with respect to
    $[\cdot, \cdot]$ on $\mathfrak{g}$, then $\omega_{\mathrm{tot}}$ satisfies the 2-cocycle Jacobi
    identity on $\mathfrak{g} \times \mathfrak{g}$ under the componentwise bracket. -/)
  (proof := /-- Take the difference of the Jacobi identities in the SD and ASD components. -/)]
theorem pairedSdAsdCocycle_jacobi {𝔤 : Type*} (bracket : 𝔤 → 𝔤 → 𝔤) (ω : 𝔤 → 𝔤 → ℂ)
    (hJac : ∀ A B C, ω (bracket A B) C + ω (bracket B C) A + ω (bracket C A) B = 0)
    (X Y Z : 𝔤 × 𝔤) :
    let br := fun U V : 𝔤 × 𝔤 => (bracket U.1 V.1, bracket U.2 V.2)
    pairedSdAsdCocycle ω (br X Y) Z +
    pairedSdAsdCocycle ω (br Y Z) X +
    pairedSdAsdCocycle ω (br Z X) Y = 0 := by
  intro br
  unfold pairedSdAsdCocycle
  have h1 := hJac X.1 Y.1 Z.1
  have h2 := hJac X.2 Y.2 Z.2
  linear_combination h1 - h2

/-! ## Collins et al. (2004) Radiative Percolation Bound (`Model 17b`) -/

/-- Fine-structure radiative percolation benchmark `Δc_rad = α / π` (with `α = 1/137`). -/
@[blueprint "def:quantumgravity-twistoranomalysplit-collinspercolationshift"
  (title := "Collins radiative percolation shift alpha / pi")
  (statement := /-- Define the unscreened 1-loop Lorentz-violation percolation shift
    $\Delta c_{\mathrm{rad}} := \frac{\alpha}{\pi}$ with $\alpha = \frac{1}{137}$. -/)]
noncomputable def collinsPercolationShift : ℝ := (1 / 137 : ℝ) / Real.pi

/-- GW170817 tensor-speed constraint `|c_GW / c - 1| ≤ 3 × 10⁻¹⁵`. -/
@[blueprint "def:quantumgravity-twistoranomalysplit-gw170817speedbound"
  (title := "GW170817 gravitational-wave speed bound 3e-15")
  (statement := /-- Define the empirical GW170817 gravitational-wave speed bound
    $\delta c_{\mathrm{GW170817}} := 3 \times 10^{-15}$. -/)]
def gw170817SpeedBound : ℝ := 3e-15

/-- Unscreened Collins percolation exceeds GW170817 by more than `10¹¹×`
(using `π < 3.15 ⇒ 1/(137 π) > 2.3 × 10⁻³ > 10¹¹ × 3 × 10⁻¹⁵`). -/
@[blueprint "the:quantumgravity-twistoranomalysplit-unscreened-collins-percolation-violates-gw170817"
  (title := "Unscreened Collins percolation exceeds GW170817 by > 10^11x (Model 17b barrier)")
  (statement := /-- Unscreened radiative percolation satisfies
    $10^{11}\,\delta c_{\mathrm{GW170817}} < \Delta c_{\mathrm{rad}} = \frac{1}{137\pi}$. -/)
  (proof := /-- Use $\pi < 3.15$ to obtain $\frac{1}{137\pi} > 2.31 \times 10^{-3} > 3 \times 10^{-4} = 10^{11} \cdot 3 \times 10^{-15}$. -/)]
theorem unscreened_collins_percolation_violates_gw170817 :
    (1e11 : ℝ) * gw170817SpeedBound < collinsPercolationShift := by
  unfold collinsPercolationShift gw170817SpeedBound
  have hpi_lt : Real.pi < 3.15 := Real.pi_lt_d2
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  rw [lt_div_iff₀ hpi_pos]
  nlinarith

/-- Any preferred-frame `Model 17b` custodial suppression factor `ε_cust ≥ 0` satisfying
`ε_cust * (α / π) ≤ 3 × 10⁻¹⁵` must obey `ε_cust < 1.3 × 10⁻¹²`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-model17b-custodial-suppression-upper-bound"
  (title := "Model 17b custodial suppression upper bound eps_cust < 1.3e-12")
  (statement := /-- Any custodial suppression factor $\varepsilon_{\mathrm{cust}} \in \mathbb{R}$
    satisfying $\varepsilon_{\mathrm{cust}} \cdot \Delta c_{\mathrm{rad}} \le \delta c_{\mathrm{GW170817}}$
    must satisfy $\varepsilon_{\mathrm{cust}} < 1.3 \times 10^{-12}$. -/)
  (proof := /-- By contradiction: if $\varepsilon_{\mathrm{cust}} \ge 1.3 \times 10^{-12}$, then
    $\varepsilon_{\mathrm{cust}} \cdot \frac{1}{137\pi} > 1.3 \times 10^{-12} \cdot 2.31 \times 10^{-3} > 3 \times 10^{-15}$. -/)]
theorem model17b_custodial_suppression_upper_bound
    {epsCust : ℝ} (hSat : epsCust * collinsPercolationShift ≤ gw170817SpeedBound) :
    epsCust < 1.3e-12 := by
  unfold collinsPercolationShift gw170817SpeedBound at hSat
  have hpi_lt : Real.pi < 3.15 := Real.pi_lt_d2
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  have hlow : (2.31e-3 : ℝ) < (1 / 137 : ℝ) / Real.pi := by
    rw [lt_div_iff₀ hpi_pos]
    nlinarith
  by_contra hge
  push Not at hge
  have hprod : (1.3e-12 : ℝ) * (2.31e-3 : ℝ) < epsCust * ((1 / 137 : ℝ) / Real.pi) := by
    nlinarith
  linarith

/-! ## QG-OPEN-2: Off-Shell Dirac Hypersurface Deformation & `Model 17b` Quadratic Custodial Scale -/

/-- Effective deformation factor `β_def` in the hypersurface-deformation commutator
`[H(N₁), H(N₂)] = β_def · D(qᵃᵇ (N₁ ∂_b N₂ - N₂ ∂_b N₁))`.
Classical Lorentzian GR has `β_def = 1`; `β_def < 0` signals Euclidean signature change. -/
@[blueprint "def:quantumgravity-twistoranomalysplit-dirachypersurfaceanomaly"
  (title := "Dirac hypersurface-deformation anomaly beta_def - 1")
  (statement := /-- Define the off-shell Dirac hypersurface-deformation anomaly
    $\mathcal{A}_{\mathrm{Dirac}}(\beta_{\mathrm{def}}) := \beta_{\mathrm{def}} - 1$. -/)]
def diracHypersurfaceAnomaly (betaDef : ℝ) : ℝ :=
  betaDef - 1

/-- Exact anomaly-free Lorentzian hypersurface-deformation condition `β_def = 1`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-dirac-anomaly-free-iff-beta-eq-one"
  (title := "Dirac anomaly-freedom equivalence beta_def = 1")
  (statement := /-- The Dirac hypersurface-deformation anomaly vanishes if and only if
    $\beta_{\mathrm{def}} = 1$: $\mathcal{A}_{\mathrm{Dirac}}(\beta_{\mathrm{def}}) = 0 \iff \beta_{\mathrm{def}} = 1$. -/)
  (proof := /-- Immediate from $\beta_{\mathrm{def}} - 1 = 0 \iff \beta_{\mathrm{def}} = 1$. -/)]
theorem dirac_anomaly_free_iff_beta_eq_one (betaDef : ℝ) :
    diracHypersurfaceAnomaly betaDef = 0 ↔ betaDef = 1 := by
  unfold diracHypersurfaceAnomaly
  constructor <;> intro h <;> linarith

/-- **QG-OPEN-2 Quadratic Custodial Scale Bound (`Model 17b`):**
If a custodial symmetry suppresses Collins radiative percolation quadratically as
`ε_cust = (Λ_IR / M_P)²` (`r = Λ_IR / M_P ≥ 0`), then satisfying GW170817 forces
`Λ_IR / M_P < 1.15 × 10⁻⁶`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-model17b-quadratic-custodial-scale-bound"
  (title := "Model 17b quadratic custodial scale bound Lambda_IR / M_P < 1.15e-6")
  (statement := /-- For $r = \Lambda_{\mathrm{IR}} / M_P \ge 0$, if
    $r^2 \cdot \Delta c_{\mathrm{rad}} \le \delta c_{\mathrm{GW170817}}$, then
    $r < 1.15 \times 10^{-6}$. -/)
  (proof := /-- Apply \cref{the:quantumgravity-twistoranomalysplit-model17b-custodial-suppression-upper-bound}
    to obtain $r^2 < 1.3 \times 10^{-12} < (1.15 \times 10^{-6})^2$. -/)]
theorem model17b_quadratic_custodial_scale_bound
    {r : ℝ} (hr : 0 ≤ r)
    (hSat : (r ^ 2) * collinsPercolationShift ≤ gw170817SpeedBound) :
    r < 1.15e-6 := by
  have hsq : r ^ 2 < 1.3e-12 := model17b_custodial_suppression_upper_bound hSat
  by_contra hge
  push Not at hge
  have h1 : (1.15e-6 : ℝ) ^ 2 ≤ r ^ 2 := by nlinarith
  norm_num at h1
  linarith

/-- **Concrete Hardy-Space SD/ASD Cancellation Witness:** On `CircleL2.hardyPolarization`,
each chiral sector has nontrivial Schwinger 2-cocycle `ω(M_{z⁻¹}, M_z) = -1 ≠ 0`, yet the
diagonal parity-symmetric SD/ASD pair `(M_{z⁻¹}, M_{z⁻¹}), (M_z, M_z)` cancels identically. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-hardy-shift-sd-asd-cocycle-cancels-while-chiral-nonzero"
  (title := "Concrete Hardy-space SD/ASD Schwinger cocycle cancellation witness")
  (statement := /-- On $L^2(S^1) = H_+ \oplus H_-$, the chiral Schwinger 2-cocycle evaluates to
    $\omega(M_{z^{-1}}, M_z) = -1 \ne 0$, yet the paired SD/ASD diagonal cocycle cancels
    identically: $\omega_{\mathrm{tot}}((M_{z^{-1}}, M_{z^{-1}}), (M_z, M_z)) = 0$. -/)
  (proof := /-- Combine \texttt{schwingerCocycle\_shiftInv\_shift} with
    \cref{the:quantumgravity-twistoranomalysplit-sd-asd-cocycle-cancels-on-diagonal}. -/)]
theorem hardy_shift_sd_asd_cocycle_cancels_while_chiral_nonzero :
    let ω := Signals.SatoGrassmannian.SchwingerCocycle.schwingerCocycle
      Signals.SatoGrassmannian.CircleL2.hardyPolarization
      Signals.SatoGrassmannian.SchwingerCocycle.hardyPlusBasis
    let Sinv : Signals.SatoGrassmannian.CircleL2.HCircle →L[ℂ]
        Signals.SatoGrassmannian.CircleL2.HCircle :=
      Signals.SatoGrassmannian.CircleL2.shiftCLE.symm
    let S : Signals.SatoGrassmannian.CircleL2.HCircle →L[ℂ]
        Signals.SatoGrassmannian.CircleL2.HCircle :=
      Signals.SatoGrassmannian.CircleL2.shiftCLE
    ω Sinv S = -1 ∧ ω Sinv S ≠ 0 ∧ pairedSdAsdCocycle ω (Sinv, Sinv) (S, S) = 0 := by
  dsimp only
  have hchiral :
      Signals.SatoGrassmannian.SchwingerCocycle.schwingerCocycle
        Signals.SatoGrassmannian.CircleL2.hardyPolarization
        Signals.SatoGrassmannian.SchwingerCocycle.hardyPlusBasis
        (Signals.SatoGrassmannian.CircleL2.shiftCLE.symm :
          Signals.SatoGrassmannian.CircleL2.HCircle →L[ℂ]
            Signals.SatoGrassmannian.CircleL2.HCircle)
        (Signals.SatoGrassmannian.CircleL2.shiftCLE :
          Signals.SatoGrassmannian.CircleL2.HCircle →L[ℂ]
            Signals.SatoGrassmannian.CircleL2.HCircle) = -1 :=
    Signals.SatoGrassmannian.SchwingerCocycle.schwingerCocycle_shiftInv_shift
  refine ⟨hchiral, ?_, sd_asd_cocycle_cancels_on_diagonal _ _ _⟩
  rw [hchiral]
  norm_num

end Signals.QuantumGravity.TwistorAnomalySplit
