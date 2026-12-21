module

public import Architect
public import Physlib.Electromagnetism.Dynamics.Basic

@[expose] public section

namespace Signals.Physlib

open Electromagnetism

/-- Free-space permittivity and permeability are positive in Physlib's model. -/
@[blueprint "lem:physlib-freespace-constants-positive" (title := "physlib: freeSpace_constants_positive")]
lemma freeSpace_constants_positive (space : FreeSpace) :
    0 < space.ε₀ ∧ 0 < space.μ₀ := by
  exact ⟨space.ε₀_pos, space.μ₀_pos⟩

end Signals.Physlib
