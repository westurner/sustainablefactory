"""NautilusTrader (LGPL) Phase A data ingestion & Phase C walk-forward backtest
for Grassmannian options pricing, Dual-Schubert QHO fitting, Frey–Stremme
ellipticity, and G-DDF-TEM flux-ceiling diagnostics.

Follows the phased execution roadmap in
``docs/grassmannian-options-pricing-qho-qci-plan.md``.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

import httpx
import numpy as np
import pandas as pd
import signals_numerical_adapter as sna

from nautilus_trader.backtest.engine import BacktestEngine, BacktestEngineConfig
from nautilus_trader.config import LoggingConfig, StrategyConfig
from nautilus_trader.model.currencies import USD
from nautilus_trader.model.data import Bar, BarType
from nautilus_trader.model.enums import AccountType, OmsType, OrderSide
from nautilus_trader.model.identifiers import InstrumentId, TraderId, Venue
from nautilus_trader.model.objects import Money
from nautilus_trader.test_kit.providers import TestInstrumentProvider
from nautilus_trader.trading.strategy import Strategy

from sustainablefactory.option_pricing_game import bs_call


def fetch_fred_csv(
    series_id: str,
    cache_dir: str | Path = ".tmp/market_data",
    allow_network: bool = False,
) -> pd.DataFrame:
    """Load a FRED CSV series (e.g., ``VIXCLS``, ``SP500``, ``DTB3``) with local caching."""
    cdir = Path(cache_dir)
    cdir.mkdir(parents=True, exist_ok=True)
    cache_path = cdir / f"fred_{series_id}.csv"
    if not cache_path.exists() and allow_network:
        url = f"https://fred.stlouisfed.org/graph/fredgraph.csv?id={series_id}"
        resp = httpx.get(url, timeout=15.0)
        resp.raise_for_status()
        cache_path.write_text(resp.text, encoding="utf-8")
    if cache_path.exists():
        df = pd.read_csv(cache_path)
        return df
    raise FileNotFoundError(
        f"Cached FRED series not found at {cache_path}; pass allow_network=True to fetch."
    )


def fetch_deribit_option_chain(
    currency: str = "BTC",
    cache_dir: str | Path = ".tmp/market_data",
    allow_network: bool = False,
) -> list[dict[str, Any]]:
    """Load Deribit public option book summaries with local JSON caching."""
    cdir = Path(cache_dir)
    cdir.mkdir(parents=True, exist_ok=True)
    cache_path = cdir / f"deribit_{currency}_options.json"
    if not cache_path.exists() and allow_network:
        url = (
            "https://www.deribit.com/api/v2/public/get_book_summary_by_currency"
            f"?currency={currency}&kind=option"
        )
        resp = httpx.get(url, timeout=15.0)
        resp.raise_for_status()
        cache_path.write_text(resp.text, encoding="utf-8")
    if cache_path.exists():
        payload = json.loads(cache_path.read_text(encoding="utf-8"))
        return list(payload.get("result", []))
    raise FileNotFoundError(
        f"Cached Deribit chain not found at {cache_path}; pass allow_network=True to fetch."
    )


def generate_synthetic_regime_ohlcv(n_bars: int = 360, seed: int = 42) -> pd.DataFrame:
    """Generate a reproducible multi-regime fat-tailed OHLCV DataFrame for offline backtests."""
    rng = np.random.default_rng(seed)
    idx = pd.date_range("2025-01-02", periods=n_bars, freq="B", tz="UTC")
    # Regime 1: calm low-vol; Regime 2: fat-tailed stress shock; Regime 3: mean-reversion
    rets = np.empty(n_bars, dtype=float)
    for t in range(n_bars):
        if n_bars // 3 <= t < (2 * n_bars) // 3:
            # Mixture of Gaussian core + excited fat-tail shock
            sigma = 0.024 if rng.random() < 0.25 else 0.011
        else:
            sigma = 0.009
        rets[t] = rng.normal(0.0002, sigma)

    close = 100.0 * np.exp(np.cumsum(rets))
    open_p = np.concatenate([[100.0], close[:-1]])
    spread = np.abs(rets) * 0.5 + 0.002
    high = np.maximum(open_p, close) * (1.0 + spread)
    low = np.minimum(open_p, close) * (1.0 - spread)
    vol = rng.integers(500_000, 2_500_000, size=n_bars).astype(float)
    return pd.DataFrame(
        {"open": open_p, "high": high, "low": low, "close": close, "volume": vol},
        index=idx,
    )


def wrangle_nautilus_bars(df: pd.DataFrame, bar_type: BarType, instrument: Any) -> list[Bar]:
    """Convert an OHLCV DataFrame into native NautilusTrader ``Bar`` objects."""
    bars: list[Bar] = []
    for ts, row in df.iterrows():
        ts_ns = int(pd.Timestamp(ts).value)
        bars.append(
            Bar(
                bar_type=bar_type,
                open=instrument.make_price(float(row["open"])),
                high=instrument.make_price(float(row["high"])),
                low=instrument.make_price(float(row["low"])),
                close=instrument.make_price(float(row["close"])),
                volume=instrument.make_qty(float(row["volume"])),
                ts_event=ts_ns,
                ts_init=ts_ns,
            )
        )
    return bars


class GrassmannianOptionHedgingConfig(StrategyConfig, frozen=True):
    instrument_id: InstrumentId
    bar_type: BarType
    lookback: int = 60
    rebalance_interval: int = 10
    trade_size: int = 10


class GrassmannianOptionHedgingStrategy(Strategy):
    """Strictly causal walk-forward strategy running inside NautilusTrader ``BacktestEngine``."""

    def __init__(self, config: GrassmannianOptionHedgingConfig) -> None:
        super().__init__(config)
        self.closes: list[float] = []
        self.records: list[dict[str, Any]] = []
        self.target_pos: int = 0
        self.jeffrey_vol: float = 0.18

    def on_start(self) -> None:
        self.subscribe_bars(self.config.bar_type)

    def on_bar(self, bar: Bar) -> None:
        s_now = float(bar.close.as_double())
        self.closes.append(s_now)
        n = len(self.closes)
        if n < self.config.lookback + 1:
            return
        if (n - self.config.lookback) % self.config.rebalance_interval != 0:
            return

        # Strictly causal trailing window [t_k - W, t_k]
        window = np.asarray(self.closes[-(self.config.lookback + 1) :], dtype=float)
        log_rets = np.diff(np.log(window))
        ann_vol = float(np.std(log_rets) * np.sqrt(252.0))
        sig_min = max(0.08, 0.75 * ann_vol)
        sig_max = max(sig_min + 0.04, 1.35 * ann_vol)

        # 0. Online MLGRU-Jeffrey regime belief update (zero clamping)
        j_filt = sna.py_option_mlgru_jeffrey_filter([ann_vol], 0.65, self.jeffrey_vol, sig_min, sig_max)
        self.jeffrey_vol = float(j_filt["final_vol"])

        # 1. Dual-Schubert QHO fit on standardized trailing return histogram
        z_rets = log_rets / max(float(np.std(log_rets)), 1e-6)
        r_grid = np.linspace(-4.0, 4.0, 81)
        counts, edges = np.histogram(z_rets, bins=r_grid, density=True)
        centers = 0.5 * (edges[:-1] + edges[1:])
        qho_fit = sna.py_option_fit_dual_schubert_qho(centers.tolist(), counts.tolist())

        # 2. UVM Crank-Nicolson BSB butterfly bounds vs. analytical Black-Scholes
        k1, k2, k3 = 0.9 * s_now, s_now, 1.1 * s_now
        bsb = sna.py_option_uvm_bsb_butterfly_cn(
            s_now, k1, k2, k3, 0.04, 0.25, sig_min, sig_max, 241, 80, 2.0 * s_now
        )
        bsb_up = sna.py_option_uvm_bsb_butterfly_cn(
            s_now * 1.01, k1, k2, k3, 0.04, 0.25, sig_min, sig_max, 241, 80, 2.0 * s_now
        )
        bsb_dn = sna.py_option_uvm_bsb_butterfly_cn(
            s_now * 0.99, k1, k2, k3, 0.04, 0.25, sig_min, sig_max, 241, 80, 2.0 * s_now
        )
        bs_mid = (
            bs_call(s_now, k1, 0.04, ann_vol, 0.25)
            - 2.0 * bs_call(s_now, k2, 0.04, ann_vol, 0.25)
            + bs_call(s_now, k3, 0.04, ann_vol, 0.25)
        )
        bs_up = (
            bs_call(s_now * 1.01, k1, 0.04, ann_vol, 0.25)
            - 2.0 * bs_call(s_now * 1.01, k2, 0.04, ann_vol, 0.25)
            + bs_call(s_now * 1.01, k3, 0.04, ann_vol, 0.25)
        )
        bs_dn = (
            bs_call(s_now * 0.99, k1, 0.04, ann_vol, 0.25)
            - 2.0 * bs_call(s_now * 0.99, k2, 0.04, ann_vol, 0.25)
            + bs_call(s_now * 0.99, k3, 0.04, ann_vol, 0.25)
        )
        ds_fd = 0.01 * s_now
        delta_bs = (bs_up - bs_dn) / (2.0 * ds_fd)
        gamma_bs = (bs_up - 2.0 * bs_mid + bs_dn) / (ds_fd * ds_fd)
        uvm_up_mid = 0.5 * (bsb_up["bid_price"] + bsb_up["ask_price"])
        uvm_dn_mid = 0.5 * (bsb_dn["bid_price"] + bsb_dn["ask_price"])
        delta_uvm = (uvm_up_mid - uvm_dn_mid) / (2.0 * ds_fd)

        # 3. Data-driven Frey-Stremme ellipticity & G-DDF-TEM flux-ceiling check
        fs = sna.py_option_frey_stremme_check(ann_vol, s_now, 0.05, gamma_bs)
        d_bar = max(1e-4, 0.5 * ann_vol * ann_vol)
        shock_amp = max(0.5, float(np.max(np.abs(z_rets))))
        gddf = sna.py_option_gddf_tem_pde(0.05, d_bar, 0.4, shock_amp, 0.10, 121, 2.0)

        # 4. Submit delta-rebalance order via NautilusTrader
        desired_pos = int(round(-delta_uvm * self.config.trade_size))
        diff = desired_pos - self.target_pos
        if diff != 0:
            side = OrderSide.BUY if diff > 0 else OrderSide.SELL
            qty = self.cache.instrument(self.config.instrument_id).make_qty(abs(diff))
            order = self.order_factory.market(
                instrument_id=self.config.instrument_id,
                order_side=side,
                quantity=qty,
            )
            self.submit_order(order)
            self.target_pos = desired_pos

        self.records.append(
            {
                "spot": s_now,
                "ann_vol": ann_vol,
                "jeffrey_vol": self.jeffrey_vol,
                "uvm_bid": bsb["bid_price"],
                "bs_mid": bs_mid,
                "uvm_ask": bsb["ask_price"],
                "contained": bsb["bid_price"] <= bs_mid <= bsb["ask_price"],
                "qho_excess_kurtosis": qho_fit["excess_kurtosis"],
                "min_dual_schubert_density": qho_fit["min_dual_schubert_density"],
                "frey_stremme_elliptic": fs["is_elliptic"],
                "gddf_flux_ok": gddf["gddf_max_flux_ratio"] < 1.0,
                "delta_bs": delta_bs,
                "delta_uvm": delta_uvm,
            }
        )


def run_nautilus_walk_forward_backtest(n_bars: int = 240, seed: int = 42) -> dict[str, Any]:
    """Run a full causal walk-forward backtest using NautilusTrader ``BacktestEngine``."""
    venue = Venue("XNAS")
    instrument = TestInstrumentProvider.equity(symbol="SPY", venue=venue.value)
    bar_type = BarType.from_str(f"{instrument.id}-1-DAY-LAST-EXTERNAL")

    df = generate_synthetic_regime_ohlcv(n_bars=n_bars, seed=seed)
    bars = wrangle_nautilus_bars(df, bar_type=bar_type, instrument=instrument)

    config = BacktestEngineConfig(
        trader_id=TraderId("G-OPT-001"),
        logging=LoggingConfig(log_level="ERROR"),
    )
    engine = BacktestEngine(config=config)
    engine.add_venue(
        venue=venue,
        oms_type=OmsType.NETTING,
        account_type=AccountType.MARGIN,
        base_currency=USD,
        starting_balances=[Money(1_000_000, USD)],
    )
    engine.add_instrument(instrument)
    engine.add_data(bars)

    strat = GrassmannianOptionHedgingStrategy(
        config=GrassmannianOptionHedgingConfig(
            instrument_id=instrument.id,
            bar_type=bar_type,
            lookback=60,
            rebalance_interval=10,
            trade_size=100,
        )
    )
    engine.add_strategy(strat)
    engine.run()

    recs = strat.records
    containment = float(np.mean([1.0 if r["contained"] else 0.0 for r in recs])) if recs else 0.0
    elliptic_frac = float(np.mean([1.0 if r["frey_stremme_elliptic"] else 0.0 for r in recs])) if recs else 0.0
    gddf_ok = all(r["gddf_flux_ok"] for r in recs) if recs else False
    min_ds_rho = min(r["min_dual_schubert_density"] for r in recs) if recs else 0.0

    # Compute hedging step-to-step proxy P&L variance & CVaR(95%)
    spots = np.array([r["spot"] for r in recs], dtype=float)
    bs_mids = np.array([r["bs_mid"] for r in recs], dtype=float)
    uvm_mids = np.array([0.5 * (r["uvm_bid"] + r["uvm_ask"]) for r in recs], dtype=float)
    deltas_bs = np.array([r["delta_bs"] for r in recs], dtype=float)
    deltas_uvm = np.array([r["delta_uvm"] for r in recs], dtype=float)
    if len(spots) > 1:
        ds = np.diff(spots)
        bs_pnl = np.diff(bs_mids) - deltas_bs[:-1] * ds
        uvm_pnl = np.diff(uvm_mids) - deltas_uvm[:-1] * ds
        bs_std = float(np.std(bs_pnl))
        uvm_std = float(np.std(uvm_pnl))
        bs_cvar95 = float(-np.mean(np.sort(bs_pnl)[: max(1, len(bs_pnl) // 20)]))
        uvm_cvar95 = float(-np.mean(np.sort(uvm_pnl)[: max(1, len(uvm_pnl) // 20)]))
    else:
        bs_std = uvm_std = bs_cvar95 = uvm_cvar95 = 0.0

    orders_count = len(engine.cache.orders())
    account = engine.portfolio.account(venue)
    ending_balance_usd = (
        float(account.balance_total(USD).as_double()) if account is not None else 1_000_000.0
    )
    engine.dispose()

    return {
        "bars_processed": len(bars),
        "rebalance_steps": len(recs),
        "orders_submitted": orders_count,
        "ending_balance_usd": ending_balance_usd,
        "uvm_containment_rate": containment,
        "frey_stremme_elliptic_fraction": elliptic_frac,
        "gddf_flux_ceiling_respected": gddf_ok,
        "min_dual_schubert_density": min_ds_rho,
        "bs_hedging_pnl_std": bs_std,
        "uvm_hedging_pnl_std": uvm_std,
        "bs_cvar_95": bs_cvar95,
        "uvm_cvar_95": uvm_cvar95,
    }
