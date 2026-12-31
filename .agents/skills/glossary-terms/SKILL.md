---
name: glossary-terms
description: Fill out, normalize, and verify terms in docs/glossary.yaml using Python scripts for discovery/formatting and the LLM for writing corpus-grounded definitions.
---

# Glossary Terms Skill

Use this skill when adding, enriching, or normalizing entries in `docs/glossary.yaml` and regenerating `docs/glossary.md`.

**Division of labor:**
- **Python script**: handles deterministic, mechanical tasks — identifying target terms, gathering `rg` / `docs/acronyms_sorted.txt` corpus usages, and merging updated `definition: |` blocks into `docs/glossary.yaml` without reformatting existing entries.
- **LLM**: reads the gathered corpus usages (and performs external/Wikipedia verification as needed) and **writes the actual definitions, `synonyms`, `category`, and `wikipedia` URLs** in clear, original prose. Never use a Python script to auto-generate generic fallback definitions or copy raw markdown fragments.

## Source of Truth & Format

`docs/glossary.yaml` is the source of truth for the project glossary. Every term entry under `terms:` must follow this YAML structure:

```yaml
  <Term Key>:        # canonical label used in {term}`Term Key`
    definition: |    # required — full definition text (block scalar, 2-space/4-space indent)
      Concise, accurate definition grounded in project usage.
    synonyms: []     # optional — list of aliases/expansions (populates Meilisearch synonyms)
    abbreviation: "" # optional — e.g. "IOF" for "Industrial Ontologies Foundry"
    related: []      # optional — other term keys to cross-reference
    wikipedia: ""    # optional — verified https://en.wikipedia.org/wiki/... URL
    category: ""     # optional — must match a key in `categories`
```

Valid `categories` in `docs/glossary.yaml`:
- `knowledge-representation` (Knowledge Representation)
- `materials` (Materials & Chemistry)
- `processes` (Industrial Processes)
- `sustainability` (Sustainability Metrics)
- `formats` (Formats & Serializations)
- `software` (Software & Tools)

## Workflow

1. **Identify target terms**:
   - terms that contain any of these strings in their `definition` attr
     - `term/acronym used in project documentation`
     - `Referenced in project documentation: ...`
     - `concept or formalism used in`, 
     - `material, chemical compound, or nanoscale structure`

2. **Gather corpus usage**: Search `docs/` and `data/chats/` with `rg -m 3 -n -F "<term>" docs/ data/chats/` (and `docs/acronyms_sorted.txt` if present) to see how the term is actually used in the repository.
3. **Research & write a specific definition**:
   - Rewrite each definition in clear, original prose grounded in its `docs/` usage (and external/Wikipedia research when needed for standard scientific, engineering, or software terms).
   - Always use `definition: |` (block scalar) with 6-space indented wrapped lines.
   - Never leave any of these placeholder texts in `definition` value:
     - `term/acronym used in project documentation`
     - `Referenced in project documentation: ...`
     - `concept or formalism used in`, 
     - `material, chemical compound, or nanoscale structure`
   - Never leave raw markdown list/table fragments in `definition` value.
   - Add `synonyms` (aliases/expansions), `category`, and a verified `wikipedia:` URL where applicable.
   - Fix `synonyms` value 
4. **Preserve existing formatting**: When editing `docs/glossary.yaml`, do not reformat existing entries with `yaml.safe_dump`; preserve comments, section headers, and `definition: |` blocks.
5. **Regenerate & verify**:
   ```bash
   docindex generate-glossary
   git diff --check docs/glossary.yaml docs/glossary.md
   ```
   Optionally sync synonyms with `docindex generate-glossary --merge-synonyms src/docindex-core/src/docindex_core/synonyms.yaml`.
