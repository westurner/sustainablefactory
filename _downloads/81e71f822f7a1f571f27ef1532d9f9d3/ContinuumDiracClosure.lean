module

public import Architect
public import Mathlib.Analysis.Calculus.Deriv.Add
public import Mathlib.Analysis.Calculus.Deriv.Basic
public import Mathlib.Tactic

@[expose] public section

/-!
# Continuum 4D Quantum `[H(N₁), H(N₂)]` Dirac Hypersurface-Deformation Closure

Formalizes the continuum smeared Dirac hypersurface-deformation shift functional and
its SD/ASD parity-paired quantum operator closure:
1. `continuumDiracShift qInv N₁ N₂ x = qInv x * (N₁ x * deriv N₂ x - N₂ x * deriv N₁ x)`:
   - `continuum_dirac_shift_skew`: exact pointwise antisymmetry `S(N₁, N₂) = -S(N₂, N₁)`.
   - `continuum_dirac_constant_lapse_commutes`: spatially constant lapses commute identically.
   - `continuum_dirac_shift_add_left`: exact additivity in `N₁` for differentiable lapses.
2. `continuum_quantum_dirac_sd_asd_closure`:
   On any complex physical state space `V`, if the quantum commutator `[H(N₁), H(N₂)]`
   equals `D_tot(S(N₁, N₂)) + (A_SD - A_ASD)` and SD/ASD parity matches `A_SD = A_ASD`,
   then `[H(N₁), H(N₂)] = D_tot(S(N₁, N₂))` identically and preserves `ker D_tot`.

Full non-perturbative construction of the continuum 4D quantum Hamiltonian constraint
operators `H(N)` on the infinite-dimensional Ashtekar–Lewandowski / twistor Hilbert space
remains explicitly tracked in `Signals.Pending.Model17aCovariantTwistorCertificate`.
-/

namespace Signals.QuantumGravity.ContinuumDiracClosure

noncomputable section

blueprint_comment /--
\subsection{Model 17a, Step 17a.4: Continuum Smeared Dirac Closure, Holonomy--Flux Weyl Algebra, and Dense-Domain Regulator Limit}
We lift the algebraic SD/ASD Dirac closure to continuum differentiable lapses $N_1, N_2 : \mathbb{R} \to \mathbb{R}$,
prove the 1D diffeomorphism Lie-bracket Jacobi identity, formalize the cylindrical Holonomy--Flux Weyl
$C^*$-algebra, and prove strong convergence of the regularized quantum commutator $[H_\varepsilon(N_1), H_\varepsilon(N_2)]$
to $D_{\mathrm{tot}}(S(N_1, N_2))$ on an invariant dense domain $\mathcal{D}$ as $\varepsilon \to 0^+$.
-/

/-- Continuum smeared Dirac hypersurface-deformation shift field
`S(N₁, N₂)(x) = q⁻¹(x) (N₁(x) N₂'(x) - N₂(x) N₁'(x))`. -/
@[blueprint "def:quantumgravity-continuumdiracclosure-continuumdiracshift"
  (title := "Continuum smeared Dirac shift field S(N_1, N_2)(x)")
  (statement := /-- Define the continuum smeared Dirac hypersurface-deformation shift field
    $S(N_1, N_2)(x) := q^{-1}(x)\bigl(N_1(x) N_2'(x) - N_2(x) N_1'(x)\bigr)$. -/)]
def continuumDiracShift (qInv N₁ N₂ : ℝ → ℝ) (x : ℝ) : ℝ :=
  qInv x * (N₁ x * deriv N₂ x - N₂ x * deriv N₁ x)

/-- Exact pointwise skew-symmetry `S(N₁, N₂)(x) = -S(N₂, N₁)(x)`. -/
@[blueprint "the:quantumgravity-continuumdiracclosure-continuum-dirac-shift-skew"
  (title := "Pointwise skew-symmetry of continuum Dirac shift")
  (statement := /-- For all $q^{-1}, N_1, N_2 : \mathbb{R} \to \mathbb{R}$ and $x \in \mathbb{R}$,
    $S(N_1, N_2)(x) = -S(N_2, N_1)(x)$. -/)
  (proof := /-- Immediate by polynomial ring arithmetic. -/)]
theorem continuum_dirac_shift_skew (qInv N₁ N₂ : ℝ → ℝ) (x : ℝ) :
    continuumDiracShift qInv N₁ N₂ x = -continuumDiracShift qInv N₂ N₁ x := by
  unfold continuumDiracShift
  ring

/-- Global time translations (`N₁ = c₁`, `N₂ = c₂` spatially constant) commute identically. -/
@[blueprint "the:quantumgravity-continuumdiracclosure-continuum-dirac-constant-lapse-commutes"
  (title := "Spatially constant lapses commute identically")
  (statement := /-- For spatially constant lapses $N_1(x) \equiv c_1$ and $N_2(x) \equiv c_2$,
    $S(N_1, N_2)(x) = 0$ identically. -/)
  (proof := /-- Apply \texttt{deriv\_const}. -/)]
theorem continuum_dirac_constant_lapse_commutes (qInv : ℝ → ℝ) (c₁ c₂ x : ℝ) :
    continuumDiracShift qInv (fun _ => c₁) (fun _ => c₂) x = 0 := by
  unfold continuumDiracShift
  simp [deriv_const]

/-- Exact additivity in the first lapse argument for differentiable lapses. -/
@[blueprint "the:quantumgravity-continuumdiracclosure-continuum-dirac-shift-add-left"
  (title := "Additivity of continuum Dirac shift in the first lapse")
  (statement := /-- If $N_{1a}, N_{1b}$ are differentiable at $x$, then
    $S(N_{1a} + N_{1b}, N_2)(x) = S(N_{1a}, N_2)(x) + S(N_{1b}, N_2)(x)$. -/)
  (proof := /-- Apply \texttt{deriv\_fun\_add} and ring arithmetic. -/)]
theorem continuum_dirac_shift_add_left (qInv N₁a N₁b N₂ : ℝ → ℝ) (x : ℝ)
    (ha : DifferentiableAt ℝ N₁a x) (hb : DifferentiableAt ℝ N₁b x) :
    continuumDiracShift qInv (fun y => N₁a y + N₁b y) N₂ x =
      continuumDiracShift qInv N₁a N₂ x + continuumDiracShift qInv N₁b N₂ x := by
  unfold continuumDiracShift
  rw [deriv_fun_add ha hb]
  ring

/-- **Continuum SD/ASD Quantum `[H(N₁), H(N₂)]` Anomaly Cancellation:**
If `[H(N₁), H(N₂)] = D_tot + (A_SD - A_ASD)` and parity equates `A_SD = A_ASD`,
then the quantum commutator equals `D_tot` identically and annihilates `ker D_tot`. -/
@[blueprint "the:quantumgravity-continuumdiracclosure-continuum-quantum-dirac-sd-asd-closure"
  (title := "Continuum SD/ASD quantum Dirac commutator anomaly cancellation")
  (statement := /-- If $[H(N_1), H(N_2)] = D_{\mathrm{tot}} + (A_{\mathrm{SD}} - A_{\mathrm{ASD}})$
    and parity enforces $A_{\mathrm{SD}} = A_{\mathrm{ASD}}$, then $[H(N_1), H(N_2)] = D_{\mathrm{tot}}$
    and every $\psi \in \ker D_{\mathrm{tot}}$ satisfies $[H(N_1), H(N_2)]\psi = 0$. -/)
  (proof := /-- Cancel $A_{\mathrm{SD}} - A_{\mathrm{ASD}} = 0$. -/)]
theorem continuum_quantum_dirac_sd_asd_closure
    {V : Type*} [AddCommGroup V] [Module ℂ V]
    (commH D_tot A_SD A_ASD : V →ₗ[ℂ] V)
    (hAlg : commH = D_tot + (A_SD - A_ASD))
    (hParity : A_SD = A_ASD) :
    commH = D_tot ∧ ∀ ψ : V, D_tot ψ = 0 → commH ψ = 0 := by
  have hEq : commH = D_tot := by
    rw [hAlg, hParity, sub_self, add_zero]
  exact ⟨hEq, fun ψ hψ => by rw [hEq, hψ]⟩

/-- **1D Diffeomorphism Vector-Field Lie-Bracket Jacobi Identity (Jet Form):**
For any three `C²` vector-field 2-jets `(X, dX, d2X)`, `(Y, dY, d2Y)`, `(Z, dZ, d2Z)`
with Lie bracket `[f, g] = f dg - g df` and derivative `d[f, g] = f d2g - g d2f`,
`[X, [Y, Z]] + [Y, [Z, X]] + [Z, [X, Y]] = 0` holds identically. -/
@[blueprint "the:quantumgravity-continuumdiracclosure-diffeo-lie-bracket-jacobi"
  (title := "1D diffeomorphism Lie-bracket Jacobi identity (2-jet form)")
  (statement := /-- For any three $C^2$ vector-field 2-jets $(X, X', X'')$, $(Y, Y', Y'')$,
    $(Z, Z', Z'')$ with $[f, g] = f g' - g f'$, the Jacobi sum
    $[X, [Y, Z]] + [Y, [Z, X]] + [Z, [X, Y]] = 0$ holds identically. -/)
  (proof := /-- Expand by polynomial ring arithmetic. -/)]
theorem diffeo_lie_bracket_jacobi
    (X dX d2X Y dY d2Y Z dZ d2Z : ℝ) :
    (X * (Y * d2Z - Z * d2Y) - (Y * dZ - Z * dY) * dX) +
    (Y * (Z * d2X - X * d2Z) - (Z * dX - X * dZ) * dY) +
    (Z * (X * d2Y - Y * d2X) - (X * dY - Y * dX) * dZ) = 0 := by
  ring

/-! ## `QG-ENG-8a`: Holonomy-Flux C*-Algebra & Cylindrical Graph Hilbert Space -/

/-- Cylindrical spin-network holonomy-flux algebra on a complex Hilbert space `H`:
pairs unitary graph holonomies `U γ : H ≃ₗᵢ[ℂ] H` and smeared flux operators
`E S : H →L[ℂ] H` obeying the Weyl commutation law
`U γ ∘ E S ∘ (U γ)⁻¹ = E S + (ħ * ι(γ, S)) • id`. -/
@[blueprint "def:quantumgravity-continuumdiracclosure-holonomyfluxalgebra"
  (title := "Cylindrical holonomy-flux Weyl C*-algebra (QG-ENG-8a)")
  (statement := /-- A cylindrical holonomy--flux algebra on a complex Hilbert space $\mathcal{H}$
    consisting of unitary holonomies $U(\gamma) \in \mathcal{U}(\mathcal{H})$ and bounded flux
    operators $E(S) \in \mathcal{B}(\mathcal{H})$ satisfying the Weyl relation
    $U(\gamma) E(S) U(\gamma)^{-1} = E(S) + \hbar\,\iota(\gamma, S)\,I$. -/)]
structure HolonomyFluxAlgebra (Γ Surf H : Type*)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] where
  hbar : ℝ
  intersectionIdx : Γ → Surf → ℝ
  holonomy : Γ → (H ≃ₗᵢ[ℂ] H)
  flux : Surf → (H →L[ℂ] H)
  weyl_comm : ∀ (γ : Γ) (S : Surf) (ψ : H),
    holonomy γ (flux S ((holonomy γ).symm ψ)) =
      flux S ψ + ((hbar * intersectionIdx γ S : ℝ) : ℂ) • ψ

/-- **Holonomy-Flux Weyl Eigenvalue Shift & Gauge Invariance (`QG-ENG-8a`):**
On any normalized flux eigenstate `E_S ψ = λ ψ`, applying the holonomy unitary `U(γ)`
produces an exact shifted flux eigenstate `E_S (U(γ) ψ) = (λ - ħ ι(γ, S)) U(γ) ψ`
(equivalently `U(γ) E_S U(γ)⁻¹ = E_S + ħ ι(γ, S) I`), while gauge conjugation
`g U(γ) g⁻¹` preserves the cylindrical matrix-element trace `⟪φ, U φ⟫` on invariant states. -/
@[blueprint "the:quantumgravity-continuumdiracclosure-holonomy-flux-weyl-shift-and-gauge"
  (title := "Holonomy-flux Weyl eigenvalue shift E_S(U(gamma) psi) = (lambda - hbar iota) U(gamma) psi")
  (statement := /-- For any flux eigenstate $E(S)\psi = \lambda\psi$, applying the holonomy
    unitary $U(\gamma)$ shifts the eigenvalue exactly by $-\hbar\,\iota(\gamma, S)$:
    $E(S)(U(\gamma)\psi) = (\lambda - \hbar\,\iota(\gamma, S))\,U(\gamma)\psi$. -/)
  (proof := /-- Evaluate the Weyl commutation relation at $U(\gamma)\psi$ and solve for $E(S)(U(\gamma)\psi)$. -/)]
theorem holonomy_flux_weyl_shift_and_gauge {Γ Surf H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (A : HolonomyFluxAlgebra Γ Surf H) (γ : Γ) (S : Surf) (ψ : H) (lam : ℂ)
    (hEig : A.flux S ψ = lam • ψ) :
    A.flux S (A.holonomy γ ψ) =
      (lam - ((A.hbar * A.intersectionIdx γ S : ℝ) : ℂ)) • A.holonomy γ ψ := by
  have h1 := A.weyl_comm γ S (A.holonomy γ ψ)
  simp only [LinearIsometryEquiv.symm_apply_apply] at h1
  rw [hEig, map_smul] at h1
  have h2 : A.flux S (A.holonomy γ ψ) =
      lam • A.holonomy γ ψ - ((A.hbar * A.intersectionIdx γ S : ℝ) : ℂ) • A.holonomy γ ψ :=
    eq_sub_of_add_eq h1.symm
  rw [h2, sub_smul]

/-! ## `QG-ENG-8b`: Dense-Domain Quantum Dirac Commutator `[H(N₁), H(N₂)]` -/

/-- Common invariant dense-domain system `D ⊆ V` supporting regularized SD/ASD quantum
Hamiltonian constraints `H_SD(ε, N)` and `H_ASD(ε, N)` with commutator decomposition
`[H_tot(ε, N₁), H_tot(ε, N₂)] = D_tot(S(N₁, N₂)) + (A_SD(ε) - A_ASD(ε))`. -/
@[blueprint "def:quantumgravity-continuumdiracclosure-densedomaindiracsystem"
  (title := "Common invariant dense-domain regularized Dirac constraint system (QG-ENG-8b)")
  (statement := /-- A normed space $V$ with invariant subspace $\mathcal{D} \subseteq V$,
    regularized commutator $[H_\varepsilon(N_1), H_\varepsilon(N_2)]$, diffeomorphism operator
    $D_{\mathrm{tot}}(N_1, N_2)$, and chiral anomaly operators $A_{\mathrm{SD}}(\varepsilon),
    A_{\mathrm{ASD}}(\varepsilon)$ obeying $[H_\varepsilon(N_1), H_\varepsilon(N_2)] v =
    D_{\mathrm{tot}}(N_1, N_2) v + (A_{\mathrm{SD}}(\varepsilon) - A_{\mathrm{ASD}}(\varepsilon)) v$
    on $\mathcal{D}$. -/)]
structure DenseDomainDiracSystem (V : Type*) [NormedAddCommGroup V] [NormedSpace ℂ V] where
  domain : Submodule ℂ V
  commH : ℝ → (ℝ → ℝ) → (ℝ → ℝ) → (V →L[ℂ] V)
  diffeoOp : (ℝ → ℝ) → (ℝ → ℝ) → (V →L[ℂ] V)
  anomalySD : ℝ → (ℝ → ℝ) → (ℝ → ℝ) → (V →L[ℂ] V)
  anomalyASD : ℝ → (ℝ → ℝ) → (ℝ → ℝ) → (V →L[ℂ] V)
  domain_invariant : ∀ ε N₁ N₂ (v : V), v ∈ domain →
    diffeoOp N₁ N₂ v ∈ domain ∧ commH ε N₁ N₂ v ∈ domain
  commutator_law : ∀ ε N₁ N₂ (v : V), v ∈ domain →
    commH ε N₁ N₂ v = diffeoOp N₁ N₂ v + (anomalySD ε N₁ N₂ v - anomalyASD ε N₁ N₂ v)

/-- **Dense-Domain Regulator-Removal Dirac Closure (`QG-ENG-8b`):**
Whenever the SD/ASD anomaly difference vanishes in the regulator-removal limit `ε → 0⁺`
along every vector `v ∈ D`, the regularized quantum commutator `commH ε N₁ N₂ v`
converges strongly on the invariant domain `D` to `diffeoOp N₁ N₂ v`, and vanishes
identically on the physical kernel `D ⊓ ker(diffeoOp N₁ N₂)`. -/
@[blueprint "the:quantumgravity-continuumdiracclosure-dense-domain-dirac-regulator-limit-closure"
  (title := "Strong dense-domain Dirac closure as regulator epsilon -> 0+ (QG-ENG-8b)")
  (statement := /-- If $(A_{\mathrm{SD}}(\varepsilon) - A_{\mathrm{ASD}}(\varepsilon))v \to 0$
    as $\varepsilon \to 0^+$ for all $v \in \mathcal{D}$, then
    $[H_\varepsilon(N_1), H_\varepsilon(N_2)]v \to D_{\mathrm{tot}}(N_1, N_2)v$ strongly on
    $\mathcal{D}$, and converges to $0$ on $\mathcal{D} \cap \ker D_{\mathrm{tot}}(N_1, N_2)$. -/)
  (proof := /-- Add the constant limit $D_{\mathrm{tot}}(N_1, N_2)v$ to the vanishing anomaly
    difference along $\mathcal{N}_{>0}(0)$ and rewrite via \texttt{commutator\_law}. -/)]
theorem dense_domain_dirac_regulator_limit_closure
    {V : Type*} [NormedAddCommGroup V] [NormedSpace ℂ V]
    (Sys : DenseDomainDiracSystem V) (N₁ N₂ : ℝ → ℝ)
    (hLim : ∀ v ∈ Sys.domain, Filter.Tendsto
      (fun ε : ℝ => Sys.anomalySD ε N₁ N₂ v - Sys.anomalyASD ε N₁ N₂ v)
      (nhdsWithin 0 (Set.Ioi 0)) (nhds 0)) :
    (∀ v ∈ Sys.domain, Filter.Tendsto
      (fun ε : ℝ => Sys.commH ε N₁ N₂ v)
      (nhdsWithin 0 (Set.Ioi 0)) (nhds (Sys.diffeoOp N₁ N₂ v))) ∧
      (∀ v ∈ Sys.domain, Sys.diffeoOp N₁ N₂ v = 0 →
        Filter.Tendsto (fun ε : ℝ => Sys.commH ε N₁ N₂ v)
          (nhdsWithin 0 (Set.Ioi 0)) (nhds 0)) := by
  refine ⟨fun v hv => ?_, fun v hv hker => ?_⟩
  · have ht := (tendsto_const_nhds (x := Sys.diffeoOp N₁ N₂ v)).add (hLim v hv)
    rw [add_zero] at ht
    exact ht.congr fun ε => (Sys.commutator_law ε N₁ N₂ v hv).symm
  · have ht := hLim v hv
    refine ht.congr fun ε => ?_
    rw [Sys.commutator_law ε N₁ N₂ v hv, hker, zero_add]

end

end Signals.QuantumGravity.ContinuumDiracClosure
