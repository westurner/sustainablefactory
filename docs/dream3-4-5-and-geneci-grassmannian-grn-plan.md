---
title: "Implementation Plan: Solving DREAM3, DREAM4, and Genome-Scale DREAM5 GRN Benchmarks & Integrating Grassmannian Solvers into GENECI"
description: "Phased plan (DRM-1 through DRM-5) to download DREAM3, DREAM4, and DREAM5 via GENECI / open-access Zenodo mirrors, solve all three challenges with Grassmannian QCI-OSID + RustGrQscGRN + perturbation/time-series inference, add native Grassmannian technique support to GENECI, and update the GRN complexity/performance paper."
---

(dream3-4-5-and-geneci-grassmannian-grn-plan)=
# Implementation Plan: Solving `DREAM3`, `DREAM4`, and Genome-Scale `DREAM5` GRN Benchmarks & Integrating Grassmannian Solvers into `GENECI`

- **Companion Paper:** [TSB & BIO-QCI Complexity and Performance Paper](grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md)
- **Existing Verified Owners Reused:**
  - Rust/PyO3: `src/signals/numerical_adapter/src/bio/gr_qscgrn.rs` (`RustGrQscGRN`), `src/signals/numerical_adapter/src/bio/qci_osid_grn.rs` (`QciOsidGrnEngine`)
  - Python: `sustainablefactory/bio/gr_qscgrn.py`, `sustainablefactory/bio/gr_qscgrn_epigenetic.py`
  - External Framework Fork: `src/geneci/` (`AdrianSeguraOrtiz/GENECI` v4.0.1.2)
- **Open-Access Benchmark Provenance:**
  - `DREAM3` (In Silico Size 50, 5 networks: `Ecoli1`, `Ecoli2`, `Yeast1`, `Yeast2`, `Yeast3`) & `DREAM4` (In Silico Size 100, 5 networks: `insilico_size100_1..5` with wildtype, knockouts, knockdowns, timeseries, and gold standards) via Zenodo open-access mirror `13940397` (`BiGSM.zip`, {cite:p}`marbach2010revealing,schaffter2011genenetweaver`).
  - `DREAM5` (Genome-Scale Challenge Data Supplement: `Network1` In silico `1,643` genes, `Network3` *E. coli* `4,511` genes, `Network4` *S. cerevisiae* `5,950` genes, with TF lists, chip features, and official gold standards) via Zenodo open-access mirror `17854236` (`1_Challenge_Data_Supplement.zip`, {cite:p}`marbach2012wisdom`).
  - `GENECI` CLI & ensemble framework ({cite:p}`seguraortiz2023geneci`).
- **Status:** Implemented & Verified (`DRM-1`–`DRM-5`: DREAM3 mean AUROC `0.8279`/AUPR `0.5137`, DREAM4 mean AUROC `0.8308`/AUPR `0.3529`, DREAM5 genome-scale Net1/Net3/Net4 mean AUROC `0.6937`/AUPR `0.1426`, `GENECI` native CLI techniques `GR_QSCGRN`/`QCI_OSID`/`GRASSMANN_DREAM`, `4/4` `pytest` passing)

---

## 1. Scientific & Algorithmic Design Across `DREAM3`, `DREAM4`, and `DREAM5`

| Challenge | Scale & Modalities | Official Scoring Schema | Grassmannian Solver Architecture (`sustainablefactory/bio/dream_grassmann_grn.py`) |
| :--- | :--- | :--- | :--- |
| **`DREAM3`** (`InSilicoSize50`) | `50` genes $\times$ 5 networks (`Ecoli1/2`, `Yeast1/2/3`), steady-state knockouts | Directed `Regulator \t Target \t Score` (no self-loops); AUROC & AUPR vs. `_goldstandard.tsv` | **Interventional `QCI-OSID` Knockout $z$-Score + Grassmannian Resolvent Deconvolution** ($G_{\mathrm{dir}} = G_{\mathrm{obs}}(I + \alpha G_{\mathrm{obs}})^{-1}$) + `RustGrQscGRN` subspace filtering |
| **`DREAM4`** (`insilico_size100_1..5`) | `100` genes $\times$ 5 networks, wildtype + knockouts + knockdowns + `10 × 21` time-series | Directed `Regulator \t Target \t Score` (no self-loops); AUROC & AUPR vs. `_goldstandard.tsv` | **3-Channel Rank-Fused Grassmannian Ensemble:** (1) `QCI-OSID` interventional KO/KD $z$-scores + resolvent deconvolution, (2) `G-GKBA` lagged time-series ridge Jacobian projected onto $\mathrm{Gr}_{\mathbb{R}}(k, n)$, (3) `RustGrQscGRN` QFIM directed matrix $\Theta$ |
| **`DREAM5`** (`net1`, `net3`, `net4`) | Genome-scale `1,643`–`5,950` genes, `195`–`334` candidate TFs, `536`–`805` microarray chips + `chip_features.tsv` | Directed `TF \t Target \t Score` restricted to candidate TFs (no self-loops); AUROC & AUPR vs. `DREAM5_NetworkInference_GoldStandard_NetworkX.tsv` | **TF-Restricted Genome-Scale Grassmannian `QCI-OSID` + CLR + Ridge TF Regression + Deletion/Overexpression Chip Boost** (sub-second per network; exact $O(n \cdot n_{\mathrm{TF}} \cdot m)$ scaling) |

---

## 2. Phased Implementation Plan (`DRM-1`–`DRM-5`)

| Phase | Deliverables | Owning Files | Verification Gate |
| :--- | :--- | :--- | :--- |
| **`DRM-1`** (Citations & Data) | Add `marbach2010revealing`, `marbach2012wisdom`, `schaffter2011genenetweaver`, `seguraortiz2023geneci` to `docs/citations.bib`; extract DREAM3, DREAM4, and DREAM5 via `geneci extract-data --database [DREAM3\|DREAM4\|DREAM5]` (with open-access Zenodo fallback) | `docs/citations.bib`, `src/geneci/`, `.tmp/dream_data/` | Verified non-empty expression matrices, TF lists, and gold standards for DREAM3, DREAM4, DREAM5 |
| **`DRM-2`** (Grassmannian DREAM Solver) | Implement `sustainablefactory/bio/dream_grassmann_grn.py` (supporting DREAM3, DREAM4, DREAM5 schemas, official 3-column submission writer, exact AUROC/AUPR evaluator, and `RustGrQscGRN` + `QCI-OSID` + dynamic/CLR/ridge ensemble) | `sustainablefactory/bio/dream_grassmann_grn.py`, `sustainablefactory/bio/__init__.py` | Real AUROC/AUPR & wall-clock benchmarks across all DREAM3 (5), DREAM4 (5), and DREAM5 (3 scored) networks |
| **`DRM-3`** (`GENECI` Integration) | Add `GR_QSCGRN`, `QCI_OSID`, and `GRASSMANN_DREAM` to `Technique` enum in `src/geneci/geneci/main.py` with native Python execution (no Docker required) + open-access Zenodo fallback in `extract_data`; add `sustainablefactory/bio/geneci_adapter.py` | `src/geneci/geneci/main.py`, `src/geneci/pyproject.toml`, `sustainablefactory/bio/geneci_adapter.py` | `geneci extract-data` and `geneci infer-network --technique GR_QSCGRN --technique GRASSMANN_DREAM` CLI runs end-to-end |
| **`DRM-4`** (Automated Tests) | Add `tests/test_dream345_and_geneci.py` verifying DREAM3/4/5 loading, submission schema constraints (no self-loops, TF-only for DREAM5, descending sort), AUROC/AUPR check figures, and `geneci` CLI/adapter integration | `tests/test_dream345_and_geneci.py` | `pytest -v tests/test_dream345_and_geneci.py` |
| **`DRM-5`** (Paper Update) | Update `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` with real DREAM3, DREAM4, and DREAM5 AUROC/AUPR tables, wall-clock runtimes, and `GENECI` integration section | `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` | Markdown math/table fixers (`0` findings) + `git diff --check` |
