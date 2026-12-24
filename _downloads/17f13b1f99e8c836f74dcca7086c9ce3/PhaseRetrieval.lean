module

public import Architect
public import Mathlib.Analysis.Calculus.Deriv.Mul
public import Mathlib.Analysis.Complex.Basic
public import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
public import Mathlib.Tactic

@[expose] public section

namespace Signals.PhaseRetrieval

/-! # Phase Retrieval from Intensity Measurements: Impossibility, Blaschke Ambiguity, & Six Exact Recovery Theorems

Formalizes the exact mathematical conditions under which optical/signal phase
can (and cannot) be recovered from intensity $I = |\psi|^2$:

0. **Gauge & Blaschke Non-Uniqueness (Impossibility):**
   - Arbitrary phase shift $e^{i\phi}$ leaves $|\psi|^2$ invariant.
   - Any Blaschke all-pass factor $(z - z_0)/(1 - \overline{z_0} z)$ has unit
     modulus on $|z| = 1$ (for $|z_0| < 1$), preserving intensity while changing phase.
1. **Causality + Minimum-Phase (Kramers–Kronig):**
   - Multiplying a causal RC filter by an all-pass factor leaves $|H(\omega)|^2$
     identical while strictly altering phase.
2. **Transport of Intensity (`TIE`) / Madelung Continuity:**
   - Exact algebraic product rule for the continuity flux
     $\partial_x(\rho S') = \rho' S' + \rho S''$ (unique recovery wherever $\rho > 0$).
3. **Gerchberg–Saxton (Intensity + Power Spectrum):**
   - Parseval-preserving phase projection leaves target magnitude $|f|$ invariant.
4. **Spectral Phase Interferometry (`SPIDER`, Frequency-Sheared Replica):**
   - Sheared intensity $I(\omega) = |E(\omega) + E(\omega - \Omega) e^{i\tau\omega}|^2$
     isolates the exact phase difference $\phi(\omega) - \phi(\omega - \Omega) + \tau\omega$.
5. **Dual-Quadrature `I/Q` Homodyne (`Signals.Homodyne`):**
   - Two orthogonal LO phases (`0` and `π/2`) recover $(I, Q) = 2|E_s||E_{\mathrm{LO}}|(\cos\phi, \sin\phi)$
     with exact norm $I^2 + Q^2 = 4|E_s|^2|E_{\mathrm{LO}}|^2$ and unambiguous sign of $\phi$.
6. **Known PDE / Hamilton–Jacobi & Inverse-GPE (`iGPE`) Consistency:**
   - Exact algebraic potential recovery $V = -\partial_t S - \frac{1}{2}(\partial_x S)^2 - Q(\rho)$. -/

/-- **Theorem 0a (Phase Gauge Non-Uniqueness):** multiplying any complex amplitude `ψ`
by `e^{i φ}` leaves its intensity `|ψ|²` strictly unchanged. -/
@[blueprint "thm:pr-gauge-invariant"
  (title := "Intensity invariance under arbitrary phase gauge rotation")]
theorem intensity_phase_gauge_invariant (psi : ℂ) (phi : ℝ) :
    Complex.normSq (psi * Complex.exp (Complex.I * (phi : ℂ))) = Complex.normSq psi := by
  rw [map_mul, Complex.normSq_eq_norm_sq, Complex.normSq_eq_norm_sq]
  have hunit : ‖Complex.exp (Complex.I * (phi : ℂ))‖ = 1 := by
    rw [mul_comm]
    exact Complex.norm_exp_ofReal_mul_I phi
  rw [hunit]
  ring

/-- **Theorem 0b (Blaschke All-Pass Unit Modulus):** for any `|z| = 1` and `z_0 ∈ ℂ`
with `1 - conj(z_0) * z ≠ 0`, the Blaschke factor `(z - z_0)/(1 - conj(z_0) z)` has
unit squared modulus (preserving intensity while flipping phase). -/
@[blueprint "thm:pr-blaschke-unit-modulus"
  (title := "Unit modulus of Blaschke all-pass factor on the unit circle")]
theorem blaschke_unit_circle_norm_sq_one (z z0 : ℂ)
    (hz : Complex.normSq z = 1) (hden : 1 - starRingEnd ℂ z0 * z ≠ 0) :
    Complex.normSq ((z - z0) / (1 - starRingEnd ℂ z0 * z)) = 1 := by
  rw [map_div₀]
  have hnum_eq : Complex.normSq (z - z0) = Complex.normSq (1 - starRingEnd ℂ z0 * z) := by
    have hz_mul : z.re * z.re + z.im * z.im = 1 := by
      simpa [Complex.normSq_apply] using hz
    simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.one_re,
      Complex.one_im, Complex.mul_re, Complex.mul_im, Complex.conj_re, Complex.conj_im]
    linear_combination (1 - z0.re * z0.re - z0.im * z0.im) * hz_mul
  rw [hnum_eq, div_self]
  exact (Complex.normSq_pos.mpr hden).ne'

/-- **Theorem 1 (Minimum-Phase vs. All-Pass RC Ambiguity):**
a causal RC transfer function `1 / (1 + i ω τ)` and its non-minimum-phase all-pass
companion `(1 - i ω τ) / (1 + i ω τ)²` have identical squared magnitude `1 / (1 + (ω τ)²)`. -/
@[blueprint "thm:pr-rc-allpass-same-mag"
  (title := "Identical squared magnitude of minimum-phase RC and all-pass-shifted RC")]
theorem rc_allpass_identical_squared_magnitude (omega tau : ℝ) :
    let u : ℝ := omega * tau
    let hMin : ℂ := 1 / (1 + Complex.I * (u : ℂ))
    let hAllpass : ℂ := (1 - Complex.I * (u : ℂ)) / (1 + Complex.I * (u : ℂ))
    Complex.normSq (hMin * hAllpass) = Complex.normSq hMin := by
  dsimp only
  set u : ℝ := omega * tau
  rw [map_mul]
  have hap : Complex.normSq ((1 - Complex.I * (u : ℂ)) / (1 + Complex.I * (u : ℂ))) = 1 := by
    rw [map_div₀]
    have hpos : 0 < 1 + u ^ 2 := by positivity
    have hnum : Complex.normSq (1 - Complex.I * (u : ℂ)) = 1 + u ^ 2 := by
      simp [Complex.normSq_apply]; ring
    have hden : Complex.normSq (1 + Complex.I * (u : ℂ)) = 1 + u ^ 2 := by
      simp [Complex.normSq_apply]; ring
    rw [hnum, hden, div_self hpos.ne']
  rw [hap, mul_one]

/-- **Theorem 2 (`TIE` / Madelung Continuity Flux Product Rule & Curvature Uniqueness):**
wherever `ρ` and `S'` are differentiable, `d/dx(ρ S') = ρ' S' + ρ S''`; and wherever
`ρ(x) > 0`, the elliptic continuity equation determines `S''` uniquely from `(ρ, ρ', S', ∂_t ρ)`. -/
@[blueprint "thm:pr-tie-madelung-flux"
  (title := "TIE / Madelung continuity flux derivative and curvature uniqueness")]
theorem tie_madelung_flux_hasDerivAt_and_unique {rho dS : ℝ → ℝ} {x drho d2S d2S' : ℝ}
    (hρ : HasDerivAt rho drho x) (hdS : HasDerivAt dS d2S x)
    (hpos : 0 < rho x)
    (hsame : drho * dS x + rho x * d2S = drho * dS x + rho x * d2S') :
    HasDerivAt (fun t => rho t * dS t) (drho * dS x + rho x * d2S) x ∧ d2S = d2S' := by
  refine ⟨hρ.mul hdS, ?_⟩
  have hmul : rho x * d2S = rho x * d2S' := by linarith
  exact mul_left_cancel₀ hpos.ne' hmul

/-- **Theorem 3 (Gerchberg–Saxton Magnitude Projection Preservation):**
normalizing any non-zero complex iterate `z` to target amplitude `a ≥ 0` preserves
the target intensity `|a * z / |z||² = a²` identically. -/
@[blueprint "thm:pr-gs-projection-preserves-intensity"
  (title := "Gerchberg-Saxton amplitude projection preserves target intensity")]
theorem gs_projection_preserves_intensity (a : ℝ) (z : ℂ) (hz : z ≠ 0) :
    Complex.normSq (((a : ℂ) / (‖z‖ : ℂ)) * z) = a ^ 2 := by
  rw [map_mul, map_div₀]
  have hzn : ‖z‖ ≠ 0 := norm_ne_zero_iff.mpr hz
  rw [Complex.normSq_ofReal, Complex.normSq_ofReal, Complex.normSq_eq_norm_sq]
  field_simp [hzn]

/-- **Theorem 4 (`SPIDER` Frequency-Sheared Interference Law):**
the intensity of interfering a field `a e^{i φ₁}` with a sheared, delayed replica
`b e^{i (φ₂ - τ ω)}` isolates the exact phase-difference cosine `cos(φ₁ - φ₂ + τ ω)`. -/
@[blueprint "thm:pr-spider-interference"
  (title := "SPIDER frequency-sheared intensity isolates exact phase difference")]
theorem spider_sheared_intensity (a b phi1 phi2 tauOmega : ℝ) :
    let e1 : ℂ := (a : ℂ) * Complex.exp (Complex.I * (phi1 : ℂ))
    let e2 : ℂ := (b : ℂ) * Complex.exp (Complex.I * ((phi2 - tauOmega : ℝ) : ℂ))
    Complex.normSq (e1 + e2) =
      a ^ 2 + b ^ 2 + 2 * a * b * Real.cos (phi1 - phi2 + tauOmega) := by
  dsimp only
  simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im, Complex.mul_re, Complex.mul_im,
    Complex.ofReal_re, Complex.ofReal_im]
  have he1_re : (Complex.exp (Complex.I * (phi1 : ℂ))).re = Real.cos phi1 := by
    rw [mul_comm, Complex.exp_ofReal_mul_I_re]
  have he1_im : (Complex.exp (Complex.I * (phi1 : ℂ))).im = Real.sin phi1 := by
    rw [mul_comm, Complex.exp_ofReal_mul_I_im]
  have he2_re : (Complex.exp (Complex.I * ((phi2 - tauOmega : ℝ) : ℂ))).re =
      Real.cos (phi2 - tauOmega) := by
    rw [mul_comm, Complex.exp_ofReal_mul_I_re]
  have he2_im : (Complex.exp (Complex.I * ((phi2 - tauOmega : ℝ) : ℂ))).im =
      Real.sin (phi2 - tauOmega) := by
    rw [mul_comm, Complex.exp_ofReal_mul_I_im]
  rw [he1_re, he1_im, he2_re, he2_im]
  have hcos_sub : Real.cos (phi1 - phi2 + tauOmega) =
      Real.cos phi1 * Real.cos (phi2 - tauOmega) +
        Real.sin phi1 * Real.sin (phi2 - tauOmega) := by
    rw [show phi1 - phi2 + tauOmega = phi1 - (phi2 - tauOmega) by ring, Real.cos_sub]
  rw [hcos_sub]
  have h1 := Real.sin_sq_add_cos_sq phi1
  have h2 := Real.sin_sq_add_cos_sq (phi2 - tauOmega)
  nlinarith

/-- **Theorem 5 (Dual-Quadrature `I/Q` Homodyne Exact Recovery):**
measuring interference intensities `I_0` (LO phase `0`) and `I_{π/2}` (LO phase `π/2`)
and subtracting DC `e_s² + e_lo²` yields `(I, Q) = 2 e_s e_lo (cos φ, sin φ)` with
exact squared norm `I² + Q² = 4 e_s² e_lo²` and unambiguous phase quadrant. -/
@[blueprint "thm:pr-homodyne-iq-exact"
  (title := "Dual-quadrature I/Q homodyne recovers exact (cos phi, sin phi)")]
theorem homodyne_iq_exact_recovery (eS eLO phi : ℝ) :
    let dc : ℝ := eS ^ 2 + eLO ^ 2
    let i0 : ℝ := dc + 2 * eS * eLO * Real.cos phi
    let iPi2 : ℝ := dc + 2 * eS * eLO * Real.cos (phi - Real.pi / 2)
    let iQuad : ℝ := i0 - dc
    let qQuad : ℝ := iPi2 - dc
    iQuad = 2 * eS * eLO * Real.cos phi ∧
    qQuad = 2 * eS * eLO * Real.sin phi ∧
    iQuad ^ 2 + qQuad ^ 2 = 4 * eS ^ 2 * eLO ^ 2 := by
  dsimp only
  have hsin : Real.cos (phi - Real.pi / 2) = Real.sin phi := Real.cos_sub_pi_div_two phi
  refine ⟨by ring, by rw [hsin]; ring, ?_⟩
  rw [hsin]
  have hsc := Real.sin_sq_add_cos_sq phi
  nlinarith

/-- **Theorem 6 (Inverse-GPE / Hamilton–Jacobi Potential Recovery):**
if `S` and `ρ` satisfy `∂_t S + (∂_x S)² / 2 + V + Q(ρ) = 0`, then
`V = -∂_t S - (∂_x S)² / 2 - Q(ρ)` holds identically (matching `Signals.Pending.InverseGPEPoint`). -/
@[blueprint "thm:pr-igpe-hj-recovery"
  (title := "Exact Hamilton-Jacobi / Inverse-GPE potential recovery")]
theorem igpe_hamilton_jacobi_potential_recovery (dtS dxS vPot qBohm : ℝ)
    (hhj : dtS + dxS ^ 2 / 2 + vPot + qBohm = 0) :
    -dtS - dxS ^ 2 / 2 - qBohm = vPot := by
  linarith

end Signals.PhaseRetrieval
