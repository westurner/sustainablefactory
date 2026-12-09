"""SymPy verification suite for `Signals.WakefieldReactor` and Plücker/Splat collisions."""

from sustainablefactory.wakefield_reactor import verify_symbolic_wakefield_and_plucker_collisions


def test_symbolic_wakefield_and_plucker_collisions():
    res = verify_symbolic_wakefield_and_plucker_collisions()
    assert len(res) == 5
    assert all(res.values()), f"Failed symbolic checks: {res}"
