import Architect
import Mathlib.Tactic

namespace Signals.PenroseZeldovichQ

noncomputable section

/-! # Unified Resonator ($Q_0, Q_{\mathrm{eff}}, Q_L$) & Engineering ($Q_{\mathrm{plasma}}, Q_{\mathrm{eng}}$) $Q$-Factor Model (`PZ-1` – `PZ-5`)

Formalizes the exact boundary between:
1. **Helical OAM Stator Resonator Quality Factors ($Q_0, Q_{\mathrm{eff}}, Q_L$):**
   Under Zel'dovich–Misner rotational superradiance ($\omega < m\Omega$), Braidotti et al. (2024)
   induced resistance $R_{\mathrm{ind}} = R_0 (\omega - m\Omega) / \omega < 0$ strictly amplifies
   the effective resonator quality factor $Q_{\mathrm{eff}} = \omega L / (R_{\mathrm{loss}} + R_{\mathrm{ind}}) > Q_0$
   below self-oscillation, and drives net rotational-to-electrical extraction into a load $R_{\mathrm{load}}$
   above threshold ($|R_{\mathrm{ind}}| > R_{\mathrm{loss}}$).
2. **First-Law Engineering Energy Gain ($Q_{\mathrm{eng}}$):**
   For any pure rotational or passive converter ($Q_{\mathrm{plasma}} = 0$, $0 < \eta_{\mathrm{grid}} < 1$),
   $Q_{\mathrm{eng}} = \eta_{\mathrm{grid}} - 1 < 0$ (strictly sub-unity; no vacuum energy).
   For nuclear-fueled designs ($Q_{\mathrm{plasma}} > 0$), higher cascaded recovery ($\eta_1 < \eta_2$)
   strictly increases $Q_{\mathrm{eng}} = \eta_{\mathrm{grid}}(Q_{\mathrm{plasma}} + 1) - 1$. -/

/-- Unloaded helical OAM stator resonator quality factor $Q_0 = \omega L / R_{\mathrm{loss}}$. -/
def statorUnloadedQ (omega indL rLoss : ℝ) : ℝ :=
  omega * indL / rLoss

/-- Braidotti et al. (2024) Zel'dovich induced electromagnetic resistance
$R_{\mathrm{ind}} = R_0 (\omega - m \Omega) / \omega$ (negative when $\omega < m \Omega$). -/
def zeldovichInducedResistance (r0 omega mMode bigOmega : ℝ) : ℝ :=
  r0 * (omega - mMode * bigOmega) / omega

/-- Effective resonator quality factor under Zel'dovich rotational coupling:
$Q_{\mathrm{eff}} = \omega L / (R_{\mathrm{loss}} + R_{\mathrm{ind}})$. -/
def statorEffectiveQ (omega indL rLoss rInd : ℝ) : ℝ :=
  omega * indL / (rLoss + rInd)

/-- Loaded extraction quality factor $Q_L = \omega L / (R_{\mathrm{loss}} + R_{\mathrm{load}})$. -/
def statorLoadedQ (omega indL rLoss rLoad : ℝ) : ℝ :=
  omega * indL / (rLoss + rLoad)

/-- Engineering energy gain $Q_{\mathrm{eng}} = \eta_{\mathrm{grid}} (Q_{\mathrm{plasma}} + 1) - 1$. -/
def designEngineeringQ (etaGrid qPlasma : ℝ) : ℝ :=
  etaGrid * (qPlasma + 1) - 1

/-- **Penrose / Zel'dovich Resonator & Engineering $Q$-Factor Theorem**:
Certifies:
1. **Superradiant Negative Resistance**: $\omega < m\Omega \implies R_{\mathrm{ind}} < 0$.
2. **Sub-Threshold $Q$-Factor Amplification**: $R_{\mathrm{ind}} < 0$ with $0 < R_{\mathrm{loss}} + R_{\mathrm{ind}} \implies Q_0 < Q_{\mathrm{eff}}$.
3. **Loaded Extraction Damping**: $R_{\mathrm{load}} > 0 \implies Q_L < Q_0$.
4. **First-Law Passive Bound**: $Q_{\mathrm{plasma}} = 0 \land \eta_{\mathrm{grid}} < 1 \implies Q_{\mathrm{eng}} < 0$.
5. **Cascaded Recovery Gain**: $Q_{\mathrm{plasma}} > 0 \land \eta_1 < \eta_2 \implies Q_{\mathrm{eng}}(\eta_1) < Q_{\mathrm{eng}}(\eta_2)$. -/
@[blueprint "thm:signals-penrose-zeldovich-q-factor-model"
  (title := "Penrose/Zeldovich resonator Q-factor amplification, loaded Q_L, and First-Law Q_eng bounds")
  (statement := /-- Certifies $R_{\mathrm{ind}} < 0$ for $\omega < m\Omega$, $Q_0 < Q_{\mathrm{eff}}$
    below self-oscillation, $Q_L < Q_0$ under positive load, $Q_{\mathrm{eng}} < 0$ for
    $Q_{\mathrm{plasma}} = 0$, and strict increase of $Q_{\mathrm{eng}}$ with $\eta_{\mathrm{grid}}$. -/)]
theorem penrose_zeldovich_q_factor_model_identities
    (r0 omega indL rLoss rLoad mMode bigOmega eta1 eta2 qPlasma : ℝ)
    (hr0 : 0 < r0) (hw : 0 < omega) (hL : 0 < indL) (hrLoss : 0 < rLoss) (hrLoad : 0 < rLoad)
    (hSuper : omega < mMode * bigOmega)
    (hSubOsc : 0 < rLoss + zeldovichInducedResistance r0 omega mMode bigOmega)
    (heta1 : eta1 < 1) (heta12 : eta1 < eta2) (hqP : 0 < qPlasma) :
    zeldovichInducedResistance r0 omega mMode bigOmega < 0 ∧
      statorUnloadedQ omega indL rLoss <
        statorEffectiveQ omega indL rLoss (zeldovichInducedResistance r0 omega mMode bigOmega) ∧
      statorLoadedQ omega indL rLoss rLoad < statorUnloadedQ omega indL rLoss ∧
      designEngineeringQ eta1 0 < 0 ∧
      designEngineeringQ eta1 qPlasma < designEngineeringQ eta2 qPlasma := by
  have hNumPos : 0 < omega * indL := mul_pos hw hL
  have hRindNeg : zeldovichInducedResistance r0 omega mMode bigOmega < 0 := by
    unfold zeldovichInducedResistance
    have hNum : r0 * (omega - mMode * bigOmega) < 0 :=
      mul_neg_of_pos_of_neg hr0 (by linarith)
    exact div_neg_of_neg_of_pos hNum hw
  refine ⟨hRindNeg, ?_, ?_, ?_, ?_⟩
  · unfold statorUnloadedQ statorEffectiveQ
    have hDenLt : rLoss + zeldovichInducedResistance r0 omega mMode bigOmega < rLoss := by linarith
    exact div_lt_div_of_pos_left hNumPos hSubOsc hDenLt
  · unfold statorLoadedQ statorUnloadedQ
    exact div_lt_div_of_pos_left hNumPos hrLoss (by linarith)
  · unfold designEngineeringQ
    linarith
  · unfold designEngineeringQ
    nlinarith

end

end Signals.PenroseZeldovichQ
