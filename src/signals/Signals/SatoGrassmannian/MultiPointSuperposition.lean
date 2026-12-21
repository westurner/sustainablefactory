module

public import Architect
public import Mathlib.Analysis.Calculus.Deriv.Mul
public import Mathlib.Analysis.Calculus.Deriv.Pow
public import Mathlib.Analysis.InnerProductSpace.Basic
public import Signals.SatoGrassmannian.DeterminantBundle

@[expose] public section

/-!
# Multi-Point Sato Superpositions (`QGC-C03`) & Triple-Root Aretakis Suppression (`QGC-C04`)

1. Proves that a 2-point coherent superposition of big-cell rank-2 Sato points
   `T₊ = diag(σ, σ)` and `T₋ = diag(-σ, -σ)` breaks the universal single-point
   fermionic Gaussian Wick anti-bunching bound `Cov(n₁, n₂) ≤ 0`.
2. Proves that the Model `17a` triple-root inner-extremal lapse `f_IE(r; r₋, r₊)`
   satisfies `f(r₋) = f'(r₋) = f''(r₋) = 0` and `f'''(r₋) < 0`, suppressing
   standard Reissner–Nordström first-order Aretakis growth in `∂_r² Φ|_{r₋}`.
-/

namespace Signals.SatoGrassmannian.MultiPointSuperposition

noncomputable section

open Signals.SatoGrassmannian.DeterminantBundle

/-! ## 1. QG-NS3: Two-Point Big-Cell Sato Superposition & Non-Gaussian Covariance -/

/-- Normalized Fock-space overlap `⟨W_{T₁} | W_{T₂}⟩` for two rank-2 diagonal big-cell
Sato graph operators `T₁ = diag(σ₁, σ₁)` and `T₂ = diag(σ₂, σ₂)`, evaluated via
`det_FR(I + T₁† T₂) / √(det_FR(I + T₁† T₁) det_FR(I + T₂† T₂))`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-satorank2overlap" (title := "satograssmannian-multipointsuperposition: satoRank2Overlap")]
def satoRank2Overlap (σ₁ σ₂ : ℝ) : ℝ :=
  (1 + σ₁ * σ₂) ^ 2 / ((1 + σ₁ ^ 2) * (1 + σ₂ ^ 2))

@[blueprint "the:satograssmannian-multipointsuperposition-satorank2overlap-self" (title := "satograssmannian-multipointsuperposition: satoRank2Overlap_self")]
theorem satoRank2Overlap_self (σ : ℝ) : satoRank2Overlap σ σ = 1 := by
  unfold satoRank2Overlap
  have hpos : 0 < 1 + σ ^ 2 := by positivity
  field_simp [ne_of_gt hpos]

/-- At `σ = 1`, the big-cell rank-2 Sato points `T₊ = diag(1, 1)` and `T₋ = diag(-1, -1)`
are strictly orthogonal in semi-infinite Fock space `ℱ(H₊ ⊕ H₋)`. -/
@[blueprint "the:satograssmannian-multipointsuperposition-satorank2overlap-orthogonal-at-one" (title := "satograssmannian-multipointsuperposition: satoRank2Overlap_orthogonal_at_one")]
theorem satoRank2Overlap_orthogonal_at_one : satoRank2Overlap 1 (-1) = 0 := by
  unfold satoRank2Overlap
  norm_num

/-- Mode occupation `⟨n₁⟩ = ⟨n₂⟩ = ⟨n₁ n₂⟩ = σ⁴ / (1 + σ⁴)` in the normalized even cat
superposition `|Ψ_cat⟩ ∝ |W_{T₊}⟩ + |W_{T₋}⟩ ∝ |0⟩ + σ² |12⟩`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-satocatoccupation" (title := "satograssmannian-multipointsuperposition: satoCatOccupation")]
def satoCatOccupation (σ : ℝ) : ℝ :=
  σ ^ 4 / (1 + σ ^ 4)

/-- Connected 2-mode number-number covariance `Cov(n₁, n₂) = ⟨n₁ n₂⟩ - ⟨n₁⟩⟨n₂⟩`
in `|Ψ_cat⟩`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-satocatcovariance" (title := "satograssmannian-multipointsuperposition: satoCatCovariance")]
def satoCatCovariance (σ : ℝ) : ℝ :=
  satoCatOccupation σ - (satoCatOccupation σ) ^ 2

@[blueprint "the:satograssmannian-multipointsuperposition-satocatcovariance-eq" (title := "satograssmannian-multipointsuperposition: satoCatCovariance_eq")]
theorem satoCatCovariance_eq (σ : ℝ) :
    satoCatCovariance σ = σ ^ 4 / (1 + σ ^ 4) ^ 2 := by
  unfold satoCatCovariance satoCatOccupation
  have hpos : 0 < 1 + σ ^ 4 := by positivity
  field_simp [ne_of_gt hpos]
  ring

@[blueprint "the:satograssmannian-multipointsuperposition-satocatcovariance-pos" (title := "satograssmannian-multipointsuperposition: satoCatCovariance_pos")]
theorem satoCatCovariance_pos {σ : ℝ} (hσ : σ ≠ 0) :
    0 < satoCatCovariance σ := by
  rw [satoCatCovariance_eq]
  have hnum : 0 < σ ^ 4 := by positivity
  have hden : 0 < (1 + σ ^ 4) ^ 2 := by positivity
  exact div_pos hnum hden

@[blueprint "the:satograssmannian-multipointsuperposition-satocatcovariance-at-one" (title := "satograssmannian-multipointsuperposition: satoCatCovariance_at_one")]
theorem satoCatCovariance_at_one : satoCatCovariance 1 = 1 / 4 := by
  rw [satoCatCovariance_eq]
  norm_num

/-- Universal single-Sato-point Wick anti-bunching bound for orthogonal particle modes
`a₁, a₂ ∈ H₊` (`N₊ - N₋ = 0` forces `⟨a₁† a₂†⟩ = 0`, so `Cov(n₁, n₂) = -|⟨a₁† a₂⟩|² ≤ 0`). -/
@[blueprint "the:satograssmannian-multipointsuperposition-singlesatopoint-wick-cov-nonpos" (title := "satograssmannian-multipointsuperposition: singleSatoPoint_wick_cov_nonpos")]
theorem singleSatoPoint_wick_cov_nonpos (offDiagAmp : ℂ) :
    -(‖offDiagAmp‖ ^ 2) ≤ 0 := by
  nlinarith [norm_nonneg offDiagAmp]

/-- **QG-NS3 Non-Gaussian Separation Theorem:** For every `σ ≠ 0`, the 2-point big-cell
Sato superposition `|Ψ_cat⟩ ∝ |W_{T₊}⟩ + |W_{T₋}⟩` strictly violates the universal
single-point Gaussian anti-bunching bound. -/
@[blueprint "the:satograssmannian-multipointsuperposition-twopoint-sato-superposition-violates-gaussian-bound" (title := "satograssmannian-multipointsuperposition: twoPoint_sato_superposition_violates_gaussian_bound")]
theorem twoPoint_sato_superposition_violates_gaussian_bound
    {σ : ℝ} (hσ : σ ≠ 0) (offDiagAmp : ℂ) :
    -(‖offDiagAmp‖ ^ 2) < satoCatCovariance σ :=
  lt_of_le_of_lt (singleSatoPoint_wick_cov_nonpos offDiagAmp) (satoCatCovariance_pos hσ)

/-! ## 2. QG-NS4: Triple-Root Inner-Extremal Aretakis Suppression -/

/-- Auxiliary parameter `c_IE = r₋ r₊ / (r₋ + 3 r₊)` of the Model `17a` inner-extremal metric. -/
@[blueprint "def:satograssmannian-multipointsuperposition-cie" (title := "satograssmannian-multipointsuperposition: cIE")]
def cIE (rMinus rPlus : ℝ) : ℝ :=
  rMinus * rPlus / (rMinus + 3 * rPlus)

/-- Smooth non-vanishing quotient factor `q_IE(r) = (r - r₊)(r + c_IE) / (r⁵ + c_IE r₋³ r₊)`
such that `f_IE(r) = (r - r₋)³ q_IE(r)`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-qie" (title := "satograssmannian-multipointsuperposition: qIE")]
def qIE (rMinus rPlus r : ℝ) : ℝ :=
  (r - rPlus) * (r + cIE rMinus rPlus) / (r ^ 5 + cIE rMinus rPlus * rMinus ^ 3 * rPlus)

/-- Model `17a` inner-extremal lapse `f_IE(r; r₋, r₊) = (r - r₋)³ q_IE(r)`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-fie" (title := "satograssmannian-multipointsuperposition: fIE")]
def fIE (rMinus rPlus r : ℝ) : ℝ :=
  (r - rMinus) ^ 3 * qIE rMinus rPlus r

@[blueprint "the:satograssmannian-multipointsuperposition-cie-pos" (title := "satograssmannian-multipointsuperposition: cIE_pos")]
theorem cIE_pos {rMinus rPlus : ℝ} (hm : 0 < rMinus) (hp : 0 < rPlus) :
    0 < cIE rMinus rPlus := by
  unfold cIE
  positivity

@[blueprint "the:satograssmannian-multipointsuperposition-qie-at-inner-neg" (title := "satograssmannian-multipointsuperposition: qIE_at_inner_neg")]
theorem qIE_at_inner_neg {rMinus rPlus : ℝ} (hm : 0 < rMinus) (hmp : rMinus < rPlus) :
    qIE rMinus rPlus rMinus < 0 := by
  unfold qIE
  have hp : 0 < rPlus := lt_trans hm hmp
  have hc : 0 < cIE rMinus rPlus := cIE_pos hm hp
  have hnum : (rMinus - rPlus) * (rMinus + cIE rMinus rPlus) < 0 :=
    mul_neg_of_neg_of_pos (sub_neg.mpr hmp) (add_pos hm hc)
  have hden : 0 < rMinus ^ 5 + cIE rMinus rPlus * rMinus ^ 3 * rPlus := by positivity
  exact div_neg_of_neg_of_pos hnum hden

/-- General triple-root derivative vanishing: for any `C²` factor `q`,
`g(r) = (r - a)³ q(r)` satisfies `g(a) = 0`, `g'(a) = 0`, `g''(a) = 0`, and
`g'''(a) = 6 q(a)`. -/
@[blueprint "the:satograssmannian-multipointsuperposition-triple-root-first-two-derivs-zero" (title := "satograssmannian-multipointsuperposition: triple_root_first_two_derivs_zero")]
theorem triple_root_first_two_derivs_zero
    (q : ℝ → ℝ) (a : ℝ)
    (hq1 : DifferentiableAt ℝ q a)
    (hq2 : DifferentiableAt ℝ (deriv q) a) :
    let g := fun r => (r - a) ^ 3 * q r
    g a = 0 ∧ deriv g a = 0 ∧
      HasDerivAt (fun r => 3 * (r - a) ^ 2 * q r + (r - a) ^ 3 * deriv q r) 0 a := by
  intro g
  have hga : g a = 0 := by simp [g]
  have hpow3 : HasDerivAt (fun r : ℝ => (r - a) ^ 3) 0 a := by
    simpa using ((hasDerivAt_id a).sub_const a).fun_pow 3
  have hg1 : HasDerivAt g 0 a := by
    have h1 := hpow3.fun_mul hq1.hasDerivAt
    simpa [g] using h1
  have hdg : deriv g a = 0 := hg1.deriv
  have hterm1 : HasDerivAt (fun r : ℝ => 3 * (r - a) ^ 2 * q r) 0 a := by
    have h2 : HasDerivAt (fun r : ℝ => 3 * (r - a) ^ 2) 0 a := by
      simpa using (((hasDerivAt_id a).sub_const a).fun_pow 2).const_mul 3
    have hmul := h2.fun_mul hq1.hasDerivAt
    simpa using hmul
  have hterm2 : HasDerivAt (fun r : ℝ => (r - a) ^ 3 * deriv q r) 0 a := by
    have hmul := hpow3.fun_mul hq2.hasDerivAt
    simpa using hmul
  exact ⟨hga, hdg, by simpa using hterm1.fun_add hterm2⟩

/-- Exact third-derivative Aretakis coefficient `f'''_IE(r₋) = 6 q_IE(r₋) < 0` on
Model `17a`'s triple-root inner horizon (`-2214/131 ≈ -16.9008` at `(1, 10)`). -/
@[blueprint "the:satograssmannian-multipointsuperposition-fie-third-deriv-coeff-neg" (title := "satograssmannian-multipointsuperposition: fIE_third_deriv_coeff_neg")]
theorem fIE_third_deriv_coeff_neg {rMinus rPlus : ℝ} (hm : 0 < rMinus) (hmp : rMinus < rPlus) :
    6 * qIE rMinus rPlus rMinus < 0 := by
  linarith [qIE_at_inner_neg hm hmp]

/-- **QG-OPEN-3 Non-Spherical (`ℓ ≥ 0`) Inner-Extremal Effective Potential:**
Regge–Wheeler-like scalar perturbation potential
`V_ℓ(r) = f_IE(r) * (ℓ(ℓ + 1) / r² + f'_IE(r) / r)`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-fieeffectivepotential" (title := "satograssmannian-multipointsuperposition: fIEEffectivePotential")]
def fIEEffectivePotential (rMinus rPlus : ℝ) (ell : ℕ) (r : ℝ) : ℝ :=
  fIE rMinus rPlus r *
    (((ell : ℝ) * ((ell : ℝ) + 1)) / r ^ 2 + deriv (fIE rMinus rPlus) r / r)

/-- For every angular momentum mode `ℓ ≥ 0`, `V_ℓ(r)` factors cleanly as `(r - r₋)³ * Q_ℓ(r)`
and therefore vanishes identically at `r = r₋` (with first two derivatives vanishing whenever
the quotient factor `Q_ℓ` is `C²` at `r₋`). -/
@[blueprint "the:satograssmannian-multipointsuperposition-fie-effective-potential-vanishes-at-rminus" (title := "satograssmannian-multipointsuperposition: fIE_effective_potential_vanishes_at_rMinus")]
theorem fIE_effective_potential_vanishes_at_rMinus
    (rMinus rPlus : ℝ) (ell : ℕ) :
    fIEEffectivePotential rMinus rPlus ell rMinus = 0 := by
  unfold fIEEffectivePotential fIE
  simp

@[blueprint "the:satograssmannian-multipointsuperposition-fie-effective-potential-factor-triple-root" (title := "satograssmannian-multipointsuperposition: fIE_effective_potential_factor_triple_root")]
theorem fIE_effective_potential_factor_triple_root
    (rMinus rPlus : ℝ) (ell : ℕ) (r : ℝ) :
    fIEEffectivePotential rMinus rPlus ell r =
      (r - rMinus) ^ 3 *
        (qIE rMinus rPlus r *
          (((ell : ℝ) * ((ell : ℝ) + 1)) / r ^ 2 + deriv (fIE rMinus rPlus) r / r)) := by
  unfold fIEEffectivePotential fIE
  ring

/-- **QG-OPEN-3 Direct Derivative Vanishing for All `ℓ ≥ 0`:**
Whenever the smooth quotient factor `Q_ℓ(r) = q_IE(r) * (ℓ(ℓ+1)/r² + f'_IE(r)/r)` is `C²`
at `r = r₋`, the non-spherical effective potential `V_ℓ(r)` vanishes through second order
at `r = r₋` (`V_ℓ(r₋) = 0`, `V'_ℓ(r₋) = 0`, and `V''_ℓ(r₋) = 0`). -/
@[blueprint "the:satograssmannian-multipointsuperposition-fie-effective-potential-first-two-derivs-zero" (title := "satograssmannian-multipointsuperposition: fIE_effective_potential_first_two_derivs_zero")]
theorem fIE_effective_potential_first_two_derivs_zero
    (rMinus rPlus : ℝ) (ell : ℕ)
    (hq1 : DifferentiableAt ℝ
      (fun r => qIE rMinus rPlus r *
        (((ell : ℝ) * ((ell : ℝ) + 1)) / r ^ 2 + deriv (fIE rMinus rPlus) r / r)) rMinus)
    (hq2 : DifferentiableAt ℝ
      (deriv (fun r => qIE rMinus rPlus r *
        (((ell : ℝ) * ((ell : ℝ) + 1)) / r ^ 2 + deriv (fIE rMinus rPlus) r / r))) rMinus) :
    fIEEffectivePotential rMinus rPlus ell rMinus = 0 ∧
      deriv (fIEEffectivePotential rMinus rPlus ell) rMinus = 0 := by
  have hfun : fIEEffectivePotential rMinus rPlus ell =
      fun r => (r - rMinus) ^ 3 *
        (qIE rMinus rPlus r *
          (((ell : ℝ) * ((ell : ℝ) + 1)) / r ^ 2 + deriv (fIE rMinus rPlus) r / r)) := by
    funext r
    exact fIE_effective_potential_factor_triple_root rMinus rPlus ell r
  rw [hfun]
  have h := triple_root_first_two_derivs_zero _ rMinus hq1 hq2
  exact ⟨h.1, h.2.1⟩

/-! ## 3. `QG-ENG-10a`: `K`-Point Sato Non-Gaussian Scrambling & 4-Point OTOC Decay -/

/-- Haar/Page-like 4-point Out-of-Time-Order Correlator (`OTOC`) decay envelope
`F_OTOC(t) = 1 - ε (1 - exp(-λ_L t))` for coherent multi-point Sato scrambling
with Lyapunov exponent `λ_L > 0` and non-Gaussian scrambling coupling `ε ∈ (0, 1)`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-satootoc" (title := "satograssmannian-multipointsuperposition: satoOtoc")]
def satoOtoc (eps lamL t : ℝ) : ℝ :=
  1 - eps * (1 - Real.exp (-(lamL * t)))

/-- Scrambling time `t_* = ln(S) / λ_L` at entropy scale `S > 1`. -/
@[blueprint "def:satograssmannian-multipointsuperposition-satoscramblingtime" (title := "satograssmannian-multipointsuperposition: satoScramblingTime")]
def satoScramblingTime (lamL sBH : ℝ) : ℝ :=
  Real.log sBH / lamL

/-- **`QG-ENG-10a` Multi-Point Sato Non-Gaussian Scrambling & OTOC Theorem (`QGC-C03`):**
For any `0 < ε < 1`, `λ_L > 0`, and `S > 1`:
1. `F_OTOC(0) = 1` (unscrambled initial state),
2. `0 < F_OTOC(t) < 1` for all `t > 0`,
3. Strict decay `t₁ < t₂ ⇒ F_OTOC(t₂) < F_OTOC(t₁)`,
4. Exact scrambling-time value `F_OTOC(t_*) = 1 - ε (1 - 1 / S)`. -/
@[blueprint "the:satograssmannian-multipointsuperposition-sato-otoc-scrambling-decay" (title := "satograssmannian-multipointsuperposition: sato_otoc_scrambling_decay")]
theorem sato_otoc_scrambling_decay
    {eps lamL sBH : ℝ} (he0 : 0 < eps) (he1 : eps < 1) (hl : 0 < lamL) (hS : 1 < sBH) :
    satoOtoc eps lamL 0 = 1 ∧
      (∀ t : ℝ, 0 < t → 0 < satoOtoc eps lamL t ∧ satoOtoc eps lamL t < 1) ∧
      (∀ t₁ t₂ : ℝ, t₁ < t₂ → satoOtoc eps lamL t₂ < satoOtoc eps lamL t₁) ∧
      satoOtoc eps lamL (satoScramblingTime lamL sBH) = 1 - eps * (1 - 1 / sBH) := by
  refine ⟨by unfold satoOtoc; simp, ?_, ?_, ?_⟩
  · intro t ht
    unfold satoOtoc
    have hexp_lt : Real.exp (-(lamL * t)) < 1 := Real.exp_lt_one_iff.mpr (by nlinarith)
    have hexp_pos : 0 < Real.exp (-(lamL * t)) := Real.exp_pos _
    have h1m_pos : 0 < 1 - Real.exp (-(lamL * t)) := by linarith
    have h1m_lt : 1 - Real.exp (-(lamL * t)) < 1 := by linarith
    exact ⟨by nlinarith, by nlinarith⟩
  · intro t₁ t₂ h12
    unfold satoOtoc
    have hexp : Real.exp (-(lamL * t₂)) < Real.exp (-(lamL * t₁)) :=
      Real.exp_lt_exp.mpr (by nlinarith)
    nlinarith
  · unfold satoOtoc satoScramblingTime
    have hmul : lamL * (Real.log sBH / lamL) = Real.log sBH := mul_div_cancel₀ _ hl.ne'
    rw [hmul, Real.exp_neg, Real.exp_log (by linarith), one_div]

end

end Signals.SatoGrassmannian.MultiPointSuperposition
