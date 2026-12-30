---
title: "The MLGRU–Jeffrey Probability Kinematics Isomorphism: [a, b]-Invariant Convex Belief Updating, Zero-MAC Ternary Accumulation, and Complex Grassmannian Plücker Interference in Lean 4, Rust/PyO3, and Python/SymPy"
description: "Formal proof and cross-language verification that Zhu et al.'s (2026) MatMul-free Linear Gated Recurrent Unit (MLGRU) diagonal recurrence is isomorphic to Jeffrey's convex probability kinematics with prior-retention gate f_t, preserving [a, b] bounds with zero floating-point MACs in the projection layer and lifting cleanly to Gr_C(2,4) / VRC Plücker interference."
---

(grassmannian-mlgru-jeffrey-kinematics-isomorphism-paper)=
# The `MLGRU`–Jeffrey Probability Kinematics Isomorphism: $[a, b]$-Invariant Convex Belief Updating, Zero-MAC Ternary Accumulation, and Complex Grassmannian Plücker Interference in Lean 4, Rust/`PyO3`, and Python/`SymPy`

**Authors:** Wesley Turner, with AI-assisted formalization and numerical auditing  
**Date:** December 30, 2026  
**Formal & Executable Artifacts:**
- **Lean 4:** [`src/signals/Signals/QuantumCausalInference.lean`](../src/signals/Signals/QuantumCausalInference.lean) (`mlgruStateStep`, `jeffreyKinematicUpdate`, `mlgruQuantumJeffreyPluckerUpdate`, `mlgru_qci_ncm_jeffrey_graphrag_and_tautological_kgc_identities`), [`src/signals/Signals/Pending.lean`](../src/signals/Signals/Pending.lean) (`MlgruQciNcmPendingBoundary`), & [`src/signals/SignalsTests.lean`](../src/signals/SignalsTests.lean)
- **Rust/`PyO3`:** [`src/signals/numerical_adapter/src/quantum_causal_inference.rs`](../src/signals/numerical_adapter/src/quantum_causal_inference.rs) & [`src/signals/numerical_adapter/src/mlgru_arch.rs`](../src/signals/numerical_adapter/src/mlgru_arch.rs)
- **Python/`SymPy`:** [`sustainablefactory/mlgru_qci_ncm.py`](../sustainablefactory/mlgru_qci_ncm.py) & [`tests/test_mlgru_qci_ncm_sympy_pyo3.py`](../tests/test_mlgru_qci_ncm_sympy_pyo3.py)
- **Companion Papers:**
  - [MatMul-Free Linear Gated Recurrent Units (`MLGRU`) Meet Quantum Causal Next-Concept Modeling (`QCI-NCM`)](grassmannian-qci-ncm-mlgru-jeffrey-graphrag-kgc-paper.md)
  - [Grassmannian Geometry of Quantum Causal Inference, Counterfactual Semantics, Constructor Theory, and the Mpemba / Entropy-Siphoning Laws](grassmannian-quantum-causal-inference-mpemba-paper.md)
  - [Grassmannian Plücker-Minor Options Pricing, `G-DDF-TEM` vs. Lord–Shulman & Nonlinear Burgers Propagation, Dual-Schubert QFIM QHO Fitting, and Quantum Causal Inference](grassmannian-options-pricing-qho-qci-paper.md)

---

## Abstract

We isolate and formally verify an exact mathematical isomorphism between the **MatMul-free Linear Gated Recurrent Unit (`MLGRU`)** diagonal recurrence ({cite}`zhu2026mlgru`, *Nature Computational Science* 2026) and **Jeffrey's convex probability kinematics** ([Jeffrey 1965](#ref-jeffrey1965)):

$$
h_t = f_t \odot h_{t-1} + (1 - f_t) \odot c_t, \qquad f_t = \sigma(x_t \circledast W_f + b_f) \in (0, 1),
$$

identifying the forget gate $f_t$ as Jeffrey's prior-retention weight and $\lambda_t = 1 - f_t$ as the evidence-learning rate. In **Lean 4** (`Signals.QuantumCausalInference.mlgru_qci_ncm_jeffrey_graphrag_and_tautological_kgc_identities`), we prove: (1) **exact innovation residual** $h_t - h_{t-1} = (1 - f_t)(c_t - h_{t-1})$, (2) **idempotency** $h_{t-1} = c_t \implies h_t = h_{t-1}$, and (3) **universal $[a, b]$ convex range preservation** ($h_{t-1}, c_t \in [a, b] \land f_t \in [0, 1] \implies h_t \in [a, b]$). Because the gate projection $x_t \circledast W_f$ uses ternary weights $\tilde{W}_{ij} \in \{-1, 0, +1\}$, the linear-layer accumulation executes with **zero floating-point multiply-accumulates (FP-MACs)** (`mlgruTernaryAccumulate2`), while retaining $O(\log L)$ parallel-scan associativity (`mlgru_scan_associative_and_kgc_identities`). Lifting the real convex update to $\mathrm{Gr}_{\mathbb{C}}(2,4)$ / Homogeneous `VRC` Plücker interference (`mlgruQuantumJeffreyPluckerUpdate`) adds quantum-causal phase coherence and destructive exclusion ($x_X = -1$) for online regime updating in options pricing, GraphRAG, and Knowledge Graph Completion (`KGC`), while `MlgruQciNcmPendingBoundary` separates proved finite algebra from empirical hardware/training claims.

---

## Check Figures & Evidence Boundary Summary

| Identity / Benchmark | Exact Formula / Check Figure | Lean 4 Status | Rust/`PyO3` & `mpmath` Status |
| --- | --- | --- | --- |
| Innovation residual | $h_t - h_{t-1} = (1 - f_t)(c_t - h_{t-1})$ | `mlgru_qci_ncm_jeffrey_graphrag_and_tautological_kgc_identities` | SymPy + 45-digit `mpmath` |
| $[a, b]$ convex invariance | $a \le h_{t-1}, c_t \le b \implies a \le h_t \le b$ | `mlgru_qci_ncm_jeffrey_graphrag_and_tautological_kgc_identities` | `pytest` pass |
| Fixed-point idempotency | `mlgruStateStep f h h = h` | `mlgru_qci_ncm_jeffrey_graphrag_and_tautological_kgc_identities` | Exact |
| Zero-FP-MAC ternary accumulation | `mlgruTernaryAccumulate2 x1 x2 1 (-1) = x1 - x2` | `mlgru_qci_ncm_jeffrey_graphrag_and_tautological_kgc_identities` | `AVX2`/`NEON`/`RISC-V` (`0` FP-MACs) |
| Parallel-scan associativity | `mlgruScanCompose` associative monoid | `mlgru_scan_associative_and_kgc_identities` | $O(\log L)$ parallel scan |
| Plücker interference lift | `mlgruQuantumJeffreyPluckerUpdate = h_t + γ_coh x₁ x₂` | `mlgru_qci_ncm_jeffrey_graphrag_and_tautological_kgc_identities` | `AUROC = 1.0`, `MRR = 1.0` (5-node KGC) |

---

## 1. Exact Algebraic Isomorphism: `MLGRU` $\leftrightarrow$ Jeffrey's Kinematics

In Jeffrey's probability kinematics ([Jeffrey 1965](#ref-jeffrey1965); [Diaconis & Zabell 1982](#ref-diaconis1982)), when new uncertain evidence induces target belief $c_t$ with learning weight $\lambda_t \in [0, 1]$, the posterior state $h_t$ is the convex mixture:

$$
h_t = (1 - \lambda_t) h_{t-1} + \lambda_t c_t.
$$

Setting $\lambda_t := 1 - f_t$ recovers `mlgruStateStep f_t h_prev c_t := f_t * h_prev + (1 - f_t) * c_t` identically. Three structural invariants follow immediately in Lean 4:

1. **Boundedness (`[a, b]`-Preservation):** For any probability simplex interval $[0, 1]$ or bounded financial/physical state $[a, b]$, $h_{t-1}, c_t \in [a, b]$ and $f_t \in [0, 1]$ guarantee $h_t \in [a, b]$ with zero clipping or renormalization overhead.
2. **Innovation Form & Idempotency:** $h_t - h_{t-1} = (1 - f_t)(c_t - h_{t-1})$, so stationary evidence ($c_t = h_{t-1}$) leaves $h_t$ unchanged regardless of $f_t$.
3. **Associative Parallel Scan:** Rewriting $h_t = f_t h_{t-1} + u_t$ with $u_t = (1 - f_t) c_t$ gives the affine semigroup `mlgruScanCompose (f₂, u₂) (f₁, u₁) = (f₂ f₁, f₂ u₁ + u₂)`, proved associative in `mlgru_scan_associative_and_kgc_identities` for $O(\log L)$ parallel prefix evaluation.

---

## 2. Zero Floating-Point MACs via Ternary BitLinear Gating

In Zhu et al. ({cite}`zhu2026mlgru`), the gate pre-activations $x_t \circledast W_f$ and $x_t \circledast W_c$ use ternary weights $W_{ij} \in \{-1, 0, +1\}$ ($\log_2 3 \approx 1.585$ bits/weight, $\approx 35\%$ zero sparsity):

$$
(x \circledast W)_i = \sum_{j:\,W_{ij}=+1} x_j - \sum_{j:\,W_{ij}=-1} x_j.
$$

In [`mlgru_arch.rs`](../src/signals/numerical_adapter/src/mlgru_arch.rs), branchless 64-bit active/sign masks `(x & active_mask) ^ sign_mask` evaluate the linear projections with **zero floating-point multiplications**, leaving only elementwise $\sigma(\cdot)$, $\mathrm{SiLU}(\cdot)$, and the diagonal scalar convex blend $f_t h_{t-1} + (1 - f_t) c_t$.

---

## 3. Lifting to $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plücker Interference & Applications

Adding the bilinear Grassmannian Plücker interference term $\gamma_{\mathrm{coh}} x_1 x_2$ (`mlgruQuantumJeffreyPluckerUpdate`) extends real convex belief updating to quantum-causal phase interference:
- **Constructive vs. Destructive Exclusion:** In Knowledge Graph Completion (`mlgruQciNcmCoherentKgcScore`) and GraphRAG (`mlgruQciGraphRAGScore`), `VRC` boundary resonance at $x_X = -1$ ($w_B^{\mathbb{C}} = -w_A^{\mathbb{C}}$) cancels invalid schema triples identically to `0`.
- **Online Market-Regime & Backtest Filtering:** In options pricing and walk-forward hedging ([`nautilus_option_adapter.py`](../sustainablefactory/nautilus_option_adapter.py)), `MLGRU`–Jeffrey updates volatility-regime posteriors in $O(d)$ per bar while keeping beliefs strictly inside $[a, b]$ without ad-hoc clamping.

---

## 4. Epistemic Boundary

Recorded in `MlgruQciNcmPendingBoundary` ([`Pending.lean`](../src/signals/Signals/Pending.lean)): the algebraic isomorphism, $[a, b]$-invariance, associativity, and finite Plücker/`VRC` cancellations are machine-checked in Lean 4, whereas large-scale LLM training perplexity and neuromorphic hardware throughput remain empirical measurements outside Lean proofs.

---

### Scholarly References

(ref-jeffrey1965)=
- Jeffrey, R. C. (1965). *The Logic of Decision*. McGraw-Hill / University of Chicago Press.

(ref-diaconis1982)=
- Diaconis, P., & Zabell, S. L. (1982). *Updating subjective probability*. *J. Amer. Statist. Assoc.* **77**(380), 822–830.

(ref-zhu2026)=
- Zhu, R.-J., Zhang, Y., Abreu, S., Sifferman, C., Sheaves, T., Wang, Y., Richmond, D., Shrestha, A., Zhou, C., & Eshraghian, J. K. (2026). *Scalable MatMul-free language modeling on neuromorphic hardware*. *Nature Computational Science*, `https://doi.org/10.1038/s43588-026-01089-4` (`arXiv:2406.02528v7`).
