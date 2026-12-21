module

public import Mathlib.Basic.Complex.Basic
public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Tactic
public import Signals.ATSC.KleinQuadric

@[expose] public section

namespace Signals.ATSC

open Finset

/--
2-fold spectral alias folding operator `A : ℂ^(2N) → ℂ^N` modeling single-stick
RTL-SDR capture at `3.2 MS/s` with the R820T2 analog IF filter widened to `6 MHz`.
Each baseband bin `k < N` sums the primary bin `k` and folded Nyquist image `k + N`.
-/
def aliasFold2 (N : ℕ) (X : Fin (2 * N) → ℂ) (k : Fin N) : ℂ :=
  X ⟨k.val, by omega⟩ + X ⟨k.val + N, by omega⟩

/-- Adjoint (zero-stuffed spectral duplication) `A† : ℂ^N → ℂ^(2N)` of `aliasFold2`. -/
def aliasFold2Adjoint (N : ℕ) (Y : Fin N → ℂ) (m : Fin (2 * N)) : ℂ :=
  if h : m.val < N then Y ⟨m.val, h⟩
  else Y ⟨m.val - N, by omega⟩

/-- Linearity of the 2-fold alias folding operator. -/
theorem aliasFold2_add (N : ℕ) (X₁ X₂ : Fin (2 * N) → ℂ) (k : Fin N) :
    aliasFold2 N (fun m => X₁ m + X₂ m) k = aliasFold2 N X₁ k + aliasFold2 N X₂ k := by
  unfold aliasFold2
  ring

/--
Exact Hilbert-space adjointness `⟨A X, Y⟩_N = ⟨X, A† Y⟩_{2N}` (summed without conjugation
as the bilinear pairing `∑ Y k * aliasFold2 N X k`), certifying `aliasFold2Adjoint`
as the exact transpose/adjoint of `aliasFold2`.
-/
theorem aliasFold2_bilinear_adjoint (N : ℕ) (X : Fin (2 * N) → ℂ) (Y : Fin N → ℂ) :
    ∑ k : Fin N, aliasFold2 N X k * Y k =
      ∑ m : Fin (2 * N), X m * aliasFold2Adjoint N Y m := by
  unfold aliasFold2 aliasFold2Adjoint
  have hsplit :
      ∑ m : Fin (2 * N), X m * (if h : m.val < N then Y ⟨m.val, h⟩ else Y ⟨m.val - N, by omega⟩) =
        ∑ k : Fin N, X ⟨k.val, by omega⟩ * Y k +
        ∑ k : Fin N, X ⟨k.val + N, by omega⟩ * Y k := by
    rw [← (finCongr (two_mul N)).symm.sum_comp]
    rw [Fin.sum_univ_add]
    congr 1
    · refine Finset.sum_congr rfl fun k _ => ?_
      simp [finCongr, Fin.castAdd, k.isLt]
      left
      rfl
    · refine Finset.sum_congr rfl fun k _ => ?_
      have hnot : ¬ (N + k.val < N) := by omega
      simp [finCongr, Fin.natAdd, hnot]
      left
      congr 1
      ext
      dsimp
      omega
  rw [hsplit, ← Finset.sum_add_distrib]
  refine Finset.sum_congr rfl fun k _ => ?_
  ring

/--
4D single-stick lifted observation vector
`v(t) = [z(t), conj(z(t)), H{z}(t), z(t - Δ)]^T ∈ ℂ⁴`.
-/
def singleStickLift4 (z zHilbert zLag : ℂ) : Fin 4 → ℂ
  | 0 => z
  | 1 => starRingEnd ℂ z
  | 2 => zHilbert
  | 3 => zLag

end Signals.ATSC
