"""Parametrized SymPy + 45-digit mpmath + Rust/PyO3 parity tests for
LHAT-v3, LHAT-v4, and the Spiking Photonic Soliton Bus (`Signals.SolitonBus`)."""

from __future__ import annotations

import math
import pytest
import sympy as sp
import signals_numerical_adapter as sna

from sustainablefactory.lhat_v3_v4_spiking import (
    mp_lhat_v3_v4_capacity_and_opa,
    mp_lhat_v5_classical_and_all_optical_lif,
    mp_photonic_spiking_soliton_bus_metrics,
    mp_spiking_brain_ncm_energy_and_qfim_step,
    sympy_all_optical_lif_subthreshold,
    sympy_lhat_cascaded_shg_opa_gain,
    sympy_lhat_generation_capacity_tb,
    sympy_photonic_sa_transmission,
    sympy_qfim_weighted_steering_step,
)


def test_sympy_exact_identities():
    cap_expr = sympy_lhat_generation_capacity_tb()
    c_base, m_depth, m_0 = sp.symbols("c_base m_depth m_0", positive=True)
    assert cap_expr.subs({c_base: 480, m_depth: 120, m_0: 30}) == 1920
    assert cap_expr.subs({c_base: 480, m_depth: 240, m_0: 30}) == 3840

    gain_expr = sympy_lhat_cascaded_shg_opa_gain()
    r1, r2 = sp.symbols("r1 r2", real=True)
    assert sp.simplify(gain_expr.subs({r1: sp.log(4) / 2, r2: sp.log(4) / 2})) == 16

    sa_expr = sympy_photonic_sa_transmission()
    i_pulse = sp.Symbol("i_pulse", positive=True)
    alpha_ns, q0, i_sat = sp.symbols("alpha_ns q0 i_sat", positive=True)
    dsa = sp.simplify(sp.diff(sa_expr, i_pulse))
    assert dsa.subs({alpha_ns: sp.Rational(5, 100), q0: sp.Rational(2, 10), i_sat: 1, i_pulse: 2}) > 0

    qfim_expr = sympy_qfim_weighted_steering_step()
    eta, grad, g_fs = sp.symbols("eta grad g_fs", nonzero=True)
    assert sp.simplify(qfim_expr.subs({g_fs: 4 * g_fs}) / qfim_expr) == sp.Rational(1, 4)


@pytest.mark.parametrize(
    "m_depth,rho_comp,s_sparse,r1,r2,expected_cap,expected_gain",
    [
        (30.0, 10.0, 0.35, 0.0, 0.0, 480.0, 1.0),
        (60.0, 10.0, 0.35, math.log(4.0) / 2.0, 0.0, 960.0, 4.0),
        (120.0, 10.0, 0.6915, math.log(4.0) / 2.0, math.log(4.0) / 2.0, 1920.0, 16.0),
        (240.0, 10.0, 0.6915, math.log(4.0) / 2.0, math.log(4.0) / 2.0, 3840.0, 16.0),
    ],
)
def test_lhat_v3_v4_capacity_and_opa_parity(
    m_depth, rho_comp, s_sparse, r1, r2, expected_cap, expected_gain
):
    rust_res = sna.py_lhat_v3_v4_capacity_and_opa(
        480.0, m_depth, 30.0, rho_comp, s_sparse, r1, r2
    )
    mp_res = mp_lhat_v3_v4_capacity_and_opa(
        480.0, m_depth, 30.0, rho_comp, s_sparse, r1, r2
    )
    assert abs(rust_res["capacity_tb"] - expected_cap) < 1e-12
    assert abs(rust_res["cascaded_opa_gain"] - expected_gain) < 1e-12
    for key in ("capacity_tb", "effective_bf16_tb", "cascaded_opa_gain"):
        assert abs(rust_res[key] - float(mp_res[key])) < 1e-10


@pytest.mark.parametrize(
    "i_pulse,g_pos,g_ndr,n_emit,bw_thz",
    [
        (0.0, 0.1, 0.3, 10.0, 15.0),
        (2.0, 0.1, 0.3, 100.0, 30.0),
        (5.0, 0.05, 0.25, 250.0, 50.0),
    ],
)
def test_photonic_spiking_soliton_bus_parity(i_pulse, g_pos, g_ndr, n_emit, bw_thz):
    rust_res = sna.py_photonic_spiking_soliton_bus_metrics(
        0.05, 0.2, i_pulse, 1.0, g_pos, g_ndr, 100_000.0, 100.0, n_emit, 1.0, bw_thz, 50.0
    )
    mp_res = mp_photonic_spiking_soliton_bus_metrics(
        0.05, 0.2, i_pulse, 1.0, g_pos, g_ndr, 100_000.0, 100.0, n_emit, 1.0, bw_thz, 50.0
    )
    assert rust_res["rtd_ndr_conductance"] < 0.0
    assert rust_res["wdm_channels"] == mp_res["wdm_channels"]
    for key in (
        "sa_transmission",
        "rtd_ndr_conductance",
        "pcm_contrast_ratio",
        "dicke_spike_power",
    ):
        assert abs(rust_res[key] - float(mp_res[key])) < 1e-10


@pytest.mark.parametrize(
    "s_spike,k_levels,l_tokens,m_chips_ratio,eta,grad,g_fs",
    [
        (0.6915, 8.0, 128.0, 0.8, 0.1, 2.0, 0.5),
        (0.35, 16.0, 1024.0, 0.8, 0.05, -1.5, 0.25),
    ],
)
def test_spiking_brain_ncm_energy_and_qfim_parity(
    s_spike, k_levels, l_tokens, m_chips_ratio, eta, grad, g_fs
):
    rust_res = sna.py_spiking_brain_ncm_energy_and_qfim_step(
        s_spike, k_levels, l_tokens, m_chips_ratio, eta, grad, g_fs
    )
    mp_res = mp_spiking_brain_ncm_energy_and_qfim_step(
        s_spike, k_levels, l_tokens, m_chips_ratio, eta, grad, g_fs
    )
    for key in ("active_fraction", "seq_energy_ratio", "qfim_step"):
        assert abs(rust_res[key] - float(mp_res[key])) < 1e-12


@pytest.mark.parametrize(
    "c,a,b,cin,v_prev,f_leak,i_in,v_th",
    [
        (False, True, False, True, 0.5, 0.8, 0.1, 1.0),
        (True, True, False, True, 0.5, 0.8, 0.6, 1.0),
        (True, True, True, False, 0.25, 0.9, 0.2, 1.0),
        (False, False, True, True, 0.9, 0.95, 0.2, 1.0),
    ],
)
def test_lhat_v5_classical_and_all_optical_lif_parity(
    c, a, b, cin, v_prev, f_leak, i_in, v_th
):
    rust_res = sna.py_lhat_v5_classical_and_all_optical_lif(
        c, a, b, cin, v_prev, f_leak, i_in, v_th
    )
    mp_res = mp_lhat_v5_classical_and_all_optical_lif(
        c, a, b, cin, v_prev, f_leak, i_in, v_th
    )
    assert rust_res["fredkin_out"] == mp_res["fredkin_out"]
    assert rust_res["adder_sum"] == mp_res["adder_sum"]
    assert rust_res["adder_carry"] == mp_res["adder_carry"]
    assert rust_res["lif_spiked"] == mp_res["lif_spiked"]
    assert abs(rust_res["lif_v_next"] - float(mp_res["lif_v_next"])) < 1e-12
    assert abs(rust_res["lhat_v5_usable_tb"] - 7680.0) < 1e-12
    assert rust_res["lhat_v5_effective_bf16_tb"] > 248_000.0

    lif_expr = sympy_all_optical_lif_subthreshold()
    vp, fl, ii = sp.symbols("v_prev f_leak i_in", real=True)
    if not rust_res["lif_spiked"]:
        assert abs(float(lif_expr.subs({vp: v_prev, fl: f_leak, ii: i_in})) - rust_res["lif_v_next"]) < 1e-12


@pytest.mark.parametrize(
    "m_depth,g_opa,g_eod,expected_gain,c_usable,n_bragg,expected_mux",
    [
        (30.0, 1.0, 1.0, 1.0, 480.0, 30, 3000),
        (60.0, 4.0, 1.0, 1.0, 960.0, 60, 6000),
        (120.0, 16.0, 1.0, 1.0, 1920.0, 120, 12000),
        (240.0, 16.0, 1.0, 0.25, 3840.0, 240, 24000),
        (240.0, 16.0, 4.0, 1.0, 3840.0, 240, 24000),
        (480.0, 16.0, 1.0, 0.0625, 7680.0, 480, 48000),
        (480.0, 16.0, 16.0, 1.0, 7680.0, 480, 48000),
    ],
)
def test_lhat_v3_v4_v5_critique_metrics_parity(
    m_depth, g_opa, g_eod, expected_gain, c_usable, n_bragg, expected_mux
):
    from sustainablefactory.lhat_v3_v4_spiking import mp_lhat_v3_v4_v5_critique_metrics

    rust_res = sna.py_lhat_v3_v4_v5_critique_metrics(
        m_depth, 30.0, g_opa, g_eod, c_usable, 16.0, 1.6, 1.0, 0.6915, 10, n_bragg, 10
    )
    mp_res = mp_lhat_v3_v4_v5_critique_metrics(
        m_depth, 30.0, g_opa, g_eod, c_usable, 16.0, 1.6, 1.0, 0.6915, 10, n_bragg, 10
    )
    assert abs(rust_res["compensated_readout_gain"] - expected_gain) < 1e-12
    assert abs(rust_res["compensated_readout_gain"] - float(mp_res["compensated_readout_gain"])) < 1e-12
    assert abs(rust_res["bitmap_effective_bf16_tb"] - float(mp_res["bitmap_effective_bf16_tb"])) < 1e-10
    assert rust_res["archival_mux"] == expected_mux
    assert rust_res["archival_mux"] == mp_res["archival_mux"]
