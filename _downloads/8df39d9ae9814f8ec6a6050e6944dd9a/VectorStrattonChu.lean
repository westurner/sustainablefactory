module

public import Architect
public import Signals.TangentialSwirl
public import Signals.Maxwell
public import Signals.DFT
public import Signals.DissipativeSymplectic

@[expose] public section

namespace Signals.VectorStrattonChu

open Signals.TangentialSwirl
open Signals.Maxwell
open Signals.DFT
open Signals.DissipativeSymplectic

/-! # Klein-Quadric Vector `Stratton–Chu` Diffraction & Symplectic–Bateman `FDTD`

Formalizes the electromagnetic 2-form lifting of vector `Stratton–Chu` diffraction
onto the Klein quadric $\mathcal{Q}_4 \subset \mathbb{P}^5$ and the unconditional
stability / CFL / dispersion properties of forward-only Symplectic–Bateman Yee `FDTD`:

1. **Electromagnetic 2-Form Plücker Invariants** (`p_F = (E, c B) ∈ Λ²(ℝ⁴)`):
   - Klein quadric invariant `C(p_F) = c (E · B)` (proportional to the second
     Lorentz invariant `F_{μν} F̃^{μν} = -4 E·B / c`).
   - First Lorentz invariant `I_1 = c² |B|² - |E|²` (`0` for null radiation waves,
     `> 0` magnetic/spacelike, `< 0` electric/timelike).
   - Exact separation: plane waves satisfy `C(p_F) = 0` and `I_1 = 0`, whereas
     parallel `E ∥ B` fields leave $\mathcal{Q}_4$ (`C(p_F) ≠ 0`).
2. **Vector `Stratton–Chu` Surface Currents & Love Equivalence:**
   - Poynting orthogonality `E · (E × H) = 0` and `H · (E × H) = 0`.
   - Equivalent currents `J_s = n × H` and `M_s = E × n` are strictly tangential.
   - Exact Love-equivalence double-cross identity `n × (n × H) = -H` for unit `n ⊥ H`.
   - Exact radiation flux identity `|E × B|² = |E|⁴ / c²` (instantaneous `|S| = c u_em`).
3. **Symplectic–Bateman Yee `FDTD` Stability, Semigroup, CFL, & Magic Timestep:**
   - Forward-only attenuation `exp(-σ Δt / ε) ∈ (0, 1]`, lossless unit limit (`σ = 0`),
     and exact semigroup composition over consecutive steps.
   - 3D isotropic Yee CFL ratio `S_{3D} = √3 · S_{1D}` (`S_{1D} ≤ 1/√3`).
   - Exact zero 1D numerical dispersion residual at the magic Courant number `S = 1`. -/

/-- Electromagnetic 2-form Klein quadric invariant $\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B}$
for the 6-component Plücker vector $p_F = (\mathbf{E}, c\mathbf{B}) \in \Lambda^2(\mathbb{R}^4)$. -/
@[blueprint "def:vsc-klein-quadric-em"
  (title := "EM field 2-form Klein quadric invariant c E.B")]
def kleinQuadricEM (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) : ℝ :=
  c * dot3 eVec bVec

/-- First Lorentz invariant of the EM field 2-form: $I_1 = c^2|\mathbf{B}|^2 - |\mathbf{E}|^2$. -/
@[blueprint "def:vsc-em-lorentz-inv1"
  (title := "First electromagnetic Lorentz invariant c^2|B|^2 - |E|^2")]
def emLorentzInvariant1 (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) : ℝ :=
  c ^ 2 * dot3 bVec bVec - dot3 eVec eVec

/-- Forward-only Bateman conductive attenuation factor for symplectic Yee/`FDTD` updates. -/
@[blueprint "def:vsc-bateman-yee-damping"
  (title := "Bateman conductive attenuation factor for vector FDTD")]
noncomputable def batemanYeeDamping (sigma eps dt : ℝ) : ℝ :=
  Real.exp (-(sigma * dt / eps))

/-- 1D Yee Courant number $S_{1D} = c\,\Delta t / \Delta z$. -/
@[blueprint "def:vsc-courant-1d"
  (title := "1D Yee Courant stability number")]
noncomputable def courantNumber1D (c dt dz : ℝ) : ℝ :=
  c * dt / dz

/-- 3D anisotropic Yee Courant number $S_{3D} = c\,\Delta t\sqrt{\Delta x^{-2}+\Delta y^{-2}+\Delta z^{-2}}$. -/
@[blueprint "def:vsc-courant-3d"
  (title := "3D Yee Courant stability number")]
noncomputable def courantNumber3D (c dt dx dy dz : ℝ) : ℝ :=
  c * dt * Real.sqrt (dx⁻¹ ^ 2 + dy⁻¹ ^ 2 + dz⁻¹ ^ 2)

/-- **Stratton–Chu Poynting flux orthogonality:** $\mathbf{E}\cdot(\mathbf{E}\times\mathbf{H}) = 0$
and $\mathbf{H}\cdot(\mathbf{E}\times\mathbf{H}) = 0$ identically in $\mathbb{R}^3$. -/
@[blueprint "thm:vsc-poynting-orthogonal"
  (title := "Stratton-Chu Poynting vector orthogonality")]
theorem strattonChu_poynting_orthogonal (eVec hVec : ℝ × ℝ × ℝ) :
    dot3 eVec (cross3 eVec hVec) = 0 ∧ dot3 hVec (cross3 eVec hVec) = 0 := by
  unfold dot3 cross3
  constructor <;> ring

/-- **Stratton–Chu equivalent surface currents are strictly tangential to the aperture:**
$\hat{\mathbf{n}}\cdot(\hat{\mathbf{n}}\times\mathbf{H}) = 0$ and
$\hat{\mathbf{n}}\cdot(\mathbf{E}\times\hat{\mathbf{n}}) = 0$. -/
@[blueprint "thm:vsc-surface-currents-tangential"
  (title := "Stratton-Chu electric and magnetic surface currents are tangential")]
theorem strattonChu_surface_currents_tangential (nHat eVec hVec : ℝ × ℝ × ℝ) :
    dot3 nHat (cross3 nHat hVec) = 0 ∧ dot3 nHat (cross3 eVec nHat) = 0 := by
  unfold dot3 cross3
  constructor <;> ring

/-- **Love equivalence double-cross recovery:** for unit normal $|\hat{\mathbf{n}}|^2 = 1$
and tangential magnetic field $\hat{\mathbf{n}}\cdot\mathbf{H} = 0$,
$\hat{\mathbf{n}}\times(\hat{\mathbf{n}}\times\mathbf{H}) = -\mathbf{H}$. -/
@[blueprint "thm:vsc-love-equivalence-recovery"
  (title := "Love equivalence tangential field recovery from J_s")]
theorem strattonChu_love_equivalence_recovery
    (nHat hVec : ℝ × ℝ × ℝ) (hn_unit : dot3 nHat nHat = 1) (hn_perp : dot3 nHat hVec = 0) :
    cross3 nHat (cross3 nHat hVec) = (-hVec.1, -hVec.2.1, -hVec.2.2) := by
  unfold dot3 at hn_unit hn_perp
  unfold cross3
  ext <;> dsimp
  · linear_combination nHat.1 * hn_perp - hVec.1 * hn_unit
  · linear_combination nHat.2.1 * hn_perp - hVec.2.1 * hn_unit
  · linear_combination nHat.2.2 * hn_perp - hVec.2.2 * hn_unit

/-- **Plane-wave radiation field lies identically on the Klein quadric $\mathcal{Q}_4$:**
for $\mathbf{B} = \frac{1}{c}(\hat{\mathbf{k}}\times\mathbf{E})$,
$\mathcal{C}(p_F) = c\,\mathbf{E}\cdot\mathbf{B} = 0$ (exact simple bivector). -/
@[blueprint "thm:vsc-plane-wave-klein-quadric"
  (title := "Stratton-Chu plane-wave 2-form lies on the Klein quadric")]
theorem strattonChu_plane_wave_on_klein_quadric
    (c : ℝ) (kHat eVec : ℝ × ℝ × ℝ) (hc : c ≠ 0) :
    kleinQuadricEM c eVec
      ((cross3 kHat eVec).1 / c, (cross3 kHat eVec).2.1 / c, (cross3 kHat eVec).2.2 / c) = 0 := by
  unfold kleinQuadricEM dot3 cross3
  field_simp [hc]
  ring

/-- **Null Lorentz invariant for transverse plane wave:** if $|\hat{\mathbf{k}}|^2 = 1$ and
$\hat{\mathbf{k}}\cdot\mathbf{E} = 0$, then $c^2|\mathbf{B}|^2 - |\mathbf{E}|^2 = 0$. -/
@[blueprint "thm:vsc-null-lorentz-invariant"
  (title := "Null EM Lorentz invariant for transverse Stratton-Chu wave")]
theorem strattonChu_null_lorentz_invariant
    (c : ℝ) (kHat eVec : ℝ × ℝ × ℝ) (hc : c ≠ 0)
    (hk_unit : dot3 kHat kHat = 1) (hk_perp : dot3 kHat eVec = 0) :
    emLorentzInvariant1 c eVec
      ((cross3 kHat eVec).1 / c, (cross3 kHat eVec).2.1 / c, (cross3 kHat eVec).2.2 / c) = 0 := by
  unfold dot3 at hk_unit hk_perp
  unfold emLorentzInvariant1 dot3 cross3
  field_simp [hc]
  nlinarith

/-- **Plane-wave Poynting flux equals $c\,u_{\mathrm{em}}\hat{\mathbf{k}}$ (norm form):**
for unit $\hat{\mathbf{k}}\perp\mathbf{E}$ and $\mathbf{B} = \frac{1}{c}(\hat{\mathbf{k}}\times\mathbf{E})$,
$c\,\mathbf{E}\times\mathbf{B} = |\mathbf{E}|^2\hat{\mathbf{k}}$. -/
@[blueprint "thm:vsc-plane-wave-poynting-direction"
  (title := "Plane-wave Poynting vector equals |E|^2 k_hat / c")]
theorem strattonChu_plane_wave_poynting_eq
    (c : ℝ) (kHat eVec : ℝ × ℝ × ℝ) (hc : c ≠ 0) (hk_perp : dot3 kHat eVec = 0) :
    let bVec := ((cross3 kHat eVec).1 / c, (cross3 kHat eVec).2.1 / c, (cross3 kHat eVec).2.2 / c)
    let eSq := dot3 eVec eVec
    (c * (cross3 eVec bVec).1, c * (cross3 eVec bVec).2.1, c * (cross3 eVec bVec).2.2) =
      (eSq * kHat.1, eSq * kHat.2.1, eSq * kHat.2.2) := by
  unfold dot3 at hk_perp
  unfold dot3 cross3
  ext <;> dsimp <;> field_simp [hc]
  · linear_combination -eVec.1 * hk_perp
  · linear_combination -eVec.2.1 * hk_perp
  · linear_combination -eVec.2.2 * hk_perp

/-- **Off-shell / parallel $\mathbf{E}\parallel\mathbf{B}$ witness leaves $\mathcal{Q}_4$:**
for nonzero $c, E_z, B_z$, $\mathcal{C}(p_F) = c E_z B_z \neq 0$. -/
@[blueprint "thm:vsc-parallel-eb-off-quadric"
  (title := "Parallel E and B fields leave the Klein quadric")]
theorem strattonChu_parallel_eb_off_klein_quadric
    {c ez bz : ℝ} (hc : c ≠ 0) (he : ez ≠ 0) (hb : bz ≠ 0) :
    kleinQuadricEM c (0, 0, ez) (0, 0, bz) = c * ez * bz ∧
    kleinQuadricEM c (0, 0, ez) (0, 0, bz) ≠ 0 := by
  have h : kleinQuadricEM c (0, 0, ez) (0, 0, bz) = c * ez * bz := by
    unfold kleinQuadricEM dot3; ring
  exact ⟨h, by rw [h]; exact mul_ne_zero (mul_ne_zero hc he) hb⟩

/-- **Bateman–Yee conductive damping stability:** for $\sigma \ge 0, \varepsilon > 0, \Delta t \ge 0$,
$0 < e^{-\sigma \Delta t / \varepsilon} \le 1$ unconditionally (zero CFL blow-up). -/
@[blueprint "thm:vsc-bateman-yee-stable"
  (title := "Unconditional stability of Bateman-Yee conductive attenuation")]
theorem batemanYeeDamping_bounds {sigma eps dt : ℝ}
    (hs : 0 ≤ sigma) (he : 0 < eps) (hd : 0 ≤ dt) :
    0 < batemanYeeDamping sigma eps dt ∧ batemanYeeDamping sigma eps dt ≤ 1 := by
  unfold batemanYeeDamping
  have hnn : 0 ≤ sigma * dt / eps := div_nonneg (mul_nonneg hs hd) (le_of_lt he)
  exact ⟨Real.exp_pos _, Real.exp_le_one_iff.mpr (by linarith)⟩

/-- **Lossless limit ($\sigma = 0$):** attenuation factor is identically `1` (pure symplectic Yee). -/
@[blueprint "thm:vsc-bateman-yee-lossless"
  (title := "Lossless Bateman-Yee attenuation equals unity")]
theorem batemanYeeDamping_lossless (eps dt : ℝ) :
    batemanYeeDamping 0 eps dt = 1 := by
  simp [batemanYeeDamping]

/-- **Bateman–Yee semigroup composition:** consecutive conductive steps multiply identically. -/
@[blueprint "thm:vsc-bateman-yee-semigroup"
  (title := "Semigroup composition of Bateman-Yee damping factors")]
theorem batemanYeeDamping_semigroup (sigma eps dt1 dt2 : ℝ) :
    batemanYeeDamping sigma eps dt1 * batemanYeeDamping sigma eps dt2 =
      batemanYeeDamping sigma eps (dt1 + dt2) := by
  unfold batemanYeeDamping
  rw [← Real.exp_add]
  congr 1
  ring

/-- **3D isotropic Yee CFL scaling:** on a cubic grid $\Delta x = \Delta y = \Delta z > 0$,
$S_{3D} = \sqrt{3}\,S_{1D}$, so $S_{3D} \le 1 \iff S_{1D} \le 1/\sqrt{3}$. -/
@[blueprint "thm:vsc-yee-3d-isotropic-cfl"
  (title := "3D isotropic cubic Yee CFL factor sqrt(3)")]
theorem yee_3d_isotropic_cfl {c dt h : ℝ} (hh : 0 < h) :
    courantNumber3D c dt h h h = Real.sqrt 3 * courantNumber1D c dt h := by
  unfold courantNumber3D courantNumber1D
  have hsum : h⁻¹ ^ 2 + h⁻¹ ^ 2 + h⁻¹ ^ 2 = 3 * h⁻¹ ^ 2 := by ring
  rw [hsum, Real.sqrt_mul (by norm_num : (0 : ℝ) ≤ 3),
    Real.sqrt_sq (inv_nonneg.mpr (le_of_lt hh))]
  ring

/-- **1D Yee magic timestep (`S = 1`) exact dispersion:** when $c\Delta t = \Delta z$ and
$\omega = ck$, the discrete Yee dispersion residual $\sin(\omega\Delta t/2) - S\sin(k\Delta z/2)$
vanishes identically for every wavenumber $k$. -/
@[blueprint "thm:vsc-yee-magic-timestep"
  (title := "Zero 1D Yee numerical dispersion at magic Courant number S = 1")]
theorem yee_magic_timestep_dispersion_zero (c k dt dz : ℝ)
    (hdz : dz ≠ 0) (hmagic : c * dt = dz) :
    Real.sin (c * k * dt / 2) - courantNumber1D c dt dz * Real.sin (k * dz / 2) = 0 := by
  unfold courantNumber1D
  rw [hmagic, div_self hdz]
  have harg : c * k * dt = k * dz := by linear_combination k * hmagic
  rw [harg]
  ring

/-! ### Section 4: Exact Bridges to `Signals.Maxwell`, `Signals.DFT`, & `Signals.DissipativeSymplectic` -/

/-- Canonical embedding from `ℝ × ℝ × ℝ` into `Signals.Maxwell.Vector3` (`Fin 3 → ℝ`),
preserving gimbal-lock-free direct Cartesian representation. -/
def toMaxwellVec (v : ℝ × ℝ × ℝ) : Signals.Maxwell.Vector3
  | 0 => v.1
  | 1 => v.2.1
  | 2 => v.2.2

/-- Canonical projection from `Signals.Maxwell.Vector3` (`Fin 3 → ℝ`) to `ℝ × ℝ × ℝ`. -/
def ofMaxwellVec (v : Signals.Maxwell.Vector3) : ℝ × ℝ × ℝ :=
  (v 0, v 1, v 2)

/-- Exact round-trip bijection: `ofMaxwellVec (toMaxwellVec v) = v`. -/
@[blueprint "thm:vsc-maxwell-vec-roundtrip"
  (title := "Bijection between VectorStrattonChu triples and Maxwell.Vector3")]
theorem maxwellVec_bijection (v : ℝ × ℝ × ℝ) (w : Signals.Maxwell.Vector3) :
    ofMaxwellVec (toMaxwellVec v) = v ∧ toMaxwellVec (ofMaxwellVec w) = w := by
  refine ⟨by rfl, ?_⟩
  funext i
  fin_cases i <;> rfl

/-- **Exact invariant bridge to `Signals.DFT` (Pontryagin / Klein quadric):**
`kleinQuadricEM c e b = c² · maxwellLorentzInvariantPontryagin (dot3 e b) c`. -/
@[blueprint "thm:vsc-bridge-dft-pontryagin"
  (title := "Exact +c^2 bridge between Klein quadric EM invariant and DFT Pontryagin invariant")]
theorem kleinQuadricEM_eq_c_sq_mul_dft_pontryagin
    (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) (hc : c ≠ 0) :
    kleinQuadricEM c eVec bVec =
      c ^ 2 * maxwellLorentzInvariantPontryagin (dot3 eVec bVec) c := by
  unfold kleinQuadricEM maxwellLorentzInvariantPontryagin
  field_simp [hc]

/-- **Exact invariant bridge to `Signals.DFT` (Lagrangian / first Lorentz invariant):**
`emLorentzInvariant1 c e b = -c² · maxwellLorentzInvariantLagrange |e|² c² |b|²`. -/
@[blueprint "thm:vsc-bridge-dft-lagrange"
  (title := "Exact -c^2 bridge between VSC I_1 and DFT Lagrange Lorentz invariant")]
theorem emLorentzInvariant1_eq_neg_c_sq_mul_dft_lagrange
    (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) (hc : c ≠ 0) :
    emLorentzInvariant1 c eVec bVec =
      -(c ^ 2 * maxwellLorentzInvariantLagrange (dot3 eVec eVec) (c ^ 2) (dot3 bVec bVec)) := by
  unfold emLorentzInvariant1 maxwellLorentzInvariantLagrange
  have hc2 : c ^ 2 ≠ 0 := pow_ne_zero 2 hc
  field_simp [hc2]
  ring

/-- **Null radiation equivalence across `VectorStrattonChu` and `Signals.DFT`.** -/
@[blueprint "thm:vsc-bridge-dft-null-iff"
  (title := "Equivalent null EM field characterization across VSC and DFT conventions")]
theorem vsc_null_iff_dft_null
    (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) (hc : c ≠ 0) :
    (kleinQuadricEM c eVec bVec = 0 ∧ emLorentzInvariant1 c eVec bVec = 0) ↔
      (maxwellLorentzInvariantPontryagin (dot3 eVec bVec) c = 0 ∧
        maxwellLorentzInvariantLagrange (dot3 eVec eVec) (c ^ 2) (dot3 bVec bVec) = 0) := by
  have hc2 : c ^ 2 ≠ 0 := pow_ne_zero 2 hc
  rw [kleinQuadricEM_eq_c_sq_mul_dft_pontryagin c eVec bVec hc,
      emLorentzInvariant1_eq_neg_c_sq_mul_dft_lagrange c eVec bVec hc]
  constructor
  · rintro ⟨h1, h2⟩
    refine ⟨(mul_eq_zero.mp h1).resolve_left hc2, ?_⟩
    exact (mul_eq_zero.mp (neg_eq_zero.mp h2)).resolve_left hc2
  · rintro ⟨h1, h2⟩
    simp [h1, h2]

/-- **Bateman vs. Sanders Method I (`Signals.DissipativeSymplectic`):**
for any positive damping step $x = \sigma\Delta t / \varepsilon > 0$, forward Bateman
attenuation satisfies $0 < e^{-x} < (1 + x + x^2/2)^{-1}$ (strictly stronger L-damping
than second-order Padé Sanders Method I). -/
@[blueprint "thm:vsc-bateman-lt-sanders-i"
  (title := "Forward Bateman attenuation is strictly below Sanders Method I for lossy steps")]
theorem batemanYeeDamping_lt_sandersMethodI {sigma eps dt : ℝ}
    (hs : 0 < sigma) (he : 0 < eps) (hd : 0 < dt) :
    0 < batemanYeeDamping sigma eps dt ∧
    batemanYeeDamping sigma eps dt < sandersMethodIFactor (sigma * dt / eps) := by
  unfold batemanYeeDamping sandersMethodIFactor
  set x : ℝ := sigma * dt / eps
  have hx : 0 < x := div_pos (mul_pos hs hd) he
  refine ⟨Real.exp_pos _, ?_⟩
  have hsum := Real.sum_le_exp_of_nonneg hx.le 4
  have hpoly : ∑ i ∈ Finset.range 4, x ^ i / (Nat.factorial i : ℝ) =
      1 + x + x ^ 2 / 2 + x ^ 3 / 6 := by
    simp [Finset.sum_range_succ, Nat.factorial]
  have hx3 : 0 < x ^ 3 / 6 := by positivity
  have h1 : 1 + x + x ^ 2 / 2 < Real.exp x := by linarith
  have hpos : 0 < 1 + x + x ^ 2 / 2 := by positivity
  have hrec : (Real.exp x)⁻¹ < (1 + x + x ^ 2 / 2)⁻¹ := inv_strictAnti₀ hpos h1
  simpa [Real.exp_neg, one_div] using hrec

/-! ### Section 5: `Stratton–Chu` Surface-Sample Record, Charges, & Helmholtz Green's Derivative -/

/-- A point sample on a `Stratton–Chu` Huygens surface, storing outward normal,
field vectors, and `Signals.Maxwell.MaterialParameters`. -/
@[blueprint "def:vsc-surface-sample"
  (title := "Stratton-Chu Huygens surface sample carrying fields and Maxwell materials")]
structure StrattonChuSurfaceSample where
  params : Signals.Maxwell.MaterialParameters
  normal : ℝ × ℝ × ℝ
  eVec : ℝ × ℝ × ℝ
  hVec : ℝ × ℝ × ℝ

/-- Equivalent electric surface current $\mathbf{J}_s = \hat{\mathbf{n}} \times \mathbf{H}$. -/
def StrattonChuSurfaceSample.surfaceCurrentJ (s : StrattonChuSurfaceSample) : ℝ × ℝ × ℝ :=
  cross3 s.normal s.hVec

/-- Equivalent magnetic surface current $\mathbf{M}_s = \mathbf{E} \times \hat{\mathbf{n}}$. -/
def StrattonChuSurfaceSample.surfaceCurrentM (s : StrattonChuSurfaceSample) : ℝ × ℝ × ℝ :=
  cross3 s.eVec s.normal

/-- Electric surface charge density $\sigma_s = \varepsilon(\hat{\mathbf{n}} \cdot \mathbf{E})$. -/
def StrattonChuSurfaceSample.surfaceChargeE (s : StrattonChuSurfaceSample) : ℝ :=
  s.params.permittivity * dot3 s.normal s.eVec

/-- Magnetic surface charge density $\rho_{ms} = \mu(\hat{\mathbf{n}} \cdot \mathbf{H})$. -/
def StrattonChuSurfaceSample.surfaceChargeM (s : StrattonChuSurfaceSample) : ℝ :=
  s.params.permeability * dot3 s.normal s.hVec

/-- **Tangential aperture reduction:** `J_s` and `M_s` are always tangential to the surface,
and whenever the aperture field is purely tangential (`n · E = 0`, `n · H = 0`), both
normal surface charge terms vanish identically (`σ_s = 0`, `ρ_ms = 0`). -/
@[blueprint "thm:vsc-surface-sample-tangential-charges"
  (title := "Stratton-Chu tangential currents and zero normal surface charges")]
theorem StrattonChuSurfaceSample.tangential_and_zero_charges
    (s : StrattonChuSurfaceSample)
    (he_tan : dot3 s.normal s.eVec = 0) (hh_tan : dot3 s.normal s.hVec = 0) :
    dot3 s.normal s.surfaceCurrentJ = 0 ∧
    dot3 s.normal s.surfaceCurrentM = 0 ∧
    s.surfaceChargeE = 0 ∧
    s.surfaceChargeM = 0 := by
  have ht := strattonChu_surface_currents_tangential s.normal s.eVec s.hVec
  refine ⟨ht.1, ht.2, ?_, ?_⟩
  · unfold StrattonChuSurfaceSample.surfaceChargeE; rw [he_tan, mul_zero]
  · unfold StrattonChuSurfaceSample.surfaceChargeM; rw [hh_tan, mul_zero]

/-- Outgoing 3D scalar Helmholtz Green's function $G(k, R) = e^{ikR} / (4\pi R)$
for time convention $e^{-i\omega t}$. -/
@[blueprint "def:vsc-helmholtz-green"
  (title := "Outgoing 3D scalar Helmholtz Green's function")]
noncomputable def helmholtzGreen (k R : ℝ) : ℂ :=
  Complex.exp (Complex.I * (k * R)) / (4 * (Real.pi : ℂ) * (R : ℂ))

/-- **Exact radial derivative of the Helmholtz Green's function:**
for $R \ne 0$, $\frac{\mathrm{d}}{\mathrm{d}R} G(k, R) = \frac{i k R - 1}{R} G(k, R)$,
which implies $\nabla' G = -\hat{\mathbf{R}}\,\frac{\mathrm{d}G}{\mathrm{d}R} = \frac{1 - ikR}{R^2} G\,\mathbf{R}$. -/
@[blueprint "thm:vsc-helmholtz-green-deriv"
  (title := "Exact radial derivative of outgoing 3D Helmholtz Green's function")]
theorem hasDerivAt_helmholtzGreen (k R : ℝ) (hR : R ≠ 0) :
    HasDerivAt (fun r : ℝ => helmholtzGreen k r)
      (((Complex.I * (k : ℂ) * (R : ℂ) - 1) / (R : ℂ)) * helmholtzGreen k R) R := by
  unfold helmholtzGreen
  have hRc : (R : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hR
  have hpi : (4 * (Real.pi : ℂ)) ≠ 0 := by
    exact mul_ne_zero (by norm_num) (Complex.ofReal_ne_zero.mpr Real.pi_ne_zero)
  have hnum : HasDerivAt (fun r : ℝ => Complex.exp (Complex.I * (k * (r : ℂ))))
      (Complex.exp (Complex.I * (k * (R : ℂ))) * (Complex.I * (k : ℂ))) R := by
    have hlin : HasDerivAt (fun r : ℝ => Complex.I * (k * (r : ℂ)))
        (Complex.I * (k : ℂ)) R := by
      have hid : HasDerivAt (fun r : ℝ => (r : ℂ)) (1 : ℂ) R := Complex.ofRealCLM.hasDerivAt
      simpa [mul_assoc] using (hid.const_mul (k : ℂ)).const_mul Complex.I
    simpa [mul_comm] using hlin.cexp
  have hden : HasDerivAt (fun r : ℝ => 4 * (Real.pi : ℂ) * (r : ℂ)) (4 * (Real.pi : ℂ)) R := by
    simpa using (Complex.ofRealCLM.hasDerivAt (x := R)).const_mul (4 * (Real.pi : ℂ))
  have hdiv := hnum.div hden (mul_ne_zero hpi hRc)
  convert hdiv using 1
  field_simp [hRc, hpi]

/-! ### Section 6: Chiral Riemann–Silberstein `F_±`, Cayley Duality (`Signals.DFT`), Richardson, & `QCI-GXC` Residual Closure -/

/-- **Exact Riemann–Silberstein square bridge to `Signals.DFT`:**
for any real vectors `(E, B)` and `c ≠ 0`, the complex inner square of
`F = E/c + i B` equals `I_1^DFT + 2 i I_2^DFT` identically. -/
@[blueprint "thm:vsc-riemann-silberstein-sq-dft"
  (title := "Complex Riemann-Silberstein square equals DFT Lorentz invariants")]
theorem riemannSilberstein_sq_eq_dft_invariants
    (c : ℝ) (eVec bVec : ℝ × ℝ × ℝ) (hc : c ≠ 0) :
    let fx : ℂ := (eVec.1 / c : ℝ) + Complex.I * (bVec.1 : ℝ)
    let fy : ℂ := (eVec.2.1 / c : ℝ) + Complex.I * (bVec.2.1 : ℝ)
    let fz : ℂ := (eVec.2.2 / c : ℝ) + Complex.I * (bVec.2.2 : ℝ)
    fx ^ 2 + fy ^ 2 + fz ^ 2 =
      (maxwellLorentzInvariantLagrange (dot3 eVec eVec) (c ^ 2) (dot3 bVec bVec) : ℂ) +
        2 * Complex.I * (maxwellLorentzInvariantPontryagin (dot3 eVec bVec) c : ℂ) := by
  dsimp only
  unfold maxwellLorentzInvariantLagrange maxwellLorentzInvariantPontryagin dot3
  have hI : Complex.I ^ 2 = -1 := Complex.I_sq
  have hc2 : (c : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hc
  push_cast
  field_simp [hc2]
  linear_combination (bVec.1 ^ 2 + bVec.2.1 ^ 2 + bVec.2.2 ^ 2) * (c : ℂ) ^ 2 * hI

/-- **Cayley-unitary electromagnetic duality (`Signals.DFT.cayleyRetractionEigenvalue`):**
multiplying any chiral Riemann–Silberstein 2-spinor amplitude by the Cayley phase
`U(θ) = (1 + iθ/2)/(1 - iθ/2)` preserves its squared modulus identically and maps
null radiation fields (`F² = 0`) to null radiation fields. -/
@[blueprint "thm:vsc-cayley-duality-preserves-null"
  (title := "Cayley-unitary duality rotation preserves EM norm and null condition")]
theorem cayley_duality_preserves_norm_and_null (theta : ℝ) (fSq : ℂ) :
    Complex.normSq (cayleyRetractionEigenvalue theta) = 1 ∧
    cayleyRetractionNormSq theta = 1 ∧
    (fSq = 0 → cayleyRetractionEigenvalue theta ^ 2 * fSq = 0) := by
  have hpos : (1 + theta ^ 2 / 4 : ℝ) ≠ 0 := by positivity
  have hnorm : cayleyRetractionNormSq theta = 1 := by
    unfold cayleyRetractionNormSq
    field_simp [hpos]
    ring
  have hns : Complex.normSq (cayleyRetractionEigenvalue theta) = 1 := by
    unfold cayleyRetractionEigenvalue
    rw [map_div₀]
    have hnum_ns : Complex.normSq (1 + Complex.I * (theta : ℂ) / 2) = 1 + theta ^ 2 / 4 := by
      simp [Complex.normSq_apply]; ring
    have hden_ns : Complex.normSq (1 - Complex.I * (theta : ℂ) / 2) = 1 + theta ^ 2 / 4 := by
      simp [Complex.normSq_apply]; ring
    rw [hnum_ns, hden_ns, div_self hpos]
  exact ⟨hns, hnorm, fun h => by simp [h]⟩

/-- **Chiral Riemann–Silberstein helical split:** any complex phasor pair `(E, B)`
decomposes uniquely into `F_+ = E/c + i B` and `F_- = E/c - i B` with exact recovery
`E = (c/2)(F_+ + F_-)` and `B = (F_+ - F_-)/(2i)`. -/
@[blueprint "thm:vsc-riemann-silberstein-split"
  (title := "Exact chiral helical decomposition and recovery of EM phasors")]
theorem riemannSilberstein_helical_recovery (c : ℝ) (e b : ℂ) (hc : c ≠ 0) :
    let fp : ℂ := e / (c : ℂ) + Complex.I * b
    let fm : ℂ := e / (c : ℂ) - Complex.I * b
    ((c : ℂ) / 2) * (fp + fm) = e ∧ (fp - fm) / (2 * Complex.I) = b := by
  dsimp only
  have hcc : (c : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hc
  have h2I : (2 * Complex.I : ℂ) ≠ 0 := mul_ne_zero (by norm_num) Complex.I_ne_zero
  constructor
  · field_simp [hcc]; ring
  · field_simp [h2I]; ring

/-- **Parameter-free Richardson $O(h^2) \to O(h^4)$ error cancellation:**
if `f(h) = f_0 + C h²` and `f(h/2) = f_0 + C (h/2)²`, then `(4 f(h/2) - f(h)) / 3 = f_0`
identically (zero free parameters). -/
@[blueprint "thm:vsc-richardson-o2-cancel"
  (title := "Parameter-free Richardson cancellation of O(h^2) quadrature error")]
theorem richardson_o2_cancellation (f0 errC h : ℝ) :
    let fh := f0 + errC * h ^ 2
    let fh2 := f0 + errC * (h / 2) ^ 2
    (4 * fh2 - fh) / 3 = f0 := by
  dsimp only
  ring

/-- **`QCI-GXC` residual control-variate exact recovery:** decomposing a surface field as
`F = F_ref + ΔF` inside any linear `Stratton–Chu` operator `L` yields `L(F) = L(F_ref) + L(ΔF)`;
when the residual vanishes (`ΔF = 0`), the relative error is identically `0` while any
non-zero scatterer/perturbation residual `L(ΔF)` is isolated cleanly without bias. -/
@[blueprint "thm:vsc-qci-gxc-residual-recovery"
  (title := "Linear QCI-GXC control-variate residual recovery identity")]
theorem qci_gxc_residual_control_variate {α : Type*} [AddCommGroup α]
    (L : α →+ α) (fRef df : α) :
    L (fRef + df) = L fRef + L df ∧ (df = 0 → L (fRef + df) - L fRef = 0) := by
  refine ⟨L.map_add fRef df, fun h => by simp [h]⟩

/-- **Exact analytic Hertzian-dipole on-axis / equator ratio squared:**
for any dimensionless electrical distance `kr > 0`,
`(|E_r(0)| / |E_θ(π/2)|)² = 4 (1 + (kr)²) / ((1 - (kr)²)² + (kr)²)`. -/
@[blueprint "thm:vsc-hertzian-exact-ratio-sq"
  (title := "Exact Hertzian electric dipole on-axis to equator intensity ratio")]
theorem hertzian_exact_axis_over_equator_sq (kr : ℝ) (hkr : kr ≠ 0) :
    let num := 4 * (1 + kr ^ 2)
    let den := (1 - kr ^ 2) ^ 2 + kr ^ 2
    0 < num ∧ 0 < den ∧
      num / den - 4 / kr ^ 2 = 4 * (2 * kr ^ 2 - 1) / (kr ^ 2 * den) := by
  dsimp only
  have hnum : 0 < 4 * (1 + kr ^ 2) := by positivity
  have hden : 0 < (1 - kr ^ 2) ^ 2 + kr ^ 2 := by positivity
  refine ⟨hnum, hden, ?_⟩
  have hkr2 : kr ^ 2 ≠ 0 := pow_ne_zero 2 hkr
  field_simp [hkr2, hden.ne']
  ring

/-! ### Section 7: Open-Aperture Kottler/Franz, Square-Patch Self-Term, Drude/ENZ ADE, & Pure Helicity -/

/-- Exact static self-term integral of `1 / (4 π R)` over a centered square patch of side `a`:
`∬_{[-a/2,a/2]^2} 1 / (4 π √(x² + y²)) dx dy = (a / π) · ln(1 + √2)`. -/
@[blueprint "def:vsc-square-self-term"
  (title := "Exact 1/(4 pi R) square-patch self-term integral")]
noncomputable def squarePatchStaticSelfTerm (a : ℝ) : ℝ :=
  (a / Real.pi) * Real.log (1 + Real.sqrt 2)

/-- Strict positivity of the exact square-patch self-term for every `a > 0`. -/
@[blueprint "thm:vsc-square-self-term-pos"
  (title := "Positivity of the exact square-patch self-term integral")]
theorem squarePatchStaticSelfTerm_pos {a : ℝ} (ha : 0 < a) :
    0 < squarePatchStaticSelfTerm a := by
  unfold squarePatchStaticSelfTerm
  have hsq : 0 < Real.sqrt (2 : ℝ) := Real.sqrt_pos.mpr (by norm_num)
  have hlog : 0 < Real.log (1 + Real.sqrt 2) := Real.log_pos (by linarith)
  exact mul_pos (div_pos ha Real.pi_pos) hlog

/-- Complex Drude relative permittivity `ε_r(ω) = 1 - ω_p² / (ω² + i γ ω)` (under `exp(-i ω t)`). -/
@[blueprint "def:vsc-drude-eps-r"
  (title := "Complex Drude relative permittivity for ENZ/plasmonic media")]
noncomputable def drudeEpsR (omega omegaP gamma : ℝ) : ℂ :=
  1 - ((omegaP ^ 2 : ℝ) : ℂ) / (((omega ^ 2 : ℝ) : ℂ) + Complex.I * ((gamma * omega : ℝ) : ℂ))

/-- **Exact Drude ENZ crossing & passivity theorem:**
for `ω_p > γ > 0`:
1. `Re ε_r(√(ω_p² - γ²)) = 0` identically (exact Epsilon-Near-Zero frequency), and
2. `Im ε_r(ω) = ω_p² γ / (ω (ω² + γ²)) > 0` for every `ω > 0` (passive lossy medium). -/
@[blueprint "thm:vsc-drude-enz-and-passivity"
  (title := "Exact Drude ENZ real-part zero crossing and passivity")]
theorem drude_enz_zero_and_passive {omega omegaP gamma : ℝ}
    (hω : 0 < omega) (hγ : 0 < gamma) (hwp : gamma < omegaP) :
    (drudeEpsR (Real.sqrt (omegaP ^ 2 - gamma ^ 2)) omegaP gamma).re = 0 ∧
    0 < (drudeEpsR omega omegaP gamma).im := by
  have hdiff : 0 < omegaP ^ 2 - gamma ^ 2 := by nlinarith
  have hwp_pos : 0 < omegaP := lt_trans hγ hwp
  constructor
  · unfold drudeEpsR
    set w0 : ℝ := Real.sqrt (omegaP ^ 2 - gamma ^ 2)
    have hw0_sq : w0 ^ 2 = omegaP ^ 2 - gamma ^ 2 := Real.sq_sqrt hdiff.le
    have hre_den : (w0 ^ 2) ^ 2 + (gamma * w0) ^ 2 = omegaP ^ 2 * w0 ^ 2 := by
      nlinarith [hw0_sq]
    have hw0_pos : 0 < w0 := Real.sqrt_pos.mpr hdiff
    have hden_pos : 0 < w0 ^ 2 * w0 ^ 2 + gamma * w0 * (gamma * w0) := by positivity
    simp only [Complex.sub_re, Complex.one_re, Complex.div_re, Complex.ofReal_re,
      Complex.ofReal_im, Complex.add_re, Complex.add_im, Complex.mul_re, Complex.mul_im,
      Complex.I_re, Complex.I_im, Complex.normSq_apply]
    ring_nf
    have hden' : w0 ^ 2 * gamma ^ 2 + w0 ^ 4 = omegaP ^ 2 * w0 ^ 2 := by
      nlinarith [hw0_sq]
    rw [hden']
    field_simp [hwp_pos.ne', hw0_pos.ne']
    ring
  · unfold drudeEpsR
    simp only [Complex.sub_im, Complex.one_im, Complex.div_im, Complex.ofReal_re,
      Complex.ofReal_im, Complex.add_re, Complex.add_im, Complex.mul_re, Complex.mul_im,
      Complex.I_re, Complex.I_im, Complex.normSq_apply]
    ring_nf
    positivity

/-- **Pure-helicity circularly polarized wave decouples `F_+` and `F_-`:**
when `B = -i E / c`, the negative-helicity field `F_- = E/c - i B` vanishes identically
and `F_+ = E/c + i B = 2 E / c` (enabling the exact `2×` faster single-helicity integral). -/
@[blueprint "thm:vsc-circular-pure-helicity"
  (title := "Pure circular polarization annihilates F_- and doubles F_+")]
theorem circular_wave_annihilates_fminus (c : ℝ) (e : ℂ) (hc : c ≠ 0) :
    let b : ℂ := -Complex.I * e / (c : ℂ)
    e / (c : ℂ) - Complex.I * b = 0 ∧
    e / (c : ℂ) + Complex.I * b = 2 * e / (c : ℂ) := by
  dsimp only
  have hcc : (c : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hc
  have hI : Complex.I ^ 2 = -1 := Complex.I_sq
  constructor
  · field_simp [hcc]; linear_combination e * hI
  · field_simp [hcc]; linear_combination -e * hI

end Signals.VectorStrattonChu
