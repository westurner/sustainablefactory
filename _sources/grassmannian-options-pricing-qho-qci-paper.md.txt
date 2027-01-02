---
title: "Grassmannian Plücker-Minor Options Pricing, G-DDF-TEM vs. Lord–Shulman & Nonlinear Burgers Propagation, Dual-Schubert QFIM QHO Fitting, and Quantum Causal Inference (ICO / Pearl do()) in Lean 4, Rust/PyO3, and Python/SymPy"
description: "Formal verification and cross-language numerical synthesis of projective 2x2 Plücker-minor uncertain-volatility options pricing, Sato Grassmannian heat-equation embedding, five-stage Fourier/Black–Scholes/Cattaneo/Lord–Shulman/G-DDF-TEM propagation, G-SHP/G-SHP-OSID and CS-Yoshida4 integrators, Dual-Schubert QFIM nodal-singularity-free QHO fitting (Ahn et al. 2018, QGC-C04), and Indefinite Causal Order (ICO) / Pearl do() interventions in Lean 4, Rust/PyO3, and Python/SymPy."
---

(grassmannian-options-pricing-qho-qci-paper)=
# Grassmannian Plücker-Minor Options Pricing, `G-DDF-TEM` vs. Lord–Shulman & Nonlinear Burgers Propagation, Dual-Schubert QFIM QHO Fitting, and Quantum Causal Inference (`ICO` / Pearl $\operatorname{do}(\cdot)$) in Lean 4, Rust/`PyO3`, and Python/`SymPy`

**Authors:** Wesley Turner, with AI-assisted formalization and numerical auditing  
**Date:** December 29, 2026  
**Source Provenance:** `data/chats/Grassmannian-Nash-Equilibrium-applied.md`  
**Formal & Executable Artifacts:**
- **Lean 4:** [`src/signals/Signals/OptionGame.lean`](../src/signals/Signals/OptionGame.lean) (bridging [`NashEquilibrium.lean`](../src/signals/Signals/NashEquilibrium.lean), [`DFT.lean`](../src/signals/Signals/DFT.lean), [`DissipativeSymplectic.lean`](../src/signals/Signals/DissipativeSymplectic.lean), [`SatoNavierStokesYoshida.lean`](../src/signals/Signals/SatoNavierStokesYoshida.lean), [`QuantumCausalInference.lean`](../src/signals/Signals/QuantumCausalInference.lean), and [`SchubertQFIM.lean`](../src/signals/Signals/SatoGrassmannian/SchubertQFIM.lean)) & [`src/signals/SignalsTests.lean`](../src/signals/SignalsTests.lean)
- **Rust/`PyO3`:** [`src/signals/numerical_adapter/src/option_pricing_game.rs`](../src/signals/numerical_adapter/src/option_pricing_game.rs) & [`src/signals/numerical_adapter/src/lib.rs`](../src/signals/numerical_adapter/src/lib.rs)
- **Python/`SymPy`:** [`sustainablefactory/option_pricing_game.py`](../sustainablefactory/option_pricing_game.py) (reusing [`sustainablefactory/nash_equilibrium.py`](../sustainablefactory/nash_equilibrium.py))
- **Parameterized Tests:** [`tests/test_option_pricing_game_pyo3.py`](../tests/test_option_pricing_game_pyo3.py)
- **Companion Papers:**
  - [Research, Validation, Backtesting, Open-Data Benchmarking, and Complexity Plan](grassmannian-options-pricing-qho-qci-plan.md)
  - [Grassmannian Nash Equilibria, Zampetakis (`2612.06298v1`) Algebraic Verification, and Certified Hybrid Solvers](grassmannian-nash-equilibrium-plucker-qfim-paper.md)
  - [Grassmannian–DDF Thermo-Electro-Magnetics (`G-DDF-TEM`) as a Complete Alternative to Lord–Shulman](grassmannian-thermo-electro-magnetics-lord-shulman-paper.md)
  - [Unconditionally Stable Symplectic, Least-Squares Variational, and Conformal-Bateman Integrators for Navier–Stokes, `G-DDF-TEM`, Turner Models `17a`/`17b`, and Dissipative Systems](grassmannian-dissipative-symplectic-navier-stokes-gddftem-paper.md)
  - [Unification, Engineering Applications, and Research Roadmap of Complex Grassmannian $Gr_{\mathbb{C}}(2,4)$, $Gr_{\mathbb{C}}(2,6)$, and Dilatant Dark Fluid (`DDF`) Mechanics](grassmannian-unification-applications-roadmap-paper.md)
  - [Grassmannian Geometry of Quantum Causal Inference, Counterfactual Semantics, Constructor Theory, and the Mpemba / Entropy-Siphoning Laws](grassmannian-quantum-causal-inference-mpemba-paper.md)
  - [Sub-`RK4` Computational Advantage for Nonlinear 3+1D Nonsingular GR Collapse PDEs and Relativistic Wakefield Systems via `G-SHP-OSID`, 4th-Order Yoshida Symplectic Splitting, Exact Exponential BSSN Slicing, and `NormedTensorGaussianSplat3D`](grassmannian-g-shp-osid-3p1d-gr-collapse-yoshida-acceleration-paper.md)
  - [3-, 6-, 9-, 12-, and $3m$-Channel Schubert–`QFIM` Decompositions, Grassmannian Rank Lifting for $N > 3$ Modes, and the `G-SHP` / `G-SHP-OSID` Pipelines](grassmannian-multi-channel-schubert-qfim-rank-lift-g-shp-osid-simulators-paper.md)
  - [Computational Advantages of Integrating Sato `KP-II` / `KdV` / `AKNS` Soliton Solvers (`PlabicGrKNSolver`), Dual-Schubert `QFIM` Navier–Stokes, Bateman Exponential Integrating Factors, 4th-Order Yoshida Splitting, `NormedTensorGaussianSplat3D`, and Weak-Form `G-SHP-OSID`](grassmannian-sato-kp2-akns-navier-stokes-yoshida-splat-osid-paper.md)
  - [Compressible and Incompressible Navier–Stokes via Three-Channel Plücker–Madelung and Six-Channel Dual-Schubert `QFIM` ($F_{\mu\nu} = 4\,g_{\mu\nu}^{\mathrm{FS}}$)](grassmannian-dual-schubert-qfim-navier-stokes-compressible-incompressible-paper.md)
  - [Inelastic Scattering and the Heat Problem in Unified Grassmannian–DDF Mechanics: Inverse Compton, Stokes/Anti-Stokes Raman, Fourier vs. Cattaneo–Vernotte, and Subluminal Second-Sound Tensor Splatting](grassmannian-thermal-compton-raman-paper.md)
  - [Quantum Gravity Sufficiency Audit Across General Relativity, Twistor Strings, QED Scattering, `DDF`, and Turner Models `3`–`16b` (`QG-ENG-1`–`13` Toward `17a`/`17b`)](grassmannian-quantum-gravity-sufficiency-turner-models-paper.md)

---

## Abstract

We extend our Grassmannian bimatrix Nash equilibrium, `G-DDF-TEM`, and `G-SHP` / `G-SHP-OSID` frameworks to **linear, nonlinear, quantum-harmonic-oscillator (QHO), and quantum-causal-inference (QCI) options pricing**, verified across **Lean 4** (zero `sorry`), **Rust/`PyO3`**, and **Python/`SymPy`**. First, we model $2 \times 2$ uncertain-volatility (UVM) hedging games via signed Plücker kernel minors (`HedgingGame2x2`), proving both the interior mixed positroid super-replication bound (`super_replication_bound`) and boundary pure-strategy dominance (`dominant_col1_minimax_bound`), and embedding the Black–Scholes heat equation into the Sato Grassmannian $\mathrm{Gr}(\mathcal{H})$. Second, we organize the five-stage heat-equation hierarchy (**Fourier**, **Black–Scholes**, **Cattaneo–Vernotte**, **Lord–Shulman**, and **`G-DDF-TEM`**), demonstrating that **`G-DDF-TEM`** enforces the $\mathrm{Gr}_{\mathbb{C}}(2,4)$ Plücker ballistic flux ceiling $1 - j_q^2 > 0$ (`gddf_plucker_flux_channel_pos`), and deploy **`G-SHP` / `G-SHP-OSID`** (`g_shp_osid_exact_weak_form_recovery`) alongside Cole–Hopf Sato multi-shock Burgers and Landau double-well financial Mpemba solvers. Third, we simulate a **1D QHO with Gross–Pitaevskii (GPE) market-impact nonlinearity** via 4th-order **`CS-Yoshida4`** symplectic splitting (`yoshida4_weights_sum_one`), bridge its 3- and 6-channel Dual-Schubert QFIM decompositions (`SchubertQFIM.dual_schubert_six_channel_decomposition`), and fit a nodal-singularity-free Dual-Schubert QHO (`dual_schubert_qho_nodal_regularity`, `QGC-C04` `option_qho_bohmian_nodal_blowup_vs_kahler_cushion`) to leptokurtic return data ([Ahn et al. 2018](#ref-ahn2018)). Fourth, we couple price and implied volatility through a **2-field Lord–Shulman relaxation tensor $\mathbf{T}_q(w, \eta)$** driven by **Indefinite Causal Order (ICO)** coherence $\eta$ and prove that a **Pearl $\operatorname{do}(\cdot)$ surgical intervention** (`do_intervention_restores_hyperbolicity_and_Gr_pos`) restores hyperbolicity and $\mathrm{Gr}_{>0}$ interiority. Throughout, we maintain a strict epistemic boundary (`OptionGamePendingBoundary`): **verified finite algebra and PDE/QHO simulations do not claim empirical market completeness, real-money arbitrage-free calibration, or physical ICO/QHO realization in financial order books.**

---

## Check Figures & Evidence Boundary Summary

| Component | Verified Check Figure | Lean 4 Status | Rust/`PyO3` Status | Python/`SymPy` Status | Source Citation |
| --- | --- | --- | --- | --- | --- |
| Non-convex Call Spread ($2\times 2$) | $p=(5/11,6/11)$, $q=(7/11,4/11)$, $v^*=46/11$ | `OptionGameTests` (`norm_num`) | `py_option_plucker_2x2` ($< 10^{-12}$) | Exact `Rational(46, 11)` | `Grassmannian-Nash-Equilibrium-applied.md:522-573` |
| UVM Super-Replication & Boundary | `expectedCost ≤ nashValue`, `≤ min b d` | `super_replication_bound`, `dominant_col1_minimax_bound` | `option_plucker_zero_sum_2x2` | `plucker_zero_sum_2x2` | `Grassmannian-Nash-Equilibrium-applied.md:344-514` |
| Lord–Shulman Black–Scholes PDE | Hyperbolic $\tau_q=0.05$ wing $L^2 < 0.5\times$ parabolic | `decoupled_relaxation_tensor_matches_lordShulman_prod` | `py_option_lord_shulman_bs` | $< 10^{-10}$ vs. Rust | `Grassmannian-Nash-Equilibrium-applied.md:643-684` |
| Burgers Gamma-Feedback PDE | Nonlinear $\lambda=2.0$ max gradient $>$ linear $\lambda=0$ | — (nonlinear PDE) | `py_option_burgers_gamma_feedback` | $< 10^{-10}$ vs. Rust | `Grassmannian-Nash-Equilibrium-applied.md:697-722` |
| Landau Double-Well Mpemba | Shock $\phi_0=2.20$ equilibrates faster than $\phi_0=-0.35$ | — (ODE/free energy) | `py_option_landau_mpemba_relax` | $< 10^{-12}$ vs. Rust | `Grassmannian-Nash-Equilibrium-applied.md:737-753` |
| 1D QHO–GPE Split-Step ($g \in \{0, 2, -1.5\}$) | $E_{\text{hydro}}, E_{\text{fisher}} \ge 0$; $g=-1.5$ squeezes peak $\rho$ | `three_channel_energy_bounds`, `qfim_eq_pluckerMinor_normSq` | `py_option_qho_gpe_market` (radix-2 FFT) | $< 10^{-8}$ vs. Rust | `Grassmannian-Nash-Equilibrium-applied.md:822-985` |
| 2-Mode QFIM $\leftrightarrow$ `SchubertQFIM` | $\|z'\|^2 - \|\langle z, z'\rangle\|^2 = \mathrm{fubiniStudy}$ | `market_qfim_eq_schubert_fubiniStudy` | — (exact identity) | — | `SchubertQFIM.lean`, `OptionGame.lean` |
| Coupled 2-Field Lord–Shulman PDE | $c_+ > c_- > 0$, $\sigma$-leakage $> 0$ for $D_{\text{coup}} > 0$ | `det_pos_definite_causal_order` | `py_option_coupled_lord_shulman` | $< 10^{-10}$ vs. Rust | `Grassmannian-Nash-Equilibrium-applied.md:1117-1169` |
| ICO Boundary Crossing & $\operatorname{do}(\cdot)$ | $(w,\eta)=(0.5, 0.6) \implies p_1 < 0$; $\operatorname{do}(1,0)$ restores | `ico_coherence_crosses_boundary`, `do_intervention_restores_hyperbolicity_and_Gr_pos` | `py_option_ico_lord_shulman_nash` | $< 10^{-12}$ vs. Rust | `Grassmannian-Nash-Equilibrium-applied.md:1270-1571` |
| Cole–Hopf Sato Multi-Shock Burgers | $\tau_{\min} > 0$, exact CFL-free shock profile | `coleHopf_gamma_feedback_pos_and_heat` | `py_option_cole_hopf_burgers` | $< 10^{-12}$ vs. Rust | `SatoNavierStokesYoshida.lean` |
| Yoshida4 QHO–GPE Split-Step ($O(\Delta t^4)$) | $2w_1 + w_0 = 1$, $L^2$ norm $= 1 \pm 10^{-10}$ | `yoshida4_weights_sum_one` | `py_option_qho_gpe_yoshida4` | $< 10^{-8}$ vs. Rust | `DissipativeSymplectic.lean` |
| Conformal-Bateman Spectral LS BS | $0 < e^{-t/(2\tau_q)} \le 1$, exact modal split | `lordShulmanBatemanDamping_pos_le_one` | `py_option_lord_shulman_bateman_spectral` | $< 10^{-10}$ vs. Rust | `DissipativeSymplectic.lean` |
| AKNS Focusing NLS Bright Soliton | $A=1.5 \implies L^2 = 6.0$, $v_{\text{sol}} = 1.0$ | — (analytic NLS benchmark) | `py_option_akns_nls_soliton` | Exact `4A`, `2v` | `AKNS.lean` |
| UVM BSB Butterfly ($K=90,100,110$) | Worst-long $\approx 2.29769$, $V_{\text{bid}} \le V_{\text{mid}} \le V_{\text{ask}}$ | `uvmHjbVol_bounds_and_collapse` | `py_option_uvm_bsb_butterfly` | `abs(bid - 2.29769) < 0.05` | [Pooley et al. 2003](#ref-pooley2003); [Le Floc'h 2021](#ref-lefloch2021) |
| Telegrapher Kac Limit ($c=\sqrt{2},\lambda=50$) | $D = c^2/(2\lambda) = \sigma^2/2 = 0.02$, $\tau_c = 0.01$ | `kac_telegraph_diffusivity_eq_bs` | — | Exact SymPy check | [Ratanov 2007](#ref-ratanov2007); [Giona et al. 2017](#ref-giona2017) |
| Frey–Stremme Ellipticity ($S=100,\Gamma=0.02$) | $\rho S \Gamma = 0.2 < 1$, $\sigma_{\text{eff}} = 0.25$, $F'(\Gamma) > 0$ | `freyStremme_ellipticity_and_neg_gamma_breakdown` | `py_option_frey_stremme_check` | Exact SymPy $F'(\Gamma)$ | [Frey–Stremme 1997](#ref-freystremme1997); [Cruz–Ševčovič 2019](#ref-cruz2019) |
| Ahn et al. (2018) QHO Return Mixture | $E_0 = 0.5$, $\psi_0(0) = \pi^{-1/4} \approx 0.751126$, $m_2 = (3/2 - w_0)/\alpha^2$ | `ahn2018_qho_eigenenergy_and_mixture` | `py_option_ahn2018_qho_mixture` | $< 10^{-10}$ vs. SymPy | [Ahn et al. 2018](#ref-ahn2018); [Baaquie 2004](#ref-baaquie2004) |
| Lu & Raz (2017) 3-State Arrhenius Mpemba | $\|a_2(T_h)\| < \|a_2(T_c)\|$ ($T_b=0.1, T_c=0.42, T_h=1.3$) | — (`strongMpembaCrossingTime` in `QCI`) | `py_option_lu_raz_mpemba` | `mpemba_criteria_met = True` | [Lu–Raz 2017](#ref-luraz2017); [Klich et al. 2019](#ref-klich2019) |
| OCB Causal Inequality Bound | $p_{\text{succ}} \le 3/4 < (2+\sqrt{2})/4 \approx 0.853553$ | `qho_ground_energy_and_ocb_separation` | — | Exact SymPy check | [Oreshkov et al. 2012](#ref-oreshkov2012) |
| Dual-Schubert QHO Fit ($n \in \{0,2\}$) | `fit_l2_err < 1e-3`, `kurt > 0`, `min_ds_rho > 0` | `dual_schubert_qho_nodal_regularity`, `dual_schubert_market_six_channel_qfim` | `py_option_fit_dual_schubert_qho` | `pytest` pass | `SchubertQFIM.lean`; [Ahn et al. 2018](#ref-ahn2018) |
| `G-DDF-TEM` Plücker Flux Ceiling | $\|j_{\text{LS}}\|=1.8 > 1$ vs. $\|j_{\text{G-DDF}}\| < 1$, $1-j_q^2 > 0$ | `gddf_plucker_flux_channel_pos` | `py_option_gddf_vs_lord_shulman`, `py_option_gddf_tem_pde` | `pytest` pass | [G-DDF-TEM Paper](grassmannian-thermo-electro-magnetics-lord-shulman-paper.md) |
| `QGC-C04` Nodal Singularity Isolation | `naiveScalarBohmNodalCushion > M` vs. `kahlerRegularizedBohmCushion ≤ im_sq` | `option_qho_bohmian_nodal_blowup_vs_kahler_cushion` | `min_dual_schubert_density > 0` | `pytest` pass | `QuantumGravitySufficiency.lean` |
| `G-SHP-OSID` Market PDE Recovery | $\hat{\tau}_q \approx 0.05$ ($< 5\%$), $\hat{D} \approx 0.04$ ($< 2\%$) | `g_shp_osid_exact_weak_form_recovery` | `py_option_g_shp_osid_recovery` | `pytest` pass | [Dissipative Symplectic Paper](grassmannian-dissipative-symplectic-navier-stokes-gddftem-paper.md) |
| American Put UVM (`K=100, T=0.5`) | `intrinsic ≤ bid ≤ mid ≤ ask`, `mid > Euro put` | `american_uvm_obstacle_ordering` | `py_option_american_put_uvm` | `pytest` pass | `OptionGame.lean`, `option_pricing_game.rs` |
| 2D Spread Uncertain Correlation | `bid ≤ mid_corr ≤ ask`, $1 - \rho^2 > 0$ | `uvmCorr_bounds_and_plucker_psd` | `py_option_uvm_2d_spread` | `pytest` pass | `OptionGame.lean`, `option_pricing_game.rs` |
| Dual-Schubert QHO Implied Smile | $\sigma_{\text{IV}}(85) > \sigma_{\text{IV}}(100) < \sigma_{\text{IV}}(115)$ | `dual_schubert_qho_nodal_regularity` | `py_option_qho_implied_smile` | `pytest` pass | [Ahn et al. 2018](#ref-ahn2018) |
| `MLGRU`–Jeffrey Vol Regime Filter | $[\sigma_{\min}, \sigma_{\max}]$-invariant (`bounds_preserved = True`) | `mlgru_jeffrey_vol_regime_invariant` | `py_option_mlgru_jeffrey_filter` | `nautilus_option_adapter.py` | [MLGRU-Jeffrey Paper](grassmannian-mlgru-jeffrey-kinematics-isomorphism-paper.md) |
| `NCM` Multiscale Surface + `VRC` | `min_butterfly_spread >= 0`, $O(\ell_{\text{fine}})$ | `macro_shock_jev_vs_do_hedging` | `py_option_ncm_multiscale_surface`, `py_causal_do_robust_portfolio` | `pytest` pass | `OptionGame.lean`, `quantum_minimax.rs` |

---

## 1. Projective $2 \times 2$ Plücker-Minor Options Pricing & Sato Grassmannian Embedding

### 1.1 Uncertain-Volatility Hedging Games on $\mathrm{Gr}_{>0}$ and Boundary Cells

Consider a $2 \times 2$ zero-sum hedging game (`HedgingGame2x2` in [`OptionGame.lean`](../src/signals/Signals/OptionGame.lean)) with cost matrix $A = \begin{pmatrix} a & b \\ c & d \end{pmatrix}$, where rows index hedger strategies and columns index market volatility regimes $\{\sigma_{\min}, \sigma_{\max}\}$ (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:242-304`, `344-407`). Using the signed Plücker kernel minors $p_1 = (d - c)/D$, $p_2 = (a - b)/D$ with $D = a - b - c + d \neq 0$:

- **Interior positroid cell ($\mathrm{Gr}_{>0}$):** When $(d - c)$ and $(a - b)$ share the same strict sign (and similarly for the market minors $d - b$ and $a - c$), `plucker_prob_sum_one` and `super_replication_bound` prove $p_1 + p_2 = 1$ and

  $$
  \operatorname{expectedCost}(p_1, p_2, q_1, q_2) \le v^* = \frac{ad - bc}{a - b - c + d}
  $$

  for every market mix $(q_1, q_2)$ on the 1-simplex. For the stylized non-convex call-spread payoff matrix $A_{\text{spread}} = \begin{pmatrix} 2 & 8 \\ 6 & 1 \end{pmatrix}$ (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:522-573`), `plucker_zero_sum_2x2` and `py_option_plucker_2x2` both return the exact interior equilibrium $p = (5/11, 6/11)$, $q = (7/11, 4/11)$, and $v^* = 46/11 \approx 4.1818$.
- **Boundary (pure-strategy) cell:** For a convex European call where $\sigma_{\max}$ dominates $\sigma_{\min}$ in every hedging state ($a \le b$ and $c \le d$), `dominant_col1_minimax_bound` proves that a pure hedge $(1, 0)$ or $(0, 1)$ achieves the minimax super-replication bound $\min(b, d)$.
- **Klein quadric bridge:** `hedging_payoff_segre_quadric` reuses `Signals.NashEquilibrium.segre_plucker_quadric` to certify that any outer product $(p_1 q_1, p_1 q_2, p_2 q_1, p_2 q_2)$ lies identically on the Klein quadric.

### 1.2 Embedding Black–Scholes into the Sato Grassmannian $\mathrm{Gr}(\mathcal{H})$

Under the standard log-spot and time-to-maturity change of variables $\tau = \frac{1}{2}\sigma^2(T - t)$, $x = \ln(S/K) + (r/\sigma^2 - 1/2)\sigma^2(T - t)$, the linear Black–Scholes PDE reduces to the 1D heat equation $\partial_\tau u = \partial_{xx} u$. Inside the Sato Grassmannian $\mathrm{Gr}(\mathcal{H})$ (`Signals.SatoGrassmannian`), this corresponds to the linear KP-hierarchy flow $t_2 = 0$, $t_1 = x$, $t_3 = 0$ on the vacuum point $W_0 = \mathbb{C}[z]$, where the $\tau$-function $\tau(x, \tau)$ generates the heat kernel without nonlinear soliton dressing.

---

## 2. Heat Equations: From Fourier's Iron Bar & Black–Scholes to Cattaneo, Lord–Shulman, and `G-DDF-TEM`

### 2.1 Why Is It Fourier's Heat Equation in Black–Scholes When Even an Iron Bar Isn't Fundamentally Fourier?

A foundational paradox connects continuum thermodynamics and quantitative finance:

1. **Why an iron bar is *not* fundamentally Fourier:** Fourier's law $\mathbf{q} = -k\nabla T$ ($\partial_t T = \alpha \nabla^2 T$) assumes instantaneous local equilibration ($\tau_q \to 0$) and predicts infinite signal-front speed ($c_{\mathrm{th}} = \infty$). In a real **iron bar**, thermal energy is transported by **electron and phonon wavepackets** with finite mean free path $\ell_{\mathrm{mfp}}$, finite Fermi/acoustic velocities ($v_F, c_s \ll c$), and nonzero relaxation time $\tau_q \sim 10^{-13}\text{–}10^{-11}\text{ s}$ (see our [Inelastic Scattering & Heat Problem Paper](grassmannian-thermal-compton-raman-paper.md) and [G-DDF-TEM Paper](grassmannian-thermo-electro-magnetics-lord-shulman-paper.md)). Fourier's parabolic equation is therefore only the **macroscopic, long-time ($t \gg \tau_q$), low-flux ($|q| \ll q_{\max}$) asymptotic limit** of hyperbolic Cattaneo–Vernotte / `G-DDF-TEM` transport—it breaks down under ultrafast laser pulses, nanoscale interfaces (`G-TBC`), or ballistic saturation.
2. **Why Black–Scholes *still* reduces to Fourier's heat equation:** Black–Scholes assumes continuous geometric Brownian motion $dS_t = r S_t\,dt + \sigma S_t\,dW_t$—an idealized Markov diffusion with infinite-variation Gaussian increments at arbitrarily small $\Delta t \to 0$ (effectively $\tau_q \to 0, c_{\mathrm{mkt}} \to \infty$). Applying Itô's lemma and changing to log-spot/time-to-maturity coordinates $\tau = \frac{1}{2}\sigma^2(T-t)$, $x = \ln(S/K) + (r/\sigma^2 - \frac{1}{2})\sigma^2(T-t)$ transforms the Kolmogorov backward pricing PDE *literally* into $\partial_\tau u = \partial_{xx} u$—the exact 1D Fourier heat equation (and a linear KP flow on the Sato Grassmannian $\mathrm{Gr}(\mathcal{H})$).
3. **Where the financial Fourier limit breaks (the market analogue of the iron bar):** Real financial order books, like an iron bar, have discrete order-arrival latency $\tau_q > 0$, finite information/execution speed $c_{\mathrm{mkt}} = \sqrt{D/\tau_q}$, and finite liquidity depth ($|j_q| < 1$). Consequently, parabolic Black–Scholes instantaneously overpopulates far out-of-the-money wings (`wing_L2 = 0.017205` vs. `0.001668` under hyperbolic $\tau_q = 0.05$), whereas `G-DDF-TEM` restores both finite causal propagation and the ballistic flux ceiling $1 - j_q^2 > 0$.

### 2.2 The Five-Stage Heat-Equation Hierarchy

| Model | Constitutive / Evolution Law | Propagation Speed & Causal Stratum | Key Physical / Financial Limitation or Resolution |
| --- | --- | --- | --- |
| **1. Fourier's Heat Equation** | $\mathbf{q} = -k\nabla T \implies \partial_t T = \alpha\nabla^2 T$ | Parabolic ($c_{\text{th}} = \infty$) | Instantaneous infinite-speed propagation violates causality at short times. |
| **2. Heat Equation in Black–Scholes** | $\partial_\tau u = \partial_{xx} u$ via $\tau = \frac{1}{2}\sigma^2(T-t)$, $x = \ln(S/K) + (r - \frac{1}{2}\sigma^2)(T-t)$ | Parabolic ($c_{\text{mkt}} = \infty$); linear Sato $\mathrm{Gr}(\mathcal{H})$ flow | Mathematically identical to Fourier's heat PDE; instantaneously populates far OTM wings. |
| **3. Cattaneo–Vernotte (1948/1958)** | $\tau_q \partial_t \mathbf{q} + \mathbf{q} = -k\nabla T \implies \tau_q \partial_{tt} T + \partial_t T = \alpha\nabla^2 T$ | Hyperbolic telegrapher's PDE ($c = \sqrt{\alpha/\tau_q} < \infty$) | Restores finite signal-front speed, but lacks mechanical/volatility coupling and lacks a flux ceiling. |
| **4. Lord–Shulman (1967)** | Cattaneo heat flux coupled to elastic strain (or 2-field price–volatility tensors $\mathbf{T}_q, \mathbf{D}$) | Twin coupled wave speeds $(c_-, c_+)$ | Unbounded linear flux allows $\|j_q\| \ge 1$ overshoot under extreme shocks; lacks Onsager & $\mathrm{Gr}_{\mathbb{C}}(2,4)$ stratification. |
| **5. `G-DDF-TEM`** ([Paper](grassmannian-thermo-electro-magnetics-lord-shulman-paper.md)) | Plücker-flux-limited hyperbolic transport + Onsager reciprocity + 4-stratum $\mathrm{Gr}_{\mathbb{C}}(2,4)$ | Causal fronts in $\mathrm{Gr}_{>0}(2,4)$; sweeps/evanescent in $\mathrm{Gr}_{\mathbb{C}}\setminus\mathrm{Gr}_{\ge 0}$ | Enforces $\|w_A\|^2\|w_B\|^2 = 1 - j_q^2 > 0$ ($\|q\| < q_{\max}$), preventing unphysical overshoot (`gddf_plucker_flux_channel_pos`). |

### 2.3 Hyperbolic Lord–Shulman vs. `G-DDF-TEM` Flux-Ceiling Audit

Classical parabolic Black–Scholes ($\tau_q = 0$) exhibits infinite signal-front propagation speed, instantaneously populating far out-of-the-money wings. Introducing a finite order-book relaxation time $\tau_q > 0$ yields the hyperbolic telegrapher's Black–Scholes PDE (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:643-684`):

$$
\tau_q \frac{\partial^2 u}{\partial t^2} + \frac{\partial u}{\partial t} = D \frac{\partial^2 u}{\partial x^2}, \qquad c_{\mathrm{mkt}} = \sqrt{\frac{D}{\tau_q}}.
$$

Both `solve_lord_shulman_bs` in Python and `py_option_lord_shulman_bs` in Rust confirm (to $< 10^{-10}$) that at $\tau_q = 0.05$, $D = 0.04$, $T = 0.25$, the far-wing $L^2$ tail ($\|x\| > 0.45$) is strictly suppressed relative to parabolic Black–Scholes ($\tau_q = 0$). However, under extreme market shocks (`py_option_gddf_vs_lord_shulman` and the full staggered PDE `py_option_gddf_tem_pde` with `q_max = 0.4, shock_amp = 2.0`), unbounded linear Lord–Shulman exceeds the ballistic ceiling ($\|j_{\text{LS}}\| > 1$), whereas **`G-DDF-TEM`** enforces $\|j_{\text{G-DDF}}\| < 1$ and $1 - j_q^2 > 0$ (`gddf_plucker_flux_channel_pos`).

Moreover, as formalized in [`DissipativeSymplectic.lean`](../src/signals/Signals/DissipativeSymplectic.lean) and our [Dissipative–Symplectic monograph](grassmannian-dissipative-symplectic-navier-stokes-gddftem-paper.md), naive higher-order symplectic splitting on parabolic Black–Scholes diffusion hits the **Hairer–Lubich–Wanner order barrier** (its negative sub-step $w_0 < -1$ triggers backward-diffusion blow-up $e^{-D k^2 w_0 \Delta t} \gg 1$). Wrapping the conservative propagator inside strictly forward-time **Conformal-Bateman** exponential factors (`py_option_lord_shulman_bateman_spectral`, $0 < e^{-t/(2\tau_q)} \le 1$) and **CS-Yoshida4** (`yoshida4_weights_sum_one`) eliminates backward-diffusion instability while preserving $O(\Delta t^4)$ accuracy. Across the repository, this heat-problem / heat-equation thread spans 25 papers and 15 chat exports in `docs/` alongside 9 formal/numerical modules in `src/signals/` (including `DDF.lean`, `DissipativeSymplectic.lean`, `SatoNavierStokesYoshida.lean`, `RiemannSpectral.lean`, and `thermal_inelastic.rs`).

Furthermore, using **`G-SHP` (Grassmannian–Symplectic Hybrid Pipeline)** ([`G-SHP` / `G-SHP-OSID` Paper](grassmannian-multi-channel-schubert-qfim-rank-lift-g-shp-osid-simulators-paper.md)) and **`G-SHP-OSID`**, the solver splits the market dynamics into: (1) an **integrable/diffusive bulk** evaluated without CFL time-stepping via exact Sato $\tau$-functions (`py_option_cole_hopf_burgers`) or Conformal-Bateman spectral modes (`py_option_lord_shulman_bateman_spectral`), and (2) a **non-integrable residual** integrated by symplectic splitting (`py_option_qho_gpe_yoshida4`, 3 stages/step = 25% fewer RHS evaluations than `RK4` with zero secular drift). Augmenting this with weak-form Petrov–Galerkin test functions $\phi_{m,n}(x,t) = \sin(m\pi(x+L)/(2L))\sin^3(n\pi t/T)$ ($m \in \{7, 13, 19\}$) in **`G-SHP-OSID`** (`py_option_g_shp_osid_recovery`) recovers $(\hat{\tau}_q, \hat{D})$ in one shot from a single PDE trajectory (`tau_q_rel_err < 0.05`, `d_rel_err < 0.02`).

### 2.4 Nonlinear Viscous Burgers Gamma-Feedback PDE

When dealer gamma-hedging induces endogenous order-flow impact $\lambda v \partial_x v$, the hedging residual obeys the 1D viscous Burgers equation (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:697-722`):

$$
\frac{\partial v}{\partial t} + \lambda v \frac{\partial v}{\partial x} = \nu \frac{\partial^2 v}{\partial x^2}.
$$

Upwind-stabilized Python and Rust solvers (`py_option_burgers_gamma_feedback`) agree to $< 10^{-10}$ that nonlinear gamma feedback ($\lambda = 2.0$) strictly steepens the maximum gradient $\max |\partial_x v|$ compared to linear diffusion ($\lambda = 0.0$).

---

## 3. Non-Equilibrium Rebalancing: 1D Landau Double-Well Financial Mpemba Effect

In a tilted Landau double-well free energy $F(\phi) = \frac{a}{4}(\phi^2 - 1)^2 - h\phi$ (`Signals.QuantumCausalInference.landauFreeEnergy`), relaxational rebalancing $\dot{\phi} = -\gamma \partial_\phi F$ exhibits a **financial Mpemba effect** (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:737-753`): a high-stress initial state ($\phi_0 = 2.20$) slides down the steep quartic wall into the target equilibrium ($\phi^* \approx 1.107$) strictly faster than a milder negative-side perturbation ($\phi_0 = -0.35$) that must cross the flat central plateau. Both `landau_mpemba_relax` and `py_option_landau_mpemba_relax` match to $< 10^{-12}$.

---

## 4. Whole-Exchange QHO–GPE Hydrodynamics & Three-Channel QFIM Decomposition

### 4.1 1D QHO with Gross–Pitaevskii Market-Impact Nonlinearity

Modeling an order-book density $\rho(x, t) = |\psi(x, t)|^2$ confined by a harmonic mean-reversion trap $V_{\mathrm{trap}}(x) = \frac{1}{2} m \omega^2 x^2$ with cubic market-impact nonlinearity $g|\psi|^2$ (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:926-985`):

$$
i\hbar \frac{\partial \psi}{\partial t} = \left(-\frac{\hbar^2}{2m}\frac{\partial^2}{\partial x^2} + \frac{1}{2}m\omega^2 x^2 + g|\psi|^2\right)\psi.
$$

Our Strang split-step Fourier solvers (`simulate_qho_gpe_market` in Python and `py_option_qho_gpe_market` with a zero-dependency radix-2 FFT in Rust) agree to $< 10^{-8}$ across $g \in \{0.0, +2.0, -1.5\}$, demonstrating repulsive defocusing ($g > 0$, $E_{\text{impact}} > 0$) versus attractive squeezing ($g < 0$, $E_{\text{impact}} < 0$, higher peak $\rho$).

### 4.2 Three-Channel Madelung–QFIM Decomposition & `SchubertQFIM` Bridge

For a 2-mode market state `MarketState2Mode` with amplitude $r = \sqrt{\rho}$ and unit-norm internal mode vector $z = (z_1, z_2) \in \mathbb{C}^2$ (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:822-914`, `1064-1107`), Lean 4 proves:

1. **Three-channel non-negativity (`three_channel_energy_bounds`):** `hydroEnergy ≥ 0`, `fisherEnergy ≥ 0`, and `qfimEnergy ≥ 0`, with `fisher_density_equiv` equating the amplitude and density Fisher forms.
2. **Complex Lagrange / Plücker-minor identity (`qfim_eq_pluckerMinor_normSq`):** On $|z_1|^2 + |z_2|^2 = 1$,

   $$
   \|z'\|^2 - |\langle z, z'\rangle|^2 = |z_1 dz_2 - z_2 dz_1|^2 = |p_{12}|^2,
   $$

   so mode-rotation friction vanishes if and only if the Plücker minor $p_{12} = 0$ (`qfim_vanishes_iff_plucker_zero`).
3. **Bridge to `Signals.SatoGrassmannian.SchubertQFIM` (`market_qfim_eq_schubert_fubiniStudy`):** Embedding $(z_1, z_2) \in \mathbb{C}^2$ into `SchubertQFIM.Plucker6` equates the 2-mode market Fubini–Study term identically with `SchubertQFIM.fubiniStudy`.

### 4.3 Dual-Schubert QFIM Nodal-Singularity-Free QHO Fitting & Implied-Volatility Smile ([Ahn et al. 2018](#ref-ahn2018))

In single-wavefunction Bohmian iGPE, excited QHO eigenstates ($n \ge 1$) possess exact nodes where $\psi_n(r_*) = 0$, causing the Bohmian quantum potential $Q \propto \nabla^2\sqrt{\rho}/\sqrt{\rho}$ to blow up. Following our Dual-Schubert $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$ formulation (`dual_schubert_market_six_channel_qfim` bridging `SchubertQFIM.dual_schubert_six_channel_decomposition`, and `plucker_regularized_qho_core_pos` bridging `Signals.DFT.pluckerRegularizedVortexCoreNormSq`), pairing an excited state $\rho_2(r) = |\psi_2(r)|^2$ (which has two nodes at $\alpha r = \pm 1/\sqrt{2}$) with the strictly positive ground state $\rho_0(r) = |\psi_0(r)|^2 > 0$ yields `dual_schubert_qho_nodal_regularity`:

$$
\rho_{\mathrm{DS}}(r) = w_0 \rho_0(r) + (1 - w_0)\rho_2(r) > 0 \quad \forall r \in \mathbb{R}, \quad w_0 \in (0, 1].
$$

Fitting $(w_0, \alpha)$ to leptokurtic mixed-$\chi$ return reference data ($w_0 = 0.88, \alpha = 1.15$, excess kurtosis $> 0$) via `py_option_fit_dual_schubert_qho` recovers the distribution to `fit_l2_err < 1e-3` with strictly positive `min_dual_schubert_density > 0` even at the exact nodes of $\psi_2$. In Lean 4, `option_qho_bohmian_nodal_blowup_vs_kahler_cushion` connects this directly to our **`QGC-C04` / `QG-ENG-5`** quantum-gravity criteria (`QuantumGravitySufficiency.naiveScalarBohmNodalCushion` vs. `QuantumTrajectories.kahlerRegularizedBohmCushion`), proving that unregularized scalar Bohmian QHO states blow up at nodes while the Kähler-regularized Dual-Schubert core remains bounded in $[0, \mathcal{N}_{\mathrm{im}}]$.

Furthermore, martingale-shifting $\rho_{\mathrm{DS}}(r - \mu_0)$ so that $\mathbb{E}[e^r] = e^{r_f T}$ and integrating against $(S_0 e^r - K)_+$ (`py_option_qho_implied_smile`) generates a genuine non-Gaussian Black–Scholes implied-volatility smile ($\sigma_{\mathrm{IV}}(85) > \sigma_{\mathrm{IV}}(100) < \sigma_{\mathrm{IV}}(115)$) without ad-hoc local-volatility parameterization. For multi-asset and early-exercise contracts, `py_option_american_put_uvm` (`american_uvm_obstacle_ordering`) projects the Rannacher Crank–Nicolson UVM scheme onto the early-exercise obstacle $(K - S)_+$, while `py_option_uvm_2d_spread` (`uvmCorr_bounds_and_plucker_psd`) solves the 2D uncertain-correlation HJB PDE with cross-gamma $\Gamma_{12}$ switching preserving $1 - \rho^2 > 0$. Finally, integrating **`MLGRU`–Jeffrey kinematics** (`mlgru_jeffrey_vol_regime_invariant`, `py_option_mlgru_jeffrey_filter` inside [`nautilus_option_adapter.py`](../sustainablefactory/nautilus_option_adapter.py)), **Pearl $\operatorname{do}(\cdot)$ vs. `JEV` robust minimax** (`macro_shock_jev_vs_do_hedging`, `py_causal_do_robust_portfolio`), and **`QCI-NCM` coarse-to-fine option surfaces** (`py_option_ncm_multiscale_surface` with `VRC` butterfly convexity $C(K_-) - 2C(K) + C(K_+) \ge 0$) provides $O(d)$ online regime updating and $O(\ell_{\text{fine}})$ arbitrage-checked surface refinement.

---

## 5. Coupled 2-Field Lord–Shulman Tensor, ICO Causal Switch, & Pearl $\operatorname{do}(\cdot)$

### 5.1 Coupled Price–Volatility Relaxation Tensor $\mathbf{T}_q(w, \eta)$

Coupling log-price $u_S$ and implied volatility $u_\sigma$ via a $2 \times 2$ Lord–Shulman relaxation tensor $\mathbf{T}_q$ and diffusivity tensor $\mathbf{D}$ (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:1117-1169`, `1270-1320`):

$$
\mathbf{T}_q(w, \eta) = \begin{pmatrix} \tau_S & (1-w)\tau_c + \eta \tau_{\mathrm{int}} \\ w\tau_c + \eta \tau_{\mathrm{int}} & \tau_\sigma \end{pmatrix}, \qquad
\mathbf{D}(w) = \begin{pmatrix} D_S & (1-w) D_c \\ w D_c & D_\sigma \end{pmatrix},
$$

splits propagation into fast ($c_+$) and slow ($c_-$) characteristic wave speeds whenever $\det(\mathbf{T}_q) > 0$ and $\mathbf{T}_q^{-1}\mathbf{D}$ has positive real eigenvalues. In the decoupled definite-causal limit ($w=1, \eta=0$), `decoupled_relaxation_tensor_matches_lordShulman_prod` bridges $\mathbf{T}_q$ directly to `Signals.DFT.lordShulmanWaveSpeedProd`.

### 5.2 ICO Phase Transition ($\mathrm{Gr}_{>0} \to \mathrm{Gr}_{\mathbb{C}} \setminus \mathrm{Gr}_{\ge 0}$) & Pearl $\operatorname{do}(\cdot)$ Restoration

Driving a $2 \times 2$ bimatrix hedging game with effective ICO coupling $\kappa_{\mathrm{eff}}(w, \eta) = \kappa_0 (4w(1-w) + \gamma\eta)$ for $\kappa_0 \in (0, 2)$ (`data/chats/Grassmannian-Nash-Equilibrium-applied.md:1337-1571`):

- **Classical interiority (`classical_stays_in_Gr_pos`):** For $\eta = 0$, $p_1(w, 0) = 2 - \kappa_0 \cdot 4w(1-w) > 0$ for all $w \in [0, 1]$, and `det_pos_definite_causal_order` proves $\det(\mathbf{T}_q) > 0$ at $w \in \{0, 1\}$.
- **ICO boundary crossing (`ico_coherence_crosses_boundary`, `det_neg_under_strong_ico`):** At balanced superposition $w = 1/2$, constructive ICO coherence $\eta > 0$ drives $p_1(1/2, \eta) < 0$ (exiting $\mathrm{Gr}_{>0}$ while $q_1$ stays positive, `ico_crossing_preserves_q1Minor`) and strong $\eta$ drives $\det(\mathbf{T}_q(1/2, \eta)) < 0$ (breaking PDE hyperbolicity).
- **Pearl $\operatorname{do}(\cdot)$ surgical restoration (`do_intervention_restores_hyperbolicity_and_Gr_pos`):** Bridging to `Signals.QuantumCausalInference.causalInterventionalDoTransfer` and `causalConfoundingBias`, applying $\operatorname{do}(S \to \sigma)$ ($w := 1, \eta := 0$) severs both observational backdoor confounding and ICO feedback, simultaneously restoring $\det(\mathbf{T}_q) > 0$ and $p_1 > 0$.

### 5.3 Observational (`JEV`) vs. Pearl $\operatorname{do}(\cdot)$-Deconfounded Robust Portfolio Allocation

Standard minimax portfolio optimization over historical/observational return matrices $R_{\mathrm{obs}} \in \mathbb{R}^{n_{\mathrm{assets}} \times n_{\mathrm{scenarios}}}$ computes **Jeffrey Evidential Value (`JEV`)** (`Signals.QuantumCausalInference.jevEvidentialExpectedUtility`), which absorbs spurious backdoor correlations (e.g., an asset appearing simultaneously high-return and low-risk in observational data due to an unmeasured liquidity or central-bank confounder $U$). When an active allocation or macro shock intervenes on the system, those backdoor treks are severed, yielding the causal interventional return matrix $R_{\mathrm{do}}$ (`cevCausalDoExpectedUtility`, `macro_shock_jev_vs_do_hedging` in [`OptionGame.lean`](../src/signals/Signals/OptionGame.lean)).

In [`quantum_minimax.rs`](../src/signals/numerical_adapter/src/quantum_minimax.rs), `solve_causal_do_robust_portfolio` (`py_causal_do_robust_portfolio`) solves the dual-LP minimax problem $\max_{w \in \Delta} \min_{q \in \Delta} w^T R q$ on *both* $R_{\mathrm{obs}}$ and $R_{\mathrm{do}}$ via `SimplexLpSolver`, returning `(jev_worst_case_return, do_worst_case_return, jev_weights, do_weights, causal_gap)`:
- **Confounding-bias detection:** A nonzero `causal_gap` (`> 0` in [`test_quantum_minimax_pyo3.py`](../tests/test_quantum_minimax_pyo3.py) on the $3 \times 3$ `ret_obs` vs. `ret_do` benchmark) quantifies the exact worst-case return over-optimism induced by observational confounding.
- **Deconfounded capital protection:** Re-weighting onto `do_weights` ($\sum_i w_i^{\mathrm{do}} = 1$) prevents over-concentration in backdoor-inflated assets prior to regime interventions.

---

## 6. Nonlinear Integrable & Conformal-Symplectic PDE Solvers from `Signals`

Extending the finite-difference baselines in Sections 2 and 4, we reuse four nonlinear and conformal-symplectic PDE solvers already formalized in [`SatoNavierStokesYoshida.lean`](../src/signals/Signals/SatoNavierStokesYoshida.lean), [`DissipativeSymplectic.lean`](../src/signals/Signals/DissipativeSymplectic.lean), and [`AKNS.lean`](../src/signals/Signals/SatoGrassmannian/AKNS.lean):

1. **Cole–Hopf Sato Multi-Shock Burgers Solver (`coleHopf_gamma_feedback_pos_and_heat`):** Bridging to `SatoNavierStokesYoshida.coleHopf_plabic_sato_burgers_shock_equivalence`, any positive multi-shock exponential $\tau$-function $\tau(x,t) = \sum_{i\in S} c_i \exp(\alpha_i x + \nu\alpha_i^2 t)$ ($c_i > 0$) solves the 1D heat equation globally, yielding an exact CFL-free solution $v(x,t) = -\frac{2\nu}{\lambda}\frac{\tau_x}{\tau}$ for $\lambda$-scaled Burgers gamma-feedback (`py_option_cole_hopf_burgers`, agreeing with Python to $< 10^{-12}$).
2. **Yoshida 4th-Order Symplectic QHO–GPE Splitting (`yoshida4_weights_sum_one`):** Replacing 2nd-order Strang splitting with the symmetric 3-stage Yoshida4 composition ($2w_1 + w_0 = 1$, `py_option_qho_gpe_yoshida4`) preserves $L^2$ mass to $< 10^{-10}$ and achieves $O(\Delta t^4)$ accuracy.
3. **Conformal-Bateman Spectral Lord–Shulman Solver (`lordShulmanBatemanDamping_pos_le_one`):** Solving $\tau_q u_{tt} + u_t = D u_{xx}$ in Fourier space with exact Bateman damping $0 < e^{-t/(2\tau_q)} \le 1$ (`py_option_lord_shulman_bateman_spectral`) separates underdamped oscillatory modes ($4 D \tau_q k^2 > 1$) from overdamped diffusive modes with zero CFL restriction.
4. **AKNS Focusing NLS Bright Soliton (`py_option_akns_nls_soliton`):** Provides an exact $g < 0$ focusing-NLS $\operatorname{sech}$ liquidity-pulse benchmark ($\|\psi\|_{L^2}^2 = 4A$, soliton velocity $2v$).

---

## 7. Literature Benchmark Criteria & Cross-Verification

To ground our Grassmannian option-game and PDE solvers against peer-reviewed benchmarks, we implement six quantitative acceptance criteria across Lean 4, Rust/`PyO3`, and Python/`SymPy`:

1. **UVM Black–Scholes–Barenblatt Butterfly ([Pooley, Forsyth & Vetzal 2003](#ref-pooley2003); [Le Floc'h 2021](#ref-lefloch2021)):** For a butterfly spread with strikes $K_1=90, K_2=100, K_3=110$, $T=0.25$, $r=0.10$, $\sigma_{\min}=0.15$, $\sigma_{\max}=0.25$, `uvmHjbVol_bounds_and_collapse` certifies $\sigma_{\mathrm{bid}}, \sigma_{\mathrm{ask}} \in [\sigma_{\min}, \sigma_{\max}]$ and constant-volatility collapse, while `py_option_uvm_bsb_butterfly` at $S_0=100$ verifies $V_{\mathrm{bid}} \le V_{\mathrm{mid}} \le V_{\mathrm{ask}}$ and reproduces the published worst-long reference `2.29769`.
2. **Telegrapher's Kac Limit & Upwind Positivity ([Ratanov 2007](#ref-ratanov2007); [Giona, Brasiello & Crescitelli 2017](#ref-giona2017)):** `kac_telegraph_diffusivity_eq_bs` proves $D = c^2/(2\lambda) = \sigma^2/2$ when $c^2 = \lambda \sigma^2$ (e.g., $\sigma=0.2, \lambda=50, c=\sqrt{2} \implies D=0.02, \tau_c=0.01$), with explicit upwind positivity $\Delta t(c/\Delta x + \lambda) \le 1$.
3. **Frey–Stremme Nonlinear Gamma-Feedback Ellipticity ([Frey & Stremme 1997](#ref-freystremme1997); [Cruz & Ševčovič 2019](#ref-cruz2019)):** `freyStremme_ellipticity_and_neg_gamma_breakdown` proves that $F'(\Gamma) = \frac{\sigma^2 S^2}{2}\frac{1 + \rho S \Gamma}{(1 - \rho S \Gamma)^3} > 0$ requires $|\rho S \Gamma| < 1$; denominator positivity $1 - \rho S \Gamma > 0$ alone fails when $\rho S \Gamma < -1$. At $(S, \Gamma, \rho, \sigma) = (100, 0.02, 0.1, 0.2)$, `py_option_frey_stremme_check` yields $\rho S \Gamma = 0.2$, $\sigma_{\mathrm{eff}} = 0.25$, and $F'(\Gamma) > 0$.
4. **Quantum Harmonic Oscillator Return Distributions ([Ahn, Choi, Dai, Sohn & Yang 2018](#ref-ahn2018); [Baaquie 2004](#ref-baaquie2004)):** While the constant-coefficient Black–Scholes Hamiltonian $H_{\mathrm{BS}}$ of Baaquie (2004) is not itself a harmonic oscillator, Ahn et al. (2018, *EPL* **120**, 38003) model mean-reverting stock returns via a QHO Schrödinger equation whose mixed-eigenstate $|\psi_n(r)|^2$ return distributions capture non-Gaussian fat tails. `ahn2018_qho_eigenenergy_and_mixture` proves $E_n = \hbar\omega(n+1/2)$ and the $n \in \{0,1\}$ second-moment law $(3/2 - w_0)/\alpha^2$, while `py_option_ahn2018_qho_mixture` verifies $E_0 = 0.5$ and $\psi_0(0) = \pi^{-1/4} \approx 0.75112554$.
5. **Markovian Mpemba Criterion ([Lu & Raz 2017](#ref-luraz2017); [Klich et al. 2019](#ref-klich2019)):** `py_option_lu_raz_mpemba` implements the 3-state Arrhenius generator ($E = (0, 0.1, 0.7)$, barriers $(1.5, 0.8, 1.2)$, $T_b=0.1, T_c=0.42, T_h=1.3$), verifying $0 > \lambda_2 > \lambda_3$ and $|a_2(T_h)| < |a_2(T_c)|$.
6. **OCB Causal Inequality Separation ([Oreshkov, Costa & Brukner 2012](#ref-oreshkov2012)):** `qho_ground_energy_and_ocb_separation` bridges to `Signals.QuantumCausalInference` to prove $p_{\mathrm{causal}} \le 3/4 < p_{\mathrm{OCB}} = (2 + \sqrt{2})/4 \approx 0.8535533906$.

---

## 8. Quantitative Benchmark Against Normal Black–Scholes

To quantify how each Grassmannian, hyperbolic, nonlinear, and QHO model differs from standard analytical and parabolic Black–Scholes, `py_option_benchmark_vs_bs` ([`option_pricing_game.rs`](../src/signals/numerical_adapter/src/option_pricing_game.rs)) and `test_benchmark_against_normal_black_scholes` ([`test_option_pricing_game_pyo3.py`](../tests/test_option_pricing_game_pyo3.py)) execute a side-by-side suite:

| Benchmark Axis | Normal Black–Scholes Baseline | Grassmannian / PDE / QHO Method | Measured Result & Separation |
| --- | --- | --- | --- |
| **UVM Butterfly ($K=90,100,110$)** | `BS(0.25)=2.9284`, `BS(0.20)=3.5254`, `BS(0.15)=4.3638` | `py_option_uvm_bsb_butterfly` ($\Gamma$-switching HJB, `4.29 ms`) | `bid=2.29758` ($-21.5\%$ below `BS(0.25)`), `ask=4.88923` ($+12.0\%$ above `BS(0.15)`) |
| **Far-Wing Tail ($\|x\|>0.45$)** | Parabolic BS PDE ($\tau_q=0$): `wing_L2 = 0.017205` (`0.020 ms`) | Hyperbolic Lord–Shulman ($\tau_q=0.05$) & Bateman Spectral (`0.027 ms`) | `0.001668` (**$10.31\times$** smaller) / `0.002008` (**$8.57\times$** smaller, CFL-free) |
| **Gamma-Feedback Liquidity** | Analytical `BS(σ=0.20) = 7.9656`; linear $\lambda=0$ `max_grad = 1.1946` | Frey–Stremme ($\sigma_{\text{eff}}=0.25$) & Burgers ($\lambda=2.0$) | `BS(0.25) = 9.9477` ($+24.9\%$); `max_grad = 4.8307` (**$4.04\times$** shock steepening) |
| **Return Distribution Tails** | Gaussian ($w_0=1.0$): excess kurtosis $= 0.0000$ | Ahn et al. (2018) QHO mixture ($w_0=0.4$) & Yoshida4 QHO–GPE | Excess kurtosis $= -0.8926$ (non-Gaussian); Yoshida4 `22.05 ms` ($L^2 = 1 \pm 10^{-10}$) |
| **Walk-Forward Backtest (`NautilusTrader`, 240 bars)** | Black–Scholes hedge: `pnl_std = 0.5605`, `CVaR95 = 1.4287` | `GrassmannianOptionHedgingStrategy` + Rannacher CN UVM (`py_option_uvm_bsb_butterfly_cn`) | `100%` UVM containment, `10` orders (`$999,909.40`), `uvm_std = 0.5100` ($-9.0\%$), `uvm_CVaR95 = 1.2954` ($-9.3\%$), `G-DDF-TEM` flux OK |

---

## 9. Epistemic Boundaries & Non-Claims

Recorded formally in `OptionGamePendingBoundary` (`defaultOptionGamePendingBoundary` in [`OptionGame.lean`](../src/signals/Signals/OptionGame.lean)):

1. **No empirical market completeness:** Algebraic super-replication bounds hold only within the stylized $2 \times 2$ payoff matrix; they do not prove market completeness or real-money arbitrage-free pricing.
2. **No physical QHO or ICO claim in financial order books:** The QHO–GPE simulator and ICO parameter $\eta$ are mathematical and numerical models of nonlinear impact and causal-order mixing, not claims of physical quantum coherence or indefinite causal order in exchanges.

---

### Scholarly References

(ref-lordshulman1967)=
- Lord, H. W., & Shulman, Y. (1967). *A generalized dynamical theory of thermoelasticity*. *J. Mech. Phys. Solids* **15**(5), 299–309.

(ref-avellaneda1995)=
- Avellaneda, M., Levy, A., & Parás, A. (1995). *Pricing and hedging derivative securities in markets with uncertain volatilities*. *Applied Mathematical Finance* **2**(2), 73–88, `https://doi.org/10.1080/13504869500000005`.

(ref-pooley2003)=
- Pooley, D. M., Forsyth, P. A., & Vetzal, K. R. (2003). *Numerical convergence properties of option pricing PDEs with uncertain volatility*. *IMA J. Numer. Anal.* **23**(2), 241–267, `https://doi.org/10.1093/imanum/23.2.241`.

(ref-lefloch2021)=
- Le Floc'h, F. (2021). *Explicit finite difference schemes for the Black–Scholes–Barenblatt equation*. `arXiv:2106.12049`.

(ref-ratanov2007)=
- Ratanov, N. (2007). *A jump telegraph model for option pricing*. *Quantitative Finance* **7**(5), 575–583, `https://doi.org/10.1080/14697680600991226`.

(ref-giona2017)=
- Giona, M., Brasiello, A., & Crescitelli, S. (2017). *Stochastic foundations of undulatory transport phenomena: Generalized Poisson–Kac processes—Part I*. *J. Phys. A* **50**, `https://doi.org/10.1088/1751-8121/aa79d4` (`arXiv:1609.07605`).

(ref-freystremme1997)=
- Frey, R., & Stremme, A. (1997). *Market volatility and feedback effects from dynamic hedging*. *Mathematical Finance* **7**(4), 351–374, `https://doi.org/10.1111/1467-9965.00036`.

(ref-cruz2019)=
- Cruz, J., & Ševčovič, D. (2019). *On solutions of a nonlinear Black–Scholes equation for illiquid markets*. `arXiv:1901.06467`.

(ref-baaquie2004)=
- Baaquie, B. E. (2004). *Quantum Finance: Path Integrals and Hamiltonians for Options and Interest Rates*. Cambridge University Press, `https://doi.org/10.1017/CBO9780511617577`.

(ref-ahn2018)=
- Ahn, K., Choi, M. Y., Dai, B., Sohn, S., & Yang, B. (2018). *Modeling stock return distributions with a quantum harmonic oscillator*. *EPL (Europhysics Letters)* **120**(3), 38003, `https://doi.org/10.1209/0295-5075/120/38003`.

(ref-luraz2017)=
- Lu, Z., & Raz, O. (2017). *Nonequilibrium thermodynamics of the Markovian Mpemba effect and its inverse*. *PNAS* **114**(20), 5083–5088, `https://doi.org/10.1073/pnas.1701264114`.

(ref-klich2019)=
- Klich, I., Raz, O., Hirschberg, O., & Vucelja, M. (2019). *The Mpemba index and anomalous relaxation*. *Phys. Rev. X* **9**, 021060, `https://doi.org/10.1103/PhysRevX.9.021060`.

(ref-oreshkov2012)=
- Oreshkov, O., Costa, F., & Brukner, Č. (2012). *Quantum correlations with no causal order*. *Nature Communications* **3**, 1092, `https://doi.org/10.1038/ncomms2076`.

(ref-pearl2009)=
- Pearl, J. (2009). *Causality: Models, Reasoning, and Inference* (2nd ed.). Cambridge University Press.

### BibTeX

```bibtex
@misc{chat_grassmannian_nash_applied,
  author       = {Turner, Wesley and Google Gemini},
  title        = {Grassmannian Nash Equilibrium applied},
  year         = {2026},
  howpublished = {AI chat log},
  note         = {Source: data/chats/Grassmannian-Nash-Equilibrium-applied.md, lines 242-1571}
}
```

### JSON-LD

```json
{
  "@context": "https://schema.org",
  "@type": "ScholarlyArticle",
  "headline": "Grassmannian Plücker-Minor Options Pricing, Hyperbolic Lord–Shulman & Nonlinear Burgers Propagation, QHO–GPE Hydrodynamics, and Quantum Causal Inference (ICO / Pearl do())",
  "isBasedOn": [
    "data/chats/Grassmannian-Nash-Equilibrium-applied.md",
    "docs/grassmannian-nash-equilibrium-plucker-qfim-paper.md",
    "docs/grassmannian-thermo-electro-magnetics-lord-shulman-paper.md",
    "docs/grassmannian-dissipative-symplectic-navier-stokes-gddftem-paper.md",
    "docs/grassmannian-multi-channel-schubert-qfim-rank-lift-g-shp-osid-simulators-paper.md"
  ],
  "dateModified": "2026-12-29"
}
```
