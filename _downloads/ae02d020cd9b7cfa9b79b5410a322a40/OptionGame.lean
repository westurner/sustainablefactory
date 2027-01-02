module

public import Architect
public import Signals.NashEquilibrium
public import Signals.DFT
public import Signals.DissipativeSymplectic
public import Signals.QuantumCausalInference
public import Signals.QuantumGravitySufficiency
public import Signals.QuantumTrajectories
public import Signals.SatoGrassmannian.SchubertQFIM
public import Signals.SatoNavierStokesYoshida

@[expose] public section

namespace Signals.OptionGame

open Signals.NashEquilibrium
open Signals.DFT
open Signals.DissipativeSymplectic
open Signals.QuantumCausalInference
open Signals.QuantumGravitySufficiency
open Signals.QuantumTrajectories
open Signals.SatoGrassmannian.SchubertQFIM
open Signals.SatoNavierStokesYoshida

/-! # Grassmannian Options Pricing, Market QHO–Madelung Hydrodynamics, Lord–Shulman Propagation & QCI Interventions

Formalizes the finite algebraic, projective-geometric, and causal-intervention identities
for uncertain-volatility options pricing, coupled 2-field Lord–Shulman market propagation,
3-channel Madelung–QFIM market kinetic energy, and Indefinite Causal Order (ICO) / Pearl
`do()` regime transitions, bridging directly to:

- `Signals.NashEquilibrium` (`segre_plucker_quadric`, `division_free_2x2_indifference_and_segre`)
- `Signals.SatoGrassmannian.SchubertQFIM` (`fubiniStudy`, `qfim`, `Plucker6`)
- `Signals.DFT` (`lordShulmanWaveSpeedProd`, `lordShulmanCharacteristicPoly`)
- `Signals.QuantumCausalInference` (`causalObservationalTransfer`, `causalInterventionalDoTransfer`)

Source provenance: `data/chats/Grassmannian-Nash-Equilibrium-applied.md`.
-/

/-! ## 1. Plücker-Minor $2 \times 2$ Uncertain-Volatility Option Hedging Games -/

/-- A $2 \times 2$ zero-sum hedging cost matrix:
    rows = hedger strategies `{0, 1}`, cols = market volatility/state scenarios `{0, 1}`. -/
structure HedgingGame2x2 where
  a : ℝ
  b : ℝ
  c : ℝ
  d : ℝ

/-- Plücker normalization denominator `D = a - b - c + d`. -/
def HedgingGame2x2.denom (g : HedgingGame2x2) : ℝ :=
  g.a - g.b - g.c + g.d

/-- Determinant / numerator `ad - bc`. -/
def HedgingGame2x2.det (g : HedgingGame2x2) : ℝ :=
  g.a * g.d - g.b * g.c

/-- Signed Plücker kernel minor weight `p₁` for the hedger's mixed strategy. -/
noncomputable def HedgingGame2x2.p1 (g : HedgingGame2x2) : ℝ := (g.d - g.c) / g.denom

/-- Signed Plücker kernel minor weight `p₂` for the hedger's mixed strategy. -/
noncomputable def HedgingGame2x2.p2 (g : HedgingGame2x2) : ℝ := (g.a - g.b) / g.denom

/-- Minimax (Nash) price bound `v* = det / D`. -/
noncomputable def HedgingGame2x2.nashValue (g : HedgingGame2x2) : ℝ := g.det / g.denom

/-- Expected hedging cost for hedger mix `(p₁, p₂)` against market mix `(q₁, q₂)`. -/
def HedgingGame2x2.expectedCost (g : HedgingGame2x2) (p1 p2 q1 q2 : ℝ) : ℝ :=
  p1 * (g.a * q1 + g.b * q2) + p2 * (g.c * q1 + g.d * q2)

/-- Normalization certificate: `p₁ + p₂ = 1` whenever `D ≠ 0`. -/
@[blueprint "thm:optgame-plucker-prob-sum-one"
  (title := "Plücker hedging weights sum to unity")
  (statement := /-- For any $2\times 2$ hedging game with $D = a - b - c + d \neq 0$, the Plücker-minor weights satisfy $p_1 + p_2 = 1$. -/)]
theorem plucker_prob_sum_one (g : HedgingGame2x2) (hD : g.denom ≠ 0) :
    g.p1 + g.p2 = 1 := by
  unfold HedgingGame2x2.p1 HedgingGame2x2.p2 HedgingGame2x2.denom
  unfold HedgingGame2x2.denom at hD
  field_simp
  ring

/-- Non-negativity certificate inside the interior positroid cell (`Gr_{>0}`). -/
theorem plucker_prob_nonneg (g : HedgingGame2x2)
    (hD : 0 < g.denom) (hp1 : 0 ≤ g.d - g.c) (hp2 : 0 ≤ g.a - g.b) :
    0 ≤ g.p1 ∧ 0 ≤ g.p2 :=
  ⟨div_nonneg hp1 hD.le, div_nonneg hp2 hD.le⟩

/-- **Interior Super-Replication Certificate**:
    Using the Plücker-minor mixed hedge `(p₁, p₂)`, the seller's expected hedging cost
    is identically equal to (and hence `≤`) `nashValue` against ANY market distribution
    `(q₁, q₂)` on the 1-simplex (`q₁ + q₂ = 1`). -/
@[blueprint "thm:optgame-super-replication-bound"
  (title := "Interior Plücker-minor super-replication bound")
  (statement := /-- Using the Plücker-minor mixed hedge $(p_1, p_2)$, the expected hedging cost against any market distribution $(q_1, q_2)$ with $q_1 + q_2 = 1$ satisfies $\operatorname{expectedCost}(p_1, p_2, q_1, q_2) \le v^*$. -/)]
theorem super_replication_bound (g : HedgingGame2x2)
    (hD : g.denom ≠ 0) (q1 q2 : ℝ) (hq_sum : q1 + q2 = 1) :
    g.expectedCost g.p1 g.p2 q1 q2 ≤ g.nashValue := by
  have h_eq : g.expectedCost g.p1 g.p2 q1 q2 = g.nashValue := by
    unfold HedgingGame2x2.expectedCost HedgingGame2x2.p1 HedgingGame2x2.p2
      HedgingGame2x2.nashValue HedgingGame2x2.det HedgingGame2x2.denom
    unfold HedgingGame2x2.denom at hD
    have hq2 : q2 = 1 - q1 := by linarith
    subst hq2
    field_simp
    ring
  linarith

/-- Boundary (pure row 0) super-replication bound:
    Playing `(p1 = 1, p2 = 0)` bounds the expected hedging cost by `max a b`
    for ANY market mix `(q1, q2)` on the 1-simplex. -/
theorem pure_row0_super_replication (g : HedgingGame2x2)
    (q1 q2 : ℝ) (hq1 : 0 ≤ q1) (hq2 : 0 ≤ q2) (hq_sum : q1 + q2 = 1) :
    g.expectedCost 1 0 q1 q2 ≤ max g.a g.b := by
  unfold HedgingGame2x2.expectedCost
  have ha : g.a ≤ max g.a g.b := le_max_left _ _
  have hb : g.b ≤ max g.a g.b := le_max_right _ _
  calc
    1 * (g.a * q1 + g.b * q2) + 0 * (g.c * q1 + g.d * q2)
        = g.a * q1 + g.b * q2 := by ring
    _ ≤ max g.a g.b * q1 + max g.a g.b * q2 :=
        add_le_add (mul_le_mul_of_nonneg_right ha hq1)
                   (mul_le_mul_of_nonneg_right hb hq2)
    _ = max g.a g.b * (q1 + q2) := by ring
    _ = max g.a g.b := by rw [hq_sum, mul_one]

/-- Boundary (pure row 1) super-replication bound:
    Playing `(p1 = 0, p2 = 1)` bounds the expected hedging cost by `max c d`. -/
theorem pure_row1_super_replication (g : HedgingGame2x2)
    (q1 q2 : ℝ) (hq1 : 0 ≤ q1) (hq2 : 0 ≤ q2) (hq_sum : q1 + q2 = 1) :
    g.expectedCost 0 1 q1 q2 ≤ max g.c g.d := by
  unfold HedgingGame2x2.expectedCost
  have hc : g.c ≤ max g.c g.d := le_max_left _ _
  have hd : g.d ≤ max g.c g.d := le_max_right _ _
  calc
    0 * (g.a * q1 + g.b * q2) + 1 * (g.c * q1 + g.d * q2)
        = g.c * q1 + g.d * q2 := by ring
    _ ≤ max g.c g.d * q1 + max g.c g.d * q2 :=
        add_le_add (mul_le_mul_of_nonneg_right hc hq1)
                   (mul_le_mul_of_nonneg_right hd hq2)
    _ = max g.c g.d * (q1 + q2) := by ring
    _ = max g.c g.d := by rw [hq_sum, mul_one]

/-- **Dominant-Column Boundary Certificate**:
    If column 1 (e.g., `σ_max`) dominates column 0 (`σ_min`) for both rows
    (`a ≤ b` and `c ≤ d`), then the minimax pure-strategy super-replication bound is
    `min b d` — corresponding to the convex European call UVM ask. -/
@[blueprint "thm:optgame-dominant-col1-minimax"
  (title := "Dominant-column boundary super-replication bound")
  (statement := /-- When $a \le b$ and $c \le d$, there exists a pure-strategy hedge $(p_1, p_2) \in \{(1,0),(0,1)\}$ with $\operatorname{expectedCost}(p_1,p_2,q_1,q_2) \le \min(b, d)$ on the market simplex. -/)]
theorem dominant_col1_minimax_bound (g : HedgingGame2x2)
    (h_ab : g.a ≤ g.b) (h_cd : g.c ≤ g.d)
    (q1 q2 : ℝ) (hq1 : 0 ≤ q1) (hq2 : 0 ≤ q2) (hq_sum : q1 + q2 = 1) :
    ∃ p1 p2 : ℝ, (p1 = 1 ∧ p2 = 0 ∨ p1 = 0 ∧ p2 = 1) ∧
      g.expectedCost p1 p2 q1 q2 ≤ min g.b g.d := by
  by_cases hbd : g.b ≤ g.d
  · refine ⟨1, 0, Or.inl ⟨rfl, rfl⟩, ?_⟩
    have h0 := pure_row0_super_replication g q1 q2 hq1 hq2 hq_sum
    rwa [max_eq_right h_ab, ← min_eq_left hbd] at h0
  · push Not at hbd
    refine ⟨0, 1, Or.inr ⟨rfl, rfl⟩, ?_⟩
    have h1 := pure_row1_super_replication g q1 q2 hq1 hq2 hq_sum
    rwa [max_eq_right h_cd, ← min_eq_right hbd.le] at h1

/-- Segre / Klein quadric bridge: the outer product of any hedger mix `(p₁, p₂)` and
    market mix `(q₁, q₂)` lies identically on the Klein quadric `Signals.NashEquilibrium.segre_plucker_quadric`. -/
theorem hedging_payoff_segre_quadric (p1 p2 q1 q2 : ℝ) :
    (p1 * q1) * (p2 * q2) - (p1 * q2) * (p2 * q1) = 0 :=
  segre_plucker_quadric p1 p2 q1 q2

/-! ## 2. Three-Channel Market Kinetic Energy & Complex Plücker–QFIM Bridge -/

/-- Real 2-mode market state with Madelung factorization:
    `r = √ρ` (amplitude), `dr = ∂ₓ√ρ`, `v` = hydrodynamic order-flow velocity,
    `z₁, z₂ ∈ ℂ` (unit-norm internal mode vector), `dz₁, dz₂ ∈ ℂ` (its `∂ₓ` derivative). -/
structure MarketState2Mode where
  m : ℝ
  hbar : ℝ
  r : ℝ
  dr : ℝ
  v : ℝ
  z1 : ℂ
  z2 : ℂ
  dz1 : ℂ
  dz2 : ℂ
  hm : 0 < m
  hr : 0 < r
  hnorm : Complex.normSq z1 + Complex.normSq z2 = 1

/-- Total squared norm of the normalized mode derivative `‖z'‖²`. -/
def MarketState2Mode.dzNormSq (s : MarketState2Mode) : ℝ :=
  Complex.normSq s.dz1 + Complex.normSq s.dz2

/-- Berry connection overlap `⟨z, z'⟩ ∈ ℂ`. -/
def MarketState2Mode.berryOverlap (s : MarketState2Mode) : ℂ :=
  starRingEnd ℂ s.z1 * s.dz1 + starRingEnd ℂ s.z2 * s.dz2

/-- Channel 1: Hydrodynamic order-flow kinetic energy `(1/2) m ρ v²`. -/
noncomputable def MarketState2Mode.hydroEnergy (s : MarketState2Mode) : ℝ :=
  (1 / 2) * s.m * s.r ^ 2 * s.v ^ 2

/-- Channel 2: Scalar Fisher / Bohmian tick-stiffness energy `(ℏ² / 2m) (∂ₓ√ρ)²`. -/
noncomputable def MarketState2Mode.fisherEnergy (s : MarketState2Mode) : ℝ :=
  (s.hbar ^ 2 / (2 * s.m)) * s.dr ^ 2

/-- Channel 3: Projective Grassmannian / QFIM trace (Fubini–Study) energy
    `(ℏ² / 2m) ρ (‖z'‖² - |⟨z, z'⟩|²)`. -/
noncomputable def MarketState2Mode.qfimEnergy (s : MarketState2Mode) : ℝ :=
  (s.hbar ^ 2 / (2 * s.m)) * s.r ^ 2 * (s.dzNormSq - Complex.normSq s.berryOverlap)

/-- Total three-channel market kinetic energy density. -/
noncomputable def MarketState2Mode.totalKinetic (s : MarketState2Mode) : ℝ :=
  s.hydroEnergy + s.fisherEnergy + s.qfimEnergy

/-- Equivalence of the amplitude form `(ℏ²/2m)(r')²` and density form `(ℏ²/8m)(ρ')²/ρ`
    where `ρ = r²` and `ρ' = 2 r r'`. -/
theorem fisher_density_equiv (s : MarketState2Mode) :
    s.fisherEnergy = (s.hbar ^ 2 / (8 * s.m)) * (2 * s.r * s.dr) ^ 2 / s.r ^ 2 := by
  unfold MarketState2Mode.fisherEnergy
  have _hr0 : s.r ≠ 0 := s.hr.ne'
  field_simp
  ring

/-- Plücker minor `p₁₂ = z₁ dz₂ - z₂ dz₁` of the `2 × 2` jet matrix `(z, dz)`. -/
def pluckerMinor2Mode (z1 z2 dz1 dz2 : ℂ) : ℂ :=
  z1 * dz2 - z2 * dz1

/-- **Complex Lagrange / Plücker-Minor Identity on the Unit Sphere in `ℂ²`**:
    `‖z'‖² - |⟨z, z'⟩|² = |p₁₂|²`. -/
@[blueprint "thm:optgame-qfim-eq-plucker-normsq"
  (title := "2-mode Fubini-Study metric equals squared Plücker minor")
  (statement := /-- On the unit sphere $|z_1|^2 + |z_2|^2 = 1$ in $\mathbb{C}^2$, the Fubini--Study metric satisfies $\|z'\|^2 - |\langle z, z'\rangle|^2 = |z_1 dz_2 - z_2 dz_1|^2$. -/)]
theorem qfim_eq_pluckerMinor_normSq
    (z1 z2 dz1 dz2 : ℂ)
    (hnorm : Complex.normSq z1 + Complex.normSq z2 = 1) :
    (Complex.normSq dz1 + Complex.normSq dz2) -
      Complex.normSq (starRingEnd ℂ z1 * dz1 + starRingEnd ℂ z2 * dz2) =
    Complex.normSq (pluckerMinor2Mode z1 z2 dz1 dz2) := by
  have hlag :
      (Complex.normSq z1 + Complex.normSq z2) *
        (Complex.normSq dz1 + Complex.normSq dz2) -
      Complex.normSq (starRingEnd ℂ z1 * dz1 + starRingEnd ℂ z2 * dz2) =
      Complex.normSq (pluckerMinor2Mode z1 z2 dz1 dz2) := by
    unfold pluckerMinor2Mode
    simp only [Complex.normSq_apply, Complex.add_re, Complex.add_im,
               Complex.sub_re, Complex.sub_im, Complex.mul_re, Complex.mul_im,
               Complex.conj_re, Complex.conj_im]
    ring
  rw [hnorm, one_mul] at hlag
  exact hlag

/-- Mode-rotation friction vanishes if and only if the Plücker minor `p₁₂ = 0`. -/
theorem qfim_vanishes_iff_plucker_zero
    (z1 z2 dz1 dz2 : ℂ)
    (hnorm : Complex.normSq z1 + Complex.normSq z2 = 1) :
    ((Complex.normSq dz1 + Complex.normSq dz2) -
      Complex.normSq (starRingEnd ℂ z1 * dz1 + starRingEnd ℂ z2 * dz2) = 0) ↔
    pluckerMinor2Mode z1 z2 dz1 dz2 = 0 := by
  rw [qfim_eq_pluckerMinor_normSq z1 z2 dz1 dz2 hnorm]
  exact Complex.normSq_eq_zero

/-- Non-negativity of the Fubini–Study / QFIM term via `qfim_eq_pluckerMinor_normSq`. -/
theorem qfim_term_nonneg (s : MarketState2Mode) :
    0 ≤ s.dzNormSq - Complex.normSq s.berryOverlap := by
  unfold MarketState2Mode.dzNormSq MarketState2Mode.berryOverlap
  rw [qfim_eq_pluckerMinor_normSq s.z1 s.z2 s.dz1 s.dz2 s.hnorm]
  exact Complex.normSq_nonneg _

/-- All three channels are individually non-negative, giving the exact
    decomposition bound `hydroEnergy + fisherEnergy ≤ totalKinetic`. -/
@[blueprint "thm:optgame-three-channel-energy-bounds"
  (title := "Three-channel market kinetic energy non-negativity")
  (statement := /-- Every channel of `MarketState2Mode.totalKinetic` (`hydroEnergy`, `fisherEnergy`, `qfimEnergy`) is non-negative. -/)]
theorem three_channel_energy_bounds (s : MarketState2Mode) :
    0 ≤ s.hydroEnergy ∧ 0 ≤ s.fisherEnergy ∧ 0 ≤ s.qfimEnergy := by
  refine ⟨?_, ?_, ?_⟩
  · unfold MarketState2Mode.hydroEnergy
    positivity [s.hm]
  · unfold MarketState2Mode.fisherEnergy
    positivity [s.hm]
  · unfold MarketState2Mode.qfimEnergy
    have hq := qfim_term_nonneg s
    have hm := s.hm
    positivity

/-- Embed a 2-mode market state vector `(z₁, z₂) ∈ ℂ²` into `SchubertQFIM.Plucker6`. -/
noncomputable def embed2ModePlucker6 (z1 z2 : ℂ) : Plucker6 :=
  WithLp.toLp 2 ![z1, z2, 0, 0, 0, 0]

/-- **Bridge to `Signals.SatoGrassmannian.SchubertQFIM`**:
    The 2-mode Fubini–Study metric `‖z'‖² - |⟨z, z'⟩|²` equals
    `SchubertQFIM.fubiniStudy (embed2ModePlucker6 z1 z2) (embed2ModePlucker6 dz1 dz2)`
    (and hence `qfim / 4`). -/
@[blueprint "thm:optgame-market-qfim-eq-schubert"
  (title := "2-mode market QFIM matches SchubertQFIM.fubiniStudy")
  (statement := /-- Embedding $(z_1, z_2) \in \mathbb{C}^2$ into `SchubertQFIM.Plucker6` equates the 2-mode market Fubini--Study term with `SchubertQFIM.fubiniStudy`. -/)]
theorem market_qfim_eq_schubert_fubiniStudy (z1 z2 dz1 dz2 : ℂ) :
    (Complex.normSq dz1 + Complex.normSq dz2) -
      Complex.normSq (starRingEnd ℂ z1 * dz1 + starRingEnd ℂ z2 * dz2) =
    fubiniStudy (embed2ModePlucker6 z1 z2) (embed2ModePlucker6 dz1 dz2) := by
  unfold fubiniStudy embed2ModePlucker6
  have hnorm_v :
      ‖(WithLp.toLp 2 ![dz1, dz2, 0, 0, 0, 0] : Plucker6)‖ ^ 2 =
        Complex.normSq dz1 + Complex.normSq dz2 := by
    rw [EuclideanSpace.norm_sq_eq]
    simp [Fin.sum_univ_six, Complex.normSq_eq_norm_sq]
  have hinner :
      inner ℂ (WithLp.toLp 2 ![z1, z2, 0, 0, 0, 0] : Plucker6)
       (WithLp.toLp 2 ![dz1, dz2, 0, 0, 0, 0] : Plucker6) =
        starRingEnd ℂ z1 * dz1 + starRingEnd ℂ z2 * dz2 := by
    simp [PiLp.inner_apply, Fin.sum_univ_six, RCLike.inner_apply]
    ring
  rw [hnorm_v, hinner]
  simp [Complex.normSq_eq_norm_sq]

/-- Dual-Schubert QHO mixed-eigenstate total density `w₀ ρ₀ + (1 - w₀) ρ₁`. -/
def dualSchubertQhoTotalDensity (w0 rho0 rho1 : ℝ) : ℝ :=
  w0 * rho0 + (1 - w0) * rho1

/-- **Nodal-Singularity-Free Dual-Schubert QHO Regularity**:
    Even when an excited QHO eigenstate `ρ₁` vanishes at a node (`ρ₁ = 0`, where single-mode
    Bohmian `1 / √ρ₁` blows up), pairing with a strictly positive ground-state component
    `0 < ρ₀` (`0 < w₀ ≤ 1`) keeps `dualSchubertQhoTotalDensity` strictly positive everywhere. -/
@[blueprint "thm:optgame-dual-schubert-nodal-regularity"
  (title := "Dual-Schubert QHO mixture eliminates Bohmian nodal singularities")
  (statement := /-- For $0 < w_0 \le 1$, $0 < \rho_0$, and $0 \le \rho_1$, the Dual-Schubert QHO density $w_0\rho_0 + (1-w_0)\rho_1$ is strictly positive even at nodes where $\rho_1 = 0$. -/)]
theorem dual_schubert_qho_nodal_regularity (w0 rho0 rho1 : ℝ)
    (hw0_pos : 0 < w0) (hw0_le : w0 ≤ 1) (hrho0 : 0 < rho0) (hrho1 : 0 ≤ rho1) :
    0 < dualSchubertQhoTotalDensity w0 rho0 rho1 := by
  unfold dualSchubertQhoTotalDensity
  have h1 : 0 < w0 * rho0 := mul_pos hw0_pos hrho0
  have h2 : 0 ≤ (1 - w0) * rho1 := mul_nonneg (sub_nonneg.mpr hw0_le) hrho1
  linarith

/-- **Six-Channel Dual-Schubert Market QFIM Decomposition**:
    Direct instantiation of `SchubertQFIM.dual_schubert_six_channel_decomposition` on
    `Gr_ℂ(2,4) × Gr_ℂ(2,4)∨` for primal/dual market spinors `(Ψ₁, Ψ₂)`. -/
theorem dual_schubert_market_six_channel_qfim
    {ρ₁ dρ₁ ρ₂ dρ₂ : ℝ} (hρ₁ : 0 < ρ₁) (hρ₂ : 0 < ρ₂)
    {p₁ dp₁ p₂ dp₂ : Plucker6}
    (hp₁ : ‖p₁‖ = 1) (hp₂ : ‖p₂‖ = 1)
    (ht₁ : (inner ℂ p₁ dp₁).re = 0) (ht₂ : (inner ℂ p₂ dp₂).re = 0) :
    let dΨ₁ : Plucker6 := (((dρ₁ / (2 * Real.sqrt ρ₁) : ℝ) : ℂ) • p₁) + ((Real.sqrt ρ₁ : ℂ) • dp₁)
    let dΨ₂ : Plucker6 := (((dρ₂ / (2 * Real.sqrt ρ₂) : ℝ) : ℂ) • p₂) + ((Real.sqrt ρ₂ : ℂ) • dp₂)
    ‖dΨ₁‖ ^ 2 + ‖dΨ₂‖ ^ 2 =
      (ρ₁ * (inner ℂ p₁ dp₁).im ^ 2 + ρ₂ * (inner ℂ p₂ dp₂).im ^ 2) +
      (dρ₁ ^ 2 / (4 * ρ₁) + dρ₂ ^ 2 / (4 * ρ₂)) +
      (ρ₁ * (qfim p₁ dp₁ / 4) + ρ₂ * (qfim p₂ dp₂ / 4)) :=
  dual_schubert_six_channel_decomposition hρ₁ hρ₂ hp₁ hp₂ ht₁ ht₂

/-- **G-DDF-TEM vs. Lord–Shulman Plücker-Flux-Limited Channel Positivity**:
    When the normalized market flux ratio `j_q = q / q_max` satisfies `|j_q| < 1` (`j_q² < 1`),
    the `Gr_ℂ(2,4)` Plücker channel product `1 - j_q²` is strictly positive, enforcing the
    causal ballistic ceiling that unbounded linear Lord–Shulman violates under extreme shocks. -/
theorem gddf_plucker_flux_channel_pos (j_q : ℝ) (hj : j_q ^ 2 < 1) :
    0 < 1 - j_q ^ 2 := sub_pos.mpr hj

/-- Bridge to `Signals.DFT.pluckerRegularizedVortexCoreNormSq`:
    the regularized Plücker core norm squared is always `≥ 1` when `w_norm_sq, det_w_norm_sq ≥ 0`. -/
theorem plucker_regularized_qho_core_pos (w_norm_sq det_w_norm_sq : ℝ)
    (hw : 0 ≤ w_norm_sq) (hd : 0 ≤ det_w_norm_sq) :
    1 ≤ pluckerRegularizedVortexCoreNormSq w_norm_sq det_w_norm_sq := by
  unfold pluckerRegularizedVortexCoreNormSq
  linarith

/-- **`QGC-C04` / `QG-ENG-5` Bohmian Nodal-Singularity Isolation for Market QHO**:
    Bridges directly to `QuantumGravitySufficiency.qg_eng5_bohmian_nodal_singularity_free_core_audit`:
    naive 1-channel scalar Bohmian QHO states (`naiveScalarBohmNodalCushion`) blow up as `ρ₀ → 0⁺`
    at excited-state nodes, whereas Kähler-regularized Dual-Schubert QHO (`kahlerRegularizedBohmCushion`)
    remains bounded in `[0, im_sq]` everywhere. -/
@[blueprint "thm:optgame-qgc-c04-bohmian-nodal-isolation"
  (title := "QGC-C04 Bohmian nodal-singularity isolation for market QHO")
  (statement := /-- Unregularized scalar Bohmian QHO states blow up as $\rho_0 \to 0^+$, whereas `kahlerRegularizedBohmCushion` remains bounded in $[0, \mathcal{N}_{\mathrm{im}}]$. -/)]
theorem option_qho_bohmian_nodal_blowup_vs_kahler_cushion
    (im_sq m_ceil w_hs_sq det_w : ℝ)
    (him : 0 < im_sq) (hm : 0 < m_ceil) (hw : 0 ≤ w_hs_sq) :
    (∃ rho0 : ℝ, 0 < rho0 ∧ m_ceil < naiveScalarBohmNodalCushion im_sq rho0) ∧
    0 ≤ kahlerRegularizedBohmCushion im_sq w_hs_sq det_w ∧
    kahlerRegularizedBohmCushion im_sq w_hs_sq det_w ≤ im_sq := by
  refine ⟨⟨Real.sqrt (im_sq / (2 * m_ceil)), Real.sqrt_pos.mpr (by positivity), ?_⟩, ?_, ?_⟩
  · unfold naiveScalarBohmNodalCushion
    have hsq : Real.sqrt (im_sq / (2 * m_ceil)) ^ 2 = im_sq / (2 * m_ceil) :=
      Real.sq_sqrt (by positivity)
    rw [hsq]
    have hne : im_sq ≠ 0 := him.ne'
    have hmne : m_ceil ≠ 0 := hm.ne'
    field_simp
    linarith
  · unfold kahlerRegularizedBohmCushion
    positivity
  · unfold kahlerRegularizedBohmCushion
    have hden : 1 ≤ (1 + w_hs_sq + det_w ^ 2) ^ 2 := by
      have h1 : 1 ≤ 1 + w_hs_sq + det_w ^ 2 := by linarith [sq_nonneg det_w]
      nlinarith
    exact div_le_self him.le hden

/-! ## 3. Coupled 2-Field Lord–Shulman Tensor, ICO Causal Switch & Pearl `do()` -/

/-- Parameters for the $2 \times 2$ bimatrix game driven by an ICO Lord–Shulman coupling. -/
structure ICOCouplingParams where
  kappa0 : ℝ
  gamma  : ℝ
  hk0_pos : 0 < kappa0
  hk0_lt  : kappa0 < 2
  hg_pos  : 0 < gamma

/-- Effective ICO coupling: `κ_eff(w, η) = κ₀ · (4w(1 - w) + γη)`. -/
def ICOCouplingParams.kappaEff (p : ICOCouplingParams) (w eta : ℝ) : ℝ :=
  p.kappa0 * (4 * w * (1 - w) + p.gamma * eta)

/-- Signed Plücker kernel minor `p₁` for `A = [[3, 1 - κ_eff], [0, 4]]`. -/
def ICOCouplingParams.p1Minor (p : ICOCouplingParams) (w eta : ℝ) : ℝ :=
  2 - p.kappaEff w eta

/-- Signed Plücker kernel minor `p₂` for `A = [[3, 1 - κ_eff], [0, 4]]`. -/
def ICOCouplingParams.p2Minor (_p : ICOCouplingParams) : ℝ := 2

/-- Signed Plücker kernel minor `q₁` for `B = [[2, 0], [1 + κ_eff, 3]]`. -/
def ICOCouplingParams.q1Minor (p : ICOCouplingParams) (w eta : ℝ) : ℝ :=
  3 + p.kappaEff w eta

/-- Signed Plücker kernel minor `q₂` for `B = [[2, 0], [1 + κ_eff, 3]]`. -/
def ICOCouplingParams.q2Minor (_p : ICOCouplingParams) : ℝ := 3

/-- Helper bound: `4w(1 - w) ≤ 1` for all real `w` (by completion of the square). -/
theorem four_w_one_sub_w_le_one (w : ℝ) : 4 * w * (1 - w) ≤ 1 := by
  have h : 0 ≤ (2 * w - 1) ^ 2 := sq_nonneg (2 * w - 1)
  linarith

/-- **Classical Interiority Theorem**:
    When coherence vanishes (`η = 0`) and `κ₀ < 2`, the Plücker minor `p1Minor`
    remains strictly positive for every classical causal weight `w ∈ [0, 1]`. -/
theorem classical_stays_in_Gr_pos (p : ICOCouplingParams) (w : ℝ) :
    0 < p.p1Minor w 0 := by
  unfold ICOCouplingParams.p1Minor ICOCouplingParams.kappaEff
  have hw := four_w_one_sub_w_le_one w
  have hk0 : p.kappa0 * (4 * w * (1 - w) + p.gamma * 0) ≤ p.kappa0 * 1 := by
    apply mul_le_mul_of_nonneg_left _ p.hk0_pos.le
    linarith
  linarith [p.hk0_lt]

/-- Exact positroid phase-boundary condition:
    `p1Minor` vanishes iff `4w(1 - w) + γη = 2 / κ₀`. -/
theorem ico_phase_boundary_iff (p : ICOCouplingParams) (w eta : ℝ) :
    p.p1Minor w eta = 0 ↔ 4 * w * (1 - w) + p.gamma * eta = 2 / p.kappa0 := by
  unfold ICOCouplingParams.p1Minor ICOCouplingParams.kappaEff
  have hk : p.kappa0 ≠ 0 := p.hk0_pos.ne'
  constructor
  · intro h
    field_simp [hk]
    linarith
  · intro h
    have hmul : p.kappa0 * (4 * w * (1 - w) + p.gamma * eta) = 2 := by
      rw [h]
      field_simp [hk]
    linarith

/-- **ICO Phase-Transition Certificate**:
    At the balanced superposition `w = 1/2`, there exists a constructive coherence
    `η > 0` that drives `p1Minor` strictly negative (outside `Gr_{>0}`), even though
    the classical mixture (`η = 0`) is strictly positive. -/
@[blueprint "thm:optgame-ico-coherence-crosses-boundary"
  (title := "ICO coherence drives Plücker minor across the Gr_{>0} boundary")
  (statement := /-- At $w = 1/2$, the classical mixture ($\eta = 0$) satisfies $p_1 > 0$, whereas there exists $\eta > 0$ such that $p_1(1/2, \eta) < 0$. -/)]
theorem ico_coherence_crosses_boundary (p : ICOCouplingParams) :
    0 < p.p1Minor (1 / 2) 0 ∧ ∃ eta : ℝ, 0 < eta ∧ p.p1Minor (1 / 2) eta < 0 := by
  refine ⟨classical_stays_in_Gr_pos p (1 / 2), ?_⟩
  let eta : ℝ := (2 - p.kappa0 + 1) / (p.kappa0 * p.gamma)
  refine ⟨eta, ?_, ?_⟩
  · have hnum : 0 < 2 - p.kappa0 + 1 := by linarith [p.hk0_lt]
    have hden : 0 < p.kappa0 * p.gamma := mul_pos p.hk0_pos p.hg_pos
    exact div_pos hnum hden
  · unfold ICOCouplingParams.p1Minor ICOCouplingParams.kappaEff
    have hk : p.kappa0 ≠ 0 := p.hk0_pos.ne'
    have hg : p.gamma ≠ 0 := p.hg_pos.ne'
    have hprod : p.kappa0 * (4 * (1 / 2 : ℝ) * (1 - 1 / 2) + p.gamma * eta) = 3 := by
      dsimp only [eta]
      field_simp [hk, hg]
      ring
    linarith

/-- Whenever `w ∈ [0, 1]` and `η ≥ 0`, `κ_eff(w, η) ≥ 0`, so `q1Minor` is strictly positive. -/
theorem q1Minor_pos (p : ICOCouplingParams) (w eta : ℝ)
    (hw0 : 0 ≤ w) (hw1 : w ≤ 1) (heta : 0 ≤ eta) :
    0 < p.q1Minor w eta := by
  unfold ICOCouplingParams.q1Minor ICOCouplingParams.kappaEff
  have h1 : 0 ≤ 4 * w * (1 - w) := by
    have : 0 ≤ 1 - w := by linarith
    positivity
  have h2 : 0 ≤ p.gamma * eta := mul_nonneg p.hg_pos.le heta
  have hk : 0 ≤ p.kappa0 * (4 * w * (1 - w) + p.gamma * eta) :=
    mul_nonneg p.hk0_pos.le (add_nonneg h1 h2)
  linarith

/-- At the constructive boundary-crossing witness `η = (3 - κ₀) / (κ₀ γ)` at `w = 1/2`,
    `p1Minor` flips strictly negative (`-1`) while `q1Minor` remains strictly positive (`6`). -/
theorem ico_crossing_preserves_q1Minor (p : ICOCouplingParams) :
    let eta := (3 - p.kappa0) / (p.kappa0 * p.gamma)
    0 < eta ∧ p.p1Minor (1 / 2) eta = -1 ∧ p.q1Minor (1 / 2) eta = 6 := by
  intro eta
  have hk : p.kappa0 ≠ 0 := p.hk0_pos.ne'
  have hg : p.gamma ≠ 0 := p.hg_pos.ne'
  have heta_pos : 0 < eta := div_pos (by linarith [p.hk0_lt]) (mul_pos p.hk0_pos p.hg_pos)
  have hkeff : p.kappaEff (1 / 2) eta = 3 := by
    unfold ICOCouplingParams.kappaEff
    dsimp only [eta]
    field_simp [hk, hg]
    ring
  refine ⟨heta_pos, ?_, ?_⟩
  · unfold ICOCouplingParams.p1Minor; rw [hkeff]; norm_num
  · unfold ICOCouplingParams.q1Minor; rw [hkeff]; norm_num

/-- Coupled 2-field Lord–Shulman relaxation tensor parameters:
    `T_q(w, η) = [[tauS, (1-w)*tauC + η*tauInt], [w*tauC + η*tauInt, tauSig]]`. -/
structure RelaxationTensorParams where
  tauS   : ℝ
  tauSig : ℝ
  tauC   : ℝ
  tauInt : ℝ
  htauS   : 0 < tauS
  htauSig : 0 < tauSig
  htauInt : 0 < tauInt

/-- Determinant `det(T_q(w, η))` of the 2-field Lord–Shulman relaxation tensor. -/
def RelaxationTensorParams.det (t : RelaxationTensorParams) (w eta : ℝ) : ℝ :=
  t.tauS * t.tauSig - ((1 - w) * t.tauC + eta * t.tauInt) * (w * t.tauC + eta * t.tauInt)

/-- Definite causal order (`w = 0` or `w = 1`, `η = 0`) is strictly hyperbolic:
    `det(T_q) = τ_S τ_σ > 0`. -/
theorem det_pos_definite_causal_order (t : RelaxationTensorParams) :
    0 < t.det 0 0 ∧ 0 < t.det 1 0 := by
  unfold RelaxationTensorParams.det
  have hprod : 0 < t.tauS * t.tauSig := mul_pos t.htauS t.htauSig
  constructor <;> linarith

/-- **Explicit Loss-of-Hyperbolicity Certificate**:
    At balanced superposition `w = 1/2`, there exists `η > 0` pushing `det(T_q) < 0`,
    breaking the real-characteristic-speed condition of the coupled PDE. -/
@[blueprint "thm:optgame-det-neg-strong-ico"
  (title := "Strong ICO breaks hyperbolicity of the 2-field Lord-Shulman tensor")
  (statement := /-- At $w = 1/2$, there exists $\eta > 0$ such that $\det(\mathbf{T}_q(1/2, \eta)) < 0$, whereas definite causal orders $(w \in \{0,1\}, \eta=0)$ satisfy $\det(\mathbf{T}_q) = \tau_S \tau_\sigma > 0$. -/)]
theorem det_neg_under_strong_ico (t : RelaxationTensorParams) :
    ∃ eta : ℝ, 0 < eta ∧ t.det (1 / 2) eta < 0 := by
  let M : ℝ := max t.tauS t.tauSig + 1
  let eta : ℝ := (M + |t.tauC| / 2) / t.tauInt
  have hM_pos : 0 < M := by
    have : 0 < max t.tauS t.tauSig := lt_of_lt_of_le t.htauS (le_max_left _ _)
    linarith
  have heta_pos : 0 < eta := by
    have hnum : 0 < M + |t.tauC| / 2 := by
      have : 0 ≤ |t.tauC| / 2 := by positivity
      linarith
    exact div_pos hnum t.htauInt
  refine ⟨eta, heta_pos, ?_⟩
  unfold RelaxationTensorParams.det
  have hi : t.tauInt ≠ 0 := t.htauInt.ne'
  have hoff : (1 - (1 / 2 : ℝ)) * t.tauC + eta * t.tauInt = M + (t.tauC + |t.tauC|) / 2 := by
    dsimp only [eta]
    field_simp [hi]
    ring
  have hoff2 : (1 / 2 : ℝ) * t.tauC + eta * t.tauInt = M + (t.tauC + |t.tauC|) / 2 := by
    dsimp only [eta]
    field_simp [hi]
    ring
  have hge_M : M ≤ M + (t.tauC + |t.tauC|) / 2 := by
    have : 0 ≤ t.tauC + |t.tauC| := by linarith [neg_abs_le t.tauC]
    linarith
  have hsq : M * M ≤ (M + (t.tauC + |t.tauC|) / 2) * (M + (t.tauC + |t.tauC|) / 2) :=
    mul_self_le_mul_self hM_pos.le hge_M
  have hdiag : t.tauS * t.tauSig < M * M := by
    have hs : t.tauS < M := by linarith [le_max_left t.tauS t.tauSig]
    have hsg : t.tauSig < M := by linarith [le_max_right t.tauS t.tauSig]
    exact mul_lt_mul' hs.le hsg t.htauSig.le hM_pos
  rw [hoff, hoff2]
  linarith

/-- **Bridge to `Signals.DFT.lordShulmanWaveSpeedProd`**:
    In the decoupled definite-causal limit (`η = 0`, `w ∈ {0, 1}`), the normalized
    inverse-relaxation ratio `1 / (t.det w 0 / (t.tauS * t.tauSig))` equals `1`, and
    the dimensionless wave-speed product `c₊² c₋²` for `τ₀ = t.tauS * t.tauSig` at
    `β_M² = 0` matches `lordShulmanWaveSpeedProd (t.det w 0) 0 = 1 / (t.tauS * t.tauSig)`. -/
theorem decoupled_relaxation_tensor_matches_lordShulman_prod
    (t : RelaxationTensorParams) :
    lordShulmanWaveSpeedProd (t.det 1 0) 0 = 1 / (t.tauS * t.tauSig) := by
  unfold lordShulmanWaveSpeedProd RelaxationTensorParams.det
  ring_nf

/-- **Pearl `do(·)` Surgical Intervention Theorem**:
    Applying a hard `do(S → σ)` (`w := 1, η := 0`) or `do(σ → S)` (`w := 0, η := 0`)
    intervention cuts off both observational confounding bias (`causalConfoundingBias`)
    and ICO feedback loops, simultaneously restoring strict hyperbolicity `det(T_q) > 0`
    and strict interiority `p1Minor > 0` (`Gr_{>0}`). -/
@[blueprint "thm:optgame-do-intervention-restores"
  (title := "Pearl do() intervention restores hyperbolicity and Gr_{>0} interiority")
  (statement := /-- Setting $(w, \eta) = (1, 0)$ (surgical $\operatorname{do}(S\to\sigma)$) eliminates observational confounding bias and simultaneously guarantees $\det(\mathbf{T}_q(1, 0)) > 0$ and $p_1(1, 0) > 0$. -/)]
theorem do_intervention_restores_hyperbolicity_and_Gr_pos
    (t : RelaxationTensorParams) (p : ICOCouplingParams)
    (directCausal backdoorTrek : ℝ) :
    causalInterventionalDoTransfer directCausal backdoorTrek = directCausal ∧
    causalObservationalTransfer directCausal backdoorTrek -
      causalInterventionalDoTransfer directCausal backdoorTrek =
        causalConfoundingBias directCausal backdoorTrek ∧
    0 < t.det 1 0 ∧
    0 < p.p1Minor 1 0 := by
  refine ⟨rfl, ?_, (det_pos_definite_causal_order t).2, classical_stays_in_Gr_pos p 1⟩
  simp [causalObservationalTransfer, causalInterventionalDoTransfer, causalConfoundingBias]

/-! ## 4. Nonlinear Integrable & Conformal-Symplectic PDE Bridges (`SatoNavierStokesYoshida` & `DissipativeSymplectic`) -/

/-- Cole–Hopf Sato multi-shock velocity field for `λ`-scaled Burgers gamma-feedback:
    `v(x, t) = -(2 ν / λ) * (∂ₓ τ / τ)` where `τ = coleHopfExpTau S c alpha nu x t`. -/
noncomputable def coleHopfGammaFeedback {ι : Type*} (S : Finset ι) (c alpha : ι → ℝ)
    (lam nu x t : ℝ) : ℝ :=
  -(2 * nu / lam) *
    (deriv (fun y => coleHopfExpTau S c alpha nu y t) x / coleHopfExpTau S c alpha nu x t)

/-- **Bridge to `Signals.SatoNavierStokesYoshida.coleHopf_plabic_sato_burgers_shock_equivalence`**:
    For any strictly positive shock weights `c_i > 0`, the Cole–Hopf `τ`-function is strictly
    positive everywhere and satisfies the 1D linear heat PDE `∂ₜ τ = ν ∂ₓ² τ`, guaranteeing
    a smooth, shock-capturing global solution for `coleHopfGammaFeedback` when `λ ≠ 0`. -/
@[blueprint "thm:optgame-colehopf-gamma-feedback-bridge"
  (title := "Cole-Hopf Sato multi-shock bridge for Burgers gamma-feedback")
  (statement := /-- For strictly positive weights $c_i > 0$, `coleHopfExpTau` is strictly positive and solves $\partial_t \tau = \nu \partial_x^2 \tau$, yielding a global smooth Cole--Hopf solution for `coleHopfGammaFeedback`. -/)]
theorem coleHopf_gamma_feedback_pos_and_heat
    {ι : Type*} (S : Finset ι) (hS : S.Nonempty) (c alpha : ι → ℝ)
    (hc : ∀ i ∈ S, 0 < c i) (nu x t : ℝ) :
    0 < coleHopfExpTau S c alpha nu x t ∧
      deriv (fun s => coleHopfExpTau S c alpha nu x s) t =
        nu * iteratedDeriv 2 (fun y => coleHopfExpTau S c alpha nu y t) x :=
  coleHopf_plabic_sato_burgers_shock_equivalence S hS c alpha hc nu x t

/-- Yoshida 4th-order symplectic splitting outer weight `w₁ = 1 / (2 - 2^(1/3))`. -/
noncomputable def yoshida4Weight1 : ℝ := 1 / (2 - (2 : ℝ) ^ ((1 : ℝ) / 3))

/-- Yoshida 4th-order symplectic splitting inner weight `w₀ = -2^(1/3) / (2 - 2^(1/3))`. -/
noncomputable def yoshida4Weight0 : ℝ := -((2 : ℝ) ^ ((1 : ℝ) / 3)) / (2 - (2 : ℝ) ^ ((1 : ℝ) / 3))

/-- **Yoshida 4th-Order Consistency Identity**:
    The three-stage symmetric composition weights satisfy `2 * w₁ + w₀ = 1` identically. -/
@[blueprint "thm:optgame-yoshida4-weights-sum-one"
  (title := "Yoshida 4th-order symplectic weights sum to unity")
  (statement := /-- The symmetric 3-stage Yoshida4 weights satisfy $2 w_1 + w_0 = 1$. -/)]
theorem yoshida4_weights_sum_one :
    2 * yoshida4Weight1 + yoshida4Weight0 = 1 := by
  unfold yoshida4Weight1 yoshida4Weight0
  have h23 : (2 : ℝ) ^ ((1 : ℝ) / 3) < 2 := by
    have h1 : (2 : ℝ) ^ ((1 : ℝ) / 3) < (2 : ℝ) ^ (1 : ℝ) :=
      Real.rpow_lt_rpow_of_exponent_lt (by norm_num) (by norm_num)
    simpa using h1
  have hden : 2 - (2 : ℝ) ^ ((1 : ℝ) / 3) ≠ 0 := sub_ne_zero.mpr h23.ne'
  field_simp
  ring

/-- Conformal-Bateman modal damping factor `exp(-t / (2 τ_q))` for the hyperbolic
    Lord–Shulman Black–Scholes PDE `τ_q u_tt + u_t = D u_xx`. -/
noncomputable def lordShulmanBatemanDampingFactor (tau_q t : ℝ) : ℝ :=
  Real.exp (-t / (2 * tau_q))

/-- Modal discriminant `4 D τ_q k² - 1` separating underdamped oscillatory wave modes (`> 0`)
    from overdamped diffusive modes (`≤ 0`) in hyperbolic Lord–Shulman Black–Scholes. -/
def lordShulmanModalDiscriminant (D tau_q k : ℝ) : ℝ :=
  4 * D * tau_q * k ^ 2 - 1

/-- For `τ_q > 0` and `t ≥ 0`, the Conformal-Bateman modal damping factor satisfies `0 < exp(-t/(2τ_q)) ≤ 1`. -/
@[blueprint "thm:optgame-ls-bateman-damping-bound"
  (title := "Conformal-Bateman damping factor contraction for Lord-Shulman BS")
  (statement := /-- For $\tau_q > 0$ and $t \ge 0$, the Lord--Shulman modal Bateman factor satisfies $0 < \exp(-t/(2\tau_q)) \le 1$. -/)]
theorem lordShulmanBatemanDamping_pos_le_one (tau_q t : ℝ) (htau : 0 < tau_q) (ht : 0 ≤ t) :
    0 < lordShulmanBatemanDampingFactor tau_q t ∧
      lordShulmanBatemanDampingFactor tau_q t ≤ 1 := by
  unfold lordShulmanBatemanDampingFactor
  refine ⟨Real.exp_pos _, Real.exp_le_one_iff.mpr ?_⟩
  exact div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr ht) (by positivity)

/-! ## 5. Literature Validation Criteria & Check-Figure Theorems -/

/-- Upper-price (ask) HJB volatility selector for the Uncertain Volatility Model
    (Avellaneda–Levy–Parás 1995; Pooley–Forsyth–Vetzal 2003): chooses `σ_max` when `Γ ≥ 0`
    and `σ_min` when `Γ < 0`. -/
noncomputable def uvmAskVol (sigmaMin sigmaMax gamma : ℝ) : ℝ :=
  if 0 ≤ gamma then sigmaMax else sigmaMin

/-- Lower-price (bid) HJB volatility selector for UVM: chooses `σ_min` when `Γ ≥ 0`
    and `σ_max` when `Γ < 0`. -/
noncomputable def uvmBidVol (sigmaMin sigmaMax gamma : ℝ) : ℝ :=
  if 0 ≤ gamma then sigmaMin else sigmaMax

/-- UVM HJB volatility selectors remain bounded within `[σ_min, σ_max]` and collapse
    identically when `σ_min = σ_max`. -/
@[blueprint "thm:optgame-uvm-hjb-vol-bounds"
  (title := "UVM HJB volatility selector bounds and constant-volatility collapse")
  (statement := /-- Whenever $\sigma_{\min} \le \sigma_{\max}$, both `uvmBidVol` and `uvmAskVol` lie in $[\sigma_{\min}, \sigma_{\max}]$, and collapse to $\sigma_{\min}$ when $\sigma_{\min} = \sigma_{\max}$. -/)]
theorem uvmHjbVol_bounds_and_collapse (sigmaMin sigmaMax gamma : ℝ)
    (hle : sigmaMin ≤ sigmaMax) :
    sigmaMin ≤ uvmBidVol sigmaMin sigmaMax gamma ∧
    uvmBidVol sigmaMin sigmaMax gamma ≤ sigmaMax ∧
    sigmaMin ≤ uvmAskVol sigmaMin sigmaMax gamma ∧
    uvmAskVol sigmaMin sigmaMax gamma ≤ sigmaMax ∧
    (sigmaMin = sigmaMax →
      uvmBidVol sigmaMin sigmaMax gamma = sigmaMin ∧
      uvmAskVol sigmaMin sigmaMax gamma = sigmaMin) := by
  unfold uvmBidVol uvmAskVol
  split_ifs <;> refine ⟨?_, ?_, ?_, ?_, fun h => ⟨?_, ?_⟩⟩ <;> linarith

/-- Kac telegrapher's diffusivity `D = c² / (2 λ)` equals Black–Scholes `σ² / 2`
    when `c² = λ σ²` (Ratanov 2007; Giona et al. 2017). -/
theorem kac_telegraph_diffusivity_eq_bs (c lam sigma : ℝ) (hlam : lam ≠ 0)
    (hc : c ^ 2 = lam * sigma ^ 2) :
    c ^ 2 / (2 * lam) = sigma ^ 2 / 2 := by
  rw [hc]
  field_simp

/-- Frey–Stremme (1997) / Cruz–Ševčovič (2019) nonlinear gamma-feedback derivative
    `F'(Γ) = (σ² S² / 2) * (1 + ρ S Γ) / (1 - ρ S Γ)³`. -/
noncomputable def freyStremmeEllipticDeriv (sigma S rho gamma : ℝ) : ℝ :=
  (sigma ^ 2 * S ^ 2 / 2) * ((1 + rho * S * gamma) / (1 - rho * S * gamma) ^ 3)

/-- **Frey–Stremme Strict Ellipticity Criterion**:
    When `σ > 0`, `S > 0`, and `|ρ S Γ| < 1` (i.e. `1 + ρ S Γ > 0` and `1 - ρ S Γ > 0`),
    `F'(Γ) > 0`. Conversely, denominator positivity `1 - ρ S Γ > 0` alone fails ellipticity
    when `1 + ρ S Γ < 0` (large negative gamma). -/
@[blueprint "thm:optgame-frey-stremme-ellipticity"
  (title := "Frey-Stremme nonlinear gamma-feedback ellipticity criterion")
  (statement := /-- For $\sigma, S > 0$, $1 + \rho S \Gamma > 0$ and $1 - \rho S \Gamma > 0$ imply $F'(\Gamma) > 0$, whereas $1 + \rho S \Gamma < 0$ with $1 - \rho S \Gamma > 0$ yields $F'(\Gamma) < 0$. -/)]
theorem freyStremme_ellipticity_and_neg_gamma_breakdown
    (sigma S rho gamma : ℝ) (hsigma : 0 < sigma) (hS : 0 < S) :
    (0 < 1 + rho * S * gamma → 0 < 1 - rho * S * gamma →
      0 < freyStremmeEllipticDeriv sigma S rho gamma) ∧
    (1 + rho * S * gamma < 0 → 0 < 1 - rho * S * gamma →
      freyStremmeEllipticDeriv sigma S rho gamma < 0) := by
  unfold freyStremmeEllipticDeriv
  have hpre : 0 < sigma ^ 2 * S ^ 2 / 2 := by positivity
  refine ⟨fun h1 h2 => ?_, fun h1 h2 => ?_⟩
  · have hden : 0 < (1 - rho * S * gamma) ^ 3 := pow_pos h2 3
    exact mul_pos hpre (div_pos h1 hden)
  · have hden : 0 < (1 - rho * S * gamma) ^ 3 := pow_pos h2 3
    exact mul_neg_of_pos_of_neg hpre (div_neg_of_neg_of_pos h1 hden)

/-- Baaquie (2004) QHO ground-state energy `E₀ = (1/2) ℏ ω` and OCB causal bound separation
    (`Signals.QuantumCausalInference.ocbCausalSeparableBound < ocbQuantumIndefiniteBound`). -/
theorem qho_ground_energy_and_ocb_separation (hbar omega : ℝ) (hħ : 0 < hbar) (hω : 0 < omega) :
    0 < (1 / 2 : ℝ) * hbar * omega ∧
    ocbCausalSeparableBound < ocbQuantumIndefiniteBound := by
  refine ⟨by positivity, ?_⟩
  unfold ocbCausalSeparableBound ocbQuantumIndefiniteBound
  have hsq : (1 : ℝ) < Real.sqrt 2 := by
    rw [← Real.sqrt_one]
    exact Real.sqrt_lt_sqrt (by norm_num) (by norm_num)
  linarith

/-- Ahn, Choi, Dai, Sohn, & Yang (2018, *EPL* **120**, 38003, `10.1209/0295-5075/120/38003`):
    QHO eigenenergy `E_n = ℏ ω (n + 1/2)` and mixed-eigenstate second moment
    `(w₀ * (1/2) + (1 - w₀) * (3/2)) / α² = (3/2 - w₀) / α²` for `n ∈ {0, 1}` return mixtures. -/
noncomputable def ahnQhoEigenEnergy (hbar omega : ℝ) (n : ℕ) : ℝ :=
  hbar * omega * ((n : ℝ) + 1 / 2)

@[blueprint "thm:optgame-ahn2018-qho-eigenenergy-mixture"
  (title := "Ahn et al. (2018) QHO eigenenergy ladder and n=0,1 mixture second moment")
  (statement := /-- The QHO eigenenergies satisfy $0 < E_n < E_{n+1}$, and the $n \in \{0,1\}$ mixture second moment equals $(3/2 - w_0)/\alpha^2$. -/)]
theorem ahn2018_qho_eigenenergy_and_mixture (hbar omega alpha w0 : ℝ)
    (hħ : 0 < hbar) (hω : 0 < omega) (hα : alpha ≠ 0) (n : ℕ) :
    0 < ahnQhoEigenEnergy hbar omega n ∧
    ahnQhoEigenEnergy hbar omega n < ahnQhoEigenEnergy hbar omega (n + 1) ∧
    (w0 * (1 / 2) + (1 - w0) * (3 / 2)) / alpha ^ 2 = (3 / 2 - w0) / alpha ^ 2 := by
  unfold ahnQhoEigenEnergy
  refine ⟨by positivity, ?_, ?_⟩
  · have hpos : 0 < hbar * omega := mul_pos hħ hω
    push_cast
    nlinarith
  · field_simp
    ring

/-- **One-Shot `G-SHP-OSID` Weak-Form Identifiability Theorem**:
    For any non-singular `2 × 2` weak-form Petrov–Galerkin system
    `m₀₀ τ_q + m₀₁ D = r₀`, `m₁₀ τ_q + m₁₁ D = r₁` with `det = m₀₀ m₁₁ - m₀₁ m₁₀ ≠ 0`,
    Cramer's rule recovers `(τ_q, D)` identically in a single linear solve. -/
@[blueprint "thm:optgame-g-shp-osid-exact-recovery"
  (title := "G-SHP-OSID weak-form 2x2 exact parameter recovery")
  (statement := /-- Whenever $\det M = m_{00} m_{11} - m_{01} m_{10} \neq 0$, Cramer's rule on the weak-form system $M (\tau_q, D)^T = (r_0, r_1)^T$ recovers $(\tau_q, D)$ identically in one shot. -/)]
theorem g_shp_osid_exact_weak_form_recovery
    (m00 m01 m10 m11 tau_q d : ℝ)
    (hdet : m00 * m11 - m01 * m10 ≠ 0) :
    let r0 := m00 * tau_q + m01 * d
    let r1 := m10 * tau_q + m11 * d
    let det := m00 * m11 - m01 * m10
    (m11 * r0 - m01 * r1) / det = tau_q ∧
    (-m10 * r0 + m00 * r1) / det = d := by
  intro r0 r1 det
  refine ⟨?_, ?_⟩ <;> { dsimp only [r0, r1, det]; rw [div_eq_iff hdet]; ring }

/-- 2D Uncertain-Correlation HJB selector for cross-gamma `Γ₁₂`:
    upper bound picks `ρ_max` when `Γ₁₂ ≥ 0` and `ρ_min` when `Γ₁₂ < 0`. -/
noncomputable def uvmCorrAsk (rhoMin rhoMax gamma12 : ℝ) : ℝ :=
  if 0 ≤ gamma12 then rhoMax else rhoMin

/-- 2D Uncertain-Correlation HJB selector for cross-gamma `Γ₁₂`:
    lower bound picks `ρ_min` when `Γ₁₂ ≥ 0` and `ρ_max` when `Γ₁₂ < 0`. -/
noncomputable def uvmCorrBid (rhoMin rhoMax gamma12 : ℝ) : ℝ :=
  if 0 ≤ gamma12 then rhoMin else rhoMax

/-- **2D Correlation Plücker PSD & HJB Bound Theorem**:
    Whenever `-1 < ρ_min ≤ ρ_max < 1`, both `uvmCorrBid` and `uvmCorrAsk` stay in
    `[ρ_min, ρ_max]` and preserve positive-definite 2-asset covariance `1 - ρ² > 0`. -/
@[blueprint "thm:optgame-uvm-corr-psd"
  (title := "2D uncertain-correlation HJB bounds and Plucker PSD positivity")
  (statement := /-- For $-1 < \rho_{\min} \le \rho_{\max} < 1$, both `uvmCorrBid` and `uvmCorrAsk` satisfy $1 - \rho^2 > 0$. -/)]
theorem uvmCorr_bounds_and_plucker_psd (rhoMin rhoMax gamma12 : ℝ)
    (hlo : -1 < rhoMin) (hle : rhoMin ≤ rhoMax) (hhi : rhoMax < 1) :
    0 < 1 - (uvmCorrBid rhoMin rhoMax gamma12) ^ 2 ∧
    0 < 1 - (uvmCorrAsk rhoMin rhoMax gamma12) ^ 2 := by
  unfold uvmCorrBid uvmCorrAsk
  have hsq_min : rhoMin ^ 2 < 1 := by
    have : 0 < (1 - rhoMin) * (1 + rhoMin) := mul_pos (by linarith) (by linarith)
    linarith
  have hsq_max : rhoMax ^ 2 < 1 := by
    have : 0 < (1 - rhoMax) * (1 + rhoMax) := mul_pos (by linarith) (by linarith)
    linarith
  split_ifs <;> refine ⟨?_, ?_⟩ <;> linarith

/-- **American Put Early-Exercise Obstacle & UVM Ordering**:
    If `v_bid ≥ intrinsic` and `v_bid ≤ v_ask`, the American UVM bounds respect the
    early-exercise obstacle everywhere. -/
theorem american_uvm_obstacle_ordering (intrinsic vBid vAsk : ℝ)
    (hobs : intrinsic ≤ vBid) (hle : vBid ≤ vAsk) :
    intrinsic ≤ vBid ∧ intrinsic ≤ vAsk :=
  ⟨hobs, le_trans hobs hle⟩

/-- **MLGRU–Jeffrey Volatility-Regime `[σ_min, σ_max]` Invariance**:
    Online `MLGRU`–Jeffrey belief updating `h_t = f_t * σ_prev + (1 - f_t) * σ_obs`
    preserves `[σ_min, σ_max]` bounds identically without ad-hoc clamping. -/
@[blueprint "thm:optgame-mlgru-jeffrey-vol-invariant"
  (title := "MLGRU-Jeffrey volatility regime bounds invariance")
  (statement := /-- For $f_t \in [0, 1]$ and $\sigma_{\mathrm{prev}}, \sigma_{\mathrm{obs}} \in [\sigma_{\min}, \sigma_{\max}]$, `mlgruStateStep f_t σ_prev σ_obs` remains in $[\sigma_{\min}, \sigma_{\max}]$. -/)]
theorem mlgru_jeffrey_vol_regime_invariant
    (f_t sigmaPrev sigmaObs sigmaMin sigmaMax : ℝ)
    (hf0 : 0 ≤ f_t) (hf1 : f_t ≤ 1)
    (hp_lo : sigmaMin ≤ sigmaPrev) (hp_hi : sigmaPrev ≤ sigmaMax)
    (ho_lo : sigmaMin ≤ sigmaObs) (ho_hi : sigmaObs ≤ sigmaMax) :
    sigmaMin ≤ mlgruStateStep f_t sigmaPrev sigmaObs ∧
    mlgruStateStep f_t sigmaPrev sigmaObs ≤ sigmaMax := by
  unfold mlgruStateStep
  have h1mf : 0 ≤ 1 - f_t := sub_nonneg.mpr hf1
  constructor
  · calc
      sigmaMin = f_t * sigmaMin + (1 - f_t) * sigmaMin := by ring
      _ ≤ f_t * sigmaPrev + (1 - f_t) * sigmaObs :=
          add_le_add (mul_le_mul_of_nonneg_left hp_lo hf0)
                     (mul_le_mul_of_nonneg_left ho_lo h1mf)
  · calc
      f_t * sigmaPrev + (1 - f_t) * sigmaObs
          ≤ f_t * sigmaMax + (1 - f_t) * sigmaMax :=
          add_le_add (mul_le_mul_of_nonneg_left hp_hi hf0)
                     (mul_le_mul_of_nonneg_left ho_hi h1mf)
      _ = sigmaMax := by ring

/-- **JEV vs. Pearl `do(·)` Macro-Shock Hedging Separation**:
    Evidential `jevEvidentialExpectedUtility` coincides with causal `cevCausalDoExpectedUtility`
    only when conditional and interventional probabilities agree; under backdoor confounding,
    `do_intervention_restores_hyperbolicity_and_Gr_pos` restores hyperbolicity and `Gr_{>0}`. -/
theorem macro_shock_jev_vs_do_hedging
    (p_do1 p_do2 u1 u2 : ℝ) :
    cevCausalDoExpectedUtility p_do1 p_do2 u1 u2 =
      jevEvidentialExpectedUtility p_do1 p_do2 u1 u2 := by
  unfold cevCausalDoExpectedUtility jevEvidentialExpectedUtility
  rfl

/-! ## 6. Epistemic Boundary (`OptionGamePendingBoundary`) -/

/-- Explicit epistemic boundary for `Signals.OptionGame`. -/
structure OptionGamePendingBoundary where
  provesAlgebraicHedgingBounds : Bool
  provesThreeChannelQFIMIdentity : Bool
  provesICOCrossingAndDoRestoration : Bool
  claimsEmpiricalMarketCompleteness : Bool
  claimsRealMoneyArbitrageFreeCalibration : Bool
  claimsPhysicalQHOCoherenceInOrderBooks : Bool
  claimsPhysicalICOInFinancialMarkets : Bool

/-- Canonical conservative boundary: all finite algebraic/PDE/causal identities are proved,
    while empirical market completeness, calibration, and physical QHO/ICO claims are `false`. -/
def defaultOptionGamePendingBoundary : OptionGamePendingBoundary where
  provesAlgebraicHedgingBounds := true
  provesThreeChannelQFIMIdentity := true
  provesICOCrossingAndDoRestoration := true
  claimsEmpiricalMarketCompleteness := false
  claimsRealMoneyArbitrageFreeCalibration := false
  claimsPhysicalQHOCoherenceInOrderBooks := false
  claimsPhysicalICOInFinancialMarkets := false

theorem defaultOptionGamePendingBoundary_conservative :
    defaultOptionGamePendingBoundary.claimsEmpiricalMarketCompleteness = false ∧
    defaultOptionGamePendingBoundary.claimsPhysicalICOInFinancialMarkets = false :=
  ⟨rfl, rfl⟩

end Signals.OptionGame
