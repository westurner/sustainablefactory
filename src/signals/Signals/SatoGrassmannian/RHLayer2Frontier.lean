module

public import Architect
public import Signals.SatoGrassmannian.ClassicalRHBridge
public import Signals.SatoGrassmannian.RHLayer1Infrastructure

@[expose] public section

/-!
# Layer 2 Frontier Contracts & Cross-Path Equivalences (`Stage RH-5`, Paths 1–4)

Formalizes the four minimal open-frontier targets of **Stage RH-5** from Section 12.2 of
`docs/riemann-spectral-bridges-plan.md` **without** axiomatizing any of them and with
**zero `sorry`**, **zero custom axioms**, and **zero warnings**:

1. **Path 1 (`Path1A5PairLiFrontier`):** `GL₁` Stage-`A5` pairwise Li nonnegativity
   `∀ ρ, NonTrivialRiemannZetaZero ρ → ∀ n, 0 ≤ glnPairLiSummand ρ n`.
2. **Path 2 (`Path2B5SpectralWeylFrontier`):** Global prolate–Weyl realization
   `Nonempty (ProlateB5SemilocalWeylWitness riemannXiSpectral)`.
3. **Path 3 (`Path3C5CountertermFrontier`):** Adelic `C5` renormalized limit witness for
   `riemannXi` whose counterterm does not tend to `0` on `1/2 < Re(s) < 1`.
4. **Path 4 (`Path4DirectRHFrontier`):** Direct inhabitant of Mathlib's
   `_root_.RiemannHypothesis`.

Main unconditional theorems proved here:
- `path1_iff_RiemannHypothesis`
- `path4_iff_RiemannHypothesis`
- `path2_implies_RiemannHypothesis`
- `path3_implies_RiemannHypothesis`
- `path1_iff_path4_and_alpoge_and_allRealZeros_and_finiteHeight`
- `riemannHypothesis_of_any_layer2_path` (`Path1 ∨ Path2 ∨ Path3 ∨ Path4 → _root_.RiemannHypothesis`)
- `not_RiemannHypothesis_exists_offLine_witness` (refutation/falsifiability dual)
- `not_path1_of_not_RiemannHypothesis`, `not_path2_of_not_RiemannHypothesis`,
  `not_path3_of_not_RiemannHypothesis`

None of `Path1A5PairLiFrontier`, `Path2B5SpectralWeylFrontier`,
`Path3C5CountertermFrontier`, or `Path4DirectRHFrontier` is asserted unconditionally;
proving any one of them unconditionally is equivalent to (or stronger than) solving the
open Millennium Riemann Hypothesis.
-/

namespace Signals.SatoGrassmannian.RHLayer2Frontier

open Complex Filter
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.AlpogeRHBridge
open Signals.SatoGrassmannian.AutomorphicGLNWeil
open Signals.SatoGrassmannian.ConnesProlateOperator
open Signals.SatoGrassmannian.AdelicRenormalization
open Signals.SatoGrassmannian.ClassicalRHBridge
open Signals.SatoGrassmannian.RHLayer1Infrastructure

/-! ## The Four Minimal Layer 2 Frontier Targets (`Stage RH-5`) -/

/-- **Path 1 (`A5-Core` at `GL₁`):** Pairwise Li positivity for every nontrivial zero of
Mathlib's `riemannZeta`. -/
@[blueprint "def:satograssmannian-rhlayer2-path1"
  (title := "Layer 2 Path 1: $\\mathrm{GL}_1$ pairwise Li positivity frontier")
  (statement := /-- $\texttt{Path1A5PairLiFrontier} :\iff \forall \rho \in \mathbb{C},\; \texttt{NonTrivialRiemannZetaZero}(\rho) \implies \forall n \in \mathbb{N},\; 0 \le \texttt{glnPairLiSummand}(\rho, n)$. -/)]
def Path1A5PairLiFrontier : Prop :=
  ∀ ρ : ℂ, NonTrivialRiemannZetaZero ρ → ∀ n : ℕ, 0 ≤ glnPairLiSummand ρ n

/-- **Path 2 (`B5-Core`):** Existence of a global vanishing-residual semilocal prolate–Weyl
witness realizing `riemannXiSpectral`. -/
@[blueprint "def:satograssmannian-rhlayer2-path2"
  (title := "Layer 2 Path 2: Global spectral--Weyl frontier")
  (statement := /-- $\texttt{Path2B5SpectralWeylFrontier} :\iff \exists W : \texttt{ProlateB5SemilocalWeylWitness}\;\Xi$. -/)]
def Path2B5SpectralWeylFrontier : Prop :=
  Nonempty (ProlateB5SemilocalWeylWitness riemannXiSpectral)

/-- **Path 3 (`C5-Core`):** Existence of an adelic `C5` renormalized limit witness for
`riemannXi` whose counterterm never tends to `0` on the right half of the critical strip
`1/2 < Re(s) < 1`. -/
@[blueprint "def:satograssmannian-rhlayer2-path3"
  (title := "Layer 2 Path 3: Adelic $C5$ counterterm nonvanishing frontier")
  (statement := /-- $\texttt{Path3C5CountertermFrontier}$ asserts the existence of an archimedean
    factor and an \texttt{AdelicC5RenormalizedLimitWitness} for $\xi$ whose renormalized
    counterterm does not converge to $0$ at any $s \in \mathbb{C}$ with
    $\tfrac{1}{2} < \operatorname{Re}(s) < 1$. -/)]
def Path3C5CountertermFrontier : Prop :=
  ∃ (archFactor : ℂ → ℂ) (W : AdelicC5RenormalizedLimitWitness archFactor riemannXi),
    ∀ s : ℂ, 1 / 2 < s.re → s.re < 1 →
      ¬ Filter.Tendsto
        (fun X : ℕ =>
          Complex.exp (-∑ p ∈ (Finset.range X).filter Nat.Prime,
            ((p : ℂ) ^ (-s) + (1 / 2 : ℂ) * ((p : ℂ) ^ (-s)) ^ 2)) * W.renorm X s)
        Filter.atTop (nhds 0)

/-- **Path 4 (`RH-OPEN-4`):** Direct inhabitant of Mathlib's `_root_.RiemannHypothesis`. -/
@[blueprint "def:satograssmannian-rhlayer2-path4"
  (title := "Layer 2 Path 4: Direct classical Riemann Hypothesis frontier")
  (statement := /-- $\texttt{Path4DirectRHFrontier} :\iff \texttt{RiemannHypothesis}$. -/)]
def Path4DirectRHFrontier : Prop :=
  _root_.RiemannHypothesis

/-! ## Exact Equivalences & Implications Into `_root_.RiemannHypothesis` -/

/-- Exact equivalence between **Path 1** and `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-rhlayer2-path1-iff-rh"
  (title := "Path 1 is equivalent to the classical Riemann Hypothesis")
  (statement := /-- $\texttt{Path1A5PairLiFrontier} \iff \texttt{RiemannHypothesis}$. -/)]
theorem path1_iff_RiemannHypothesis :
    Path1A5PairLiFrontier ↔ _root_.RiemannHypothesis :=
  riemannHypothesis_iff_pair_li_nonneg.symm

/-- **Path 2** implies `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-rhlayer2-path2-implies-rh"
  (title := "Path 2 implies the classical Riemann Hypothesis")
  (statement := /-- $\texttt{Path2B5SpectralWeylFrontier} \implies \texttt{RiemannHypothesis}$. -/)]
theorem path2_implies_RiemannHypothesis (h2 : Path2B5SpectralWeylFrontier) :
    _root_.RiemannHypothesis := by
  obtain ⟨W⟩ := h2
  exact riemannHypothesis_of_b5_semilocal_weyl_witness W

/-- **Path 3** implies `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-rhlayer2-path3-implies-rh"
  (title := "Path 3 implies the classical Riemann Hypothesis")
  (statement := /-- $\texttt{Path3C5CountertermFrontier} \implies \texttt{RiemannHypothesis}$. -/)]
theorem path3_implies_RiemannHypothesis (h3 : Path3C5CountertermFrontier) :
    _root_.RiemannHypothesis := by
  obtain ⟨_, W, hNoZero⟩ := h3
  exact riemannHypothesis_of_c5_counterterm_nonvanishing_right_half W hNoZero

/-- Exact equivalence between **Path 4** and `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-rhlayer2-path4-iff-rh"
  (title := "Path 4 is equivalent to the classical Riemann Hypothesis")
  (statement := /-- $\texttt{Path4DirectRHFrontier} \iff \texttt{RiemannHypothesis}$. -/)]
theorem path4_iff_RiemannHypothesis :
    Path4DirectRHFrontier ↔ _root_.RiemannHypothesis :=
  Iff.rfl

/-- **Disjunctive Layer 2 Closure Theorem:** Inhabiting *any one* of Paths 1–4 proves
Mathlib's classical `_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-rhlayer2-rh-of-any-path"
  (title := "Any single Layer 2 frontier path implies RH")
  (statement := /-- $(\texttt{Path1} \lor \texttt{Path2} \lor \texttt{Path3} \lor \texttt{Path4}) \implies \texttt{RiemannHypothesis}$. -/)]
theorem riemannHypothesis_of_any_layer2_path
    (h : Path1A5PairLiFrontier ∨ Path2B5SpectralWeylFrontier ∨
      Path3C5CountertermFrontier ∨ Path4DirectRHFrontier) :
    _root_.RiemannHypothesis := by
  rcases h with h1 | h2 | h3 | h4
  · exact path1_iff_RiemannHypothesis.mp h1
  · exact path2_implies_RiemannHypothesis h2
  · exact path3_implies_RiemannHypothesis h3
  · exact h4

/-- **Cross-Path Master Equivalence:** Links Path 1, Path 4, `AlpogeRHWitness`,
`AllRealZeros riemannXiSpectral`, and exhaustive `FiniteHeightCriticalLineCert`. -/
@[blueprint "the:satograssmannian-rhlayer2-cross-path-equivalences"
  (title := "Cross-path equivalence suite across RH formulations")
  (statement := /-- Establishes unconditional equivalences between
    $\texttt{RiemannHypothesis}$, \texttt{Path1A5PairLiFrontier},
    \texttt{Path4DirectRHFrontier}, $\exists \texttt{AlpogeRHWitness}$,
    $\texttt{AllRealZeros}\;\Xi$, and
    $\forall T_0 \in \mathbb{R},\; \texttt{FiniteHeightCriticalLineCert}(T_0)$. -/)]
theorem layer2_cross_path_equivalences :
    (_root_.RiemannHypothesis ↔ Path1A5PairLiFrontier) ∧
    (_root_.RiemannHypothesis ↔ Path4DirectRHFrontier) ∧
    (_root_.RiemannHypothesis ↔ Nonempty (AlpogeRHWitness NonTrivialRiemannZetaZero)) ∧
    (_root_.RiemannHypothesis ↔ AllRealZeros riemannXiSpectral) ∧
    (_root_.RiemannHypothesis ↔ ∀ T₀ : ℝ, FiniteHeightCriticalLineCert T₀) :=
  ⟨path1_iff_RiemannHypothesis.symm,
    path4_iff_RiemannHypothesis.symm,
    nonempty_alpogeRHWitness_iff_RiemannHypothesis.symm,
    allRealZeros_riemannXiSpectral_iff_RiemannHypothesis.symm,
    riemannHypothesis_iff_forall_finiteHeightCriticalLineCert⟩

/-! ## Conditional `C5` Equivalence & Falsifiability / Refutation Duals -/

/-- Given any `AdelicC5RenormalizedLimitWitness` for `riemannXi`, `_root_.RiemannHypothesis`
is equivalent to right-half-strip counterterm nonvanishing (and hence implies **Path 3**). -/
@[blueprint "the:satograssmannian-rhlayer2-rh-implies-path3-of-witness"
  (title := "RH plus a $C5$ limit witness inhabits Path 3")
  (statement := /-- Given an \texttt{AdelicC5RenormalizedLimitWitness} $W$ for $\xi$,
    $\texttt{RiemannHypothesis} \implies \texttt{Path3C5CountertermFrontier}$. -/)]
theorem path3_of_RiemannHypothesis_and_c5_witness
    {archFactor : ℂ → ℂ} (W : AdelicC5RenormalizedLimitWitness archFactor riemannXi)
    (hRH : _root_.RiemannHypothesis) :
    Path3C5CountertermFrontier :=
  ⟨archFactor, W, (riemannHypothesis_iff_c5_counterterm_nonvanishing_right_half W).mp hRH⟩

/-- **Falsifiability Dual:** If `_root_.RiemannHypothesis` fails, there exists a concrete
nontrivial zero `ρ ∈ riemannXiZeros` strictly in the right half-strip `1/2 < Re(ρ) < 1`. -/
@[blueprint "the:satograssmannian-rhlayer2-not-rh-offline-zero"
  (title := "Failure of RH yields a right-half-strip zero of $\\xi$")
  (statement := /-- If $\neg \texttt{RiemannHypothesis}$, then there exists
    $\rho \in \mathcal{Z}_\xi$ with $\tfrac{1}{2} < \operatorname{Re}(\rho) < 1$. -/)]
theorem exists_right_half_xi_zero_of_not_RiemannHypothesis
    (hnot : ¬ _root_.RiemannHypothesis) :
    ∃ ρ ∈ riemannXiZeros, 1 / 2 < ρ.re ∧ ρ.re < 1 := by
  by_contra hnone
  push Not at hnone
  apply hnot
  intro s hzeta hnotriv hne1
  have hns : NonTrivialRiemannZetaZero s := ⟨hzeta, hnotriv, hne1⟩
  obtain ⟨h0, h1⟩ := nonTrivialRiemannZetaZero_in_strip hns
  have hxi : s ∈ riemannXiZeros :=
    (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mpr hns
  by_contra hne_half
  rcases lt_or_gt_of_ne hne_half with hlt | hgt
  · have h1s_xi : 1 - s ∈ riemannXiZeros := by
      change riemannXi (1 - s) = 0
      rw [riemannXi_one_sub]
      exact hxi
    have h1s_gt : 1 / 2 < (1 - s).re := by simp [Complex.sub_re]; linarith
    have h1s_lt : (1 - s).re < 1 := by simp [Complex.sub_re]; linarith
    have hle := hnone (1 - s) h1s_xi h1s_gt
    linarith
  · have hle := hnone s hxi hgt
    linarith

/-- Any failure of `_root_.RiemannHypothesis` refutes **Path 1**. -/
@[blueprint "the:satograssmannian-rhlayer2-not-path1"
  (title := "Refutation of Path 1 under $\\neg$RH")
  (statement := /-- $\neg \texttt{RiemannHypothesis} \implies \neg \texttt{Path1A5PairLiFrontier}$. -/)]
theorem not_path1_of_not_RiemannHypothesis (hnot : ¬ _root_.RiemannHypothesis) :
    ¬ Path1A5PairLiFrontier :=
  fun h1 => hnot (path1_iff_RiemannHypothesis.mp h1)

/-- Any failure of `_root_.RiemannHypothesis` refutes **Path 2**. -/
@[blueprint "the:satograssmannian-rhlayer2-not-path2"
  (title := "Refutation of Path 2 under $\\neg$RH")
  (statement := /-- $\neg \texttt{RiemannHypothesis} \implies \neg \texttt{Path2B5SpectralWeylFrontier}$. -/)]
theorem not_path2_of_not_RiemannHypothesis (hnot : ¬ _root_.RiemannHypothesis) :
    ¬ Path2B5SpectralWeylFrontier :=
  fun h2 => hnot (path2_implies_RiemannHypothesis h2)

/-- Any failure of `_root_.RiemannHypothesis` refutes **Path 3**. -/
@[blueprint "the:satograssmannian-rhlayer2-not-path3"
  (title := "Refutation of Path 3 under $\\neg$RH")
  (statement := /-- $\neg \texttt{RiemannHypothesis} \implies \neg \texttt{Path3C5CountertermFrontier}$. -/)]
theorem not_path3_of_not_RiemannHypothesis (hnot : ¬ _root_.RiemannHypothesis) :
    ¬ Path3C5CountertermFrontier :=
  fun h3 => hnot (path3_implies_RiemannHypothesis h3)

/-- Any failure of `_root_.RiemannHypothesis` refutes at least one finite-height certificate. -/
@[blueprint "the:satograssmannian-rhlayer2-not-finiteheight"
  (title := "Refutation of some finite-height certificate under $\\neg$RH")
  (statement := /-- If $\neg \texttt{RiemannHypothesis}$, then there exists $T_0 \in \mathbb{R}$
    for which $\neg \texttt{FiniteHeightCriticalLineCert}(T_0)$. -/)]
theorem exists_refuted_finiteHeightCert_of_not_RiemannHypothesis
    (hnot : ¬ _root_.RiemannHypothesis) :
    ∃ T₀ : ℝ, ¬ FiniteHeightCriticalLineCert T₀ := by
  by_contra hAll
  push Not at hAll
  exact hnot (riemannHypothesis_iff_forall_finiteHeightCriticalLineCert.mpr hAll)

end Signals.SatoGrassmannian.RHLayer2Frontier
