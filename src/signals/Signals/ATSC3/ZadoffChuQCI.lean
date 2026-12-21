module

public import Mathlib.Basic.Complex.Basic
public import Mathlib.Analysis.SpecialFunctions.Complex.Circle
public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Tactic

@[expose] public section

namespace Signals.ATSC3

open Complex Finset

/-- ATSC 3.0 Zadoff–Chu bootstrap root sequence `z_u[n] = exp(-i * π * u * n * (n + 1) / N)`. -/
noncomputable def zadoffChu (N : ℕ) (u : ℕ) (n : Fin N) : ℂ :=
  Complex.exp (-(Complex.I * ((Real.pi * (u : ℝ) * (n.val : ℝ) * ((n.val + 1 : ℕ) : ℝ) / (N : ℝ)) : ℂ)))

/-- Every Zadoff–Chu bootstrap sample has unit modulus (CAZAC constant-amplitude property). -/
theorem zadoffChu_normSq_eq_one (N u : ℕ) (n : Fin N) :
    Complex.normSq (zadoffChu N u n) = 1 := by
  unfold zadoffChu
  set θ : ℝ := -(Real.pi * (u : ℝ) * (n.val : ℝ) * ((n.val + 1 : ℕ) : ℝ) / (N : ℝ))
  have h : -(Complex.I * ((Real.pi * (u : ℝ) * (n.val : ℝ) * ((n.val + 1 : ℕ) : ℝ) / (N : ℝ)) : ℂ))
           = (θ : ℂ) * Complex.I := by
    simp [θ, mul_comm]
  rw [h]
  rw [Complex.normSq_eq_norm_sq, Complex.norm_exp_ofReal_mul_I, one_pow]

/-- Zero-lag autocorrelation of the Zadoff–Chu bootstrap equals the sequence length `N`. -/
theorem zadoffChu_zero_lag_autocorr (N u : ℕ) :
    ∑ n : Fin N, zadoffChu N u n * starRingEnd ℂ (zadoffChu N u n) = (N : ℂ) := by
  have hterm : ∀ n : Fin N, zadoffChu N u n * starRingEnd ℂ (zadoffChu N u n) = 1 := by
    intro n
    rw [Complex.mul_conj, zadoffChu_normSq_eq_one]
    simp
  simp [hterm]

/-- QCI/VRC reliability-gated LLR for ATSC 3.0 Layered Min-Sum LDPC. -/
def qciGatedLLR (w_qci llr_raw : ℝ) : ℝ :=
  w_qci * llr_raw

/--
Sign invariance: for any positive QCI reliability weight `w_qci > 0`,
gating never flips the hard-decision sign of a variable-node LLR.
-/
theorem qciGatedLLR_sign_pos {w_qci llr_raw : ℝ} (hw : 0 < w_qci) :
    0 < qciGatedLLR w_qci llr_raw ↔ 0 < llr_raw := by
  unfold qciGatedLLR
  exact mul_pos_iff_of_pos_left hw

/--
Magnitude contraction: for `w_qci ∈ [0, 1]`, QCI gating strictly bounds
the LLR magnitude by `|llr_raw|`, preventing alias ghosts from dominating check nodes.
-/
theorem qciGatedLLR_abs_le {w_qci llr_raw : ℝ} (hw0 : 0 ≤ w_qci) (hw1 : w_qci ≤ 1) :
    |qciGatedLLR w_qci llr_raw| ≤ |llr_raw| := by
  unfold qciGatedLLR
  rw [abs_mul, abs_of_nonneg hw0]
  exact mul_le_of_le_one_left (abs_nonneg llr_raw) hw1

end Signals.ATSC3
