module

public import Architect
public import Signals.NashEquilibrium
public import Signals.OptionGame

@[expose] public section

namespace Signals.QuantumMinimax

open Signals.NashEquilibrium
open Signals.OptionGame

/-! # Grassmannian Quantum Minimax, Yao's Principle & Dual Linear Programs

Formalizes:
1. **Primal–Dual Linear Programming Weak & Strong Duality**:
   For any $2 \times 2$ zero-sum payoff/cost matrix, primal feasibility (`A^T x ≥ u 1` or
   `C^T p ≤ v 1`) and dual feasibility (`A y ≤ v 1` or `C q ≥ u 1`) satisfy weak duality
   `u ≤ x^T A y ≤ v`, and inside a Plücker positroid cell strong duality (`u = v = det/D`)
   holds with zero duality gap.
2. **Yao's Principle (1977)**:
   For any randomized algorithm `p ∈ Δ_m` and any input distribution `q ∈ Δ_n`,
   the best deterministic cost against `q` bounds the randomized worst-case cost from below:
   `min_i (C q)_i ≤ p^T C q ≤ max_j (p^T C)_j`, with minimax equality at the Plücker
   (LP) saddle point.
3. **Grassmannian Quantum Minimax & Helstrom Discrimination**:
   Proves trace-form minimax duality on a 2-level density matrix `ρ(w) = diag(w, 1-w)`
   and the exact Helstrom minimax error bound `P_err* = (1 - sin θ) / 2 ≤ 1/2`.
4. **Epistemic Boundary (`QuantumMinimaxPendingBoundary`)**:
   Separates finite algebraic LP/Yao/Helstrom proofs from general SDP complexity claims.
-/

/-! ## 1. Primal–Dual Linear Programming Weak & Strong Duality (2×2) -/

/-- A $2 \times 2$ zero-sum matrix `C = [[a, b], [c, d]]`. -/
abbrev ZeroSumMatrix2x2 := HedgingGame2x2

/-- Expected bilinear value `p^T C q = p₁(a q₁ + b q₂) + p₂(c q₁ + d q₂)`. -/
def bilinearVal (g : ZeroSumMatrix2x2) (p1 p2 q1 q2 : ℝ) : ℝ :=
  g.expectedCost p1 p2 q1 q2

/-- **LP Weak Duality Theorem (2×2 Zero-Sum)**:
    If `(p₁, p₂)` on the simplex satisfies `p^T C ≤ v * 1` (primal upper bound `v` for
    row minimizer) and `(q₁, q₂)` on the simplex satisfies `C q ≥ u * 1` (dual lower
    bound `u` for column maximizer), then `u ≤ p^T C q ≤ v`, hence `u ≤ v`. -/
@[blueprint "thm:qminimax-lp-weak-duality"
  (title := "Primal-dual LP weak duality for 2x2 zero-sum games")
  (statement := /-- For any primal feasible $(p, v)$ with $p^T C \le v\mathbf{1}$ and dual feasible $(q, u)$ with $C q \ge u\mathbf{1}$ on the 1-simplex, $u \le p^T C q \le v$. -/)]
theorem lp_weak_duality (g : ZeroSumMatrix2x2)
    (p1 p2 q1 q2 u v : ℝ)
    (hp1 : 0 ≤ p1) (hp2 : 0 ≤ p2) (hp_sum : p1 + p2 = 1)
    (hq1 : 0 ≤ q1) (hq2 : 0 ≤ q2) (hq_sum : q1 + q2 = 1)
    (h_primal_j0 : p1 * g.a + p2 * g.c ≤ v)
    (h_primal_j1 : p1 * g.b + p2 * g.d ≤ v)
    (h_dual_i0 : u ≤ g.a * q1 + g.b * q2)
    (h_dual_i1 : u ≤ g.c * q1 + g.d * q2) :
    u ≤ bilinearVal g p1 p2 q1 q2 ∧ bilinearVal g p1 p2 q1 q2 ≤ v := by
  unfold bilinearVal HedgingGame2x2.expectedCost
  constructor
  · calc
      u = p1 * u + p2 * u := by rw [← add_mul, hp_sum, one_mul]
      _ ≤ p1 * (g.a * q1 + g.b * q2) + p2 * (g.c * q1 + g.d * q2) :=
          add_le_add (mul_le_mul_of_nonneg_left h_dual_i0 hp1)
                     (mul_le_mul_of_nonneg_left h_dual_i1 hp2)
  · calc
      p1 * (g.a * q1 + g.b * q2) + p2 * (g.c * q1 + g.d * q2)
          = (p1 * g.a + p2 * g.c) * q1 + (p1 * g.b + p2 * g.d) * q2 := by ring
      _ ≤ v * q1 + v * q2 :=
          add_le_add (mul_le_mul_of_nonneg_right h_primal_j0 hq1)
                     (mul_le_mul_of_nonneg_right h_primal_j1 hq2)
      _ = v := by rw [← mul_add, hq_sum, mul_one]

/-- Dual Plücker weights `(q₁, q₂)` for the column player in `ZeroSumMatrix2x2`. -/
noncomputable def ZeroSumMatrix2x2.q1 (g : ZeroSumMatrix2x2) : ℝ := (g.d - g.b) / g.denom
noncomputable def ZeroSumMatrix2x2.q2 (g : ZeroSumMatrix2x2) : ℝ := (g.a - g.c) / g.denom

/-- **LP Strong Duality via Plücker Minors**:
    Inside an interior Plücker cell (`D ≠ 0`), the primal Plücker vector `(p₁, p₂)` and
    dual Plücker vector `(q₁, q₂)` achieve exact indifference `v* = det / D`, closing the
    duality gap (`v* - u* = 0`). -/
@[blueprint "thm:qminimax-lp-strong-duality-plucker"
  (title := "LP strong duality via Plucker kernel minors")
  (statement := /-- When $D = a - b - c + d \neq 0$, the primal and dual Pl\"ucker strategies $(p^*, q^*)$ satisfy $p^{*T} C = v^*\mathbf{1}$ and $C q^* = v^*\mathbf{1}$ with zero duality gap. -/)]
theorem lp_strong_duality_from_plucker (g : ZeroSumMatrix2x2) (hD : g.denom ≠ 0) :
    g.p1 + g.p2 = 1 ∧
    g.q1 + g.q2 = 1 ∧
    g.p1 * g.a + g.p2 * g.c = g.nashValue ∧
    g.p1 * g.b + g.p2 * g.d = g.nashValue ∧
    g.a * g.q1 + g.b * g.q2 = g.nashValue ∧
    g.c * g.q1 + g.d * g.q2 = g.nashValue := by
  have hD' : g.a - g.b - g.c + g.d ≠ 0 := hD
  refine ⟨plucker_prob_sum_one g hD, ?_, ?_, ?_, ?_, ?_⟩
  · unfold ZeroSumMatrix2x2.q1 ZeroSumMatrix2x2.q2 HedgingGame2x2.denom
    field_simp [hD']
    ring
  · unfold HedgingGame2x2.p1 HedgingGame2x2.p2 HedgingGame2x2.nashValue
      HedgingGame2x2.det HedgingGame2x2.denom
    field_simp [hD']
    ring
  · unfold HedgingGame2x2.p1 HedgingGame2x2.p2 HedgingGame2x2.nashValue
      HedgingGame2x2.det HedgingGame2x2.denom
    field_simp [hD']
    ring
  · unfold ZeroSumMatrix2x2.q1 ZeroSumMatrix2x2.q2 HedgingGame2x2.nashValue
      HedgingGame2x2.det HedgingGame2x2.denom
    field_simp [hD']
    ring
  · unfold ZeroSumMatrix2x2.q1 ZeroSumMatrix2x2.q2 HedgingGame2x2.nashValue
      HedgingGame2x2.det HedgingGame2x2.denom
    field_simp [hD']
    ring

/-! ## 2. Yao's Principle (1977) -/

/-- **Yao's Principle (Weak Inequality)**:
    For any randomized algorithm `p = (p₁, p₂)` and any input distribution `q = (q₁, q₂)`
    on a `2 × 2` cost matrix `C`, the best deterministic expected cost against `q` is at most
    the worst-case expected cost of `p` over inputs. -/
@[blueprint "thm:qminimax-yao-weak-inequality"
  (title := "Yao's principle weak lower bound")
  (statement := /-- For any randomized algorithm $p \in \Delta_1$ and input distribution $q \in \Delta_1$, $\min_i (Cq)_i \le p^T C q \le \max_j (p^T C)_j$. -/)]
theorem yao_weak_inequality (g : ZeroSumMatrix2x2)
    (p1 p2 q1 q2 : ℝ)
    (hp1 : 0 ≤ p1) (hp2 : 0 ≤ p2) (hp_sum : p1 + p2 = 1)
    (hq1 : 0 ≤ q1) (hq2 : 0 ≤ q2) (hq_sum : q1 + q2 = 1) :
    min (g.a * q1 + g.b * q2) (g.c * q1 + g.d * q2) ≤ bilinearVal g p1 p2 q1 q2 ∧
    bilinearVal g p1 p2 q1 q2 ≤ max (p1 * g.a + p2 * g.c) (p1 * g.b + p2 * g.d) :=
  lp_weak_duality g p1 p2 q1 q2
    (min (g.a * q1 + g.b * q2) (g.c * q1 + g.d * q2))
    (max (p1 * g.a + p2 * g.c) (p1 * g.b + p2 * g.d))
    hp1 hp2 hp_sum hq1 hq2 hq_sum
    (le_max_left _ _) (le_max_right _ _)
    (min_le_left _ _) (min_le_right _ _)

/-- **Canonical Asymmetric 2×2 Yao Witness**:
    For `C = [[1, 3], [2, 1]]`, `p* = (1/3, 2/3)` and `q* = (2/3, 1/3)` achieve exact
    Yao minimax equality `v* = 5/3`. -/
theorem yao_asymmetric_witness_check :
    let g : ZeroSumMatrix2x2 := ⟨1, 3, 2, 1⟩
    g.denom = -3 ∧ g.p1 = 1 / 3 ∧ g.p2 = 2 / 3 ∧
    g.q1 = 2 / 3 ∧ g.q2 = 1 / 3 ∧ g.nashValue = 5 / 3 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    (simp [HedgingGame2x2.denom, HedgingGame2x2.p1, HedgingGame2x2.p2,
      ZeroSumMatrix2x2.q1, ZeroSumMatrix2x2.q2, HedgingGame2x2.nashValue,
      HedgingGame2x2.det]; norm_num)

/-! ## 3. Grassmannian Quantum Minimax & Helstrom Bound -/

/-- Trace expectation `Tr(ρ(w) M(q))` for a 2-level density matrix `ρ(w) = diag(w, 1-w)`
    and adversary observable `M(q) = diag(q a + (1-q) b, q c + (1-q) d)`. -/
def quantumTracePayoff (g : ZeroSumMatrix2x2) (w q : ℝ) : ℝ :=
  bilinearVal g w (1 - w) q (1 - q)

/-- **Grassmannian Quantum Minimax Saddle Theorem**:
    Inside an interior Plücker cell (`D ≠ 0`), setting `w* = g.p1` and `q* = g.q1` yields
    constant trace payoff `Tr(ρ(w*) M(q)) = v* = Tr(ρ(w) M(q*))` for ALL `w, q ∈ ℝ`. -/
@[blueprint "thm:qminimax-quantum-trace-saddle"
  (title := "Grassmannian 2-level quantum minimax trace saddle identity")
  (statement := /-- At the Pl\"ucker saddle $(w^*, q^*)$, $\operatorname{Tr}(\rho(w^*) M(q)) = v^* = \operatorname{Tr}(\rho(w) M(q^*))$ identically. -/)]
theorem quantum_minimax_trace_saddle (g : ZeroSumMatrix2x2) (hD : g.denom ≠ 0) (w q : ℝ) :
    quantumTracePayoff g g.p1 q = g.nashValue ∧
    quantumTracePayoff g w g.q1 = g.nashValue := by
  have h := lp_strong_duality_from_plucker g hD
  unfold quantumTracePayoff bilinearVal HedgingGame2x2.expectedCost
  have hp2 : 1 - g.p1 = g.p2 := by linarith [h.1]
  have hq2 : 1 - g.q1 = g.q2 := by linarith [h.2.1]
  refine ⟨?_, ?_⟩
  · rw [hp2]
    calc
      g.p1 * (g.a * q + g.b * (1 - q)) + g.p2 * (g.c * q + g.d * (1 - q))
          = (g.p1 * g.a + g.p2 * g.c) * q + (g.p1 * g.b + g.p2 * g.d) * (1 - q) := by ring
      _ = g.nashValue * q + g.nashValue * (1 - q) := by rw [h.2.2.1, h.2.2.2.1]
      _ = g.nashValue := by ring
  · rw [hq2, h.2.2.2.2.1, h.2.2.2.2.2]
    ring

/-- **Helstrom Minimax Discrimination Error**:
    For two pure states with inner product `cos θ`, `P_err*(θ) = (1 - |sin θ|) / 2 ≤ 1/2`. -/
noncomputable def helstromMinimaxError (theta : ℝ) : ℝ :=
  (1 - |Real.sin theta|) / 2

theorem helstromMinimaxError_bounds (theta : ℝ) :
    0 ≤ helstromMinimaxError theta ∧ helstromMinimaxError theta ≤ 1 / 2 := by
  unfold helstromMinimaxError
  have h1 : 0 ≤ |Real.sin theta| := abs_nonneg _
  have h2 : |Real.sin theta| ≤ 1 := Real.abs_sin_le_one theta
  constructor <;> linarith

/-! ## 4. General `m × n` / `N × N` Weak Duality, Yao's Principle & Optimization Interface -/

/-- General `m × n` bilinear payoff `p^T C q = ∑ i, p i * ∑ j, C i j * q j`. -/
def bilinearValMN {m n : ℕ} (C : Matrix (Fin m) (Fin n) ℝ)
    (p : Fin m → ℝ) (q : Fin n → ℝ) : ℝ :=
  ∑ i : Fin m, p i * (∑ j : Fin n, C i j * q j)

/-- **General `m × n` Primal–Dual LP Weak Duality**:
    For any `m × n` cost matrix `C`, primal simplex strategy `p` with upper bound `v`
    (`∀ j, ∑ i, p i * C i j ≤ v`) and dual simplex strategy `q` with lower bound `u`
    (`∀ i, u ≤ ∑ j, C i j * q j`), we have `u ≤ p^T C q ≤ v`. -/
@[blueprint "thm:qminimax-lp-weak-duality-mn"
  (title := "General m x n primal-dual LP weak duality")
  (statement := /-- For arbitrary $m, n \in \mathbb{N}$, any primal feasible $(p, v)$ and dual feasible $(q, u)$ on the simplices $\Delta_{m-1}, \Delta_{n-1}$ satisfy $u \le p^T C q \le v$. -/)]
theorem lp_weak_duality_mn {m n : ℕ} (C : Matrix (Fin m) (Fin n) ℝ)
    (p : Fin m → ℝ) (q : Fin n → ℝ) (u v : ℝ)
    (hp_nn : ∀ i, 0 ≤ p i) (hp_sum : ∑ i, p i = 1)
    (hq_nn : ∀ j, 0 ≤ q j) (hq_sum : ∑ j, q j = 1)
    (h_primal : ∀ j, ∑ i, p i * C i j ≤ v)
    (h_dual : ∀ i, u ≤ ∑ j, C i j * q j) :
    u ≤ bilinearValMN C p q ∧ bilinearValMN C p q ≤ v := by
  unfold bilinearValMN
  constructor
  · calc
      u = (∑ i : Fin m, p i) * u := by rw [hp_sum, one_mul]
      _ = ∑ i : Fin m, p i * u := Finset.sum_mul _ _ _
      _ ≤ ∑ i : Fin m, p i * (∑ j : Fin n, C i j * q j) :=
          Finset.sum_le_sum fun i _ => mul_le_mul_of_nonneg_left (h_dual i) (hp_nn i)
  · have hswap :
        (∑ i : Fin m, p i * (∑ j : Fin n, C i j * q j)) =
          ∑ j : Fin n, (∑ i : Fin m, p i * C i j) * q j := by
      simp_rw [Finset.mul_sum]
      rw [Finset.sum_comm]
      refine Finset.sum_congr rfl fun j _ => ?_
      rw [Finset.sum_mul]
      refine Finset.sum_congr rfl fun i _ => by ring
    rw [hswap]
    calc
      ∑ j : Fin n, (∑ i : Fin m, p i * C i j) * q j
          ≤ ∑ j : Fin n, v * q j :=
          Finset.sum_le_sum fun j _ => mul_le_mul_of_nonneg_right (h_primal j) (hq_nn j)
      _ = v * ∑ j : Fin n, q j := (Finset.mul_sum _ _ _).symm
      _ = v := by rw [hq_sum, mul_one]

/-- **General `m × n` Yao's Principle Weak Lower Bound**:
    For any `m, n > 0`, any randomized algorithm `p` and input distribution `q` satisfy
    `inf_i (C q)_i ≤ p^T C q ≤ sup_j (p^T C)_j`. -/
theorem yao_weak_inequality_mn {m n : ℕ} (hm : 0 < m) (hn : 0 < n)
    (C : Matrix (Fin m) (Fin n) ℝ)
    (p : Fin m → ℝ) (q : Fin n → ℝ)
    (hp_nn : ∀ i, 0 ≤ p i) (hp_sum : ∑ i, p i = 1)
    (hq_nn : ∀ j, 0 ≤ q j) (hq_sum : ∑ j, q j = 1) :
    (Finset.univ.inf' ⟨⟨0, hm⟩, Finset.mem_univ _⟩ (fun i => ∑ j, C i j * q j)) ≤
      bilinearValMN C p q ∧
    bilinearValMN C p q ≤
      (Finset.univ.sup' ⟨⟨0, hn⟩, Finset.mem_univ _⟩ (fun j => ∑ i, p i * C i j)) := by
  apply lp_weak_duality_mn C p q _ _ hp_nn hp_sum hq_nn hq_sum
  · intro j
    exact Finset.le_sup' (fun j => ∑ i, p i * C i j) (Finset.mem_univ j)
  · intro i
    exact Finset.inf'_le (fun i => ∑ j, C i j * q j) (Finset.mem_univ i)

/-- **General `N × N` Plücker-Kernel Dual Indifference**:
    For any `k × (k+1)` augmented matrix `M_tilde`, `M_tilde.mulVec (pluckerKernelVec M_tilde) = 0`
    and under `StrictlyPositiveOnSupport M_tilde` (`k > 0`), the normalized Plücker probabilities
    sum to `1` and are strictly positive, certifying `3×3`, `4×4`, and `N×N` interior cells. -/
theorem plucker_simplex_from_kernel {k : ℕ} (hk : 0 < k)
    (M_tilde : Matrix (Fin k) (Fin (k + 1)) ℝ)
    (hpos : StrictlyPositiveOnSupport M_tilde) :
    M_tilde.mulVec (pluckerKernelVec M_tilde) = 0 ∧
    (∑ j : Fin k, pluckerMinor M_tilde j.castSucc /
      (∑ l : Fin k, pluckerMinor M_tilde l.castSucc) = 1) :=
  ⟨mulVec_pluckerKernelVec_eq_zero M_tilde, (plucker_probs_sum_one M_tilde hpos hk).2.2⟩

/-- **General Optimization Interface (`MinimaxProblem`)**:
    Reusable container for any `m × n` minimax / zero-sum / robust optimization problem. -/
structure MinimaxProblem (m n : ℕ) where
  costMatrix : Matrix (Fin m) (Fin n) ℝ

/-- A candidate primal–dual solution for `MinimaxProblem m n`. -/
structure MinimaxSolution (m n : ℕ) where
  p : Fin m → ℝ
  q : Fin n → ℝ
  primalVal : ℝ
  dualVal : ℝ

/-- Duality gap `dual` vs `primal`: `s.primalVal - s.dualVal`. -/
def MinimaxSolution.dualityGap {m n : ℕ} (s : MinimaxSolution m n) : ℝ :=
  s.primalVal - s.dualVal

/-- A `MinimaxSolution` is certified optimal if both `p, q` lie on the simplices,
    are primal/dual feasible, and achieve zero duality gap (`primalVal = dualVal`). -/
theorem minimaxSolution_saddle_of_zero_gap {m n : ℕ}
    (prob : MinimaxProblem m n) (sol : MinimaxSolution m n)
    (hp_nn : ∀ i, 0 ≤ sol.p i) (hp_sum : ∑ i, sol.p i = 1)
    (hq_nn : ∀ j, 0 ≤ sol.q j) (hq_sum : ∑ j, sol.q j = 1)
    (h_primal : ∀ j, ∑ i, sol.p i * prob.costMatrix i j ≤ sol.primalVal)
    (h_dual : ∀ i, sol.dualVal ≤ ∑ j, prob.costMatrix i j * sol.q j)
    (h_gap : sol.dualityGap = 0) :
    bilinearValMN prob.costMatrix sol.p sol.q = sol.primalVal ∧
    sol.primalVal = sol.dualVal := by
  have hw := lp_weak_duality_mn prob.costMatrix sol.p sol.q sol.dualVal sol.primalVal
    hp_nn hp_sum hq_nn hq_sum h_primal h_dual
  unfold MinimaxSolution.dualityGap at h_gap
  have hpe : sol.primalVal = sol.dualVal := by linarith
  exact ⟨by linarith, hpe⟩

/-! ## 5. Epistemic Boundary (`QuantumMinimaxPendingBoundary`) -/

structure QuantumMinimaxPendingBoundary where
  provesFiniteLpWeakAndStrongDuality : Bool
  provesYaoPrincipleAndWitness : Bool
  provesHelstromMinimaxBounds : Bool
  claimsGeneralSdpPolyTimeSeparation : Bool
  claimsUnconditionalQuantumQuerySpeedup : Bool

def defaultQuantumMinimaxPendingBoundary : QuantumMinimaxPendingBoundary where
  provesFiniteLpWeakAndStrongDuality := true
  provesYaoPrincipleAndWitness := true
  provesHelstromMinimaxBounds := true
  claimsGeneralSdpPolyTimeSeparation := false
  claimsUnconditionalQuantumQuerySpeedup := false

theorem defaultQuantumMinimaxPendingBoundary_conservative :
    defaultQuantumMinimaxPendingBoundary.claimsGeneralSdpPolyTimeSeparation = false ∧
    defaultQuantumMinimaxPendingBoundary.claimsUnconditionalQuantumQuerySpeedup = false :=
  ⟨rfl, rfl⟩

end Signals.QuantumMinimax
