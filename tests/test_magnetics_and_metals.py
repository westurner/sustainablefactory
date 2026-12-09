"""Symbolic (SymPy) verification suite for `Signals.MagneticsAndMetals`."""

from sustainablefactory.magnetics_and_metals import verify_symbolic_magnetics_and_metals


def test_symbolic_magnetics_and_metals_identities():
    res = verify_symbolic_magnetics_and_metals()
    assert len(res) == 5
    assert all(res.values()), f"Failed symbolic checks: {res}"
