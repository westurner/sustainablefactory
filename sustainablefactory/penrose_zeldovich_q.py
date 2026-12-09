"""SymPy symbolic verification for `Signals.PenroseZeldovichQ` (`PZ-1` – `PZ-5` Q-factor model)."""

from __future__ import annotations

import sympy as sp


def verify_penrose_zeldovich_q_factor_model() -> dict[str, bool]:
    om, ind_l, r_loss, r_load, r0, m_mode, big_om = sp.symbols(
        "omega L R_loss R_load R0 m Omega", positive=True
    )
    r_ind = r0 * (om - m_mode * big_om) / om
    q0 = om * ind_l / r_loss
    q_eff = om * ind_l / (r_loss + r_ind)
    q_l = om * ind_l / (r_loss + r_load)

    # 1. Exact Q_eff / Q_0 amplification identity
    q_ratio_ok = sp.simplify(q_eff / q0 - 1 / (1 + r_ind / r_loss)) == 0

    # 2. Exact superradiant self-oscillation threshold Omega_crit = (omega / m) * (1 + R_loss / R_0)
    om_crit = sp.solve(sp.Eq(r_loss + r_ind, 0), big_om)[0]
    om_crit_ok = sp.simplify(om_crit - (om / m_mode) * (1 + r_loss / r0)) == 0

    # 3. Loaded extraction Q_L < Q_0 for R_load > 0
    ql_lt_q0_ok = sp.simplify(q0 - q_l).is_positive is True

    # 4. Engineering gain Q_eng = eta_grid * (Q_plasma + 1) - 1
    eta_g, q_p = sp.symbols("eta_g Q_p", positive=True)
    q_eng = eta_g * (q_p + 1) - 1
    dq_deta_pos = sp.diff(q_eng, eta_g).is_positive is True
    q_p_be = sp.solve(sp.Eq(q_eng, 0), q_p)[0]
    breakeven_ok = sp.simplify(q_p_be - (1 / eta_g - 1)) == 0

    return {
        "pz_q_factor_amplification_ratio": q_ratio_ok,
        "pz_superradiant_threshold_omega_crit": om_crit_ok,
        "pz_loaded_ql_lt_q0": ql_lt_q0_ok,
        "pz_q_eng_increases_with_eta_grid": dq_deta_pos,
        "pz_q_eng_breakeven_identity": breakeven_ok,
    }
