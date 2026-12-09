import Architect
import Mathlib.Analysis.Real.Pi.Bounds
import Mathlib.Tactic
import Signals.SatoGrassmannian.SchwingerCocycle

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

/-- Paired self-dual / anti-self-dual 2-cocycle on `𝔤 × 𝔤` built from any chiral
2-cocycle `ω : 𝔤 → 𝔤 → ℂ` (instantiated with `SchwingerCocycle.schwingerCocycle`). -/
@[blueprint "def:quantumgravity-twistoranomalysplit-pairedsdasdcocycle" (title := "quantumgravity-twistoranomalysplit: pairedSdAsdCocycle")]
def pairedSdAsdCocycle {𝔤 : Type*} (ω : 𝔤 → 𝔤 → ℂ) (X Y : 𝔤 × 𝔤) : ℂ :=
  ω X.1 Y.1 - ω X.2 Y.2

/-- **Exact SD/ASD Cocycle Cancellation on the Diagonal Sector (`Model 17a`):**
Although a single chiral sector has non-trivial Schwinger anomaly `ω(S⁻¹, S) = -1 ≠ 0`,
the parity-symmetric diagonal sector `(X, X)` is strictly anomaly-free. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-sd-asd-cocycle-cancels-on-diagonal" (title := "quantumgravity-twistoranomalysplit: sd_asd_cocycle_cancels_on_diagonal")]
theorem sd_asd_cocycle_cancels_on_diagonal {𝔤 : Type*} (ω : 𝔤 → 𝔤 → ℂ) (X Y : 𝔤) :
    pairedSdAsdCocycle ω (X, X) (Y, Y) = 0 := by
  unfold pairedSdAsdCocycle
  ring

/-- Skew-symmetry of `pairedSdAsdCocycle` inherited from any skew-symmetric chiral cocycle. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-pairedsdasdcocycle-skew" (title := "quantumgravity-twistoranomalysplit: pairedSdAsdCocycle_skew")]
theorem pairedSdAsdCocycle_skew {𝔤 : Type*} (ω : 𝔤 → 𝔤 → ℂ)
    (hSkew : ∀ A B, ω A B = -ω B A) (X Y : 𝔤 × 𝔤) :
    pairedSdAsdCocycle ω X Y = -pairedSdAsdCocycle ω Y X := by
  unfold pairedSdAsdCocycle
  rw [hSkew X.1 Y.1, hSkew X.2 Y.2]
  ring

/-- Jacobi 2-cocycle identity for `pairedSdAsdCocycle` on `𝔤 × 𝔤`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-pairedsdasdcocycle-jacobi" (title := "quantumgravity-twistoranomalysplit: pairedSdAsdCocycle_jacobi")]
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
@[blueprint "def:quantumgravity-twistoranomalysplit-collinspercolationshift" (title := "quantumgravity-twistoranomalysplit: collinsPercolationShift")]
noncomputable def collinsPercolationShift : ℝ := (1 / 137 : ℝ) / Real.pi

/-- GW170817 tensor-speed constraint `|c_GW / c - 1| ≤ 3 × 10⁻¹⁵`. -/
@[blueprint "def:quantumgravity-twistoranomalysplit-gw170817speedbound" (title := "quantumgravity-twistoranomalysplit: gw170817SpeedBound")]
def gw170817SpeedBound : ℝ := 3e-15

/-- Unscreened Collins percolation exceeds GW170817 by more than `10¹¹×`
(using `π < 3.15 ⇒ 1/(137 π) > 2.3 × 10⁻³ > 10¹¹ × 3 × 10⁻¹⁵`). -/
@[blueprint "the:quantumgravity-twistoranomalysplit-unscreened-collins-percolation-violates-gw170817" (title := "quantumgravity-twistoranomalysplit: unscreened_collins_percolation_violates_gw170817")]
theorem unscreened_collins_percolation_violates_gw170817 :
    (1e11 : ℝ) * gw170817SpeedBound < collinsPercolationShift := by
  unfold collinsPercolationShift gw170817SpeedBound
  have hpi_lt : Real.pi < 3.15 := Real.pi_lt_d2
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  rw [lt_div_iff₀ hpi_pos]
  nlinarith

/-- Any preferred-frame `Model 17b` custodial suppression factor `ε_cust ≥ 0` satisfying
`ε_cust * (α / π) ≤ 3 × 10⁻¹⁵` must obey `ε_cust < 1.3 × 10⁻¹²`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-model17b-custodial-suppression-upper-bound" (title := "quantumgravity-twistoranomalysplit: model17b_custodial_suppression_upper_bound")]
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
@[blueprint "def:quantumgravity-twistoranomalysplit-dirachypersurfaceanomaly" (title := "quantumgravity-twistoranomalysplit: diracHypersurfaceAnomaly")]
def diracHypersurfaceAnomaly (betaDef : ℝ) : ℝ :=
  betaDef - 1

/-- Exact anomaly-free Lorentzian hypersurface-deformation condition `β_def = 1`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-dirac-anomaly-free-iff-beta-eq-one" (title := "quantumgravity-twistoranomalysplit: dirac_anomaly_free_iff_beta_eq_one")]
theorem dirac_anomaly_free_iff_beta_eq_one (betaDef : ℝ) :
    diracHypersurfaceAnomaly betaDef = 0 ↔ betaDef = 1 := by
  unfold diracHypersurfaceAnomaly
  constructor <;> intro h <;> linarith

/-- **QG-OPEN-2 Quadratic Custodial Scale Bound (`Model 17b`):**
If a custodial symmetry suppresses Collins radiative percolation quadratically as
`ε_cust = (Λ_IR / M_P)²` (`r = Λ_IR / M_P ≥ 0`), then satisfying GW170817 forces
`Λ_IR / M_P < 1.15 × 10⁻⁶`. -/
@[blueprint "the:quantumgravity-twistoranomalysplit-model17b-quadratic-custodial-scale-bound" (title := "quantumgravity-twistoranomalysplit: model17b_quadratic_custodial_scale_bound")]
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
@[blueprint "the:quantumgravity-twistoranomalysplit-hardy-shift-sd-asd-cocycle-cancels-while-chiral-nonzero" (title := "quantumgravity-twistoranomalysplit: hardy_shift_sd_asd_cocycle_cancels_while_chiral_nonzero")]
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
