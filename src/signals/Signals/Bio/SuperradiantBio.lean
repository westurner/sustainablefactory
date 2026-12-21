module

public import Architect
public import Mathlib.Tactic
public import Signals.Superradiance

@[expose] public section

/-!
# Superradiant, Superabsorptive, ENZ Maxwell–Bloch, & Zel'dovich OAM Bridges (`Signals.Bio.SuperradiantBio`)

Formally links `Signals.Superradiance` to `Signals.Bio` (`BIO-QCI-06`, `BIO-QCI-17`,
`BIO-QCI-18`) and the Quantum Tautochrone Soliton Bus (`TSB`):
1. `enz_moire_cooperativity_boost_ge`: ENZ normal-field intensity enhancement
   `Γ_ENZ ≥ 1` strictly lifts `BIO-QCI-06` (`MoirePolaritonGr26`) cooperativity
   `C_ENZ = Γ_ENZ · C_0 ≥ C_0` and lowers the minimum detectable `β`-sheet
   fraction `f_β,min^ENZ = f_β,min / Γ_ENZ`.
2. `lh2_superabsorption_capture_time_scaling`: Exact `1/N` collective capture-time
   speedup `N · t_0(N) = t_0(1)` for `BIO-QCI-17` (LH2 B850 / FMO / chlorosome
   photosynthetic rings), reusing `Signals.Superradiance.superabsorptionCompleteTime`.
3. `tryptophan_network_qy_monotone` & `tryptophan_network_qy_lt_one`: Cooperative
   UV superradiant quantum yield `η_QY(N_coh)` (`BIO-QCI-18`, microtubule and
   cross-β amyloid tryptophan mega-networks) strictly increases with `N_coh > 1`
   while remaining strictly below `1` whenever non-radiative decay `γ_nr > 0`.
4. `zeldovich_oam_soliton_bus_selective_gain`: For `TSB` OAM channels `ℓ₁ = 1`
   and `ℓ₂ = 4`, choosing synthetic metasurface rotation `ω/4 < Ω < ω`
   selectively amplifies `ℓ₂ = 4` (`|R₄|² > 1`) while attenuating `ℓ₁ = 1`
   (`|R₁|² < 1`).
-/

namespace Signals.Bio

open Signals.Superradiance

noncomputable section

/-- Static `BIO-QCI-06` Moiré amide-I cooperativity `C₀ = 4 g₀² f_β / (γ_pl γ_vib)`. -/
@[blueprint "def:bio-superradiantbio-moireamidecooperativity" (title := "bio-superradiantbio: moireAmideCooperativity")]
def moireAmideCooperativity (g0 f_beta gamma_pl gamma_vib : ℝ) : ℝ :=
  4 * g0 ^ 2 * f_beta / (gamma_pl * gamma_vib)

/-- ENZ-enhanced `BIO-QCI-06` cooperativity `C_ENZ = Γ_ENZ · C₀`. -/
@[blueprint "def:bio-superradiantbio-moireenzcooperativity" (title := "bio-superradiantbio: moireEnzCooperativity")]
def moireEnzCooperativity (g0 f_beta gamma_pl gamma_vib gamma_enz : ℝ) : ℝ :=
  gamma_enz * moireAmideCooperativity g0 f_beta gamma_pl gamma_vib

/-- Theorem (`SRB-1.1`): Any ENZ intensity enhancement `Γ_ENZ ≥ 1` monotonically
boosts `BIO-QCI-06` cooperativity, and when `Γ_ENZ > 1` with positive parameters,
strictly lowers the minimum detectable `β`-sheet fraction required to reach `C = 1`. -/
@[blueprint "the:bio-superradiantbio-enz-moire-cooperativity-boost-ge" (title := "bio-superradiantbio: enz_moire_cooperativity_boost_ge")]
theorem enz_moire_cooperativity_boost_ge
    {g0 f_beta gamma_pl gamma_vib gamma_enz : ℝ}
    (hg0 : 0 < g0) (hfb : 0 < f_beta) (hpl : 0 < gamma_pl) (hvib : 0 < gamma_vib)
    (henz : 1 < gamma_enz) :
    moireAmideCooperativity g0 f_beta gamma_pl gamma_vib <
      moireEnzCooperativity g0 f_beta gamma_pl gamma_vib gamma_enz ∧
    (gamma_pl * gamma_vib) / (4 * g0 ^ 2 * gamma_enz) <
      (gamma_pl * gamma_vib) / (4 * g0 ^ 2) := by
  have hc0 : 0 < moireAmideCooperativity g0 f_beta gamma_pl gamma_vib := by
    unfold moireAmideCooperativity
    positivity
  have h1 : moireAmideCooperativity g0 f_beta gamma_pl gamma_vib <
      moireEnzCooperativity g0 f_beta gamma_pl gamma_vib gamma_enz := by
    unfold moireEnzCooperativity
    nlinarith
  have hden1 : 0 < 4 * g0 ^ 2 := by positivity
  have hden2 : 4 * g0 ^ 2 < 4 * g0 ^ 2 * gamma_enz := by nlinarith
  have hnum : 0 < gamma_pl * gamma_vib := by positivity
  have h2 : (gamma_pl * gamma_vib) / (4 * g0 ^ 2 * gamma_enz) <
      (gamma_pl * gamma_vib) / (4 * g0 ^ 2) :=
    div_lt_div_of_pos_left hnum hden1 hden2
  exact ⟨h1, h2⟩

/-- Theorem (`SRB-1.2`, `BIO-QCI-17` LH2/FMO/Chlorosome superabsorption):
Reusing `Signals.Superradiance.superabsorptionCompleteTime`, an `N`-chromophore
coherent ring captures `n₀` photons `N` times faster than a single chromophore:
`N · t₀(N) = t₀(1)` and `t₀(N) < t₀(1)` for `N > 1`. -/
@[blueprint "the:bio-superradiantbio-lh2-superabsorption-capture-time-scaling" (title := "bio-superradiantbio: lh2_superabsorption_capture_time_scaling")]
theorem lh2_superabsorption_capture_time_scaling
    {n0 rho_eg N g : ℝ}
    (hn0 : 0 < n0) (hrho : 0 < rho_eg) (hN : 1 < N) (hg : 0 < g) :
    N * superabsorptionCompleteTime n0 rho_eg N g =
      superabsorptionCompleteTime n0 rho_eg 1 g ∧
    superabsorptionCompleteTime n0 rho_eg N g <
      superabsorptionCompleteTime n0 rho_eg 1 g := by
  have hNpos : 0 < N := by linarith
  have hmul : N * superabsorptionCompleteTime n0 rho_eg N g =
      superabsorptionCompleteTime n0 rho_eg 1 g := by
    unfold superabsorptionCompleteTime
    field_simp [hNpos.ne', hrho.ne', hg.ne']
  have htpos : 0 < superabsorptionCompleteTime n0 rho_eg N g := by
    unfold superabsorptionCompleteTime
    have hsq : 0 < Real.sqrt n0 := Real.sqrt_pos.mpr hn0
    positivity
  have hlt : superabsorptionCompleteTime n0 rho_eg N g <
      superabsorptionCompleteTime n0 rho_eg 1 g := by
    rw [← hmul]
    nlinarith
  exact ⟨hmul, hlt⟩

/-- Theorem (`SRB-1.3`, `BIO-QCI-18` Tryptophan mega-network UV superradiance):
Reusing `Signals.Superradiance.superradiantRadiativeQuantumEfficiency`, cooperative
delocalization over `N_coh > 1` tryptophan residues strictly increases radiative
quantum yield over a monomer (`N_coh = 1`) while staying strictly below `1` when
non-radiative decay `γ_nr > 0`. -/
@[blueprint "the:bio-superradiantbio-tryptophan-network-qy-monotone-and-bounded" (title := "bio-superradiantbio: tryptophan_network_qy_monotone_and_bounded")]
theorem tryptophan_network_qy_monotone_and_bounded
    {n_coh gamma_r gamma_nr : ℝ}
    (hN : 1 < n_coh) (hr : 0 < gamma_r) (hnr : 0 < gamma_nr) :
    superradiantRadiativeQuantumEfficiency 1 gamma_r gamma_nr <
      superradiantRadiativeQuantumEfficiency n_coh gamma_r gamma_nr ∧
    superradiantRadiativeQuantumEfficiency n_coh gamma_r gamma_nr < 1 := by
  unfold superradiantRadiativeQuantumEfficiency
  have hNpos : 0 < n_coh := by linarith
  have hd1 : 0 < 1 * gamma_r + gamma_nr := by positivity
  have hdN : 0 < n_coh * gamma_r + gamma_nr := by positivity
  have h1 : (1 * gamma_r) / (1 * gamma_r + gamma_nr) <
      (n_coh * gamma_r) / (n_coh * gamma_r + gamma_nr) := by
    rw [div_lt_div_iff₀ hd1 hdN]
    have hprod : 0 < gamma_r * gamma_nr := mul_pos hr hnr
    nlinarith
  have h2 : (n_coh * gamma_r) / (n_coh * gamma_r + gamma_nr) < 1 := by
    rw [div_lt_one hdN]
    linarith
  exact ⟨h1, h2⟩

/-- Zel'dovich reflection probability `|R(m)|² = 1 - ((ω - m Ω)/ω) |T|²` for an
OAM soliton channel of topological charge `m`. -/
@[blueprint "def:bio-superradiantbio-zeldovichoamreflectionsq" (title := "bio-superradiantbio: zeldovichOamReflectionSq")]
def zeldovichOamReflectionSq (ω Ω t2 : ℝ) (m : ℝ) : ℝ :=
  1 - ((ω - m * Ω) / ω) * t2

/-- Theorem (`SRB-1.4`, `TSB` OAM Mode-Selective Zel'dovich Amplifier):
For the `TSB` Laguerre–Gauss superposition `(ℓ₁ = 1, ℓ₂ = 4)`, tuning a synthetic
rotating metasurface to `ω / 4 < Ω < ω` selectively amplifies `ℓ₂ = 4`
(`|R₄|² > 1`) while attenuating `ℓ₁ = 1` (`|R₁|² < 1`). -/
@[blueprint "the:bio-superradiantbio-zeldovich-oam-soliton-bus-selective-gain" (title := "bio-superradiantbio: zeldovich_oam_soliton_bus_selective_gain")]
theorem zeldovich_oam_soliton_bus_selective_gain
    {ω Ω t2 : ℝ}
    (hω : 0 < ω) (ht2 : 0 < t2) (hlo : ω / 4 < Ω) (hhi : Ω < ω) :
    zeldovichOamReflectionSq ω Ω t2 1 < 1 ∧
      1 < zeldovichOamReflectionSq ω Ω t2 4 := by
  unfold zeldovichOamReflectionSq
  have h_pos1 : 0 < (ω - 1 * Ω) / ω := by
    apply div_pos _ hω
    linarith
  have h_neg4 : (ω - 4 * Ω) / ω < 0 := by
    apply div_neg_of_neg_of_pos _ hω
    linarith
  constructor
  · nlinarith
  · nlinarith

end

end Signals.Bio
