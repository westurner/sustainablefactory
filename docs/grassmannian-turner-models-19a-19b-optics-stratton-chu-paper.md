---
title: "Turner Models -19a-19b-: Optical Diffraction Reference Hierarchy (Fraunhofer, Fresnel–Kirchhoff, Rayleigh–Sommerfeld RS-I/RS-II), Klein-Quadric Vector Stratton–Chu, and Symplectic–Bateman FDTD"
description: "An arXiv-ready MyST Markdown formal verification and computational optics paper developing Turner Models 19a (locked Hermitian pairing, RS-I Dirichlet BC, berryGyro swirl) and 19b (custodial DDF, tunable chiral phase slip ΔS, all 3 swirl modes), lifting Vector Stratton–Chu onto the electromagnetic Klein quadric C(p_F) = c E·B = 0 with tangential surface currents and unconditionally damped Symplectic–Bateman Yee FDTD, verified in Lean 4 (zero sorry), Rust/PyO3, Python/SymPy, and 45-digit mpmath."
---

(grassmannian-turner-models-19a-19b-optics-stratton-chu-paper)=
# Turner Models `-19a-19b-`: Optical Diffraction Reference Hierarchy (`Fraunhofer`, `Fresnel–Kirchhoff`, `Rayleigh–Sommerfeld RS-I/RS-II`), Klein-Quadric Vector `Stratton–Chu`, and Symplectic–Bateman `FDTD`

- **Authors:** Wes Turner
- **Subjects:**
  - Optics (`physics.optics`); Mathematical Physics (`math-ph`); General Relativity and Quantum Cosmology (`gr-qc`); Computational Physics (`physics.comp-ph`); Logic in Computer Science (`cs.LO`)
- **Epistemic Status & Scope Notice:**
  - All theorems below are machine-checked in Lean 4 ({download}`src/signals/Signals/QuantumGravity/Model19a19bOptics.lean <../src/signals/Signals/QuantumGravity/Model19a19bOptics.lean>`, zero `sorry`), mirrored in pure Rust/PyO3 ({download}`src/signals/numerical_adapter/src/turner_model_19.rs <../src/signals/numerical_adapter/src/turner_model_19.rs>`), and verified symbolically with SymPy and 45-digit `mpmath` ({download}`sustainablefactory/turner_model_19.py <../sustainablefactory/turner_model_19.py>`, {download}`tests/test_turner_model_19_sympy_pyo3.py <../tests/test_turner_model_19_sympy_pyo3.py>`).
  - **Self-Audit Correction:** The initial prototype of `Model19a19bOptics` checked only Poynting orthogonality and 1D Bateman–Yee energy decay. This paper upgrades the vector EM sector with the exact **6-component Plücker electromagnetic 2-form $p_F = (\mathbf{E}, c\mathbf{B})$**, its **Klein-quadric radiation invariant $\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B} = 0$**, the **null Lorentz invariant $c^2\|\mathbf{B}\|^2 - \|\mathbf{E}\|^2 = 0$**, **tangential `Stratton–Chu` surface currents** ($\mathbf{J}_s = \hat{\mathbf{n}}\times\mathbf{H}$, $\mathbf{M}_s = \mathbf{E}\times\hat{\mathbf{n}}$), and the **Courant number bound $S = c\,\Delta t / \Delta z \le 1$**. Full 3D vector boundary-integral discretization over arbitrary dispersive/ENZ apertures remains an open engineering step.
- **Formal Verification & Simulation Artifacts:**
  - `Signals` Lean 4 Library ({download}`src/signals/Signals/QuantumGravity/Model19a19bOptics.lean <../src/signals/Signals/QuantumGravity/Model19a19bOptics.lean>`, {download}`src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean <../src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean>`, {download}`src/signals/Signals/DDF.lean <../src/signals/Signals/DDF.lean>`)
  - `signals-numerical-adapter` Rust/PyO3 Crate ({download}`src/signals/numerical_adapter/src/turner_model_19.rs <../src/signals/numerical_adapter/src/turner_model_19.rs>`, {download}`src/signals/numerical_adapter/src/lib.rs <../src/signals/numerical_adapter/src/lib.rs>`)
  - Python/SymPy/`mpmath` Suite ({download}`sustainablefactory/turner_model_19.py <../sustainablefactory/sustainablefactory/turner_model_19.py>`, {download}`tests/test_turner_model_19_sympy_pyo3.py <../tests/test_turner_model_19_sympy_pyo3.py>`)
  - JS Optical Ranking CLI ({download}`src/particlewavefluid/src/subwaysim2/src/lib/detectorModelRanking.js <../src/particlewavefluid/src/subwaysim2/src/lib/detectorModelRanking.js>`, {download}`src/particlewavefluid/src/subwaysim2/scripts/rank-detector-models.mjs <../src/particlewavefluid/src/subwaysim2/scripts/rank-detector-models.mjs>`)
- **Companion Papers:**
  - [Integrated Turner Models `18a` and `18b`: Extending Covariant Nonlocal Twistor (`17a`) and Custodial Backreacted `DDF` (`17b`) Gravity with Geometric Tangential Swirl](grassmannian-turner-models-18a-18b-tangential-swirl-paper.md)
  - [Huygens–Steiner Barycentric Coherence, Complex $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plücker Channels, and Multi-Model Double-Slit & OAM Relative Predictive Error](grassmannian-huygens-double-slit-oam-paper.md)

---

## Abstract

Comparing `Turner` models across optical double-slit and OAM diffraction regimes exposed two distinct issues: (i) `Fresnel–Kirchhoff` (`K_FK = (1 + cos θ)/2`) imposes inconsistent mixed Dirichlet/Neumann boundary conditions on the aperture screen, and (ii) our earlier `18a`/`18b` optical ranking left the chiral phase-slip parameter $\Delta S = s_{\mathrm{dual}} - s_{\mathrm{real}}$ unconstrained in both branches while checking only Poynting orthogonality for vector EM. Here we develop **Turner Models `19a` and `19b`**, formalize the full scalar/vector optical reference hierarchy (`Fraunhofer`, `Fresnel–Kirchhoff`, **`Rayleigh–Sommerfeld RS-I`**, **`RS-II`**, and **Klein-quadric Vector `Stratton–Chu` / Symplectic–Bateman `FDTD`**) in Lean 4, Rust/PyO3, and SymPy, and separate `19a` (**locked Hermitian `ΔS = 0` + `RS-I` + `berryGyro` only**) from `19b` (**custodial `DDF` + tunable `ΔS` + `DDF` visibility $\mathcal{V} = \sqrt{1-\|\beta\|^2}$ + all 3 swirl modes**).

## 1. Scalar Diffraction Reference Hierarchy & Exact `FK = (RS-I + RS-II)/2` Identity

```{mermaid}
flowchart LR
    F["Fraunhofer (K=1)\nFar field N_F ≪ 1, θ ≪ 1"] --> FK["Fresnel–Kirchhoff\nK_FK = (1 + cos θ)/2\nMixed inconsistent BCs"]
    RS1["Rayleigh–Sommerfeld RS-I\nK_RS1 = cos θ (Dirichlet)\nK_RS1(π/2) = 0"] --> FK
    RS2["Rayleigh–Sommerfeld RS-II\nK_RS2 = 1 (Neumann)"] --> FK
    RS1 --> SC["Vector Stratton–Chu\np_F = (E, cB) ∈ Q_4\nC(p_F) = c E·B = 0"]
```

| Reference | Obliquity $K(\theta)$ | Grazing $K(\pi/2)$ | Boundary Conditions | Physical Regime |
| --- | --- | --- | --- | --- |
| `Fraunhofer` | $1$ | $1$ | Far-field approx. | $N_F \ll 1$, $\theta \ll 1$ |
| `Fresnel–Kirchhoff` | $(1 + \cos\theta)/2$ | $1/2$ | Mixed (inconsistent) | Paraxial, moderate angles |
| **`Rayleigh–Sommerfeld RS-I`** | $\cos\theta$ | **$0$** | Exact Dirichlet | All $N_F$, all angles (scalar) |
| **`Rayleigh–Sommerfeld RS-II`** | $1$ | $1$ | Exact Neumann | All $N_F$, all angles (scalar) |
| **Vector `Stratton–Chu`** | 2-form $p_F = (\mathbf{E}, c\mathbf{B})$ | $\mathbf{J}_s, \mathbf{M}_s \perp \hat{\mathbf{n}}$ | Exact Maxwell surface integral | All $N_F$, $d/\lambda \sim 1$, polarized |

In [`Model19a19bOptics.lean`](../src/signals/Signals/QuantumGravity/Model19a19bOptics.lean), we prove:
- **`fk_eq_avg_rs1_rs2`**: $K_{\mathrm{FK}}(\theta) = \frac{1}{2}\bigl(K_{\mathrm{RS1}}(\theta) + K_{\mathrm{RS2}}(\theta)\bigr)$ identically.
- **`rs1_vanishes_at_grazing_vs_fk`**: $K_{\mathrm{RS1}}(\pi/2) = 0$ whereas $K_{\mathrm{FK}}(\pi/2) = 1/2$.

## 2. Klein-Quadric Vector `Stratton–Chu` & Symplectic–Bateman `FDTD`

The 6-component electromagnetic field 2-form $p_F = (E_x, E_y, E_z, cB_x, cB_y, cB_z) \in \Lambda^2(\mathbb{R}^4)$ is directly a **Plücker vector**:

$$
\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B} = 0, \qquad I_1 = c^2\|\mathbf{B}\|^2 - \|\mathbf{E}\|^2 = 0
$$

- **Simple bivector condition (`strattonChu_plane_wave_on_klein_quadric`):** A plane/far-field radiation wave ($\mathbf{B} = \frac{1}{c}\hat{\mathbf{k}}\times\mathbf{E}$) lies **identically on the Klein quadric $\mathcal{Q}_4$** ($\mathcal{C}(p_F) = 0$). Off-shell/evanescent near fields with $\mathbf{E}\cdot\mathbf{B} \ne 0$ leave $\mathcal{Q}_4$.
- **Null Lorentz invariant (`strattonChu_null_lorentz_invariant`):** For unit $\hat{\mathbf{k}}\perp\mathbf{E}$, $I_1 = c^2\|\mathbf{B}\|^2 - \|\mathbf{E}\|^2 = 0$ identically.
- **Tangential aperture surface currents (`strattonChu_surface_currents_tangential`):** $\hat{\mathbf{n}}\cdot(\hat{\mathbf{n}}\times\mathbf{H}) = 0$ and $\hat{\mathbf{n}}\cdot(\mathbf{E}\times\hat{\mathbf{n}}) = 0$.
- **Symplectic–Bateman `FDTD` (`batemanYeeDamping_bounds`):** Applying forward-only Bateman conductive attenuation $0 < e^{-\sigma\Delta t/\varepsilon} \le 1$ inside a Courant-stable Yee leapfrog ($S = c\Delta t/\Delta z = 0.5 \le 1$) guarantees strictly non-increasing electromagnetic energy without backward-time diffusion blow-up.

## 3. Turner Models `19a` vs. `19b` & Verified Benchmarks

| Property | **Turner Model `19a`** | **Turner Model `19b`** |
| --- | --- | --- |
| Backbone | `Model 18a` ($F_\gamma(z)=e^{\gamma z}$, `W_UV(γ,0)=1`, tight $(3/(\gamma e))^3$) | `Model 18b` (`\|g\|/c₀² ≤ 3e-15`, `α₁ ≤ 4.8e-14`, `α₂ ≤ 6.0e-15`, `η₁ = 0`) |
| Chiral phase slip `ΔS` | **Locked `ΔS = 0`** (`allowsChiralSlip = false`) | **Tunable `ΔS`** (`allowsChiralSlip = true`, `sin²(π/4) = 1/2`) |
| Swirl modes | `berryGyro` only | `berryGyro`, `pluckerVortex`, `dualSchubertTorque` |
| Optical reference | Exact `RS-I` Dirichlet + `Stratton–Chu` $\mathcal{Q}_4$ | `RS-I`/`RS-II`/`FK` + `DDF` visibility $\mathcal{V}=\sqrt{1-\|\beta\|^2}$ |
| `ΔS = π/2` score vs. `RS-I` | **`0.0%`** (`Env Δ% = 0.0%`) | **`81.6%`** pure quadrature shift (`Env Δ% = +0.1%`, `V = 0.999`) |

## 4. Reproducible Validation Commands

```bash
# 1. Lean 4 formal verification
cd src/signals && lake build Signals.QuantumGravity.Model19a19bOptics

# 2. Rust unit test
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib turner_model_19

# 3. PyO3 build + SymPy / 45-digit mpmath / parity pytest
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  maturin develop --release --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
pytest -q tests/test_turner_model_19_sympy_pyo3.py

# 4. JS non-circular Gr_C(2,4) & RS-I chiral-slip ranking CLI + tests
node --test src/particlewavefluid/src/subwaysim2/src/lib/detectorModelRanking.test.js
node src/particlewavefluid/src/subwaysim2/scripts/rank-detector-models.mjs --reference rayleigh-sommerfeld-rs1 --phase-slip 1.5707963 --ddf-beta 0.6

# 5. Markdown hygiene
python3 tools/fix_markdown_table_math_pipes.py --root docs --file docs/grassmannian-turner-models-19a-19b-optics-stratton-chu-paper.md --report .tmp/m19-pipes.json
python3 tools/fix_markdown_display_math_spacing.py --root docs --file docs/grassmannian-turner-models-19a-19b-optics-stratton-chu-paper.md --report .tmp/m19-math.json
```

## 5. Glossary

- **Klein quadric EM invariant ($\mathcal{C}(p_F)$):** Pseudoscalar $c\,\mathbf{E}\cdot\mathbf{B}$; vanishes identically for simple bivector radiation fields on $\mathcal{Q}_4$.
- **Rayleigh–Sommerfeld Type I (`RS-I`):** Exact scalar diffraction integral with self-consistent Dirichlet boundary conditions ($K_{\mathrm{RS1}}(\theta) = \cos\theta$, vanishing at grazing incidence $\theta = \pi/2$).
- **Chiral phase slip ($\Delta S$):** Dual-Grassmannian phase difference $s_{\mathrm{dual}} - s_{\mathrm{real}}$; locked to `0` in `Model 19a` and tunable in `Model 19b`.

### Scholarly References

(goodman2005)=
- <a id="goodman2005"></a> Goodman, J. W. (2005). *Introduction to Fourier Optics* (3rd ed.). Roberts & Company.

(jackson1999)=
- <a id="jackson1999"></a> Jackson, J. D. (1999). *Classical Electrodynamics* (3rd ed.). Wiley.

(stratton1939)=
- <a id="stratton1939"></a> Stratton, J. A., & Chu, L. J. (1939). *Diffraction Theory of Electromagnetic Waves.* Phys. Rev. 56, 99–107. doi:10.1103/PhysRev.56.99.

(yee1966)=
- <a id="yee1966"></a> Yee, K. S. (1966). *Numerical solution of initial boundary value problems involving Maxwell's equations in isotropic media.* IEEE Trans. Antennas Propag. 14(3), 302–307. doi:10.1109/TAP.1966.1138693.

## BibTeX

```bibtex
@article{stratton1939,
  author  = {Stratton, J. A. and Chu, L. J.},
  title   = {Diffraction Theory of Electromagnetic Waves},
  journal = {Physical Review},
  volume  = {56},
  pages   = {99--107},
  year    = {1939},
  doi     = {10.1103/PhysRev.56.99}
}
@article{yee1966,
  author  = {Yee, Kane S.},
  title   = {Numerical solution of initial boundary value problems involving {Maxwell}'s equations in isotropic media},
  journal = {IEEE Transactions on Antennas and Propagation},
  volume  = {14},
  number  = {3},
  pages   = {302--307},
  year    = {1966},
  doi     = {10.1109/TAP.1966.1138693}
}
@book{jackson1999,
  author    = {Jackson, John David},
  title     = {Classical Electrodynamics},
  edition   = {3rd},
  publisher = {Wiley},
  year      = {1999}
}
@book{goodman2005,
  author    = {Goodman, Joseph W.},
  title     = {Introduction to Fourier Optics},
  edition   = {3rd},
  publisher = {Roberts and Company},
  year      = {2005}
}
```

## Schema.org JSON-LD

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Turner Models -19a-19b-: Optical Diffraction Reference Hierarchy (Fraunhofer, Fresnel-Kirchhoff, Rayleigh-Sommerfeld RS-I/RS-II), Klein-Quadric Vector Stratton-Chu, and Symplectic-Bateman FDTD",
  "dateModified": "2026-12-24",
  "isBasedOn": [
    "src/signals/Signals/QuantumGravity/Model19a19bOptics.lean",
    "src/signals/numerical_adapter/src/turner_model_19.rs",
    "sustainablefactory/turner_model_19.py",
    "tests/test_turner_model_19_sympy_pyo3.py"
  ]
}
```
