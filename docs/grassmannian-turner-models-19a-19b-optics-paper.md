---
title: "Turner Models -19a-19b-: Scalar Optical Diffraction Reference Hierarchy (Fraunhofer, Fresnel–Kirchhoff, Rayleigh–Sommerfeld RS-I/RS-II), Chiral Phase-Slip Separation, and Live 18-Model Benchmarks"
description: "An arXiv-ready MyST Markdown formal verification and computational optics paper developing Turner Models 19a (locked Hermitian pairing, ΔS = 0, RS-I Dirichlet BC, berryGyro swirl) and 19b (custodial DDF, tunable chiral phase slip ΔS, DDF visibility V = √(1 - β²), all 3 swirl modes), proving the exact (K_FK - K_RS1)/K_FK = tan²(θ/2) discrepancy law, chiral π-complementarity, and live 18-model RS-I benchmarks across 6 optical regimes, verified in Lean 4 (zero sorry), Rust/PyO3, SymPy, and 45-digit mpmath."
---

(grassmannian-turner-models-19a-19b-optics-paper)=
# Turner Models `-19a-19b-`: Scalar Optical Diffraction Reference Hierarchy (`Fraunhofer`, `Fresnel–Kirchhoff`, `Rayleigh–Sommerfeld RS-I/RS-II`), Chiral Phase-Slip Separation, and Live 18-Model Benchmarks

- **Authors:** Wes Turner
- **Subjects:**
  - Optics (`physics.optics`); Mathematical Physics (`math-ph`); General Relativity and Quantum Cosmology (`gr-qc`); Computational Physics (`physics.comp-ph`); Logic in Computer Science (`cs.LO`)
- **Epistemic Status & Scope Notice:**
  - All theorems below are machine-checked in Lean 4 ({download}`src/signals/Signals/QuantumGravity/Model19a19bOptics.lean <../src/signals/Signals/QuantumGravity/Model19a19bOptics.lean>`, `7,444/7,444` Lake jobs, zero `sorry`, zero warnings), mirrored in pure Rust/PyO3 ({download}`src/signals/numerical_adapter/src/turner_model_19.rs <../src/signals/numerical_adapter/src/turner_model_19.rs>`), and verified symbolically with SymPy and 45-digit `mpmath` ({download}`sustainablefactory/turner_model_19.py <../sustainablefactory/sustainablefactory/turner_model_19.py>`, {download}`tests/test_turner_model_19_sympy_pyo3.py <../tests/test_turner_model_19_sympy_pyo3.py>`).
  - **Modular Separation:** Vector Maxwell / Klein-quadric `Stratton–Chu` diffraction and Symplectic–Bateman Yee `FDTD` have been moved to their own dedicated Lean module, Rust/PyO3 module, Python/SymPy suite, and companion paper: [Klein-Quadric Vector `Stratton–Chu` Diffraction and Symplectic–Bateman Yee `FDTD`](grassmannian-vector-stratton-chu-symplectic-bateman-fdtd-paper.md).
  - **Epistemic Boundary:** Checked algebra and numerical parity prove internal consistency of the stated formulas and hypotheses; physical claims require calibrated optical double-slit, OAM, and gravitational measurements.
- **Companion Papers:**
  - [Klein-Quadric Vector `Stratton–Chu` Diffraction and Symplectic–Bateman Yee `FDTD`](grassmannian-vector-stratton-chu-symplectic-bateman-fdtd-paper.md)
  - [Integrated Turner Models `18a` and `18b`: Extending Covariant Nonlocal Twistor (`17a`) and Custodial Backreacted `DDF` (`17b`) Gravity with Geometric Tangential Swirl](grassmannian-turner-models-18a-18b-tangential-swirl-paper.md)
  - [Huygens–Steiner Barycentric Coherence, Complex $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plücker Channels, and Multi-Model Double-Slit & OAM Relative Predictive Error](grassmannian-huygens-double-slit-oam-paper.md)

---

## Abstract

Comparing `Turner` models across optical double-slit and OAM diffraction regimes exposed two distinct issues: (i) `Fresnel–Kirchhoff` ($K_{\mathrm{FK}}(\theta) = (1 + \cos\theta)/2$) imposes inconsistent mixed Dirichlet/Neumann boundary conditions on a planar aperture, differing from the exact Dirichlet `Rayleigh–Sommerfeld Type I` (`RS-I`) factor by the exact relative law $(K_{\mathrm{FK}} - K_{\mathrm{RS1}})/K_{\mathrm{FK}} = \tan^2(\theta/2)$, and (ii) our earlier `18a`/`18b` optical evaluator left the Dual-Grassmannian chiral phase-slip parameter $\Delta S = s_{\mathrm{dual}} - s_{\mathrm{real}}$ unconstrained in both branches. Here we formulate **Turner Models `19a` and `19b`**, separating **`19a`** (**locked Hermitian $\Delta S = 0$ + `RS-I` + `berryGyro` only**) from **`19b`** (**custodial `DDF` + tunable $\Delta S$ + `DDF` visibility $\mathcal{V}(\beta) = \sqrt{1 - \beta^2}$ + all 3 swirl modes**), and verify exact canonical-angle obliquity, chiral $\pi$-complementarity, Pythagorean 3-4-5 visibility, inherited `18a`/`18b` gravitational bounds, and live 18-model `RS-I` benchmarks across six optical regimes.

## 1. Scalar Diffraction Reference Hierarchy & Exact $\tan^2(\theta/2)$ Discrepancy Law

```{mermaid}
flowchart LR
    F["Fraunhofer (K=1)\nFar field N_F ≪ 1, θ ≪ 1"] --> FK["Fresnel–Kirchhoff\nK_FK = (1 + cos θ)/2\nMixed inconsistent BCs"]
    RS1["Rayleigh–Sommerfeld RS-I\nK_RS1 = cos θ (Dirichlet)\nK_RS1(π/2) = 0"] --> FK
    RS2["Rayleigh–Sommerfeld RS-II\nK_RS2 = 1 (Neumann)"] --> FK
    RS1 -.-> VSC["Companion Paper:\nVector Stratton–Chu (Q_4)\n& Symplectic–Bateman FDTD"]
```

In [`Model19a19bOptics.lean`](../src/signals/Signals/QuantumGravity/Model19a19bOptics.lean), we prove:

- **`fk_eq_avg_rs1_rs2`**: $K_{\mathrm{FK}}(\theta) = \frac{1}{2}\bigl(K_{\mathrm{RS1}}(\theta) + K_{\mathrm{RS2}}(\theta)\bigr)$ identically.
- **`fk_minus_rs1_rel_eq_tan_sq_half`**: wherever $\cos(\theta/2) \ne 0$,

  $$
  \frac{K_{\mathrm{FK}}(\theta) - K_{\mathrm{RS1}}(\theta)}{K_{\mathrm{FK}}(\theta)} = \frac{1 - \cos\theta}{1 + \cos\theta} = \tan^2\!\left(\frac{\theta}{2}\right).
  $$

- **`canonical_obliquity_check_figures`**: exact values at $\theta \in \{0, \pi/3, \pi/2\}$.

### 1.1 Canonical-Angle Obliquity Check Figures (45-Digit `mpmath` $\leftrightarrow$ Rust/PyO3)

| Angle $\theta$ | $K_{\mathrm{Fraunhofer}}$ | $K_{\mathrm{RS2}}$ (Neumann) | $K_{\mathrm{FK}}$ (Mixed) | $K_{\mathrm{RS1}}$ (Dirichlet) | Exact $(K_{\mathrm{FK}}-K_{\mathrm{RS1}})/K_{\mathrm{FK}} = \tan^2(\theta/2)$ | Rust/PyO3 Value |
| --- | ---: | ---: | ---: | ---: | --- | ---: |
| $0$ ($0^\circ$) | `1.0` | `1.0` | `1.000000` | `1.000000` | $0$ | `0.000000` |
| $\pi/6$ ($30^\circ$) | `1.0` | `1.0` | `0.933013` | `0.866025` | $7 - 4\sqrt{3}$ | `0.071797` |
| $\pi/4$ ($45^\circ$) | `1.0` | `1.0` | `0.853553` | `0.707107` | $3 - 2\sqrt{2}$ | `0.171573` |
| $\pi/3$ ($60^\circ$) | `1.0` | `1.0` | **`0.750000`** | **`0.500000`** | **$1/3$** | **`0.333333`** |
| $\pi/2$ ($90^\circ$) | `1.0` | `1.0` | **`0.500000`** | **`0.000000`** | $1$ (`100%`) | `1.000000` |

Cross-angle verification residuals from `py_turner_model_19_audit()`: `fk_vs_rs_mean_err = 0.0`, `tan_sq_identity_max_err = 1.11e-16`, `rs1_grazing_abs = 6.12e-17`.

## 2. Chiral Phase-Slip Weights, $\pi$-Complementarity, & `19a` vs. `19b` Architecture

In `Model19a19bOptics.lean`, `chiralSlipWeight ΔS = sin²(ΔS/2)` satisfies exact $\pi$-complementarity (`chiralSlipWeight_canonical_and_complement`):

$$
w(\Delta S) + w(\pi - \Delta S) = 1.
$$

| $\Delta S$ | Exact Formula $\sin^2(\Delta S / 2)$ | Rust/PyO3 Value | `Model 19a` Admissible? | `Model 19b` Admissible? |
| --- | --- | ---: | :---: | :---: |
| $0$ | $0$ | `0.000000` | **Yes (locked)** | Yes |
| $\pi/4$ | $(2 - \sqrt{2})/4$ | `0.146447` | No (`false`) | Yes |
| $\pi/2$ | $1/2$ | `0.500000` | No (`false`) | Yes |
| $3\pi/4$ | $(2 + \sqrt{2})/4$ | `0.853553` | No (`false`) | Yes |
| $\pi$ | $1$ | `1.000000` | No (`false`) | Yes |

`chiral_complement_err = 2.22e-16`.

### 2.1 Branch Specification & Inherited Gravitational Check Figures

| Property / Check Figure | **Turner Model `19a`** | **Turner Model `19b`** |
| --- | --- | --- |
| Backbone | `Model 18a` ($F_\gamma(z) = e^{\gamma z}$, `W_UV(γ,0) = 1`) | `Model 18b` (custodial `DDF` + parity-protected `η₁ = 0`) |
| Chiral phase slip `ΔS` | **Locked `ΔS = 0`** (`allowsChiralSlip = false`) | **Tunable `ΔS`** (`allowsChiralSlip = true`) |
| Swirl modes | `berryGyro` only (`pluckerVortex = false`) | `berryGyro`, `pluckerVortex`, `dualSchubertTorque` |
| Scalar optical reference | Exact `RS-I` Dirichlet BC ($K_{\mathrm{RS1}}(\pi/2)=0$) | `RS-I`/`RS-II`/`FK` + `DDF` visibility $\mathcal{V}(3/5) = 4/5 = 0.8$ |
| Donoghue 1-loop slope $41/(10\pi)$ | **`1.305070533`** (exact `mpmath` parity) | — |
| Tight vs. naive UV cubic peak ratio $e^3$ | **`20.085536923×`** tighter than $27/\gamma^3$ | — |
| GW170817 splitting bound $\|g\|/c_0^2$ | — | **`3.0e-15`** (`2\|g\|/c₀² = 6.0e-15`) |
| PPN preferred-frame bounds | — | `α₁ ≤ 4.8e-14`, `α₂ ≤ 6.0e-15` |

*(Parity fix caught by automated testing: `m18b_splitting_over_c0_sq` in `turner_model_18.rs` equals the two-mode splitting $2\|g\|/c_0^2 = 6\times 10^{-15}$, so `m19b_gw_g_over_c0_sq = 0.5 * m18b_splitting_over_c0_sq = 3.0e-15`.)*

## 3. Live 18-Model `Rayleigh–Sommerfeld RS-I` Benchmarks (`rank-detector-models.mjs`)

All numbers below are direct live outputs of `node src/particlewavefluid/src/subwaysim2/scripts/rank-detector-models.mjs` against **`Rayleigh–Sommerfeld RS-I`** (`halfSpan = 12`, `grid = 64`, `β = 0.6`).

*(Note on `Classical intensity`: because it is normalized to `envelopeValue * cos²(α)` at identical incident power, it ties coherent `Fresnel–Kirchhoff` when `ΔS = 0`.)*

### 3.1 Chiral-Slip Separation (`d/λ = 4.00`, `ΔS = π/2 = 1.571 rad`, `β = 0.6`)

| Rank | Model | Backend | Relative difference | RMS difference | Visibility V | Mean Δ% | Env Δ% | Win Δ% |
| ---: | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | Rayleigh–Sommerfeld RS-I | `[Legacy JS]` | `0.0%` | `0.0000` | `0.999` | `+0.0%` | `+0.0%` | `+0.0%` |
| 2 | **Turner 19a: Locked-Hermitian RS-I** | `[JS]` | **`0.0%`** | `0.0000` | `0.999` | `-0.0%` | `-0.0%` | `+0.0%` |
| 3 | Signals: BA Lax (B2/B3) | `[JS]` | `8.9%` | `0.0032` | `0.999` | `+11.6%` | `+11.6%` | `-0.0%` |
| 4 | Signals: Murch Homodyne | `[JS]` | `9.1%` | `0.0033` | `0.999` | `+12.0%` | `+12.0%` | `-0.0%` |
| 5 | Turner 3: Gr_C(2,4) Superposition | `[JS]` | `9.1%` | `0.0033` | `0.999` | `+12.0%` | `+12.0%` | `-0.0%` |
| 6 | Classical intensity | `[Legacy JS]` | `9.1%` | `0.0033` | `0.999` | `+12.0%` | `+12.0%` | `-0.0%` |
| 7 | Fresnel–Kirchhoff (ref) | `[Legacy JS]` | `9.1%` | `0.0033` | `0.999` | `+12.0%` | `+12.0%` | `-0.0%` |
| 8 | Pilot-wave current | `[Legacy JS]` | `9.1%` | `0.0033` | `0.999` | `+12.0%` | `+12.0%` | `-0.0%` |
| 9 | Signals: 6-Ch Dual-Schubert | `[JS]` | `9.1%` | `0.0033` | `0.999` | `+12.0%` | `+12.0%` | `-0.0%` |
| 10 | Signals: PTC Floquet k-Gap | `[JS]` | `9.2%` | `0.0033` | `0.999` | `+12.2%` | `+12.2%` | `-0.0%` |
| 11 | Signals: DDF | `[JS]` | `12.5%` | `0.0045` | `0.799` | `+12.1%` | `+11.9%` | `+0.1%` |
| 12 | Rayleigh–Sommerfeld RS-II | `[Legacy JS]` | `19.5%` | `0.0070` | `1.000` | `+25.8%` | `+25.8%` | `-0.0%` |
| 13 | Signals: 3-Ch Plücker–QFIM | `[JS]` | `21.1%` | `0.0076` | `0.999` | `+27.7%` | `+27.7%` | `-0.0%` |
| 14 | **Turner 19b: Custodial Tunable ΔS** | `[JS]` | **`81.6%`** | `0.0295` | `0.999` | **`+0.1%`** | **`+0.1%`** | `+0.0%` |
| 15 | Turner 18a: Nonlocal Twistor | `[JS]` | `84.0%` | `0.0304` | `0.998` | `+12.6%` | `+12.6%` | `+0.0%` |
| 16 | Turner 6: Plücker Q_4 iGPE | `[JS]` | `84.0%` | `0.0304` | `0.998` | `+12.6%` | `+12.6%` | `+0.0%` |
| 17 | Turner 18b: Custodial DDF | `[JS]` | `84.0%` | `0.0304` | `0.998` | `+12.6%` | `+12.6%` | `+0.0%` |
| 18 | Wigner (GPU) | `[Legacy JS]` | `87.6%` | `0.0317` | `1.000` | `-100.0%` | `-100.0%` | `-0.0%` |

### 3.2 Six-Regime Sweep Summary Against `RS-I` (`--sweep --ddf-beta 0.6`)

| Optical Regime | $d/\lambda$ | $N_F$ | `Turner 19a` | `Turner 19b` | `FK` / `18a` / `18b` | `RS-II` | `Signals: DDF` (`Rel%` · `V` · `Win Δ%`) | `Wigner (GPU)` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | :--- | ---: |
| **Short $\lambda$** | `20.00` | `0.2042` | `0.0%` | `0.0%` | `0.8%` | `1.6%` | `12.8%` · `0.799` · `+0.4%` | `113.6%` |
| **Mid $\lambda$** | `4.00` | `0.0408` | `0.0%` | `0.0%` | `9.1%` | `19.5%` | `12.5%` · `0.799` · `+0.1%` | `87.6%` |
| **Long $\lambda$** | `1.00` | `0.0102` | `0.0%` | `0.0%` | **`14.0%`** | **`32.7%`** | `18.2%` · `0.797` · `+2.8%` | `65.1%` |
| **Fresnel ($N_F \approx 1$)** | `6.00` | `0.9999` | `0.0%` | `0.0%` | `0.7%` | `1.5%` | `10.7%` · `0.799` · `+0.0%` | `90.6%` |
| **OAM ($\Delta\ell=2, \phi=\pi/3$)** | `4.00` | `0.0408` | `0.0%` | `0.0%` | `13.5%` | `29.0%` | `14.3%` · `0.797` · `+0.2%` | `90.5%` |
| **Chiral slip ($\Delta S=\pi/2$)** | `4.00` | `0.0408` | **`0.0%`** | **`81.6%`** | `9.1%` / `84.0%` / `84.0%` | `19.5%` | `12.5%` · `0.799` · `+0.1%` | `87.6%` |

## 4. Reproducible Validation Commands

```bash
# 1. Lean 4 formal verification (zero sorry, zero warnings)
cd src/signals && lake build Signals.QuantumGravity.Model19a19bOptics

# 2. Rust unit test
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib turner_model_19

# 3. PyO3 wheel build + SymPy / 45-digit mpmath / parity pytest (16 tests)
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  /home/appuser/.venv/bin/maturin develop --release --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
/home/appuser/.venv/bin/pytest -q tests/test_turner_model_19_sympy_pyo3.py

# 4. Live 18-model RS-I ranking CLI & 6-regime sweep
node src/particlewavefluid/src/subwaysim2/scripts/rank-detector-models.mjs --reference rayleigh-sommerfeld-rs1 --phase-slip 1.5707963267948966 --ddf-beta 0.6
node src/particlewavefluid/src/subwaysim2/scripts/rank-detector-models.mjs --reference rayleigh-sommerfeld-rs1 --sweep --ddf-beta 0.6
```

## 5. Glossary

- **Rayleigh–Sommerfeld Type I (`RS-I`):** Exact scalar diffraction integral with consistent Dirichlet boundary conditions ($K_{\mathrm{RS1}}(\theta) = \cos\theta$, vanishing at grazing incidence $\theta = \pi/2$).
- **Chiral phase slip ($\Delta S$):** Dual-Grassmannian phase offset $s_{\mathrm{dual}} - s_{\mathrm{real}}$; locked to `0` in `Model 19a` and tunable in `Model 19b`.
- **Window aliasing (`Win Δ%`):** Mean intensity residual due solely to finite-detector truncation on $[-H, +H]$, distinct from true envelope/energy drift (`Env Δ%`).

### Scholarly References

(goodman2005)=
- <a id="goodman2005"></a> Goodman, J. W. (2005). *Introduction to Fourier Optics* (3rd ed.). Roberts & Company.

(bornwolf1999)=
- <a id="bornwolf1999"></a> Born, M., & Wolf, E. (1999). *Principles of Optics* (7th ed.). Cambridge University Press.

(donoghue1994)=
- <a id="donoghue1994"></a> Donoghue, J. F. (1994). *General relativity as an effective field theory: The leading quantum corrections.* Phys. Rev. D 50, 3874–3888. doi:10.1103/PhysRevD.50.3874.

## BibTeX

```bibtex
@book{goodman2005,
  author    = {Goodman, Joseph W.},
  title     = {Introduction to Fourier Optics},
  edition   = {3rd},
  publisher = {Roberts and Company},
  year      = {2005}
}
@book{bornwolf1999,
  author    = {Born, Max and Wolf, Emil},
  title     = {Principles of Optics},
  edition   = {7th},
  publisher = {Cambridge University Press},
  year      = {1999}
}
@article{donoghue1994,
  author  = {Donoghue, John F.},
  title   = {General relativity as an effective field theory: The leading quantum corrections},
  journal = {Physical Review D},
  volume  = {50},
  pages   = {3874--3888},
  year    = {1994},
  doi     = {10.1103/PhysRevD.50.3874}
}
```

## Schema.org JSON-LD

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Turner Models -19a-19b-: Scalar Optical Diffraction Reference Hierarchy (Fraunhofer, Fresnel-Kirchhoff, Rayleigh-Sommerfeld RS-I/RS-II), Chiral Phase-Slip Separation, and Live 18-Model Benchmarks",
  "dateModified": "2026-12-24",
  "isBasedOn": [
    "src/signals/Signals/QuantumGravity/Model19a19bOptics.lean",
    "src/signals/numerical_adapter/src/turner_model_19.rs",
    "sustainablefactory/turner_model_19.py",
    "tests/test_turner_model_19_sympy_pyo3.py",
    "src/particlewavefluid/src/subwaysim2/scripts/rank-detector-models.mjs"
  ]
}
```
