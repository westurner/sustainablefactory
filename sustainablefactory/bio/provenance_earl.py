"""
W3C PROV-O + W3C EARL + QUDT JSON-LD Provenance Emitter
Links BIO-QCI-03 (QCI-GXC + MRA-PNO) artifacts to BIO-QCI-08 (Gr-qscGRN) perturbations.
"""
import hashlib
import json
import platform
import sys
import uuid
from datetime import datetime, timezone
from pathlib import Path

JSONLD_CONTEXT = {
    "prov": "http://www.w3.org/ns/prov#",
    "earl": "http://www.w3.org/ns/earl#",
    "dcterms": "http://purl.org/dc/terms/",
    "qudt": "http://qudt.org/schema/qudt/",
    "unit": "http://qudt.org/vocab/unit/",
    "xsd": "http://www.w3.org/2001/XMLSchema#",
    "bioqci": "https://westurner.github.io/sustainablefactory/ns/bio-qci#",
    "prov:startedAtTime": {"@type": "xsd:dateTime"},
    "prov:endedAtTime": {"@type": "xsd:dateTime"},
    "dcterms:date": {"@type": "xsd:dateTime"},
    "qudt:numericValue": {"@type": "xsd:double"},
}

def _sha256_canonical(obj: object) -> str:
    raw = json.dumps(obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return "sha256:" + hashlib.sha256(raw).hexdigest()

def build_multiscale_prov_earl_graph(
    *,
    dataset_label: str,
    artifact_root: str | None,
    tf_gene: str,
    target_genes: list[str] | None,
    ddg_kcal_mol: float,
    kd_ratio: float,
    occupancy_ratio: float,
    jeffrey_efficiency: float,
    stiefel_error: float,
    rank_k: int,
    n_genes: int,
    elapsed_ms: float,
    delta_expression: dict[str, float],
    started_at: str,
    ended_at: str,
) -> dict:
    run_id = uuid.uuid4().hex[:12]
    base = f"urn:bio-qci:run:{run_id}"

    agent_id = f"{base}:agent:cli"
    act_03_id = f"{base}:activity:bio-qci-03"
    ent_03_id = f"{base}:entity:ddg-bind"
    ent_ds_id = f"{base}:entity:scrna-dataset"
    act_08_id = f"{base}:activity:bio-qci-08"
    ent_08_id = f"{base}:entity:grn-perturbation"

    ddg_payload = {"ddg_kcal_mol": ddg_kcal_mol, "kd_ratio": kd_ratio}
    pert_payload = {
        "tf_gene": tf_gene,
        "target_genes": target_genes,
        "occupancy_ratio": occupancy_ratio,
        "jeffrey_efficiency": jeffrey_efficiency,
        "stiefel_error": stiefel_error,
        "delta_expression": delta_expression,
    }

    # Evaluate EARL check figures
    checks = [
        (
            "bioqci:CheckFigure_BIO-QCI-03_FiniteDDG",
            abs(ddg_kcal_mol) < 50.0,
            f"ddG_bind = {ddg_kcal_mol:+.4f} kcal/mol (kd_ratio = {kd_ratio:.4f}x)",
            ent_03_id,
        ),
        (
            "bioqci:CheckFigure_BIO-QCI-08_StiefelOrthogonality",
            stiefel_error < 1e-12,
            f"||W' W'^H - I_k||_F = {stiefel_error:.3e} (threshold < 1e-12)",
            ent_08_id,
        ),
        (
            "bioqci:CheckFigure_BIO-QCI-08_OccupancyPositive",
            occupancy_ratio > 0.0,
            f"Hill occupancy ratio rho = {occupancy_ratio:.4f}",
            ent_08_id,
        ),
    ]

    earl_assertions = []
    for idx, (test_uri, passed, info, subject_id) in enumerate(checks):
        earl_assertions.append(
            {
                "@id": f"{base}:earl:assertion:{idx}",
                "@type": "earl:Assertion",
                "earl:assertedBy": {"@id": agent_id},
                "earl:subject": {"@id": subject_id},
                "earl:test": {"@id": test_uri},
                "earl:result": {
                    "@type": "earl:TestResult",
                    "earl:outcome": {"@id": "earl:passed" if passed else "earl:failed"},
                    "dcterms:date": ended_at,
                    "earl:info": info,
                },
            }
        )

    graph = [
        {
            "@id": agent_id,
            "@type": ["prov:SoftwareAgent", "earl:Assertor"],
            "dcterms:title": "run_multiscale_epigenetic_grn.py",
            "bioqci:pythonVersion": sys.version.split()[0],
            "bioqci:platform": platform.platform(),
        },
        {
            "@id": act_03_id,
            "@type": "prov:Activity",
            "dcterms:title": "BIO-QCI-03: QCI-GXC + MADNESS MRA-PNO + Tequila Binding Calculation",
            "prov:wasAssociatedWith": {"@id": agent_id},
            "prov:startedAtTime": started_at,
            "bioqci:artifactRoot": artifact_root or "synthetic_6e_6o_proxy",
        },
        {
            "@id": ent_03_id,
            "@type": ["prov:Entity", "qudt:QuantityValue"],
            "dcterms:title": "Zif268-5mCpG Binding Free-Energy Shift (ddG_bind)",
            "prov:wasGeneratedBy": {"@id": act_03_id},
            "qudt:numericValue": ddg_kcal_mol,
            "qudt:unit": {"@id": "unit:KiloCAL-PER-MOL"},
            "bioqci:kdRatio": kd_ratio,
            "bioqci:digest": _sha256_canonical(ddg_payload),
        },
        {
            "@id": ent_ds_id,
            "@type": "prov:Entity",
            "dcterms:title": f"QuantumGRN Pearson-Residual scRNA-seq Matrix ({dataset_label})",
            "bioqci:geneCount": n_genes,
            "bioqci:grassmannRank": rank_k,
        },
        {
            "@id": act_08_id,
            "@type": "prov:Activity",
            "dcterms:title": "BIO-QCI-08: Gr-qscGRN Lüders-Jeffrey Epigenetic Perturbation",
            "prov:wasAssociatedWith": {"@id": agent_id},
            "prov:used": [{"@id": ent_03_id}, {"@id": ent_ds_id}],
            "prov:startedAtTime": started_at,
            "prov:endedAtTime": ended_at,
            "bioqci:wallClockMs": round(elapsed_ms, 3),
        },
        {
            "@id": ent_08_id,
            "@type": "prov:Entity",
            "dcterms:title": f"Single-Cell Epigenetic Perturbation Table (TF={tf_gene})",
            "prov:wasGeneratedBy": {"@id": act_08_id},
            "prov:wasDerivedFrom": [{"@id": ent_03_id}, {"@id": ent_ds_id}],
            "bioqci:tfGene": tf_gene,
            "bioqci:targetGenes": target_genes or "ALL_PROMOTERS",
            "bioqci:occupancyRatio": occupancy_ratio,
            "bioqci:jeffreyEfficiency": jeffrey_efficiency,
            "bioqci:stiefelError": stiefel_error,
            "bioqci:deltaExpression": delta_expression,
            "bioqci:digest": _sha256_canonical(pert_payload),
        },
        *earl_assertions,
    ]

    return {"@context": JSONLD_CONTEXT, "@graph": graph}

def write_prov_earl_jsonld(path: Path, graph_doc: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(graph_doc, indent=2) + "\n", encoding="utf-8")
