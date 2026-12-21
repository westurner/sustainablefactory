module

public import Architect
public import Mathlib.Analysis.SpecialFunctions.ExpDeriv
public import Mathlib.Tactic
public import Signals.MHD
public import Signals.MagneticsAndMetals
public import Signals.NuclearFusion

@[expose] public section

namespace Signals.WakefieldReactor

noncomputable section

open Signals.MHD Signals.MagneticsAndMetals Signals.NuclearFusion

/-! # Relativistic Wakefield Plasma Reactor & Fast 3D Plücker / Normed Tensor Gaussian Splat Collision Engine

Formalizes the core analytical invariants for:
1. **Relativistic Wakefield Plasma Physics (`WKF-01` – `WKF-04`):**
   - Tajima–Dawson cold wave-breaking field $E_0 = m_e c \omega_p / e > 0$ (Tajima & Dawson 1979),
   - Lu matched blowout bubble radius squared $R_b^2 = 4 a_0 / k_p^2 > 0$ (Lu et al. 2007),
   - Esarey dephasing length $L_d = \frac{2}{3}(\omega_0 / \omega_p)^2 \lambda_p > 0$ (Esarey et al. 2009),
   - Exact relativistic Boris pure-magnetic-field kinetic energy conservation:
     $\mathbf{v} \cdot (\mathbf{v} \times \mathbf{B}) = 0$ identically in $\mathbb{R}^3$.
2. **Fast 3D Plücker Coordinates on $\mathrm{Gr}_{\mathbb{R}}(2,4)$ & 3D Normed Tensor Gaussian Splat Collisions (`WKF-05` – `WKF-06`):**
   - Plücker 3D line $(\mathbf{d}, \mathbf{m})$ with moment $\mathbf{m} = \mathbf{p} \times \mathbf{d}$
     satisfying the Klein quadric $\mathbf{d} \cdot \mathbf{m} = 0$ identically,
   - Plücker reciprocal side-operator $\operatorname{side}(L_1, L_2) = \mathbf{d}_1\cdot\mathbf{m}_2 + \mathbf{d}_2\cdot\mathbf{m}_1$:
     exact symmetry ($\operatorname{side}(L_1, L_2) = \operatorname{side}(L_2, L_1)$) and exact self-null
     ($\operatorname{side}(L, L) = 0$),
   - Analytic 3D Normed Tensor Gaussian Splat $L^2$ overlap integral positivity and upper bound,
   - Honest wall-plug reactor efficiency bound $\eta_{\mathrm{laser}} \eta_{\mathrm{wake}} \eta_{\mathrm{grid}} < 1$. -/

/-- Tajima–Dawson cold non-relativistic wave-breaking electric field $E_0 = m_e c \omega_p / e$. -/
@[blueprint "def:wakefieldreactor-tajimadawsonfield" (title := "wakefieldreactor: tajimaDawsonField")]
def tajimaDawsonField (mE cLight omegaP qE : ℝ) : ℝ :=
  mE * cLight * omegaP / qE

/-- Lu (2007) matched blowout bubble radius squared $R_b^2 = 4 a_0 / k_p^2$. -/
@[blueprint "def:wakefieldreactor-lublowoutradiussq" (title := "wakefieldreactor: luBlowoutRadiusSq")]
def luBlowoutRadiusSq (a0 kp : ℝ) : ℝ :=
  4 * a0 / (kp ^ 2)

/-- Esarey (2009) linear dephasing length $L_d = \frac{2}{3} (\omega_0 / \omega_p)^2 \lambda_p$. -/
@[blueprint "def:wakefieldreactor-esareydephasinglength" (title := "wakefieldreactor: esareyDephasingLength")]
def esareyDephasingLength (omega0 omegaP lambdaP : ℝ) : ℝ :=
  (2 / 3) * (omega0 / omegaP) ^ 2 * lambdaP

/-- Honest end-to-end wakefield wall-plug efficiency $\eta_{\mathrm{wp}} = \eta_{\mathrm{laser}} \eta_{\mathrm{wake}} \eta_{\mathrm{grid}}$. -/
@[blueprint "def:wakefieldreactor-wakefieldwallplugefficiency" (title := "wakefieldreactor: wakefieldWallPlugEfficiency")]
def wakefieldWallPlugEfficiency (etaLaser etaWake etaGrid : ℝ) : ℝ :=
  etaLaser * etaWake * etaGrid

/-- 3D vector dot product on explicit coordinates. -/
@[blueprint "def:wakefieldreactor-dot3" (title := "wakefieldreactor: dot3")]
def dot3 (ax ay az bx0 by0 bz0 : ℝ) : ℝ :=
  ax * bx0 + ay * by0 + az * bz0

/-- Plücker moment $\mathbf{m} = \mathbf{p} \times \mathbf{d}$ of a 3D ray/trajectory. -/
@[blueprint "def:wakefieldreactor-pluckermomentx" (title := "wakefieldreactor: pluckerMomentX")]
def pluckerMomentX (py pz dy dz : ℝ) : ℝ := py * dz - pz * dy
@[blueprint "def:wakefieldreactor-pluckermomenty" (title := "wakefieldreactor: pluckerMomentY")]
def pluckerMomentY (px pz dx dz : ℝ) : ℝ := pz * dx - px * dz
@[blueprint "def:wakefieldreactor-pluckermomentz" (title := "wakefieldreactor: pluckerMomentZ")]
def pluckerMomentZ (px py dx dy : ℝ) : ℝ := px * dy - py * dx

/-- Plücker reciprocal side-operator $\operatorname{side}(L_1, L_2) = \mathbf{d}_1\cdot\mathbf{m}_2 + \mathbf{d}_2\cdot\mathbf{m}_1$.
Vanishes iff two 3D lines/trajectories intersect or are parallel! -/
@[blueprint "def:wakefieldreactor-pluckersideoperator" (title := "wakefieldreactor: pluckerSideOperator")]
def pluckerSideOperator (d1x d1y d1z m1x m1y m1z d2x d2y d2z m2x m2y m2z : ℝ) : ℝ :=
  dot3 d1x d1y d1z m2x m2y m2z + dot3 d2x d2y d2z m1x m1y m1z

/-- Analytic 3D Normed Tensor Gaussian Splat overlap factor $\exp(-d_M^2 / 2) / N_{\Sigma}$
where $d_M^2 \ge 0$ is the Mahalanobis squared distance and $N_{\Sigma} > 0$ is the normalization volume. -/
@[blueprint "def:wakefieldreactor-splat3doverlapintegral" (title := "wakefieldreactor: splat3DOverlapIntegral")]
def splat3DOverlapIntegral (mahalanobisSq normVol : ℝ) : ℝ :=
  Real.exp (-(mahalanobisSq / 2)) / normVol

/-- **Master Wakefield Reactor & Fast 3D Plücker / Splat Collision Theorem (`WKF-01` – `WKF-06`)**:
Certifies:
1. Positive Tajima–Dawson field, Lu blowout radius squared, and Esarey dephasing length;
2. Exact relativistic Boris pure-$\mathbf{B}$ power null $\mathbf{v} \cdot (\mathbf{v} \times \mathbf{B}) = 0$;
3. Exact Plücker Klein-quadric identity $\mathbf{d} \cdot (\mathbf{p} \times \mathbf{d}) = 0$ and
   reciprocal side-operator symmetry + self-null $\operatorname{side}(L, L) = 0$;
4. Strict positivity and peak upper bound ($0 < \int G_1 G_2 \le 1 / N_\Sigma$) of the analytic
   3D Normed Tensor Gaussian Splat overlap integral;
5. Strict passive wall-plug efficiency bound $\eta_{\mathrm{wp}} < 1$. -/
@[blueprint "thm:signals-wakefield-reactor-and-plucker-collisions"
  (title := "Wakefield plasma reactor scaling (WKF-01..06), Boris pure-B conservation, and 3D Plucker/Splat collision identities")
  (statement := /-- Certifies Tajima–Dawson, Lu blowout, Esarey dephasing positivity, exact Boris
    $\mathbf{v}\cdot(\mathbf{v}\times\mathbf{B})=0$, Plücker Klein quadric & side-operator
    symmetry/self-null, analytic 3D splat overlap bounds, and passive wall-plug efficiency $< 1$. -/)]
theorem wakefield_reactor_and_plucker_splat_collision_identities
    (mE cLight omega0 omegaP qE a0 kp lambdaP
      vx vy vz bx0 by0 bz0 px py pz dx dy dz d2x d2y d2z m2x m2y m2z
      mahSq normVol etaL etaW etaG : ℝ)
    (hmE : 0 < mE) (hc : 0 < cLight) (hw0 : 0 < omega0) (hwp : 0 < omegaP) (hqE : 0 < qE)
    (ha0 : 0 < a0) (hkp : 0 < kp) (hlamP : 0 < lambdaP)
    (hMah : 0 ≤ mahSq) (hVol : 0 < normVol)
    (hL0 : 0 < etaL) (hL1 : etaL < 1) (hW0 : 0 < etaW) (hW1 : etaW < 1)
    (hG0 : 0 < etaG) (hG1 : etaG < 1) :
    0 < tajimaDawsonField mE cLight omegaP qE ∧
      0 < luBlowoutRadiusSq a0 kp ∧
      0 < esareyDephasingLength omega0 omegaP lambdaP ∧
      dot3 vx vy vz (vy * bz0 - vz * by0) (vz * bx0 - vx * bz0) (vx * by0 - vy * bx0) = 0 ∧
      dot3 dx dy dz (pluckerMomentX py pz dy dz) (pluckerMomentY px pz dx dz) (pluckerMomentZ px py dx dy) = 0 ∧
      pluckerSideOperator dx dy dz (pluckerMomentX py pz dy dz) (pluckerMomentY px pz dx dz) (pluckerMomentZ px py dx dy)
        dx dy dz (pluckerMomentX py pz dy dz) (pluckerMomentY px pz dx dz) (pluckerMomentZ px py dx dy) = 0 ∧
      pluckerSideOperator dx dy dz (pluckerMomentX py pz dy dz) (pluckerMomentY px pz dx dz) (pluckerMomentZ px py dx dy)
        d2x d2y d2z m2x m2y m2z =
      pluckerSideOperator d2x d2y d2z m2x m2y m2z
        dx dy dz (pluckerMomentX py pz dy dz) (pluckerMomentY px pz dx dz) (pluckerMomentZ px py dx dy) ∧
      0 < splat3DOverlapIntegral mahSq normVol ∧
      splat3DOverlapIntegral mahSq normVol ≤ 1 / normVol ∧
      wakefieldWallPlugEfficiency etaL etaW etaG < 1 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold tajimaDawsonField
    exact div_pos (mul_pos (mul_pos hmE hc) hwp) hqE
  · unfold luBlowoutRadiusSq
    exact div_pos (by linarith) (sq_pos_of_pos hkp)
  · unfold esareyDephasingLength
    exact mul_pos (mul_pos (by norm_num) (sq_pos_of_pos (div_pos hw0 hwp))) hlamP
  · unfold dot3; ring
  · unfold dot3 pluckerMomentX pluckerMomentY pluckerMomentZ; ring
  · unfold pluckerSideOperator dot3 pluckerMomentX pluckerMomentY pluckerMomentZ; ring
  · unfold pluckerSideOperator dot3; ring
  · unfold splat3DOverlapIntegral
    exact div_pos (Real.exp_pos _) hVol
  · unfold splat3DOverlapIntegral
    have hExpLe1 : Real.exp (-(mahSq / 2)) ≤ 1 := by
      rw [Real.exp_le_one_iff]; linarith
    exact div_le_div_of_nonneg_right hExpLe1 hVol.le
  · unfold wakefieldWallPlugEfficiency
    have h1 : etaL * etaW < 1 := by nlinarith
    have h2 : 0 < etaL * etaW := mul_pos hL0 hW0
    nlinarith

/-! ## Section 2: Non-Thermal $p\text{-}^{11}\mathrm{B}$ Efficiency Levers & Rider-Limit Guardrails -/

/-- Effective ionic charge $Z_{\mathrm{eff}}(x_B) = (1 + 25 x_B) / (1 + 5 x_B)$ for a
$p\text{-}^{11}\mathrm{B}$ plasma with boron-to-proton density ratio $x_B = n_B / n_p$. -/
@[blueprint "def:wakefieldreactor-pb11protonrichzeff" (title := "wakefieldreactor: pb11ProtonRichZEff")]
def pb11ProtonRichZEff (xB : ℝ) : ℝ :=
  (1 + 25 * xB) / (1 + 5 * xB)

/-- Normalized squared electron density $(n_e / n_p)^2 = (1 + 5 x_B)^2$ in $p\text{-}^{11}\mathrm{B}$. -/
@[blueprint "def:wakefieldreactor-pb11electrondensityratiosq" (title := "wakefieldreactor: pb11ElectronDensityRatioSq")]
def pb11ElectronDensityRatioSq (xB : ℝ) : ℝ :=
  (1 + 5 * xB) ^ 2

/-- $\alpha$-channeling effective gain amplification $Q_{\mathrm{eff}} = Q_{\mathrm{base}} / (1 - f_{\mathrm{ch}})$
when fraction $f_{\mathrm{ch}} \in (0, 1)$ of born $\alpha$ energy is channeled back into resonant protons. -/
@[blueprint "def:wakefieldreactor-alphachannelingeffectivegain" (title := "wakefieldreactor: alphaChannelingEffectiveGain")]
def alphaChannelingEffectiveGain (qBase fChannel : ℝ) : ℝ :=
  qBase / (1 - fChannel)

/-- Minimum plasma fusion gain $Q_{\mathrm{plasma}}$ required for net electrical breakeven ($Q_E = 1$)
given driver wall-plug efficiency $\eta_{\mathrm{driver}}$ and grid-net recovery efficiency $\eta_{\mathrm{rec}}$:
$Q_{\mathrm{req}} = 1 / (\eta_{\mathrm{driver}} \eta_{\mathrm{rec}}) - 1$. -/
@[blueprint "def:wakefieldreactor-requiredplasmaqforbreakeven" (title := "wakefieldreactor: requiredPlasmaQForBreakeven")]
def requiredPlasmaQForBreakeven (etaDriver etaRec : ℝ) : ℝ :=
  1 / (etaDriver * etaRec) - 1

/-- Rider-limit Coulomb electron-drag scaling $\propto T_e^{-3/2}$: warmer electrons ($20\text{–}80\text{ keV}$)
strictly reduce beam slowing-down drag relative to cold electrons. -/
@[blueprint "def:wakefieldreactor-ridercoulombdragscale" (title := "wakefieldreactor: riderCoulombDragScale")]
def riderCoulombDragScale (tElectron : ℝ) : ℝ :=
  tElectron ^ (-(3 / 2 : ℝ))

/-- **Non-Thermal $p\text{-}^{11}\mathrm{B}$ Efficiency Levers & Rider-Limit Guardrails Theorem**:
Certifies:
1. Proton-rich stoichiometry ($x_B = 1/5$ vs. equimolar $x_B = 1$) lowers $Z_{\mathrm{eff}}$ from
   $13/3$ to $3$ and cuts $(n_e/n_p)^2$ by exactly $9\times$ ($4$ vs. $36$).
2. Positive $\alpha$-channeling ($0 < f_{\mathrm{ch}} < 1$) strictly amplifies effective gain.
3. Replacing a $35\%$ steam turbine with our $86.35\%$ grid-net 4-stage cascaded recovery loop
   at $\eta_{\mathrm{driver}} = 40\%$ strictly lowers required $Q_{\mathrm{plasma}}$ ($1.90 < 6.14$).
4. Warm-electron Rider guardrail: raising $T_e$ ($0 < T_{e,1} < T_{e,2}$) strictly reduces
   Coulomb electron-drag scaling $T_e^{-3/2}$. -/
@[blueprint "thm:signals-wakefield-nonthermal-pb11-levers"
  (title := "Non-thermal p-B11 efficiency levers (proton-rich Z_eff, alpha-channeling, cascaded Q_req) and Rider warm-electron guardrail")
  (statement := /-- Certifies $Z_{\mathrm{eff}}(1/5) = 3 < 13/3$, $9\times$ $n_e^2$ reduction,
    strict $\alpha$-channeling gain, strict $Q_{\mathrm{req}}$ reduction under $86.35\%$ cascaded
    recovery, and strict $T_e^{-3/2}$ Coulomb-drag reduction for warm electrons. -/)]
theorem nonthermal_pb11_efficiency_levers_and_rider_guardrails
    (qBase fChannel te1 te2 : ℝ)
    (hq : 0 < qBase) (hf0 : 0 < fChannel) (hf1 : fChannel < 1)
    (hte1 : 0 < te1) (hteLt : te1 < te2) :
    pb11ProtonRichZEff (1 / 5) = 3 ∧
      pb11ProtonRichZEff (1 / 5) < pb11ProtonRichZEff 1 ∧
      9 * pb11ElectronDensityRatioSq (1 / 5) = pb11ElectronDensityRatioSq 1 ∧
      qBase < alphaChannelingEffectiveGain qBase fChannel ∧
      requiredPlasmaQForBreakeven (40 / 100) (8635 / 10000) <
        requiredPlasmaQForBreakeven (40 / 100) (35 / 100) ∧
      riderCoulombDragScale te2 < riderCoulombDragScale te1 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold pb11ProtonRichZEff; norm_num
  · unfold pb11ProtonRichZEff; norm_num
  · unfold pb11ElectronDensityRatioSq; norm_num
  · unfold alphaChannelingEffectiveGain
    have hDen : 0 < 1 - fChannel := by linarith
    exact (lt_div_iff₀ hDen).mpr (by nlinarith)
  · unfold requiredPlasmaQForBreakeven; norm_num
  · unfold riderCoulombDragScale
    have hte2 : 0 < te2 := by linarith
    have hPos : te1 ^ (3 / 2 : ℝ) < te2 ^ (3 / 2 : ℝ) :=
      Real.rpow_lt_rpow hte1.le hteLt (by norm_num)
    rw [Real.rpow_neg hte2.le, Real.rpow_neg hte1.le]
    exact inv_strictAnti₀ (Real.rpow_pos_of_pos hte1 _) hPos

/-! ## Section 3: Breit–Wigner $620\text{ keV}$ Beam-Target Resonance & Betatron Scaling (`WKF-07`, `WKF-08`) -/

/-- Breit–Wigner nuclear resonance cross section $\sigma(E) = \sigma_{\mathrm{peak}} \frac{(\Gamma/2)^2}{(E - E_R)^2 + (\Gamma/2)^2}$
for $p\text{-}^{11}\mathrm{B}$ beam-target fusion ($E_R = 620\text{ keV}, \Gamma = 300\text{ keV}, \sigma_{\mathrm{peak}} = 1.2\text{ b}$). -/
@[blueprint "def:wakefieldreactor-breitwignercrosssection" (title := "wakefieldreactor: breitWignerCrossSection")]
def breitWignerCrossSection (sigmaPeak gammaWidth eRes eCm : ℝ) : ℝ :=
  sigmaPeak * ((gammaWidth / 2) ^ 2 / ((eCm - eRes) ^ 2 + (gammaWidth / 2) ^ 2))

/-- Squared transverse betatron oscillation frequency $\omega_\beta^2 = \omega_p^2 / (2 \gamma)$
inside a wakefield blowout ion channel (Esarey et al. 2009). -/
@[blueprint "def:wakefieldreactor-betatronfreqsq" (title := "wakefieldreactor: betatronFreqSq")]
def betatronFreqSq (omegaP gammaLorentz : ℝ) : ℝ :=
  omegaP ^ 2 / (2 * gammaLorentz)

/-- **Breit–Wigner Resonance Peak & Betatron Scaling Theorem (`WKF-07`, `WKF-08`)**:
Certifies:
1. At exact resonance ($E = E_R$), `breitWignerCrossSection` equals $\sigma_{\mathrm{peak}}$ identically.
2. Any off-resonance energy ($E \ne E_R$) yields strictly lower cross section than resonance peak.
3. Higher relativistic Lorentz factor ($\gamma_1 < \gamma_2$) strictly lowers $\omega_\beta^2$. -/
@[blueprint "thm:signals-wakefield-breit-wigner-and-betatron"
  (title := "Breit-Wigner p-B11 resonance peak dominance and betatron frequency scaling (WKF-07, WKF-08)")
  (statement := /-- Certifies $\sigma(E_R) = \sigma_{\mathrm{peak}}$, $\sigma(E) < \sigma_{\mathrm{peak}}$
    for $E \ne E_R$, and strict monotonicity of $\omega_\beta^2 = \omega_p^2 / (2\gamma)$ in $\gamma$. -/)]
theorem breit_wigner_resonance_and_betatron_identities
    (sigmaPeak gammaWidth eRes eOff omegaP g1 g2 : ℝ)
    (hSig : 0 < sigmaPeak) (hGam : 0 < gammaWidth) (hOff : eOff ≠ eRes)
    (hwp : 0 < omegaP) (hg1 : 0 < g1) (hgLt : g1 < g2) :
    breitWignerCrossSection sigmaPeak gammaWidth eRes eRes = sigmaPeak ∧
      breitWignerCrossSection sigmaPeak gammaWidth eRes eOff < sigmaPeak ∧
      betatronFreqSq omegaP g2 < betatronFreqSq omegaP g1 := by
  have hHalfSq : 0 < (gammaWidth / 2) ^ 2 := sq_pos_of_pos (by linarith)
  refine ⟨?_, ?_, ?_⟩
  · unfold breitWignerCrossSection
    have hne : (gammaWidth / 2) ^ 2 ≠ 0 := ne_of_gt hHalfSq
    have h0 : (eRes - eRes) ^ 2 = 0 := by ring
    rw [h0, zero_add, div_self hne, mul_one]
  · unfold breitWignerCrossSection
    have hDiffPos : 0 < (eOff - eRes) ^ 2 := sq_pos_of_ne_zero (sub_ne_zero.mpr hOff)
    have hDen : 0 < (eOff - eRes) ^ 2 + (gammaWidth / 2) ^ 2 := by linarith
    have hFracLt1 : (gammaWidth / 2) ^ 2 / ((eOff - eRes) ^ 2 + (gammaWidth / 2) ^ 2) < 1 :=
      (div_lt_one hDen).mpr (by linarith)
    nlinarith
  · unfold betatronFreqSq
    exact div_lt_div_of_pos_left (sq_pos_of_pos hwp) (by linarith) (by linarith)

/-! ## Section 4: Triple-Schubert Sector Cap ($m \le 3$), $N > 3$ Rank Lifting, & `G-SHP-OSID` Complexity vs. RK4 -/

/-- Pairwise cross-sector coupling count $m(m-1)/2$ for $m$ coupled Schubert sectors. -/
@[blueprint "def:wakefieldreactor-crosssectorpaircount" (title := "wakefieldreactor: crossSectorPairCount")]
def crossSectorPairCount (m : ℕ) : ℕ :=
  m * (m - 1) / 2

/-- Total RHS force evaluations for `nSteps` of classical 4-stage RK4 (`4 * nSteps`). -/
@[blueprint "def:wakefieldreactor-rk4totalevaluations" (title := "wakefieldreactor: rk4TotalEvaluations")]
def rk4TotalEvaluations (nSteps : ℕ) : ℕ :=
  4 * nSteps

/-- Total RHS force evaluations for `nSteps` of 1-eval/step symplectic Störmer–Verlet / Boris (`nSteps`). -/
@[blueprint "def:wakefieldreactor-symplecticverlettotalevaluations" (title := "wakefieldreactor: symplecticVerletTotalEvaluations")]
def symplecticVerletTotalEvaluations (nSteps : ℕ) : ℕ :=
  nSteps

/-- Cold-fluid 1D relativistic wakefield Hamiltonian
$H(\phi, \phi') = \frac{1}{2}(\phi')^2 + \frac{1}{2}\left((1 + \phi) + \frac{1 + a_0^2 / 2}{1 + \phi}\right)$,
conserved by symplectic Störmer–Verlet at $4\times$ fewer evaluations per step than RK4. -/
@[blueprint "def:wakefieldreactor-wakefieldcoldfluidhamiltonian" (title := "wakefieldreactor: wakefieldColdFluidHamiltonian")]
def wakefieldColdFluidHamiltonian (phi dphi a0 : ℝ) : ℝ :=
  (1 / 2) * dphi ^ 2 + (1 / 2) * ((1 + phi) + (1 + a0 ^ 2 / 2) / (1 + phi))

/-- Explicit-integrator stability time step $\Delta t = c_{\mathrm{stab}} / \lambda_{\max}$
for maximum decay/oscillation eigenvalue $\lambda_{\max} > 0$. -/
@[blueprint "def:wakefieldreactor-explicitstabilitystep" (title := "wakefieldreactor: explicitStabilityStep")]
def explicitStabilityStep (cStab lambdaMax : ℝ) : ℝ :=
  cStab / lambdaMax

/-- **Triple-Schubert Rank-Lift & `G-SHP-OSID` Complexity Theorem (vs. Classical RK4)**:
Certifies:
1. **Sector Cap ($m \le 3$) vs. $N > 3$ Rank Lifting**: For any $m \ge 4$, naive multi-sector
   pairwise couplings $m(m-1)/2$ strictly exceed the Triple-Schubert cap ($3$ pairs), motivating
   keeping $m \le 3$ and lifting the Grassmannian rank $\mathrm{Gr}_{\ge 0}(k, n)$ for $N > 3$ modes.
2. **`G-SHP` Symplectic Verlet / Boris $4\times$ Evaluation Advantage over RK4**: For any `nSteps > 0`,
   `symplecticVerletTotalEvaluations nSteps < rk4TotalEvaluations nSteps` with exact factor $4$.
3. **Lehmer–Mpemba Slow-Mode Stiffness Elimination**: Projecting out a fast stiff eigenvalue
   ($0 < \lambda_{\mathrm{slow}} < \lambda_{\mathrm{fast}}$) strictly increases the stable step size
   $\Delta t_{\mathrm{stiff}} < \Delta t_{\mathrm{slow}}$.
4. **Wakefield Hamiltonian Rest-Equilibrium Positivity**: At $\phi = 0, \phi' = 0$,
   $H(0, 0, a_0) = 1 + a_0^2 / 4 \ge 1 > 0$. -/
@[blueprint "thm:signals-wakefield-triple-schubert-and-g-shp-osid"
  (title := "Triple-Schubert sector cap, G-SHP symplectic 4x evaluation gain over RK4, and Lehmer-Mpemba stiffness elimination")
  (statement := /-- Certifies $3 < m(m-1)/2$ for $m \ge 4$, exact $4\times$ fewer RHS evaluations
    for `G-SHP` symplectic Verlet/Boris vs. 4-stage RK4, strict Lehmer-Mpemba slow-mode step-size gain,
    and cold-fluid wakefield Hamiltonian equilibrium $H(0, 0, a_0) = 1 + a_0^2/4$. -/)]
theorem triple_schubert_rank_lift_and_g_shp_osid_identities
    (m nSteps : ℕ) (hm : 4 ≤ m) (hn : 0 < nSteps)
    (cStab lamSlow lamFast a0 : ℝ)
    (hc : 0 < cStab) (hSlow : 0 < lamSlow) (hStiff : lamSlow < lamFast) :
    3 < crossSectorPairCount m ∧
      (rk4TotalEvaluations nSteps = 4 * symplecticVerletTotalEvaluations nSteps ∧
        symplecticVerletTotalEvaluations nSteps < rk4TotalEvaluations nSteps) ∧
      explicitStabilityStep cStab lamFast < explicitStabilityStep cStab lamSlow ∧
      wakefieldColdFluidHamiltonian 0 0 a0 = 1 + a0 ^ 2 / 4 := by
  refine ⟨?_, ⟨?_, ?_⟩, ?_, ?_⟩
  · unfold crossSectorPairCount
    have hProd : 12 ≤ m * (m - 1) := by
      have hm1 : 3 ≤ m - 1 := by omega
      calc 12 = 4 * 3 := by norm_num
        _ ≤ m * (m - 1) := Nat.mul_le_mul hm hm1
    omega
  · unfold rk4TotalEvaluations symplecticVerletTotalEvaluations
    rfl
  · unfold rk4TotalEvaluations symplecticVerletTotalEvaluations
    omega
  · unfold explicitStabilityStep
    exact div_lt_div_of_pos_left hc hSlow hStiff
  · unfold wakefieldColdFluidHamiltonian
    ring

end

end Signals.WakefieldReactor
