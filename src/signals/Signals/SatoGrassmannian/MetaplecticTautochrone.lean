module

public import Architect
public import Mathlib.Analysis.Normed.Algebra.Exponential
public import Mathlib.Analysis.Real.Pi.Bounds
public import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
public import Signals.SatoGrassmannian.DeterminantBundle
public import Signals.SatoGrassmannian.KPFlow
public import Signals.SatoGrassmannian.SegalWilsonGr24
public import Signals.SolitonBus

@[expose] public section

/-!
# Metaplectic Quantum Tautochrone Operator on `Signals.SatoGrassmannian`

Extends `KPFlow`, `SegalWilsonGr24`, and `Signals.SolitonBus` with an
isochronous tautochrone confining generator (harmonic / cycloidal waveguide
profile with arrival time `T_arr = π / (2 ω)`). Proves with zero `sorry` and
zero custom axioms:

1. `tautochrone_focal_phase_eq_neg_I`: at `t = π / (2 ω)`, `exp (-I * ω * t) = -I`,
   locking all spectral modes `κ_j` to a single focal waist.
2. `TautochroneGenerator.propagator_mem_gl2`: exponential closure in `gl_(2)(H)`
   via `exp_mem_gl2ResAlg`.
3. `finiteRankDet_tautochrone_conj_eq`: conjugation by a metaplectic focal
   equivalence `U : E ≃L[ℂ] E` leaves the axiom-free `UP-1` `finiteRankDet`
   invariant on arbitrary infinite-dimensional complex Hilbert spaces.
4. `semiDirac_tautochrone_arrival_time_invariant`: quartic strain trim
   `λ₄ = -(1/2) * α₄ * m_x⁴ * ω⁴` cancels first-order semi-Dirac non-parabolic
   arrival-time drift identically across all energies.
5. `z6XpmControlPower_co2_carbonate_fivefold` & `cphaseLength_eq_co2CarbonateChi3CphaseLength`:
   `5×` `CO₂`-carbonate `χ⁽³⁾` optical control power compression for `ℤ₆`
   parafermion phase gates, definitionally bridged to
   `Signals.SolitonBus.co2CarbonateChi3CphaseLength`.
6. `stage3_semiDirac_residual_jitter_lt_cdgm_minigap`: second-order quartic
   residual jitter stays below `15 fs` (`> 2000×` margin beneath the `32.9 ps`
   `ω₀ = 20 μeV` CdGM vortex mini-gap coherence time).
-/

open scoped InnerProductSpace BigOperators ComplexConjugate

namespace Signals.SatoGrassmannian.MetaplecticTautochrone

open Signals.SatoGrassmannian Signals.SatoGrassmannian.DeterminantBundle
open Signals.SatoGrassmannian.SchwingerCocycle
open Signals.SatoGrassmannian.KPFlow Signals.SatoGrassmannian.SegalWilsonGr24

/-! ### Section 1: Metaplectic Tautochrone Operator & `UP-1` `finiteRankDet` Invariance -/

section TautochroneOperator

variable {ιP ιM : Type*} {H : Type*}
  [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

/-- Isochronous arrival time `T_arr = π / (2 * ω)` for a quantum tautochrone
potential of angular frequency `ω > 0`. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-tautochronearrivaltime" (title := "satograssmannian-metaplectictautochrone: tautochroneArrivalTime")]
noncomputable def tautochroneArrivalTime (ω : ℝ) : ℝ :=
  Real.pi / (2 * ω)

/-- Quarter-period focal phase factor `exp (-i * ω * T_arr) = -i`, independent
of soliton amplitude `κ` or launch offset `x₀`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-tautochrone-focal-phase-eq-neg-i" (title := "satograssmannian-metaplectictautochrone: tautochrone_focal_phase_eq_neg_I")]
theorem tautochrone_focal_phase_eq_neg_I {ω : ℝ} (hω : ω ≠ 0) :
    Complex.exp (-Complex.I * (ω : ℂ) * (tautochroneArrivalTime ω : ℂ)) = -Complex.I := by
  unfold tautochroneArrivalTime
  have hωC : (ω : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hω
  have harg : -Complex.I * (ω : ℂ) * ((Real.pi / (2 * ω) : ℝ) : ℂ) =
      -((Real.pi : ℂ) / 2 * Complex.I) := by
    push_cast
    field_simp [hωC]
  rw [harg, Complex.exp_neg, Complex.exp_pi_div_two_mul_I, Complex.inv_I]

/-- A finite-rank tautochrone confining generator `K ∈ gl_(2)(H)` whose
commutator with the polarization `J` is Hilbert–Schmidt. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-tautochronegenerator" (title := "satograssmannian-metaplectictautochrone: TautochroneGenerator")]
structure TautochroneGenerator (P : PolarizedHilbertSpace ℂ H)
    (eP : HilbertBasis ιP ℂ P.HPlus) (eM : HilbertBasis ιM ℂ P.HMinus) where
  op : H →L[ℂ] H
  ω : ℝ
  hω_pos : 0 < ω
  mem_gl2 : op ∈ gl2ResAlg P eP eM

/-- The metaplectic tautochrone propagator `U_taut(t) = exp (-i t K)` stays
inside the restricted loop algebra `gl_(2)(H)` for all evolution times `t`. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-tautochronegenerator-propagator" (title := "satograssmannian-metaplectictautochrone: TautochroneGenerator.propagator")]
noncomputable def TautochroneGenerator.propagator
    {P : PolarizedHilbertSpace ℂ H}
    {eP : HilbertBasis ιP ℂ P.HPlus} {eM : HilbertBasis ιM ℂ P.HMinus}
    (G : TautochroneGenerator P eP eM) (t : ℝ) : H →L[ℂ] H :=
  NormedSpace.exp ((-Complex.I * (t : ℂ)) • G.op)

@[blueprint "the:satograssmannian-metaplectictautochrone-tautochronegenerator-propagator-mem-gl2" (title := "satograssmannian-metaplectictautochrone: TautochroneGenerator.propagator_mem_gl2")]
theorem TautochroneGenerator.propagator_mem_gl2
    {P : PolarizedHilbertSpace ℂ H}
    {eP : HilbertBasis ιP ℂ P.HPlus} {eM : HilbertBasis ιM ℂ P.HMinus}
    (G : TautochroneGenerator P eP eM) (t : ℝ) :
    G.propagator t ∈ gl2ResAlg P eP eM := by
  unfold TautochroneGenerator.propagator
  exact exp_mem_gl2ResAlg P eP eM (Subalgebra.smul_mem (gl2ResAlg P eP eM) G.mem_gl2 _)

/-- **Theorem (Finite-Rank Determinant Invariance Under Tautochrone Focusing):**
Conjugating a finite-rank Grassmannian operator `A : FiniteRankMonoid E` by
an invertible metaplectic focal operator `U : E ≃L[ℂ] E` preserves the
axiom-free `finiteRankDet` on arbitrary infinite-dimensional `E`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-finiterankdet-tautochrone-conj-eq" (title := "satograssmannian-metaplectictautochrone: finiteRankDet_tautochrone_conj_eq")]
theorem finiteRankDet_tautochrone_conj_eq
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℂ E] [CompleteSpace E]
    (U : E ≃L[ℂ] E) (A : FiniteRankMonoid E) :
    finiteRankDet ⟨(U : E →L[ℂ] E) * A.1 * (U.symm : E →L[ℂ] E),
      finiteRankMonoid_conj U A.2⟩ = finiteRankDet A :=
  finiteRankDet_conj U A

end TautochroneOperator

/-! ### Section 2: Quartic Non-Parabolic Semi-Dirac Compensation -/

section QuarticCompensation

/-- First-order perturbed transverse frequency
`ω_eff(E) = ω * (1 + (3/2) * α₄ * m_x*² * E + (3 * lam4 / (m_x*² * ω⁴)) * E)`
combining band non-parabolicity `α₄ p_x⁴` and potential trim `lam4 x⁴`. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-semidiracperturbedfreq" (title := "satograssmannian-metaplectictautochrone: semiDiracPerturbedFreq")]
noncomputable def semiDiracPerturbedFreq (ω m_x α₄ lam4 E : ℝ) : ℝ :=
  ω * (1 + ((3 / 2) * α₄ * m_x ^ 2 + (3 * lam4) / (m_x ^ 2 * ω ^ 4)) * E)

/-- Exact quartic anharmonic trim coefficient `lam4 = -(1/2) * α₄ * m_x*⁴ * ω⁴`
imprinted by the 532 nm LCS strain profile. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-quartictrimcoeff" (title := "satograssmannian-metaplectictautochrone: quarticTrimCoeff")]
noncomputable def quarticTrimCoeff (ω m_x α₄ : ℝ) : ℝ :=
  -(1 / 2) * α₄ * m_x ^ 4 * ω ^ 4

/-- **Theorem (Exact First-Order Semi-Dirac Tautochrone Isochronicity):**
When `lam4 = quarticTrimCoeff ω m_x α₄`, the effective frequency `semiDiracPerturbedFreq`
is independent of soliton energy `E`, locking arrival time to `π / (2 * ω)`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-semidiracperturbedfreq-eq-base-of-quartictrim" (title := "satograssmannian-metaplectictautochrone: semiDiracPerturbedFreq_eq_base_of_quarticTrim")]
theorem semiDiracPerturbedFreq_eq_base_of_quarticTrim
    {ω m_x α₄ : ℝ} (hω : ω ≠ 0) (hm : m_x ≠ 0) (E : ℝ) :
    semiDiracPerturbedFreq ω m_x α₄ (quarticTrimCoeff ω m_x α₄) E = ω := by
  unfold semiDiracPerturbedFreq quarticTrimCoeff
  have hω4 : ω ^ 4 ≠ 0 := pow_ne_zero 4 hω
  have hm2 : m_x ^ 2 ≠ 0 := pow_ne_zero 2 hm
  have hcancel : (3 / 2) * α₄ * m_x ^ 2 +
      (3 * (-(1 / 2) * α₄ * m_x ^ 4 * ω ^ 4)) / (m_x ^ 2 * ω ^ 4) = 0 := by
    field_simp [hm2, hω4]
    ring
  rw [hcancel, zero_mul, add_zero, mul_one]

@[blueprint "the:satograssmannian-metaplectictautochrone-semidirac-tautochrone-arrival-time-invariant" (title := "satograssmannian-metaplectictautochrone: semiDirac_tautochrone_arrival_time_invariant")]
theorem semiDirac_tautochrone_arrival_time_invariant
    {ω m_x α₄ : ℝ} (hω : ω ≠ 0) (hm : m_x ≠ 0) (E₁ E₂ : ℝ) :
    tautochroneArrivalTime (semiDiracPerturbedFreq ω m_x α₄ (quarticTrimCoeff ω m_x α₄) E₁) =
    tautochroneArrivalTime (semiDiracPerturbedFreq ω m_x α₄ (quarticTrimCoeff ω m_x α₄) E₂) := by
  rw [semiDiracPerturbedFreq_eq_base_of_quarticTrim hω hm E₁,
      semiDiracPerturbedFreq_eq_base_of_quarticTrim hω hm E₂]

end QuarticCompensation

/-! ### Section 3: CO₂-Carbonate 5× χ⁽³⁾ XPM Power Compression for ℤ₆ Parafermions -/

section Co2CarbonateZ6Xpm

/-- XPM π-phase interaction length `L_CPHASE(lam, n₂, I) = lam / (2 * n₂ * I)`,
matching `Signals.SolitonBus.co2CarbonateChi3CphaseLength`. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-cphaselength" (title := "satograssmannian-metaplectictautochrone: cphaseLength")]
noncomputable def cphaseLength (lam n₂ I_ctrl : ℝ) : ℝ :=
  lam / (2 * n₂ * I_ctrl)

/-- Optical control intensity/power `I_ctrl(lam, n₂, L, q) = (q * lam) / (6 * n₂ * L)`
required to induce a ℤ₆ parafermion phase shift `Δφ_q = q * π / 3` across
Stage 3 waveguide length `L`. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-z6xpmcontrolpower" (title := "satograssmannian-metaplectictautochrone: z6XpmControlPower")]
noncomputable def z6XpmControlPower (lam n₂ L q : ℝ) : ℝ :=
  (q * lam) / (6 * n₂ * L)

/-- **Theorem (Stage 3 Length Matches `q/3` of a π-CPHASE Interaction Length):**
Operating the tautochrone focal waist at `z6XpmControlPower lam n₂ L q` makes the
Stage 3 length `L` equal to `(q / 3) * cphaseLength lam n₂ I_ctrl`, yielding the
exact ℤ₆ phase shift `q * π / 3`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-z6-phase-length-matches-cphaselength" (title := "satograssmannian-metaplectictautochrone: z6_phase_length_matches_cphaseLength")]
theorem z6_phase_length_matches_cphaseLength
    {lam n₂ L q : ℝ} (hlam : lam ≠ 0) (hn₂ : n₂ ≠ 0) (hL : L ≠ 0) (hq : q ≠ 0) :
    (q / 3) * cphaseLength lam n₂ (z6XpmControlPower lam n₂ L q) = L := by
  unfold cphaseLength z6XpmControlPower
  field_simp [hlam, hn₂, hL, hq]
  norm_num

/-- **Theorem (5× CO₂-Carbonate Optical Control Power Compression):**
Boosting Kerr nonlinearity `n₂ ↦ 5 * n₂` via Direct-Air-Captured CO₂ carbonate
bridges reduces the required ℤ₆ optical control power to exactly `1/5` of the
undoped baseline (80% power reduction). -/
@[blueprint "the:satograssmannian-metaplectictautochrone-z6xpmcontrolpower-co2-carbonate-fivefold" (title := "satograssmannian-metaplectictautochrone: z6XpmControlPower_co2_carbonate_fivefold")]
theorem z6XpmControlPower_co2_carbonate_fivefold
    {lam n₂ L q : ℝ} (hn₂ : n₂ ≠ 0) (hL : L ≠ 0) :
    z6XpmControlPower lam (5 * n₂) L q = (1 / 5) * z6XpmControlPower lam n₂ L q := by
  unfold z6XpmControlPower
  field_simp [hn₂, hL]

/-- Strict power-reduction inequality for any positive wavelength, Kerr index,
Stage 3 length, and non-trivial ℤ₆ charge `q > 0`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-z6xpmcontrolpower-co2-carbonate-lt" (title := "satograssmannian-metaplectictautochrone: z6XpmControlPower_co2_carbonate_lt")]
theorem z6XpmControlPower_co2_carbonate_lt
    {lam n₂ L q : ℝ} (hlam : 0 < lam) (hn₂ : 0 < n₂) (hL : 0 < L) (hq : 0 < q) :
    z6XpmControlPower lam (5 * n₂) L q < z6XpmControlPower lam n₂ L q := by
  rw [z6XpmControlPower_co2_carbonate_fivefold (ne_of_gt hn₂) (ne_of_gt hL)]
  have hpos : 0 < z6XpmControlPower lam n₂ L q := by
    unfold z6XpmControlPower
    positivity
  linarith

/-- Definitional equality bridging `MetaplecticTautochrone.cphaseLength` directly
to `Signals.SolitonBus.co2CarbonateChi3CphaseLength`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-cphaselength-eq-co2carbonatechi3cphaselength" (title := "satograssmannian-metaplectictautochrone: cphaseLength_eq_co2CarbonateChi3CphaseLength")]
theorem cphaseLength_eq_co2CarbonateChi3CphaseLength (lam n₂ I_ctrl : ℝ) :
    cphaseLength lam n₂ I_ctrl =
      Signals.SolitonBus.co2CarbonateChi3CphaseLength lam n₂ I_ctrl := by
  unfold cphaseLength Signals.SolitonBus.co2CarbonateChi3CphaseLength
  rfl

/-- Direct Stage 3 bridge: operating at `z6XpmControlPower lam (5 * n₂) L q` in
the CO₂-carbonate core matches `(q / 3)` of `co2CarbonateChi3CphaseLength`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-z6-phase-length-matches-solitonbus-co2carbonate" (title := "satograssmannian-metaplectictautochrone: z6_phase_length_matches_solitonBus_co2Carbonate")]
theorem z6_phase_length_matches_solitonBus_co2Carbonate
    {lam n₂ L q : ℝ} (hlam : lam ≠ 0) (hn₂ : n₂ ≠ 0) (hL : L ≠ 0) (hq : q ≠ 0) :
    (q / 3) * Signals.SolitonBus.co2CarbonateChi3CphaseLength lam (5 * n₂)
      (z6XpmControlPower lam (5 * n₂) L q) = L := by
  rw [← cphaseLength_eq_co2CarbonateChi3CphaseLength]
  exact z6_phase_length_matches_cphaseLength hlam (mul_ne_zero (by norm_num) hn₂) hL hq

end Co2CarbonateZ6Xpm

/-! ### Section 4: Second-Order Quartic Residual Jitter vs. 32.9 ps CdGM Mini-Gap -/

section CdgmJitterBound

/-- Second-order residual arrival-time jitter after first-order quartic
anharmonic compensation:
`δT_res(ω, m_x, α₄, ΔE) = (9 * π / (8 * ω)) * (α₄ * m_x² * ΔE)²`. -/
@[blueprint "def:satograssmannian-metaplectictautochrone-secondorderquarticresidualjitter" (title := "satograssmannian-metaplectictautochrone: secondOrderQuarticResidualJitter")]
noncomputable def secondOrderQuarticResidualJitter (ω m_x α₄ ΔE : ℝ) : ℝ :=
  (9 * Real.pi / (8 * ω)) * (α₄ * m_x ^ 2 * ΔE) ^ 2

/-- Caroli–de Gennes–Matricon (`CdGM`) vortex mini-gap coherence time
`τ_CdGM = ħ / ω₀` (≈ 32.91 ps for `ω₀ = 20 μeV` in etch-free RTG). -/
@[blueprint "def:satograssmannian-metaplectictautochrone-cdgmcoherencetime" (title := "satograssmannian-metaplectictautochrone: cdgmCoherenceTime")]
noncomputable def cdgmCoherenceTime (hbar ω₀ : ℝ) : ℝ :=
  hbar / ω₀

@[blueprint "the:satograssmannian-metaplectictautochrone-secondorderquarticresidualjitter-nonneg" (title := "satograssmannian-metaplectictautochrone: secondOrderQuarticResidualJitter_nonneg")]
theorem secondOrderQuarticResidualJitter_nonneg
    {ω m_x α₄ ΔE : ℝ} (hω : 0 < ω) :
    0 ≤ secondOrderQuarticResidualJitter ω m_x α₄ ΔE := by
  unfold secondOrderQuarticResidualJitter
  have hpi : 0 ≤ Real.pi := le_of_lt Real.pi_pos
  positivity

/-- **Theorem (Symbolic CdGM Coherence Bound):**
Whenever the squared dimensionless quartic perturbation satisfies
`(α₄ * m_x² * ΔE)² < (8 * ω * ħ) / (9 * π * ω₀)`, the second-order residual
arrival-time jitter stays strictly below the CdGM coherence time `ħ / ω₀`. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-secondorderquarticresidualjitter-lt-cdgmcoherencetime" (title := "satograssmannian-metaplectictautochrone: secondOrderQuarticResidualJitter_lt_cdgmCoherenceTime")]
theorem secondOrderQuarticResidualJitter_lt_cdgmCoherenceTime
    {ω m_x α₄ ΔE hbar ω₀ : ℝ}
    (hω : 0 < ω) (hω₀ : 0 < ω₀)
    (hbound : (α₄ * m_x ^ 2 * ΔE) ^ 2 < (8 * ω * hbar) / (9 * Real.pi * ω₀)) :
    secondOrderQuarticResidualJitter ω m_x α₄ ΔE < cdgmCoherenceTime hbar ω₀ := by
  unfold secondOrderQuarticResidualJitter cdgmCoherenceTime
  have hpi : 0 < Real.pi := Real.pi_pos
  have hpos : 0 < 9 * Real.pi / (8 * ω) := by positivity
  calc
    (9 * Real.pi / (8 * ω)) * (α₄ * m_x ^ 2 * ΔE) ^ 2
        < (9 * Real.pi / (8 * ω)) * ((8 * ω * hbar) / (9 * Real.pi * ω₀)) :=
      mul_lt_mul_of_pos_left hbound hpos
    _ = hbar / ω₀ := by
      field_simp [ne_of_gt hω, ne_of_gt hω₀, ne_of_gt hpi]

/-- **Theorem (Stage 3 Semi-Dirac Concrete Bound: `δT_res < 15 fs` and `2000 × δT_res < 32.9 ps < τ_CdGM`):**
For Stage 3 focal transit (`ω ≥ 3.6 × 10¹² rad/s`, corresponding to `y_f = 85 μm`
in `n₀ = 1.5` vitrimer) and dimensionless quartic non-parabolicity
`|α₄ * m_x² * ΔE| ≤ 0.1`, the residual jitter is strictly below `15 fs` and
preserves a `> 2000×` safety margin beneath the `32.9 ps` (`ω₀ = 20 μeV`)
CdGM vortex mini-gap coherence time. -/
@[blueprint "the:satograssmannian-metaplectictautochrone-stage3-semidirac-residual-jitter-lt-cdgm-minigap" (title := "satograssmannian-metaplectictautochrone: stage3_semiDirac_residual_jitter_lt_cdgm_minigap")]
theorem stage3_semiDirac_residual_jitter_lt_cdgm_minigap
    {ω m_x α₄ ΔE : ℝ}
    (hω : (3.6e12 : ℝ) ≤ ω)
    (hε : |α₄ * m_x ^ 2 * ΔE| ≤ (1 / 10 : ℝ)) :
    secondOrderQuarticResidualJitter ω m_x α₄ ΔE < 15e-15 ∧
    2000 * secondOrderQuarticResidualJitter ω m_x α₄ ΔE < 32.9e-12 ∧
    32.9e-12 < cdgmCoherenceTime 6.582e-16 20e-6 ∧
    secondOrderQuarticResidualJitter ω m_x α₄ ΔE < cdgmCoherenceTime 6.582e-16 20e-6 := by
  have hω_pos : 0 < ω := by linarith
  have hε_sq : (α₄ * m_x ^ 2 * ΔE) ^ 2 ≤ (1 / 100 : ℝ) := by
    have hsq : (α₄ * m_x ^ 2 * ΔE) ^ 2 = |α₄ * m_x ^ 2 * ΔE| ^ 2 := (sq_abs _).symm
    rw [hsq]
    nlinarith [abs_nonneg (α₄ * m_x ^ 2 * ΔE)]
  have hcoef1 : 9 * Real.pi / (8 * ω) < (9 * 4 : ℝ) / (8 * ω) := by
    apply div_lt_div_of_pos_right _ (by positivity)
    linarith [Real.pi_lt_four]
  have hcoef2 : (9 * 4 : ℝ) / (8 * ω) ≤ (9 * 4 : ℝ) / (8 * 3.6e12) := by
    apply div_le_div_of_nonneg_left (by norm_num) (by norm_num) (by linarith)
  have hcoef : 9 * Real.pi / (8 * ω) < 1.25e-12 := by
    have hval : (9 * 4 : ℝ) / (8 * 3.6e12) = 1.25e-12 := by norm_num
    linarith
  have hjitter_lt_15fs : secondOrderQuarticResidualJitter ω m_x α₄ ΔE < 15e-15 := by
    unfold secondOrderQuarticResidualJitter
    have hpos : 0 < 9 * Real.pi / (8 * ω) := by
      have hpi : 0 < Real.pi := Real.pi_pos
      positivity
    have hmul : (9 * Real.pi / (8 * ω)) * (α₄ * m_x ^ 2 * ΔE) ^ 2 ≤
        (9 * Real.pi / (8 * ω)) * (1 / 100 : ℝ) :=
      mul_le_mul_of_nonneg_left hε_sq (le_of_lt hpos)
    linarith
  have hcdgm_gt : (32.9e-12 : ℝ) < cdgmCoherenceTime 6.582e-16 20e-6 := by
    unfold cdgmCoherenceTime
    norm_num
  refine ⟨hjitter_lt_15fs, ?_, hcdgm_gt, ?_⟩
  · linarith
  · linarith

end CdgmJitterBound

end Signals.SatoGrassmannian.MetaplecticTautochrone
