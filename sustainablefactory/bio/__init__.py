"""Quantum Biological Simulation (`sustainablefactory.bio`) subpackage.

Re-exports the Python biological simulation engines (`BIO-QCI-03`, `05`, `07`,
`08`, W3C PROV-O/EARL provenance) alongside the Rust/PyO3 `signals_numerical_adapter.bio`
bindings (`BIO-QCI-01`, `02`, `04`, `06`, `14`) when compiled.
"""

from sustainablefactory.bio.davydov_akns_sato import SatoAknsDavydovSolver
from sustainablefactory.bio.gr_qscgrn import GrQscGRN
from sustainablefactory.bio.gr_qscgrn_epigenetic import (
    EpigeneticGrQscGRN,
    EpigeneticPerturbationResult,
    ddg_to_occupancy_ratio,
)
from sustainablefactory.bio.provenance_earl import (
    build_multiscale_prov_earl_graph,
    write_prov_earl_jsonld,
)

try:
    from signals_numerical_adapter import bio as rust_bio
except ImportError:  # pragma: no cover
    rust_bio = None

__all__ = [
    "EpigeneticGrQscGRN",
    "EpigeneticPerturbationResult",
    "GrQscGRN",
    "SatoAknsDavydovSolver",
    "build_multiscale_prov_earl_graph",
    "ddg_to_occupancy_ratio",
    "rust_bio",
    "write_prov_earl_jsonld",
]
