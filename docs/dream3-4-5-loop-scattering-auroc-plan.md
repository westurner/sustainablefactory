---
title: "Implementation Plan: Loop-Scattering Resummation, 1-Loop Plabic Fan-Out Cuts, Bass–Ihara Non-Backtracking Normalization, and Nonlinear MI-CLR / GENIE3 Fusion for DREAM3, DREAM4, and DREAM5 (DRM-LOOP-1..DRM-LOOP-5)"
description: "Phased plan applying verified loop-scattering and graph-resummation mechanisms from src/signals (signed Dyson-Barzel resolvent, 1-loop Plabic/LGV fan-out cuts, Bass-Ihara non-backtracking hub normalization, multi-lag G-GKBA ODEs) plus Spearman Gaussian-copula MI-CLR and nonlinear ExtraTrees to increase AUROC and AUPR on DREAM3, DREAM4, and DREAM5."
---

(dream3-4-5-loop-scattering-auroc-plan)=
# Implementation Plan: Loop-Scattering Resummation, 1-Loop Plabic Fan-Out Cuts, Bass–Ihara Non-Backtracking Normalization, and Nonlinear `MI-CLR` / `GENIE3` Fusion for `DREAM3`, `DREAM4`, and `DREAM5` (`DRM-LOOP-1`–`DRM-LOOP-5`)

- **Companion Plan & Paper:** [DREAM3/4/5 & GENECI Plan](dream3-4-5-and-geneci-grassmannian-grn-plan.md), [TSB & BIO-QCI Complexity and Performance Paper](grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md)
- **Verified `src/signals` Owners Reused:**
  - All-loop geometric Dyson/Plancherel resolvent (`Signals.DDF`, `sustainablefactory/bio/dream_grassmann_grn.py`)
  - 1-loop Plabic/LGV diamond cuts & trek bottlenecks (`Signals.Plabic`, `Signals.QuantumCausalInference`)
  - Finite-graph Bass–Ihara non-backtracking operator (`Signals.GrassmannianEBR`, `WS-9`)
  - Time-linear `G-GKBA` non-Markovian memory kernel (`Signals.DFT`, `BIO-QCI-09`)
- **Baseline to Beat (`109a1b8b`):**
  - `DREAM3` (5 networks): Mean AUROC `0.8279`, AUPR `0.5137`
  - `DREAM4` (5 networks): Mean AUROC `0.8308`, AUPR `0.3529`
  - `DREAM5` (3 scored genome-scale networks): `Net1` `0.8035`/`0.2848`, `Net3` *E. coli* `0.6912`/`0.1169`, `Net4` *S. cerevisiae* `0.5863`/`0.0260` (mean AUROC `0.6937`, AUPR `0.1426`)
- **Status:** Implemented & Verified (`DRM-LOOP-1`–`DRM-LOOP-5`: DREAM4 mean AUROC `0.8308 -> 0.8575`, AUPR `0.3529 -> 0.4027`; DREAM5 `Net1` `0.8061`, `Net3` *E. coli* `0.7011`; native Rust `py_signed_dyson_silencing` & `py_plabic_1loop_fanout_cut`; `GENECI` `GRASSMANN_LOOP` technique)

---

## 1. Phased Plan (`DRM-LOOP-1`–`DRM-LOOP-5`)

| Phase | Deliverables | Target Files | Acceptance Gate |
| :--- | :--- | :--- | :--- |
| **`DRM-LOOP-1`** | Signed bi-directional `QCI-OSID` $z$-scores, signed Dyson–Barzel resolvent silencing, and 2×2 LGV/Plücker 1-loop fan-out cut (`plabic_1loop_fanout_cut`) | `sustainablefactory/bio/dream_grassmann_grn.py`, `src/signals/numerical_adapter/src/bio/gr_qscgrn.rs` | Strict AUROC & AUPR gain over baseline on DREAM3 & DREAM4 in ablation |
| **`DRM-LOOP-2`** | Perturbation-aware DREAM4 time-series ODE ($t \le 500$ driven vs. $t > 500$ relaxation + per-gene decay $\alpha_j$ + multi-lag `G-GKBA` memory) | `sustainablefactory/bio/dream_grassmann_grn.py` | Strict AUROC/AUPR gain on DREAM4 time-series channel and fused ensemble |
| **`DRM-LOOP-3`** | Spearman Gaussian-copula `MI-CLR` ($I_{ij} = -\frac{1}{2}\ln(1-\rho_S^2)$), Bass–Ihara non-backtracking hub normalization, and nonlinear `ExtraTrees` (`GENIE3_ET`) TF channel for DREAM5 | `sustainablefactory/bio/dream_grassmann_grn.py` | Strict AUROC gain over baseline across DREAM5 `Net1`, `Net3`, and `Net4` |
| **`DRM-LOOP-4`** | Native Rust/PyO3 `py_signed_dyson_silencing` & `py_plabic_1loop_fanout_cut`, `GRASSMANN_LOOP` technique in `geneci_adapter.py` & `src/geneci`, and `pytest` verification | `gr_qscgrn.rs`, `mod.rs`, `geneci_adapter.py`, `src/geneci/geneci/main.py`, `tests/test_dream345_and_geneci.py` | `cargo test` + `maturin develop --release` + `pytest -v tests/test_dream345_and_geneci.py` |
| **`DRM-LOOP-5`** | Update Paper 2 Section 2.3 with full ablation table (baseline vs. loop-scattering & nonlinear upgrades) | `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` | `0` Markdown hygiene findings + `git diff --check` |
