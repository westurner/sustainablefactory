---
title: "Pareto Optimality Frontiers, Nash–Pareto Gaps, Nash Bargaining, Quantum Pareto Escape, and Clean Lean/Rust/Python Module Architecture"
description: "Formal verification in Lean 4, O(N log N) sweep-line and standard vs. Grassmannian Nash solvers in Rust/PyO3, and SymPy validation of Pareto dominance, Kaldor–Hicks welfare, Price of Anarchy/Stability, Nash Bargaining, EWL quantum Pareto escape, and cross-language module organization."
---

(grassmannian-pareto-frontier-nash-bargaining-paper)=
# Pareto Optimality Frontiers, Nash–Pareto Gaps, Nash Bargaining, Quantum Pareto Escape, and Cross-Language Module Architecture in Lean 4, Rust/`PyO3`, and Python/`SymPy`

**Authors:** Wesley Turner, with AI-assisted formalization and numerical auditing  
**Date:** December 30, 2026  
**Formal & Executable Artifacts:**
- **Lean 4:** [`src/signals/Signals/ParetoOptimality.lean`](../src/signals/Signals/ParetoOptimality.lean), [`src/signals/Signals/NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean), [`src/signals/SignalsTests.lean`](../src/signals/SignalsTests.lean)
- **Rust/`PyO3`:** [`src/signals/numerical_adapter/src/pareto_optimality.rs`](../src/signals/numerical_adapter/src/pareto_optimality.rs), [`src/signals/numerical_adapter/src/nash_equilibrium.rs`](../src/signals/numerical_adapter/src/nash_equilibrium.rs) (standard Support Enumeration, Lemke–Howson, Fictitious Play), [`src/signals/numerical_adapter/src/grassmannian_nash.rs`](../src/signals/numerical_adapter/src/grassmannian_nash.rs) (Grassmannian Plücker-minor, `G-EBR`/DPP, `QCI-GXC`), [`src/signals/numerical_adapter/src/lib.rs`](../src/signals/numerical_adapter/src/lib.rs)
- **Python/`SymPy`:** [`sustainablefactory/pareto_optimality.py`](../sustainablefactory/pareto_optimality.py), [`tests/test_pareto_optimality_pyo3.py`](../tests/test_pareto_optimality_pyo3.py)
- **Glossary:** [`docs/glossary.yaml`](glossary.yaml)
- **Companion Papers:**
  - [Grassmannian Nash Equilibria, Zampetakis (`2612.06298v1`) Algebraic Verification, and Certified Hybrid Solvers](grassmannian-nash-equilibrium-plucker-qfim-paper.md)
  - [Branchless Grassmannian Nash Phase Diagrams, Degenerate Boundary Continua, and General-Purpose Slavnov–Gram DPP Repulsion](grassmannian-phase-diagram-slavnov-dpp-paper.md)
  - [Grassmannian Plücker-Minor Options Pricing, `G-DDF-TEM` vs. Lord–Shulman & Nonlinear Burgers Propagation, Dual-Schubert QFIM QHO Fitting, and Quantum Causal Inference](grassmannian-options-pricing-qho-qci-paper.md)
  - [Grassmannian Quantum Minimax, Yao's Principle, and Primal–Dual Linear Programs](grassmannian-quantum-minimax-yao-dual-lp-paper.md)

---

## Abstract

We separate **standard textbook Nash equilibrium solvers** (Support Enumeration, {term}`Lemke-Howson Algorithm`, and Fictitious Play in [`nash_equilibrium.rs`](../src/signals/numerical_adapter/src/nash_equilibrium.rs)) from **Grassmannian Plücker-minor / `G-EBR`–DPP solvers** ([`grassmannian_nash.rs`](../src/signals/numerical_adapter/src/grassmannian_nash.rs)) and **options-pricing PDE/QHO solvers** ([`option_pricing_game.rs`](../src/signals/numerical_adapter/src/option_pricing_game.rs)), and we formalize **Pareto optimality**, **Kaldor–Hicks welfare**, **Price of Anarchy / Stability**, **Nash Bargaining**, and **Eisert–Wilkens–Lewenstein (EWL) quantum/Grassmannian Pareto escape** across **Lean 4**, **Rust/`PyO3`**, and **Python/`SymPy`**. First, we prove in Lean 4 that strict total-welfare superiority precludes Pareto domination (`strict_higher_welfare_not_pareto_dominated`), positive-weight linear scalarization always lands on the {term}`Pareto Frontier` (`pareto_optimal_of_pos_scalarization`), and symmetric {term}`Nash Bargaining Solution` maximizes $(u_1 - d)(u_2 - d)$ at equal split (`nash_bargaining_symmetric_optimum`). Second, we quantify the Nash–Pareto gap across canonical games: in the Prisoner's Dilemma, mutual defection $(1, 1)$ has $\mathrm{PoA} = 3$ (`prisoners_dilemma_nash_pareto_gap`), while in Battle of the Sexes the mixed equilibrium $(2/3, 2/3)$ is strictly Pareto-dominated by the $50/50$ correlated outcome $(3/2, 3/2)$ (`bos_mixed_ne_pareto_dominated_by_convex_combo`). Third, we formalize the EWL quantum Prisoner's Dilemma (`ewl_quantum_pd_pareto_escape`, `py_ewl_quantum_pd_pareto`), showing how maximal entanglement ($\sin^2\gamma = 1$) reduces $\mathrm{PoA}$ from $3$ to $1$ while isolating physical quantum hardware claims inside `ParetoPendingBoundary`. Fourth, we benchmark our $O(N \log N)$ 2D Pareto sweep (`pareto_frontier_2d_sweep`) against $O(N^2)$ naive dominance and present a concrete **Lean / Rust / Python module-structuring blueprint** for scaling multi-domain research codebases cleanly.

---

## Check Figures & Evidence Boundary Summary

| Component | Verified Check Figure | Lean 4 Status | Rust/`PyO3` Status | Python/`SymPy` Status |
| --- | --- | --- | --- | --- |
| Standard vs. Grassmannian Nash | BoS: `3` NEs, regret $< 10^{-12}$; RPS: `1/3` | `NashEquilibrium.lean` | `nash_equilibrium.rs` vs. `grassmannian_nash.rs` | `pytest` pass |
| 2D Pareto Sweep Complexity | $N=200$: `200` sweep ops vs. `40,000` naive ($200\times$ fewer) | `pareto_optimal_of_pos_scalarization` | `py_pareto_frontier_2d` | Exact parity vs. `pareto_frontier_2d_exact` |
| Prisoner's Dilemma Nash–Pareto | $\mathrm{PoA} = 3$, `0` Pareto-optimal NEs, `NBS = (3, 3)` | `prisoners_dilemma_nash_pareto_gap` | `py_bimatrix_nash_pareto_audit` | `pd_poa == 3` |
| Battle of the Sexes Dominance | `2` pure NEs Pareto-opt; mixed $(2/3,2/3)$ dominated; `NBS ≈ (1.5, 1.5)` | `bos_mixed_ne_pareto_dominated_by_convex_combo` | `py_bimatrix_nash_pareto_audit` | `bos_mixed_ne_dominated == True` |
| Nash Bargaining Symmetry | $(u_1-d)(u_2-d) \le ((u_1+u_2)/2 - d)^2$ | `nash_bargaining_symmetric_optimum` | `bimatrix_nash_pareto_audit` | Exact SymPy factor `(u1-u2)^2/4` |
| EWL Quantum Pareto Escape | $\gamma=\pi/2 \implies (Q,Q)=(3,3)$, $\mathrm{PoA}=1$ | `ewl_quantum_pd_pareto_escape` | `py_ewl_quantum_pd_pareto` | `u_qq = 3`, `u_dev = 1` |

---

## 1. Pareto Optimality, Kaldor–Hicks Welfare, and the Nash–Pareto Gap

A payoff profile $x = (u_1(x), u_2(x)) \in \mathbb{R}^2$ **strictly Pareto-dominates** $y$ (`paretoDominates x y`) if $u_i(x) \ge u_i(y)$ for all $i$ and $u_j(x) > u_j(y)$ for at least one $j$. The set of non-dominated feasible outcomes forms the {term}`Pareto Frontier`.

1. **Kaldor–Hicks Non-Domination (`strict_higher_welfare_not_pareto_dominated`):** Whenever $u_1(x) + u_2(x) > u_1(y) + u_2(y)$, $y$ cannot Pareto-dominate $x$.
2. **Positive-Weight Scalarization (`pareto_optimal_of_pos_scalarization`):** Maximizing $w_1 u_1 + w_2 u_2$ with $w_1, w_2 > 0$ over any finite set $S$ is guaranteed to land on the Pareto frontier of $S$.
3. **Price of Anarchy & Price of Stability:** Comparing worst-case and best-case Nash welfare against maximum feasible welfare:

   $$
   \mathrm{PoA} = \frac{\max_{s \in S} W(s)}{\min_{s \in \mathrm{NE}} W(s)}, \qquad
   \mathrm{PoS} = \frac{\max_{s \in S} W(s)}{\max_{s \in \mathrm{NE}} W(s)}.
   $$

   In the classical Prisoner's Dilemma, $\mathrm{PoA} = \mathrm{PoS} = 3$; in Battle of the Sexes, the two pure equilibria are Pareto-optimal ($\mathrm{PoS} = 1$) while the mixed equilibrium $(2/3, 2/3)$ yields $\mathrm{PoA} = 3 / (4/3) = 2.25$ (`test_bimatrix_nash_pareto_audit_parametrized`).

---

## 2. Nash Bargaining & Quantum / Grassmannian Pareto Escape

Over the convex hull of feasible payoffs above a disagreement point $(d_1, d_2)$, the {term}`Nash Bargaining Solution` maximizes $(u_1 - d_1)(u_2 - d_2)$. For any symmetric surplus $u_1 + u_2 = S$ with $d_1 = d_2 = d$, `nash_bargaining_symmetric_optimum` proves $(u_1 - d)(u_2 - d) \le (S/2 - d)^2$ with exact equality at the symmetric split $(S/2, S/2)$.

In the {term}`Eisert-Wilkens-Lewenstein Quantum Game` (`ewl_quantum_pd_pareto_escape`, `py_ewl_quantum_pd_pareto`), introducing an entanglement parameter $\gamma \in [0, \pi/2]$ gives payoff $u(Q, Q) = 3\sin^2\gamma + \cos^2\gamma$ against unilateral defection $u(D, Q) = 5\cos^2\gamma + \sin^2\gamma$. At $\gamma = \pi/2$, $(Q, Q)$ becomes a Nash equilibrium with payoff $(3, 3)$, escaping $(1, 1)$ and collapsing $\mathrm{PoA}$ from $3$ to $1$. Per `ParetoPendingBoundary`, this algebraic escape does not by itself claim physical quantum-hardware realization.

---

## 3. Algorithmic Complexity Advantages

1. **$O(N \log N)$ Pareto Sweep vs. $O(N^2)$ Dominance:** Sorting $N$ 2D payoff vectors by $u_1$ descending and performing a single linear scan tracking $\max u_2$ (`pareto_frontier_2d_sweep`) reduces $N^2 = 40{,}000$ comparisons at $N = 200$ to $200$ linear scan checks after $O(N \log N)$ sort.
2. **Multi-Equilibrium Discovery + Filtering:** Standard {term}`Lemke-Howson Algorithm` (`std_nash_lemke_howson`) finds one equilibrium per dropped label, whereas Grassmannian `G-EBR` + Slavnov–Gram DPP (`grassmannian_nash::gebr_dpp_multi_nash`) discovers multiple basins simultaneously in parallel, enabling direct `PoA` vs. `PoS` auditing.

---

## 4. How to Structure Lean, Rust, and Python Modules

To keep multi-language formal verification and high-performance numerical codebases maintainable as they grow, follow a **mirror-by-domain, layer-by-responsibility** architecture:

| Layer | Responsibility | Naming & Module Boundaries in This Repository |
| --- | --- | --- |
| **1. Lean 4 (`src/signals/Signals/*.lean`)** | **Pure definitions, algebraic identities, PDE/game bounds, and `PendingBoundary` structs.** Zero I/O, zero numerical solver loops. | One narrow module per domain: [`NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean) (Plücker/Zampetakis), [`OptionGame.lean`](../src/signals/Signals/OptionGame.lean) (UVM, QHO, `G-DDF-TEM`, ICO), [`ParetoOptimality.lean`](../src/signals/Signals/ParetoOptimality.lean) (Pareto, PoA, NBS, EWL). Re-exported in [`Signals.lean`](../src/signals/Signals.lean); checked in [`SignalsTests.lean`](../src/signals/SignalsTests.lean). |
| **2. Rust (`src/signals/numerical_adapter/src/*.rs`)** | **Fast numerical kernels, PDE/FFT/simplex/pivoting solvers, and Rust unit tests (`#[cfg(test)]`).** Keep `lib.rs` strictly as a thin `PyO3` FFI boundary. | Separate classical baselines from Grassmannian extensions and domain applications: [`nash_equilibrium.rs`](../src/signals/numerical_adapter/src/nash_equilibrium.rs) (standard Support Enum, Lemke–Howson, Fictitious Play), [`grassmannian_nash.rs`](../src/signals/numerical_adapter/src/grassmannian_nash.rs) (Plücker, `G-EBR`/DPP, `GXC`), [`option_pricing_game.rs`](../src/signals/numerical_adapter/src/option_pricing_game.rs) (UVM, QHO–GPE, `G-DDF-TEM`, `G-SHP-OSID`), [`pareto_optimality.rs`](../src/signals/numerical_adapter/src/pareto_optimality.rs) ($O(N\log N)$ frontier, PoA/PoS, NBS, EWL). |
| **3. Python (`sustainablefactory/*.py` + `tests/*.py`)** | **Exact `SymPy` symbolic cross-checks, `PyO3` orchestration, external data/backtest adapters (`NautilusTrader`), and `pytest` suites.** | Mirror Rust module names 1-to-1: [`nash_equilibrium.py`](../sustainablefactory/nash_equilibrium.py), [`option_pricing_game.py`](../sustainablefactory/option_pricing_game.py), [`nautilus_option_adapter.py`](../sustainablefactory/nautilus_option_adapter.py), [`pareto_optimality.py`](../sustainablefactory/pareto_optimality.py), paired with `tests/test_*_pyo3.py`. |

### Key Structural Rules
- **Baseline vs. Novel Separation:** Never mix textbook baselines (e.g., Lemke–Howson in `nash_equilibrium.rs`) with novel geometric solvers (`grassmannian_nash.rs`); keep them in sibling modules so head-to-head benchmarks and cross-validation remain clean.
- **Thin FFI (`lib.rs`):** Keep all math, structs, and unit tests inside domain `.rs` files; `lib.rs` should only unpack Python arguments, call `crate::<mod>::<fn>`, and pack `PyDict`/`PyList`.
- **1-to-1 Parity Tests:** Every Lean theorem should have a concrete numerical/symbolic counterpart in Rust `#[cfg(test)]` and Python `pytest` (`SymPy` + `PyO3`).

---

### Scholarly References

(ref-nash1950)=
- Nash, J. F. (1950). *The Bargaining Problem*. *Econometrica* **18**(2), 155–162.

(ref-lemkehowson1964)=
- Lemke, C. E., & Howson, J. T. (1964). *Equilibrium points of bimatrix games*. *J. Soc. Indust. Appl. Math.* **12**(2), 413–423.

(ref-ewl1999)=
- Eisert, J., Wilkens, M., & Lewenstein, M. (1999). *Quantum Games and Quantum Strategies*. *Phys. Rev. Lett.* **83**, 3077–3080.

(ref-kp1999)=
- Koutsoupias, E., & Papadimitriou, C. (1999). *Worst-case equilibria*. STACS 1999 / *Computer Science Review* **3**(2), 65–69.
