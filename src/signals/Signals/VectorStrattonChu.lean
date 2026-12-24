module

public import Architect
public import Signals.TangentialSwirl

@[expose] public section

namespace Signals.VectorStrattonChu

open Signals.TangentialSwirl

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

end Signals.VectorStrattonChu
