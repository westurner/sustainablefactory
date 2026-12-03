import Signals.Bio.JeffreyKleinQuadric
import Signals.Bio.JeffreyPluckerGeneral

/-!
# Quantum Biological Simulation (`Signals.Bio`)

Umbrella module importing the formal Lean 4 biological Grassmannian stack:
- `Signals.Bio.JeffreyKleinQuadric`: `Gr_ℂ(2, 4)` Klein quadric preservation and
  2×2 Modified Gram–Schmidt invertibility under Lüders–Jeffrey conditioning
  (`BIO-QCI-01`, `BIO-QCI-14`).
- `Signals.Bio.JeffreyPluckerGeneral`: arbitrary-rank `Gr_ℂ(k, n)` multi-channel
  Lüders–Jeffrey Plücker covariance and three-term Grassmann–Plücker preservation
  (`BIO-QCI-06`, `BIO-QCI-07`, `BIO-QCI-08`).
-/
