module

public import Mathlib.Basic.Complex.Basic
public import Signals.Plabic
public import Signals.ATSC.KleinQuadric

@[expose] public section

namespace Signals.ATSC

open Signals.SatoGrassmannian.SchubertQFIM

/-- 4 independent face weights `(f1, f2, f3, f4)` on the reduced `Gr(2,4)` Plabic graph. -/
structure PlabicFaceWeights where
  f1 : ℂ
  f2 : ℂ
  f3 : ℂ
  f4 : ℂ

/--
Boundary-measurement map from Plabic face weights to `Gr_C(2,4)` Plücker coordinates:
`p12 = 1, p13 = f1, p14 = f1*f2, p23 = f3, p24 = f3*(f2 + f4), p34 = f1*f3*f4`.
-/
def pluckerFromFaces (w : PlabicFaceWeights) : Plucker6 :=
  mkPlucker6 1 w.f1 (w.f1 * w.f2) w.f3 (w.f3 * (w.f2 + w.f4)) (w.f1 * w.f3 * w.f4)

/-- Exact `Q4` by construction: every face-weight tuple lies on the Klein quadric. -/
theorem pluckerFromFaces_on_Q4 (w : PlabicFaceWeights) :
    OnKleinQuadric (pluckerFromFaces w) := by
  dsimp [OnKleinQuadric, kleinQuadricResidual, pluckerFromFaces, mkPlucker6]
  ring

/--
Plabic square move (cluster mutation) around the internal face weight `f4`
when a multipath echo crosses a pre/post-echo chart boundary (requires `f4 ≠ 0`, `1 + f4 ≠ 0`).
-/
noncomputable def plabicSquareMove (w : PlabicFaceWeights) : PlabicFaceWeights :=
  let s := 1 + w.f4
  { f1 := w.f1 * s
    f2 := w.f2 * w.f4 / s
    f3 := w.f3 * s
    f4 := w.f4⁻¹ }

/--
Square-move invariance: re-charting the equalizer via a Plabic square move
preserves the Klein quadric manifold identically.
-/
theorem plabicSquareMove_preserves_Q4 (w : PlabicFaceWeights) :
    OnKleinQuadric (pluckerFromFaces (plabicSquareMove w)) :=
  pluckerFromFaces_on_Q4 (plabicSquareMove w)

/--
Involution of the central face weight under two consecutive square moves
(valid when `f4 ≠ 0`).
-/
theorem plabicSquareMove_f4_involutive (w : PlabicFaceWeights) :
    (plabicSquareMove (plabicSquareMove w)).f4 = w.f4 := by
  dsimp [plabicSquareMove]
  exact inv_inv w.f4

/--
Pole-free `Gr_ℂ(2,4)` VRC bridge to `Signals.Plabic.gr24HomogeneousVRC`:
for any `(x1, x2, xX)`, the Plabic VRC boundary matrix satisfies the
exact Klein quadric relation via `gr24_vrc_regular_at_resonance_and_plucker_checks`.
-/
theorem plabic_vrc_klein_quadric_bridge (x1 x2 xX : ℂ) :
    let vrc := Signals.Plabic.gr24HomogeneousVRC x1 x2 xX
    let B := vrc.boundaryMatrix
    OnKleinQuadric (mkPlucker6
      (Signals.Plabic.plucker2x4Minor B 0 1)
      (Signals.Plabic.plucker2x4Minor B 0 2)
      (Signals.Plabic.plucker2x4Minor B 0 3)
      (Signals.Plabic.plucker2x4Minor B 1 2)
      (Signals.Plabic.plucker2x4Minor B 1 3)
      (Signals.Plabic.plucker2x4Minor B 2 3)) := by
  dsimp [OnKleinQuadric, kleinQuadricResidual, mkPlucker6,
    Signals.Plabic.gr24HomogeneousVRC, Signals.Plabic.VectorRelationConfiguration.boundaryMatrix,
    Signals.Plabic.plucker2x4Minor]
  ring

end Signals.ATSC
