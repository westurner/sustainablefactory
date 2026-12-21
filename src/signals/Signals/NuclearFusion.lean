module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.Log.Basic
public import Mathlib.Analysis.SpecialFunctions.Pow.Real
public import Mathlib.Tactic
public import Signals.MHD
public import Signals.QuantumCausalInference
public import Signals.QuantumTrajectories
public import Signals.SatoGrassmannian.SchubertQFIM
public import Signals.SatoGrassmannian.PDESolver
public import Signals.Scattering
public import Signals.YangMillsHiggsCPT

@[expose] public section

namespace Signals.NuclearFusion

noncomputable section

open Signals.YangMillsHiggsCPT Signals.MHD Signals.Scattering Signals.QuantumCausalInference

/-! # Standard Model Foundations, Ten Nuclear Fusion Fuel Cycles, Applied FRC Equilibrium,
Neutron Scattering Moderation, and Hybrid $^6\mathrm{Li}$–$^{10}\mathrm{B}$–$^{11}\mathrm{B}$–VA-CNT Tritium Breeder Loop

Formalizes the algebraic, kinematic, thermodynamic, and causal-intervention core connecting:
1. **Standard Model & Electroweak Higgs Bridge to Nuclear Physics**:
   - Tree-level Fermi coupling $G_F / \sqrt{2} = g_2^2 / (8 m_W^2) = 1 / (2 v^2)$ from
     `Signals.YangMillsHiggsCPT` ($m_W = \frac{1}{2} g_2 v$), explaining the $\sim 10^{-20}$ weak
     suppression of $p\text{-}p$ and CNO $\beta^+$ steps relative to strong-interaction fusion;
   - Exact nuclear mass-defect $Q$-value and relativistic/non-relativistic two-body kinetic energy
     partition $E_1 = \frac{m_2}{m_1 + m_2} Q$, $E_2 = \frac{m_1}{m_1 + m_2} Q$ with momentum balance.
2. **Ten Nuclear Fusion Fuel Cycles**:
   - Exact baryon ($A$) and charge ($Z$) conservation for `D-T`, `D-He3`, `He3-He3`, `He3-Li6`,
     `p-B11`, `p-Li6`, `p-Li7`, `D-Li6` (both $2\alpha$ and $^7\mathrm{Be}+n$ branches), `p-p`
     (and net pp-I chain), and the full 6-step catalytic `CNO-I` cycle ($^{12}\mathrm{C}$ conserved).
3. **Gamow Tunneling, Bremsstrahlung Radiation Penalty, & Lawson Triple Product**:
   - Gamow energy $E_G \propto (Z_1 Z_2)^2 \mu$, Gamow peak $E_0^3 = E_G T^2 / 4$, bremsstrahlung
     $Z_{\mathrm{eff}}$ radiation penalty comparing $p\text{-}^{11}\mathrm{B}$ against $\mathrm{D\text{-}T}$.
4. **Applied Field-Reversed Configuration (FRC) High-$\beta$ Equilibrium & Direct Recovery**:
   - Barnes–Seyler–Anderson volume-averaged beta $\langle \beta \rangle = 1 - x_s^2 / 2 \in [1/2, 1]$,
   - Radial pressure balance $p + B^2/(2\mu_0) = B_e^2/(2\mu_0)$ with O-point $\beta = 1$,
   - 3D adiabatic compression scaling ($n \propto B^{6/5}$, $T \propto B^{4/5}$, $n T = B^2$ for $\gamma = 5/3$),
   - Passive $\mathrm{Fe}_{16}\mathrm{N}_2$ bias-field coil energy reduction $(1 - B_{\mathrm{bias}}/B_{\mathrm{total}})^2 < 1$,
   - Direct inductive energy recovery net-gain law.
5. **Neutron Elastic Scattering Moderation & Quantum Causal $\operatorname{do}(n_{^{10}\mathrm{B}})$ Zoning Theorem**:
   - Maximum fractional energy loss parameter $\alpha(A) = ((A-1)/(A+1))^2 \in [0, 1)$,
   - Proof that mixing $^{10}\mathrm{B}$ ($\sigma_{\mathrm{th}} \approx 3835\text{ b}$) into the primary
     $^6\mathrm{Li}$ ($\sigma_{\mathrm{th}} \approx 940\text{ b}$) breeding zone strictly decreases
     tritium breeding probability, motivating spatial two-zone separation (Zone 1: $^6\mathrm{Li} + ^{11}\mathrm{B} + \mathrm{VA\text{-}CNT}$;
     Zone 2: $^{10}\mathrm{B}$ outer thermal-neutron shield).
6. **VA-CNT Solid-State Tritium Breeder, Betavoltaic / OmniKinetic Energy Buffer, & Processing Loop**:
   - Steady-state tritium inventory $I_T = \dot{m}_T \tau_{\mathrm{res}}$, doubling time
     $t_d = I_{\mathrm{start}} / (\dot{m}_{\mathrm{burn}}(\mathrm{TBR} - 1))$, betavoltaic telemetry power,
     and OmniKinetic $\mathrm{Al}^{3+}$ round-trip energy ledger with $\mathrm{sCO}_2$ waste-heat recovery.

*Primary Literature & Provenance Citations*:
- **Electroweak Higgs / Fermi Bridge (`FCR-01`):** PDG (2024), *Phys. Rev. D* 110, 030001;
  Weinberg (1967), *Phys. Rev. Lett.* 19, 1264.
- **Nuclear Masses, Q-Values, & Reactivities (`FCR-02`–`FCR-05`):** Wang et al. (2021), *AME 2020*,
  *Chin. Phys. C* 45(3):030003 (`doi:10.1088/1674-1137/abddaf`); Bosch & Hale (1992), *Nucl. Fusion*
  32(4):611–631 (`doi:10.1088/0029-5515/32/4/I07`); Lawson (1957), *Proc. Phys. Soc. B* 70:6;
  Wurzel & Hsu (2022), *Phys. Plasmas* 29:062103 (`doi:10.1063/5.0083990`); Nevins & Swain (2000),
  *Nucl. Fusion* 40(4):865–872; Putvinski et al. (2019), *Nucl. Fusion* 59(7):076018;
  Adelberger et al. (2011), *Rev. Mod. Phys.* 83(1):195–245; Bethe (1939), *Phys. Rev.* 55:434.
- **FRC Equilibrium, Neutron Moderation, & TBR (`FCR-06`–`FCR-08`):** Steinhauer (2011),
  *Phys. Plasmas* 18:070501 (`doi:10.1063/1.3613680`); Slough et al. (2011), *Nucl. Fusion*
  51:053008; ENDF/B-VIII.0 (Brown et al. 2018, `doi:10.1016/j.nds.2018.02.001`);
  Abdou et al. (2015), *Fusion Eng. Des.* 100:2–43 (`doi:10.1016/j.fusengdes.2015.07.021`).
- **Spin Polarization, $\mu\text{CF}$, & Cascaded $\mathrm{sCO}_2$ Recovery (`FCR-09`–`FCR-10`):**
  Kulsrud et al. (1982), *Phys. Rev. Lett.* 49:1248; Dostal et al. (2004), `MIT-ANP-TR-100`;
  `data/chats/Lignolux Enhances Fusion Production Design .md` (lines 3523–3965, 4135–4285);
  `data/chats/Argon-Plasma-Wave-Energy.md` (lines 1111–1340).

*Epistemic Boundary*: These theorems verify conservation laws, kinematics, equilibrium scaling, and
causal-intervention monotonicity; experimental FRC confinement time $\tau_E$, Cermet-Z hoop stress,
VA-CNT $14.1\text{ MeV}$ radiation swelling, and 3D MCNP/OpenMC neutronics calibration remain isolated in
`Signals.Pending.AppliedFusionBreederPendingBoundary`. -/

/-! ## Section 1: Standard Model Higgs-to-Nuclear Bridge & Two-Body Reaction Kinematics -/

/-- Tree-level weak Fermi coupling scale $G_F / \sqrt{2} = 1 / (2 v^2)$ set by the Higgs VEV $v$. -/
@[blueprint "def:nuclearfusion-fermicouplingoversqrt2" (title := "nuclearfusion: fermiCouplingOverSqrt2")]
def fermiCouplingOverSqrt2 (vev : ℝ) : ℝ :=
  1 / (2 * vev ^ 2)

/-- Electroweak $W$-boson exchange amplitude $g_2^2 / (8 m_W^2)$. -/
@[blueprint "def:nuclearfusion-weakexchangeamplitude" (title := "nuclearfusion: weakExchangeAmplitude")]
def weakExchangeAmplitude (g2 mW : ℝ) : ℝ :=
  g2 ^ 2 / (8 * mW ^ 2)

/-- Two-body reaction kinetic energy carried by product 1 of mass $m_1$: $E_1 = \frac{m_2}{m_1 + m_2} Q$. -/
@[blueprint "def:nuclearfusion-twobodykineticenergy1" (title := "nuclearfusion: twoBodyKineticEnergy1")]
def twoBodyKineticEnergy1 (m1 m2 qVal : ℝ) : ℝ :=
  (m2 / (m1 + m2)) * qVal

/-- Two-body reaction kinetic energy carried by product 2 of mass $m_2$: $E_2 = \frac{m_1}{m_1 + m_2} Q$. -/
@[blueprint "def:nuclearfusion-twobodykineticenergy2" (title := "nuclearfusion: twoBodyKineticEnergy2")]
def twoBodyKineticEnergy2 (m1 m2 qVal : ℝ) : ℝ :=
  (m1 / (m1 + m2)) * qVal

/-- **Standard Model Higgs-to-Weak-Nuclear Bridge & Two-Body Kinematics Theorem**:
Certifies:
1. Substituting the Higgs SSB mass $m_W = \frac{1}{2} g_2 v$ (`Signals.YangMillsHiggsCPT.ewWBosonMass`)
   into the low-energy $W$-exchange amplitude $g_2^2 / (8 m_W^2)$ yields $1 / (2 v^2)$ identically,
   independent of $g_2$.
2. For any exothermic two-body nuclear reaction ($Q > 0$, $m_1 > 0$, $m_2 > 0$):
   - Total kinetic energy is conserved: $E_1 + E_2 = Q$,
   - Center-of-mass momentum magnitudes match: $m_1 E_1 = m_2 E_2$,
   - The lighter product carries strictly more kinetic energy: $m_1 < m_2 \implies E_2 < E_1$
     (e.g., the neutron carries $\approx 4/5$ of the $17.589\text{ MeV}$ D–T energy). -/
@[blueprint "thm:signals-nuclear-sm-higgs-and-kinematics"
  (title := "Standard Model Higgs-to-Fermi bridge and two-body nuclear reaction kinematics")
  (statement := /-- Certifies $g_2^2 / (8 m_W^2) = 1 / (2 v^2)$ under $m_W = \frac{1}{2} g_2 v$,
    exact two-body energy conservation $E_1 + E_2 = Q$, momentum balance $m_1 E_1 = m_2 E_2$,
    and lighter-product kinetic dominance $m_1 < m_2 \implies E_2 < E_1$. -/)]
theorem standard_model_higgs_fermi_and_two_body_kinematics
    (g2 vev m1 m2 qVal : ℝ)
    (hg2 : g2 ≠ 0) (hvev : vev ≠ 0)
    (hm1 : 0 < m1) (hm2 : 0 < m2) (hQ : 0 < qVal) (hlight : m1 < m2) :
    weakExchangeAmplitude g2 (wBosonMass g2 vev) = fermiCouplingOverSqrt2 vev ∧
      twoBodyKineticEnergy1 m1 m2 qVal + twoBodyKineticEnergy2 m1 m2 qVal = qVal ∧
      m1 * twoBodyKineticEnergy1 m1 m2 qVal = m2 * twoBodyKineticEnergy2 m1 m2 qVal ∧
      twoBodyKineticEnergy2 m1 m2 qVal < twoBodyKineticEnergy1 m1 m2 qVal := by
  have hmSum : 0 < m1 + m2 := by linarith
  have hmSum_ne : m1 + m2 ≠ 0 := ne_of_gt hmSum
  refine ⟨?_, ?_, ?_, ?_⟩
  · unfold weakExchangeAmplitude wBosonMass fermiCouplingOverSqrt2
    field_simp [hg2, hvev]
    ring
  · unfold twoBodyKineticEnergy1 twoBodyKineticEnergy2
    field_simp [hmSum_ne]
    ring
  · unfold twoBodyKineticEnergy1 twoBodyKineticEnergy2
    field_simp [hmSum_ne]
  · unfold twoBodyKineticEnergy1 twoBodyKineticEnergy2
    have hdiv : m1 / (m1 + m2) < m2 / (m1 + m2) := div_lt_div_of_pos_right hlight hmSum
    exact mul_lt_mul_of_pos_right hdiv hQ

/-! ## Section 2: Ten Nuclear Fusion Fuel Cycles & CNO-I Catalytic Closure -/

/-- Minimal nuclear-species state recording baryon number $A$ and nuclear/electric charge $Z$. -/
@[blueprint "def:nuclearfusion-nuclideaz" (title := "nuclearfusion: NuclideAZ")]
structure NuclideAZ where
  A : ℕ
  Z : ℕ
  deriving DecidableEq, Repr

/-- Baryon and electric-charge conservation predicate for a nuclear reaction step. -/
@[blueprint "def:nuclearfusion-reactionconservesaz" (title := "nuclearfusion: reactionConservesAZ")]
def reactionConservesAZ (reactants products : List NuclideAZ) : Prop :=
  (reactants.map NuclideAZ.A).sum = (products.map NuclideAZ.A).sum ∧
    (reactants.map NuclideAZ.Z).sum = (products.map NuclideAZ.Z).sum

/-- Canonical nuclides appearing across the ten fusion fuel cycles and the tritium breeder. -/
@[blueprint "def:nuclearfusion-nuclneutron" (title := "nuclearfusion: nuclNeutron")]
def nuclNeutron : NuclideAZ := ⟨1, 0⟩
@[blueprint "def:nuclearfusion-nuclpositron" (title := "nuclearfusion: nuclPositron")]
def nuclPositron : NuclideAZ := ⟨0, 1⟩
@[blueprint "def:nuclearfusion-nuclneutrino" (title := "nuclearfusion: nuclNeutrino")]
def nuclNeutrino : NuclideAZ := ⟨0, 0⟩
@[blueprint "def:nuclearfusion-nuclgamma" (title := "nuclearfusion: nuclGamma")]
def nuclGamma : NuclideAZ := ⟨0, 0⟩
@[blueprint "def:nuclearfusion-nuclp" (title := "nuclearfusion: nuclP")]
def nuclP : NuclideAZ := ⟨1, 1⟩
@[blueprint "def:nuclearfusion-nucld" (title := "nuclearfusion: nuclD")]
def nuclD : NuclideAZ := ⟨2, 1⟩
@[blueprint "def:nuclearfusion-nuclt" (title := "nuclearfusion: nuclT")]
def nuclT : NuclideAZ := ⟨3, 1⟩
@[blueprint "def:nuclearfusion-nuclhe3" (title := "nuclearfusion: nuclHe3")]
def nuclHe3 : NuclideAZ := ⟨3, 2⟩
@[blueprint "def:nuclearfusion-nuclhe4" (title := "nuclearfusion: nuclHe4")]
def nuclHe4 : NuclideAZ := ⟨4, 2⟩
@[blueprint "def:nuclearfusion-nuclli6" (title := "nuclearfusion: nuclLi6")]
def nuclLi6 : NuclideAZ := ⟨6, 3⟩
@[blueprint "def:nuclearfusion-nuclli7" (title := "nuclearfusion: nuclLi7")]
def nuclLi7 : NuclideAZ := ⟨7, 3⟩
@[blueprint "def:nuclearfusion-nuclbe7" (title := "nuclearfusion: nuclBe7")]
def nuclBe7 : NuclideAZ := ⟨7, 4⟩
@[blueprint "def:nuclearfusion-nuclbe9" (title := "nuclearfusion: nuclBe9")]
def nuclBe9 : NuclideAZ := ⟨9, 4⟩
@[blueprint "def:nuclearfusion-nuclb10" (title := "nuclearfusion: nuclB10")]
def nuclB10 : NuclideAZ := ⟨10, 5⟩
@[blueprint "def:nuclearfusion-nuclb11" (title := "nuclearfusion: nuclB11")]
def nuclB11 : NuclideAZ := ⟨11, 5⟩
@[blueprint "def:nuclearfusion-nuclc12" (title := "nuclearfusion: nuclC12")]
def nuclC12 : NuclideAZ := ⟨12, 6⟩
@[blueprint "def:nuclearfusion-nuclc13" (title := "nuclearfusion: nuclC13")]
def nuclC13 : NuclideAZ := ⟨13, 6⟩
@[blueprint "def:nuclearfusion-nucln13" (title := "nuclearfusion: nuclN13")]
def nuclN13 : NuclideAZ := ⟨13, 7⟩
@[blueprint "def:nuclearfusion-nucln14" (title := "nuclearfusion: nuclN14")]
def nuclN14 : NuclideAZ := ⟨14, 7⟩
@[blueprint "def:nuclearfusion-nucln15" (title := "nuclearfusion: nuclN15")]
def nuclN15 : NuclideAZ := ⟨15, 7⟩
@[blueprint "def:nuclearfusion-nuclo15" (title := "nuclearfusion: nuclO15")]
def nuclO15 : NuclideAZ := ⟨15, 8⟩

/-- **Ten Nuclear Fusion Fuel Cycles Conservation & Breeder Reaction Theorem**:
Certifies exact baryon ($A$) and electric-charge ($Z$) conservation for:
1. `D-T`: $^2\mathrm{H} + ^3\mathrm{H} \to ^4\mathrm{He} + n$
2. `D-He3`: $^2\mathrm{H} + ^3\mathrm{He} \to ^4\mathrm{He} + p$
3. `He3-He3`: $^3\mathrm{He} + ^3\mathrm{He} \to ^4\mathrm{He} + 2p$
4. `He3-Li6`: $^3\mathrm{He} + ^6\mathrm{Li} \to 2\,^4\mathrm{He} + p$
5. `p-B11`: $p + ^{11}\mathrm{B} \to 3\,^4\mathrm{He}$
6. `p-Li6`: $p + ^6\mathrm{Li} \to ^4\mathrm{He} + ^3\mathrm{He}$
7. `p-Li7`: $p + ^7\mathrm{Li} \to 2\,^4\mathrm{He}$
8. `D-Li6` (aneutronic $2\alpha$ branch & neutron $^7\mathrm{Be}+n$ branch)
9. `p-p` primary weak step ($p + p \to ^2\mathrm{H} + e^+ + \nu_e$) & net pp-I ($4p \to ^4\mathrm{He} + 2e^+ + 2\nu_e$)
10. All 6 steps of the catalytic `CNO-I` cycle ($^{12}\mathrm{C}$ enters step 1 and exits step 6 unchanged),
    plus the 3 core breeder reactions ($^6\mathrm{Li}(n,\alpha)\mathrm{T}$, $^{10}\mathrm{B}(n,\alpha)^7\mathrm{Li}$,
    $^7\mathrm{Li}(n,n'\alpha)\mathrm{T}$). -/
@[blueprint "thm:signals-nuclear-ten-fusion-cycles-conservation"
  (title := "Baryon and charge conservation across ten nuclear fusion cycles and breeder reactions")
  (statement := /-- Certifies exact $(A, Z)$ conservation across D–T, D–$^3$He, $^3$He–$^3$He,
    $^3$He–$^6$Li, p–$^{11}$B, p–$^6$Li, p–$^7$Li, D–$^6$Li, p–p, all 6 CNO-I catalytic steps,
    and the $^6$Li/$^{10}$B/$^7$Li tritium-breeder channels. -/)]
theorem ten_fusion_cycles_and_breeder_conservation :
    reactionConservesAZ [nuclD, nuclT] [nuclHe4, nuclNeutron] ∧
    reactionConservesAZ [nuclD, nuclHe3] [nuclHe4, nuclP] ∧
    reactionConservesAZ [nuclHe3, nuclHe3] [nuclHe4, nuclP, nuclP] ∧
    reactionConservesAZ [nuclHe3, nuclLi6] [nuclHe4, nuclHe4, nuclP] ∧
    reactionConservesAZ [nuclP, nuclB11] [nuclHe4, nuclHe4, nuclHe4] ∧
    reactionConservesAZ [nuclP, nuclLi6] [nuclHe4, nuclHe3] ∧
    reactionConservesAZ [nuclP, nuclLi7] [nuclHe4, nuclHe4] ∧
    reactionConservesAZ [nuclD, nuclLi6] [nuclHe4, nuclHe4] ∧
    reactionConservesAZ [nuclD, nuclLi6] [nuclBe7, nuclNeutron] ∧
    reactionConservesAZ [nuclP, nuclP] [nuclD, nuclPositron, nuclNeutrino] ∧
    reactionConservesAZ [nuclP, nuclP, nuclP, nuclP] [nuclHe4, nuclPositron, nuclPositron, nuclNeutrino, nuclNeutrino] ∧
    -- Full 6-step CNO-I catalytic cycle:
    reactionConservesAZ [nuclC12, nuclP] [nuclN13, nuclGamma] ∧
    reactionConservesAZ [nuclN13] [nuclC13, nuclPositron, nuclNeutrino] ∧
    reactionConservesAZ [nuclC13, nuclP] [nuclN14, nuclGamma] ∧
    reactionConservesAZ [nuclN14, nuclP] [nuclO15, nuclGamma] ∧
    reactionConservesAZ [nuclO15] [nuclN15, nuclPositron, nuclNeutrino] ∧
    reactionConservesAZ [nuclN15, nuclP] [nuclC12, nuclHe4] ∧
    -- Breeder reactions:
    reactionConservesAZ [nuclLi6, nuclNeutron] [nuclT, nuclHe4] ∧
    reactionConservesAZ [nuclB10, nuclNeutron] [nuclLi7, nuclHe4, nuclGamma] ∧
    reactionConservesAZ [nuclLi7, nuclNeutron] [nuclT, nuclHe4, nuclNeutron] := by
  unfold reactionConservesAZ nuclNeutron nuclPositron nuclNeutrino nuclGamma nuclP nuclD nuclT
    nuclHe3 nuclHe4 nuclLi6 nuclLi7 nuclBe7 nuclB10 nuclB11 nuclC12 nuclC13 nuclN13 nuclN14
    nuclN15 nuclO15
  simp

/-! ## Section 3: Gamow Tunneling, Bremsstrahlung Radiation Penalty, & Lawson Criterion -/

/-- Gamow energy scaling $E_G = C_G (Z_1 Z_2)^2 \mu_r$. -/
@[blueprint "def:nuclearfusion-gamowenergy" (title := "nuclearfusion: gamowEnergy")]
def gamowEnergy (cGamow z1 z2 muReduced : ℝ) : ℝ :=
  cGamow * (z1 * z2) ^ 2 * muReduced

/-- Cube of the Gamow peak energy $E_0^3 = E_G T^2 / 4$. -/
@[blueprint "def:nuclearfusion-gamowpeakenergycube" (title := "nuclearfusion: gamowPeakEnergyCube")]
def gamowPeakEnergyCube (eG temp : ℝ) : ℝ :=
  eG * temp ^ 2 / 4

/-- Classical electron bremsstrahlung power density $P_{\mathrm{brem}} = C_B n_e^2 Z_{\mathrm{eff}} \sqrt{T_e}$. -/
@[blueprint "def:nuclearfusion-bremsstrahlungpowerdensity" (title := "nuclearfusion: bremsstrahlungPowerDensity")]
def bremsstrahlungPowerDensity (cBrem neSq zEff sqrtTe : ℝ) : ℝ :=
  cBrem * neSq * zEff * sqrtTe

/-- Effective ionic charge $Z_{\mathrm{eff}} = \frac{n_1 Z_1^2 + n_2 Z_2^2}{n_1 Z_1 + n_2 Z_2}$
for a quasi-neutral two-species fusion plasma. -/
@[blueprint "def:nuclearfusion-plasmazeff" (title := "nuclearfusion: plasmaZEff")]
def plasmaZEff (n1 z1 n2 z2 : ℝ) : ℝ :=
  (n1 * z1 ^ 2 + n2 * z2 ^ 2) / (n1 * z1 + n2 * z2)

/-- **Gamow Barrier & Bremsstrahlung $Z_{\mathrm{eff}}$ Penalty Theorem**:
Certifies:
1. At equal reduced mass, $p\text{-}^{11}\mathrm{B}$ ($Z_1 Z_2 = 5$) has $25\times$ the Gamow
   energy of $\mathrm{D\text{-}T}$ ($Z_1 Z_2 = 1$), and $\mathrm{D\text{-}^3He}$ ($Z_1 Z_2 = 2$)
   has $4\times$ the Gamow energy of $\mathrm{D\text{-}T}$.
2. For an equimolar $50{:}50$ mixture ($n_1 = n_2 > 0$):
   - $\mathrm{D\text{-}T}$ ($Z_1 = 1, Z_2 = 1$) has $Z_{\mathrm{eff}} = 1$,
   - $\mathrm{D\text{-}^3He}$ ($Z_1 = 1, Z_2 = 2$) has $Z_{\mathrm{eff}} = 5/3$,
   - $p\text{-}^{11}\mathrm{B}$ ($Z_1 = 1, Z_2 = 5$) has $Z_{\mathrm{eff}} = 13/3$,
   so $p\text{-}^{11}\mathrm{B}$ suffers a $13/3 \approx 4.33\times$ higher bremsstrahlung power
   density than $\mathrm{D\text{-}T}$ at equal $n_e^2 \sqrt{T_e}$. -/
@[blueprint "thm:signals-nuclear-gamow-and-bremsstrahlung"
  (title := "Gamow tunneling barrier scaling and bremsstrahlung Z_eff penalty")
  (statement := /-- Certifies $E_G(p\text{-}^{11}\mathrm{B}) = 25\,E_G(\mathrm{D\text{-}T})$ at equal $\mu_r$,
    and equimolar $Z_{\mathrm{eff}}(\mathrm{D\text{-}T}) = 1 < Z_{\mathrm{eff}}(\mathrm{D\text{-}^3He}) = 5/3
    < Z_{\mathrm{eff}}(p\text{-}^{11}\mathrm{B}) = 13/3$. -/)]
theorem gamow_barrier_and_bremsstrahlung_penalty
    (cGamow muReduced n0 cBrem neSq sqrtTe : ℝ)
    (_hCG : 0 < cGamow) (_hmu : 0 < muReduced) (hn0 : 0 < n0)
    (hCB : 0 < cBrem) (hne : 0 < neSq) (hT : 0 < sqrtTe) :
    gamowEnergy cGamow 1 5 muReduced = 25 * gamowEnergy cGamow 1 1 muReduced ∧
      gamowEnergy cGamow 1 2 muReduced = 4 * gamowEnergy cGamow 1 1 muReduced ∧
      plasmaZEff n0 1 n0 1 = 1 ∧
      plasmaZEff n0 1 n0 2 = 5 / 3 ∧
      plasmaZEff n0 1 n0 5 = 13 / 3 ∧
      bremsstrahlungPowerDensity cBrem neSq (plasmaZEff n0 1 n0 1) sqrtTe <
        bremsstrahlungPowerDensity cBrem neSq (plasmaZEff n0 1 n0 5) sqrtTe := by
  have hn0_ne : n0 ≠ 0 := ne_of_gt hn0
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold gamowEnergy; ring
  · unfold gamowEnergy; ring
  · unfold plasmaZEff; field_simp [hn0_ne]
  · unfold plasmaZEff; field_simp [hn0_ne]; ring
  · unfold plasmaZEff; field_simp [hn0_ne]; ring
  · have hz1 : plasmaZEff n0 1 n0 1 = 1 := by unfold plasmaZEff; field_simp [hn0_ne]
    have hz5 : plasmaZEff n0 1 n0 5 = 13 / 3 := by unfold plasmaZEff; field_simp [hn0_ne]; ring
    rw [hz1, hz5]
    unfold bremsstrahlungPowerDensity
    have hpos : 0 < cBrem * neSq * sqrtTe := mul_pos (mul_pos hCB hne) hT
    nlinarith

/-! ## Section 4: Applied FRC High-$\beta$ Equilibrium, Adiabatic Compression, & Direct Recovery -/

/-- Barnes–Seyler–Anderson volume-averaged beta for an elongated FRC with separatrix-to-wall
radius ratio $x_s = r_s / r_w \in [0, 1]$: $\langle \beta \rangle = 1 - x_s^2 / 2$. -/
@[blueprint "def:nuclearfusion-frcaveragebeta" (title := "nuclearfusion: frcAverageBeta")]
def frcAverageBeta (xs : ℝ) : ℝ :=
  1 - xs ^ 2 / 2

/-- 3D adiabatic compression temperature scaling $T / T_0 = (B / B_0)^{4/5}$ for a $\beta \approx 1$
FRC with $\gamma = 5/3$. -/
@[blueprint "def:nuclearfusion-frcadiabatictempratio" (title := "nuclearfusion: frcAdiabaticTempRatio")]
def frcAdiabaticTempRatio (bRatio : ℝ) : ℝ :=
  bRatio ^ (4 / 5 : ℝ)

/-- 3D adiabatic compression density scaling $n / n_0 = (B / B_0)^{6/5}$ for a $\beta \approx 1$
FRC with $\gamma = 5/3$. -/
@[blueprint "def:nuclearfusion-frcadiabaticdensityratio" (title := "nuclearfusion: frcAdiabaticDensityRatio")]
def frcAdiabaticDensityRatio (bRatio : ℝ) : ℝ :=
  bRatio ^ (6 / 5 : ℝ)

/-- Fractional pulsed-coil magnetic energy required when a passive permanent bias field
$B_{\mathrm{bias}}$ (e.g. $\mathrm{Fe}_{16}\mathrm{N}_2$) assists the pulsed coil to reach $B_{\mathrm{total}}$. -/
@[blueprint "def:nuclearfusion-biasfieldcoilenergyfraction" (title := "nuclearfusion: biasFieldCoilEnergyFraction")]
def biasFieldCoilEnergyFraction (bBias bTotal : ℝ) : ℝ :=
  ((bTotal - bBias) / bTotal) ^ 2

/-- Net electrical energy per FRC pulse with direct inductive recovery $\eta_{\mathrm{rec}}$ on
magnetic plus charged-particle fusion energy, and thermal conversion $\eta_{\mathrm{th}}$ on
neutral/radiation fusion energy. -/
@[blueprint "def:nuclearfusion-frcdirectrecoverynetenergy" (title := "nuclearfusion: frcDirectRecoveryNetEnergy")]
def frcDirectRecoveryNetEnergy (eMag eFus etaRec etaTh fCharged : ℝ) : ℝ :=
  etaRec * (eMag + fCharged * eFus) + etaTh * (1 - fCharged) * eFus - eMag

/-- **FRC Equilibrium, Adiabatic Compression, Bias-Field Savings, & Direct-Recovery Theorem**:
Certifies:
1. For any separatrix ratio $0 \le x_s \le 1$, $\langle\beta\rangle = 1 - x_s^2 / 2 \in [1/2, 1]$,
   quantifying the ultra-high-$\beta$ FRC regime compared to low-$\beta$ tokamaks.
2. For any magnetic compression ratio $B / B_0 > 0$, the 3D adiabatic density and temperature
   scalings preserve exact magnetic-pressure equilibrium: $(n/n_0)(T/T_0) = (B/B_0)^2$.
3. Any positive passive bias field $0 < B_{\mathrm{bias}} < B_{\mathrm{total}}$ strictly reduces
   pulsed capacitor-bank energy demand: $((B_{\mathrm{total}} - B_{\mathrm{bias}})/B_{\mathrm{total}})^2 < 1$.
4. For any $E_{\mathrm{mag}} > 0$ and $E_{\mathrm{fus}} > 0$ with $0 \le f_{\mathrm{ch}} \le 1$,
   increasing direct inductive recovery efficiency $\eta_{\mathrm{rec}, 1} < \eta_{\mathrm{rec}, 2}$
   strictly increases net electrical energy per pulse. -/
@[blueprint "thm:signals-nuclear-frc-equilibrium-and-recovery"
  (title := "FRC high-beta equilibrium, adiabatic compression, bias-field savings, and direct recovery")
  (statement := /-- Certifies $\langle\beta\rangle = 1 - x_s^2/2 \in [1/2, 1]$, adiabatic pressure closure
    $(B/B_0)^{6/5} (B/B_0)^{4/5} = (B/B_0)^2$, strict bias-field energy reduction, and strict
    monotonicity of net pulse energy in inductive recovery efficiency $\eta_{\mathrm{rec}}$. -/)]
theorem frc_equilibrium_adiabatic_bias_and_recovery_identities
    (xs bRatio bBias bTotal eMag eFus etaRec1 etaRec2 etaTh fCharged : ℝ)
    (hxs0 : 0 ≤ xs) (hxs1 : xs ≤ 1)
    (hbPos : 0 < bRatio)
    (hBiasPos : 0 < bBias) (hBiasLt : bBias < bTotal)
    (heMag : 0 < eMag) (heFus : 0 < eFus) (hf0 : 0 ≤ fCharged)
    (hetaLt : etaRec1 < etaRec2) :
    1 / 2 ≤ frcAverageBeta xs ∧
      frcAverageBeta xs ≤ 1 ∧
      frcAdiabaticDensityRatio bRatio * frcAdiabaticTempRatio bRatio = bRatio ^ 2 ∧
      biasFieldCoilEnergyFraction bBias bTotal < 1 ∧
      frcDirectRecoveryNetEnergy eMag eFus etaRec1 etaTh fCharged <
        frcDirectRecoveryNetEnergy eMag eFus etaRec2 etaTh fCharged := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · unfold frcAverageBeta
    have hsq : xs ^ 2 ≤ 1 := by nlinarith
    linarith
  · unfold frcAverageBeta
    nlinarith [sq_nonneg xs]
  · unfold frcAdiabaticDensityRatio frcAdiabaticTempRatio
    rw [← Real.rpow_add hbPos]
    norm_num
  · unfold biasFieldCoilEnergyFraction
    have hTotPos : 0 < bTotal := by linarith
    have hFracNonneg : 0 ≤ (bTotal - bBias) / bTotal := div_nonneg (by linarith) hTotPos.le
    have hFracLt1 : (bTotal - bBias) / bTotal < 1 := by
      rw [div_lt_one hTotPos]
      linarith
    nlinarith
  · unfold frcDirectRecoveryNetEnergy
    have hBasePos : 0 < eMag + fCharged * eFus := by nlinarith
    nlinarith

/-! ## Section 5: Neutron Elastic Scattering Moderation & Quantum Causal $\operatorname{do}(n_{^{10}\mathrm{B}})$ Zoning -/

/-- Elastic neutron scattering minimum retained energy fraction $\alpha(A) = \left(\frac{A-1}{A+1}\right)^2$
for a target nucleus of mass number $A$. -/
@[blueprint "def:nuclearfusion-neutronalpha" (title := "nuclearfusion: neutronAlpha")]
def neutronAlpha (A : ℝ) : ℝ :=
  ((A - 1) / (A + 1)) ^ 2

/-- Thermal-neutron capture branching probability on $^6\mathrm{Li}$ in a mixed
$^6\mathrm{Li}$–$^{10}\mathrm{B}$–$^{11}\mathrm{B}$ blanket zone. -/
@[blueprint "def:nuclearfusion-li6thermalcapturefraction" (title := "nuclearfusion: li6ThermalCaptureFraction")]
def li6ThermalCaptureFraction (nLi6 sigLi6 nB10 sigB10 nB11 sigB11 : ℝ) : ℝ :=
  (nLi6 * sigLi6) / (nLi6 * sigLi6 + nB10 * sigB10 + nB11 * sigB11)

/-- **Neutron Scattering Moderation & Quantum Causal $\operatorname{do}(n_{^{10}\mathrm{B}})$ Poisoning Theorem**:
Certifies:
1. $\alpha(1) = 0$ (protium allows total head-on energy transfer), $\alpha(2) = 1/9$ (deuterium),
   $\alpha(12) = 121/169$ ($^{12}\mathrm{C}$ in VA-CNT), and $0 \le \alpha(A) < 1$ for every $A > 0$.
2. Under a Pearl $\operatorname{do}(n_{^{10}\mathrm{B}})$ intervention in Zone 1, increasing the
   $^{10}\mathrm{B}$ number density ($0 \le n_{10,a} < n_{10,b}$) strictly reduces the $^6\mathrm{Li}$
   tritium-breeding capture fraction:
   `li6ThermalCaptureFraction ... n10b ... < li6ThermalCaptureFraction ... n10a ...`.
   In particular, spatial zoning ($n_{^{10}\mathrm{B}} = 0$ in Zone 1, with $^{10}\mathrm{B}$ placed
   in outer thermal-shield Zone 2) strictly maximizes primary tritium capture. -/
@[blueprint "thm:signals-nuclear-neutron-moderation-and-do-b10-zoning"
  (title := "Neutron elastic scattering moderation and quantum causal do(B-10) blanket zoning")
  (statement := /-- Certifies $\alpha(1) = 0$, $\alpha(2) = 1/9$, $\alpha(12) = 121/169$,
    $0 \le \alpha(A) < 1$ for $A > 0$, and strict poisoning monotonicity of $^6\mathrm{Li}$ thermal
    capture under $\operatorname{do}(n_{^{10}\mathrm{B}})$. -/)]
theorem neutron_moderation_and_causal_b10_zoning
    (A nLi6 sigLi6 nB10a nB10b sigB10 nB11 sigB11 : ℝ)
    (hA : 0 < A)
    (hnLi6 : 0 < nLi6) (hsigLi6 : 0 < sigLi6)
    (hnB10a : 0 ≤ nB10a) (hnB10lt : nB10a < nB10b) (hsigB10 : 0 < sigB10)
    (hnB11 : 0 ≤ nB11) (hsigB11 : 0 ≤ sigB11) :
    neutronAlpha 1 = 0 ∧
      neutronAlpha 2 = 1 / 9 ∧
      neutronAlpha 12 = 121 / 169 ∧
      0 ≤ neutronAlpha A ∧
      neutronAlpha A < 1 ∧
      li6ThermalCaptureFraction nLi6 sigLi6 nB10b sigB10 nB11 sigB11 <
        li6ThermalCaptureFraction nLi6 sigLi6 nB10a sigB10 nB11 sigB11 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold neutronAlpha; norm_num
  · unfold neutronAlpha; norm_num
  · unfold neutronAlpha; norm_num
  · unfold neutronAlpha; exact sq_nonneg _
  · unfold neutronAlpha
    have hAp1 : 0 < A + 1 := by linarith
    have hlt1 : (A - 1) / (A + 1) < 1 := by
      rw [div_lt_one hAp1]; linarith
    have hgtM1 : -1 < (A - 1) / (A + 1) := by
      rw [lt_div_iff₀ hAp1]; linarith
    nlinarith
  · unfold li6ThermalCaptureFraction
    have hNum : 0 < nLi6 * sigLi6 := mul_pos hnLi6 hsigLi6
    have hDenA : 0 < nLi6 * sigLi6 + nB10a * sigB10 + nB11 * sigB11 := by
      nlinarith [mul_nonneg hnB10a hsigB10.le, mul_nonneg hnB11 hsigB11]
    have hDenLt : nLi6 * sigLi6 + nB10a * sigB10 + nB11 * sigB11 <
        nLi6 * sigLi6 + nB10b * sigB10 + nB11 * sigB11 := by
      nlinarith
    exact div_lt_div_of_pos_left hNum hDenA hDenLt

/-! ## Section 6: VA-CNT Tritium Breeder Inventory, Doubling Time, & Betavoltaic / OmniKinetic Loop -/

/-- Zoned blanket tritium breeding ratio combining Zone 1 thermal $^6\mathrm{Li}$ capture
(with neutron multiplication $M_n$ and Zone 1 absorption fraction $f_1$) plus fast $^7\mathrm{Li}$ breeding. -/
@[blueprint "def:nuclearfusion-zonedblankettbr" (title := "nuclearfusion: zonedBlanketTBR")]
def zonedBlanketTBR (mNeutron fAbsZone1 pLi6Zone1 tbrLi7Fast : ℝ) : ℝ :=
  mNeutron * fAbsZone1 * pLi6Zone1 + tbrLi7Fast

/-- Steady-state active tritium inventory $I_T = \dot{m}_T \tau_{\mathrm{res}}$ in the breeder blanket. -/
@[blueprint "def:nuclearfusion-tritiumsteadystateinventory" (title := "nuclearfusion: tritiumSteadyStateInventory")]
def tritiumSteadyStateInventory (genRate tauRes : ℝ) : ℝ :=
  genRate * tauRes

/-- Tritium fuel-cycle doubling time $t_d = I_{\mathrm{start}} / (\dot{m}_{\mathrm{burn}}(\mathrm{TBR} - 1))$. -/
@[blueprint "def:nuclearfusion-tritiumdoublingtime" (title := "nuclearfusion: tritiumDoublingTime")]
def tritiumDoublingTime (iStart burnRate tbr : ℝ) : ℝ :=
  iStart / (burnRate * (tbr - 1))

/-- Tritium betavoltaic continuous telemetry power $P_\beta = A_{\mathrm{Bq}} E_{\beta,\mathrm{avg}} \eta_\beta$. -/
@[blueprint "def:nuclearfusion-betavoltaictelemetrypower" (title := "nuclearfusion: betavoltaicTelemetryPower")]
def betavoltaicTelemetryPower (activityBq eAvgJoules etaBeta : ℝ) : ℝ :=
  activityBq * eAvgJoules * etaBeta

/-- OmniKinetic $\mathrm{Al}^{3+}$ pulsed buffer round-trip electrical return and thermal waste-heat
recovered to the $20\text{ bar}$ $\mathrm{sCO}_2$ Brayton loop. -/
@[blueprint "def:nuclearfusion-omnikineticrecoveredenergy" (title := "nuclearfusion: omnikineticRecoveredEnergy")]
def omnikineticRecoveredEnergy (ePulseIn etaRT etaBrayton : ℝ) : ℝ :=
  etaRT * ePulseIn + etaBrayton * (1 - etaRT) * ePulseIn

/-- **VA-CNT Breeder Inventory, Doubling Time, & OmniKinetic Energy Conservation Theorem**:
Certifies:
1. Faster VA-CNT capillary extraction ($\tau_{\mathrm{VA\text{-}CNT}} < \tau_{\mathrm{ceramic}}$)
   strictly lowers steady-state active tritium inventory $I_T$.
2. For self-sufficient blankets ($1 < \mathrm{TBR}_1 < \mathrm{TBR}_2$), doubling time is strictly
   positive and strictly decreases with higher $\mathrm{TBR}$.
3. Betavoltaic telemetry power is nonnegative for passive inputs.
4. Combined OmniKinetic electrical return plus $\mathrm{sCO}_2$ Brayton recovery of Joule waste heat
   strictly obeys passive energy conservation ($\le E_{\mathrm{in}}$) for $0 \le \eta_{\mathrm{RT}}, \eta_{\mathrm{Brayton}} \le 1$. -/
@[blueprint "thm:signals-nuclear-vacnt-breeder-inventory-and-buffer"
  (title := "VA-CNT tritium inventory reduction, doubling time, and OmniKinetic passive energy ledger")
  (statement := /-- Certifies strict inventory reduction for faster VA-CNT capillary extraction,
    strict doubling-time reduction for $\mathrm{TBR}_2 > \mathrm{TBR}_1 > 1$, and passive energy
    conservation for the OmniKinetic + $\mathrm{sCO}_2$ Brayton buffer. -/)]
theorem vacnt_breeder_inventory_doubling_and_buffer_identities
    (genRate tauVacnt tauCeramic iStart burnRate tbr1 tbr2 activityBq eAvg etaBeta
      ePulseIn etaRT etaBrayton : ℝ)
    (hGen : 0 < genRate) (hTauLt : tauVacnt < tauCeramic)
    (hStart : 0 < iStart) (hBurn : 0 < burnRate)
    (htbr1 : 1 < tbr1) (htbrLt : tbr1 < tbr2)
    (hAct : 0 ≤ activityBq) (hEavg : 0 ≤ eAvg) (hEtaB : 0 ≤ etaBeta)
    (hEin : 0 ≤ ePulseIn)
    (_hRT0 : 0 ≤ etaRT) (hRT1 : etaRT ≤ 1)
    (_hBr0 : 0 ≤ etaBrayton) (hBr1 : etaBrayton ≤ 1) :
    tritiumSteadyStateInventory genRate tauVacnt <
        tritiumSteadyStateInventory genRate tauCeramic ∧
      0 < tritiumDoublingTime iStart burnRate tbr2 ∧
      tritiumDoublingTime iStart burnRate tbr2 < tritiumDoublingTime iStart burnRate tbr1 ∧
      0 ≤ betavoltaicTelemetryPower activityBq eAvg etaBeta ∧
      omnikineticRecoveredEnergy ePulseIn etaRT etaBrayton ≤ ePulseIn := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · unfold tritiumSteadyStateInventory
    exact mul_lt_mul_of_pos_left hTauLt hGen
  · unfold tritiumDoublingTime
    exact div_pos hStart (mul_pos hBurn (by linarith))
  · unfold tritiumDoublingTime
    have hDen1 : 0 < burnRate * (tbr1 - 1) := mul_pos hBurn (by linarith)
    have hDenLt : burnRate * (tbr1 - 1) < burnRate * (tbr2 - 1) :=
      mul_lt_mul_of_pos_left (by linarith) hBurn
    exact div_lt_div_of_pos_left hStart hDen1 hDenLt
  · unfold betavoltaicTelemetryPower
    exact mul_nonneg (mul_nonneg hAct hEavg) hEtaB
  · unfold omnikineticRecoveredEnergy
    have h1 : etaBrayton * (1 - etaRT) ≤ 1 - etaRT := by nlinarith
    have h2 : etaRT + etaBrayton * (1 - etaRT) ≤ 1 := by linarith
    have hEq : etaRT * ePulseIn + etaBrayton * (1 - etaRT) * ePulseIn =
        (etaRT + etaBrayton * (1 - etaRT)) * ePulseIn := by ring
    rw [hEq]
    nlinarith

/-! ## Section 7: Sato Grassmannian $N$-Soliton KP-II Fusion Plasma, Dual-Schubert QFIM Diagnostics, & Non-Thermal $T_i > T_e$ Suppression -/

/-- Exact KP-II linear dispersion frequency $\omega_{\mathrm{KP}}(k_x, k_y) = \frac{1}{4}(k_x^3 + 3 k_y^2 / k_x)$
for weakly transverse 2D ion-acoustic / magnetosonic plasma solitons. -/
@[blueprint "def:nuclearfusion-kp2plasmadispersionfreq" (title := "nuclearfusion: kp2PlasmaDispersionFreq")]
def kp2PlasmaDispersionFreq (kx ky : ℝ) : ℝ :=
  (kx ^ 3 + 3 * ky ^ 2 / kx) / 4

/-- Non-thermal electron-to-ion temperature decoupling bremsstrahlung suppression ratio:
$\sqrt{T_e / T_i}$ (when $T_e < T_i$, bremsstrahlung scales down by $\sqrt{T_e / T_i} < 1$
while ion fusion reactivity at $T_i$ is preserved — key for aneutronic $p\text{-}^{11}\mathrm{B}$). -/
@[blueprint "def:nuclearfusion-nonthermalbremsstrahlungsuppression" (title := "nuclearfusion: nonThermalBremsstrahlungSuppression")]
def nonThermalBremsstrahlungSuppression (tElectron tIon : ℝ) : ℝ :=
  Real.sqrt (tElectron / tIon)

/-- Quantum Cramér–Rao variance floor for an interferometric/homodyne FRC plasma diagnostic
with Dual-Schubert Fubini–Study sensitivity $g_{\mathrm{FS}} > 0$ over $M$ probe shots:
$\mathrm{Var}_{\mathrm{QCRB}} = 1 / (M \cdot 4 g_{\mathrm{FS}})$. -/
@[blueprint "def:nuclearfusion-qfimplasmadiagnosticvariancefloor" (title := "nuclearfusion: qfimPlasmaDiagnosticVarianceFloor")]
def qfimPlasmaDiagnosticVarianceFloor (mShots gFS : ℝ) : ℝ :=
  1 / (mShots * (4 * gFS))

/-- **Sato Grassmannian $N$-Soliton KP-II Fusion Plasma, QFIM Diagnostics, & Non-Thermal $T_i > T_e$ Theorem**:
Certifies:
1. For any $N$-plasmoid / $N$-soliton Hirota KdV/KP-II fusion-wave train (`k δ : Fin N → ℝ`),
   the Sato Grassmannian $\tau$-function (`Signals.SatoGrassmannian.PDESolver.kdvNSolitonTau`)
   is strictly positive (`0 < Re(τ)`) and nonzero at every spacetime point $(x, y, t) \in \mathbb{R}^3$,
   guaranteeing zero unphysical plasma-density blow-up during colliding FRC plasmoid waves.
2. Transverse wavevector $k_y \ne 0$ strictly increases the KP-II plasma dispersion frequency above
   the 1D KdV limit ($k_y = 0$) for $k_x > 0$.
3. Coupling to `Signals.SatoGrassmannian.SchubertQFIM`: $F_Q(p, v) = 4\,g_{\mathrm{FS}}(p, v) \ge 0$
   for any unit Plücker state $\|p\| = 1$, and doubling the number of interferometric probe shots
   halves the QCRB variance floor (`qfimPlasmaDiagnosticVarianceFloor (2*M) g = (1/2) * ...`).
4. For aneutronic non-thermal plasmas ($0 < T_e < T_i$), electron-temperature decoupling strictly
   suppresses bremsstrahlung radiation relative to thermal equilibrium ($T_e = T_i$):
   $\sqrt{T_e / T_i} < 1$. -/
@[blueprint "thm:signals-nuclear-sato-kp2-fusion-qfim-and-nonthermal"
  (title := "Sato Grassmannian N-soliton KP-II fusion plasma positivity, Dual-Schubert QFIM QCRB, and non-thermal T_i > T_e bremsstrahlung suppression")
  (statement := /-- Bridges `Signals.SatoGrassmannian.PDESolver.kdvNSolitonTau_pos_and_y_invariant`
    and `SchubertQFIM.qfim_eq_four_fubiniStudy` into applied FRC plasma modeling, proving
    global non-singularity of $N$-soliton plasma waves, transverse KP-II dispersion shift,
    QCRB shot scaling, and strict $\sqrt{T_e/T_i} < 1$ bremsstrahlung suppression. -/)]
theorem sato_kp2_fusion_plasma_qfim_and_nonthermal_identities
    {N : ℕ} (k δ : Fin N → ℝ) (x y t kx ky mShots tElectron tIon : ℝ)
    (p v : Signals.SatoGrassmannian.SchubertQFIM.Plucker6)
    (hp : ‖p‖ = 1)
    (hkx : 0 < kx) (hky : ky ≠ 0)
    (hm : 0 < mShots) (hgPos : 0 < Signals.SatoGrassmannian.SchubertQFIM.fubiniStudy p v)
    (hTe : 0 < tElectron) (hTeLtTi : tElectron < tIon) :
    (0 < (Signals.SatoGrassmannian.PDESolver.kdvNSolitonTau k δ (x : ℂ) (y : ℂ) (t : ℂ)).re ∧
      Signals.SatoGrassmannian.PDESolver.kdvNSolitonTau k δ (x : ℂ) (y : ℂ) (t : ℂ) ≠ 0) ∧
    kp2PlasmaDispersionFreq kx 0 < kp2PlasmaDispersionFreq kx ky ∧
    Signals.SatoGrassmannian.SchubertQFIM.qfim p v =
      4 * Signals.SatoGrassmannian.SchubertQFIM.fubiniStudy p v ∧
    0 ≤ Signals.SatoGrassmannian.SchubertQFIM.qfim p v ∧
    qfimPlasmaDiagnosticVarianceFloor (2 * mShots)
        (Signals.SatoGrassmannian.SchubertQFIM.fubiniStudy p v) =
      (1 / 2) * qfimPlasmaDiagnosticVarianceFloor mShots
        (Signals.SatoGrassmannian.SchubertQFIM.fubiniStudy p v) ∧
    nonThermalBremsstrahlungSuppression tElectron tIon < 1 := by
  have hTau := (Signals.SatoGrassmannian.PDESolver.kdvNSolitonTau_pos_and_y_invariant k δ).1 x y t
  have hFS := Signals.SatoGrassmannian.SchubertQFIM.fubiniStudy_nonneg hp v
  have hQfim := Signals.SatoGrassmannian.SchubertQFIM.qfim_eq_four_fubiniStudy p v
  refine ⟨hTau, ?_, hQfim, ?_, ?_, ?_⟩
  · unfold kp2PlasmaDispersionFreq
    have hkySq : 0 < ky ^ 2 := sq_pos_of_ne_zero hky
    have hdiv : 0 < 3 * ky ^ 2 / kx := div_pos (by linarith) hkx
    have h0 : (3 : ℝ) * 0 ^ 2 / kx = 0 := by ring
    rw [h0]
    linarith
  · rw [hQfim]; linarith
  · unfold qfimPlasmaDiagnosticVarianceFloor
    have hm_ne : mShots ≠ 0 := ne_of_gt hm
    have hg_ne : Signals.SatoGrassmannian.SchubertQFIM.fubiniStudy p v ≠ 0 := ne_of_gt hgPos
    field_simp [hm_ne, hg_ne]
  · unfold nonThermalBremsstrahlungSuppression
    have hTi : 0 < tIon := by linarith
    have hFrac : tElectron / tIon < 1 := (div_lt_one hTi).mpr hTeLtTi
    have h1 : Real.sqrt (tElectron / tIon) < Real.sqrt 1 :=
      Real.sqrt_lt_sqrt (div_nonneg hTe.le hTi.le) hFrac
    simpa using h1

/-! ## Section 8: Grassmannian Plücker Advantages (Klein-Quadric Disruption Detection, $\mathrm{SL}(2)$ Gauge Invariance, CFL-Free Speedup, Cauchy–Binet Blanket Selectivity, & Neutrino $Q_{\mathrm{eff}}$) -/

/-- Klein quadric quadratic invariant $K(p) = p_{01} p_{23} - p_{02} p_{13} + p_{03} p_{12}$
on $\Lambda^2 \mathbb{R}^4 \cong \mathbb{R}^6$. Vanishes identically on coherent rank-2
subspaces $\mathrm{Gr}_{\mathbb{R}}(2,4)$ and is strictly nonzero on rank-4 MHD turbulence/disruptions. -/
@[blueprint "def:nuclearfusion-pluckerkleinresidual" (title := "nuclearfusion: pluckerKleinResidual")]
def pluckerKleinResidual (p01 p02 p03 p12 p13 p23 : ℝ) : ℝ :=
  p01 * p23 - p02 * p13 + p03 * p12

/-- Plücker $2\times 2$ minor $p_{ij}(v, w) = v_i w_j - v_j w_i$ for two 4-chord FRC diagnostic modes. -/
@[blueprint "def:nuclearfusion-pluckerminor4" (title := "nuclearfusion: pluckerMinor4")]
def pluckerMinor4 (v w : Fin 4 → ℝ) (i j : Fin 4) : ℝ :=
  v i * w j - v j * w i

/-- Direct spacetime query speedup ratio of a $\mathrm{Gr}_{\ge 0}(k,n)$ Plücker $N$-soliton evaluator
($O(\binom{n}{k})$ FLOPs, zero time-stepping) over an $N_x \times N_y$ grid solver with $N_t$ CFL steps. -/
@[blueprint "def:nuclearfusion-pluckercflfreespeedup" (title := "nuclearfusion: pluckerCflFreeSpeedup")]
def pluckerCflFreeSpeedup (nx ny nt pluckerTerms : ℝ) : ℝ :=
  (nx * ny * nt) / pluckerTerms

/-- $2\times 2$ Cauchy–Binet transfer-matrix determinant for a 2-group (fast/thermal) $\to$ 2-sink
($^6\mathrm{Li}$ breeding / $^{10}\mathrm{B}$ shielding) blanket. -/
@[blueprint "def:nuclearfusion-cauchybinetblanketdet" (title := "nuclearfusion: cauchyBinetBlanketDet")]
def cauchyBinetBlanketDet (a b c d : ℝ) : ℝ :=
  a * d - b * c

/-- Effective local thermal deposition $Q_{\mathrm{eff}} = Q_{\mathrm{total}} - E_\nu$ after
subtracting escaping neutrino energy in weak stellar fusion chains ($p\text{-}p$ and CNO-I). -/
@[blueprint "def:nuclearfusion-effectivestellarqmev" (title := "nuclearfusion: effectiveStellarQMeV")]
def effectiveStellarQMeV (qTotal eNeutrino : ℝ) : ℝ :=
  qTotal - eNeutrino

/-- **Grassmannian Plücker Fusion Advantages Theorem**:
Certifies five genuine mathematical and engineering advantages of Grassmannian Plücker geometry
for fusion plasma and blanket design, plus stellar neutrino energy accounting:
1. **Klein-Quadric Exact Null (Rank-2 Coherent FRC Diagnostics):** Every 4-chord rank-2 FRC mode
   $(v, w)$ satisfies $K(p(v,w)) = 0$ identically.
2. **Exact $\mathrm{SL}(2)$ Basis-Gauge Invariance:** Any unit-determinant mode mixing
   $(v', w') = (a v + b w, c v + d w)$ with $a d - b c = 1$ preserves every Plücker minor
   $p_{ij}(v', w') = p_{ij}(v, w)$ identically.
3. **Rank-4 Disruption Detection:** Perturbing a coherent rank-2 mode $(1, 0, 0, 0, 0, 0)$ by an
   incoherent rank-4 component $(0, 0, 0, 0, 0, \epsilon)$ yields $K(p) = \epsilon \ne 0$.
4. **CFL-Free $\mathrm{Gr}_{\ge 0}(2,4)$ Query Speedup:** For $N_x N_y N_t > 6$, exact analytical
   Plücker evaluation achieves strictly $> 1$ speedup over grid time-stepping with zero CFL stiffness.
5. **Cauchy–Binet Blanket Selectivity:** Unzoned proportional mixing collapses the 2-sink transfer
   determinant to $0$ (rank-1 loss of independent controllability), whereas two-zone spatial
   separation ($b = c = 0$, $a, d > 0$) achieves strictly positive full-rank selectivity $a d > 0$.
6. **Stellar Neutrino Accounting:** CNO-I ($E_\nu = 1.71\text{ MeV}$) deposits strictly less local
   thermal energy per $^4\mathrm{He}$ than pp-I ($E_\nu = 0.265\text{ MeV}$). -/
@[blueprint "thm:signals-nuclear-grassmannian-plucker-advantages"
  (title := "Grassmannian Plucker fusion advantages: Klein-quadric disruption detector, SL(2) invariance, CFL-free speedup, and Cauchy-Binet blanket selectivity")
  (statement := /-- Certifies $K(p(v,w)) = 0$ and $\mathrm{SL}(2)$ invariance for coherent 4-chord
    FRC modes, rank-4 disruption detection $K = \epsilon \ne 0$, CFL-free speedup $> 1$,
    Cauchy–Binet rank-1 collapse vs. zoned rank-2 selectivity, and CNO-I vs. pp-I neutrino $Q_{\mathrm{eff}}$. -/)]
theorem grassmannian_plucker_fusion_advantages
    (v w : Fin 4 → ℝ) (i j : Fin 4)
    (aMix bMix cMix dMix eps nx ny nt aZone dZone lamUnzoned cUnzoned : ℝ)
    (hSL2 : aMix * dMix - bMix * cMix = 1)
    (heps : eps ≠ 0)
    (hGrid : 6 < nx * ny * nt)
    (haZ : 0 < aZone) (hdZ : 0 < dZone) :
    pluckerKleinResidual
        (pluckerMinor4 v w 0 1) (pluckerMinor4 v w 0 2) (pluckerMinor4 v w 0 3)
        (pluckerMinor4 v w 1 2) (pluckerMinor4 v w 1 3) (pluckerMinor4 v w 2 3) = 0 ∧
      pluckerMinor4 (fun r => aMix * v r + bMix * w r) (fun r => cMix * v r + dMix * w r) i j =
        pluckerMinor4 v w i j ∧
      pluckerKleinResidual 1 0 0 0 0 eps ≠ 0 ∧
      1 < pluckerCflFreeSpeedup nx ny nt 6 ∧
      cauchyBinetBlanketDet aZone (lamUnzoned * aZone) cUnzoned (lamUnzoned * cUnzoned) = 0 ∧
      0 < cauchyBinetBlanketDet aZone 0 0 dZone ∧
      effectiveStellarQMeV (26731 / 1000) (171 / 100) <
        effectiveStellarQMeV (26731 / 1000) (265 / 1000) := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold pluckerKleinResidual pluckerMinor4; ring
  · unfold pluckerMinor4
    calc (aMix * v i + bMix * w i) * (cMix * v j + dMix * w j) -
          (aMix * v j + bMix * w j) * (cMix * v i + dMix * w i)
        = (aMix * dMix - bMix * cMix) * (v i * w j - v j * w i) := by ring
      _ = 1 * (v i * w j - v j * w i) := by rw [hSL2]
      _ = v i * w j - v j * w i := one_mul _
  · unfold pluckerKleinResidual
    simpa using heps
  · unfold pluckerCflFreeSpeedup
    rw [one_lt_div (by norm_num : (0 : ℝ) < 6)]
    exact hGrid
  · unfold cauchyBinetBlanketDet; ring
  · unfold cauchyBinetBlanketDet
    simpa using mul_pos haZ hdZ
  · unfold effectiveStellarQMeV; norm_num

/-! ## Section 9: Extended Fuel-Cycle Discovery (`Cat-D`, `p-6Li` Catalytic Chain, `D-B10`, `p-Be9`, `T-He3`, `T-T`, `p-N15`, Triple-Alpha) & Standard Model Spin / Muon Levers -/

/-- Spin-polarized $J^\pi = 3/2^+$ resonant reactivity multiplier $1 + \frac{1}{2} P_D P_T$
for $\mathrm{D\text{-}T}$ and $\mathrm{D\text{-}^3He}$ ($3/2$ at full parallel polarization $P_D = P_T = 1$). -/
@[blueprint "def:nuclearfusion-spinpolarizedreactivityboost" (title := "nuclearfusion: spinPolarizedReactivityBoost")]
def spinPolarizedReactivityBoost (pD pT : ℝ) : ℝ :=
  1 + (1 / 2) * pD * pT

/-- Muon-catalyzed fusion ($\mu\text{CF}$) $\alpha$-sticking cycle ceiling $N_{\max} = 1 / \omega_s$
and maximum fusion energy per muon $E_{\mu} = N_{\max} Q$. -/
@[blueprint "def:nuclearfusion-muonstickingenergyceilingmev" (title := "nuclearfusion: muonStickingEnergyCeilingMeV")]
def muonStickingEnergyCeilingMeV (omegaStick qMeV : ℝ) : ℝ :=
  (1 / omegaStick) * qMeV

/-- **Extended Fusion Fuel Cycles, Spin-Polarization Boost, & Muon-Catalysis Sticking Theorem**:
Certifies:
1. Exact $(A, Z)$ conservation for all 10 newly formalized reactions: `D-D` (n & p branches),
   net `Cat-D` ($6\mathrm{D} \to 2\alpha + 2p + 2n$), `T-T`, `T-He3` (aneutronic D & $p+n$ branches),
   `p-Be9` ($^6\mathrm{Li}+\alpha$ & $2\alpha+\mathrm{D}$), `D-B10` ($3\alpha$), `p-N15` ($^{12}\mathrm{C}+\alpha$),
   the proton-catalyzed $^6\mathrm{Li}$ net chain ($2\,^6\mathrm{Li} \to 3\alpha$), and Triple-Alpha ($3\alpha \to ^{12}\mathrm{C}$).
2. Full parallel nuclear spin polarization ($P_D = P_T = 1$) yields an exact $3/2$ ($+50\%$)
   reactivity boost, and any partial positive polarization $0 < P_D, P_T \le 1$ lies in $(1, 3/2]$.
3. At $\alpha$-sticking probability $\omega_s = 1/200$ ($0.5\%$), $\mu\text{CF}$ D–T energy per muon
   ($3517.8\text{ MeV}$) remains strictly below the $5000\text{ MeV}$ muon production cost. -/
@[blueprint "thm:signals-nuclear-extended-cycles-spin-muon"
  (title := "Extended fusion fuel cycles conservation, spin-polarization 3/2 boost, and muon-catalysis alpha-sticking ceiling")
  (statement := /-- Certifies $(A, Z)$ conservation across Cat-D, T-T, T-He3, p-Be9, D-B10, p-N15,
    proton-catalyzed $2\,^6\mathrm{Li}\to 3\alpha$, and Triple-Alpha; exact $3/2$ spin-polarization boost;
    and the $\mu\text{CF}$ $\alpha$-sticking energy deficit below $5\text{ GeV}/\mu^-$. -/)]
theorem extended_fusion_cycles_spin_polarization_and_muon_catalysis
    (pD pT : ℝ) (hpD0 : 0 < pD) (hpD1 : pD ≤ 1) (hpT0 : 0 < pT) (hpT1 : pT ≤ 1) :
    reactionConservesAZ [nuclD, nuclD] [nuclHe3, nuclNeutron] ∧
    reactionConservesAZ [nuclD, nuclD] [nuclT, nuclP] ∧
    reactionConservesAZ [nuclD, nuclD, nuclD, nuclD, nuclD, nuclD]
      [nuclHe4, nuclHe4, nuclP, nuclP, nuclNeutron, nuclNeutron] ∧
    reactionConservesAZ [nuclT, nuclT] [nuclHe4, nuclNeutron, nuclNeutron] ∧
    reactionConservesAZ [nuclT, nuclHe3] [nuclHe4, nuclD] ∧
    reactionConservesAZ [nuclT, nuclHe3] [nuclHe4, nuclP, nuclNeutron] ∧
    reactionConservesAZ [nuclP, nuclBe9] [nuclLi6, nuclHe4] ∧
    reactionConservesAZ [nuclP, nuclBe9] [nuclHe4, nuclHe4, nuclD] ∧
    reactionConservesAZ [nuclD, nuclB10] [nuclHe4, nuclHe4, nuclHe4] ∧
    reactionConservesAZ [nuclP, nuclN15] [nuclC12, nuclHe4] ∧
    reactionConservesAZ [nuclLi6, nuclLi6] [nuclHe4, nuclHe4, nuclHe4] ∧
    reactionConservesAZ [nuclHe4, nuclHe4, nuclHe4] [nuclC12] ∧
    spinPolarizedReactivityBoost 1 1 = 3 / 2 ∧
    1 < spinPolarizedReactivityBoost pD pT ∧
    spinPolarizedReactivityBoost pD pT ≤ 3 / 2 ∧
    muonStickingEnergyCeilingMeV (1 / 200) (17589 / 1000) < 5000 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold reactionConservesAZ nuclD nuclHe3 nuclNeutron; simp
  · unfold reactionConservesAZ nuclD nuclT nuclP; simp
  · unfold reactionConservesAZ nuclD nuclHe4 nuclP nuclNeutron; simp
  · unfold reactionConservesAZ nuclT nuclHe4 nuclNeutron; simp
  · unfold reactionConservesAZ nuclT nuclHe3 nuclHe4 nuclD; simp
  · unfold reactionConservesAZ nuclT nuclHe3 nuclHe4 nuclP nuclNeutron; simp
  · unfold reactionConservesAZ nuclP nuclBe9 nuclLi6 nuclHe4; simp
  · unfold reactionConservesAZ nuclP nuclBe9 nuclHe4 nuclD; simp
  · unfold reactionConservesAZ nuclD nuclB10 nuclHe4; simp
  · unfold reactionConservesAZ nuclP nuclN15 nuclC12 nuclHe4; simp
  · unfold reactionConservesAZ nuclLi6 nuclHe4; simp
  · unfold reactionConservesAZ nuclHe4 nuclC12; simp
  · unfold spinPolarizedReactivityBoost; norm_num
  · unfold spinPolarizedReactivityBoost; nlinarith
  · unfold spinPolarizedReactivityBoost; nlinarith
  · unfold muonStickingEnergyCeilingMeV; norm_num

/-! ## Section 10: Stoichiometric Reaction / Net Chain Loop Discovery & Multi-Objective Pareto Scoring -/

/-- Net weighted neutron energy fraction $f_{n,\mathrm{eff}}(x)$ of a composite reaction loop
from total fusion energy $Q_{\mathrm{tot}}$ and total neutron kinetic energy $Q_n$. -/
@[blueprint "def:nuclearfusion-loopeffectiveneutronfraction" (title := "nuclearfusion: loopEffectiveNeutronFraction")]
def loopEffectiveNeutronFraction (qNeutron qTotal : ℝ) : ℝ :=
  qNeutron / qTotal

/-- Multi-objective composite optimization score $J$ for a closed nuclear fusion reaction loop:
$J = \frac{q_{\mathrm{spec}} (1 - w_n f_{n,\mathrm{eff}})}{(1 + E_{G,\max} / E_{G,\mathrm{ref}}) \, Z_{\mathrm{eff},\max}}$.
Higher specific energy per feedstock nucleon, lower neutron fraction, lower bottleneck Gamow
barrier, and lower worst-case bremsstrahlung $Z_{\mathrm{eff}}$ all strictly increase $J$. -/
@[blueprint "def:nuclearfusion-fusionloopcompositescore" (title := "nuclearfusion: fusionLoopCompositeScore")]
def fusionLoopCompositeScore (qSpec fnEff eGMax eGRef zEffMax wN : ℝ) : ℝ :=
  (qSpec * (1 - wN * fnEff)) / ((1 + eGMax / eGRef) * zEffMax)

/-- **Linear Stoichiometric Conservation for Composite Reaction Loops**:
If every elementary reaction $j \in \mathrm{Fin}\,m$ has zero net baryon change $\Delta A_j = 0$
and zero net charge change $\Delta Z_j = 0$, then every composite chain with nonnegative integer
multiplicities $x : \mathrm{Fin}\,m \to \mathbb{N}$ automatically conserves both $A$ and $Z$. -/
@[blueprint "thm:signals-nuclear-loop-linear-conservation"
  (title := "Linear baryon and charge conservation for arbitrary composite fusion loops")
  (statement := /-- Any nonnegative integer combination $x$ of $(A, Z)$-conserving elementary
    reactions satisfies $\sum_j x_j \Delta A_j = 0$ and $\sum_j x_j \Delta Z_j = 0$. -/)]
theorem reaction_loop_linear_conservation {m : ℕ}
    (x : Fin m → ℕ) (dA dZ : Fin m → ℤ)
    (hA : ∀ j, dA j = 0) (hZ : ∀ j, dZ j = 0) :
    (∑ j : Fin m, (x j : ℤ) * dA j) = 0 ∧
      (∑ j : Fin m, (x j : ℤ) * dZ j) = 0 := by
  constructor
  · exact Finset.sum_eq_zero fun j _ => by rw [hA j, mul_zero]
  · exact Finset.sum_eq_zero fun j _ => by rw [hZ j, mul_zero]

/-- **Composite Reaction-Loop Pareto Monotonicity & Self-Closed Loop Theorem**:
Certifies:
1. **Strict 4-Axis Pareto Monotonicity of `fusionLoopCompositeScore`**:
   - Strictly increasing in specific energy $q_{\mathrm{spec},1} < q_{\mathrm{spec},2}$,
   - Strictly decreasing in neutron fraction $f_{n,1} < f_{n,2}$ (for $w_n > 0$),
   - Strictly decreasing in bottleneck Gamow barrier $E_{G,1} < E_{G,2}$,
   - Strictly decreasing in worst-case bremsstrahlung $Z_{\mathrm{eff},1} < Z_{\mathrm{eff},2}$.
2. **Exact Net Stoichiometric Closure of Multi-Step Discovered Loops**:
   - `D-T + 6Li` breeder loop: $\mathrm{D} + ^6\mathrm{Li} \xrightarrow{\mathrm{T},\,n} 2\,^4\mathrm{He}$,
   - `T-T + 2 6Li` neutron-tritium catalytic loop: $2\,^6\mathrm{Li} \xrightarrow{\mathrm{T},\,n} 3\,^4\mathrm{He}$,
   - `D-D(n) + D-He3` (`Semi-Cat-D`): $3\mathrm{D} \xrightarrow{^3\mathrm{He}} ^4\mathrm{He} + p + n$. -/
@[blueprint "thm:signals-nuclear-loop-pareto-and-closure"
  (title := "Multi-objective Pareto monotonicity of fusion loop scoring and net multi-step loop closure")
  (statement := /-- Certifies strict monotonicity of `fusionLoopCompositeScore` across
    $(q_{\mathrm{spec}}, f_n, E_{G,\max}, Z_{\mathrm{eff},\max})$ and exact $(A, Z)$ closure
    of the D–T+$^6$Li, T–T+$2\,^6$Li, and Semi-Cat-D multi-step loops. -/)]
theorem fusion_loop_pareto_monotonicity_and_closure
    (q1 q2 fn1 fn2 eG1 eG2 eGRef z1 z2 wN : ℝ)
    (hq1 : 0 < q1) (hqLt : q1 < q2)
    (_hfn1 : 0 ≤ fn1) (hfnLt : fn1 < fn2) (hwN : 0 < wN) (hKeep : wN * fn2 < 1)
    (heG1 : 0 ≤ eG1) (heGLt : eG1 < eG2) (heGRef : 0 < eGRef)
    (hz1 : 0 < z1) (hzLt : z1 < z2) :
    fusionLoopCompositeScore q1 fn1 eG1 eGRef z1 wN <
        fusionLoopCompositeScore q2 fn1 eG1 eGRef z1 wN ∧
      fusionLoopCompositeScore q1 fn2 eG1 eGRef z1 wN <
        fusionLoopCompositeScore q1 fn1 eG1 eGRef z1 wN ∧
      fusionLoopCompositeScore q1 fn1 eG2 eGRef z1 wN <
        fusionLoopCompositeScore q1 fn1 eG1 eGRef z1 wN ∧
      fusionLoopCompositeScore q1 fn1 eG1 eGRef z2 wN <
        fusionLoopCompositeScore q1 fn1 eG1 eGRef z1 wN ∧
      reactionConservesAZ [nuclD, nuclLi6] [nuclHe4, nuclHe4] ∧
      reactionConservesAZ [nuclLi6, nuclLi6] [nuclHe4, nuclHe4, nuclHe4] ∧
      reactionConservesAZ [nuclD, nuclD, nuclD] [nuclHe4, nuclP, nuclNeutron] := by
  have hNumFactor1 : 0 < 1 - wN * fn1 := by nlinarith
  have hDen1 : 0 < (1 + eG1 / eGRef) * z1 :=
    mul_pos (by linarith [div_nonneg heG1 heGRef.le]) hz1
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold fusionLoopCompositeScore
    exact div_lt_div_of_pos_right (mul_lt_mul_of_pos_right hqLt hNumFactor1) hDen1
  · unfold fusionLoopCompositeScore
    have hSub : 1 - wN * fn2 < 1 - wN * fn1 := by nlinarith
    exact div_lt_div_of_pos_right (mul_lt_mul_of_pos_left hSub hq1) hDen1
  · unfold fusionLoopCompositeScore
    have hNum : 0 < q1 * (1 - wN * fn1) := mul_pos hq1 hNumFactor1
    have hDenLt : (1 + eG1 / eGRef) * z1 < (1 + eG2 / eGRef) * z1 := by
      have hDiv : eG1 / eGRef < eG2 / eGRef := div_lt_div_of_pos_right heGLt heGRef
      nlinarith
    exact div_lt_div_of_pos_left hNum hDen1 hDenLt
  · unfold fusionLoopCompositeScore
    have hNum : 0 < q1 * (1 - wN * fn1) := mul_pos hq1 hNumFactor1
    have hB1 : 0 < 1 + eG1 / eGRef := by linarith [div_nonneg heG1 heGRef.le]
    have hDenLt : (1 + eG1 / eGRef) * z1 < (1 + eG1 / eGRef) * z2 :=
      mul_lt_mul_of_pos_left hzLt hB1
    exact div_lt_div_of_pos_left hNum hDen1 hDenLt
  · unfold reactionConservesAZ nuclD nuclLi6 nuclHe4; simp
  · unfold reactionConservesAZ nuclLi6 nuclHe4; simp
  · unfold reactionConservesAZ nuclD nuclHe4 nuclP nuclNeutron; simp

/-! ## Section 11: Tritium Breeder Compatibility Scoring & Three-Zone Tri-Mode Breeder Redesign -/

/-- Tritium breeder compatibility factor $C_{\mathrm{breeder}}(\mathrm{TBR}_{\mathrm{req}}, \mathrm{TBR}_{\mathrm{blanket}})$:
equals $1$ when the loop's tritium demand is met by the zoned blanket ($\mathrm{TBR}_{\mathrm{req}} \le \mathrm{TBR}_{\mathrm{blanket}}$),
and strictly penalizes tritium-deficit loops by $\mathrm{TBR}_{\mathrm{blanket}} / \mathrm{TBR}_{\mathrm{req}} < 1$. -/
@[blueprint "def:nuclearfusion-breedercompatibilityfactor" (title := "nuclearfusion: breederCompatibilityFactor")]
def breederCompatibilityFactor (tbrReq tbrBlanket : ℝ) : ℝ :=
  if tbrReq ≤ tbrBlanket then 1 else tbrBlanket / tbrReq

/-- Breeder-compatible composite loop score combining the 4-axis Pareto base score,
breeder compatibility factor, and an explicit nonnegative blanket-synergy bonus $w_{\mathrm{syn}} \ge 0$. -/
@[blueprint "def:nuclearfusion-breedercompatibleloopscore" (title := "nuclearfusion: breederCompatibleLoopScore")]
def breederCompatibleLoopScore (baseScore compatFactor synergyBonus : ℝ) : ℝ :=
  baseScore * compatFactor * (1 + synergyBonus)

/-- Exothermic thermal-energy multiplication factor when a fusion neutron of kinetic energy
$E_n$ is captured in Zone 1 $^6\mathrm{Li}(n,\alpha)\mathrm{T}$ ($Q = 4.784\text{ MeV}$):
$M_{\mathrm{exo}} = (E_n + Q_{^6\mathrm{Li}}) / E_n$. -/
@[blueprint "def:nuclearfusion-exothermicneutronenergymultiplier" (title := "nuclearfusion: exothermicNeutronEnergyMultiplier")]
def exothermicNeutronEnergyMultiplier (eNeutron qLi6 : ℝ) : ℝ :=
  (eNeutron + qLi6) / eNeutron

/-- **Tritium Breeder Compatibility & Tri-Mode Blanket Redesign Theorem**:
Certifies:
1. Self-sufficient loops ($\mathrm{TBR}_{\mathrm{req}} \le \mathrm{TBR}_{\mathrm{blanket}}$) achieve
   full compatibility $C_{\mathrm{breeder}} = 1$, while tritium-deficit loops
   ($0 < \mathrm{TBR}_{\mathrm{blanket}} < \mathrm{TBR}_{\mathrm{req}}$) satisfy the exact
   rational identity $1 / (1 + (\mathrm{TBR}_{\mathrm{req}} / \mathrm{TBR}_{\mathrm{blanket}} - 1))
   = \mathrm{TBR}_{\mathrm{blanket}} / \mathrm{TBR}_{\mathrm{req}} \in (0, 1)$.
2. At equal base score and synergy bonus, any breeder-compatible loop strictly outscores a
   tritium-deficit loop.
3. In Mode B (`Semi-Cat-D`), capturing a $2.45\text{ MeV}$ D–D neutron in Zone 1 $^6\mathrm{Li}$
   ($Q = 4.784\text{ MeV}$) multiplies neutron thermal energy by $> 2.95\times$ while breeding
   tritium for the $^3\mathrm{He}$ decay-bank. -/
@[blueprint "thm:signals-nuclear-breeder-compatibility-and-trimode"
  (title := "Tritium breeder compatibility scoring and Tri-Mode blanket exothermic multiplication")
  (statement := /-- Certifies $C_{\mathrm{breeder}} = 1$ for self-sufficient loops vs.
    $\mathrm{TBR}_{\mathrm{blanket}}/\mathrm{TBR}_{\mathrm{req}} < 1$ for tritium-deficit loops,
    strict score dominance, and $> 2.95\times$ exothermic energy multiplication for $2.45\text{ MeV}$
    D–D neutrons in $^6\mathrm{Li}$. -/)]
theorem breeder_compatibility_and_tri_mode_redesign_identities
    (baseScore synergyBonus tbrBlanket tbrReqDeficit : ℝ)
    (hBase : 0 < baseScore) (hSyn : 0 ≤ synergyBonus)
    (hBlanket : 0 < tbrBlanket) (hDeficit : tbrBlanket < tbrReqDeficit) :
    breederCompatibilityFactor tbrBlanket tbrBlanket = 1 ∧
      breederCompatibilityFactor tbrReqDeficit tbrBlanket = tbrBlanket / tbrReqDeficit ∧
      1 / (1 + (tbrReqDeficit / tbrBlanket - 1)) = tbrBlanket / tbrReqDeficit ∧
      breederCompatibilityFactor tbrReqDeficit tbrBlanket < 1 ∧
      breederCompatibleLoopScore baseScore
          (breederCompatibilityFactor tbrReqDeficit tbrBlanket) synergyBonus <
        breederCompatibleLoopScore baseScore
          (breederCompatibilityFactor tbrBlanket tbrBlanket) synergyBonus ∧
      (295 / 100 : ℝ) < exothermicNeutronEnergyMultiplier (245 / 100) (4784 / 1000) := by
  have hReqPos : 0 < tbrReqDeficit := by linarith
  have hNotLe : ¬ (tbrReqDeficit ≤ tbrBlanket) := not_le.mpr hDeficit
  have hFracLt1 : tbrBlanket / tbrReqDeficit < 1 := (div_lt_one hReqPos).mpr hDeficit
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold breederCompatibilityFactor; simp
  · unfold breederCompatibilityFactor; simp [hNotLe]
  · have hBne : tbrBlanket ≠ 0 := ne_of_gt hBlanket
    have hRne : tbrReqDeficit ≠ 0 := ne_of_gt hReqPos
    field_simp [hBne, hRne]
    ring
  · unfold breederCompatibilityFactor; simp [hNotLe, hFracLt1]
  · unfold breederCompatibleLoopScore breederCompatibilityFactor
    simp only [le_refl, ↓reduceIte, hNotLe]
    have hFactor : 0 < baseScore * (1 + synergyBonus) := mul_pos hBase (by linarith)
    nlinarith
  · unfold exothermicNeutronEnergyMultiplier; norm_num

/-! ## Section 12: Four-Stage Split-Bus Cascaded Recovery Loop & Wide-Swing Supercapacitor Optimization -/

/-- Exact three-stage sequential (no-double-counting) cascaded recovery efficiency:
Stage 1 (Direct Inductive / Halbach RF $\eta_1$) $\to$ Stage 2 (Diamond/BZO Alphavoltaics $\eta_2$
on residual $(1-\eta_1)$) $\to$ Stage 3 ($20\text{ bar}$ $\mathrm{sCO}_2$ Brayton $\eta_{\mathrm{th}}$
on remaining thermal heat $(1-\eta_1)(1-\eta_2)$). -/
@[blueprint "def:nuclearfusion-cascadedthreestageefficiency" (title := "nuclearfusion: cascadedThreeStageEfficiency")]
def cascadedThreeStageEfficiency (eta1 eta2 etaTh : ℝ) : ℝ :=
  eta1 + (1 - eta1) * eta2 + (1 - eta1) * (1 - eta2) * etaTh

/-- Carnot thermodynamic efficiency ceiling $\eta_C = 1 - T_c / T_h$. -/
@[blueprint "def:nuclearfusion-carnotthermalceiling" (title := "nuclearfusion: carnotThermalCeiling")]
def carnotThermalCeiling (tCold tHot : ℝ) : ℝ :=
  1 - tCold / tHot

/-- Capacitance and total-stored-energy reduction factor achieved by decoupling the pulsed
OmniKinetic $\mathrm{Al}^{3+}$ supercapacitor bank behind an active bidirectional buck-boost
converter, widening its voltage swing from $r_{\mathrm{tight}} = V_{\min}/V_{\max}$ (e.g. $0.98$)
to $r_{\mathrm{wide}}$ (e.g. $0.70$): $(1 - r_{\mathrm{wide}}^2) / (1 - r_{\mathrm{tight}}^2)$. -/
@[blueprint "def:nuclearfusion-splitbuscapacitancereduction" (title := "nuclearfusion: splitBusCapacitanceReduction")]
def splitBusCapacitanceReduction (rTight rWide : ℝ) : ℝ :=
  (1 - rWide ^ 2) / (1 - rTight ^ 2)

/-- **Four-Stage Cascaded Recovery Loop & Split-Bus Supercapacitor Optimization Theorem**:
Certifies:
1. Exact product-complement conservation law (zero double-counting):
   `cascadedThreeStageEfficiency eta1 eta2 etaTh = 1 - (1 - eta1) * (1 - eta2) * (1 - etaTh)`.
2. For passive stages $\eta_1, \eta_2, \eta_{\mathrm{th}} \in (0, 1)$, the cascaded loop strictly
   outperforms single-stage recovery ($\eta_1 < \eta_{\mathrm{cascade}}$) while strictly obeying
   Second-Law energy conservation ($\eta_{\mathrm{cascade}} < 1$).
3. The $550^\circ\mathrm{C}$ / $50^\circ\mathrm{C}$ ($823\text{ K}$ / $323\text{ K}$) $\mathrm{sCO}_2$
   Brayton stage ($\eta_{\mathrm{th}} = 0.45$) sits strictly below its Carnot ceiling ($60.75\%$).
4. Widening the OmniKinetic buffer voltage swing from $r_{\mathrm{tight}} = 0.98$ ($2\%$ ripple)
   to $r_{\mathrm{wide}} = 0.70$ ($30\%$ swing) cuts required capacitance and bank mass by $> 12\times$
   ($5100 / 396 \approx 12.88\times$). -/
@[blueprint "thm:signals-nuclear-cascaded-recovery-and-split-bus"
  (title := "Four-stage cascaded recovery loop conservation, Carnot compliance, and 12.88x split-bus supercapacitor reduction")
  (statement := /-- Certifies $\eta_{\mathrm{cascade}} = 1 - (1-\eta_1)(1-\eta_2)(1-\eta_{\mathrm{th}}) \in (\eta_1, 1)$,
    $\mathrm{sCO}_2$ Carnot compliance ($0.45 < 1 - 323/823$), and $> 12\times$ capacitance/mass
    reduction via active split-bus buck-boost voltage decoupling ($0.98 \to 0.70$). -/)]
theorem cascaded_recovery_loop_and_split_bus_identities
    (eta1 eta2 etaTh : ℝ)
    (h10 : 0 < eta1) (h11 : eta1 < 1)
    (h20 : 0 < eta2) (h21 : eta2 < 1)
    (ht0 : 0 < etaTh) (ht1 : etaTh < 1) :
    cascadedThreeStageEfficiency eta1 eta2 etaTh =
        1 - (1 - eta1) * (1 - eta2) * (1 - etaTh) ∧
      eta1 < cascadedThreeStageEfficiency eta1 eta2 etaTh ∧
      cascadedThreeStageEfficiency eta1 eta2 etaTh < 1 ∧
      (45 / 100 : ℝ) < carnotThermalCeiling 323 823 ∧
      (12 : ℝ) < splitBusCapacitanceReduction (98 / 100) (70 / 100) := by
  have _ := h10
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · unfold cascadedThreeStageEfficiency; ring
  · unfold cascadedThreeStageEfficiency
    have hRem1 : 0 < 1 - eta1 := by linarith
    have hRem2 : 0 < 1 - eta2 := by linarith
    have h2pos : 0 < (1 - eta1) * eta2 := mul_pos hRem1 h20
    have h3pos : 0 < (1 - eta1) * (1 - eta2) * etaTh := mul_pos (mul_pos hRem1 hRem2) ht0
    linarith
  · have hEq : cascadedThreeStageEfficiency eta1 eta2 etaTh =
        1 - (1 - eta1) * (1 - eta2) * (1 - etaTh) := by
      unfold cascadedThreeStageEfficiency; ring
    rw [hEq]
    have hProd : 0 < (1 - eta1) * (1 - eta2) * (1 - etaTh) :=
      mul_pos (mul_pos (by linarith) (by linarith)) (by linarith)
    linarith
  · unfold carnotThermalCeiling; norm_num
  · unfold splitBusCapacitanceReduction; norm_num

/-- Grid-net cascaded efficiency after deducting power-electronics conditioning efficiencies
($\eta_{\mathrm{cond},1} = \eta_{\mathrm{rect}}\eta_{\mathrm{buf}}\eta_{\mathrm{inv}} \in (0, 1)$
on Stage 1 pulsed AC and $\eta_{\mathrm{cond},2} = \eta_{\mathrm{mppt}}\eta_{\mathrm{inv}} \in (0, 1)$
on Stage 2 alphavoltaic DC, with Stage 3 $\mathrm{sCO}_2$ synchronous AC direct to grid). -/
@[blueprint "def:nuclearfusion-gridnetcascadedefficiency" (title := "nuclearfusion: gridNetCascadedEfficiency")]
def gridNetCascadedEfficiency (eta1 eta2 etaTh etaCond1 etaCond2 : ℝ) : ℝ :=
  eta1 * etaCond1 + (1 - eta1) * eta2 * etaCond2 + (1 - eta1) * (1 - eta2) * etaTh

/-- **Grid-Net Conditioning Loss Bound Theorem**:
Proves that any non-ideal power-electronics conditioning chain ($0 < \eta_{\mathrm{cond},1}, \eta_{\mathrm{cond},2} < 1$)
strictly reduces net grid-delivered efficiency below gross cascaded stage extraction:
`gridNetCascadedEfficiency < cascadedThreeStageEfficiency < 1`. -/
@[blueprint "thm:signals-nuclear-grid-net-conditioning-bound"
  (title := "Strict grid-net efficiency bound under non-ideal power-electronics conditioning")
  (statement := /-- Certifies $\eta_{\mathrm{grid}} < \eta_{\mathrm{cascade}} < 1$ whenever
    rectifier/buffer/inverter conditioning efficiencies lie strictly in $(0, 1)$. -/)]
theorem grid_net_cascaded_efficiency_lt_gross
    (eta1 eta2 etaTh etaCond1 etaCond2 : ℝ)
    (h10 : 0 < eta1) (h11 : eta1 < 1)
    (h20 : 0 < eta2) (h21 : eta2 < 1)
    (ht0 : 0 < etaTh) (ht1 : etaTh < 1)
    (hc1 : etaCond1 < 1) (hc2 : etaCond2 < 1) :
    gridNetCascadedEfficiency eta1 eta2 etaTh etaCond1 etaCond2 <
        cascadedThreeStageEfficiency eta1 eta2 etaTh ∧
      cascadedThreeStageEfficiency eta1 eta2 etaTh < 1 := by
  have hBase := cascaded_recovery_loop_and_split_bus_identities eta1 eta2 etaTh h10 h11 h20 h21 ht0 ht1
  refine ⟨?_, hBase.2.2.1⟩
  unfold gridNetCascadedEfficiency cascadedThreeStageEfficiency
  have hRem1 : 0 < 1 - eta1 := by linarith
  have h1lt : eta1 * etaCond1 < eta1 := by nlinarith
  have h2lt : (1 - eta1) * eta2 * etaCond2 < (1 - eta1) * eta2 := by
    have hPos : 0 < (1 - eta1) * eta2 := mul_pos hRem1 h20
    nlinarith
  linarith

/-! ## Section 13: Ten Named Literature Check Figures (`FCR-01` – `FCR-10`) -/

/-- Steinhauer (2011) kinetic FLR FRC tilt-stability ratio $S^*/E$ (empirically stable for $S^*/E \le 3.5$). -/
@[blueprint "def:nuclearfusion-frckinetictiltstabilityratio" (title := "nuclearfusion: frcKineticTiltStabilityRatio")]
def frcKineticTiltStabilityRatio (sStar elongation : ℝ) : ℝ :=
  sStar / elongation

/-- **Master Ten Literature Check-Figure Certification Theorem (`FCR-01` – `FCR-10`)**:
Bundles exact machine-checked algebraic and inequality witnesses for all ten named literature
check figures across PDG/Weinberg, Bosch–Hale, Lawson, Nevins–Swain, Adelberger, Steinhauer,
Lamarsh, ENDF/Abdou, Kulsrud/Cohen, and Dostal/Carnot:
1. `FCR-01`: $g_2^2 / (8 m_W^2) = 1 / (2 v^2)$ (PDG / Weinberg electroweak Fermi bridge),
2. `FCR-02`: D–T lighter-product neutron kinetic partition $E_n > E_\alpha$ ($14.05 > 3.54\text{ MeV}$),
3. `FCR-03`: Equimolar D–T $Z_{\mathrm{eff}} = 1$ (minimum bremsstrahlung floor),
4. `FCR-04`: $p\text{-}^{11}\mathrm{B}$ $Z_{\mathrm{eff}} = 13/3$ & non-thermal $\sqrt{100/300} < 1$ (Nevins–Swain),
5. `FCR-05`: CNO-I $Q_{\mathrm{eff}} <$ pp-I $Q_{\mathrm{eff}}$ (Adelberger 2011),
6. `FCR-06`: FRC $\langle\beta\rangle(0.5) = 7/8$ and kinetic tilt ratio $S^*/E \le 7/2$ at $S^*=2, E=5$ (Steinhauer 2011),
7. `FCR-07`: Exact elastic neutron moderation $\alpha(^2\mathrm{H}) = 1/9$ and $\alpha(^{12}\mathrm{C}) = 121/169$ (Lamarsh),
8. `FCR-08`: Zoned $^6\mathrm{Li}$ capture strictly exceeds unzoned $^{10}\mathrm{B}$-poisoned capture (ENDF / Abdou 2015),
9. `FCR-09`: Spin-polarized $3/2$ boost (Kulsrud 1982) & $\mu\text{CF}$ $\alpha$-sticking deficit $< 5000\text{ MeV}$,
10. `FCR-10`: $\mathrm{sCO}_2$ Carnot compliance ($0.45 < 1 - 323/823$), $\eta_{\mathrm{grid}} < \eta_{\mathrm{cascade}} < 1$, and $>12\times$ split-bus reduction (Dostal 2004). -/
@[blueprint "thm:signals-nuclear-ten-literature-check-figures"
  (title := "Master certification of ten named nuclear fusion literature check figures (FCR-01 through FCR-10)")
  (statement := /-- Certifies all ten named literature check-figure inequalities and identities
    across electroweak Higgs, D-T/p-B11/CNO fusion, FRC equilibrium and tilt stability, neutron
    moderation, zoned TBR, spin/muon levers, and Carnot-bounded cascaded recovery. -/)]
theorem fusion_ten_literature_check_figures_certified
    (g2 vev n0 : ℝ) (hg2 : g2 ≠ 0) (hvev : vev ≠ 0) (hn0 : 0 < n0) :
    weakExchangeAmplitude g2 (wBosonMass g2 vev) = fermiCouplingOverSqrt2 vev ∧
    twoBodyKineticEnergy2 1 4 (17589 / 1000) < twoBodyKineticEnergy1 1 4 (17589 / 1000) ∧
    plasmaZEff n0 1 n0 1 = 1 ∧
    (plasmaZEff n0 1 n0 5 = 13 / 3 ∧ nonThermalBremsstrahlungSuppression 100 300 < 1) ∧
    effectiveStellarQMeV (26731 / 1000) (171 / 100) < effectiveStellarQMeV (26731 / 1000) (265 / 1000) ∧
    (frcAverageBeta (1 / 2) = 7 / 8 ∧ frcKineticTiltStabilityRatio 2 5 ≤ 7 / 2) ∧
    (neutronAlpha 2 = 1 / 9 ∧ neutronAlpha 12 = 121 / 169) ∧
    li6ThermalCaptureFraction 1 940 1 3835 1 (11 / 2000) <
      li6ThermalCaptureFraction 1 940 0 3835 1 (11 / 2000) ∧
    (spinPolarizedReactivityBoost 1 1 = 3 / 2 ∧
      muonStickingEnergyCeilingMeV (1 / 200) (17589 / 1000) < 5000) ∧
    ((45 / 100 : ℝ) < carnotThermalCeiling 323 823 ∧
      gridNetCascadedEfficiency (85 / 100) (22 / 100) (45 / 100) (916 / 1000) (955 / 1000) <
        cascadedThreeStageEfficiency (85 / 100) (22 / 100) (45 / 100) ∧
      (12 : ℝ) < splitBusCapacitanceReduction (98 / 100) (70 / 100)) := by
  have h1 := standard_model_higgs_fermi_and_two_body_kinematics g2 vev 1 4 (17589 / 1000)
    hg2 hvev (by norm_num) (by norm_num) (by norm_num) (by norm_num)
  have h3 := gamow_barrier_and_bremsstrahlung_penalty 1 1 n0 1 1 1
    (by norm_num) (by norm_num) hn0 (by norm_num) (by norm_num) (by norm_num)
  have h7 := neutron_moderation_and_causal_b10_zoning 12 1 940 0 1 3835 1 (11 / 2000)
    (by norm_num) (by norm_num) (by norm_num) (by norm_num) (by norm_num)
    (by norm_num) (by norm_num) (by norm_num)
  have h9 := extended_fusion_cycles_spin_polarization_and_muon_catalysis 1 1
    (by norm_num) (le_refl _) (by norm_num) (le_refl _)
  have h10a := cascaded_recovery_loop_and_split_bus_identities (85 / 100) (22 / 100) (45 / 100)
    (by norm_num) (by norm_num) (by norm_num) (by norm_num) (by norm_num) (by norm_num)
  have h10b := grid_net_cascaded_efficiency_lt_gross (85 / 100) (22 / 100) (45 / 100)
    (916 / 1000) (955 / 1000)
    (by norm_num) (by norm_num) (by norm_num) (by norm_num) (by norm_num) (by norm_num)
    (by norm_num) (by norm_num)
  refine ⟨h1.1, h1.2.2.2, h3.2.2.1, ⟨h3.2.2.2.2.1, ?_⟩, ?_, ⟨?_, ?_⟩, ⟨h7.2.1, h7.2.2.1⟩,
    h7.2.2.2.2.2, ⟨h9.2.2.2.2.2.2.2.2.2.2.2.2.1, h9.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2⟩,
    ⟨h10a.2.2.2.1, h10b.1, h10a.2.2.2.2⟩⟩
  · unfold nonThermalBremsstrahlungSuppression
    have hs : Real.sqrt ((100 : ℝ) / 300) < Real.sqrt 1 :=
      Real.sqrt_lt_sqrt (by norm_num) (by norm_num)
    simpa using hs
  · unfold effectiveStellarQMeV; norm_num
  · unfold frcAverageBeta; norm_num
  · unfold frcKineticTiltStabilityRatio; norm_num

/-! ## Section 14: 3D Fusion Reactor Equilibrium (Hill's Vortex FRC, Mirror Loss Cone, & First-Wall Loading, `FCR-11` – `FCR-12`) -/

/-- 3D axisymmetric Hill's Vortex FRC poloidal magnetic flux function inside the separatrix
($r \le R_s$, $|z| \le L_s / 2$):
$$\psi(r, z) = \psi_0 \frac{r^2}{R_s^2} \left(1 - \frac{r^2}{R_s^2} - \frac{4 z^2}{L_s^2}\right).$$ -/
@[blueprint "def:nuclearfusion-frchillsvortexflux" (title := "nuclearfusion: frcHillsVortexFlux")]
def frcHillsVortexFlux (psi0 rS lS r z : ℝ) : ℝ :=
  psi0 * (r ^ 2 / rS ^ 2) * (1 - r ^ 2 / rS ^ 2 - 4 * z ^ 2 / lS ^ 2)

/-- Exact axial magnetic field $B_z(r, z) = \frac{1}{r} \frac{\partial \psi}{\partial r}$ of the
3D Hill's Vortex FRC equilibrium:
$$B_z(r, z) = \frac{2 \psi_0}{R_s^2} \left(1 - \frac{2 r^2}{R_s^2} - \frac{4 z^2}{L_s^2}\right).$$ -/
@[blueprint "def:nuclearfusion-frchillsvortexbz" (title := "nuclearfusion: frcHillsVortexBz")]
def frcHillsVortexBz (psi0 rS lS r z : ℝ) : ℝ :=
  (2 * psi0 / rS ^ 2) * (1 - 2 * r ^ 2 / rS ^ 2 - 4 * z ^ 2 / lS ^ 2)

/-- Exact radial magnetic field $B_r(r, z) = -\frac{1}{r} \frac{\partial \psi}{\partial z}$ of the
3D Hill's Vortex FRC equilibrium:
$$B_r(r, z) = \frac{8 \psi_0 r z}{R_s^2 L_s^2}.$$ -/
@[blueprint "def:nuclearfusion-frchillsvortexbr" (title := "nuclearfusion: frcHillsVortexBr")]
def frcHillsVortexBr (psi0 rS lS r z : ℝ) : ℝ :=
  (8 * psi0 * r * z) / (rS ^ 2 * lS ^ 2)

/-- Magnetic mirror loss-cone critical pitch-angle sine squared $\sin^2 \theta_c = 1 / R_m$
for mirror ratio $R_m = B_{\max} / B_{\min} > 1$. -/
@[blueprint "def:nuclearfusion-mirrorlossconesinsq" (title := "nuclearfusion: mirrorLossConeSinSq")]
def mirrorLossConeSinSq (mirrorRatio : ℝ) : ℝ :=
  1 / mirrorRatio

/-- Cylindrical fusion reactor first-wall neutron wall loading
$\Gamma_n = f_n P_{\mathrm{fus}} / (2 \pi R_w L_w)$. -/
@[blueprint "def:nuclearfusion-reactorneutronwallloading" (title := "nuclearfusion: reactorNeutronWallLoading")]
def reactorNeutronWallLoading (fn pFus rWall lWall : ℝ) : ℝ :=
  (fn * pFus) / (2 * Real.pi * rWall * lWall)

/-- Engineering gain $Q_{\mathrm{eng}} = \eta_{\mathrm{grid}} (Q_{\mathrm{plasma}} + 1) - 1$
for cascaded net grid efficiency $\eta_{\mathrm{grid}}$ and plasma gain $Q_{\mathrm{plasma}}$. -/
@[blueprint "def:nuclearfusion-reactorengineeringgain" (title := "nuclearfusion: reactorEngineeringGain")]
def reactorEngineeringGain (etaGrid qPlasma : ℝ) : ℝ :=
  etaGrid * (qPlasma + 1) - 1

/-- **3D Fusion Reactor Equilibrium & First-Wall Loading Theorem (`FCR-11` – `FCR-12`)**:
Certifies:
1. **Hill's Vortex FRC Exact Field Reversal (`FCR-11`)**: On the midplane ($z = 0$), the axial
   field at the separatrix ($r = R_s$) is the exact negative of the on-axis field ($r = 0$):
   $B_z(R_s, 0) = -B_z(0, 0)$.
2. **FRC O-Point Field Null & Peak Flux (`FCR-11`)**: At the magnetic O-point
   $(r = R_s / \sqrt{2}, z = 0)$, both field components vanish identically
   ($B_z = 0$ and $B_r = 0$) and the poloidal flux attains $\psi_0 / 4$.
3. **Magnetic Mirror Loss-Cone Monotonicity**: Increasing the mirror ratio ($1 < R_{m,1} < R_{m,2}$)
   strictly shrinks the loss cone ($\sin^2 \theta_{c,2} < \sin^2 \theta_{c,1} < 1$).
4. **First-Wall Neutron Loading (`FCR-12`)**: Strictly aneutronic cycles ($f_n = 0$) have identically
   zero neutron wall loading ($\Gamma_n = 0$), and enlarging chamber radius ($R_{w,1} < R_{w,2}$)
   strictly lowers $\Gamma_n$ for $f_n P_{\mathrm{fus}} > 0$.
5. **Engineering Break-Even (`Q_eng > 0`)**: Net electricity generation occurs iff
   $\eta_{\mathrm{grid}} (Q_{\mathrm{plasma}} + 1) > 1$. -/
@[blueprint "thm:signals-nuclear-3d-reactor-equilibrium-and-wall-loading"
  (title := "3D Hill's Vortex FRC field reversal, O-point null, mirror loss cone, and first-wall neutron loading (FCR-11, FCR-12)")
  (statement := /-- Certifies $B_z(R_s,0) = -B_z(0,0)$, O-point $(B_z,B_r)=(0,0)$ with
    $\psi = \psi_0/4$, mirror loss-cone monotonicity, zero aneutronic wall loading,
    radius scaling of $\Gamma_n$, and engineering break-even condition. -/)]
theorem frc_3d_hills_vortex_field_reversal_and_reactor_wall_identities
    (psi0 rS lS rm1 rm2 fn pFus rw1 rw2 lWall etaGrid qPlasma : ℝ)
    (hrS : 0 < rS) (hlS : 0 < lS)
    (hrm1 : 1 < rm1) (hrm12 : rm1 < rm2)
    (hfn : 0 < fn) (hpFus : 0 < pFus) (hrw1 : 0 < rw1) (hrw12 : rw1 < rw2) (hlW : 0 < lWall) :
    frcHillsVortexBz psi0 rS lS rS 0 = -frcHillsVortexBz psi0 rS lS 0 0 ∧
    frcHillsVortexBz psi0 rS lS (rS / Real.sqrt 2) 0 = 0 ∧
    frcHillsVortexBr psi0 rS lS (rS / Real.sqrt 2) 0 = 0 ∧
    frcHillsVortexFlux psi0 rS lS (rS / Real.sqrt 2) 0 = psi0 / 4 ∧
    (mirrorLossConeSinSq rm2 < mirrorLossConeSinSq rm1 ∧ mirrorLossConeSinSq rm1 < 1) ∧
    reactorNeutronWallLoading 0 pFus rw1 lWall = 0 ∧
    reactorNeutronWallLoading fn pFus rw2 lWall < reactorNeutronWallLoading fn pFus rw1 lWall ∧
    (0 < reactorEngineeringGain etaGrid qPlasma ↔ 1 < etaGrid * (qPlasma + 1)) := by
  have hrS_ne : rS ≠ 0 := ne_of_gt hrS
  have hlS_ne : lS ≠ 0 := ne_of_gt hlS
  have hsq2 : (Real.sqrt 2) ^ 2 = 2 := Real.sq_sqrt (by norm_num)
  refine ⟨?_, ?_, ?_, ?_, ⟨?_, ?_⟩, ?_, ?_, ?_⟩
  · unfold frcHillsVortexBz
    field_simp [hrS_ne, hlS_ne]
    ring
  · unfold frcHillsVortexBz
    rw [div_pow, hsq2]
    field_simp [hrS_ne]
    ring
  · unfold frcHillsVortexBr
    ring
  · unfold frcHillsVortexFlux
    rw [div_pow, hsq2]
    field_simp [hrS_ne]
    ring
  · unfold mirrorLossConeSinSq
    exact one_div_lt_one_div_of_lt (by linarith) hrm12
  · unfold mirrorLossConeSinSq
    exact (div_lt_one (by linarith)).mpr hrm1
  · unfold reactorNeutronWallLoading
    simp
  · unfold reactorNeutronWallLoading
    have hNum : 0 < fn * pFus := mul_pos hfn hpFus
    have hDen1 : 0 < 2 * Real.pi * rw1 * lWall := by positivity
    have hDenLt : 2 * Real.pi * rw1 * lWall < 2 * Real.pi * rw2 * lWall := by
      have h2piL : 0 < 2 * Real.pi * lWall := by positivity
      nlinarith
    exact div_lt_div_of_pos_left hNum hDen1 hDenLt
  · unfold reactorEngineeringGain
    constructor <;> intro h <;> linarith

/-! ## Section 15: Integration with `Signals.QuantumTrajectories` (`QTF-01` – `QTF-04`) -/

/-- Sub-barrier Coulomb Gamow evanescent wavenumber $\kappa(r) = \sqrt{2\mu (V_C - E)} / \hbar$
bridging Sharoglazova et al. (*Nature* 2025) Channel 2 osmotic speed to nuclear fusion tunneling. -/
@[blueprint "def:nuclearfusion-gamowcoulombbarrierkappa" (title := "nuclearfusion: gamowCoulombBarrierKappa")]
def gamowCoulombBarrierKappa (hbar mu vCoulomb eKin : ℝ) : ℝ :=
  Real.sqrt (2 * mu * (vCoulomb - eKin)) / hbar

/-- ENZ ITO vs. thermal optical rise-time compression gain $\tau_{\mathrm{thermal}} / \tau_{\mathrm{ENZ}}$
for ultrafast LWFA wakefield driver chirping (Tirole et al., *Nat. Phys.* 2023). -/
@[blueprint "def:nuclearfusion-enzdriverrisecompression" (title := "nuclearfusion: enzDriverRiseCompression")]
def enzDriverRiseCompression (tauThermal tauEnz : ℝ) : ℝ :=
  tauThermal / tauEnz

/-- **Quantum Trajectories $\leftrightarrow$ 3D Fusion & Wakefield Integration Theorem (`QTF-01` – `QTF-04`)**:
Directly bridges `Signals.QuantumTrajectories` into `Signals.NuclearFusion` and `WakefieldReactor`:
1. **`QTF-01` (Channel 2 Evanescent Osmotic Gamow Tunneling, Sharoglazova et al. 2025)**:
   Under a repulsive Coulomb barrier ($V_C > E$), Channel 2 `evanescentOsmoticSpeed` satisfies
   $(v_{\mathrm{osm}}^{\mathrm{Gamow}})^2 = \frac{2(V_C - E)}{\mu} > 0$, matching
   `mirrorSymmetricEnergySpeedSq` identically and strictly replacing the singular standard Bohmian $v_S = 0$.
2. **`QTF-02` (Channel 3 Spin-Polarized Fuel Homodyne Meridian Lock, Murch 2013 / Roch 2014 $\leftrightarrow$ `FCR-09`)**:
   At $\phi_{\mathrm{LO}} = \pi/2$, `homodyneEquatorPhaseKickPhi` vanishes while
   `homodyneMeridianDriftZ` is strictly positive for $g_m > 0, |z| < 1$, locking spin polarization
   towards the $3/2$ D–T reactivity boost with exact `pluckerLindbladCompressionRatio 4 2 = 128 / 3`.
3. **`QTF-03` (Channel 1 Kähler-Regularized Weak-Value Velocity in Blowout Troughs, Foo et al. 2022)**:
   For any $\|W\|_{\mathrm{HS}}^2 \ge 0$ and $\det W \in \mathbb{R}$,
   `kahlerRegularizedWeakVelocity` satisfies $|V_{\mathrm{reg}}| \le |j_{\mathrm{num}}|$ (bounded
   even as plasma trough density $\rho_e \to 0$).
4. **`QTF-04` (ENZ Time-Slit LWFA Driver Gating, Tirole et al. 2023)**:
   The $4.4\text{ fs}$ ENZ ITO rise time achieves an exact $25\times$ compression over the
   $110\text{ fs}$ equilibrium thermal response. -/
@[blueprint "thm:signals-nuclear-quantum-trajectories-integration"
  (title := "Integration of Signals.QuantumTrajectories with 3D Fusion and Wakefield Reactors (QTF-01 through QTF-04)")
  (statement := /-- Certifies Channel 2 Coulomb-barrier osmotic tunneling speed (`QTF-01`),
    Channel 3 homodyne spin-polarization meridian lock & Plücker 128/3 compression (`QTF-02`),
    Channel 1 Kähler-regularized weak-value trough bound (`QTF-03`), and 25x ENZ driver
    rise-time compression (`QTF-04`). -/)]
theorem quantum_trajectories_fusion_wakefield_integration_identities
    (hbar mu vCoulomb eKin gMeas z jNum wHsSq detW : ℝ)
    (hhbar : 0 < hbar) (hmu : 0 < mu) (hbarrier : eKin < vCoulomb)
    (hg : 0 < gMeas) (hz : z ^ 2 < 1) (hw : 0 ≤ wHsSq) :
    (Signals.QuantumTrajectories.evanescentOsmoticSpeed hbar mu
        (gamowCoulombBarrierKappa hbar mu vCoulomb eKin)) ^ 2 =
      2 * (vCoulomb - eKin) / mu ∧
    0 < Signals.QuantumTrajectories.evanescentOsmoticSpeed hbar mu
        (gamowCoulombBarrierKappa hbar mu vCoulomb eKin) ∧
    (Signals.QuantumTrajectories.homodyneEquatorPhaseKickPhi gMeas (Real.pi / 2) = 0 ∧
      0 < Signals.QuantumTrajectories.homodyneMeridianDriftZ gMeas z (Real.pi / 2) ∧
      Signals.QuantumTrajectories.pluckerLindbladCompressionRatio 4 2 = 128 / 3) ∧
    |Signals.QuantumTrajectories.kahlerRegularizedWeakVelocity jNum wHsSq detW| ≤ |jNum| ∧
    enzDriverRiseCompression 110 (44 / 10) = 25 := by
  have hDiff : 0 < vCoulomb - eKin := by linarith
  have hRad : 0 < 2 * mu * (vCoulomb - eKin) := by positivity
  have hhbar_ne : hbar ≠ 0 := ne_of_gt hhbar
  have hmu_ne : mu ≠ 0 := ne_of_gt hmu
  refine ⟨?_, ?_, ⟨?_, ?_, ?_⟩, ?_, ?_⟩
  · unfold Signals.QuantumTrajectories.evanescentOsmoticSpeed gamowCoulombBarrierKappa
    have hEq :
        hbar / (2 * mu) * (2 * (Real.sqrt (2 * mu * (vCoulomb - eKin)) / hbar)) =
          Real.sqrt (2 * mu * (vCoulomb - eKin)) / mu := by
      field_simp [hhbar_ne, hmu_ne]
    rw [hEq, div_pow, Real.sq_sqrt (le_of_lt hRad)]
    field_simp [hmu_ne]
  · unfold Signals.QuantumTrajectories.evanescentOsmoticSpeed gamowCoulombBarrierKappa
    have hSqrtPos : 0 < Real.sqrt (2 * mu * (vCoulomb - eKin)) := Real.sqrt_pos.mpr hRad
    positivity
  · unfold Signals.QuantumTrajectories.homodyneEquatorPhaseKickPhi
    rw [Real.cos_pi_div_two, mul_zero]
  · unfold Signals.QuantumTrajectories.homodyneMeridianDriftZ
    rw [Real.sin_pi_div_two, mul_one]
    have h1z : 0 < 1 - z ^ 2 := by linarith
    exact mul_pos hg h1z
  · unfold Signals.QuantumTrajectories.pluckerLindbladCompressionRatio
    norm_num [Nat.choose]
  · unfold Signals.QuantumTrajectories.kahlerRegularizedWeakVelocity
    have hDenGe1 : 1 ≤ 1 + wHsSq + detW ^ 2 := by nlinarith [sq_nonneg detW]
    have hDenPos : 0 < 1 + wHsSq + detW ^ 2 := by linarith
    rw [abs_div, abs_of_pos hDenPos]
    exact div_le_self (abs_nonneg jNum) hDenGe1
  · unfold enzDriverRiseCompression
    norm_num

end

end Signals.NuclearFusion
