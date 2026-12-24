---
title: "Klein-Quadric Vector Stratton–Chu Diffraction and Symplectic–Bateman Yee FDTD: Electromagnetic 2-Form Invariants, Surface Currents, and Multi-Language Check Figures"
description: "An arXiv-ready MyST Markdown formal verification and computational electromagnetics paper lifting vector Stratton–Chu diffraction onto the electromagnetic Klein quadric C(p_F) = c E·B = 0, bridging Signals.Maxwell, Signals.DFT (Sec. 26–28), and Signals.DissipativeSymplectic, specifying the full 3D Helmholtz/Kottler/Franz Stratton–Chu implementation blueprint, and certifying SI vacuum plane-wave, 4-regime EM 2-form, Love equivalence, magic Courant, O(Δz²) Yee dispersion, 3D isotropic CFL, and Bateman conductive attenuation check figures in Lean 4 (zero sorry), Rust/PyO3, SymPy, and 45-digit mpmath."
---

(grassmannian-vector-stratton-chu-symplectic-bateman-fdtd-paper)=
# Klein-Quadric Vector `Stratton–Chu` Diffraction and Symplectic–Bateman Yee `FDTD`: Electromagnetic 2-Form Invariants, Surface Currents, and Multi-Language Check Figures

- **Authors:** Wes Turner
- **Subjects:**
  - Electromagnetism (`physics.class-ph`); Optics (`physics.optics`); Computational Physics (`physics.comp-ph`); Mathematical Physics (`math-ph`); Logic in Computer Science (`cs.LO`)
- **Epistemic Status & Scope Notice:**
  - All theorems below are machine-checked in Lean 4 ({download}`src/signals/Signals/VectorStrattonChu.lean <../src/signals/Signals/VectorStrattonChu.lean>`, `7,444/7,444` Lake jobs, zero `sorry`, zero warnings), mirrored in pure Rust/PyO3 ({download}`src/signals/numerical_adapter/src/stratton_chu_fdtd.rs <../src/signals/numerical_adapter/src/stratton_chu_fdtd.rs>`), and verified symbolically with SymPy and 45-digit `mpmath` ({download}`sustainablefactory/stratton_chu_fdtd.py <../sustainablefactory/sustainablefactory/stratton_chu_fdtd.py>`, {download}`tests/test_stratton_chu_fdtd_sympy_pyo3.py <../tests/test_stratton_chu_fdtd_sympy_pyo3.py>`).
  - **Self-Audit & Architectural Separation:** This standalone paper separates the vector Maxwell / `FDTD` sector from [Turner Models `-19a-19b-`](grassmannian-turner-models-19a-19b-optics-paper.md). It replaces our initial Poynting-only skeleton with exact 6-component Plücker EM 2-form invariants ($\mathcal{C}(p_F)$, $I_1$), Love equivalence recovery, 4-regime classification, SI vacuum plane-wave verification, magic Courant pulse propagation, second-order Yee dispersion convergence, 3D isotropic CFL scaling, and Bateman semigroup/attenuation checks. Full 3D dispersive/ENZ aperture `NFFFT` discretization remains an explicit engineering step (Section 3).
- **Companion Papers:**
  - [Maxwell Electromagnetic Theory Across Pre-Tensor Quaternions, Modern Vectors (and Gimbal Lock), Relativistic Tensors, and Penrose Twistors](grassmannian-maxwell-electromagnetism-twistors-ez-oam-solitons-gravity-models-paper.md)
  - [Turner Models `-19a-19b-`: Scalar Optical Diffraction Reference Hierarchy](grassmannian-turner-models-19a-19b-optics-paper.md)
  - [3D Vectorial Wave Model for Longitudinal Polarization ($E_z$) and Higher-Rank $\mathrm{Gr}_{\mathbb{C}}(3,n)$ Volumetric Imaging](grassmannian-vectorial-longitudinal-polarization-paper.md)

---

## Abstract

Scalar diffraction references (`Fraunhofer`, `Fresnel–Kirchhoff`, `RS-I`, `RS-II`) omit polarization, longitudinal $E_z$ components, and material dispersion/loss. Here we review the existing `Signals.Maxwell`, `Signals.DFT` (Sections 26–28), `Signals.Proca`, and `Signals.DissipativeSymplectic` infrastructure, establish the exact **$\mp c^2$ invariant bridge** between `Signals.DFT`'s relativistic Lorentz invariants and the **6-component Plücker electromagnetic 2-form $p_F = (\mathbf{E}, c\mathbf{B}) \in \Lambda^2(\mathbb{R}^4)$**, formalize vector `Stratton–Chu` surface currents, Love equivalence recovery, and forward-only Symplectic–Bateman Yee `FDTD` stability in Lean 4, present a 5-step blueprint for full 3D Helmholtz/Kottler/Franz `Stratton–Chu` evaluation, and certify 14 SymPy identities alongside 45-digit `mpmath` $\leftrightarrow$ Rust/PyO3 check figures.

## 1. Review of Existing `Signals` Maxwell & Twistor Mechanics + Invariant Bridge

| Existing Module | Verified Structures / Theorems | Relevance to `Stratton–Chu` / `FDTD` | Identified Gap |
| --- | --- | --- | --- |
| [`Signals.Maxwell`](../src/signals/Signals/Maxwell.lean) | Gimbal-lock-free `Vector3 := Fin 3 → ℝ`, `VectorCalculus`, `System`, `OriginalVacuumSystem`, `System.charge_continuity` ($\partial_t\rho + \nabla\cdot\mathbf{J}=0$) | Exact Cartesian frame free of Euler pitch singularities; charge-continuity backbone | Abstract operators only; no Green's function, surface normal $\hat{\mathbf{n}}$, or boundary integral |
| [`Signals.DFT` Sec. 26–28](../src/signals/Signals/DFT.lean) | `maxwellOriginal1865EquationCount = 20` $\to$ `4` $\to$ `2` $\to$ `1`; `eulerKinematicJacobianDet(±π/2) = 0`; `maxwellLorentzInvariantLagrange`; `maxwellLorentzInvariantPontryagin`; `maxwellStressEnergyTraceInDim 4 = 0`; `maxwellSpinorNullDeterminant`; `maxwellGaussLongitudinalEz` | Proves why Cartesian/Plücker/Riemann–Silberstein representations avoid gimbal lock and capture $E_z$ & OAM | Sign/scale convention differs by $\mp c^2$ from `VectorStrattonChu` (bridged below) |
| [`Signals.Proca`](../src/signals/Signals/Proca.lean) | Reuses `Maxwell.Source` via `FourCurrent.toSource`; `minkowskiDot`; longitudinal mode interface | Keeps massive/gapped longitudinal claims strictly conditional | No vacuum radiation claim without measured loss/mode controls |
| [`Signals.DissipativeSymplectic`](../src/signals/Signals/DissipativeSymplectic.lean) | `Bateman-IF`, `CS-Yoshida4` escaping Hairer–Lubich–Wanner negative-substep diffusion blow-up, Sanders–MacKay `Method I`/`II` | Justifies **forward-only Bateman exponential attenuation** inside symplectic Yee leapfrog | Needs explicit 3D Yee CFL & conductive-dielectric check figures |

### 1.1 Exact Sign & Scale Bridge (`Signals.DFT` $\leftrightarrow$ `Signals.VectorStrattonChu`)

In `Signals.DFT` (Sec. 26), $\mathcal{I}_1^{\mathrm{DFT}} = |\mathbf{E}|^2/c^2 - |\mathbf{B}|^2$ and $\mathcal{I}_2^{\mathrm{DFT}} = \mathbf{E}\cdot\mathbf{B}/c$ form the complex Riemann–Silberstein square $(\mathbf{E}/c + i\mathbf{B})^2 = \mathcal{I}_1^{\mathrm{DFT}} + 2i\mathcal{I}_2^{\mathrm{DFT}}$. In [`Signals.VectorStrattonChu`](../src/signals/Signals/VectorStrattonChu.lean), the Plücker 2-form $p_F = (\mathbf{E}, c\mathbf{B})$ uses:

$$
I_1^{\mathrm{VSC}} = c^2|\mathbf{B}|^2 - |\mathbf{E}|^2 = -c^2\,\mathcal{I}_1^{\mathrm{DFT}}, \qquad
\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B} = c^2\,\mathcal{I}_2^{\mathrm{DFT}}.
$$

Both vanish identically for every null transverse radiation wave ($\mathbf{B} = \frac{1}{c}\hat{\mathbf{k}}\times\mathbf{E}$, $\hat{\mathbf{k}}\perp\mathbf{E}$, $|\hat{\mathbf{k}}|=1$).

## 2. Formal Lean 4 Theorems (`Signals.VectorStrattonChu`)

1. **`strattonChu_poynting_orthogonal`**: $\mathbf{E}\cdot(\mathbf{E}\times\mathbf{H}) = 0$ and $\mathbf{H}\cdot(\mathbf{E}\times\mathbf{H}) = 0$.
2. **`strattonChu_surface_currents_tangential`**: $\hat{\mathbf{n}}\cdot\mathbf{J}_s = 0$ and $\hat{\mathbf{n}}\cdot\mathbf{M}_s = 0$ for $\mathbf{J}_s = \hat{\mathbf{n}}\times\mathbf{H}$, $\mathbf{M}_s = \mathbf{E}\times\hat{\mathbf{n}}$.
3. **`strattonChu_love_equivalence_recovery`**: for unit $|\hat{\mathbf{n}}|^2=1$ and tangential $\hat{\mathbf{n}}\cdot\mathbf{H}=0$, $\hat{\mathbf{n}}\times(\hat{\mathbf{n}}\times\mathbf{H}) = -\mathbf{H}$.
4. **`strattonChu_plane_wave_on_klein_quadric`**: $\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B} = 0$ identically for $\mathbf{B} = \frac{1}{c}(\hat{\mathbf{k}}\times\mathbf{E})$.
5. **`strattonChu_null_lorentz_invariant`**: $I_1 = c^2|\mathbf{B}|^2 - |\mathbf{E}|^2 = 0$ for unit $\hat{\mathbf{k}}\perp\mathbf{E}$.
6. **`strattonChu_plane_wave_poynting_eq`**: $c\,\mathbf{E}\times\mathbf{B} = |\mathbf{E}|^2\hat{\mathbf{k}}$ (instantaneous $\|\mathbf{S}\| = c\,u_{\mathrm{em}}$).
7. **`strattonChu_parallel_eb_off_klein_quadric`**: nonzero parallel $\mathbf{E}\parallel\mathbf{B}$ gives $\mathcal{C}(p_F) = c E_z B_z \ne 0$ (leaves $\mathcal{Q}_4$).
8. **`batemanYeeDamping_bounds`**, **`batemanYeeDamping_lossless`**, **`batemanYeeDamping_semigroup`**: $0 < e^{-\sigma\Delta t/\varepsilon} \le 1$, exact unity at $\sigma = 0$, and exact multiplicative semigroup composition.
9. **`yee_3d_isotropic_cfl`**: $S_{3D} = \sqrt{3}\,S_{1D}$ on a cubic mesh ($S_{1D} \le 1/\sqrt{3}$).
10. **`yee_magic_timestep_dispersion_zero`**: $\sin(ck\Delta t/2) - S\sin(k\Delta z/2) = 0$ identically when $c\Delta t = \Delta z$.

## 3. Five-Step Blueprint for Full 3D `Stratton–Chu` Implementation

```{mermaid}
flowchart LR
    A["1. 3D Symplectic–Bateman Yee\nHuygens Box (S_1D ≤ 1/√3)\n+ dispersive/ENZ aperture"] --> B["2. Time-to-Frequency DFT\nExtract J_s = n×H, M_s = E×n,\nσ_s = ε(n·E), ρ_ms = μ(n·H)"]
    B --> C["3. Klein-Quadric Gate\nCheck C(p_F) = c E·B\n(Q_4 radiation vs near field)"]
    C --> D["4. 3-Term Stratton–Chu\nor Franz Surface Integral\nwith G = e^{ikR}/(4πR)"]
    D --> E["5. Far-Field / Focal Plane\nFull (E_x, E_y, E_z) & OAM\n(gimbal-lock-free Vector3)"]
```

For an aperture surface $S$ with outward normal $\hat{\mathbf{n}}$, observation displacement $\mathbf{R} = \mathbf{r} - \mathbf{r}'$, $R = \|\mathbf{R}\|$, scalar Helmholtz Green's function $G(\mathbf{r},\mathbf{r}') = \frac{e^{ikR}}{4\pi R}$, and gradient $\nabla' G = \frac{\mathbf{R}}{R^2}(1 - ikR)G$:

$$
\mathbf{E}(\mathbf{r}) = \iint_S \Bigl[i\omega\mu\,(\hat{\mathbf{n}}\times\mathbf{H})\,G + (\hat{\mathbf{n}}\times\mathbf{E})\times\nabla' G + (\hat{\mathbf{n}}\cdot\mathbf{E})\,\nabla' G\Bigr]\,dS'
$$

$$
\mathbf{H}(\mathbf{r}) = \iint_S \Bigl[-i\omega\varepsilon\,(\hat{\mathbf{n}}\times\mathbf{E})\,G + (\hat{\mathbf{n}}\times\mathbf{H})\times\nabla' G + (\hat{\mathbf{n}}\cdot\mathbf{H})\,\nabla' G\Bigr]\,dS'
$$

Key implementation guards:
1. **Open-aperture consistency:** Add the **Kottler contour line integral** along $\partial S$ to cancel unphysical edge charges—or use the **Franz potential formulation** ($\mathbf{E} = i\omega\mu\mathbf{A} + \frac{1}{i\omega\varepsilon}\nabla(\nabla\cdot\mathbf{A}) - \nabla\times\mathbf{F}$) which enforces $\nabla\cdot\mathbf{E} = 0$ identically.
2. **$1/R$ self-term singularity:** Use midpoint offset for distinct planes or Duffy/Wilton analytical quadrature for on-surface evaluation.
3. **Gimbal-lock freedom:** Store fields directly in Cartesian `Vector3` (or unit quaternions / Plücker $p_F$), never Euler charts.

## 4. Verified Multi-Language Check Figures (45-Digit `mpmath` $\leftrightarrow$ Rust/PyO3)

### 4.1 Four-Regime EM 2-Form Klein-Quadric Classification ($c = 1$)

| Field Regime | $\mathbf{E}, \mathbf{B}$ Configuration | $\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B}$ | $I_1 = c^2\|\mathbf{B}\|^2 - \|\mathbf{E}\|^2$ | On $\mathcal{Q}_4$? | Physical Type |
| --- | --- | ---: | ---: | :---: | --- |
| **Radiation plane wave** | $\mathbf{E}=(1.2,-0.4,0)$, $\mathbf{B}=\hat{\mathbf{z}}\times\mathbf{E}$ | `0.0` | `0.0` | **Yes** | Null ($\|\mathbf{S}\|/(cu)=1.0$) |
| **Parallel $\mathbf{E}\parallel\mathbf{B}$** | $\mathbf{E}=(0,0,1.5)$, $\mathbf{B}=(0,0,0.4)$ | **`0.600000`** | — | **No** | Off-quadric / near / dyonic |
| **Static magnetic** | $\mathbf{E}=\mathbf{0}$, $\mathbf{B}=(0,0.8,0)$ | `0.0` | **`+0.640000`** | Yes (non-null) | Spacelike / magnetic |
| **Static electric** | $\mathbf{E}=(0.9,0,0)$, $\mathbf{B}=\mathbf{0}$ | `0.0` | **`-0.810000`** | Yes (non-null) | Timelike / electric |

### 4.2 SI Vacuum Plane-Wave & FR-4 Lossy Dielectric Check Figures

| Quantity | Value (`py_stratton_chu_fdtd_audit()` $\leftrightarrow$ 45-digit `mpmath`) | Verification |
| --- | --- | --- |
| Vacuum permittivity $\varepsilon_0 = (\mu_0 c_0^2)^{-1}$ | `8.854187812800385e-12 F/m` | Exact parity (`rel_tol = 1e-13`) |
| Free-space impedance $Z_0 = \mu_0 c_0$ | `376.7303136668535 Ω` | Exact parity (`rel_tol = 1e-13`) |
| $1\text{ V/m}$ wave magnetic field $H_0 = 1/Z_0$ | `2.654418727993071e-3 A/m` | Exact parity |
| Instantaneous Poynting flux $S_{\mathrm{inst}} = E_0 H_0$ | `2.654418727993071e-3 W/m²` | $S_{\mathrm{inst}}/(c_0 u) - 1 = 0.0$ |
| Energy density $u = \varepsilon_0 E_0^2$ | `8.854187812800385e-12 J/m³` | Exact parity |
| FR-4 Bateman factor ($\sigma=0.01\text{ S/m}, \varepsilon_r=4.4, \Delta t=1\text{ ps}$) | `0.9997433490615399` | Exact parity (`rel_tol = 1e-13`) |
| Bateman semigroup & lossless residuals | `0.0` and `0.0` | Exact Lean + SymPy + Rust |
| Love equivalence $\|\hat{\mathbf{n}}\times\mathbf{J}_s + \mathbf{H}_t\|$ | `0.0` | Exact Lean + SymPy + Rust |

### 4.3 Symplectic–Bateman Yee `FDTD` Stability, Magic Timestep, Convergence, & 3D CFL

| Check Figure | Value | Target / Law |
| --- | ---: | --- |
| 1D Yee Courant number $S_{1D}$ | `0.5` | $\le 1.0$ |
| 3D cubic isotropic CFL factor $S_{3D}/S_{1D}$ | **`1.7320508075688772`** | $\sqrt{3}$ (`max S_1D = 0.577350269`) |
| Lossless energy drift (`σ=0`, 96 cells, 40 steps) | `0.001949` (`0.195%`) | Bounded symplectic oscillation |
| Lossy energy ratio (`σ=0.08`, 30 steps) | **`0.289716`** | Analytic envelope $e^{-\sigma T/\varepsilon} = 0.301194$ |
| Magic Courant ($S=1.0$) pulse max error (40 steps) | **`1.266e-14`** | Machine zero dispersion |
| Yee $v_p/c$ error (`16 ppw` $\to$ `32 ppw`) | `0.004831` $\to$ `0.001206` | Ratio **`4.0072×`** (exact $O(\Delta z^2)$) |

## 5. Reproducible Validation Commands

```bash
# 1. Lean 4 formal verification (7,444/7,444 jobs, zero sorry, zero warnings)
cd src/signals && lake build Signals.VectorStrattonChu

# 2. Rust unit test
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib stratton_chu_fdtd

# 3. PyO3 wheel build + SymPy / 45-digit mpmath / parity pytest (15 tests)
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  /home/appuser/.venv/bin/maturin develop --release --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
/home/appuser/.venv/bin/pytest -q tests/test_stratton_chu_fdtd_sympy_pyo3.py
```

## 6. Glossary

- **Klein quadric EM invariant ($\mathcal{C}(p_F)$):** Pseudoscalar $c\,\mathbf{E}\cdot\mathbf{B}$; equals $c^2 \mathcal{I}_2^{\mathrm{DFT}}$ and vanishes identically for simple radiation bivectors on $\mathcal{Q}_4$.
- **Love equivalence principle:** Representation of tangential exterior fields on a closed surface via equivalent currents $\mathbf{J}_s = \hat{\mathbf{n}}\times\mathbf{H}$ and $\mathbf{M}_s = \mathbf{E}\times\hat{\mathbf{n}}$ with null interior fields.
- **Magic Courant number ($S = 1$):** 1D Yee condition $c\Delta t = \Delta z$ yielding exact zero numerical phase-velocity dispersion for all wavenumbers.

### Scholarly References

(stratton1939)=
- <a id="stratton1939"></a> Stratton, J. A., & Chu, L. J. (1939). *Diffraction Theory of Electromagnetic Waves.* Phys. Rev. 56, 99–107. doi:10.1103/PhysRev.56.99.

(yee1966)=
- <a id="yee1966"></a> Yee, K. S. (1966). *Numerical solution of initial boundary value problems involving Maxwell's equations in isotropic media.* IEEE Trans. Antennas Propag. 14(3), 302–307. doi:10.1109/TAP.1966.1138693.

(jackson1999)=
- <a id="jackson1999"></a> Jackson, J. D. (1999). *Classical Electrodynamics* (3rd ed.). Wiley.

(taflove2005)=
- <a id="taflove2005"></a> Taflove, A., & Hagness, S. C. (2005). *Computational Electrodynamics: The Finite-Difference Time-Domain Method* (3rd ed.). Artech House.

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
@book{taflove2005,
  author    = {Taflove, Allen and Hagness, Susan C.},
  title     = {Computational Electrodynamics: The Finite-Difference Time-Domain Method},
  edition   = {3rd},
  publisher = {Artech House},
  year      = {2005}
}
```

## Schema.org JSON-LD

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Klein-Quadric Vector Stratton-Chu Diffraction and Symplectic-Bateman Yee FDTD: Electromagnetic 2-Form Invariants, Surface Currents, and Multi-Language Check Figures",
  "dateModified": "2026-12-24",
  "isBasedOn": [
    "src/signals/Signals/VectorStrattonChu.lean",
    "src/signals/Signals/Maxwell.lean",
    "src/signals/Signals/DFT.lean",
    "src/signals/Signals/DissipativeSymplectic.lean",
    "src/signals/numerical_adapter/src/stratton_chu_fdtd.rs",
    "sustainablefactory/stratton_chu_fdtd.py",
    "tests/test_stratton_chu_fdtd_sympy_pyo3.py"
  ]
}
```
