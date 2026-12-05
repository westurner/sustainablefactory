---
title: "Written Plan: Quantum Tautochrone Soliton Bus Integration and Quantum Biological Simulation (TSB-1–TSB-6 & BIO-1–BIO-7)"
description: "Phased engineering and formal-verification plan implementing all planned works from Quantum-Tautochrone-Soliton-Bus-Integration.md and Quantum-biological-simulation.md across Lean 4 (Signals.SatoGrassmannian, Signals.Bio, & Signals.Pending), Rust/PyO3/WASM (bio submodule), WebGPU/WGSL with Mesa Lavapipe regression tests, Python BPM/CAD and sustainablefactory.bio suites, W3C PROV-O/EARL provenance, and CI."
---

(quantum-tautochrone-soliton-bus-and-biological-simulation-plan)=
# Written Plan: Quantum Tautochrone Soliton Bus Integration & Quantum Biological Simulation

- **Author:** Wes Turner
- **Status:** Implemented & Verified (`TSB-1`–`TSB-6` & `BIO-1`–`BIO-7`)
- **Primary Source Chat Provenance (Extracted via `/chat-code-patches`):**
  - {download}`data/chats/Quantum-Tautochrone-Soliton-Bus-Integration.md <../data/chats/Quantum-Tautochrone-Soliton-Bus-Integration.md>` (`6,247` lines, `sha256: 08d93a0f9073ac8b719b90fe7ee8371d19465a87358e967ebb617812bf465fc3`; `55` fenced code blocks extracted to `.tmp/chat-code-blocks/quantum-tautochrone-soliton-bus-integration/chatpatches.json`; `0` `diff`/`patch` blocks).
  - {download}`data/chats/Quantum-biological-simulation.md <../data/chats/Quantum-biological-simulation.md>` (`3,328` lines, `sha256: 27f5ba3e5954768c5871a87b19a47148a6be43adace54edc72a3183f11661c24`; `29` fenced code blocks extracted to `.tmp/chat-code-blocks/quantum-biological-simulation/chatpatches.json`; `0` `diff`/`patch` blocks).
- **Existing Repository Foundations Reused:**
  - `src/signals/Signals/SatoGrassmannian/SegalWilsonGr24.lean` & `DeterminantBundle.lean` (`UP-1` axiom-free `finiteRankDet` and `gl2ResAlg`)
  - `src/signals/Signals/SolitonBus.lean` (`co2CarbonateChi3CphaseLength`, Stage 3 semi-Dirac soliton bus)
  - `src/signals/Signals/QuantumCausalInference.lean`, `src/signals/Signals/DFT.lean`, `src/signals/Signals/LayerGroups.lean`, `src/signals/Signals/Pending.lean`
  - `src/signals/numerical_adapter/src/{cannon_mask_cad.rs,sato_grassmannian.rs,dft_plabic_vrc.rs,quantum_causal_inference.rs,slavnov_dpp.rs,ebr_benchmark.rs,layer_groups.rs}`
  - `src/signals/kicad/semi_dirac/SolitonBus_SemiDirac_CROW_StarVia_RDMA_QRAM.kicad_vol`

---

## 1. `/chat-code-patches` Extraction Audit & Epistemic Boundaries

Running `tools/extract_chat_code_blocks.py extract` on both chats yielded **84 fenced code blocks** (Lean 4, Rust, Python, WGSL, TypeScript/TSX, Lisp/KiCad, YAML-LD, Makefile, Bash, Markdown, JSON, TOML) and **0 unified-diff (`diff`/`patch`) blocks**. Per `/chat-code-patches` policy, no `git apply` was executed and no raw snippet blocks were blindly copied into target files. Instead, every planned artifact is organized below into falsifiable, test-gated workstreams.

### 1.1 Epistemic & `Signals.Pending` Boundaries

Following the repository's `signals-evidence-modeling` discipline, verified Lean 4 theorems and deterministic numerical check figures prove only the algebraic and algorithmic consequences of their supplied model parameters. They do **not** validate physical hardware or wet-lab biology on their own:

1. **Part A — Quantum Tautochrone Soliton Bus (`TSB`):**
   - **Verified / Machine-Checkable:** Quarter-period harmonic phase lock ($e^{-i\omega T_{\mathrm{arr}}} = -i$), restricted loop-algebra closure (`gl2ResAlg`), axiom-free `UP-1` `finiteRankDet` conjugation invariance, first-order quartic semi-Dirac arrival-time cancellation ($\lambda_4 = -\frac{1}{2}\alpha_4 m_x^{*4}\omega^4$), exact algebraic $5\times$ $\mathrm{CO}_2$-carbonate XPM power-compression ratio (`co2CarbonateChi3CphaseLength` bridge), second-order residual jitter inequality ($\delta T_{\mathrm{res}} < 15\text{ fs} < \frac{1}{2000}\tau_{\mathrm{CdGM}}$), CAD DRC/CBOM schema checks, and GPU-vs-CPU BPM numerical parity.
   - **Pending Hardware Gates (must remain in `Signals.Pending`):** Physical realization of etch-free RTG $20\,\mu\text{eV}$ CdGM vortex mini-gaps, measured $5\times\chi^{(3)}$ $\mathrm{CO}_2$-carbonate Kerr enhancement, $532\text{ nm}$ LCS quartic strain calibration, physical MZM / $\mathbb{Z}_6$ parafermion braiding fidelity ($F > 0.99$), and thermal/sp$^3$-hazard wafer metrology ($105.47\text{ mW} < 110\text{ mW}$).
2. **Part B — Quantum Biological Simulation (`BIO-QCI`):**
   - **Verified / Machine-Checkable:** Exact Klein quadric preservation under $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Lüders–Jeffrey conditioning (`JeffreyKleinQuadric.lean`), generalized $(k,n)$ three-term Grassmann–Plücker preservation (`JeffreyPluckerGeneral.lean`), deterministic numerical invariants across `BIO-QCI-01`–`BIO-QCI-16` (Stiefel orthogonality, Plücker residuals $< 10^{-12}$, QCI-OSID Zero-One Law jump at $m = k$, exact AKNS $L^2$ norm $4(\eta_1 + \eta_2)$, strong-coupling cooperativity $C$, Boltzmann-to-Hill occupancy coupling, and 80 layer-group orbifold equivariance).
   - **Pending Experimental / Clinical Gates (must remain in `Signals.Pending`):** Wet-lab CRISPRi / Perturb-seq validation, causal ground-truth verification on biological scRNA-seq datasets (beyond observational `QuantumGRN` Pearson residuals), ab initio solvent/entropic calibration for Zif268–5mCpG $\Delta\Delta G_{\mathrm{bind}}$, closed-loop Landauer/bath calorimetry for any biological Mpemba entropy-siphoning claim, and clinical/diagnostic amyloid biosensor or IDP condensate claims.

### 1.2 Workspace Path Alignment Notes

Neither `runtests.sh`, `web/`, nor `scripts/` currently exists at the repository root. During implementation, keep workspace layout clean and consistent with existing conventions:
- Lean 4 modules live under `src/signals/Signals/SatoGrassmannian/` (for Part A `MetaplecticTautochrone`) and `src/signals/Signals/Bio/` (`Signals.Bio` umbrella `src/signals/Signals/Bio.lean` for Part B biological applications), with tests in `src/signals/SignalsTests.lean` and `@[blueprint]` nodes in `src/signals/SignalsPending.lean`.
- Rust/PyO3 modules live under `src/signals/numerical_adapter/src/` (Part A) and a dedicated `bio` submodule `src/signals/numerical_adapter/src/bio/` (`pub mod bio;` in `src/lib.rs`, with integration tests in `src/signals/numerical_adapter/tests/`).
- Python modules live under `sustainablefactory/` (Part A BPM/CAD) and a dedicated `bio` subpackage `sustainablefactory/bio/` (Part B `BIO-QCI` engines & provenance), with `pytest` suites under `tests/`.
- WebGPU shaders and React Three Fiber viewer components live under `web/shaders/` and `web/components/`.

---

## 2. Part A: Quantum Tautochrone Soliton Bus Integration (`TSB-1` through `TSB-6`)

Source: `data/chats/Quantum-Tautochrone-Soliton-Bus-Integration.md` (lines `1–6247`, `55` extracted blocks).

### `TSB-1`: Lean 4 Formalization, Blueprint Annotations, & Regression Tests
- **Source provenance:** Blocks `001` (lines `97–197`), `005` (lines `697–736`), `047`–`049` (lines `5609–5883`), `051`–`052` (lines `5905–6019`).
- **Target files:**
  - `src/signals/Signals/SatoGrassmannian/MetaplecticTautochrone.lean` (new; imported in `src/signals/Signals/SatoGrassmannian.lean`)
  - `src/signals/SignalsTests.lean` (`MetaplecticTautochroneTests`)
  - `src/signals/SignalsPending.lean` (`MetaplecticTautochroneBlueprint`)
  - `src/signals/Signals/Pending.lean` (`TautochroneSolitonBusPendingBoundary`)
- **Deliverables (zero `sorry`, zero custom axioms):**
  1. Quarter-period focal phase lock: `tautochrone_focal_phase_eq_neg_I` ($e^{-i\omega T_{\mathrm{arr}}} = -i$ at $T_{\mathrm{arr}} = \frac{\pi}{2\omega}$).
  2. Restricted loop algebra closure: `TautochroneGenerator.propagator_mem_gl2` in `gl2ResAlg`.
  3. Axiom-free `UP-1` determinant invariance: `finiteRankDet_tautochrone_conj_eq` on arbitrary infinite-dimensional Hilbert spaces.
  4. First-order semi-Dirac quartic non-parabolicity cancellation: `quarticTrimCoeff`, `semiDiracPerturbedFreq_eq_base_of_quarticTrim`, `semiDirac_tautochrone_arrival_time_invariant`.
  5. $\mathrm{CO}_2$-carbonate $5\times\chi^{(3)}$ XPM power compression for $\mathbb{Z}_6$ parafermions: `cphaseLength`, `z6XpmControlPower`, `z6_phase_length_matches_cphaseLength`, `z6XpmControlPower_co2_carbonate_fivefold`, `z6XpmControlPower_co2_carbonate_lt`, plus definitional bridge `cphaseLength_eq_co2CarbonateChi3CphaseLength` and `z6_phase_length_matches_solitonBus_co2Carbonate` to `Signals.SolitonBus.co2CarbonateChi3CphaseLength`.
  6. Second-order residual jitter vs. $32.9\text{ ps}$ CdGM mini-gap (`ω₀ = 20 μeV`): `secondOrderQuarticResidualJitter_lt_cdgmCoherenceTime` and concrete Stage 3 bound `stage3_semiDirac_residual_jitter_lt_cdgm_minigap` ($\delta T_{\mathrm{res}} < 15\text{ fs}$, $2000\times \delta T_{\mathrm{res}} < 32.9\text{ ps} < \tau_{\mathrm{CdGM}}$).
  7. Five `@[blueprint]` nodes in `SignalsPending.lean` and regression examples in `SignalsTests.lean`.
- **Gate:** `cd src/signals && lake build Signals.SatoGrassmannian.MetaplecticTautochrone Signals.SatoGrassmannian.SegalWilsonGr24 SignalsPending SignalsTests` and `make signals_build`.

### `TSB-2`: Rust/PyO3 Solvers, Stage 3 CAD/EDA, `.kicad_vol`, CBOM YAML-LD, & USDZ 3D Export
- **Source provenance:** Blocks `002` (lines `235–409`), `006` (lines `741–875`), `008`–`009` (lines `978–1096`), `011` (lines `1224–1336`), `028`–`029` (lines `3325–3508`), `037` (lines `4475–4510`).
- **Target files:**
  - `src/signals/numerical_adapter/Cargo.toml` (add `wgpu`, `bytemuck`, `image`, `image-compare`, `oxideav-usdz` under appropriate feature/dev-dep gates)
  - `src/signals/numerical_adapter/src/tautochrone_bus_bench.rs` (2-soliton arrival jitter collapse & `finiteRankDet` stability benchmark)
  - `src/signals/numerical_adapter/src/cannon_mask_cad.rs` (`TautochroneWaistSpec` polygon taper, Klein gates, Stage 4 $C_8$ star-via, DRC checks)
  - `src/signals/numerical_adapter/src/tautochrone_usdz_export.rs` (`oxideav-usdz` uncompressed `.usdz` exporter for Stage 3 taper + HSV-colored 3-petal OAM isosurface)
  - `src/signals/numerical_adapter/src/sato_grassmannian.rs` & `lib.rs` (PyO3 bindings: `TautochroneWaistSpec`, `py_export_tautochrone_oam_usdz`)
  - `src/signals/kicad/semi_dirac/SemiDirac_Tautochrone_FocalWaist_C8_Coupler.{gds,kicad_mod,kicad_vol,_CBOM.yaml-ld}` ($0$ $sp^3$ hazards, $105.47\text{ mW} < 110\text{ mW}$, IOF/EMMO/PROV-O CBOM)
- **Gate:** `cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --release --lib` and `maturin develop --manifest-path src/signals/numerical_adapter/Cargo.toml --release --features extension-module`.

### `TSB-3`: Python (1+1)D & (2+1)D BPM, $\mathrm{CO}_2$-Carbonate XPM, Lindblad Fidelity, & CAD Suites
- **Source provenance:** Blocks `003`–`004` (lines `412–675`), `007` (lines `883–969`), `010` (lines `1115–1216`), `012`–`017` (lines `1344–2263`), `022` (lines `2985–3057`), `030` (lines `3516–3634`), `038` (lines `4513–4554`).
- **Target files:**
  - `sustainablefactory/tautochrone_focal_waist_cad.py` (Calma GDSII v6.0 + KiCAD v8 `.kicad_mod` generator)
  - `sustainablefactory/bpm_tautochrone_waist.py` ((1+1)D quartic-compensated split-step Fourier BPM)
  - `sustainablefactory/bpm_lindblad_braid.py` (BPM-coupled RK4 Lindblad master equation for MZM $d=2$ & $\mathbb{Z}_6$ $d=6$ gate fidelity, $F > 0.99$ at $D_{\mathrm{it}} = 10^{10}\text{ cm}^{-2}\text{eV}^{-1}$)
  - `sustainablefactory/bpm_tautochrone_oam_3d.py` ((2+1)D helical OAM BPM across $\ell \in [-24, +24]$)
  - `sustainablefactory/bpm_tautochrone_oam_superposition.py` ((2+1)D $(\ell_1=1, \ell_2=4)$ 3-petal interferometric phase-readout BPM)
  - `sustainablefactory/bpm_tautochrone_xpm_calibration.py` (coupled signal + $\ell_{\mathrm{ctrl}}=4$ control XPM solver verifying $5.0\times$ power compression across $\mathbb{Z}_6$ cycle)
  - `scripts/generate_tautochrone_golden.py` (generates `tests/golden/tautochrone_sig_out.{f32,png}`)
  - `tests/test_tautochrone_soliton_bus_integration.py`, `tests/test_bpm_tautochrone_oam_3d.py`, `tests/test_bpm_oam_superposition.py`, `tests/test_bpm_xpm_calibration.py`, `tests/test_tautochrone_usdz_export.py`
- **Gate:** `pytest -v tests/test_tautochrone_*.py tests/test_bpm_*.py` passes 100%.

### `TSB-4`: WebGPU/WGSL Compute Shaders, Subgroup OAM Reduction, R3F Viewer, & Vitest
- **Source provenance:** Blocks `018`–`021` (lines `2274–2975`), `033`–`034` (lines `4103–4209`), `039`–`041` (lines `4562–5305`), `045`–`046` (lines `5512–5601`).
- **Target files:**
  - `web/shaders/tautochrone_fft_radix2.wgsl` (Radix-2 Stockham 2D FFT compute pass)
  - `web/shaders/tautochrone_bpm_step.wgsl` (Semi-Dirac kinetic half-step + coupled $\mathrm{CO}_2$-carbonate XPM pass)
  - `web/shaders/tautochrone_oam_reduce.wgsl` (4th-order centered finite difference + two-level `subgroupAdd` reduction for $\langle \hat{L}_y \rangle$ and total power with 512-byte partial readback)
  - `web/components/TautochroneBpmRunner.ts` (WebGPU host runner with `subgroups` feature detection, CPU fallback, and `THREE.DataTexture` packing)
  - `web/components/TautochroneOamViewer.tsx` (React Three Fiber interactive 3-petal waist viewer + live OAM HUD)
  - `web/components/__tests__/TautochroneBpmRunner.test.ts` (Vitest unit suite for texture packing and CPU OAM fallback)
- **Gate:** `naga --validate web/shaders/tautochrone_*.wgsl` (0 errors) and `npx vitest run web/components/__tests__/TautochroneBpmRunner.test.ts`.

### `TSB-5`: Offscreen `wgpu` + Mesa Lavapipe Visual-Regression & Subgroup OAM Tests
- **Source provenance:** Blocks `031`–`032` (lines `3640–4086`), `036` (lines `4296–4466`).
- **Target files:**
  - `src/signals/numerical_adapter/tests/wgpu_tautochrone_visual_regression.rs`
- **Acceptance criteria:**
  - Runs headless under Mesa Lavapipe (`VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.x86_64.json`, `WGPU_BACKEND=vulkan`).
  - Complex & intensity rel-$L_2 < 5 \times 10^{-3}$ against `tests/golden/tautochrone_sig_out.f32`.
  - `image-compare` hybrid SSIM $> 0.995$ against `tests/golden/tautochrone_sig_out.png`.
  - On-GPU subgroup reduction matches reference $\langle \hat{L}_y \rangle \approx 2.5$ within $\lvert\langle L_y \rangle_{\mathrm{gpu}} - \langle L_y \rangle_{\mathrm{ref}}\rvert < 2 \times 10^{-3}$.

### `TSB-6`: 8-Stage Build/CI Pipeline & Paper Documentation
- **Source provenance:** Blocks `023`–`027` (lines `3064–3317`), `042` (lines `5313–5376`), `053`–`055` (lines `6026–6234`).
- **Target files:**
  - `Makefile` (`tautochrone_lean`, `tautochrone_wgsl`, `tautochrone_rust`, `tautochrone_pyo3`, `tautochrone_golden`, `tautochrone_pytest`, `tautochrone_vitest`, `tautochrone_lavapipe`, `tautochrone_all`, `tautochrone_fast`)
  - `runtests.sh` (single-source-of-truth wrapper delegating to `make tautochrone_all` / `make tautochrone_fast`)
  - `.github/workflows/tautochrone-ci.yml` (Lean 4, `naga`, Rust/`maturin`, Python `pytest`, Node 20 `vitest`, Mesa Lavapipe `wgpu`)
  - `docs/grassmannian-quantum-tautochrone-soliton-bus-section.md` (MyST paper section + Mermaid diagram + artifact traceability matrix + JSON-LD provenance)
- **Gate:** `make tautochrone_all`, math/table hygiene audits (`0` findings), `make -C docs html`, and `git diff --check`.

---

## 3. Part B: Quantum Biological Simulation (`BIO-1` through `BIO-7`, Benchmarks `BIO-QCI-01`–`BIO-QCI-16`)

Source: `data/chats/Quantum-biological-simulation.md` (lines `1–3328`, `29` extracted blocks).

### 3.1 Master Benchmark Specification Matrix (`BIO-QCI-01` through `BIO-QCI-16`)

| ID | Biological Target | Grassmannian / Mathematical Engine | Implementation Track | Primary Deterministic Check Figures |
| :--- | :--- | :--- | :--- | :--- |
| **`BIO-QCI-01`** | 3-Gene Repressilator (`TetR`, `λcI`, `LacI`) + CRISPRi | $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plabic VRC + RK4 Hill-ODE + Lüders–Jeffrey conditioning | `BIO-2`, `BIO-5` | $\|Q_4(W')\| < 10^{-12}$, $\|W'W'^\dagger - I_2\|_F < 10^{-12}$, $p'_{\text{TetR}} = (1-\eta)p_{\text{TetR}}$ ($\pm 10^{-9}$), $[\text{TetR}]_{\text{pert}}/[\text{TetR}]_{\text{ctrl}} \in [0.15, 0.55]$ |
| **`BIO-QCI-02`** | One-Shot GRN Identification | QCI-OSID Zero-One Law (rank-$k$ Jacobian) + 6-Ch QFIM ($F_{\mu\nu} = 4g^{\mathrm{FS}}_{\mu\nu}$) | `BIO-2`, `BIO-5` | `identifiable == False` for $m < k=4$, `True` for $m \ge 4$; rel-err $> 0.20$ ($m<4$) and $< 10^{-7}$ ($m \ge 4$); QFIM symmetric PSD; $\sum w_c = 1$ |
| **`BIO-QCI-03`** | Zif268–5mCpG Epigenetic TF–DNA Binding | `QCI-GXC` + `MADNESS MRA-PNO` + `Tequila` UpCCGSD VQE | `BIO-3`, `BIO-5` | Exact $0.0\text{ kcal/mol}$ BSSE; $E_{\mathrm{VQE}} \le E_{\mathrm{HF}} + 10^{-6}\text{ Ha}$; $\|\nabla_{\mathrm{Gr}}\mathcal{L}\|_\infty < 10^{-4}\text{ Ha}$; $\|\Delta\Delta G_{\mathrm{bind}}\| \in [0.2, 4.5]\text{ kcal/mol}$ |
| **`BIO-QCI-04`** | $\beta$-Hairpin Quantum Mpemba Folding | $\mathrm{Gr}_{\mathbb{C}}(3,12)$ GKSL Lindblad RK2 (`gksl_mpemba.wgsl`) + Givens $U_{\mathrm{siphon}}$ | `BIO-2`, `BIO-5` | $\|\operatorname{Tr}(\rho)-1\| < 10^{-5}$; $\|\rho - \rho^\dagger\|_F < 10^{-5}$; trap overlap $< 0.15\times$ baseline; Mpemba trace-distance crossover $\exists t^* > 0$ |
| **`BIO-QCI-05`** | Davydov $\alpha$-Helix Amide-I $N$-Soliton | $\mathrm{Gr}_{\ge 0}(2,4)$ 2-component AKNS Cauchy-Gram Hirota $\tau$-function | `BIO-3`, `BIO-5` | Exact $L^2$ norm $= 4(\eta_1 + \eta_2) = 4.8000$ ($\pm 5\times 10^{-3}$); time invariance $< 10^{-4}$; $\|\tau(x,t)\| \ge 1.0$; peak H-bond strain $\in [10^{-12}, 5\times 10^{-11}]$ |
| **`BIO-QCI-06`** | Amyloid Cross-$\beta$ Polariton Biosensor | $\mathrm{Gr}_{\mathbb{C}}(2,6)$ 6-mode moiré graphene polariton VSC ($1625\text{ cm}^{-1}$) | `BIO-2`, `BIO-5` | Stiefel error $< 10^{-12}$; all 15 $\mathrm{Gr}_{\mathbb{C}}(2,6)$ Plücker relations $< 10^{-12}$; $C(0.25) = 4.033 \pm 10^{-3}$, $C(1.0) = 16.133 \pm 10^{-3}$; $\Delta\omega_R(1.0) \in [40, 50]\text{ cm}^{-1}$; $F_{f_\beta} > 0$ |
| **`BIO-QCI-07`** | Single-Cell GRN Inference (`QuantumGRN` Parity) | `Gr-qscGRN` ($\mathrm{Gr}_{\mathbb{C}}(k,n)$ + QCI-OSID + QFIM natural gradient) | `BIO-3`, `BIO-5` | Polynomial $\mathcal{O}(n^2 k)$ scaling on `expr_matrix_pearsonresidual_*.txt`; Stiefel/Plücker invariants $< 10^{-12}$; KL/edge parity with `qscGRN` |
| **`BIO-QCI-08`** | Multiscale Epigenetic GRN Perturbation Bridge | `BIO-QCI-03` $\Delta\Delta G_{\mathrm{bind}} \to$ Hill occupancy $\to$ signed `Gr-qscGRN` Jeffrey update | `BIO-3`, `BIO-4`, `BIO-5` | Neutral control ($\Delta\Delta G = 0 \implies \rho_{\mathrm{occ}} = 1$, identity map); repelled TF ($\Delta\Delta G > 0 \implies \rho_{\mathrm{occ}} < 1$); methyl-reader ($\Delta\Delta G < 0 \implies \rho_{\mathrm{occ}} > 1$); PROV-O + EARL JSON-LD valid |
| **`BIO-QCI-09`** | Non-Markovian Chromatin Hysteresis & Pol II Pausing | Time-Linear `G-GKBA` (Problem 04) on $\mathrm{Gr}_{\mathbb{C}}(k,n)$ | `BIO-6` | $\mathcal{O}(T)$ wall-clock scaling; exact Markovian limit as memory kernel $\tau_m \to 0$; Stiefel error $< 10^{-12}$ |
| **`BIO-QCI-10`** | Combinatorial CRISPRi/a Perturb-Seq Panel Design | Adaptive `G-EBR` + Slavnov DPP repulsion + QFIM transverse Hessian halting | `BIO-6` | Strictly higher submodular diversity vs. random/greedy; QFIM Hessian halting triggers near $m \approx k$ |
| **`BIO-QCI-11`** | Cell-Fate Bifurcation & EMT Tipping-Point Detection | Gauge-invariant non-Abelian Berry Curvature (`G-TBC`, Problem 05) on $\mathrm{Gr}_{\mathbb{C}}(k,n)$ | `BIO-6` | $U(k)$ gauge invariance under $W \mapsto UW$; peak $\operatorname{Tr}(\Omega)$ aligns with saddle-point bifurcation ($\Delta t < 0.05$) |
| **`BIO-QCI-12`** | Cellular Reprogramming Metabolic / ATP Cost Bounds | Landauer–Bures geodesic length $\mathcal{L}_{\mathrm{FS}}$ + DDF/NTGS spatial transcriptomics | `BIO-6` | Triangle inequality on $\mathcal{L}_{\mathrm{FS}}$; non-negative closed-loop entropy-siphoning accounting |
| **`BIO-QCI-13`** | Knotted Proteins ($3_1$ Trefoil) & Slipknot Barriers | Twistor-spinor / Hopf parameterization & Plücker vortex-loop invariants on $\mathrm{Gr}_{\mathbb{C}}(2,4)$ | `BIO-7` | Gauss linking / writhe integer invariance under ambient isotopy; Klein quadric residual $< 10^{-12}$ |
| **`BIO-QCI-14`** | Cross-$\beta$ Amyloid Steric-Zipper Polymorphs | 8 Sawaya–Eisenberg classes on 80 crystallographic layer-group orbifolds of $\mathcal{Q}_4$ (`G-EBR`) | `BIO-2`, `BIO-5` | Exact equivariance under layer-group generators; Stiefel & Klein quadric $< 10^{-12}$; energy ranking separates parallel vs. antiparallel $\beta$-sheets |
| **`BIO-QCI-15`** | IDP Liquid–Liquid Phase Separation & Condensate Aging | DDF shear-thickening hydrodynamics + 4D Normed Tensor Gaussian Splats (`NTGS`) | `BIO-7` | Mass/volume conservation of 4D splat density; dilatant viscosity jump at sticker percolation threshold |
| **`BIO-QCI-16`** | Cryptic Pockets, Excited Ensembles, & Chaperonin Cages | Adaptive `G-EBR` + Slavnov DPP + Metaplectic Tautochrone confinement + `G-IEP` | `BIO-7` | Strictly higher pairwise RMSD / Fubini–Study diversity than unrepulsed sampling; QFIM Hessian halting convergence |

---

### `BIO-1`: Lean 4 Formalization (`Signals.Bio`) of Lüders–Jeffrey Plücker Preservation & Pending Contracts
- **Source provenance:** Blocks `007` (lines `766–873`), `008` (lines `913–1042`).
- **Target files:**
  - `src/signals/Signals/Bio.lean` (umbrella module imported in `src/signals/Signals.lean`)
  - `src/signals/Signals/Bio/JeffreyKleinQuadric.lean` (new; namespace `Signals.Bio`)
  - `src/signals/Signals/Bio/JeffreyPluckerGeneral.lean` (new; namespace `Signals.Bio`)
  - `src/signals/Signals/Pending.lean` (`QuantumBiologicalSimulationPendingBoundary`)
  - `src/signals/SignalsTests.lean` (regression examples for `Signals.Bio.JeffreyKleinQuadric` and `Signals.Bio.JeffreyPluckerGeneral`)
- **Deliverables (zero `sorry`, zero custom axioms):**
  1. `Signals.Bio.JeffreyKleinQuadric`: `Frame24`, `plucker`, `kleinQuadricPoly`, `klein_quadric_identity`, `ludersJeffreyUpdate`, `plucker_ludersJeffrey_covariant`, `kleinQuadric_ludersJeffrey_homogeneous`, `ludersJeffrey_preserves_kleinQuadric`, `jeffreyWeights_prod_eq_alpha_beta_cubed`, plus Modified Gram–Schmidt invertibility ($\det G \ne 0$) so the projective Plücker point $[W'] \in \mathbb{P}^5$ is non-degenerate.
  2. `Signals.Bio.JeffreyPluckerGeneral`: arbitrary $(k, n)$ `Frame k n`, `pluckerK`, `ludersJeffreyUpdateK`, `pluckerK_ludersJeffrey_covariant`, $(k-2)$-core `prependTwo` three-term Grassmann–Plücker polynomial, homogeneous scaling theorem, and preservation theorem.
  3. Optional bridge lemma connecting `QCI-OSID` rank-$k$ exact recovery ($m \ge k$, $\operatorname{range}(A^T) \subseteq \operatorname{range}(X)$) to `Signals.QuantumCausalInference`.
- **Gate:** `make signals_build` passes with zero errors and zero `sorry`.

### `BIO-2`: Core Rust/WASM/PyO3 (`bio` Submodule) & WGSL Biological Simulation Engines (`BIO-QCI-01`, `02`, `04`, `06`, `14`)
- **Source provenance:** Blocks `001`–`002` (lines `123–433`), `005`–`006` (lines `587–733`), `009` (lines `1144–1269`), `015` (lines `1630–1808`), `028` (lines `3038–3283`).
- **Target files (under `src/signals/numerical_adapter/src/bio/`):**
  - `src/bio/mod.rs` (submodule root registered via `pub mod bio;` in `src/lib.rs`, exposing PyO3 submodule/classes)
  - `src/bio/repressilator_plabic_vrc.rs` (`Gr24RepressilatorSim` + PyO3 wrapper, `BIO-QCI-01`)
  - `src/bio/qci_osid_grn.rs` (`QciOsidGrnEngine`: rank-$k$ recovery + 6-channel QFIM probe weights, `BIO-QCI-02`)
  - `web/shaders/gksl_mpemba.wgsl` + `src/bio/mpemba_optimizer.rs` (`mpemba_hairpin_wgpu`: RK2 GKSL Lindblad propagator + Givens $U_{\text{siphon}}$ spectral optimizer, `BIO-QCI-04`)
  - `src/bio/moire_polariton_biosensor.rs` (`MoirePolaritonGr26`: 6-mode $\mathrm{Gr}_{\mathbb{C}}(2,6)$ amyloid VSC biosensor, `BIO-QCI-06`)
  - `src/bio/amyloid_orbifold_gebr.rs` (8 Sawaya–Eisenberg steric-zipper classes on 80 layer-group orbifolds of $\mathcal{Q}_4$, reusing `crate::layer_groups`, `BIO-QCI-14`)
  - Register `bio` PyO3 submodule (`signals_numerical_adapter.bio`) and classes in `src/lib.rs`.
- **Gate:** `cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --release`, `naga --validate web/shaders/gksl_mpemba.wgsl`, and `maturin develop --release --features extension-module`.

### `BIO-3`: Python (`sustainablefactory.bio`) Multiscale Quantum Chemistry, Davydov AKNS, & `Gr-qscGRN` Engines (`BIO-QCI-03`, `05`, `07`, `08`)
- **Source provenance:** Blocks `004` (lines `486–578`), `010`–`011` (lines `1272–1382`), `018` (lines `1940–2083`), `020` (lines `2194–2320`), `022`–`023` (lines `2400–2579`).
- **Target files (under `sustainablefactory/bio/`):**
  - `sustainablefactory/bio/__init__.py`
  - `sustainablefactory/bio/qci_gxc_zif268_benchmark.py` (`Tequila` + `MADNESS MRA-PNO` Zif268–5mCpG active-site UpCCGSD VQE benchmark with synthetic 6e/6o fallback and 12e/12o MADNESS import, `BIO-QCI-03`)
  - `sustainablefactory/bio/davydov_akns_sato.py` (`SatoAknsDavydovSolver`: $\mathrm{Gr}_{\ge 0}(2,4)$ 2-component AKNS $N$-soliton Hirota $\tau$-function, `BIO-QCI-05`)
  - `sustainablefactory/bio/gr_qscgrn.py` (`GrQscGRN`: drop-in solver for `cailab-tamu/QuantumGRN` Pearson-residual scRNA-seq datasets, `BIO-QCI-07`)
  - `sustainablefactory/bio/gr_qscgrn_epigenetic.py` (`EpigeneticGrQscGRN`: $\Delta\Delta G_{\mathrm{bind}} \to$ Hill occupancy $\to$ signed Lüders–Jeffrey conditioning for global and locus-specific CpG methylation, `BIO-QCI-08`)
  - `sustainablefactory/bio/run_multiscale_epigenetic_grn.py` (3-stage end-to-end CLI with `--prov-out`)
- **Gate:** CLI smoke run on synthetic NF-$\kappa$B / 7-gene dataset completes cleanly and produces deterministic JSON outputs.

### `BIO-4`: W3C PROV-O + EARL JSON-LD Provenance & SHACL Validation
- **Source provenance:** Blocks `024`–`027` (lines `2599–2867`).
- **Target files:**
  - `sustainablefactory/bio/provenance_earl.py` (W3C PROV-O + EARL JSON-LD emitter wired into `sustainablefactory/bio/run_multiscale_epigenetic_grn.py`)
  - `schema/bio_qci_provenance_shapes.ttl` (W3C SHACL shapes validating emitted PROV-O + EARL graphs)
  - `tests/test_provenance_earl.py` (schema + `pyshacl` validation of all 3 stages)
- **Gate:** `pytest -v tests/test_provenance_earl.py` passes with 0 SHACL violations.

### `BIO-5`: Parameterized `rstest` & `pytest` Verification Suites (`BIO-QCI-01`–`08`, `14`)
- **Source provenance:** Blocks `003` (lines `436–478`), `012`–`014` (lines `1422–1600`), `016`–`017` (lines `1814–1901`), `019` (lines `2094–2154`), `021` (lines `2331–2382`), `029` (lines `3289–3319`).
- **Target files:**
  - `src/signals/numerical_adapter/Cargo.toml` (`rstest = "0.23"` in `[dev-dependencies]`)
  - `src/signals/numerical_adapter/tests/bio_qci_check_figures.rs` (`BIO-QCI-01`, `02`, `04`)
  - `src/signals/numerical_adapter/tests/bio_qci_06_check_figures.rs` (`BIO-QCI-06`)
  - `tests/test_gr24_repressilator.py`, `tests/test_bio_qci_suite.py`, `tests/test_bio_qci_06.py`, `tests/test_bio_qci_07_quantumgrn.py`, `tests/test_bio_qci_08_epigenetic_bridge.py`, `tests/test_bio_qci_14_amyloid_orbifold.py`
  - Optional Hypothesis property-based fuzz tests for arbitrary $\mathrm{Gr}_{\mathbb{C}}(k,n)$ frames and multi-channel Jeffrey updates.
- **Gate:** Unified Rust + Python run (`cargo test --release --tests` and `pytest -v tests/test_bio_qci_*.py tests/test_gr24_repressilator.py tests/test_provenance_earl.py`) passes 100%.

### `BIO-6`: Unification-Driven GRN Extension Benchmarks (`BIO-QCI-09`–`BIO-QCI-12`)
- **Source provenance:** `data/chats/Quantum-biological-simulation.md` lines `2875–2957`.
- **Deliverables:**
  1. **`BIO-QCI-09` (Time-Linear `G-GKBA`):** Extend `src/signals/numerical_adapter/src/dft_plabic_vrc.rs` (`G-GKBA`) to model non-Markovian chromatin hysteresis and RNA Pol II pausing in `Gr-qscGRN` with $\mathcal{O}(T)$ scaling and exact Markovian limit recovery.
  2. **`BIO-QCI-10` (Adaptive `G-EBR` + Slavnov DPP):** Reuse `src/slavnov_dpp.rs` and `src/ebr_benchmark.rs` for combinatorial multi-gene CRISPRi/a Perturb-seq panel selection with QFIM transverse Hessian halting.
  3. **`BIO-QCI-11` (Topological Berry Curvature `G-TBC`):** Gauge-invariant non-Abelian Berry curvature $\Omega_{\mu\nu}$ calculator on $\mathrm{Gr}_{\mathbb{C}}(k,n)$ detecting cell-fate bifurcations / EMT tipping points along single-cell trajectories.
  4. **`BIO-QCI-12` (Landauer–Bures Bounds & DDF/NTGS Spatial Transcriptomics):** Compute Fubini–Study / Bures–Wasserstein geodesic bounds $\mathcal{L}_{\mathrm{FS}}$ on `EpigeneticGrQscGRN` reprogramming cocktails, coupled with DDF/NTGS spatial tissue fields.
- **Gate:** Parameterized `rstest` and `pytest` check-figure suites plus W3C EARL reports for `BIO-QCI-09`–`12`.

### `BIO-7`: Unification-Driven Protein-Folding Extension Benchmarks (`BIO-QCI-13`, `15`, `16`)
- **Source provenance:** `data/chats/Quantum-biological-simulation.md` lines `2959–3035`.
- **Deliverables:**
  1. **`BIO-QCI-13` (Twistor-Spinor / Plücker Backbone Knotting):** Map $C_\alpha$ Frenet–Serret frames onto $\mathrm{Gr}_{\mathbb{C}}(2,4)$ and verify Gauss linking / writhe invariance on trefoil ($3_1$) vs. unknotted chains.
  2. **`BIO-QCI-15` (DDF Hydrodynamics + 4D `NTGS`):** Couple DDF shear-thickening viscosity to 4D Normed Tensor Gaussian Splats (`orbital_splat.rs`) for IDP LLPS and viscoelastic condensate aging.
  3. **`BIO-QCI-16` (Adaptive `G-EBR` + Slavnov DPP + Metaplectic Tautochrone Confinement + `G-IEP`):** Reuse `slavnov_dpp.rs`, `ebr_benchmark.rs`, and Part A's `MetaplecticTautochrone` confining potential for cryptic-pocket ensemble discovery, GroEL/GroES chaperonin collapse-time modeling, and sparse restraint Hamiltonian reconstruction (`G-IEP`).
- **Gate:** Parameterized `rstest` and `pytest` check-figure suites plus W3C EARL reports for `BIO-QCI-13`, `15`, `16`.

---

## 4. Cross-Track Synergies, Execution Order, & Commit Roadmap

### 4.1 Direct Mathematical & Infrastructure Bridges Between Part A and Part B
1. **Shared `Signals.SatoGrassmannian` & `Signals.Bio` Core:** Part A extends `src/signals/Signals/SatoGrassmannian/` (`MetaplecticTautochrone.lean`) and Part B introduces `src/signals/Signals/Bio/` (`Bio.lean`, `JeffreyKleinQuadric.lean`, `JeffreyPluckerGeneral.lean`) on top of `SegalWilsonGr24.lean` and `DeterminantBundle.lean` with zero `sorry` and zero custom axioms.
2. **Shared WebGPU / WGSL / Lavapipe Harness:** Both Part A (`tautochrone_*.wgsl`) and Part B (`gksl_mpemba.wgsl`) share `naga --validate` static checks and offscreen Mesa Lavapipe `wgpu` regression testing.
3. **Metaplectic Tautochrone $\leftrightarrow$ Chaperonin Folding Bridge:** Part A's isochronous harmonic/quartic-trimmed confinement directly feeds Part B's `BIO-QCI-04` (Mpemba folding) and `BIO-QCI-16` (GroEL/GroES cavity confinement).
4. **Unified Provenance:** Part A emits IOF/EMMO/PROV-O CBOM YAML-LD (`_CBOM.yaml-ld`); Part B emits W3C PROV-O + EARL JSON-LD (`sustainablefactory/bio/provenance_earl.py`) with SHACL validation.

### 4.2 Recommended Commit Sequence

| Order | Prefix & Scope | Workstreams | Primary Verification Gate |
| :--- | :--- | :--- | :--- |
| 1 | `PRO:` Written implementation plan (this document + `plan-index.md` + `_toc.yml`) | Plan | `make -C docs html` & `git diff --check` |
| 2 | `ENH:` Lean 4 `MetaplecticTautochrone`, `Signals.Bio` (`JeffreyKleinQuadric`, `JeffreyPluckerGeneral`), `SignalsPending`, `SignalsTests` | `TSB-1`, `BIO-1` | `make signals_build` (0 `sorry`, 0 custom axioms) |
| 3 | `ENH:` Rust/PyO3 Soliton Bus CAD/bench/USDZ & `bio` submodule (`BIO-QCI-01`, `02`, `04`, `06`, `14`) engines | `TSB-2`, `BIO-2` | `cargo test --release` & `maturin develop --release` |
| 4 | `ENH,TST:` Python BPM/XPM/Lindblad/CAD & `sustainablefactory.bio` (`BIO-QCI-03`, `05`, `07`, `08`) + PROV-O/EARL suites | `TSB-3`, `BIO-3`, `BIO-4`, `BIO-5` | `pytest -v` + `cargo test --release --tests` |
| 5 | `ENH,TST:` WebGPU/WGSL shaders, R3F viewer, Vitest, & Lavapipe offscreen visual regression | `TSB-4`, `TSB-5` | `naga --validate`, `vitest`, Lavapipe `wgpu` test |
| 6 | `ENH,TST:` Unification GRN (`BIO-QCI-09`–`12`) & Protein Folding (`BIO-QCI-13`, `15`, `16`) benchmarks under `bio` submodules | `BIO-6`, `BIO-7` | `rstest` + `pytest` + SHACL/EARL reports |
| 7 | `BLD,DOC:` 8-stage `Makefile`, `runtests.sh`, `.github/workflows/tautochrone-ci.yml`, & companion MyST paper sections | `TSB-6` | `make tautochrone_all`, `make -C docs html`, `git diff --check` |
| 8 | `ENH,TST,DOC:` Phase 7 Cross-Track Unification: Rust/PyO3 `RustGrQscGRN` (`O(n^2 k)`), `BIO-QCI-03` HDF5 (`hdf5-pure`) + Vortex/Arrow I/O, `gksl_mpemba.wgsl` Metaplectic Tautochrone chaperonin coupling, `BioQciComputationalVerificationCertificate` in `Signals.Pending`, & 80 Layer-Group / `Tequila` / `Signals` reuse matrix | `TSB-7`, `BIO-8`–`BIO-11` | `lake build Signals.Pending`, `cargo test --features "hdf5 vortex"`, `maturin develop --release --features "extension-module hdf5 vortex"`, `pytest`, `vitest` |

---

## Phase 7: Cross-Track Unification, Layer Groups, `Tequila`/`Signals` Reuse, & Native I/O (`TSB-7`, `BIO-8`–`BIO-11`)

- **`BIO-8` (Native Rust/PyO3 `RustGrQscGRN` & `EpigeneticGrQscGRN`):** Implemented in `src/signals/numerical_adapter/src/bio/gr_qscgrn.rs` using exact low-rank factored $P_{\mathrm{sub}} = W^\top W$ QFIM updates (`O(n^2 k)`), achieving `5.39 ms` on the real 28,208-cell `QuantumGRN` dataset and `10×–21×` speedup over NumPy up to `n = 1,000` genes (`528.35 ms`, Stiefel error `9.28e-16`), verified by `rstest` and `tests/test_rust_gr_qscgrn_and_madness_io.py`.
- **`BIO-9` (Live `MADNESS MRA-PNO` HDF5 + Vortex/Arrow Tensor I/O for `BIO-QCI-03`):** Implemented in `src/signals/numerical_adapter/src/bio/madness_pno_io.rs` (reusing `hdf5-pure`, `sha2`, and `vortex`/`vortex-arrow` from `jhtdb.rs`/`jhtdb_vortex_export.rs`) and `sustainablefactory/bio/qci_gxc_zif268_benchmark.py`, with SHA-256 verification and round-trip `pytest` + `cargo test` coverage.
- **`TSB-7` (Coupled `MetaplecticTautochrone` Chaperonin Confinement in `gksl_mpemba.wgsl`):** Coupled quartic-compensated tautochrone cavity potential and quarter-period collapse rate into `web/shaders/gksl_mpemba.wgsl` (fixing a trace-leakage defect on site 1), mirrored in `stepGkslMpembaTautochroneCpu` (`web/components/TautochroneBpmRunner.ts`) and verified in Vitest (`7/7`) and `tautochrone_golden_regression.rs`.
- **`BIO-10` (Constructive Mathematical Discharge in `Signals.Pending`):** Added `BioQciComputationalVerificationCertificate.verified` to `src/signals/Signals/Pending.lean`, linking `Signals.LayerGroups.eighty_layer_groups_family_partition`, `Signals.Bio.ludersJeffrey_preserves_kleinQuadric`, `Signals.SatoGrassmannian.MetaplecticTautochrone.tautochrone_focal_phase_eq_neg_I`, and `InferenceThermodynamicCycleContract.closedCycle_secondLaw_bound`, while keeping the five empirical wet-lab/calorimetric/clinical gates explicitly Pending.
- **`BIO-11` (Next-Wave `Signals` & `Tequila` Deep Reuse Backlog):** Wire `layer_groups.rs` exact orbit quotienting into `AmyloidOrbifoldGEBR` (`BIO-QCI-14`) and `MoirePolaritonGr26` (`BIO-QCI-06`); replace proxy DPP in `BIO-QCI-10`/`16` with `slavnov_dpp.rs`; connect `multi_reference_noci.rs` + `tequila_simulator.rs` to `BIO-QCI-03` stretched $\mathrm{Zn}^{2+}$ active spaces; and attach `multi_array_imaging.rs` 2D PCA invariants to `BIO-QCI-15` condensate droplets and `TSB-4` beam-profile audits.
