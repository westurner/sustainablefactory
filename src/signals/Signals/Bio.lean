module

public import Signals.Bio.JeffreyKleinQuadric
public import Signals.Bio.JeffreyPluckerGeneral
public import Signals.Bio.SuperradiantBio

@[expose] public section

/-!
# Quantum Biological Simulation (`Signals.Bio`)

Umbrella module importing the formal Lean 4 biological Grassmannian stack:
- `Signals.Bio.JeffreyKleinQuadric`: `Gr_ℂ(2, 4)` Klein quadric preservation and
  2×2 Modified Gram–Schmidt invertibility under Lüders–Jeffrey conditioning
  (`BIO-QCI-01`, `BIO-QCI-14`).
- `Signals.Bio.JeffreyPluckerGeneral`: arbitrary-rank `Gr_ℂ(k, n)` multi-channel
  Lüders–Jeffrey Plücker covariance and three-term Grassmann–Plücker preservation
  (`BIO-QCI-06`, `BIO-QCI-07`, `BIO-QCI-08`).
- `Signals.Bio.SuperradiantBio`: ENZ Maxwell–Bloch cooperativity rescue for
  `BIO-QCI-06`, `1/N` LH2 superabsorption capture-time scaling (`BIO-QCI-17`),
  tryptophan mega-network UV superradiant quantum yield (`BIO-QCI-18`), and
  selective `ℓ = 1, 4` Zel'dovich OAM amplification (`TSB`).
-/
