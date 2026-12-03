"""BIO-QCI-02, BIO-QCI-04, and BIO-QCI-05 parameterized pytest check-figure suite."""

import numpy as np
import pytest
import signals_numerical_adapter as sna

from sustainablefactory.bio.davydov_akns_sato import SatoAknsDavydovSolver


@pytest.mark.parametrize("m_probes,expected_id", [(1, False), (2, False), (3, False), (4, True), (6, True)])
def test_bio_qci_02_osid_zero_one_law(m_probes, expected_id):
    n, k = 12, 4
    engine = sna.bio.QciOsidGrnEngine(n, k)
    a_true = np.zeros((n, n), dtype=float)
    for r, s in enumerate([2.4, 1.7, 1.1, 0.8]):
        a_true[r, r] = s

    x = np.zeros((n, m_probes), dtype=float)
    for p in range(m_probes):
        x[p, p] = 1.0
    y = a_true @ x

    identifiable, crit_k, _ = engine.check_zero_one_threshold(x.ravel().tolist(), m_probes)
    assert crit_k == k
    assert identifiable is expected_id

    a_hat = np.array(
        engine.recover_grn_operator(x.ravel().tolist(), y.ravel().tolist(), m_probes, 1e-9)
    ).reshape(n, n)
    rel_err = np.linalg.norm(a_hat - a_true) / np.linalg.norm(a_true)
    if expected_id:
        assert rel_err < 1e-7
    else:
        assert rel_err > 0.20


def test_bio_qci_04_mpemba_folding_crossover():
    audit = sna.bio.py_run_mpemba_hairpin_benchmark(12, 0.8, 0.15, 0.01, 300, 200)
    assert audit.trace_err < 1e-5
    assert audit.hermiticity_err < 1e-5
    assert audit.trap_overlap_after < 0.15 * audit.trap_overlap_before
    assert audit.mpemba_crossover is True


def test_bio_qci_05_davydov_akns_two_soliton_invariants():
    lams = [-0.35 + 0.65j, 0.35 + 0.55j]
    solver = SatoAknsDavydovSolver(lambdas=lams, norms=[1.0 + 0.0j, 1.0 + 0.0j])
    x = np.linspace(-18.0, 18.0, 1800)

    psi0, tau0, strain0 = solver.evaluate_field(x, t=0.0)
    psi5, tau5, _ = solver.evaluate_field(x, t=5.0)

    n0 = float(np.trapezoid(np.abs(psi0) ** 2, x))
    n5 = float(np.trapezoid(np.abs(psi5) ** 2, x))
    expected_norm = 4.0 * (0.65 + 0.55)

    assert abs(n0 - expected_norm) < 5e-3
    assert abs(n5 - n0) < 1e-4
    assert float(np.min(tau0)) >= 1.0 - 1e-9
    assert float(np.min(tau5)) >= 1.0 - 1e-9
    assert 1e-12 <= float(np.max(strain0)) <= 5e-11
