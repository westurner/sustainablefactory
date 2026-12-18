---
title: "Lean Blueprint & LeanArchitect Docstring Syntax Reference"
description: "Authoritative wiki reference for LeanArchitect (@[blueprint], proof docstrings, blueprint_comment, blueprint_using / sorry_using, #show_blueprint) and leanblueprint LaTeX/MyST integration in the Signals Lean 4 library."
---

(syntax-lean-blueprint)=
# Lean Blueprint & `LeanArchitect` Docstring Syntax Reference

This wiki page documents the exact Lean 4 syntax implemented by [`LeanArchitect`](https://github.com/hanwenzhu/LeanArchitect) (`import Architect`) as installed in `src/signals/.lake/packages/LeanArchitect/Architect/` and consumed by `leanblueprint` (`plastex`) and `lake build :blueprint` in `src/signals/`.

For high-level curation policy (when to annotate vs. skip, and how to separate `/-- ... -/` API docstrings from `@[blueprint]` statements), see the companion guide [How-To Guide: Lean 4 Blueprint Annotations (`@[blueprint]`) vs. Docstrings in `Signals`](howto-blueprint-annotations.md).

---

## 1. Architecture: Four Documentation Channels in a Lean 4 File

`LeanArchitect` distinguishes four distinct documentation channels inside a `.lean` module:

| Channel | Lean 4 Syntax | Stored In | Rendered By | Markup Dialect |
| :--- | :--- | :--- | :--- | :--- |
| **1. API Docstring** | `/-- ... -/` directly above `@[blueprint]` | Lean `docStringExt` | IDE hover, `doc-gen4` (`signals-api`) | Markdown + `$...$` |
| **2. Blueprint Node Attribute** | `@[blueprint "label" (title := ...) (statement := /-- ... -/) ...]` | `Architect.blueprintExt` | `lake build :blueprint` $\to$ `.tex` / `plastex` HTML & PDF / `:blueprintJson` | **LaTeX** |
| **3. Inline Proof Docstring** | `/-- ... -/` immediately before a tactic inside `by ...` | `Architect.proofDocStringExt` | Default `\begin{proof}...\end{proof}` body when `(proof := ...)` is omitted | **LaTeX** |
| **4. Module Narrative Comment** | `blueprint_comment /-- ... -/` (top-level command) | `Architect.moduleBlueprintDocExt` | Emitted verbatim in declaration-range order by `\inputleanmodule{Module}` | **LaTeX** |

> **Important:** Standard Lean API docstrings (`/-- ... -/` above a declaration) do **not** populate the blueprint statement. Blueprint statements, titles, and proof text come exclusively from `(statement := /-- ... -/)`, `(title := ...)`, `(proof := /-- ... -/)`, inline tactic proof docstrings, and `blueprint_comment /-- ... -/`.

---

## 2. Exact `@[blueprint]` Attribute Grammar

From `Architect/Attribute.lean`, the complete grammar of the `blueprint` attribute is:

```text
blueprint_attr    ::= "blueprint" "?"? (str)? (blueprint_option)*
blueprint_option  ::= "(" (
      "statement"   " := " plainDocComment
    | "hasProof"    " := " ("true" | "false")
    | "proof"       " := " plainDocComment
    | "uses"        " := " blueprint_uses
    | "proofUses"   " := " blueprint_uses
    | "title"       " := " (plainDocComment | str)
    | "notReady"    " := " ("true" | "false")
    | "discussion"  " := " num
    | "latexEnv"    " := " str
    | "latexLabel"  " := " str
  ) ")"
blueprint_uses    ::= "[" ( "-"? (ident | str) ),* "]"
```

### Option Reference

| Option | Type / Syntax | Default | Semantics & Emitted LaTeX |
| :--- | :--- | :--- | :--- |
| Positional `"label"` or `(latexLabel := "...")` | String literal | Lean declaration name (`Name.toString`) | Sets `\label{...}` and artifact filename `<label>.tex`. Multiple declarations sharing the same label are merged into one node with `\lean{decl1,decl2}`. |
| `(title := "...")` or `(title := /-- ... -/)` | String literal or `/-- ... -/` | `none` | Optional theorem/definition title: `\begin{<env>}[<title>]`. |
| `(statement := /-- ... -/)` | `plainDocComment` | `""` | Body of the statement environment (`\begin{theorem}...\end{theorem}` or `\begin{definition}...\end{definition}`). |
| `(hasProof := true \| false)` | Boolean | `proof.isSome \|\| wasOriginallyTheorem` | Controls whether a separate `\begin{proof}...\end{proof}` block is emitted. Theorems default to `true`; `def`/`structure`/`inductive` default to `false`. |
| `(proof := /-- ... -/)` | `plainDocComment` | Concatenated inline proof docstrings | Explicit LaTeX proof body. Overrides any inline tactic proof docstrings on that declaration. |
| `(uses := [...])` | List of `ident`, `-ident`, `"label"`, `-"label"` | Inferred from declaration type | Adds or subtracts (`-`) statement-level `\uses{...}` dependencies. |
| `(proofUses := [...])` | List of `ident`, `-ident`, `"label"`, `-"label"` | Inferred from declaration value | Adds or subtracts (`-`) proof-level `\uses{...}` dependencies. |
| `(latexEnv := "...")` | String literal | `"theorem"` if `hasProof`, else `"definition"` | LaTeX environment name (e.g., `"lemma"`, `"proposition"`, `"corollary"`, `"remark"`, `"definition"`, `"theorem"`). |
| `(notReady := true \| false)` | Boolean | `false` | Emits `\notready` into the node, marking it as not ready for formalization in the dependency graph. |
| `(discussion := 123)` | Natural number | `none` | Emits `\discussion{123}` linking to a GitHub issue number. |
| `@[blueprint? ...]` | Attribute macro | `trace := false` | Enables `trace.blueprint` debug logging showing the elaborated `Architect.Node` structure in Lean's infoview. |

> **Global-only constraint:** `blueprint` must be a global attribute (`@[blueprint ...]`, never `@[local blueprint ...]`), and runs at `.afterCompilation`.

---

## 3. Inline Proof Docstrings (`tacticDocComment`)

Implemented in `Architect/Tactic.lean`, any `/-- ... -/` placed immediately before a tactic inside a `by` proof block is captured into `proofDocStringExt`:

```lean
@[blueprint "thm:example-add-comm"
  (title := "Commutativity of addition")
  (statement := /-- For all $a, b \in \mathbb{N}$, $a + b = b + a$. -/)]
theorem add_comm_example (a b : Nat) : a + b = b + a := by
  induction b with
  | zero =>
    /-- The base case follows directly from $a + 0 = a$ and $0 + a = a$. -/
    simp
  | succ b ih =>
    /-- The inductive step applies the induction hypothesis and associativity. -/
    omega
```

### Rules and Edge Cases for Inline Proof Docstrings

1. **Concatenation:** Multiple inline proof docstrings inside the same proof are joined in elaboration order with `"\n\n"`.
2. **Precedence:** If the attribute explicitly supplies `(proof := /-- ... -/)`, that explicit proof text takes precedence over inline proof docstrings.
3. **Must precede a tactic:** The syntax is `docComment:plainDocComment t:tactic`. A trailing `/-- ... -/` with no tactic after it is a syntax error (this design prevents Mathlib's `unusedTactic` linter from flagging proof docstrings).
4. **No private declarations:** `Architect/Tactic.lean` throws `"cannot have proof docstrings in private names"` if used inside a `private theorem`.

---

## 4. Module Narrative Comments (`blueprint_comment`)

Implemented in `Architect/Command.lean` and ordered by `Architect/Content.lean`:

```lean
blueprint_comment /--
\subsection{Step 1: Anomaly Cancellation on the Diagonal Sector}
We pair opposite-chirality Sato Grassmannian sectors $\mathrm{Gr}_{\mathbb{C}}(2,4) \times \mathrm{Gr}_{\mathbb{C}}(2,4)^\vee$
so that the chiral Schwinger 2-cocycle cancels identically on the diagonal.
-/
```

When a LaTeX blueprint document includes an entire module via `\inputleanmodule{Signals.QuantumGravity.TwistorAnomalySplit}`, `LeanArchitect` sorts all `@[blueprint]` nodes and `blueprint_comment` blocks by source declaration position (`BlueprintContent.order`) and emits them in exact top-to-bottom file order. This allows a Lean file to read as a self-contained **formal logical argument** with narrative transitions between definitions, lemmas, and theorems.

---

## 5. Dependency Inference, `blueprint_using`, and `sorry_using`

### Automatic Inference (`Architect/CollectUsed.lean`)

When `lake build :blueprint` runs, `LeanArchitect` traverses the elaborated type and proof term of each tagged constant (similar to `collectAxioms`):

- **Statement dependencies (`\uses{...}` in the statement environment):** All `@[blueprint]`-tagged constants transitively referenced by the declaration's **type**.
- **Proof dependencies (`\uses{...}` in the proof environment):** All `@[blueprint]`-tagged constants transitively referenced by the declaration's **value/proof**, minus those already in the statement uses (except `sorryAx`).
- **Readiness (`\leanok`):** Emitted automatically whenever `sorryAx` does **not** appear in the collected constants for that part.
- **Mathlib status (`\mathlibok`):** Emitted automatically whenever every declaration attached to a label resides in a module prefixed by `Init`, `Lean`, `Std`, `Batteries`, or `Mathlib`.

### Manual Dependency Overrides

- **Add or exclude via attribute options:**
  ```lean
  @[blueprint "thm:b"
    (uses := [def_a, "external:label", -helper_to_hide])
    (proofUses := [lem_x, -trivial_lem])]
  theorem B : ...
  ```
- **Declare dependencies inside a tactic proof (`Architect/Tactic.lean`):**
  - `blueprint_using [a, b]` injects `a` and `b` into the proof term so they appear in `\uses{...}` without changing the goal.
  - `sorry_using [a, b]` (usable as either a tactic or term) acts like `sorry` while recording `a` and `b` as proof dependencies so the blueprint dependency graph remains complete before a proof is finished.
- **Suppressing unknown constant errors:** If `uses` or `proofUses` references a constant not yet imported, `set_option blueprint.ignoreUnknownConstants true` turns the error off.

---

## 6. Multi-Declaration Nodes & Upstreamed Mathlib Results

### Merging Multiple Lean Declarations into One Blueprint Node

Assign the exact same `"latex-label"` to multiple declarations:

```lean
@[blueprint "thm:pair" (title := "Paired theorem") (statement := /-- Both parts hold. -/)]
theorem part_one : ...

@[blueprint "thm:pair"]
theorem part_two : ...
```

`LeanArchitect` emits a single artifact file with `\lean{part_one,part_two}`, merges their `\uses{...}` sets, and emits `\leanok` only if **all** merged declarations are sorry-free. For `@[to_additive]`, use `@[to_additive (attr := blueprint "thm:b")]`.

### Tagging Imported or Upstreamed Constants

Use Lean's standalone `attribute` command:

```lean
attribute [blueprint "thm:my-upstream-result"
  (title := "Upstreamed result")
  (statement := /-- Statement in LaTeX. -/)] Mathlib.Path.To.my_result
```

---

## 7. Interactive Inspection Commands

From `Architect/Output.lean`, inspect generated LaTeX or JSON directly inside any `.lean` file (e.g., during authoring in VS Code):

| Command | Output |
| :--- | :--- |
| `#show_blueprint` | Logs the generated LaTeX for every node and the module header in the current file |
| `#show_blueprint my_theorem` | Logs the generated LaTeX for the Lean constant `my_theorem` |
| `#show_blueprint "thm:my-label"` | Logs the generated LaTeX for all declarations sharing `"thm:my-label"` |
| `#show_blueprint_json` | Logs the JSON array for the entire current module |
| `#show_blueprint_json my_theorem` | Logs the JSON object for `my_theorem` |
| `#show_blueprint_json "thm:my-label"` | Logs the JSON object(s) for `"thm:my-label"` |

---

## 8. Lean 4 & LaTeX Authoring Rules (Checklist)

1. **Docstring before attributes:** Always place `/-- ... -/` *above* `@[blueprint ...]`.
2. **Single attribute bracket for combined attributes:** Write `@[simp, blueprint "lem:..."]`, never stacked `@[simp]` / `@[blueprint]` on separate lines.
3. **LaTeX-only inside `statement`, `proof`, `title`, and `blueprint_comment`:**
   - Use `$...$` for inline math and `\[ ... \]` or `\begin{equation*} ... \end{equation*}` for display math.
   - Use `\texttt{my\_symbol}` (escaped underscores) rather than Markdown backticks `` `my_symbol` ``.
   - Escape literal `%`, `#`, `&`, and `_` in prose (`\%`, `\#`, `\&`, `\_`).
   - Use `\cref{label}` or `\ref{label}` to cross-reference other blueprint nodes inside LaTeX statements/proofs.
4. **VS Code syntax-highlighting quirk:** Avoid `<a` (without a space) inside `/-- ... -/` LaTeX comments (e.g., write `$x < a$` instead of `$x<a$`), as VS Code's TextMate grammar may misparse `<a` as an HTML tag.
5. **Including nodes in `src/signals/blueprint/src/content.tex`:**
   - `\inputleanmodule{Signals.QuantumGravity.Model17aCovariantClosure}` emits all nodes and `blueprint_comment` blocks in file order.
   - `\inputleannode{the:quantumgravity-model17acovariantclosure-entire-exp-formfactor-no-extra-poles}` emits a single node at a custom location.

---

## 9. Cross-Referencing Blueprint Nodes from MyST Markdown Papers

In MyST Markdown papers under `docs/` (with `dollarmath` and `amsmath` enabled in `docs/conf.py`), pair **dollar math with trailing equation labels** and explicit Lean blueprint label references:

```markdown
$$
F(z) = \exp(\gamma z) \ne 0 \qquad \forall\, z \in \mathbb{C}
$$ (eq-model17a-nonlocal-form-factor)

By {eq}`eq-model17a-nonlocal-form-factor` (Lean blueprint node
`the:quantumgravity-model17acovariantclosure-entire-exp-formfactor-no-extra-poles`,
symbol `Signals.QuantumGravity.Model17aCovariantClosure.entire_exp_formFactor_no_extra_poles`),
the nonlocal spin-2 propagator introduces zero extra finite poles.
```

Always leave a blank line before `$$` and after `$$ (eq-...)` so both `myst-parser` and the repository's display-math hygiene checks parse every equation cleanly.

---

## 10. Build & Verification Commands (`src/signals/`)

```bash
# 1. Typecheck Lean modules and @[blueprint] attributes
cd src/signals && lake build Signals Signals.Pending

# 2. Extract .tex blueprint artifacts (.lake/build/blueprint/module/... and library/...)
cd src/signals && lake build :blueprint

# 3. Extract machine-readable JSON blueprint metadata
cd src/signals && lake build :blueprintJson

# 4. Build full plastex HTML blueprint + Signals API docs (SHA-256 cached)
make -C src/signals blueprint
```
