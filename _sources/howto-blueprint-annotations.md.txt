---
title: "How-To Guide: Lean 4 Blueprint Annotations (`@[blueprint]`) vs. Docstrings in `Signals`"
description: "Practical guide explaining the advantages of LeanArchitect @[blueprint] annotations, when to use them vs. plain /-- ... -/ docstrings, LaTeX/attribute best practices, and how src/signals/Makefile builds :blueprint and doc-gen4."
---

(howto-blueprint-annotations)=
# How-To Guide: Lean 4 Blueprint Annotations (`@[blueprint]`) vs. Docstrings in `Signals`

This guide explains **why** `Signals` uses `LeanArchitect` (`@[blueprint ...]`), **when** annotations are worth adding vs. skipping, **what** belongs in `/-- ... -/` Lean docstrings vs. `@[blueprint ...]` metadata, and the exact syntax conventions verified in this repository. For the complete `LeanArchitect` attribute grammar, inline proof docstrings, `blueprint_comment`, `blueprint_using`/`sorry_using`, and `#show_blueprint` commands, see [Lean Blueprint & `LeanArchitect` Docstring Syntax Reference](syntax-lean-blueprint.md).

---

## 1. What Are the Advantages of `@[blueprint]` Annotations?

`LeanArchitect` (`import Architect`) hooks into `lake build :blueprint` and `src/signals/Makefile` (`make -C src/signals blueprint`) to extract structured mathematical documentation directly from compiled Lean 4 declarations:

1. **Live Proof-Dependency Graph (`plastex` HTML & PDF):**
   LeanArchitect inspects actual Lean 4 proof terms and emits `\uses{...}`, `\lean{...}`, and `\leanok` into `.lake/build/blueprint/library/Signals.tex` and `SignalsPending.tex`. Every proved theorem renders as verified, while any `sorry` or open `Pending` obligation stands out immediately in the dependency graph.
2. **Single-Source-of-Truth LaTeX & Web Documentation:**
   Equations and statements stay synchronized with the exact Lean 4 file and symbol name—preventing prose papers and formal proofs from drifting apart.
3. **Machine-Readable `:blueprintJson` Export:**
   Downstream tooling (including Sphinx / `docindex` and our Rust blueprint importer in [lean-blueprint-rust-port-plan.md](lean-blueprint-rust-port-plan.md)) can query exact theorem labels, titles, and dependency edges without scraping Lean source files with regexes.

---

## 2. Do We *Need* `@[blueprint]` Everywhere?

**No.** Lean 4 typechecking (`lake build Signals`) and `doc-gen4` API HTML (`make -C src/signals lean-api`) work completely without `@[blueprint]`. Treat `@[blueprint]` as a **curation layer**, not mandatory boilerplate:

| Declaration Category | Add `@[blueprint]`? | Why |
|---|---|---|
| **Main physics/engineering `theorem`s & check-figure suites** (`FCR-*`, `MCR-*`, `WKF-*`, `QTF-*`, `MPE-*`, `PZ-CF-*`) | **Yes (with `title` + LaTeX `statement`)** | Anchor nodes in the blueprint graph and cross-referenced by papers. |
| **Public domain `structure` / `inductive` contracts & key `def`s** | **Yes (`def:...` label + `title`)** | Keeps the dependency graph connected from definitions to theorems. |
| **`Signals.Pending` boundaries & falsifiability theorems** | **Yes (`thm:pending-...-falsifiable`)** | Surfaces epistemic quarantine gates directly in `SignalsPending.tex`. |
| **`private` helpers, trivial `rfl`/`simp` glue, or test fixtures (`SignalsTests`)** | **Skip** | Over-annotating trivial helpers clutters the dependency graph and slows `plastex` rendering. |

---

## 3. What Goes in `/-- ... -/` Docstrings vs. `@[blueprint ...]`?

Keep the two documentation layers complementary rather than duplicating long prose in both:

| Field / Layer | Consumed By | What to Put Here | Syntax Dialect |
|---|---|---|---|
| **`/-- ... -/` Lean Docstring** | IDE hover, `doc-gen4` (`signals-api`), Lean contributors | Physical intuition, units, DOI citations, epistemic status, and Lean API usage notes | Markdown + `$...$` |
| **`@[blueprint "label" ...]`** | `LeanArchitect`, `plastex` HTML/PDF, `:blueprintJson` | Stable unique label (`def:...`, `thm:...`, `lem:...`), concise human `title`, and (for key nodes) a crisp mathematical `statement` | **LaTeX** (`$...$`, `\texttt{...}` — avoid raw Markdown backticks!) |
| **`(proof := /-- ... -/)`** | `plastex` proof block (optional) | Only when a short human-readable proof sketch adds insight beyond the Lean tactic script | LaTeX |

### Canonical Example (Good Practice)

```lean
import Architect
import Mathlib.Tactic

namespace Signals.Example

/-- Unloaded helical OAM stator resonator quality factor $Q_0 = \omega L / R_{\mathrm{loss}}$.
Units: $\omega$ in $\mathrm{rad/s}$, $L$ in $\mathrm{H}$, $R_{\mathrm{loss}}$ in $\Omega$. -/
@[blueprint "def:example-stator-unloaded-q"
  (title := "Unloaded helical OAM stator quality factor Q_0")]
def statorUnloadedQ (omega indL rLoss : ℝ) : ℝ :=
  omega * indL / rLoss

/-- Sub-threshold Zel'dovich amplification strictly increases the resonator quality factor
above $Q_0$ (Braidotti et al. 2024, doi:10.1038/s41467-024-49689-w). -/
@[blueprint "thm:example-zeldovich-q-boost"
  (title := "Sub-threshold Zel'dovich resonator Q-factor amplification")
  (statement := /-- For $\omega L > 0$, $R_{\mathrm{loss}} > 0$, $R_{\mathrm{ind}} < 0$, and
    $0 < R_{\mathrm{loss}} + R_{\mathrm{ind}}$, we have
    $Q_0 = \frac{\omega L}{R_{\mathrm{loss}}} < \frac{\omega L}{R_{\mathrm{loss}} + R_{\mathrm{ind}}}$. -/)]
theorem zeldovich_q_boost
    (omega indL rLoss rInd : ℝ)
    (hNum : 0 < omega * indL) (hSub : 0 < rLoss + rInd) (hNeg : rInd < 0) :
    statorUnloadedQ omega indL rLoss < omega * indL / (rLoss + rInd) := by
  unfold statorUnloadedQ
  exact div_lt_div_of_pos_left hNum hSub (by linarith)

end Signals.Example
```

---

## 4. Lean 4 Syntax Rules & Common Pitfalls

1. **Docstring First, Attributes Second:**
   Always place `/-- ... -/` **above** `@[blueprint ...]`. Putting a docstring after `@[blueprint ...]` is a Lean 4 syntax error.
2. **Combine `@[simp]` and `@[blueprint]` in One Bracket:**
   Lean 4 rejects stacking `@[blueprint ...]` and `@[simp]` on separate lines above a declaration. Write them together:

   ```lean
   @[simp, blueprint "lem:kpflow-coe-expcle" (title := "Coercion of expCLE to NormedSpace.exp")]
   lemma coe_expCLE ...
   ```

3. **Globally Unique Labels:**
   Every `@[blueprint "..."]` label must be unique across all modules under `src/signals/Signals/`. Prefix labels by role and module (`def:<module>-<name>`, `thm:<module>-<name>`, `lem:<module>-<name>`).
4. **LaTeX-Safe `statement` Text:**
   Inside `(statement := /-- ... -/)`, `plastex` parses the body as LaTeX—not Markdown. Use `\texttt{foo\_bar}` (escaping underscores) instead of `` `foo_bar` ``, and avoid raw unescaped `%` or `#`.
5. **Avoid Duplicate `@[blueprint]` Blocks:**
   When adding annotations via scripts or edits, always check for an existing multi-line `@[blueprint ... \n (statement := /-- ... -/)]` block above the declaration so you never emit two `@[blueprint]` attributes on the same symbol.

---

## 5. Reproducible Build & Verification Commands

```bash
# 1. Fast Lean compile check (verifies all @[blueprint] syntax & types)
cd src/signals && lake build Signals Signals.Pending

# 2. Generate LeanArchitect .tex blueprint artifacts
cd src/signals && lake build :blueprint

# 3. Build full HTML blueprint + Signals API docs (cached by SHA-256)
make -C src/signals blueprint
```
