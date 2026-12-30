---
title: "Grassmannian Quantum Minimax, Yao's Principle, and Primal–Dual Linear Programs in Lean 4, Rust/PyO3, and Python/SymPy"
description: "Formal verification in Lean 4, Tableau Simplex LP & Yao auditing in Rust/PyO3, and SymPy symbolic proofs for primal-dual LP weak/strong duality via Plücker minors, Yao's 1977 minimax principle, Grassmannian density-matrix trace duality, and the Helstrom discrimination bound."
---

(grassmannian-quantum-minimax-yao-dual-lp-paper)=
# Grassmannian Quantum Minimax, Yao's Principle, and Primal–Dual Linear Programs in Lean 4, Rust/`PyO3`, and Python/`SymPy`

**Authors:** Wesley Turner, with AI-assisted formalization and numerical auditing  
**Date:** December 30, 2026  
**Formal & Executable Artifacts:**
- **Lean 4:** [`src/signals/Signals/QuantumMinimax.lean`](../src/signals/Signals/QuantumMinimax.lean), [`src/signals/Signals/OptionGame.lean`](../src/signals/Signals/OptionGame.lean), [`src/signals/SignalsTests.lean`](../src/signals/SignalsTests.lean)
- **Rust/`PyO3`:** [`src/signals/numerical_adapter/src/quantum_minimax.rs`](../src/signals/numerical_adapter/src/quantum_minimax.rs), [`src/signals/numerical_adapter/src/lib.rs`](../src/signals/numerical_adapter/src/lib.rs)
- **Python/`SymPy`:** [`sustainablefactory/quantum_minimax.py`](../sustainablefactory/quantum_minimax.py), [`tests/test_quantum_minimax_pyo3.py`](../tests/test_quantum_minimax_pyo3.py)
- **Glossary:** [`docs/glossary.yaml`](glossary.yaml)
- **Companion Papers:**
  - [Grassmannian Nash Equilibria, Zampetakis (`2612.06298v1`) Algebraic Verification, and Certified Hybrid Solvers](grassmannian-nash-equilibrium-plucker-qfim-paper.md)
  - [Pareto Optimality Frontiers, Nash–Pareto Gaps, Nash Bargaining, Quantum Pareto Escape, and Cross-Language Module Architecture](grassmannian-pareto-frontier-nash-bargaining-paper.md)

---

## Abstract

We formalize and cross-verify **primal–dual Linear Programming (LP) duality**, **{term}`Yao's Principle` (1977)**, and **Grassmannian {term}`Quantum Minimax`** across **Lean 4** (zero `sorry`), **Rust/`PyO3`** (Tableau Simplex with Bland's rule), and **Python/`SymPy`**. First, we prove {term}`Linear Programming Duality` in Lean 4 for any $2 \times 2$ zero-sum matrix: weak duality (`lp_weak_duality`: $u \le p^T C q \le v$) holds for all simplex-feasible pairs, while inside an interior Plücker positroid cell ($D = a - b - c + d \neq 0$), the primal and dual Plücker kernel minors close the duality gap identically (`lp_strong_duality_from_plucker`: $u^* = v^* = \det(C)/D$). Second, we formalize Yao's Principle (`yao_weak_inequality`: $\min_i (Cq)_i \le p^T C q \le \max_j (p^T C)_j$) and certify the asymmetric $2 \times 2$ witness $C = \begin{pmatrix} 1 & 3 \\ 2 & 1 \end{pmatrix}$ at $p^* = (1/3, 2/3)$, $q^* = (2/3, 1/3)$, $v^* = 5/3$ (`yao_asymmetric_witness_check`). Third, we prove trace-form Grassmannian quantum minimax duality (`quantum_minimax_trace_saddle`) on 2-level density matrices $\rho(w) = \operatorname{diag}(w, 1-w)$ and the {term}`Helstrom Bound` $P_{\mathrm{err}}^*(\theta) = \frac{1}{2}(1 - |\sin\theta|) \le \frac{1}{2}$ (`helstromMinimaxError_bounds`). Throughout, `QuantumMinimaxPendingBoundary` isolates finite LP/Yao/Helstrom algebra from general SDP polynomial-time or unconditional quantum query-complexity claims.

---

## Check Figures & Evidence Boundary Summary

| Component | Verified Check Figure | Lean 4 Status | Rust/`PyO3` Status | Python/`SymPy` Status |
| --- | --- | --- | --- | --- |
| LP Weak Duality ($2\times 2$) | $u \le p^T C q \le v$ | `lp_weak_duality` | `solve_zero_sum_primal_dual_lp` | `verify_quantum_minimax_sympy_identities` |
| LP Strong Duality (Plücker) | `duality_gap < 1e-11` (`0` exact) | `lp_strong_duality_from_plucker` | `py_zero_sum_primal_dual_lp` (2×2, 3×3) | Exact `primal_indifference`, `dual_indifference` |
| Yao's Principle Witness | $p^*=(1/3,2/3), q^*=(2/3,1/3), v^*=5/3$ | `yao_weak_inequality`, `yao_asymmetric_witness_check` | `py_yao_principle_audit` | Exact `Rational(5, 3)` |
| Quantum Trace Saddle | $\operatorname{Tr}(\rho(w^*) M(q)) = v^* = \operatorname{Tr}(\rho(w) M(q^*))$ | `quantum_minimax_trace_saddle` | `py_grassmannian_quantum_minimax_2x2` | Exact symbolic zero residual |
| Helstrom Minimax Error | $\theta = \pi/6 \implies P_{\mathrm{err}}^* = 1/4 \le 1/2$ | `helstromMinimaxError_bounds` | `helstrom_error = 0.25` | Exact `Rational(1, 4)` |
| $N \times N$ Minimax & General LP | $N \in \{3,4,6,10\}$: `gap < 1e-10`; LP `obj=9.0` | `lp_weak_duality_mn`, `minimaxSolution_saddle_of_zero_gap` | `py_general_lp_solve`, `py_grassmannian_quantum_minimax_nxn` | `MinimaxOptimizer` (`pytest` pass) |
| Robust Portfolio Minimax | $3\times 3$ return matrix: `gap < 1e-11`, `wc_ret > 3%` | `plucker_simplex_from_kernel` | `py_robust_portfolio_minimax` (`MinimaxSolver`) | `opt.solve_robust_portfolio` |

---

## 1. Primal–Dual Linear Programming & Plücker Strong Duality

For a zero-sum cost matrix $C \in \mathbb{R}^{m \times n}$, the row minimizer solves the primal LP $\min_{p \in \Delta, v} v$ s.t. $p^T C \le v\mathbf{1}$, while the column maximizer solves the dual LP $\max_{q \in \Delta, u} u$ s.t. $C q \ge u\mathbf{1}$.

- **Lean 4 (`lp_weak_duality`, `lp_strong_duality_from_plucker`):** Proves $u \le p^T C q \le v$ universally, and shows that inside a $2\times 2$ Plücker cell ($D \neq 0$) the signed minors $p^* = ((d-c)/D, (a-b)/D)$ and $q^* = ((d-b)/D, (a-c)/D)$ achieve exact equality $u^* = v^* = (ad - bc)/D$.
- **Rust/`PyO3` (`solve_zero_sum_primal_dual_lp`):** Shifts $C \mapsto \hat{C} > 0$, solves the canonical LP $\max \sum \hat{y}_j$ s.t. $\hat{C}\hat{y} \le \mathbf{1}_m, \hat{y} \ge 0$ via Tableau Simplex with Bland's anti-cycling rule, and extracts both primal $(p, v_{\mathrm{primal}})$ and dual shadow-price $(q, u_{\mathrm{dual}})$ strategies with `duality_gap < 1e-11` across `yao_2x2`, `matching_pennies`, `rps_3x3`, and `call_spread_2x2`.

---

## 2. Yao's Principle (1977) for Randomized Complexity Lower Bounds

Interpreting rows $i$ as deterministic algorithms and columns $j$ as problem inputs, `yao_weak_inequality` proves:

$$
\min_{i} (C q)_i \le p^T C q \le \max_{j} (p^T C)_j.
$$

Thus, exhibiting *any* hard input distribution $q$ immediately yields a lower bound on the worst-case expected cost of *every* randomized algorithm $p$. For the asymmetric $2 \times 2$ witness $C = \begin{pmatrix} 1 & 3 \\ 2 & 1 \end{pmatrix}$, `yao_asymmetric_witness_check` and `py_yao_principle_audit` certify $v^* = 5/3$.

---

## 3. Grassmannian Quantum Minimax & the Helstrom Bound

In [`QuantumMinimax.lean`](../src/signals/Signals/QuantumMinimax.lean), `quantum_minimax_trace_saddle` proves that for a 2-level density matrix $\rho(w) = \operatorname{diag}(w, 1-w)$ and observable $M(q)$, the Plücker saddle $(w^*, q^*)$ satisfies $\operatorname{Tr}(\rho(w^*) M(q)) = v^* = \operatorname{Tr}(\rho(w) M(q^*))$ identically for all $w, q$. For discriminating two pure states with overlap $\cos\theta$ under equal priors, `helstromMinimaxError_bounds` proves $0 \le \frac{1}{2}(1 - |\sin\theta|) \le \frac{1}{2}$ (reaching $1/4$ at $\theta = \pi/6$ and $0$ at $\theta = \pi/2$).

---

## 4. General $m \times n$ / $N \times N$ Extension & Reusable Optimization Interface

To scale beyond $2 \times 2$ to $3 \times 3$, $4 \times 4$, and arbitrary $N \times N$ optimization problems:

1. **Lean 4 (`lp_weak_duality_mn`, `yao_weak_inequality_mn`, `plucker_simplex_from_kernel`, `MinimaxProblem`):** Proves arbitrary $m \times n$ weak duality and Yao's inequality, bridges `k × (k+1)` Plücker kernels (`mulVec_pluckerKernelVec_eq_zero`) to $N \times N$ interior strong duality, and defines `MinimaxProblem m n` + `minimaxSolution_saddle_of_zero_gap`.
2. **Rust (`MinimaxSolver` trait, `solve_general_standard_lp`, `solve_robust_portfolio_minimax`, `grassmannian_quantum_minimax_nxn`):** Provides interchangeable `SimplexLpSolver` and `GrassmannianPluckerSolver` backends, a general standard-form LP solver ($\max c^T x$ s.t. $Ax \le b, x \ge 0$), and a robust minimax portfolio allocator ($\max_w \min_q w^T R q$), verified across $N \in \{3, 4, 6, 10\}$ with `duality_gap < 1e-10`.
3. **Python (`MinimaxOptimizer`):** Wraps `py_zero_sum_primal_dual_lp`, `py_general_lp_solve`, and `py_robust_portfolio_minimax` behind a unified Python API.

---

## 5. Potential Applications & Implemented Examples

All four application classes below are implemented and verified in [`test_quantum_minimax_pyo3.py`](../tests/test_quantum_minimax_pyo3.py) (`test_application_examples_factory_grid_portfolio_and_query_bounds`):

1. **Sustainable Factory Scheduling & Energy/Carbon Cap Optimization (`solve_linear_program`):**
   Maximizing multi-line factory throughput ($c = [40, 55, 70]$) subject to power, thermal cooling, and carbon-emission budgets ($Ax \le b$) produces both the optimal production schedule and exact dual shadow prices $\lambda^* \ge 0$ (`duality_gap < 1e-9`) quantifying the marginal value of relaxing each energy or carbon cap.
2. **Adversarial Microgrid Dispatch Under Renewable Uncertainty (`solve_zero_sum`, `py_yao_principle_audit`):**
   Modeling a $3 \times 4$ dispatch cost matrix (solar-heavy, balanced battery+gas, firm baseload vs. 4 weather/demand regimes) yields a minimax randomized dispatch mix (`duality_gap < 1e-10`) that strictly beats naive uniform mixing (`minimax_v_star <= worst_input_for_p`).
3. **Robust Multi-Asset Hedging & Capital Allocation (`solve_robust_portfolio`):**
   Solving $\max_{w \in \Delta} \min_{q \in \Delta} w^T R q$ across 4 assets (equities, long-vol options, T-bills, energy futures) and 4 macro regimes guarantees a worst-case return floor ($3.93\% > 3.5\%$, beating the $3.0\%$ T-bill floor with `duality_gap < 1e-10`) without relying on single-point Gaussian return forecasts.
4. **Randomized Query Lower Bounds & Quantum Receiver Discrimination (`py_grassmannian_quantum_minimax_nxn`):**
   Certifying $4 \times 4$ Yao algorithmic lower bounds ($v^* = 2.5$) alongside Helstrom minimax error ceilings ($P_{\mathrm{err}}^*(\pi/3) < 0.10$) for 2- and $N$-state quantum detection.

---

## 6. Conclusion

By unifying **Lean 4** algebraic duality proofs (`Signals.QuantumMinimax`), **Rust/`PyO3`** Tableau Simplex and Grassmannian Plücker-minor solvers (`quantum_minimax.rs`), and **Python/`SymPy`** symbolic and `MinimaxOptimizer` interfaces (`quantum_minimax.py`), we bridge foundational complexity theory (Yao's Principle, von Neumann minimax, Helstrom discrimination) directly to reusable engineering and financial optimization pipelines. Keeping baselines (`SimplexLpSolver`, `nash_equilibrium.rs`) cleanly separated from geometric extensions (`GrassmannianPluckerSolver`, `grassmannian_nash.rs`) while enforcing `QuantumMinimaxPendingBoundary` ensures both mathematical rigor and practical extensibility to arbitrary $m \times n$ / $N \times N$ problems.

---

### Scholarly References

(ref-vonneumann1928)=
- von Neumann, J. (1928). *Zur Theorie der Gesellschaftsspiele*. *Math. Ann.* **100**, 295–320.

(ref-yao1977)=
- Yao, A. C.-C. (1977). *Probabilistic computations: Toward a unified measure of complexity*. *Proc. 18th IEEE FOCS*, 222–227.

(ref-helstrom1969)=
- Helstrom, C. W. (1969). *Quantum detection and estimation theory*. *J. Stat. Phys.* **1**, 231–252.
