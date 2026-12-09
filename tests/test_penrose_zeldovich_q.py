"""Unit tests for `Signals.PenroseZeldovichQ` SymPy proofs."""

from sustainablefactory.penrose_zeldovich_q import verify_penrose_zeldovich_q_factor_model


def test_penrose_zeldovich_q_factor_model_sympy():
    res = verify_penrose_zeldovich_q_factor_model()
    assert len(res) == 8
    for name, ok in res.items():
        assert ok, f"Failed check: {name}"
