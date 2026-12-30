---
title: "Research, Validation, Backtesting, Open-Data Benchmarking, and Complexity Plan for Grassmannian Options Pricing, G-DDF-TEM, QHO-QFIM, and QCI"
description: "Execution plan for validating, walk-forward backtesting, benchmarking on open financial datasets (FRED, Stooq/Yahoo, LOBSTER, Deribit, CBOE/SPY chains), and comparing algorithmic complexities across Plücker UVM, G-DDF-TEM, G-SHP/G-SHP-OSID, Dual-Schubert QHO, and QCI."
---

(grassmannian-options-pricing-qho-qci-plan)=
# Research Plan: Validation, Backtesting, Open-Data Benchmarking, and Algorithmic Complexity for Grassmannian Options Pricing, `G-DDF-TEM`, QHO–QFIM, and QCI

**Companion Paper:** [Grassmannian Plücker-Minor Options Pricing, `G-DDF-TEM` vs. Lord–Shulman & Nonlinear Burgers Propagation, Dual-Schubert QFIM QHO Fitting, and Quantum Causal Inference](grassmannian-options-pricing-qho-qci-paper.md)  
**Primary Artifacts:** [`OptionGame.lean`](../src/signals/Signals/OptionGame.lean), [`option_pricing_game.rs`](../src/signals/numerical_adapter/src/option_pricing_game.rs), [`option_pricing_game.py`](../sustainablefactory/option_pricing_game.py), [`test_option_pricing_game_pyo3.py`](../tests/test_option_pricing_game_pyo3.py)

---

## 1. Validation Protocol (Four-Tier Verification Pyramid)

Every model extension must pass all four validation tiers before being promoted out of `OptionGamePendingBoundary`:

| Tier | Tooling & Target | Acceptance Criterion | Current Status |
| --- | --- | --- | --- |
| **1. Formal Algebra & Epistemic Contracts** | Lean 4 (`lake build Signals.OptionGame SignalsTests`) | Zero `sorry`, zero errors; all physical/market assumptions isolated in `OptionGamePendingBoundary`. | **Passed** (`8,608` jobs) |
| **2. Exact Symbolic Identities** | Python/`SymPy` (`verify_literature_criteria_sympy`, `plucker_zero_sum_2x2`) | Exact rational/symbolic equality for $2\times 2$ minors, Frey–Stremme $F'(\Gamma)$, Kac $D = c^2/(2\lambda)$, Ahn et al. (2018) moments, OCB gap. | **Passed** (`67`+ checks) |
| **3. Cross-Language Numerical Parity** | Rust/`PyO3` vs. Python/`NumPy` (`cargo test nash_equilibrium`, `pytest`) | Absolute/relative discrepancy $< 10^{-8}$ (FFT/PDE) to $< 10^{-12}$ (ODE/algebra); $L^2$ norm drift $< 10^{-10}$ for `CS-Yoshida4`. | **Passed** (`28` Rust, `80` pytest) |
| **4. Literature & Convergence Benchmarks** | Pooley–Forsyth–Vetzal (2003), Frey–Stremme (1997), Lu–Raz (2017), Ahn et al. (2018) | UVM butterfly `abs(bid - 2.29769) < 0.05` (tighten to `< 1e-3` under grid refinement); `G-SHP-OSID` $\tau_q, D$ error $< 5\%$. | **Passed** (baseline grid) |

### Next Validation Milestones
1. **Grid-Refinement Convergence Study:** Sweep $N_S \in \{121, 241, 481, 961\}$ on `py_option_uvm_bsb_butterfly` and confirm $O(\Delta S^2)$ / RKL convergence toward `2.29769` ($< 10^{-3}$).
2. **Crank–Nicolson / IMEX Upgrade for UVM BSB:** Replace explicit time-stepping in `solve_uvm_bsb_butterfly` with implicit/RKL2 stepping so large $\sigma_{\max}$ or long maturities $T \ge 1.0$ remain unconditionally stable without $O(\Delta S^2)$ CFL restriction.
3. **Multi-Asset / 2D Extension:** Extend `MarketState2Mode` and `HedgingGame2x2` to $3 \times 3$ and $4 \times 4$ multi-strike option baskets using `enumerate_plucker_nash` and `py_nash_gxc_homotopy_track`.

---

## 2. Walk-Forward Backtesting Protocol (No Look-Ahead, Regime-Aware)

To evaluate empirical hedging and pricing performance without look-ahead bias, backtests must use a **strictly causal rolling-window pipeline** at each rebalance date $t_k$:

1. **Rolling Calibration Window $[t_k - W, t_k]$ (No Future Data):**
   - **Return Distribution (Dual-Schubert QHO):** Fit $(w_0, \alpha)$ via `py_option_fit_dual_schubert_qho` to trailing $W = 252$ trading days of log-returns. Record `excess_kurtosis`, `min_dual_schubert_density > 0`, and `qfim_channel_sum`.
   - **PDE Parameters (`G-SHP-OSID`):** Identify $(\hat{\tau}_q, \hat{D})$ in one shot via `py_option_g_shp_osid_recovery` from trailing realized-variance / implied-volatility term-structure snapshots.
   - **Ellipticity & Flux Safety Gates:** Evaluate Frey–Stremme $|\rho S \Gamma| < 1$ (`py_option_frey_stremme_check`) and `G-DDF-TEM` Plücker flux ratio $|j_q| < 1$ (`py_option_gddf_tem_pde`); flag any regime where $|\rho S \Gamma| \ge 0.8$ (approaching gamma-feedback blow-up) or $|j_{\text{LS}}| \ge 1$ (ballistic overshoot).
2. **Out-of-Sample Pricing & Hedging Execution on $(t_k, t_{k+1}]$:**
   - **Vanilla & Non-Convex Spreads:** Price European calls, call spreads, and butterflies using (a) standard Black–Scholes (trailing realized/ATM vol), (b) Plücker $2\times 2$ UVM + BSB HJB (`[σ_min, σ_max]` from trailing 20-day / 252-day realized vol quantiles), and (c) `G-DDF-TEM` finite-speed hyperbolic propagation.
   - **Delta/Gamma Rebalancing:** Simulate discrete daily/hourly delta-hedging with realistic bid–ask spread & transaction-cost slippage ($5\text{–}20\text{ bps}$).
   - **Causal Intervention Audit ($\operatorname{do}(\cdot)$ vs. Conditioning):** Around scheduled macro shocks (FOMC, CPI, earnings), compare observational conditioning vs. Pearl $\operatorname{do}(\cdot)$ regime-reset (`py_option_ico_lord_shulman_nash`) on hedging error.
3. **Backtest Acceptance Metrics:**
   - **UVM Containment Rate:** Fraction of market mid-prices inside $[V_{\mathrm{bid}}^{\mathrm{UVM}}, V_{\mathrm{ask}}^{\mathrm{UVM}}]$.
   - **Tail Risk Reduction:** Out-of-sample 95% / 99% CVaR of hedging P&L and far-wing ($> 2\sigma$ OTM) pricing RMSE vs. normal Black–Scholes.
   - **Transaction-Cost-Adjusted Sharpe & Turnover:** Verify that Mpemba / `G-DDF-TEM` finite-speed damping reduces spurious wing-rebalancing turnover.

---

## 3. Open-Data Benchmarking Suite

All empirical benchmarks will use **publicly accessible, reproducible open datasets** (cached under `.tmp/` or `data/external/` during runs, never committed as large binaries):

| Dataset / Source | Coverage & Granularity | Target Model(s) & Benchmark Use |
| --- | --- | --- |
| **FRED (`VIXCLS`, `SP500`, `DTB3`, `DGS10`)** | Daily S&P 500, VIX, and US Treasury risk-free curve (`1990–present`, public CSV/API) | Risk-free rate $r(T)$ input, regime segmentation (low-vol vs. VIX $> 30$ crisis), and Landau Mpemba relaxation speed across VIX spikes. |
| **Stooq / Yahoo Finance (`^FTSE`, `^GSPC`, `SPY`, `QQQ`)** | Daily & intraday OHLCV (`1993–present`) | **Ahn et al. (2018)** FTSE/S&P return-distribution benchmark: test Dual-Schubert QHO (`n ∈ {0, 2}`) fit vs. Gaussian Black–Scholes ($w_0=1$) on fat tails and kurtosis. |
| **Deribit Public REST API (`BTC`/`ETH` Options)** | Free, unauthenticated historical & live option chains, IV surfaces, and trades | High-volatility non-Gaussian regime: stress-test **UVM BSB** containment, **Frey–Stremme** gamma-feedback ellipticity, and **`G-DDF-TEM`** flux ceiling $\|j_q\| < 1$. |
| **CBOE / Open `SPY`–`SPX` EOD Option Chains** | Strike–maturity option quotes, bid/ask, IV, Greeks | Out-of-sample butterfly ($K_1 < K_2 < K_3$) and call-spread UVM backtesting vs. Black–Scholes mid-price RMSE. |
| **LOBSTER Sample Limit Order Book Data** | Nanosecond/millisecond L2 order-book snapshots (`AAPL`, `AMZN`, `GOOG`, `INTC`, `MSFT`) | Microstructure validation of **1D QHO–GPE** (`py_option_qho_gpe_yoshida4`) order-book density $\rho(x, t)$ and **Burgers** order-flow shock steepening. |

---

## 4. Relative Algorithmic Complexities

Let $N_S$ be the spatial grid size, $N_t$ the number of time steps, $N$ the Fourier/QHO grid size, $K$ the number of Cole–Hopf/Sato modes, $M$ the number of parameter-sweep trajectories, and $m, n$ the game matrix dimensions:

| Method | Time Complexity | Space Complexity | CFL / Step Restriction | Measured Rust Runtime (Baseline) |
| --- | --- | --- | --- | --- |
| **Analytical Black–Scholes** (`bs_call_exact`) | $O(1)$ per strike | $O(1)$ | None (constant $\sigma$) | $< 0.001\text{ ms}$ |
| **Parabolic BS FD** (`solve_lord_shulman_bs`, $\tau_q=0$) | $O(N_S N_t)$ | $O(N_S)$ | $\Delta t \le \frac{1}{2}\Delta x^2 / D$ ($O(\Delta x^2)$) | `0.020 ms` ($N_S=201$) |
| **$2\times 2$ Plücker UVM** (`py_option_plucker_2x2`) | $O(1)$ (general $m\times n$: $O(\binom{m}{k}\binom{n}{k} k^3)$) | $O(1)$ | None | $< 0.001\text{ ms}$ |
| **UVM BSB HJB PDE** (`py_option_uvm_bsb_butterfly`) | $O(N_S N_t)$ | $O(N_S)$ | $\Delta t \propto \Delta S^2 / (\sigma_{\max}^2 S_{\max}^2)$ | `4.29 ms` ($N_S=241$) |
| **Conformal-Bateman Spectral LS (`G-SHP`)** (`py_option_lord_shulman_bateman_spectral`) | $O(N \log N)$ (single FFT pair) | $O(N)$ | **None (CFL-free)** | `0.027 ms` ($N=256$) |
| **Cole–Hopf Sato Multi-Shock (`G-SHP`)** (`py_option_cole_hopf_burgers`) | $O(K N_S)$ (zero time-stepping) | $O(N_S)$ | **None (CFL-free)** | $< 0.05\text{ ms}$ ($K=3, N_S=201$) |
| **Burgers Gamma-Feedback FD** (`py_option_burgers_gamma_feedback`) | $O(N_S N_t)$ | $O(N_S)$ | $\Delta t \le \min(\Delta x^2/\nu, \Delta x/\|\lambda\|)$ | $< 0.2\text{ ms}$ ($N_S=201$) |
| **QHO–GPE `CS-Yoshida4`** (`py_option_qho_gpe_yoshida4`) | $O(3 N_t N \log N)$ ($25\%$ fewer evals than `RK4`) | $O(N)$ | Symplectic $O(\Delta t^4)$; no diffusive blow-up | `22.05 ms` ($N=512, N_t=200$) |
| **Dual-Schubert QHO Fit** (`py_option_fit_dual_schubert_qho`) | $O(N_{\mathrm{grid}} N_S)$ ($20\times 21 + 30$ coords) | $O(N_S)$ | None (nodal-singularity-free) | $< 2\text{ ms}$ ($N_S=401$) |
| **`G-SHP-OSID` Recovery** (`py_option_g_shp_osid_recovery`) | $O(4 N_S N_t + 2^3)$ (**$M\times$ faster** than $M$-run RK4 sweep) | $O(N_S)$ | Weak-form $\sin^3$ (eliminates noisy $\partial_{tt}, \partial_{xx}$) | $< 1\text{ ms}$ ($N_S=161$) |

---

## 5. Phased Execution Roadmap (Implemented)

1. **Phase A (Data & `NautilusTrader` LGPL Ingestion — Implemented):** Added optional `[trading]` dependency (`nautilus_trader >= 1.231.0`) in [`pyproject.toml`](../pyproject.toml) and implemented [`sustainablefactory/nautilus_option_adapter.py`](../sustainablefactory/nautilus_option_adapter.py) with cached FRED (`VIXCLS`, `SP500`, `DTB3`), Deribit public option-chain loaders, and native `nautilus_trader.model.data.Bar` conversion.
2. **Phase B (Rannacher Crank–Nicolson UVM & $3\times 3$ Basket — Implemented):** Implemented unconditionally stable Rannacher-smoothed Crank–Nicolson UVM BSB (`solve_uvm_bsb_butterfly_cn` / `py_option_uvm_bsb_butterfly_cn`, converging to `2.29769` within `0.015` at $N_S = 481$) and $3\times 3$ multi-strike `enumerate_plucker_nash` verification.
3. **Phase C (Walk-Forward Backtest Runner & Empirical Report — Implemented):** Implemented `GrassmannianOptionHedgingStrategy` inside `nautilus_trader.backtest.engine.BacktestEngine` (`run_nautilus_walk_forward_backtest`), achieving `100%` UVM containment, `100%` Frey–Stremme ellipticity, `G-DDF-TEM` flux-ceiling compliance, and lower hedging P&L std (`0.5100` vs. `0.5605`, $-9.0\%$) and CVaR95 (`1.2954` vs. `1.4287`, $-9.3\%$) than normal Black–Scholes across `240` daily bars (`18` rebalance steps, `10` orders, `$999,909.40` ending equity).
