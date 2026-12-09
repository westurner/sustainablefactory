"""Unit tests for `Signals.MultipartiteEntanglement` SymPy & 45-digit mpmath proofs (`MPE-01`–`MPE-05`)."""

from sustainablefactory.multipartite_entanglement import (
    verify_multipartite_entanglement_and_entropy_siphoning,
)


def test_multipartite_entanglement_and_entropy_siphoning_sympy():
    res = verify_multipartite_entanglement_and_entropy_siphoning()
    assert len(res) == 12
    for name, ok in res.items():
        assert ok, f"Failed check: {name}"
