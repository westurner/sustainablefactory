"""Unit tests for the 3D Fusion Reactor Simulator symbolic proofs (`FCR-11`, `FCR-12`)."""

from sustainablefactory.fusion_reactor_3d import verify_fusion_reactor_3d_sympy


def test_fusion_reactor_3d_sympy_proofs():
    results = verify_fusion_reactor_3d_sympy()
    assert len(results) == 12
    for name, ok in results.items():
        assert ok, f"SymPy proof failed: {name}"
