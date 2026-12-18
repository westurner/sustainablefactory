---
title: "Formal Logical Argument and Lean 4 Blueprint Architecture for Integrated Turner Models 17a (Covariant Nonlocal Twistor) and 17b (Custodial Preferred-Frame DDF Analog)"
description: "A MyST Markdown mathematical physics and formal-verification paper presenting the complete LaTeX formulation (with labeled dollar-math equations) and deductive Lean 4 blueprint argument for Turner Models 17a and 17b, cross-referenced 1-to-1 to LeanArchitect @[blueprint] nodes across Signals.QuantumGravitySufficiency, Signals.QuantumGravity.*, and Signals.Pending."
---

(grassmannian-turner-models-17a-17b-formal-blueprint-paper)=
# Formal Logical Argument and Lean 4 Blueprint Architecture for Integrated Turner Models `17a` & `17b`

- **Authors:** Wes Turner
- **Subjects:**
  - General Relativity and Quantum Cosmology (`gr-qc`); High Energy Physics - Theory (`hep-th`); Mathematical Physics (`math-ph`); Logic in Computer Science (`cs.LO`)
- **Epistemic Status & Scope Declaration:**
  - **Machine-Checked Formal Argument (`Lean 4` + `LeanArchitect` Blueprint):** Every algebraic, analytic, operator-theoretic, and decision-procedure step of the **Turner Model `17a`** (covariant, background-independent, no-DDF) and **Turner Model `17b`** (preferred-frame `DDF` superfluid analog) logical argument is proved with zero `sorry` axioms across seven modules wired directly into `src/signals/blueprint/src/content.tex`:
    - {download}`Signals.QuantumGravitySufficiency <../src/signals/Signals/QuantumGravitySufficiency.lean>`
    - {download}`Signals.QuantumGravity.TwistorAnomalySplit <../src/signals/Signals/QuantumGravity/TwistorAnomalySplit.lean>`
    - {download}`Signals.QuantumGravity.Model17aCovariantClosure <../src/signals/Signals/QuantumGravity/Model17aCovariantClosure.lean>`
    - {download}`Signals.QuantumGravity.Model17aBrstUnitarity <../src/signals/Signals/QuantumGravity/Model17aBrstUnitarity.lean>`
    - {download}`Signals.QuantumGravity.ContinuumDiracClosure <../src/signals/Signals/QuantumGravity/ContinuumDiracClosure.lean>`
    - {download}`Signals.QuantumGravity.Model17bCustodialSuppression <../src/signals/Signals/QuantumGravity/Model17bCustodialSuppression.lean>`
    - {download}`Signals.QuantumGravity.Model17bSuperfluidCustodial <../src/signals/Signals/QuantumGravity/Model17bSuperfluidCustodial.lean>`
  - **Epistemic Quarantine (`Signals.Pending`):** Machine-checked theorems prove exact logical consequences of their stated hypotheses; they do **not** claim physical realization. Remaining open non-perturbative 4D continuum measure ($a \to 0$, $U_4^{\mathrm{cont}} \ne 0$), infinite-dimensional 4D quantum $H(N)$ operator construction, physical `Model 17b` superfluid substrate realization ($\|g\|/c_0^2 \le 3\times 10^{-15}$), dynamical 4D twistor derivation of $d_{\mathrm{Pl}}$, and the three unmeasured laboratory gates (sub-$1\%$ `ALPHA-g`, mesoscopic `BMV` entanglement, and crossed-laser active photon sourcing $\eta_{\mathrm{act}}^\gamma$) remain explicitly isolated in {download}`src/signals/Signals/Pending.lean <../src/signals/Signals/Pending.lean>` (`QuantumGravitySufficiencyPendingBoundary`, `Model17PromotionCertificateBundle`, and `Model17bCollinsCustodialGate`).
- **Companion Documentation & Blueprint References:**
  - [Lean Blueprint & `LeanArchitect` Docstring Syntax Reference](syntax-lean-blueprint.md)
  - [How-To Guide: Lean 4 Blueprint Annotations (`@[blueprint]`) vs. Docstrings in `Signals`](howto-blueprint-annotations.md)
  - [Signals Lean Blueprint Overview](signals-blueprint.md)
  - [Integrated Turner Models `16a` & `16b` (Celestial IR Regularization)](grassmannian-celestial-ir-regularization-turner-models-16ab-paper.md)
  - [Quantum Gravity Sufficiency Audit Across Models `1`–`16b` & Engineering Plan (`QG-ENG-1`–`QG-ENG-13`)](grassmannian-quantum-gravity-sufficiency-turner-models-paper.md)

---

## Abstract

In our companion sufficiency audit of 21 gravity models (`1`–`16b`), we proved that **zero (`0/21`)** currently tabled models satisfy all ten Legacy Quantum Gravity criteria (`QGC-A01`–`QGC-A07` & `QGC-B01`–`QGC-B03`): Turner Models `15a/b` and `16a/b` miss Donoghue's universal 1-loop coefficient $\frac{41}{10\pi}$ by a factor of $10.44\times$, hit a Landau-like pole at $\alpha_{\mathrm{QG}} = 8$, leave the 2-loop Goroff–Sagnotti counterterm $209/2880$ uncanceled, and—on the `DDF` branch ($\eta_{\mathrm{act}}^\gamma = 0$)—violate active gravitational mass conservation across $e^- e^+ \to 2\gamma$.

This paper presents **Turner Models `17a` and `17b`** as a single, self-contained **formal logical argument** mirrored 1-to-1 in our `LeanArchitect` blueprint graph. Starting from a shared pole-free, Donoghue-matched gravitational transfer factor $\mathcal{G}_{17}$, the argument bifurcates cleanly at `TwistorAnomalySplit`:

1. **Branch `17a` (Covariant, Background-Independent, No-DDF):** Opposite-chirality Sato Grassmannian pairing $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$ cancels the chiral Schwinger 2-cocycle and off-shell Dirac anomaly ($\beta_{\mathrm{tot}} = 1$); an entire nonlocal exponential form factor $F_\gamma(z) = \exp(\gamma z)$ eliminates Ostrogradsky ghost poles while damping the 2-loop Goroff–Sagnotti $C^3$ integrand as $x^3 e^{-\gamma x} \le (3/\gamma)^3$; Kugo–Ojima Krein-BRST cohomology and multi-channel $S$-matrix optical unitarity ($2\operatorname{Im} T_{\alpha\alpha} = \sum_\beta |T_{\beta\alpha}|^2 \ge 0$) guarantee positive-definite physical norms; and cylindrical holonomy–flux Weyl algebra plus dense-domain regulator removal ($\varepsilon \to 0^+$) close the continuum smeared Dirac algebra. Upon discharge of `Model17PromotionCertificateBundle`, promoted Model `17a` achieves **`10/10` Legacy, `5/5` Group C, and `4/4` Group D**.
2. **Branch `17b` (Preferred-Frame `DDF` Superfluid Analog):** Restoring active gravitational mass conservation ($\beta_{\mathrm{br}} = 1$) triggers the Collins et al. (2004) radiative percolation obstruction ($\alpha/\pi > 10^{11} \times 3\times 10^{-15}$), which we bound sharply from both above and below across softly broken SUSY ($r \le 10^{-6}$), 1- and 2-loop emergent-Lorentz RG running ($\gamma_1 + \gamma_2 \ge 0.55$ vs. weak-QED no-go $\gamma_1 + \gamma_2 \le 2.4\times 10^{-3}$), and two-component $(\varphi, \phi)$ superfluid microphysics ($c_+^2 - c_-^2 \ge \max(|c_1^2 - c_2^2|, 2|g|)$, spatial parity $\eta_1 = 0$, PPN $\alpha_1, \alpha_2$, and the GW170817 no-go obstruction). Even when `Model17bCollinsCustodialGate` is discharged, Model `17b` reaches **`7/7` Group A and `9/10` Legacy**, keeping `QGC-B01 = false` (`isSufficient = false`) because preferred-frame hydrodynamics is emergent rather than fundamentally diffeomorphism-invariant.

---

## 1. Global Architecture of the Formal Logical Argument

The diagram below mirrors the exact `LeanArchitect` dependency graph compiled from `src/signals/blueprint/src/content.tex`. Every node carries a verified Lean 4 proof term (`\leanok`) with zero `sorry` axioms.

```{mermaid}
flowchart TB
    P0["Premise P0: Insufficiency of Models 1-16b\n• 0/21 sufficient; Donoghue 10.44x gap; alpha_QG = 8 pole\n• thm:signals-qg-sufficiency-and-model17-engineering-master"]
    P1["Premise P1: Shared Model 17 Transfer Factor G_17\n• Pole-free Donoghue-matched F_17(alpha; c_2)\n• def:signals-qg-turner-model17-uv-transfer\n• def:quantumgravitysufficiency-turnermodel17transferfactor"]
    B0["Bifurcation B0: TwistorAnomalySplit\n• SD/ASD cocycle cancellation (17a) vs.\n  Collins alpha/pi > 10^11 x 3e-15 barrier (17b)"]

    A1["17a.1: Ghost-Free Nonlocal UV Form Factor\n• F(z) = exp(gamma z) != 0, F(0) = 1\n• x^3 exp(-gamma x) <= (3/gamma)^3, all-loop summable\n• Model17aCovariantClosure"]
    A2["17a.2: Off-Shell SD/ASD Dirac Closure\n• beta_tot = ((1+a)+(1-a))/2 = 1 => A_Dirac = 0\n• Model17aCovariantClosure"]
    A3["17a.3: Krein-BRST & S-Matrix Optical Unitarity\n• ||psi + Q chi||_eta^2 = ||psi||^2 >= 0\n• 2 Im(T_aa) = sum_b |T_ba|^2 >= 0 vs. Stelle ghost\n• Model17aBrstUnitarity"]
    A4["17a.4: Continuum Dirac, Holonomy-Flux, & eps -> 0+\n• S(N_1,N_2) skew/additive, Jacobi, Weyl shift\n• DenseDomainDiracSystem strong limit\n• ContinuumDiracClosure"]
    A5["17a.5: Promoted Model 17a Verdict\n• 10/10 Legacy, 5/5 Group C, 4/4 Group D\n  (conditional on Model17PromotionCertificateBundle)\n• the:quantumgravitysufficiency-model17-promoted-scorecard-identities"]

    B1["17b.1: Backreacted Active Mass & Collins Barrier\n• beta_br = 1 => Delta M_act = 0\n• eps_cust < 1.3e-12, Lambda_IR/M_P < 1.15e-6\n• TwistorAnomalySplit"]
    B2["17b.2: Macroscopic Custodial Mechanisms\n• SUSY r <= 1e-6; Strong RG gamma >= 0.55\n• Weak QED/2-loop SM NO-GO (> 10^11x violation)\n• Model17bCustodialSuppression"]
    B3["17b.3: Two-Component Superfluid Microphysics\n• c_+^2 - c_-^2 >= max(|c_1^2-c_2^2|, 2|g|) (No-Cancel)\n• Parity => eta_1 = 0; PPN alpha_1, alpha_2; GW170817 No-Go\n• Model17bSuperfluidCustodial"]
    B4["17b.4: Conditional Model 17b Verdict\n• 7/7 Group A, 9/10 Legacy, QGC-B01 = false\n  (isSufficient = false)\n• the:quantumgravitysufficiency-model17-promoted-scorecard-identities"]

    Q0["Epistemic Quarantine (Signals.Pending)\n• 4D a->0 measure, inf-dim H(N), physical 17b substrate,\n  4D twistor d_Pl, & 3 lab gates (ALPHA-g, BMV, eta_act^gamma)"]

    P0 --> P1 --> B0
    B0 --> A1 --> A2 --> A3 --> A4 --> A5
    B0 --> B1 --> B2 --> B3 --> B4
    A5 -.-> Q0
    B4 -.-> Q0
```

---

## 2. Shared Premises (`P0`–`P1`) & The `TwistorAnomalySplit` Bifurcation (`B0`)

### 2.1 Premise `P0`: Quantitative Failures of Turner Models `15a/b` and `16a/b`

In `Signals.QuantumGravitySufficiency` (`thm:signals-qg-sufficiency-and-model17-engineering-master`), three quantitative obstructions prevent Models `15a/b` and `16a/b` from attaining Quantum Gravity sufficiency:

1. **Donoghue 1-Loop Coefficient Mismatch (`10.44x`):** The bare Plancherel–Unruh 1-loop weight $M_1 = \tfrac{1}{8} = 0.125$ falls short of Donoghue's universal 1-loop quantum gravitational potential coefficient by more than an order of magnitude:

$$
c_{\mathrm{1\text{-}loop}}^{\mathrm{QG}} = \frac{41}{10\pi} \approx 1.30507 > 10 \cdot M_1 = \frac{5}{4}
$$ (eq-p0-donoghue-mismatch)

2. **Landau-Like Pole at $\alpha_{\mathrm{QG}} = 8$:** The Model `15`/`16` geometric resummed envelope $\frac{8}{8 - \alpha_{\mathrm{QG}}}$ diverges at $\alpha_{\mathrm{QG}} = 8$ ($E = \sqrt{8}\,M_P$), while the 4D superficial degree of divergence $D_L = 2L + 2$ grows strictly with loop order ($D_2 = 6$, Goroff–Sagnotti counterterm $c_{\mathrm{GS}} = \frac{209}{2880}$).
3. **Active-Mass Deficit on the Unbackreacted `DDF` Branch:** Setting $\eta_{\mathrm{act}}^\gamma = 0$ yields a nonzero active-mass deficit $\Delta M_{\mathrm{act}}(m_e, 0) = 2 m_e > 0$ across $e^- e^+ \to 2\gamma$.

### 2.2 Premise `P1`: Unified Pole-Free, Donoghue-Matched Model `17` Transfer Factor

To repair {eq}`eq-p0-donoghue-mismatch` and eliminate the $\alpha_{\mathrm{QG}} = 8$ pole simultaneously, `Signals.QuantumGravitySufficiency` defines the rational UV-softened transfer factor (`def:signals-qg-turner-model17-uv-transfer`) with stiffness $c_2 > 0$:

$$
\mathcal{F}_{17}(\alpha_{\mathrm{QG}}; c_2) := \frac{1 + \frac{41}{10\pi}\alpha_{\mathrm{QG}}}{1 + c_2\,\alpha_{\mathrm{QG}}^2}
$$ (eq-p1-f17-uv)

which satisfies exact infrared normalization $\mathcal{F}_{17}(0; c_2) = 1$, exact 1-loop Donoghue slope $\mathcal{F}_{17}'(0; c_2) = \frac{41}{10\pi}$, and the global pole-free positivity and upper-bound certificate for all $\alpha_{\mathrm{QG}} \ge 0$ (`thm:signals-qg-sufficiency-and-model17-engineering-master`):

$$
0 < \mathcal{F}_{17}(\alpha_{\mathrm{QG}}; c_2) \le 1 + \frac{41}{20\pi\sqrt{c_2}}, \qquad \alpha_*(c_2) = \frac{\sqrt{1 + c_1^2 / c_2} - 1}{c_1} \quad \left(c_1 = \frac{41}{10\pi}\right)
$$ (eq-p1-f17-bound)

Composing {eq}`eq-p1-f17-uv` with the positive Cayley shadow norm $\mathcal{W}_{\mathrm{grav}}^{\mathrm{Cayley}}(\sigma_{\mathrm{dev}}) = (1 + 4\sigma_{\mathrm{dev}}^2)^{-1}$ and the quadratic-onset IR screening factor $\mathcal{S}_{\mathrm{IR}}(\kappa_{\mathrm{IR}}) = (1 + \kappa_{\mathrm{IR}}) e^{-\kappa_{\mathrm{IR}}}$ yields the full Model `17` gravitational transfer factor (`def:quantumgravitysufficiency-turnermodel17transferfactor`):

$$
\mathcal{G}_{17}(\sigma_{\mathrm{dev}}, \alpha_{\mathrm{QG}}, c_2, \kappa_{\mathrm{IR}}) := \frac{1}{1 + 4\sigma_{\mathrm{dev}}^2} \cdot \frac{1 + \frac{41}{10\pi}\alpha_{\mathrm{QG}}}{1 + c_2\,\alpha_{\mathrm{QG}}^2} \cdot (1 + \kappa_{\mathrm{IR}})\,e^{-\kappa_{\mathrm{IR}}} > 0
$$ (eq-p1-g17-full)

All shared weak-field and strong-field observables inherit {eq}`eq-p1-g17-full` (`def:quantumgravitysufficiency-turnermodel17aprecessionrad`, `def:quantumgravitysufficiency-turnermodel17bprecessionrad`, `def:quantumgravitysufficiency-turnermodel17agwluminosity`, `def:quantumgravitysufficiency-turnermodel17alightdeflection`):

$$
\Delta\varpi_{17a} = \mathcal{G}_{17}\,\Delta\varpi_{\mathrm{GR}} + \delta_{\mathrm{jos}}, \qquad P_{\mathrm{GW},17a} = \mathcal{G}_{17}\,P_{\mathrm{GW,GR}} + \delta_{P,\mathrm{jos}}, \qquad \Delta\theta_{17a} = \mathcal{G}_{17}\,\Delta\theta_{\mathrm{GR}} + \delta_{\theta,\mathrm{jos}}
$$ (eq-p1-observables)

with strictly massless gravitons ($m_g = 0$) on Branch `17a` (preserving LIGO GWTC-3 $m_g < 1.27\times 10^{-23}\text{ eV}/c^2$) and $\kappa_{\mathrm{IR}} = \xi_\phi / a$ on Branch `17b`.

### 2.3 Bifurcation `B0`: Opposite-Chirality SD/ASD Cancellation (`17a`) vs. Collins Percolation (`17b`)

In `Signals.QuantumGravity.TwistorAnomalySplit`, pairing opposite-chirality Sato Grassmannian sectors $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$ defines the paired 2-cocycle (`def:quantumgravity-twistoranomalysplit-pairedsdasdcocycle`):

$$
\omega_{\mathrm{tot}}\bigl((X_1, X_2), (Y_1, Y_2)\bigr) := \omega(X_1, Y_1) - \omega(X_2, Y_2)
$$ (eq-b0-paired-cocycle)

On the concrete Hardy polarization $L^2(S^1) = H_+ \oplus H_-$, each chiral sector carries a nontrivial Schwinger 2-cocycle $\omega(M_{z^{-1}}, M_z) = -1 \ne 0$, yet the diagonal parity-symmetric sector cancels identically (`the:quantumgravity-twistoranomalysplit-sd-asd-cocycle-cancels-on-diagonal`, `the:quantumgravity-twistoranomalysplit-hardy-shift-sd-asd-cocycle-cancels-while-chiral-nonzero`):

$$
\omega(M_{z^{-1}}, M_z) = -1 \ne 0 \quad \wedge \quad \omega_{\mathrm{tot}}\bigl((M_{z^{-1}}, M_{z^{-1}}), (M_z, M_z)\bigr) = 0
$$ (eq-b0-hardy-cancel)

Conversely, choosing a preferred-frame `DDF` superfluid background (`17b`) avoids twistor chirality but encounters the Collins et al. (2004) 1-loop radiative Lorentz-violation percolation shift $\Delta c_{\mathrm{rad}} = \alpha/\pi$ (`def:quantumgravity-twistoranomalysplit-collinspercolationshift`) against the GW170817 speed ceiling $\delta c_{\mathrm{GW170817}} = 3\times 10^{-15}$ (`def:quantumgravity-twistoranomalysplit-gw170817speedbound`), proved in `the:quantumgravity-twistoranomalysplit-unscreened-collins-percolation-violates-gw170817` and `the:quantumgravity-twistoranomalysplit-model17b-custodial-suppression-upper-bound`:

$$
10^{11}\,\delta c_{\mathrm{GW170817}} < \frac{1}{137\pi}, \qquad \varepsilon_{\mathrm{cust}}\,\frac{1}{137\pi} \le 3\times 10^{-15} \implies \varepsilon_{\mathrm{cust}} < 1.3\times 10^{-12}
$$ (eq-b0-collins-barrier)

---

## 3. Formal Logical Argument for Turner Model `17a` (Covariant, Background-Independent, No-DDF)

### 3.1 Step `17a.1`: Ostrogradsky Ghost-Free Nonlocal UV Form Factor

Local higher-derivative polynomial regulators of the Stelle/Witten form suffer from negative-residue Ostrogradsky ghost poles (`the:quantumgravity-model17abrstunitarity-stelle-ghost-negative-residue-vs-graviton`):

$$
\frac{1}{q^2(q^2 - m_{\mathrm{gh}}^2)} = \frac{1}{m_{\mathrm{gh}}^2}\left(\frac{1}{q^2 - m_{\mathrm{gh}}^2} - \frac{1}{q^2}\right)
$$ (eq-17a1-stelle-ghost)

Model `17a` replaces {eq}`eq-17a1-stelle-ghost` with the Tomboulis–Modesto–Biswas entire exponential form factor (`def:quantumgravity-model17acovariantclosure-nonlocalexpformfactor`):

$$
F_\gamma(z) := \exp(\gamma z) \ne 0 \quad (\forall\, z \in \mathbb{C}), \qquad F_\gamma(0) = 1
$$ (eq-17a1-entire-exp)

By `the:quantumgravity-model17acovariantclosure-entire-exp-formfactor-no-extra-poles` and `the:quantumgravity-model17acovariantclosure-entire-exp-formfactor-unit-graviton-residue`, {eq}`eq-17a1-entire-exp` introduces **zero extra finite poles** beyond the massless graviton at $k^2 = 0$ and preserves exact infrared GR / Donoghue EFT at $z = 0$. On the Euclidean momentum axis $x = k_E^2 / M_*^2 \ge 0$ with $w_\gamma(x) = \exp(-\gamma x)$ ($\gamma > 0$), `the:quantumgravity-model17acovariantclosure-entire-exp-formfactor-uv-damping-cubic` and `the:quantumgravity-model17acovariantclosure-allloop-uv-majorant-summable` prove uniform 2-loop Goroff–Sagnotti $C^3$ integrand damping and all-loop geometric majorant summability:

$$
0 < w_\gamma(x) \le 1, \qquad x^3 e^{-\gamma x} \le \left(\frac{3}{\gamma}\right)^3, \qquad \sum_{L=0}^{\infty} C_0 r^L < \infty \quad (0 \le r < 1)
$$ (eq-17a1-uv-damping)

### 3.2 Step `17a.2`: Off-Shell SD/ASD Dirac Hypersurface-Deformation Closure

For the classical Dirac hypersurface-deformation shift vector $S(N_1, N_2) = q^{-1}(N_1 \partial N_2 - N_2 \partial N_1)$ (`def:quantumgravity-model17acovariantclosure-diracshiftfield`), `the:quantumgravity-model17acovariantclosure-diracshiftfield-skew` and `the:quantumgravity-model17acovariantclosure-diracshiftfield-self-zero` verify $S(N_1, N_2) = -S(N_2, N_1)$ and $S(N, N) = 0$. Defining the deformation anomaly $\mathcal{A}_{\mathrm{Dirac}}(\beta_{\mathrm{def}}) := \beta_{\mathrm{def}} - 1$ (`def:quantumgravity-twistoranomalysplit-dirachypersurfaceanomaly`), pairing opposite-chirality self-dual and anti-self-dual twistor sectors (`the:quantumgravity-model17acovariantclosure-sd-asd-paired-dirac-closure-exact`) cancels any chiral deformation $\alpha_{\mathrm{ch}} \in \mathbb{R}$ identically:

$$
\beta_{\mathrm{SD}} = 1 + \alpha_{\mathrm{ch}}, \qquad \beta_{\mathrm{ASD}} = 1 - \alpha_{\mathrm{ch}} \implies \beta_{\mathrm{tot}} = \frac{\beta_{\mathrm{SD}} + \beta_{\mathrm{ASD}}}{2} = 1 \;\wedge\; \mathcal{A}_{\mathrm{Dirac}}(\beta_{\mathrm{tot}}) = 0
$$ (eq-17a2-sd-asd-dirac)

### 3.3 Step `17a.3`: Kugo–Ojima Krein-BRST Cohomology & $S$-Matrix Optical Unitarity

In `Signals.QuantumGravity.Model17aBrstUnitarity`, a nilpotent Krein-symmetric BRST charge $(Q, \eta)$ (`def:quantumgravity-model17abrstunitarity-kreinbrstcharge`, satisfying $Q^2 = 0$ and $\langle Q u, \eta v \rangle = \langle u, \eta Q v \rangle$) guarantees exact BRST gauge invariance (`the:quantumgravity-model17abrstunitarity-krein-brst-physical-inner-gauge-invariant`) and positive-definite physical norms on transverse-traceless representatives $\psi \in \ker Q$ with $\eta\psi = \psi$ (`the:quantumgravity-model17abrstunitarity-krein-brst-physical-positivity`):

$$
Q\psi = 0 \;\wedge\; \eta\psi = \psi \implies \operatorname{Re}\langle \psi + Q\chi, \eta(\psi + Q\chi) \rangle = \|\psi\|^2 \ge 0 \qquad (\forall\, \chi \in V)
$$ (eq-17a3-krein-brst)

Independently, for any $n \times n$ unitary scattering matrix $S = I + i T$ ($S^\dagger S = I$), `the:quantumgravity-model17abrstunitarity-optical-theorem-multi-channel` proves the exact multi-channel optical theorem forbidding negative-residue ghost cuts (in sharp contrast to {eq}`eq-17a1-stelle-ghost`):

$$
(I + iT)^\dagger(I + iT) = I \implies 2\operatorname{Im}(T_{\alpha\alpha}) = \sum_{\beta=1}^{n} |T_{\beta\alpha}|^2 \ge 0
$$ (eq-17a3-optical-theorem)

And whenever $[H(N_1), H(N_2)] = D_S + A$ with vanishing quantum anomaly $A = 0$, `the:quantumgravity-model17abrstunitarity-operator-dirac-closure-on-constraint-surface` proves exact preservation of the physical constraint kernel $\ker D_S$.

### 3.4 Step `17a.4`: Continuum Smeared Dirac, Holonomy–Flux Weyl Algebra, & Dense-Domain Limit

Lifting {eq}`eq-17a2-sd-asd-dirac` to differentiable lapses $N_1, N_2 : \mathbb{R} \to \mathbb{R}$ (`def:quantumgravity-continuumdiracclosure-continuumdiracshift`), `Signals.QuantumGravity.ContinuumDiracClosure` proves pointwise skew-symmetry, constant-lapse commutativity, left-additivity, the 1D diffeomorphism Lie-bracket Jacobi identity (`the:quantumgravity-continuumdiracclosure-diffeo-lie-bracket-jacobi`), and SD/ASD operator cancellation (`the:quantumgravity-continuumdiracclosure-continuum-quantum-dirac-sd-asd-closure`):

$$
S(N_1, N_2)(x) := q^{-1}(x)\bigl(N_1(x) N_2'(x) - N_2(x) N_1'(x)\bigr), \qquad A_{\mathrm{SD}} = A_{\mathrm{ASD}} \implies [H(N_1), H(N_2)] = D_{\mathrm{tot}}
$$ (eq-17a4-continuum-shift)

On a cylindrical spin-network Hilbert space $\mathcal{H}$ (`def:quantumgravity-continuumdiracclosure-holonomyfluxalgebra`), unitary holonomies $U(\gamma)$ and bounded flux operators $E(S)$ obey the Weyl commutation relation, yielding an exact flux-eigenvalue shift (`the:quantumgravity-continuumdiracclosure-holonomy-flux-weyl-shift-and-gauge`):

$$
U(\gamma) E(S) U(\gamma)^{-1} = E(S) + \hbar\,\iota(\gamma, S)\,I \;\wedge\; E(S)\psi = \lambda\psi \implies E(S)\bigl(U(\gamma)\psi\bigr) = \bigl(\lambda - \hbar\,\iota(\gamma, S)\bigr)\,U(\gamma)\psi
$$ (eq-17a4-holonomy-flux)

Finally, for any invariant dense-domain system `DenseDomainDiracSystem` (`def:quantumgravity-continuumdiracclosure-densedomaindiracsystem`), `the:quantumgravity-continuumdiracclosure-dense-domain-dirac-regulator-limit-closure` proves strong regulator-removal convergence:

$$
\lim_{\varepsilon \to 0^+} \bigl(A_{\mathrm{SD}}(\varepsilon) - A_{\mathrm{ASD}}(\varepsilon)\bigr)v = 0 \quad (\forall\, v \in \mathcal{D}) \implies \lim_{\varepsilon \to 0^+} [H_\varepsilon(N_1), H_\varepsilon(N_2)]v = D_{\mathrm{tot}}(N_1, N_2)v
$$ (eq-17a4-dense-limit)

### 3.5 Step `17a.5`: Promoted Scorecard Verdict for Model `17a`

Combining Steps `17a.1`–`17a.4` with the unconditionally discharged Hardy $H_+$ Lidskii Fredholm determinant (`LidskiiFredholmDetCertificate.unconditionalHardy`) and 3+1D triaxial nonsingular collapse PDE (`NonsingularDynamicCollapseCertificate.unconditional3p1dTriaxialPde`), constructive discharge of `Model17PromotionCertificateBundle` (`def:pending-model17promotioncertificatebundle-ofmodel17acovariantunconditionalhardyandcollapse`) promotes Model `17a` (`the:quantumgravitysufficiency-model17-promoted-scorecard-identities`) to:

$$
\operatorname{score}_{\mathrm{Legacy}}(\text{Model } 17a) = 10/10, \qquad \operatorname{score}_{\mathrm{Group\,C}}(\text{Model } 17a) = 5/5, \qquad \operatorname{score}_{\mathrm{Group\,D}}(\text{Model } 17a) = 4/4
$$ (eq-17a5-verdict)

---

## 4. Formal Logical Argument for Turner Model `17b` (Preferred-Frame `DDF` Superfluid Analog)

### 4.1 Step `17b.1`: Covariant Backreaction Repair & Quadratic Custodial Scale Bound

In `Signals.QuantumGravitySufficiency` (`def:quantumgravitysufficiency-model17bbackreactedetaact`), covariant radiation backreaction sets $\eta_{\mathrm{act}}^\gamma(\beta_{\mathrm{br}}) = \beta_{\mathrm{br}}$, restoring active gravitational mass conservation at $\beta_{\mathrm{br}} = 1$:

$$
\Delta M_{\mathrm{act}}\bigl(m_e, \eta_{\mathrm{act}}^\gamma(1)\bigr) = 0
$$ (eq-17b1-active-mass)

However, by {eq}`eq-b0-collins-barrier`, any preferred-frame `Model 17b` realization whose custodial symmetry suppresses Collins percolation quadratically as $\varepsilon_{\mathrm{cust}} = r^2 = (\Lambda_{\mathrm{IR}} / M_P)^2$ must obey the sharp necessary upper bound (`the:quantumgravity-twistoranomalysplit-model17b-quadratic-custodial-scale-bound`):

$$
r \ge 0 \;\wedge\; r^2 \cdot \frac{1}{137\pi} \le 3\times 10^{-15} \implies r = \frac{\Lambda_{\mathrm{IR}}}{M_P} < 1.15 \times 10^{-6}
$$ (eq-17b1-quad-scale)

### 4.2 Step `17b.2`: Three Macroscopic Custodial Mechanisms & Weak-QED No-Go

`Signals.QuantumGravity.Model17bCustodialSuppression` evaluates three macroscopic mechanisms against GW170817:

1. **Mechanism 1 — Softly Broken SUSY Sufficiency (`the:quantumgravity-model17bcustodialsuppression-model17b-susy-custodial-satisfies-gw170817`):**

$$
0 \le r = \frac{m_{\mathrm{SUSY}}}{M_P} \le 10^{-6} \implies r^2 \cdot \frac{1}{137\pi} \le 3\times 10^{-15}
$$ (eq-17b2-susy)

2. **Mechanism 2 — Emergent Lorentz RG Dichotomy (`def:quantumgravity-model17bcustodialsuppression-rgsuppressedpercolation`, `def:quantumgravity-model17bcustodialsuppression-twolooprgpercolation`):** Over $N = 51.5 \approx \ln(M_P / m_e)$ e-folds, weak perturbative QED/SM running fails by more than $10^{11}\times$ (`the:quantumgravity-model17bcustodialsuppression-model17b-weak-qed-rg-violates-gw170817`, `the:quantumgravity-model17bcustodialsuppression-model17b-two-loop-weak-qed-violates-gw170817`), whereas a strong-coupling emergent-Lorentz UV fixed point with $\gamma_1 + \gamma_2 \ge 0.55$ succeeds (`the:quantumgravity-model17bcustodialsuppression-model17b-strong-rg-emergent-lorentz-satisfies-gw170817`, `the:quantumgravity-model17bcustodialsuppression-model17b-two-loop-strong-rg-stable`):

$$
\Delta c_{\mathrm{RG}}^{(2)}(\gamma_1, \gamma_2, 51.5) = \frac{1}{137\pi}\,e^{-51.5(\gamma_1 + \gamma_2)} \begin{cases} > 10^{11}\,\delta c_{\mathrm{GW170817}} & \text{if } \gamma_1 \le 2.3\times 10^{-3},\ \gamma_2 \le 10^{-4}, \\ \le \delta c_{\mathrm{GW170817}} & \text{if } \gamma_1 + \gamma_2 \ge 0.55 \end{cases}
$$ (eq-17b2-rg-dichotomy)

3. **Mechanism 3 — Universal Acoustic Metric (`the:quantumgravity-model17bcustodialsuppression-universal-acoustic-coupling-zero-birefringence`):** Species-independent coupling $c_i = c_j = c_0$ gives $\delta_{\mathrm{biref}}(c_0; c_0, c_0) = |c_0 - c_0|/c_0 = 0$.

### 4.3 Step `17b.3`: Two-Component Superfluid Microphysics, Parity, PPN, & No-Go Obstruction

For a coupled two-component $(\varphi, \phi)$ superfluid with squared-speed matrix $\begin{pmatrix} c_1^2 & g \\ g & c_2^2 \end{pmatrix}$ (`def:quantumgravity-model17bsuperfluidcustodial-superfluideigenspeedsqplus`, `def:quantumgravity-model17bsuperfluidcustodial-superfluideigenspeedsqminus`), the acoustic branch eigenvalues are:

$$
c_{\pm}^2(c_1^2, c_2^2, g) := \frac{c_1^2 + c_2^2}{2} \pm \sqrt{\left(\frac{c_1^2 - c_2^2}{2}\right)^2 + g^2}
$$ (eq-17b3-eigenspeeds)

Under $\mathbb{Z}_2$ exchange symmetry ($c_1^2 = c_2^2 = c_0^2$), `the:quantumgravity-model17bsuperfluidcustodial-z2-symmetric-coupling-splitting-exact` and `the:quantumgravity-model17bsuperfluidcustodial-z2-coupling-tolerance-of-gw170817` prove exact splitting $c_+^2 - c_-^2 = 2|g|$ and enforce the microphysical mixing tolerance $|g|/c_0^2 \le 3\times 10^{-15}$. For arbitrary $(c_1^2, c_2^2, g)$, `the:quantumgravity-model17bsuperfluidcustodial-general-two-component-splitting-ge-both` proves the **No-Cancellation Theorem**, which immediately yields the **Formal Two-Component No-Go Obstruction** (`the:quantumgravity-model17bsuperfluidcustodial-model17b-two-component-no-go-obstruction`):

$$
c_+^2 - c_-^2 \ge \max\bigl(|c_1^2 - c_2^2|,\; 2|g|\bigr), \qquad \left(\frac{|c_1^2 - c_2^2|}{c_0^2} > 6\times 10^{-15} \;\vee\; \frac{|g|}{c_0^2} > 3\times 10^{-15}\right) \implies \frac{c_+^2 - c_-^2}{c_0^2} > 6\times 10^{-15}
$$ (eq-17b3-nogo)

In addition, spatial parity invariance $\omega^2(-k) = \omega^2(k)$ of the quartic Bogoliubov dispersion `def:quantumgravity-model17bsuperfluidcustodial-livdispersionsq` forces $\eta_1 = 0$ identically (`the:quantumgravity-model17bsuperfluidcustodial-parity-invariance-kills-linear-liv`), while any $\mathbb{Z}_2$-locked substrate satisfying $|g|/c_0^2 \le 3\times 10^{-15}$ automatically satisfies preferred-frame PPN bounds (`the:quantumgravity-model17bsuperfluidcustodial-z2-superfluid-ppn-alpha12-bounds`):

$$
\omega^2(-k) = \omega^2(k) \implies \eta_1 = 0, \qquad \frac{|g|}{c_0^2} \le 3\times 10^{-15} \implies \alpha_1 < 4\times 10^{-5} \;\wedge\; \alpha_2 < 2\times 10^{-9}
$$ (eq-17b3-parity-ppn)

### 4.4 Step `17b.4`: Conditional Scorecard Ceiling for Model `17b`

Even when `Model17bCollinsCustodialGate.ofSusyScale` (`def:pending-model17bcollinscustodialgate-ofsusyscale`) is discharged via {eq}`eq-17b2-susy`, `the:quantumgravitysufficiency-model17-promoted-scorecard-identities` proves that the conditional preferred-frame analog branch remains bounded strictly below full Legacy sufficiency because `QGC-B01` (fundamental background/diffeomorphism independence) remains `false`:

$$
\operatorname{score}_{\mathrm{Group\,A}}(\text{Model } 17b) = 7/7, \qquad \operatorname{score}_{\mathrm{Legacy}}(\text{Model } 17b) = 9/10, \qquad \mathrm{QGC\text{-}B01}(\text{Model } 17b) = \mathrm{false}
$$ (eq-17b4-verdict)

---

## 5. Master Lean 4 Blueprint Cross-Reference Matrix

Every step in Sections 2–4 corresponds 1-to-1 to a compiled `LeanArchitect` node exported into `.lake/build/blueprint/` and included in `src/signals/blueprint/src/content.tex`:

| Logical Step | Paper Equation | Lean Blueprint Label | Lean Symbol & Module |
| :--- | :---: | :--- | :--- |
| **`P0`** | {eq}`eq-p0-donoghue-mismatch` | `thm:signals-qg-sufficiency-and-model17-engineering-master` | `quantum_gravity_sufficiency_audit_identities` (`QuantumGravitySufficiency`) |
| **`P1`** | {eq}`eq-p1-f17-uv`–{eq}`eq-p1-g17-full` | `def:signals-qg-turner-model17-uv-transfer`, `def:quantumgravitysufficiency-turnermodel17transferfactor` | `turnerModel17UvTransferFactor`, `turnerModel17TransferFactor` (`QuantumGravitySufficiency`) |
| **`P1`** | {eq}`eq-p1-observables` | `def:quantumgravitysufficiency-turnermodel17aprecessionrad`, `...17agwluminosity`, `...17alightdeflection` | `turnerModel17aPrecessionRad`, `turnerModel17aGWLuminosity`, `turnerModel17aLightDeflection` |
| **`B0`** | {eq}`eq-b0-paired-cocycle`–{eq}`eq-b0-hardy-cancel` | `def:quantumgravity-twistoranomalysplit-pairedsdasdcocycle`, `the:quantumgravity-twistoranomalysplit-hardy-shift-sd-asd-cocycle-cancels-while-chiral-nonzero` | `pairedSdAsdCocycle`, `hardy_shift_sd_asd_cocycle_cancels_while_chiral_nonzero` (`TwistorAnomalySplit`) |
| **`B0`** | {eq}`eq-b0-collins-barrier` | `the:quantumgravity-twistoranomalysplit-unscreened-collins-percolation-violates-gw170817`, `the:quantumgravity-twistoranomalysplit-model17b-custodial-suppression-upper-bound` | `unscreened_collins_percolation_violates_gw170817`, `model17b_custodial_suppression_upper_bound` (`TwistorAnomalySplit`) |
| **`17a.1`** | {eq}`eq-17a1-stelle-ghost` | `the:quantumgravity-model17abrstunitarity-stelle-ghost-negative-residue-vs-graviton` | `stelle_ghost_negative_residue_vs_graviton` (`Model17aBrstUnitarity`) |
| **`17a.1`** | {eq}`eq-17a1-entire-exp`–{eq}`eq-17a1-uv-damping` | `the:quantumgravity-model17acovariantclosure-entire-exp-formfactor-no-extra-poles`, `...uv-damping-cubic`, `...allloop-uv-majorant-summable` | `entire_exp_formFactor_no_extra_poles`, `entire_exp_formFactor_uv_damping_cubic`, `allLoop_uv_majorant_summable` (`Model17aCovariantClosure`) |
| **`17a.2`** | {eq}`eq-17a2-sd-asd-dirac` | `the:quantumgravity-model17acovariantclosure-sd-asd-paired-dirac-closure-exact` | `sd_asd_paired_dirac_closure_exact` (`Model17aCovariantClosure`) |
| **`17a.3`** | {eq}`eq-17a3-krein-brst`–{eq}`eq-17a3-optical-theorem` | `the:quantumgravity-model17abrstunitarity-krein-brst-physical-positivity`, `...optical-theorem-multi-channel`, `...operator-dirac-closure-on-constraint-surface` | `krein_brst_physical_positivity`, `optical_theorem_multi_channel`, `operator_dirac_closure_on_constraint_surface` (`Model17aBrstUnitarity`) |
| **`17a.4`** | {eq}`eq-17a4-continuum-shift`–{eq}`eq-17a4-dense-limit` | `the:quantumgravity-continuumdiracclosure-continuum-quantum-dirac-sd-asd-closure`, `...holonomy-flux-weyl-shift-and-gauge`, `...dense-domain-dirac-regulator-limit-closure` | `continuum_quantum_dirac_sd_asd_closure`, `holonomy_flux_weyl_shift_and_gauge`, `dense_domain_dirac_regulator_limit_closure` (`ContinuumDiracClosure`) |
| **`17b.1`** | {eq}`eq-17b1-active-mass`–{eq}`eq-17b1-quad-scale` | `def:quantumgravitysufficiency-model17bbackreactedetaact`, `the:quantumgravity-twistoranomalysplit-model17b-quadratic-custodial-scale-bound` | `model17bBackreactedEtaAct`, `model17b_quadratic_custodial_scale_bound` |
| **`17b.2`** | {eq}`eq-17b2-susy`–{eq}`eq-17b2-rg-dichotomy` | `the:quantumgravity-model17bcustodialsuppression-model17b-susy-custodial-satisfies-gw170817`, `...two-loop-weak-qed-violates-gw170817`, `...two-loop-strong-rg-stable` | `model17b_susy_custodial_satisfies_gw170817`, `model17b_two_loop_weak_qed_violates_gw170817`, `model17b_two_loop_strong_rg_stable` (`Model17bCustodialSuppression`) |
| **`17b.3`** | {eq}`eq-17b3-eigenspeeds`–{eq}`eq-17b3-parity-ppn` | `the:quantumgravity-model17bsuperfluidcustodial-general-two-component-splitting-ge-both`, `...parity-invariance-kills-linear-liv`, `...z2-superfluid-ppn-alpha12-bounds`, `...model17b-two-component-no-go-obstruction` | `general_two_component_splitting_ge_both`, `parity_invariance_kills_linear_liv`, `z2_superfluid_ppn_alpha12_bounds`, `model17b_two_component_no_go_obstruction` (`Model17bSuperfluidCustodial`) |
| **`17a.5` / `17b.4`** | {eq}`eq-17a5-verdict`, {eq}`eq-17b4-verdict` | `the:quantumgravitysufficiency-model17-promoted-scorecard-identities` | `model17_promoted_scorecard_identities` (`QuantumGravitySufficiency`) |

---

## 6. Epistemic Boundaries & Reproducible Verification

Per our project discipline (`Signals.Pending.qg_sufficiency_identities_do_not_close_pending_gates`), the formal argument above establishes **internal mathematical consistency, sharp no-go obstructions, and conditional promotion governance**, not physical validation. To reproduce all Lean 4 proofs, blueprint `.tex`/HTML extraction, and Sphinx documentation from the repository root:

```bash
# 1. Verify all Model 17a/17b Lean 4 modules
cd src/signals && lake build Signals Signals.Pending

# 2. Extract LeanArchitect blueprint .tex artifacts (including all 7 Model 17a/17b modules)
cd src/signals && lake build :blueprint

# 3. Build Sphinx HTML documentation with MathJax labeled equations
make -C docs html
```
