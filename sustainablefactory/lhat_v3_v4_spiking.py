"""Symbolic (SymPy) and 45-digit mpmath verification for LHAT-v3, LHAT-v4,
and the Spiking Photonic Soliton Bus (`Signals.SolitonBus`)."""

from __future__ import annotations

import mpmath as mp
import sympy as sp

mp.mp.dps = 45


def sympy_lhat_generation_capacity_tb():
    c_base, m_depth, m_0 = sp.symbols("c_base m_depth m_0", positive=True)
    return c_base * (m_depth / m_0)


def sympy_lhat_cascaded_shg_opa_gain():
    r1, r2 = sp.symbols("r1 r2", real=True)
    return sp.exp(2 * r1 + 2 * r2)


def sympy_photonic_sa_transmission():
    alpha_ns, q0, i_pulse, i_sat = sp.symbols(
        "alpha_ns q0 i_pulse i_sat", positive=True
    )
    return 1 - alpha_ns - q0 / (1 + i_pulse / i_sat)


def sympy_qfim_weighted_steering_step():
    eta, grad, g_fs = sp.symbols("eta grad g_fs", nonzero=True)
    return (eta * grad) / (4 * g_fs)


def mp_lhat_v3_v4_capacity_and_opa(
    c_base: float,
    m_depth: float,
    m_0: float,
    rho_comp: float,
    s_sparse: float,
    r1: float,
    r2: float,
) -> dict[str, mp.mpf]:
    mp.mp.dps = 45
    cap = mp.mpf(str(c_base)) * (mp.mpf(str(m_depth)) / mp.mpf(str(m_0)))
    eff = (cap * mp.mpf(str(rho_comp))) / (mp.mpf(1) - mp.mpf(str(s_sparse)))
    gain = mp.exp(2 * mp.mpf(str(r1)) + 2 * mp.mpf(str(r2)))
    return {
        "capacity_tb": cap,
        "effective_bf16_tb": eff,
        "cascaded_opa_gain": gain,
    }


def mp_photonic_spiking_soliton_bus_metrics(
    alpha_ns: float,
    q0: float,
    i_pulse: float,
    i_sat: float,
    g_pos: float,
    g_ndr: float,
    r_amorph: float,
    r_cryst: float,
    n_emit: float,
    p_single: float,
    bw_thz: float,
    ch_spacing_ghz: float,
) -> dict[str, mp.mpf | int]:
    mp.mp.dps = 45
    t_sa = mp.mpf(1) - mp.mpf(str(alpha_ns)) - mp.mpf(str(q0)) / (
        mp.mpf(1) + mp.mpf(str(i_pulse)) / mp.mpf(str(i_sat))
    )
    g_eff = mp.mpf(str(g_pos)) - mp.mpf(str(g_ndr))
    c_pcm = mp.mpf(str(r_amorph)) / mp.mpf(str(r_cryst))
    p_sr = (mp.mpf(str(n_emit)) ** 2) * mp.mpf(str(p_single))
    wdm = int(mp.floor((mp.mpf(str(bw_thz)) * 1000) / mp.mpf(str(ch_spacing_ghz))))
    return {
        "sa_transmission": t_sa,
        "rtd_ndr_conductance": g_eff,
        "pcm_contrast_ratio": c_pcm,
        "dicke_spike_power": p_sr,
        "wdm_channels": wdm,
    }


def mp_spiking_brain_ncm_energy_and_qfim_step(
    s_spike: float,
    k_levels: float,
    l_tokens: float,
    m_chips_ratio: float,
    eta: float,
    grad: float,
    g_fs: float,
) -> dict[str, mp.mpf]:
    mp.mp.dps = 45
    act = mp.mpf(1) - mp.mpf(str(s_spike))
    seq_e = (mp.mpf(str(k_levels)) / mp.mpf(str(l_tokens))) * mp.mpf(
        str(m_chips_ratio)
    )
    step = (mp.mpf(str(eta)) * mp.mpf(str(grad))) / (4 * mp.mpf(str(g_fs)))
    return {
        "active_fraction": act,
        "seq_energy_ratio": seq_e,
        "qfim_step": step,
    }
