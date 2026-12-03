"""W3C PROV-O + EARL JSON-LD provenance emitter verification tests (BIO-4)."""

import json
from pathlib import Path

from sustainablefactory.bio.provenance_earl import (
    build_multiscale_prov_earl_graph,
    write_prov_earl_jsonld,
)


def test_prov_earl_jsonld_structure_and_roundtrip(tmp_path):
    doc = build_multiscale_prov_earl_graph(
        dataset_label="synthetic_nfkb_7gene",
        artifact_root=None,
        tf_gene="NFKB1",
        target_genes=["RELA", "NFKBIA"],
        ddg_kcal_mol=1.15,
        kd_ratio=6.45,
        occupancy_ratio=0.18,
        jeffrey_efficiency=0.82,
        stiefel_error=1.2e-15,
        rank_k=4,
        n_genes=7,
        elapsed_ms=42.5,
        delta_expression={"NFKB1": -0.45, "RELA": -0.22, "NFKBIA": -0.18},
        started_at="2026-12-03T00:00:00+00:00",
        ended_at="2026-12-03T00:00:01+00:00",
    )
    out = tmp_path / "bio_qci_prov.jsonld"
    write_prov_earl_jsonld(out, doc)
    loaded = json.loads(out.read_text())

    assert "@context" in loaded and "@graph" in loaded
    types = set()
    for node in loaded["@graph"]:
        t = node.get("@type")
        if isinstance(t, list):
            types.update(t)
        elif isinstance(t, str):
            types.add(t)
    assert "prov:Activity" in types
    assert "earl:Assertion" in types
    assert Path("sustainablefactory/bio/bio_qci_provenance_shapes.ttl").exists()
