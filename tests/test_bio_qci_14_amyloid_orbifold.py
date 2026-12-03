"""BIO-QCI-14: 80 Layer-Group Orbifold G-EBR cross-beta amyloid polymorph tests."""

import pytest
import signals_numerical_adapter as sna


@pytest.mark.parametrize("seq,expected_parallel", [("GNNQQNY", True), ("KLVFFA", False)])
def test_bio_qci_14_amyloid_orbifold_gebr(seq, expected_parallel):
    solver = sna.bio.AmyloidOrbifoldGEBR(lr=0.04, max_iters=80)
    polymorphs = solver.enumerate_polymorphs(seq)
    assert len(polymorphs) == 8
    energies = [p.energy_kcal_mol for p in polymorphs]
    assert energies == sorted(energies)
    for p in polymorphs:
        assert p.klein_residual < 1e-12
        assert p.stiefel_error < 1e-12
        assert p.equivariance_err < 1e-12
    assert polymorphs[0].is_parallel is expected_parallel
