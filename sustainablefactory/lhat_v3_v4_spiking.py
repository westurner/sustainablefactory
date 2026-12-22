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


def sympy_all_optical_lif_subthreshold():
    v_prev, f_leak, i_in = sp.symbols("v_prev f_leak i_in", real=True)
    return f_leak * v_prev + i_in


def mp_lhat_v5_classical_and_all_optical_lif(
    c: bool,
    a: bool,
    b: bool,
    cin: bool,
    v_prev: float,
    f_leak: float,
    i_in: float,
    v_th: float,
) -> dict[str, object]:
    mp.mp.dps = 45
    fredkin_out = (c, b, a) if c else (c, a, b)
    axorb = a ^ b
    sum_bit = axorb ^ cin
    carry_bit = (a and b) or (cin and axorb)
    v_mem = mp.mpf(str(f_leak)) * mp.mpf(str(v_prev)) + mp.mpf(str(i_in))
    spiked = v_mem >= mp.mpf(str(v_th))
    v_next = mp.mpf(0) if spiked else v_mem
    v5_cap = mp.mpf(480) * (mp.mpf(480) / mp.mpf(30))
    v5_eff = (v5_cap * mp.mpf(10)) / (mp.mpf(1) - mp.mpf("0.6915"))
    return {
        "fredkin_out": fredkin_out,
        "adder_sum": sum_bit,
        "adder_carry": carry_bit,
        "lif_v_next": v_next,
        "lif_spiked": spiked,
        "lhat_v5_usable_tb": v5_cap,
        "lhat_v5_effective_bf16_tb": v5_eff,
    }


def mp_lhat_v3_v4_v5_critique_metrics(
    m_depth: float,
    m_0: float,
    g_opa: float,
    g_eod: float,
    c_usable: float,
    b_bf16: float,
    b_trit: float,
    b_meta: float,
    s_sparse: float,
    n_oam_arch: int,
    n_bragg: int,
    n_pol_lambda: int,
) -> dict[str, mp.mpf | int]:
    mp.mp.dps = 45
    ratio = mp.mpf(str(m_0)) / mp.mpf(str(m_depth))
    comp_gain = (mp.mpf(str(g_opa)) * mp.mpf(str(g_eod))) * (ratio ** 2)
    bm_tb = (mp.mpf(str(c_usable)) * mp.mpf(str(b_bf16))) / (
        mp.mpf(str(b_meta)) + (mp.mpf(1) - mp.mpf(str(s_sparse))) * mp.mpf(str(b_trit))
    )
    arch_mux = int(n_oam_arch) * int(n_bragg) * int(n_pol_lambda)
    return {
        "compensated_readout_gain": comp_gain,
        "bitmap_effective_bf16_tb": bm_tb,
        "archival_mux": arch_mux,
    }
