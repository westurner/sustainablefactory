module

public import Mathlib.Basic.Complex.Basic
public import Mathlib.Data.Matrix.Basic
public import Signals.DFT
public import Signals.SatoGrassmannian

@[expose] public section

namespace Signals.ATSC

open Matrix

/-- Single-pass McWeeny idempotency polynomial: `M(P) = 3P² - 2P³`. -/
def mcWeeny {n : Type*} [Fintype n] [DecidableEq n]
    (P : Matrix n n ℂ) : Matrix n n ℂ :=
  (3 : ℂ) • (P * P) - (2 : ℂ) • (P * P * P)

/-- Exact fixed point: if `P` is already idempotent (`P² = P`), McWeeny leaves `P` invariant. -/
theorem mcWeeny_fixed_of_idempotent {n : Type*} [Fintype n] [DecidableEq n]
    (P : Matrix n n ℂ) (hP : P * P = P) : mcWeeny P = P := by
  unfold mcWeeny
  rw [hP, hP]
  ext i j
  simp only [Matrix.sub_apply, Matrix.smul_apply, smul_eq_mul]
  ring

/-- Scalar eigenvalue contraction near 1 via `Signals.DFT.mcweenyPurificationPoly`:
`mcweenyPurificationPoly (1 - ε) = 1 - 3ε² + 2ε³` (quadratic error). -/
theorem mcWeeny_scalar_near_one (ε : ℝ) :
    Signals.DFT.mcweenyPurificationPoly (1 - ε) = 1 - 3 * ε ^ 2 + 2 * ε ^ 3 := by
  unfold Signals.DFT.mcweenyPurificationPoly
  ring

/-- Scalar eigenvalue contraction near 0 via `Signals.DFT.mcweenyPurificationPoly`:
`mcweenyPurificationPoly ε = ε²(3 - 2ε)` (quadratic suppression). -/
theorem mcWeeny_scalar_near_zero (ε : ℝ) :
    Signals.DFT.mcweenyPurificationPoly ε = ε ^ 2 * (3 - 2 * ε) := by
  unfold Signals.DFT.mcweenyPurificationPoly
  ring

/--
G-SHP-OSID rank-lift projector update:
Given current rank-2 subspace projector `P ∈ M₄(ℂ)` and normalized innovation
direction `u ∈ ℂ⁴`, apply a tangent step `η` and restore idempotency in one pass.
-/
def gshpOsidStep (P : Matrix (Fin 4) (Fin 4) ℂ) (u : Fin 4 → ℂ) (η : ℝ) :
    Matrix (Fin 4) (Fin 4) ℂ :=
  let outer : Matrix (Fin 4) (Fin 4) ℂ := Matrix.of fun i j => u i * starRingEnd ℂ (u j)
  let P_tilde := P + (η : ℂ) • (outer - P * outer - outer * P)
  mcWeeny P_tilde

/--
Segment-rate QCI causal asymmetry score between Hardy-split AKNS spinor
components `z_plus` (`H+`) and `z_minus` (`H-`) at lag `Δ`:
`A_QCI = Σ Im( z_+(t) * conj(z_-(t-Δ)) - z_-(t) * conj(z_+(t-Δ)) )`.
-/
def qciCausalAsymmetry {S : ℕ} (zPlus zMinus : Fin S → ℂ) (zPlusLag zMinusLag : Fin S → ℂ) : ℝ :=
  ∑ t : Fin S,
    ((zPlus t * starRingEnd ℂ (zMinusLag t)).im -
     (zMinus t * starRingEnd ℂ (zPlusLag t)).im)

/--
Antisymmetry under spectral/alias inversion (swapping `H+` and `H-`):
A folded alias image flips the sign of `A_QCI`, enabling LLR reliability gating.
-/
theorem qciCausalAsymmetry_swap_neg {S : ℕ}
    (zPlus zMinus zPlusLag zMinusLag : Fin S → ℂ) :
    qciCausalAsymmetry zMinus zPlus zMinusLag zPlusLag =
      - qciCausalAsymmetry zPlus zMinus zPlusLag zMinusLag := by
  unfold qciCausalAsymmetry
  rw [← Finset.sum_neg_distrib]
  refine Finset.sum_congr rfl fun t _ => ?_
  ring

end Signals.ATSC
