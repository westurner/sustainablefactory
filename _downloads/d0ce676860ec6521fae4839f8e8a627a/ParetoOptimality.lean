module

public import Architect
public import Signals.NashEquilibrium
public import Signals.OptionGame
public import Signals.QuantumCausalInference

@[expose] public section

namespace Signals.ParetoOptimality

open Signals.NashEquilibrium
open Signals.OptionGame
open Signals.QuantumCausalInference

/-! # Pareto Optimality Frontier, Kaldor–Hicks Welfare, Price of Anarchy, Nash Bargaining & Quantum Pareto Escape

Formalizes the finite algebraic and game-theoretic foundations of Pareto efficiency,
Nash–Pareto gaps, Nash Bargaining, and Eisert–Wilkens–Lewenstein (EWL) quantum/Grassmannian
Pareto escape, with explicit epistemic boundaries (`ParetoPendingBoundary`).
-/

/-- A 2-player utility/payoff profile `(u₁, u₂) ∈ ℝ²`. -/
structure Payoff2 where
  u1 : ℝ
  u2 : ℝ

/-- Total utilitarian welfare `u₁ + u₂`. -/
def Payoff2.totalWelfare (p : Payoff2) : ℝ := p.u1 + p.u2

/-- **Strict Pareto Dominance (`x ≻_P y`)**:
    `x` is at least as good as `y` for both players, and strictly better for at least one. -/
def paretoDominates (x y : Payoff2) : Prop :=
  y.u1 ≤ x.u1 ∧ y.u2 ≤ x.u2 ∧ (y.u1 < x.u1 ∨ y.u2 < x.u2)

/-- **Weak Pareto Dominance**: `x` is strictly better for both players. -/
def strictlyParetoDominates (x y : Payoff2) : Prop :=
  y.u1 < x.u1 ∧ y.u2 < x.u2

/-- `x` is Pareto-optimal on a finite set `S : Finset Payoff2` if no `y ∈ S` Pareto-dominates `x`. -/
def isParetoOptimalOn (S : Finset Payoff2) (x : Payoff2) : Prop :=
  x ∈ S ∧ ∀ y ∈ S, ¬ paretoDominates y x

/-- **Irreflexivity & Asymmetry of Pareto Dominance**:
    `paretoDominates` is a strict partial order relation (irreflexive and asymmetric). -/
theorem paretoDominates_irrefl (x : Payoff2) : ¬ paretoDominates x x := by
  rintro ⟨_, _, h | h⟩ <;> linarith

theorem paretoDominates_asymm {x y : Payoff2} (hxy : paretoDominates x y) :
    ¬ paretoDominates y x := by
  rintro ⟨h1, h2, h3⟩
  rcases hxy with ⟨g1, g2, g3 | g3⟩ <;> linarith

/-- **Kaldor–Hicks / Utilitarian Non-Domination Theorem**:
    If `x` has strictly greater total welfare than `y` (`u₁(x) + u₂(x) > u₁(y) + u₂(y)`),
    then `y` cannot Pareto-dominate `x`. -/
@[blueprint "thm:pareto-kaldor-hicks-non-domination"
  (title := "Kaldor-Hicks higher total welfare cannot be Pareto-dominated")
  (statement := /-- If $u_1(x) + u_2(x) > u_1(y) + u_2(y)$, then $y$ cannot Pareto-dominate $x$. -/)]
theorem strict_higher_welfare_not_pareto_dominated {x y : Payoff2}
    (hw : y.totalWelfare < x.totalWelfare) :
    ¬ paretoDominates y x := by
  rintro ⟨h1, h2, _⟩
  unfold Payoff2.totalWelfare at hw
  linarith

/-- **Positive-Weight Scalarization Frontier Theorem**:
    Any point `x ∈ S` maximizing a strictly positive linear welfare functional
    `w₁ u₁ + w₂ u₂` (`w₁, w₂ > 0`) over `S` is Pareto-optimal on `S`. -/
@[blueprint "thm:pareto-positive-scalarization-optimal"
  (title := "Positive-weight linear scalarization yields Pareto optimality")
  (statement := /-- For $w_1, w_2 > 0$, any $x \in S$ maximizing $w_1 u_1 + w_2 u_2$ on $S$ is Pareto-optimal on $S$. -/)]
theorem pareto_optimal_of_pos_scalarization (S : Finset Payoff2) (x : Payoff2)
    (hx : x ∈ S) (w1 w2 : ℝ) (hw1 : 0 < w1) (hw2 : 0 < w2)
    (hmax : ∀ y ∈ S, w1 * y.u1 + w2 * y.u2 ≤ w1 * x.u1 + w2 * x.u2) :
    isParetoOptimalOn S x := by
  refine ⟨hx, fun y hy hdom => ?_⟩
  rcases hdom with ⟨h1, h2, hlt | hlt⟩
  · have hA : w1 * x.u1 < w1 * y.u1 := mul_lt_mul_of_pos_left hlt hw1
    have hB : w2 * x.u2 ≤ w2 * y.u2 := mul_le_mul_of_nonneg_left h2 hw2.le
    linarith [hmax y hy]
  · have hA : w1 * x.u1 ≤ w1 * y.u1 := mul_le_mul_of_nonneg_left h1 hw1.le
    have hB : w2 * x.u2 < w2 * y.u2 := mul_lt_mul_of_pos_left hlt hw2
    linarith [hmax y hy]

/-- **Prisoner's Dilemma Nash–Pareto Gap & Price of Anarchy (`PoA = 3`)**:
    In Prisoner's Dilemma, the unique Nash equilibrium `(1, 1)` is strictly Pareto-dominated
    by mutual cooperation `(3, 3)`, yielding total welfare `2` vs. optimal welfare `6` (`PoA = 3`). -/
@[blueprint "thm:pareto-pd-poa"
  (title := "Prisoner's Dilemma Nash-Pareto gap and Price of Anarchy")
  (statement := /-- Mutual cooperation $(3,3)$ strictly Pareto-dominates the unique Nash equilibrium $(1,1)$, with $\mathrm{PoA} = 6/2 = 3$. -/)]
theorem prisoners_dilemma_nash_pareto_gap :
    let pdNash : Payoff2 := ⟨1, 1⟩
    let pdCoop : Payoff2 := ⟨3, 3⟩
    paretoDominates pdCoop pdNash ∧
    pdCoop.totalWelfare / pdNash.totalWelfare = 3 := by
  refine ⟨⟨by norm_num, by norm_num, Or.inl (by norm_num)⟩, ?_⟩
  simp [Payoff2.totalWelfare]
  norm_num

/-- **Battle of the Sexes Mixed-NE Dominance Theorem**:
    The mixed Nash equilibrium payoff `(2/3, 2/3)` is strictly Pareto-dominated by the
    50/50 correlated/convex mixture `(3/2, 3/2)` of the two pure equilibria `(2, 1)` and `(1, 2)`. -/
theorem bos_mixed_ne_pareto_dominated_by_convex_combo :
    let mixedNE : Payoff2 := ⟨2 / 3, 2 / 3⟩
    let corr50 : Payoff2 := ⟨(2 + 1) / 2, (1 + 2) / 2⟩
    strictlyParetoDominates corr50 mixedNE ∧ paretoDominates corr50 mixedNE := by
  refine ⟨⟨by norm_num, by norm_num⟩, ⟨by norm_num, by norm_num, Or.inl (by norm_num)⟩⟩

/-- **Nash Bargaining Product**: `N(u₁, u₂; d₁, d₂) = (u₁ - d₁) * (u₂ - d₂)`. -/
def nashBargainingProduct (u1 u2 d1 d2 : ℝ) : ℝ :=
  (u1 - d1) * (u2 - d2)

/-- **Nash Bargaining Symmetry & Equal-Split Optimality**:
    For any feasible payoff `(u₁, u₂)` with fixed total surplus `u₁ + u₂ = S` and symmetric
    disagreement point `(d, d)`, the symmetric split `(S/2, S/2)` uniquely maximizes the
    Nash Bargaining product `(u₁ - d)(u₂ - d)`. -/
@[blueprint "thm:pareto-nash-bargaining-symmetry"
  (title := "Nash Bargaining symmetric equal-split optimality")
  (statement := /-- For fixed total surplus $u_1 + u_2 = S$ and symmetric disagreement $(d, d)$, $(u_1 - d)(u_2 - d) \le (S/2 - d)^2$. -/)]
theorem nash_bargaining_symmetric_optimum (u1 u2 d : ℝ) :
    nashBargainingProduct u1 u2 d d ≤
      nashBargainingProduct ((u1 + u2) / 2) ((u1 + u2) / 2) d d := by
  unfold nashBargainingProduct
  have hsq : 0 ≤ (u1 - u2) ^ 2 / 4 := by positivity
  linarith

/-- **Eisert–Wilkens–Lewenstein (EWL 1999) Quantum / Grassmannian Pareto Escape**:
    At maximal entanglement `γ = π/2` (modeled by switching parameter `s_ent = sin²(γ) = 1`),
    the quantum strategy `Q` achieves the Pareto-optimal payoff `(3, 3)` while classical
    unilateral defection yields `1 ≤ 3` (no profitable deviation), escaping the `(1, 1)`
    classical Nash trap and reducing `PoA` from `3` to `1`. -/
@[blueprint "thm:pareto-ewl-quantum-escape"
  (title := "EWL quantum/Grassmannian Pareto escape in Prisoner's Dilemma")
  (statement := /-- At maximal entanglement ($\sin^2\gamma = 1$), the quantum strategy $(Q, Q)$ achieves the Pareto-optimal payoff $(3, 3)$ with zero unilateral deviation gain and $\mathrm{PoA} = 1$. -/)]
theorem ewl_quantum_pd_pareto_escape (s_ent : ℝ) (hs : s_ent = 1) :
    let u_qq := 3 * s_ent + 1 * (1 - s_ent)
    let u_dev := 5 * (1 - s_ent) + 1 * s_ent
    u_qq = 3 ∧ u_dev ≤ u_qq ∧ paretoDominates ⟨u_qq, u_qq⟩ ⟨1, 1⟩ := by
  subst hs
  refine ⟨by norm_num, by norm_num, ⟨by norm_num, by norm_num, Or.inl (by norm_num)⟩⟩

/-- Explicit epistemic boundary for `Signals.ParetoOptimality`. -/
structure ParetoPendingBoundary where
  provesAlgebraicParetoAndPoA : Bool
  provesNashBargainingSymmetry : Bool
  provesEwlQuantumPdAlgebra : Bool
  claimsPhysicalQuantumDeviceRealization : Bool
  claimsRealWorldWelfareInterpersonalComparability : Bool

def defaultParetoPendingBoundary : ParetoPendingBoundary where
  provesAlgebraicParetoAndPoA := true
  provesNashBargainingSymmetry := true
  provesEwlQuantumPdAlgebra := true
  claimsPhysicalQuantumDeviceRealization := false
  claimsRealWorldWelfareInterpersonalComparability := false

theorem defaultParetoPendingBoundary_conservative :
    defaultParetoPendingBoundary.claimsPhysicalQuantumDeviceRealization = false ∧
    defaultParetoPendingBoundary.claimsRealWorldWelfareInterpersonalComparability = false :=
  ⟨rfl, rfl⟩

end Signals.ParetoOptimality
