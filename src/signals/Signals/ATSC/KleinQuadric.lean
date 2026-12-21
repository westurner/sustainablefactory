module

public import Mathlib.Basic.Complex.Basic
public import Signals.SatoGrassmannian.SchubertQFIM

@[expose] public section

namespace Signals.ATSC

open Signals.SatoGrassmannian.SchubertQFIM

/-- Construct a `Plucker6` (`EuclideanSpace ℂ (Fin 6)`) from 6 Plücker coordinates `(p12, p13, p14, p23, p24, p34)`. -/
def mkPlucker6 (p12 p13 p14 p23 p24 p34 : ℂ) : Plucker6 :=
  WithLp.equiv 2 (Fin 6 → ℂ) |>.symm ![p12, p13, p14, p23, p24, p34]

/-- Klein quadric `Q4` invariant on `Signals.SatoGrassmannian.SchubertQFIM.Plucker6`:
`p12*p34 - p13*p24 + p14*p23 = 0`. -/
def kleinQuadricResidual (p : Plucker6) : ℂ :=
  p 0 * p 5 - p 1 * p 4 + p 2 * p 3

/-- Predicate asserting a `Plucker6` vector lies on the Klein quadric `Q4`. -/
def OnKleinQuadric (p : Plucker6) : Prop :=
  kleinQuadricResidual p = 0

/--
Closed-form first-order Newton-Cayley projection onto `Q4`.
Avoids 4x4 SVD in WGSL: projects empirical bivector `p` along `∇Q4(p)`
to eliminate alias/AWGN off-quadric energy in `O(1)` operations.
-/
noncomputable def projectQ4 (p : Plucker6) : Plucker6 :=
  let r := kleinQuadricResidual p
  let normSq : ℝ :=
    Complex.normSq (p 0) + Complex.normSq (p 1) + Complex.normSq (p 2) +
    Complex.normSq (p 3) + Complex.normSq (p 4) + Complex.normSq (p 5)
  let α : ℂ := if normSq = 0 then 0 else r / (normSq : ℂ)
  mkPlucker6
    (p 0 - α * starRingEnd ℂ (p 5))
    (p 1 + α * starRingEnd ℂ (p 4))
    (p 2 - α * starRingEnd ℂ (p 3))
    (p 3 - α * starRingEnd ℂ (p 2))
    (p 4 + α * starRingEnd ℂ (p 1))
    (p 5 - α * starRingEnd ℂ (p 0))

/--
Phase-invariance of `Q4`: global carrier rotation `e^{iθ}` scales all Plücker
coordinates by `e^{2iθ}`, preserving the Klein quadric manifold.
-/
theorem kleinQuadric_phase_invariant (p : Plucker6) (θ : ℝ)
    (h : OnKleinQuadric p) :
    OnKleinQuadric (Complex.exp (Complex.I * (2 * θ)) • p) := by
  dsimp [OnKleinQuadric, kleinQuadricResidual] at h ⊢
  calc
    (Complex.exp (Complex.I * (2 * ↑θ)) * p.ofLp 0) * (Complex.exp (Complex.I * (2 * ↑θ)) * p.ofLp 5) -
        (Complex.exp (Complex.I * (2 * ↑θ)) * p.ofLp 1) * (Complex.exp (Complex.I * (2 * ↑θ)) * p.ofLp 4) +
        (Complex.exp (Complex.I * (2 * ↑θ)) * p.ofLp 2) * (Complex.exp (Complex.I * (2 * ↑θ)) * p.ofLp 3) =
      (Complex.exp (Complex.I * (2 * ↑θ))) ^ 2 * (p.ofLp 0 * p.ofLp 5 - p.ofLp 1 * p.ofLp 4 + p.ofLp 2 * p.ofLp 3) := by ring
    _ = (Complex.exp (Complex.I * (2 * ↑θ))) ^ 2 * 0 := by rw [h]
    _ = 0 := by ring

/--
Multi-Channel Schubert QFIM (`2x2` block for carrier phase `θ` and timing `τ`).
`g_QFIM = 4 * g_FS` on the Schubert tangent cell `Ω_(1,0)`.
-/
structure SchubertQFIM2x2 where
  g_θθ : ℝ
  g_θτ : ℝ
  g_ττ : ℝ
  pos_def : g_θθ > 0 ∧ g_θθ * g_ττ - g_θτ ^ 2 > 0

/-- Natural-gradient step `(Δθ, Δτ) = -η * g_QFIM⁻¹ * ∇L`. -/
noncomputable def qfimNaturalStep (M : SchubertQFIM2x2) (η grad_θ grad_τ : ℝ) : ℝ × ℝ :=
  let det := M.g_θθ * M.g_ττ - M.g_θτ ^ 2
  let dθ := -η * (M.g_ττ * grad_θ - M.g_θτ * grad_τ) / det
  let dτ := -η * (-M.g_θτ * grad_θ + M.g_θθ * grad_τ) / det
  (dθ, dτ)

/--
Sato Hardy-space projection `P_{H+}` in the DFT domain:
zeros negative frequencies to produce the 8-VSB analytic signal
without a time-domain Hilbert FIR filter.
-/
def hardyMask (N : ℕ) (k : Fin N) : ℂ :=
  if k.val = 0 ∨ 2 * k.val = N then 1
  else if 2 * k.val < N then 2
  else 0

end Signals.ATSC
