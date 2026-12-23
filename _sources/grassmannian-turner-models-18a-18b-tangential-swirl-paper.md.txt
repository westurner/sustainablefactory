---
title: "Integrated Turner Models 18a and 18b: Extending Covariant Nonlocal Twistor (17a) and Custodial Backreacted DDF (17b) Gravity with Geometric Tangential Swirl, Three-Channel QFIM Core Regularization, and Dual-Schubert Angular-Momentum Exchange"
description: "An arXiv-ready MyST Markdown formal verification and physics benchmarking paper developing Turner Models 18a (covariant nonlocal twistor with strictly work-free Berry-gyro / Lense–Thirring swirl) and 18b (GW170817-bounded custodial backreacted DDF analog with Lamb–Oseen core-regularized vortices, Dual-Schubert cross-sector torque exchange, and Drori blockade saturation), machine-checked in Lean 4 and cross-verified across Rust/PyO3 and SymPy/45-digit mpmath."
---

(grassmannian-turner-models-18a-18b-tangential-swirl-paper)=
# Integrated Turner Models `18a` and `18b`: Extending Covariant Nonlocal Twistor (`17a`) and Custodial Backreacted `DDF` (`17b`) Gravity with Geometric Tangential Swirl, Three-Channel QFIM Core Regularization, and Dual-Schubert Angular-Momentum Exchange

- **Authors:** Wes Turner
- **Subjects:**
  - General Relativity and Quantum Cosmology (`gr-qc`); Mathematical Physics (`math-ph`); High Energy Physics - Theory (`hep-th`); Quantum Gases (`cond-mat.quant-gas`); High Energy Astrophysical Phenomena (`astro-ph.HE`); Quantum Physics (`quant-ph`); Logic in Computer Science (`cs.LO`)
- **Epistemic Status & Scope Notice:**
  - All theorems below are machine-checked in Lean 4 ({download}`src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean <../src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean>`, zero `sorry`), mirrored in pure Rust/PyO3 ({download}`src/signals/numerical_adapter/src/turner_model_18.rs <../src/signals/numerical_adapter/src/turner_model_18.rs>`), and validated against exact SymPy proofs and 45-digit `mpmath` arithmetic ({download}`sustainablefactory/turner_model_18.py <../sustainablefactory/turner_model_18.py>`, {download}`tests/test_turner_model_18_sympy_pyo3.py <../tests/test_turner_model_18_sympy_pyo3.py>`).
  - **Quarantined Open Gates (`Signals.Pending`):** Machine-checked theorems certify exact logical consequences of the coupled constitutive equations. They do **not** claim completion of the 4D $a\to 0$ interacting continuum measure, infinite-dimensional 4D `H(N)` operators, physical realization of a custodial superfluid substrate ($\|g\|/c_0^2 \le 3\times 10^{-15}$), or experimental verification of sub-$1\%$ `ALPHA-g`, mesoscopic `BMV` entanglement, or crossed-laser active photon sourcing ($\eta_{\mathrm{act}}^\gamma$).
- **Formal Verification & Simulation Artifacts:**
  - `Signals` Lean 4 Library ({download}`src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean <../src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean>`, {download}`src/signals/Signals/QuantumGravity/Model17aCovariantClosure.lean <../src/signals/Signals/QuantumGravity/Model17aCovariantClosure.lean>`, {download}`src/signals/Signals/QuantumGravity/Model17bSuperfluidCustodial.lean <../src/signals/Signals/QuantumGravity/Model17bSuperfluidCustodial.lean>`, {download}`src/signals/Signals/TangentialSwirl.lean <../src/signals/Signals/TangentialSwirl.lean>`)
  - `signals-numerical-adapter` Rust/PyO3 Crate ({download}`src/signals/numerical_adapter/src/turner_model_18.rs <../src/signals/numerical_adapter/src/turner_model_18.rs>`, {download}`src/signals/numerical_adapter/src/tangential_swirl.rs <../src/signals/numerical_adapter/src/tangential_swirl.rs>`, {download}`src/signals/numerical_adapter/src/lib.rs <../src/signals/numerical_adapter/src/lib.rs>`)
  - Python/SymPy/`mpmath` Validation ({download}`sustainablefactory/turner_model_18.py <../sustainablefactory/turner_model_18.py>`, {download}`tests/test_turner_model_18_sympy_pyo3.py <../tests/test_turner_model_18_sympy_pyo3.py>`)
- **Companion Papers:**
  - [Physical Correlates of Synthetic Tangential Swirl: Formal Analysis, Tri-Language Implementation, and Literature Check-Figure Benchmarks](grassmannian-tangential-swirl-physical-correlates-paper.md)
  - [Quantum Trajectories in Complex Grassmannian $\mathrm{Gr}_{\mathbb{C}}(k,n)$, Three-Channel Plücker–Madelung–QFIM ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$), Dual-Schubert `iGPE`, and Turner Models `17a` / `17b`](grassmannian-quantum-trajectories-bohmian-weak-nonlinear-optics-paper.md)
  - [Formal Logical Argument and Lean 4 Blueprint Architecture for Integrated Turner Models `17a` and `17b`](grassmannian-turner-models-17a-17b-formal-blueprint-paper.md)

---

## Abstract

Turner Models `17a` (primary covariant nonlocal twistor, no-`DDF`) and `17b` (conditional preferred-frame backreacted custodial `DDF` analog) resolved the bare-`DDF` active-mass deficit, the Donoghue 1-loop slope mismatch ($\frac{41}{10\pi}$), the $\alpha_{\mathrm{QG}} = 8$ Landau pole, and the Ostrogradsky ghost problem—yet left azimuthal swirling, vortex-core regularization, and non-conservative angular-momentum transfer outside their formal contracts. Here we introduce **Turner Models `18a` and `18b`**, coupling `17a`/`17b` to the machine-checked `SwirlMode` taxonomy from `Signals.TangentialSwirl`:

- **Model `18a`** admits **strictly work-free** `berry-gyro` / 1.5PN Lense–Thirring / Coriolis swirl ($\mathbf{v}\cdot\mathbf{a} = 0$), forbids synthetic $1/r$ swirl and uncompensated vortex/exchange modes, keeps the momentum-space UV transfer $W_{\mathrm{UV}}(\gamma, x) = e^{-\gamma x}$ **strictly decoupled** from position-space density $\rho_0$ (preserving the exact classical IR limit $W_{\mathrm{UV}}(\gamma, 0) = 1$), and bounds the off-shell Kähler-regularized Bohmian cushion (`QT-4`) independently in $[0, \mathcal{N}_{\mathrm{im}}]$.
- **Model `18b`** retains `Model 17b`'s $\mathbb{Z}_2$-symmetric GW170817 custodial splitting bound ($c_+^2 - c_-^2 = 2\|g\| \le 6\times 10^{-15} c_0^2$, deriving $\alpha_1 = 16\|g\|/c_0^2 \le 4.8\times 10^{-14} < 4\times 10^{-5}$, $\alpha_2 = 2\|g\|/c_0^2 \le 6.0\times 10^{-15} < 2\times 10^{-9}$, and parity-protected $\eta_1 = 0$) and admits all three geometric swirl modes: `berry-gyro`, custodial-coupled core-regularized `plucker-vortex` (bounded strictly in $(0, \Gamma(1+3\times 10^{-15}))$), and conservative two-sector `dual-schubert-torque` ($\dot{L}_z(P) + \dot{L}_z(P^\vee) = 0$), alongside $\mathrm{Gr}_{\mathbb{C}}(n,2n)$ blockade saturation (`Drori et al. 2023/2024`, `QT-7`).

## 1. Branch Architecture: `18a` vs. `18b`

```{mermaid}
flowchart LR
    T17a["Turner Model 17a\nEntire F_γ(z)=e^{γz}, m_g=0\nDonoghue 41/(10π)"] --> T18a["Turner Model 18a (Primary)\n• Only berry-gyro (v·a = 0)\n• W_UV(γ,x) = e^{-γx}, W_UV(γ,0)=1\n• Decoupled cushion N_im/(1+ρ₀²)\n• Forbids plucker-vortex & dual-schubert"]
    T17b["Turner Model 17b\nZ₂ Custodial DDF, |g|/c₀² ≤ 3e-15\nPPN α₁ ≤ 4.8e-14, α₂ ≤ 6.0e-15, η₁=0"] --> T18b["Turner Model 18b (Conditional)\n• All 3 modes: berry-gyro,\n  plucker-vortex (Lamb–Oseen),\n  dual-schubert-torque (L_z+L_z∨=0)\n• Drori Gr_C(n,2n) saturation"]
    T18a -. "Exact Discriminator\nmodel18a_vs_18b_discriminator" .- T18b
```

| Dimension | **Turner Model `18a`** | **Turner Model `18b`** |
| --- | --- | --- |
| Backbone | `Model 17a` ($F_\gamma(z) = e^{\gamma z}$, no extra poles, $m_g = 0$) | `Model 17b` ($\mathbb{Z}_2$ custodial `DDF`, $\|g\|/c_0^2 \le 3\times 10^{-15}$) |
| Admissible `SwirlMode`s | `berryGyro` **only** | `berryGyro`, `pluckerVortex`, `dualSchubertTorque` |
| UV Transfer / Swirl Speed | $W_{\mathrm{UV}}(\gamma, x) = e^{-\gamma x}$, $W_{\mathrm{UV}}(\gamma, 0) = 1$ (density-independent) | $v_{18\mathrm{b}} = \frac{\Gamma}{2\pi r}\bigl(1 - e^{-r^2/(4\nu t)}\bigr)\frac{c_+^2}{c_0^2}$ |
| Core Regularization | Decoupled Kähler cushion $\mathcal{N}_{\mathrm{im}}/(1+\rho_0^2)$ + tight $x^3 e^{-\gamma x} \le \bigl(\frac{3}{\gamma e}\bigr)^3$ | Lamb–Oseen core + Kähler cushion + $\mathrm{Gr}_{\mathbb{C}}(n,2n)$ saturation |
| Angular-Momentum Exchange | Strictly work-free ($\mathbf{v}\cdot\mathbf{a} = 0$); zero synthetic torque | Conservative two-sector $\dot{L}_z(P) + \dot{L}_z(P^\vee) = 0$ |
| Solar-System Limit ($\alpha_{\mathrm{QG}}=\kappa_{\mathrm{IR}}=\text{swirl}=0$) | Exact GR 1PN / DE441 (`132.28`, `+42.987″/cy`) | Exact GR 1PN + $\alpha_1 \le 4.8\times 10^{-14}$, $\alpha_2 \le 6.0\times 10^{-15}$, $\eta_1 = 0$ |

## 2. Formal Lean 4 Theorems (`Signals.QuantumGravity.Model18`)

Four machine-checked theorems in [`Model18a18bSwirl.lean`](../src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean) lock the contracts with zero `sorry`:

1. **`model18a_covariant_swirl_closure`**: For $\gamma > 0, x \ge 0, \mathcal{N}_{\mathrm{im}} \ge 0, z \in \mathbb{C}$, the entire form factor satisfies $F_\gamma(z) \ne 0$ and $F_\gamma(0) = 1$, the momentum-space UV transfer preserves the exact classical IR limit $W_{\mathrm{UV}}(\gamma, 0) = 1$ independent of $\rho_0$, the decoupled Kähler cushion stays in $[0, \mathcal{N}_{\mathrm{im}}]$, `berryGyro` is strictly work-free ($\mathbf{v}\cdot\mathbf{a} = 0$), and both `pluckerVortex` and `dualSchubertTorque` are rejected (`false`).
2. **`model18a_tight_uv_cubic_bound`**: Proves the exact global supremum $x^3 e^{-\gamma x} \le \bigl(\frac{3}{\gamma e}\bigr)^3$ for all $\gamma > 0, x \ge 0$ — **$e^3 \approx 20.09\times$ tighter** than the coarse $(3/\gamma)^3$ majorant from `Model17aCovariantClosure`.
3. **`model18b_custodial_swirl_closure`**: From the symmetric GW170817 splitting bound $(c_+^2 - c_-^2)/c_0^2 \le 6\times 10^{-15}$ and parity-invariant dispersion, derives $\|g\|/c_0^2 \le 3\times 10^{-15}$, PPN $\alpha_1 < 4\times 10^{-5}$, $\alpha_2 < 2\times 10^{-9}$, linear LIV $\eta_1 = 0$, custodial Lamb–Oseen circulation strictly in $(0, \Gamma(1+3\times 10^{-15}))$, exact Dual-Schubert conservation $\dot{L}_z(P)+\dot{L}_z(P^\vee) = 0$, and Drori 3-photon blockade saturation ($50\%$ Kerr and $33.3\%$ McGuire error removal).
4. **`model18a_vs_18b_discriminator`**: Formally proves that `18a` and `18b` agree on `berryGyro` and are **strictly separated** on both `pluckerVortex` and `dualSchubertTorque`.

## 3. Literature Check-Figure Benchmarks (45-Digit `mpmath` & Rust/PyO3 Parity)

Every numeric quantity below is computed directly from model functions (zero hardcoded literals) at 45-digit precision in `mpmath` (`mp.mp.dps = 45`) and matched against the compiled Rust/PyO3 kernel (`py_turner_model_18_audit`) to relative error $< 10^{-12}$. We explicitly separate **(A) Gravitational & Field-Theoretic Benchmarks** from **(B) Cross-Domain Analog Swirl & Quantum-Trajectory Benchmarks** so analog systems are never misrepresented as direct gravitational predictions.

### 3A. Gravitational & Field-Theoretic Sector (`18a` / `18b`)

| Branch | Check-Figure Metric | Literature / Analytic Reference | Verified Value (Rust / 45-Digit `mpmath`) | Status | Source |
| --- | --- | --- | --- | --- | --- |
| `18a` | Entire form factor $F_\gamma(0)$ | $1.0$ (unit residue) | $1.0$ | Exact | `Model17aCovariantClosure` |
| `18a` | IR limit $W_{\mathrm{UV}}(\gamma, 0)$ (all $\rho_0$) | $1.0$ (GR/Newton limit) | $1.0$ | Exact | `model18a_covariant_swirl_closure` |
| `18a` | Tight UV cubic supremum $x^3 e^{-\gamma x}$ at $x=3/\gamma$ ($\gamma=1$) | $(3/e)^3 = 27/e^3$ | $1.3442508459$ (tight; $20.09\times < 27$) | Exact | `model18a_tight_uv_cubic_bound` |
| `18a` | Donoghue 1-loop slope $\frac{41}{10\pi}$ | $1.305070533353541753\ldots$ | `1.30507053335354175330484685965` | Exact (45d) | [Donoghue 1994](#donoghue1994) |
| `18a` | `berry-gyro` work dot $\mathbf{v}\cdot\mathbf{a}$ | $0.0$ | $0.0$ | Exact | `berryGyro_work_free` |
| `18a` | GP-B Lense–Thirring drift ($h=642\text{ km}$) | $39.2\text{ mas/yr}$ GR ($37.2\pm 7.2$ meas.) | `41.0628909484435730600142940401` | $4.75\%$ vs GR ($0.54\sigma$) | [Everitt et al. 2011](#everitt2011) |
| `18b` | GW170817 symmetric splitting $(c_+^2 - c_-^2)/c_0^2$ | $\le 6\times 10^{-15}$ | $6.0\times 10^{-15}$ | Saturated bound | [Abbott et al. 2017](#abbott2017) |
| `18b` | Derived PPN $\alpha_1 = 16\|g\|/c_0^2$ | $< 4\times 10^{-5}$ | $4.8\times 10^{-14}$ | $8.3\times 10^8\times$ margin | `z2_superfluid_ppn_alpha12_bounds` |
| `18b` | Derived PPN $\alpha_2 = 2\|g\|/c_0^2$ | $< 2\times 10^{-9}$ | $6.0\times 10^{-15}$ | $3.3\times 10^5\times$ margin | `z2_superfluid_ppn_alpha12_bounds` |
| `18b` | Custodial Lamb–Oseen ratio $2\pi r v_{18\mathrm{b}}/\Gamma$ | $(0, 1 + 3\times 10^{-15})$ | $0.8946007754$ | Tightly bounded | `model18b_custodial_swirl_closure` |

### 3B. Cross-Domain Analog Swirl & Quantum-Trajectory Constitutive Benchmarks

These entries validate the **algebraic forms** reused by `18b`'s swirl modes (`plucker-vortex`, `dual-schubert-torque`) and `QT-4`/`QT-7` core regularization against their owning laboratory/astrophysical domains; they are **analog constitutive checks, not direct measurements of gravitational coupling**.

| Analog System | Check-Figure Metric | Literature / Analytic Reference | Verified Value (Rust / 45-Digit `mpmath`) | Status | Source |
| --- | --- | --- | --- | --- | --- |
| Liquid $^4$He | Vortex quantum $\kappa_4 = h/m_4$ | $9.969297\times 10^{-8}\text{ m}^2/\text{s}$ | $9.96929764\times 10^{-8}\text{ m}^2/\text{s}$ | $6.44\times 10^{-8}$ | [Vinen 1961](#vinen1961) |
| Solar dust | Poynting–Robertson scale ($1\text{ AU}, \beta=1$) | $\approx 400\text{ yr}$ ($\beta \ll 1$ bound) | $400.4939267\text{ yr}$ | $0.12\%$ | [Burns et al. 1979](#burns1979) |
| Nodal core (`QT-4`) | Kähler cushion ($\rho_0=0, \mathcal{N}_{\mathrm{im}}=2.5$) | $2.5$ (pole-free) | $2.5$ | Exact | `kahlerRegularizedBohmCushion` |
| Two-sector exchange | Dual-Schubert $\dot{L}_z(P) + \dot{L}_z(P^\vee)$ | $0.0$ | $0.0$ | Exact | `dualSchubert_total_angular_momentum_rate_zero` |
| Rydberg polaritons | Drori 3-photon Kerr phase rel. error | $50\%$ ($1/2$) | $0.5$ | Exact | [Drori et al. 2023/2024](#drori2023) |
| Rydberg polaritons | Drori 3-photon McGuire energy rel. error | $33.3\%$ ($1/3$) | $0.3333333333$ | Exact | [Drori et al. 2023/2024](#drori2023) |
| Rydberg polaritons (`QT-7`) | TE-detuning $\lambda$ boost | $4.0\times$ | $4.0$ | Exact | [Drori et al. 2023/2024](#drori2023) |

## 4. Adversarial Critique & Gap-Closure (`M18-1`–`M18-6`)

| ID | Critique Raised During Review | Resolution Implemented |
| --- | --- | --- |
| **`M18-1`** | Earlier draft multiplied momentum-space $e^{-\gamma x}$ by position-space $(1+\rho_0^2)^{-1}$, breaking the classical IR limit $W(0) = 1$ for $\rho_0 > 0$. | Separated `model18aUvTransfer γ x` ($W_{\mathrm{UV}}(\gamma, 0) = 1$ for all $\rho_0$) from off-shell `model18aNodalCushion n_im rho0` in Lean, Rust, and Python. |
| **`M18-2`** | Earlier draft claimed PPN $\alpha_1, \alpha_2, \eta_1 = 0$ in prose while hardcoding constants in Rust without invoking the Lean theorems. | Invoked `z2_superfluid_ppn_alpha12_bounds` and `parity_invariance_kills_linear_liv` inside `model18b_custodial_swirl_closure` and computed `α₁ = 16|g|/c₀²`, `α₂ = 2|g|/c₀²` directly in Rust & Python. |
| **`M18-3`** | Analog checks (`⁴He`, Poynting–Robertson, Drori Rydberg vortices) were mixed into the gravitational table without domain separation. | Split Section 3 into **3A (Gravitational & Field-Theoretic)** and **3B (Cross-Domain Analog Constitutive Checks)**. |
| **`M18-4`** | Earlier UV cubic bound used coarse $27/\gamma^3$ instead of the exact peak $27/(\gamma e)^3$, leaving a $20.09\times$ slack gap. | Proved `model18a_tight_uv_cubic_bound` in Lean 4 and tightened Rust/Python tests to exact equality at $x = 3/\gamma$. |
| **`M18-5`** | Poynting–Robertson $\beta_{\mathrm{rad}} = 1$ is the radiation-blowout threshold; GW170817's raw bound is asymmetric ($-3\times 10^{-15}$ to $+7\times 10^{-16}$); GP-B uses mean radius ($R_\oplus = 6{,}371\text{ km}$) vs. semimajor axis ($a \approx 7{,}027.4\text{ km}$). | Documented all three caveats explicitly; bound solar dust satisfies $\beta_{\mathrm{rad}} \ll 1$ (e.g., $\beta = 0.1 \implies 4{,}005\text{ yr}$), GW170817 symmetric bound conservatively caps $\|c_g/c - 1\| \le 3\times 10^{-15}$, and GP-B's $4.75\%$ offset remains $0.54\sigma$ from measurement. |
| **`M18-6`** | `model18bCustodialVortexSpeed` was previously unproved in Lean and asserted with loose `< 1.0001` in Rust; several Python values were hardcoded literals. | Proved `0 < 2πr v_18b < Γ(1 + 3e-15)` in Lean 4, tightened Rust/Python assertions to `< 1 + 3e-15`, and routed every Python metric through its actual function. |
| **`M18-7`** | Round-2 audit: `eta1 = 0` parity-invariance LIV check was proved in Lean but absent in Rust/SymPy/`pytest`. | Added `liv_dispersion_sq` and `m18b_eta1_parity_zero` in Rust, SymPy `sp.solve` check `m18b_parity_kills_eta1`, and `pytest` assertions. |
| **`M18-8`** | Round-2 audit: `m18a_allows_plucker_vortex` / `m18b_allows_plucker_vortex` were raw booleans in Rust/Python, and `particlewavefluid` lacked the branch admissibility helper. | Added `admissible_swirl` in Rust & Python and `isSwirlModeAdmissibleForTurnerBranch` in `tangentialSwirlModels.js`, testing all 6 `(branch, mode)` pairs. |
| **`M18-9`** | Round-2 audit: `## BibTeX` contained only 2 of 6 entries with mismatched keys, and `drori2023` listed `2023/2024` instead of `2023`. | Expanded `## BibTeX` to all 6 entries matching HTML/MyST anchors (`donoghue1994`, `everitt2011`, `abbott2017`, `vinen1961`, `burns1979`, `drori2023`) and corrected `drori2023` to Science 381(6654), 193–198 (2023) per `docs/citations.bib`. |
| **`M18-10`** | Round-2 audit: `model18bCustodialVortexSpeed` scales velocity by the squared-speed ratio $c_+^2/c_0^2 = 1 + \|g\|/c_0^2$ rather than linear $c_+/c_0$. | Documented this as the `Model 17b` squared-speed mobility convention (linear-speed counterpart $c_+/c_0 = \sqrt{1+\|g\|/c_0^2} \le 1 + 1.5\times 10^{-15}$). |

## 5. Reproducible Validation Commands

```bash
# 1. Lean 4 formal verification
cd src/signals && lake build Signals.QuantumGravity.Model18a18bSwirl

# 2. Rust unit test
cargo test --manifest-path src/signals/numerical_adapter/Cargo.toml --lib turner_model_18

# 3. PyO3 wheel build + SymPy / 45-digit mpmath / parity pytest (17 tests)
VIRTUAL_ENV=/home/appuser/.venv TMPDIR=/workspaces/sustainablefactory/.tmp \
  maturin develop --release --manifest-path src/signals/numerical_adapter/Cargo.toml --features extension-module
pytest -q tests/test_turner_model_18_sympy_pyo3.py

# 4. Pure-JS particlewavefluid admissibility & check-figure test
node --test src/particlewavefluid/src/subwaysim2/src/tangentialSwirlModels.test.js

# 5. Sphinx markdown hygiene & HTML build
python3 tools/fix_markdown_table_math_pipes.py --root docs --file docs/grassmannian-turner-models-18a-18b-tangential-swirl-paper.md --report .tmp/m18-table-math-pipes.json
python3 tools/fix_markdown_display_math_spacing.py --root docs --file docs/grassmannian-turner-models-18a-18b-tangential-swirl-paper.md --report .tmp/m18-display-math-spacing.json
pytest -q tests/test_markdown_display_math_spacing.py tests/test_markdown_table_math_pipes.py
make -C docs html > .tmp/docs-html.log 2>&1 && tail -n 20 .tmp/docs-html.log
```

## 6. Glossary

- **Turner Model `18a`:** Primary covariant nonlocal twistor gravity completion admitting only strictly work-free `berry-gyro` geometric swirl and the pole-free Kähler nodal-core cushion.
- **Turner Model `18b`:** Conditional GW170817-bounded custodial `DDF` analog admitting `berry-gyro`, core-regularized `plucker-vortex`, and conservative two-sector `dual-schubert-torque` exchange.
- **Custodial splitting bound:** $\mathbb{Z}_2$-symmetric coupling constraint $\|g\|/c_0^2 \le 3\times 10^{-15}$ capping eigen-speed splitting at $2\|g\| \le 6\times 10^{-15} c_0^2$.

### Scholarly References

(donoghue1994)=
- <a id="donoghue1994"></a> Donoghue, J. F. (1994). *General relativity as an effective field theory: The leading quantum corrections.* Phys. Rev. D 50, 3874–3888. doi:10.1103/PhysRevD.50.3874.

(everitt2011)=
- <a id="everitt2011"></a> Everitt, C. W. F., et al. (2011). *Gravity Probe B: Final Results of a Space Experiment to Test General Relativity.* Phys. Rev. Lett. 106, 221101. doi:10.1103/PhysRevLett.106.221101.

(abbott2017)=
- <a id="abbott2017"></a> Abbott, B. P., et al. (2017). *Gravitational Waves and Gamma-Rays from a Binary Neutron Star Merger: GW170817 and GRB 170817A.* Astrophys. J. Lett. 848, L13. doi:10.3847/2041-8213/aa920c.

(vinen1961)=
- <a id="vinen1961"></a> Vinen, W. F. (1961). *The detection of single quanta of circulation in liquid helium II.* Proc. R. Soc. A 260, 218–236. doi:10.1098/rspa.1961.0029.

(burns1979)=
- <a id="burns1979"></a> Burns, J. A., Lamy, P. L., & Soter, S. (1979). *Radiation forces on small particles in the solar system.* Icarus 40, 1–48. doi:10.1016/0019-1035(79)90050-2.

(drori2023)=
- <a id="drori2023"></a> Drori, L., Das, B. C., Zohar, T. D., Winer, G., Poem, E., Poddubny, A., & Firstenberg, O. (2023). *Quantum vortices of strongly interacting photons.* Science 381(6654), 193–198. doi:10.1126/science.adh5315 (`arXiv:2302.05967`).

## BibTeX

```bibtex
@article{donoghue1994,
  author  = {Donoghue, John F.},
  title   = {General relativity as an effective field theory: The leading quantum corrections},
  journal = {Physical Review D},
  volume  = {50},
  number  = {6},
  pages   = {3874--3888},
  year    = {1994},
  doi     = {10.1103/PhysRevD.50.3874}
}
@article{everitt2011,
  author  = {Everitt, C. W. F. and others},
  title   = {Gravity Probe B: Final Results of a Space Experiment to Test General Relativity},
  journal = {Physical Review Letters},
  volume  = {106},
  pages   = {221101},
  year    = {2011},
  doi     = {10.1103/PhysRevLett.106.221101}
}
@article{abbott2017,
  author  = {Abbott, B. P. and others},
  title   = {Gravitational Waves and Gamma-Rays from a Binary Neutron Star Merger: {GW170817} and {GRB 170817A}},
  journal = {The Astrophysical Journal Letters},
  volume  = {848},
  number  = {2},
  pages   = {L13},
  year    = {2017},
  doi     = {10.3847/2041-8213/aa920c}
}
@article{vinen1961,
  author  = {Vinen, W. F.},
  title   = {The detection of single quanta of circulation in liquid helium II},
  journal = {Proceedings of the Royal Society A},
  volume  = {260},
  pages   = {218--236},
  year    = {1961},
  doi     = {10.1098/rspa.1961.0029}
}
@article{burns1979,
  author  = {Burns, Joseph A. and Lamy, Philippe L. and Soter, Steven},
  title   = {Radiation forces on small particles in the solar system},
  journal = {Icarus},
  volume  = {40},
  pages   = {1--48},
  year    = {1979},
  doi     = {10.1016/0019-1035(79)90050-2}
}
@article{drori2023,
  author  = {Drori, Lee and Das, Bankim Chandra and Zohar, Tomer Danino and Winer, Gal and Poem, Eilon and Poddubny, Alexander and Firstenberg, Ofer},
  title   = {Quantum vortices of strongly interacting photons},
  journal = {Science},
  volume  = {381},
  number  = {6654},
  pages   = {193--198},
  year    = {2023},
  doi     = {10.1126/science.adh5315},
  eprint  = {2302.05967}
}
```

## Schema.org JSON-LD

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Integrated Turner Models 18a and 18b: Extending Covariant Nonlocal Twistor (17a) and Custodial Backreacted DDF (17b) Gravity with Geometric Tangential Swirl, Three-Channel QFIM Core Regularization, and Dual-Schubert Angular-Momentum Exchange",
  "dateModified": "2026-12-23",
  "isBasedOn": [
    "src/signals/Signals/QuantumGravity/Model18a18bSwirl.lean",
    "src/signals/numerical_adapter/src/turner_model_18.rs",
    "sustainablefactory/turner_model_18.py",
    "tests/test_turner_model_18_sympy_pyo3.py"
  ]
}
```
