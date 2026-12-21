module

public import Mathlib.Algebra.CharP.Basic
public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Data.Fintype.Fin
public import Mathlib.Tactic

@[expose] public section

namespace Signals.ATSC3

open Finset

/-- Binary BCH syndrome `S_j = Σ_{k < n} c_k * (α^j)^k` over a characteristic-2 ring `R`. -/
def bchSyndrome {R : Type*} [CommRing R] {n : ℕ}
    (c : Fin n → Bool) (α : R) (j : ℕ) : R :=
  ∑ k : Fin n, (if c k then (1 : R) else 0) * (α ^ j) ^ k.val

/-- In characteristic 2, `(a + b)^2 = a^2 + b^2` (Frobenius endomorphism). -/
lemma char2_add_sq {R : Type*} [CommRing R] [CharP R 2] (a b : R) :
    (a + b) ^ 2 = a ^ 2 + b ^ 2 := by
  have h2 : (2 : R) = 0 := CharP.cast_eq_zero R 2
  calc
    (a + b) ^ 2 = a ^ 2 + (2 : R) * (a * b) + b ^ 2 := by ring
    _ = a ^ 2 + 0 * (a * b) + b ^ 2 := by rw [h2]
    _ = a ^ 2 + b ^ 2 := by ring

/-- Frobenius distributes squaring over any finite sum in characteristic 2. -/
lemma char2_sum_sq {R : Type*} [CommRing R] [CharP R 2] {ι : Type*}
    (s : Finset ι) (f : ι → R) :
    (∑ i ∈ s, f i) ^ 2 = ∑ i ∈ s, (f i) ^ 2 := by
  classical
  induction s using Finset.induction_on with
  | empty => simp
  | @insert a s ha ih =>
    rw [Finset.sum_insert ha, Finset.sum_insert ha, char2_add_sq, ih]

/--
Even-syndrome squaring identity for binary BCH over `GF(2^m)`:
`S_{2j} = S_j^2`.
Justifies evaluating only odd syndromes `S_1, S_3, ..., S_23` in `Atsc3BchDecoder`.
-/
theorem bchSyndrome_even_eq_sq {R : Type*} [CommRing R] [CharP R 2] {n : ℕ}
    (c : Fin n → Bool) (α : R) (j : ℕ) :
    bchSyndrome c α (2 * j) = (bchSyndrome c α j) ^ 2 := by
  unfold bchSyndrome
  rw [char2_sum_sq]
  refine Finset.sum_congr rfl fun k _ => ?_
  cases c k with
  | false => simp
  | true =>
    simp only [↓reduceIte, one_mul]
    rw [← pow_mul, ← pow_mul, ← pow_mul]
    congr 1
    ring

end Signals.ATSC3
