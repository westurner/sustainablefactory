module

public import Architect
public import Mathlib.Analysis.Complex.BorelCaratheodory
public import Mathlib.Analysis.Complex.Hadamard
public import Mathlib.Analysis.Fourier.LpSpace
public import Mathlib.Analysis.SpecialFunctions.Stirling
public import Mathlib.NumberTheory.ModularForms.JacobiTheta.OneVariable
public import Signals.SatoGrassmannian.ClassicalRHBridge
public import Signals.SatoGrassmannian.RHLayer1DeepAnalysis
public import Signals.SatoGrassmannian.RHLayer2Frontier

@[expose] public section

/-!
# Wave 1 Mathlib v4.36.0 Integrations (`RH-INF-1`, `RH-INF-2`, `RH-INF-4`, `RH-INF-5`, `RH-INF-6`, & `Path 2/3`)

Unconditional, zero-`sorry`, zero-axiom Mathlib v4.36.0 integrations from Section 12.3–12.4 of
`docs/riemann-spectral-bridges-plan.md`:

1. **`RH-INF-5` & `Path 2` (Continuous $L^2(\mathbb{R})$ Fourier–Prolate Operator via `Lp.fourierTransformₗᵢ`):**
   Defines `RealL2 := Lp ℂ 2 (volume : Measure ℝ)`, the unitary Fourier transform
   `contFourierUnitary := MeasureTheory.Lp.fourierTransformₗᵢ`, the time-limiting projection
   `timeLimitOp lam` on `[-lam, lam]`, the band-limiting projection
   `bandLimitOp lam = F⁻¹ P_λ F`, and the continuous time–band-limiting prolate operator
   `continuousProlateOp lam = P_λ Q_λ P_λ`. Proves Plancherel unitarity, idempotency,
   contraction (`‖·‖ ≤ 1`), self-adjointness, Gram nonnegativity, spectral confinement
   `μ ∈ [0, 1]` for every eigenvalue, and the `SpectralRealization` → `_root_.RiemannHypothesis`
   bridge on `RealL2`.
2. **`RH-INF-4` (Jacobi Theta Modular Symmetry for `riemannPsi` via `jacobiTheta_S_smul`):**
   Defines `riemannPsi x = (jacobiTheta (x * I) - 1) / 2`, proves its exact series expansion
   `∑' n, exp(-π (n+1)^2 x)`, proves the imaginary-axis modular transformation
   `jacobiTheta (x⁻¹ * I) = √x * jacobiTheta (x * I)` and Riemann's 1859 identity
   `1 + 2 * riemannPsi x⁻¹ = √x * (1 + 2 * riemannPsi x)`, and proves the exponential decay
   bound `‖riemannPsi x‖ ≤ exp(-π x) / (1 - exp(-π x))`.
3. **`RH-INF-1`, `RH-INF-2`, `RH-INF-6`, & `Path 3` (Borel–Carathéodory, Hadamard Three-Lines, & Stirling):**
   Wires `Complex.borelCaratheodory` (`borelCaratheodory_riemannXi_ball`),
   `Complex.HadamardThreeLines.norm_le_interp_of_mem_verticalClosedStrip'`
   (`hadamard_three_lines_critical_strip`), and `Stirling.le_factorial_stirling` /
   `Stirling.le_log_factorial_stirling` (`stirling_gamma_nat_lower`,
   `stirling_log_gamma_nat_lower`) into the concrete `riemannXi` stack.

No open Millennium theorem (`_root_.RiemannHypothesis`, `Stage RH-5`) is axiomatized here.
-/

namespace Signals.SatoGrassmannian.RHMathlibWave1

open Complex Real Filter Topology Metric MeasureTheory UpperHalfPlane
open scoped InnerProductSpace Nat
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.RemainingGaps
open Signals.SatoGrassmannian.ClassicalRHBridge
open Signals.SatoGrassmannian.RHLayer1Infrastructure
open Signals.SatoGrassmannian.RHLayer1DeepAnalysis
open Signals.SatoGrassmannian.RHLayer2Frontier

/-! ## Part 1 (`RH-INF-5` & `Path 2`): Continuous `L²(ℝ)` Fourier–Prolate Operator -/

/-- The continuous Hilbert space `L²(ℝ, ℂ)` with respect to Lebesgue measure. -/
@[blueprint "def:satograssmannian-wave1-reall2"
  (title := "Continuous Hilbert space $L^2(\\mathbb{R}, \\mathbb{C})$")
  (statement := /-- $\texttt{RealL2} := L^2(\mathbb{R}, \mathbb{C}; \mathrm{d}x)$. -/)]
abbrev RealL2 : Type := MeasureTheory.Lp ℂ 2 (volume : Measure ℝ)

/-- Unitary Fourier transform on `L²(ℝ, ℂ)` directly from Mathlib's `Lp.fourierTransformₗᵢ`. -/
@[blueprint "def:satograssmannian-wave1-contfourierunitary"
  (title := "Unitary continuous Fourier transform on $L^2(\\mathbb{R})$")
  (statement := /-- $\mathcal{F} : L^2(\mathbb{R}) \xrightarrow{\sim} L^2(\mathbb{R})$
    given by \texttt{MeasureTheory.Lp.fourierTransformₗᵢ}. -/)]
noncomputable def contFourierUnitary : RealL2 ≃ₗᵢ[ℂ] RealL2 :=
  MeasureTheory.Lp.fourierTransformₗᵢ ℝ ℂ

/-- Plancherel norm preservation `‖ℱ f‖ = ‖f‖` on `L²(ℝ)`. -/
@[blueprint "the:satograssmannian-wave1-plancherel-norm"
  (title := "Plancherel $L^2(\\mathbb{R})$ norm preservation")
  (statement := /-- For every $f \in L^2(\mathbb{R})$, $\|\mathcal{F} f\|_2 = \|f\|_2$. -/)]
theorem contFourierUnitary_norm (f : RealL2) :
    ‖contFourierUnitary f‖ = ‖f‖ :=
  contFourierUnitary.norm_map f

/-- Parseval inner-product preservation `⟪ℱ f, ℱ g⟫ = ⟪f, g⟫` on `L²(ℝ)`. -/
@[blueprint "the:satograssmannian-wave1-parseval-inner"
  (title := "Parseval $L^2(\\mathbb{R})$ inner-product preservation")
  (statement := /-- For all $f, g \in L^2(\mathbb{R})$,
    $\langle \mathcal{F} f, \mathcal{F} g \rangle_{L^2} = \langle f, g \rangle_{L^2}$. -/)]
theorem contFourierUnitary_inner (f g : RealL2) :
    ⟪contFourierUnitary f, contFourierUnitary g⟫_ℂ = ⟪f, g⟫_ℂ :=
  contFourierUnitary.inner_map_map f g

/-- Raw `L²(ℝ)` indicator truncation onto `[-lam, lam]`. -/
noncomputable def timeLimitFun (lam : ℝ) (f : RealL2) : RealL2 :=
  ((MeasureTheory.Lp.memLp f).indicator
    (measurableSet_Icc (a := -lam) (b := lam)).nullMeasurableSet).toLp
      ((Set.Icc (-lam) lam).indicator (f : ℝ → ℂ))

private lemma timeLimitFun_ae (lam : ℝ) (f : RealL2) :
    (timeLimitFun lam f : ℝ → ℂ) =ᵐ[volume] (Set.Icc (-lam) lam).indicator (f : ℝ → ℂ) :=
  MemLp.coeFn_toLp _

private lemma timeLimitFun_norm_le (lam : ℝ) (f : RealL2) :
    ‖timeLimitFun lam f‖ ≤ ‖f‖ := by
  rw [MeasureTheory.Lp.norm_def, MeasureTheory.Lp.norm_def]
  refine ENNReal.toReal_mono (MeasureTheory.Lp.eLpNorm_ne_top f) ?_
  calc eLpNorm (timeLimitFun lam f : ℝ → ℂ) 2 volume
      = eLpNorm ((Set.Icc (-lam) lam).indicator (f : ℝ → ℂ)) 2 volume :=
        eLpNorm_congr_ae (timeLimitFun_ae lam f)
    _ ≤ eLpNorm (f : ℝ → ℂ) 2 volume :=
        eLpNorm_indicator_le (f : ℝ → ℂ) measurableSet_Icc.nullMeasurableSet

/-- Continuous time-limiting orthogonal projection `P_λ : L²(ℝ) →L[ℂ] L²(ℝ)` onto `[-lam, lam]`. -/
@[blueprint "def:satograssmannian-wave1-timelimitop"
  (title := "Continuous time-limiting projection $P_\\lambda$ on $L^2(\\mathbb{R})$")
  (statement := /-- $P_\lambda f := \mathbf{1}_{[-\lambda, \lambda]} \cdot f$ as a bounded
    linear operator $L^2(\mathbb{R}) \to L^2(\mathbb{R})$. -/)]
noncomputable def timeLimitOp (lam : ℝ) : RealL2 →L[ℂ] RealL2 :=
  LinearMap.mkContinuous
    { toFun := timeLimitFun lam
      map_add' := fun f g => by
        apply MeasureTheory.Lp.ext
        filter_upwards [timeLimitFun_ae lam (f + g), timeLimitFun_ae lam f,
          timeLimitFun_ae lam g, MeasureTheory.Lp.coeFn_add f g,
          MeasureTheory.Lp.coeFn_add (timeLimitFun lam f) (timeLimitFun lam g)]
          with x hfg hf hg hadd1 hadd2
        rw [hfg, hadd2, Pi.add_apply, hf, hg]
        by_cases hx : x ∈ Set.Icc (-lam) lam
        · simp only [Set.indicator_of_mem hx]
          exact hadd1
        · simp [hx]
      map_smul' := fun c f => by
        apply MeasureTheory.Lp.ext
        filter_upwards [timeLimitFun_ae lam (c • f), timeLimitFun_ae lam f,
          MeasureTheory.Lp.coeFn_smul c f,
          MeasureTheory.Lp.coeFn_smul c (timeLimitFun lam f)]
          with x hcf hf hsm1 hsm2
        simp only [RingHom.id_apply]
        rw [hcf, hsm2, Pi.smul_apply, hf]
        by_cases hx : x ∈ Set.Icc (-lam) lam
        · simp [hx, hsm1]
        · simp [hx] }
    1
    (fun f => by simpa using timeLimitFun_norm_le lam f)

@[simp]
theorem timeLimitOp_apply (lam : ℝ) (f : RealL2) :
    timeLimitOp lam f = timeLimitFun lam f := rfl

/-- Idempotency `P_λ (P_λ f) = P_λ f` on `L²(ℝ)`. -/
@[blueprint "the:satograssmannian-wave1-timelimitop-idem"
  (title := "Idempotency of the time-limiting projection $P_\\lambda$")
  (statement := /-- For every $\lambda \in \mathbb{R}$ and $f \in L^2(\mathbb{R})$,
    $P_\lambda(P_\lambda f) = P_\lambda f$. -/)]
theorem timeLimitOp_idem (lam : ℝ) (f : RealL2) :
    timeLimitOp lam (timeLimitOp lam f) = timeLimitOp lam f := by
  rw [timeLimitOp_apply, timeLimitOp_apply]
  apply MeasureTheory.Lp.ext
  filter_upwards [timeLimitFun_ae lam (timeLimitFun lam f), timeLimitFun_ae lam f]
    with x h1 h2
  rw [h1, h2]
  by_cases hx : x ∈ Set.Icc (-lam) lam
  · simp [Set.indicator_of_mem hx, h2]
  · simp [Set.indicator_of_notMem hx]

/-- Contraction bound `‖P_λ f‖ ≤ ‖f‖`. -/
theorem timeLimitOp_norm_le (lam : ℝ) (f : RealL2) :
    ‖timeLimitOp lam f‖ ≤ ‖f‖ := by
  rw [timeLimitOp_apply]
  exact timeLimitFun_norm_le lam f

/-- Self-adjointness `⟪P_λ f, g⟫ = ⟪f, P_λ g⟫` on `L²(ℝ)`. -/
@[blueprint "the:satograssmannian-wave1-timelimitop-symm"
  (title := "Self-adjointness of the time-limiting projection $P_\\lambda$")
  (statement := /-- For all $\lambda \in \mathbb{R}$ and $f, g \in L^2(\mathbb{R})$,
    $\langle P_\lambda f, g \rangle_{L^2} = \langle f, P_\lambda g \rangle_{L^2}$. -/)]
theorem timeLimitOp_inner_eq (lam : ℝ) (f g : RealL2) :
    ⟪timeLimitOp lam f, g⟫_ℂ = ⟪f, timeLimitOp lam g⟫_ℂ := by
  rw [timeLimitOp_apply, timeLimitOp_apply, MeasureTheory.L2.inner_def, MeasureTheory.L2.inner_def]
  refine MeasureTheory.integral_congr_ae ?_
  filter_upwards [timeLimitFun_ae lam f, timeLimitFun_ae lam g] with x hf hg
  rw [hf, hg]
  by_cases hx : x ∈ Set.Icc (-lam) lam
  · simp [Set.indicator_of_mem hx]
  · simp [Set.indicator_of_notMem hx]

/-- Continuous band-limiting projection `Q_λ = ℱ⁻¹ P_λ ℱ` on `L²(ℝ)`. -/
@[blueprint "def:satograssmannian-wave1-bandlimitop"
  (title := "Continuous band-limiting projection $Q_\\lambda = \\mathcal{F}^{-1} P_\\lambda \\mathcal{F}$")
  (statement := /-- $Q_\lambda := \mathcal{F}^{-1} \circ P_\lambda \circ \mathcal{F}$ on
    $L^2(\mathbb{R})$. -/)]
noncomputable def bandLimitOp (lam : ℝ) : RealL2 →L[ℂ] RealL2 :=
  contFourierUnitary.symm.toLinearIsometry.toContinuousLinearMap.comp
    ((timeLimitOp lam).comp contFourierUnitary.toLinearIsometry.toContinuousLinearMap)

/-- Idempotency `Q_λ (Q_λ f) = Q_λ f` on `L²(ℝ)`. -/
theorem bandLimitOp_idem (lam : ℝ) (f : RealL2) :
    bandLimitOp lam (bandLimitOp lam f) = bandLimitOp lam f := by
  unfold bandLimitOp
  simp only [ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    LinearIsometryEquiv.coe_toLinearIsometry, LinearIsometryEquiv.apply_symm_apply,
    timeLimitOp_idem]

/-- Self-adjointness `⟪Q_λ f, g⟫ = ⟪f, Q_λ g⟫` on `L²(ℝ)`. -/
theorem bandLimitOp_inner_eq (lam : ℝ) (f g : RealL2) :
    ⟪bandLimitOp lam f, g⟫_ℂ = ⟪f, bandLimitOp lam g⟫_ℂ := by
  unfold bandLimitOp
  simp only [ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    LinearIsometryEquiv.coe_toLinearIsometry]
  have h1 : ⟪contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary f)), g⟫_ℂ =
      ⟪timeLimitOp lam (contFourierUnitary f), contFourierUnitary g⟫_ℂ := by
    simpa using (contFourierUnitary.inner_map_map
      (contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary f))) g).symm
  have h2 : ⟪contFourierUnitary f, timeLimitOp lam (contFourierUnitary g)⟫_ℂ =
      ⟪f, contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary g))⟫_ℂ := by
    simpa using contFourierUnitary.inner_map_map f
      (contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary g)))
  rw [h1, timeLimitOp_inner_eq, h2]

/-- Contraction bound `‖Q_λ f‖ ≤ ‖f‖`. -/
theorem bandLimitOp_norm_le (lam : ℝ) (f : RealL2) :
    ‖bandLimitOp lam f‖ ≤ ‖f‖ := by
  unfold bandLimitOp
  simp only [ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    LinearIsometryEquiv.coe_toLinearIsometry, contFourierUnitary.symm.norm_map]
  calc ‖timeLimitOp lam (contFourierUnitary f)‖
      ≤ ‖contFourierUnitary f‖ := timeLimitOp_norm_le lam _
    _ = ‖f‖ := contFourierUnitary.norm_map f

/-- Continuous time–band-limiting prolate integral operator `T_λ = P_λ Q_λ P_λ` on `L²(ℝ)`. -/
@[blueprint "def:satograssmannian-wave1-continuousprolateop"
  (title := "Continuous time--band-limiting prolate operator $T_\\lambda = P_\\lambda Q_\\lambda P_\\lambda$")
  (statement := /-- $T_\lambda := P_\lambda \circ Q_\lambda \circ P_\lambda : L^2(\mathbb{R}) \to L^2(\mathbb{R})$. -/)]
noncomputable def continuousProlateOp (lam : ℝ) : RealL2 →L[ℂ] RealL2 :=
  (timeLimitOp lam).comp ((bandLimitOp lam).comp (timeLimitOp lam))

/-- `T_λ` maps `L²(ℝ)` into the time-limited subspace (`P_λ (T_λ f) = T_λ f`). -/
theorem continuousProlateOp_range_timeLimited (lam : ℝ) (f : RealL2) :
    timeLimitOp lam (continuousProlateOp lam f) = continuousProlateOp lam f := by
  unfold continuousProlateOp
  simp only [ContinuousLinearMap.comp_apply, timeLimitOp_idem]

/-- `T_λ` factors through `P_λ` on the right (`T_λ (P_λ f) = T_λ f`). -/
theorem continuousProlateOp_comp_timeLimitOp (lam : ℝ) (f : RealL2) :
    continuousProlateOp lam (timeLimitOp lam f) = continuousProlateOp lam f := by
  unfold continuousProlateOp
  simp only [ContinuousLinearMap.comp_apply, timeLimitOp_idem]

/-- Exact Gram inner-product formula `⟪T_λ f, f⟫ = ‖P_λ (ℱ (P_λ f))‖²`. -/
@[blueprint "the:satograssmannian-wave1-prolate-gram"
  (title := "Exact Gram positivity of the continuous prolate operator $T_\\lambda$")
  (statement := /-- For every $\lambda \in \mathbb{R}$ and $f \in L^2(\mathbb{R})$,
    $\langle T_\lambda f, f \rangle_{L^2} = \|P_\lambda \mathcal{F} P_\lambda f\|_2^2$. -/)]
theorem continuousProlateOp_inner_self (lam : ℝ) (f : RealL2) :
    ⟪continuousProlateOp lam f, f⟫_ℂ =
      ((‖timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))‖ ^ 2 : ℝ) : ℂ) := by
  unfold continuousProlateOp bandLimitOp
  simp only [ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    LinearIsometryEquiv.coe_toLinearIsometry]
  rw [timeLimitOp_inner_eq]
  have h1 : ⟪contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))),
      timeLimitOp lam f⟫_ℂ =
      ⟪timeLimitOp lam (contFourierUnitary (timeLimitOp lam f)),
        contFourierUnitary (timeLimitOp lam f)⟫_ℂ := by
    have h := contFourierUnitary.inner_map_map
      (contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))))
      (timeLimitOp lam f)
    simpa using h.symm
  rw [h1]
  have h2 : ⟪timeLimitOp lam (contFourierUnitary (timeLimitOp lam f)),
      contFourierUnitary (timeLimitOp lam f)⟫_ℂ =
      ⟪timeLimitOp lam (contFourierUnitary (timeLimitOp lam f)),
        timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))⟫_ℂ := by
    rw [← timeLimitOp_inner_eq, timeLimitOp_idem]
  rw [h2, inner_self_eq_norm_sq_to_K]
  simp

/-- Self-adjointness `⟪T_λ f, g⟫ = ⟪f, T_λ g⟫` of the continuous prolate operator on `L²(ℝ)`. -/
@[blueprint "the:satograssmannian-wave1-prolate-symm"
  (title := "Self-adjointness of the continuous prolate operator $T_\\lambda$")
  (statement := /-- For all $\lambda \in \mathbb{R}$ and $f, g \in L^2(\mathbb{R})$,
    $\langle T_\lambda f, g \rangle_{L^2} = \langle f, T_\lambda g \rangle_{L^2}$. -/)]
theorem continuousProlateOp_inner_eq (lam : ℝ) (f g : RealL2) :
    ⟪continuousProlateOp lam f, g⟫_ℂ = ⟪f, continuousProlateOp lam g⟫_ℂ := by
  unfold continuousProlateOp bandLimitOp
  simp only [ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    LinearIsometryEquiv.coe_toLinearIsometry]
  rw [timeLimitOp_inner_eq]
  have h1 : ⟪contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))),
      timeLimitOp lam g⟫_ℂ =
      ⟪timeLimitOp lam (contFourierUnitary (timeLimitOp lam f)),
        contFourierUnitary (timeLimitOp lam g)⟫_ℂ := by
    have h := contFourierUnitary.inner_map_map
      (contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))))
      (timeLimitOp lam g)
    simpa using h.symm
  rw [h1, timeLimitOp_inner_eq]
  have h2 : ⟪contFourierUnitary (timeLimitOp lam f),
      timeLimitOp lam (contFourierUnitary (timeLimitOp lam g))⟫_ℂ =
      ⟪timeLimitOp lam f,
        contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam g)))⟫_ℂ := by
    have h := contFourierUnitary.inner_map_map
      (timeLimitOp lam f)
      (contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam g))))
    simpa using h
  rw [h2, ← timeLimitOp_inner_eq]

/-- Contraction bound `‖T_λ f‖ ≤ ‖f‖`. -/
theorem continuousProlateOp_norm_le (lam : ℝ) (f : RealL2) :
    ‖continuousProlateOp lam f‖ ≤ ‖f‖ := by
  unfold continuousProlateOp bandLimitOp
  simp only [ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    LinearIsometryEquiv.coe_toLinearIsometry]
  calc ‖timeLimitOp lam (contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))))‖
      ≤ ‖contFourierUnitary.symm (timeLimitOp lam (contFourierUnitary (timeLimitOp lam f)))‖ :=
        timeLimitOp_norm_le lam _
    _ = ‖timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))‖ :=
        contFourierUnitary.symm.norm_map _
    _ ≤ ‖contFourierUnitary (timeLimitOp lam f)‖ :=
        timeLimitOp_norm_le lam _
    _ = ‖timeLimitOp lam f‖ := contFourierUnitary.norm_map _
    _ ≤ ‖f‖ := timeLimitOp_norm_le lam f

/-- **Spectral Confinement of `T_λ` on `L²(ℝ)`:**
Every eigenvalue `μ` of `continuousProlateOp lam` is real (`μ.im = 0`) and lies in `[0, 1]`. -/
@[blueprint "the:satograssmannian-wave1-prolate-eigenvalue-icc"
  (title := "Real $[0, 1]$ spectral confinement of the continuous prolate operator $T_\\lambda$")
  (statement := /-- If $f \in L^2(\mathbb{R})$ is nonzero and $T_\lambda f = \mu f$, then
    $\operatorname{Im}(\mu) = 0$ and $0 \le \operatorname{Re}(\mu) \le 1$. -/)]
theorem continuousProlateOp_eigenvalue_in_Icc (lam : ℝ) {f : RealL2} (hf : f ≠ 0) {μ : ℂ}
    (heig : continuousProlateOp lam f = μ • f) :
    μ.im = 0 ∧ 0 ≤ μ.re ∧ μ.re ≤ 1 := by
  have hfnorm_pos : 0 < ‖f‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hf)
  have hinner : ⟪continuousProlateOp lam f, f⟫_ℂ = starRingEnd ℂ μ * ((‖f‖ ^ 2 : ℝ) : ℂ) := by
    rw [heig, inner_smul_left, inner_self_eq_norm_sq_to_K]
    simp
  rw [continuousProlateOp_inner_self] at hinner
  have him : μ.im = 0 := by
    have h := congrArg Complex.im hinner
    simp only [Complex.ofReal_im, Complex.mul_im, Complex.conj_re, Complex.conj_im,
      Complex.ofReal_re, mul_zero, zero_add] at h
    have hmul : -μ.im * ‖f‖ ^ 2 = 0 := by linarith
    have := (mul_eq_zero.mp hmul).resolve_right hfnorm_pos.ne'
    linarith
  have hre_eq : μ.re * ‖f‖ ^ 2 = ‖timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))‖ ^ 2 := by
    have h := congrArg Complex.re hinner
    simp only [Complex.ofReal_re, Complex.mul_re, Complex.conj_re, Complex.conj_im,
      Complex.ofReal_im, mul_zero, sub_zero] at h
    exact h.symm
  have hge0 : 0 ≤ μ.re := by
    have hsq : 0 ≤ μ.re * ‖f‖ ^ 2 := by rw [hre_eq]; positivity
    exact nonneg_of_mul_nonneg_left hsq hfnorm_pos
  have hle1 : μ.re ≤ 1 := by
    have h1 : ‖timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))‖ ≤ ‖f‖ := by
      calc ‖timeLimitOp lam (contFourierUnitary (timeLimitOp lam f))‖
          ≤ ‖contFourierUnitary (timeLimitOp lam f)‖ := timeLimitOp_norm_le lam _
        _ = ‖timeLimitOp lam f‖ := contFourierUnitary.norm_map _
        _ ≤ ‖f‖ := timeLimitOp_norm_le lam f
    have h2 : μ.re * ‖f‖ ^ 2 ≤ 1 * ‖f‖ ^ 2 := by
      rw [hre_eq, one_mul]
      exact pow_le_pow_left₀ (norm_nonneg _) h1 2
    exact le_of_mul_le_mul_right h2 hfnorm_pos
  exact ⟨him, hge0, hle1⟩

/-- Packages `continuousProlateOp lam` as a `Signals.SatoGrassmannian.RHGaps.SymmetricOp RealL2`. -/
@[blueprint "def:satograssmannian-wave1-prolate-symmetricop"
  (title := "SymmetricOp instance for the continuous $L^2(\\mathbb{R})$ prolate operator")
  (statement := /-- Bundles $T_\lambda = P_\lambda Q_\lambda P_\lambda$ as a
    \texttt{SymmetricOp RealL2} with everywhere-defined domain. -/)]
noncomputable def continuousProlateSymmetricOp (lam : ℝ) : SymmetricOp RealL2 where
  dom := ⊤
  op := (continuousProlateOp lam).toLinearMap.comp (Submodule.subtype ⊤)
  symm := fun x y => continuousProlateOp_inner_eq lam x.1 y.1

/-- **Stage RH-5 (Path 2) Continuous `L²(ℝ)` Bridge:**
Any symmetric operator `P_∞ : SymmetricOp RealL2` satisfying
`SpectralRealization P_∞ riemannXiSpectral` proves `_root_.RiemannHypothesis` unconditionally. -/
@[blueprint "the:satograssmannian-wave1-rh-of-reall2-spectral"
  (title := "Continuous $L^2(\\mathbb{R})$ spectral realization implies RH")
  (statement := /-- Any symmetric operator $P_\infty$ on $L^2(\mathbb{R})$
    satisfying \texttt{SpectralRealization} $P_\infty\;\Xi$ implies \texttt{RiemannHypothesis}. -/)]
theorem riemannHypothesis_of_realL2_spectral_realization
    (P_inf : SymmetricOp RealL2)
    (hSpec : SpectralRealization P_inf riemannXiSpectral) :
    _root_.RiemannHypothesis :=
  riemannHypothesis_of_spectral_realization P_inf hSpec

/-! ## Part 2 (`RH-INF-4`): Jacobi Theta Modular Symmetry for `riemannPsi` -/

/-- Riemann's 1859 theta tail `ψ(x) = (θ(ix) - 1) / 2` for `x ∈ ℝ`. -/
@[blueprint "def:satograssmannian-wave1-riemannpsi"
  (title := "Riemann's Jacobi-theta tail $\\psi(x) = (\\theta(ix) - 1)/2$")
  (statement := /-- For $x \in \mathbb{R}$, define
    $\psi(x) := \tfrac{1}{2}(\theta(ix) - 1)$. -/)]
noncomputable def riemannPsi (x : ℝ) : ℂ :=
  (jacobiTheta ((x : ℂ) * Complex.I) - 1) / 2

/-- Exact exponential series `ψ(x) = ∑' n, exp(-π (n+1)² x)` for `x > 0`. -/
@[blueprint "the:satograssmannian-wave1-riemannpsi-tsum"
  (title := "Exponential series expansion of $\\psi(x)$")
  (statement := /-- For every $x > 0$,
    $\psi(x) = \sum_{n=0}^{\infty} e^{-\pi (n+1)^2 x}$. -/)]
theorem riemannPsi_eq_tsum {x : ℝ} (hx : 0 < x) :
    riemannPsi x = ∑' n : ℕ, Complex.exp (-(π * ((n + 1 : ℕ) : ℂ) ^ 2 * (x : ℂ))) := by
  unfold riemannPsi
  have him : 0 < ((x : ℂ) * Complex.I).im := by simpa using hx
  rw [← (hasSum_nat_jacobiTheta him).tsum_eq]
  refine tsum_congr fun n => ?_
  congr 1
  push_cast
  calc (π : ℂ) * Complex.I * ((n : ℂ) + 1) ^ 2 * ((x : ℂ) * Complex.I)
      = (π : ℂ) * ((n : ℂ) + 1) ^ 2 * (x : ℂ) * Complex.I ^ 2 := by ring
    _ = (π : ℂ) * ((n : ℂ) + 1) ^ 2 * (x : ℂ) * (-1) := by rw [Complex.I_sq]
    _ = -((π : ℂ) * ((n : ℂ) + 1) ^ 2 * (x : ℂ)) := by ring

/-- Imaginary-axis modular transformation `θ(i / x) = √x * θ(ix)` for `x > 0`,
derived directly from Mathlib's `jacobiTheta_S_smul`. -/
@[blueprint "the:satograssmannian-wave1-jacobitheta-imag-inv"
  (title := "Imaginary-axis modular transformation of $\\theta(ix)$")
  (statement := /-- For every $x > 0$, $\theta(i/x) = \sqrt{x}\,\theta(ix)$. -/)]
theorem jacobiTheta_imag_inv {x : ℝ} (hx : 0 < x) :
    jacobiTheta (((x⁻¹ : ℝ) : ℂ) * Complex.I) =
      ((Real.sqrt x : ℝ) : ℂ) * jacobiTheta ((x : ℂ) * Complex.I) := by
  let τ : ℍ := ⟨(x : ℂ) * Complex.I, by simpa using hx⟩
  have hS := jacobiTheta_S_smul τ
  have hS_arg : (↑(ModularGroup.S • τ) : ℂ) = ((x⁻¹ : ℝ) : ℂ) * Complex.I := by
    rw [UpperHalfPlane.modular_S_smul]
    change (-((x : ℂ) * Complex.I))⁻¹ = ((x⁻¹ : ℝ) : ℂ) * Complex.I
    have hxC : (x : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hx.ne'
    rw [Complex.ofReal_inv]
    field_simp [hxC, Complex.I_ne_zero]
    rw [Complex.I_sq]
  have hsqrt : (-Complex.I * (τ : ℂ)) ^ (1 / 2 : ℂ) = ((Real.sqrt x : ℝ) : ℂ) := by
    have hprod : -Complex.I * (τ : ℂ) = (x : ℂ) := by
      change -Complex.I * ((x : ℂ) * Complex.I) = (x : ℂ)
      calc -Complex.I * ((x : ℂ) * Complex.I) = -(Complex.I ^ 2) * (x : ℂ) := by ring
        _ = -(-1) * (x : ℂ) := by rw [Complex.I_sq]
        _ = (x : ℂ) := by ring
    rw [hprod, Real.sqrt_eq_rpow]
    have hhalf : (1 / 2 : ℂ) = (((1 / 2 : ℝ) : ℝ) : ℂ) := by push_cast; rfl
    rw [hhalf, ← Complex.ofReal_cpow hx.le (1 / 2 : ℝ)]
  rw [hS_arg, hsqrt] at hS
  exact hS

/-- **Riemann's 1859 Theta Functional Equation:**
`1 + 2 * ψ(1/x) = √x * (1 + 2 * ψ(x))` for every `x > 0`. -/
@[blueprint "the:satograssmannian-wave1-riemannpsi-modular"
  (title := "Riemann's 1859 functional equation for $\\psi(x)$")
  (statement := /-- For every $x > 0$, $1 + 2\psi(1/x) = \sqrt{x}\,(1 + 2\psi(x))$. -/)]
theorem riemannPsi_modular_eq {x : ℝ} (hx : 0 < x) :
    1 + 2 * riemannPsi x⁻¹ = ((Real.sqrt x : ℝ) : ℂ) * (1 + 2 * riemannPsi x) := by
  unfold riemannPsi
  have h1 : (1 : ℂ) + 2 * ((jacobiTheta (((x⁻¹ : ℝ) : ℂ) * Complex.I) - 1) / 2) =
      jacobiTheta (((x⁻¹ : ℝ) : ℂ) * Complex.I) := by ring
  have h2 : (1 : ℂ) + 2 * ((jacobiTheta ((x : ℂ) * Complex.I) - 1) / 2) =
      jacobiTheta ((x : ℂ) * Complex.I) := by ring
  rw [h1, h2]
  exact jacobiTheta_imag_inv hx

/-- Strict positivity `(riemannPsi x).re > 0` and reality `(riemannPsi x).im = 0` for `x > 0`. -/
@[blueprint "the:satograssmannian-wave1-riemannpsi-real-pos"
  (title := "Reality and strict positivity of $\\psi(x)$ for $x > 0$")
  (statement := /-- For every $x > 0$, $\operatorname{Im}\psi(x) = 0$ and
    $\operatorname{Re}\psi(x) > 0$. -/)]
theorem riemannPsi_im_zero_and_re_pos {x : ℝ} (hx : 0 < x) :
    (riemannPsi x).im = 0 ∧ 0 < (riemannPsi x).re := by
  rw [riemannPsi_eq_tsum hx]
  have hterm : ∀ n : ℕ,
      Complex.exp (-(π * ((n + 1 : ℕ) : ℂ) ^ 2 * (x : ℂ))) =
        ((Real.exp (-(π * ((n + 1 : ℕ) : ℝ) ^ 2 * x)) : ℝ) : ℂ) := by
    intro n
    rw [Complex.ofReal_exp]
    push_cast
    rfl
  have hsummR : Summable (fun n : ℕ => Real.exp (-(π * ((n + 1 : ℕ) : ℝ) ^ 2 * x))) := by
    have hgeom : Summable (fun n : ℕ => (Real.exp (-π * x)) ^ (n + 1)) := by
      refine (summable_geometric_of_lt_one (Real.exp_pos _).le ?_).comp_injective
        (fun _ _ h => Nat.succ.inj h)
      exact Real.exp_lt_one_iff.mpr (by nlinarith [Real.pi_pos])
    refine Summable.of_nonneg_of_le (fun n => (Real.exp_pos _).le) (fun n => ?_) hgeom
    rw [← Real.exp_nat_mul]
    refine Real.exp_le_exp.mpr ?_
    have hsq : ((n + 1 : ℕ) : ℝ) ≤ ((n + 1 : ℕ) : ℝ) ^ 2 := by
      have h1 : (1 : ℝ) ≤ ((n + 1 : ℕ) : ℝ) := by exact_mod_cast Nat.succ_pos n
      nlinarith
    have hpx : 0 < π * x := mul_pos Real.pi_pos hx
    nlinarith
  have hsum_eq : (∑' n : ℕ, Complex.exp (-(π * ((n + 1 : ℕ) : ℂ) ^ 2 * (x : ℂ)))) =
      ((∑' n : ℕ, Real.exp (-(π * ((n + 1 : ℕ) : ℝ) ^ 2 * x)) : ℝ) : ℂ) := by
    simp_rw [hterm]
    exact (Complex.ofRealCLM.map_tsum hsummR).symm
  rw [hsum_eq, Complex.ofReal_im, Complex.ofReal_re]
  refine ⟨rfl, (Real.exp_pos _).trans_le (hsummR.le_tsum 0 fun k _ => (Real.exp_pos _).le)⟩

/-- Explicit exponential decay bound `‖ψ(x)‖ ≤ exp(-π x) / (1 - exp(-π x))` for `x > 0`. -/
@[blueprint "the:satograssmannian-wave1-riemannpsi-decay"
  (title := "Explicit exponential decay bound for $\\psi(x)$")
  (statement := /-- For every $x > 0$,
    $\|\psi(x)\| \le \frac{e^{-\pi x}}{1 - e^{-\pi x}}$. -/)]
theorem norm_riemannPsi_le {x : ℝ} (hx : 0 < x) :
    ‖riemannPsi x‖ ≤ Real.exp (-π * x) / (1 - Real.exp (-π * x)) := by
  unfold riemannPsi
  have him : 0 < ((x : ℂ) * Complex.I).im := by simpa using hx
  have h := norm_jacobiTheta_sub_one_le him
  have him_eq : ((x : ℂ) * Complex.I).im = x := by simp
  rw [him_eq] at h
  rw [norm_div, Complex.norm_ofNat]
  calc ‖jacobiTheta ((x : ℂ) * Complex.I) - 1‖ / 2
      ≤ (2 / (1 - Real.exp (-π * x)) * Real.exp (-π * x)) / 2 :=
        div_le_div_of_nonneg_right h (by norm_num)
    _ = Real.exp (-π * x) / (1 - Real.exp (-π * x)) := by ring

/-- Single exponential term `g_n(x) = exp(-π n² x)` of `riemannPsi`. -/
noncomputable def psiTerm (n : ℕ) (x : ℝ) : ℝ :=
  Real.exp (-(π * (n : ℝ) ^ 2 * x))

/-- **Exact Differential-Operator Bridge Between `riemannPsi` and `dbnPhi`:**
At `x = exp(4u)`, the Jacobi-theta kernel summand `dbnPhiTerm n u` equals
`x^(5/4) * (2 x g_n''(x) + 3 g_n'(x))` for `g_n(x) = exp(-π n² x)`. -/
@[blueprint "the:satograssmannian-wave1-dbnphiterm-eq-psiterm-deriv"
  (title := "Exact differential-operator bridge from $\\psi(x)$ to $\\Phi(u)$")
  (statement := /-- For $g_n(x) = e^{-\pi n^2 x}$ and $x = e^{4u}$,
    $\Phi_n(u) = x^{5/4}\bigl(2 x g_n''(x) + 3 g_n'(x)\bigr)$. -/)]
theorem dbnPhiTerm_eq_psiTerm_deriv (n : ℕ) (u : ℝ) :
    dbnPhiTerm n u =
      (Real.exp (4 * u)) ^ ((5 : ℝ) / 4) *
        (2 * Real.exp (4 * u) * deriv (deriv (psiTerm n)) (Real.exp (4 * u)) +
          3 * deriv (psiTerm n) (Real.exp (4 * u))) := by
  have hd1 : ∀ x : ℝ, HasDerivAt (psiTerm n) (-(π * (n : ℝ) ^ 2) * Real.exp (-(π * (n : ℝ) ^ 2 * x))) x := by
    intro x
    unfold psiTerm
    have hlin : HasDerivAt (fun t : ℝ => -(π * (n : ℝ) ^ 2 * t)) (-(π * (n : ℝ) ^ 2)) x := by
      have h1 : HasDerivAt (fun t : ℝ => (π * (n : ℝ) ^ 2) * t) (π * (n : ℝ) ^ 2) x := by
        simpa using (hasDerivAt_id x).const_mul (π * (n : ℝ) ^ 2)
      exact h1.fun_neg
    simpa [mul_comm] using hlin.exp
  have hderiv1 : deriv (psiTerm n) = fun x => -(π * (n : ℝ) ^ 2) * Real.exp (-(π * (n : ℝ) ^ 2 * x)) := by
    funext x
    exact (hd1 x).deriv
  have hd2 : ∀ x : ℝ, HasDerivAt (deriv (psiTerm n))
      ((π * (n : ℝ) ^ 2) ^ 2 * Real.exp (-(π * (n : ℝ) ^ 2 * x))) x := by
    intro x
    rw [hderiv1]
    have hlin : HasDerivAt (fun t : ℝ => -(π * (n : ℝ) ^ 2 * t)) (-(π * (n : ℝ) ^ 2)) x := by
      have h1 : HasDerivAt (fun t : ℝ => (π * (n : ℝ) ^ 2) * t) (π * (n : ℝ) ^ 2) x := by
        simpa using (hasDerivAt_id x).const_mul (π * (n : ℝ) ^ 2)
      exact h1.fun_neg
    have hexp := hlin.exp
    have hmul := hexp.const_mul (-(π * (n : ℝ) ^ 2))
    convert hmul using 1
    ring
  rw [(hd2 (Real.exp (4 * u))).deriv, (hd1 (Real.exp (4 * u))).deriv]
  have h54 : (Real.exp (4 * u)) ^ ((5 : ℝ) / 4) = Real.exp (5 * u) := by
    rw [← Real.exp_mul]
    congr 1; ring
  have h9 : Real.exp (5 * u) * Real.exp (4 * u) = Real.exp (9 * u) := by
    rw [← Real.exp_add]; congr 1; ring
  rw [h54]
  unfold dbnPhiTerm
  rw [← h9]
  ring

/-! ## Part 3 (`RH-INF-1`, `RH-INF-2`, `RH-INF-6`, & `Path 3`): Borel–Carathéodory, Three-Lines, & Stirling -/

/-- **Borel–Carathéodory Bound for `riemannXi`:**
If `Re(riemannXi w) ≤ M` (with `M > 0`) on `ball 0 R`, then for all `z ∈ ball 0 R`,
`‖riemannXi z‖ ≤ 2 * M * ‖z‖ / (R - ‖z‖) + (1/2) * (R + ‖z‖) / (R - ‖z‖)`. -/
@[blueprint "the:satograssmannian-wave1-xi-borel-caratheodory"
  (title := "Borel--Carathéodory bound for $\\xi(s)$")
  (statement := /-- If $M > 0$, $R > 0$, and $\operatorname{Re}\xi(w) \le M$ on $\|w\| < R$,
    then for all $\|z\| < R$,
    $\|\xi(z)\| \le \frac{2 M \|z\|}{R - \|z\|} + \frac{R + \|z\|}{2(R - \|z\|)}$. -/)]
theorem riemannXi_borelCaratheodory {M R : ℝ} (hM : 0 < M) (hR : 0 < R)
    (hre : ∀ w ∈ ball (0 : ℂ) R, (riemannXi w).re ≤ M) {z : ℂ} (hz : z ∈ ball (0 : ℂ) R) :
    ‖riemannXi z‖ ≤ 2 * M * ‖z‖ / (R - ‖z‖) + (1 / 2) * (R + ‖z‖) / (R - ‖z‖) := by
  have hBC := Complex.borelCaratheodory (f := riemannXi) hM
    differentiable_riemannXi.differentiableOn hre hR hz
  have hnorm0 : ‖riemannXi 0‖ = (1 / 2 : ℝ) := by rw [riemannXi_zero]; norm_num
  simpa [hnorm0] using hBC

/-- **Borel–Carathéodory Bound for Any Holomorphic Log-Branch on a Zero-Free Ball:**
Directly applies `Complex.borelCaratheodory` to a holomorphic branch `g` with `g 0 = c₀`
(such as `log(ξ(s) / ξ(0))` on a zero-free disk in `RH-INF-1` / `RH-INF-6` / `Path 3`). -/
@[blueprint "the:satograssmannian-wave1-logbranch-borel-caratheodory"
  (title := "Borel--Carathéodory bound for normalized holomorphic log-branches")
  (statement := /-- If $g$ is holomorphic on $\|w\| < R$ with $g(0) = 0$ and
    $\operatorname{Re} g(w) \le M$ ($M > 0$), then
    $\|g(z)\| \le \frac{2 M \|z\|}{R - \|z\|}$ for all $\|z\| < R$. -/)]
theorem normalized_logBranch_borelCaratheodory {g : ℂ → ℂ} {M R : ℝ} (hM : 0 < M) (hR : 0 < R)
    (hg : DifferentiableOn ℂ g (ball 0 R)) (hg0 : g 0 = 0)
    (hre : ∀ w ∈ ball (0 : ℂ) R, (g w).re ≤ M) {z : ℂ} (hz : z ∈ ball (0 : ℂ) R) :
    ‖g z‖ ≤ 2 * M * ‖z‖ / (R - ‖z‖) := by
  have hBC := Complex.borelCaratheodory hM hg hre hR hz
  simpa [hg0] using hBC

/-- **Hadamard Three-Lines Convexity Across the Critical Strip `[0, 1]`:**
For any strip-bounded holomorphic function `f` on `0 ≤ Re(s) ≤ 1` (e.g., damped `riemannXi`
or a `Path 3` adelic counterterm ratio), bounded by `M₀` on `Re(s) = 0` and `M₁` on `Re(s) = 1`,
`‖f s‖ ≤ M₀ ^ (1 - s.re) * M₁ ^ s.re`. -/
@[blueprint "the:satograssmannian-wave1-hadamard-three-lines-strip"
  (title := "Hadamard three-lines convexity across the critical strip")
  (statement := /-- For any bounded holomorphic $f$ on $0 \le \operatorname{Re}(s) \le 1$ with
    $\|f(it)\| \le M_0$ and $\|f(1 + it)\| \le M_1$, we have
    $\|f(s)\| \le M_0^{1 - \operatorname{Re}(s)} M_1^{\operatorname{Re}(s)}$. -/)]
theorem hadamard_three_lines_critical_strip {f : ℂ → ℂ} {M₀ M₁ : ℝ}
    (hd : DiffContOnCl ℂ f (Complex.HadamardThreeLines.verticalStrip 0 1))
    (hB : BddAbove ((norm ∘ f) '' Complex.HadamardThreeLines.verticalClosedStrip 0 1))
    (h0 : ∀ z ∈ Complex.re ⁻¹' {(0 : ℝ)}, ‖f z‖ ≤ M₀)
    (h1 : ∀ z ∈ Complex.re ⁻¹' {(1 : ℝ)}, ‖f z‖ ≤ M₁)
    {s : ℂ} (hs0 : 0 ≤ s.re) (hs1 : s.re ≤ 1) :
    ‖f s‖ ≤ M₀ ^ (1 - s.re) * M₁ ^ s.re := by
  have h := Complex.HadamardThreeLines.norm_le_interp_of_mem_verticalClosedStrip'
    (f := f) (l := 0) (u := 1) (a := M₀) (b := M₁) (z := s)
    (by norm_num) ⟨hs0, hs1⟩ hd hB h0 h1
  simpa using h

/-- **Stirling Lower Bound for `Real.Gamma (n + 1)`:**
Directly connects Mathlib's `Stirling.le_factorial_stirling` to `Real.Gamma (n + 1)`. -/
@[blueprint "the:satograssmannian-wave1-stirling-gamma-lower"
  (title := "Stirling lower bound for $\\Gamma(n + 1)$")
  (statement := /-- For every $n \in \mathbb{N}$,
    $\sqrt{2\pi n}\,(n / e)^n \le \Gamma(n + 1)$. -/)]
theorem stirling_gamma_nat_lower (n : ℕ) :
    Real.sqrt (2 * π * n) * ((n : ℝ) / Real.exp 1) ^ n ≤ Real.Gamma (n + 1) := by
  rw [Real.Gamma_nat_eq_factorial]
  exact Stirling.le_factorial_stirling n

/-- **Logarithmic Stirling Lower Bound for `Real.log (Real.Gamma (n + 1))`:**
Provides the exact `n log n - n + (1/2) log (2π n)` order-1 growth lower bound. -/
@[blueprint "the:satograssmannian-wave1-stirling-log-gamma-lower"
  (title := "Logarithmic Stirling lower bound for $\\log \\Gamma(n + 1)$")
  (statement := /-- For every $n \ge 1$,
    $\tfrac{1}{2}\log(2\pi n) + n\log n - n \le \log\Gamma(n + 1)$. -/)]
theorem stirling_log_gamma_nat_lower {n : ℕ} (hn : n ≠ 0) :
    Real.log (Real.sqrt (2 * π * n)) + n * Real.log n - n ≤ Real.log (Real.Gamma (n + 1)) := by
  rw [Real.Gamma_nat_eq_factorial]
  have h := Stirling.le_log_factorial_stirling hn
  have hsqrt : Real.log (Real.sqrt (2 * π * n)) = Real.log (2 * π) / 2 + Real.log n / 2 := by
    rw [Real.log_sqrt (by positivity), Real.log_mul (by positivity) (Nat.cast_ne_zero.mpr hn), add_div]
  linarith

/-- **Phragmén–Lindelöf Vertical-Strip Principle on the Critical Strip `0 ≤ Re(s) ≤ 1`:**
Wraps Mathlib's `PhragmenLindelof.vertical_strip` directly for critical-strip growth bounds. -/
@[blueprint "the:satograssmannian-wave1-phragmen-lindelof-strip"
  (title := "Phragmén--Lindelöf vertical-strip bound on $0 \\le \\operatorname{Re}(s) \\le 1$")
  (statement := /-- Any holomorphic $f$ on $0 < \operatorname{Re}(s) < 1$ continuous on the closed
    strip with sub-double-exponential growth and $\|f\| \le C$ on $\operatorname{Re}(s) \in \{0, 1\}$
    satisfies $\|f(s)\| \le C$ throughout $0 \le \operatorname{Re}(s) \le 1$. -/)]
theorem phragmen_lindelof_critical_strip {f : ℂ → ℂ} {C : ℝ}
    (hd : DiffContOnCl ℂ f (Complex.re ⁻¹' Set.Ioo 0 1))
    (hgrowth : ∃ c < Real.pi / (1 - 0), ∃ B : ℝ,
      f =O[Filter.comap (fun z : ℂ => |z.im|) atTop ⊓ Filter.principal (Complex.re ⁻¹' Set.Ioo 0 1)]
        fun z => Real.exp (B * Real.exp (c * |z.im|)))
    (h0 : ∀ z : ℂ, z.re = 0 → ‖f z‖ ≤ C)
    (h1 : ∀ z : ℂ, z.re = 1 → ‖f z‖ ≤ C)
    {s : ℂ} (hs0 : 0 ≤ s.re) (hs1 : s.re ≤ 1) :
    ‖f s‖ ≤ C :=
  PhragmenLindelof.vertical_strip hd hgrowth h0 h1 hs0 hs1

/-- **Asymptotic Stirling Equivalence for `Real.Gamma (n + 1)`:**
Directly wraps `Stirling.factorial_isEquivalent_stirling`. -/
@[blueprint "the:satograssmannian-wave1-stirling-gamma-equiv"
  (title := "Asymptotic Stirling equivalence for $\\Gamma(n + 1)$")
  (statement := /-- $\Gamma(n + 1) \sim \sqrt{2\pi n}\,(n/e)^n$ as $n \to \infty$. -/)]
theorem stirling_gamma_nat_isEquivalent :
    Asymptotics.IsEquivalent atTop (fun n : ℕ => Real.Gamma (n + 1))
      (fun n : ℕ => Real.sqrt (2 * n * π) * ((n : ℝ) / Real.exp 1) ^ n) :=
  Stirling.factorial_isEquivalent_stirling.congr_left
    (Filter.Eventually.of_forall fun n => (Real.Gamma_nat_eq_factorial n).symm)

end Signals.SatoGrassmannian.RHMathlibWave1
