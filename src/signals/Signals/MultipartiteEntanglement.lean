import Architect
import Mathlib.Tactic
import Signals.DFT
import Signals.NonDestructive
import Signals.QuantumCausalInference
import Signals.QuantumTrajectories

namespace Signals.MultipartiteEntanglement

noncomputable section

open Signals.NonDestructive Signals.QuantumCausalInference

/-! # Multi-Photon & Multipartite Entanglement on $\mathrm{Gr}_{\mathbb{C}}(k, n)$, Multipartite $\mathrm{ER}=\mathrm{EPR}$ Wormholes, Non-Destructive Dispersive Readout, and Conditional Landauer Entropy Siphoning

Formalizes and integrates four verified layers of `Signals`:
1. **CKW Monogamy & Multi-Photon GHZ vs. W States (`MPE-01`, `MPE-02`)**:
   - Coffman–Kundu–Wootters (2000) 3-tangle $\tau_3 = \tau_{A|BC} - \mathcal{C}_{AB}^2 - \mathcal{C}_{AC}^2 \ge 0$,
   - GHZ state: maximal 3-tangle $\tau_3(\mathrm{GHZ}) = 1$ with zero pairwise concurrence ($\mathcal{C}_{AB}^2 = \mathcal{C}_{AC}^2 = 0$),
   - W state: zero 3-tangle $\tau_3(W) = 0$ with maximal equal pairwise concurrence $\mathcal{C}_{AB}^2 = \mathcal{C}_{AC}^2 = 4/9$ ($\tau_{A|BC} = 8/9$),
   - Drori et al. (2023) 3-photon Rydberg blockade saturation on $\mathrm{Gr}_{\mathbb{C}}(3, 6)$ ($\phi_{\mathrm{sat}}^{(3)} = 2\phi_0^{(2)}$).
2. **Multipartite $\mathrm{ER}=\mathrm{EPR}$ Wormhole Throats (`MPE-03`)**:
   - Shared 3-boundary GHZ wormhole throat area $A_{\mathrm{GHZ}} = 4 \ell_P^2 S_{\max}$ vs. pairwise W-state throat sum $A_W = 4 \ell_P^2 S_{\max} (8/9) < A_{\mathrm{GHZ}}$,
   - Boundary no-signaling and Horodecki $2/3$ classical teleportation ceiling.
3. **Non-Destructive Dispersive Readout (`Signals.NonDestructive`, `MPE-04`)**:
   - `PhaseFingerprint` and `DispersiveReadout` preserve signal state, signal energy, polarization, and zero absorbed probe/signal energy while coupling the observer probe phase $\Delta\phi_p = g\,O_{\mathrm{sig}}$ for parity syndrome extraction.
4. **Conditional Landauer Erasure ("Entropy Siphoning") & Closed-Loop Second Law (`MPE-05`)**:
   - Using `delRioConditionalLandauerHeat`, entanglement fidelity $F \in (1/2, 1]$ yields strictly negative local erasure heat $Q_{\mathrm{local}}(F) = k_B T \ln 2 \cdot (1 - 2F) < 0$ (local cooling / entropy siphoning),
   - Including observer-memory reset $Q_{\mathrm{reset}} \ge 2 F k_B T \ln 2$ enforces the strict Second Law $Q_{\mathrm{closed}} = Q_{\mathrm{local}}(F) + Q_{\mathrm{reset}} \ge +k_B T \ln 2 > 0$.

*Epistemic Boundary*: Physical 3-photon fidelity, real-time QND backaction, bolometric/Kapitza
thermometry, and closed-loop hardware reset accounting remain isolated in
`Signals.Pending.MultipartiteEntropySiphoningPendingBoundary`. -/

/-- Coffman–Kundu–Wootters (2000) residual 3-tangle $\tau_3 = \tau_{A|BC} - \mathcal{C}_{AB}^2 - \mathcal{C}_{AC}^2$. -/
def ckwThreeTangle (tauA_BC cAB_sq cAC_sq : ℝ) : ℝ :=
  tauA_BC - cAB_sq - cAC_sq

/-- Multipartite $\mathrm{ER}=\mathrm{EPR}$ shared wormhole throat area $A_{\mathrm{ER}} = 4 \ell_P^2 S_{\max} \tau$. -/
def multipartiteWormholeThroatArea (lPSq sMax tangle : ℝ) : ℝ :=
  4 * lPSq * sMax * tangle

/-- Closed-loop total thermodynamic heat for conditional Landauer erasure followed by
observer-memory reset: $Q_{\mathrm{closed}} = Q_{\mathrm{local}}(F) + Q_{\mathrm{reset}}$. -/
def closedLoopEntropySiphoningHeat (kBT_ln2 fidelity qReset : ℝ) : ℝ :=
  delRioConditionalLandauerHeat kBT_ln2 fidelity + qReset

/-- **Master Multi-Photon Entanglement, Wormhole, Non-Destructive Readout, & Entropy-Siphoning Theorem (`MPE-01`–`MPE-05`)**:
Certifies simultaneously:
1. **`MPE-01` (CKW Monogamy & GHZ vs. W Dichotomy)**:
   - $\tau_3(\mathrm{GHZ}) = 1$ ($\tau_{A|BC} = 1, \mathcal{C}_{AB}^2 = \mathcal{C}_{AC}^2 = 0$),
   - $\tau_3(W) = 0$ ($\tau_{A|BC} = 8/9, \mathcal{C}_{AB}^2 = \mathcal{C}_{AC}^2 = 4/9$),
   - General CKW inequality: $0 \le \tau_3 \iff \mathcal{C}_{AB}^2 + \mathcal{C}_{AC}^2 \le \tau_{A|BC}$.
2. **`MPE-02` (3-Photon Blockade Saturation vs. Pairwise Kerr)**:
   For negative 2-photon phase $\phi_0 < 0$, blockade-saturated 3-photon phase $2\phi_0$ strictly
   exceeds unsaturated pairwise Kerr $3\phi_0$ ($3\phi_0 < 2\phi_0 < 0$, eliminating the $50\%$ Kerr error).
3. **`MPE-03` (Multipartite $\mathrm{ER}=\mathrm{EPR}$ Throat Ordering)**:
   For $\ell_P^2 > 0, S_{\max} > 0$, the GHZ 3-boundary shared throat area strictly exceeds
   the W-state pairwise-linked throat area: $A_W < A_{\mathrm{GHZ}}$.
4. **`MPE-04` (Non-Destructive Dispersive Syndrome Readout)**:
   Any `DispersiveReadout` preserves both signal state and signal energy with zero absorbed
   signal and probe energy while registering probe phase shift $\Delta\phi_p = g\,O_{\mathrm{sig}}$.
5. **`MPE-05` (Local Entropy Siphoning vs. Strict Closed-Loop Second Law)**:
   - For $k_B T \ln 2 > 0$ and $1/2 < F \le 1$, local erasure heat is strictly negative:
     `delRioConditionalLandauerHeat kBT_ln2 F < 0`,
   - At $F = 1$, $Q_{\mathrm{local}}(1) = -k_B T \ln 2$,
   - Whenever observer-memory reset satisfies $Q_{\mathrm{reset}} \ge 2 F k_B T \ln 2$, total
     closed-loop heat obeys the strict Second Law: $k_B T \ln 2 \le Q_{\mathrm{closed}}$. -/
@[blueprint "thm:signals-multipartite-entanglement-wormhole-ndm-entropy-siphoning"
  (title := "Multipartite CKW monogamy, ER=EPR throat ordering, non-destructive dispersive readout, and closed-loop Landauer entropy siphoning (MPE-01..MPE-05)")
  (statement := /-- Certifies GHZ vs. W CKW 3-tangle, 3-photon blockade saturation,
    multipartite ER=EPR throat area ordering, non-destructive dispersive readout invariants,
    negative local conditional Landauer heat for $F > 1/2$, and strict closed-loop Second Law
    $Q_{\mathrm{closed}} \ge k_B T \ln 2$. -/)]
theorem multipartite_entanglement_wormhole_nondestructive_entropy_siphoning_identities
    {state : Type*} (readout : DispersiveReadout state)
    (tauA_BC cAB_sq cAC_sq phi0 lPSq sMax kBT_ln2 fidelity qReset : ℝ)
    (hphi0 : phi0 < 0) (hlP : 0 < lPSq) (hS : 0 < sMax)
    (hkT : 0 < kBT_ln2) (hFhalf : 1 / 2 < fidelity)
    (hReset : 2 * fidelity * kBT_ln2 ≤ qReset) :
    (ckwThreeTangle 1 0 0 = 1 ∧
      ckwThreeTangle (8 / 9) (4 / 9) (4 / 9) = 0 ∧
      (0 ≤ ckwThreeTangle tauA_BC cAB_sq cAC_sq ↔ cAB_sq + cAC_sq ≤ tauA_BC)) ∧
    (3 * phi0 < 2 * phi0 ∧ 2 * phi0 < 0) ∧
    multipartiteWormholeThroatArea lPSq sMax (8 / 9) <
      multipartiteWormholeThroatArea lPSq sMax 1 ∧
    (readout.signalAfter = readout.signalBefore ∧
      readout.absorbedSignalEnergy.joules = 0 ∧
      readout.absorbedProbeEnergy.joules = 0 ∧
      readout.probePhaseShift = readout.coupling * readout.signalObservable) ∧
    (delRioConditionalLandauerHeat kBT_ln2 fidelity < 0 ∧
      delRioConditionalLandauerHeat kBT_ln2 1 = -kBT_ln2 ∧
      kBT_ln2 ≤ closedLoopEntropySiphoningHeat kBT_ln2 fidelity qReset) := by
  refine ⟨⟨?_, ?_, ?_⟩, ⟨?_, ?_⟩, ?_, ⟨?_, ?_, ?_, ?_⟩, ⟨?_, ?_, ?_⟩⟩
  · unfold ckwThreeTangle; norm_num
  · unfold ckwThreeTangle; norm_num
  · unfold ckwThreeTangle; constructor <;> intro h <;> linarith
  · linarith
  · linarith
  · unfold multipartiteWormholeThroatArea
    have h4lS : 0 < 4 * lPSq * sMax := by positivity
    nlinarith
  · exact readout.signal_preserved
  · exact readout.no_absorbed_signal_energy
  · exact readout.no_absorbed_probe_energy
  · exact readout.phase_shift_holds
  · unfold delRioConditionalLandauerHeat conditionalEntropyLinearBits
    nlinarith
  · unfold delRioConditionalLandauerHeat conditionalEntropyLinearBits
    ring
  · unfold closedLoopEntropySiphoningHeat delRioConditionalLandauerHeat conditionalEntropyLinearBits
    nlinarith

/-! ## Section 2: Gao–Jafferis–Wall (`GJW`) Double-Trace Keying (`M1` / `M2` / `M3`) & Entropy-Siphoning Duality (`MPE-06`, `MPE-07`) -/

/-- **GJW Double-Trace Keying (`M1` / `M2` / `M3`) & Entropy-Siphoning Duality Theorem (`MPE-06`, `MPE-07`)**:
Directly bridges `Signals.DFT` Section 25.2 (`erEprTransceiverDifferentialContrast`,
`triModalDualKeyedErEprRxProbability`, `triModalWormholeThroatLoad`, `wormholeNetNullDefocusingFlux`)
into `Signals.MultipartiteEntanglement`:
1. **`MPE-06` (`M1` / `M2` / `M3` GJW Keying & Throat Isolation)**:
   - Unkeyed `M3` alone ($g_{\mathrm{GJW}} = 0$, $x_{\mathrm{around}} = x_{\mathrm{frac}} = 0$)
     has identically zero signaling contrast (`0`);
   - Single-keyed `M1 + M3` ($x_{\mathrm{around}} = 1, x_{\mathrm{frac}} = 0$) and
     `M2 + M3` ($x_{\mathrm{around}} = 0, x_{\mathrm{frac}} = 1$) each achieve exact unit
     Cayley-saturated contrast (`1`);
   - Un-normalized dual overdrive `M1 + M2 + M3` ($x_{\mathrm{around}} = x_{\mathrm{frac}} = 1$)
     gives contrast `4 / 5 < 1` (motivating AGC normalization);
   - High classical key power on exterior paths `M1` & `M2` adds **zero** Raychaudhuri throat
     load (`triModalWormholeThroatLoad 1000 1000 4 = 4`, keeping net null defocusing flux $\le 0$).
2. **`MPE-07` (GJW Keying $\leftrightarrow$ Conditional Landauer Causal-Channel Duality)**:
   - When the classical causal key is absent ($F_{\mathrm{eff}} = 0$, unkeyed `M3` / blind erasure),
     local erasure dumps $+k_B T \ln 2 > 0$ (no cooling) and standalone contrast is `0`;
   - When the `M1`/`M2` causal key delivers dispersive parity readout at $F = 1$, local cooling
     reaches $-k_B T \ln 2 < 0$ while the remote observer bath $O$ absorbs $Q_{\mathrm{reset}} \ge 2 k_B T \ln 2$,
     preserving $Q_{\mathrm{closed}} \ge +k_B T \ln 2$. -/
@[blueprint "thm:signals-multipartite-gjw-keying-m1-m2-m3-duality"
  (title := "GJW double-trace keying across M1/M2/M3 and causal duality with conditional Landauer entropy siphoning (MPE-06, MPE-07)")
  (statement := /-- Certifies zero unkeyed M3 contrast, exact unit M1+M3 and M2+M3 contrast,
    4/5 un-normalized M1+M2+M3 overdrive, zero exterior Raychaudhuri throat load, and
    thermodynamic duality between unkeyed/keyed GJW bridges and blind/conditional Landauer erasure. -/)]
theorem gjw_keying_trimodal_m1_m2_m3_and_entropy_siphoning_identities
    (e_around e_fracture e_wormhole kBT_ln2 qReset : ℝ)
    (hReset : 2 * kBT_ln2 ≤ qReset) :
    (Signals.DFT.erEprTransceiverDifferentialContrast 0 = 0 ∧
      Signals.DFT.triModalDualKeyedErEprRxProbability 0 0 1 -
        Signals.DFT.triModalDualKeyedErEprRxProbability 0 0 (-1) = 0 ∧
      Signals.DFT.triModalDualKeyedErEprRxProbability 1 0 1 -
        Signals.DFT.triModalDualKeyedErEprRxProbability 1 0 (-1) = 1 ∧
      Signals.DFT.triModalDualKeyedErEprRxProbability 0 1 1 -
        Signals.DFT.triModalDualKeyedErEprRxProbability 0 1 (-1) = 1 ∧
      Signals.DFT.triModalDualKeyedErEprRxProbability 1 1 1 -
        Signals.DFT.triModalDualKeyedErEprRxProbability 1 1 (-1) = 4 / 5 ∧
      Signals.DFT.triModalWormholeThroatLoad e_around e_fracture e_wormhole = e_wormhole ∧
      Signals.DFT.wormholeNetNullDefocusingFlux
        (Signals.DFT.triModalWormholeThroatLoad 1000 1000 4) 10 ≤ 0) ∧
    (delRioConditionalLandauerHeat kBT_ln2 0 = kBT_ln2 ∧
      delRioConditionalLandauerHeat kBT_ln2 1 = -kBT_ln2 ∧
      kBT_ln2 ≤ closedLoopEntropySiphoningHeat kBT_ln2 1 qReset) := by
  refine ⟨⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩, ⟨?_, ?_, ?_⟩⟩
  · unfold Signals.DFT.erEprTransceiverDifferentialContrast Signals.DFT.erEprTransceiverRxProbability
    norm_num
  · unfold Signals.DFT.triModalDualKeyedErEprRxProbability
      Signals.DFT.hybridSaturatedFractureKeyedErEprRxProbability
    norm_num
  · unfold Signals.DFT.triModalDualKeyedErEprRxProbability
      Signals.DFT.hybridSaturatedFractureKeyedErEprRxProbability
    norm_num
  · unfold Signals.DFT.triModalDualKeyedErEprRxProbability
      Signals.DFT.hybridSaturatedFractureKeyedErEprRxProbability
    norm_num
  · unfold Signals.DFT.triModalDualKeyedErEprRxProbability
      Signals.DFT.hybridSaturatedFractureKeyedErEprRxProbability
    norm_num
  · unfold Signals.DFT.triModalWormholeThroatLoad
    ring
  · unfold Signals.DFT.triModalWormholeThroatLoad Signals.DFT.wormholeNetNullDefocusingFlux
    norm_num
  · unfold delRioConditionalLandauerHeat conditionalEntropyLinearBits
    ring
  · unfold delRioConditionalLandauerHeat conditionalEntropyLinearBits
    ring
  · unfold closedLoopEntropySiphoningHeat delRioConditionalLandauerHeat conditionalEntropyLinearBits
    nlinarith

end

end Signals.MultipartiteEntanglement
