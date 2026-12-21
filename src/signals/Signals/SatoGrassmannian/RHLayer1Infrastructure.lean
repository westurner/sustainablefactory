module

public import Architect
public import Mathlib.NumberTheory.LSeries.HardyZ
public import Mathlib.NumberTheory.LSeries.RiemannZetaLogDeriv
public import Mathlib.NumberTheory.LSeries.ZetaZeros
public import Signals.SatoGrassmannian.AdelicRenormalization
public import Signals.SatoGrassmannian.AlpogeRHBridge
public import Signals.SatoGrassmannian.ClassicalRHBridge
public import Signals.SatoGrassmannian.ConnesProlateOperator
public import Signals.SatoGrassmannian.RHGaps

@[expose] public section

/-!
# Layer 1 Classical RH Infrastructure (`RH-INF-1`–`RH-INF-6`)

Unconditional, zero-`sorry`, zero-axiom Mathlib v4.36.0 infrastructure supporting the
concrete `ClassicalRHBridge` toward the open Millennium frontier (`Stage RH-5`):

1. **`RH-INF-1` (Zero-Set Topology & Hadamard Pair Factors for `riemannXi`):**
   Using Mathlib's `ZetaZeros`, defines `riemannXiZeros`, proves strip confinement,
   closedness, discreteness, compact finiteness, countability, finite box truncations
   `riemannXiZerosInBox`, and algebraic identities for paired Hadamard factors
   `hadamardPairFactor ρ s = (1 - s / ρ) * (1 - s / (1 - ρ))`.
2. **`RH-INF-2` (Zero-Counting Function `N(T)` & Sub-Gaussian Summability):**
   Defines `riemannZetaZeroCountUp T` and `riemannZetaZeroCountOffRealBox T` via `Set.ncard`,
   proves monotonicity, vanishing for `T ≤ 0`, exact `2 * N(T)` conjugation symmetry, and
   bridges weak growth bounds into `AlpogeRHBridge.summable_strip_subgaussian_of_sqrt_growth`.
3. **`RH-INF-3` (Logarithmic Derivative & Weil Prime-Power Terms):**
   Re-exports Tao's `logDeriv_riemannZeta_one_sub` for `riemannZeta` and defines the
   concrete prime-power Weil explicit-formula summand `weilPrimeTerm` and spectral pair
   term `weilSpectralPairTerm` with exact symmetry, reality, and positivity lemmas.
4. **`RH-INF-4` (Hardy `Z`-Function ↔ `riemannXiSpectral` Bridge & IVT Zero Locator):**
   Uses Mathlib's `HardyZ` to express `(riemannXiSpectral (t : ℂ)).re` as a strictly
   negative real multiple of `hardyZ t`, proves `hardyZ t = 0 ↔ riemannXiSpectral (t : ℂ) = 0`,
   proves unconditional IVT sign-change zero location strictly on the critical line, and
   connects directly to `dBNConstant` and `dBN_eq_zero_and_RH`.
5. **`RH-INF-5` (Parity Decomposition & `ProlateFourierCommutationBridge` Interface):**
   Proves even/odd projection algebra, parity invariance of `riemannXiSpectral` and `hardyZ`,
   and wires `ProlateFourierCommutationBridge` directly to `_root_.RiemannHypothesis`.
6. **`RH-INF-6` (Zero-Free Half-Planes & Finite-Height Critical-Line Certificates):**
   Proves unconditional nonvanishing of `riemannXi` on `Re(s) ≥ 1` and `Re(s) ≤ 0`, defines
   `FiniteHeightCriticalLineCert T₀`, proves monotonicity, equivalence with bounded
   `AllRealZeros riemannXiSpectral`, and `riemannHypothesis_of_forall_finiteHeightCriticalLineCert`.

No open Millennium theorem (`_root_.RiemannHypothesis`, full Hadamard factorization,
full Riemann–von Mangoldt asymptotic, or full Weil explicit formula) is axiomatized here.
-/

namespace Signals.SatoGrassmannian.RHLayer1Infrastructure

open Complex Real Filter Topology
open Signals.SatoGrassmannian.RHGaps
open Signals.SatoGrassmannian.RemainingGaps
open Signals.SatoGrassmannian.AlpogeRHBridge
open Signals.SatoGrassmannian.AdelicRenormalization
open Signals.SatoGrassmannian.ConnesProlateOperator
open Signals.SatoGrassmannian.ClassicalRHBridge

/-! ## RH-INF-1: Zero-Set Topology & Hadamard Pair Factors for `riemannXi` -/

/-- The zero set of the entire function `riemannXi`. -/
@[blueprint "def:satograssmannian-rhlayer1-riemannxizeros" (title := "satograssmannian-rhlayer1: riemannXiZeros")]
noncomputable def riemannXiZeros : Set ℂ :=
  riemannXi ⁻¹' {0}

@[simp]
theorem mem_riemannXiZeros_iff {s : ℂ} :
    s ∈ riemannXiZeros ↔ riemannXi s = 0 := Iff.rfl

/-- Exact equality between `riemannXiZeros` and nontrivial zeros of `riemannZeta`. -/
@[blueprint "the:satograssmannian-rhlayer1-riemannxizeros-eq-nontrivial" (title := "satograssmannian-rhlayer1: riemannXiZeros_eq_nonTrivial")]
theorem riemannXiZeros_eq_nonTrivial :
    riemannXiZeros = { s : ℂ | NonTrivialRiemannZetaZero s } := by
  ext s
  exact riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s

/-- Every zero of `riemannXi` lies strictly inside the open critical strip `0 < Re(s) < 1`. -/
@[blueprint "the:satograssmannian-rhlayer1-riemannxizeros-subset-strip" (title := "satograssmannian-rhlayer1: riemannXiZeros_subset_strip")]
theorem riemannXiZeros_subset_strip {s : ℂ} (hs : s ∈ riemannXiZeros) :
    0 < s.re ∧ s.re < 1 :=
  nonTrivialRiemannZetaZero_in_strip ((riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mp hs)

/-- `riemannXiZeros` is a subset of Mathlib's `riemannZetaZeros`. -/
@[blueprint "the:satograssmannian-rhlayer1-riemannxizeros-subset-zetazeros" (title := "satograssmannian-rhlayer1: riemannXiZeros_subset_riemannZetaZeros")]
theorem riemannXiZeros_subset_riemannZetaZeros :
    riemannXiZeros ⊆ riemannZetaZeros := by
  intro s hs
  exact ((riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mp hs).1

/-- `riemannXiZeros` is closed in `ℂ`. -/
@[blueprint "the:satograssmannian-rhlayer1-isclosed-riemannxizeros" (title := "satograssmannian-rhlayer1: isClosed_riemannXiZeros")]
theorem isClosed_riemannXiZeros : IsClosed riemannXiZeros :=
  isClosed_singleton.preimage differentiable_riemannXi.continuous

/-- `riemannXiZeros` is discrete in `ℂ` (inherited from Mathlib's `isDiscrete_riemannZetaZeros`). -/
@[blueprint "the:satograssmannian-rhlayer1-isdiscrete-riemannxizeros" (title := "satograssmannian-rhlayer1: isDiscrete_riemannXiZeros")]
theorem isDiscrete_riemannXiZeros : IsDiscrete riemannXiZeros :=
  isDiscrete_riemannZetaZeros.mono riemannXiZeros_subset_riemannZetaZeros

/-- Any compact subset of `ℂ` contains only finitely many zeros of `riemannXi`. -/
@[blueprint "the:satograssmannian-rhlayer1-compact-inter-finite" (title := "satograssmannian-rhlayer1: isCompact_inter_riemannXiZeros_finite")]
theorem isCompact_inter_riemannXiZeros_finite {S : Set ℂ} (hS : IsCompact S) :
    (S ∩ riemannXiZeros).Finite :=
  (hS.inter_riemannZetaZeros_finite).subset fun _ h =>
    ⟨h.1, riemannXiZeros_subset_riemannZetaZeros h.2⟩

/-- Closed height-`T` critical-strip truncation of `riemannXiZeros`. -/
@[blueprint "def:satograssmannian-rhlayer1-riemannxizerosinbox" (title := "satograssmannian-rhlayer1: riemannXiZerosInBox")]
noncomputable def riemannXiZerosInBox (T : ℝ) : Set ℂ :=
  { s : ℂ | s ∈ riemannXiZeros ∧ |s.im| ≤ T }

/-- The height-`T` critical-strip truncation `riemannXiZerosInBox T` is unconditionally finite
for every `T : ℝ`. -/
@[blueprint "the:satograssmannian-rhlayer1-riemannxizerosinbox-finite" (title := "satograssmannian-rhlayer1: riemannXiZerosInBox_finite")]
theorem riemannXiZerosInBox_finite (T : ℝ) : (riemannXiZerosInBox T).Finite := by
  let B : Set ℂ := Metric.closedBall 0 (1 + |T|)
  have hB : IsCompact B := isCompact_closedBall 0 (1 + |T|)
  refine (isCompact_inter_riemannXiZeros_finite hB).subset ?_
  rintro s ⟨hsZ, hsIm⟩
  refine ⟨?_, hsZ⟩
  obtain ⟨h0, h1⟩ := riemannXiZeros_subset_strip hsZ
  rw [Metric.mem_closedBall, dist_zero_right]
  have hre : |s.re| ≤ 1 := by rw [abs_of_pos h0]; exact h1.le
  have him : |s.im| ≤ |T| := hsIm.trans (le_abs_self T)
  calc ‖s‖ ≤ |s.re| + |s.im| := Complex.norm_le_abs_re_add_abs_im s
    _ ≤ 1 + |T| := add_le_add hre him

/-- `riemannXiZeros` is countable (countable union of finite height-`n` boxes). -/
@[blueprint "the:satograssmannian-rhlayer1-riemannxizeros-countable" (title := "satograssmannian-rhlayer1: riemannXiZeros_countable")]
theorem riemannXiZeros_countable : riemannXiZeros.Countable := by
  have hsub : riemannXiZeros ⊆ ⋃ n : ℕ, riemannXiZerosInBox (n : ℝ) := by
    intro s hs
    obtain ⟨n, hn⟩ := exists_nat_ge |s.im|
    exact Set.mem_iUnion.mpr ⟨n, hs, hn⟩
  exact (Set.countable_iUnion fun n : ℕ => (riemannXiZerosInBox_finite (n : ℝ)).countable).mono hsub

/-- Functional-equation paired Hadamard elementary factor `(1 - s / ρ) * (1 - s / (1 - ρ))`. -/
@[blueprint "def:satograssmannian-rhlayer1-hadamardpairfactor" (title := "satograssmannian-rhlayer1: hadamardPairFactor")]
noncomputable def hadamardPairFactor (ρ s : ℂ) : ℂ :=
  (1 - s / ρ) * (1 - s / (1 - ρ))

@[simp]
theorem hadamardPairFactor_zero (ρ : ℂ) : hadamardPairFactor ρ 0 = 1 := by
  simp [hadamardPairFactor]

/-- Functional-equation symmetry `hadamardPairFactor (1 - ρ) s = hadamardPairFactor ρ s`. -/
@[blueprint "the:satograssmannian-rhlayer1-hadamardpairfactor-one-sub" (title := "satograssmannian-rhlayer1: hadamardPairFactor_one_sub_symm")]
theorem hadamardPairFactor_one_sub_symm (ρ s : ℂ) :
    hadamardPairFactor (1 - ρ) s = hadamardPairFactor ρ s := by
  unfold hadamardPairFactor
  have h : 1 - (1 - ρ) = ρ := by ring
  rw [h, mul_comm]

/-- `hadamardPairFactor ρ (1 - s) = hadamardPairFactor ρ s`. -/
@[blueprint "the:satograssmannian-rhlayer1-hadamardpairfactor-arg-one-sub" (title := "satograssmannian-rhlayer1: hadamardPairFactor_arg_one_sub")]
theorem hadamardPairFactor_arg_one_sub {ρ : ℂ} (h0 : ρ ≠ 0) (h1 : ρ ≠ 1) (s : ℂ) :
    hadamardPairFactor ρ (1 - s) = hadamardPairFactor ρ s := by
  unfold hadamardPairFactor
  have h1ρ : 1 - ρ ≠ 0 := sub_ne_zero.mpr (Ne.symm h1)
  field_simp [h0, h1ρ]
  ring

/-- `hadamardPairFactor` equals the product of two `weierstrassE1` factors. -/
@[blueprint "the:satograssmannian-rhlayer1-weierstrasse1-pair" (title := "satograssmannian-rhlayer1: weierstrassE1_prod_pair_eq_hadamardPairFactor")]
theorem weierstrassE1_prod_pair_eq_hadamardPairFactor (ρ s : ℂ) :
    weierstrassE1 (-(s / ρ)) * weierstrassE1 (-(s / (1 - ρ))) = hadamardPairFactor ρ s := by
  unfold weierstrassE1 hadamardPairFactor
  ring

/-- Exact zero characterization of `hadamardPairFactor ρ s`. -/
@[blueprint "the:satograssmannian-rhlayer1-hadamardpairfactor-eq-zero-iff" (title := "satograssmannian-rhlayer1: hadamardPairFactor_eq_zero_iff")]
theorem hadamardPairFactor_eq_zero_iff {ρ : ℂ} (h0 : ρ ≠ 0) (h1 : ρ ≠ 1) (s : ℂ) :
    hadamardPairFactor ρ s = 0 ↔ s = ρ ∨ s = 1 - ρ := by
  unfold hadamardPairFactor
  rw [mul_eq_zero]
  have h1ρ : 1 - ρ ≠ 0 := sub_ne_zero.mpr (Ne.symm h1)
  constructor
  · rintro (h | h)
    · left
      have : s / ρ = 1 := (sub_eq_zero.mp h).symm
      exact (div_eq_iff h0).mp this |>.trans (one_mul ρ)
    · right
      have : s / (1 - ρ) = 1 := (sub_eq_zero.mp h).symm
      exact (div_eq_iff h1ρ).mp this |>.trans (one_mul (1 - ρ))
  · rintro (rfl | rfl)
    · left; rw [div_self h0, sub_self]
    · right; rw [div_self h1ρ, sub_self]

/-! ## RH-INF-2: Zero-Counting Function `N(T)` & Sub-Gaussian Summability Bridges -/

/-- Upper half-strip zeros with `0 < Im(ρ) ≤ T`. -/
@[blueprint "def:satograssmannian-rhlayer1-zetazerosetup" (title := "satograssmannian-rhlayer1: riemannZetaZeroSetUp")]
noncomputable def riemannZetaZeroSetUp (T : ℝ) : Set ℂ :=
  { s : ℂ | s ∈ riemannXiZeros ∧ 0 < s.im ∧ s.im ≤ T }

/-- Lower half-strip zeros with `-T ≤ Im(ρ) < 0`. -/
@[blueprint "def:satograssmannian-rhlayer1-zetazerosetdown" (title := "satograssmannian-rhlayer1: riemannZetaZeroSetDown")]
noncomputable def riemannZetaZeroSetDown (T : ℝ) : Set ℂ :=
  { s : ℂ | s ∈ riemannXiZeros ∧ -T ≤ s.im ∧ s.im < 0 }

/-- Off-real zeros in the height-`T` critical strip `0 < |Im(ρ)| ≤ T`. -/
@[blueprint "def:satograssmannian-rhlayer1-zetazerosetoffreal" (title := "satograssmannian-rhlayer1: riemannZetaZeroSetOffReal")]
noncomputable def riemannZetaZeroSetOffReal (T : ℝ) : Set ℂ :=
  { s : ℂ | s ∈ riemannXiZeros ∧ 0 < |s.im| ∧ |s.im| ≤ T }

theorem riemannZetaZeroSetUp_finite (T : ℝ) : (riemannZetaZeroSetUp T).Finite :=
  (riemannXiZerosInBox_finite T).subset fun _ ⟨hs, hpos, hle⟩ =>
    ⟨hs, by rw [abs_of_pos hpos]; exact hle⟩

theorem riemannZetaZeroSetDown_finite (T : ℝ) : (riemannZetaZeroSetDown T).Finite :=
  (riemannXiZerosInBox_finite T).subset fun _ ⟨hs, hge, hneg⟩ =>
    ⟨hs, by rw [abs_of_neg hneg]; linarith⟩

/-- Concrete upper-half-strip zero-counting function `N(T)` (distinct zeros). -/
@[blueprint "def:satograssmannian-rhlayer1-zerocountup" (title := "satograssmannian-rhlayer1: riemannZetaZeroCountUp")]
noncomputable def riemannZetaZeroCountUp (T : ℝ) : ℕ :=
  (riemannZetaZeroSetUp T).ncard

/-- Concrete symmetric off-real zero-counting function (`0 < |Im(ρ)| ≤ T`). -/
@[blueprint "def:satograssmannian-rhlayer1-zerocountoffreal" (title := "satograssmannian-rhlayer1: riemannZetaZeroCountOffReal")]
noncomputable def riemannZetaZeroCountOffReal (T : ℝ) : ℕ :=
  (riemannZetaZeroSetOffReal T).ncard

@[simp]
theorem riemannZetaZeroCountUp_of_nonpos {T : ℝ} (hT : T ≤ 0) :
    riemannZetaZeroCountUp T = 0 := by
  unfold riemannZetaZeroCountUp riemannZetaZeroSetUp
  have hempty : { s : ℂ | s ∈ riemannXiZeros ∧ 0 < s.im ∧ s.im ≤ T } = ∅ := by
    ext s
    simp only [Set.mem_ofPred_eq, Set.mem_empty_iff_false, iff_false, not_and]
    intro _ hpos hle
    linarith
  rw [hempty, Set.ncard_empty]

theorem riemannZetaZeroCountUp_mono {T₁ T₂ : ℝ} (h : T₁ ≤ T₂) :
    riemannZetaZeroCountUp T₁ ≤ riemannZetaZeroCountUp T₂ :=
  Set.ncard_le_ncard
    (fun _ ⟨hs, hpos, hle⟩ => ⟨hs, hpos, hle.trans h⟩)
    (riemannZetaZeroSetUp_finite T₂)

/-- Exact conjugation symmetry `N_offReal(T) = 2 * N_up(T)` for all `T : ℝ`. -/
@[blueprint "the:satograssmannian-rhlayer1-zerocount-symmetry" (title := "satograssmannian-rhlayer1: riemannZetaZeroCountOffReal_eq_two_mul_up")]
theorem riemannZetaZeroCountOffReal_eq_two_mul_up (T : ℝ) :
    riemannZetaZeroCountOffReal T = 2 * riemannZetaZeroCountUp T := by
  have hunion : riemannZetaZeroSetOffReal T =
      riemannZetaZeroSetUp T ∪ riemannZetaZeroSetDown T := by
    ext s
    simp only [riemannZetaZeroSetOffReal, riemannZetaZeroSetUp, riemannZetaZeroSetDown,
      Set.mem_union, Set.mem_ofPred_eq]
    constructor
    · rintro ⟨hs, habs_pos, habs_le⟩
      rcases lt_or_gt_of_ne (abs_pos.mp habs_pos) with hneg | hpos
      · right; refine ⟨hs, ?_, hneg⟩; rw [abs_of_neg hneg] at habs_le; linarith
      · left; refine ⟨hs, hpos, ?_⟩; rw [abs_of_pos hpos] at habs_le; exact habs_le
    · rintro (⟨hs, hpos, hle⟩ | ⟨hs, hge, hneg⟩)
      · exact ⟨hs, abs_pos.mpr hpos.ne', by rw [abs_of_pos hpos]; exact hle⟩
      · exact ⟨hs, abs_pos.mpr hneg.ne, by rw [abs_of_neg hneg]; linarith⟩
  have hdisj : Disjoint (riemannZetaZeroSetUp T) (riemannZetaZeroSetDown T) := by
    rw [Set.disjoint_left]
    intro s hsU hsD
    linarith [hsU.2.1, hsD.2.2]
  have himg : (starRingEnd ℂ) '' riemannZetaZeroSetUp T = riemannZetaZeroSetDown T := by
    ext s
    constructor
    · rintro ⟨w, ⟨hwZ, hwPos, hwLe⟩, rfl⟩
      refine ⟨?_, ?_, ?_⟩
      · change riemannXi (starRingEnd ℂ w) = 0
        rw [riemannXi_conj, hwZ, map_zero]
      · simp [Complex.conj_im]; linarith
      · simp [Complex.conj_im]; exact hwPos
    · rintro ⟨hsZ, hsGe, hsNeg⟩
      refine ⟨starRingEnd ℂ s, ⟨?_, ?_, ?_⟩, ?_⟩
      · change riemannXi (starRingEnd ℂ s) = 0
        rw [riemannXi_conj, hsZ, map_zero]
      · simp [Complex.conj_im]; exact hsNeg
      · simp [Complex.conj_im]; linarith
      · simp
  have hcardDown : (riemannZetaZeroSetDown T).ncard = (riemannZetaZeroSetUp T).ncard := by
    rw [← himg]
    exact Set.ncard_image_of_injective _ (starRingEnd ℂ).injective
  unfold riemannZetaZeroCountOffReal riemannZetaZeroCountUp
  rw [hunion, Set.ncard_union_eq hdisj (riemannZetaZeroSetUp_finite T)
    (riemannZetaZeroSetDown_finite T), hcardDown, two_mul]

/-- Bridges any Riemann–von Mangoldt-compatible `√`-growth lower bound on spectral zero
ordinates directly to `AlpogeRHBridge.summable_strip_subgaussian_of_sqrt_growth`. -/
@[blueprint "the:satograssmannian-rhlayer1-summable-subgaussian-rvm" (title := "satograssmannian-rhlayer1: summable_strip_subgaussian_of_rvm_lower_bound")]
theorem summable_strip_subgaussian_of_rvm_lower_bound
    (γ : ℕ → ℝ) (m : ℕ → ℕ) (M : ℕ) (c : ℝ)
    (hc : 0 < c) (hm : ∀ n, m n ≤ M)
    (hgrow : ∀ n : ℕ, c * Real.sqrt (n : ℝ) ≤ |γ n|) :
    Summable (fun n : ℕ => (m n : ℝ) * Real.exp (-(γ n ^ 2))) := by
  have hsq : ∀ n : ℕ, c ^ 2 * (n : ℝ) ≤ (((γ n : ℂ).re) ^ 2) := by
    intro n
    simp only [Complex.ofReal_re]
    have h1 : (c * Real.sqrt (n : ℝ)) ^ 2 ≤ |γ n| ^ 2 :=
      pow_le_pow_left₀ (by positivity) (hgrow n) 2
    rw [mul_pow, Real.sq_sqrt (Nat.cast_nonneg n), sq_abs] at h1
    exact h1
  simpa [Complex.ofReal_re] using
    summable_strip_subgaussian_of_sqrt_growth (fun n => (γ n : ℂ)) m M c hc hm hsq

/-! ## RH-INF-3: Logarithmic-Derivative Functional Equation & Weil Prime-Power Terms -/

/-- Direct wrapper around Mathlib's `logDeriv_riemannZeta_one_sub` (Terence Tao, 2026). -/
@[blueprint "the:satograssmannian-rhlayer1-logderiv-zeta-func-eq" (title := "satograssmannian-rhlayer1: logDeriv_riemannZeta_functional_eq")]
theorem logDeriv_riemannZeta_functional_eq {s : ℂ} (hs : ∀ n : ℤ, s ≠ n)
    (hz : riemannZeta s ≠ 0) :
    logDeriv riemannZeta s =
      -logDeriv riemannZeta (1 - s) + Complex.log (2 * π) - Complex.digamma s +
        (π : ℂ) / 2 * Complex.tan ((π : ℂ) * s / 2) :=
  logDeriv_riemannZeta_one_sub hs hz

/-- Concrete prime-power summand in the Weil explicit formula:
`(log p / p^{m/2}) * (f(m log p) + f(-m log p))`. -/
@[blueprint "def:satograssmannian-rhlayer1-weilprimeterm" (title := "satograssmannian-rhlayer1: weilPrimeTerm")]
noncomputable def weilPrimeTerm (f : ℝ → ℂ) (p m : ℕ) : ℂ :=
  ((Real.log p : ℂ) / ((p : ℂ) ^ ((m : ℂ) / 2))) *
    (f ((m : ℝ) * Real.log p) + f (-((m : ℝ) * Real.log p)))

/-- For any even test function `f(-x) = f(x)`, `weilPrimeTerm` simplifies to
`2 * (log p / p^{m/2}) * f(m log p)`. -/
@[blueprint "the:satograssmannian-rhlayer1-weilprimeterm-even" (title := "satograssmannian-rhlayer1: weilPrimeTerm_even_test")]
theorem weilPrimeTerm_even_test {f : ℝ → ℂ} (heven : ∀ x : ℝ, f (-x) = f x) (p m : ℕ) :
    weilPrimeTerm f p m =
      2 * ((Real.log p : ℂ) / ((p : ℂ) ^ ((m : ℂ) / 2))) * f ((m : ℝ) * Real.log p) := by
  unfold weilPrimeTerm
  rw [heven]
  ring

/-- For a real-valued test function `f : ℝ → ℝ` and positive integer `p ≥ 1`,
`weilPrimeTerm` is strictly real-valued. -/
@[blueprint "the:satograssmannian-rhlayer1-weilprimeterm-real" (title := "satograssmannian-rhlayer1: weilPrimeTerm_ofReal_im_zero")]
theorem weilPrimeTerm_ofReal_im_zero (f : ℝ → ℝ) (p m : ℕ) :
    (weilPrimeTerm (fun x => (f x : ℂ)) p m).im = 0 := by
  unfold weilPrimeTerm
  have hpow : ((p : ℂ) ^ ((m : ℂ) / 2)) = ((((p : ℝ) ^ ((m : ℝ) / 2)) : ℝ) : ℂ) := by
    rw [show (m : ℂ) / 2 = (((m : ℝ) / 2 : ℝ) : ℂ) by push_cast; rfl]
    exact (Complex.ofReal_cpow (Nat.cast_nonneg p) ((m : ℝ) / 2)).symm
  rw [hpow]
  have hcast :
      ((Real.log p : ℂ) / ((((p : ℝ) ^ ((m : ℝ) / 2)) : ℝ) : ℂ)) *
        ((f ((m : ℝ) * Real.log p) : ℂ) + (f (-((m : ℝ) * Real.log p)) : ℂ)) =
      (((Real.log p / ((p : ℝ) ^ ((m : ℝ) / 2))) *
        (f ((m : ℝ) * Real.log p) + f (-((m : ℝ) * Real.log p))) : ℝ) : ℂ) := by
    push_cast; rfl
  rw [hcast, Complex.ofReal_im]

/-- Nonnegativity of the real prime-power Weil summand for nonnegative real test functions. -/
@[blueprint "the:satograssmannian-rhlayer1-weilprimeterm-nonneg" (title := "satograssmannian-rhlayer1: weilPrimeTerm_ofReal_re_nonneg")]
theorem weilPrimeTerm_ofReal_re_nonneg {f : ℝ → ℝ} (hf : ∀ x : ℝ, 0 ≤ f x)
    {p : ℕ} (hp : 1 ≤ p) (m : ℕ) :
    0 ≤ (weilPrimeTerm (fun x => (f x : ℂ)) p m).re := by
  unfold weilPrimeTerm
  have hpow : ((p : ℂ) ^ ((m : ℂ) / 2)) = ((((p : ℝ) ^ ((m : ℝ) / 2)) : ℝ) : ℂ) := by
    rw [show (m : ℂ) / 2 = (((m : ℝ) / 2 : ℝ) : ℂ) by push_cast; rfl]
    exact (Complex.ofReal_cpow (Nat.cast_nonneg p) ((m : ℝ) / 2)).symm
  rw [hpow]
  have hcast :
      ((Real.log p : ℂ) / ((((p : ℝ) ^ ((m : ℝ) / 2)) : ℝ) : ℂ)) *
        ((f ((m : ℝ) * Real.log p) : ℂ) + (f (-((m : ℝ) * Real.log p)) : ℂ)) =
      (((Real.log p / ((p : ℝ) ^ ((m : ℝ) / 2))) *
        (f ((m : ℝ) * Real.log p) + f (-((m : ℝ) * Real.log p))) : ℝ) : ℂ) := by
    push_cast; rfl
  rw [hcast, Complex.ofReal_re]
  have hp1 : (1 : ℝ) ≤ (p : ℝ) := by exact_mod_cast hp
  have hlog : 0 ≤ Real.log (p : ℝ) := Real.log_nonneg hp1
  have hden : 0 ≤ (p : ℝ) ^ ((m : ℝ) / 2) := Real.rpow_nonneg (by linarith) _
  have hsum : 0 ≤ f ((m : ℝ) * Real.log p) + f (-((m : ℝ) * Real.log p)) :=
    add_nonneg (hf _) (hf _)
  exact mul_nonneg (div_nonneg hlog hden) hsum

/-- Paired spectral term `F(z) + F(-z)` appearing on the zero side of Weil's explicit formula
for `riemannXiSpectral`. -/
@[blueprint "def:satograssmannian-rhlayer1-weilspectralpairterm" (title := "satograssmannian-rhlayer1: weilSpectralPairTerm")]
def weilSpectralPairTerm (F : ℂ → ℂ) (z : ℂ) : ℂ :=
  F z + F (-z)

/-- Exact evenness `weilSpectralPairTerm F (-z) = weilSpectralPairTerm F z`. -/
theorem weilSpectralPairTerm_neg (F : ℂ → ℂ) (z : ℂ) :
    weilSpectralPairTerm F (-z) = weilSpectralPairTerm F z := by
  unfold weilSpectralPairTerm; rw [neg_neg, add_comm]

/-- For Schwarz-symmetric `F`, `weilSpectralPairTerm F z` is invariant under `z ↦ conj z`. -/
theorem weilSpectralPairTerm_conj {F : ℂ → ℂ}
    (hconj : ∀ z : ℂ, F (starRingEnd ℂ z) = starRingEnd ℂ (F z)) (z : ℂ) :
    weilSpectralPairTerm F (starRingEnd ℂ z) = starRingEnd ℂ (weilSpectralPairTerm F z) := by
  unfold weilSpectralPairTerm
  have hneg : -starRingEnd ℂ z = starRingEnd ℂ (-z) := (map_neg (starRingEnd ℂ) z).symm
  rw [hneg, hconj z, hconj (-z), map_add]

/-! ## RH-INF-4: Hardy `Z`-Function ↔ `riemannXiSpectral` Bridge & IVT Zero Locator -/

/-- Exact real-valued bridge relating our entire spectral xi function `riemannXiSpectral (t : ℂ)`
to Mathlib's `hardyZ t`:
`Ξ(t) = -(1/2) * (1/4 + t²) * ‖Γ_ℝ(1/2 + it)‖ * Z(t)`. -/
@[blueprint "the:satograssmannian-rhlayer1-xispectral-eq-hardyz" (title := "satograssmannian-rhlayer1: riemannXiSpectral_ofReal_eq_hardyZ")]
theorem riemannXiSpectral_ofReal_eq_hardyZ (t : ℝ) :
    riemannXiSpectral (t : ℂ) =
      ((-((1 : ℝ) / 2 * (1 / 4 + t ^ 2) * ‖Complex.Gammaℝ (1 / 2 + (t : ℂ) * Complex.I)‖ *
        hardyZ t)) : ℂ) := by
  unfold riemannXiSpectral
  have harg : (1 / 2 : ℂ) + Complex.I * (t : ℂ) = 1 / 2 + (t : ℂ) * Complex.I := by ring
  rw [harg]
  have hs0 : (1 / 2 : ℂ) + (t : ℂ) * Complex.I ≠ 0 := by
    intro h
    have hre := congrArg Complex.re h
    simp at hre
  have hs1 : (1 / 2 : ℂ) + (t : ℂ) * Complex.I ≠ 1 := by
    intro h
    have hre := congrArg Complex.re h
    simp at hre
  rw [riemannXi_eq_mul_completedRiemannZeta hs0 hs1]
  have hpre : (1 / 2 : ℂ) * (1 / 2 + (t : ℂ) * Complex.I) * ((1 / 2 + (t : ℂ) * Complex.I) - 1) =
      ((-((1 : ℝ) / 2 * (1 / 4 + t ^ 2)) : ℝ) : ℂ) := by
    push_cast
    calc (1 / 2 : ℂ) * (1 / 2 + (t : ℂ) * Complex.I) * (1 / 2 + (t : ℂ) * Complex.I - 1)
        = (1 / 2 : ℂ) * ((t : ℂ) ^ 2 * Complex.I ^ 2 - 1 / 4) := by ring
      _ = (1 / 2 : ℂ) * ((t : ℂ) ^ 2 * (-1) - 1 / 4) := by rw [Complex.I_sq]
      _ = -(1 / 2 * (1 / 4 + (t : ℂ) ^ 2)) := by ring
  rw [hpre]
  have hGpos : (‖Complex.Gammaℝ (1 / 2 + (t : ℂ) * Complex.I)‖ : ℂ) ≠ 0 := by
    exact_mod_cast norm_ne_zero_iff.mpr (Complex.Gammaℝ_ne_zero_of_re_pos (by simp))
  have hLambda : completedRiemannZeta (1 / 2 + (t : ℂ) * Complex.I) =
      ((‖Complex.Gammaℝ (1 / 2 + (t : ℂ) * Complex.I)‖ * hardyZ t : ℝ) : ℂ) := by
    have hz := ofReal_hardyZ t
    rw [eq_div_iff hGpos] at hz
    rw [← hz]
    push_cast
    ring
  rw [hLambda]
  push_cast
  ring

/-- Exact zero equivalence on the real axis: `hardyZ t = 0 ↔ riemannXiSpectral (t : ℂ) = 0`. -/
@[blueprint "the:satograssmannian-rhlayer1-hardyz-zero-iff-xispectral" (title := "satograssmannian-rhlayer1: hardyZ_eq_zero_iff_riemannXiSpectral_eq_zero")]
theorem hardyZ_eq_zero_iff_riemannXiSpectral_eq_zero (t : ℝ) :
    hardyZ t = 0 ↔ riemannXiSpectral (t : ℂ) = 0 := by
  rw [riemannXiSpectral_ofReal_eq_hardyZ t]
  have hquad : (1 : ℝ) / 2 * (1 / 4 + t ^ 2) ≠ 0 := by positivity
  have hG : ‖Complex.Gammaℝ (1 / 2 + (t : ℂ) * Complex.I)‖ ≠ 0 :=
    norm_ne_zero_iff.mpr (Complex.Gammaℝ_ne_zero_of_re_pos (by simp))
  have hrhs :
      (-((1 : ℝ) / 2 * (1 / 4 + t ^ 2) * ‖Complex.Gammaℝ (1 / 2 + (t : ℂ) * Complex.I)‖ *
        hardyZ t) : ℂ) =
      ((-((1 : ℝ) / 2 * (1 / 4 + t ^ 2) * ‖Complex.Gammaℝ (1 / 2 + (t : ℂ) * Complex.I)‖ *
        hardyZ t) : ℝ) : ℂ) := by push_cast; rfl
  rw [hrhs, Complex.ofReal_eq_zero, neg_eq_zero, mul_eq_zero]
  have hmul : (1 : ℝ) / 2 * (1 / 4 + t ^ 2) * ‖Complex.Gammaℝ (1 / 2 + (t : ℂ) * Complex.I)‖ ≠ 0 :=
    mul_ne_zero hquad hG
  exact ⟨fun hz => Or.inr hz, fun h => h.resolve_left hmul⟩

/-- **Unconditional IVT Sign-Change Locator for `riemannXiSpectral`:**
If `hardyZ a * hardyZ b < 0` with `a ≤ b`, there exists a real zero `t ∈ [a, b]` of
`riemannXiSpectral`, hence a nontrivial zero `1/2 + i t` of `riemannZeta` strictly on
the critical line. -/
@[blueprint "the:satograssmannian-rhlayer1-ivt-sign-change-xi" (title := "satograssmannian-rhlayer1: exists_riemannXiSpectral_zero_of_hardyZ_mul_neg")]
theorem exists_riemannXiSpectral_zero_of_hardyZ_mul_neg {a b : ℝ} (hab : a ≤ b)
    (hsign : hardyZ a * hardyZ b < 0) :
    ∃ t ∈ Set.Icc a b, riemannXiSpectral (t : ℂ) = 0 := by
  have hcont : ContinuousOn hardyZ (Set.Icc a b) := continuous_hardyZ.continuousOn
  rcases mul_neg_iff.mp hsign with ⟨ha, hb⟩ | ⟨ha, hb⟩
  · have hmem : (0 : ℝ) ∈ Set.Icc (hardyZ b) (hardyZ a) := ⟨hb.le, ha.le⟩
    obtain ⟨t, ht, hzt⟩ := intermediate_value_Icc' hab hcont hmem
    exact ⟨t, ht, (hardyZ_eq_zero_iff_riemannXiSpectral_eq_zero t).mp hzt⟩
  · have hmem : (0 : ℝ) ∈ Set.Icc (hardyZ a) (hardyZ b) := ⟨ha.le, hb.le⟩
    obtain ⟨t, ht, hzt⟩ := intermediate_value_Icc hab hcont hmem
    exact ⟨t, ht, (hardyZ_eq_zero_iff_riemannXiSpectral_eq_zero t).mp hzt⟩

/-- **Unconditional IVT Sign-Change Locator for `riemannZeta` on the Critical Line:** -/
@[blueprint "the:satograssmannian-rhlayer1-ivt-sign-change-zeta" (title := "satograssmannian-rhlayer1: exists_critical_line_zeta_zero_of_hardyZ_mul_neg")]
theorem exists_critical_line_zeta_zero_of_hardyZ_mul_neg {a b : ℝ} (hab : a ≤ b)
    (hsign : hardyZ a * hardyZ b < 0) :
    ∃ t ∈ Set.Icc a b, NonTrivialRiemannZetaZero (1 / 2 + (t : ℂ) * Complex.I) := by
  obtain ⟨t, ht, hXi⟩ := exists_riemannXiSpectral_zero_of_hardyZ_mul_neg hab hsign
  have hns : NonTrivialRiemannZetaZero ((1 / 2 : ℂ) + Complex.I * (t : ℂ)) :=
    (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero _).mp hXi
  have heq : (1 / 2 : ℂ) + Complex.I * (t : ℂ) = 1 / 2 + (t : ℂ) * Complex.I := by ring
  rw [heq] at hns
  exact ⟨t, ht, hns⟩

/-- **de Bruijn–Newman Flow Sandwich ⇒ `Λ_dBN = 0 ∧ _root_.RiemannHypothesis`:**
Connects `RHGaps.dBN_eq_zero_and_RH` directly to Mathlib's `_root_.RiemannHypothesis`
for any heat-flow family `Flow` initialized at `Flow 0 = riemannXiSpectral`. -/
@[blueprint "the:satograssmannian-rhlayer1-dbn-sandwich-rh" (title := "satograssmannian-rhlayer1: dbn_eq_zero_and_riemannHypothesis_of_flow_sandwich")]
theorem dbn_eq_zero_and_riemannHypothesis_of_flow_sandwich
    {Flow : ℝ → ℂ → ℂ}
    (hInit : Flow 0 = riemannXiSpectral)
    (hRT : 0 ≤ dBNConstant Flow)
    (hUpper : dBNConstant Flow ≤ 0)
    (hHurwitz : ∀ t : ℝ, (∀ s : ℝ, t < s → AllRealZeros (Flow s)) → AllRealZeros (Flow t))
    (hNonempty : { t : ℝ | ∀ s : ℝ, t ≤ s → AllRealZeros (Flow s) }.Nonempty) :
    dBNConstant Flow = 0 ∧ _root_.RiemannHypothesis := by
  obtain ⟨hEq, hAll0⟩ := dBN_eq_zero_and_RH hRT hUpper hHurwitz hNonempty
  rw [hInit] at hAll0
  exact ⟨hEq, allRealZeros_riemannXiSpectral_iff_RiemannHypothesis.mp hAll0⟩

/-! ## RH-INF-5: Parity Decomposition & `ProlateFourierCommutationBridge` Interface -/

/-- Even projection `(f(x) + f(-x)) / 2` for complex-valued functions on `ℝ`. -/
noncomputable def evenPartC (f : ℝ → ℂ) (x : ℝ) : ℂ := (f x + f (-x)) / 2

/-- Odd projection `(f(x) - f(-x)) / 2` for complex-valued functions on `ℝ`. -/
noncomputable def oddPartC (f : ℝ → ℂ) (x : ℝ) : ℂ := (f x - f (-x)) / 2

theorem evenPartC_add_oddPartC (f : ℝ → ℂ) (x : ℝ) :
    evenPartC f x + oddPartC f x = f x := by
  unfold evenPartC oddPartC; ring

theorem evenPartC_neg (f : ℝ → ℂ) (x : ℝ) :
    evenPartC f (-x) = evenPartC f x := by
  unfold evenPartC; rw [neg_neg, add_comm]

theorem oddPartC_neg (f : ℝ → ℂ) (x : ℝ) :
    oddPartC f (-x) = -oddPartC f x := by
  unfold oddPartC; rw [neg_neg]; ring

/-- On the real axis, `riemannXiSpectral` is fixed by the even parity projection. -/
theorem evenPartC_riemannXiSpectral (t : ℝ) :
    evenPartC (fun x => riemannXiSpectral (x : ℂ)) t = riemannXiSpectral (t : ℂ) := by
  unfold evenPartC
  dsimp only
  have h : riemannXiSpectral ((-t : ℝ) : ℂ) = riemannXiSpectral (t : ℂ) := by
    push_cast
    exact riemannXiSpectral_neg (t : ℂ)
  rw [h]; ring

/-- On the real axis, `hardyZ` is fixed by the even parity projection. -/
theorem evenPartC_hardyZ (t : ℝ) :
    evenPartC (fun x => (hardyZ x : ℂ)) t = (hardyZ t : ℂ) := by
  unfold evenPartC
  dsimp only
  rw [hardyZ_neg]; ring

/-- Any `ProlateFourierCommutationBridge` realizing `riemannXiSpectral` proves
`_root_.RiemannHypothesis` unconditionally. -/
@[blueprint "the:satograssmannian-rhlayer1-rh-of-prolate-fourier-bridge" (title := "satograssmannian-rhlayer1: riemannHypothesis_of_prolate_fourier_bridge")]
theorem riemannHypothesis_of_prolate_fourier_bridge {c : ℝ} {H : Type}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (B : ProlateFourierCommutationBridge c H)
    (hSpec : SpectralRealization B.W riemannXiSpectral) :
    _root_.RiemannHypothesis :=
  riemannHypothesis_of_spectral_realization B.W hSpec

/-! ## RH-INF-6: Unconditional Zero-Free Half-Planes & Finite-Height Certificates -/

/-- Unconditional zero-free closed right half-plane `Re(s) ≥ 1` for `riemannXi`. -/
@[blueprint "the:satograssmannian-rhlayer1-xi-ne-zero-re-ge-one" (title := "satograssmannian-rhlayer1: riemannXi_ne_zero_of_re_ge_one")]
theorem riemannXi_ne_zero_of_re_ge_one {s : ℂ} (hs : 1 ≤ s.re) :
    riemannXi s ≠ 0 := by
  intro hxi
  have hlt1 := (riemannXiZeros_subset_strip hxi).2
  linarith

/-- Unconditional zero-free closed left half-plane `Re(s) ≤ 0` for `riemannXi`. -/
@[blueprint "the:satograssmannian-rhlayer1-xi-ne-zero-re-le-zero" (title := "satograssmannian-rhlayer1: riemannXi_ne_zero_of_re_le_zero")]
theorem riemannXi_ne_zero_of_re_le_zero {s : ℂ} (hs : s.re ≤ 0) :
    riemannXi s ≠ 0 := by
  intro hxi
  have hgt0 := (riemannXiZeros_subset_strip hxi).1
  linarith

/-- Finite-height critical-line verification certificate up to height `T₀`:
every zero of `riemannXi` with `|Im(s)| ≤ T₀` lies strictly on `Re(s) = 1/2`. -/
@[blueprint "def:satograssmannian-rhlayer1-finiteheightcert" (title := "satograssmannian-rhlayer1: FiniteHeightCriticalLineCert")]
def FiniteHeightCriticalLineCert (T₀ : ℝ) : Prop :=
  ∀ s ∈ riemannXiZerosInBox T₀, s.re = 1 / 2

theorem finiteHeightCriticalLineCert_mono {T₁ T₂ : ℝ} (h : T₁ ≤ T₂)
    (hcert : FiniteHeightCriticalLineCert T₂) :
    FiniteHeightCriticalLineCert T₁ :=
  fun s ⟨hsZ, hsIm⟩ => hcert s ⟨hsZ, hsIm.trans h⟩

theorem finiteHeightCriticalLineCert_of_neg {T₀ : ℝ} (hT : T₀ < 0) :
    FiniteHeightCriticalLineCert T₀ := by
  intro s ⟨_, hsIm⟩
  have h0 : 0 ≤ |s.im| := abs_nonneg s.im
  linarith

/-- Exact equivalence between `FiniteHeightCriticalLineCert T₀` and bounded real-rootedness
of `riemannXiSpectral` on `|Re(z)| ≤ T₀`. -/
@[blueprint "the:satograssmannian-rhlayer1-finiteheightcert-iff" (title := "satograssmannian-rhlayer1: finiteHeightCriticalLineCert_iff_bounded_allRealZeros")]
theorem finiteHeightCriticalLineCert_iff_bounded_allRealZeros (T₀ : ℝ) :
    FiniteHeightCriticalLineCert T₀ ↔
      ∀ z : ℂ, riemannXiSpectral z = 0 → |z.re| ≤ T₀ → z.im = 0 := by
  constructor
  · intro hcert z hz hre
    let s : ℂ := (1 / 2 : ℂ) + Complex.I * z
    have him : s.im = z.re := by simp [s, Complex.add_im, Complex.mul_im]
    have hmem : s ∈ riemannXiZerosInBox T₀ := ⟨hz, by rwa [him]⟩
    have hsre : s.re = 1 / 2 := hcert s hmem
    have hcalc : s.re = 1 / 2 - z.im := by simp [s, Complex.add_re, Complex.mul_re]; ring
    linarith
  · intro hbdd s ⟨hsZ, hsIm⟩
    let z : ℂ := -Complex.I * (s - (1 / 2 : ℂ))
    have hz_eq : (1 / 2 : ℂ) + Complex.I * z = s := by
      dsimp [z]
      calc (1 / 2 : ℂ) + Complex.I * (-Complex.I * (s - (1 / 2 : ℂ)))
          = (1 / 2 : ℂ) + (-(Complex.I ^ 2)) * (s - (1 / 2 : ℂ)) := by ring
        _ = (1 / 2 : ℂ) + (-(-1 : ℂ)) * (s - (1 / 2 : ℂ)) := by rw [Complex.I_sq]
        _ = s := by ring
    have hXi0 : riemannXiSpectral z = 0 := by unfold riemannXiSpectral; rw [hz_eq]; exact hsZ
    have hzre : z.re = s.im := by dsimp [z]; simp [Complex.mul_re, Complex.sub_im]
    have hzim : z.im = 0 := hbdd z hXi0 (by rwa [hzre])
    have hzim_calc : z.im = -(s.re - 1 / 2) := by
      dsimp [z]; simp [Complex.mul_im, Complex.sub_re]
    linarith

/-- Exhaustive finite-height verification for all `T₀ : ℝ` is equivalent to
`_root_.RiemannHypothesis`. -/
@[blueprint "the:satograssmannian-rhlayer1-rh-iff-forall-finiteheightcert" (title := "satograssmannian-rhlayer1: riemannHypothesis_iff_forall_finiteHeightCriticalLineCert")]
theorem riemannHypothesis_iff_forall_finiteHeightCriticalLineCert :
    _root_.RiemannHypothesis ↔ ∀ T₀ : ℝ, FiniteHeightCriticalLineCert T₀ := by
  constructor
  · intro hRH T₀ s ⟨hsZ, _⟩
    have hns : NonTrivialRiemannZetaZero s :=
      (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mp hsZ
    exact hRH s hns.1 hns.2.1 hns.2.2
  · intro hAll s hzeta hnotriv hne1
    have hsZ : s ∈ riemannXiZeros :=
      (riemannXi_eq_zero_iff_nonTrivialRiemannZetaZero s).mpr ⟨hzeta, hnotriv, hne1⟩
    exact hAll |s.im| s ⟨hsZ, le_rfl⟩

/-- Combined summary bundling the core unconditional Layer 1 theorems (`RH-INF-1`–`RH-INF-6`). -/
@[blueprint "the:satograssmannian-rhlayer1-summary" (title := "satograssmannian-rhlayer1: rh_layer1_infrastructure_summary")]
theorem rh_layer1_infrastructure_summary :
    IsClosed riemannXiZeros ∧
    IsDiscrete riemannXiZeros ∧
    riemannXiZeros.Countable ∧
    (∀ T : ℝ, (riemannXiZerosInBox T).Finite) ∧
    (∀ T : ℝ, riemannZetaZeroCountOffReal T = 2 * riemannZetaZeroCountUp T) ∧
    (∀ t : ℝ, hardyZ t = 0 ↔ riemannXiSpectral (t : ℂ) = 0) ∧
    (_root_.RiemannHypothesis ↔ ∀ T₀ : ℝ, FiniteHeightCriticalLineCert T₀) :=
  ⟨isClosed_riemannXiZeros,
    isDiscrete_riemannXiZeros,
    riemannXiZeros_countable,
    riemannXiZerosInBox_finite,
    riemannZetaZeroCountOffReal_eq_two_mul_up,
    hardyZ_eq_zero_iff_riemannXiSpectral_eq_zero,
    riemannHypothesis_iff_forall_finiteHeightCriticalLineCert⟩

end Signals.SatoGrassmannian.RHLayer1Infrastructure
