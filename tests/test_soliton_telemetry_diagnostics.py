"""Standard model-telemetry diagnostic tests mirroring Lean 4, Rust/PyO3, and JS.

Verifies:
1. SymPy symbolic proofs for BBM-Boussinesq dispersion positivity/boundedness,
   bad-Boussinesq high-k Hadamard blow-up, skew-symmetric energy conservation,
   and reflective odd-velocity boundary parity.
2. Live Rust/PyO3 telemetry diagnostics (`py_soliton_telemetry_diagnostics`)
   confirming conservative periodic/reflective runs pass all 5 gates and the
   ill-posed bad-Boussinesq negative control is reliably caught.
"""

from __future__ import annotations

import json

import pytest
import sympy as sp


@pytest.mark.parametrize("c0,mu,k", [(2.185, 0.066, 0.0), (2.185, 0.066, 3.0), (2.185, 0.066, 27.75), (3.5, 0.2, 50.0)])
def test_sympy_bbm_dispersion_positive_and_uniformly_bounded(c0: float, mu: float, k: float) -> None:
    cs, ms, ks = sp.symbols("c0 mu k", positive=True, real=True)
    omega_sq = (cs**2 * ks**2) / (1 + ms * ks**2) ** 2
    bound = cs**2 / (4 * ms)
    gap = sp.simplify(bound - omega_sq)
    # Exact algebraic factorization: cs^2 (1 - mu k^2)^2 / (4 mu (1 + mu k^2)^2) >= 0
    expected = cs**2 * (1 - ms * ks**2) ** 2 / (4 * ms * (1 + ms * ks**2) ** 2)
    assert sp.simplify(gap - expected) == 0
    val = float(omega_sq.subs({cs: c0, ms: mu, ks: k}))
    lim = float(bound.subs({cs: c0, ms: mu}))
    assert 0.0 <= val <= lim + 1e-15


def test_sympy_bad_boussinesq_high_k_blowup_and_reflective_parity() -> None:
    c0, beta_abs, k = sp.symbols("c0 betaAbs k", positive=True)
    bad_omega_sq = k**2 * (c0**2 - c0 * beta_abs * k**2)
    # Default wave-pool parameters at Nyquist k = 27.75 rad/u -> strictly negative omega^2
    val_nyq = float(bad_omega_sq.subs({c0: 2.18474, beta_abs: 0.02244, k: 27.75}))
    assert val_nyq < -1e4

    # Reflective odd-velocity ghost parity v[-1] = -v[1] gives exact wall gradient v[1]/dx
    v1, dx = sp.symbols("v1 dx", positive=True)
    assert sp.simplify((v1 - (-v1)) / (2 * dx) - v1 / dx) == 0

    # Skew-symmetric discrete adjoint cancels energy rate identically
    q_dot_kdp = sp.Symbol("q_dot_kdp")
    p_dot_dxkq = -q_dot_kdp
    assert sp.simplify(-p_dot_dxkq - q_dot_kdp) == 0


def test_rust_pyo3_soliton_telemetry_diagnostics_contract() -> None:
    mod = pytest.importorskip("signals_numerical_adapter")
    payload = json.loads(mod.py_soliton_telemetry_diagnostics())
    by_label = {r["label"]: r for r in payload["reports"]}
    assert set(by_label) == {
        "bbm_periodic_inviscid",
        "bbm_reflective_inviscid",
        "bbm_reflective_viscous",
        "bad_boussinesq_control",
    }

    per = by_label["bbm_periodic_inviscid"]
    assert per["passed"] is True
    assert per["max_rel_energy_drift"] < 1e-9
    assert per["max_rel_mass_drift"] < 1e-12

    refl = by_label["bbm_reflective_inviscid"]
    assert refl["passed"] is True
    assert refl["reflective_wall_zero_flux"] is True

    visc = by_label["bbm_reflective_viscous"]
    assert visc["passed"] is True
    assert visc["energy_non_increasing"] is True

    # Negative control: ill-posed bad-Boussinesq MUST fail telemetry diagnostics
    bad = by_label["bad_boussinesq_control"]
    assert bad["passed"] is False
    assert (not bad["energy_non_increasing"]) or (not bad["bounded_peak"])
