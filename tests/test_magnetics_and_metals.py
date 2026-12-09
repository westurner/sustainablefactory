"""Symbolic (SymPy) verification suite for `Signals.MagneticsAndMetals`."""

from sustainablefactory.magnetics_and_metals import (
    evaluate_metalplantb_mcr_check_figures,
    verify_symbolic_magnetics_and_metals,
)


def test_symbolic_magnetics_and_metals_identities():
    res = verify_symbolic_magnetics_and_metals()
    assert len(res) == 11
    assert all(res.values()), f"Failed symbolic checks: {res}"


def test_metalplantb_mcr_check_figures_all_pass():
    cfs = evaluate_metalplantb_mcr_check_figures()
    assert len(cfs) == 8
    assert all(cf["passed"] for cf in cfs), f"Failed MCR check figures: {[c for c in cfs if not c['passed']]}"
