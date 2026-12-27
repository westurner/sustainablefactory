# sustainablefactory - Agent Guide

This guide holds universally applicable workflow, verification, and cost-hygiene
rules. Domain catalogs and tool-specific references live in scoped files so
every session stays focused and lean:

- **Lean / Signals build, style & DDF Modeling:**
  [`src/signals/AGENTS.md`](src/signals/AGENTS.md)
- **Signals domain model contracts & epistemic guardrails** (GPE, Atmospheric,
  Antennas/CW, NonDestructive, Homodyne, MHD, Hawking, LVP, QCI/Mpemba/NCM,
  Materials, Navier–Stokes):
  [`.github/instructions/signals-models.instructions.md`](.github/instructions/signals-models.instructions.md)
- **KiCad EDA, `kicad-happy` skills, RISC-V cores & `cannon-mask-cad`:**
  [`.github/instructions/kicad-nanolithography.instructions.md`](.github/instructions/kicad-nanolithography.instructions.md)
- **Chat citation & `.tmp/` rules:**
  [`.github/instructions/chat-citations.instructions.md`](.github/instructions/chat-citations.instructions.md),
  [`.github/instructions/use-local-tmp.instructions.md`](.github/instructions/use-local-tmp.instructions.md)

## Context, Delegation, and Model Hygiene

> **Session setup note:** `AGENTS.md` cannot switch `/model` or reasoning effort.
> For lowest cost, start mechanical runs (search, lint, routine edits, summaries)
> on **Claude Haiku 5.5** (low price tier), default `gemini-helium` to
> **`medium`** effort for standard work, and reserve **`high`** effort for hard
> proofs, subtle debugging, or ambiguous design/evidence triage.

- **Delegate broad read-only work:** Use subagents for multi-paper searches
  (`data/chats/*.md`), cross-module audits, or wide discovery; return only
  concise findings with `file:line` citations so bulk reads stay out of the main
  context. Keep single-file edits and tight debugging in the main thread.
- **Targeted reads only:** Never read multi-thousand-line chat logs or large
  Lean/Rust modules whole. Use `grep` first, then bounded `view_range` slices.
- **Keep verbose logs out of context:** Redirect long `lake build`, `cargo test`,
  `pytest`, and `make -C docs html` output to `.tmp/<name>.log` and inspect only
  the final summary and first failing module/test.
- **Verify symbols in source:** Do not rely on prose summaries for theorem or
  struct names; check the owning `.lean`, `.rs`, or `.py` file before citing.
- **Focused-first validation:** Iterate with the narrowest target
  (`lake build Signals.<Mod>`, `pytest -q <file>`, `cargo test <name>`). Run full
  `make signals_build` or `make -C docs html` once at milestone end.
- **Bound autonomous runs:** Complete one scoped milestone per run and avoid
  gratuitous `/compact` resets mid-task (which reset prompt caching).

## Research Evidence and Signals Workflow

Use the reusable workspace skills for chat-derived physics, engineering, and
process work:

- [Research evidence triage](.agents/skills/research-evidence-triage/SKILL.md)
  searches the chat corpus, deduplicates sources, captures file-and-line
  citations, checks scholarly provenance, and assigns an evidence status.
- [Signals evidence modeling](.agents/skills/signals-evidence-modeling/SKILL.md)
  maps that status to the smallest verified Signals model, Pending contract,
  process/catalog entry, focused test, and documentation update.

Keep these epistemic boundaries visible throughout every workflow:

1. Chat text is design evidence and provenance, not a measurement by itself.
2. A checked equation or type-correct record proves only the consequences of its
   supplied fields; it does not validate the material, hardware, or physical
   premise.
3. Missing units, calibration, uncertainty, loss, controls, conservation
   accounting, or reproducible data keep a result in `Signals.Pending` or
   catalog-only status.
4. Every substantive chat-derived statement in a report or catalog needs a
   directly searched source file and line reference.

For model changes, start with the owning module and a nearby test, make one
small falsifiable change, run the focused check, then run `make signals_build`
once at milestone end. If documentation changed, also run `make -C docs html`
and `git diff --check`. For long Lean builds, report the final Lake job total
and first failing module after exit instead of polling (see
[`src/signals/AGENTS.md`](src/signals/AGENTS.md)).

## Markdown Math and Table Hygiene

For MyST documents under `docs/`, prevent delimiter errors at authoring time:

- Use single-dollar delimiters for inline math: `$x^2 + y^2$`.
- Put display math on its own lines with a blank line before and after (including
  inside list items).
- In Markdown table rows starting with `|`, escape every LaTeX pipe with `\|`
  (e.g., `$\|w_A\|^2 + \|w_B\|^2$`).
- Keep math syntax examples inside fenced code blocks so scanners ignore them.

`docs/conf.py` enables MyST dollar math and AMS math. If a render issue occurs,
run the report-only fixers first and review JSON output under `.tmp/` before
rerunning with `--fix` (never run `--fix` corpus-wide unreviewed):

```bash
python3 tools/fix_markdown_table_math_pipes.py --file docs/example.md \
  --report .tmp/example-table-math-pipes.json
python3 tools/fix_markdown_display_math_spacing.py --file docs/example.md \
  --report .tmp/example-display-math-spacing.json
```

### Recommended Documentation Edit Loop

1. Edit the authoritative source (for generated chat pages, update `data/chats/`
   or transform config; never patch `docs/_build/` alone).
2. Audit each changed Markdown file with both fixers in report-only mode (for
   `docs/example.md`, use `--root docs --file docs/example.md`), writing reports
   under `.tmp/`.
3. Review each JSON report and apply `--fix` only to scoped files; do not lower
   `--inline-math-min-length` unless intentionally investigating shorter
   same-line `$$...$$` candidates.
4. Run `pytest -q tests/test_markdown_display_math_spacing.py tests/test_markdown_table_math_pipes.py`,
   then build docs logged to `.tmp/docs-html.log`:
   ```bash
   make -C docs html > .tmp/docs-html.log 2>&1 && tail -n 20 .tmp/docs-html.log
   git diff --check
   ```
   (`docs/conf.py` and `src/signals/Makefile` cache `signals-api` and
   `blueprint` and log verbose `:blueprint`/`plastex` output to
   `.tmp/signals-blueprint.log`.)
5. Inspect the affected page in a browser: confirm MathJax output, prose stays
   outside math spans, and there are no `mjx-merror` nodes or console errors.

Fix source delimiters before changing global `mathjax_path`/MathJax config.

## Lean Blueprint (`@[blueprint]`) Best Practices

See [`docs/howto-blueprint-annotations.md`](docs/howto-blueprint-annotations.md)
for the complete guide. When editing Lean 4 modules under `src/signals/Signals/`:

1. **Complementary docs:** put intuition, units, DOIs, and epistemic boundaries
   in `/-- ... -/`; put unique labels (`def:<mod>-<sym>`, `thm:<mod>-<sym>`,
   `lem:<mod>-<sym>`), concise `title`s, and LaTeX-safe
   `(statement := /-- ... -/)` in `@[blueprint]`.
2. **Signal over noise:** annotate public contracts, main theorems,
   check-figure certifications, and `Signals.Pending` falsifiability theorems;
   skip `private` helpers, trivial `rfl`/`simp` glue, and `SignalsTests`.
3. **Strict attribute syntax:** place `/-- ... -/` *before* `@[blueprint ...]`,
   combine `@[simp]` in one bracket (`@[simp, blueprint "..."]`), and avoid
   duplicate `@[blueprint ...]` blocks.
4. **Valid LaTeX statements:** escape underscores inside `\texttt{foo\_bar}`;
   avoid Markdown backticks or unescaped `%`/`#`.
5. **Verify:** run `cd src/signals && lake build Signals` (and
   `lake build :blueprint` when changing blueprint statements) plus
   `git diff --check`.

## Core Project Areas & Commands

| Area | Key Paths | Primary Commands |
| --- | --- | --- |
| **Schema & Ontology** (IOF, RDF-star) | `src/schematool/`, `schema/`, `schema/sustainable-factory.ttl`, `sustainablefactory/rdf_gen.py` | `schematool --help`, `make update_schemadir` |
| **Data Processing & Parsing** | `sustainablefactory/parser.py`, `sustainablefactory/cli.py`, `data/chats/`, `tests/test_parser.py` | `sfcli parse <file>`, `sfcli export_rdf <file> --output out.ttl`, `sfcli batch_export data/chats/ --output all.ttl` |
| **Markdown Transform & Notebooks** | `src/transform_md/`, `data/chatoverlay/chats__all/`, `docs/chats/` | `transform-md --indir data/chatoverlay/chats__all/ --outdir docs/chats/ --transform-cell-split m1 --out-format=myst,ipynb`, `make transform_md_all` |
| **Docs & Build** (Sphinx + MyST) | `docs/`, `docs/conf.py`, `docs/_build/html/`, `Makefile` | `make docs`, `make build`, `make serve` |
| **E2E Testing & CI/CD** | `e2etest.sh`, `e2e/`, `.github/workflows/`, `Dockerfile.e2e` | `./e2etest.sh --on-host`, `./e2etest.sh --in-container`, `./e2etest.sh --install` |
| **Data Aggregation & Metrics** | `tools/aggregate_technical_data.py`, `schema_inventory.json`, `schema_inventory_full.json` | `python3 tools/aggregate_technical_data.py`, `make aggregate_data` |
| **Signals / Lean & Rust Adapter** | `src/signals/`, `src/signals/Signals/`, `src/signals/numerical_adapter/` | `make signals_build` (see [`src/signals/AGENTS.md`](src/signals/AGENTS.md)) |
| **KiCad EDA & RISC-V Nanolithography** | `.agents/skills/kicad/`, `src/kicad-happy/`, `src/core-v-cores/`, `src/cheri-cva6/`, `src/cva6-cheri/`, `src/ibex/` | See [`.github/instructions/kicad-nanolithography.instructions.md`](.github/instructions/kicad-nanolithography.instructions.md) |

## Pipelines & Testing

- **Full pipeline:** `make build` (`aggregate_data` → `transform_md_all` → `docs`).
- **Chat export pipeline:** raw AI exports (`data/chats/`) → `transform-md`
  (`docs/chats/` MyST + `.ipynb`) and `sfcli` → RDF-star knowledge graph.
- **Python unit tests:** `make test` (or focused `pytest -q <test_file>` during
  iteration). Full coverage: `pytest --cov=. --cov-report=term-missing .`.
- **CI:** GitHub Actions workflows in `.github/workflows/` run builds and
  containerized Podman E2E checks.
