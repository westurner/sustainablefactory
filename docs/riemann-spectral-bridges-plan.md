---
title: "Written Plan: Error Minimization, Mpemba–Trajectory Synthesis, and Phased Workstreams (RB-1 to RB-6) for the Remaining Riemann Hypothesis Analytical Bridges in Lean 4, Rust/PyO3, and SymPy"
description: "Phased implementation plan connecting the De Bruijn–Newman Lehmer Collision Theorem, Strong Mpemba slow-mode projection, Three-Channel Plücker–Madelung–QFIM quantum trajectories, and numerical error-minimization upgrades (Gabcke C_3/C_4, analytic Z'/Z'', orthonormal Hermite–Gaussian Weil Gram conditioning, quartic dBN heat flow while preserving the strict epistemic boundary for the four open Millennium-Problem bridges."
---

(riemann-spectral-bridges-plan)=
# Written Plan: Error Minimization, Mpemba–Trajectory Synthesis, and Phased Workstreams (`RB-1`–`RB-6`) for the Remaining Riemann Hypothesis Analytical Bridges

- **Author:** Wes Turner
- **Owning Paper:** [Finite Spectral Contracts for Riemann Hypothesis Approaches](grassmannian-riemann-spectral-ihara-jensen-polya-paper.md)
- **Companion Papers Reused:**
  - [Celestial Holography, the Canonical Dictionary ($\Delta = 2s$), Plancherel–Unruh Graviton Loop Weights ($M_1 = 1/8, M_2 = 1/90$), and Integrated Turner Models 15a & 15b for Gravitons and Riemann Spectral Bridges](grassmannian-celestial-holography-graviton-turner-riemann-paper.md)
  - [Grassmannian Geometry of Quantum Causal Inference, Counterfactual Semantics, Constructor Theory, and the Mpemba / Entropy-Siphoning Laws](grassmannian-quantum-causal-inference-mpemba-paper.md)
  - [Quantum Trajectories in Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(k,n)$, Three-Channel Plücker–Madelung–QFIM ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$), Dual-Schubert `iGPE`, and Dilatant Dark Fluid (`DDF`) Mechanics](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md)
  - [Verified Finite Contracts for Grassmannian EBR, All 80 Crystallographic Layer Groups, PSD Slavnov–Gram DPPs, Multi-Reference NOCI, `Tequila`-Compiled Grid DSLs, and Finite-Graph Ihara–Selberg Zeta Functions](grassmannian-gebr-layer-groups-dpp-noci-arc-paper.md)
- **Design Provenance:** {download}`data/chats/Gemini_Quantum-Causal-Grassmannian-Monograph-Review_20261118-1629.md <../data/chats/Gemini_Quantum-Causal-Grassmannian-Monograph-Review_20261118-1629.md>` (lines `2348–5728`)

---

## 1. Epistemic Scope: What Can Be Proved & Minimized Now vs. Open Millennium Bridges

This plan distinguishes sharply between **five executable engineering and finite-mathematics workstreams (`RB-1` through `RB-5`)** that close every numerical, algorithmic, and finite-contract gap in our tri-language stack (`Lean 4`, `Rust/PyO3`, `Python/SymPy/mpmath`), and **Workstream `RB-6`**, which formally tracks the four open infinite-dimensional analytical theorems required to resolve the classical Riemann Hypothesis for $\zeta(s)$ (`Signals.Pending.RiemannHypothesisPendingBoundary`). No finite check, higher-order Riemann–Siegel expansion, or finite-dimensional Weil/GORZ probe proves classical RH; each executable workstream instead tightens error bounds by orders of magnitude, eliminates numerical failure modes, and sharpens the exact analytical obstructions.

---

## 2. Synthesis: Connecting the De Bruijn–Newman Lehmer Collision Theorem to Mpemba Relaxation and Three-Channel Quantum Trajectories

Three mechanisms from our companion papers interlock directly at the **De Bruijn–Newman Lehmer Collision Theorem** (`Signals.RiemannSpectral.dbnQuadraticHeat_collides_and_leaves_real_axis`):

1. **Strong Mpemba Orthogonal Projection ($P_{\perp v_2} \in \mathrm{Gr}_{\mathbb{R}}(N-1, N)$) & Spectral-Gap Conditioning:**
   - In `Signals.QuantumCausalInference` (`mpembaTwoModeDistance`, `strongMpembaCrossingTime`, `mpembaProjector00..11`) and `quantum_causal_inference.rs` (`apply_strong_mpemba_gr12_projector`), orthogonally projecting out the slowest relaxation eigenmode ($a_{2,\mathrm{hot}} = 0$) accelerates decay from $e^{-\lambda_2 t}$ to $e^{-\lambda_3 t}$.
   - Under the de Bruijn–Newman heat equation $\partial_t H_t = -\partial_z^2 H_t$ and the **Weil Explicit-Formula Gram operator** $W(g \ast \tilde{g})$, slow/near-singular modes play two dual roles:
     - **In Lehmer near-miss pairs** (#6709/#6710, $\Delta\gamma = 0.0376985$), the pair separation gap is anomalously small, creating a slow local mode with tiny backward collision time $t_{\mathrm{heat}} = Z(\gamma_*)/Z''(\gamma_*) = -0.0001775410 < 0$.
     - **In the finite-dimensional Weil Gram matrix** $W_{ij}$, projecting a test vector onto the Strong Mpemba fast complement $P_{\perp v_{\mathrm{slow}}}$ strictly raises the Rayleigh quotient from $\lambda_{\min}(W)$ to $\ge \lambda_2(W)$, improving numerical conditioning when probing higher-dimensional Weil subspaces alongside Cholesky PSD Slavnov–Gram DPP repulsion (`slavnov_dpp.rs`).
2. **Three-Channel Plücker–Madelung–QFIM Trajectories (`grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md`):**
   - Just as Channel 2 osmotic density-Fisher speed $v_{\mathrm{osm}} = \frac{\hbar}{2m}\lvert \partial_x \rho / \rho \rvert$ resolves the Sharoglazova–Klaers (*Nature* 2025) paradox where standard Bohmian phase velocity vanishes ($v_S = 0$), on the Riemann critical line $\sigma_{\mathrm{dev}} = 0$ at any Lehmer extremum ($Z'(\gamma_*) = 0$), Channel A osmotic slope $J_{\mathrm{osm}} = (Z')^2 = 0$ stalls while **Channel B Bohm curvature $J_{\mathrm{bohm}} = -Z(\gamma_*)Z''(\gamma_*) > 0$** supplies 100% of the transverse QFIM restoring stiffness ($\eta_{\mathrm{Bohm}} = 1.0000$).
   - Just as Drori et al. (*Science* 2023/2024) showed that pairwise 2-body models fail for $n \ge 3$ photons while $n$-body Grassmannian $\mathrm{Gr}_{\mathbb{C}}(n, 2n)$ blockade captures multi-body saturation, Lehmer pair dynamics under $\dot{z}_k = \sum_{j \ne k} 2/(z_j - z_k)$ depend not only on the isolated 2-zero gap $\Delta\gamma$ ($t_{\mathrm{CM}} = -\Delta\gamma^2 / 8$), but on the **$N$-zero Calogero–Moser neighbor pressure** from surrounding zeros (#6705..#6714) and the **4th-order Taylor curvature $Z^{(4)}(\gamma_*)$** in the quartic de Bruijn–Newman heat solution.
3. **Finite-Graph Mixing & Ramanujan Spectral Gap:**
   - On a finite connected $(q+1)$-regular graph, the Ramanujan bound $\lvert \lambda_{\mathrm{nt}} \rvert \le 2\sqrt{q}$ is simultaneously the **Graph Riemann Hypothesis** ($\lvert u \rvert^2 = 1/q$) and the **optimal Mpemba/Markov spectral gap** governing non-backtracking mixing. Comparing a tower of Ramanujan graphs ($K_{3,3}$, Petersen $V=10$, Heawood $V=14$, Möbius–Kantor $V=16$) against non-Ramanujan Barbell graphs ($G_{14}$, $G_{16}$) quantifies how super-Ramanujan eigenvalues slow mixing and split Bass–Ihara roots off the critical circle.

---

## 3. Quantitative Error-Minimization Budget

Our baseline `a3350536` implementation already achieved $2.84 \times 10^{-14}$ error on the first 30 zeros via Euler–Maclaurin, but left five concrete numerical/truncation error sources that this plan targets directly:

| Error Source | Baseline (`a3350536`) Error | Root Cause | Planned Upgrade | Target Error After Upgrade |
| :--- | :---: | :--- | :--- | :---: |
| **1. Riemann–Siegel Remainder at $t \approx 7005.08$** | `1.25e-09` (`7.76e-05` at $\gamma_1$) | Truncated at $C_2(p)$ ($O(a^{-5/2})$) | Add exact Gabcke Chebyshev $C_3(p), C_4(p)$ ($O(a^{-7/2}), O(a^{-9/2})$) in `riemann_spectral.rs` | **`< 1e-13`** at $t \approx 7005$ (`> 10,000×` reduction) |
| **2. Derivatives $Z'(\gamma), Z''(\gamma)$ & $\mathcal{J}(\gamma)$** | `~1.9e-04` at $g_{125}$; `~1e-05` at Lehmer | 4th-order central finite differences (`h = 5e-4`) lose $O(\epsilon/h^2)$ digits | Exact analytic derivatives $Z'(t), Z''(t)$ (term-by-term Euler–Maclaurin & Riemann–Siegel + analytic Chebyshev $C_k'(p), C_k''(p)$) | **`< 1e-11`** (`> 10^6×` reduction) |
| **3. Weil Gram Matrix Conditioning ($\kappa(W)$)** | `kappa(W_4) ~ 3,441` (raw Gaussians) | Non-orthogonal raw Gaussian basis $e^{-\alpha_i x^2}$ becomes exponentially collinear as $d$ grows | Orthonormal even Hermite–Gaussian basis $\phi_k(x) = c_k H_{2k}(\sqrt{2\alpha}\,x) e^{-\alpha x^2}$ + Strong Mpemba slow-mode projection $P_{\perp v_{\mathrm{slow}}}$ | Well-conditioned $d = 6$ / $d = 8$ Weil positivity probes to `< 1e-40` prime-vs-zero parity |
| **4. Lehmer Quadratic Heat Truncation ($t_{\mathrm{heat}} / t_{\mathrm{CM}}$)** | `0.06%` (`0.999403` vs. `1.0000`) | Truncated at $Z''(\gamma_*)$; ignored $Z^{(4)}(\gamma_*)$ and neighbor zeros | Exact quartic de Bruijn–Newman heat polynomial (`dbnQuarticHeatSolution`) + multi-zero Calogero–Moser neighbor-pressure ODE | Exact quartic collision root & quantified $N$-zero neighbor shift |
| **5. Citation / Cross-Reference Hygiene** | Manual HTML anchors / `{ref}` | References not yet wired through `docs/citations.bib` | Add verified BibTeX entries to `docs/citations.bib` and migrate paper to `sphinxcontrib-bibtex` `{cite:p}` + filtered `{bibliography}` | Zero `myst.xref_missing` or bibliography warnings |

---

## 4. Phased Implementation Workstreams (`RB-1` Through `RB-6`)

### `RB-1`: Rust/PyO3 Precision Upgrades (`C_3/C_4` Riemann–Siegel & Exact Analytic $Z', Z''$)
- **Files:** `src/signals/numerical_adapter/src/riemann_spectral.rs`, `src/signals/numerical_adapter/src/lib.rs`
- **Deliverables:**
  1. Generate 120-digit `mpmath` Chebyshev tables for Gabcke's $C_3(p)$ (odd $T_{2k+1}$) and $C_4(p)$ (even $T_{2k}$) on $x = 2p - 1 \in [-1, 1]$ and add `hardy_z_riemann_siegel_c4(t)`.
  2. Implement exact analytic differentiation for `riemann_siegel_theta_derivs(t)` ($\vartheta, \vartheta', \vartheta''$), `zeta_euler_maclaurin_derivs(sigma, t)` ($\zeta, \partial_t\zeta, \partial_t^2\zeta$), and `hardy_z_and_derivs_riemann_siegel(t)` (including analytic Chebyshev derivative evaluation of $C_0\text{..}C_4$ with chain rule $\frac{dp}{dt} = \frac{1}{4\pi a}$).
  3. Upgrade `evaluate_madelung_bohm_jensen_polya` to use exact analytic derivatives and add `py_compare_rs_c2_vs_c4_and_analytic_derivs` PyO3 binding.
- **Verification Gate:** `cargo test` verifies $< 10^{-11}$ error on $Z', Z'', \mathcal{J}$ across $g_{125}\text{..}g_{135}$ and $< 10^{-12}$ on Lehmer's 1956 pair vs. 40-digit `mpmath`.

### `RB-2`: Lean 4 Quartic de Bruijn–Newman Heat PDE, Strong Mpemba Slow-Mode Projection, & Multi-Zero Calogero–Moser
- **Files:** `src/signals/Signals/RiemannSpectral.lean`, `src/signals/SignalsTests.lean`
- **Deliverables:**
  1. `dbnQuarticHeatSolution (z0 z2 z4 t dz : ℝ)`: prove exact algebraic heat-PDE closure $\partial_t H_t + \partial_{dz}^2 H_t = 0$ (via polynomial coefficient identities) and exact quartic shift at $dz = 0$: $H_t(0) = z_0 - z_2 t + \frac{1}{2} z_4 t^2$, quantifying the exact $O(z_4 t^2)$ correction to the quadratic collision time $t_{\mathrm{quad}} = z_0 / z_2$.
  2. `mpembaProjectedWeilRayleigh`: reuse `Signals.QuantumCausalInference.mpembaProjector00..11` to prove that for a $2\times 2$ diagonalized Weil operator $\operatorname{diag}(\lambda_{\mathrm{slow}}, \lambda_{\mathrm{fast}})$ with $0 < \lambda_{\mathrm{slow}} < \lambda_{\mathrm{fast}}$, applying the Strong Mpemba orthogonal projector $P_{\perp v_{\mathrm{slow}}}$ strictly raises the normalized Rayleigh quotient from $\lambda_{\mathrm{slow}}$ to $\lambda_{\mathrm{fast}}$ and eliminates the slow-mode amplitude identically.
  3. `dbnFourZero_center_of_mass_conserved`: extend center-of-mass conservation to 4 interacting zeros (`#6708, #6709, #6710, #6711`) and prove the neighbor-squeezing sign theorem showing how outer zeros symmetrically accelerate or retard a Lehmer pair's collision velocity.
- **Verification Gate:** `make signals_build` compiles cleanly with zero `sorry` axioms.

### `RB-3`: SymPy / `mpmath` Orthonormal Hermite–Gaussian Weil Gram Conditioning, GORZ $d = 2\text{..}8$, & Multi-Zero Lehmer Neighbor Audit
- **Files:** `sustainablefactory/riemann_rh_bridges.py`, `tests/test_riemann_spectral_sympy_pyo3.py`
- **Deliverables:**
  1. Add `audit_weil_hermite_gaussian_gram_matrix` using the exact orthonormal even Hermite–Gaussian basis $\phi_k(x) = c_k H_{2k}(\sqrt{2\alpha}\,x) e^{-\alpha x^2}$ (for $k = 0\text{..}5$, $6\times 6$ matrix), proving exact prime-vs-zero agreement ($< 10^{-40}$), strict positive-definiteness, and direct condition-number comparison against raw Gaussians.
  2. Extend `audit_gorz_jensen_hyperbolicity` to degrees $d = 2\text{..}8$ and `compute_exact_keiper_li_coefficients` to $n = 1\text{..}25$.
  3. Add `audit_lehmer_quartic_heat_and_neighbor_pressure` computing exact $Z^{(4)}(\gamma_*)$, the quartic collision root $t_{\mathrm{quartic}}$, and the $N$-zero Calogero–Moser neighbor pressure from zeros #6705..#6714 around Lehmer's 1956 pair.
- **Verification Gate:** `pytest -q tests/test_riemann_spectral_sympy_pyo3.py` passes all symbolic, Rust/PyO3, and 50–80 digit `mpmath` assertions.

### `RB-4`: Finite-Graph Ramanujan Tower vs. Non-Ramanujan Mixing & Spectral-Gap Diagnostics
- **Files:** `src/signals/numerical_adapter/src/riemann_spectral.rs`, `src/signals/numerical_adapter/src/lib.rs`, `tests/test_riemann_spectral_sympy_pyo3.py`
- **Deliverables:**
  1. Extend `py_audit_regular_graphs_bass_ihara` with two additional 3-regular connected graphs: the 6-vertex Ramanujan utility graph $K_{3,3}$ and the 16-vertex Ramanujan Möbius–Kantor graph (contrasted with Petersen $V=10$, Heawood $V=14$, and Non-Ramanujan Barbell $G_{14}$).
  2. Report the Markov spectral gap $\gamma_{\mathrm{gap}} = 1 - \max\lvert\lambda_{\mathrm{nt}}\rvert / d$ and Ramanujan mixing margin $2\sqrt{q} - \max\lvert\lambda_{\mathrm{nt}}\rvert$ for each graph, linking the Bass–Ihara critical circle directly to Mpemba relaxation speed.

### `RB-5`: `sphinxcontrib-bibtex` `{cite:p}` Migration & Paper Integration
- **Files:** `docs/citations.bib`, `docs/grassmannian-riemann-spectral-ihara-jensen-polya-paper.md`
- **Deliverables:**
  1. Add complete verified BibTeX entries to `docs/citations.bib` (`bass1992ihara`, `bombieri2000rh`, `borwein2000zeta`, `csordas1994lehmer`, `gabcke1979riemann`, `griffin2019jensen`, `lehmer1956extended`, `li1997positivity`, `polya1927algeb`, `rodgers2020debruijn`, `weil1952explicit`).
  2. Replace all manual HTML/anchor citations in `docs/grassmannian-riemann-spectral-ihara-jensen-polya-paper.md` with `{cite:p}` and a filtered `{bibliography}` block (reusing existing keys `holtzman2022landau`, `summer2026resource`, `sharoglazova_energyspeed_2025`, `drori2023quantum`, `delRio2011thermodynamicMeaning`).
  3. Integrate the `RB-1` through `RB-4` results (Mpemba–Trajectory synthesis, error-minimization before/after tables, quartic dBN Lehmer collision, and Hermite–Gaussian Weil Gram conditioning) into the paper.
- **Verification Gate:** Zero scanner findings, zero Sphinx warnings on both the plan and the paper, and browser inspection confirming MathJax rendering and clickable `{cite:p}` links.

### `RB-6`: Open Infinite-Dimensional Millennium-Problem Bridges (`Signals.Pending` Epistemic Gate)
To discharge `Signals.Pending.RiemannHypothesisPendingBoundary.allFourBridgesClosed`, four global analytical theorems remain open in pure mathematics (none is discharged by `RB-1`–`RB-5`; see [sato-riemann-spectral-pending-closure-plan.md](sato-riemann-spectral-pending-closure-plan.md) and [unified-pending-closure-roadmap-plan.md](unified-pending-closure-roadmap-plan.md) for the constructive certificate contracts `RiemannHypothesisPendingBoundary.solved_of_certificates` and `SatoRiemannSpectralPendingBoundary.solved_of_certificates`):
1. **Bridge 1 (Global de Bruijn–Newman Upper Bound):** Prove $\Lambda_{\mathrm{dBN}} \le 0$ for all heights $\gamma \to \infty$ (combining with Rodgers–Tao 2020's $\Lambda_{\mathrm{dBN}} \ge 0$ to yield $\Lambda_{\mathrm{dBN}} = 0$).
2. **Bridge 2 (Adelic Sato Trace-Norm Convergence):** Prove that finite-prime Bass–Ihara / Plabic VRC transfer operators converge in trace norm on $\mathrm{Gr}_{\mathrm{Sato}}(\mathbb{A}_{\mathbb{Q}}/\mathbb{Q}^\times)$ to a Ramanujan-bounded operator without introducing off-circle spectral leakage.
3. **Bridge 3 (Global Positivity Across All Degrees/Dimensions):** Prove $J^{d,n}(X)$ is hyperbolic for **all** $(d, n)$ (beyond fixed-$d$ large-$n$ GORZ), equivalently $\lambda_n \ge 0$ for **all** $n \ge 1$, equivalently $W(g \ast \tilde{g}) \ge 0$ on the full Schwartz–Bruhat space.
4. **Bridge 4 (Self-Adjoint Spectral Operator Closure):** Construct a Hilbert space and essentially self-adjoint domain closure whose spectrum is the exact set of imaginary parts $\{\gamma_k\}$ of the nontrivial zeros of $\zeta(s)$.

## 5. Literature Status and Existing Partial Results (Reviewed 2026-11-19)

This is a targeted literature check, not a proof review. Primary papers and source records were checked for the four RB-6 claims. Targeted arXiv searches on 2026-11-19 for `adelic Sato Grassmannian trace norm`, `Plabic transfer operators trace norm Ramanujan`, and `trace-norm adelic Grassmannian` returned no exact results. That limited search is not evidence that no related work exists; the relevant finite graph and planar-network results below do not by themselves establish the proposed adelic limit.

| Bridge | Existing results and evidence status | Exact remaining gap |
| --- | --- | --- |
| 1. de Bruijn-Newman upper bound | Rodgers and Tao prove $\Lambda_{\mathrm{dBN}}\ge 0$ and state that RH is equivalent to $\Lambda_{\mathrm{dBN}}\le 0$ [Rodgers and Tao (2020)](#ref-rodgers-tao2020). The peer-reviewed Polymath15 work proves the positive upper bound $\Lambda_{\mathrm{dBN}}\le 0.22$ [Polymath (2019)](#ref-polymath2019). A newer arXiv preprint claims $\Lambda_{\mathrm{dBN}}<0.156821$ [Planat and Raymond (2026)](#ref-planat-raymond2026); separate 2026 Zenodo preprints claim $\Lambda_{\mathrm{dBN}}\le0.1811918082$ and $\Lambda_{\mathrm{dBN}}\le0.1875$ [Kornaus (2026)](#ref-kornaus2026), [Mosaic Intelligence (2026)](#ref-mosaic2026). These recent deposits are not peer-reviewed results in the records checked; this review has not independently validated their certificates. | All listed upper bounds are positive. None establishes $\Lambda_{\mathrm{dBN}}\le0$, so none proves RH or closes Bridge 1. The latest arXiv record itself distinguishes its claim from other unrefereed computational bounds. The Clay Mathematics Institute still lists RH as unsolved [Clay Mathematics Institute](#ref-clay-rh). |
| 2. Adelic Sato trace-norm limit | Bass develops the finite Ihara-Selberg zeta/determinant theory for tree lattices [Bass (1992)](#ref-bass1992). Postnikov shows how planar-network boundary measurements parametrize cells of the totally nonnegative Grassmannian [Postnikov (2006)](#ref-postnikov2006). These are relevant finite ingredients, not the proposed operator family or limit. | The targeted search found no source proving trace-norm convergence of finite-prime Bass-Ihara or Plabic VRC operators on the stated adelic Sato Grassmannian, with a Ramanujan-bounded limit and no off-circle leakage. The operator sequence, common trace-class space, norm estimates, and spectral convergence statement still need precise definitions and proofs. |
| 3. Global Li/Jensen-Polya/Weil positivity | Li's criterion characterizes RH by nonnegativity of every Li coefficient [Li (1997)](#ref-li1997). Pólya's Jensen-polynomial criterion is restated in the modern GORZ work [Pólya (1927)](#ref-polya1927), [Griffin et al. (2019)](#ref-griffin2019). The 2019 paper proves cases through degree 8 and density-one shift results; the later xi-function paper proves hyperbolicity for every fixed degree once the shift is sufficiently large, with an effective threshold [Griffin et al. (2022)](#ref-griffin2022). Farmer cautions that these asymptotic Hermite limits do not by themselves justify an RH proof strategy; this is a critique of that inference, not a disproof of the criterion [Farmer (2020)](#ref-farmer2020). | The criteria still require all Li indices, all Jensen degrees and shifts (including any finite exceptional shifts), or Weil's explicit-formula positivity on the full test-function space [Weil (1952)](#ref-weil1952). Finite prefixes and fixed-degree asymptotics do not establish those universal quantifiers. |
| 4. Self-adjoint spectral operator | Berry and Keating develop the spectral analogy and the $xp$ classical model, but describe the corresponding Hermitian operator as unknown [Berry and Keating (1999)](#ref-berrykeating1999). Connes gives a spectral interpretation in which critical zeros appear as an absorption spectrum and formulates a trace formula on the adele class space [Connes (1999)](#ref-connes1999). | These are candidate frameworks, not a construction of an essentially self-adjoint operator with domain closure and point spectrum exactly the zeta-zero ordinates. A trace-formula or absorption-spectrum interpretation is not that operator theorem. RH remains listed as unsolved by the Clay Mathematics Institute [Clay Mathematics Institute](#ref-clay-rh). |

### Scholarly References

(ref-rodgers-tao2020)=
<a id="rodgers-tao2020"></a> Rodgers, Brad and Terence Tao (2020). “The de Bruijn-Newman Constant Is Non-Negative.” *Forum of Mathematics, Pi* 8, e6. [DOI](https://doi.org/10.1017/fmp.2020.6); [arXiv:1801.05914](https://arxiv.org/abs/1801.05914).

(ref-polymath2019)=
<a id="polymath2019"></a> D. H. J. Polymath (2019). “Effective approximation of heat flow evolution of the Riemann xi function, and a new upper bound for the de Bruijn-Newman constant.” *Research in the Mathematical Sciences* 6(3). [DOI](https://doi.org/10.1007/s40687-019-0193-1); [arXiv:1904.12438](https://arxiv.org/abs/1904.12438).

(ref-planat-raymond2026)=
<a id="planat-raymond2026"></a> Michel Planat and Dale James Raymond (2026). “Certified Collision Exclusion and an Unconditional Upper Bound $\Lambda<0.156821$ for the de Bruijn-Newman Constant.” arXiv preprint, submitted 2026-11-04; no journal reference is listed on the arXiv record as of this review. [arXiv:2611.06245](https://arxiv.org/abs/2611.06245).

(ref-kornaus2026)=
<a id="kornaus2026"></a> Daniel Martin Kornaus (2026). “A certified upper bound of 0.1811918082 for the de Bruijn-Newman constant.” Zenodo preprint, released for independent verification and peer review. [Record](https://doi.org/10.5281/zenodo.21866666).

(ref-mosaic2026)=
<a id="mosaic2026"></a> Mosaic Intelligence (2026). “A certified unconditional upper bound $\Lambda\le0.1875$ for the de Bruijn-Newman constant.” Zenodo deposit; the record describes the work as fully AI-derived. [Record](https://doi.org/10.5281/zenodo.21175533).

(ref-bass1992)=
<a id="bass1992"></a> Bass, Hyman (1992). “The Ihara-Selberg Zeta Function of a Tree Lattice.” *International Journal of Mathematics* 3(6), 717-797. [DOI](https://doi.org/10.1142/S0129167X92000357).

(ref-postnikov2006)=
<a id="postnikov2006"></a> Postnikov, Alexander (2006). “Total Positivity, Grassmannians, and Networks.” [arXiv:math/0609764](https://arxiv.org/abs/math/0609764).

(ref-li1997)=
<a id="li1997"></a> Li, Xian-Jin (1997). “The Positivity of a Sequence of Numbers and the Riemann Hypothesis.” *Journal of Number Theory* 65(2), 325-333. [DOI](https://doi.org/10.1006/jnth.1997.2137).

(ref-polya1927)=
<a id="polya1927"></a> Pólya, George (1927). “Über die algebraisch-funktionentheoretischen Untersuchungen von J. L. W. V. Jensen.” *Kongelige Danske Videnskabernes Selskab, Mathematisk-Fysiske Meddelelser* 7, 3-33.

(ref-griffin2019)=
<a id="griffin2019"></a> Griffin, Michael, Ken Ono, Larry Rolen, and Don Zagier (2019). “Jensen Polynomials for the Riemann Zeta Function and Other Sequences.” *Proceedings of the National Academy of Sciences* 116(23), 11103-11110. [DOI](https://doi.org/10.1073/pnas.1902572116); [arXiv:1902.07321](https://arxiv.org/abs/1902.07321).

(ref-griffin2022)=
<a id="griffin2022"></a> Griffin, Michael, Ken Ono, Larry Rolen, Jesse Thorner, Zachary Tripp, and Ian Wagner (2022). “Jensen Polynomials for the Riemann Xi Function.” *Advances in Mathematics* 397, 108186. [DOI](https://doi.org/10.1016/j.aim.2022.108186); [arXiv:1910.01227](https://arxiv.org/abs/1910.01227).

(ref-farmer2020)=
<a id="farmer2020"></a> Farmer, David W. (2020). “Jensen Polynomials Are Not a Plausible Route to Proving the Riemann Hypothesis.” [arXiv:2008.07206](https://arxiv.org/abs/2008.07206).

(ref-weil1952)=
<a id="weil1952"></a> Weil, André (1952). “Sur les ‘formules explicites’ de la théorie des nombres premiers.” *Communications du Séminaire Mathématique de l'Université de Lund*, supplementary volume, 252-265.

(ref-berrykeating1999)=
<a id="berrykeating1999"></a> Berry, Michael V. and Jonathan P. Keating (1999). “The Riemann Zeros and Eigenvalue Asymptotics.” *SIAM Review* 41(2), 236-266. [DOI](https://doi.org/10.1137/S0036144598347497).

(ref-connes1999)=
<a id="connes1999"></a> Connes, Alain (1999). “Trace Formula in Noncommutative Geometry and the Zeros of the Riemann Zeta Function.” *Selecta Mathematica* 5, 29-106. [DOI](https://doi.org/10.1007/s000290050042); [arXiv:math/9811068](https://arxiv.org/abs/math/9811068).

(ref-clay-rh)=
<a id="clay-rh"></a> Clay Mathematics Institute. “The Riemann Hypothesis.” [Millennium Prize Problem status](https://www.claymath.org/millennium/riemann-hypothesis/), accessed 2026-11-19.

## 6. RB-6 Finite Contract Problem Definitions

The following finite problems make the four bridges testable at bounded scale. Each uses supplied finite data and proves only a consequence of those inputs. None provides evidence that its assumptions hold for the zeta function, proves convergence of an infinite family, or closes the corresponding global bridge.

### Contract 1: Bounded Quartic Heat on a Finite Box

**Instance:** Real coefficients $z_0,z_2,z_4$, time and spatial bounds $T,X$, coefficient bounds $B_0,B_2,B_4$, and a point $(t,\Delta z)$ satisfying $|z_j|\le B_j$ for $j\in\{0,2,4\}$, $|t|\le T$, $|\Delta z|\le X$, and $B_2,B_4\ge 0$.

**Finite claim:** At the center, prove $|H_t(0)|\le B_0+B_2T+\frac{1}{2}B_4T^2$. Uniformly over the full box $|t|\le T$, $|\Delta z|\le X$, prove

$$
|H_t(\Delta z)|\le B_0+B_2T+\frac{1}{2}B_4T^2+\frac{1}{2}(B_2+B_4T)X^2+\frac{1}{24}B_4X^4.
$$

The Lean contracts are `dbnQuarticHeat_peak_abs_le` and `dbnQuarticHeat_abs_le_on_box`.

**Finite Grassmannian interpretation:** Encode the coefficient vector as the plane generated by $(a_0,a_2,a_4,0)$ and $(0,0,0,1)$, with generator

$$
C(a_0,a_2,a_4)=\begin{pmatrix}a_0&a_2&a_4&0\\0&0&0&1\end{pmatrix},\qquad
(p_{12},p_{13},p_{14},p_{23},p_{24},p_{34})=(0,0,a_0,0,a_2,a_4).
$$

The Plucker relation holds identically. A nonzero coefficient triple gives a nonzero minor and hence a point in the real locus of $\mathrm{Gr}(2,4)$ (which embeds into $\mathrm{Gr}_{\mathbb C}(2,4)$); the zero triple gives the zero Plucker vector and is not itself a Grassmannian point. The heat step acts on the right by the invertible lower-triangular ambient matrix

$$
U_h=\begin{pmatrix}1&0&0&0\\-2h&1&0&0\\12h^2&-12h&1&0\\0&0&0&1\end{pmatrix},\qquad C(t+h)=C(t)U_h,\qquad U_{h_1}U_{h_2}=U_{h_1+h_2}.
$$

In Lean this is the finite coefficient-plane orbit (`DBNQuarticHeatGr24State`, `dbnQuarticHeatGr24GeneratorMatrix`, `dbnQuarticHeatGr24PluckerCoordinates`, and `dbnQuarticHeatGr24AmbientAction`). It is not the Sato Grassmannian, an operator model for zeta zeros, or a physical second-sound/temperature evolution.

**What remains to define:** This bounds a supplied quartic polynomial on a compact box, not the actual analytic heat flow or the de Bruijn-Newman constant. A finite approximation to the analytic problem must specify the height interval, how the coefficients are obtained from the relevant zeta-derived function, and a uniform Taylor-remainder bound relating the polynomial to the actual heat flow on that box. The global bridge additionally requires control uniformly over all heights.

### Contract 2: Finite Diagonal Transfer Error and Spectral Margin

**Instance:** Two real diagonal $N\times N$ matrices $A_N=\operatorname{diag}(a_i)$ and $B_N=\operatorname{diag}(b_i)$, with coordinate error $|a_i-b_i|\le\varepsilon$ for each $i\in\{1,\ldots,N\}$.

**Finite claim:** Since the trace norm of a diagonal matrix is the sum of the absolute values of its diagonal entries, prove $\|A_N-B_N\|_1=\sum_i|a_i-b_i|\le N\varepsilon$. If also $|b_i|\le R$ for each coordinate, prove $|a_i|\le R+\varepsilon$. The Lean contracts are `finiteDiagonalTransferTraceDistance_le` and `finiteDiagonalTransfer_radius_le`.

**What remains to define:** The proxy has no prime index, graph/plabic transfer construction, adelic state space, or limiting operator. The finite-prime problem must first define the operators and their common normed space, the truncation/index parameter, and a computable trace-norm residual. A limit claim then needs a Cauchy or explicit tail bound in that norm and a separate argument that the limiting spectrum obeys the required Ramanujan bound without off-circle leakage. Coordinatewise error in an arbitrary diagonal model is not that argument.

### Contract 3: Positivity of a Finite Li Prefix

**Instance:** A real sequence $c_n$ and a fixed integer cutoff $N\ge 1$.

**Finite claim:** Assume $c_n\ge 0$ for every $1\le n\le N$; prove both the finite-prefix predicate and its consequence $\sum_{n=1}^{N}c_n\ge 0$. The Lean contracts are `finiteLiPositivePrefix` and `finiteLiPrefixSum_nonneg`; the sequence is generic and is not yet identified in Lean with the Keiper–Li coefficients.

**What remains to define:** A nontrivial finite audit must instantiate $c_n$ with exact Li coefficients and supply proof-grade values or rational intervals whose lower endpoints are nonnegative for each index through $N$. Jensen-polynomial hyperbolicity and finite Weil-form positivity require their own bounded degree/dimension and test-function inputs. Even a certified prefix for a chosen $N$ says nothing about $n>N$ or positivity on the full Schwartz–Bruhat space.

### Contract 4: Finite Diagonal Spectral Model

**Instance:** A finite-dimensional real space $V_N=\mathbb{R}^N$ with its coordinate inner product and a supplied real list $d_1,\ldots,d_N$; define $D_Nx=(d_i x_i)_i$.

**Finite claim:** Prove $D_N$ is symmetric and that $\lambda$ is an eigenvalue exactly when $\lambda=d_i$ for some coordinate. The Lean contracts are `finiteDiagonalOperator_symmetric` and `finiteDiagonalEigenvalue_iff_mem_range`.

**What remains to define:** This model supplies its own spectrum by construction and has no unbounded operator, dense domain, or boundary conditions. A finite-section approximation to Bridge 4 must define matrices from a specified candidate operator and basis, preserve multiplicities, and provide a convergence criterion (for example, a resolvent comparison) that relates the finite spectra to the operator on a common Hilbert space. Essential self-adjointness and exact correspondence with all nontrivial zeta-zero ordinates remain separate global obligations.

### Finite-to-Global Promotion Gate

For all four contracts, record the finite input, cutoff, assumptions, and proof separately from any proposed global limit. Promotion requires a proved approximation theorem with explicit error control and a justified limit argument; increasing a numerical cutoff, checking more zeros, or compiling the finite Lean statements does not by itself satisfy that gate.

---

## 7. Post-Review Engineering Roadmap (`RB-6` $\to$ `RH-ENG-0`–`RH-ENG-5`)

- **Design Provenance:** {download}`data/chats/RH-and-QG-analytical-gaps-and-bridges_RH-ENG.md <../data/chats/RH-and-QG-analytical-gaps-and-bridges_RH-ENG.md>` (lines `3366–4708`)

Building on the finite-rank Segal–Wilson determinant (`DeterminantBundle.finiteRankDet`) and the infinite-zero `WeilGaussianL1` stack, the remaining obligations in `RiemannHypothesisPendingBoundary` and `SatoRiemannSpectralPendingBoundary` factor into six concrete workstreams (`RH-ENG-0`–`RH-ENG-5`). Crucially, we separate **conditional RH truth-value corollaries** (`RH-ENG-1`, `RH-ENG-3`: machine-checked consequences *if* an external Lean-verified `AlpogeRHWitness` is supplied, without asserting RH as an axiom) from **genuinely open constructive infinite-dimensional and $\mathrm{GL}_N$ bridges** (`RH-ENG-2`, `RH-ENG-4`) that remain open even given RH for $\zeta(s)$ as an oracle.

| Workstream | `Signals.Pending` Gate / Certificate | Target Modules (`Lean 4` / `Rust` / `Python`) | Epistemic Status | Engineering Deliverable |
| :--- | :--- | :--- | :--- | :--- |
| **`RH-ENG-0`** | `LidskiiFredholmDetCertificate` (shared with `QG-ENG-4`/`QG-ENG-10d`) | `TraceIdealInstance.lean`, `TraceClassFredholmDet.lean`, `SchurPolarTraceBound.lean`, `LidskiiInstanceBridge.lean`, `sato_grassmannian.rs` | **Discharged Unconditionally (Zero Axioms)** | Constructed `instTraceIdealNormHardyPlus : TraceIdealNorm hardyPolarization.HPlus`, proved `hardy_traceClassIdeal_subset_isTraceClass`, and discharged `LidskiiFredholmDetCertificate.unconditionalHardy` & `SatoRiemannSpectralPendingBoundary.solved_of_unconditional_hardy_and_strip_certificates` |
| **`RH-ENG-1`** (`RB-6.1`) | `DeBruijnNewmanUpperCertificate` ($\Lambda_{\mathrm{dBN}} \le 0$) | `AlpogeRHBridge.lean`, `RHGaps.lean` | **Conditional Corollary** (`AlpogeRHWitness` + Pólya heat preservation) | Formalize `AlpogeRHWitness` interface and `dbn_upper_le_zero_of_rh_and_polya`; direct RH-independent backward-heat proof remains open |
| **`RH-ENG-2`** (`RB-6.2`) | `AdelicSatoTraceLimitCertificate` | `AdelicRenormalization.lean`, `CarlemanWeierstrass.lean`, `sato_grassmannian.rs` | **Constructive — Open** | Prove finite-cutoff `det₃` counterterm factorization $\prod_{p \le X}(1 - p^{-s}) = \prod_{p \le X} E_3(-p^{-s}) \exp(-\sum_{p \le X}(p^{-s} + \tfrac{1}{2}p^{-2s}))$ + Rust critical-line counterterm audit; global adelic trace limit remains Pending |
| **`RH-ENG-3`** (`RB-6.3`) | `GlobalWeilLiJensenCertificate` & `StripGaussianWeilCertificate` | `AlpogeRHBridge.lean`, `WeilGaussianL1.lean` | **Conditional Corollary ($\zeta$); Open ($\mathrm{GL}_N$)** | Prove `global_li_summand_nonneg_of_alpoge`, `spectralCoord_im_eq_zero_of_re_eq_half`, and `summable_strip_subgaussian_of_sqrt_growth`; keep automorphic $\mathrm{GL}_N$ Weil positivity Pending |
| **`RH-ENG-4`** (`RB-6.4`) | `SelfAdjointSpectralOperatorCertificate` | `ConnesProlateOperator.lean`, `RemainingGaps.lean`, `sato_grassmannian.rs` | **Two-Tier Split (Canonical Operator Open)** | Formalize orthonormal Legendre tridiagonal matrix elements of the semilocal Connes–Consani–Moscovici prolate operator $P_c = -\partial_u((1-u^2)\partial_u) + c^2 u^2$ (`prolateDiagEntry_pos`) + Rust Sturm-bisection eigensolver; global $\lambda \to \infty$ closure remains Pending |
| **`RH-ENG-5`** | `PostAlpogeRHPendingBoundary` (`RHTruthValueCorollaries` + `RHConstructiveSpectralBoundaries`) | `Pending.lean`, `grassmannian-sato-adelic-carleman-weierstrass-weil-rh-gaps-paper.md` | **Governance & Paper Sync** | Factor truth-value corollaries from constructive infinite-dimensional / $\mathrm{GL}_N$ gates in `Pending.lean`; synchronize Section 7 of the Sato–Adelic RH paper |

---

## 8. Remaining Open-Gate Closure Tracks (`RH-OPEN-1`–`RH-OPEN-4`)

With `RH-ENG-0`–`RH-ENG-5` implemented and verified, four concrete follow-on tracks sharpen the remaining open obligations in `Signals.Pending` without axiomatizing classical RH or any unproved global theorem:

| Track | Open Obligation in `Signals.Pending` | Executable Constructive Bridge | What Remains Open in Pure Mathematics |
| :--- | :--- | :--- | :--- |
| **`RH-OPEN-1`** | Concrete `[TraceIdealNorm P.HPlus]` $\to$ `FredholmDetTheory` $\to$ `LidskiiFredholmDetCertificate` wiring | Constructed `TraceIdealInstance.instTraceIdealNormHardyPlus`, proved `hardy_traceClassIdeal_subset_isTraceClass`, and discharged `LidskiiFredholmDetCertificate.unconditionalHardy` + `SatoRiemannSpectralPendingBoundary.solved_of_unconditional_hardy_and_strip_certificates` (zero `sorry`, zero axioms) | **Discharged unconditionally on Hardy $H_+$ (no longer open)** |
| **`RH-OPEN-2`** | Automorphic $\mathrm{GL}_N$ Weil/Li positivity (`RHConstructiveSpectralBoundaries.automorphicGLNWeilPositivity`) | `AutomorphicGLNWeil.lean` proves degree-$N$ Lagarias Li summand nonnegativity under GRH (`gln_li_summand_re_nonneg_of_witness`), conjugate-pair reality (`gln_conjugate_pair_li_summand_eq`), weighted finite Li sum nonnegativity (`gln_li_sum_nonneg_of_witness`), and the full two-sided functional-equation off-line dichotomy (`gln_pair_offline_cayley_gt_one_of_re_ne_half`, Cycle 11 half-plane dichotomy `gln_cayley_norm_lt_one_iff_re_gt_half` / `gln_cayley_pow_norm_le_one_of_re_ge_half` / `gln_li_summand_re_pos_of_re_gt_half`, Cycle 12 quartet symmetry `gln_cayley_one_sub_eq_inv` / `gln_quadruple_li_summand_eq`), paired with Rust/PyO3 audits of Dirichlet $L(s,\chi_4)$ & $\mathrm{GL}_2$ Ramanujan $\Delta$ low-lying zeros | Unconditional GRH / generalized Li positivity $\operatorname{Re}(\lambda_n(\pi)) \ge 0$ for all cuspidal automorphic $\pi$ on $\mathrm{GL}_N(\mathbb{A}_{\mathbb{Q}})$ |
| **`RH-OPEN-3`** | Constructive infinite-dimensional adelic trace-norm & canonical Connes prolate operator (`AdelicSatoTraceLimitCertificate`, `SelfAdjointSpectralOperatorCertificate`) | `ConnesProlateOperator.lean` proves exact shift factorization (`legendreShiftCoeff_mul_succ`), finite-section Gram decomposition (`prolateEvenQuadForm_eq_kinetic_add_gram`), strict positive definiteness (`prolateEvenQuadForm_pos`), uniform variational ground-state energy (`prolateEvenQuadForm_unit_zero`: $\lambda_0^{(N)}(c) \le c^2/3$), $c^2$-monotonicity (`prolateEvenQuadForm_mono_c_sq`), finite-section operator symmetry/positivity (`prolateEvenOp_eigenvalue_real_and_pos`, `prolateEvenOp_katoRellich_bijective`), the full **infinite-dimensional $\ell^2(\mathbb{N})$ Kato–Rellich lift** (`prolateInfKineticOp_isSelfAdjoint`, `prolateInfPotential_symm`, `prolateInfPotential_norm_le` with $a=0, b=2c^2$, `prolateInfOp_katoRellich_bijective`, `prolateInfOp_eigenvalue_im_eq_zero`), the minimal `SpectralRealization` / $\lambda \to \infty$ strong-limit bridges (`prolateInfOp_spectral_bridge`, `prolateInf_limit_spectral_realization`), and the **`P_inf`-free Weyl-sequence suite** (`prolateBasis_mem_dom`, `prolateInfOp_basis_apply`, `prolateInfOp_basis_residual_norm_sq`, `prolateInfOp_basis_residual_norm_le`, `symmetricOp_abs_im_mul_norm_le_residual`, `weyl_im_eq_zero_of_residual_tendsto_zero`, `weyl_im_eq_zero_of_relative_residual_tendsto_zero`, `weyl_allRealZeros_of_prolateInf_weyl_sequence`, plus the exact finite-to-infinite boundary-leakage bridge `prolateEmbed` / `prolateEmbed_norm` / `prolateEmbed_mem_dom` / `prolateInfOp_embed_sub_embed_op` / `prolateInfOp_embed_boundary_leakage_norm` / `prolateInfOp_embed_eigenpair_residual_le`, plus the operator-core graph-norm convergence suite `prolateTrunc` / `prolateTrunc_mem_dom` / `prolateTrunc_norm_sub_tendsto_zero` / `prolateInfOp_trunc_tendsto`, Cycle 4 exact `c = 0` spectrum & core uniqueness `prolateInfOp_zero_basis_exact_eigenpair` / `prolateInfOp_zero_eigenvalue_nonneg` / `prolateInfOp_eq_of_trunc_eq`, Cycle 5 resolvent & continuity bounds `prolateInfOp_resolvent_norm_le` / `prolateInfOp_sub_norm_le`, Cycle 6 odd-parity block `prolateOddDiagEntry_pos` / `prolateOddOffDiag_pos` / `legendreShiftCoeff_odd_sq_add_prev`, Cycle 7 odd-parity Gram factorization & SPD `prolateOddQuadForm_eq_kinetic_add_gram` / `prolateOddQuadForm_pos`, Cycle 8 odd-parity spectral gap & monotonicity `prolateOddQuadForm_ge_two_norm_sq` / `prolateOddQuadForm_mono_c_sq`, Cycle 13 odd-parity ground-state variational energy `prolateOddQuadForm_unit_zero`: $2 \le \lambda_0^{\mathrm{odd}}(c) \le 2 + \tfrac{3}{5} c^2$), plus $\lambda$-tower audit across $\lambda \in \{1.5, 2.0, 2.5, 3.0\}$; `AdelicRenormalization.lean` unifies `weierstrassE3` with `CarlemanWeierstrass.weierstrassFactor 3` (`weierstrassE3_eq_weierstrassFactor_three`, `det3_critical_line_global_and_finite_bridge`, Cycle 9 `det₂`/`det₃` bridge `weierstrassE2` / `weierstrassE2_eq_weierstrassFactor_two` / `weierstrassE3_eq_weierstrassE2_mul_exp` / `finset_det3_eq_det2_mul_exp_sq`, Cycle 10 modulus ratio & nested-cutoff laws `norm_weierstrassE3_eq_norm_E2_mul_exp` / `norm_finset_euler_prod_union_disjoint` / `finset_euler_prod_subset_factor`), proves the disjoint prime-set $\det_3$ counterterm defect law, finite-cutoff nonvanishing for $\operatorname{Re}(s) > 0$ (`finset_det3_ne_zero_of_re_pos`, `finset_euler_prod_ne_zero_of_re_pos`), and multi-cutoff $X \in \{100, 500, 2000\}$ Rust audit | Vanishing-residual Weyl sequence (or global $\lambda \to \infty$ `SpectralRealization`) for every zero $z$ of $\Xi(z) = \xi(\tfrac{1}{2}+iz)$ and global $X \to \infty$ counterterm convergence recovering $\xi(s)$ |
| **`RH-OPEN-4`** | Classical RH (`AlpogeRHWitness` / `RHTruthValueCorollaries`) | Maintain strictly conditional `AlpogeRHWitness` interface with `@[blueprint]` governance in `SignalsPending.lean` | Supplying an independently verified, peer-reviewed Lean 4 proof of classical RH for $\zeta(s)$ |

### 8.1 Verified Implementation Status vs. Genuinely Open Pure-Mathematics Frontier

All executable engineering deliverables in `RH-ENG-0`–`RH-ENG-5` and `RH-OPEN-1`–`RH-OPEN-4` are now **implemented and machine-verified** (`make signals_build`: `7,977/7,977` Lake jobs with zero `sorry`; `pytest -q tests/test_sato_grassmannian_sympy_pyo3.py`: `14/14` in prior suite):
- **Verified in Lean 4 + Rust/PyO3 + SymPy:** `TraceIdealInstance` (`instTraceIdealNormHardyPlus`, `hardy_traceClassIdeal_subset_isTraceClass`, discharging `LidskiiFredholmDetCertificate.unconditionalHardy` and `SatoRiemannSpectralPendingBoundary.solved_of_unconditional_hardy_and_strip_certificates`), `TraceClassFredholmDet` (Simon Theorem 3.4 Lipschitz bound, density extension, multiplicativity, conjugation, rank-1 scaling, Neumann invertibility), `SchurPolarTraceBound`, `LidskiiInstanceBridge` (`instFredholmDetTheoryOfTraceIdealNorm` + `LidskiiFredholmDetCertificate.ofTraceIdealNorm` + `@[blueprint]` lemma `pending_lidskii_of_trace_ideal_norm`), `AlpogeRHBridge` (strictly conditional `AlpogeRHWitness`), `AutomorphicGLNWeil` (unit-circle equivalence, conjugate-pair reality `gln_conjugate_pair_li_summand_eq`, weighted finite sum nonnegativity `gln_li_sum_nonneg_of_witness`, and full two-sided off-line Cayley growth dichotomy `gln_offline_cayley_norm_gt_one` / `gln_functional_eq_partner_offline_cayley_gt_one` / `gln_pair_offline_cayley_gt_one_of_re_ne_half`), `ConnesProlateOperator` (exact Legendre recurrence, diagonal & off-diagonal positivity, exact shift factorization `legendreShiftCoeff_mul_succ`, finite-section Gram decomposition `prolateEvenQuadForm_eq_kinetic_add_gram`, strict positive definiteness `prolateEvenQuadForm_pos`, uniform Rayleigh–Ritz energy `prolateEvenQuadForm_unit_zero`, $c^2$-monotonicity `prolateEvenQuadForm_mono_c_sq`, finite-section operator symmetry/positivity `prolateEvenOp_eigenvalue_real_and_pos` / `prolateEvenOp_katoRellich_bijective`, infinite-dimensional $\ell^2(\mathbb{N})$ Kato–Rellich lift `prolateInfKineticOp_isSelfAdjoint` / `prolateInfPotential_symm` / `prolateInfPotential_norm_le` / `prolateInfOp_katoRellich_bijective` / `prolateInfOp_eigenvalue_im_eq_zero`, minimal `SpectralRealization` and $\lambda \to \infty$ strong-limit bridges `prolateInfOp_spectral_bridge` / `prolateInf_limit_spectral_realization`, and multi-$\lambda$ Rust Sturm tower), `AdelicRenormalization` (exact finite-cutoff $\det_3$ counterterm factorization, disjoint prime-shell defect law, finite-cutoff nonvanishing `finset_det3_ne_zero_of_re_pos` / `finset_euler_prod_ne_zero_of_re_pos`, and unified critical-line bridge `weierstrassE3_eq_weierstrassFactor_three` / `det3_critical_line_global_and_finite_bridge`), and `PostAlpogeRHPendingBoundary`.
- **What Remains Genuinely Open in Pure Mathematics (Isolated in `Signals.Pending`):**
  1. **Classical RH for $\zeta(s)$ and unconditional $\mathrm{GL}_N$ GRH:** No external verified RH proof is imported or axiomatized; `AlpogeRHWitness` and `AutomorphicGLNWitness` are strictly conditional interfaces. (Note: `RH-OPEN-2` is strictly stronger than RH and is not required for the $\zeta(s)$ spectral argument.)
  2. **Minimal Core of the Spectral Argument (`SpectralRealization`):** With the infinite-dimensional $\ell^2(\mathbb{N})$ self-adjoint kinetic domain and bounded $a = 0, b = 2c^2$ Kato–Rellich closure proved unconditionally in `ConnesProlateOperator.lean` for every finite cutoff $c \in \mathbb{R}$, the sole remaining open theorem in the minimal RH spectral argument is `SpectralRealization` for $\Xi(z) = \xi(\tfrac{1}{2}+iz)$ in the $\lambda \to \infty$ adele-class-space limit (`SelfAdjointSpectralOperatorCertificate`), alongside the global $X \to \infty$ counterterm convergence recovering $\xi(s)$ on the separate adelic determinant route (`AdelicSatoTraceLimitCertificate`). (`RH-OPEN-1` / `LidskiiFredholmDetCertificate` on Hardy $H_+$ is unconditionally discharged via `TraceIdealInstance.lean`.)

### 8.2 Cycles 14–34 Progress Log (Unconditional Baby Steps)

| Cycle | Module | Delivered Definitions & Zero-`sorry` Theorems |
| :--- | :--- | :--- |
| **14** | `ConnesProlateOperator.lean` | Infinite-dimensional odd-parity kinetic operator on `ℓ²(ℕ, ℂ)`: `prolateOddKinWeight`, `prolateOddKinWeight_ge_two`, `prolateOddKineticDom`, `prolateOddKineticOp`, `prolateOddKineticOp_isSelfAdjoint` |
| **15** | `ConnesProlateOperator.lean` | Infinite-dimensional odd-parity potential `V_c^odd = c² u²` on `ℓ²(ℕ, ℂ)`: `prolateOddInfPotentialCoord`, `prolateOddInfPotentialLin`, `prolateOddInfPotential_symm`, `prolateOddInfPotential_norm_le` (`a = 0, b = 2c²`) |
| **16** | `ConnesProlateOperator.lean` | Infinite-dimensional odd-parity operator & Kato–Rellich closure: `prolateOddInfOp`, `prolateOddInfOp_katoRellich_bijective`, `prolateOddInfOp_eigenvalue_im_eq_zero`, `prolateOddInfOp_spectral_bridge` |
| **17** | `ConnesProlateOperator.lean` | Odd-parity basis domain, `e₀` action/residual & Weyl theorem: `prolateBasis_mem_odd_dom`, `prolateOddInfOp_basis_zero_apply`, `prolateOddInfOp_basis_zero_residual_norm`, `weyl_allRealZeros_of_prolateOddInf_weyl_sequence` |
| **18** | `ConnesProlateOperator.lean` | Odd-parity exact `c = 0` spectrum, gap `≥ 2`, resolvent & `c²`-continuity: `prolateOddInfOp_zero_basis_exact_eigenpair`, `prolateOddInfOp_zero_eigenvalue_ge_two`, `prolateOddInfOp_resolvent_norm_le`, `prolateOddInfOp_sub_norm_le` |
| **19** | `ConnesProlateOperator.lean` | Full parity-decomposed operator on `ℓ² ⊕₂ ℓ²`: `ProlateFullL2`, `prolateFullKineticOp_isSelfAdjoint`, `prolateFullPotentialLin`, `prolateFullPotential_symm`, `prolateFullOp`, `prolateFullOp_eigenvalue_im_eq_zero` |
| **20** | `ConnesProlateOperator.lean` | Full parity-decomposed Kato–Rellich closure & Weyl theorem: `prolateFullPotential_norm_le`, `prolateFullOp_katoRellich_bijective`, `prolateFullOp_spectral_bridge`, `weyl_allRealZeros_of_prolateFull_weyl_sequence` |
| **21** | `ConnesProlateOperator.lean` | Odd-parity operator-core graph-norm convergence & uniqueness: `prolateTrunc_mem_odd_dom`, `prolateOddInfOp_trunc_tendsto`, `prolateOddInfOp_eq_of_trunc_eq` |
| **22** | `ConnesProlateOperator.lean` | Even-parity basis Rayleigh expectation & `c²`-monotonicity: `prolateInfOp_basis_inner_eq_diag`, `prolateInfOp_basis_diag_mono`, `prolateInfOp_basis_diag_nonneg` |
| **23** | `ConnesProlateOperator.lean` | Odd-parity general basis action, Rayleigh gap `≥ 2` & `c²`-monotonicity: `prolateOddInfOp_basis_apply`, `prolateOddInfOp_basis_inner_eq_diag`, `prolateOddInfOp_basis_diag_ge_two`, `prolateOddInfOp_basis_diag_mono` |
| **24** | `AdelicRenormalization.lean` | `det₁`/`det₂`/`det₃` Weierstrass–Carleman hierarchy: `weierstrassE1`, `weierstrassE1_eq_weierstrassFactor_one`, `weierstrassE2_eq_weierstrassE1_mul_exp`, `finset_det2_eq_det1_mul_exp`, `finset_det3_eq_det1_mul_exp` |
| **25** | `AdelicRenormalization.lean` | Open-unit-disk nonvanishing & modulus ratios: `norm_weierstrassE2_eq_norm_E1_mul_exp`, `weierstrassE1_ne_zero_of_norm_lt_one`, `weierstrassE2_ne_zero_of_norm_lt_one`, `norm_weierstrassE3_eq_norm_E1_mul_exp` |
| **26** | `AdelicRenormalization.lean` | Finite-cutoff `det₂` nonvanishing & product modulus laws: `norm_finset_det3_eq_norm_det2_mul_exp`, `norm_finset_euler_prod_eq_norm_det2_mul_exp`, `finset_det2_ne_zero_of_re_pos` |
| **27** | `AdelicRenormalization.lean` | Inverse `det₁`/`det₂`/`det₃` finite-cutoff identities: `finset_det1_eq_euler_prod`, `finset_det2_eq_det3_mul_neg_sq`, `finset_det1_eq_det3_mul_counterterm` |
| **28** | `AutomorphicGLNWeil.lean` | Critical-line quartet collapse & off-line dichotomy: `gln_one_sub_eq_conj_of_re_eq_half`, `gln_quadruple_li_summand_eq_four_re_of_re_eq_half`, `gln_quartet_has_member_gt_one_of_re_ne_half` |
| **29** | `AutomorphicGLNWeil.lean` | Zero-order vanishing & sharp `[0, 2]` / `[0, 4]` Li bounds: `gln_li_summand_zero_order`, `gln_li_summand_re_le_two_of_re_ge_half`, `gln_li_pair_re_bounds_of_re_ge_half` |
| **30** | `AutomorphicGLNWeil.lean` | Weighted finite Li sum sandwich: `gln_li_sum_le_two_mul_weight_sum_of_witness`, `gln_li_sum_sandwich_of_witness` |
| **31** | `ConnesProlateOperator.lean` | Even-parity basis complex-shift Weyl residual norm squared: `prolateInfOp_basis_shift_residual_norm_sq` |
| **32** | `ConnesProlateOperator.lean` | Odd-parity basis complex-shift residual & uniform bound: `prolateOddInfOp_basis_shift_residual_norm_sq`, `prolateOddInfOp_basis_residual_norm_le` (`≤ √2 c² / 3`) |
| **33** | `ConnesProlateOperator.lean` | Full-parity exact `c = 0` spectrum, resolvent & `c²`-continuity: `prolateFullOp_zero_even_eigenpair`, `prolateFullOp_zero_odd_eigenpair`, `prolateFullOp_resolvent_norm_le`, `prolateFullOp_sub_norm_le` |
| **34** | Plan, paper & full build | Sync `docs/riemann-spectral-bridges-plan.md` & `docs/grassmannian-sato-adelic-carleman-weierstrass-weil-rh-gaps-paper.md` with Cycles 14–33; verify full `make signals_build`, `git diff --check`, and Markdown math/table audits |

### 8.3 Cycles 35–55 Progress Log (Unconditional Baby Steps)

| Cycle | Module | Delivered Definitions & Zero-`sorry` Theorems |
| :--- | :--- | :--- |
| **35** | `ConnesProlateOperator.lean` | Full-parity operator-core convergence & uniqueness: `prolateFullTrunc`, `prolateFullTrunc_mem_dom`, `prolateFullOp_trunc_tendsto`, `prolateFullOp_eq_of_trunc_eq` |
| **36** | `ConnesProlateOperator.lean` | Full-parity `c = 0` spectral nonnegativity & `λ → ∞` strong-limit bridge: `prolateFullOp_zero_eigenvalue_nonneg`, `prolateFull_limit_spectral_realization` |
| **37** | `ConnesProlateOperator.lean` | Full-parity basis complex-shift Weyl residuals: `prolateFullOp_even_basis_residual_norm_sq`, `prolateFullOp_odd_basis_residual_norm_sq` |
| **38** | `ConnesProlateOperator.lean` | Full-parity unit basis norms & relative Weyl reality: `prolateFullPair_even_basis_norm`, `prolateFullPair_odd_basis_norm`, `weyl_im_eq_zero_of_prolateFull_relative_residual` |
| **39** | `ConnesProlateOperator.lean` | Even/odd sector orthogonality & invariant action: `prolateFullPair_even_odd_inner_eq_zero`, `prolateFullPair_norm_sq_split`, `prolateFullOp_apply_pair` |
| **40** | `ConnesProlateOperator.lean` | Exact parity decoupling of eigenpairs & Weyl residuals: `prolateFullOp_eigenpair_iff`, `prolateFullOp_pair_residual_norm_sq` |
| **41** | `ConnesProlateOperator.lean` | Uniform even-mode basis bound & two-sector Weyl lift: `prolateInfOp_basis_residual_norm_le_sqrt2`, `weyl_im_eq_zero_of_both_sectors` |
| **42** | `ConnesProlateOperator.lean` | Odd-parity finite-to-infinite boundary leakage: `prolateEmbed_mem_odd_dom`, `prolateOddInfOp_embed_tail`, `prolateOddInfOp_embed_tail_norm` |
| **43** | `AdelicRenormalization.lean` | Finite-cutoff `det₁` nonvanishing & direct modulus ratios: `finset_det1_ne_zero_of_re_pos`, `norm_finset_det2_eq_norm_det1_mul_exp`, `norm_finset_det3_eq_norm_det1_mul_exp` |
| **44** | `AdelicRenormalization.lean` | Disjoint prime-shell multiplicativity: `finset_det1_union_disjoint`, `finset_det2_union_disjoint`, `finset_det3_union_disjoint` |
| **45** | `AdelicRenormalization.lean` | Nested-cutoff `S₁ ⊆ S₂` shell factorizations: `finset_det2_subset_factor`, `finset_det3_subset_factor`, `finset_det3_sdiff_eq_div` |
| **46** | `AdelicRenormalization.lean` | Empty-cutoff normalization & strict modulus positivity on `Re(s) > 0`: `finset_det_empty`, `norm_finset_det_pos_of_re_pos` |
| **47** | `AdelicRenormalization.lean` | Exact log-modulus counterterm differences on `Re(s) > 0`: `log_norm_finset_det2_sub_det1`, `log_norm_finset_det3_sub_det2` |
| **48** | `AdelicRenormalization.lean` | Telescoping `det₃ − det₁` log-modulus & Euler recovery: `log_norm_finset_det3_sub_det1`, `log_norm_finset_euler_eq_det3_sub_counterterm` |
| **49** | `AutomorphicGLNWeil.lean` | Left-half-plane Cayley equivalence & power growth: `gln_cayley_norm_gt_one_iff_re_lt_half`, `gln_cayley_pow_norm_gt_one_of_re_lt_half` |
| **50** | `AutomorphicGLNWeil.lean` | Conjugation equivariance & real-zero reality: `gln_cayley_conj`, `gln_li_summand_conj`, `gln_li_summand_im_eq_zero_of_real` |
| **51** | `AutomorphicGLNWeil.lean` | Critical-line unitarity & zero-order sum vanishing: `gln_critical_line_cayley_inv_eq_conj`, `gln_li_sum_zero_order` |
| **52** | `AutomorphicGLNWeil.lean` | Weight monotonicity & strict right-half-plane sum positivity: `gln_li_sum_mono_weights_of_witness`, `gln_li_sum_pos_of_exists_gt_half` |
| **53** | `AutomorphicGLNWeil.lean` | Disjoint-union additivity & subset monotonicity: `gln_li_sum_union_disjoint`, `gln_li_sum_subset_le_of_witness` |
| **54** | `AutomorphicGLNWeil.lean` | Shell-difference identity & strict subset growth: `gln_li_sum_sdiff_eq_sub`, `gln_li_sum_subset_lt_of_exists_gt_half` |
| **55** | Plan, paper & full build | Sync `docs/riemann-spectral-bridges-plan.md` & `docs/grassmannian-sato-adelic-carleman-weierstrass-weil-rh-gaps-paper.md` with Cycles 35–54; verify full `make signals_build`, `git diff --check`, and Markdown math/table audits |

### 8.4 Cycles 56–59 Progress Log (Broader Unconditional Suites)

| Cycle | Module | Delivered Definitions & Zero-`sorry` Theorems |
| :--- | :--- | :--- |
| **56** | `ConnesProlateOperator.lean` | Odd-parity & full-parity finite-to-infinite boundary-leakage suite: `prolateOddFinCoord`, `prolateOddFinLin`, `prolateOddFin_symm`, `prolateOddOp`, `prolateOddInfOp_embed_sub_embed_op`, `prolateOddInfOp_embed_boundary_leakage_norm`, `prolateOddInfOp_embed_eigenpair_residual_le`, `prolateFullEmbed`, `prolateFullEmbed_norm_sq`, `prolateFullEmbed_mem_dom`, `prolateFullOp_embed_boundary_leakage_norm_sq`, `prolateFullOp_embed_eigenpair_residual_le` |
| **57** | `AdelicRenormalization.lean` | Quantitative counterterm bounds, critical-line envelopes & conjugation symmetry: `norm_nat_cpow_neg`, `norm_nat_cpow_neg_sq`, `abs_log_norm_finset_det2_sub_det1_le`, `abs_log_norm_finset_det3_sub_det2_le`, `abs_log_norm_finset_det3_sub_det1_le`, `abs_log_norm_finset_euler_sub_det3_le`, `abs_log_norm_finset_det3_sub_det2_critical_line_le`, `abs_log_norm_finset_det2_sub_det1_critical_line_le`, `log_norm_finset_det3_union_disjoint`, `log_norm_finset_det3_sdiff_eq_sub`, `norm_weierstrassE1_le`, `norm_weierstrassE2_le`, `norm_weierstrassE3_le`, `norm_finset_det3_le_prod_envelope`, `weierstrassE_conj` |
| **58** | `AutomorphicGLNWeil.lean` | Low-order (`n = 1, 2`) Li identities, unconditional strip positivity, triangle bounds & off-line divergence: `gln_li_summand_one`, `gln_li_summand_one_re`, `gln_li_summand_one_re_pos_of_re_pos`, `gln_li_sum_one_pos_of_strip`, `gln_li_pair_one_re_eq`, `gln_li_pair_one_re_pos_of_strip`, `gln_li_summand_one_on_critical_line`, `gln_li_summand_two`, `abs_gln_li_summand_re_le`, `abs_gln_li_sum_le`, `abs_gln_li_sum_le_two_mul_weight_sum_of_witness`, `gln_quartet_offline_tendsto_atTop` |
| **59** | Plan, paper & full build | Sync `docs/riemann-spectral-bridges-plan.md` & `docs/grassmannian-sato-adelic-carleman-weierstrass-weil-rh-gaps-paper.md` with Cycles 56–58; verify full `make signals_build`, `git diff --check`, and Markdown math/table audits |

### 8.5 Cycles 60–65 Progress Log (Unconditional Baby Steps)

| Cycle | Module | Delivered Definitions & Zero-`sorry` Theorems |
| :--- | :--- | :--- |
| **60** | `ConnesProlateOperator.lean` | Two-sided basis Rayleigh diagonal sandwiches (even & odd): `prolateInfOp_basis_diag_bounds`, `prolateOddInfOp_basis_diag_bounds` |
| **61** | `ConnesProlateOperator.lean` | Full-parity basis Rayleigh expectations & two-sided sandwiches: `prolateFullOp_even_basis_inner_eq_diag`, `prolateFullOp_odd_basis_inner_eq_diag`, `prolateFullOp_even_basis_diag_bounds`, `prolateFullOp_odd_basis_diag_bounds` |
| **62** | `AdelicRenormalization.lean` | Finite-cutoff `det₁`/`det₂`/`det₃` conjugation equivariance & modulus invariance: `finset_det1_conj`, `finset_det2_conj`, `finset_det3_conj`, `norm_finset_det3_conj` |
| **63** | `AdelicRenormalization.lean` | Real-axis `det₃` reality & Euler-product log-modulus shell laws: `finset_det3_im_eq_zero_of_real`, `log_norm_finset_euler_union_disjoint`, `log_norm_finset_euler_sdiff_eq_sub`, `abs_log_norm_finset_euler_sdiff_sub_det3_le` |
| **64** | `AutomorphicGLNWeil.lean` | `n = 2` real part, unconditional `n = 1` quartet positivity & weight monotonicity: `gln_li_summand_two_re`, `gln_quadruple_li_summand_one_eq`, `gln_quadruple_li_summand_one_pos_of_strip`, `gln_li_sum_one_mono_weights_of_strip` |
| **65** | Plan, paper & full build | Sync `docs/riemann-spectral-bridges-plan.md` & `docs/grassmannian-sato-adelic-carleman-weierstrass-weil-rh-gaps-paper.md` with Cycles 60–64; verify full `make signals_build`, `git diff --check`, and Markdown math/table audits |

### 8.6 Cycles 66–86 Progress Log (Zero-Warning Lean Cleanup & 21 Unconditional Baby Steps)

| Cycle | Module | Delivered Definitions & Zero-`sorry` Theorems |
| :--- | :--- | :--- |
| **REF** | 10 Signals modules | Clear all 13 compiler/linter warnings (`lake build`: `7,977/7,977` jobs, `0` errors, `0` warnings) |
| **66** | `ConnesProlateOperator.lean` | Odd-parity finite-section quadratic form identity: `prolateOddOp_inner_re_eq_quadForm` |
| **67** | `ConnesProlateOperator.lean` | Odd-parity finite-section eigenvalue reality & strict positivity: `prolateOddOp_eigenvalue_real_and_pos` |
| **68** | `ConnesProlateOperator.lean` | Sharp spectral floor `2 ≤ lam.re` for odd-parity truncations: `prolateOddQuadForm_ge_two_mul_sum_sq`, `prolateOddOp_eigenvalue_ge_two` |
| **69** | `ConnesProlateOperator.lean` | Unconditional odd-parity finite-section resolvent bijectivity (`μ ≠ 0`): `prolateOddOp_shift_bijective` |
| **70** | `ConnesProlateOperator.lean` | Unconditional even-parity finite-section resolvent bijectivity (`μ ≠ 0`): `prolateEvenOp_shift_bijective` |
| **71** | `ConnesProlateOperator.lean` | Orthogonality of odd-parity finite-section eigenvectors: `prolateOddOp_eigenvectors_orthogonal` |
| **72** | `ConnesProlateOperator.lean` | Orthogonality of even-parity finite-section eigenvectors: `prolateEvenOp_eigenvectors_orthogonal` |
| **73** | `AdelicRenormalization.lean` | Finite-cutoff `det₁`/`det₂` modulus conjugation invariance: `norm_finset_det1_conj`, `norm_finset_det2_conj` |
| **74** | `AdelicRenormalization.lean` | Real-axis reality of finite-cutoff `det₁` and `det₂`: `finset_det1_im_eq_zero_of_real`, `finset_det2_im_eq_zero_of_real` |
| **75** | `AdelicRenormalization.lean` | Log-modulus shell laws for `det₁` on `Re(s) > 0`: `log_norm_finset_det1_union_disjoint`, `log_norm_finset_det1_sdiff_eq_sub` |
| **76** | `AdelicRenormalization.lean` | Log-modulus shell laws for `det₂` on `Re(s) > 0`: `log_norm_finset_det2_union_disjoint`, `log_norm_finset_det2_sdiff_eq_sub` |
| **77** | `AdelicRenormalization.lean` | Shell counterterm defect bound (`det₂` vs `det₁`): `abs_log_norm_finset_det2_sdiff_sub_det1_le` |
| **78** | `AdelicRenormalization.lean` | Shell counterterm defect bound (`det₃` vs `det₂`): `abs_log_norm_finset_det3_sdiff_sub_det2_le` |
| **79** | `AdelicRenormalization.lean` | Critical-line `det₃` vs `det₂` shell counterterm bound: `abs_log_norm_finset_det3_sdiff_sub_det2_critical_line_le` |
| **80** | `AutomorphicGLNWeil.lean` | General-`n` quartet real-part collapse: `gln_quadruple_li_summand_eq_two_mul_pair` |
| **81** | `AutomorphicGLNWeil.lean` | Critical-line `n = 2` formula & sharp `[0, 2]` bounds: `gln_li_summand_two_on_critical_line` |
| **82** | `AutomorphicGLNWeil.lean` | Unconditional `n = 1` subset monotonicity on `Re(ρ) > 0`: `gln_li_sum_one_subset_mono_of_strip` |
| **83** | `AutomorphicGLNWeil.lean` | Unconditional `n = 1` strict shell growth on `Re(ρ) > 0`: `gln_li_sum_one_strict_growth_of_strip` |
| **84** | `AutomorphicGLNWeil.lean` | `n = 1` conjugate-pair symmetry & nonnegativity on `Re(ρ) > 0`: `gln_li_pair_one_re_conj`, `gln_li_sum_one_nonneg_of_strip` |
| **85** | `AutomorphicGLNWeil.lean` | General-`n` conjugate real-part invariance & critical-line quartet `[0, 8]` bounds: `gln_li_summand_conj_re_eq`, `gln_quadruple_li_summand_bounds_of_critical_line` |
| **86** | Plan, paper & full build | Sync `docs/riemann-spectral-bridges-plan.md` & `docs/grassmannian-sato-adelic-carleman-weierstrass-weil-rh-gaps-paper.md` with Cycles 66–85; verify full `make signals_build` (`0` errors, `0` warnings), `git diff --check`, and Markdown math/table audits |

---

## 9. Detailed Closure Plan for the Three Remaining Open Tracks (`RH-OPEN-2`, Global $\lambda \to \infty$ `SpectralRealization`, and Global $X \to \infty$ Adelic Trace-Norm Convergence)

With Cycles 1–86 complete (`7,977/7,977` Lake jobs, zero `sorry`, zero warnings) and `RH-OPEN-1` (`LidskiiFredholmDetCertificate` on Hardy $H_+$) unconditionally discharged, the constructive frontier in `Signals.Pending.RHConstructiveSpectralBoundaries` consists of three distinct infinite-dimensional / automorphic tracks. This section breaks each track into: (i) its exact Lean target gate, (ii) unconditionally provable intermediate theorems that can be formalized immediately in `Signals`, and (iii) the exact pure-mathematics bottleneck that must remain unaxiomatized until proved.

### 9.1 Track A: Unconditional $\mathrm{GL}_N$ GRH / Lagarias Li Positivity (`RH-OPEN-2`)

- **Target Pending Gate:** `RHConstructiveSpectralBoundaries.automorphicGLNWeilPositivity` in `src/signals/Signals/Pending.lean`, extending `src/signals/Signals/SatoGrassmannian/AutomorphicGLNWeil.lean`.
- **Current Verified Baseline:** `AutomorphicGLNWitness`, Cayley transform `glnCayleyTransform`, open/closed-disk right- and left-half-plane dichotomies, conjugation equivariance, general-$n$ quartet collapse (`gln_quadruple_li_summand_eq_two_mul_pair`), critical-line `[0, 2]`/`[0, 8]` bounds, unconditional strip positivity for $n = 1$ (`gln_li_sum_one_pos_of_strip`, `gln_quadruple_li_summand_one_pos_of_strip`), subset/weight monotonicity, strict shell growth, and exponential off-line quartet divergence (`gln_quartet_offline_tendsto_atTop`).

| Stage | Objective | Concrete Lean 4 / Rust Deliverables | Epistemic Status |
| :--- | :--- | :--- | :--- |
| **A1** | Completed automorphic $L$-function & functional-equation data | Implemented `AutomorphicLData (N : ℕ)` (`degree_pos`, `conductor`, `rootNumber` with $\|\varepsilon(\pi)\| = 1$, `archParams`, `isSelfDual`, `in_strip`, `func_eq_closed`, `self_dual_conj`), `zero_ne_zero`, `zero_ne_one`, `toGLNWitness_of_grh`, `quartet_closed_of_selfDual`, `gln_li_pair_two_re_conj`, and `gln_li_sum_one_sdiff_eq_sub` in `AutomorphicGLNWeil.lean` | **Machine-Verified (Zero `sorry`)** |
| **A2** | Infinite-sum Lagarias generalized Li coefficients & Weil explicit formula | Implemented unitary critical-line reflection pair `glnPairLiSummand` (`gln_one_sub_conj_eq_self_of_re_eq_half`, `glnPairLiSummand_symm`, `glnPairLiSummand_on_critical_line`, `glnPairLiSummand_one_pos_of_strip`), infinite-sum `glnInfiniteLiCoeff` (`glnInfiniteLiCoeff_nonneg_of_grh`, `glnInfiniteLiCoeff_summable_and_sandwich_of_grh`), and `LagariasExplicitSplit` (`arch_add_fin_nonneg_of_grh`, unconditional strip positivity `arch_add_fin_one_pos_of_strip`) in `AutomorphicGLNWeil.lean` | **Machine-Verified (Zero `sorry`)** |
| **A3** | Full Bombieri–Lagarias equivalence $\bigl(\forall n \ge 1, \operatorname{Re}\lambda_n(\pi) \ge 0\bigr) \iff \mathrm{GRH}(\pi)$ | Proved `exists_pow_re_gt_of_one_lt_norm` via compactness of $S^1 \subset \mathbb{C}$, yielding exact unconditional equivalences `gln_li_summand_all_nonneg_iff_re_ge_half` and `gln_pair_li_all_nonneg_iff_re_eq_half` on the open critical strip $0 < \operatorname{Re}(\rho) < 1$ | **Machine-Verified (Zero `sorry`)** |
| **A4** | Unconditional low-order & generating-function controls | Proved `gln_pair_li_sum_one_pos_of_strip` (unconditional $n=1$ pair-sum positivity) and `gln_offline_generating_radius_lt_one` (off-line generating-series radius obstruction $r \in (0, 1)$), paired with existing Rust/PyO3 $\mathrm{GL}_1$/$\mathrm{GL}_2$ Li audits | **Machine-Verified (Zero `sorry`)** |
| **A5** | Unconditional Weil–Lagarias positivity for all cuspidal unitary $\pi$ on $\mathrm{GL}_N(\mathbb{A}_{\mathbb{Q}})$ | Prove $W_\pi(f * \tilde{f}) \ge 0$ for all Schwartz–Bruhat test functions $f$ (or $\operatorname{Re}(\lambda_n(\pi)) \ge 0$ for all $n \ge 1$) without assuming GRH | **Open Pure-Mathematics Frontier (Pending)** |

- **Exact Promotion Gate for `RH-OPEN-2`:** Stage **A5** is strictly stronger than classical RH for $\zeta(s)$ and is not required for the $\zeta(s)$ spectral argument. Do not promote `automorphicGLNWeilPositivity` out of `Signals.Pending` without an unconditional proof of Stage **A5** (e.g., via an automorphic trace-formula positivity theorem for all cuspidal unitary $\pi$).

---

### 9.2 Track B: Global $\lambda \to \infty$ `SpectralRealization` (`RH-OPEN-3a` / `SelfAdjointSpectralOperatorCertificate`)

- **Target Pending Gate:** `SelfAdjointSpectralOperatorCertificate` in `src/signals/Signals/Pending.lean` and `RemainingGaps.SpectralRealization` in `src/signals/Signals/SatoGrassmannian/RemainingGaps.lean`, extending `src/signals/Signals/SatoGrassmannian/ConnesProlateOperator.lean`.
- **Current Verified Baseline:** Complete even (`prolateInfOp`), odd (`prolateOddInfOp`), and full parity-decomposed (`prolateFullOp`) Kato–Rellich self-adjoint closures on $\ell^2(\mathbb{N})$ and `ProlateFullL2` for every $c \in \mathbb{R}$, exact $c = 0$ spectrum `{n(n+1)}`, finite-section spectral reality, positivity, sharp odd floor `2 ≤ lam.re`, unconditional $\mu \neq 0$ resolvent bijectivity, eigenvector orthogonality, operator-core graph-norm convergence, finite-to-infinite boundary-leakage residuals, and `P_inf`-free Weyl-sequence criteria (`weyl_allRealZeros_of_prolateFull_weyl_sequence`).

| Stage | Objective | Concrete Lean 4 / Rust Deliverables | Epistemic Status |
| :--- | :--- | :--- | :--- |
| **B1** | Finite-section spectral completeness & explicit $(N, c^2)$ spectral envelopes | Proved `prolateEvenEnd`/`prolateOddEnd` symmetry (`prolateEvenEnd_isSymmetric`, `prolateOddEnd_isSymmetric`), finite-dimensional spectral theorem (`prolateEvenOp_exists_orthonormal_eigenbasis`, `prolateOddOp_exists_orthonormal_eigenbasis` with sharp floor `2 ≤ ev i`), and explicit $(N, c^2)$ operator-norm & eigenvalue bounds (`prolateEvenOp_norm_le`, `prolateEvenOp_eigenvalue_le`) in `ConnesProlateOperator.lean` | **Machine-Verified (Zero `sorry`)** |
| **B2** | Strong resolvent convergence $P_c^{(N)} \to P_c$ as $N \to \infty$ (fixed $c = 2\pi\lambda^2$) | Proved quantitative finite-to-infinite resolvent error bound `prolateFullOp_resolvent_truncation_error_le` and zero-pollution operator-core convergence `prolateFullOp_strong_resolvent_convergence_of_trunc` on `ProlateFullL2` | **Machine-Verified (Zero `sorry`)** |
| **B3** | Continuous $L^2(\mathbb{R})$ prolate operator & Fourier commutation | Formalized `ProlateFourierCommutationBridge` (unitary intertwining `U : H ≃ₗᵢ[ℂ] ProlateFullL2` with `prolateFullOp c` and commuting unitary Fourier operator `F : H ≃ₗᵢ[ℂ] H`), proving `eigenvalue_im_eq_zero`, Slepian–Pollak–Landau `fourier_preserves_eigenspace`, and `weyl_allRealZeros` | **Machine-Verified (Zero `sorry`)** |
| **B4** | Semilocal $S$-place Weil quadratic form & scale-$\lambda$ Weyl residuals | Formalized `SemilocalAdelicProlateFamily` (`places`, `places_mono`, `lamScale`, `cutoff`, `cParam`) and proved the exact two-term Weyl residual error-budget theorem `semilocal_prolate_weyl_im_eq_zero_of_finite_and_leakage_tendsto_zero` (finite-section residual + boundary-mode leakage $\to 0 \implies \operatorname{Im}(z) = 0$) | **Machine-Verified (Zero `sorry`)** |
| **B5** | Global $\lambda \to \infty, S \nearrow \mathcal{P} \cup \{\infty\}$ vanishing-residual Weyl sequence for every zero of $\Xi(z)$ | Construct an explicit sequence $(\lambda_m, S_m, \psi_m)$ (or limiting self-adjoint operator $P_\infty$) such that for *every* $z \in \mathbb{C}$ with $\Xi(z) = 0$, $\|(P_{\lambda_m,S_m} - z)\psi_m\| / \|\psi_m\| \to 0$ with no off-line leakage or missing zeros | **Open Pure-Mathematics Frontier (Pending)** |

- **Exact Promotion Gate for `SelfAdjointSpectralOperatorCertificate`:** By `weyl_allRealZeros_of_prolateFull_weyl_sequence` and `RemainingGaps.allRealZeros_of_spectral_realization`, Stage **B5** is the **minimal open core** of the RH spectral argument (it immediately implies `AllRealZeros Ξ` without needing `RH-OPEN-2`). Until Stage **B5** is proved unconditionally, `SelfAdjointSpectralOperatorCertificate` remains in `Signals.Pending`.

---

### 9.3 Track C: Global $X \to \infty$ Adelic Trace-Norm Convergence (`RH-OPEN-3b` / `AdelicSatoTraceLimitCertificate`)

- **Target Pending Gate:** `AdelicSatoTraceLimitCertificate` in `src/signals/Signals/Pending.lean`, extending `src/signals/Signals/SatoGrassmannian/AdelicRenormalization.lean`, `CarlemanWeierstrass.lean`, and `TraceIdealInstance.lean`.
- **Current Verified Baseline:** Exact `det₁`/`det₂`/`det₃` Weierstrass–Carleman hierarchy, finite-cutoff counterterm factorization (`finset_euler_prod_eq_det3_mul_counterterm`), disjoint-union and nested-cutoff shell factorizations, nonvanishing and strict modulus positivity on $\operatorname{Re}(s) > 0$, conjugation equivariance, real-axis reality, telescoping log-modulus shifts, and quantitative shell counterterm defect bounds including the critical-line harmonic bound `abs_log_norm_finset_det3_sdiff_sub_det2_critical_line_le` ($\tfrac{1}{2}\sum_{p \in S_2 \setminus S_1} p^{-1}$).

| Stage | Objective | Concrete Lean 4 / Rust Deliverables | Epistemic Status |
| :--- | :--- | :--- | :--- |
| **C1** | Local Taylor bounds on $E_2(z) - 1$ and $E_3(z) - 1$ & real-axis sign laws | Proved quantitative remainder bounds `norm_weierstrassE2_sub_one_le`, `norm_weierstrassE3_sub_one_le`, and uniform unit-disk bound `norm_weierstrassE3_sub_one_le_on_unit_disk`, plus real-axis strict positivity `weierstrassE1_re_pos_of_real`, `weierstrassE2_re_pos_of_real`, `weierstrassE3_re_pos_of_real`, and `finset_det3_re_pos_of_real` in `AdelicRenormalization.lean` | **Machine-Verified (Zero `sorry`)** |
| **C2** | Unconditional infinite-product convergence of $\det_3(I - K(s))$ on $\operatorname{Re}(s) > \tfrac{1}{3}$ | Defined `adelicPrimeEigenval`, proved Schatten $\ell^k$ summability `summable_norm_adelicPrimeEigenval_pow` on $\operatorname{Re}(s) > 1/k$, and proved unconditional infinite-product convergence & nonvanishing `det3_adelic_multipliable_and_ne_zero_of_re_gt_one_third` (covering $\operatorname{Re}(s) = \tfrac{1}{2}$), `det2_adelic_multipliable_and_ne_zero_of_re_gt_half`, and `det1_adelic_multipliable_and_ne_zero_of_re_gt_one` | **Machine-Verified (Zero `sorry`)** |
| **C3** | Schatten $\mathcal{I}_3$ / $\mathcal{I}_2$ / $\mathcal{I}_1$ prime-diagonal tail convergence & finite-range `det₃` limit | Defined `adelicSchattenTailPow`, proved `adelicSchattenTailPow_tendsto_zero` (unconditionally covering $\mathcal{I}_1, \mathcal{I}_2, \mathcal{I}_3$), critical-line specialization `adelic_I3_tail_tendsto_zero_critical_line`, and finite-range convergence `adelic_det3_finset_range_tendsto_tprod` | **Machine-Verified (Zero `sorry`)** |
| **C4** | Counterterm separation, Mertens $\tfrac{1}{2}\log\log X$ extraction & archimedean completion | Defined `completedEulerApprox` and proved `completedEulerApprox_eq_arch_mul_det3_mul_counterterm` plus the exact critical-line log-modulus decomposition `log_norm_completedEulerApprox_critical_line_split` (paired with `abs_log_norm_finset_det3_sdiff_sub_det2_critical_line_le` and Rust multi-cutoff audits) | **Machine-Verified (Zero `sorry`)** |
| **C5** | Non-circular global $X \to \infty$ adelic trace-norm limit recovering $\xi(s)$ across $0 < \operatorname{Re}(s) < 1$ | Construct a single renormalized adelic/Sato Grassmannian trace-class (or $\mathcal{I}_3$-regularized) operator family whose $X \to \infty$ determinant limit recovers $\xi(s)$ on the critical strip without circularly assuming the analytic continuation or critical-line convergence of $\sum_p p^{-s}$ | **Open Pure-Mathematics Frontier (Pending)** |

- **Exact Promotion Gate for `AdelicSatoTraceLimitCertificate`:** Stages **C1–C4** are unconditionally provable and rigorously separate the convergent $\mathcal{I}_3$ product on $\operatorname{Re}(s) > \tfrac{1}{3}$ from the divergent counterterm. Promoting `AdelicSatoTraceLimitCertificate` out of `Signals.Pending` requires Stage **C5** (a non-circular global adelic trace-norm cancellation of the counterterm recovering $\xi(s)$).

---

### 9.4 Unified Execution Order & Verification Gates

To maximize verified progress while keeping every Millennium-level boundary strictly unaxiomatized, execute the next implementation waves in the following order:

1. **Wave 1 (Immediate Unconditional Baby Steps — Stages A1, B1, C1):**
   - `ConnesProlateOperator.lean`: finite-section Gershgorin / Rayleigh upper bounds in terms of $(N, c^2)$ and finite-dimensional orthonormal eigenbasis existence for `prolateEvenOp` and `prolateOddOp`.
   - `AdelicRenormalization.lean`: local Taylor remainder bounds $\|E_2(z) - 1\| \le C_2 \|z\|^2$ and $\|E_3(z) - 1\| \le C_3 \|z\|^3$ on $\|z\| \le r < 1$, plus real-axis positivity on $s > 0$.
   - `AutomorphicGLNWeil.lean`: `n = 2` quartet symmetry/bounds on the strip, `n = 1` shell-difference identities, and `AutomorphicLData` functional-equation container.
2. **Wave 2 (Infinite-Dimensional & Analytic Convergence — Stages A2–A3, B2, C2–C3):**
   - Strong resolvent convergence $P_c^{(N)} \to P_c$ on `ProlateFullL2` at fixed $c$.
   - Unconditional Cauchy convergence of `finset_det3` and the Schatten-$\mathcal{I}_3$ prime-diagonal operator $K_X(s)$ on $\operatorname{Re}(s) > \tfrac{1}{3}$.
   - Infinite-sum Lagarias Li generating-function equivalence $\bigl(\forall n \ge 1, \operatorname{Re}\lambda_n(\pi) \ge 0\bigr) \iff \mathrm{GRH}(\pi)$.
3. **Wave 3 (Semilocal Adelic & Continuous Prolate Bridges — Stages A4, B3–B4, C4):**
   - Continuous $L^2([-1,1]) \leftrightarrow \ell^2(\mathbb{N})$ prolate bridge and semilocal $S$-place Weil quadratic form residuals.
   - Archimedean completion + Mertens counterterm extraction in `AdelicRenormalization.lean` and Rust/PyO3 multi-cutoff verification.
4. **Verification Gate After Every Wave:**
   - `make signals_build` (zero `sorry`, zero warnings, zero new axioms).
   - Scoped Markdown math-pipe and display-math spacing audits (`tools/fix_markdown_table_math_pipes.py`, `tools/fix_markdown_display_math_spacing.py`) + `pytest -q tests/test_markdown_display_math_spacing.py tests/test_markdown_table_math_pipes.py` + `git diff --check`.
   - Never axiomatize Stages **A5**, **B5**, or **C5**; keep `RHConstructiveSpectralBoundaries` and `AlpogeRHWitness` strictly conditional in `Signals.Pending`.

---

## 10. Sub-Stage Decomposition & Exact Reduction Plan for Stages A5, B5, and C5

With all twelve unconditional intermediate stages (**A1–A4**, **B1–B4**, **C1–C4**) now machine-verified (`7,977/7,977` Lake jobs, zero `sorry`, zero warnings), only the three Millennium-level global closure gates remain open:
- **Stage A5:** Unconditional $\mathrm{GL}_N$ GRH / Weil–Lagarias positivity for all cuspidal unitary $\pi$ on $\mathrm{GL}_N(\mathbb{A}_{\mathbb{Q}})$ (`RH-OPEN-2`).
- **Stage B5:** Global $\lambda \to \infty, S \nearrow \mathcal{P} \cup \{\infty\}$ vanishing-residual Weyl sequence / `SpectralRealization` for every zero of $\Xi(z) = \xi(\tfrac{1}{2} + iz)$ (`RH-OPEN-3a` / `SelfAdjointSpectralOperatorCertificate`).
- **Stage C5:** Non-circular global $X \to \infty$ adelic trace-norm limit recovering $\xi(s)$ across $0 < \operatorname{Re}(s) < 1$ (`RH-OPEN-3b` / `AdelicSatoTraceLimitCertificate`).

Because **A5-Core** and **B5-Core** are mathematically equivalent to (or strictly stronger than) the unsolved Riemann Hypothesis and **C5-Core** requires a non-circular global adelic counterterm cancellation across the critical strip, **no Lean code may axiomatize or falsely claim to close these cores**. Instead, this plan decomposes each Stage-5 gate into:
1. **Executable Reduction Theorems (`A5-Red`, `B5-Red`, `C5-Red`, and a unified `Pending.lean` assembly constructor)** — immediately formalizable in Lean 4 with zero `sorry` and zero axioms, reducing each gate to its smallest possible non-redundant mathematical obligation; and
2. **Exact Open Pure-Mathematics Cores (`A5-Core`, `B5-Core`, `C5-Core`)** — explicitly isolated in `Signals.Pending`.

### 10.1 Stage A5 Decomposition (`AutomorphicGLNWeil.lean`)

| Sub-Stage | Role | Concrete Lean 4 Deliverable | Epistemic Status |
| :--- | :--- | :--- | :--- |
| **A5-Red.1** | Pairwise Li-to-GRH Reduction | Implemented `AutomorphicA5PairPositivityWitness` and proved `gln_a5_grh_of_pair_li_nonneg`: for any `AutomorphicLData N`, if every nontrivial zero $\rho$ satisfies $\forall n, 0 \le \mathrm{glnPairLiSummand}\;\rho\;n$, then `AutomorphicGLNWitness N L.NonTrivialLZero` holds unconditionally (via `gln_pair_li_all_nonneg_iff_re_eq_half`) | **Machine-Verified (Zero `sorry`)** |
| **A5-Red.2** | Automorphic Weil Quadratic Form Bridge | Implemented `AutomorphicWeilQuadraticForm` (zero-spectral Hermitian sum $\sum_k m_k \|\hat{f}(\rho_k)\|^2$ with $m_k \ge 0$) and proved `gln_a5_weil_form_nonneg` plus `gln_a5_explicit_split_nonneg_of_pair_positivity` | **Machine-Verified (Zero `sorry`)** |
| **A5-Core** | Unconditional $\mathrm{GL}_N$ GRH / Weil Positivity | Supply an unconditional proof of $\forall \pi \in \mathcal{A}_{\mathrm{cusp}}(\mathrm{GL}_N), \forall n \ge 1, \operatorname{Re}\lambda_n(\pi) \ge 0$ (or $W_\pi(f * \tilde{f}) \ge 0$) | **Open Pure-Mathematics Core (Unaxiomatized)** |

### 10.2 Stage B5 Decomposition (`ConnesProlateOperator.lean`)

| Sub-Stage | Role | Concrete Lean 4 Deliverable | Epistemic Status |
| :--- | :--- | :--- | :--- |
| **B5-Red.1** | Global Semilocal Weyl Witness $\implies$ `AllRealZeros Ξ` | Implemented `ProlateB5SemilocalWeylWitness Ξ` bundling a `SemilocalAdelicProlateFamily` and, for every zero $z$ of $\Xi$, finite-section vectors `(ve m, vo m)` with uniform norm floor $\delta > 0$, vanishing finite-section residual, and vanishing boundary leakage; proved `prolate_b5_allRealZeros_of_semilocal_weyl_witness : AllRealZeros Ξ` | **Machine-Verified (Zero `sorry`)** |
| **B5-Red.2** | Semilocal Weyl Witness $\implies$ `Λ_dBN = 0 ∧ AllRealZeros Ξ` | Proved `prolate_b5_dbn_eq_zero_and_rh_of_semilocal_weyl_witness`: combining `ProlateB5SemilocalWeylWitness Ξ` with Pólya forward-heat preservation (`hInit`, `hForward`, `hRT`, `hBdd`) yields `dBNConstant Flow = 0 ∧ AllRealZeros (Flow 0)` directly | **Machine-Verified (Zero `sorry`)** |
| **B5-Core** | Unconditional Global $\lambda \to \infty, S \nearrow \mathcal{P} \cup \{\infty\}$ Weyl Construction | Construct an explicit unconditional inhabitant of `ProlateB5SemilocalWeylWitness Ξ` (or `SpectralRealization P_∞ Ξ`) for $\Xi(z) = \xi(\tfrac{1}{2} + iz)$ | **Open Pure-Mathematics Core (Unaxiomatized)** |

### 10.3 Stage C5 Decomposition (`AdelicRenormalization.lean`)

| Sub-Stage | Role | Concrete Lean 4 Deliverable | Epistemic Status |
| :--- | :--- | :--- | :--- |
| **C5-Red.1** | Critical-Strip Zero Criterion via Renormalized Counterterm | Implemented `AdelicC5RenormalizedLimitWitness archFactor xi` on $\operatorname{Re}(s) > \tfrac{1}{3}$ and proved `adelic_c5_zero_iff_renormalized_counterterm_tendsto_zero`: since `∏' n, E₃(adelicPrimeEigenval s n) ≠ 0` and `archFactor s ≠ 0`, `xi s = 0` holds iff the renormalized counterterm factor `exp(-∑_{p ∈ S_X}(p^{-s} + ½ p^{-2s})) * renorm X s → 0` | **Machine-Verified (Zero `sorry`)** |
| **C5-Red.2** | Critical-Line Divergence Criterion (`Re ∑(p^{-s} + ½ p^{-2s}) → +∞`) | Proved `adelic_c5_critical_line_zero_of_counterterm_tendsto_atTop`: on $s = \tfrac{1}{2} + it$, if the real counterterm `Re ∑_{p ∈ S_X}(p^{-s} + ½ p^{-2s}) → +∞`, then `‖completedEulerApprox archFactor S_X s‖ → 0` unconditionally (using `adelic_det3_finset_range_tendsto_tprod`) | **Machine-Verified (Zero `sorry`)** |
| **C5-Core** | Non-Circular Global $X \to \infty$ Adelic Trace-Norm Recovery of $\xi(s)$ | Construct a single non-circular renormalized adelic/Sato Grassmannian operator family whose $X \to \infty$ determinant recovers $\xi(s)$ across $0 < \operatorname{Re}(s) < 1$ | **Open Pure-Mathematics Core (Unaxiomatized)** |

### 10.4 Unified Stage-5 Assembly Bridge (`Pending.lean`)

- **Machine-Verified (Zero `sorry`):** Implemented `RHConstructiveSpectralBoundaries.ofStage5Witnesses` in `src/signals/Signals/Pending.lean`, showing that supplying an `AdelicSatoTraceLimitCertificate H`, a `SelfAdjointSpectralOperatorCertificate H`, and an `AutomorphicA5PairPositivityWitness N` discharges `RHConstructiveSpectralBoundaries H` with zero extra glue, leaving **A5-Core**, **B5-Core**, and **C5-Core** as the exact, minimal unaxiomatized frontier.

---

## 11. Unified Classical RH Bridge & Concrete Mathlib `riemannZeta` Closure Plan (`RH-OPEN-4` + Stage-5 Cores)

Sections 9–10 proved all twelve unconditional intermediate stages (**A1–A4**, **B1–B4**, **C1–C4**) and the abstract Stage-5 reductions (**A5-Red**, **B5-Red**, **C5-Red**), but those reductions still operate on abstract predicates (`NonTrivialZetaZero`, `L.NonTrivialLZero`, `Ξ`). To close the final structural gap between our spectral/adelic machinery and **Classical RH**—while strictly honoring the epistemic rule that the unsolved Millennium Problem itself must **never** be axiomatized—this section specifies a four-stage concrete Lean 4 bridge (`src/signals/Signals/SatoGrassmannian/ClassicalRHBridge.lean`, `Pending.lean`, and `SignalsPendingTests.lean`) directly targeting Mathlib's `_root_.RiemannHypothesis`, `riemannZeta`, and `completedRiemannZeta`.

| Stage | Objective | Concrete Lean 4 Deliverables | Epistemic Status |
| :--- | :--- | :--- | :--- |
| **RH-1** | Concrete Mathlib $\zeta(s)$, $\Lambda(s)$, $\xi(s)$, $\Xi(z)$, & `AutomorphicLData 1` | Implemented `NonTrivialRiemannZetaZero`, genuinely entire `riemannXi` (via `completedRiemannZeta₀`, with `riemannXi 0 = riemannXi 1 = 1/2 ≠ 0`), `riemannXiSpectral` ($\Xi(z) = \xi(\tfrac{1}{2} + iz)$), and `riemannZetaAutomorphicData : AutomorphicLData 1` in `ClassicalRHBridge.lean`. Proved unconditionally from Mathlib's `Nonvanishing`, `RiemannZeta`, and `ZetaAsymp`: `nonTrivialRiemannZetaZero_in_strip`, `nonTrivialRiemannZetaZero_one_sub`, `nonTrivialRiemannZetaZero_conj`, `riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero`, `riemannXiSpectral_neg`, `allRealZeros_riemannXiSpectral_iff_RiemannHypothesis`, and `nonempty_alpogeRHWitness_iff_RiemannHypothesis` | **Machine-Verified (Zero `sorry`)** |
| **RH-2** | Stage **A5-Core** ($\mathrm{GL}_1$) $\iff$ Mathlib `RiemannHypothesis` | Proved `riemannHypothesis_of_a5_pair_li_nonneg` and exact equivalence `riemannHypothesis_iff_pair_li_nonneg` in `ClassicalRHBridge.lean`: `_root_.RiemannHypothesis` holds iff every nontrivial zero $\rho$ of Mathlib's `riemannZeta` satisfies $\forall n \in \mathbb{N}, 0 \le \mathrm{glnPairLiSummand}\;\rho\;n$ | **Machine-Verified (Zero `sorry`)** |
| **RH-3** | Stage **B5-Core** $\implies$ Mathlib `RiemannHypothesis` & $\Lambda_{\mathrm{dBN}} = 0$ | Proved `riemannHypothesis_of_b5_semilocal_weyl_witness`, `riemannHypothesis_of_spectral_realization`, and `dbn_eq_zero_and_riemannHypothesis_of_b5_semilocal_weyl_witness` in `ClassicalRHBridge.lean` | **Machine-Verified (Zero `sorry`)** |
| **RH-4** | Stage **C5-Core** $\implies$ Concrete `riemannZeta` Euler Product, Counterterm RH Criterion, Unified Master Equivalence, `Pending.lean`, & Regression Tests | Proved `riemannZeta_inv_eq_tprod_weierstrassE1_of_re_gt_one`, `riemannXi_eq_zero_iff_c5_counterterm_tendsto_zero`, `riemannHypothesis_of_c5_counterterm_nonvanishing_right_half`, and `classical_rh_master_equivalences` in `ClassicalRHBridge.lean`; wired `PostAlpogeRHPendingBoundary.ofClassicalStage5Witnesses` in `Pending.lean` and added regression tests in `SignalsPendingTests.lean` | **Machine-Verified (Zero `sorry`)** |
| **RH-5** | **Open Millennium Pure-Mathematics Core (`A5-Core` / `B5-Core` / `C5-Core` / `RH-OPEN-4`)** | Construct an unconditional inhabitant of any one of: `AutomorphicA5PairPositivityWitness 1` for `riemannZetaAutomorphicData` (`A5-Core` at $N=1$), `ProlateB5SemilocalWeylWitness riemannXiSpectral` (`B5-Core`), `AdelicC5RenormalizedLimitWitness` with right-half-strip nonvanishing (`C5-Core`), or `_root_.RiemannHypothesis` directly (`RH-OPEN-4`) | **Open Pure-Mathematics Core (Strictly Unaxiomatized)** |

### 11.1 Verification & Epistemic Boundary Rules

- Every theorem in **RH-1**–**RH-4** must compile under `make signals_build` with zero `sorry`, zero warnings, and zero custom axioms.
- **RH-5** (`A5-Core`, `B5-Core`, `C5-Core`, and `_root_.RiemannHypothesis` / `RH-OPEN-4`) remains strictly unaxiomatized in `Signals.Pending`: proving any inhabitant of **RH-5** unconditionally solves the open Riemann Hypothesis and immediately yields `_root_.RiemannHypothesis` via **RH-1**–**RH-4**.

---

## 12. What Else Is Needed to Prove RH in Lean 4 (Missing Mathlib Infrastructure vs. Open Mathematical Breakthrough)

With **RH-1**–**RH-4** machine-verified (`8,181/8,181` Lake jobs, zero `sorry`, zero warnings, including Schwarz reflection `riemannXi_conj` / `riemannXiSpectral_conj`, critical-line reality `riemannXiSpectral_im_eq_zero_of_real`, entireness `differentiable_riemannXiSpectral`, exact `iff` equivalences for Stages **A5** and **C5**, and `RHTruthValueCorollaries.ofClassicalRH`), what remains to prove `_root_.RiemannHypothesis` in Lean 4 splits cleanly into **two distinct layers**:

### 12.1 Layer 1: Missing Classical Analytic Number Theory & Operator Infrastructure (Unconditionally Formalizable Today)

Even before any new proof of RH exists, the following six classical 19th/20th-century ingredients are not yet wired to Mathlib's concrete `riemannZeta` in `Signals`:

| Stage | Missing Ingredient | Status & Lean 4 Deliverables | Remaining Deeper Analysis |
| :--- | :--- | :--- | :--- |
| **RH-INF-1** | Hadamard Product & Order-1 Growth of `riemannXi` | **Foundation + Deep Jensen/Box Layer Machine-Verified** (`RHLayer1Infrastructure.lean`, `RHLayer1DeepAnalysis.lean`): `riemannXiZeros` closedness/discreteness/compact finiteness/countability, `hadamardPairFactor`, exact Jensen's formula `riemannXi_jensen_formula`, Jensen zero-counting inequality `riemannXi_jensen_divisor_le`, order-1 divisor bound `riemannXi_jensen_order1_divisor_bound`, and entire symmetric finite-box Hadamard products `hadamardBoxProduct` | Unconditional Stirling-based global order-1 growth bound $\log \|\xi(s)\| = O(\|s\| \log \|s\|)$ and infinite Hadamard product convergence $\xi(s) = \frac{1}{2} \prod_\rho (1 - s/\rho)$ |
| **RH-INF-2** | Riemann–von Mangoldt Zero-Counting Formula | **Foundation + Deep Jensen/RvM Layer Machine-Verified** (`RHLayer1Infrastructure.lean`, `RHLayer1DeepAnalysis.lean`): `riemannZetaZeroCountUp T`, exact conjugation symmetry `2 * N_up(T)`, analytic divisor-sum bound `two_mul_riemannZetaZeroCountUp_le_divisor_sum`, unconditional Jensen upper bound `riemannZetaZeroCountUp_jensen_le`, `rvmMainTerm` ($N_{\mathrm{RvM}}(T) = \frac{T}{2\pi}\log\frac{T}{2\pi e}$) positivity & divergence, and `summable_strip_subgaussian_of_rvm_lower_bound` | Full two-sided asymptotic $N(T) = N_{\mathrm{RvM}}(T) + O(\log T)$ via argument principle + Stirling's formula |
| **RH-INF-3** | Concrete Weil Explicit Formula for Mathlib's `riemannZeta` | **Foundation + Deep Log-Deriv/Weil Layer Machine-Verified** (`RHLayer1Infrastructure.lean`, `RHLayer1DeepAnalysis.lean`): `logDeriv_riemannZeta_functional_eq`, `logDeriv_riemannZeta_eq_neg_LSeries_vonMangoldt` ($\zeta'/\zeta = -L(\Lambda, s)$ on $\operatorname{Re}(s) > 1$), `logDeriv_riemannXi_one_sub`, `logDeriv_riemannXiSpectral_neg`, pole principal-part `logDeriv_riemannZeta_pole_isBigO`, `weilPrimeTerm`, and `ConcreteWeilExplicitFormulaContract` / `concrete_weil_explicit_formula_implies_riemannHypothesis` | Full vertical-strip contour-integral proof discharging `ConcreteWeilExplicitFormulaContract.explicit_eq` on `WeilGaussianL1.gaussianCombo` |
| **RH-INF-4** | Concrete de Bruijn–Newman Flow $H_t(z)$ & Rodgers–Tao $\Lambda \ge 0$ | **Foundation + Deep Hurwitz/Kernel Layer Machine-Verified** (`RHLayer1Infrastructure.lean`, `RHLayer1DeepAnalysis.lean`): exact `hardyZ` ↔ `riemannXiSpectral` bridge, IVT sign-change critical-line zero locators, **full Hurwitz's theorem for `AllRealZeros`** (`hurwitz_allRealZeros_of_tendstoLocallyUniformlyOn`, `hurwitz_allRealZeros_flow_limit`), automatic-Hurwitz sandwich `dbn_sandwich_of_locally_uniform_flow`, and concrete super-exponentially decaying positive Jacobi-theta kernel `dbnPhi` (`dbnPhiTerm_pos`, `dbnPhiTerm_summable`, `dbnPhi_pos`) + `dbnHeatIntegrand` | Integral identity $H_0(z) = \frac{1}{8}\Xi(z)$, Pólya forward heat preservation, and formalization of Rodgers–Tao $\Lambda \ge 0$ |
| **RH-INF-5** | Concrete $L^2(\mathbb{R})$ Continuous Prolate Operator & $S$-Place Weil Form | **Foundation Machine-Verified** (`RHLayer1Infrastructure.lean`): `evenPartC` / `oddPartC` parity projections fixing `riemannXiSpectral` & `hardyZ`, `riemannHypothesis_of_prolate_fourier_bridge` | Concrete $L^2(\mathbb{R})$ continuous Fourier–prolate operator instantiation and semilocal $S$-place Weil form link |
| **RH-INF-6** | Classical Zero-Free Regions & Certified Finite-Height Zero Verification | **Foundation + Deep Mertens/Dirichlet-Eta Layer Machine-Verified** (`RHLayer1Infrastructure.lean`, `RHLayer1DeepAnalysis.lean`): zero-free half-planes `Re(s) ≥ 1` & `Re(s) ≤ 0`, concrete Mertens `3-4-1` product inequality `riemannZeta_mertens_341_product_ge_one`, Dirichlet eta analytic continuation `tsum_dirichletEtaPairTerm_eq_mul_riemannZeta`, **unconditional** `riemannZeta_real_Ioo_ne_zero`, `riemannXi_real_ne_zero`, `riemannXiZerosInBox_zero_eq_empty`, **`finiteHeightCriticalLineCert_zero` (`FiniteHeightCriticalLineCert 0`)**, `hardyZ_zero_ne_zero`, and symmetric `ZeroFreeRegionBound` (`zeroFreeRegionBound_left_strip`) | Unconditional proof of `ZeroFreeRegionBound c` for an explicit $c > 0$ and certified interval-arithmetic `FiniteHeightCriticalLineCert T₀` for $T_0 > 0$ |

### 12.2 Layer 2: The Genuinely Open Mathematical Breakthrough (`Stage RH-5`)

Even with all of **RH-INF-1**–**RH-INF-6** formalized, proving `_root_.RiemannHypothesis` in Lean 4 without custom axioms requires a **genuinely new mathematical proof of the open Riemann Hypothesis**. Through `ClassicalRHBridge.lean`, any such proof need only inhabit **one** of four minimal frontier targets:

1. **Path 1 (`A5-Core` at $\mathrm{GL}_1$ / Arithmetic Weil Positivity):** Prove unconditionally that $W_{\mathrm{arith}}(f * \tilde{f}) \ge 0$ for all `WeilGaussianL1` shifted-Gaussian test functions, or equivalently $\forall \rho$ nontrivial zero of `riemannZeta`, $\forall n, 0 \le \mathrm{glnPairLiSummand}\;\rho\;n$ (`riemannHypothesis_iff_pair_li_nonneg`).
2. **Path 2 (`B5-Core` / Global Spectral–Weyl Realization):** Construct an unconditional inhabitant of `ProlateB5SemilocalWeylWitness riemannXiSpectral` (or `SpectralRealization P_∞ riemannXiSpectral`) (`riemannHypothesis_of_b5_semilocal_weyl_witness`).
3. **Path 3 (`C5-Core` / Adelic Renormalized Counterterm Nonvanishing):** Construct a non-circular `AdelicC5RenormalizedLimitWitness archFactor riemannXi` and prove its renormalized counterterm does not tend to $0$ on $\frac{1}{2} < \operatorname{Re}(s) < 1$ (`riemannHypothesis_iff_c5_counterterm_nonvanishing_right_half`).
4. **Path 4 (`RH-OPEN-4` / Direct or External Verified Proof):** Supply a direct, peer-reviewed Lean 4 proof of `_root_.RiemannHypothesis` (instantiating `AlpogeRHWitness NonTrivialRiemannZetaZero` and `RHTruthValueCorollaries.ofClassicalRH`).

### 12.3 Recommended Next Implementation Order

1. **Wave 1 (Highest-Value Untapped Mathlib v4.36.0 Integrations — `RHMathlibWave1.lean`):**
   - **RH-INF-5 (Continuous $L^2(\mathbb{R})$ Fourier–Prolate):** Wire `MeasureTheory.Lp.fourierTransformₗᵢ` (`Mathlib.Analysis.Fourier.LpSpace`) to define the actual continuous $L^2(\mathbb{R})$ time-limiting projection $P_\lambda$, band-limiting projection $Q_\lambda = \mathcal{F}^{-1} P_\lambda \mathcal{F}$, and self-adjoint positive-semidefinite time–band-limiting prolate operator $T_\lambda = P_\lambda Q_\lambda P_\lambda$ on `Lp ℂ 2 (volume : Measure ℝ)`, proving norm contraction, symmetry, nonnegativity, and `SpectralRealization` $\implies$ `_root_.RiemannHypothesis`.
   - **RH-INF-4 (Jacobi-Theta Modular Symmetry for `dbnPhi`):** Wire `jacobiTheta` and `jacobiTheta_S_smul` (`Mathlib.NumberTheory.ModularForms.JacobiTheta.OneVariable`) to connect $\psi(x) = \sum_{n=1}^\infty e^{-\pi n^2 x} = \frac{1}{2}(\theta(ix) - 1)$ directly to the modular transformation $\theta(-1/\tau) = (-i\tau)^{1/2}\theta(\tau)$ and the exact Mellin–Jacobi representation of `completedRiemannZeta` and `dbnPhi`.
   - **RH-INF-1 / RH-INF-6 (Borel–Carathéodory, Hadamard Three-Lines, Phragmén–Lindelöf, & Stirling):** Wire `Complex.borelCaratheodory` (`Mathlib.Analysis.Complex.BorelCaratheodory`), `Complex.HadamardThreeLines.norm_le_interp_of_mem_verticalClosedStrip` (`Mathlib.Analysis.Complex.Hadamard`), `PhragmenLindelof.vertical_strip` (`Mathlib.Analysis.Complex.PhragmenLindelof`), and `Stirling.le_factorial_stirling` / `Stirling.factorial_isEquivalent_stirling` (`Mathlib.Analysis.SpecialFunctions.Stirling`) to provide concrete strip-convexity, logarithmic-derivative, and factorial/Gamma growth bounds for `riemannXi`.
2. **Wave 2 (Remaining Untapped Mathlib v4.36.0 Modules & Stage RH-5 Bridges — `RHMathlibWave2.lean`):**
   - **RH-INF-3 / RH-INF-6 (Mellin Inversion, Weak PNT, Poisson Summation, Digamma, & Nevanlinna):** Wire `mellin_inversion` (`Mathlib.Analysis.MellinInversion`), `ArithmeticFunction.vonMangoldt.tendsto_sum_modEq_div_atTop` (`Mathlib.NumberTheory.LSeries.WeakPNT`), `Real.tsum_eq_tsum_fourierIntegral` (`Mathlib.Analysis.Fourier.PoissonSummation`), `Complex.digamma` (`Mathlib.Analysis.SpecialFunctions.Gamma.Digamma`), and `ValueDistribution` (`Mathlib.Analysis.Complex.ValueDistribution.LogCounting.Basic`) directly into the `riemannXi` / Weil explicit-formula stack.
   - **Stage RH-5 Mathlib Bridges (Strictly Unaxiomatized):** Strengthen the four open-frontier reductions of `RHLayer2Frontier.lean` with Mathlib's concrete machinery:
     - *Path 1 (`A5-Core`):* Pair `WeakPNT` ($\psi(x) \sim x$) and `PoissonSummation` with `Path1A5PairLiFrontier` and `ConcreteWeilExplicitFormulaContract`.
     - *Path 2 (`B5-Core`):* Connect the continuous $L^2(\mathbb{R})$ Fourier–Prolate operator $T_\lambda$ (via `Lp.fourierTransformₗᵢ`) directly to `Path2B5SpectralWeylFrontier` and `_root_.RiemannHypothesis`.
     - *Path 3 (`C5-Core`):* Connect `Complex.HadamardThreeLines` / `Complex.borelCaratheodory` strip bounds and `Path3C5CountertermFrontier` to nonvanishing on $\frac{1}{2} < \operatorname{Re}(s) < 1$.
     - *Path 4 (`RH-OPEN-4`):* Connect `ValueDistribution.logCounting` / `JensenFormula` zero-free strip certificates and `FiniteHeightCriticalLineCert` directly to `Path4DirectRHFrontier`.
3. **Epistemic Invariant:** Never axiomatize **Stage RH-5** (`A5-Core`, `B5-Core`, `C5-Core`, or `_root_.RiemannHypothesis`). Every unconditional theorem must compile with `make signals_build` (`0` errors, `0` warnings, `0` `sorry`).

### 12.4 Untapped Mathlib v4.36.0 Module-to-Stage Matrix

| Wave | Mathlib v4.36.0 Module | Key Mathlib Symbols | Target RH Stage(s) | Status |
| :--- | :--- | :--- | :--- | :--- |
| **Wave 1** | `Mathlib.Analysis.Fourier.LpSpace` | `MeasureTheory.Lp.fourierTransformₗᵢ` | **RH-INF-5**, **RH-5 (Path 2)** | **Machine-Verified** (`RHMathlibWave1.lean`) |
| **Wave 1** | `Mathlib.NumberTheory.ModularForms.JacobiTheta.OneVariable` | `jacobiTheta`, `jacobiTheta_S_smul` | **RH-INF-4** | **Machine-Verified** (`RHMathlibWave1.lean`) |
| **Wave 1** | `Mathlib.Analysis.Complex.BorelCaratheodory` | `Complex.borelCaratheodory`, `borelCaratheodory_zero` | **RH-INF-1**, **RH-INF-6**, **RH-5 (Path 3)** | **Machine-Verified** (`RHMathlibWave1.lean`) |
| **Wave 1** | `Mathlib.Analysis.Complex.Hadamard` & `PhragmenLindelof` | `norm_le_interp_of_mem_verticalClosedStrip'`, `vertical_strip` | **RH-INF-1**, **RH-INF-6**, **RH-5 (Path 3)** | **Machine-Verified** (`RHMathlibWave1.lean`) |
| **Wave 1** | `Mathlib.Analysis.SpecialFunctions.Stirling` | `Stirling.le_factorial_stirling`, `le_log_factorial_stirling` | **RH-INF-1**, **RH-INF-2** | **Machine-Verified** (`RHMathlibWave1.lean`) |
| **Wave 2** | `Mathlib.Analysis.MellinInversion` & `MellinTransform` | `mellin`, `mellinInv_mellin_eq` | **RH-INF-3**, **RH-5 (Path 1)** | **Machine-Verified** (`RHMathlibWave2.lean`) |
| **Wave 2** | `Mathlib.NumberTheory.LSeries.WeakPNT` | `tendsto_psi_div_atTop`, `tendsto_theta_div_atTop` | **RH-INF-3**, **RH-INF-6**, **RH-5 (Path 1)** | **Machine-Verified** (`RHMathlibWave2.lean`) |
| **Wave 2** | `Mathlib.Analysis.Fourier.PoissonSummation` | `SchwartzMap.tsum_eq_tsum_fourier` | **RH-INF-3**, **RH-INF-4**, **RH-5 (Path 1)** | **Machine-Verified** (`RHMathlibWave2.lean`) |
| **Wave 2** | `Mathlib.Analysis.SpecialFunctions.Gamma.Digamma` | `Complex.digamma`, `Complex.digamma_one_half` | **RH-INF-2**, **RH-INF-3** | **Machine-Verified** (`RHMathlibWave2.lean`) |
| **Wave 2** | `Mathlib.Analysis.Complex.ValueDistribution.LogCounting.Basic` | `ValueDistribution.logCounting` | **RH-INF-1**, **RH-INF-2**, **RH-5 (Path 4)** | **Machine-Verified** (`RHMathlibWave2.lean`) |

### 12.5 Post-Wave-2 & `RHClassicalGaps` / `RHClassicalGapsDeep` Audit: What Else Needs to Be Done to Prove RH in Lean 4

With the 39-module `Signals.SatoGrassmannian` stack (including `ClassicalRHBridge`, `RHLayer1Infrastructure`, `RHLayer1DeepAnalysis`, `RHLayer2Frontier`, `RHMathlibWave1`, `RHMathlibWave2`, `RHClassicalGaps`, and `RHClassicalGapsDeep`), every one of **GAP-1**–**GAP-5** now has unconditional machine-verified foundations and deeper classical-analysis closures (zero `sorry`, zero custom axioms), narrowing the remaining classical analysis and isolating **Stage RH-5**:

| Gap ID | Machine-Verified in `RHClassicalGaps.lean` & `RHClassicalGapsDeep.lean` | Remaining Deeper Classical Analysis |
| :--- | :--- | :--- |
| **GAP-1** | `norm_Gamma_le_Gamma_re`, `norm_riemannZeta_le_of_two_le_re`, `norm_riemannXi_le_of_two_le_re`, `norm_riemannXi_le_of_re_le_neg_one`, uniform vertical-strip bound `norm_completedRiemannZeta₀_le_on_strip`, unconditional critical-strip quadratic bound `norm_riemannXi_le_on_critical_strip`, `real_Gamma_le_one_add_exp`, **unconditional global order-1 bound `norm_riemannXi_global_order_one_bound`** on all of $\mathbb{C}$, `hadamardPairFactor_sub_one_eq`, `multipliable_hadamardPairFactor_of_summable_inv_pair`, entirety `differentiable_hadamardInfinitePairProduct`, and Borel–Carathéodory + Cauchy–Liouville global equality `riemannXi_eq_hadamardInfinitePairProduct_of_exp_quotient` | Explicit zero enumeration $\rho : \mathbb{N} \to \mathbb{C}$ matching `riemannXi` multiplicities with a sub-quadratic quotient logarithm `g` |
| **GAP-2** | `RiemannVonMangoldtContract`, `rvm_implies_zero_count_tendsto_atTop` ($N_{\mathrm{up}}(T) \to +\infty$), `rvm_implies_ratio_tendsto_one` ($N_{\mathrm{up}}(T)/N_{\mathrm{RvM}}(T) \to 1$), `summable_inv_pair_of_rpow_growth`, **unconditional Jensen upper bound `riemannZetaZeroCountUp_le_const_mul_T_log_T`** ($N_{\mathrm{up}}(T) \le C\,T\log T$ for $T \ge 2$), and `RiemannVonMangoldtArgumentPrincipleContract.toRiemannVonMangoldtContract` ($N_{\mathrm{up}}(T) = \theta_{\mathrm{RS}}(T)/\pi + 1 + S(T)$) | Unconditional rectangle argument-principle & Backlund $S(T) = O(\log T)$ inhabitant of `RiemannVonMangoldtArgumentPrincipleContract` |
| **GAP-3** | Exact `logDeriv_riemannXi_eq_on_re_gt_one` ($\xi'/\xi(s) = s^{-1} + (s-1)^{-1} - \frac{1}{2}\log\pi + \frac{1}{2}\psi(s/2) - L(\Lambda, s)$), exact mirror `logDeriv_riemannXi_eq_on_re_lt_zero`, and bidirectional `weilExplicit_iff_riemannHypothesis` | Vertical-strip contour-integral proof discharging `ConcreteWeilExplicitFormulaContract.explicit_eq` on `WeilGaussianL1.gaussianCombo` |
| **GAP-4** | `dbnIntegralFlow`, `dbnIntegralFlow_neg`, `dbnIntegralFlow_ofReal_im_zero`, `dbnPhi_superexp_bound`, unconditional `integrableOn_dbnHeatIntegrand`, strict positivity `dbnIntegralFlow_zero_re_pos` ($H_t(0) > 0$), **unconditional entirety `differentiable_dbnIntegralFlow`**, **locally uniform continuity `tendstoLocallyUniformlyOn_dbnIntegralFlow`**, **backward heat PDE `dbnIntegralFlow_backward_heat_eq`** ($\partial_t H_t + \partial_z^2 H_t = 0$), `PolyaForwardHeatContract`, `RodgersTaoNonnegContract`, and full equivalence `dbnIntegralFlow_eq_zero_iff_riemannHypothesis` | Proof of $H_0(z) = \frac{1}{8}\Xi(z/2)$, unconditional `PolyaForwardHeatContract dbnIntegralFlow`, and unconditional `RodgersTaoNonnegContract dbnIntegralFlow` ($\Lambda \ge 0$) |
| **GAP-5** | Additive log-Mertens `riemannZeta_mertens_341_log_nonneg`, **unconditional `logDeriv` Mertens `3-4-1` `neg_re_logDeriv_riemannZeta_mertens_341_nonneg`**, classical de la Vallée Poussin derivation `zeroFreeRegionBound_of_mertens_logDeriv_bounds`, **unconditional positive-height certificate `exists_pos_finiteHeightCriticalLineCert`** ($\exists T_0 > 0,\; N_{\mathrm{up}}(T_0) = 0 \land \texttt{FiniteHeightCriticalLineCert}(T_0)$), and the Turing–Brent engine `finiteHeightCriticalLineCert_of_sign_changes_eq_count` | Unconditional near-$1$-line Hadamard/Borel–Carathéodory upper bounds on $-\operatorname{Re}(\zeta'/\zeta)$ and certified interval-arithmetic `hardyZ` evaluations at large $T_0$ |
| **Stage RH-5** | Disjunctive & cross-path reductions in `RHLayer2Frontier.lean` and `RHMathlibWave2.lean` | **Open Millennium Prize Problem (Strictly Unaxiomatized):** Unconditional inhabitant of any one of Paths 1–4 |

**Bottom Line:** Completing **GAP-1**–**GAP-5** is 100% doable in Lean 4 on top of Mathlib v4.36.0 and would make `Signals` a complete classical analytic-number-theory + operator-theory workbench for $\zeta(s)$ and $\xi(s)$. However, closing **Stage RH-5** without axioms or `sorry` is mathematically equivalent to solving the open Riemann Hypothesis itself.

