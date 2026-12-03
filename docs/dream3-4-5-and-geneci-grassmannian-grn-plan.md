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
- **Status:** Implemented & Verified (`DRM-1`–`DRM-5` + Phase 2 `DRM-VRC-1`–`DRM-VRC-4` + Phase 3 `DRM-PROD-1`–`DRM-PROD-4`: tie-invariant `sklearn.metrics` audit, DREAM4 AUROC `0.8580`, DREAM5 `Net3` *E. coli* AUPR `0.1379` (`+20.4%`), `Net4` yeast `0.5598`/`0.0278`, `GENECI` 6 native Grassmannian techniques incl. `GRASSMANN_PRODUCT`, `4/4` `pytest`)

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

---

## 3. Phase 2 Extension: Extended Plabic (`VRC`) & Turner Model `17a` Pole-Free / Non-Gaussian Upgrades (`DRM-VRC-1`–`DRM-VRC-4`)

Building on Section 4.3 of [TSB & BIO-QCI Complexity and Performance Paper](grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md) and our companion `VRC` / Model `17a` monographs ([Kohn–Sham DFT VRC](grassmannian-kohn-sham-dft-complex-plabic-vrc-paper.md), [Quantum Gravity Sufficiency](grassmannian-quantum-gravity-sufficiency-turner-models-paper.md)):

| Phase | Deliverables | Owning Files | Verification Gate |
| :--- | :--- | :--- | :--- |
| **`DRM-VRC-1`** (Rust/PyO3 Signed `VRC` Cut) | Implement `vrc_signed_pole_free_cut` (`py_vrc_signed_pole_free_cut`) over signed $\mathbb{R}$: cuts sign-consistent indirect 2-hop cascades ($S_{ij} \cdot S_{ik} S_{kj} > 0$) while protecting sign-opposite incoherent feed-forward loops (IFFLs near $x_X = -1$) | `src/signals/numerical_adapter/src/bio/gr_qscgrn.rs`, `src/signals/numerical_adapter/src/bio/mod.rs` | `cargo test --features "hdf5 vortex" bio::` verifies IFFL preservation vs. cascade cutting |
| **`DRM-VRC-2`** (Rust/PyO3 Model `17a` Entire Damping) | Implement `entire_exp_dyson_silencing` (`py_entire_exp_dyson_silencing`): replaces rational $(I + \alpha S)^{-1}$ with pole-free Model `17a` entire-function damping $S_{\mathrm{norm}}\exp(-\gamma S_{\mathrm{norm}}^2)$ (`entire_exp_formFactor_no_extra_poles`) | `src/signals/numerical_adapter/src/bio/gr_qscgrn.rs`, `src/signals/numerical_adapter/src/bio/mod.rs` | `cargo test` verifies pole-free convergence even at $\lambda = -1/\alpha$ |
| **`DRM-VRC-3`** (Model `17a` 4-Point Ursell Cumulant) | Implement vectorized `_ursell_4pt_non_gaussian_tf_score` ($u_4(i, j) = \mathbb{E}[Z_i^2 Z_j^2] - (1 + 2 r_{ij}^2)$, `ursellFourPointCumulant`) for DREAM5 + wire `VRC` signed cut & entire damping into DREAM3/4/5 | `sustainablefactory/bio/dream_grassmann_grn.py` | Real DREAM3/4/5 ablation benchmarks verifying AUROC/AUPR stability or gain |
| **`DRM-VRC-4`** (`GENECI` `GRASSMANN_VRC17A` & Tests) | Add `GRASSMANN_VRC17A` native technique to `geneci_adapter.py` & `src/geneci/geneci/main.py`; add `pytest` coverage and update Paper 2 | `sustainablefactory/bio/geneci_adapter.py`, `src/geneci/geneci/main.py`, `tests/test_dream345_and_geneci.py`, `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` | `pytest -v tests/test_dream345_and_geneci.py` + `0` Markdown hygiene findings |

---

## 4. Phase 3 Extension: Product-Grassmannian Taxonomy ($\mathrm{Gr}_{\mathbb{R}}(k_c, N_{\mathrm{chips}}) \times \mathrm{Gr}_{\mathbb{R}}(k_g, N_{\mathrm{genes}})$, $X = L + S$ Background Removal, Latent TFA, & $\mathrm{Gr}_{\mathbb{R}}(3, n)$ 3-Body Synergy) (`DRM-PROD-1`–`DRM-PROD-4`)

Directly applying the real/complex Grassmannian sensor-array taxonomy from Section 1.3 of [Grassmannian Unification & Applications Roadmap](grassmannian-unification-applications-roadmap-paper.md) (`Signals.MultiArrayImaging`, `Signals.DFT` Sec. 18) to genome-scale DREAM5 and multi-modal DREAM4 GRNs:

| Grassmannian Manifold (Roadmap Sec. 1.3) | GRN Biological Mapping (`DREAM3`/`4`/`5`) | Concrete Mechanism Implemented |
| :--- | :--- | :--- |
| **$\mathrm{Gr}_{\mathbb{R}}(k_{\mathrm{bg}}, N_{\mathrm{chips}}) \times \mathrm{Gr}_{\mathbb{R}}(k_{\mathrm{gene}}, N_{\mathrm{genes}})$** (analogous to Hubble $\mathrm{Gr}_{\mathbb{R}}(4, N_{\mathrm{pixels}}) \times \mathrm{Gr}_{\mathbb{R}}(d, \Lambda)$) | Separates low-rank global stress/batch/growth-rate background $L$ from sparse TF-specific regulatory hits $S = Z - L$ | `_product_grassmann_background_and_tfa`: SVD rank-$k_{\mathrm{bg}}$ background projection on chip space + Bass–Ihara CLR on sparse residual $S$ |
| **$\mathrm{Gr}_{\mathbb{R}}(k_{\mathrm{TFA}}, N_{\mathrm{chips}})$** (Latent Regulon Activity) | Recovers constitutively transcribed allosteric TFs (*E. coli* `CRP`/`FNR`, yeast `Gal4`/`Msn2`) whose own mRNA is flat | Projects each TF's top target-regulon module onto chip space to form latent Transcription Factor Activity (`TFA`), fused with mRNA CLR |
| **$\mathrm{Gr}_{\mathbb{R}}(d, \Lambda)$** ($\Lambda = 4$ DREAM4 layers) | Unmixes `wildtype`, `knockouts`, `knockdowns`, and `timeseries` experimental layers without channel bleeding | Already realized in `solve_dream4_network` multi-modal fusion (`0.8580` AUROC) |
| **$\mathrm{Gr}_{\mathbb{R}}(3, n)$ / $\mathrm{Gr}_{\mathbb{C}}(3, 6)$** (3-Plane Plücker Minors) | Captures 3-body combinatorial `AND`/`OR` TF-pair cooperativity $(\mathrm{TF}_a, \mathrm{TF}_b) \to \text{Target}$ | `_gr3n_synergy_tf_score`: vectorized 3×3 Gram/partial-$R^2$ excess over pairwise correlation |

| Phase | Deliverables | Owning Files | Verification Gate |
| :--- | :--- | :--- | :--- |
| **`DRM-PROD-1`** | Product-Grassmannian $X = L + S$ background separation + Latent `TFA` estimator (`_product_grassmann_background_and_tfa`) for DREAM5 | `sustainablefactory/bio/dream_grassmann_grn.py` | Controlled ablation on DREAM5 `Net1`, `Net3` (*E. coli*), `Net4` (*S. cerevisiae*) |
| **`DRM-PROD-2`** | $\mathrm{Gr}_{\mathbb{R}}(3, n)$ 3-plane cooperative TF-pair synergy channel (`_gr3n_synergy_tf_score`) | `sustainablefactory/bio/dream_grassmann_grn.py` | Vectorized `< 200 ms` execution + strict AUROC/AUPR check on DREAM5 |
| **`DRM-PROD-3`** | Native `GENECI` `GRASSMANN_PRODUCT` technique (`geneci_adapter.py`, `src/geneci/geneci/main.py`) | `sustainablefactory/bio/geneci_adapter.py`, `src/geneci/geneci/main.py` | `geneci infer-network --technique GRASSMANN_PRODUCT` passes end-to-end |
| **`DRM-PROD-4`** | Update `tests/test_dream345_and_geneci.py` and Paper 2 ablation/taxonomy table | `tests/test_dream345_and_geneci.py`, `docs/grassmannian-tautochrone-and-bio-qci-complexity-performance-paper.md` | `pytest -v tests/test_dream345_and_geneci.py` + `0` Markdown hygiene findings |
