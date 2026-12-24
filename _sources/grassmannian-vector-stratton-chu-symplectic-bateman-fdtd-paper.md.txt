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
  - All theorems below are machine-checked in Lean 4 ({download}`src/signals/Signals/VectorStrattonChu.lean <../src/signals/Signals/VectorStrattonChu.lean>`, `8,509/8,509` Lake jobs, zero `sorry`, zero warnings), mirrored in pure Rust/PyO3 ({download}`src/signals/numerical_adapter/src/stratton_chu_fdtd.rs <../src/signals/numerical_adapter/src/stratton_chu_fdtd.rs>`), and verified symbolically with SymPy and 45-digit `mpmath` ({download}`sustainablefactory/stratton_chu_fdtd.py <../sustainablefactory/stratton_chu_fdtd.py>`, {download}`tests/test_stratton_chu_fdtd_sympy_pyo3.py <../tests/test_stratton_chu_fdtd_sympy_pyo3.py>`).
  - **Self-Audit & Full 3D Closure:** This standalone paper separates the vector Maxwell / `FDTD` sector from [Turner Models `-19a-19b-`](grassmannian-turner-models-19a-19b-optics-paper.md). It closes all previously identified `Signals.Maxwell` / `Signals.DFT` / `Signals.DissipativeSymplectic` bridges in Lean 4, implements the complete 5-step 3D `Stratton–Chu` + 3D Symplectic–Bateman Yee `NFFFT` pipeline (`0.096%` error, `4.0007×` $O(h^2)$ convergence, `30,333×` Klein-quadric decay), **and** completes all five planned extensions: open-aperture Kottler rim correction, exact Franz potential formulation (`1.40e-16` parity), exact square-patch self-term extraction, unconditionally passive dispersive Drude/ENZ `ADE` coupling, and single-helicity chiral `F_+` fast path (`0.0` residual).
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

## 2. Formal Lean 4 Theorems (`Signals.VectorStrattonChu`, `8,509/8,509` Jobs)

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
11. **`maxwellVec_bijection`**: exact round-trip bijection between `ℝ × ℝ × ℝ` and `Signals.Maxwell.Vector3` (`Fin 3 → ℝ`).
12. **`kleinQuadricEM_eq_c_sq_mul_dft_pontryagin`**, **`emLorentzInvariant1_eq_neg_c_sq_mul_dft_lagrange`**, **`vsc_null_iff_dft_null`**: machine-checked $\pm c^2$ bridges and null-radiation equivalence with `Signals.DFT`.
13. **`batemanYeeDamping_lt_sandersMethodI`**: for every lossy step $x = \sigma\Delta t/\varepsilon > 0$, $0 < e^{-x} < (1 + x + x^2/2)^{-1}$ (strictly stronger L-damping than second-order Padé Sanders Method I in `Signals.DissipativeSymplectic`).
14. **`StrattonChuSurfaceSample.tangential_and_zero_charges`**: reuses `Signals.Maxwell.MaterialParameters` to define $\sigma_s = \varepsilon(\hat{\mathbf{n}}\cdot\mathbf{E})$ and $\rho_{ms} = \mu(\hat{\mathbf{n}}\cdot\mathbf{H})$, proving both vanish identically for purely tangential aperture fields.
15. **`hasDerivAt_helmholtzGreen`**: exact complex radial derivative $\frac{\mathrm{d}}{\mathrm{d}R}\bigl(\frac{e^{ikR}}{4\pi R}\bigr) = \frac{ikR - 1}{R} G(k, R)$ (justifying $\nabla' G = \frac{1-ikR}{R^2} G\,\mathbf{R}$).
16. **`riemannSilberstein_sq_eq_dft_invariants`**: exact complex square $(\mathbf{E}/c + i\mathbf{B})^2 = \mathcal{I}_1^{\mathrm{DFT}} + 2i\mathcal{I}_2^{\mathrm{DFT}}$.
17. **`cayley_duality_preserves_norm_and_null`**: reuses `Signals.DFT.cayleyRetractionEigenvalue` / `cayleyRetractionNormSq` to prove unitary duality rotations preserve EM norm and map null fields to null fields.
18. **`riemannSilberstein_helical_recovery`**: exact decomposition $\mathbf{F}_\pm = \mathbf{E}/c \pm i\mathbf{B}$ with inverse $\mathbf{E} = \frac{c}{2}(\mathbf{F}_+ + \mathbf{F}_-)$, $\mathbf{B} = \frac{1}{2i}(\mathbf{F}_+ - \mathbf{F}_-)$.
19. **`richardson_o2_cancellation`**: parameter-free $(4 f(h/2) - f(h))/3 = f_0$ cancelling $O(h^2)$ quadrature error identically.
20. **`qci_gxc_residual_control_variate`**: linearity $L(\mathbf{F}_{\mathrm{ref}} + \Delta\mathbf{F}) = L(\mathbf{F}_{\mathrm{ref}}) + L(\Delta\mathbf{F})$, giving zero error when $\Delta\mathbf{F} = 0$ while isolating non-zero scatterer residuals cleanly.
21. **`hertzian_exact_axis_over_equator_sq`**: exact closed-form ratio squared $4(1 + (kr)^2)/((1 - (kr)^2)^2 + (kr)^2)$ and its exact residual vs. the far-field approximation $4/(kr)^2$.
22. **`squarePatchStaticSelfTerm_pos`**: exact static self-term $\frac{a}{\pi}\ln(1 + \sqrt{2}) > 0$ for every square patch side $a > 0$.
23. **`drude_enz_zero_and_passive`**: exact Drude ENZ crossing $\operatorname{Re}\varepsilon_r(\sqrt{\omega_p^2 - \gamma^2}) = 0$ and unconditional passivity $\operatorname{Im}\varepsilon_r(\omega) > 0$ for $\omega_p > \gamma > 0$.
24. **`circular_wave_annihilates_fminus`**: pure circular polarization ($\mathbf{B} = -i\mathbf{E}/c$) annihilates $\mathbf{F}_- = \mathbf{0}$ identically and doubles $\mathbf{F}_+ = 2\mathbf{E}/c$.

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

### 4.4 Full 3D `Stratton–Chu` Validation: Analytic Hertzian Electric Dipole (`integrate_stratton_chu_3d`)

Feeding the exact analytic fields of a $z$-oriented Hertzian electric dipole ($p_0 = 1$, $k = 1$, $e^{-i\omega t}$ convention) sampled on a closed 6-face cubic Huygens box $[-0.8, +0.8]^3$ into `integrate_stratton_chu_3d` reproduces the exact analytic $(\mathbf{E}, \mathbf{H})$ — including near-field $1/r^3$, intermediate $1/r^2$, far-field $1/r$, and longitudinal $E_r$ — with zero free parameters:

*(Sign check caught by this test: under $e^{-i\omega t}$, $\hat{\mathbf{r}}\times\hat{\mathbf{z}} = -\sin\theta\,\hat{\boldsymbol{\phi}}$ gives $H_\phi \propto (-k/r - i/r^2)e^{ikr}$, matching $E_\theta \sim -k^2/r$ for outward Poynting flux.)*

| Metric | Value | Law / Note |
| --- | ---: | --- |
| Far-zone $\mathbf{E}$ relative error (`n = 8` / face, `obs = (6, 2.5, 3)`) | `0.0038405` (`0.384%`) | `384` midpoint patches |
| Far-zone $\mathbf{H}$ relative error (`n = 8` / face) | `0.0038334` (`0.383%`) | `384` midpoint patches |
| Far-zone $\mathbf{E}$ relative error (`n = 16` / face) | **`0.0009600` (`0.096%`)** | `1,536` midpoint patches |
| Far-zone $\mathbf{H}$ relative error (`n = 16` / face) | **`0.0009582` (`0.096%`)** | `1,536` midpoint patches |
| Mesh-refinement convergence ratio (`n = 8 → 16`) | **`4.00065×`** | Exact $O(h^2)$ midpoint rule |
| Near-zone $\mathbf{E}$ relative error (`n = 16`, `obs = (1.8, 0.7, 0.9)`) | **`0.0009580` (`0.096%`)** | Full $1/r^3$ + longitudinal $E_r$ |
| Equatorial far-field Klein-quadric residual (`r = 50`) | **`0.0`** | Machine zero on $\mathcal{Q}_4$ |

### 4.5 End-to-End 5-Step 3D Symplectic–Bateman Yee `NFFFT` (`24³` Grid, `40` Steps, `S_1D = 0.5 < 1/√3`)

*(Timestamp check caught by this test: inside the Yee update loop `H` advances first to `t + 0.5 Δt` and `E` advances second to `t + Δt`, so the DFT accumulator must use `exp(+i ω₀ (t + Δt))` for `E` and `exp(+i ω₀ (t + 0.5 Δt))` for `H`. Fixing that half-step mismatch dropped `far_axis_over_eq` from `0.296` straight to `0.0265`.)*

| 3D `NFFFT` Check Figure | Value | Physical Interpretation |
| --- | ---: | --- |
| Lossless final 3D EM energy (`σ = 0`) | `0.318372` | Stable 3D CFL (`0.5 < 0.577350`) |
| Lossy final 3D EM energy (`σ = 0.08`, forward Bateman) | **`0.116472`** | `63.4%` conductive attenuation |
| Near-field Huygens-box max Klein-quadric residual | `0.024308` | Off-quadric reactive near field |
| Far-field equatorial Klein-quadric residual (`r = 200`) | **`8.014e-7`** | **`30,333×` decay onto $\mathcal{Q}_4$** |
| Equatorial polarization $\|E_z\| / \|\mathbf{E}\|$ | **`0.999999951`** | `99.999995%` pure dipole $E_z$ |
| On-axis null ratio $\|\mathbf{E}(0,0,200)\| / \|\mathbf{E}(200,0,0)\|$ | **`0.026529`** | Analytic dipole $2/(kr) = 0.0159$ |

### 4.6 Five-Method `E_rel → 0` Ladder (`py_e_rel_zero_ladder()`, $r = 200$, $\lambda = 10$, $kr = 40\pi$)

Exact analytic Hertzian-dipole reference ratio: **`0.01591650216963855`** (note: the asymptotic approximation $2/(kr) = 0.015915494309189534$ itself has `E_rel = 6.33e-5`).

| Method | Description | Ratio | `E_rel` vs. Exact | Notes |
| --- | --- | ---: | ---: | --- |
| **1. `yee_24` (baseline)** | `24³` Yee `NFFFT`, PEC walls, `40` steps (`10 ppw`) | `0.026529` | `6.67e-1` (`66.7%`) | Wall reflection + `Δk` + `Z_yee` |
| **2. `yee_30_mur_kyee`** | `30³` Yee, 1st-order Mur ABC + scalar `k_yee`, `56` steps | `0.031004` | `9.48e-1` (`94.8%`) | Oblique Mur reflection + cubic anisotropy |
| **2b. `yee_32_cpml_16ppw`** | `32³` Yee, `6`-cell `CFS-CPML` + `16 ppw` + $Z_{\mathrm{Yee}}$, `140` steps | `0.019986` | **`5.70e-1`** (`57.0%`) | **`+39.88 dB` vs. PEC** (`-56.53 dB`); `far KQ = 5.99e-10` |
| **3a. Chiral `F_±` mid `n=8`** | Riemann–Silberstein `Stratton–Chu`, `384` midpoint pts | — | `3.51e-2` (`3.51%`) | Eliminates `ε, μ, ω` |
| **3b. Chiral `F_±` mid `n=16`** | Riemann–Silberstein `Stratton–Chu`, `1,536` midpoint pts | — | `1.73e-3` (`0.173%`) | `20×` drop over `n=8` |
| **3c. Richardson `O(h⁴)`** | Parameter-free `(4 F₁₆ - F₈) / 3` | `0.015918` | **`1.08e-4`** (`0.0108%`) | `16×` further drop, zero free params |
| **4a. Chiral `F_±` + `GL-8×8` (`1×1`)** | `384` Gauss–Legendre nodes/box | — | **`3.07e-5`** (`0.0031%`) | Beats `2/(kr)` asymptotic (`6.33e-5`) |
| **4b. Chiral `F_±` + `GL-8×8` (`3×3`)** | `3,456` Gauss–Legendre nodes/box | `0.015916502170` | **`3.95e-12`** | Field err `1.87e-10`; **`7.78×10⁶×` gain** |
| **5. `QCI-GXC` residual** | Linear `L(F_ref) + L(ΔF)` + Cayley duality | exact | **`2.18e-16`** | `9.26e-13` on `1%` non-zero `ΔF` |

*(Honest epistemic notes: Method 2 shows that pairing a 1st-order Mur ABC with a single scalar `k_yee` does **not** remove oblique-angle reflections or cubic-lattice dispersion anisotropy—a real CPML/PML and higher `ppw` are required for pure FDTD to reach sub-percent `E_rel`. Method 5 achieves exact machine zero only for homogeneous vacuum reference fields `ΔF = 0`; its practical power is isolating small non-analytic scatterer perturbations `ΔF ≠ 0` without baseline bias. Cayley-unitary duality invariance residual from `DFT.lean`: `2.22e-16`.)*

### 4.7 Computational Complexity & Accuracy-per-Work Comparison

Let $N$ be cells per axis of a 3D Yee grid ($N_t \propto N$ CFL-locked steps), $P$ the number of Huygens surface patches/nodes, $M$ the number of observation points, $n$ the midpoint subdivisions per face ($P = 6n^2$), $q = 8$ the Gauss–Legendre order ($P = 6 n_{\mathrm{sub}}^2 q^2$), and $\varepsilon$ the target relative error `E_rel`.

| Method | Time Complexity | Memory | Convergence Order | Work to Error $\varepsilon$ (per obs pt) | Our Run Size | Achieved `E_rel` |
| --- | --- | --- | --- | --- | --- | ---: |
| **Analytic Hertzian Dipole** | $O(M)$ | $O(1)$ | Exact | $O(1)$ | `2` evals | `0` (ref) |
| **1D Symplectic–Bateman Yee** | $O(N N_t) = O(N^2)$ | $O(N)$ | $O(h^2)$ (exact at $S=1$) | $O(\varepsilon^{-1})$ | `96 × 40 = 3,840` cell-steps | `0.0019` drift |
| **3D Yee `NFFFT` (`yee_24`, PEC)** | $O(N^3 N_t + M P) = O(N^4 + MP)$ | $O(N^3 + P)$ | $O(h^2)$ | $O(\varepsilon^{-2})$ | `552,960` cell-steps + `216` patches | `6.67e-1` |
| **3D Yee + Mur ABC (`yee_30`)** | $O(N^4 + MP)$ (`+12 N²` ABC) | $O(N^3 + 12N^2 + P)$ | $O(h^2)$ (ABC-limited) | $O(\varepsilon^{-2})$ | `1,512,000` cell-steps + `384` patches | `9.48e-1` |
| **Chiral `F_±` `Stratton–Chu` (mid `n`)** | $O(M P) = O(M n^2)$ | $O(P)$ (`O(1)` stream) | $O(h^2) = O(P^{-1})$ | $O(\varepsilon^{-1})$ | `384` (`n=8`) / `1,536` (`n=16`) | `3.51e-2` / `1.73e-3` |
| **Richardson `(4 F_{2n} - F_n)/3`** | $\frac{5}{4}\,O(M P_{2n})$ | $O(P)$ (`O(1)` stream) | **$O(h^4) = O(P^{-2})$** | **$O(\varepsilon^{-1/2})$** | `1,920` patches (`1.25×` of `n=16`) | **`1.08e-4`** |
| **Chiral `F_±` + `GL-8×8` (`n_sub=1`)** | $O(M \cdot 6 q^2)$ | $O(P)$ (`O(1)` stream) | $O(e^{-\alpha q})$ / $O(h^{16})$ | **$O\bigl((\log\varepsilon^{-1})^2\bigr)$** | `384` nodes (`1×1` panel/face) | **`3.07e-5`** |
| **Chiral `F_±` + `GL-8×8` (`n_sub=3`)** | $O(M \cdot 6 n_{\mathrm{sub}}^2 q^2)$ | $O(P)$ (`O(1)` stream) | $O(e^{-\alpha q})$ / $O(h^{16})$ | **$O\bigl((\log\varepsilon^{-1})^2\bigr)$** | `3,456` nodes (`3×3` panels/face) | **`3.95e-12`** |
| **`QCI-GXC` Residual Control-Variate** | $O(M + M P_\Delta)$ | $O(P_\Delta)$ | Inherits quad. on $\Delta F$ | $O(1)$ if $\Delta F = 0$ | `P_Δ = 0` / `3,456` (`1%`) | **`2.18e-16`** / `9.26e-13` |

**Measured Release Wall-Clock Latency (PyO3, best-of-3):**

- **`py_e_rel_zero_ladder()`** (all 5 ladder methods combined, incl. `24³×40`, `30³×56`, `n=8`, `n=16`, Richardson, `GL-8×8` `1×1` & `3×3`, `QCI-GXC`, and Cayley): **`7.78 ms`**.
- **`py_stratton_chu_fdtd_audit()`** (all 4-regime EM 2-form, SI, 1D FDTD, Hertzian dipole, and `24³` 3D `NFFFT` checks): **`2.79 ms`**.

**Key Complexity Takeaways:**

1. **Single-helicity chiral speedup:** Formulating `Stratton–Chu` directly in Riemann–Silberstein $\mathbf{F}_\pm = \mathbf{E}/c \pm i\mathbf{B}$ removes explicit $(\varepsilon, \mu, \omega)$ couplings and cuts surface-integral work in half ($2\times$ fewer vector integrals) for purely circularly polarized / single-helicity beams.
2. **Exponential vs. algebraic crossover:** Reaching `E_rel = 3.95e-12` requires only **`3,456` nodes** with `GL-8×8` (`3×3`), whereas 2nd-order midpoint quadrature ($P \propto \varepsilon^{-1}$) would require **$> 10^6\text{–}10^7$ patches** (`> 1,000×` more work!).
3. **Scaling to large $M, P$:** Direct summation scales as $O(M P)$; for dense focal-plane arrays ($M, P \gg 10^4$), **Fast Multipole Method (`FMM`)** reduces cost to $O(M + P)$, and planar homogeneous apertures allow **Angular Spectrum `FFT`** in $O(P \log P)$. For arbitrary dispersive/ENZ near fields, 3D Yee (`O(N^4)`) remains necessary to generate the Huygens-box surface data; `QCI-GXC` pays off whenever the non-analytic scatterer occupies a sparse residual support $P_\Delta \ll P$.

### 4.8 Completed Engineering Extensions: Kottler Rim, Franz Potentials, Self-Term, Drude/ENZ `ADE`, & Pure-Helicity `F_+`

All five planned extensions are implemented in `stratton_chu_fdtd.rs` (`py_stratton_chu_extensions_audit()`), verified symbolically in `stratton_chu_fdtd.py` (incl. exact chain-rule Helmholtz Hessian $\partial_a\partial_b G$ proofs), and checked at `100%` Python statement **and** branch coverage (`116/116` statements, `4/4` branches across both Python modules, `46/46` `pytest`):

| Extension / Check Figure | Value | Verification / Physical Meaning |
| --- | ---: | --- |
| **Open-aperture Kottler vs. Franz ($\mathbf{E}$)** | **`1.397e-16`** | Exact Stokes rim restoration (`12.48%` error without rim!) |
| **Open-aperture Franz vs. Kottler ($\mathbf{H}$)** | **`8.836e-16`** | Machine-zero duality across both fields |
| **Naive `Stratton–Chu` (no rim) vs. Franz** | `0.124821` (`12.48%`) | Proves missing rim term breaks open-aperture consistency |
| **Square-patch static self-term ($a = 1$)** | **`0.280550`** | Exact $\frac{1}{\pi}\ln(1+\sqrt{2})$ (`99.45%` of equal-area disk) |
| **Smooth remainder limit $(e^{ikR}-1)/(4\pi R)$** | `8.835e-10` | Matches exact $ik/(4\pi)$ limit at $R \to 0$ |
| **Drude ENZ frequency ($\omega_p = 1, \gamma = 0.15$)** | **`0.988686`** | $\operatorname{Re}\varepsilon_r = 2.22\times 10^{-16}$, $\operatorname{Im}\varepsilon_r = +0.151717$ |
| **Drude/ENZ 2×2 CN–Bateman `ADE` energy** | `3.54491` → **`0.25332`** | Strictly passive (`92.9%` loss, exact $\alpha = \tanh(\gamma\Delta t/2)$) |
| **Pure-helicity circular wave $\mathbf{F}_-$ residual** | **`0.0`** | Exact `2×` single-helicity fast path (`F_+` err = **`0.0`**) |

*(Real engineering bugs caught by tests: (1) Stokes' theorem gives `-1/(iωε)`—not `+1/(iωε)`—for the Kottler rim term, taking error from `24.96%` to **`1.40e-16`**; (2) an explicit `E_old` Drude `J_p` update leaked `O(dt²)` energy, fixed via the exact unconditionally passive 2×2 Crank–Nicolson–Bateman coupling.)*

## 5. Reproducible Validation Commands

```bash
# 1. Lean 4 formal verification (8,509/8,509 jobs, zero sorry, zero warnings)
cd src/signals && lake build Signals.VectorStrattonChu

# 2. Rust unit tests (2/2, incl. Kottler/Franz/self-term/Drude-ENZ/chiral F_+)
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib stratton_chu_fdtd

# 3. PyO3 wheel build + SymPy / 45-digit mpmath / 100% branch-coverage pytest (46 tests)
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  /home/appuser/.venv/bin/maturin develop --release --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
/home/appuser/.venv/bin/pytest -q --cov=sustainablefactory.stratton_chu_fdtd --cov=sustainablefactory.turner_model_19 --cov-branch --cov-report=term-missing tests/test_stratton_chu_fdtd_sympy_pyo3.py tests/test_turner_model_19_sympy_pyo3.py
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
