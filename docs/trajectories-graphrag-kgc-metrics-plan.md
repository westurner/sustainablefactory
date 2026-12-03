---
title: "Implementation Plan: Testing Three-Channel Quantum Trajectories, Lehmer–Mpemba Slow-Mode Projection, and QCI Semantic GraphRAG on CausalBench, BEELINE, STREAMLINE, and BEELINE-KGC (QTG-1..QTG-5)"
description: "Phased plan (QTG-1 through QTG-5) to implement CausalBench, BEELINE, STREAMLINE, and BEELINE-KGC (MRR, Hits@1/3/10, hub-stratified MRR, directionality flip) metrics, benchmark 3-channel Plücker-Madelung-QFIM trajectories + Lehmer-Mpemba Bohm curvature, and evaluate QCI Semantic GraphRAG against Cosine-RAG and DistMult on real DREAM4/DREAM5 KGC splits."
---

(trajectories-graphrag-kgc-metrics-plan)=
# Implementation Plan: Testing Three-Channel Quantum Trajectories, Lehmer–Mpemba Slow-Mode Projection, and QCI Semantic GraphRAG on `CausalBench`, `BEELINE`, `STREAMLINE`, and `BEELINE-KGC` (`QTG-1`–`QTG-5`)

- **Reviewed Companion Papers:**
  - [Beyond $6{,}400\times$ Volumetric Efficiency: Jeffrey's Kinematic Engine, Normed Tensor Gaussian Splat Nanoimaging & Surgical Navigation, and Quantum Causal Semantic GraphRAG](grassmannian-quantum-causal-splat-nanoimaging-surgical-graphrag-paper.md)
  - [Quantum Trajectories in Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(k, n)$, Three-Channel Plücker–Madelung–QFIM, Dual-Schubert `iGPE`, and DDF Mechanics](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md)
  - [Riemann Spectral Bridges Plan (Sec. 2: Lehmer–Mpemba–Trajectory Synthesis)](riemann-spectral-bridges-plan.md)
  - [TSB & BIO-QCI Complexity and Performance Paper](grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md)
- **Benchmark Citations:** `BEELINE` ({cite:p}`pratapa2020beeline`), `CausalBench` ({cite:p}`chevalley2022causalbench`), `DREAM4`/`DREAM5` ({cite:p}`marbach2010revealing,marbach2012wisdom`).
- **Status:** Implemented & Verified (`QTG-1`–`QTG-5`: `STREAMLINE` 3-ch `tau=0.9617`, `16×` tighter `|dt_bif|=0.0125`; `BEELINE` `EPR=21.64×`, `AUPR_ratio=20.01×`; `BEELINE-KGC` graph-only `QCI-GraphRAG` `MRR=0.1815` (`+60.6%` vs `Cosine-RAG`, `3.16×` `Hits@1`) and hybrid `QCI-GraphRAG+Expr` `MRR=0.4156`, `Hits@10=0.6693`, `DirAcc=0.9278`; `3/3` `pytest` passing)

---

## 1. Benchmark Metrics & Phased Plan (`QTG-1`–`QTG-5`)

| Phase | Deliverables | Target Files | Falsifiable Verification Gate |
| :--- | :--- | :--- | :--- |
| **`QTG-1`** (Metrics Engine) | Implement `CausalBench` ($W_1$, `MIE`, interventional F1), `BEELINE` (`EP`, `EPR`, `AUPR_ratio`), `STREAMLINE` (Kendall $\tau$, Spearman $\rho$, $\Delta t_{\mathrm{bif}}$, ms/step), and `BEELINE-KGC` (filtered `MRR`, `Hits@1/3/10`, hub-stratified `MRR`, directionality flip accuracy) | `sustainablefactory/bio/grn_kgc_metrics.py` | Exact analytical edge-case unit tests (`MRR=1.0`, `Hits@1=1.0`, `EPR=1.0` random baseline, exact $W_1$) |
| **`QTG-2`** (3-Channel Trajectory & Lehmer–Mpemba Tests) | Compare 1-channel (`v_phase`) vs. 3-channel (`v_phase + v_osm + v_FS` + Strong Mpemba $P_{\perp v_{\mathrm{slow}}}$ + Channel B Bohm curvature $-Z Z''$) on bifurcating/cyclic `BEELINE` trajectories & `DREAM4` `CausalBench` | `sustainablefactory/bio/trajectory_benchmarks.py` | 3-channel + Bohm curvature strictly beats 1-channel on `STREAMLINE` $\Delta t_{\mathrm{bif}}$ and `BEELINE` `EPR` |
| **`QTG-3`** (QCI Semantic GraphRAG KGC Ranker) | Implement `QciGraphRagKgcRanker` (tautological projection $\Pi_{Z_q} v_i$ + Pearl $\operatorname{do}$-deconfounded Jeffrey hub damping + LGV disjoint-trek determinant + Quantum Switch antisymmetric commutator) and benchmark vs. Cosine-RAG and DistMult on real 80/20 `DREAM4` & `DREAM5` KGC splits | `sustainablefactory/bio/qci_graphrag_kgc.py` | Strict filtered `MRR`, `Hits@1/3/10`, hub-stratified `MRR`, and directionality gains over Cosine-RAG & DistMult |
| **`QTG-4`** (Automated Tests) | End-to-end `pytest` verification of all 4 metric suites, trajectory saddle-passage, and KGC ranking ablations | `tests/test_trajectories_graphrag_kgc_metrics.py` | `pytest -v tests/test_trajectories_graphrag_kgc_metrics.py` passing |
| **`QTG-5`** (Paper Update) | Add Section 8 with measured `CausalBench`, `BEELINE`, `STREAMLINE`, and `BEELINE-KGC` (`MRR`, `Hits@1/3/10`) tables to Paper 2 | `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` | `0` Markdown hygiene findings + `git diff --check` clean |
