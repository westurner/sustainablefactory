module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Log.Basic
public import Mathlib.Analysis.SpecialFunctions.Pow.Real
public import Mathlib.Basic.Complex.Basic
public import Mathlib.LinearAlgebra.Matrix.Notation
public import Mathlib.LinearAlgebra.Matrix.Determinant.Basic
public import Mathlib.LinearAlgebra.Matrix.Trace
public import Mathlib.Tactic
public import Signals.EMT
public import Signals.Nanolithography
public import Signals.Scattering

@[expose] public section

namespace Signals.Superradiance

noncomputable section

/-! # Superradiance, Superabsorption, the Penrose Process, Zel'dovich Amplification, & CW / Solar-Pumped GSA Photonics

Formalizes four unified optical/gravitational/condensed-matter regimes with zero `sorry`:
1. **Penrose Process & Zel'dovich–Misner Rotational Superradiance** (Penrose 1969, 1971;
   Christodoulou 1970; Zel'dovich 1971; Cromb et al. 2020 `arXiv:2005.03760`; Braidotti et al.
   2024 `PMC11211504`; Moussa & Alù 2022): particle ergoregion splitting, Christodoulou–Ruffini
   irreducible mass ($1 - 1/\sqrt{2} \approx 29.29\%$ total / $(\sqrt{2}-1)/2 \approx 20.71\%$
   single-split ceilings), Wronskian wave superradiance $|R|^2 > 1 \iff \omega < m\Omega_H$,
   second-law horizon positivity, mandatory spin-down, and Braidotti negative induced resistance
   $R_{\mathrm{ind}} < 0$.
2. **Draining-Bathtub Superfluid Vortex Ergoregion & Bogoliubov Cutoff** (from
   `data/chats/Inflation,-Laniakea,-and-Superfluid-Black-Holes.md`, lines 3351–5310):
   acoustic horizon $r_H = A/c_s < \sqrt{A^2+B^2}/c_s = r_E$, drain-independent ergoregion area
   $A_{\mathrm{erg}} = \pi B^2/c_s^2 = 2\pi \xi^2 n^2$ under quantized circulation $B = n\hbar/m$,
   and the superluminal Bogoliubov superradiant cutoff $k_{\max} < m\Omega_H/c_s$.
3. **Dicke / Kocharovsky (2017) / Wu (2026) Ambient NV-Diamond Superradiant Maser, Two-Horizon
   BEC Black-Hole Lasing, & ENZ-Coupled CW Photonics** (Kocharovsky et al. 2017; Wu et al. 2026
   `arXiv:2608.23748v1`): collective cooperativity $C$, detuning suppression, frequency dragging,
   $3\times 3$ Bogoliubov pseudo-unitarity, black-hole laser mode spacing $\Delta L = \pi/k_0$,
   and ENZ longitudinal-$E_z$ coupling enhancement.
4. **Time-Reversed Superabsorption vs. Classical Graphene Saturable Absorbers (GSA)** (Yang et al.
   2021 / `arXiv:1906.06477v2`; `Longitudinally-polarized-Continuous-Wave-Laser-emissions-from-Sunlight.md`):
   finite-time complete absorption $t_0 = \sqrt{n_0}/(\rho_{eg} N g)$, $N^2$ photon capture,
   weak-field superabsorption dominance over ordinary absorption, Effective Optical Depth
   $\mathrm{EOD}(0.85)/\mathrm{EOD}(0.37) = 357/37$, and classical GSA bleaching vs. permanent
   non-saturable CW insertion-loss floor $\alpha_{\mathrm{ns}}$.
-/

/-! ## Section 1: Penrose Process, Zel'dovich–Misner Superradiance, & Braidotti Negative Resistance -/

/-- Squared Christodoulou–Ruffini irreducible mass
$M_{\mathrm{irr}}^2(M, a_*) = \frac{M^2}{2}\bigl(1 + \sqrt{1 - a_*^2}\bigr)$
of a Kerr black hole of mass $M$ and dimensionless spin $a_* \in [0, 1]$. -/
@[blueprint "def:signals-sr-kerr-irreducible-mass-sq"
  (title := "Squared Christodoulou-Ruffini irreducible mass M_irr^2")
  (statement := /-- Define $\operatorname{kerrIrreducibleMassSq}(M, a_*) =
    M^2 (1 + \sqrt{1 - a_*^2}) / 2$. -/)]
def kerrIrreducibleMassSq (M a_star : ℝ) : ℝ :=
  M ^ 2 * (1 + Real.sqrt (1 - a_star ^ 2)) / 2

/-- Maximum total rotational energy extraction fraction by repeated reversible Penrose processes:
$\eta_{\mathrm{Penrose}}^{\max}(a_*) = 1 - \sqrt{\frac{1 + \sqrt{1 - a_*^2}}{2}}$,
reaching $1 - 1/\sqrt{2} \approx 29.29\%$ at extremal spin $a_* = 1$. -/
@[blueprint "def:signals-sr-penrose-max-rotational-efficiency"
  (title := "Maximum Penrose rotational energy extraction fraction")
  (statement := /-- Define $\operatorname{penroseMaxRotationalEfficiency}(a_*) =
    1 - \sqrt{(1 + \sqrt{1 - a_*^2}) / 2}$. -/)]
def penroseMaxRotationalEfficiency (a_star : ℝ) : ℝ :=
  1 - Real.sqrt ((1 + Real.sqrt (1 - a_star ^ 2)) / 2)

/-- Maximum single-event equatorial particle-splitting Penrose efficiency (Wald / Bardeen–Press–Teukolsky):
$\eta_{\mathrm{split}}^{\max} = \frac{\sqrt{2} - 1}{2} \approx 20.71\%$. -/
@[blueprint "def:superradiance-penrosesinglesplitmaxefficiency" (title := "superradiance: penroseSingleSplitMaxEfficiency")]
def penroseSingleSplitMaxEfficiency : ℝ :=
  (Real.sqrt 2 - 1) / 2

/-- Absorbed lab-frame wave energy flux $\Delta E = \omega (1 - |R|^2)$ across a rotating boundary. -/
@[blueprint "def:superradiance-zeldovichabsorbedenergy" (title := "superradiance: zeldovichAbsorbedEnergy")]
def zeldovichAbsorbedEnergy (ω R2 : ℝ) : ℝ :=
  ω * (1 - R2)

/-- Absorbed lab-frame angular-momentum flux $\Delta J = m (1 - |R|^2)$ across a rotating boundary. -/
@[blueprint "def:superradiance-zeldovichabsorbedangmom" (title := "superradiance: zeldovichAbsorbedAngMom")]
def zeldovichAbsorbedAngMom (m R2 : ℝ) : ℝ :=
  m * (1 - R2)

/-- Braidotti et al. (2024) induced electromagnetic resistance of a conducting cylinder spinning at
angular frequency $\Omega_{\mathrm{rot}}$ in a mode of frequency $\omega$ and azimuthal order $m$:
$R_{\mathrm{ind}} = R_0 \frac{\omega - m\Omega_{\mathrm{rot}}}{\omega}$. -/
@[blueprint "def:signals-sr-zeldovich-induced-resistance"
  (title := "Braidotti et al. (2024) Zel'dovich induced electromagnetic resistance")
  (statement := /-- Define $\operatorname{zeldovichInducedResistance}(R_0, \omega, m, \Omega_{\mathrm{rot}}) =
    R_0 (\omega - m \Omega_{\mathrm{rot}}) / \omega$. -/)]
def zeldovichInducedResistance (R0 ω m Ω_rot : ℝ) : ℝ :=
  R0 * (ω - m * Ω_rot) / ω

/-- **Master Theorem 1 — Penrose Process, Zel'dovich–Misner Superradiance, & Braidotti Negative Resistance**:
Proves simultaneously:
1. Particle splitting $E_0 = E_{\mathrm{esc}} + E_{\mathrm{in}}$ extracts energy ($E_{\mathrm{esc}} > E_0$) iff $E_{\mathrm{in}} < 0$;
2. Horizon area law $E_{\mathrm{in}} - \Omega_H L_{\mathrm{in}} \ge 0$ with $E_{\mathrm{in}} < 0$ forces black-hole spin-down ($L_{\mathrm{in}} < 0$);
3. Extremal Kerr ($a_* = 1$) satisfies $M_{\mathrm{irr}}^2 = M^2/2$, $\eta_{\mathrm{Penrose}}^{\max}(1) = 1 - 1/\sqrt{2}$,
   and $0 < \eta_{\mathrm{split}}^{\max} < \eta_{\mathrm{Penrose}}^{\max}(1)$;
4. Zel'dovich–Misner wave superradiance equivalence: $|R|^2 > 1 \iff \omega < m\Omega_H$;
5. Exact unitary reflection ($|R|^2 = 1$) at threshold $\omega = m\Omega_H$;
6. Counter-rotating modes ($m \le 0, \Omega_H \ge 0$) cannot amplify ($|R|^2 \le 1$);
7. Second-law horizon identity $\omega(\Delta E - \Omega_H \Delta J) = (\omega - m\Omega_H)^2 |T|^2 \ge 0$;
8. Superradiant amplification ($|R|^2 > 1$) forces both energy extraction ($\Delta E < 0$) and spin-down ($\Delta J < 0$);
9. Braidotti (2024) electromagnetic negative resistance: $R_{\mathrm{ind}} < 0 \iff \omega < m\Omega_{\mathrm{rot}}$. -/
@[blueprint "thm:signals-sr-penrose-and-zeldovich-rotational-identities"
  (title := "Penrose process, Zel'dovich-Misner rotational superradiance, and Braidotti negative resistance theorem")
  (statement := /-- Certifies Penrose particle-splitting gain, Christodoulou--Ruffini extremal bounds
    $0 < (\sqrt{2}-1)/2 < 1 - 1/\sqrt{2}$, Zel'dovich--Misner equivalence $|R|^2 > 1 \iff \omega < m\Omega_H$,
    threshold unitarity, counter-rotating absorption, second-law nonnegativity $\Delta E - \Omega_H \Delta J \ge 0$,
    mandatory spin-down, and Braidotti negative induced resistance $R_{\mathrm{ind}} < 0 \iff \omega < m\Omega_{\mathrm{rot}}$. -/)
  (proof := /-- Combine exact algebraic Wronskian identities with positivity of $\omega, |T|^2, R_0$, and $\sqrt{2} > 1$. -/)]
theorem penrose_and_zeldovich_rotational_superradiance_identities
    (M E0 E_esc E_in L_in ω m Ω_H R2 T2 R0 Ω_rot : ℝ)
    (hω : 0 < ω) (hΩH : 0 < Ω_H) (hT : 0 < T2) (hR0 : 0 < R0)
    (hSplit : E0 = E_esc + E_in)
    (hFlux : ω * (1 - R2) = (ω - m * Ω_H) * T2) :
    (E0 < E_esc ↔ E_in < 0) ∧
      (0 ≤ E_in - Ω_H * L_in → E_in < 0 → L_in < 0) ∧
      kerrIrreducibleMassSq M 1 = M ^ 2 / 2 ∧
      penroseMaxRotationalEfficiency 1 = 1 - 1 / Real.sqrt 2 ∧
      0 < penroseSingleSplitMaxEfficiency ∧
      penroseSingleSplitMaxEfficiency < penroseMaxRotationalEfficiency 1 ∧
      (1 < R2 ↔ ω < m * Ω_H) ∧
      (ω = m * Ω_H → R2 = 1) ∧
      (m ≤ 0 → R2 ≤ 1) ∧
      ω * (zeldovichAbsorbedEnergy ω R2 - Ω_H * zeldovichAbsorbedAngMom m R2) =
        (ω - m * Ω_H) ^ 2 * T2 ∧
      0 ≤ zeldovichAbsorbedEnergy ω R2 - Ω_H * zeldovichAbsorbedAngMom m R2 ∧
      (1 < R2 → zeldovichAbsorbedEnergy ω R2 < 0 ∧ zeldovichAbsorbedAngMom m R2 < 0) ∧
      (zeldovichInducedResistance R0 ω m Ω_rot < 0 ↔ ω < m * Ω_rot) := by
  have hs2_pos : 0 < Real.sqrt 2 := Real.sqrt_pos.mpr (by norm_num)
  have hs2_sq : Real.sqrt 2 ^ 2 = 2 := Real.sq_sqrt (by norm_num)
  have hs2_gt1 : 1 < Real.sqrt 2 := by
    nlinarith [sq_nonneg (Real.sqrt 2 - 1)]
  have hEff1 : penroseMaxRotationalEfficiency 1 = 1 - 1 / Real.sqrt 2 := by
    unfold penroseMaxRotationalEfficiency
    norm_num [Real.sqrt_div]
  have hSplit_lt : penroseSingleSplitMaxEfficiency < penroseMaxRotationalEfficiency 1 := by
    rw [hEff1]
    unfold penroseSingleSplitMaxEfficiency
    have hs2_ne : Real.sqrt 2 ≠ 0 := ne_of_gt hs2_pos
    have hdiff : (1 - 1 / Real.sqrt 2) - (Real.sqrt 2 - 1) / 2 =
        (3 - 2 * Real.sqrt 2) / 2 := by
      field_simp [hs2_ne]
      nlinarith [hs2_sq]
    have hnum_pos : 0 < 3 - 2 * Real.sqrt 2 := by
      have hsq : (2 * Real.sqrt 2) ^ 2 = 8 := by nlinarith [hs2_sq]
      nlinarith [sq_nonneg (3 - 2 * Real.sqrt 2)]
    linarith
  have hZeldIff : 1 < R2 ↔ ω < m * Ω_H := by
    constructor
    · intro hR
      have hneg : (ω - m * Ω_H) * T2 < 0 := by nlinarith
      nlinarith
    · intro hlt
      have hneg : ω * (1 - R2) < 0 := by nlinarith
      nlinarith
  have hSecondIdent :
      ω * (zeldovichAbsorbedEnergy ω R2 - Ω_H * zeldovichAbsorbedAngMom m R2) =
        (ω - m * Ω_H) ^ 2 * T2 := by
    unfold zeldovichAbsorbedEnergy zeldovichAbsorbedAngMom
    calc
      ω * (ω * (1 - R2) - Ω_H * (m * (1 - R2)))
          = (ω - m * Ω_H) * (ω * (1 - R2)) := by ring
      _ = (ω - m * Ω_H) * ((ω - m * Ω_H) * T2) := by rw [hFlux]
      _ = (ω - m * Ω_H) ^ 2 * T2 := by ring
  have hSecondNonneg :
      0 ≤ zeldovichAbsorbedEnergy ω R2 - Ω_H * zeldovichAbsorbedAngMom m R2 := by
    have hrhs : 0 ≤ (ω - m * Ω_H) ^ 2 * T2 := by positivity
    nlinarith [hSecondIdent]
  have hBraidotti : zeldovichInducedResistance R0 ω m Ω_rot < 0 ↔ ω < m * Ω_rot := by
    unfold zeldovichInducedResistance
    rw [div_lt_iff₀ hω, zero_mul]
    constructor
    · intro hneg
      have hsub : ω - m * Ω_rot < 0 := by nlinarith
      linarith
    · intro hlt
      nlinarith
  refine ⟨?_, ?_, ?_, hEff1, ?_, hSplit_lt, hZeldIff, ?_, ?_, hSecondIdent, hSecondNonneg, ?_, hBraidotti⟩
  · constructor <;> intro h <;> linarith
  · intro hArea hEin
    nlinarith
  · unfold kerrIrreducibleMassSq; norm_num
  · unfold penroseSingleSplitMaxEfficiency; linarith
  · intro hThresh
    have h0 : ω * (1 - R2) = 0 := by rw [hFlux, hThresh, sub_self, zero_mul]
    have h1 : 1 - R2 = 0 := (mul_eq_zero.mp h0).resolve_left (ne_of_gt hω)
    linarith
  · intro hm
    have hmΩ : m * Ω_H ≤ 0 := mul_nonpos_of_nonpos_of_nonneg hm (le_of_lt hΩH)
    have hnonneg : 0 ≤ ω * (1 - R2) := by nlinarith
    nlinarith
  · intro hSuper
    have hlt : ω < m * Ω_H := hZeldIff.mp hSuper
    have hm_pos : 0 < m := by nlinarith
    unfold zeldovichAbsorbedEnergy zeldovichAbsorbedAngMom
    exact ⟨by nlinarith, by nlinarith⟩

/-! ## Section 2: Draining-Bathtub Superfluid Vortex Ergoregion & Bogoliubov Superradiant Cutoff -/

/-- Acoustic event horizon radius $r_H = A / c_s$ of a 2D draining-bathtub superfluid vortex
with radial drain strength $A > 0$ and sound speed $c_s > 0$. -/
@[blueprint "def:superradiance-drainingvortexhorizonradius" (title := "superradiance: drainingVortexHorizonRadius")]
def drainingVortexHorizonRadius (A cs : ℝ) : ℝ :=
  A / cs

/-- Acoustic ergosphere radius $r_E = \sqrt{A^2 + B^2} / c_s$ of a 2D draining-bathtub vortex
with circulation $B$. -/
@[blueprint "def:superradiance-drainingvortexergosphereradius" (title := "superradiance: drainingVortexErgosphereRadius")]
def drainingVortexErgosphereRadius (A B cs : ℝ) : ℝ :=
  Real.sqrt (A ^ 2 + B ^ 2) / cs

/-- Annular ergoregion area $A_{\mathrm{erg}} = \pi (r_E^2 - r_H^2)$ between horizon and ergosphere. -/
@[blueprint "def:signals-sr-draining-vortex-ergoregion-area"
  (title := "Draining-bathtub vortex ergoregion annulus area")
  (statement := /-- Define $\operatorname{drainingVortexErgoregionArea}(A, B, c_s) =
    \pi (r_E^2 - r_H^2)$. -/)]
def drainingVortexErgoregionArea (A B cs : ℝ) : ℝ :=
  Real.pi * (drainingVortexErgosphereRadius A B cs ^ 2 - drainingVortexHorizonRadius A cs ^ 2)

/-- Superfluid BEC healing length $\xi = \frac{\hbar}{\sqrt{2}\,m c_s}$. -/
@[blueprint "def:superradiance-superfluidhealinglength" (title := "superradiance: superfluidHealingLength")]
def superfluidHealingLength (hbar m cs : ℝ) : ℝ :=
  hbar / (Real.sqrt 2 * m * cs)

/-- Superluminal Bogoliubov dispersion frequency $\omega_{\mathrm{Bog}}(k) = \sqrt{c_s^2 k^2 + k^4 / 4}$
(in dimensionless units $\hbar = m = 1$). -/
@[blueprint "def:superradiance-bogoliubovdispersionfreq" (title := "superradiance: bogoliubovDispersionFreq")]
def bogoliubovDispersionFreq (cs k : ℝ) : ℝ :=
  Real.sqrt (cs ^ 2 * k ^ 2 + k ^ 4 / 4)

/-- Squared Bogoliubov superradiant cutoff wavenumber $k_{\max}^2(c_s, W) = 2(\sqrt{c_s^4 + W^2} - c_s^2)$. -/
@[blueprint "def:superradiance-bogoliubovsuperradiantkmaxsq" (title := "superradiance: bogoliubovSuperradiantKMaxSq")]
def bogoliubovSuperradiantKMaxSq (cs W : ℝ) : ℝ :=
  2 * (Real.sqrt (cs ^ 4 + W ^ 2) - cs ^ 2)

/-- Exact superluminal Bogoliubov superradiant cutoff wavenumber
$k_{\max}(c_s, W) = \sqrt{2(\sqrt{c_s^4 + W^2} - c_s^2)}$. -/
@[blueprint "def:signals-sr-bogoliubov-superradiant-kmax"
  (title := "Superluminal Bogoliubov superradiant cutoff wavenumber k_max")
  (statement := /-- Define $\operatorname{bogoliubovSuperradiantKMax}(c_s, W) =
    \sqrt{2(\sqrt{c_s^4 + W^2} - c_s^2)}$. -/)]
def bogoliubovSuperradiantKMax (cs W : ℝ) : ℝ :=
  Real.sqrt (bogoliubovSuperradiantKMaxSq cs W)

/-- **Master Theorem 2 — Draining-Bathtub Vortex Ergoregion, Quantized Circulation, & Bogoliubov Cutoff**:
Ported and unified from `data/chats/Inflation,-Laniakea,-and-Superfluid-Black-Holes.md` (lines 3351–5310):
1. For nonzero circulation ($B \ne 0$), $r_H < r_E$ strictly (ergoregion is non-empty);
2. Ergoregion annulus area is strictly invariant of radial drain rate $A$:
   $A_{\mathrm{erg}}(A, B, c_s) = \pi B^2 / c_s^2$;
3. Under Feynman–Onsager quantized circulation $B = n \hbar / m$, the ergoregion area equals
   $2\pi \xi^2 n^2$ (exact healing-length quantization);
4. Exact superluminal Bogoliubov wavenumber equivalence:
   $\omega_{\mathrm{Bog}}(c_s, k) < W \iff k < k_{\max}(c_s, W)$;
5. Superluminal dispersion strictly lowers the cutoff below the relativistic bound:
   $k_{\max}(c_s, W) < W / c_s$;
6. Full Bogoliubov superradiance criterion: $|R|^2 > 1 \iff k < k_{\max}(c_s, m\Omega_H)$. -/
@[blueprint "thm:signals-sr-draining-vortex-and-bogoliubov-cutoff"
  (title := "Draining-bathtub vortex ergoregion area quantization and Bogoliubov superradiant cutoff")
  (statement := /-- Certifies $r_H < r_E$, drain-rate-invariant ergoregion area $\pi B^2 / c_s^2$,
    quantized area $2\pi \xi^2 n^2$ for $B = n\hbar/m$, exact equivalence
    $\omega_{\mathrm{Bog}}(k) < W \iff k < k_{\max}$, strict sub-relativistic bound $k_{\max} < W / c_s$,
    and full Bogoliubov superradiance equivalence $|R|^2 > 1 \iff k < k_{\max}(c_s, m\Omega_H)$. -/)
  (proof := /-- Apply square-root monotonicity, exact rational simplification, and Section 1's
    Zel'dovich--Misner equivalence. -/)]
theorem draining_bathtub_vortex_ergoregion_and_bogoliubov_cutoff_identities
    (A B cs hbar m_atom n_wind k m_az Ω_H R2 T2 : ℝ)
    (hA : 0 < A) (hB : B ≠ 0) (hcs : 0 < cs) (hm_atom : 0 < m_atom)
    (hk : 0 < k) (hΩH : 0 < Ω_H) (hmΩ : 0 < m_az * Ω_H) (hT : 0 < T2)
    (hFlux : bogoliubovDispersionFreq cs k * (1 - R2) =
      (bogoliubovDispersionFreq cs k - m_az * Ω_H) * T2) :
    drainingVortexHorizonRadius A cs < drainingVortexErgosphereRadius A B cs ∧
      drainingVortexErgoregionArea A B cs = Real.pi * B ^ 2 / cs ^ 2 ∧
      drainingVortexErgoregionArea A (n_wind * hbar / m_atom) cs =
        2 * Real.pi * (superfluidHealingLength hbar m_atom cs) ^ 2 * n_wind ^ 2 ∧
      (bogoliubovDispersionFreq cs k < m_az * Ω_H ↔
        k < bogoliubovSuperradiantKMax cs (m_az * Ω_H)) ∧
      bogoliubovSuperradiantKMax cs (m_az * Ω_H) < (m_az * Ω_H) / cs ∧
      (1 < R2 ↔ k < bogoliubovSuperradiantKMax cs (m_az * Ω_H)) := by
  set W := m_az * Ω_H
  have hB2 : 0 < B ^ 2 := sq_pos_of_ne_zero hB
  have hrH_lt_rE : drainingVortexHorizonRadius A cs < drainingVortexErgosphereRadius A B cs := by
    unfold drainingVortexHorizonRadius drainingVortexErgosphereRadius
    apply div_lt_div_of_pos_right _ hcs
    calc
      A = Real.sqrt (A ^ 2) := (Real.sqrt_sq (le_of_lt hA)).symm
      _ < Real.sqrt (A ^ 2 + B ^ 2) := Real.sqrt_lt_sqrt (sq_nonneg A) (by linarith)
  have hAreaEq : ∀ B_val : ℝ, drainingVortexErgoregionArea A B_val cs = Real.pi * B_val ^ 2 / cs ^ 2 := by
    intro B_val
    unfold drainingVortexErgoregionArea drainingVortexErgosphereRadius drainingVortexHorizonRadius
    rw [div_pow, div_pow, Real.sq_sqrt (by positivity)]
    have hcs_ne : cs ≠ 0 := ne_of_gt hcs
    field_simp [hcs_ne]
    ring
  have hQuantArea :
      drainingVortexErgoregionArea A (n_wind * hbar / m_atom) cs =
        2 * Real.pi * (superfluidHealingLength hbar m_atom cs) ^ 2 * n_wind ^ 2 := by
    rw [hAreaEq (n_wind * hbar / m_atom)]
    unfold superfluidHealingLength
    have hm_ne : m_atom ≠ 0 := ne_of_gt hm_atom
    have hcs_ne : cs ≠ 0 := ne_of_gt hcs
    have hs2_sq : Real.sqrt 2 ^ 2 = 2 := Real.sq_sqrt (by norm_num)
    have hs2_ne : Real.sqrt 2 ≠ 0 := ne_of_gt (Real.sqrt_pos.mpr (by norm_num))
    field_simp [hm_ne, hcs_ne, hs2_ne]
    rw [hs2_sq]
  have hKMaxSqPos : 0 < bogoliubovSuperradiantKMaxSq cs W := by
    unfold bogoliubovSuperradiantKMaxSq
    have hcs4 : Real.sqrt (cs ^ 4) = cs ^ 2 := by
      have : cs ^ 4 = (cs ^ 2) ^ 2 := by ring
      rw [this, Real.sqrt_sq (sq_nonneg cs)]
    have hlt : cs ^ 2 < Real.sqrt (cs ^ 4 + W ^ 2) := by
      rw [← hcs4]
      exact Real.sqrt_lt_sqrt (by positivity) (by nlinarith [sq_pos_of_ne_zero (ne_of_gt hmΩ)])
    linarith
  have hBogSqIff : bogoliubovDispersionFreq cs k < W ↔ k ^ 2 < bogoliubovSuperradiantKMaxSq cs W := by
    unfold bogoliubovDispersionFreq bogoliubovSuperradiantKMaxSq
    have hrad_nonneg : 0 ≤ cs ^ 2 * k ^ 2 + k ^ 4 / 4 := by positivity
    have hcw_nonneg : 0 ≤ cs ^ 4 + W ^ 2 := by positivity
    have hshift_nonneg : 0 ≤ k ^ 2 / 2 + cs ^ 2 := by positivity
    constructor
    · intro hlt
      have hsq : cs ^ 2 * k ^ 2 + k ^ 4 / 4 < W ^ 2 := by
        have h1 := Real.sq_sqrt hrad_nonneg
        have h2 := Real.sqrt_nonneg (cs ^ 2 * k ^ 2 + k ^ 4 / 4)
        nlinarith
      have hcomp : (k ^ 2 / 2 + cs ^ 2) ^ 2 < cs ^ 4 + W ^ 2 := by nlinarith
      have hsqrt : k ^ 2 / 2 + cs ^ 2 < Real.sqrt (cs ^ 4 + W ^ 2) := by
        calc
          k ^ 2 / 2 + cs ^ 2 = Real.sqrt ((k ^ 2 / 2 + cs ^ 2) ^ 2) :=
            (Real.sqrt_sq hshift_nonneg).symm
          _ < Real.sqrt (cs ^ 4 + W ^ 2) := Real.sqrt_lt_sqrt (sq_nonneg _) hcomp
      linarith
    · intro hksq
      have hsqrt : k ^ 2 / 2 + cs ^ 2 < Real.sqrt (cs ^ 4 + W ^ 2) := by linarith
      have hcomp : (k ^ 2 / 2 + cs ^ 2) ^ 2 < cs ^ 4 + W ^ 2 := by
        have h1 := Real.sq_sqrt hcw_nonneg
        have h2 := Real.sqrt_nonneg (cs ^ 4 + W ^ 2)
        nlinarith
      have hrad_lt : cs ^ 2 * k ^ 2 + k ^ 4 / 4 < W ^ 2 := by nlinarith
      calc
        Real.sqrt (cs ^ 2 * k ^ 2 + k ^ 4 / 4) < Real.sqrt (W ^ 2) :=
          Real.sqrt_lt_sqrt hrad_nonneg hrad_lt
        _ = W := Real.sqrt_sq (le_of_lt hmΩ)
  have hBogKIff : bogoliubovDispersionFreq cs k < W ↔ k < bogoliubovSuperradiantKMax cs W := by
    rw [hBogSqIff]
    unfold bogoliubovSuperradiantKMax
    constructor
    · intro hlt
      calc
        k = Real.sqrt (k ^ 2) := (Real.sqrt_sq (le_of_lt hk)).symm
        _ < Real.sqrt (bogoliubovSuperradiantKMaxSq cs W) := Real.sqrt_lt_sqrt (sq_nonneg k) hlt
    · intro hlt
      have h1 := Real.sq_sqrt (le_of_lt hKMaxSqPos)
      nlinarith [Real.sqrt_nonneg (bogoliubovSuperradiantKMaxSq cs W)]
  have hKMaxLtRel : bogoliubovSuperradiantKMax cs W < W / cs := by
    unfold bogoliubovSuperradiantKMax bogoliubovSuperradiantKMaxSq
    have hrel_pos : 0 < W / cs := div_pos hmΩ hcs
    have hsq_lt : 2 * (Real.sqrt (cs ^ 4 + W ^ 2) - cs ^ 2) < (W / cs) ^ 2 := by
      have hrhs_nonneg : 0 ≤ cs ^ 2 + W ^ 2 / (2 * cs ^ 2) := by positivity
      have hterm_pos : 0 < (W ^ 2 / (2 * cs ^ 2)) ^ 2 := by positivity
      have hid : (cs ^ 2 + W ^ 2 / (2 * cs ^ 2)) ^ 2
          = cs ^ 4 + W ^ 2 + (W ^ 2 / (2 * cs ^ 2)) ^ 2 := by
        field_simp [ne_of_gt hcs]
        ring
      have hsqrt_lt : Real.sqrt (cs ^ 4 + W ^ 2) < cs ^ 2 + W ^ 2 / (2 * cs ^ 2) := by
        calc
          Real.sqrt (cs ^ 4 + W ^ 2) < Real.sqrt ((cs ^ 2 + W ^ 2 / (2 * cs ^ 2)) ^ 2) :=
            Real.sqrt_lt_sqrt (by positivity) (by linarith)
          _ = cs ^ 2 + W ^ 2 / (2 * cs ^ 2) := Real.sqrt_sq hrhs_nonneg
      have hmul : 2 * (Real.sqrt (cs ^ 4 + W ^ 2) - cs ^ 2) < W ^ 2 / cs ^ 2 := by
        have : 2 * (W ^ 2 / (2 * cs ^ 2)) = W ^ 2 / cs ^ 2 := by field_simp [ne_of_gt hcs]
        linarith
      simpa [div_pow] using hmul
    calc
      Real.sqrt (2 * (Real.sqrt (cs ^ 4 + W ^ 2) - cs ^ 2)) < Real.sqrt ((W / cs) ^ 2) :=
        Real.sqrt_lt_sqrt (le_of_lt hKMaxSqPos) hsq_lt
      _ = W / cs := Real.sqrt_sq (le_of_lt hrel_pos)
  have hBogPos : 0 < bogoliubovDispersionFreq cs k := by
    unfold bogoliubovDispersionFreq
    apply Real.sqrt_pos.mpr
    have hk4 : 0 < k ^ 4 := by positivity
    have hcs2k2 : 0 ≤ cs ^ 2 * k ^ 2 := by positivity
    linarith
  have hFullIff : 1 < R2 ↔ k < bogoliubovSuperradiantKMax cs W := by
    have hz := (penrose_and_zeldovich_rotational_superradiance_identities
      1 0 0 0 0 (bogoliubovDispersionFreq cs k) m_az Ω_H R2 T2 1 1
      hBogPos hΩH hT (by norm_num) (by norm_num) hFlux).2.2.2.2.2.2.1
    exact hz.trans hBogKIff
  exact ⟨hrH_lt_rE, hAreaEq B, hQuantArea, hBogKIff, hKMaxLtRel, hFullIff⟩

/-! ## Section 3: Dicke / Kocharovsky (2017) / Wu (2026) Ambient NV-Diamond Superradiant Maser, Black-Hole Lasing, & ENZ Coupling -/

/-- Effective collective superradiant cooperativity (Wu et al. 2026 `arXiv:2608.23748v1`, Eq. S3):
$$C(G, \kappa_c, \kappa_s, W, \gamma, \Delta) = \frac{4 G^2}{\kappa_c \kappa_s}
  \cdot \frac{W}{W + 2\gamma} \cdot \frac{(\kappa_c + \kappa_s)^2}{4\Delta^2 + (\kappa_c + \kappa_s)^2}.$$
Superradiant masing occurs when $C > 1$. -/
@[blueprint "def:signals-sr-nv-superradiant-cooperativity"
  (title := "Effective collective cooperativity C of a room-temperature NV-diamond superradiant maser")
  (statement := /-- Define $\operatorname{nvSuperradiantCooperativity}(G, \kappa_c, \kappa_s, W, \gamma, \Delta) =
    \frac{4 G^2}{\kappa_c \kappa_s}\frac{W}{W + 2\gamma}\frac{(\kappa_c + \kappa_s)^2}{4\Delta^2 + (\kappa_c + \kappa_s)^2}$. -/)]
def nvSuperradiantCooperativity (G kappa_c kappa_s W gamma Δ : ℝ) : ℝ :=
  (4 * G ^ 2 / (kappa_c * kappa_s)) * (W / (W + 2 * gamma)) *
    ((kappa_c + kappa_s) ^ 2 / (4 * Δ ^ 2 + (kappa_c + kappa_s) ^ 2))

/-- Frequency-dragged superradiant oscillation frequency
$\omega_{\mathrm{SR}} = \frac{\kappa_s \omega_c + \kappa_c \omega_s}{\kappa_c + \kappa_s}$
(Kocharovsky et al. 2017; Wu et al. 2026): pulls the spin transition toward the cavity resonance
with dragging ratio $\frac{\omega_{\mathrm{SR}} - \omega_c}{\omega_s - \omega_c} = \frac{\kappa_c}{\kappa_c + \kappa_s} \in (0, 1)$. -/
@[blueprint "def:signals-sr-superradiant-dragged-freq"
  (title := "Frequency-dragged superradiant oscillation frequency")
  (statement := /-- Define $\operatorname{superradiantDraggedFreq}(\omega_c, \omega_s, \kappa_c, \kappa_s) =
    (\kappa_s \omega_c + \kappa_c \omega_s) / (\kappa_c + \kappa_s)$. -/)]
def superradiantDraggedFreq (ω_c ω_s kappa_c kappa_s : ℝ) : ℝ :=
  (kappa_s * ω_c + kappa_c * ω_s) / (kappa_c + kappa_s)

/-- Asymptotic two-horizon BEC black-hole laser cavity mode spacing
$\Delta L = \frac{\pi}{k_0} = \frac{\pi \hbar}{2 m \sqrt{v^2 - c_{\mathrm{in}}^2}}$
(Corley & Jacobson 1999; Finazzi & Parentani 2010; `Inflation,-Laniakea,-and-Superfluid-Black-Holes.md`, line 392). -/
@[blueprint "def:superradiance-blackholelasermodespacing" (title := "superradiance: blackHoleLaserModeSpacing")]
def blackHoleLaserModeSpacing (hbar m_atom v c_in : ℝ) : ℝ :=
  Real.pi * hbar / (2 * m_atom * Real.sqrt (v ^ 2 - c_in ^ 2))

/-- ENZ-enhanced collective spin/dipole coupling squared $G_{\mathrm{ENZ}}^2 = N g_0^2 \Gamma_{\mathrm{ENZ}}$
bridging `Signals.DDF.regularizedEnzEnhancement` and collective Dicke cooperativity. -/
@[blueprint "def:superradiance-enzenhancedcollectivecouplingsq" (title := "superradiance: enzEnhancedCollectiveCouplingSq")]
def enzEnhancedCollectiveCouplingSq (g0 N gamma_enz : ℝ) : ℝ :=
  N * g0 ^ 2 * gamma_enz

/-- **Master Theorem 3 — Dicke / Kocharovsky (2017) / Wu (2026) Superradiant Maser, Black-Hole Lasing, & ENZ Coupling**:
Proves simultaneously:
1. On-resonance cooperativity simplifies to $C(\Delta = 0) = \frac{4 G^2}{\kappa_c \kappa_s}\frac{W}{W + 2\gamma}$;
2. Nonzero spin-cavity detuning ($\Delta \ne 0$) strictly suppresses cooperativity: $C(\Delta) < C(0)$;
3. Exact frequency-dragging law:
   $\omega_{\mathrm{SR}} - \omega_c = \frac{\kappa_c}{\kappa_c + \kappa_s}(\omega_s - \omega_c)$
   with pulling factor strictly in $(0, 1)$;
4. Collective Dicke/CSR superradiant $N^2$ scaling from `Signals.Scattering.csrBunchingIntensity`:
   $\operatorname{csrBunchingIntensity}(N, 1, I_1) = N^2 I_1$;
5. Exact $3 \times 3$ Bogoliubov pseudo-unitarity Hawking-row bound:
   $|S_{uu}|^2 + |S_{uv}|^2 - |S_{ud}|^2 = 1 \implies 1 < |S_{uu}|^2 + |S_{uv}|^2$ whenever $|S_{ud}|^2 > 0$;
6. Positive two-horizon BEC black-hole laser threshold spacing $\Delta L > 0$ when $|v| > c_{\mathrm{in}}$;
7. Thin-film ENZ boundary enhancement ($\Gamma_{\mathrm{ENZ}} > 1$, e.g. `regularizedEnzEnhancement 1 0 (1/10) = 100`)
   strictly amplifies collective coupling squared $G_{\mathrm{ENZ}}^2 > N g_0^2$. -/
@[blueprint "thm:signals-sr-dicke-kocharovsky-wu-bhl-enz"
  (title := "Dicke/Kocharovsky/Wu (2026) superradiant maser, 3x3 BdG pseudo-unitarity, black-hole lasing, and ENZ coupling theorem")
  (statement := /-- Certifies on-resonance cooperativity, detuning suppression, frequency dragging in $(0,1)$,
    $N^2$ superradiant intensity, $3\times 3$ BdG pseudo-unitarity Hawking amplification, positive black-hole
    laser mode spacing, and ENZ collective-coupling boost. -/)
  (proof := /-- Apply exact rational algebra, positivity of squares, and \texttt{Signals.DDF.regularizedEnzEnhancement}. -/)]
theorem dicke_kocharovsky_wu_superradiant_maser_bhl_and_enz_identities
    (G kappa_c kappa_s W gamma Δ ω_c ω_s N I1 suu2 suv2 sud2 hbar m_atom v c_in g0 gamma_enz : ℝ)
    (hG : 0 < G) (hkc : 0 < kappa_c) (hks : 0 < kappa_s) (hW : 0 < W) (hgam : 0 < gamma)
    (hΔ : Δ ≠ 0) (hsud : 0 < sud2) (hPseudo : suu2 + suv2 - sud2 = 1)
    (hhbar : 0 < hbar) (hm_atom : 0 < m_atom) (hc_in : 0 < c_in) (hv : c_in < v)
    (hN : 0 < N) (hg0 : 0 < g0) (hEnz : 1 < gamma_enz) :
    nvSuperradiantCooperativity G kappa_c kappa_s W gamma 0 =
        (4 * G ^ 2 / (kappa_c * kappa_s)) * (W / (W + 2 * gamma)) ∧
      nvSuperradiantCooperativity G kappa_c kappa_s W gamma Δ <
        nvSuperradiantCooperativity G kappa_c kappa_s W gamma 0 ∧
      superradiantDraggedFreq ω_c ω_s kappa_c kappa_s - ω_c =
        (kappa_c / (kappa_c + kappa_s)) * (ω_s - ω_c) ∧
      0 < kappa_c / (kappa_c + kappa_s) ∧
      kappa_c / (kappa_c + kappa_s) < 1 ∧
      Signals.Scattering.csrBunchingIntensity N 1 I1 = N ^ 2 * I1 ∧
      1 < suu2 + suv2 ∧
      0 < blackHoleLaserModeSpacing hbar m_atom v c_in ∧
      N * g0 ^ 2 < enzEnhancedCollectiveCouplingSq g0 N gamma_enz ∧
      Signals.regularizedEnzEnhancement 1 0 (1 / 10) = 100 := by
  have hsum_pos : 0 < kappa_c + kappa_s := by linarith
  have hsum_ne : kappa_c + kappa_s ≠ 0 := ne_of_gt hsum_pos
  have hC0 : nvSuperradiantCooperativity G kappa_c kappa_s W gamma 0 =
      (4 * G ^ 2 / (kappa_c * kappa_s)) * (W / (W + 2 * gamma)) := by
    unfold nvSuperradiantCooperativity
    have hsq_ne : (kappa_c + kappa_s) ^ 2 ≠ 0 := pow_ne_zero 2 hsum_ne
    simp [hsq_ne]
  have hDetLt : nvSuperradiantCooperativity G kappa_c kappa_s W gamma Δ <
      nvSuperradiantCooperativity G kappa_c kappa_s W gamma 0 := by
    rw [hC0]
    unfold nvSuperradiantCooperativity
    have hpref_pos : 0 < (4 * G ^ 2 / (kappa_c * kappa_s)) * (W / (W + 2 * gamma)) := by positivity
    have hlor_lt : (kappa_c + kappa_s) ^ 2 / (4 * Δ ^ 2 + (kappa_c + kappa_s) ^ 2) < 1 := by
      rw [div_lt_one (by positivity)]
      have hΔ2 : 0 < Δ ^ 2 := sq_pos_of_ne_zero hΔ
      linarith
    nlinarith
  have hDrag : superradiantDraggedFreq ω_c ω_s kappa_c kappa_s - ω_c =
      (kappa_c / (kappa_c + kappa_s)) * (ω_s - ω_c) := by
    unfold superradiantDraggedFreq
    field_simp [hsum_ne]
    ring
  have hBhlPos : 0 < blackHoleLaserModeSpacing hbar m_atom v c_in := by
    unfold blackHoleLaserModeSpacing
    have hv2 : 0 < v ^ 2 - c_in ^ 2 := by nlinarith
    have hsq : 0 < Real.sqrt (v ^ 2 - c_in ^ 2) := Real.sqrt_pos.mpr hv2
    positivity
  have hEnzBoost : N * g0 ^ 2 < enzEnhancedCollectiveCouplingSq g0 N gamma_enz := by
    unfold enzEnhancedCollectiveCouplingSq
    have hNg2 : 0 < N * g0 ^ 2 := by positivity
    nlinarith
  exact ⟨hC0, hDetLt, hDrag,
    div_pos hkc hsum_pos,
    (div_lt_one hsum_pos).mpr (by linarith),
    by unfold Signals.Scattering.csrBunchingIntensity; ring,
    by linarith,
    hBhlPos,
    hEnzBoost,
    by unfold Signals.regularizedEnzEnhancement; norm_num⟩

/-! ## Section 4: Time-Reversed Superabsorption (Yang et al. 2021 / `arXiv:1906.06477v2`) vs. Graphene Saturable Absorbers (GSA) -/

/-- Finite complete-absorption time $t_0(n_0, \rho_{eg}, N, g) = \frac{\sqrt{n_0}}{\rho_{eg} N g}$
in phase-flipped time-reversed superabsorption (Yang et al. 2021, *Nature Photonics* 15, 272–276;
`arXiv:1906.06477v2`), scaling inversely with atom number $N$. -/
@[blueprint "def:signals-sr-superabsorption-complete-time"
  (title := "Time-reversed superabsorption finite complete-absorption time t_0")
  (statement := /-- Define $\operatorname{superabsorptionCompleteTime}(n_0, \rho_{eg}, N, g) =
    \sqrt{n_0} / (\rho_{eg} N g)$. -/)]
def superabsorptionCompleteTime (n0 rho_eg N g : ℝ) : ℝ :=
  Real.sqrt n0 / (rho_eg * N * g)

/-- Quadratic cooperative absorbed-photon capacity $\langle \hat{n}(t) \rangle = (\rho_{eg} N g t)^2 \propto N^2$
during time-reversed superabsorption (Yang et al. 2021 / `arXiv:1906.06477v2`). -/
@[blueprint "def:superradiance-superabsorptionphotoncapacity" (title := "superradiance: superabsorptionPhotonCapacity")]
def superabsorptionPhotonCapacity (rho_eg N g t : ℝ) : ℝ :=
  (rho_eg * N * g * t) ^ 2

/-- Short-time absorbed photons per atom in superabsorption: $(\Delta n / N)_{\mathrm{SA}} = \sqrt{n_0}\,g\,\Delta t$. -/
@[blueprint "def:superradiance-superabsorptionperatomdelta" (title := "superradiance: superabsorptionPerAtomDelta")]
def superabsorptionPerAtomDelta (n0 g dt : ℝ) : ℝ :=
  Real.sqrt n0 * g * dt

/-- Short-time absorbed photons per atom in ordinary ground-state absorption:
$(\Delta n / N)_{\mathrm{OA}} = n_0\,g^2\,\tau\,\Delta t$. -/
@[blueprint "def:superradiance-ordinaryabsorptionperatomdelta" (title := "superradiance: ordinaryAbsorptionPerAtomDelta")]
def ordinaryAbsorptionPerAtomDelta (n0 g tau dt : ℝ) : ℝ :=
  n0 * g ^ 2 * tau * dt

/-- Effective Optical Depth $\mathrm{EOD}(r_{\mathrm{ab}}) = \frac{r_{\mathrm{ab}}}{1 - r_{\mathrm{ab}}}$
measuring the ratio of absorbed to unabsorbed photons (Yang et al. 2021 / `arXiv:1906.06477v2`). -/
@[blueprint "def:signals-sr-effective-optical-depth"
  (title := "Effective Optical Depth EOD = r_ab / (1 - r_ab)")
  (statement := /-- Define $\operatorname{effectiveOpticalDepth}(r_{\mathrm{ab}}) =
    r_{\mathrm{ab}} / (1 - r_{\mathrm{ab}})$. -/)]
def effectiveOpticalDepth (r_ab : ℝ) : ℝ :=
  r_ab / (1 - r_ab)

/-- Classical Graphene Saturable Absorber (GSA) intensity-dependent absorption coefficient
$\alpha_{\mathrm{GSA}}(I) = \frac{\alpha_0}{1 + I / I_{\mathrm{sat}}} + \alpha_{\mathrm{ns}}$
(`Longitudinally-polarized-Continuous-Wave-Laser-emissions-from-Sunlight.md`, lines 19–45). -/
@[blueprint "def:signals-sr-gsa-absorption-coeff"
  (title := "Classical Graphene Saturable Absorber (GSA) absorption coefficient alpha(I)")
  (statement := /-- Define $\operatorname{gsaAbsorptionCoeff}(\alpha_0, \alpha_{\mathrm{ns}}, I, I_{\mathrm{sat}}) =
    \alpha_0 / (1 + I / I_{\mathrm{sat}}) + \alpha_{\mathrm{ns}}$. -/)]
def gsaAbsorptionCoeff (alpha0 alpha_ns I I_sat : ℝ) : ℝ :=
  alpha0 / (1 + I / I_sat) + alpha_ns

/-- **Master Theorem 4 — Time-Reversed Superabsorption (Yang et al. 2021 / `arXiv:1906.06477v2`) vs. Classical Graphene Saturable Absorbers (GSA)**:
Proves simultaneously:
1. Cooperative superabsorption scales quadratically with atom number: $n_{\mathrm{SA}}(t) = N^2 (\rho_{eg} g t)^2$;
2. At finite time $t_0 = \sqrt{n_0} / (\rho_{eg} N g)$, all $n_0$ cavity photons are absorbed ($n_{\mathrm{SA}}(t_0) = n_0$);
3. Weak-field dominance ratio: $(\Delta n/N)_{\mathrm{OA}} / (\Delta n/N)_{\mathrm{SA}} = \sqrt{n_0}\,g\,\tau$,
   so $\sqrt{n_0}\,g\,\tau < 1 \implies (\Delta n/N)_{\mathrm{OA}} < (\Delta n/N)_{\mathrm{SA}}$;
4. Effective Optical Depth is strictly increasing on $(0, 1)$, and Yang et al.'s observed ratios
   ($r_{\mathrm{SA}} = 0.85, r_{\mathrm{OA}} = 0.37$) satisfy $\mathrm{EOD}(0.85) = 17/3$,
   $\mathrm{EOD}(0.37) = 37/63$, and $\mathrm{EOD}(0.85)/\mathrm{EOD}(0.37) = 357/37 > 9$;
5. Classical GSA hits exact half-bleaching at $I = I_{\mathrm{sat}}$ ($\alpha_{\mathrm{GSA}}(I_{\mathrm{sat}}) = \alpha_0/2 + \alpha_{\mathrm{ns}}$);
6. Classical GSA bleaches strictly monotonically with intensity ($I_1 < I_2 \implies \alpha(I_2) < \alpha(I_1)$);
7. Classical GSA retains a permanent non-saturable CW loss floor ($\alpha_{\mathrm{ns}} < \alpha_{\mathrm{GSA}}(I)$);
8. Raw-sunlight bleaching deficit: when $I_\odot / I_{\mathrm{sat}} < 1/1000$, more than $1000/1001$ of the
   linear saturable loss remains unbleached, proving raw sunlight cannot passively bleach a GSA without
   intermediate solar-pumped gain conversion. -/
@[blueprint "thm:signals-sr-superabsorption-and-gsa-identities"
  (title := "Time-reversed superabsorption (Yang et al. 2021/2023) vs. Graphene Saturable Absorber (GSA) theorem")
  (statement := /-- Certifies $N^2$ superabsorption scaling, finite-time complete absorption at $t_0$,
    weak-field dominance over ordinary absorption, Yang et al. EOD ratio $357/37 > 9$, GSA half-bleaching,
    monotonic intensity bleaching, permanent non-saturable CW loss floor $\alpha_{\mathrm{ns}}$, and the
    raw-sunlight bleaching deficit at $I_\odot / I_{\mathrm{sat}} < 10^{-3}$. -/)
  (proof := /-- Combine exact algebraic identities over $\mathbb{R}$ with positivity of $n_0, \rho_{eg}, N, g, I_{\mathrm{sat}}$. -/)]
theorem superabsorption_time_reversal_and_gsa_bleaching_identities
    (n0 rho_eg N g t tau dt r1 r2 alpha0 alpha_ns I1 I2 I_sun I_sat : ℝ)
    (hn0 : 0 < n0) (hrho : 0 < rho_eg) (hN : 0 < N) (hg : 0 < g) (htau : 0 < tau) (hdt : 0 < dt)
    (hWeak : Real.sqrt n0 * g * tau < 1)
    (_hr1 : 0 < r1) (hrlt : r1 < r2) (hr2 : r2 < 1)
    (ha0 : 0 < alpha0) (hI1 : 0 ≤ I1) (hIlt : I1 < I2) (hIsat : 0 < I_sat)
    (hIsun_nonneg : 0 ≤ I_sun) (hIsun_small : I_sun / I_sat < 1 / 1000) :
    superabsorptionPhotonCapacity rho_eg N g t = N ^ 2 * (rho_eg * g * t) ^ 2 ∧
      superabsorptionPhotonCapacity rho_eg N g (superabsorptionCompleteTime n0 rho_eg N g) = n0 ∧
      ordinaryAbsorptionPerAtomDelta n0 g tau dt / superabsorptionPerAtomDelta n0 g dt =
        Real.sqrt n0 * g * tau ∧
      ordinaryAbsorptionPerAtomDelta n0 g tau dt < superabsorptionPerAtomDelta n0 g dt ∧
      effectiveOpticalDepth r1 < effectiveOpticalDepth r2 ∧
      effectiveOpticalDepth (85 / 100) = 17 / 3 ∧
      effectiveOpticalDepth (37 / 100) = 37 / 63 ∧
      effectiveOpticalDepth (85 / 100) / effectiveOpticalDepth (37 / 100) = 357 / 37 ∧
      gsaAbsorptionCoeff alpha0 alpha_ns I_sat I_sat = alpha0 / 2 + alpha_ns ∧
      gsaAbsorptionCoeff alpha0 alpha_ns I2 I_sat < gsaAbsorptionCoeff alpha0 alpha_ns I1 I_sat ∧
      alpha_ns < gsaAbsorptionCoeff alpha0 alpha_ns I1 I_sat ∧
      (1000 / 1001) * alpha0 + alpha_ns < gsaAbsorptionCoeff alpha0 alpha_ns I_sun I_sat := by
  have hsn0_pos : 0 < Real.sqrt n0 := Real.sqrt_pos.mpr hn0
  have hsn0_sq : Real.sqrt n0 ^ 2 = n0 := Real.sq_sqrt (le_of_lt hn0)
  have hComplete :
      superabsorptionPhotonCapacity rho_eg N g (superabsorptionCompleteTime n0 rho_eg N g) = n0 := by
    unfold superabsorptionPhotonCapacity superabsorptionCompleteTime
    have hden_ne : rho_eg * N * g ≠ 0 := by positivity
    have hmul : rho_eg * N * g * (Real.sqrt n0 / (rho_eg * N * g)) = Real.sqrt n0 := by
      field_simp [hden_ne]
    rw [hmul, hsn0_sq]
  have hRatio :
      ordinaryAbsorptionPerAtomDelta n0 g tau dt / superabsorptionPerAtomDelta n0 g dt =
        Real.sqrt n0 * g * tau := by
    unfold ordinaryAbsorptionPerAtomDelta superabsorptionPerAtomDelta
    have hsn0_ne : Real.sqrt n0 ≠ 0 := ne_of_gt hsn0_pos
    have hg_ne : g ≠ 0 := ne_of_gt hg
    have hdt_ne : dt ≠ 0 := ne_of_gt hdt
    field_simp [hsn0_ne, hg_ne, hdt_ne]
    nlinarith [hsn0_sq]
  have hWeakDom :
      ordinaryAbsorptionPerAtomDelta n0 g tau dt < superabsorptionPerAtomDelta n0 g dt := by
    have hSA_pos : 0 < superabsorptionPerAtomDelta n0 g dt := by
      unfold superabsorptionPerAtomDelta; positivity
    have hmul : ordinaryAbsorptionPerAtomDelta n0 g tau dt =
        (Real.sqrt n0 * g * tau) * superabsorptionPerAtomDelta n0 g dt := by
      rw [← hRatio, div_mul_cancel₀ _ (ne_of_gt hSA_pos)]
    nlinarith
  have hEodMono : effectiveOpticalDepth r1 < effectiveOpticalDepth r2 := by
    unfold effectiveOpticalDepth
    have h1mr1 : 0 < 1 - r1 := by linarith
    have h1mr2 : 0 < 1 - r2 := by linarith
    rw [div_lt_div_iff₀ h1mr1 h1mr2]
    nlinarith
  have hGsaHalf : gsaAbsorptionCoeff alpha0 alpha_ns I_sat I_sat = alpha0 / 2 + alpha_ns := by
    unfold gsaAbsorptionCoeff
    rw [div_self (ne_of_gt hIsat)]
    ring
  have hGsaMono :
      gsaAbsorptionCoeff alpha0 alpha_ns I2 I_sat < gsaAbsorptionCoeff alpha0 alpha_ns I1 I_sat := by
    unfold gsaAbsorptionCoeff
    have hd1 : 0 < 1 + I1 / I_sat := by positivity
    have hd2 : 0 < 1 + I2 / I_sat := by
      have hI2 : 0 ≤ I2 := le_of_lt (lt_of_le_of_lt hI1 hIlt)
      positivity
    have hlt_den : 1 + I1 / I_sat < 1 + I2 / I_sat := by
      have : I1 / I_sat < I2 / I_sat := div_lt_div_of_pos_right hIlt hIsat
      linarith
    have hdiv_lt : alpha0 / (1 + I2 / I_sat) < alpha0 / (1 + I1 / I_sat) :=
      div_lt_div_of_pos_left ha0 hd1 hlt_den
    linarith
  have hGsaFloor : alpha_ns < gsaAbsorptionCoeff alpha0 alpha_ns I1 I_sat := by
    unfold gsaAbsorptionCoeff
    have hpos : 0 < alpha0 / (1 + I1 / I_sat) := by positivity
    linarith
  have hSunDeficit :
      (1000 / 1001) * alpha0 + alpha_ns < gsaAbsorptionCoeff alpha0 alpha_ns I_sun I_sat := by
    unfold gsaAbsorptionCoeff
    have hden_pos : 0 < 1 + I_sun / I_sat := by positivity
    have hden_lt : 1 + I_sun / I_sat < 1001 / 1000 := by linarith
    have hdiv_gt : alpha0 / (1001 / 1000) < alpha0 / (1 + I_sun / I_sat) :=
      div_lt_div_of_pos_left ha0 hden_pos hden_lt
    have hEq : alpha0 / (1001 / 1000) = (1000 / 1001) * alpha0 := by ring
    linarith
  exact ⟨by unfold superabsorptionPhotonCapacity; ring,
    hComplete, hRatio, hWeakDom, hEodMono,
    by unfold effectiveOpticalDepth; norm_num,
    by unfold effectiveOpticalDepth; norm_num,
    by unfold effectiveOpticalDepth; norm_num,
    hGsaHalf, hGsaMono, hGsaFloor, hSunDeficit⟩

/-! ## Section 5: Draining-Vortex Ergoregion Width Corridor & Quantized Vortex Kinetic Energy (Reused from `Inflation,-Laniakea,-and-Superfluid-Black-Holes.md` blocks `035-lean.lean` & `051-lean.lean`) -/

/-- Radial width $\Delta r = r_E - r_H$ of the draining-bathtub superfluid ergoregion. -/
@[blueprint "def:superradiance-drainingvortexergoregionwidth" (title := "superradiance: drainingVortexErgoregionWidth")]
def drainingVortexErgoregionWidth (A B cs : ℝ) : ℝ :=
  drainingVortexErgosphereRadius A B cs - drainingVortexHorizonRadius A cs

/-- Quantized vortex circulation $B_n = n\hbar / m$ for integer winding $n \in \mathbb{Z}$. -/
@[blueprint "def:superradiance-quantizedvortexcirculation" (title := "superradiance: quantizedVortexCirculation")]
def quantizedVortexCirculation (n : ℤ) (hbar mass : ℝ) : ℝ :=
  (n : ℝ) * hbar / mass

/-- Logarithmically regularized vortex kinetic energy per unit length:
$E_{\mathrm{kin}} = \pi \rho_0 B^2 \ln(R_{\mathrm{sys}} / \xi)$. -/
@[blueprint "def:superradiance-vortexkineticenergy" (title := "superradiance: vortexKineticEnergy")]
def vortexKineticEnergy (ρ0 B R_sys ξ : ℝ) : ℝ :=
  Real.pi * ρ0 * B ^ 2 * Real.log (R_sys / ξ)

/-- Ergoregion radial width is nonnegative for $A \ge 0, c_s > 0$. -/
theorem drainingVortexErgoregionWidth_nonneg {A B cs : ℝ} (hA : 0 ≤ A) (hcs : 0 < cs) :
    0 ≤ drainingVortexErgoregionWidth A B cs := by
  unfold drainingVortexErgoregionWidth drainingVortexErgosphereRadius drainingVortexHorizonRadius
  rw [← sub_div]
  apply div_nonneg _ (le_of_lt hcs)
  have hle : A ≤ Real.sqrt (A ^ 2 + B ^ 2) := by
    calc
      A = Real.sqrt (A ^ 2) := (Real.sqrt_sq hA).symm
      _ ≤ Real.sqrt (A ^ 2 + B ^ 2) := Real.sqrt_le_sqrt (by nlinarith [sq_nonneg B])
  linarith

/-- Rationalized difference-of-squares identity: $(r_E - r_H)(r_E + r_H) = B^2 / c_s^2$. -/
theorem drainingVortexErgoregionWidth_mul_sum {A B cs : ℝ} (hcs : 0 < cs) :
    drainingVortexErgoregionWidth A B cs *
        (drainingVortexErgosphereRadius A B cs + drainingVortexHorizonRadius A cs) =
      B ^ 2 / cs ^ 2 := by
  unfold drainingVortexErgoregionWidth drainingVortexErgosphereRadius drainingVortexHorizonRadius
  have hsq : Real.sqrt (A ^ 2 + B ^ 2) ^ 2 = A ^ 2 + B ^ 2 :=
    Real.sq_sqrt (by positivity)
  field_simp [ne_of_gt hcs]
  nlinarith

/-- Sub-unitary rotation corridor ($|B| \le A$):
$\frac{B^2}{3 A c_s} \le r_E - r_H \le \frac{B^2}{2 A c_s}$
(reused from `035-lean.lean`). -/
@[blueprint "thm:signals-sr-vortex-ergoregion-width-corridor"
  (title := "Draining-bathtub ergoregion radial width corridor for |B| <= A")
  (statement := /-- For $A > 0$, $c_s > 0$, and $|B| \le A$,
    $B^2 / (3 A c_s) \le r_E - r_H \le B^2 / (2 A c_s)$. -/)]
theorem drainingVortexErgoregionWidth_corridor_of_abs_le {A B cs : ℝ}
    (hA : 0 < A) (hcs : 0 < cs) (hBA : |B| ≤ A) :
    B ^ 2 / (3 * A * cs) ≤ drainingVortexErgoregionWidth A B cs ∧
      drainingVortexErgoregionWidth A B cs ≤ B ^ 2 / (2 * A * cs) := by
  have hquad : drainingVortexErgoregionWidth A B cs ≤ B ^ 2 / (2 * A * cs) := by
    unfold drainingVortexErgoregionWidth drainingVortexErgosphereRadius drainingVortexHorizonRadius
    have hsqrt : Real.sqrt (A ^ 2 + B ^ 2) ≤ A + B ^ 2 / (2 * A) := by
      rw [Real.sqrt_le_iff]
      refine ⟨by positivity, ?_⟩
      have hsq_nonneg : 0 ≤ (B ^ 2 / (2 * A)) ^ 2 := sq_nonneg _
      have hid : (A + B ^ 2 / (2 * A)) ^ 2 = A ^ 2 + B ^ 2 + (B ^ 2 / (2 * A)) ^ 2 := by
        field_simp [ne_of_gt hA]
        ring
      linarith
    have hdiv : (Real.sqrt (A ^ 2 + B ^ 2) - A) / cs ≤ (B ^ 2 / (2 * A)) / cs :=
      div_le_div_of_nonneg_right (by linarith) (le_of_lt hcs)
    simpa [sub_div, div_div, mul_comm, mul_left_comm, mul_assoc] using hdiv
  have hlo : B ^ 2 / ((2 * A + |B|) * cs) ≤ drainingVortexErgoregionWidth A B cs := by
    have hden_pos : 0 < (2 * A + |B|) * cs := by positivity
    rw [div_le_iff₀ hden_pos]
    have hsqrt : Real.sqrt (A ^ 2 + B ^ 2) ≤ A + |B| := by
      rw [Real.sqrt_le_iff]
      refine ⟨by positivity, ?_⟩
      have hAB : 0 ≤ A * |B| := mul_nonneg (le_of_lt hA) (abs_nonneg B)
      have hBsq : |B| ^ 2 = B ^ 2 := sq_abs B
      nlinarith
    have hsum_le :
        (drainingVortexErgosphereRadius A B cs + drainingVortexHorizonRadius A cs) * cs ^ 2 ≤
          (2 * A + |B|) * cs := by
      unfold drainingVortexErgosphereRadius drainingVortexHorizonRadius
      have hcs_ne : cs ≠ 0 := ne_of_gt hcs
      have h1 : (Real.sqrt (A ^ 2 + B ^ 2) / cs + A / cs) * cs ^ 2 =
          (Real.sqrt (A ^ 2 + B ^ 2) + A) * cs := by
        field_simp [hcs_ne]
      rw [h1]
      nlinarith
    have hprod :
        drainingVortexErgoregionWidth A B cs *
            ((drainingVortexErgosphereRadius A B cs + drainingVortexHorizonRadius A cs) * cs ^ 2) =
          B ^ 2 := by
      have h := congr_arg (fun x => x * cs ^ 2)
        (drainingVortexErgoregionWidth_mul_sum (A := A) (B := B) hcs)
      have hcs2_ne : cs ^ 2 ≠ 0 := pow_ne_zero 2 (ne_of_gt hcs)
      rw [div_mul_cancel₀ _ hcs2_ne] at h
      simpa [mul_assoc] using h
    have hw_nonneg : 0 ≤ drainingVortexErgoregionWidth A B cs :=
      drainingVortexErgoregionWidth_nonneg (le_of_lt hA) hcs
    calc
      B ^ 2 = drainingVortexErgoregionWidth A B cs *
          ((drainingVortexErgosphereRadius A B cs + drainingVortexHorizonRadius A cs) * cs ^ 2) :=
        hprod.symm
      _ ≤ drainingVortexErgoregionWidth A B cs * ((2 * A + |B|) * cs) :=
        mul_le_mul_of_nonneg_left hsum_le hw_nonneg
  refine ⟨?_, hquad⟩
  have hfrac : B ^ 2 / (3 * A * cs) ≤ B ^ 2 / ((2 * A + |B|) * cs) := by
    apply div_le_div_of_nonneg_left (sq_nonneg B) (by positivity)
    nlinarith
  linarith

/-- Hydrodynamic bridge linking regularized vortex kinetic energy to ergoregion area,
positivity for $R_{\mathrm{sys}} > \xi$, and doubly-quantized splitting instability
$E_{\mathrm{kin}}(2) = 4 E_{\mathrm{kin}}(1) > 2 E_{\mathrm{kin}}(1)$
(reused from `051-lean.lean`). -/
@[blueprint "thm:signals-sr-vortex-kinetic-energy-bridge"
  (title := "Vortex kinetic energy, ergoregion area bridge, and doubly-quantized instability")
  (statement := /-- Proves $E_{\mathrm{kin}} = \rho_0 c_s^2 A_{\mathrm{erg}} \ln(R_{\mathrm{sys}}/\xi)$,
    positivity for $R_{\mathrm{sys}} > \xi > 0, n \ne 0$, and $E_{\mathrm{kin}}(2) = 4 E_{\mathrm{kin}}(1)$. -/)]
theorem vortexKineticEnergy_ergoregion_and_doubly_quantized_identities
    (A ρ0 B hbar mass cs R_sys ξ : ℝ) (n : ℤ)
    (hρ : 0 < ρ0) (hhbar : 0 < hbar) (hm : 0 < mass) (hcs : 0 < cs)
    (hξ : 0 < ξ) (hR : ξ < R_sys) (hn : n ≠ 0) :
    vortexKineticEnergy ρ0 B R_sys ξ =
        ρ0 * cs ^ 2 * drainingVortexErgoregionArea A B cs * Real.log (R_sys / ξ) ∧
      0 < vortexKineticEnergy ρ0 (quantizedVortexCirculation n hbar mass) R_sys ξ ∧
      vortexKineticEnergy ρ0 (quantizedVortexCirculation 2 hbar mass) R_sys ξ =
        4 * vortexKineticEnergy ρ0 (quantizedVortexCirculation 1 hbar mass) R_sys ξ := by
  have hAreaEq : drainingVortexErgoregionArea A B cs = Real.pi * B ^ 2 / cs ^ 2 := by
    unfold drainingVortexErgoregionArea drainingVortexErgosphereRadius drainingVortexHorizonRadius
    rw [div_pow, div_pow, Real.sq_sqrt (by positivity)]
    field_simp [ne_of_gt hcs]
    ring
  have hBridge : vortexKineticEnergy ρ0 B R_sys ξ =
      ρ0 * cs ^ 2 * drainingVortexErgoregionArea A B cs * Real.log (R_sys / ξ) := by
    rw [hAreaEq]
    unfold vortexKineticEnergy
    field_simp [ne_of_gt hcs]
  have hPos : 0 < vortexKineticEnergy ρ0 (quantizedVortexCirculation n hbar mass) R_sys ξ := by
    unfold vortexKineticEnergy quantizedVortexCirculation
    have hlog : 0 < Real.log (R_sys / ξ) := Real.log_pos ((one_lt_div hξ).mpr hR)
    have hB_ne : (n : ℝ) * hbar / mass ≠ 0 :=
      div_ne_zero (mul_ne_zero (Int.cast_ne_zero.mpr hn) (ne_of_gt hhbar)) (ne_of_gt hm)
    have hB2 : 0 < ((n : ℝ) * hbar / mass) ^ 2 := sq_pos_of_ne_zero hB_ne
    have hpi : 0 < Real.pi := Real.pi_pos
    positivity
  have hDouble :
      vortexKineticEnergy ρ0 (quantizedVortexCirculation 2 hbar mass) R_sys ξ =
        4 * vortexKineticEnergy ρ0 (quantizedVortexCirculation 1 hbar mass) R_sys ξ := by
    unfold vortexKineticEnergy quantizedVortexCirculation
    push_cast
    ring
  exact ⟨hBridge, hPos, hDouble⟩

/-! ## Section 6: Defocusing Zakharov–Shabat Lax Pair & Periodic Ablowitz–Ladik Higher Monodromy Trace Invariants (Reused from `008-lean.lean`, `010-lean.lean`, `011-lean.lean`, `015-lean.lean`, `020-lean.lean`) -/

section IntegrableSolitonLax

open Complex Matrix

abbrev Mat2C := Matrix (Fin 2) (Fin 2) ℂ

/-- Pauli-X matrix $\sigma_1$. -/
@[blueprint "def:superradiance-zssigma1" (title := "superradiance: zsSigma1")]
def zsSigma1 : Mat2C := !![0, 1; 1, 0]

/-- Off-diagonal potential matrix $Q$ of the Hermitian defocusing Zakharov–Shabat Dirac operator
$L = i \sigma_3 \partial_x + Q$ for 1D BEC black-hole laser dark-soliton trains. -/
@[blueprint "def:superradiance-zspotential" (title := "superradiance: zsPotential")]
def zsPotential (s : ℝ) (q : ℂ) : Mat2C :=
  !![0, -I * (s : ℂ) * q; I * (s : ℂ) * star q, 0]

/-- Spatial Lax matrix $U(\lambda)$ for defocusing NLS ($s = \sqrt{g} = c_s$). -/
@[blueprint "def:superradiance-zsu" (title := "superradiance: zsU")]
def zsU (lam s q qb : ℂ) : Mat2C :=
  !![-I * lam, s * q; s * qb, I * lam]

/-- Temporal Lax matrix $V(\lambda)$ for defocusing NLS. -/
@[blueprint "def:superradiance-zsv" (title := "superradiance: zsV")]
def zsV (lam s q qb qx qbx : ℂ) : Mat2C :=
  !![-I * lam ^ 2 - I * s ^ 2 * q * qb / 2, s * lam * q + I * s * qx / 2;
      s * lam * qb - I * s * qbx / 2,       I * lam ^ 2 + I * s ^ 2 * q * qb / 2]

/-- Algebraic time derivative $\partial_t U$. -/
@[blueprint "def:superradiance-zsut" (title := "superradiance: zsUt")]
def zsUt (s qt qbt : ℂ) : Mat2C :=
  !![0, s * qt; s * qbt, 0]

/-- Algebraic spatial derivative $\partial_x V$. -/
@[blueprint "def:superradiance-zsvx" (title := "superradiance: zsVx")]
def zsVx (lam s q qb qx qbx qxx qbxx : ℂ) : Mat2C :=
  !![-I * s ^ 2 * (qx * qb + q * qbx) / 2, s * lam * qx + I * s * qxx / 2;
      s * lam * qbx - I * s * qbxx / 2,    I * s ^ 2 * (qx * qb + q * qbx) / 2]

/-- Zero-curvature residual $\partial_t U - \partial_x V + [U, V]$. -/
@[blueprint "def:superradiance-zszerocurvature" (title := "superradiance: zsZeroCurvature")]
def zsZeroCurvature (lam s q qb qx qbx qt qbt qxx qbxx : ℂ) : Mat2C :=
  zsUt s qt qbt - zsVx lam s q qb qx qbx qxx qbxx
    + (zsU lam s q qb * zsV lam s q qb qx qbx - zsV lam s q qb qx qbx * zsU lam s q qb)

/-- 1. Defocusing ZS potential $Q$ is strictly Hermitian (guarantees real dark-soliton eigenvalues). -/
theorem zsPotential_isHermitian (s : ℝ) (q : ℂ) :
    (zsPotential s q)ᴴ = zsPotential s q := by
  ext i j
  fin_cases i <;> fin_cases j <;>
    simp [zsPotential, Matrix.conjTranspose, Complex.conj_ofReal]

/-- 2. For real $\lambda, s$, $U$ obeys $\sigma_1 \bar{U} \sigma_1 = U$
(guarantees the real Boffetta–Osborne Wronskian used in Rust `zs_fast`). -/
theorem zsU_sigma1_conj_symm (lam s : ℝ) (q : ℂ) :
    zsSigma1 * (zsU (lam : ℂ) (s : ℂ) q (star q)).map star * zsSigma1
      = zsU (lam : ℂ) (s : ℂ) q (star q) := by
  ext i j
  fin_cases i <;> fin_cases j <;>
    simp [zsSigma1, zsU, Matrix.mul_apply, Matrix.vecMul, dotProduct,
      Fin.sum_univ_two, Complex.conj_ofReal]

/-- 3. Zero-curvature compatibility holds iff the defocusing NLS / 1D GPE and its conjugate hold. -/
@[blueprint "thm:signals-sr-zs-zero-curvature-iff-nls"
  (title := "Defocusing Zakharov-Shabat zero-curvature equivalence with 1D GPE")
  (statement := /-- For $s \ne 0$, $\partial_t U - \partial_x V + [U, V] = 0$ holds iff
    $i q_t + \frac{1}{2} q_{xx} - s^2 q^2 \bar{q} = 0$ and its conjugate hold. -/)]
theorem zs_zero_curvature_iff_nls
    (lam s q qb qx qbx qt qbt qxx qbxx : ℂ) (hs : s ≠ 0) :
    zsZeroCurvature lam s q qb qx qbx qt qbt qxx qbxx = 0 ↔
      (I * qt + qxx / 2 - s ^ 2 * q ^ 2 * qb = 0 ∧
       -I * qbt + qbxx / 2 - s ^ 2 * q * qb ^ 2 = 0) := by
  have hI2 : (I : ℂ) ^ 2 = -1 := Complex.I_sq
  constructor
  · intro hZ
    have h01 := congr_fun (congr_fun hZ 0) 1
    have h10 := congr_fun (congr_fun hZ 1) 0
    simp only [zsZeroCurvature, zsUt, zsVx, zsU, zsV, Matrix.sub_apply, Matrix.add_apply,
      Matrix.mul_apply, Matrix.zero_apply, Fin.sum_univ_two, Matrix.of_apply,
      Matrix.cons_val_zero, Matrix.cons_val_one] at h01 h10
    have h01' : s * (qt - I * qxx / 2 + I * s ^ 2 * q ^ 2 * qb) = 0 := by
      linear_combination h01 + s * lam * qx * hI2
    have h10' : s * (qbt + I * qbxx / 2 - I * s ^ 2 * q * qb ^ 2) = 0 := by
      linear_combination h10 + s * lam * qbx * hI2
    rcases mul_eq_zero.mp h01' with rfl | h1
    · exact absurd rfl hs
    rcases mul_eq_zero.mp h10' with rfl | h2
    · exact absurd rfl hs
    exact ⟨by linear_combination I * h1 + (qxx / 2 - s ^ 2 * q ^ 2 * qb) * hI2,
      by linear_combination -I * h2 + (qbxx / 2 - s ^ 2 * q * qb ^ 2) * hI2⟩
  · rintro ⟨h1, h2⟩
    ext i j
    fin_cases i <;> fin_cases j <;>
      simp [zsZeroCurvature, zsUt, zsVx, zsU, zsV]
    · ring
    · linear_combination -I * s * h1 + s * (qt - lam * qx) * hI2
    · linear_combination I * s * h2 + s * (qbt - lam * qbx) * hI2
    · ring

/-- 4. Local dark-soliton eigenvalue identity: for $\Phi = (1, -1)^T \operatorname{sech}(\gamma x)$,
$L \Phi = (-v_s)\Phi$. -/
theorem dark_soliton_eigenvalue_cancellation (v_s gamma th sech_val : ℂ) :
    let dphi1 := -gamma * th * sech_val
    let dphi2 :=  gamma * th * sech_val
    let sq    :=  I * v_s + gamma * th
    let sqb   := -I * v_s + gamma * th
    (I * dphi1 - I * sq * (-sech_val) = (-v_s) * sech_val) ∧
    (I * sqb * sech_val - I * dphi2 = (-v_s) * (-sech_val)) := by
  dsimp only
  have hI2 : (I : ℂ) ^ 2 = -1 := Complex.I_sq
  constructor <;> (ring_nf; simp [hI2])

/-- Spatial discrete Ablowitz–Ladik Lax matrix $L_n(z)$. -/
@[blueprint "def:superradiance-all" (title := "superradiance: alL")]
def alL (z qn rn : ℂ) : Mat2C :=
  !![z, qn; rn, z⁻¹]

/-- Temporal discrete Ablowitz–Ladik Lax matrix $M_n(z)$. -/
@[blueprint "def:superradiance-alm" (title := "superradiance: alM")]
def alM (z qm qn rm rn : ℂ) : Mat2C :=
  !![I * (z ^ 2 - 1 - qn * rm),      I * (z * qn - z⁻¹ * qm);
     I * (z * rm - z⁻¹ * rn),        I * (-(z⁻¹) ^ 2 + 1 + qm * rn)]

/-- Algebraic time derivative $\partial_t L_n$. -/
@[blueprint "def:superradiance-allt" (title := "superradiance: alLt")]
def alLt (qnt rnt : ℂ) : Mat2C :=
  !![0, qnt; rnt, 0]

/-- Discrete zero-curvature residual $\partial_t L_n + L_n M_n - M_{n+1} L_n$. -/
@[blueprint "def:superradiance-alzerocurvature" (title := "superradiance: alZeroCurvature")]
def alZeroCurvature (z qm qn qp rm rn rp qnt rnt : ℂ) : Mat2C :=
  alLt qnt rnt + alL z qn rn * alM z qm qn rm rn - alM z qn qp rn rp * alL z qn rn

/-- Determinant of $L_n(z)$ is $z$-independent and equals $1 - q_n r_n$. -/
theorem alL_det (z qn rn : ℂ) (hz : z ≠ 0) :
    (alL z qn rn).det = 1 - qn * rn := by
  simp [alL, Matrix.det_fin_two]
  field_simp [hz]

/-- Discrete zero-curvature holds iff the coupled Ablowitz–Ladik lattice equations hold
(reused from `011-lean.lean`). -/
theorem al_zero_curvature_iff
    (z qm qn qp rm rn rp qnt rnt : ℂ) (hz : z ≠ 0) :
    alZeroCurvature z qm qn qp rm rn rp qnt rnt = 0 ↔
      (I * qnt + (qp - 2 * qn + qm) - qn * rn * (qp + qm) = 0 ∧
       -I * rnt + (rp - 2 * rn + rm) - qn * rn * (rp + rm) = 0) := by
  have hI2 : (I : ℂ) ^ 2 = -1 := Complex.I_sq
  constructor
  · intro hZ
    have h01 := congr_fun (congr_fun hZ 0) 1
    have h10 := congr_fun (congr_fun hZ 1) 0
    simp only [alZeroCurvature, alLt, alL, alM, Matrix.sub_apply, Matrix.add_apply,
      Matrix.mul_apply, Matrix.zero_apply, Fin.sum_univ_two, Matrix.of_apply,
      Matrix.cons_val_zero, Matrix.cons_val_one] at h01 h10
    have h01_clear : z ^ 2 * (qnt - I * (qp - 2 * qn + qm) + I * qn * rn * (qp + qm)) = 0 := by
      have h := congr_arg (fun w => z ^ 2 * w) h01
      simp only [mul_zero] at h
      field_simp [hz] at h
      linear_combination h
    have h10_clear : z ^ 2 * (rnt + I * (rp - 2 * rn + rm) - I * qn * rn * (rp + rm)) = 0 := by
      have h := congr_arg (fun w => z ^ 2 * w) h10
      simp only [mul_zero] at h
      field_simp [hz] at h
      linear_combination h
    have hz2 : z ^ 2 ≠ 0 := pow_ne_zero 2 hz
    have hq0 : qnt - I * (qp - 2 * qn + qm) + I * qn * rn * (qp + qm) = 0 :=
      (mul_eq_zero.mp h01_clear).resolve_left hz2
    have hr0 : rnt + I * (rp - 2 * rn + rm) - I * qn * rn * (rp + rm) = 0 :=
      (mul_eq_zero.mp h10_clear).resolve_left hz2
    exact ⟨by linear_combination I * hq0 + ((qp - 2 * qn + qm) - qn * rn * (qp + qm)) * hI2,
      by linear_combination -I * hr0 + ((rp - 2 * rn + rm) - qn * rn * (rp + rm)) * hI2⟩
  · rintro ⟨hq, hr⟩
    ext i j
    fin_cases i <;> fin_cases j <;>
      simp [alZeroCurvature, alLt, alL, alM] <;>
      field_simp [hz]
    · ring
    · linear_combination -I * z ^ 2 * hq + z ^ 2 * qnt * hI2
    · linear_combination I * z ^ 2 * hr + z ^ 2 * rnt * hI2
    · ring

/-- Monodromy matrix $T_n = L_{n-1} \cdots L_0$. -/
@[blueprint "def:superradiance-almonodromy" (title := "superradiance: alMonodromy")]
def alMonodromy (L : ℕ → Mat2C) : ℕ → Mat2C
  | 0 => 1
  | n + 1 => L n * alMonodromy L n

/-- Algebraic time derivative $\partial_t T_n$ by the Leibniz product rule. -/
@[blueprint "def:superradiance-almonodromyderiv" (title := "superradiance: alMonodromyDeriv")]
def alMonodromyDeriv (L dL : ℕ → Mat2C) : ℕ → Mat2C
  | 0 => 0
  | n + 1 => dL n * alMonodromy L n + L n * alMonodromyDeriv L dL n

/-- Telescoping identity: discrete zero-curvature implies $\partial_t T_n = M_n T_n - T_n M_0$. -/
theorem alMonodromyDeriv_eq_comm
    (L dL M : ℕ → Mat2C)
    (hZC : ∀ k, dL k + L k * M k - M (k + 1) * L k = 0) :
    ∀ n, alMonodromyDeriv L dL n = M n * alMonodromy L n - alMonodromy L n * M 0
  | 0 => by
      simp [alMonodromy, alMonodromyDeriv]
  | n + 1 => by
      have ih := alMonodromyDeriv_eq_comm L dL M hZC n
      have hdL : dL n = M (n + 1) * L n - L n * M n := by
        have h := hZC n
        exact eq_sub_of_add_eq (sub_eq_zero.mp h)
      simp only [alMonodromy, alMonodromyDeriv, ih, hdL, sub_mul, mul_sub, Matrix.mul_assoc]
      abel

/-- Algebraic time derivative $\partial_t(T^k)$ by the Leibniz product rule. -/
@[blueprint "def:superradiance-alpowderiv" (title := "superradiance: alPowDeriv")]
def alPowDeriv (T dT : Mat2C) : ℕ → Mat2C
  | 0 => 0
  | k + 1 => dT * T ^ k + T * alPowDeriv T dT k

/-- Lax commutator preservation: $\partial_t T = [M_0, T] \implies \partial_t(T^k) = [M_0, T^k]$. -/
theorem alPowDeriv_eq_comm
    (T dT M0 : Mat2C) (hLax : dT = M0 * T - T * M0) :
    ∀ k, alPowDeriv T dT k = M0 * T ^ k - T ^ k * M0
  | 0 => by
      simp [alPowDeriv]
  | k + 1 => by
      have ih := alPowDeriv_eq_comm T dT M0 hLax k
      rw [alPowDeriv, ih, hLax, pow_succ']
      simp only [sub_mul, mul_sub, Matrix.mul_assoc]
      abel

/-- Periodic Ablowitz–Ladik monodromy power-trace conservation $\partial_t \operatorname{tr}(T_N^k) = 0$
for every $k \in \mathbb{N}$ (reused from `015-lean.lean` & `020-lean.lean`). -/
@[blueprint "thm:signals-sr-al-periodic-pow-trace-conserved"
  (title := "Periodic Ablowitz-Ladik conservation of all monodromy power traces tr(T_N^k)")
  (statement := /-- For an $N$-periodic Ablowitz--Ladik lattice satisfying discrete zero curvature,
    $\partial_t \operatorname{tr}(T_N^k) = 0$ for every $k \in \mathbb{N}$. -/)]
theorem al_periodic_pow_trace_conserved
    (z : ℂ) (N k : ℕ) (q r qt rt : ℕ → ℂ)
    (hZC : ∀ j, alZeroCurvature z (q j) (q (j + 1)) (q (j + 2))
                  (r j) (r (j + 1)) (r (j + 2)) (qt (j + 1)) (rt (j + 1)) = 0)
    (hqPer : ∀ j, q (j + N) = q j)
    (hrPer : ∀ j, r (j + N) = r j) :
    Matrix.trace
      (alPowDeriv
        (alMonodromy (fun j => alL z (q (j + 1)) (r (j + 1))) N)
        (alMonodromyDeriv
          (fun j => alL z (q (j + 1)) (r (j + 1)))
          (fun j => alLt (qt (j + 1)) (rt (j + 1)))
          N)
        k) = 0 := by
  let L  : ℕ → Mat2C := fun j => alL z (q (j + 1)) (r (j + 1))
  let dL : ℕ → Mat2C := fun j => alLt (qt (j + 1)) (rt (j + 1))
  let M  : ℕ → Mat2C := fun j => alM z (q j) (q (j + 1)) (r j) (r (j + 1))
  have hZC' : ∀ j, dL j + L j * M j - M (j + 1) * L j = 0 := by
    intro j; simpa [L, dL, M, alZeroCurvature] using hZC j
  have hPer : M N = M 0 := by
    have hq0 : q N = q 0 := by simpa using hqPer 0
    have hq1 : q (N + 1) = q 1 := by simpa [Nat.add_comm] using hqPer 1
    have hr0 : r N = r 0 := by simpa using hrPer 0
    have hr1 : r (N + 1) = r 1 := by simpa [Nat.add_comm] using hrPer 1
    simp [M, hq0, hq1, hr0, hr1]
  have hLax : alMonodromyDeriv L dL N = M 0 * alMonodromy L N - alMonodromy L N * M 0 := by
    rw [alMonodromyDeriv_eq_comm L dL M hZC' N, hPer]
  rw [alPowDeriv_eq_comm _ _ _ hLax k, Matrix.trace_sub, Matrix.trace_mul_comm, sub_self]

end IntegrableSolitonLax

/-! ## Section 7: Gimbal-Lock-Free Grassmannian $\mathbb{CP}^1 = \mathrm{Gr}_{\mathbb{C}}(1, 2)$ & ENZ Maxwell–Bloch Solitons -/

/-- Real Bloch-vector $u = 2\operatorname{Re}(c_e \bar{c}_g)$ projected from a $\mathbb{CP}^1$ two-spinor. -/
@[blueprint "def:superradiance-cp1blochu" (title := "superradiance: cp1BlochU")]
def cp1BlochU (ce cg : ℂ) : ℝ :=
  2 * (ce * star cg).re

/-- Real Bloch-vector $v = 2\operatorname{Im}(c_e \bar{c}_g)$ projected from a $\mathbb{CP}^1$ two-spinor. -/
@[blueprint "def:superradiance-cp1blochv" (title := "superradiance: cp1BlochV")]
def cp1BlochV (ce cg : ℂ) : ℝ :=
  2 * (ce * star cg).im

/-- Real Bloch-vector population inversion $w = |c_e|^2 - |c_g|^2$ projected from a $\mathbb{CP}^1$ two-spinor. -/
@[blueprint "def:superradiance-cp1blochw" (title := "superradiance: cp1BlochW")]
def cp1BlochW (ce cg : ℂ) : ℝ :=
  Complex.normSq ce - Complex.normSq cg

/-- Fubini–Study Kähler metric $g^{\mathrm{FS}}_{\theta\theta} = 1/4$ on $\mathbb{CP}^1 = \mathrm{Gr}_{\mathbb{C}}(1,2)$
for $|\psi(\theta)\rangle = (\cos(\theta/2), \sin(\theta/2))^T$. -/
@[blueprint "def:superradiance-cp1fubinistudymetric" (title := "superradiance: cp1FubiniStudyMetric")]
def cp1FubiniStudyMetric : ℝ := 1 / 4

/-- Quantum Fisher Information Metric $F_{\theta\theta} = 4 g^{\mathrm{FS}}_{\theta\theta} = 1$ on $\mathbb{CP}^1$. -/
@[blueprint "def:superradiance-cp1qfimmetric" (title := "superradiance: cp1QfimMetric")]
def cp1QfimMetric : ℝ := 4 * cp1FubiniStudyMetric

/-- ENZ longitudinal-$E_z$ Rabi coupling enhancement factor $\sqrt{\Gamma_{\mathrm{ENZ,reg}}}$. -/
@[blueprint "def:signals-sr-maxwell-bloch-enz-rabi-factor"
  (title := "Loss-regularized ENZ longitudinal-E_z Rabi coupling enhancement factor")
  (statement := /-- Define $\operatorname{maxwellBlochEnzRabiFactor}(\varepsilon_{\mathrm{air}}, \varepsilon_r, \varepsilon_i) =
    \sqrt{\operatorname{regularizedEnzEnhancement}(\varepsilon_{\mathrm{air}}, \varepsilon_r, \varepsilon_i)}$. -/)]
def maxwellBlochEnzRabiFactor (eps_air eps_r eps_i : ℝ) : ℝ :=
  Real.sqrt (Signals.regularizedEnzEnhancement eps_air eps_r eps_i)

/-- **Master Theorem 7 — Gimbal-Lock-Free Grassmannian $\mathbb{CP}^1$ & ENZ Maxwell–Bloch Identities**:
Proves simultaneously:
1. Exact $\mathbb{CP}^1$ Hopf-fibration Bloch-norm identity
   $u^2 + v^2 + w^2 = (|c_e|^2 + |c_g|^2)^2$ (so unit spinors stay strictly on $S^2$ with zero Euler gimbal lock);
2. Exact midpoint Bloch-rotation length conservation $(v\cos\delta + w\sin\delta)^2 + (w\cos\delta - v\sin\delta)^2 = v^2 + w^2$;
3. Exact Bloch/Poincaré QFIM identity $F_{\theta\theta} = 4 g^{\mathrm{FS}}_{\theta\theta} = 1$;
4. Exact $10\times$ loss-regularized ENZ longitudinal-$E_z$ Rabi coupling boost at $\varepsilon_{\mathrm{air}} = 1, \varepsilon_r = 0, \varepsilon_i = 0.1$;
5. Exact nonlinear Dicke–Tavis–Cummings excitation conservation: when $\dot{\alpha} = g J_-$ and $\dot{J}_z = -2 g \alpha J_-$,
   $\frac{d}{dt}(\alpha^2 + J_z) = 2\alpha\dot{\alpha} + \dot{J}_z = 0$ and $\frac{d}{dt}(J_-^2 + J_z^2) = 0$. -/
@[blueprint "thm:signals-sr-grassmannian-cp1-maxwell-bloch-enz"
  (title := "Gimbal-lock-free Grassmannian CP^1 Maxwell-Bloch, ENZ Rabi boost, and nonlinear Dicke conservation theorem")
  (statement := /-- Certifies $u^2 + v^2 + w^2 = (|c_e|^2 + |c_g|^2)^2$, exact Bloch rotation norm invariance,
    $F_{\theta\theta} = 4 g^{\mathrm{FS}}_{\theta\theta} = 1$, $10\times$ ENZ longitudinal-$E_z$ Rabi enhancement
    at $\varepsilon_i = 0.1$, and exact nonlinear Dicke--Tavis--Cummings excitation and Bloch-length conservation. -/)]
theorem grassmannian_cp1_maxwell_bloch_and_enz_identities
    (ce cg : ℂ) (v w δ α g Jm Jz : ℝ) :
    (cp1BlochU ce cg) ^ 2 + (cp1BlochV ce cg) ^ 2 + (cp1BlochW ce cg) ^ 2 =
        (Complex.normSq ce + Complex.normSq cg) ^ 2 ∧
      (Complex.normSq ce + Complex.normSq cg = 1 →
        (cp1BlochU ce cg) ^ 2 + (cp1BlochV ce cg) ^ 2 + (cp1BlochW ce cg) ^ 2 = 1) ∧
      (v * Real.cos δ + w * Real.sin δ) ^ 2 + (w * Real.cos δ - v * Real.sin δ) ^ 2 =
        v ^ 2 + w ^ 2 ∧
      cp1QfimMetric = 4 * cp1FubiniStudyMetric ∧
      cp1QfimMetric = 1 ∧
      maxwellBlochEnzRabiFactor 1 0 (1 / 10) = 10 ∧
      2 * α * (g * Jm) + (-2 * g * α * Jm) = 0 ∧
      2 * Jm * (2 * g * α * Jz) + 2 * Jz * (-2 * g * α * Jm) = 0 := by
  have hHopf :
      (cp1BlochU ce cg) ^ 2 + (cp1BlochV ce cg) ^ 2 + (cp1BlochW ce cg) ^ 2 =
        (Complex.normSq ce + Complex.normSq cg) ^ 2 := by
    unfold cp1BlochU cp1BlochV cp1BlochW
    simp [Complex.normSq_apply]
    ring
  have hRot :
      (v * Real.cos δ + w * Real.sin δ) ^ 2 + (w * Real.cos δ - v * Real.sin δ) ^ 2 =
        v ^ 2 + w ^ 2 := by
    have hsc : Real.sin δ ^ 2 + Real.cos δ ^ 2 = 1 := Real.sin_sq_add_cos_sq δ
    nlinarith [sq_nonneg v, sq_nonneg w]
  have hEnz10 : maxwellBlochEnzRabiFactor 1 0 (1 / 10) = 10 := by
    unfold maxwellBlochEnzRabiFactor Signals.regularizedEnzEnhancement
    rw [show (1 : ℝ) ^ 2 / ((0 : ℝ) ^ 2 + (1 / 10 : ℝ) ^ 2) = 10 ^ 2 by norm_num]
    exact Real.sqrt_sq (by norm_num)
  refine ⟨hHopf, ?_, hRot, rfl, ?_, hEnz10, by ring, by ring⟩
  · intro hunit
    rw [hHopf, hunit]; norm_num
  · unfold cp1QfimMetric cp1FubiniStudyMetric; norm_num

/-! ## Section 8: Second-Harmonic (`SHG-OPA`) Squeezed Superradiance/Superabsorption, Iodine Quantum-Electrochemical Battery, Upgraded `LHAT-v2`, & `Lignolux Super-HPBH` Heat Pump / Battery / Heater -/

/-- Phase-sensitive $\chi^{(2)}$ OPA squeezed collective light–matter coupling
$g_{\mathrm{eff}}(g, r_{\mathrm{sq}}) = g \cosh(r_{\mathrm{sq}})$ (Qin et al. 2018; Dean et al. 2025). -/
@[blueprint "def:signals-sr-shg-opa-squeezed-coupling"
  (title := "Phase-sensitive chi^(2) OPA squeezed light-matter coupling g cosh(r_sq)")
  (statement := /-- Define $\operatorname{shgOpaSqueezedCoupling}(g, r_{\mathrm{sq}}) = g \cosh(r_{\mathrm{sq}})$. -/)]
def shgOpaSqueezedCoupling (g r_sq : ℝ) : ℝ :=
  g * Real.cosh r_sq

/-- Squeezed time-reversed superabsorption finite complete-absorption time
$t_0(r_{\mathrm{sq}}) = \frac{\sqrt{n_0}}{\rho_{eg} N g \cosh(r_{\mathrm{sq}})}$. -/
@[blueprint "def:superradiance-squeezedsuperabsorptioncompletetime" (title := "superradiance: squeezedSuperabsorptionCompleteTime")]
def squeezedSuperabsorptionCompleteTime (n0 rho_eg N g r_sq : ℝ) : ℝ :=
  superabsorptionCompleteTime n0 rho_eg N (shgOpaSqueezedCoupling g r_sq)

/-- Volumetric holographic Bragg diffraction efficiency $\eta_{\mathrm{diff}}(M_\#, M_{\mathrm{depth}}) = (M_\# / M_{\mathrm{depth}})^2$. -/
@[blueprint "def:superradiance-lhatbraggdiffractionefficiency" (title := "superradiance: lhatBraggDiffractionEfficiency")]
def lhatBraggDiffractionEfficiency (m_num m_depth : ℝ) : ℝ :=
  (m_num / m_depth) ^ 2

/-- Phase-sensitive $\chi^{(2)}$ OPA pre-amplified `LHAT-v2` readout signal
$S_{\mathrm{out}} = G_+(r_{\mathrm{sq}})\,\eta_{\mathrm{diff}}(M_\#, M_{\mathrm{depth}})\,S_{\mathrm{in}}$,
where $G_+(r_{\mathrm{sq}}) = \exp(2 r_{\mathrm{sq}})$ (`Signals.Scattering.opaAmplifiedQuadratureGain`). -/
@[blueprint "def:superradiance-lhatshgopacompensatedreadoutsignal" (title := "superradiance: lhatShgOpaCompensatedReadoutSignal")]
def lhatShgOpaCompensatedReadoutSignal (r_sq m_num m_depth s_in : ℝ) : ℝ :=
  Signals.Scattering.opaAmplifiedQuadratureGain r_sq *
    lhatBraggDiffractionEfficiency m_num m_depth * s_in

/-- Cooperative superradiant external radiative quantum efficiency
$\eta_{\mathrm{ext}}(N_{\mathrm{coh}}, \Gamma_r, \Gamma_{\mathrm{nr}}) = \frac{N_{\mathrm{coh}} \Gamma_r}{N_{\mathrm{coh}} \Gamma_r + \Gamma_{\mathrm{nr}}}$
for anti-Stokes optical refrigeration / solid-state optical heat pumping. -/
@[blueprint "def:signals-sr-superradiant-quantum-efficiency"
  (title := "Superradiantly accelerated external radiative quantum efficiency")
  (statement := /-- Define $\operatorname{superradiantRadiativeQuantumEfficiency}(N_{\mathrm{coh}}, \Gamma_r, \Gamma_{\mathrm{nr}}) =
    N_{\mathrm{coh}}\Gamma_r / (N_{\mathrm{coh}}\Gamma_r + \Gamma_{\mathrm{nr}})$. -/)]
def superradiantRadiativeQuantumEfficiency (n_coh gamma_r gamma_nr : ℝ) : ℝ :=
  (n_coh * gamma_r) / (n_coh * gamma_r + gamma_nr)

/-- Anti-Stokes optical cooling coefficient of performance (Epstein et al. 1995; Sheik-Bahae & Epstein 2007):
$\mathrm{COP}_{\mathrm{opt,cool}}(\eta_{\mathrm{ext}}, \omega_p, \omega_f) = \frac{\eta_{\mathrm{ext}} \omega_f - \omega_p}{\omega_p}$. -/
@[blueprint "def:superradiance-antistokesopticalcoolingcop" (title := "superradiance: antiStokesOpticalCoolingCop")]
def antiStokesOpticalCoolingCop (eta_ext omega_p omega_f : ℝ) : ℝ :=
  (eta_ext * omega_f - omega_p) / omega_p

/-- Reversible Carnot cooling coefficient of performance $\mathrm{COP}_{\mathrm{Carnot,cool}} = \frac{T_C}{T_H - T_C}$. -/
@[blueprint "def:superradiance-carnotcoolingcop" (title := "superradiance: carnotCoolingCop")]
def carnotCoolingCop (T_c T_h : ℝ) : ℝ :=
  T_c / (T_h - T_c)

/-- Reversible Carnot heating coefficient of performance $\mathrm{COP}_{\mathrm{Carnot,HP}} = \frac{T_H}{T_H - T_C}$. -/
@[blueprint "def:superradiance-carnotheatingcop" (title := "superradiance: carnotHeatingCop")]
def carnotHeatingCop (T_c T_h : ℝ) : ℝ :=
  T_h / (T_h - T_c)

/-- Practical second-law-derated heating COP $\mathrm{COP}_{\mathrm{HP}} = \eta_{\mathrm{II}} \frac{T_H}{T_H - T_C}$. -/
@[blueprint "def:superradiance-practicalheatpumpcop" (title := "superradiance: practicalHeatPumpCop")]
def practicalHeatPumpCop (eta_II T_c T_h : ℝ) : ℝ :=
  eta_II * carnotHeatingCop T_c T_h

/-- Shelved chemical charging power in the superabsorptive iodine `Omni-Carbon` battery:
$P_{\mathrm{shelved}} = \eta_{\mathrm{CT}} P_{\mathrm{SA}}$. -/
@[blueprint "def:superradiance-iodinephotochargeshelvedpower" (title := "superradiance: iodinePhotoChargeShelvedPower")]
def iodinePhotoChargeShelvedPower (eta_ct p_sa : ℝ) : ℝ :=
  eta_ct * p_sa

/-- **Master Theorem 8 — Second-Harmonic Resonant Optical Amplification (`SHG-OPA`), Iodine
Superabsorptive–Superradiant Battery, Upgraded `LHAT-v2`, & `Lignolux Super-HPBH` Thermodynamics**:
Proves simultaneously:
1. Nonzero $\chi^{(2)}$ OPA squeezing ($r_{\mathrm{sq}} > 0$) strictly increases collective coupling
   $g < g\cosh(r_{\mathrm{sq}})$ and strictly shortens Yang superabsorption complete-capture time
   $t_0(r_{\mathrm{sq}}) < t_0$;
2. Doubling `LHAT` Bragg depth layers ($M \mapsto 2M$) cuts raw diffraction efficiency by $1/4$,
   while degenerate $\chi^{(2)}$ OPA gain $G_+(r_{\mathrm{sq}}) = 4$ (at $r_{\mathrm{sq}} = \frac{1}{2}\ln 4$)
   restores the exact readout signal amplitude without the $3\text{ dB}$ EDFA noise penalty;
3. Iodine optical-to-chemical dark-state shelving obeys passive yield conservation
   $P_{\mathrm{shelved}} \le P_{\mathrm{SA}}$ for $\eta_{\mathrm{CT}} \in (0, 1]$;
4. Cooperative superradiance ($N_{\mathrm{coh}} > 1$) strictly increases radiative external quantum
   efficiency $\eta_{\mathrm{ext}}(1) < \eta_{\mathrm{ext}}(N_{\mathrm{coh}}) < 1$;
5. Exact Epstein / Sheik-Bahae anti-Stokes cooling threshold:
   $\mathrm{COP}_{\mathrm{opt,cool}} > 0 \iff \omega_p < \eta_{\mathrm{ext}} \omega_f$;
6. Exact Carnot heating–cooling duality $\mathrm{COP}_{\mathrm{Carnot,HP}} = 1 + \mathrm{COP}_{\mathrm{Carnot,cool}} > 1$;
7. Practical second-law heat-pump COP stays strictly below Carnot ($\eta_{\mathrm{II}} < 1 \implies \mathrm{COP}_{\mathrm{HP}} < \mathrm{COP}_{\mathrm{Carnot,HP}}$),
   with exact $0^\circ\text{C} \to 60^\circ\text{C}$ ($273\text{ K} \to 333\text{ K}$, $\eta_{\mathrm{II}} = 0.55$)
   check figures $\mathrm{COP}_{\mathrm{Carnot,HP}} = 111/20 = 5.55$ and $\mathrm{COP}_{\mathrm{HP}} = 1221/400 = 3.0525 > 3$;
8. Cogeneration First-Law bound: recovered waste heat plus heat-pump extraction cannot exceed
   $Q_C + P_{\mathrm{drive}} + P_{\mathrm{loss}}$ when recovery efficiency $\eta_{\mathrm{rec}} \le 1$. -/
@[blueprint "thm:signals-sr-shg-opa-iodine-lhat-heatpump"
  (title := "SHG-OPA squeezed superabsorption, LHAT-v2 Bragg recovery, iodine battery shelving, and Super-HPBH Carnot thermodynamics theorem")
  (statement := /-- Certifies squeezed coupling boost $g < g\cosh r_{\mathrm{sq}}$, faster superabsorption
    $t_0(r_{\mathrm{sq}}) < t_0$, exact $4\times$ $\chi^{(2)}$ OPA recovery of $2\times$-depth LHAT Bragg
    diffraction, passive iodine shelving yield, superradiant $\eta_{\mathrm{ext}}$ boost above the
    anti-Stokes cooling threshold, exact Carnot duality $\mathrm{COP}_{\mathrm{HP}} = 1 + \mathrm{COP}_{\mathrm{cool}}$,
    practical $\mathrm{COP}_{\mathrm{HP}}(0.55, 273, 333) = 1221/400 < 111/20$, and First-Law cogeneration. -/)]
theorem shg_opa_iodine_lhat_and_superradiant_heatpump_battery_heater_identities
    (n0 rho_eg N g r_sq m_num m_depth s_in eta_ct p_sa n_coh gamma_r gamma_nr
      eta_ext omega_p omega_f T_c T_h eta_II q_c p_drive p_loss eta_rec : ℝ)
    (hn0 : 0 < n0) (hrho : 0 < rho_eg) (hN : 0 < N) (hg : 0 < g) (hr : 0 < r_sq)
    (hm_depth : m_depth ≠ 0)
    (hct_le : eta_ct ≤ 1) (hp_sa : 0 ≤ p_sa)
    (hncoh : 1 < n_coh) (hgr : 0 < gamma_r) (hgnr : 0 < gamma_nr)
    (hwp : 0 < omega_p)
    (hTc : 0 < T_c) (hTh : T_c < T_h)
    (hetaII_pos : 0 < eta_II) (hetaII_lt : eta_II < 1)
    (hp_loss : 0 ≤ p_loss) (heta_rec : eta_rec ≤ 1) :
    g < shgOpaSqueezedCoupling g r_sq ∧
      squeezedSuperabsorptionCompleteTime n0 rho_eg N g r_sq <
        superabsorptionCompleteTime n0 rho_eg N g ∧
      lhatBraggDiffractionEfficiency m_num (2 * m_depth) =
        (1 / 4) * lhatBraggDiffractionEfficiency m_num m_depth ∧
      lhatShgOpaCompensatedReadoutSignal (Real.log 4 / 2) m_num (2 * m_depth) s_in =
        lhatBraggDiffractionEfficiency m_num m_depth * s_in ∧
      iodinePhotoChargeShelvedPower eta_ct p_sa ≤ p_sa ∧
      superradiantRadiativeQuantumEfficiency 1 gamma_r gamma_nr <
        superradiantRadiativeQuantumEfficiency n_coh gamma_r gamma_nr ∧
      superradiantRadiativeQuantumEfficiency n_coh gamma_r gamma_nr < 1 ∧
      (0 < antiStokesOpticalCoolingCop eta_ext omega_p omega_f ↔ omega_p < eta_ext * omega_f) ∧
      carnotHeatingCop T_c T_h = 1 + carnotCoolingCop T_c T_h ∧
      1 < carnotHeatingCop T_c T_h ∧
      practicalHeatPumpCop eta_II T_c T_h < carnotHeatingCop T_c T_h ∧
      carnotHeatingCop 273 333 = 111 / 20 ∧
      practicalHeatPumpCop (11 / 20) 273 333 = 1221 / 400 ∧
      q_c + p_drive + eta_rec * p_loss ≤ q_c + p_drive + p_loss := by
  have hcosh_gt1 : 1 < Real.cosh r_sq := by
    rw [Real.cosh_eq]
    have hexp_gt1 : 1 < Real.exp r_sq := Real.one_lt_exp_iff.mpr hr
    have hexp_pos : 0 < Real.exp r_sq := Real.exp_pos r_sq
    have hinv : Real.exp (-r_sq) = (Real.exp r_sq)⁻¹ := Real.exp_neg r_sq
    rw [hinv]
    have hmul : Real.exp r_sq * (Real.exp r_sq)⁻¹ = 1 := mul_inv_cancel₀ (ne_of_gt hexp_pos)
    have hsq : 0 < (Real.exp r_sq - 1) ^ 2 := sq_pos_of_ne_zero (by linarith)
    nlinarith
  have hg_lt : g < shgOpaSqueezedCoupling g r_sq := by
    unfold shgOpaSqueezedCoupling
    nlinarith
  have ht0_lt :
      squeezedSuperabsorptionCompleteTime n0 rho_eg N g r_sq <
        superabsorptionCompleteTime n0 rho_eg N g := by
    unfold squeezedSuperabsorptionCompleteTime superabsorptionCompleteTime
    have hsn0 : 0 < Real.sqrt n0 := Real.sqrt_pos.mpr hn0
    have hd1 : 0 < rho_eg * N * g := by positivity
    have hd2 : rho_eg * N * g < rho_eg * N * shgOpaSqueezedCoupling g r_sq := by
      have hprod : 0 < rho_eg * N := by positivity
      nlinarith
    exact div_lt_div_of_pos_left hsn0 hd1 hd2
  have hBraggQuarter :
      lhatBraggDiffractionEfficiency m_num (2 * m_depth) =
        (1 / 4) * lhatBraggDiffractionEfficiency m_num m_depth := by
    unfold lhatBraggDiffractionEfficiency
    field_simp [hm_depth]
    ring
  have hLhatRecover :
      lhatShgOpaCompensatedReadoutSignal (Real.log 4 / 2) m_num (2 * m_depth) s_in =
        lhatBraggDiffractionEfficiency m_num m_depth * s_in := by
    unfold lhatShgOpaCompensatedReadoutSignal Signals.Scattering.opaAmplifiedQuadratureGain
    rw [show 2 * (Real.log 4 / 2) = Real.log 4 by ring, Real.exp_log (by norm_num), hBraggQuarter]
    ring
  have hEtaMono :
      superradiantRadiativeQuantumEfficiency 1 gamma_r gamma_nr <
        superradiantRadiativeQuantumEfficiency n_coh gamma_r gamma_nr := by
    unfold superradiantRadiativeQuantumEfficiency
    have hd1 : 0 < 1 * gamma_r + gamma_nr := by linarith
    have hd2 : 0 < n_coh * gamma_r + gamma_nr := by nlinarith
    rw [div_lt_div_iff₀ hd1 hd2]
    have hdiff_pos : 0 < (n_coh - 1) * gamma_r * gamma_nr := by
      have hnm1 : 0 < n_coh - 1 := by linarith
      positivity
    nlinarith
  have hEtaLt1 : superradiantRadiativeQuantumEfficiency n_coh gamma_r gamma_nr < 1 := by
    unfold superradiantRadiativeQuantumEfficiency
    have hd2 : 0 < n_coh * gamma_r + gamma_nr := by nlinarith
    rw [div_lt_one hd2]
    linarith
  have hCoolIff :
      0 < antiStokesOpticalCoolingCop eta_ext omega_p omega_f ↔ omega_p < eta_ext * omega_f := by
    unfold antiStokesOpticalCoolingCop
    rw [div_pos_iff_of_pos_right hwp]
    constructor <;> intro h <;> linarith
  have hCarnotDual : carnotHeatingCop T_c T_h = 1 + carnotCoolingCop T_c T_h := by
    unfold carnotHeatingCop carnotCoolingCop
    have hdiff : T_h - T_c ≠ 0 := ne_of_gt (by linarith)
    field_simp [hdiff]
    ring
  have hCarnotGt1 : 1 < carnotHeatingCop T_c T_h := by
    unfold carnotHeatingCop
    have hdiff : 0 < T_h - T_c := by linarith
    rw [one_lt_div hdiff]
    linarith
  have hPracLt : practicalHeatPumpCop eta_II T_c T_h < carnotHeatingCop T_c T_h := by
    unfold practicalHeatPumpCop
    have hc_pos : 0 < carnotHeatingCop T_c T_h := by linarith
    nlinarith
  refine ⟨hg_lt, ht0_lt, hBraggQuarter, hLhatRecover, ?_, hEtaMono, hEtaLt1, hCoolIff,
    hCarnotDual, hCarnotGt1, hPracLt, ?_, ?_, ?_⟩
  · unfold iodinePhotoChargeShelvedPower; nlinarith
  · unfold carnotHeatingCop; norm_num
  · unfold practicalHeatPumpCop carnotHeatingCop; norm_num
  · nlinarith

end

end Signals.Superradiance
