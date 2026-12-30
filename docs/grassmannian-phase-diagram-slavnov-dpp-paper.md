---
title: "Branchless Grassmannian Nash Phase Diagrams, Degenerate Boundary Continua, and General-Purpose Slavnov–Gram DPP Repulsion in Lean 4, Rust/PyO3, and Python/SymPy"
description: "Formal verification in Lean 4, arbitrary-grid Rust/PyO3 phase-diagram sweeps (illustrated at 1024x1024 = 1,048,576 games in 6.92 ms), polyhedral component decomposition for degenerate boundary continua, and general-purpose Slavnov–Gram DPP repulsion (-λ log det(Z Z^T + εI)) for multi-equilibrium Nash, Pareto diversity, and QCI-GXC homotopy."
---

(grassmannian-phase-diagram-slavnov-dpp-paper)=
# Branchless Grassmannian Nash Phase Diagrams, Degenerate Boundary Continua, and General-Purpose Slavnov–Gram DPP Repulsion in Lean 4, Rust/`PyO3`, and Python/`SymPy`

**Authors:** Wesley Turner, with AI-assisted formalization and numerical auditing  
**Date:** December 30, 2026  
**Source Provenance:** `data/chats/Grassmannian-Nash-Equilibrium.md` (lines 2730–2890, 4056–4080)  
**Formal & Executable Artifacts:**
- **Lean 4:** [`src/signals/Signals/NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean) (`phaseDiagram2x2_mixed_iff`, `phaseDiagram2x2_mixed_payoffs_and_segre`, `phaseDiagram2x2_quadrant_pure_ne`, `degenerate_axis_continuum_nash`, `slavnovGramDpp2_det_pos_and_ortho_max`) & [`src/signals/SignalsTests.lean`](../src/signals/SignalsTests.lean)
- **Rust/`PyO3`:** [`src/signals/numerical_adapter/src/grassmannian_nash.rs`](../src/signals/numerical_adapter/src/grassmannian_nash.rs) (`sweep_2x2_phase_diagram_with_dpp`, `enumerate_2x2_nash_components`), [`src/signals/numerical_adapter/src/slavnov_dpp.rs`](../src/signals/numerical_adapter/src/slavnov_dpp.rs) (`evaluate_gram_dpp`, `greedy_dpp_select`), & [`src/signals/numerical_adapter/src/lib.rs`](../src/signals/numerical_adapter/src/lib.rs)
- **Python/`SymPy`:** [`sustainablefactory/nash_equilibrium.py`](../sustainablefactory/nash_equilibrium.py) (`verify_phase_diagram_and_dpp_sympy`) & [`tests/test_nash_equilibrium_sympy_pyo3.py`](../tests/test_nash_equilibrium_sympy_pyo3.py)
- **Companion Papers:**
  - [Grassmannian Nash Equilibria, Zampetakis (`2612.06298v1`) Algebraic Verification, and Certified Hybrid Solvers](grassmannian-nash-equilibrium-plucker-qfim-paper.md)
  - [Pareto Optimality Frontiers, Nash–Pareto Gaps, Nash Bargaining, Quantum Pareto Escape, and Cross-Language Module Architecture](grassmannian-pareto-frontier-nash-bargaining-paper.md)
  - [Grassmannian Quantum Minimax, Yao's Principle, and Primal–Dual Linear Programs](grassmannian-quantum-minimax-yao-dual-lp-paper.md)

---

## Abstract

We unify our **arbitrary-grid branchless division-free Grassmannian spinor phase-diagram sweep** (illustrated at $1024 \times 1024 = 1{,}048{,}576$ games) with **polyhedral boundary-continuum enumeration** and **general-purpose Slavnov–Gram Determinantal Point Process (DPP) repulsion** ($-\lambda \log\det(Z Z^T + \epsilon I)$) across **Lean 4**, **Rust/`PyO3`**, and **Python/`SymPy`**. On $A = \mathrm{diag}(a_{00}, 1)$, $B = \mathrm{diag}(1, b_{11})$ over $(a_{00}, b_{11}) \in [-2, 4]^2$, Lean 4 proves that strictly positive mixed Plücker weights exist iff $a_{00} > 0 \land b_{11} > 0$ (`phaseDiagram2x2_mixed_iff`), and cross-checking against standard support enumeration confirms that **`3` equilibria in Quadrant I** and **`1` equilibrium in each of Quadrants II, III, and IV** are **all** non-degenerate Nash equilibria on the four open quadrants. On the degenerate boundary axes ($a_{00} = 0$ or $b_{11} = 0$), `degenerate_axis_continuum_nash` proves an exact 1D continuum $x_0 \in [b_{11}/(1+b_{11}), 1] \times \{(1, 0)\}$, and `enumerate_2x2_nash_components` (`py_nash_degenerate_continua_2x2`) finds all isolated points and boundary continua in $O(1)$ exact polyhedral interval arithmetic. Finally, our reusable [`slavnov_dpp.rs`](../src/signals/numerical_adapter/src/slavnov_dpp.rs) engine (`py_slavnov_dpp_evaluate`, `py_slavnov_dpp_greedy_select`) provides analytical repulsion gradients and greedy DPP selection for arbitrary $k \times d$ ensembles—including continuum sampling, Pareto diversity, multi-asset portfolios, and combinatorics.

---

## Check Figures & Evidence Boundary Summary

| Component | Verified Check Figure | Lean 4 Status | Rust/`PyO3` Status | Python/`SymPy` Status |
| --- | --- | --- | --- | --- |
| Illustrative $1024\times 1024$ Sweep | `1,048,576` games in `6.92 ms`, `max_segre = 0.0` | `phaseDiagram2x2_mixed_payoffs_and_segre` | `py_nash_sweep_1024_dpp_audit` | `test_1024x1024_phase_diagram_and_dpp_sympy_pyo3` |
| Open-Quadrant Exhaustion | QI: **all `3`** NEs; QII/QIII/QIV: **all `1`** NE each | `phaseDiagram2x2_mixed_iff`, `phaseDiagram2x2_quadrant_pure_ne` | Verified vs. `std_nash_support_enumeration` | Verified vs. `py_std_nash_support_enum` |
| Degenerate Axis Continua | $a_{00}=0, b_{11}=2 \implies x_0 \in [2/3, 1] \times \{y_0=1\}$ | `degenerate_axis_continuum_nash` | `enumerate_2x2_nash_components` | `py_nash_degenerate_continua_2x2` |
| $N \times N$ Biclique Continua | $3\times 3, 4\times 4$ convex continua $\operatorname{conv}(X_k) \times \operatorname{conv}(Y_k)$ | `biclique_convex_continuum_nash` | `enumerate_mxn_nash_components` | `py_nash_degenerate_continua_mxn` |
| General Slavnov–Gram DPP | $\det(ZZ^T + \epsilon I_k) > 0$, exact analytical $\nabla_Z$ | `slavnovGramDpp2_det_pos_and_ortho_max` | `py_slavnov_dpp_evaluate`, `py_slavnov_dpp_greedy_select` | `test_slavnov_gram_dpp_general_applications_pyo3` |

---

## 1. Are `3` (Quadrant I) and `1` (Quadrants II–IV) All of the Equilibria?

- **Open Quadrants ($a_{00} \neq 0, b_{11} \neq 0$): Yes.** Every $2 \times 2$ non-degenerate bimatrix game has only support-$(1,1)$ pure equilibria or a unique support-$(2,2)$ totally mixed equilibrium. In Quadrant I ($a_{00} > 0, b_{11} > 0$), `(0,0)` and `(1,1)` are pure NEs and the unique mixed NE exists (`3` total). In Quadrants II, III, and IV, exactly one pure NE exists and at least one Plücker weight is negative (`1` total). Both `std_nash_support_enumeration` and `gebr_dpp_multi_nash` confirm `3, 1, 1, 1`.
- **Degenerate Boundary Axes ($a_{00} = 0$ or $b_{11} = 0$): No.** On the axes, one player becomes indifferent between pure strategies along a continuum of mixed strategies.

---

## 2. How to Find All Boundary Mixed-Equilibrium Continua Efficiently

To capture **every** isolated equilibrium and **every** 1D/2D continuum without grid brute-force:

1. **Polyhedral Best-Response Interval / Maximal-Biclique Decomposition (`enumerate_2x2_nash_components`, `enumerate_mxn_nash_components`):**
   - For $2\times 2$ games, intersecting Player 1's half-space payoff inequalities $g_1(y_0) \ge 0, \le 0$ with Player 2's $g_2(x_0) \ge 0, \le 0$ yields all isolated points and all exact 1D/2D continua `[x0_lo, x0_hi] × [y0_lo, y0_hi]` in $O(1)$ time.
   - For arbitrary $m \times n$ / $N \times N$ games, `enumerate_mxn_nash_components` (`py_nash_degenerate_continua_mxn`) enumerates extreme best-response vertices of $\mathcal{P}_1, \mathcal{P}_2$, builds the bipartite Nash compatibility graph, and extracts all **inclusion-maximal bicliques** $(X_k, Y_k)$ — which Lean 4 theorem `biclique_convex_continuum_nash` proves are **exact convex Nash equilibrium continua** $\operatorname{conv}(X_k) \times \operatorname{conv}(Y_k)$ (`test_mxn_degenerate_continua_biclique_decomposition` for $N \in \{3, 4\}$).
2. **Slavnov–Gram DPP Continuum Sampling (`py_slavnov_dpp_greedy_select`):**
   - Given a continuum such as $x_0 \in [2/3, 1] \times \{(1, 0)\}$, greedy DPP selection picks the maximally separated endpoints (`{0, 10}`, i.e. $x_0 = 2/3$ and $x_0 = 1$) instead of collapsing to a single vertex.
3. **General-Purpose Slavnov–Gram DPP Repulsion (`py_slavnov_dpp_evaluate`):**
   - Exposes exact Cholesky $\log\det(Z Z^T + \epsilon I_k)$ and analytical gradient $-2\lambda(Z Z^T + \epsilon I_k)^{-1} Z$ from [`slavnov_dpp.rs`](../src/signals/numerical_adapter/src/slavnov_dpp.rs) for any $k \times d$ ensemble (Pareto frontier diversity, multi-asset portfolio diversification, multi-wavepacket QHO ensembles, and combinatorics).

---

## 3. Epistemic Boundary

Per `NashEquilibriumPendingBoundary`, the illustrative $1024 \times 1024$ (`6.92 ms`) sweep, open-quadrant exhaustion, continuum decomposition, and general Slavnov–Gram DPP primitives certify finite algebraic/numerical consistency; they do not claim worst-case polynomial-time $\mathsf{PPAD}$ complexity.

---

### Scholarly References

(ref-audet2001)=
- Audet, C., Hansen, P., Jaumard, B., & Savard, G. (2001). *Enumeration of all extreme equilibria of bimatrix games*. *SIAM J. Sci. Comput.* **23**(1), 323–338.

(ref-kulesza2012)=
- Kulesza, A., & Taskar, B. (2012). *Determinantal Point Processes for Machine Learning*. *Foundations and Trends in Machine Learning* **5**(2–3), 123–286.

### BibTeX

```bibtex
@misc{chat_grassmannian_phase_diagram_dpp,
  author       = {Turner, Wesley and Google Gemini},
  title        = {Grassmannian Nash Equilibrium: Phase Diagrams and Slavnov-Gram DPP},
  year         = {2026},
  howpublished = {AI chat log},
  note         = {Source: data/chats/Grassmannian-Nash-Equilibrium.md, lines 2730-2890, 4056-4080}
}
```
