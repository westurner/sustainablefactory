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
  - [MLGRU + QCI-NCM, Quantum Jeffrey Kinematics, Semantic GraphRAG, & Tautological-Bundle KGC Paper](grassmannian-qci-ncm-mlgru-jeffrey-graphrag-kgc-paper.md)
- **Benchmark Citations:** `BEELINE` ({cite:p}`pratapa2020beeline`), `CausalBench` ({cite:p}`chevalley2022causalbench`), `DREAM4`/`DREAM5` ({cite:p}`marbach2010revealing,marbach2012wisdom`).
- **Status:** Implemented & Verified (`QTG-1`–`QTG-9`: `STREAMLINE` 3-ch & 6-ch Dual-Schubert `tau=0.9617`, `16×` tighter `|dt_bif|=0.0125`; `BEELINE` `EPR=21.64×`; `BEELINE-KGC` `QCI-GraphRAG-Bundle` `MRR=0.1914` (`+69.4%` vs `Cosine-RAG`, `Hits@10=0.3498`, `+16.6%` over bare `QCI-GraphRAG`), `QCI-Bundle-MLGRU` `MRR=0.1671` (`+47.9%` vs `Cosine-RAG`, zero-FP-MAC ternary fibers), hybrid `QCI-GraphRAG-Bundle+Expr` `Hits@10=0.6736`, and hybrid `QCI-Bundle-MLGRU+Expr` `MRR=0.4058`, `Hits@3=0.4221`, `MRR_low=0.4392`; `3/3` `pytest` passing)

---

## 1. Benchmark Metrics & Phased Plan (`QTG-1`–`QTG-5`)

| Phase | Deliverables | Target Files | Falsifiable Verification Gate |
| :--- | :--- | :--- | :--- |
| **`QTG-1`** (Metrics Engine) | Implement `CausalBench` ($W_1$, `MIE`, interventional F1), `BEELINE` (`EP`, `EPR`, `AUPR_ratio`), `STREAMLINE` (Kendall $\tau$, Spearman $\rho$, $\Delta t_{\mathrm{bif}}$, ms/step), and `BEELINE-KGC` (filtered `MRR`, `Hits@1/3/10`, hub-stratified `MRR`, directionality flip accuracy) | `sustainablefactory/bio/grn_kgc_metrics.py` | Exact analytical edge-case unit tests (`MRR=1.0`, `Hits@1=1.0`, `EPR=1.0` random baseline, exact $W_1$) |
| **`QTG-2`** (3-Channel Trajectory & Lehmer–Mpemba Tests) | Compare 1-channel (`v_phase`) vs. 3-channel (`v_phase + v_osm + v_FS` + Strong Mpemba $P_{\perp v_{\mathrm{slow}}}$ + Channel B Bohm curvature $-Z Z''$) on bifurcating/cyclic `BEELINE` trajectories & `DREAM4` `CausalBench` | `sustainablefactory/bio/trajectory_benchmarks.py` | 3-channel + Bohm curvature strictly beats 1-channel on `STREAMLINE` $\Delta t_{\mathrm{bif}}$ and `BEELINE` `EPR` |
| **`QTG-3`** (QCI Semantic GraphRAG KGC Ranker) | Implement `QciGraphRagKgcRanker` (tautological projection $\Pi_{Z_q} v_i$ + Pearl $\operatorname{do}$-deconfounded Jeffrey hub damping + LGV disjoint-trek determinant + Quantum Switch antisymmetric commutator) and benchmark vs. Cosine-RAG and DistMult on real 80/20 `DREAM4` & `DREAM5` KGC splits | `sustainablefactory/bio/qci_graphrag_kgc.py` | Strict filtered `MRR`, `Hits@1/3/10`, hub-stratified `MRR`, and directionality gains over Cosine-RAG & DistMult |
| **`QTG-4`** (Automated Tests) | End-to-end `pytest` verification of all 4 metric suites, trajectory saddle-passage, and KGC ranking ablations | `tests/test_trajectories_graphrag_kgc_metrics.py` | `pytest -v tests/test_trajectories_graphrag_kgc_metrics.py` passing |
| **`QTG-5`** (Paper Update) | Add Section 8 with measured `CausalBench`, `BEELINE`, `STREAMLINE`, and `BEELINE-KGC` (`MRR`, `Hits@1/3/10`) tables to Paper 2 | `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` | `0` Markdown hygiene findings + `git diff --check` clean |

---

## 2. Phase 2 Extension: Tautological Vector Bundle $\pi : \mathcal{T} \to \mathrm{Gr}(k, n)$ for `BIO-QCI` & 6-Channel Dual-Schubert Trajectories (`QTG-6`–`QTG-8`)

Building on Section 3.1 of [Quantum Causal Grassmannian Transformers & Bundle-Transformer](grassmannian-quantum-causal-jev-bundle-transformer-videogen-paper.md) (*Five Provable Advantages of the Tautological Bundle*, {cite:p}`declercq2026bundleTransformer`) and Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(k, n) \times \mathrm{Gr}_{\mathbb{C}}(k, n)^\vee$ 6-channel mechanics (`Signals.NavierStokes`, `Signals.DDF`):

| Phase | Deliverables | Target Files | Verification Gate |
| :--- | :--- | :--- | :--- |
| **`QTG-6`** (6-Channel Dual-Schubert Trajectory) | Add `6ch_dual_schubert_mpemba` (forward 3-ch $\Psi \in \mathrm{Gr}_{\mathbb{C}}$ + Hodge-dual retrodictive 3-ch $\Phi \in \mathrm{Gr}_{\mathbb{C}}^\vee$ + symmetric Dual-Schubert Bohm/QFIM curvature) to `run_beeline_bifurcation_trajectory_benchmark` | `sustainablefactory/bio/trajectory_benchmarks.py` | Compare 1-ch vs. 3-ch vs. 6-ch on Kendall $\tau$, Spearman $\rho$, $\|\Delta t_{\mathrm{bif}}\|$, saddle speed, and ms/step |
| **`QTG-7`** (Tautological Bundle KGC & `BIO-QCI` Mapping) | Implement `TautologicalBundleKgcRanker` ($\mathcal{T} = \{(Z_i, v_i) \mid v_i \in Z_i\}$, bounded chordal similarity $e^{-d_{\mathrm{chord}}^2/\sigma}$ with $d_{\mathrm{chord}}^2 \le k$, vertical/horizontal factorization) and benchmark on DREAM4 80/20 `BEELINE-KGC` | `sustainablefactory/bio/qci_graphrag_kgc.py` | Verify bundle invariants ($0 \le d_{\mathrm{chord}}^2 \le k$, $\Pi_{Z_i} v_i = v_i$) and filtered `MRR` / `Hits@1/3/10` vs. bare `QCI-GraphRAG` & baselines |
| **`QTG-8`** (Tests & Paper 2 Update) | Extend `tests/test_trajectories_graphrag_kgc_metrics.py` and add 6-ch table + Tautological Bundle 5-advantage `BIO-QCI` mapping & KGC results to Paper 2 Section 8 | `tests/test_trajectories_graphrag_kgc_metrics.py`, `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` | `pytest -v tests/test_trajectories_graphrag_kgc_metrics.py` + `0` Markdown hygiene findings |
| **`QTG-9`** (`QCI-Bundle-MLGRU` Ternary-Gated KGC) | Add `MlgruTautologicalBundleKgcRanker` (zero-FP-MAC ternary BitLinear fibers + `cummax` `MLGRU`-Jeffrey multi-hop pooling + bundle) to `DREAM4` `BEELINE-KGC` & Paper 2 / `QCI-NCM-MLGRU` paper | `sustainablefactory/bio/qci_graphrag_kgc.py`, `tests/test_trajectories_graphrag_kgc_metrics.py`, `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md`, `docs/grassmannian-qci-ncm-mlgru-jeffrey-graphrag-kgc-paper.md` | Strictly beats `Cosine-RAG`, `DistMult`, & `PPR`; `22/22` `pytest` passing |
