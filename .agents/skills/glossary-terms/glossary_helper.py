#!/usr/bin/env python3
"""Helper script for the glossary-terms skill.

Handles deterministic tasks:
  - find-targets: identify incomplete/missing terms and gather rg / acronyms_sorted.txt contexts
  - merge: merge LLM-authored definitions into docs/glossary.yaml preserving definition: | format
"""
import argparse
import csv
import json
import subprocess
import textwrap
from collections import defaultdict
from pathlib import Path

import yaml

PLACEHOLDER_PHRASES = (
    "concept or formalism used in",
    "Term/acronym used in project documentation",
    "Referenced in project documentation:",
    "material, chemical compound, or nanoscale structure",
)

BOOL_KEYS = {"on", "off", "yes", "no", "true", "false", "y", "n"}


def yaml_key(k) -> str:
    if isinstance(k, bool):
        k = "ON" if k else "OFF"
    k = str(k)
    if k.lower() in BOOL_KEYS or any(c in k for c in ":#{}[]&*!|>'\"%@`") or k.strip() != k:
        return yaml.safe_dump(k, default_flow_style=True).strip().rstrip("\n...")
    return k


def gather_contexts(terms: list[str], sorted_csv: Path, search_dirs: list[str]) -> dict[str, list[str]]:
    sorted_map: dict[str, list[tuple[str, int]]] = defaultdict(list)
    if sorted_csv.exists():
        with sorted_csv.open(newline="") as f:
            for row in csv.DictReader(f):
                ml = row["match_lower"].strip()
                if len(sorted_map[ml]) < 3:
                    sorted_map[ml].append((row["file"].strip(), int(row["lineno"])))

    out: dict[str, list[str]] = {}
    for term in terms:
        ctxs: list[str] = []
        for fp, ln in sorted_map.get(term.lower(), []):
            try:
                lines = Path(fp).read_text(errors="replace").splitlines()
                if 1 <= ln <= len(lines):
                    ctxs.append(f"{fp}:{ln}: {lines[ln - 1].strip()[:220]}")
            except OSError:
                pass
        if not ctxs:
            try:
                res = subprocess.check_output(
                    ["rg", "-m", "3", "-n", "-F", term, *search_dirs],
                    text=True, stderr=subprocess.DEVNULL, timeout=5,
                )
                ctxs = [line[:220] for line in res.strip().splitlines()[:3]]
            except Exception:
                pass
        out[term] = ctxs
    return out


def cmd_find_targets(args: argparse.Namespace) -> None:
    g = yaml.safe_load(Path(args.glossary).read_text())
    terms = g.get("terms", {})
    targets = [
        str(k) for k, v in terms.items()
        if isinstance(v, dict) and any(p in v.get("definition", "") for p in PLACEHOLDER_PHRASES)
    ]
    ctxs = gather_contexts(targets, Path(args.sorted_csv), args.search_dirs)
    payload = [{"term": t, "contexts": ctxs.get(t, [])} for t in targets]
    Path(args.output).parent.mkdir(parents=True, exist_ok=True)
    Path(args.output).write_text(json.dumps(payload, indent=2))
    print(f"Found {len(targets)} target terms; wrote contexts to {args.output}")


def cmd_merge(args: argparse.Namespace) -> None:
    updates = json.loads(Path(args.input).read_text())
    text = Path(args.glossary).read_text()
    marker = "  # ── Acronyms & Technical Terms (from acronyms_todo.txt) ─────────────────"
    if marker in text:
        head_text, tail_text = text.split(marker, 1)
        head_text = head_text.rstrip("\n")
        tail_terms = (yaml.safe_load("terms:\n" + tail_text) or {}).get("terms", {})
    else:
        head_text = text.rstrip("\n")
        tail_terms = {}

    for k, v in updates.items():
        tail_terms[k] = v

    lines = [head_text, "", marker, ""]
    for k, v in tail_terms.items():
        lines.append(f"  {yaml_key(k)}:")
        defn = " ".join(str(v.get("definition", "")).split())
        lines.append("    definition: |")
        for w in textwrap.wrap(defn, width=74) or [""]:
            lines.append(f"      {w}")
        syns = v.get("synonyms") or []
        syns_str = yaml.safe_dump(syns, default_flow_style=True, allow_unicode=True).strip() if syns else "[]"
        lines.append(f"    synonyms: {syns_str}")
        if v.get("wikipedia"):
            lines.append(f"    wikipedia: {v['wikipedia']}")
        if v.get("category"):
            lines.append(f"    category: {v['category']}")
        lines.append("")

    Path(args.glossary).write_text("\n".join(lines))
    print(f"Merged {len(updates)} entries into {args.glossary}")


def main() -> None:
    p = argparse.ArgumentParser(description="Glossary terms helper")
    sub = p.add_subparsers(dest="cmd", required=True)

    ft = sub.add_parser("find-targets", help="Find incomplete terms and gather corpus contexts")
    ft.add_argument("--glossary", default="docs/glossary.yaml")
    ft.add_argument("--sorted-csv", default="docs/acronyms_sorted.txt")
    ft.add_argument("--search-dirs", nargs="+", default=["docs/", "data/chats/"])
    ft.add_argument("--output", default=".tmp/target_contexts.json")
    ft.set_defaults(func=cmd_find_targets)

    mg = sub.add_parser("merge", help="Merge LLM-authored definitions into glossary.yaml")
    mg.add_argument("--glossary", default="docs/glossary.yaml")
    mg.add_argument("--input", required=True, help="JSON file mapping term -> {definition, synonyms, wikipedia, category}")
    mg.set_defaults(func=cmd_merge)

    args = p.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
