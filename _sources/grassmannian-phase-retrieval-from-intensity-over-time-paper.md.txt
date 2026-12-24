---
title: "Phase Retrieval from Intensity Measurements: Gauge and Blaschke Non-Uniqueness, Six Exact Recovery Regimes (Kramers–Kronig, TIE/Madelung, Gerchberg–Saxton, SPIDER, I/Q Homodyne, and Inverse-GPE), and Formal Verification in Lean 4 and Rust"
description: "An arXiv-ready MyST Markdown formal verification and computational optics paper proving why raw single-pixel intensity I(t) = |ψ(t)|² cannot uniquely determine phase (gauge and Blaschke all-pass non-uniqueness) and implementing and validating all six side-information regimes across Lean 4 (Signals.PhaseRetrieval, zero sorry), Rust/PyO3 (reusing C64 and sparse CscMatrix), SymPy, and 45-digit mpmath."
---

(grassmannian-phase-retrieval-from-intensity-over-time-paper)=
# Phase Retrieval from Intensity Measurements: Gauge and Blaschke Non-Uniqueness, Six Exact Recovery Regimes, and Formal Verification in Lean 4 and Rust

- **Authors:** Wes Turner
- **Subjects:**
  - Optics (`physics.optics`); Signal Processing (`eess.SP`); Quantum Physics (`quant-ph`); Mathematical Physics (`math-ph`); Logic in Computer Science (`cs.LO`)
- **Epistemic Status & Scope Notice:**
  - All theorems below are machine-checked in Lean 4 ({download}`src/signals/Signals/PhaseRetrieval.lean <../src/signals/Signals/PhaseRetrieval.lean>`, `6,390/6,390` Lake jobs, zero `sorry`, zero warnings), implemented in pure Rust/PyO3 ({download}`src/signals/numerical_adapter/src/phase_retrieval.rs <../src/signals/numerical_adapter/src/phase_retrieval.rs>`, reusing `stratton_chu_fdtd::C64` and `grassmannian_circuit_sim_ext::CscMatrix`), and verified symbolically with SymPy and 45-digit `mpmath` ({download}`sustainablefactory/phase_retrieval.py <../sustainablefactory/phase_retrieval.py>`, {download}`tests/test_phase_retrieval_sympy_pyo3.py <../tests/test_phase_retrieval_sympy_pyo3.py>`, `100%` statement/branch coverage).
  - **Epistemic Boundary:** Checked algebra and numerical parity prove the consequences of each supplied side-information assumption (minimum-phase causality, spatial continuity, oversampled support, frequency shear, local-oscillator reference, or known PDE/potential). They do **not** claim phase can be recovered from raw single-pixel $I(t)$ alone, and `InverseGPEPoint` remains a conditional model record in `Signals.Pending`.
- **Companion Papers & Reused Modules:**
  - `Signals.Homodyne`, `Signals.HawkingRadiation` (`homodyne_pi_div_two_phase_sweep_recovers_quadrature`), `Signals.DDF`, `Signals.NavierStokes`, `Signals.Pending.InverseGPEPoint`
  - [Klein-Quadric Vector `Stratton–Chu` Diffraction & Symplectic–Bateman Yee `FDTD`](grassmannian-vector-stratton-chu-symplectic-bateman-fdtd-paper.md)
  - [Build/Buy Specification for a Hybrid Grassmannian Multi-Physics Circuit Simulator](grassmannian-hybrid-circuit-simulator-build-buy-spec-paper.md)

---

## Abstract

A single raw photodetector trace $I(t) = |\psi(t)|^2$ discards phase identically under both arbitrary gauge factors $e^{i\phi(t)}$ and non-minimum-phase **Blaschke all-pass factors** $(z - z_0)/(1 - \overline{z_0} z)$. We formalize this non-uniqueness in Lean 4 (`Signals.PhaseRetrieval`) and implement and validate **all six canonical regimes** of additional information that restore phase recovery—(1) **Kramers–Kronig / Bode minimum-phase Hilbert transform**, (2) **Transport of Intensity (`TIE`) / Madelung continuity** inverted via our $O(N)$ tridiagonal `CscMatrix` solver, (3) **oversampled blind Gerchberg–Saxton (`GS`)** alternating projections, (4) **closed-form 3-phase `SPIDER`** frequency-sheared spectral interferometry, (5) **dual-quadrature `I/Q` homodyne** (`0` and $\pi/2$ LO sweep), and (6) **Hamilton–Jacobi / Inverse-GPE (`iGPE`)** potential consistency—achieving errors from `5.81e-4 rad` (Kramers–Kronig) and `4.44e-4 rad` (`TIE`) down to `4.44e-15 rad` (`SPIDER`), `4.44e-16 rad` (`I/Q` homodyne), and `1.39e-17` (`iGPE`) in **`1.73 ms`** total release-mode runtime.

## 1. Decision Architecture: Which Side Information Unlocks Phase?

```{mermaid}
flowchart TB
    I["Raw single-pixel intensity I(t) = |ψ(t)|²\nAMBIGUOUS (gauge e^{iφ} & Blaschke zeros)"]
    I -->|"Causal + minimum-phase"| M1["1. Kramers–Kronig / Bode\n5.81e-4 rad err"]
    I -->|"Spatial frames I(x,t) + ∂_t I"| M2["2. TIE / Madelung (CscMatrix)\n4.44e-4 rad err"]
    I -->|"|F(ω)|² + support/oversampling"| M3["3. Blind Gerchberg–Saxton\n9.51e-6 freq err (216 iters)"]
    I -->|"Sheared/gated replica (SPIDER)"| M4["4. 3-Phase SPIDER\n4.44e-15 rad err"]
    I -->|"Known LO (0 & π/2)"| M5["5. Dual-Quad I/Q Homodyne\n4.44e-16 rad, exact sign"]
    I -->|"Known PDE + Q(ρ) + S"| M6["6. Inverse-GPE / HJ Recovery\n1.39e-17 V(x) err"]
```

## 2. Formal Lean 4 Theorems (`Signals.PhaseRetrieval`, `6,390/6,390` Jobs)

1. **`intensity_phase_gauge_invariant`**: $|\psi e^{i\phi}|^2 = |\psi|^2$ for every $\psi \in \mathbb{C}, \phi \in \mathbb{R}$.
2. **`blaschke_unit_circle_norm_sq_one`**: $\bigl|\frac{z - z_0}{1 - \overline{z_0} z}\bigr|^2 = 1$ for $|z| = 1$ and $1 - \overline{z_0} z \ne 0$.
3. **`rc_allpass_identical_squared_magnitude`**: causal minimum-phase RC $H(\omega) = \frac{1}{1 + i\omega\tau}$ and its Blaschke-shifted companion $H(\omega)\frac{1 - i\omega\tau}{1 + i\omega\tau}$ share identical $|H(\omega)|^2$ while differing in phase by $\pi/2$ at $\omega\tau = 1$.
4. **`tie_madelung_flux_hasDerivAt_and_unique`**: Mathlib `HasDerivAt` product rule $\frac{\mathrm{d}}{\mathrm{d}x}(\rho S') = \rho' S' + \rho S''$ and proof that $\rho(x) > 0$ uniquely determines phase curvature $S''$ from $(\rho, \rho', S', \partial_t \rho)$ (global piston/harmonic mode fixed by boundary conditions on $\partial\Omega$).
5. **`gs_projection_preserves_intensity`**: normalizing any non-zero complex iterate to target amplitude $a$ preserves $|a z / \|z\||^2 = a^2$ identically.
6. **`spider_sheared_intensity`**: sheared interference $|a e^{i\phi_1} + b e^{i(\phi_2 - \tau\omega)}|^2 = a^2 + b^2 + 2ab\cos(\phi_1 - \phi_2 + \tau\omega)$.
7. **`homodyne_iq_exact_recovery`**: subtracting DC $e_s^2 + e_{\mathrm{LO}}^2$ from `0` and $\pi/2$ LO intensities yields $(I, Q) = 2 e_s e_{\mathrm{LO}}(\cos\phi, \sin\phi)$ with exact norm $I^2 + Q^2 = 4 e_s^2 e_{\mathrm{LO}}^2$ and unambiguous quadrant/sign.
8. **`igpe_hamilton_jacobi_potential_recovery`**: $\partial_t S + \frac{1}{2}(\partial_x S)^2 + V + Q(\rho) = 0 \implies V = -\partial_t S - \frac{1}{2}(\partial_x S)^2 - Q(\rho)$.

## 3. Verified Multi-Language Benchmarks (`py_phase_retrieval_audit()`, `1.73 ms` Total)

| Method / Test | Side Information Supplied | Verified Metric | Exact Ambiguity Status |
| :--- | :--- | ---: | :--- |
| **0. Blaschke all-pass counterexample** | Intensity $\|H(\omega)\|^2$ only | Mag diff **`0.0`**, Phase shift **`1.570796 rad`** ($\pi/2$) | **Non-unique** (proves raw $I$ fails) |
| **1. Kramers–Kronig / Bode (`RC`, $\omega\tau=1$)** | Causality + no UHP/RHP zeros | Phase err **`5.805e-4 rad`** (`0.033°`); `mpmath` `= -π/4` | Unique for minimum-phase only |
| **2. `TIE` / Madelung (`CscMatrix`, `n=80`)** | Spatial $\rho(x) = e^{-x^2}$ + $-\partial_t\rho$ + BCs | Max chirp err **`4.444e-4 rad`** | Unique given BCs on $\partial\Omega$ (away from $\rho=0$) |
| **3. Blind oversampled `GS` (`2×`, `n=16`)** | $\|f(t)\|$ + $\|F(\omega)\|$ + support `0..8` | Time **`1.110e-16`**, Freq **`9.506e-6`**, Phase-aligned **`4.168e-5`** (`216` iters) | Global phase, shift, conjugate flip |
| **4. 3-phase-stepped `SPIDER` (GDD)** | Sheared replica + `0, 2π/3, 4π/3` steps | Max phase err **`4.441e-15 rad`** | Global constant phase only |
| **5. Dual-quadrature `I/Q` homodyne** | Known LO (`0` and $\pi/2$) | Max phase err **`4.441e-16 rad`**, sign ok: **`true`** | **None** (separates $+\ell$ vs. $-\ell$) |
| **6. `iGPE` / Hamilton–Jacobi (`HO` ground)** | $\rho(x)$, $S$ (from `TIE`), $Q(\rho)$ | Max $V(x)$ err **`1.388e-17`** | PDE symmetries (e.g., $\psi\mapsto\psi^*$ if static real $V$) |

## 4. Connection to Existing `Signals` Mechanics

- **`Signals.Homodyne` & `Signals.HawkingRadiation`:** Method 5 directly generalizes `homodyne_pi_div_two_phase_sweep_recovers_quadrature` to full four-quadrant $\mathrm{atan2}(Q, I)$ recovery with unambiguous vortex handedness.
- **`Signals.DDF` & `Signals.NavierStokes`:** Method 2 (`TIE`) is the exact spatial-intensity inverse of the Madelung continuity equation, solved in $O(N)$ using our sparse tridiagonal `CscMatrix` solver from `grassmannian_circuit_sim_ext.rs`.
- **`Signals.Pending.InverseGPEPoint`:** Method 6 closes the potential-reconstruction loop without claiming a physical medium realizes the equation.
- **`Signals.VectorStrattonChu`:** Reuses `C64` directly for complex DFT, Blaschke, and `SPIDER` arithmetic with zero duplicated code.

### 4.1 Role of Weak-Form `OSID` (`QCI-OSID` / `G-SHP-OSID`) in Noisy Phase Retrieval

- **Where `OSID` helps directly (Methods 2 & 6 — directly measured in `py_oam_and_noisy_osid_audit()`, zero-mean noise):** When detector intensity frames $I(\mathbf{x}, t)$ contain noise, finite-difference derivatives ($\partial_t\rho$, $\partial_x\rho$, $\partial_x^2\sqrt{\rho}$) amplify noise. Applying discrete-adjoint weak-form `G-SHP-OSID` with even $C^3$ compact weights $w_m(x) = \cos^4(\frac{\pi x}{2L})\cos(\frac{m\pi x}{L})$ cuts zero-mean noisy `TIE` (`σ = 0.02`) error **`97.14×`** (`0.08985 → 0.000925`) and noisy `iGPE` (`σ = 0.005`, $a''/a$) error **`172.09×`** (`0.35090 → 0.002039`). *(Existing PDE context: `31.3×–65.5×` in [Sato/NS/Yoshida/`OSID`](grassmannian-sato-kp2-akns-navier-stokes-yoshida-splat-osid-paper.md) L. 99, 117 and `1.88×` pruning in [3+1D GR/`OSID`](grassmannian-g-shp-osid-3p1d-gr-collapse-yoshida-acceleration-paper.md) L. 33.)*
- **Where `OSID` does *not* help:** `QCI-OSID`'s zero-one law ([`QCI-OSID`](grassmannian-quantum-causal-one-shot-system-identification-paper.md), lines 24 and 273) assumes a linearly parameterized operator acting on field observations—it **cannot** bypass Blaschke / gauge non-uniqueness on raw single-pixel $I(t)$ alone, nor does it outperform closed-form 3-phase `SPIDER` (`4.44e-15 rad`) or dual-quadrature `I/Q` homodyne (`4.44e-16 rad`) when phase-shifted references are available.

### 4.2 Recovery of Orbital Angular Momentum (`OAM`) Parameters

For a Laguerre–Gaussian vortex beam carrying radial index $p$, topological charge $\ell \in \mathbb{Z}$, and double-slit differential charge $\Delta\ell$ / relative phase $\phi_{\mathrm{OAM}}$ (`Signals.Huygens.fraunhoferOAMDoubleSlit`, `huygensSteinerOAMDoubleSlit`, `wignerOAMDoubleSlit`, and `complexGr24CrossingDoubleSlit_oam_barycentric_eq_huygensSteinerOAM`):

| OAM Parameter | Recoverable from Intensity $I(x,y)$ Alone? | Additional Information Needed | Notes / Repo Grounding |
| :--- | :---: | :--- | :--- |
| **Magnitude $\|\ell\|$** | **Yes** (single LG mode) | Beam waist $w_0$ (ring radius $r_{\max} = w_0\sqrt{\|\ell\|/2}$) | Symmetric ring $I \propto (r/w_0)^{2\|\ell\|} e^{-2r^2/w_0^2}$ depends only on $\|\ell\|$ |
| **Handedness / sign $\operatorname{sgn}(\ell)$** | **No** (ambiguous under $\psi \mapsto \psi^*$) | Reference interference (`I/Q` homodyne fork, tilted plane wave), astigmatic cylindrical lens (converts $\ell$ to $\ell$ dark stripes tilted $\pm 45^\circ$), **triangular aperture**, or multi-plane **`TIE` / Gouy** ($2p+\|\ell\|+1$) | Directly matches `homodyne_iq_exact_recovery` (Method 5) separating $+\pi/3$ vs. $-\pi/3$ |
| **Differential $\|\Delta\ell\|$ & $\phi_{\mathrm{OAM}}$** | **Yes** (from fringe shift) | Known slit geometry ($d, \lambda, L$) + visibility $\mathcal{V}$ | `fraunhoferOAMDoubleSlit_vortex_null_at_pi`: exact dark core at $(\Delta\ell=1, \phi=\pi)$ |
| **Radial index $p$** | **Yes** (concentric rings) | Clean 2D spatial frame (no single-pixel $I(t)$) | Counts $p$ dark radial nodes ($p+1$ concentric rings) |
| **Full mode spectrum $\{c_{p,\ell}\}$** | **No** (multi-mode non-unique) | Multi-plane `TIE`, off-axis holography (`I/Q`), `MPLC`/mode sorter, or `4ℓ²` `QFIM` metrology | Connected to `Signals.DFT` Sec. 27.5 (`oamSuperpositionQfimPhi = 4ℓ²`, line 9897), `Signals.IQ`, `Signals.Homodyne`, and [Holographic Depth Recovery](grassmannian-holographic-imaging-depth-recovery-paper.md) |

#### Live Verified `OAM` & Noisy `OSID` Benchmarks (`py_oam_and_noisy_osid_audit()`, `58.54 ms`)

| Benchmark | Measured Result | Exactness / Gain |
| :--- | ---: | :--- |
| **Noisy `TIE` (`σ = 0.02`, zero-mean): FD vs. weak `OSID`** | `0.08985` → **`0.000925`** | **`97.14×` lower error** (zero derivs on noisy $\rho$) |
| **Noisy `iGPE` (`σ = 0.005`, zero-mean, $a''/a$): FD vs. weak `OSID`** | `0.35090` → **`0.002039`** | **`172.09×` lower error** (double IBP onto $w_m''$) |
| **3-plane astigmatic `TIE` OAM (`40×40` 2D DFT, $\ell = \pm 2$)** | **`5.965e-9`** | Exact signed $\ell$ from $I(x,y,0,\pm\Delta z)$ ($-\frac{k_0^2}{4\alpha P}\iint(x^2-y^2)\partial_z^2 I\,dx\,dy$) |
| **Single-frame spatial off-axis fork holography (`48×48`, $\ell \in [-3, +3]$)** | **`8.882e-16`** | **`7/7` exact** integer charges via $I e^{+ik_c x}$ + 2D LPF |
| **`MPLC` / log-polar unitary demux (`{-2, +1, +3}`)** | **`2.776e-16`** | Exact complex $c_\ell$ (note: $\|c_\ell\|^2$ alone drops inter-mode phase) |
| **`4ℓ²` `QFIM` metrology ($\ell = 1, 3, 5$)** | `4.0`, `36.0`, `100.0` | Max rel err **`3.333e-11`** (`25×` QCRB gain at $\ell = 5$) |

## 5. Reproducible Validation Commands

```bash
# 1. Lean 4 formal verification (6,390/6,390 jobs, zero sorry, zero warnings)
cd src/signals && lake build Signals.PhaseRetrieval

# 2. Rust unit test (all 6 methods + Blaschke counterexample)
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib phase_retrieval

# 3. PyO3 wheel build + SymPy / 45-digit mpmath / 100% coverage pytest (10 tests)
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  /home/appuser/.venv/bin/maturin develop --release --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
/home/appuser/.venv/bin/pytest -v --cov=sustainablefactory.phase_retrieval --cov-branch tests/test_phase_retrieval_sympy_pyo3.py
```

## 6. Glossary

- **Blaschke all-pass factor:** Rational function $(z - z_0)/(1 - \overline{z_0} z)$ with unit modulus on the unit circle; swaps zeros inside/outside the disk while leaving intensity unchanged.
- **Transport of Intensity Equation (`TIE`):** Elliptic PDE $-\partial_t\rho = \nabla\cdot(\rho\nabla S)$ (or $-\frac{2\pi}{\lambda}\partial_z I = \nabla_\perp\cdot(I\nabla_\perp\phi)$) recovering smooth phase from intensity and its propagation derivative.
- **`SPIDER`:** Spectral Phase Interferometry for Direct Electric-field Reconstruction, extracting spectral phase differences algebraically from sheared intensity fringes.

### Scholarly References

(teague1983)=
- <a id="teague1983"></a> Teague, M. R. (1983). *Deterministic phase retrieval: a Green's function solution.* J. Opt. Soc. Am. 73(11), 1434–1441. doi:10.1364/JOSA.73.001434.

(gerchberg1972)=
- <a id="gerchberg1972"></a> Gerchberg, R. W., & Saxton, W. O. (1972). *A practical algorithm for the determination of phase from image and diffraction plane pictures.* Optik 35(2), 237–246.

(iaconis1998)=
- <a id="iaconis1998"></a> Iaconis, C., & Walmsley, I. A. (1998). *Spectral phase interferometry for direct electric-field reconstruction of ultrashort optical pulses.* Opt. Lett. 23(10), 792–794. doi:10.1364/OL.23.000792.

(bode1945)=
- <a id="bode1945"></a> Bode, H. W. (1945). *Network Analysis and Feedback Amplifier Design.* Van Nostrand.

## BibTeX

```bibtex
@article{teague1983,
  author  = {Teague, Michael Reed},
  title   = {Deterministic phase retrieval: a {Green}'s function solution},
  journal = {Journal of the Optical Society of America},
  volume  = {73},
  number  = {11},
  pages   = {1434--1441},
  year    = {1983},
  doi     = {10.1364/JOSA.73.001434}
}
@article{gerchberg1972,
  author  = {Gerchberg, R. W. and Saxton, W. O.},
  title   = {A practical algorithm for the determination of phase from image and diffraction plane pictures},
  journal = {Optik},
  volume  = {35},
  number  = {2},
  pages   = {237--246},
  year    = {1972}
}
@article{iaconis1998,
  author  = {Iaconis, C. and Walmsley, I. A.},
  title   = {Spectral phase interferometry for direct electric-field reconstruction of ultrashort optical pulses},
  journal = {Optics Letters},
  volume  = {23},
  number  = {10},
  pages   = {792--794},
  year    = {1998},
  doi     = {10.1364/OL.23.000792}
}
@book{bode1945,
  author    = {Bode, Hendrik W.},
  title     = {Network Analysis and Feedback Amplifier Design},
  publisher = {Van Nostrand},
  year      = {1945}
}
```

## Schema.org JSON-LD

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Phase Retrieval from Intensity Measurements: Gauge and Blaschke Non-Uniqueness, Six Exact Recovery Regimes, and Formal Verification in Lean 4 and Rust",
  "dateModified": "2026-12-24",
  "isBasedOn": [
    "src/signals/Signals/PhaseRetrieval.lean",
    "src/signals/numerical_adapter/src/phase_retrieval.rs",
    "sustainablefactory/phase_retrieval.py",
    "tests/test_phase_retrieval_sympy_pyo3.py"
  ]
}
```
